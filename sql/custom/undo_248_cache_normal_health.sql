-- Undo of fix_248_cache_normal_health.sql: back to 3.102 (HpMulti 1.5 x 2.068).
START TRANSACTION;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 111746 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 111864 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 102325 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 103115 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 98362 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 103857 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 101549 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 102423 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 101697 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 3.102 WHERE entry = 101712 AND difficulty = 1 AND ABS(HealthModifier - 2.0681) < 0.0001;
COMMIT;
