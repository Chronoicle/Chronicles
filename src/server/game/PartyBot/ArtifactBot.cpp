/*
 * Artifact-questline bot (#430): .partybot artifacttest <class> [spec]. A fresh level-110 character with very high health
 * plays the class hall intro, its spec's artifact chain with the scenario and the class hall quests after it, and logs
 * one result per quest (category server.questbot, like QuestBot.cpp):
 *
 *   QUESTBOT quest=<id> "<title>" result=DONE|ASSISTED|STUCK time=<s> level=<n> bot=<name> detail=<...>
 *   QUESTBOT run=end bot=<name> reason=<...> time=<s> level=<n> done=<n> stuck=<n> ... (stuck counts ASSISTED too)
 *
 * DONE: the bot took, played and turned in the quest with what a client can do (the client's packet handlers).
 * ASSISTED: finished, but the bot had to be helped, and the detail says how (quest given or rewarded without its NPC, a
 * jump to a place it could not walk to, a teleport out of a scenario or into a class hall, an object looted without its
 * opening spell, all the triggers of a scene with several). STUCK: an objective stayed open. The bot then completes the
 * quest by itself and goes on, so one broken quest does not hide the ones after it; "untried" in the detail counts the
 * places it left out (MaxPlaces). ASSISTED and STUCK are leads to check, not proven bugs.
 *
 * How it finds out what to do: for the open objective it collects everything that can give the credit (the creature or
 * object itself, SmartAI kill credits and spells, spell clicks, event objects), goes there and tries what a player can:
 * attack, click, talk, use the quest item. In a scenario it also walks to every spawn of the map and tries the same.
 * Far travel between places outside scenarios is a teleport: roads and flights are not under test.
 */
#include "QuestBot.h"
#include "ArtifactPackets.h"
#include "ConditionMgr.h"
#include "DB2Stores.h"
#include "EventObjectData.h"
#include "GameObject.h"
#include "GossipDef.h"
#include "Bag.h"
#include "Item.h"
#include "ItemPackets.h"
#include "Log.h"
#include "LootMgr.h"
#include "Map.h"
#include "MiscPackets.h"
#include "NPCPackets.h"
#include "ObjectMgr.h"
#include "Player.h"
#include "QuestData.h"
#include "QuestDef.h"
#include "Scenario.h"
#include "ScenarioMgr.h"
#include "ScenePackets.h"
#include "SmartScriptMgr.h"
#include "SpellInfo.h"
#include "SpellMgr.h"
#include "SpellPackets.h"
#include <algorithm>

namespace
{
    uint64 const BotHealth          = 2000000000;                       // kept full: dying is not under test
    uint32 const ObjectiveMs        = 4 * MINUTE * IN_MILLISECONDS;     // no progress outside a scenario
    uint32 const ScenarioMs         = 8 * MINUTE * IN_MILLISECONDS;     // no progress in one (long roleplay between steps)
    uint32 const JumpMs             = 3 * MINUTE * IN_MILLISECONDS;     // no progress in one: unreachable spawns get a jump
    uint32 const QuestMs            = 45 * MINUTE * IN_MILLISECONDS;
    uint32 const RunMs              = 4 * HOUR * IN_MILLISECONDS;
    uint32 const NpcWaitMs          = 45 * IN_MILLISECONDS;             // a giver or ender that a script brings
    uint32 const TalkWaitMs         = 10 * IN_MILLISECONDS;             // after a click or a talk: the script plays
    uint32 const SceneMs            = 5 * IN_MILLISECONDS;              // a client scene, then its events and its end
    float const TravelDist          = 150.0f;                           // further than this outside a scenario: teleport

    Position const DalaranStart(-864.9f, 4404.84f, 737.43f);            // game_tele NewDalaran: area 7502 summons the messenger
    uint32 const BrokenIsles = 1220;
    // where the quests outside scenarios play: continents, Deepholm, and the class halls with a map of their own
    std::vector<uint32> const WorldMaps = { 0, 1, 571, 646, 870, 1107, BrokenIsles, 1469, 1479, 1502, 1512, 1513, 1514, 1519, 1540 };
    std::set<uint32> const OpenMaps = { 0, 1, 571, 646, 870, BrokenIsles };     // the ones a player simply travels to
    // criteria trees "buy an artifact trait" (criteria type 191), one per class
    std::set<int32> const TraitCriteria = { 45896, 46331, 46403, 46473, 46595, 46763, 46798, 46833, 46840, 46860, 47008, 53142 };
    size_t const MaxPlaces = 15;                                         // per map

    struct Route
    {
        uint32 Spec;
        std::vector<uint32> Quests;
    };

    struct ClassRoute
    {
        uint8 Class;
        uint32 Forge;                   // its artifact forge
        std::vector<uint32> Intro;      // up to the choice of the first weapon
        std::vector<Route> Specs;
        std::vector<uint32> Hall;       // the class hall, up to the first trait and what follows it
    };

    // From quest_template_addon's chains; each spec's chain hangs on the hidden "<spec> Chosen" quest its weapon choice gives.
    // Quests of the other faction are skipped (AllowableRaces, HordeOnly below)
    std::vector<ClassRoute> const Routes =
    {
        { CLASS_WARRIOR, 245726, { 42814, 42815, 41052, 38904, 39654, 40579 },
            {
                { 71, { 41105 } },                                                      // Arms: Strom'kar
                { 72, { 40043 } },                                                      // Fury: Warswords of the Valarjar
                { 73, { 39191 } },                                                      // Protection: Scale of the Earth-Warder
            },
            { 39530, 39192, 39214 } },
        { CLASS_PALADIN, 241144, { 38710, 40408 },
            {
                { 65, { 42231, 42377, 42120 } },                                        // Holy: The Silver Hand
                { 66, { 42000, 42002, 42005, 42017 } },                                 // Protection: Truthguard
                { 70, { 42770, 42771, 42772, 42773, 42774, 38376 } },                   // Retribution: Ashbringer
            },
            { 38576, 38566, 39722, 38933 } },
        { CLASS_HUNTER, 245037, { 40384, 41415, 40618 },
            {
                { 253, { 41541, 41574, 42158, 42185, 41009 } },                         // Beast Mastery: Titanstrike
                { 254, { 41540, 40392, 40400, 40402, 40403, 40419, 40952 } },           // Marksmanship: Thas'dorah (one of 4040x per race)
                { 255, { 41542, 40385 } },                                              // Survival: Talonclaw (41008 has no quest giver)
            },
            { 40953, 40954, 40955, 41053, 41047, 40958 } },
        { CLASS_ROGUE, 249516, { 40832, 40839, 40840 },
            {
                { 259, { 42501, 42502, 42503, 42539, 42568, 42504, 42627 } },           // Assassination: The Kingslayers (the last one per faction)
                { 260, { 40847, 40849 } },                                              // Outlaw: The Dreadblades
                { 261, { 41919, 41920, 41921, 41922, 41924 } },                         // Subtlety: Fangs of the Devourer
            },
            { 40950, 40994, 40995, 40996, 40997, 43007 } },
        { CLASS_PRIEST, 246320, { 40705, 40706 },
            {
                { 256, { 41625, 41626, 41627, 41628, 41629, 41630, 41631, 41632 } },    // Discipline: Light's Wrath
                { 257, { 41957, 41966, 41967, 41993, 42074 } },                         // Holy: T'uure
                { 258, { 40710 } },                                                     // Shadow: Xal'atath
            },
            { 40938, 41015, 41017, 41019 } },
        { CLASS_DEATH_KNIGHT, 245433, { 40714, 40715 },
            {
                { 250, { 40740 } },                                                     // Blood: Maw of the Damned
                { 251, { 38990 } },                                                     // Frost: Blades of the Fallen Prince
                { 252, { 40930, 40931, 40932, 40933, 40934, 40935 } },                  // Unholy: Apocalypse
            },
            { 39757, 39761, 39832 } },
        { CLASS_SHAMAN, 245211, { 39746, 41335 },
            {
                { 262, { 43334, 43338, 39771 } },                                       // Elemental: The Fist of Ra-den
                { 263, { 40224 } },                                                     // Enhancement: Doomhammer (42931-42937 have no quest giver)
                { 264, { 43644, 43645, 40341 } },                                       // Restoration: Sharas'dal
            },
            { 40225, 40276, 41510 } },
        { CLASS_MAGE, 245006, { 41035, 41036, 41085 },
            {
                { 62, { 42001, 42003, 42006, 42007, 42008, 42009, 42010, 42011 } },     // Arcane: Aluneth
                { 63, { 40267, 40270, 11997 } },                                        // Fire: Felo'melorn
                { 64, { 42452, 42455, 42476, 42477, 42479 } },                          // Frost: Ebonchill
            },
            { 41114, 41125, 41112, 41113, 41124, 41141 } },
        { CLASS_WARLOCK, 245004, { 40716, 40729, 40684 },
            {
                { 265, { 40495, 40588, 40604, 40606, 40611, 40623, 40712 } },           // Affliction: Ulthalesh
                { 266, { 42128, 42168, 42125 } },                                       // Demonology: Skull of the Man'ari
                { 267, { 43100, 43153, 43254 } },                                       // Destruction: Scepter of Sargeras
            },
            { 40731, 40821, 40823 } },
        { CLASS_MONK, 245098, { 12103, 40236, 40636 },
            {
                { 268, { 42762, 42766, 42767, 42768, 42957, 42868, 42765 } },           // Brewmaster: Fu Zan
                { 269, { 40569, 40633, 40634, 40570 } },                                // Windwalker: Fists of the Heavens
                { 270, { 41003 } },                                                     // Mistweaver: Sheilun
            },
            { 40698, 40793, 40795 } },
        { CLASS_DRUID, 244734, { 40643, 41106, 40644, 40645, 40646 },
            {
                { 102, { 40783, 40784, 40785, 40834, 40835, 40837, 40838, 40900 } },    // Balance: Scythe of Elune
                { 103, { 42428, 42439, 42440, 42430 } },                                // Feral: Fangs of Ashamane (42438 is a side quest of 42439)
                { 104, { 41468, 41782, 41783, 41790, 41791, 41792, 40647, 41918 } },    // Guardian: Claws of Ursoc
                { 105, { 40649, 41422, 41449, 41436, 41690, 41689 } },                  // Restoration: G'Hanir
            },
            { 41255, 40651, 41332 } },
        { CLASS_DEMON_HUNTER, 250244, { 39047, 40816 },                                 // Kayn's side; Altruis' twins of these are left out
            {
                { 577, { 40819, 39051, 39247 } },                                       // Havoc: Twinblades of the Deceiver
                { 581, { 41803, 41804, 41806, 41807, 41863 } },                         // Vengeance: Aldrachi Warblades
            },
            { 42869, 42872, 41221, 41037, 41062, 41064, 41067, 41069, 42666 } },
    };

