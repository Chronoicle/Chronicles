-- #249 (uwow row R089): Darkglare 103673 Eye Laser 205231 chains only to enemies with the warlock's own Doom 603, in line of sight.
-- The filter used option 1 (SPELL_FILTER_BY_AURA) without a caster, so any warlock's Doom counted.
-- Option 25 (SPELL_FILTER_BY_AURA_CASTER) checks Doom from the Darkglare's owner. Script part: spell_warl_eye_laser.
UPDATE `spell_target_filter` SET `option` = 25 WHERE `spellId` = 205231 AND `targetId` = 6 AND `option` = 1 AND `param1` = 603;
-- Chain jumps of magic spells ignore line of sight: option 10 (SPELL_FILTER_TARGET_IN_LOS, param1 0) drops targets the Darkglare cannot see.
DELETE FROM `spell_target_filter` WHERE `spellId` = 205231 AND `index` = 1;
INSERT INTO `spell_target_filter` (`spellId`, `index`, `targetId`, `option`, `param1`, `param2`, `param3`, `aura`, `chance`, `effectMask`, `resizeType`, `count`, `maxcount`, `addcount`, `addcaster`, `comments`) VALUES
(205231, 1, 6, 10, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 'Eye Laser: chain targets in line of sight only (#249)');
