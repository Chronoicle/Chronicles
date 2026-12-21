-- #351 Death Knight start, An End To All Things... (12779): the Frostbrood Vanquisher (28670) does not fly.
-- Horn of the Frostbrood (39700) casts 53173 Call of the Frostbrood: summon 28670 (SummonProperties 607) and ride it.
-- The vehicle never gets MOVEMENTFLAG_CAN_FLY:
--   * creature_template_movement 28670 is Ground 1 / Flight 2. Creature::UpdateMovementFlags (Creature.cpp) only sets
--     CanFly when the unit is in the air or ground movement is not allowed; it is summoned on the ground, so it runs
--     SetCanFly(false) every update until the player's (deferred) VehicleJoinEvent makes the player its mover.
--   * the creature_template_addon row with aura 53112 "Frostbrood Vanquisher Flight" (SPELL_AURA_FLY + knockback
--     immunity) is missing; TrinityCore has (28670, 0, 0, 0x3000000, 0x1, 0, '53112').
-- Fix: Ground 0 (like the working player-flown drakes 27629, 27692, 29709, 30161: Ground 0, Flight > 0), so
-- UpdateMovementFlags always sets CanFly (Flight 2), and add the TrinityCore addon row (flight aura, fly anim tier).
-- Only while the old values are still there. Takes effect after a worldserver restart.

UPDATE `creature_template_movement` SET `Ground` = 0 WHERE `CreatureId` = 28670 AND `Ground` = 1 AND `Flight` = 2;
-- Expected: 1 row changed.

INSERT INTO `creature_template_addon` (`entry`, `path_id`, `mount`, `bytes1`, `bytes2`, `emote`, `auras`)
SELECT 28670, 0, 0, 50331648, 1, 0, '53112' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM `creature_template_addon` WHERE `entry` = 28670);
-- Expected: 1 row inserted.
