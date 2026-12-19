-- #302: the client's tooltip for the Tyrannical affix says 30 percent, as the server now applies (uwow's text).
-- Overlay row for KeystoneAffix 9 (Name and icon as in the stock 26972 client) and one hotfix_data row so clients fetch it.
-- Needs the worldserver build that loads the KeystoneAffix store (same pull request) and a restart. Fails if the row exists.
START TRANSACTION;
INSERT INTO hotfixes.keystone_affix (ID, Name, Description, Filedataid, VerifiedBuild) VALUES
(9, 'Tyrannical', 'Bosses have 30% more health. Bosses and their minions inflict up to 15% increased damage.', 236401, 26972);
SET @id := (SELECT IFNULL(MAX(Id), 0) + 1 FROM hotfixes.hotfix_data);
INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordID, Timestamp, Deleted) VALUES (@id, 3269690597, 9, 0, 0);
COMMIT;
