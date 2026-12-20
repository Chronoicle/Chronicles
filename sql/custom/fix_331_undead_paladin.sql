-- #331: Undead (race 5) can be created as Paladin (class 2). Owner request, 2026-12-20.
-- Needs the worldserver build that loads the CharBaseInfo store (same branch, DB2Stores.cpp) and a restart.
-- Before applying, check that nothing exists yet for race 5 class 2 (all counts 0, except stats: 11 rows, levels 100-110,
-- already on the realm on 2026-12-20 and left untouched), because the undo deletes the rows this fix adds:
--   SELECT 'pci', COUNT(*) FROM world.playercreateinfo WHERE race = 5 AND class = 2
--   UNION ALL SELECT 'stats 1-99', COUNT(*) FROM world.player_levelstats WHERE race = 5 AND class = 2 AND level <= 99
--   UNION ALL SELECT 'action', COUNT(*) FROM world.playercreateinfo_action WHERE race = 5 AND class = 2
--   UNION ALL SELECT 'item', COUNT(*) FROM world.playercreateinfo_item WHERE race = 5 AND class = 2
--   UNION ALL SELECT 'spell', COUNT(*) FROM world.playercreateinfo_spell_custom WHERE race = 5 AND class = 2
--   UNION ALL SELECT 'cbi', COUNT(*) FROM hotfixes.char_base_info WHERE ID = 600 OR (RaceID = 5 AND ClassID = 2)
--   UNION ALL SELECT 'hotfix_data', COUNT(*) FROM hotfixes.hotfix_data WHERE TableHash = 812099832 AND RecordID = 600;
-- Also check the donors: exactly 1 start row for 5/1, and 99 levels in the stats join of step 3:
--   SELECT COUNT(*) FROM world.playercreateinfo WHERE race = 5 AND class = 1;
--   SELECT COUNT(DISTINCT p.level) FROM world.player_levelstats p
--     JOIN world.player_levelstats u ON u.race = 5 AND u.class = 1 AND u.level = p.level
--     JOIN world.player_levelstats b ON b.race = 10 AND b.class = 1 AND b.level = p.level
--     WHERE p.race = 10 AND p.class = 2 AND p.level <= 99;
-- After applying: 110 levels with str > 0 for 5/2:
--   SELECT COUNT(DISTINCT level), MIN(str) FROM world.player_levelstats WHERE race = 5 AND class = 2;
-- Stop at the first error (mysql without -f): the statements are one transaction.
-- Undo: undo_331_undead_paladin.sql.

START TRANSACTION;

-- 1. Client: the character creation screen takes allowed race/class pairs from CharBaseInfo.db2. Stock 26972 has
--    149 rows, IDs 1..225, none for 5/2. ID 600 is free in the stock file and in the retail CharBaseInfo hotfixes
--    seen in a 7.3.5 client cache (226-232, 358-367, 389-416, 738-742, 1001-1009, 13001-13011).
--    TableHash 812099832 = 0x3067A8F8, the table hash in the stock CharBaseInfo.db2 header.
INSERT INTO hotfixes.char_base_info (ID, RaceID, ClassID) VALUES (600, 5, 2);
SET @id := (SELECT IFNULL(MAX(Id), 0) + 1 FROM hotfixes.hotfix_data);
INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordID, Timestamp, Deleted) VALUES (@id, 812099832, 600, 0, 0);

-- 2. Start position: the same as every other Undead class (Deathknell), copied from the Undead Warrior.
INSERT INTO world.playercreateinfo (race, class, map, zone, position_x, position_y, position_z, orientation)
SELECT 5, 2, map, zone, position_x, position_y, position_z, orientation FROM world.playercreateinfo WHERE race = 5 AND class = 1;

-- 3. Base stats per level. Without them the worldserver stops at start-up ("does not have stats data for base lvl").
--    Blood Elf Paladin stats plus the Undead minus Blood Elf racial difference, taken from the Warrior of both races
--    (both exist at every level). Same rule the stock table follows: class base + racial modifier.
--    Only levels 1-99: the realm already has 5/2 rows for levels 100-110 (they are kept as they are).
--    CAST: the columns are unsigned; unsigned arithmetic going below 0 fails in strict mode.
INSERT INTO world.player_levelstats (race, class, level, str, agi, sta, inte, spi)
SELECT 5, 2, p.level,
       GREATEST(0, CAST(p.str AS SIGNED) + CAST(u.str AS SIGNED) - CAST(b.str AS SIGNED)),
       GREATEST(0, CAST(p.agi AS SIGNED) + CAST(u.agi AS SIGNED) - CAST(b.agi AS SIGNED)),
       GREATEST(0, CAST(p.sta AS SIGNED) + CAST(u.sta AS SIGNED) - CAST(b.sta AS SIGNED)),
       GREATEST(0, CAST(p.inte AS SIGNED) + CAST(u.inte AS SIGNED) - CAST(b.inte AS SIGNED)),
       GREATEST(0, CAST(p.spi AS SIGNED) + CAST(u.spi AS SIGNED) - CAST(b.spi AS SIGNED))
FROM world.player_levelstats p
JOIN world.player_levelstats u ON u.race = 5  AND u.class = 1 AND u.level = p.level
JOIN world.player_levelstats b ON b.race = 10 AND b.class = 1 AND b.level = p.level
WHERE p.race = 10 AND p.class = 2 AND p.level <= 99;

-- 4. Action bar: the Blood Elf Paladin's, with Arcane Torrent (any class version) replaced by Will of the Forsaken (7744).
INSERT INTO world.playercreateinfo_action (race, class, button, action, type)
SELECT 5, 2, button,
       CASE WHEN type = 0 AND action IN (28730, 25046, 50613, 69179, 80483, 129597, 155145, 202719, 232633) THEN 7744 ELSE action END,
       type
FROM world.playercreateinfo_action WHERE race = 10 AND class = 2;

-- 5. Start gear. CharStartOutfit.db2 has no row for 5/2, so the core gives nothing from it; these rows are equipped
--    by Player::Create the same way. Items of the stock Undead Warrior outfit (CharStartOutfit 30/58): plate chest
--    58231, plate legs 39, plate feet 40, two-hand sword 49778, Hearthstone 6948. Same armour and weapon types as the
--    Blood Elf Paladin outfit (343/344: plate 58237, 24145, 24146, two-hand sword 23346).
INSERT INTO world.playercreateinfo_item (race, class, itemid, amount, BonusListID) VALUES
(5, 2, 58231, 1, ''),
(5, 2, 39, 1, ''),
(5, 2, 40, 1, ''),
(5, 2, 49778, 1, ''),
(5, 2, 6948, 1, '');

-- 6. Custom start spells: the Blood Elf Paladin's rows that are Paladin-only (a spell the Blood Elf's other classes
--    also get is a racial and is left out). Inserts nothing if there are none.
INSERT INTO world.playercreateinfo_spell_custom (race, class, spell)
SELECT 5, 2, s.spell FROM world.playercreateinfo_spell_custom s
WHERE s.race = 10 AND s.class = 2
  AND s.spell NOT IN (SELECT o.spell FROM (SELECT spell FROM world.playercreateinfo_spell_custom WHERE race = 10 AND class <> 2) o);

COMMIT;
