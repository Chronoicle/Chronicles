-- #248, #300: Normal difficulty health of 10 non-elite creatures as uwow sends it.
-- fix_300_normal_health.sql set HealthModifier = our HpMulti (1.5) x 2.068 = 3.102. uwow's creature cache sends HpMulti 1.0 for 21
-- of them and 2.0 for 3. Two creatures measured on uwow (92387, 92473, sent 1.0) have factor 2.0681, so the real health follows the
-- sent value: new HealthModifier = sent value x 2.0681 (2.0681 or 4.1362). Creature.cpp:352 uses HealthModifier when a row exists.
-- Not changed: 14 rows on maps or spawn masks without a Normal difficulty (114625, 115013, 115101, 115103, 115105, 115113, 115489, 115743,
-- 115789, 121695, 123008, 123744, 125857, 98806; the row is never read there), 39 more difficulty 1 rows with 3.102 that are not in the cache (no value to compare), creature_template_wdb.HpMulti,
-- Vileshard Crawler 96247 (row 10.3405 already equals 5.0 x 2.068), 92387 and 92473 (already 2.0681).
-- Each UPDATE tests the old value. Needs a worldserver restart. Undo: undo_248_cache_normal_health.sql.
START TRANSACTION;
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 111746 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 111864 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 102325 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 103115 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 98362 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 103857 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 101549 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 102423 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 101697 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
UPDATE creature_difficulty_stat SET HealthModifier = 2.0681 WHERE entry = 101712 AND difficulty = 1 AND ABS(HealthModifier - 3.102) < 0.0001;  -- uwow sends HpMulti 1
COMMIT;
