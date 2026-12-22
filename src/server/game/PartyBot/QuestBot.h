/*
 * The quest-test bot's AI (QuestBot.cpp), and what the artifact-questline bot (ArtifactBot.cpp) shares with it.
 */
#ifndef QUESTBOT_H
#define QUESTBOT_H

#include "PartyBot.h"
#include <functional>
#include <map>
#include <set>

class Quest;
class Item;
struct QuestObjective;

class QuestBotAI : public PartyBotAI
{
public:
    QuestBotAI(Player* bot, ObjectGuid gmGuid, uint8 maxLevel) : PartyBotAI(bot, gmGuid, 0), _maxLevel(maxLevel), _name(bot->GetName()) { }
    ~QuestBotAI() override;

    void UpdateAI(uint32 diff) override;

protected:                              // the artifact-questline bot (ArtifactBotAI) walks, fights, clicks and loots the same way
    enum Result { RESULT_DONE, RESULT_STUCK, RESULT_UNSUPPORTED, RESULT_NOT_OFFERED, MAX_RESULT };

    struct Spawn
    {
        uint32 Entry;
        bool GO;
        uint32 Zone;
        Position Pos;
    };

    static float constexpr SearchRange  = 50.0f;            // live creatures and objects
    static float constexpr InteractDist = 4.0f;             // center distance for quest givers, objects, loot
    static uint32 constexpr IgnoreMs    = 60 * IN_MILLISECONDS;     // given-up targets, used objects, looted corpses

    enum class Step { Start, Pick, Giver, Objective, Ender };
    enum class Move { Arrived, Moving, Failed };

    static std::vector<Quest const*> StartedBy(Spawn const& spawn);     // the quests this creature or object spawn starts
    bool Tick(uint32 diff);             // the timers; true when a step is due
    virtual bool MayFight(Unit* /*target*/) const { return true; }
    virtual void LootedDirectly(uint32 /*object*/) { }     // an object's loot was taken without its opening spell
    bool FightOrLoot();                 // a fight, a rest or the bot's quest loot: true while it is busy with that
    bool Progressed();                  // a counter of the quest's objectives went up since the last look
    int32 OpenObjective() const;        // the first objective the quest still needs; -1: none
    bool AcceptFrom(WorldObject* giver);
    void RequestReward(Object* ender);
    void EndRun(std::string const& reason);

    void Start();
    void Pick();
    void TakeQuest(Quest const* quest, Spawn const* giver);
    void GoToGiver();
    void WorkObjective();
    bool SetupObjective(QuestObjective const& objective);
    void Hunt(QuestObjective const& objective);
    void TurnIn();
    void EndQuest(Result result, std::string const& detail);
    void Finish(std::string const& reason);
    std::string State() const;
    std::string WhyNotTaken(Quest const* quest, std::string const& runEnd);
    bool ForOtherCharacter(Quest const* quest, uint8 depth);

    Move MoveTo(Position const& pos, float dist);
    std::string MoveFailed() const { return _noPath ? "no path to the " : "not getting closer for 15 s to the "; }
    void Fight(Unit* target);
    bool CastStarter(Unit* target);     // target null: out of combat
    bool CanPay(SpellInfo const* info) const;
    void CastFailed(uint32 spell, SpellCastResult result);
    void UseObject(GameObject* go);
    Item* QuestItem(SpellInfo const*& spell) const;
    bool UseItem(WorldObject* target);
    void TakeQuestLoot(ObjectGuid guid, Loot* loot);
    uint32 RewardChoice() const;
    bool IsObjectiveItem(uint32 itemId) const;
    Creature* NearestCreature(std::function<bool(Creature*)> const& pred, float range = SearchRange) const;
    GameObject* NearestObject(std::function<bool(GameObject*)> const& pred, float range = SearchRange) const;
    bool Ignored(ObjectGuid guid) const { auto itr = _ignore.find(guid); return itr != _ignore.end() && itr->second > _runMs; }
    void Ignore(ObjectGuid guid) { _ignore[guid] = _runMs + IgnoreMs; }
    uint32 QuestId() const { return _quest ? _quest->GetQuestId() : 0; }

    uint8 _maxLevel;
    std::string _name;
    bool _finished = false;
    Step _step = Step::Start;
    uint32 _elapsed = 0;
    uint32 _tick = 0;
    uint32 _runMs = 0;
    uint32 _questMs = 0;
    uint32 _objectiveMs = 0;            // since the last objective progress
    uint32 _startZone = 0;
    uint32 _startMap = 0;
    Position _startPos;
    std::vector<Spawn> _spawns;        // creatures and objects around the start (world DB, read once)
    std::set<uint32> _tried;            // quests with a result: one try each
    uint32 _counts[MAX_RESULT] = { };
    std::map<ObjectGuid, uint32> _ignore;   // guid -> until (_runMs)

    // the current quest
    Quest const* _quest = nullptr;
    Spawn _giver = { };
    int32 _objective = -1;              // index in the quest's objectives
    int32 _progress = 0;                // sum of the objective counters
    std::set<uint32> _killEntries;      // creatures to kill for the objective
    std::set<uint32> _useEntries;       // objects to use / open for the objective
    std::set<uint32> _itemEntries;      // creatures to use the quest item on (its spell's target conditions)
    std::vector<Position> _points;      // where to look when nothing is in range
    uint32 _pointIndex = 0;
    uint8 _turnInTries = 0;

    Position _moveDest;
    float _moveBest = 0.0f;
    uint32 _moveMs = 0;
    bool _noPath = false;                   // the last failed MoveTo: no navmesh path (else not getting closer for 15 s)
    ObjectGuid _fightGuid;
    uint64 _fightHealth = 0;
    uint32 _fightMs = 0;
    bool _resting = false;
    std::map<uint32, uint32> _castFails;    // spell -> failures that are not the moment's (range, power, cooldown)
};

#endif
