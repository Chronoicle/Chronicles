-- Undo of fix_64_uwow_catalogue.sql: the four tables were empty before it. Bought morphs and the purchase history stay.
START TRANSACTION;
DELETE FROM auth.donate_products WHERE id BETWEEN 10000 AND 13390;
DELETE FROM auth.donate_categories WHERE id BETWEEN 1000 AND 1950;
DELETE FROM auth.donate_bundle_items WHERE bundle IN (1, 2);
DELETE FROM auth.donate_ilvl_prices WHERE ilvl IN (865, 875, 885, 895, 905, 915, 925, 935, 945, 955, 965, 975, 985);
COMMIT;
