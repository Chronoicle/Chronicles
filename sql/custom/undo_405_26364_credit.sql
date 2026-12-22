-- Undo for fix_405_26364_credit.sql
DELETE FROM world.smart_scripts WHERE entryorguid = 42849 AND source_type = 0 AND id = 1 AND link = 0 AND action_type = 15 AND action_param1 = 26364;
UPDATE world.smart_scripts SET link = 0 WHERE entryorguid = 42849 AND source_type = 0 AND id = 0 AND link = 1;
UPDATE world.quest_template_addon SET SpecialFlags = 0 WHERE ID = 26364 AND SpecialFlags = 2;
