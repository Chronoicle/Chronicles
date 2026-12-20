-- Undo of fix_331_undead_paladin.sql. Before the fix there were no rows for race 5 class 2 (except player_levelstats
-- levels 100-110, which the fix does not touch) (checked by the query at
-- the top of the fix), so deleting them restores the old state. Characters already created as Undead Paladin must be
-- deleted or changed first, or the worldserver refuses their login (no playercreateinfo).
-- The core change (LOAD_DB2(sCharBaseInfoStore)) may stay: with an empty char_base_info it changes nothing.
START TRANSACTION;
DELETE FROM hotfixes.hotfix_data WHERE TableHash = 812099832 AND RecordID = 600 AND Deleted = 0; -- only the row the fix added (none existed before)
DELETE FROM hotfixes.char_base_info WHERE ID = 600;
DELETE FROM world.playercreateinfo WHERE race = 5 AND class = 2;
DELETE FROM world.player_levelstats WHERE race = 5 AND class = 2 AND level <= 99; -- levels 100-110 existed before the fix
DELETE FROM world.playercreateinfo_action WHERE race = 5 AND class = 2;
DELETE FROM world.playercreateinfo_item WHERE race = 5 AND class = 2;
DELETE FROM world.playercreateinfo_spell_custom WHERE race = 5 AND class = 2;
COMMIT;
