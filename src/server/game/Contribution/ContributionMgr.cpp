/*
    Created by d7561985@gmail.com
*/
#include "ContributionMgr.h"
#include "MiscPackets.h"
#include "QuestData.h"
#include "WorldStateMgr.h"

ContributionMgr& ContributionMgr::Instance()
{
    static ContributionMgr instance;
    return instance;
}

ContributionMgr::ContributionMgr()
{
    _contributionObjects.clear();
    m_nextUpdate = 0;
}

void ContributionMgr::Update(uint32 diff)
{
    if (_contributionObjects.empty())
        return;

    m_nextUpdate += diff;
    if (sWorld->getIntConfig(CONFIG_INTERVAL_SAVE) <= m_nextUpdate)
    {
        for (auto& v : _contributionObjects)
        {
            switch (v.second.State)
            {
                case ContributionData::ContributionState::CONTRIBUTION_STATE_ACTIVE:
                    v.second.CurrentLifeTimer += m_nextUpdate;
                    if (v.second.CurrentLifeTimer >= v.second.UpTimeSecs)
                        OnChangeContributionState(v.first, ContributionData::ContributionState::CONTRIBUTION_STATE_UNDERATTACK);
                    break;
                //case ContributionData::ContributionState::CONTRIBUTION_STATE_ACTIVE:
                //    v.second.CurrentUnderAtackTimer += m_nextUpdate;
                //    if (v.second.CurrentUnderAtackTimer >= v.second.DownTimeSecs)
                //        OnChangeContributionState(v.first, ContributionData::ContributionState::CONTRIBUTION_STATE_DESTROYED);
                //    break;
                default:
                    break;
            }
        }
        m_nextUpdate = 0;
    }
}

void ContributionMgr::Initialize()
{
    for (auto v : sManagedWorldStateStore)
    {
        sWorldStateMgr.AddTemplate(v->CurrentStageWorldStateID, WorldStatesData::Types::World, 0, 1 << WorldStatesData::Flags::InitialState, ContributionData::ContributionState::CONTRIBUTION_STATE_BUILDING);
        sWorldStateMgr.AddTemplate(v->ProgressWorldStateID, WorldStatesData::Types::World, 0, 1 << WorldStatesData::Flags::InitialState, 0);
        sWorldStateMgr.AddTemplate(v->OccurrencesWorldStateID, WorldStatesData::Types::World, 0, 1 << WorldStatesData::Flags::InitialState, 1);

        auto& obj = _contributionObjects[v->ID];
        obj.CurrentLifeTimer = 0;
        obj.CurrentUnderAtackTimer = 0;
        obj.UpTimeSecs = v->UpTimeSecs;
        obj.DownTimeSecs = v->DownTimeSecs;
        // Same as the CurrentStage world state template above. The building cycle (BUILDING -> ACTIVE -> UNDERATTACK ->
        // DESTROYED) is not implemented, so every building stays under construction and takes contributions.
        obj.State = ContributionData::ContributionState::CONTRIBUTION_STATE_BUILDING;
        obj.WorldStateVareables[0] = v->CurrentStageWorldStateID;
        obj.WorldStateVareables[1] = v->ProgressWorldStateID;
        obj.WorldStateVareables[2] = v->OccurrencesWorldStateID;
    }
}

void ContributionMgr::OnChangeContributionState(uint32 contribuiontID, ContributionData::ContributionState newState)
{
    auto& obj = _contributionObjects[contribuiontID];
    obj.State = newState;

    switch (newState)
    {
        case ContributionData::ContributionState::CONTRIBUTION_STATE_BUILDING:
        {
            obj.CurrentUnderAtackTimer = 0;
            obj.DownTimeSecs = 0;
            break;
        }
        case ContributionData::ContributionState::CONTRIBUTION_STATE_ACTIVE:
        {
            obj.CurrentUnderAtackTimer = 0;
            obj.DownTimeSecs = 0;
            break;
        }
        case ContributionData::ContributionState::CONTRIBUTION_STATE_UNDERATTACK:
        {
            obj.CurrentLifeTimer = 0;
            obj.DownTimeSecs = 0;
            break;
        }
        case ContributionData::ContributionState::CONTRIBUTION_STATE_DESTROYED:
        {
            obj.CurrentLifeTimer = 0;
            obj.CurrentUnderAtackTimer = 0;
            obj.UpTimeSecs = 0;
            obj.DownTimeSecs = 0;
            //player->ModifyCurrency(GetPersonalTracker(contributuinID), player->GetCurrency(GetPersonalTracker(contributuinID)) + 1);
            break;
        }
        default:
            break;
    }

    sWorldStateMgr.SetWorldState(obj.WorldStateVareables[0], 0, newState);
}

