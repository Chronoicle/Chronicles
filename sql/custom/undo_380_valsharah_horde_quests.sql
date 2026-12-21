-- #380: undo of sql/custom/fix_380_valsharah_horde_quests.sql.
-- Needs a worldserver restart (quests and conditions are read at startup).

UPDATE world.quest_template_addon SET NextQuestID = 0 WHERE ID = 41890 AND NextQuestID = 43576;
UPDATE world.quest_template_addon SET NextQuestID = 0 WHERE ID = 38675 AND NextQuestID = 38684;

UPDATE world.quest_template_addon SET PrevQuestID = 41724 WHERE ID = 43702 AND PrevQuestID = 0;
DELETE FROM world.conditions
WHERE SourceTypeOrReferenceId = 19 AND SourceGroup = 0 AND SourceEntry = 43702 AND SourceId = 0
  AND ConditionTypeOrReference = 8 AND Comment = '#380 Softening the Target: Heart of the Nightmare rewarded';
