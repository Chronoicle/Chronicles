/*
 * Chronicles companion, worldserver side (#236). Contract: docs/companion/PROTOCOL.md.
 *
 * Owner-only follower that records game events to a spool directory and whispers the bridge's replies.
 *   .companion summon | dismiss        companion appears next to you (only you can see it) / leaves
 *   .c <text>                          talk to it (event "say", the bridge answers)
 *   .companion note <text>             save a note (event "note")
 *   .companion notes <query>           search your notes (event "search")
 * Only accounts in Companion.OwnerAccounts may use it; Companion.SpoolDir empty = whole feature off.
 *
 * Threads: game threads only push/pop the in-memory queues below. One IO thread (SpoolIO) writes
 * <spool>/events/YYYYMMDD-HH.jsonl and reads + deletes <spool>/replies/*.json every 500 ms.
 */

#include "ScriptMgr.h"
#include "Chat.h"
#include "Config.h"
#include "Creature.h"
#include "DB2Stores.h"
#include "Errors.h"
#include "Group.h"
#include "GroupReference.h"
#include "Item.h"
#include "ItemTemplate.h"
#include "Language.h"
#include "Log.h"
#include "Map.h"
#include "MotionMaster.h"
#include "ObjectAccessor.h"
#include "PassiveAI.h"
#include "Player.h"
#include "QuestDef.h"
#include "TemporarySummon.h"
#include <rapidjson/document.h>
#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <ctime>
#include <deque>
#include <filesystem>
#include <fstream>
#include <mutex>
#include <sstream>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace
{
uint32 const COMPANION_ENTRY = 900500;          // sql/custom/companion/companion_creature.sql
size_t const MAX_TEXT_BYTES = 500;
size_t const MAX_LINE_BYTES = 255;
size_t const MAX_LINES = 8;
size_t const MAX_QUEUED_EVENTS = 10000;
uint32 const OWNER_TICK_MS = 500;
auto const REPLY_TTL = std::chrono::seconds(60);

// Written once in OnStartup before g_enabled is set, read-only afterwards.
std::atomic<bool> g_enabled{ false };
std::filesystem::path g_spool;
std::unordered_set<uint32> g_ownerAccounts;

// ---- JSON helpers -------------------------------------------------------------------------------

// Cut to at most maxBytes without splitting a UTF-8 character.
std::string CutUtf8(std::string s, size_t maxBytes)
{
    if (s.size() <= maxBytes)
        return s;
    size_t n = maxBytes;
    while (n > 0 && (uint8(s[n]) & 0xC0) == 0x80)
        --n;
    s.resize(n);
    return s;
}

std::string Js(std::string const& in)
{
    std::string s = CutUtf8(in, MAX_TEXT_BYTES);
    std::string out = "\"";
    for (char ch : s)
    {
        uint8 c = uint8(ch);
        switch (c)
        {
            case '"':  out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20)
                {
                    char buf[8];
                    snprintf(buf, sizeof(buf), "\\u%04x", c);
                    out += buf;
                }
                else
                    out += ch;
        }
    }
    return out + "\"";
}

std::string Num(double v)
{
    char buf[32];
    snprintf(buf, sizeof(buf), "%.2f", v);
    return buf;
}

// ---- Owner state (map threads, guarded) -----------------------------------------------------------

struct OwnerState
{
    bool out = false;           // companion should be summoned (kept across logout/teleport, memory only)
    ObjectGuid companion;       // current creature; empty while (re)summoning
    uint32 lastMap = 0;
    uint32 tick = 0;
};

std::mutex g_stateMutex;
std::unordered_map<uint64, OwnerState> g_state;

bool IsOwner(Player const* player)
{
    return g_enabled.load(std::memory_order_acquire) && player && player->GetSession()
        && g_ownerAccounts.count(player->GetSession()->GetAccountId());
}

