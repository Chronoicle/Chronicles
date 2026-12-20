-- #282 Path of Flame (210621, Elemental talent 201909): Lava Burst spreads Flame Shock to one enemy near the target.
-- The spell_target_filter row removed enemies with Flame Shock from ANY shaman and kept the first enemy in grid order.
-- The new SpellScript spell_sha_path_of_flame picks the target instead (own Flame Shock only, nearest, skips breakable crowd control,
-- falls back to the enemy whose own Flame Shock ends first). The filter row runs after scripts, so it must go.
-- Needs the worldserver build with spell_sha_path_of_flame. Takes effect after a worldserver restart (no .reload).
DELETE FROM `spell_target_filter` WHERE `spellId` = 210621 AND `index` = 0 AND `targetId` = 16 AND `option` = 1 AND `param1` = -188389 AND `param2` = 0 AND `param3` = 0
  AND `aura` = 0 AND `chance` = 0 AND `effectMask` = 2 AND `resizeType` = 1 AND `count` = 1 AND `maxcount` = 0 AND `addcount` = 0 AND `addcaster` = 0;
DELETE FROM `spell_script_names` WHERE `spell_id` = 210621 AND `ScriptName` = 'spell_sha_path_of_flame';
INSERT INTO `spell_script_names` (`spell_id`, `ScriptName`) VALUES (210621, 'spell_sha_path_of_flame');