    // the Horde's way to 39654, open to all races in the data (the Alliance has 42814 and 42815, by race)
    std::set<uint32> const HordeOnly = { 41052, 38904 };

    bool IsTrait(QuestObjective const* objective)
    {
        return objective->Type == QUEST_OBJECTIVE_COMPLETE_CRITERIA_TREE && TraitCriteria.count(objective->ObjectID);
    }

    ClassRoute const* RouteOf(uint8 cls)
    {
        for (ClassRoute const& route : Routes)
            if (route.Class == cls)
                return &route;
        return nullptr;
    }

    // the server's own quest text is empty in this database, the names are in the locale table
    std::string Title(Quest const* quest)
    {
        if (quest->LogTitle.empty())
            if (QuestTemplateLocale const* locale = sQuestDataStore->GetQuestLocale(quest->GetQuestId()))
                if (locale->LogTitle.size() > LOCALE_enUS)
                    return locale->LogTitle[LOCALE_enUS];
        return quest->LogTitle;
    }

    enum class PlaceKind { Creature, Object, Event };

    struct Place
    {
        PlaceKind Kind;
        uint32 Entry;
        uint32 Map;
        Position Pos;
        uint64 Modes = 1;               // the map's difficulties it spawns in
    };

    // the kill credits a spell gives
    void SpellCredits(uint32 spellId, std::set<int32>& credits)
    {
        if (SpellInfo const* info = spellId ? sSpellMgr->GetSpellInfo(spellId) : nullptr)
            for (SpellEffectInfo const* effect : info->Effects)
                if (effect && (effect->Effect == SPELL_EFFECT_KILL_CREDIT || effect->Effect == SPELL_EFFECT_KILL_CREDIT2))
                    credits.insert(effect->MiscValue);
    }

    // the kill credits a SmartAI script gives, by itself, by its spells or through its timed action lists
    void ScriptCredits(uint32 entry, SmartScriptType type, std::set<int32>& credits)
    {
        for (SmartScriptHolder const& row : sSmartScriptMgr->GetScript(int32(entry), type))
            switch (row.GetActionType())
            {
                case SMART_ACTION_CALL_KILLEDMONSTER:
                    credits.insert(int32(row.action.killedMonster.creature));
                    break;
                case SMART_ACTION_CAST:
                case SMART_ACTION_INVOKER_CAST:
                    SpellCredits(row.action.cast.spell, credits);
                    break;
                case SMART_ACTION_CALL_TIMED_ACTIONLIST:
                    if (type != SMART_SCRIPT_TYPE_TIMED_ACTIONLIST)
                        ScriptCredits(row.action.timedActionList.id, SMART_SCRIPT_TYPE_TIMED_ACTIONLIST, credits);
                    break;
                case SMART_ACTION_CALL_RANDOM_TIMED_ACTIONLIST:
                    if (type != SMART_SCRIPT_TYPE_TIMED_ACTIONLIST)
                        for (uint32 id : { row.action.randTimedActionList.entry1, row.action.randTimedActionList.entry2, row.action.randTimedActionList.entry3,
                            row.action.randTimedActionList.entry4, row.action.randTimedActionList.entry5, row.action.randTimedActionList.entry6 })
                            if (id)
                                ScriptCredits(id, SMART_SCRIPT_TYPE_TIMED_ACTIONLIST, credits);
                    break;
                case SMART_ACTION_CALL_RANDOM_RANGE_TIMED_ACTIONLIST:
                    if (type != SMART_SCRIPT_TYPE_TIMED_ACTIONLIST)
                        for (uint32 id = row.action.randTimedActionList.entry1; id && id <= row.action.randTimedActionList.entry2; ++id)
                            ScriptCredits(id, SMART_SCRIPT_TYPE_TIMED_ACTIONLIST, credits);
                    break;
                default:
                    break;
            }
    }

    // What the bots know about the world: who starts the routes' quests, who can give their kill credits (over all
    // templates, also the ones only scripts summon), and where things spawn. Filled once at server start by
    // LoadArtifactBotData, before any map runs, and never changed after that: the bots read it on the map threads without a
    // lock. ObjectMgr's own spawn lists must not be read there, game events and pools change them on other threads
    struct BotData
    {
        std::map<uint32, std::set<uint32>> CreatureStarters, ObjectStarters;            // quest -> entries
        std::map<int32, std::set<uint32>> CreatureCredits, ObjectCredits, EventCredits; // credit -> entries
        std::map<std::pair<PlaceKind, uint32>, std::vector<Place>> World;               // entry -> its spawns on WorldMaps
        std::map<uint32, std::vector<Place>> Instances;                                 // dungeon, raid and scenario maps
    };
    BotData Data;

