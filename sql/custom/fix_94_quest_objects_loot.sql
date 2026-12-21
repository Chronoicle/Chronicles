-- #94, second part (Claude 2026-12-21): 22 quest objects that open empty, so 14 quests cannot be finished.
-- fix_chest_lootid_94.sql left out every chest with SmartAI or an on-open spell (Data26), in case the item came another way.
-- For these 22 it does not: no SmartAI action, cast spell, script or other loot table gives the quest item. The loot rows
-- exist under the object's own entry, but GameObjectTemplate::GetLootId() reads only Data1. Same fix as before: Data1 = entry.
-- Undo: undo_94_quest_objects_loot.sql. Needs a worldserver restart.
UPDATE world.gameobject_template SET Data1 = entry WHERE type = 3 AND Data1 = 0 AND entry IN (
-- SmartAI objects
240570,                         -- quest 38274, Eye Holder
246726, 246728, 246729, 246730, -- quest 40870, firework barrels
249406, 249407, 249408,         -- quest 41897, The Master's Journal
251034, 251035, 251046,         -- quest 42489, Arcane Tomes, Private Correspondence, Basket of Clothing
266594,                         -- quest 45145, Chest of Moonfang Family
266619,                         -- quest 45185, Mysterious note
-- objects with an on-open spell
239692,                         -- quest 37727, Arcane-infused Egg
249345,                         -- quest 41915, Overlooked Crate
250417,                         -- quest 42423, Archmage Vargoth's Journal
251959,                         -- quest 43251, Ancient Elven Chest
252239,                         -- quest 40046, Shipwreck Debris
267032,                         -- quest 45564, Infecting the Fel Thomes
268762, 268765,                 -- quest 46825, Uncovered dirt
271979                          -- quest 47690, Print Awakening
);
