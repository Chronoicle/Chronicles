-- Undo of fix_302_tyrannical_tooltip.sql. Clients that already cached the text keep it until they get a newer hotfix id.
START TRANSACTION;
DELETE FROM hotfixes.hotfix_data WHERE TableHash = 3269690597 AND RecordID = 9;
DELETE FROM hotfixes.keystone_affix WHERE ID = 9;
COMMIT;
