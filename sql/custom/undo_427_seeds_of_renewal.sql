-- undo fix_427_seeds_of_renewal.sql
UPDATE world.quest_objectives_locale SET Description = 'Fires extinguished'
WHERE ID = 284218 AND locale = 'enUS' AND Description = '';
DELETE FROM world.conditions WHERE SourceTypeOrReferenceId = 18 AND SourceGroup IN (113000, 113002, 113006) AND Comment LIKE '#427 %';
DELETE FROM world.npc_spellclick_spells WHERE npc_entry IN (113000, 113002, 113006) AND spell_id IN (224870, 224876, 224883);
DELETE FROM world.creature WHERE guid IN (25683800, 25683801, 25683802) AND id IN (113000, 113002, 113006);
DELETE FROM world.creature_template_addon WHERE entry IN (113000, 113002, 113006);
DELETE FROM world.creature_template WHERE entry IN (113000, 113002, 113006);