bool IsOut(Player const* player)
{
    std::lock_guard<std::mutex> lock(g_stateMutex);
    auto itr = g_state.find(player->GetGUID().GetCounter());
    return itr != g_state.end() && itr->second.out;
}

// ---- Queues shared with the IO thread -------------------------------------------------------------

struct EventLine
{
    std::string file;           // YYYYMMDD-HH.jsonl of the event time
    std::string json;
};

struct Reply
{
    uint64 ownerGuid;
    std::string id;
    std::string text;
    std::chrono::steady_clock::time_point received;
};

std::mutex g_eventMutex;
std::condition_variable g_eventCv;
std::deque<EventLine> g_events;
bool g_stop = false;

std::mutex g_replyMutex;
std::deque<Reply> g_replies;
std::atomic<uint32> g_pendingReplies{ 0 };
std::atomic<uint32> g_seq{ 0 };

// enUS client names (DB2 LocalizedString::Get falls back to enUS, "" when missing).
std::string Name(LocalizedString const* str)
{
    return str ? str->Get(LOCALE_enUS) : "";
}

std::string AreaName(uint32 id)
{
    AreaTableEntry const* area = id ? sAreaTableStore.LookupEntry(id) : nullptr;
    return area ? Name(area->AreaName) : "";
}

std::string WhereJson(Player* p)
{
    Map* map = p->FindMap();
    MapEntry const* mapEntry = sMapStore.LookupEntry(p->GetMapId());
    uint32 zone = p->GetZoneId(), area = p->GetAreaId();
    std::ostringstream ss;
    ss << "{\"map\":" << p->GetMapId() << ",\"map_name\":" << Js(mapEntry ? Name(mapEntry->MapName) : "")
       << ",\"zone\":" << zone << ",\"zone_name\":" << Js(AreaName(zone))
       << ",\"area\":" << area << ",\"area_name\":" << Js(AreaName(area))
       << ",\"instance\":" << p->GetInstanceId() << ",\"x\":" << Num(p->GetPositionX()) << ",\"y\":" << Num(p->GetPositionY())
       << ",\"z\":" << Num(p->GetPositionZ()) << ",\"o\":" << Num(p->GetOrientation())
       << ",\"difficulty\":" << (map ? uint32(map->GetDifficultyID()) : 0) << "}";
    return ss.str();
}

// always = summon/dismiss/login/logout/map/say/note/search; the rest only while the companion is out.
void Emit(Player* p, char const* type, std::string const& data, bool always = false)
{
    if (!IsOwner(p) || (!always && !IsOut(p)))
        return;

    auto now = std::chrono::system_clock::now();
    int64 ms = std::chrono::duration_cast<std::chrono::milliseconds>(now.time_since_epoch()).count();
    time_t secs = time_t(ms / 1000);
    tm t{};
#ifdef _WIN32
    gmtime_s(&t, &secs);
#else
    gmtime_r(&secs, &t);
#endif
    char ts[40], file[32];
    snprintf(ts, sizeof(ts), "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ", t.tm_year + 1900, t.tm_mon + 1, t.tm_mday,
        t.tm_hour, t.tm_min, t.tm_sec, int(ms % 1000));
    snprintf(file, sizeof(file), "%04d%02d%02d-%02d.jsonl", t.tm_year + 1900, t.tm_mon + 1, t.tm_mday, t.tm_hour);

    uint64 guid = p->GetGUID().GetCounter();
    std::ostringstream ss;
    ss << "{\"v\":1,\"id\":\"" << guid << "-" << ms << "-" << ++g_seq << "\",\"ts\":\"" << ts << "\",\"type\":\"" << type
       << "\",\"owner\":{\"guid\":" << guid << ",\"account\":" << p->GetSession()->GetAccountId() << ",\"name\":" << Js(p->GetName())
       << "},\"where\":" << WhereJson(p) << ",\"data\":" << data << "}";

    {
        std::lock_guard<std::mutex> lock(g_eventMutex);
        if (g_events.size() >= MAX_QUEUED_EVENTS) // ponytail: drops oldest only if the spool dir is unwritable for long
            g_events.pop_front();
        g_events.push_back({ file, ss.str() });
    }
    g_eventCv.notify_one();
}

