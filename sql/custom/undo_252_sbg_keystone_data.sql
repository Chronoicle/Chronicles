-- undo_252_sbg_keystone_data.sql: removes exactly the rows fix_252_sbg_keystone_data.sql added (the live DB had none of them on 2026-12-19,
-- so deleting restores the previous state). Safe to run twice.
-- Clients that already received the Flags 4 / timer rows keep them in their local hotfix cache until they get a new hotfix Id for the record;
-- after the undo the SERVER state is stock again. Apply the undo before the keys are in circulation, or add Deleted/new hotfix_data rows if needed.
START TRANSACTION;
DELETE FROM scenario_data WHERE ScenarioID = 428 AND MapID = 1176 AND DifficultyID = 8;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344524 AND TableHash = 3307607650 AND RecordID = 165;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344525 AND TableHash = 3495043882 AND RecordID = 428;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344526 AND TableHash = 169580994 AND RecordID = 35403;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344527 AND TableHash = 169580994 AND RecordID = 35404;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344528 AND TableHash = 169580994 AND RecordID = 39362;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344529 AND TableHash = 169580994 AND RecordID = 39363;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344530 AND TableHash = 169580994 AND RecordID = 39364;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344531 AND TableHash = 169580994 AND RecordID = 39365;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344532 AND TableHash = 169580994 AND RecordID = 39366;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344533 AND TableHash = 169580994 AND RecordID = 39368;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344534 AND TableHash = 169580994 AND RecordID = 39369;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344535 AND TableHash = 169580994 AND RecordID = 39370;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344536 AND TableHash = 169580994 AND RecordID = 39371;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344537 AND TableHash = 169580994 AND RecordID = 66026;
DELETE FROM hotfixes.hotfix_data WHERE Id = 2344538 AND TableHash = 2826591161 AND RecordID = 40006;
DELETE FROM hotfixes.criteria WHERE ID IN (40006);
DELETE FROM hotfixes.criteria_tree WHERE ID IN (35403, 35404, 39362, 39363, 39364, 39365, 39366, 39368, 39369, 39370, 39371, 66026);
DELETE FROM hotfixes.scenario WHERE ID IN (428);
DELETE FROM hotfixes.map_challenge_mode WHERE ID IN (165);
COMMIT;