    void LoadRoutes()
    {
        std::set<uint32> quests;
        for (ClassRoute const& cls : Routes)
        {
            quests.insert(cls.Intro.begin(), cls.Intro.end());
            for (Route const& route : cls.Specs)
                quests.insert(route.Quests.begin(), route.Quests.end());
            quests.insert(cls.Hall.begin(), cls.Hall.end());
        }
        std::set<int32> wanted;
        for (uint32 questId : quests)
            if (Quest const* quest = sQuestDataStore->GetQuestTemplate(questId))
                for (QuestObjective const& objective : quest->GetObjectives())
                    if (objective.Type == QUEST_OBJECTIVE_MONSTER || objective.Type == QUEST_OBJECTIVE_TALKTO)
                        wanted.insert(objective.ObjectID);

        std::set<int32> credits;
        for (auto const& itr : *sObjectMgr->GetCreatureTemplates())
        {
            QuestRelationBounds starts = sQuestDataStore->GetCreatureQuestRelationBounds(itr.first);
            for (auto quest = starts.first; quest != starts.second; ++quest)
                if (quests.count(quest->second))
                    Data.CreatureStarters[quest->second].insert(itr.first);

            credits = { int32(itr.first) };
            for (uint32 credit : itr.second.KillCredit)
                credits.insert(int32(credit));
            SpellClickInfoMapBounds clicks = sObjectMgr->GetSpellClickInfoMapBounds(itr.first);
            for (auto click = clicks.first; click != clicks.second; ++click)
                SpellCredits(click->second.spellId, credits);
            ScriptCredits(itr.first, SMART_SCRIPT_TYPE_CREATURE, credits);
            for (int32 credit : credits)
                if (wanted.count(credit))
                    Data.CreatureCredits[credit].insert(itr.first);
        }
        for (auto const& itr : *sObjectMgr->GetGameObjectTemplates())
        {
            QuestRelationBounds starts = sQuestDataStore->GetGOQuestRelationBounds(itr.first);
            for (auto quest = starts.first; quest != starts.second; ++quest)
                if (quests.count(quest->second))
                    Data.ObjectStarters[quest->second].insert(itr.first);

            credits.clear();
            if (itr.second.type == GAMEOBJECT_TYPE_GOOBER)
                SpellCredits(uint32(itr.second.goober.spell), credits);
            else if (itr.second.type == GAMEOBJECT_TYPE_SPELLCASTER)
                SpellCredits(uint32(itr.second.spellCaster.spell), credits);
            ScriptCredits(itr.first, SMART_SCRIPT_TYPE_GAMEOBJECT, credits);
            for (int32 credit : credits)
                if (wanted.count(credit))
                    Data.ObjectCredits[credit].insert(itr.first);
        }
        std::set<uint32> events;
        for (auto const& itr : Data.World)
            if (itr.first.first == PlaceKind::Event)
                events.insert(itr.first.second);
        for (uint32 entry : events)
        {
            credits.clear();
            if (EventObjectTemplate const* info = sEventObjectDataStore->GetEventObjectTemplate(entry))
                SpellCredits(info->SpellID, credits);
            ScriptCredits(entry, SMART_SCRIPT_TYPE_EVENTOBJECT, credits);
            for (int32 credit : credits)
                if (wanted.count(credit))
                    Data.EventCredits[credit].insert(entry);
        }
    }

    void LoadPlaces()
    {
        std::set<uint32> const world(WorldMaps.begin(), WorldMaps.end());
        for (MapEntry const* map : sMapStore)
        {
            bool instance = map->IsDungeon();
            if (!instance && !world.count(map->ID))
                continue;

            std::map<std::pair<PlaceKind, ObjectGuid::LowType>, Place> places;      // one per spawn, with all its difficulties
            for (uint8 mode = 0; mode < (instance ? 64 : 1); ++mode)
            {
                CellObjectGuidsMap const* cells = sObjectMgr->GetMapObjectGuids(uint16(map->ID), mode);
                if (!cells)
                    break;
                auto add = [&places, map, mode](PlaceKind kind, ObjectGuid::LowType guid, uint32 entry, Position const& pos)
                {
                    places.emplace(std::make_pair(kind, guid), Place{ kind, entry, uint32(map->ID), pos, 0 }).first->second.Modes |= uint64(1) << mode;
                };
                for (auto const& cell : *cells)
                {
                    for (ObjectGuid::LowType guid : cell.second.creatures)
                        if (CreatureData const* data = sObjectMgr->GetCreatureData(guid))
                            add(PlaceKind::Creature, guid, data->id, Position(data->posX, data->posY, data->posZ));
                    for (ObjectGuid::LowType guid : cell.second.gameobjects)
                        if (GameObjectData const* data = sObjectMgr->GetGOData(guid))
                            add(PlaceKind::Object, guid, data->id, Position(data->posX, data->posY, data->posZ));
                    for (ObjectGuid::LowType guid : cell.second.eventobject)
                        if (EventObjectData const* data = sEventObjectDataStore->GetEventObjectData(guid))
                            add(PlaceKind::Event, guid, data->id, data->Pos);
                }
            }
            for (auto const& place : places)
                if (instance)
                    Data.Instances[map->ID].push_back(place.second);
                else
                    Data.World[std::make_pair(place.second.Kind, place.second.Entry)].push_back(place.second);
        }
    }

    void AddEntries(std::map<int32, std::set<uint32>> const& byCredit, int32 credit, std::set<uint32>& entries)
    {
        auto itr = byCredit.find(credit);
        if (itr != byCredit.end())
            entries.insert(itr->second.begin(), itr->second.end());
    }

    std::set<uint32> Entries(std::map<uint32, std::set<uint32>> const& byQuest, uint32 questId)
    {
        auto itr = byQuest.find(questId);
        return itr != byQuest.end() ? itr->second : std::set<uint32>();
    }
}

void LoadArtifactBotData()
{
    uint32 oldMSTime = getMSTime();
    LoadPlaces();
    LoadRoutes();
    TC_LOG_INFO("server.loading", ">> Loaded artifact bot data: %u entries with world spawns, %u instance maps in %u ms", uint32(Data.World.size()),
        uint32(Data.Instances.size()), GetMSTimeDiffToNow(oldMSTime));
}

class ArtifactBotAI : public QuestBotAI
{
public:
    ArtifactBotAI(Player* bot, ObjectGuid gmGuid, uint32 specId) : QuestBotAI(bot, gmGuid, bot->getLevel()), _spec(specId)
    {
        ClassRoute const* cls = RouteOf(bot->getClass());
        if (!cls)
            return;
        _forge = cls->Forge;
        _route = cls->Intro;
        for (Route const& route : cls->Specs)
            if (route.Spec == specId)
                _route.insert(_route.end(), route.Quests.begin(), route.Quests.end());
        _route.insert(_route.end(), cls->Hall.begin(), cls->Hall.end());
    }

    void UpdateAI(uint32 diff) override;

protected:
    // its health is kept full: never against players, their pets or other bots
    bool MayFight(Unit* target) const override { return !target->IsControlledByPlayer(); }
    void LootedDirectly(uint32 object) override { Assist("looted object " + std::to_string(object) + " without its opening spell"); }

private:
    // what a client does by itself
    void KeepAlive();
    void EnterMap();
    void AnswerChoice();
    void PlayScenes();
    void WalkAreaTriggers();
    bool ScenarioProgressed();

    void NextQuest();
    void TakeFromGiver();
    void WorkQuest();
    void TurnInQuest();
    void Assist(std::string const& how);
    void ForceAccept(std::string const& why);
    void Stuck(std::string const& why);
    void QuestDone(char const* result);

    void FindSources(std::vector<QuestObjective const*> const& open);
    void AddMapSources(std::vector<QuestObjective const*> const& open);     // what can only be looked up on the bot's map
    void AddItemSource(Place const& spawn);
    bool EquipArtifact();
    bool TryNearby();                   // attack, click, talk to or use the nearest thing that could help; false: nothing there
    void TryCreature(Creature* creature);
    bool Talk(Creature* creature);
    void UseForge();
    void VisitNextSpawn();
    bool VisitPlaces(uint32 waitMs);    // false: every place seen, start over
    Move GoTo(Place const& place, float dist);

    std::vector<Place> PlacesOf(std::set<uint32> const& creatures, std::set<uint32> const& objects, std::set<uint32> const& events = {});
    bool InScenarioMap() const { return me->GetMap()->IsDungeon(); }
    bool ExploreInstance() const        // else leave it: the open objective is somewhere else
    {
        Scenario* scenario = sScenarioMgr->GetScenario(me->GetInstanceId());
        if (scenario && !scenario->IsCompleted(false))
            return true;
        return _objectiveMs < (scenario ? 90 * IN_MILLISECONDS : 5 * MINUTE * IN_MILLISECONDS);
    }
    void Wait(uint32 ms) { _waitMs = std::max(_waitMs, ms); }

    uint32 _spec;
    uint32 _forge = 0;
    std::set<ObjectGuid> _equipTried;
    std::vector<uint32> _route;
    uint32 _routeIndex = 0;
    std::string _assists;               // how the current quest was helped
    uint32 _waitMs = 0;
    uint32 _stepMs = 0;                 // in the current step without its NPC