std::string TextData(char const* key, char const* text)
{
    return std::string("{\"") + key + "\":" + Js(text ? text : "") + "}";
}

std::string SessionData(Player* p)
{
    std::ostringstream ss;
    ss << "{\"level\":" << uint32(p->getLevel()) << ",\"class\":" << uint32(p->getClass()) << ",\"race\":" << uint32(p->getRace()) << "}";
    return ss.str();
}

// ---- IO thread ----------------------------------------------------------------------------------

class SpoolIO
{
public:
    ~SpoolIO() { Stop(); }

    void Start()
    {
        std::error_code ec;
        std::filesystem::create_directories(g_spool / "events", ec);
        std::filesystem::create_directories(g_spool / "replies", ec);
        if (ec)
            TC_LOG_ERROR("scripts", "Companion: cannot create spool directories in %s: %s", g_spool.string().c_str(), ec.message().c_str());
        _thread = std::thread(&SpoolIO::Run, this);
    }

    void Stop()
    {
        if (!_thread.joinable())
            return;
        {
            std::lock_guard<std::mutex> lock(g_eventMutex);
            g_stop = true;
        }
        g_eventCv.notify_one();
        _thread.join();
    }

private:
    void Run()
    {
        for (;;)
        {
            std::deque<EventLine> batch;
            bool stop;
            {
                std::unique_lock<std::mutex> lock(g_eventMutex);
                g_eventCv.wait_for(lock, std::chrono::milliseconds(500), [] { return g_stop || !g_events.empty(); });
                batch.swap(g_events);
                stop = g_stop;
            }
            WriteEvents(batch);
            if (stop)
                return;
            ReadReplies();
        }
    }

    void WriteEvents(std::deque<EventLine>& batch)
    {
        while (!batch.empty())
        {
            std::string path = (g_spool / "events" / batch.front().file).string();
            FILE* f = fopen(path.c_str(), "ab");
            if (!f)
            {
                TC_LOG_ERROR("scripts", "Companion: cannot open %s, keeping %u events queued", path.c_str(), uint32(batch.size()));
                std::lock_guard<std::mutex> lock(g_eventMutex);
                g_events.insert(g_events.begin(), batch.begin(), batch.end());
                while (g_events.size() > MAX_QUEUED_EVENTS)
                    g_events.pop_front();
                return;
            }
            std::string const file = batch.front().file;
            while (!batch.empty() && batch.front().file == file)
            {
                std::string line = batch.front().json + "\n";
                fwrite(line.data(), 1, line.size(), f);      // one write per line, flushed
                fflush(f);
                batch.pop_front();
            }
            fclose(f);
        }
    }

    void ReadReplies()
    {
        std::error_code ec;
        std::vector<std::filesystem::path> files;
        for (std::filesystem::directory_iterator it(g_spool / "replies", ec), end; !ec && it != end; it.increment(ec))
            if (it->path().extension() == ".json" && it->is_regular_file(ec))
                files.push_back(it->path());
        std::sort(files.begin(), files.end());

        for (auto const& path : files)
        {
            std::string content;
            {
                std::ifstream in(path, std::ios::binary);
                std::ostringstream ss;
                ss << in.rdbuf();
                content = ss.str();
            }
            std::filesystem::remove(path, ec);

            rapidjson::Document doc;
            doc.Parse(content.c_str());
            if (doc.HasParseError() || !doc.IsObject() || !doc.HasMember("owner_guid") || !doc["owner_guid"].IsUint64()
                || !doc.HasMember("text") || !doc["text"].IsString())
            {
                TC_LOG_ERROR("scripts", "Companion: bad reply file %s, dropped", path.string().c_str());
                continue;
            }
            Reply r;
            r.ownerGuid = doc["owner_guid"].GetUint64();
            r.id = doc.HasMember("id") && doc["id"].IsString() ? doc["id"].GetString() : "";
            r.text = doc["text"].GetString();
            r.received = std::chrono::steady_clock::now();
            std::lock_guard<std::mutex> lock(g_replyMutex);
            g_replies.push_back(std::move(r));
            ++g_pendingReplies;
        }
    }

