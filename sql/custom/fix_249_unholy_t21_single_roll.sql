-- #249 (uwow row R344): Death Knight T21 Unholy 4P 251872 rolls once per Death Coil.
-- Its family mask 0x2000 matches both the cast 47541 and the damage spell 47632 (both magic, both proc), so every
-- Death Coil rolled the 16% twice, and the extra 47632 cast by the proc (spell_trigger option 45) could roll again.
-- Only the cast 47541 rolls now.
DELETE FROM `spell_proc_check` WHERE `entry` = 251872 AND `checkspell` = -47632;
INSERT INTO `spell_proc_check` (`entry`, `entry2`, `entry3`, `checkspell`, `hastalent`, `chance`, `target`, `effectmask`, `powertype`, `dmgclass`, `specId`, `spellAttr0`, `targetTypeMask`, `mechanicMask`, `fromlevel`, `perchp`, `spelltypeMask`, `combopoints`, `deathstateMask`, `hasDuration`, `comment`) VALUES
(251872, 0, 0, -47632, 0, 0, 0, 7, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 'Unholy T21 4P: roll on the Death Coil cast only (#249)');
