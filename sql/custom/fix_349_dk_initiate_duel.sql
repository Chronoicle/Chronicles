-- #349 Death Knight start, Death's Challenge (12733): Death Knight Initiate 28406 runs far too fast, and a duel can stay at 1 HP forever.
--
-- Speed: speed_run 6.42857 -> 1.14286, the value of every other Acherus NPC.
--
-- 1 HP: SmartAI 28406 sets invincibility at 1 HP on RESET (id 0), and only id 1 (health 0-3 %, NOT_REPEATABLE) gives the credit
-- and ends the duel with an evade. This core never resets a SmartAI after it walks home (#355), so after its first duel id 1 stays
-- "already run" and every later duel with that initiate stops at 1 HP. When the player dies, runs away or logs out, or the start
-- fails (player gone or dead when action list 2840600 attacks), the initiate keeps faction 14 (hostile to all) and npcflag 0.
--
-- Fix (data only, works with or without the #355 core fix):
--   id 1: repeatable (flags 0) with a 5 s cooldown instead of NOT_REPEATABLE, so it fires in every duel.
--   id 3: the win no longer reopens gossip at once (npcflag 0); gossip comes back only at home (id 10).
--   2840600 row 10 (new): after the attack, enter event phase 1 (duel started).
--   id 11 (new): watchdog, phase 1 only, out of combat for 10 s (failed start, attack that never landed): evade.
--   id 7-9 (new): on any evade restore the template faction (2084), keep gossip off, leave phase 1.
--   id 10 (new): on reaching home, gossip flag 1 (spawn health is restored at the same moment).
--   id 6 -> id 12 (new): gossip goes off in the same tick as the selection (the list removed it only on its next update).
-- Out of combat the template flags IMMUNE_TO_PC | IMMUNE_TO_NPC (unit_flags 33536) stay on, so a failed start cannot pick up a passerby
-- (Creature::canStartAttack refuses, players cannot hit it); they come off only when the list's attack on the challenger starts combat.
-- Not done in data: a loss check for the challenger only (needs a stored target, unsafe across logout) - the initiate wins by killing
-- the player, then evades and resets; the Duel Flag object (192125 creates GO 244467) is left to its own lifetime.
-- Takes effect after a worldserver restart.

UPDATE `creature_template` SET `speed_run` = 1.14286
WHERE `entry` = 28406 AND `speed_run` > 6.428 AND `speed_run` < 6.429;
-- Expected: 1 row changed.

UPDATE `smart_scripts` SET `event_flags` = 0, `event_param3` = 5000, `event_param4` = 5000
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 1 AND `event_type` = 2
  AND `event_flags` = 1 AND `event_param3` = 0 AND `event_param4` = 0;
-- Expected: 1 row changed.

UPDATE `smart_scripts` SET `link` = 12
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 6 AND `event_type` = 62 AND `action_type` = 80 AND `link` = 0;
-- Expected: 1 row changed.

UPDATE `smart_scripts` SET `action_param1` = 0
WHERE `entryorguid` = 28406 AND `source_type` = 0 AND `id` = 3 AND `event_type` = 61 AND `action_type` = 81 AND `action_param1` = 1;
-- Expected: 1 row changed.

INSERT INTO `smart_scripts` (`entryorguid`, `source_type`, `id`, `link`, `Difficulties`, `event_type`, `event_phase_mask`, `event_chance`, `event_flags`,
  `event_param1`, `event_param2`, `event_param3`, `event_param4`, `event_param5`, `action_type`, `action_param1`, `action_param2`, `action_param3`,
  `action_param4`, `action_param5`, `action_param6`, `target_type`, `target_param1`, `target_param2`, `target_param3`, `target_param4`,
  `target_x`, `target_y`, `target_z`, `target_o`, `comment`) VALUES
(28406, 0, 7, 8, '', 7, 0, 100, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Evade - Restore Template Faction (#349)'),
(28406, 0, 8, 9, '', 61, 0, 100, 0, 0, 0, 0, 0, 0, 81, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Evade - No Gossip Until Home (#349)'),
(28406, 0, 9, 0, '', 61, 0, 100, 0, 0, 0, 0, 0, 0, 22, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Evade - Leave Duel Phase (#349)'),
(28406, 0, 10, 0, '', 21, 0, 100, 0, 0, 0, 0, 0, 0, 81, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Reached Home - Set Gossip Flag (#349)'),
(28406, 0, 11, 0, '', 1, 1, 100, 0, 10000, 10000, 10000, 10000, 0, 24, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - Duel Phase OOC 10 s (start failed) - Evade (#349)'),
(28406, 0, 12, 0, '', 61, 0, 100, 0, 0, 0, 0, 0, 0, 81, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - On Duel Accepted - Remove Gossip At Once (#349)'),
(2840600, 9, 10, 0, '', 0, 0, 100, 0, 0, 0, 0, 0, 0, 22, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 'Death Knight Initiate - Duel Started - Set Event Phase 1 (#349)');
-- Expected: 7 rows inserted. The primary key (entryorguid, source_type, id, link) refuses a second run.
