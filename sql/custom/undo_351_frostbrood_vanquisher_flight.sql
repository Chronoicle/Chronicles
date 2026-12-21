-- Undo of fix_351_frostbrood_vanquisher_flight.sql: Ground back to 1 and the added addon row removed.
UPDATE `creature_template_movement` SET `Ground` = 1 WHERE `CreatureId` = 28670 AND `Ground` = 0 AND `Flight` = 2;
DELETE FROM `creature_template_addon` WHERE `entry` = 28670 AND `path_id` = 0 AND `mount` = 0 AND `bytes1` = 50331648
  AND `bytes2` = 1 AND `emote` = 0 AND `auras` = '53112';
