-- #352 Nightborne: Remember the Sunwell (quest 49354, scenario 1443, map 1840), exit portal. Live with a worldserver restart.
-- Undo: sql/custom/undo_352_nightborne_sunwell_exit.sql.
--
-- Translator to Moonlight 277869 stands about 6 yards from where the player arrives. Its click sends event 61091
-- ("Leave the Sunwell", the last step) and casts 255827 back to Silvermoon. Both rows had event_flags 1
-- (NOT_REPEATABLE), so one early click, or the first group member's click, used the portal up for the whole instance.
-- Early clicks give no credit: the scenario only counts criteria of its current step.
UPDATE world.smart_scripts SET event_flags = 0
WHERE entryorguid = 277869 AND source_type = 1 AND id IN (0, 1) AND event_flags = 1
  AND ((event_type = 64 AND action_type = 205 AND action_param2 = 61091) OR (event_type = 61 AND action_type = 85 AND action_param1 = 255827));
