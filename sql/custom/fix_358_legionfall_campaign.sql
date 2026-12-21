-- #358 (owner approved 2026-12-21): Broken Shore / Legionfall campaign (7.2) could not be finished.
-- Goes with the ContributionMgr::Contribute change on the same branch (Construction Table 119305); deploy both
-- together. Undo: sql/custom/undo_358_legionfall_campaign.sql. Live after a worldserver restart.
-- Every statement is guarded on the old values, so a second run changes nothing.

-- F1: Seeking Lost Knowledge (47067) was made obsolete in 7.3.0 (wowhead: "marked obsolete by Blizzard and cannot be
-- obtained or completed"), but Legionfall Supplies (46286) and Aalgen Point (46832) still had it as PrevQuestID.
-- In 7.3.5 both follow Assault on Broken Shore (46734). 47067 needs Artifact Knowledge >= 25 and its kill credit
-- 121158 has no spawn, so it is also taken off Khadgar (116302). Its 12 follow-ups "Delivering Lost Knowledge"
-- (46809, 47069-47079) are obsolete too and keep 47067 as their predecessor, so they stay out of reach.
UPDATE world.quest_template_addon SET PrevQuestID = 46734 WHERE ID IN (46286, 46832) AND PrevQuestID = 47067;
DELETE FROM world.creature_queststarter WHERE id = 116302 AND quest = 47067;

-- F2: the Construction Table turns in the hidden quests of ManagedWorldStateInput.db2 (46277 Mage Tower, 46735 Command
-- Center, 46736 Nether Disruptor). They must be repeatable (one turn-in per 100 war supplies) and, like their
-- PlayerCondition 49492-49494, need Legionfall Supplies (46286) done.
UPDATE world.quest_template_addon SET PrevQuestID = 46286, SpecialFlags = SpecialFlags | 1
WHERE ID IN (46277, 46735, 46736) AND PrevQuestID = 0 AND SpecialFlags & 1 = 0;

-- F2: Commander Chambers' (120183) stand-in contribution options 4-6 go: the table does it now. They also cost
-- 200 supplies for one credit (the tracker step's currency >= 100 condition is checked after the -100) and showed
-- the innkeeper icon. Options removed, their gossip-select SmartAI rows off with SMART_EVENT_FLAG_DEBUG_ONLY (0x80).
DELETE FROM world.gossip_menu_option WHERE MenuID = 120183 AND OptionID IN (4, 5, 6) AND OptionText LIKE '%: Contribute 100 war supplies.';
UPDATE world.smart_scripts SET event_flags = event_flags | 0x80
WHERE entryorguid = 120183 AND source_type = 0 AND id IN (3, 5, 7) AND event_type = 62 AND event_param1 = 120183
  AND action_type = 215 AND action_param1 = 1342 AND event_flags = 0;

-- 7.3.0 values (warcraft.wiki.gg patch notes, wowhead): Mark of the Sentinax (47139) 100 -> 50 marks,
-- Relieved of Their Valuables (46769) 10 -> 3 Hidden Wyrmtongue Caches (credit 120317 from spell 239916).
UPDATE world.quest_objectives SET Amount = 50 WHERE ID = 290021 AND QuestID = 47139 AND ObjectID = 147582 AND Amount = 100;
UPDATE world.quest_objectives SET Amount = 3 WHERE ID = 289574 AND QuestID = 46769 AND ObjectID = 120317 AND Amount = 10;