    uint32 _map = 0;
    uint32 _instance = 0;
    uint32 _scenarioStep = 0;
    std::vector<AreaTriggerEntry const*> _triggers;     // of the current map
    std::vector<Place> _mapSpawns;      // of the current map, if it is an instance
    std::set<uint32> _inTriggers;
    std::set<uint32> _visited;          // scenario spawns seen (index in the map's spawns)
    std::map<uint32, uint32> _scenes;   // scene instance -> when to end it (_runMs)

    std::set<uint32> _creatures, _objects;      // what can give the open objective's credit, or the quest's giver / ender
    std::vector<Place> _places;                 // where that is
    uint32 _placeIndex = 0;
    uint32 _placesCut = 0;                      // left out of them by MaxPlaces
    uint32 _sourcesMap = 0;                     // the map AddMapSources last looked at
    std::set<uint32> _areaMaps;                 // maps whose quest areas are among the places
    Position _jumpedTo;                         // the last teleport of GoTo, until it arrives somewhere
    std::set<std::pair<ObjectGuid, uint64>> _said;      // gossip options taken and creatures clicked since the last progress
};

PlayerAI* NewArtifactBotAI(Player* bot, ObjectGuid gmGuid, uint32 specId)
{
    return new ArtifactBotAI(bot, gmGuid, specId);
}

void ArtifactBotAI::UpdateAI(uint32 diff)
{
    if (!Tick(diff))
        return;
    if (!me->IsInWorld() || me->IsBeingTeleported())
        return;

    if (_step == Step::Start)
    {
        TC_LOG_INFO("server.questbot", "QUESTBOT event=start bot=%s race=%u class=%u level=%u artifact_spec=%u quests=%u", _name.c_str(), me->getRace(),
            me->getClass(), me->getLevel(), _spec, uint32(_route.size()));
        _step = Step::Pick;
        me->TeleportTo(BrokenIsles, DalaranStart.GetPositionX(), DalaranStart.GetPositionY(), DalaranStart.GetPositionZ(), 0.0f);
        return;
    }

    if (me->GetMapId() != _map || me->GetInstanceId() != _instance)
        EnterMap();
    KeepAlive();
    AnswerChoice();
    if (me->isWatchingMovie())          // a client reports its end; until then teleports are held back
    {
        WorldPacket data(CMSG_COMPLETE_MOVIE);
        WorldPackets::Misc::CompleteMovie packet(std::move(data));
        me->GetSession()->HandleCompleteMovie(packet);
    }
    PlayScenes();
    WalkAreaTriggers();
    if (me->IsBeingTeleported())        // one of those took it away
        return;

    if (_runMs > RunMs)
    {
        if (_quest)
            QuestDone("STUCK");
        EndRun("run timeout (4 h)");
        return;
    }
    if (_quest)
    {
        if (ScenarioProgressed())
        {
            _objectiveMs = 0;
            Wait(5 * IN_MILLISECONDS);
        }
        if (_questMs > QuestMs)
        {
            Stuck("quest timeout (45 min)");
            return;
        }
        if (_step == Step::Objective && _objectiveMs > (InScenarioMap() ? ScenarioMs : ObjectiveMs))
        {
            Stuck("no progress for " + std::to_string(_objectiveMs / MINUTE / IN_MILLISECONDS) + " min");
            return;
        }
    }

    if (me->IsNonMeleeSpellCast(false) || me->isInFlight() || me->GetVehicle())
        return;
    if (FightOrLoot())
        return;
    if (EquipArtifact())
        return;
    if (_waitMs)
    {
        _waitMs -= std::min(_waitMs, _tick);
        return;
    }

    switch (_step)
    {
        case Step::Pick:      NextQuest(); break;
        case Step::Giver:     TakeFromGiver(); break;
        case Step::Objective: WorkQuest(); break;
        case Step::Ender:     TurnInQuest(); break;
        default: break;
    }
}

// ---------------------------------------------------------------- what a client does by itself

// again every step: gear, level and form changes recalculate the maximum
void ArtifactBotAI::KeepAlive()
{
    if (!me->IsAlive())
        return;
    if (me->GetMaxHealth() < BotHealth)
        me->SetMaxHealth(BotHealth);
    me->SetFullHealth();
    if (int32 mana = me->GetMaxPower(POWER_MANA))
        me->SetPower(POWER_MANA, mana);
}

void ArtifactBotAI::EnterMap()
{
    _map = me->GetMapId();
    _instance = me->GetInstanceId();
    _scenarioStep = 0;
    _visited.clear();
    _inTriggers.clear();
    _triggers.clear();
    _mapSpawns.clear();
    _moveDest = Position();
    auto spawns = Data.Instances.find(_map);
    if (InScenarioMap() && spawns != Data.Instances.end())
        for (Place const& place : spawns->second)
            if (place.Modes >> me->GetMap()->GetSpawnMode() & 1)
                _mapSpawns.push_back(place);
    for (AreaTriggerEntry const* trigger : sAreaTriggerStore)
        if (trigger->ContinentID == _map)
            _triggers.push_back(trigger);
    TC_LOG_INFO("server.questbot", "QUESTBOT event=map bot=%s quest=%u map=%u instance=%u scenario=%u spawns=%u", _name.c_str(), QuestId(), _map, _instance,
        uint32(me->GetScenarioId()), uint32(_mapSpawns.size()));
}

// the artifact choice (playerchoice 247): the answer with the bot's spec's name
void ArtifactBotAI::AnswerChoice()
{
    PlayerChoice const* choice = me->m_playerChoiceOffer ? sObjectMgr->GetPlayerChoice(me->m_playerChoiceOffer) : nullptr;
    ChrSpecializationEntry const* spec = sChrSpecializationStore.LookupEntry(_spec);
    if (!choice || !spec)
        return;

    std::string specName = spec->Name->Str[DEFAULT_LOCALE];
    for (PlayerChoiceResponse const& response : choice->Responses)
        if (me->m_playerChoiceOfferResponses.count(response.ResponseId) && (response.Answer == specName || response.Header == specName))
        {
            WorldPacket data(CMSG_CHOICE_RESPONSE);
            WorldPackets::Misc::ChoiceResponse packet(std::move(data));
            packet.ChoiceID = uint32(choice->ChoiceId);
            packet.ResponseID = uint32(response.ResponseId);
            TC_LOG_INFO("server.questbot", "QUESTBOT event=choice bot=%s quest=%u choice=%u response=%u", _name.c_str(), QuestId(), packet.ChoiceID, packet.ResponseID);
            me->GetSession()->HandleChoiceResponse(packet);
            return;
        }
}

// a client plays a scene, reports its events and then its end; the bot reports all of them after SceneMs
void ArtifactBotAI::PlayScenes()
{
    std::vector<std::pair<uint32, uint32>> due;     // a copy: an event's spell can start another scene
    for (std::pair<uint32 const, uint32> const& scene : me->GetSceneInstances())
    {
        auto known = _scenes.emplace(scene.first, _runMs + SceneMs);
        if (!known.second && known.first->second && known.first->second <= _runMs)
        {
            known.first->second = 0;
            due.push_back(scene);
        }
    }

    for (std::pair<uint32, uint32> const& scene : due)
    {
        TC_LOG_INFO("server.questbot", "QUESTBOT event=scene bot=%s quest=%u scene=%u", _name.c_str(), QuestId(), scene.second);
        std::set<std::string> events;
        if (std::vector<SceneTriggerEvent> const* triggers = sSpellMgr->GetSceneTriggerEvent(int32(scene.second)))
            for (SceneTriggerEvent const& trigger : *triggers)
                if (!trigger.Event.empty() && trigger.Event != "complete")      // the end below sends that one
                    events.insert(trigger.Event);
        if (events.size() > 1)              // a client sends the ones of the branch it plays
            Assist("sent all " + std::to_string(events.size()) + " triggers of scene " + std::to_string(scene.second));
        for (std::string const& event : events)
        {
            WorldPacket data(CMSG_SCENE_TRIGGER_EVENT);
            WorldPackets::Scene::SceneTriggerEvent packet(std::move(data));
            packet.Event = event;
            packet.SceneInstanceID = scene.first;
            me->GetSession()->HandleSceneTriggerEvent(packet);
        }
        WorldPacket data(CMSG_SCENE_PLAYBACK_COMPLETE);
        WorldPackets::Scene::SceneInstance packet(std::move(data));
        packet.SceneInstanceID = scene.first;
        me->GetSession()->HandleScenePlaybackComplete(packet);
    }
}

