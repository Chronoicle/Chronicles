-- #246 part B: Long Dark Night of the Soul (Affliction artifact trait, ArtifactPowerRank 4322-4327, 7270-7271) at 30 percent of stock. BALANCE CHANGE: owner decides
-- Issue #246. Apply once, as a MySQL admin (needs SELECT, INSERT, UPDATE, DELETE on hotfixes.* and CREATE, CREATE TEMPORARY TABLES on hotfixes).
-- The worldserver reads these tables only at startup: a restart (with the owner's OK) makes it live. No .reload.
-- Run the pre-apply SELECTs from items246/REPORT.md first and take the backup. Re-running this file changes nothing more.
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS hotfixes.bak_246_artifact_rank (
  ID INT UNSIGNED NOT NULL PRIMARY KEY,
  NewAura FLOAT NOT NULL,
  Existed TINYINT NULL,
  OldAura FLOAT NULL,
  HotfixDataId INT UNSIGNED NULL,
  UndoHotfixDataId INT UNSIGNED NULL
);
INSERT IGNORE INTO hotfixes.bak_246_artifact_rank (ID, NewAura) VALUES
(4322, 3),
(4323, 6),
(4324, 9),
(4325, 12),
(4326, 15),
(4327, 18),
(7270, 21),
(7271, 24);
UPDATE hotfixes.bak_246_artifact_rank b JOIN hotfixes.artifact_power_rank s ON s.ID = b.ID SET b.Existed = 1, b.OldAura = s.AuraPointsOverride WHERE b.Existed IS NULL;
UPDATE hotfixes.bak_246_artifact_rank SET Existed = 0 WHERE Existed IS NULL;
UPDATE hotfixes.artifact_power_rank s JOIN hotfixes.bak_246_artifact_rank b ON b.ID = s.ID SET s.AuraPointsOverride = b.NewAura WHERE b.Existed = 1;

CREATE TEMPORARY TABLE hotfixes.tmp_246_apr LIKE hotfixes.artifact_power_rank;
INSERT INTO hotfixes.tmp_246_apr (ID, SpellID, AuraPointsOverride, ItemBonusListID, RankIndex, ArtifactPowerID, VerifiedBuild) VALUES
(4322, 199214, 3, 0, 0, 923, 26972),
(4323, 199214, 6, 0, 1, 923, 26972),
(4324, 199214, 9, 0, 2, 923, 26972),
(4325, 199214, 12, 0, 3, 923, 26972),
(4326, 199214, 15, 0, 4, 923, 26972),
(4327, 199214, 18, 0, 5, 923, 26972),
(7270, 199214, 21, 0, 6, 923, 26972),
(7271, 199214, 24, 0, 7, 923, 26972);
INSERT INTO hotfixes.artifact_power_rank (ID, SpellID, AuraPointsOverride, ItemBonusListID, RankIndex, ArtifactPowerID, VerifiedBuild)
SELECT t.ID, t.SpellID, t.AuraPointsOverride, t.ItemBonusListID, t.RankIndex, t.ArtifactPowerID, t.VerifiedBuild FROM hotfixes.tmp_246_apr t JOIN hotfixes.bak_246_artifact_rank b ON b.ID = t.ID
WHERE b.Existed = 0 AND NOT EXISTS (SELECT 1 FROM hotfixes.artifact_power_rank x WHERE x.ID = t.ID);
DROP TEMPORARY TABLE hotfixes.tmp_246_apr;

SET @base := (SELECT IFNULL(MAX(Id), 0) FROM hotfixes.hotfix_data);
UPDATE hotfixes.bak_246_artifact_rank b JOIN (SELECT ID, ROW_NUMBER() OVER (ORDER BY ID) AS rn FROM hotfixes.bak_246_artifact_rank WHERE HotfixDataId IS NULL) r ON r.ID = b.ID
SET b.HotfixDataId = @base + r.rn;
INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordID, Timestamp, Deleted)
SELECT HotfixDataId, 367248955, ID, 0, 0 FROM hotfixes.bak_246_artifact_rank
WHERE HotfixDataId > @base AND NOT EXISTS (SELECT 1 FROM hotfixes.hotfix_data h WHERE h.Id = hotfixes.bak_246_artifact_rank.HotfixDataId AND h.TableHash = 367248955);
