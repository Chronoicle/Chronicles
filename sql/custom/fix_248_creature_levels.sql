-- #248: Legion dungeon creatures at uwow's level (owner decision 2026-12-20: raise the level, do not compensate through health).
-- Template level of 38 creatures raised by 1 or 2 (Halls of Valor, Eye of Azshara, Vault of the Wardens, Darkheart Thicket,
-- Court of Stars, Maw of Souls, The Arcway). Scaled non-boss creatures also get LevelScalingMax raised, because their level per
-- target is clamp(player level + delta, min, max) (Creature::GetLevelForTarget). Bosses (classification 3) use player level + 3
-- per target and the template level for health, so their scaling rows stay.
-- Normal health stays as measured for #300: the difficulty 1 HealthModifier is divided by the NpcTotalHp step of the new level.
-- Heroic, Mythic and keystone health rise with the level (+3.45 % per level). creature_difficulty_stat 2, 8 and 23 are not touched.
-- UPDATEs are guarded on the old values; the INSERT fails if a row exists. Needs a restart. Undo: undo_248_creature_levels.sql.

START TRANSACTION;

-- template levels
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 104215 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 104217 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 111, maxlevel = 111 WHERE entry = 104270 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 111, maxlevel = 111 WHERE entry = 104278 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 96512 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 99192 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 99200 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 103344 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 91784 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 91789 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 111, maxlevel = 111 WHERE entry = 91792 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 91797 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 91808 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 96028 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 94960 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95674 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95675 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95676 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95833 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 111, maxlevel = 111 WHERE entry = 96574 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 111, maxlevel = 111 WHERE entry = 97068 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 99868 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 97365 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 102375 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 105617 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 105651 AND minlevel = 111 AND maxlevel = 111;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 105915 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95885 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95886 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95887 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 95888 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 96015 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 111, maxlevel = 111 WHERE entry = 97678 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 98177 AND minlevel = 111 AND maxlevel = 111;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 98533 AND minlevel = 111 AND maxlevel = 111;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 99649 AND minlevel = 111 AND maxlevel = 111;
UPDATE creature_template SET minlevel = 111, maxlevel = 111 WHERE entry = 100364 AND minlevel = 110 AND maxlevel = 110;
UPDATE creature_template SET minlevel = 112, maxlevel = 112 WHERE entry = 102566 AND minlevel = 111 AND maxlevel = 111;

-- level scaling range of scaled non-boss creatures
UPDATE creature_template_scaling SET LevelScalingMax = 111 WHERE Entry = 104270 AND LevelScalingMax = 110;
UPDATE creature_template_scaling SET LevelScalingMax = 111 WHERE Entry = 104278 AND LevelScalingMax = 110;
UPDATE creature_template_scaling SET LevelScalingMax = 111 WHERE Entry = 91792 AND LevelScalingMax = 110;
UPDATE creature_template_scaling SET LevelScalingMax = 111 WHERE Entry = 96574 AND LevelScalingMax = 110;
UPDATE creature_template_scaling SET LevelScalingMax = 111 WHERE Entry = 97068 AND LevelScalingMax = 110;
UPDATE creature_template_scaling SET LevelScalingMax = 111 WHERE Entry = 97678 AND LevelScalingMax = 110;
UPDATE creature_template_scaling SET LevelScalingMax = 112 WHERE Entry = 98177 AND LevelScalingMax = 111;
UPDATE creature_template_scaling SET LevelScalingMax = 112 WHERE Entry = 98533 AND LevelScalingMax = 111;
UPDATE creature_template_scaling SET LevelScalingMax = 112 WHERE Entry = 99649 AND LevelScalingMax = 111;
UPDATE creature_template_scaling SET LevelScalingMax = 111 WHERE Entry = 100364 AND LevelScalingMax = 110;
UPDATE creature_template_scaling SET LevelScalingMax = 112 WHERE Entry = 102566 AND LevelScalingMax = 111;