// the client reports entering and leaving area triggers
void ArtifactBotAI::WalkAreaTriggers()
{
    for (AreaTriggerEntry const* trigger : _triggers)
    {
        bool inside = me->IsInAreaTriggerRadius(trigger);
        if (inside == (_inTriggers.count(trigger->ID) != 0))
            continue;
        if (inside)
            _inTriggers.insert(trigger->ID);
        else
            _inTriggers.erase(trigger->ID);

        WorldPacket data(CMSG_AREA_TRIGGER);
        WorldPackets::Misc::AreaTrigger packet(std::move(data));
        packet.AreaTriggerID = trigger->ID;
        packet.Entered = inside;
        packet.FromClient = true;
        me->GetSession()->HandleAreaTrigger(packet);
        if (me->IsBeingTeleported())
            return;
    }
}

bool ArtifactBotAI::ScenarioProgressed()
{
    Scenario* scenario = InScenarioMap() ? sScenarioMgr->GetScenario(me->GetInstanceId()) : nullptr;
    if (!scenario)
        return false;
    uint32 step = scenario->GetCurrentStep() + 1 + (scenario->IsCompleted(false) ? 1000 : 0);     // 0: not seen yet
    if (step == _scenarioStep)
        return false;
    _scenarioStep = step;
    _visited.clear();
    _said.clear();
    _ignore.clear();
    TC_LOG_INFO("server.questbot", "QUESTBOT event=scenario bot=%s quest=%u scenario=%u step=%u completed=%u", _name.c_str(), QuestId(), scenario->GetScenarioId(),
        scenario->GetCurrentStep(), uint32(scenario->IsCompleted(false)));
    return true;
}

// ---------------------------------------------------------------- the quest

void ArtifactBotAI::NextQuest()
{
    if (_routeIndex >= _route.size())
    {
        EndRun("route done");
        return;
    }

    uint32 questId = _route[_routeIndex++];
    Quest const* quest = sQuestDataStore->GetQuestTemplate(questId);
    if (!quest)
    {
        TC_LOG_INFO("server.questbot", "QUESTBOT quest=%u result=STUCK bot=%s detail=no quest template", questId, _name.c_str());
        ++_counts[RESULT_STUCK];
        return;
    }
    if (me->GetQuestStatus(questId) == QUEST_STATUS_REWARDED || !me->SatisfyQuestRace(quest, false)
        || (me->GetTeam() == ALLIANCE && HordeOnly.count(questId)))
        return;

    _quest = quest;
    _questMs = _objectiveMs = _stepMs = 0;
    _objective = -1;
    _progress = 0;
    _assists.clear();
    _said.clear();
    _ignore.clear();
    _step = me->GetQuestStatus(questId) == QUEST_STATUS_NONE ? Step::Giver : Step::Objective;

    _creatures = Entries(Data.CreatureStarters, questId);
    _objects = Entries(Data.ObjectStarters, questId);
    _places = PlacesOf(_creatures, _objects);
    _placeIndex = 0;
    TC_LOG_INFO("server.questbot", "QUESTBOT event=pick bot=%s quest=%u \"%s\" status=%u givers=%u places=%u", _name.c_str(), questId, Title(quest).c_str(),
        uint32(me->GetQuestStatus(questId)), uint32(_creatures.size() + _objects.size()), uint32(_places.size()));
}

void ArtifactBotAI::TakeFromGiver()
{
    if (me->GetQuestStatus(QuestId()) != QUEST_STATUS_NONE)     // a script gave it
    {
        _step = Step::Objective;
        _objectiveMs = 0;
        return;
    }

    // offered in a window without an NPC when the quest before it was turned in
    if (me->GetPopupQuestId() == QuestId() && AcceptFrom(me))
    {
        TC_LOG_INFO("server.questbot", "QUESTBOT event=accept bot=%s quest=%u giver=popup", _name.c_str(), QuestId());
        return;
    }

    WorldObject* giver = NearestCreature([this](Creature* creature) { return _creatures.count(creature->GetEntry()) && creature->IsAlive() && !Ignored(creature->GetGUID()); });
    if (!giver)
        giver = NearestObject([this](GameObject* go) { return _objects.count(go->GetEntry()) && !Ignored(go->GetGUID()); });
    if (giver)
    {
        Move move = GoTo({ PlaceKind::Creature, giver->GetEntry(), me->GetMapId(), giver->GetPosition() }, InteractDist);
        if (move == Move::Moving)
            return;
        if (move == Move::Arrived && AcceptFrom(giver))
        {
            TC_LOG_INFO("server.questbot", "QUESTBOT event=accept bot=%s quest=%u giver=%u", _name.c_str(), QuestId(), giver->GetEntry());
            _step = Step::Objective;
            _objectiveMs = 0;
            Wait(3 * IN_MILLISECONDS);
            return;
        }
        // another spawn (phase) of the giver may still offer it
        Ignore(giver->GetGUID());
        if (move == Move::Arrived && !me->CanTakeQuest(_quest, false))
            ForceAccept("giver " + std::to_string(giver->GetEntry()) + " refused it: " + WhyNotTaken(_quest, "-"));
        return;
    }

    _stepMs += _tick;
    if (!VisitPlaces(4 * IN_MILLISECONDS) && _stepMs > NpcWaitMs)
        ForceAccept("no giver seen that offers it (not spawned, phased away or refused)");
}

void ArtifactBotAI::ForceAccept(std::string const& why)
{
    Assist("given without its giver: " + why);
    if (me->CanAddQuest(_quest, false))
        me->AddQuestAndCheckCompletion(_quest, nullptr);
    if (me->GetQuestStatus(QuestId()) == QUEST_STATUS_NONE)
    {
        Assist("it did not fit in the quest log or the bags");
        QuestDone("STUCK");
        return;
    }
    _step = Step::Objective;
    _objectiveMs = 0;
}

void ArtifactBotAI::WorkQuest()
{
    QuestStatus status = me->GetQuestStatus(QuestId());
    if (status == QUEST_STATUS_REWARDED)            // a script or the quest itself turned it in
    {
        QuestDone("DONE");
        return;
    }
    if (status == QUEST_STATUS_COMPLETE)
    {
        TC_LOG_INFO("server.questbot", "QUESTBOT event=complete bot=%s quest=%u", _name.c_str(), QuestId());
        _step = Step::Ender;
        _stepMs = 0;
        _ignore.clear();
        _creatures.clear();
        _objects.clear();
        QuestRelationBounds bounds = sQuestDataStore->GetCreatureQuestInvolvedRelationBoundsByQuest(QuestId());
        for (auto itr = bounds.first; itr != bounds.second; ++itr)
            _creatures.insert(itr->second);
        bounds = sQuestDataStore->GetGOQuestInvolvedRelationBoundsByQuest(QuestId());
        for (auto itr = bounds.first; itr != bounds.second; ++itr)
            _objects.insert(itr->second);
        _places = PlacesOf(_creatures, _objects);
        _placeIndex = 0;
        return;
    }
    if (status != QUEST_STATUS_INCOMPLETE)
    {
        Stuck("quest status " + std::to_string(int(status)) + " (failed, or removed by a script)");
        return;
    }

    if (Progressed())
    {
        _said.clear();
        _ignore.clear();
        Wait(3 * IN_MILLISECONDS);
        return;
    }

    if (OpenObjective() < 0)                      // waits for a script
    {
        if (_objectiveMs > MINUTE * IN_MILLISECONDS)
            Stuck("all objectives done but the quest did not complete");
        else
            StandStill();
        return;
    }
    // look for all open objectives at once: their order in the data is not always the order to play them in
    std::vector<QuestObjective const*> open;
    int32 mask = 0;
    QuestObjectives const& objectives = _quest->GetObjectives();
    for (uint32 i = 0; i < objectives.size(); ++i)
        if (!me->HasQuestObjectiveComplete(_quest, objectives[i]))
        {
            open.push_back(&objectives[i]);
            mask |= 1 << i;
        }
    if (mask != _objective)
    {
        _objective = mask;
        _objectiveMs = 0;
        FindSources(open);
        AddMapSources(open);
    }
    else if (_sourcesMap != _map)       // keeps the places and how far the bot is with them: each map gets its turn
        AddMapSources(open);

    if (IsTrait(&_quest->GetObjectives()[OpenObjective()]))
    {
        UseForge();
        return;
    }
    if (TryNearby())
        return;
    if (InScenarioMap() && ExploreInstance())
    {
        VisitNextSpawn();
        return;
    }
    if (!VisitPlaces(3 * IN_MILLISECONDS))
    {
        // every place seen: once more, things may be back or a phase may have changed
        _ignore.clear();
        _said.clear();
        Wait(5 * IN_MILLISECONDS);
    }
}

