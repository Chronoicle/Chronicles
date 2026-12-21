-- #356 (Claude): undo of fix_356_defile.sql. Without the areatrigger_scripts row the at_dk_defile script is unused.
DELETE FROM world.creature_template_movement WHERE CreatureId = 82521;
DELETE FROM world.areatrigger_scripts WHERE entry = 6212 AND ScriptName = 'at_dk_defile';
INSERT INTO world.areatrigger_actions (entry, customEntry, id, moment, actionType, targetFlags, spellId, maxCharges, hasAura, hasAura2, hasAura3, hasspell, chargeRecoveryTime, scaleStep, scaleMin, scaleMax, scaleVisualUpdate, hitMaxCount, amount, onDespawn, auraCaster, minDistance, comment) VALUES
(1713, 6212, 3, 4, 0, 4, 218100, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 'Осквернение'),
(1713, 6212, 8, 1024, 4, 32, 152280, 0, 0, 0, 0, 0, 0, 0.05, 0, 0, 1, 0, 0, 0, 0, 0, 'Осквернение - расширение');
