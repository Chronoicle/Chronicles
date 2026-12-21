-- Undo of sql/custom/fix_370_suramar_insurrection.sql (#370). None of these rows existed before the fix. Restart after.
DELETE FROM world.creature_queststarter
WHERE (id = 115736 AND quest IN (45272, 45277, 45278, 45280, 45281, 45282, 45285, 45287))
   OR (id = 97140 AND quest = 45271);

DELETE FROM world.conditions
WHERE SourceTypeOrReferenceId = 23 AND SourceGroup = 7637 AND SourceEntry = 123 AND SourceId = 0 AND ElseGroup = 3
  AND ConditionTypeOrReference = 8 AND ConditionValue1 = 43568;

UPDATE world.quest_template_addon SET PrevQuestID = 43362 WHERE ID = 43502 AND PrevQuestID = 0;