-- Normal health unchanged at the new level
UPDATE creature_difficulty_stat SET HealthModifier = 54.1063 WHERE entry = 104215 AND difficulty = 1 AND ABS(HealthModifier - 57.904) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 57.4879 WHERE entry = 104217 AND difficulty = 1 AND ABS(HealthModifier - 61.523) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 19.9903 WHERE entry = 104270 AND difficulty = 1 AND ABS(HealthModifier - 20.68) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 19.9903 WHERE entry = 104278 AND difficulty = 1 AND ABS(HealthModifier - 20.68) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 67.6328 WHERE entry = 96512 AND difficulty = 1 AND ABS(HealthModifier - 72.38) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 75.3623 WHERE entry = 99192 AND difficulty = 1 AND ABS(HealthModifier - 80.652) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 67.6328 WHERE entry = 99200 AND difficulty = 1 AND ABS(HealthModifier - 72.38) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 67.6328 WHERE entry = 103344 AND difficulty = 1 AND ABS(HealthModifier - 72.38) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 54.1063 WHERE entry = 91784 AND difficulty = 1 AND ABS(HealthModifier - 57.904) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 67.6328 WHERE entry = 91789 AND difficulty = 1 AND ABS(HealthModifier - 72.38) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 19.9903 WHERE entry = 91792 AND difficulty = 1 AND ABS(HealthModifier - 20.68) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 71.4976 WHERE entry = 91797 AND difficulty = 1 AND ABS(HealthModifier - 76.516) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 67.6328 WHERE entry = 91808 AND difficulty = 1 AND ABS(HealthModifier - 72.38) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 347.826 WHERE entry = 96028 AND difficulty = 1 AND ABS(HealthModifier - 372.24) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 75.8841 WHERE entry = 94960 AND difficulty = 1 AND ABS(HealthModifier - 81.2104) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 63.7681 WHERE entry = 95675 AND difficulty = 1 AND ABS(HealthModifier - 68.244) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 338.1642 WHERE entry = 95676 AND difficulty = 1 AND ABS(HealthModifier - 361.9) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 67.6328 WHERE entry = 95833 AND difficulty = 1 AND ABS(HealthModifier - 72.38) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 16.9918 WHERE entry = 97068 AND difficulty = 1 AND ABS(HealthModifier - 17.578) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 86.9565 WHERE entry = 99868 AND difficulty = 1 AND ABS(HealthModifier - 93.06) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 9.1787 WHERE entry = 97365 AND difficulty = 1 AND ABS(HealthModifier - 9.823) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 7.7295 WHERE entry = 102375 AND difficulty = 1 AND ABS(HealthModifier - 8.272) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 9.6618 WHERE entry = 105617 AND difficulty = 1 AND ABS(HealthModifier - 10.34) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 15.9923 WHERE entry = 105651 AND difficulty = 1 AND ABS(HealthModifier - 16.544) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 9.6618 WHERE entry = 105915 AND difficulty = 1 AND ABS(HealthModifier - 10.34) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 56.8562 WHERE entry = 95885 AND difficulty = 1 AND ABS(HealthModifier - 60.847) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 67.6328 WHERE entry = 95886 AND difficulty = 1 AND ABS(HealthModifier - 72.38) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 57.4879 WHERE entry = 95887 AND difficulty = 1 AND ABS(HealthModifier - 61.523) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 89.1863 WHERE entry = 95888 AND difficulty = 1 AND ABS(HealthModifier - 95.4463) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 66.8896 WHERE entry = 96015 AND difficulty = 1 AND ABS(HealthModifier - 71.5846) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 15.9922 WHERE entry = 97678 AND difficulty = 1 AND ABS(HealthModifier - 16.544) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 22.0893 WHERE entry = 98177 AND difficulty = 1 AND ABS(HealthModifier - 22.8514) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 15.9923 WHERE entry = 98533 AND difficulty = 1 AND ABS(HealthModifier - 16.544) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 25.9875 WHERE entry = 99649 AND difficulty = 1 AND ABS(HealthModifier - 26.884) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 9.9952 WHERE entry = 100364 AND difficulty = 1 AND ABS(HealthModifier - 10.34) < 0.0001;
UPDATE creature_difficulty_stat SET HealthModifier = 15.9923 WHERE entry = 102566 AND difficulty = 1 AND ABS(HealthModifier - 16.544) < 0.0001;
INSERT INTO creature_difficulty_stat (entry, difficulty, dmg_multiplier, HealthModifier) VALUES
(95674, 1, 1, 42.0486),
(96574, 1, 1, 7.7332);

COMMIT;
