-- undo_252_everbloom_keystone_data.sql: removes exactly the rows fix_252_everbloom_keystone_data.sql added (the live DB had none of them on 2026-12-19,
-- so deleting restores the previous state). Safe to run twice.
-- Clients that already received the Flags 4 / timer rows keep them in their local hotfix cache until they get a new hotfix Id for the record;
-- after the undo the SERVER state is stock again. Apply the undo before the keys are in circulation, or add Deleted/new hotfix_data rows if needed.
START TRANSACTION;
DELETE FROM scenario_data WHERE ScenarioID = 430 AND MapID = 1279 AND DifficultyID = 8;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344539 AND TableHash = 3307607650 AND RecordID = 168;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344540 AND TableHash = 3495043882 AND RecordID = 430;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344541 AND TableHash = 169580994 AND RecordID = 35410;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344542 AND TableHash = 169580994 AND RecordID = 35411;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344543 AND TableHash = 169580994 AND RecordID = 35412;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344544 AND TableHash = 169580994 AND RecordID = 40311;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344545 AND TableHash = 169580994 AND RecordID = 40312;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344546 AND TableHash = 169580994 AND RecordID = 40313;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344547 AND TableHash = 169580994 AND RecordID = 40314;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344548 AND TableHash = 169580994 AND RecordID = 40315;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344549 AND TableHash = 169580994 AND RecordID = 40316;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344550 AND TableHash = 169580994 AND RecordID = 40317;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344551 AND TableHash = 169580994 AND RecordID = 40318;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344552 AND TableHash = 169580994 AND RecordID = 40319;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344553 AND TableHash = 169580994 AND RecordID = 40322;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344554 AND TableHash = 169580994 AND RecordID = 66002;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344555 AND TableHash = 169580994 AND RecordID = 66003;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344556 AND TableHash = 2826591161 AND RecordID = 26558;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344557 AND TableHash = 2826591161 AND RecordID = 43000;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344558 AND TableHash = 2826591161 AND RecordID = 43001;
DELETE FROM hotfixes.criteria WHERE ID IN (26558, 43000, 43001);
DELETE FROM hotfixes.criteria_tree WHERE ID IN (35410, 35411, 35412, 40311, 40312, 40313, 40314, 40315, 40316, 40317, 40318, 40319, 40322, 66002, 66003);
DELETE FROM hotfixes.scenario WHERE ID IN (430);
DELETE FROM hotfixes.map_challenge_mode WHERE ID IN (168);
COMMIT;