inline uint32 GetPersonalTracker(uint32 contributionID)
{
    switch (contributionID)
    {
        case ContributionData::CONTRIBUTION_MAGE_TOWER:
            return CURRENCY_TYPE_LEGIONFALL_PERSONAL_TRACKER_MAGE_TOWER;
        case ContributionData::CONTRIBUTION_COMMAND_CENTER:
            return CURRENCY_TYPE_LEGIONFALL_PERSONAL_TRACKER_COMMAND_TOWER;
        case ContributionData::CONTRIBUTION_NETHER_DISRUPTOR:
            return CURRENCY_TYPE_LEGIONFALL_PERSONAL_TRACKER_NETHER_TOWER;
        default:
            return 0;
    }
}

void ContributionMgr::Contribute(Player* player, uint32 contributionID)
{
    //@TODO correct packet to usage ContributionResult

    auto sendError = [player](UIErrors error)
    {
        WorldPackets::Misc::DisplayGameError display;
        display.Error = error;
        player->SendDirectMessage(display.Write());
    };

    // The client sends the Contribution ID (1 Mage Tower, 3 Command Center, 4 Nether Disruptor; unverified on the wire,
    // the packet field is called OrderIndex). Contribution -> ManagedWorldStateInput gives the managed world state
    // (building) and the hidden turn-in quest (46277 / 46735 / 46736): repeatable, autocomplete, takes the 100 war
    // supplies through its currency objective and gives its rewards.
    ContributionEntry const* contribution = sContributionStore.LookupEntry(contributionID);
    ManagedWorldStateInputEntry const* input = contribution ? sManagedWorldStateInputStore.LookupEntry(contribution->ManagedWorldStateInputID) : nullptr;
    Quest const* quest = input ? sQuestDataStore->GetQuestTemplate(input->QuestID) : nullptr;
    uint32 stateID = input ? uint32(input->ManagedWorldStateID) : 0;
    uint32 tracker = GetPersonalTracker(stateID);
    auto building = _contributionObjects.find(stateID);
    // ValidInputConditionID (49492-49494): Legionfall Supplies done (quest PrevQuestID), 100 supplies (CanRewardQuest)
    // and the building under construction (world state expression, not evaluated by the core: checked here)
    if (!quest || !tracker || building == _contributionObjects.end()
        || building->second.State != ContributionData::ContributionState::CONTRIBUTION_STATE_BUILDING
        || !player->CanTakeQuest(quest, false))
    {
        sendError(UIErrors::ERR_CANT_DO_THAT_RIGHT_NOW);
        return;
    }

    if (!player->HasCurrency(CURRENCY_TYPE_LEGIONFALL_WAR_SUPPLIES, 100))
    {
        sendError(UIErrors::ERR_NOT_ENOUGH_CURRENCY);
        return;
    }

    // RewardQuest takes the supplies first and drops reward items that do not fit, so check bag space before:
    // each item on its own (CanRewardQuest), then that no two reward items want the same slot.
    if (!player->CanRewardQuest(quest, 0, true))
        return;

    std::set<uint16> usedSlots;
    for (uint32 i = 0; i < QUEST_ITEM_COUNT; ++i)
    {
        if (!quest->RewardItemId[i])
            continue;

        ItemPosCountVec dest;
        if (player->CanStoreNewItem(NULL_BAG, NULL_SLOT, dest, quest->RewardItemId[i], quest->RewardItemCount[i]) != EQUIP_ERR_OK)
        {
            player->SendEquipError(EQUIP_ERR_INV_FULL, nullptr, nullptr, quest->RewardItemId[i]);
            return;
        }

        for (ItemPosCount const& pos : dest)
        {
            if (!usedSlots.insert(pos.pos).second)
            {
                player->SendEquipError(EQUIP_ERR_INV_FULL, nullptr, nullptr, quest->RewardItemId[i]);
                return;
            }
        }
    }

    player->RewardQuest(quest, 0, nullptr, false);
    // personal tracker: criteria tree 58065 of "Begin Construction" (46245) counts it
    player->ModifyCurrency(tracker, 1, false, true);

    uint32 progressWorldState = building->second.WorldStateVareables[1];
    sWorldStateMgr.SetWorldState(progressWorldState, 0, sWorldStateMgr.GetWorldStateValue(progressWorldState) + 1);

    //! ToDo: registre contributuin at worldstate mgr.
}

void ContributionMgr::ContributionGetState(Player* player, uint32 contributionID, uint32 contributionGuid)
{
    WorldPackets::Misc::ContributionResponse data;
    data.Data = 0;  //ToDo:
    data.ContributionID = contributionID;
    data.ContributionGUID = contributionGuid;
    player->SendDirectMessage(data.Write());
}
