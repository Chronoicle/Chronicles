-- #380: Val'sharah, three all-race quests had only an Alliance-only quest as prerequisite, so Horde was never offered them.
-- Needs a worldserver restart (quests and conditions are read at startup).
-- Undo: sql/custom/undo_380_valsharah_horde_quests.sql. Every statement is guarded on the old values: a second run changes nothing.
-- The core accepts any one rewarded quest out of PrevQuestID and the NextQuestID links that point at a quest
-- (QuestData.cpp LoadQuests, Player::SatisfyQuestPreviousQuest). Alliance keeps its old prerequisites.

-- Regroup at the Refuge 43576: after 41708 (Alliance, unchanged) or 41890 (Horde), both Dark Side of the Moon.
UPDATE world.quest_template_addon SET NextQuestID = 43576 WHERE ID = 41890 AND NextQuestID = 0;

-- Reading the Leaves 38684: after 41724 (Alliance, unchanged) or 38675 (Horde), both Heart of the Nightmare.
UPDATE world.quest_template_addon SET NextQuestID = 38684 WHERE ID = 38675 AND NextQuestID = 0;

-- Softening the Target 43702: same pair, but 38675 has only one NextQuestID, so this one uses two alternative
-- conditions (source 19 quest accept, type 8 quest rewarded, one ElseGroup each) instead of PrevQuestID.
INSERT INTO world.conditions (SourceTypeOrReferenceId, SourceGroup, SourceEntry, SourceId, ElseGroup, ConditionTypeOrReference,
  ConditionTarget, ConditionValue1, ConditionValue2, ConditionValue3, NegativeCondition, ErrorTextId, ScriptName, Comment)
SELECT 19, 0, 43702, 0, n.g, 8, 0, n.q, 0, 0, 0, 0, '', '#380 Softening the Target: Heart of the Nightmare rewarded'
FROM (SELECT 0 AS g, 41724 AS q UNION ALL SELECT 1, 38675) n
JOIN world.quest_template_addon a ON a.ID = 43702 AND a.PrevQuestID = 41724;

UPDATE world.quest_template_addon SET PrevQuestID = 0 WHERE ID = 43702 AND PrevQuestID = 41724;
