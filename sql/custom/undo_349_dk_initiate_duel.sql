-- Undo of fix_349_dk_initiate_duel.sql: speed_run back to 6.42857, id 1 back to NOT_REPEATABLE without cooldown,
-- and deletes exactly the 4 rows the fix added (28406 / source 0 / ids 7-10). Needs a worldserver restart.

UPDATE `creature_template` SET `speed_run` = 6.42857
WHERE `entry` = 28406 AND `speed_run` > 1.1428 AND `speed_run` < 1.1429;

UPDATE `smart_scripts` SET `event_flags` = 1, `event_param3` = 0, `event_param4` = 0
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 1 AND `event_type` = 2
  AND `event_flags` = 0 AND `event_param3` = 5000 AND `event_param4` = 5000;

DELETE FROM `smart_scripts` WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` IN (7, 8, 9, 10);
