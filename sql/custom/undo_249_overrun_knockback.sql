-- undo #249 Overrun: 202244 had no spell_target_filter row before.
DELETE FROM `spell_target_filter` WHERE `spellId` = 202244 AND `index` = 0;
