-- Issue #405: 26364 Down with Crushcog! could not be finished. Objective 1 needs a kill credit of creature 42860
-- "Razlo Crushcog Kill Credit", but nothing in the world gives it: no spawn, no smart_scripts row, no KillCredit
-- field points at it. The only script of High Tinker Mekkatorque (42849, gossip menu 11662, option "I'm ready to
-- start the assault.") credits objective 2 (talk to him) and nothing else. The retail assault on Razlo Crushcog
-- (Razlo 42494 / 42839 / 43137, Crushcog Battle Suits) is not scripted and no sniff of it is on hand.
-- INTERIM (owner decision 2026-12-22): talking to Mekkatorque completes 26364 until the fight exists. Action 15
-- (AreaExploredOrEventHappens) completes the quest only for the player who clicked, and only if 26364 is in his log
-- and not yet complete: no group members get it (a kill credit action would spill over to the group, review of
-- 2026-12-22). It writes a deprecation line to the player log at each use; harmless.
-- Undo: sql/custom/undo_405_26364_credit.sql. Live after a restart.
-- The script loader skips action 15 unless the quest has SpecialFlags 2 (exploration or event). Remove the flag again
-- when the real fight is built (#420).
UPDATE world.quest_template_addon SET SpecialFlags = 2 WHERE ID = 26364 AND SpecialFlags = 0;
UPDATE world.smart_scripts SET link = 1 WHERE entryorguid = 42849 AND source_type = 0 AND id = 0 AND link = 0;
DELETE FROM world.smart_scripts WHERE entryorguid = 42849 AND source_type = 0 AND id = 1 AND link = 0 AND action_type = 15 AND action_param1 = 26364;
INSERT INTO world.smart_scripts (entryorguid, source_type, id, link, event_type, event_chance, action_type, action_param1, target_type, comment)
VALUES (42849, 0, 1, 0, 61, 100, 15, 26364, 7, 'Link - complete 26364 for the clicking player (interim until the Crushcog fight exists, #405)');