void ArtifactBotAI::TurnInQuest()
{
    if (me->GetQuestStatus(QuestId()) != QUEST_STATUS_COMPLETE)
    {
        QuestDone(me->GetQuestStatus(QuestId()) == QUEST_STATUS_REWARDED ? "DONE" : "STUCK");
        return;
    }
    if (_quest->HasFlag(QUEST_FLAGS_AUTOCOMPLETE))
        RequestReward(me);
    else
    {
        WorldObject* ender = NearestCreature([this](Creature* creature) { return _creatures.count(creature->GetEntry()) && creature->IsAlive() && !Ignored(creature->GetGUID()); });
        if (!ender)
            ender = NearestObject([this](GameObject* go) { return _objects.count(go->GetEntry()) && !Ignored(go->GetGUID()); });
        if (ender)
        {
            Move move = GoTo({ PlaceKind::Creature, ender->GetEntry(), me->GetMapId(), ender->GetPosition() }, InteractDist);
            if (move == Move::Moving)
                return;
            if (move == Move::Arrived)
                RequestReward(ender);
            Ignore(ender->GetGUID());
        }
        else
        {
            // a scenario's script may still bring the ender: wait there before leaving
            _stepMs += _tick;
            if (InScenarioMap() && _stepMs < NpcWaitMs)
                return;
            if (VisitPlaces(4 * IN_MILLISECONDS) || _stepMs < 2 * NpcWaitMs)
                return;
        }
    }

    if (me->GetQuestStatus(QuestId()) == QUEST_STATUS_REWARDED)
    {
        QuestDone("DONE");
        Wait(5 * IN_MILLISECONDS);
        return;
    }
    if ((_stepMs += _tick) < 2 * NpcWaitMs)
        return;
    Assist("rewarded without its ender: no ender seen that takes it (not spawned, phased away or refused)");
    me->RewardQuest(_quest, RewardChoice(), me);
    QuestDone("DONE");
}

void ArtifactBotAI::Assist(std::string const& how)
{
    TC_LOG_INFO("server.questbot", "QUESTBOT event=assist bot=%s quest=%u how=%s | %s", _name.c_str(), QuestId(), how.c_str(), State().c_str());
    if (_assists.find(how) == std::string::npos)
        _assists += (_assists.empty() ? "" : "; ") + how;
}

// give up on the quest, but keep its result for the quests after it
void ArtifactBotAI::Stuck(std::string const& why)
{
    std::string sources = " sources=" + std::to_string(_creatures.size()) + "+" + std::to_string(_objects.size()) + " places=" + std::to_string(_places.size());
    if (_placesCut)
        sources += " untried=" + std::to_string(_placesCut);
    if (_scenarioStep)
        sources += " scenario=" + std::to_string(me->GetScenarioId()) + " step=" + std::to_string(_scenarioStep - 1);
    Assist(why + sources);
    if (me->GetQuestStatus(QuestId()) == QUEST_STATUS_INCOMPLETE)
        me->CompleteQuest(QuestId());
    if (me->GetQuestStatus(QuestId()) == QUEST_STATUS_COMPLETE)
        me->RewardQuest(_quest, RewardChoice(), me);
    QuestDone("STUCK");
}

void ArtifactBotAI::QuestDone(char const* result)
{
    bool done = std::string(result) == "DONE" && _assists.empty();
    TC_LOG_INFO("server.questbot", "QUESTBOT quest=%u \"%s\" result=%s time=%u level=%u bot=%s detail=%s", QuestId(), Title(_quest).c_str(),
        done || std::string(result) != "DONE" ? result : "ASSISTED", _questMs / IN_MILLISECONDS, me->getLevel(), _name.c_str(), _assists.empty() ? "-" : _assists.c_str());
    ++_counts[done ? RESULT_DONE : RESULT_STUCK];
    _quest = nullptr;
    _objective = -1;
    _step = Step::Pick;
    if (me->GetVehicle())               // a ride that never let go would hold up the next quests
        me->ExitVehicle();
    if (me->getVictim())
        me->AttackStop();
    StandStill();
}

// ---------------------------------------------------------------- the objective

// everything that can give the open objectives' credits, and where it is
void ArtifactBotAI::FindSources(std::vector<QuestObjective const*> const& open)
{
    _creatures.clear();
    _objects.clear();
    _areaMaps.clear();
    _placeIndex = 0;
    std::set<uint32> events;
    for (QuestObjective const* objective : open)
        switch (objective->Type)
        {
            case QUEST_OBJECTIVE_MONSTER:
            case QUEST_OBJECTIVE_TALKTO:
                AddEntries(Data.CreatureCredits, objective->ObjectID, _creatures);
                AddEntries(Data.ObjectCredits, objective->ObjectID, _objects);
                AddEntries(Data.EventCredits, objective->ObjectID, events);
                break;
            case QUEST_OBJECTIVE_GAMEOBJECT:
                _objects.insert(uint32(objective->ObjectID));
                break;
            case QUEST_OBJECTIVE_ITEM:
                for (auto const& entry : Data.World)
                    AddItemSource(entry.second.front());
                break;
            default:
                break;
        }

    if (std::any_of(open.begin(), open.end(), IsTrait))
        _objects.insert(_forge);

    _places = PlacesOf(_creatures, _objects, events);

    TC_LOG_INFO("server.questbot", "QUESTBOT event=objective bot=%s quest=%u creatures=%u objects=%u events=%u places=%u | %s", _name.c_str(), QuestId(),
        uint32(_creatures.size()), uint32(_objects.size()), uint32(events.size()), uint32(_places.size()), State().c_str());
}

// a scenario's own quest item sources, and the quest map's areas (the ground height of another map is not loaded)
void ArtifactBotAI::AddMapSources(std::vector<QuestObjective const*> const& open)
{
    _sourcesMap = _map;
    if (InScenarioMap() && std::any_of(open.begin(), open.end(), [](QuestObjective const* objective) { return objective->Type == QUEST_OBJECTIVE_ITEM; }))
        for (Place const& spawn : _mapSpawns)
            AddItemSource(spawn);

    std::vector<Place> areas;
    if (!InScenarioMap() && _areaMaps.insert(_map).second)
        if (QuestPOIVector const* pois = sQuestDataStore->GetQuestPOIVector(QuestId()))
            for (QuestPOI const& poi : *pois)
                if (poi.MapID == int32(_map) && !poi.points.empty() && std::any_of(open.begin(), open.end(), [&poi](QuestObjective const* objective)
                    { return poi.QuestObjectiveID == int32(objective->ID) || poi.ObjectiveIndex == objective->StorageIndex; }))
                {
                    float x = 0.0f, y = 0.0f;
                    for (QuestPOIPoint const& point : poi.points)
                    {
                        x += point.X;
                        y += point.Y;
                    }
                    x /= poi.points.size();
                    y /= poi.points.size();
                    float z = me->GetMap()->GetHeight(x, y, MAX_HEIGHT);
                    if (z > INVALID_HEIGHT)
                        areas.push_back({ PlaceKind::Event, 0, _map, Position(x, y, z) });
                }
    _places.insert(_places.begin() + std::min<size_t>(_placeIndex, _places.size()), areas.begin(), areas.end());    // next, while it is here
}

