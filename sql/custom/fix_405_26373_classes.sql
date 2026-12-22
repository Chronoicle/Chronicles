-- Issue #405: 26373 On to Kharanos (follows 26364 Down with Crushcog!) was offered to Warlocks only
-- (quest_template_addon.AllowableClasses 256), so every other gnome class got no follow-up. Its text is not class
-- specific ("go to Kharanos and introduce yourself to Captain Tharran"), nothing else follows 26364, and Warcraft Wiki
-- lists it as a plain Gnome quest after Down with Crushcog!. Open it to all classes.
-- Undo: sql/custom/undo_405_26373_classes.sql. Live after a restart.
UPDATE world.quest_template_addon SET AllowableClasses = 0 WHERE ID = 26373 AND AllowableClasses = 256;
