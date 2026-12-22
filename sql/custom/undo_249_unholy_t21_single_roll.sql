-- undo #249 Unholy T21 4P: 251872 had no spell_proc_check row before.
DELETE FROM `spell_proc_check` WHERE `entry` = 251872 AND `checkspell` = -47632;
