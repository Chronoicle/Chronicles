-- Raid quest items (Refs #360). Sources: Wowhead item/quest pages (Wayback copies of 2018), Table of all 66 quests with source and state: #360 comment of the lead.
-- 1. Tomb of Sargeras, Aegwynn's Path 47725/47726/47727: the three Fragments of the Guardian's Seal (151248/151249/151250)
--    drop from Maiden of Vigilance 118289 on Normal / Heroic / Mythic only (LootMode 1 / 2 / 4, quest required, 4 are
--    needed per quest). The quests themselves are started by the Image of Aegwynn 119723 (Wowhead: "Start: Image of
--    Aegwynn", added 7.3.0), who had only an ender row.
-- 2. Antorus: Imonar 152902 (N) / 152906 (H) / 152907 (M) and Aggramar 152908 (N) / 152909 (H) / 152910 (M) are skip/boss
--    quest items that drop in one difficulty each ("This item only drops in Normal/Heroic/Mythic mode"). They had
--    LootMode 0 (every difficulty), so on one kill 152902 and 152906 both dropped, and odd chances (Imonar M 10 %,
--    Aggramar H 60.6 %, Aggramar M 0.469 %). With QuestRequired the chance applies only to players who still need the
--    quest, so it is 100 (the 40-87 % on Wowhead are drops per kill over all players, including those who did not need it).
-- Undo: undo_raid_quest_items_360.sql. Guarded: a second run changes nothing.

INSERT INTO world.creature_loot_template (Entry, Item, Currency, Reference, Chance, QuestRequired, LootMode, GroupId, MinCount, MaxCount, Shared, Comment)
SELECT 118289, v.item, 0, 0, 100, 1, v.mode, 0, 1, 1, 0, NULL
FROM (SELECT 151248 AS item, 1 AS mode UNION ALL SELECT 151249, 2 UNION ALL SELECT 151250, 4) v
WHERE NOT EXISTS (SELECT 1 FROM world.creature_loot_template t WHERE t.Entry = 118289 AND t.Item = v.item);

UPDATE world.creature_loot_template SET LootMode = 1, Chance = 100 WHERE Entry = 124158 AND Item = 152902 AND LootMode = 0 AND Chance = 100;
UPDATE world.creature_loot_template SET LootMode = 2, Chance = 100 WHERE Entry = 124158 AND Item = 152906 AND LootMode = 0 AND Chance = 100;
UPDATE world.creature_loot_template SET LootMode = 4, Chance = 100 WHERE Entry = 124158 AND Item = 152907 AND LootMode = 0 AND Chance = 10;
UPDATE world.creature_loot_template SET LootMode = 1, Chance = 100 WHERE Entry = 121975 AND Item = 152908 AND LootMode = 0 AND Chance = 93.296;
UPDATE world.creature_loot_template SET LootMode = 2, Chance = 100 WHERE Entry = 121975 AND Item = 152909 AND LootMode = 0 AND Chance = 60.5955;
UPDATE world.creature_loot_template SET LootMode = 4, Chance = 100 WHERE Entry = 121975 AND Item = 152910 AND LootMode = 0 AND Chance = 0.469;

INSERT INTO world.creature_queststarter (id, quest)
SELECT 119723, v.quest
FROM (SELECT 47725 AS quest UNION ALL SELECT 47726 UNION ALL SELECT 47727) v
WHERE NOT EXISTS (SELECT 1 FROM world.creature_queststarter s WHERE s.id = 119723 AND s.quest = v.quest);
