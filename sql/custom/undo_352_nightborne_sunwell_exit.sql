-- #352: undo of sql/custom/fix_352_nightborne_sunwell_exit.sql. Live with a worldserver restart.
UPDATE world.smart_scripts SET event_flags = 1
WHERE entryorguid = 277869 AND source_type = 1 AND id IN (0, 1) AND event_flags = 0
  AND ((event_type = 64 AND action_type = 205 AND action_param2 = 61091) OR (event_type = 61 AND action_type = 85 AND action_param1 = 255827));
