-- undo #266: Hunter's Advantage row back to the previous values (option 0, bp0 0), only if it still has the fixed values.
UPDATE `spell_trigger` SET `option` = 0, `bp0` = 0 WHERE `spell_id` = 197178 AND `spell_trigger` = 211138 AND `option` = 1 AND `bp0` = -35;
