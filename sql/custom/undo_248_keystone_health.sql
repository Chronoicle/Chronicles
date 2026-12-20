-- Undo of fix_248_keystone_health.sql: puts back the HealthModifier values of the 2026-12-19 export for
-- difficulty 8 and 23. Guarded on the values the fix wrote (8 rows expected). World database. Needs a restart.

START TRANSACTION;

-- The Arcway (1516)
UPDATE creature_difficulty_stat SET HealthModifier = 82.8099 WHERE entry = 98208 AND difficulty IN (8, 23) AND ABS(HealthModifier - 111.7884) < 0.0001;

-- Darkheart Thicket (1466)
UPDATE creature_difficulty_stat SET HealthModifier = 99.815 WHERE entry = 96512 AND difficulty IN (8, 23) AND ABS(HealthModifier - 79.8502) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 13.32 WHERE entry = 101679 AND difficulty IN (8, 23) AND ABS(HealthModifier - 11.4107) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 15.988 WHERE entry = 99366 AND difficulty IN (8, 23) AND ABS(HealthModifier - 13.6875) < 0.0001;

COMMIT;
