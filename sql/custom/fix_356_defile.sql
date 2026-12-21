-- #356 (Claude): Unholy Death Knight Defile (152280).
-- 1) The ground patch followed the caster. Defile's linked spell 169018 (spell_linked_spell, PREPARE_CAST + CAST_DEST)
--    summons creature 82521 at the target point with SummonProperties 61 (Control 1 ally, Title 2 guardian). The creature
--    carries the Defile visual aura 166182 (creature_template_addon), and Spell::SummonGuardian gives every guardian
--    MoveFollow on its owner, so the visual walked after the Death Knight while areatrigger 1713 (damage 156000) stayed
--    where it was cast. Root the creature through creature_template_movement (Creature::UpdateEntry applies
--    UNIT_STATE_ROOT, which stops the follow generator), like the Ravager in #51.
-- 2) Growth and the mastery buff 218100 ("every 1 sec, if any enemies are standing in the Defile") move to the
--    areatrigger script at_dk_defile (spell_dk.cpp): action 3 gave 218100 only while the Death Knight stood inside
--    (target flag OWNER) and action 8 grew the patch every tick with or without enemies.
-- Death and Decay (43265, areatrigger 4485/9225) summons nothing and has neither fault.
-- Undo: undo_356_defile.sql
INSERT INTO world.creature_template_movement (CreatureId, Ground, Swim, Flight, Rooted, Random, InteractionPauseTimer)
VALUES (82521, 1, 1, 0, 1, 0, NULL);
INSERT INTO world.areatrigger_scripts (entry, ScriptName) VALUES (6212, 'at_dk_defile');
DELETE FROM world.areatrigger_actions WHERE entry = 1713 AND customEntry = 6212 AND id IN (3, 8);
