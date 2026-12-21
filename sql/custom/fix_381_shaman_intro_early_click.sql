-- #381 Shaman class hall intro (scenario 1038, map 1572, quest 39746): a helper used before talking to Nobundo blocked step 2.
-- Needs a worldserver restart (event_scripts is read at startup). Undo: sql/custom/undo_381_shaman_intro_early_click.sql.
--
-- Screech 97168 (event 46556), Comfy Campfire 97436 (46564) and Maelstrom Pillar 244431 (46568) already work in step 1
-- (Speak with Nobundo). The scenario drops their credit there, because it only takes criteria of the current step, and
-- the object is used up. Each of the three events now sends 46554 (Speak with Nobundo) first: in step 1 that moves the
-- scenario to step 2, and Spell::EffectSendEvent then sends the helper's own criterion, which counts. In every later step
-- 46554 is ignored. The hidden criterion 46579 needs nothing: these events already send it.
-- command 39 = SCRIPT_COMMAND_UPDATE_CRITERIA, datalong = criteria type 92, datalong2 = event.
-- A second run changes nothing.

INSERT INTO event_scripts (id, delay, command, datalong, datalong2, dataint, x, y, z, o)
SELECT s.id, 0, 39, 92, 46554, 0, 0, 0, 0, 0
FROM (SELECT 46556 AS id UNION ALL SELECT 46564 UNION ALL SELECT 46568) AS s
WHERE NOT EXISTS (SELECT 1 FROM event_scripts AS e WHERE e.id = s.id AND e.command = 39 AND e.datalong = 92 AND e.datalong2 = 46554);
-- Expected: 3 rows inserted.
