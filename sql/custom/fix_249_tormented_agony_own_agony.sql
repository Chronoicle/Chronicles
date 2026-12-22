-- #249 (uwow row R180): Tormented Agony 256807 (Warlock T21 Affliction 4P 251849) picks only targets with the warlock's own Agony.
-- The filter used option 13 (SPELL_FILTER_BY_AURA_OR), which accepts Agony 980 from any caster, so another warlock's
-- Agony also got 252938. Option 25 (SPELL_FILTER_BY_AURA_CASTER) checks the same aura from this caster only.
UPDATE `spell_target_filter` SET `option` = 25 WHERE `spellId` = 256807 AND `targetId` = 15 AND `option` = 13 AND `param1` = 980;
