-- Undo of fix_94_quest_objects_loot.sql (#94): all 22 objects had Data1 = 0 before. Needs a worldserver restart.
UPDATE world.gameobject_template SET Data1 = 0 WHERE type = 3 AND Data1 = entry AND entry IN (
240570, 246726, 246728, 246729, 246730, 249406, 249407, 249408, 251034, 251035, 251046, 266594, 266619,
239692, 249345, 250417, 251959, 252239, 267032, 268762, 268765, 271979
);
