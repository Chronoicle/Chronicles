-- Undo for fix_406_24493_gyro_landing.sql
UPDATE world.waypoints SET position_z = 398.372 WHERE entry = 37198 AND pointid = 42 AND ABS(position_z - 401.5) < 0.01;
