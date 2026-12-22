-- Undo fix_64_shop_old_token.sql: drops donate_products.old_token with the normal prices in it. Only together with going
-- back to a worldserver from before it: a newer one needs the column for its shop lists. Idempotent.
SET @q = IF((SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = 'auth' AND TABLE_NAME = 'donate_products' AND COLUMN_NAME = 'old_token') = 1,
    'ALTER TABLE auth.donate_products DROP COLUMN `old_token`', 'DO 0');
PREPARE s FROM @q; EXECUTE s; DEALLOCATE PREPARE s;
