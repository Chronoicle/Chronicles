-- Undo fix_raid_quest_items_360.sql (Refs #360): back to the rows of the 2026-12-21 05:20 backup.
DELETE FROM world.creature_queststarter WHERE id = 119723 AND quest IN (47725, 47726, 47727);

DELETE FROM world.creature_loot_template WHERE Entry = 118289 AND Item IN (151248, 151249, 151250) AND Chance = 100 AND QuestRequired = 1 AND LootMode IN (1, 2, 4);

UPDATE world.creature_loot_template SET LootMode = 0, Chance = 100 WHERE Entry = 124158 AND Item = 152902 AND LootMode = 1 AND Chance = 100;
UPDATE world.creature_loot_template SET LootMode = 0, Chance = 100 WHERE Entry = 124158 AND Item = 152906 AND LootMode = 2 AND Chance = 100;
UPDATE world.creature_loot_template SET LootMode = 0, Chance = 10 WHERE Entry = 124158 AND Item = 152907 AND LootMode = 4 AND Chance = 100;
UPDATE world.creature_loot_template SET LootMode = 0, Chance = 93.296 WHERE Entry = 121975 AND Item = 152908 AND LootMode = 1 AND Chance = 100;
UPDATE world.creature_loot_template SET LootMode = 0, Chance = 60.5955 WHERE Entry = 121975 AND Item = 152909 AND LootMode = 2 AND Chance = 100;
UPDATE world.creature_loot_template SET LootMode = 0, Chance = 0.469 WHERE Entry = 121975 AND Item = 152910 AND LootMode = 4 AND Chance = 100;
