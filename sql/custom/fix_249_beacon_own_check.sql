-- #249 (uwow row R178): Beacon of Faith 156910 and Beacon of Light 53563 exclude each other only when the same paladin owns both.
-- spell_check_cast used checkType 1 (LINK_HAS_AURA_ON_TARGET, any caster), so an ally holding another paladin's Beacon of Light
-- could not get your Beacon of Faith (and the other way round). checkType 6 (LINK_HAS_MY_AURA_ON_TARGET) checks the caster's own aura.
UPDATE `spell_check_cast` SET `checkType` = 6 WHERE `spellId` = 156910 AND `checkType` = 1 AND `dataType` = -53563;
UPDATE `spell_check_cast` SET `checkType` = 6 WHERE `spellId` = 53563 AND `checkType` = 1 AND `dataType` = -156910;
