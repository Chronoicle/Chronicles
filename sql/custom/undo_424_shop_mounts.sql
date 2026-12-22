-- Undo for fix_424_shop_mounts.sql
START TRANSACTION;
DELETE FROM auth.donate_products WHERE id BETWEEN 13391 AND 14045;
DELETE FROM auth.donate_categories WHERE id IN (1205, 1206);
COMMIT;
