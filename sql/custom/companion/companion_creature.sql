-- Chronicles companion (#236): creature_template 900500, script npc_chronicles_companion (src/server/scripts/Custom/companion/).
-- Summoned only by .companion summon for owner accounts (Companion.OwnerAccounts); never spawned in the world.
-- Passive, faction 35 (friendly to all), unit_flags 770 = NON_ATTACKABLE | IMMUNE_TO_PC | IMMUNE_TO_NPC.
-- Display 71904 = same stock humanoid model as the Gear-Up NPC (500010).
-- VERIFY FIRST that 900500 is free on the live DB (expect no rows):
--   SELECT entry FROM world.creature_template WHERE entry = 900500;
--   SELECT Entry FROM world.creature_template_wdb WHERE Entry = 900500;
-- Undo: undo_companion_creature.sql
DELETE FROM world.creature_template WHERE entry = 900500;
INSERT INTO world.creature_template (entry, gossip_menu_id, minlevel, maxlevel, HealthScalingExpansion, exp, faction, npcflag, speed_walk, speed_run, scale,
    dmg_multiplier, baseattacktime, rangeattacktime, unit_class, unit_flags, unit_flags2, RegenHealth, mechanic_immune_mask, WorldEffects, PassiveSpells, ScriptName)
VALUES (900500, 0, 110, 110, 6, 6, 35, 0, 1, 1.14286, 1, 1, 2000, 2000, 1, 770, 0, 1, 0, '', '', 'npc_chronicles_companion');

DELETE FROM world.creature_template_wdb WHERE Entry = 900500;
INSERT INTO world.creature_template_wdb (Entry, Name1, Title, TypeFlags, Type, Classification, Displayid1, HpMulti, PowerMulti, RequiredExpansion, VerifiedBuild)
VALUES (900500, 'Companion', 'Chronicles', 0, 7, 0, 71904, 1, 1, 0, 26972);
