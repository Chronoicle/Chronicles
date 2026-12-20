-- #283 Lunar Glide 217153 (Mistweaver legendary): the extra Vivify 116670 target is for Uplifting Trance 197206 only.
-- The spell_target_filter row for 116670 adds the target whenever the caster has 217153. The new script
-- spell_monk_vivify keeps the list at 3 targets when 197206 is missing. The filter rows stay as they are.
-- Takes effect after a worldserver restart (no .reload).
DELETE FROM world.spell_script_names WHERE spell_id = 116670 AND ScriptName = 'spell_monk_vivify';
INSERT INTO world.spell_script_names (spell_id, ScriptName) VALUES (116670, 'spell_monk_vivify');
