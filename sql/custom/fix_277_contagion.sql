-- #277 Contagion (talent 196105, debuff 233494): the debuff came from this row as a fixed 8 s cast on every Unstable Affliction 30108 cast.
-- An Unstable Affliction reapplied by Fatal Echoes gave none, and after a dispel the debuff stayed with no UA on the target.
-- spell_warl_unstable_affliction now keeps 233494 up exactly while one of the caster's UA auras is on the target, so the row goes.
-- Takes effect after a worldserver restart (no .reload). Undo: undo_277_contagion.sql
DELETE FROM `world`.`spell_linked_spell` WHERE `spell_trigger` = 30108 AND `spell_effect` = 233494 AND `type` = 0 AND `hastalent` = 196105 AND `duration` = 8000 AND `actiontype` = 21;
