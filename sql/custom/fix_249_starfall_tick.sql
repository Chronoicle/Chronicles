-- #249 (uwow row R250): Starfall 191034 hits nine times in 8 sec, as its tooltip says (9 x 191037).
-- Area trigger 4756 ticked every 800 ms with the first tick at once, which gives 10 ticks. The trigger is removed at 8000 ms
-- before it can tick, so 1000 ms would give only 8. 890 ms gives the ninth tick at 7120 ms and never a tenth (8010 ms).
-- AreaTrigger::Update carries late time over for Starfall, so the count does not depend on the map update step.
UPDATE `areatrigger_data` SET `updateDelay` = 890 WHERE `entry` = 4756 AND `spellId` = 191034 AND `updateDelay` = 800;
