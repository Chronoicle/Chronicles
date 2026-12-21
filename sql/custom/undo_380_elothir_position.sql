-- #380: undo of sql/custom/fix_380_elothir_position.sql. Needs a worldserver restart.
UPDATE world.creature SET position_z = 253.645, orientation = 0.423652
WHERE guid = 285360 AND id = 97052 AND ABS(orientation - 3.56524) < 0.001;