    std::thread _thread;
};

SpoolIO g_io;

// Replies for this owner; also drops replies nobody picked up in time (owner offline).
std::vector<Reply> TakeReplies(uint64 ownerGuid)
{
    std::vector<Reply> mine;
    auto now = std::chrono::steady_clock::now();
    std::lock_guard<std::mutex> lock(g_replyMutex);
    for (auto it = g_replies.begin(); it != g_replies.end();)
    {
        if (it->ownerGuid == ownerGuid)
            mine.push_back(std::move(*it));
        else if (now - it->received <= REPLY_TTL)
        {
            ++it;
            continue;
        }
        else
            TC_LOG_DEBUG("scripts", "Companion: reply %s for offline owner %llu dropped", it->id.c_str(), (unsigned long long)it->ownerGuid);
        it = g_replies.erase(it);
        --g_pendingReplies;
    }
    return mine;
}

// ---- Follower -----------------------------------------------------------------------------------

Creature* FindCompanion(Player* p)
{
    ObjectGuid guid;
    {
        std::lock_guard<std::mutex> lock(g_stateMutex);
        auto itr = g_state.find(p->GetGUID().GetCounter());
        if (itr == g_state.end() || !itr->second.out)
            return nullptr;
        guid = itr->second.companion;
    }
    Creature* c = guid.IsEmpty() ? nullptr : ObjectAccessor::GetCreature(*p, guid);
    return c && c->IsInWorld() && c->IsAlive() ? c : nullptr;
}

// Runs on the owner's thread. Visible only to the owner (personal visibility list via viewerGuid).
void SummonCompanion(Player* p)
{
    {
        std::lock_guard<std::mutex> lock(g_stateMutex);
        g_state[p->GetGUID().GetCounter()].companion.Clear();   // the old one despawns itself (CompanionAI)
    }
    float x, y, z;
    p->GetClosePoint(x, y, z, p->GetObjectSize(), 2.0f, 1.57f);
    Position pos;
    pos.Relocate(x, y, z, p->GetOrientation());
    TempSummon* c = p->SummonCreature(COMPANION_ENTRY, pos, TEMPSUMMON_MANUAL_DESPAWN, 0, 0, p->GetGUID());
    if (!c)
    {
        TC_LOG_DEBUG("scripts", "Companion: summon failed for %s (creature_template %u missing?)", p->GetName(), COMPANION_ENTRY);
        return;
    }
    c->SetReactState(REACT_PASSIVE);
    c->GetMotionMaster()->MoveFollow(p, 2.0f, 2.4f);
    std::lock_guard<std::mutex> lock(g_stateMutex);
    g_state[p->GetGUID().GetCounter()].companion = c->GetGUID();
}

struct CompanionAI : public NullCreatureAI
{
    explicit CompanionAI(Creature* c) : NullCreatureAI(c) { }

    uint32 _timer = 0;

    void UpdateAI(uint32 diff) override
    {
        if ((_timer += diff) < 1000)
            return;
        _timer = 0;

        TempSummon* self = me->ToTempSummon();
        Player* owner = self ? ObjectAccessor::GetPlayer(*me, self->GetSummonerGUID()) : nullptr;
        bool keep = false;
        if (owner)
        {
            std::lock_guard<std::mutex> lock(g_stateMutex);
            auto itr = g_state.find(owner->GetGUID().GetCounter());
            keep = itr != g_state.end() && itr->second.out
                && (itr->second.companion.IsEmpty() || itr->second.companion == me->GetGUID());
        }
        if (!keep)
        {
            me->DespawnOrUnsummon();
            return;
        }
        if (me->GetMotionMaster()->GetCurrentMovementGeneratorType() != FOLLOW_MOTION_TYPE)
            me->GetMotionMaster()->MoveFollow(owner, 2.0f, 2.4f);
    }
};

