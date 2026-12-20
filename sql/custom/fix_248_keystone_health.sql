-- #248: Mythic keystone and Mythic 0 health of Legion dungeon creatures from uwow video readings (review of the
-- legion-a and legion-b drafts, 2026-12-20). World database. Undo: undo_248_keystone_health.sql.
--
-- Keystone health = NpcTotalHp[level][class] x creature_difficulty_stat.HealthModifier (difficulty 8) x key scaling.
-- New HealthModifier = uwow level-1 health / NpcTotalHp[level][class]; uwow level-1 = video value /
-- (1.10^(key-1) x 1.20 for Fortified trash, x 1.40 for Tyrannical bosses in videos older than 2025).
-- Difficulty 23 (Mythic 0) gets the same value because it equals difficulty 8 today for every entry here.
-- Each UPDATE is guarded on the old value: a row that has changed since the 2026-12-19 export is left alone
-- (check the affected row count: 8 rows expected). dmg_multiplier is not touched. Needs a restart.
--
-- Not here: differences explained by creature level alone (the level task, chronoicle/248-creature-levels),
-- the Warlords dungeons, creatures without a difficulty 8 row (no reading belongs to one of them; see REVIEW.md).

START TRANSACTION;

-- The Arcway (1516). Advisor Vandros 98208, level 112 on both sides: uwow 2510.2M at key 29 in a Tyrannical week
-- (avendk ApMl8nktQuo, 2022/23, 3 readings; the other four bosses of that video are exactly 1.40 x ours) ->
-- level-1 124.33M, ours 92.10M (ratio 1.350, not a level step).
UPDATE creature_difficulty_stat SET HealthModifier = 111.7884 WHERE entry = 98208 AND difficulty IN (8, 23) AND ABS(HealthModifier - 82.8099) < 0.0001;

-- Darkheart Thicket (1466). Mage-class creatures (unit_class 8). uwow values equal level 112 x 0.80 of our
-- HealthModifier (Glaidalis tooltip shows Level 112; the two trash types are inferred to be 112 like him).
-- These values are right only together with the level change to 112 from the level task; at level 110 they
-- would give 6.6 percent less than uwow.
-- 96512 Archdruid Glaidalis: 1500.1M key 33 and 1363.7M key 32, Fortified (avendk cJkoc3FPssE, Q5NY1E8VWw0, 2026, 7 readings) -> 71.05M
UPDATE creature_difficulty_stat SET HealthModifier = 79.8502 WHERE entry = 96512 AND difficulty IN (8, 23) AND ABS(HealthModifier - 99.815) < 0.0001;
-- 101679 Dreadsoul Poisoner: 240.4M key 33 and 218.5M key 32, Fortified (same videos, 2 readings) -> 9.487M
UPDATE creature_difficulty_stat SET HealthModifier = 10.6626 WHERE entry = 101679 AND difficulty IN (8, 23) AND ABS(HealthModifier - 13.32) < 0.0001;
-- 99366 Taintheart Summoner: 288.4M key 33, Fortified (avendk cJkoc3FPssE, 2026, 2 readings) -> 11.38M
UPDATE creature_difficulty_stat SET HealthModifier = 12.7929 WHERE entry = 99366 AND difficulty IN (8, 23) AND ABS(HealthModifier - 15.988) < 0.0001;

COMMIT;
