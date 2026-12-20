-- Undo #283: 116670 had no spell_script_names row before the fix.
DELETE FROM world.spell_script_names WHERE spell_id = 116670 AND ScriptName = 'spell_monk_vivify';
