-- #249 (uwow row R012): Overrun 202244 (Guardian honor talent) knocks back only the allies of the charged enemy.
-- Effect 2 (knockback) uses TARGET_UNIT_DEST_AREA_ENEMY around the target and also picked the stunned main target.
-- Filter option 9 (SPELL_FILTER_TARGET_EXPL_TARGET_REMOVE, param1 0) drops the explicit target from effect 2 only (effectMask 4).
DELETE FROM `spell_target_filter` WHERE `spellId` = 202244 AND `index` = 0;
INSERT INTO `spell_target_filter` (`spellId`, `index`, `targetId`, `option`, `param1`, `param2`, `param3`, `aura`, `chance`, `effectMask`, `resizeType`, `count`, `maxcount`, `addcount`, `addcaster`, `comments`) VALUES
(202244, 0, 16, 9, 0, 0, 0, 0, 0, 4, 0, 0, 0, 0, 0, 'Overrun: knockback skips the charged target (#249)');
