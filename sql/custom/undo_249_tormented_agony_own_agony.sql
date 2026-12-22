-- undo #249 Tormented Agony: back to option 13 (Agony from any caster).
UPDATE `spell_target_filter` SET `option` = 13 WHERE `spellId` = 256807 AND `targetId` = 15 AND `option` = 25 AND `param1` = 980;
