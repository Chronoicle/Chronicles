-- Issue #406: after 24492 Pack Your Bags the flight to Kharanos dropped the player below the ground. The reward spell
-- 70032 summons Milo's Gyro (vehicle 37198), which flies waypoint path 37198 (42 points). Its smart_scripts row 0
-- hides the gyro 1 second after the last point and removes it 5 seconds later; the core then puts the passenger
-- exactly at the gyro's position (Unit::_ExitVehicle). The last point lies at z 398.372 and the terrain there is
-- 398.37 (read from the server's map file), so there is no margin and the player can fall through the ground.
-- Raise the last point to 401.5, about 3 yards above the ground. Likely cause, not tested in game.
-- Undo: sql/custom/undo_406_24493_gyro_landing.sql. Live after a restart.
UPDATE world.waypoints SET position_z = 401.5 WHERE entry = 37198 AND pointid = 42 AND ABS(position_z - 398.372) < 0.01;
