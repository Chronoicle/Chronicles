-- Undo of fix_349_dk_initiate_duel.sql: speed_run back to 6.42857, id 1 back to NOT_REPEATABLE without cooldown, id 3 back to npcflag 1, id 6 unlinked,
-- and deletes exactly the 7 rows the fix added (matched by key and their '(#349)' comment). Needs a worldserver restart.

UPDATE `creature_template` SET `speed_run` = 6.42857
WHERE `entry` = 28406 AND `speed_run` > 1.1428 AND `speed_run` < 1.1429;

UPDATE `smart_scripts` SET `event_flags` = 1, `event_param3` = 0, `event_param4` = 0
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 1 AND `event_type` = 2
  AND `event_flags` = 0 AND `event_param3` = 5000 AND `event_param4` = 5000;

UPDATE `smart_scripts` SET `action_param1` = 1
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 3 AND `event_type` = 61 AND `action_type` = 81 AND `action_param1` = 0;

UPDATE `smart_scripts` SET `link` = 0
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 6 AND `event_type` = 62 AND `action_type` = 80 AND `link` = 12;

DELETE FROM `smart_scripts` WHERE `comment` LIKE '%(#349)'
  AND ((`entryorguid` = 28406 AND `source_type` = 0 AND `id` IN (7, 8, 9, 10, 11, 12))
    OR (`entryorguid` = 2840600 AND `source_type` = 9 AND `id` = 10));
