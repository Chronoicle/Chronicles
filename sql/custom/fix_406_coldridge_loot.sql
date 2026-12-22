-- Issue #406: quest items 49747 Boar Haunch, 49748 Ragged Wolf Hide and 49751 (Make Hay While the Sun Shines) dropped
-- from dozens of unrelated creatures (Rockjaw Goon 37073, Ragged Young Wolf 705 for the haunch, Small Crag Boar 708
-- for the hide, ...). The rows come from sniff cross-contamination: chances of 0.003-1.5 percent next to the real
-- sources (708 haunch 39 percent; 704 and 705 hide 64-70 percent; 37105 hay 91 percent). All are QuestRequired rows.
-- Keep only the real source rows. Undo: sql/custom/undo_406_coldridge_loot.sql. Live after a worldserver restart.
DELETE FROM world.creature_loot_template WHERE Item = 49747 AND Entry NOT IN (708);
DELETE FROM world.creature_loot_template WHERE Item = 49748 AND Entry NOT IN (704, 705);
DELETE FROM world.creature_loot_template WHERE Item = 49751 AND Entry NOT IN (37105);

-- Pack Your Bags (24492): the Beer Barrel gave the Coldridge Beer Flagon (49754) only 63.29 percent of the time (a
-- sniffed rate), so the objective sometimes could not be finished. The other two quest chests (Leftover Boar Meat,
-- Wolf-Hide Cloaks) are 99.87 percent. A quest-required item in a quest chest has to drop every time.
UPDATE world.gameobject_loot_template SET Chance = 100 WHERE (Entry, Item) IN ((27747, 49754), (201704, 49756), (201705, 49755));
