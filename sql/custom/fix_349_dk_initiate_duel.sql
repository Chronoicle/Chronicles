-- #349 Death Knight start, Death's Challenge (12733): Death Knight Initiate 28406 runs far too fast, and a duel can stay at 1 HP forever.
--
-- Speed: speed_run 6.42857 -> 1.14286, the value of every other Acherus NPC.
--
-- Duel: 28406 used SmartAI. Its once-only "health 0-3 %" event was never re-armed after the walk home (#355), so every duel after an
-- initiate's first stayed at 1 HP; and SmartAI cannot bind the duel to the challenger (credit 29025 goes to the first player who hit it).
-- The initiate now uses the C++ script npc_death_knight_initiate (chapter1.cpp, rewritten for #349): one challenger bound by GUID when
-- the duel is accepted, only that player and units they control can hurt it, credit 29025 once to the challenger, the initiate wins
-- below 10 % of the challenger's health, and it resets (faction, gossip at home) when the duel ends or the challenger is gone.
-- The smart_scripts rows of 28406 / 2840600 stay in the table unused (AIName is cleared); the undo switches back to them.
-- Needs the worldserver build that contains the script, then a restart.

UPDATE `creature_template` SET `speed_run` = 1.14286, `AIName` = '', `ScriptName` = 'npc_death_knight_initiate'
WHERE `entry` = 28406 AND `speed_run` > 6.428 AND `speed_run` < 6.429 AND `AIName` = 'SmartAI' AND `ScriptName` = '';
-- Expected: 1 row changed.
