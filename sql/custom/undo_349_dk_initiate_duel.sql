-- Undo of fix_349_dk_initiate_duel.sql: Death Knight Initiate 28406 back to SmartAI and speed_run 6.42857. Needs a worldserver restart.

UPDATE `creature_template` SET `speed_run` = 6.42857, `AIName` = 'SmartAI', `ScriptName` = ''
WHERE `entry` = 28406 AND `speed_run` > 1.1428 AND `speed_run` < 1.1429 AND `AIName` = '' AND `ScriptName` = 'npc_death_knight_initiate';
