-- undo #249 Beacons: back to checkType 1 (aura from any paladin).
UPDATE `spell_check_cast` SET `checkType` = 1 WHERE `spellId` = 156910 AND `checkType` = 6 AND `dataType` = -53563;
UPDATE `spell_check_cast` SET `checkType` = 1 WHERE `spellId` = 53563 AND `checkType` = 6 AND `dataType` = -156910;