class npc_chronicles_companion : public CreatureScript
{
public:
    npc_chronicles_companion() : CreatureScript("npc_chronicles_companion") { }

    CreatureAI* GetAI(Creature* creature) const override { return new CompanionAI(creature); }
};

void WhisperReply(Player* p, Creature* c, Reply const& r)
{
    std::istringstream in(r.text);
    std::string line;
    for (size_t n = 0; n < MAX_LINES && std::getline(in, line); )
    {
        line.erase(std::remove(line.begin(), line.end(), '\r'), line.end());
        if (line.empty())
            continue;
        c->MonsterWhisper(CutUtf8(line, MAX_LINE_BYTES).c_str(), p->GetGUID());
        ++n;
    }
}

// ---- Commands -----------------------------------------------------------------------------------

class companion_commandscript : public CommandScript
{
public:
    companion_commandscript() : CommandScript("companion_commandscript") { }

    std::vector<ChatCommand> GetCommands() const override
    {
        // SEC_PLAYER so owner accounts need no GM level; the owner check is in every handler.
        static std::vector<ChatCommand> companionCommandTable =
        {
            { "summon",  SEC_PLAYER, false, &HandleSummon,  "" },
            { "dismiss", SEC_PLAYER, false, &HandleDismiss, "" },
            { "note",    SEC_PLAYER, false, &HandleNote,    "" },
            { "notes",   SEC_PLAYER, false, &HandleNotes,   "" },
        };
        static std::vector<ChatCommand> commandTable =
        {
            { "companion", SEC_PLAYER, false, nullptr,    "", companionCommandTable },
            { "c",         SEC_PLAYER, false, &HandleSay, "" },
        };
        return commandTable;
    }

    // Non-owners (and everyone when the feature is off) get the normal "no such command" answer.
    static Player* Owner(ChatHandler* handler)
    {
        Player* p = handler->GetSession() ? handler->GetSession()->GetPlayer() : nullptr;
        if (IsOwner(p))
            return p;
        handler->SendSysMessage(LANG_NO_CMD);
        return nullptr;
    }

    static bool HandleSummon(ChatHandler* handler, char const* /*args*/)
    {
        Player* p = Owner(handler);
        if (!p)
            return true;
        if (FindCompanion(p))
        {
            handler->SendSysMessage("Your companion is already here.");
            return true;
        }
        {
            std::lock_guard<std::mutex> lock(g_stateMutex);
            g_state[p->GetGUID().GetCounter()].out = true;
        }
        SummonCompanion(p);
        Emit(p, "summon", "{}", true);
        return true;
    }

    static bool HandleDismiss(ChatHandler* handler, char const* /*args*/)
    {
        Player* p = Owner(handler);
        if (!p)
            return true;
        Creature* c = FindCompanion(p);
        {
            std::lock_guard<std::mutex> lock(g_stateMutex);
            OwnerState& s = g_state[p->GetGUID().GetCounter()];
            s.out = false;
            s.companion.Clear();
        }
        if (c)
            c->DespawnOrUnsummon();
        Emit(p, "dismiss", "{}", true);
        return true;
    }

    static bool HandleSay(ChatHandler* handler, char const* args)
    {
        Player* p = Owner(handler);
        if (!p)
            return true;
        if (!args || !*args)
        {
            handler->SendSysMessage("Usage: .c <text>");
            return true;
        }
        if (!IsOut(p))
        {
            handler->SendSysMessage("Your companion is not here. Use .companion summon first.");
            return true;
        }
        Emit(p, "say", TextData("text", args), true);
        return true;
    }

