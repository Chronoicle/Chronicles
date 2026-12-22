-- #64 donate_products.old_token: the normal price of a product on sale. The shop shows it struck through with the
-- discount, like the uwow shop; `token` stays the price that is charged. 0 = not on sale.
-- Apply before the worldserver build that reads it (its shop lists come back empty without the column). Safe with the
-- running worldserver (it names its columns). Idempotent. Undo: undo_64_shop_old_token.sql
SET @q = IF((SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = 'auth' AND TABLE_NAME = 'donate_products' AND COLUMN_NAME = 'old_token') = 0,
    'ALTER TABLE auth.donate_products ADD COLUMN `old_token` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT ''normal price while on sale, 0 = not on sale''', 'DO 0');
PREPARE s FROM @q; EXECUTE s; DEALLOCATE PREPARE s;
