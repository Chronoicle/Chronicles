-- Undo of fix_347_dk_spell_area_end_status.sql: puts quest_end_status back to 32 on the same 5 rows.
UPDATE `spell_area` SET `quest_end_status` = 32 WHERE `quest_end_status` = 11 AND (
       (`spell` = 53081 AND `area` IN (4359, 4360) AND `quest_start` = 12755 AND `quest_end` = 12756)
    OR (`spell` = 53107 AND `area` = 4298 AND `quest_start` = 12757 AND `quest_end` = 12779)
    OR (`spell` = 58354 AND `area` = 4281 AND `quest_start` = 13165 AND `quest_end` IN (13188, 13189)));
