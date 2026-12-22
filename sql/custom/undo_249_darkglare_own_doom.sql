-- undo #249 Darkglare: no line of sight row, and back to option 1 (Doom from any caster).
DELETE FROM `spell_target_filter` WHERE `spellId` = 205231 AND `index` = 1;
UPDATE `spell_target_filter` SET `option` = 1 WHERE `spellId` = 205231 AND `targetId` = 6 AND `option` = 25 AND `param1` = 603;
