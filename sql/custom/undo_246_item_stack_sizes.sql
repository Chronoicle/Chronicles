-- undo #246 part A: item stack sizes back to the previous state
-- Issue #246. Apply once, as a MySQL admin (needs SELECT, INSERT, UPDATE, DELETE on hotfixes.* and CREATE, CREATE TEMPORARY TABLES on hotfixes).
-- The worldserver reads these tables only at startup: a restart (with the owner's OK) makes it live. No .reload.
-- Run the pre-apply SELECTs from items246/REPORT.md first and take the backup. Re-running this file changes nothing more.
SET NAMES utf8mb4;

-- Needs the backup table hotfixes.bak_246_item_stack written by fix_246_item_stack_sizes.sql.
-- Server tables go back exactly: overlapped rows get their old Stackable, rows the fix inserted are deleted, the fix's hotfix_data rows are removed.
-- Clients that already cached the new values need fresh hotfix Ids to drop them, so one new hotfix_data row per item is added (UndoHotfixDataId).
UPDATE hotfixes.item_sparse s JOIN hotfixes.bak_246_item_stack b ON b.ID = s.ID SET s.Stackable = b.OldStackable WHERE b.Existed = 1;
DELETE s FROM hotfixes.item_sparse s JOIN hotfixes.bak_246_item_stack b ON b.ID = s.ID WHERE b.Existed = 0;

DELETE h FROM hotfixes.hotfix_data h JOIN hotfixes.bak_246_item_stack b ON h.Id = b.HotfixDataId AND h.TableHash = 2442913102 AND h.RecordID = b.ID;

SET @base := (SELECT IFNULL(MAX(Id), 0) FROM hotfixes.hotfix_data);
UPDATE hotfixes.bak_246_item_stack b JOIN (SELECT ID, ROW_NUMBER() OVER (ORDER BY ID) AS rn FROM hotfixes.bak_246_item_stack WHERE UndoHotfixDataId IS NULL) r ON r.ID = b.ID
SET b.UndoHotfixDataId = @base + r.rn;
INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordID, Timestamp, Deleted)
SELECT UndoHotfixDataId, 2442913102, ID, 0, 0 FROM hotfixes.bak_246_item_stack
WHERE UndoHotfixDataId > @base AND NOT EXISTS (SELECT 1 FROM hotfixes.hotfix_data h WHERE h.Id = hotfixes.bak_246_item_stack.UndoHotfixDataId AND h.TableHash = 2442913102);

-- The backup table stays (the realm users cannot DROP). Emptied so a later fix run starts from the then-current state.
DELETE FROM hotfixes.bak_246_item_stack;
-- As admin, optionally: DROP TABLE hotfixes.bak_246_item_stack;
