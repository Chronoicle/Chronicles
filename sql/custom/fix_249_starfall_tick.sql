-- #249 (uwow row R250): Starfall 191034 ticks once per second.
-- The tooltip deals 9 x 191037 over 8 sec. Area trigger 4756 ticked every 800 ms (first tick at once, AreaTrigger.cpp Update),
-- which gives 10 ticks over 8 sec. uwow, on the same core, moved it to 1 s.
UPDATE `areatrigger_data` SET `updateDelay` = 1000 WHERE `entry` = 4756 AND `spellId` = 191034 AND `updateDelay` = 800;