// a creature or object that drops a quest item for the bot (its other quests are done)
void ArtifactBotAI::AddItemSource(Place const& spawn)
{
    if (spawn.Kind == PlaceKind::Creature && !_creatures.count(spawn.Entry))
    {
        CreatureTemplate const* info = sObjectMgr->GetCreatureTemplate(spawn.Entry);
        if (info && info->lootid && LootTemplates_Creature.HaveQuestLootForPlayer(info->lootid, me))
            _creatures.insert(spawn.Entry);
    }
    else if (spawn.Kind == PlaceKind::Object && !_objects.count(spawn.Entry))
    {
        GameObjectTemplate const* info = sObjectMgr->GetGameObjectTemplate(spawn.Entry);
        if (info && info->GetLootId() && LootTemplates_Gameobject.HaveQuestLootForPlayer(info->GetLootId(), me))
            _objects.insert(spawn.Entry);
    }
}

bool ArtifactBotAI::TryNearby()
{
    bool scenario = InScenarioMap();
    Creature* creature = NearestCreature([this, scenario](Creature* creature)
    {
        if (!creature->IsAlive() || Ignored(creature->GetGUID()))
            return false;
        return _creatures.count(creature->GetEntry()) || (scenario && ((me->IsHostileTo(creature) && me->IsValidAttackTarget(creature) && MayFight(creature))
            || creature->HasFlag(UNIT_FIELD_NPC_FLAGS, UNIT_NPC_FLAG_GOSSIP | UNIT_NPC_FLAG_SPELLCLICK)));
    });
    GameObject* object = NearestObject([this, scenario](GameObject* go)
    {
        if (!go->isSpawned() || Ignored(go->GetGUID()) || go->HasFlag(GAMEOBJECT_FIELD_FLAGS, GO_FLAG_IN_USE | GO_FLAG_NOT_SELECTABLE))
            return false;
        uint32 type = go->GetGoType();
        return _objects.count(go->GetEntry()) || (scenario && (type == GAMEOBJECT_TYPE_BUTTON || type == GAMEOBJECT_TYPE_GOOBER || type == GAMEOBJECT_TYPE_SPELLCASTER));
    });
    if (object && (!creature || me->GetDistance(object) < me->GetDistance(creature)))
    {
        ObjectGuid guid = object->GetGUID();    // the use can despawn it
        UseObject(object);
        if (Ignored(guid))     // used, or out of reach
            Wait(3 * IN_MILLISECONDS);
        return true;
    }
    if (creature)
        TryCreature(creature);
    return creature != nullptr;
}

void ArtifactBotAI::TryCreature(Creature* creature)
{
    // a neutral NPC can be attacked too: click and talk first
    bool attack = me->IsValidAttackTarget(creature) && MayFight(creature);
    if (attack && (me->IsHostileTo(creature) || !creature->HasFlag(UNIT_FIELD_NPC_FLAGS, UNIT_NPC_FLAG_GOSSIP | UNIT_NPC_FLAG_SPELLCLICK)))
    {
        Fight(creature);
        return;
    }

    Move move = GoTo({ PlaceKind::Creature, creature->GetEntry(), me->GetMapId(), creature->GetPosition() }, InteractDist);
    if (move == Move::Moving)
        return;
    if (move == Move::Arrived)
    {
        // its guid is needed after a click may have despawned it or taken the bot away
        ObjectGuid guid = creature->GetGUID();
        uint32 entry = creature->GetEntry();
        if (creature->HasFlag(UNIT_FIELD_NPC_FLAGS, UNIT_NPC_FLAG_SPELLCLICK) && _said.emplace(guid, 0).second)
        {
            WorldPacket data(CMSG_SPELL_CLICK);
            WorldPackets::Spells::SpellClick packet(std::move(data));
            packet.SpellClickUnitGuid = guid;
            me->GetSession()->HandleSpellClick(packet);
            TC_LOG_INFO("server.questbot", "QUESTBOT event=click bot=%s quest=%u creature=%u", _name.c_str(), QuestId(), entry);
            Wait(TalkWaitMs);
            return;
        }
        if (creature->HasFlag(UNIT_FIELD_NPC_FLAGS, UNIT_NPC_FLAG_GOSSIP) && Talk(creature))
        {
            Wait(TalkWaitMs);
            return;
        }
        if (UseItem(creature))              // ignores the creature once used
            return;
        if (attack && _creatures.count(entry))
        {
            Fight(creature);
            return;
        }
    }
    // done with it until the next progress or lap over the map: a crowd must not keep the bot from exploring
    _ignore[creature->GetGUID()] = _runMs + QuestMs;
    Wait(3 * IN_MILLISECONDS);              // near it: scripts that react to a player close by
}

// takes the first option it has not taken since the last progress, and goes on in the menus behind it. False: none left
bool ArtifactBotAI::Talk(Creature* creature)
{
    ObjectGuid guid = creature->GetGUID();
    uint32 entry = creature->GetEntry();
    WorldPacket helloData(CMSG_TALK_TO_GOSSIP);
    WorldPackets::NPC::Hello hello(std::move(helloData));
    hello.Unit = guid;
    me->GetSession()->HandleGossipHelloOpcode(hello);

    bool talked = false;
    for (uint8 depth = 0; depth < 6; ++depth)
    {
        GossipMenu& menu = me->PlayerTalkClass->GetGossipMenu();
        uint32 menuId = menu.GetMenuId();
        int32 option = -1;
        for (auto const& item : menu.GetMenuItems())
            if (item.second.OptionNpc == GossipOptionNpc::None && !item.second.IsCoded && !item.second.BoxMoney
                && _said.emplace(guid, (uint64(menuId) << 32) | (item.first + 1)).second)
            {
                option = int32(item.first);
                break;
            }
        if (option < 0)
            break;

        talked = true;
        TC_LOG_INFO("server.questbot", "QUESTBOT event=talk bot=%s quest=%u creature=%u menu=%u option=%d", _name.c_str(), QuestId(), entry, menuId, option);
        WorldPacket data(CMSG_GOSSIP_SELECT_OPTION);
        WorldPackets::NPC::GossipSelectOption packet(std::move(data));
        packet.GossipUnit = guid;
        packet.GossipID = int32(menuId);
        packet.GossipIndex = option;
        me->GetSession()->HandleGossipSelectOption(packet);
        if (!me->IsInWorld() || me->IsBeingTeleported() || me->PlayerTalkClass->GetGossipMenu().GetMenuId() == menuId)
            break;
    }
    return talked;
}

// the quests put the artifact in the bags; its spells, its power and the forge need it in hand. One try per item
bool ArtifactBotAI::EquipArtifact()
{
    Item* artifact = nullptr;
    auto check = [this, &artifact](uint8 bag, uint8 slot)
    {
        Item* item = me->GetItemByPos(bag, slot);
        if (artifact || !item || item->HasFlag(ITEM_FIELD_DYNAMIC_FLAGS, ITEM_FLAG_CHILD) || _equipTried.count(item->GetGUID()))
            return;
        ArtifactEntry const* entry = sArtifactStore.LookupEntry(item->GetTemplate()->GetArtifactID());
        if (entry && entry->ChrSpecializationID == _spec)
            artifact = item;
    };
    for (uint8 slot = INVENTORY_SLOT_ITEM_START; slot < INVENTORY_SLOT_ITEM_END; ++slot)
        check(INVENTORY_SLOT_BAG_0, slot);
    for (uint8 bag = INVENTORY_SLOT_BAG_START; bag < INVENTORY_SLOT_BAG_END; ++bag)
        if (Bag* container = me->GetBagByPos(bag))
            for (uint32 slot = 0; slot < container->GetBagSize(); ++slot)
                check(bag, uint8(slot));
    if (!artifact)
        return false;

    _equipTried.insert(artifact->GetGUID());
    WorldPacket data(CMSG_AUTO_EQUIP_ITEM);
    WorldPackets::Item::AutoEquipItem packet(std::move(data));
    packet.PackSlot = artifact->GetBagSlot();
    packet.Slot = artifact->GetSlot();
    packet.Inv.Items.emplace_back();        // the handler wants exactly one
    me->GetSession()->HandleAutoEquipItem(packet);
    TC_LOG_INFO("server.questbot", "QUESTBOT event=equip bot=%s quest=%u artifact=%u equipped=%u", _name.c_str(), QuestId(), artifact->GetEntry(),
        uint32(artifact->IsEquipped()));
    Wait(3 * IN_MILLISECONDS);
    return true;
}