    static bool HandleNote(ChatHandler* handler, char const* args)
    {
        Player* p = Owner(handler);
        if (!p)
            return true;
        if (!args || !*args)
        {
            handler->SendSysMessage("Usage: .companion note <text>");
            return true;
        }
        Emit(p, "note", TextData("text", args), true);
        if (!IsOut(p))
            handler->SendSysMessage("Note sent.");
        return true;
    }

    static bool HandleNotes(ChatHandler* handler, char const* args)
    {
        Player* p = Owner(handler);
        if (!p)
            return true;
        if (!args || !*args)
        {
            handler->SendSysMessage("Usage: .companion notes <query>");
            return true;
        }
        if (!IsOut(p))
        {
            handler->SendSysMessage("Your companion answers searches. Use .companion summon first.");
            return true;
        }
        Emit(p, "search", TextData("query", args), true);
        return true;
    }
};

// ---- Event capture and per-owner tick -------------------------------------------------------------

class companion_playerscript : public PlayerScript
{
public:
    companion_playerscript() : PlayerScript("companion_playerscript") { }

    void OnLogin(Player* player, bool /*firstLogin*/) override
    {
        Emit(player, "login", SessionData(player), true);
    }

    void OnLogout(Player* player) override
    {
        Emit(player, "logout", SessionData(player), true);
        if (!IsOwner(player))
            return;
        std::lock_guard<std::mutex> lock(g_stateMutex);
        auto itr = g_state.find(player->GetGUID().GetCounter());
        if (itr != g_state.end())
            itr->second.lastMap = 0;   // "out" stays: the companion comes back at the next login
    }

    void OnMapChanged(Player* player) override
    {
        if (!IsOwner(player))
            return;
        uint32 from;
        {
            std::lock_guard<std::mutex> lock(g_stateMutex);
            OwnerState& s = g_state[player->GetGUID().GetCounter()];
            from = s.lastMap;
            s.lastMap = player->GetMapId();
        }
        if (from) // 0 = first map after login, the login event covers it
            Emit(player, "map", "{\"from_map\":" + std::to_string(from) + "}", true);
    }

    // Owner or a group member on the same map killed it.
    void OnCreatureKill(Player* killer, Creature* killed) override
    {
        if (!g_enabled.load(std::memory_order_acquire) || !killed)
            return;
        std::ostringstream ss;
        ss << "{\"entry\":" << killed->GetEntry() << ",\"guid\":" << Js(killed->GetGUID().ToString()) << ",\"name\":" << Js(killed->GetName())
           << ",\"level\":" << uint32(killed->getLevel()) << ",\"elite\":" << (killed->isElite() ? "true" : "false") << "}";
        std::string data = ss.str();

        Group* group = killer->GetGroup();
        if (!group)
        {
            Emit(killer, "kill", data);
            return;
        }
        for (GroupReference* itr = group->GetFirstMember(); itr != nullptr; itr = itr->next())
            if (Player* member = itr->getSource())
                if (member->IsInWorld() && member->GetMap() == killer->GetMap())
                    Emit(member, "kill", data);
    }

    void OnPlayerKilledByCreature(Creature* killer, Player* killed) override
    {
        Emit(killed, "death", "{\"killer_entry\":" + std::to_string(killer ? killer->GetEntry() : 0)
            + ",\"killer_name\":" + Js(killer ? killer->GetName() : "") + "}");
    }

    void OnLootItem(Player* player, Item* item, uint32 count) override
    {
        if (!item || !IsOwner(player))
            return;
        ItemTemplate const* proto = item->GetTemplate();
        char const* name = proto && proto->GetName() ? proto->GetName()->Get(LOCALE_enUS) : "";
        Emit(player, "loot", "{\"item\":" + std::to_string(item->GetEntry()) + ",\"name\":" + Js(name) + ",\"count\":"
            + std::to_string(count) + ",\"source\":" + Js(player->GetLootGUID().ToString()) + "}");
    }

