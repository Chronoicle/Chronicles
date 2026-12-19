-- Undo for companion_creature.sql (#236). Summons are temporary, there are no world.creature rows to remove.
DELETE FROM world.creature_template WHERE entry = 900500;
DELETE FROM world.creature_template_wdb WHERE Entry = 900500;
