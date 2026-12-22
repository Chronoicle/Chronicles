-- #249 (uwow row R089): Darkglare 103673 Eye Laser 205231 chains only to enemies with the warlock's own Doom 603.
-- The filter used option 1 (SPELL_FILTER_BY_AURA) without a caster, so any warlock's Doom counted.
-- Option 25 (SPELL_FILTER_BY_AURA_CASTER) checks Doom from the Darkglare's owner. Script part: spell_warl_eye_laser.
UPDATE `spell_target_filter` SET `option` = 25 WHERE `spellId` = 205231 AND `targetId` = 6 AND `option` = 1 AND `param1` = 603;