    void OnQuestReward(Player* player, Quest const* quest) override
    {
        if (quest)
            Emit(player, "quest_reward", "{\"quest\":" + std::to_string(quest->GetQuestId()) + ",\"title\":" + Js(quest->LogTitle) + "}");
    }

    void OnGiveXP(Player* player, uint32& amount, Unit* victim) override
    {
        if (amount)
            Emit(player, "xp", "{\"amount\":" + std::to_string(amount) + ",\"victim_entry\":"
                + std::to_string(victim && victim->IsCreature() ? victim->GetEntry() : 0) + "}");
    }

    void OnReputationChange(Player* player, uint32 factionId, int32& standing, bool incremental) override
    {
        Emit(player, "reputation", "{\"faction\":" + std::to_string(factionId) + ",\"standing\":" + std::to_string(standing)
            + ",\"incremental\":" + (incremental ? "true" : "false") + "}");
    }

    // Re-summons after login / teleport / map change, keeps it close, whispers replies. Owner's own thread.
    void OnUpdate(Player* player, uint32 diff) override
    {
        if (!IsOwner(player))
            return;
        bool out;
        {
            std::lock_guard<std::mutex> lock(g_stateMutex);
            OwnerState& s = g_state[player->GetGUID().GetCounter()];
            if ((s.tick += diff) < OWNER_TICK_MS)
                return;
            s.tick = 0;
            out = s.out;
        }
        if (!player->IsInWorld() || player->IsBeingTeleported())
            return;

        Creature* c = nullptr;
        if (out)
        {
            c = FindCompanion(player);
            if (!c)
                SummonCompanion(player);
            else if (c->GetDistance(player) > 40.0f)
            {
                float x, y, z;
                player->GetClosePoint(x, y, z, player->GetObjectSize(), 2.0f, 1.57f);
                c->NearTeleportTo(x, y, z, player->GetOrientation());
                c->GetMotionMaster()->MoveFollow(player, 2.0f, 2.4f);
            }
            c = FindCompanion(player);
        }

        if (!g_pendingReplies.load(std::memory_order_relaxed))
            return;
        for (Reply const& r : TakeReplies(player->GetGUID().GetCounter()))
        {
            if (c)
                WhisperReply(player, c, r);
            else
                TC_LOG_DEBUG("scripts", "Companion: reply %s dropped, companion not summoned", r.id.c_str());
        }
    }
};

class companion_worldscript : public WorldScript
{
public:
    companion_worldscript() : WorldScript("companion_worldscript") { }

    void OnStartup() override
    {
        std::string spool = sConfigMgr->GetStringDefault("Companion.SpoolDir", "");
        std::string owners = sConfigMgr->GetStringDefault("Companion.OwnerAccounts", "");
        std::istringstream in(owners);
        std::string tok;
        while (std::getline(in, tok, ','))
            if (uint32 id = uint32(atoi(tok.c_str())))
                g_ownerAccounts.insert(id);

        if (spool.empty() || g_ownerAccounts.empty())
        {
            TC_LOG_INFO("server.loading", "Companion: off (Companion.SpoolDir or Companion.OwnerAccounts empty).");
            return;
        }
        g_spool = spool;
        g_io.Start();
        g_enabled.store(true, std::memory_order_release);
        TC_LOG_INFO("server.loading", "Companion: on, spool %s, %u owner account(s).", spool.c_str(), uint32(g_ownerAccounts.size()));
    }

    void OnShutdown() override
    {
        g_enabled.store(false, std::memory_order_release);
        g_io.Stop();
    }
};
} // namespace

void AddSC_companion()
{
    new npc_chronicles_companion();
    new companion_commandscript();
    new companion_playerscript();
    new companion_worldscript();
}
