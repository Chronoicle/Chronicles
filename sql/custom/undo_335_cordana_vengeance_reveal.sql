-- Undo fix_335_cordana_vengeance_reveal.sql (Refs #335): the row did not exist before.
DELETE FROM world.areatrigger_actions WHERE entry = 4948 AND customEntry = 0 AND id = 4 AND amount = 100351;
