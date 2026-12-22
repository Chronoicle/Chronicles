-- Undo of fix_381_shaman_intro_early_click.sql: removes the three rows it added. Needs a worldserver restart.

DELETE FROM event_scripts
WHERE id IN (46556, 46564, 46568) AND delay = 0 AND command = 39 AND datalong = 92 AND datalong2 = 46554;
-- Expected: 3 rows deleted.
