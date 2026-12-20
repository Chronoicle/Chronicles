-- undo #282: remove the Path of Flame script binding and put back the old spell_target_filter row with its exact old values.
DELETE FROM `spell_script_names` WHERE `spell_id` = 210621 AND `ScriptName` = 'spell_sha_path_of_flame';
INSERT INTO `spell_target_filter` (`spellId`, `index`, `targetId`, `option`, `param1`, `param2`, `param3`, `aura`, `chance`, `effectMask`, `resizeType`, `count`, `maxcount`, `addcount`, `addcaster`, `comments`)
SELECT 210621, 0, 16, 1, -188389, 0, 0, 0, 0, 2, 1, 1, 0, 0, 0, 'Путь пламени' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM `spell_target_filter` WHERE `spellId` = 210621 AND `index` = 0);
