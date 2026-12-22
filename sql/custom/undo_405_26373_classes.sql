-- Undo for fix_405_26373_classes.sql
UPDATE world.quest_template_addon SET AllowableClasses = 256 WHERE ID = 26373 AND AllowableClasses = 0;
