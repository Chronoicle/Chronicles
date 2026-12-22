-- Issue #406: 24493 / 24492 Pack Your Bags flight. The reward spell 70032 summons Milo's Gyro (vehicle 37198, summon
-- duration infinite) which flies waypoint path 37198 (42 points) from Coldridge to Kharanos. The last point (42) lies
-- at z 398.37, but the ground there is about 399.7 (Kharanos spawns 4 yards away: creature 727 z 399.70, Tharek
-- Blackstone 1872 z 402.15, Kharanos flight master z 396.7 further west). The gyro ends 1.3 yards inside the terrain,
-- so a player let out there falls through the ground. Raise the last point to 401.5 (about 1.8 above the ground).
-- Not tested in game; what lets the player out at the end is not in the data (no WAYPOINT_ENDED row, no despawn time).
-- Undo: sql/custom/undo_406_24493_gyro_landing.sql. Live after a restart.
UPDATE world.waypoints SET position_z = 401.5 WHERE entry = 37198 AND pointid = 42 AND ABS(position_z - 398.372) < 0.01;