// the first trait the forge lets the bot buy
void ArtifactBotAI::UseForge()
{
    Item* artifact = nullptr;
    for (uint8 slot = EQUIPMENT_SLOT_START; slot < INVENTORY_SLOT_ITEM_END && !artifact; ++slot)
        if (Item* item = me->GetItemByPos(INVENTORY_SLOT_BAG_0, slot))
            if (item->GetTemplate()->GetArtifactID() && item->GetArtifactPowers().size())
                artifact = item;
    if (!artifact)
    {
        Stuck("the bot has no artifact to buy a trait for");
        return;
    }

    GameObject* forge = NearestObject([](GameObject* go) { return go->GetGoType() == GAMEOBJECT_TYPE_ARTIFACT_FORGE; });
    if (!forge)
    {
        if (!VisitPlaces(3 * IN_MILLISECONDS))
            Wait(5 * IN_MILLISECONDS);
        return;
    }
    Move move = GoTo({ PlaceKind::Object, forge->GetEntry(), me->GetMapId(), forge->GetPosition() }, InteractDist);
    if (move != Move::Arrived)
        return;

    uint32 before = artifact->GetTotalPurchasedArtifactPowers();
    std::vector<ItemDynamicFieldArtifactPowers> powers(artifact->GetArtifactPowers().begin(), artifact->GetArtifactPowers().end());
    for (ItemDynamicFieldArtifactPowers const& power : powers)
    {
        WorldPacket data(CMSG_ARTIFACT_ADD_POWER);
        WorldPackets::Artifact::AddPower packet(std::move(data));
        packet.ArtifactGUID = artifact->GetGUID();
        packet.GameObjectGUID = forge->GetGUID();
        WorldPackets::Artifact::AddPower::DataStruct buy;
        buy.PowerID = power.ArtifactPowerId;
        buy.Rank = power.PurchasedRank + 1;
        packet.Powers.push_back(buy);
        me->GetSession()->HandleArtifactAddPower(packet);
        if (artifact->GetTotalPurchasedArtifactPowers() > before)
        {
            TC_LOG_INFO("server.questbot", "QUESTBOT event=trait bot=%s quest=%u artifact=%u power=%u", _name.c_str(), QuestId(), artifact->GetEntry(), power.ArtifactPowerId);
            Wait(3 * IN_MILLISECONDS);
            return;
        }
    }
    Stuck("the forge sold no trait (artifact power " + std::to_string(artifact->GetUInt64Value(ITEM_FIELD_ARTIFACT_XP)) + ")");
}

// ---------------------------------------------------------------- places

// in a scenario: walk to every spawn of the map, nearest first, so range and event-object scripts fire; then again
void ArtifactBotAI::VisitNextSpawn()
{
    std::vector<Place> const& spawns = _mapSpawns;
    int32 next = -1;
    for (uint32 i = 0; i < spawns.size(); ++i)
        if (!_visited.count(i) && (next < 0 || me->GetExactDist(spawns[i].Pos) < me->GetExactDist(spawns[next].Pos)))
            next = int32(i);
    if (next < 0)
    {
        _visited.clear();
        _ignore.clear();
        _said.clear();
        Wait(TalkWaitMs);
        return;
    }

    if (GoTo(spawns[next], spawns[next].Kind == PlaceKind::Event ? 1.0f : InteractDist) != Move::Moving)
    {
        for (uint32 i = 0; i < spawns.size(); ++i)      // its neighbours too
            if (spawns[i].Kind != PlaceKind::Event && spawns[next].Pos.GetExactDist(spawns[i].Pos) < 5.0f)
                _visited.insert(i);
        _visited.insert(uint32(next));
    }
}

bool ArtifactBotAI::VisitPlaces(uint32 waitMs)
{
    if (_placeIndex >= _places.size())
    {
        _placeIndex = 0;
        return false;
    }
    Place const& place = _places[_placeIndex];
    Move move = GoTo(place, place.Kind == PlaceKind::Event ? 1.0f : InteractDist);
    if (move == Move::Moving)
        return true;
    ++_placeIndex;
    if (move == Move::Arrived)
    {
        if (_step == Step::Objective)
            UseItem(me);                // an item to drink, to plant or to use at a place
        Wait(waitMs);
    }
    return true;
}

// walk; outside scenarios a teleport for what is far away or has no path. In a scenario a jump only after JumpMs
// without progress, as it can skip a door that must open first: it counts as help
QuestBotAI::Move ArtifactBotAI::GoTo(Place const& place, float dist)
{
    bool jump = place.Map != me->GetMapId() || (!InScenarioMap() && me->GetExactDist(place.Pos) > TravelDist);
    if (jump && _jumpedTo.GetExactDist(place.Pos) < 1.0f)   // refused, or something took the bot away at once
    {
        TC_LOG_INFO("server.questbot", "QUESTBOT event=giveup bot=%s quest=%u entry=%u reason=teleport to map %u did not hold", _name.c_str(), QuestId(),
            place.Entry, place.Map);
        _jumpedTo = Position();
        return Move::Failed;
    }
    if (!jump)
    {
        Move move = MoveTo(place.Pos, dist);
        if (move == Move::Arrived)
            _jumpedTo = Position();
        if (move != Move::Failed)
            return move;
        if (_jumpedTo.GetExactDist(place.Pos) < 1.0f)   // teleported there already and still not at it
        {
            _jumpedTo = Position();
            return Move::Failed;
        }
        if (InScenarioMap())
        {
            if (_step == Step::Objective && _objectiveMs < JumpMs)
                return Move::Failed;
            Assist("jumped to spots in scenario map " + std::to_string(_map) + " it had no way to");
        }
        else
            Assist("jumped to spots on map " + std::to_string(_map) + " it had no walkable way to");
    }
    // far travel between places outside is what flights and portals are for. Getting out of a scenario, or into a class hall
    // with a map of its own, is not: there the way itself can be broken
    else if (InScenarioMap())
        Assist("left scenario map " + std::to_string(_map) + " by teleport");
    else if (place.Map != _map && !OpenMaps.count(place.Map))
        Assist("entered map " + std::to_string(place.Map) + " by teleport, its entrance is not tested");

    TC_LOG_INFO("server.questbot", "QUESTBOT event=travel bot=%s quest=%u entry=%u to=%u:%.1f,%.1f,%.1f", _name.c_str(), QuestId(), place.Entry, place.Map,
        place.Pos.GetPositionX(), place.Pos.GetPositionY(), place.Pos.GetPositionZ());
    _moveDest = Position();
    _jumpedTo = place.Pos;
    StandStill();
    if (!me->TeleportTo(place.Map, place.Pos.GetPositionX(), place.Pos.GetPositionY(), place.Pos.GetPositionZ() + 0.5f, me->GetOrientation()))
        return Move::Failed;
    Wait(2 * IN_MILLISECONDS);          // the grid and the phases of the new place
    return Move::Moving;
}

// where these entries spawn outside scenarios: this map first, nearest first
std::vector<Place> ArtifactBotAI::PlacesOf(std::set<uint32> const& creatures, std::set<uint32> const& objects, std::set<uint32> const& events)
{
    std::map<uint32, std::vector<Place>> found;     // per map
    auto find = [&found](PlaceKind kind, std::set<uint32> const& entries)
    {
        for (uint32 entry : entries)
        {
            auto itr = Data.World.find(std::make_pair(kind, entry));
            if (itr != Data.World.end())
                for (Place const& place : itr->second)
                    found[place.Map].push_back(place);
        }
    };
    find(PlaceKind::Creature, creatures);
    find(PlaceKind::Object, objects);
    find(PlaceKind::Event, events);

    std::vector<uint32> maps = WorldMaps;
    std::stable_partition(maps.begin(), maps.end(), [this](uint32 map) { return map == me->GetMapId(); });

    std::vector<Place> places;
    _placesCut = 0;
    for (uint32 map : maps)
    {
        std::vector<Place>& here = found[map];
        if (map == me->GetMapId())
            std::stable_sort(here.begin(), here.end(), [this](Place const& a, Place const& b) { return me->GetExactDist(a.Pos) < me->GetExactDist(b.Pos); });
        places.insert(places.end(), here.begin(), here.begin() + std::min(here.size(), MaxPlaces));
        _placesCut += uint32(here.size() - std::min(here.size(), MaxPlaces));
    }
    return places;
}
