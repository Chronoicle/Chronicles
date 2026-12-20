-- undo #246 part B: artifact power rank values back to the previous state
-- Issue #246. Apply once, as a MySQL admin (needs SELECT, INSERT, UPDATE, DELETE on hotfixes.* and CREATE, CREATE TEMPORARY TABLES on hotfixes).
-- The worldserver reads these tables only at startup: a restart (with the owner's OK) makes it live. No .reload.
-- Run the pre-apply SELECTs from items246/REPORT.md first and take the backup. Re-running this file changes nothing more.
SET NAMES utf8mb4;

UPDATE hotfixes.artifact_power_rank s JOIN hotfixes.bak_246_artifact_rank b ON b.ID = s.ID SET s.AuraPointsOverride = b.OldAura WHERE b.Existed = 1;
DELETE s FROM hotfixes.artifact_power_rank s JOIN hotfixes.bak_246_artifact_rank b ON b.ID = s.ID WHERE b.Existed = 0;
DELETE h FROM hotfixes.hotfix_data h JOIN hotfixes.bak_246_artifact_rank b ON h.Id = b.HotfixDataId AND h.TableHash = 367248955 AND h.RecordID = b.ID;

SET @base := (SELECT IFNULL(MAX(Id), 0) FROM hotfixes.hotfix_data);
UPDATE hotfixes.bak_246_artifact_rank b JOIN (SELECT ID, ROW_NUMBER() OVER (ORDER BY ID) AS rn FROM hotfixes.bak_246_artifact_rank WHERE UndoHotfixDataId IS NULL) r ON r.ID = b.ID
SET b.UndoHotfixDataId = @base + r.rn;
INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordID, Timestamp, Deleted)
SELECT UndoHotfixDataId, 367248955, ID, 0, 0 FROM hotfixes.bak_246_artifact_rank
WHERE UndoHotfixDataId > @base AND NOT EXISTS (SELECT 1 FROM hotfixes.hotfix_data h WHERE h.Id = hotfixes.bak_246_artifact_rank.UndoHotfixDataId AND h.TableHash = 367248955);
DELETE FROM hotfixes.bak_246_artifact_rank;
-- As admin, optionally: DROP TABLE hotfixes.bak_246_artifact_rank;
