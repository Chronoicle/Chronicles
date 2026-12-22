-- Undo for fix_424_test_mounts.sql
START TRANSACTION;
DELETE FROM hotfixes.creature_model_data WHERE ID IN (10767, 14692);
DELETE FROM hotfixes.creature_display_info WHERE ID IN (94672, 83632, 119480);
DELETE FROM hotfixes.mount WHERE ID IN (1039, 1311, 2176);
DELETE FROM hotfixes.mount_x_display WHERE ID IN (961, 1287, 2494);
DELETE FROM hotfixes.spell WHERE ID IN (264058, 315014, 447213);
DELETE FROM hotfixes.spell_misc WHERE ID IN (337226, 389620, 739628);
DELETE FROM hotfixes.spell_effect WHERE ID IN (707213, 798453, 1145069);
DELETE FROM hotfixes.spell_categories WHERE ID IN (68359, 89288);
DELETE FROM hotfixes.spell_interrupts WHERE ID IN (130438, 145125, 207827);
DELETE FROM hotfixes.spell_x_spell_visual WHERE ID IN (251941, 281789);
DELETE FROM hotfixes.hotfix_data WHERE Id BETWEEN 2345212 AND 2345238;
COMMIT;
