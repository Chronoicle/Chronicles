-- undo #249 Darkglare: back to option 1 (Doom from any caster).
UPDATE `spell_target_filter` SET `option` = 1 WHERE `spellId` = 205231 AND `targetId` = 6 AND `option` = 25 AND `param1` = 603;
