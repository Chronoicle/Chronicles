-- undo #249 Starfall: put back the old 800 ms tick of area trigger 4756.
UPDATE `areatrigger_data` SET `updateDelay` = 800 WHERE `entry` = 4756 AND `spellId` = 191034 AND `updateDelay` = 1000;
