-- Issue #406: quest items 49747 Boar Haunch, 49748 Ragged Wolf Hide and 49751 Priceless Rockjaw Artifact dropped
-- from dozens of unrelated creatures (Rockjaw Goon 37073, Ragged Young Wolf 705 for the haunch, Small Crag Boar 708
-- for the hide, ...). The rows come from sniff cross-contamination: chances of 0.003-1.5 percent next to the real
-- sources (708 haunch 39 percent; 704 and 705 hide 64-70 percent; 37105 artifact 91 percent). All are QuestRequired rows.
-- Delete exactly these 94 reviewed (Entry, Item) rows, nothing else (owner approved 2026-12-22); keep only the real source rows. Undo: sql/custom/undo_406_coldridge_loot.sql. Live after a worldserver restart.
DELETE FROM world.creature_loot_template WHERE (Entry, Item) IN (
  (475, 49747), (704, 49747), (705, 49747), (706, 49747), (808, 49747), (946, 49747),
  (1115, 49747), (1117, 49747), (1125, 49747), (1196, 49747), (1718, 49747), (6123, 49747),
  (37073, 49747), (37105, 49747), (37112, 49747), (37507, 49747), (40940, 49747), (40941, 49747),
  (41121, 49747), (41122, 49747), (41146, 49747), (41175, 49747), (41258, 49747), (41478, 49747),
  (41544, 49747), (42170, 49747), (40, 49748), (116, 49748), (475, 49748), (706, 49748),
  (708, 49748), (808, 49748), (946, 49748), (1115, 49748), (1117, 49748), (1125, 49748),
  (1196, 49748), (1236, 49748), (2008, 49748), (6123, 49748), (7318, 49748), (37073, 49748),
  (37105, 49748), (37112, 49748), (37507, 49748), (40940, 49748), (40941, 49748), (41121, 49748),
  (41122, 49748), (41146, 49748), (41175, 49748), (41251, 49748), (41258, 49748), (41284, 49748),
  (41478, 49748), (42170, 49748), (40, 49751), (285, 49751), (432, 49751), (475, 49751),
  (500, 49751), (568, 49751), (704, 49751), (706, 49751), (708, 49751), (808, 49751),
  (946, 49751), (1115, 49751), (1117, 49751), (1125, 49751), (1161, 49751), (1196, 49751),
  (1236, 49751), (1989, 49751), (2011, 49751), (6123, 49751), (16516, 49751), (32820, 49751),
  (37073, 49751), (37112, 49751), (37507, 49751), (40940, 49751), (40941, 49751), (41121, 49751),
  (41122, 49751), (41146, 49751), (41175, 49751), (41251, 49751), (41258, 49751), (41284, 49751),
  (41478, 49751), (41544, 49751), (42170, 49751), (49871, 49751)
);

-- Pack Your Bags (24492): the Beer Barrel gave the Coldridge Beer Flagon (49754) only 63.29 percent of the time (a
-- sniffed rate), so the objective sometimes could not be finished. The other two quest chests (Leftover Boar Meat,
-- Wolf-Hide Cloaks) are 99.87 percent. A quest-required item in a quest chest has to drop every time.
UPDATE world.gameobject_loot_template SET Chance = 100 WHERE Entry = 27747 AND Item = 49754 AND ABS(Chance - 63.2949) < 0.001;
UPDATE world.gameobject_loot_template SET Chance = 100 WHERE Entry = 201704 AND Item = 49756 AND ABS(Chance - 99.8754) < 0.001;
UPDATE world.gameobject_loot_template SET Chance = 100 WHERE Entry = 201705 AND Item = 49755 AND ABS(Chance - 99.8745) < 0.001;
