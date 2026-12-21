-- #349 Death Knight start, Death's Challenge (12733): Death Knight Initiate 28406 runs far too fast, and a duel can stay at 1 HP forever.
--
-- Speed: speed_run 6.42857 -> 1.14286, the value of every other Acherus NPC and of 28406's own movement class.
--
-- 1 HP: SmartAI 28406 sets invincibility at 1 HP on RESET (id 0), and only id 1 (health 0-3 %, NOT_REPEATABLE) gives the credit
-- and ends the duel with an evade. In this core SmartAI::EnterEvadeMode sends the creature home and never calls OnReset when it
-- arrives (SmartAI::JustReachedHome has no OnReset; Creature calls AI()->Reset() only on respawn, and the initiate never dies).
-- So after its first duel id 1 stays "already run" and every later duel with that initiate stops at 1 HP and never ends.
-- Also: SMART_ACTION_EVADE returns before the link, so id 5 (remove Duel Flag 192125) never runs; and when the player dies,
-- runs away or logs out, the initiate keeps faction 14 (hostile to all) and npcflag 0 (no gossip) until a server restart.
--
-- Fix (data only, works with or without a future core OnReset fix):
--   id 1: repeatable (flags 0) with a 5 s cooldown instead of NOT_REPEATABLE, so it fires in every duel.
--   id 7-9 (new): on EVADE restore the template faction (2084), gossip flag 1, and remove Duel Flag 192125 from the last invoker.
--   id 10 (new): the initiate wins when its victim drops to 10 % health: it evades (and id 7-9 reset it).
-- Takes effect after a worldserver restart (speed_run is not reloaded; smart_scripts also reload with .reload smart_scripts).

UPDATE `creature_template` SET `speed_run` = 1.14286
WHERE `entry` = 28406 AND `speed_run` > 6.428 AND `speed_run` < 6.429;
-- Expected: 1 row changed.

UPDATE `smart_scripts` SET `event_flags` = 0, `event_param3` = 5000, `event_param4` = 5000
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 1 AND `event_type` = 2
  AND `event_flags` = 1 AND `event_param3` = 0 AND `event_param4` = 0;
-- Expected: 1 row changed.

INSERT INTO `smart_scripts` (`entryorguid`, `source_type`, `id`, `link`, `Difficulties`, `event_type`, `event_phase_mask`, `event_chance`, `event_flags`,
  `event_param1`, `event_param2`, `event_param3`, `event_param4`, `event_param5`, `action_type`, `action_param1`, `action_param2`, `action_param3`,
  `action_param4`, `action_param5`, `action_param6`, `target_type`, `target_param1`, `target_param2`, `target_param3`, `target_param4`,
  `target_x`, `target_y`, `target_z`, `target_o`, `comment`) VALUES
(28406, 0, 7, 8, '', 7, 0, 100, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Evade - Restore Template Faction (#349)'),
(28406, 0, 8, 9, '', 61, 0, 100, 0, 0, 0, 0, 0, 0, 81, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Evade - Set Gossip Flag (#349)'),
(28406, 0, 9, 0, '', 61, 0, 100, 0, 0, 0, 0, 0, 0, 28, 192125, 0, 0, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Evade - Remove Duel Flag From Invoker (#349)'),
(28406, 0, 10, 0, '', 12, 0, 100, 0, 0, 10, 1000, 1000, 0, 24, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - Victim At 10% HP - Evade (initiate wins) (#349)');
-- Expected: 4 rows inserted (fails on a duplicate key if ids 7-10 already exist; check before running again).
