-- Issue #405: 26364 Down with Crushcog! could not be finished. Objective 1 needs a kill credit of creature 42860
-- "Razlo Crushcog Kill Credit", but nothing in the world gives it: no spawn, no smart_scripts row, no KillCredit
-- field points at it. The only script of High Tinker Mekkatorque (42849, gossip menu 11662, option "I'm ready to
-- start the assault.") credits objective 2 (talk to him, credit 42849) and nothing else. The retail assault on
-- Razlo Crushcog (Razlo 42494 / 42839 / 43137, Crushcog Battle Suits) is not scripted at all and no sniff of it is on hand.
-- INTERIM: the same click also gives the 42860 credit, so the quest can be handed in. Replace by the real event when
-- its data is found. Undo: sql/custom/undo_405_26364_credit.sql. Live after a restart.
UPDATE world.smart_scripts SET link = 1 WHERE entryorguid = 42849 AND source_type = 0 AND id = 0 AND link = 0;
INSERT INTO world.smart_scripts (entryorguid, source_type, id, link, event_type, event_chance, action_type, action_param1, target_type, comment)
VALUES (42849, 0, 1, 0, 61, 100, 33, 42860, 7, 'Link - give Razlo Crushcog kill credit (interim, #405)');
