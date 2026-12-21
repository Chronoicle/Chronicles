-- #347 Death Knight start: three spell_area auras never apply because quest_end_status = 32.
-- SpellArea::IsFitToRequirements (SpellMgr.cpp) needs quest_end_status & (1 << status of quest_end); 32 = 1 << QUEST_STATUS_FAILED,
-- so these rows fit only while the end quest is failed: never. 11 = NONE | COMPLETE | INCOMPLETE ("until the end quest is rewarded").
--   53081 Scarlet Crusade Disguise, areas 4359 / 4360, 12755 A Meeting With Fate -> 12756 The Scarlet Onslaught Emerges
--   53107 area 4298, 12757 Scarlet Armies Approach... -> 12779 An End To All Things...
--   58354 area 4281, 13165 Taking Back Acherus -> 13188 Where Kings Walk / 13189 Warchief's Blessing
-- Changes exactly those rows, only while they still have the old value. Takes effect after a worldserver restart (no .reload).
UPDATE `spell_area` SET `quest_end_status` = 11 WHERE `quest_end_status` = 32 AND (
       (`spell` = 53081 AND `area` IN (4359, 4360) AND `quest_start` = 12755 AND `quest_end` = 12756)
    OR (`spell` = 53107 AND `area` = 4298 AND `quest_start` = 12757 AND `quest_end` = 12779)
    OR (`spell` = 58354 AND `area` = 4281 AND `quest_start` = 13165 AND `quest_end` IN (13188, 13189)));
-- Expected: 5 rows changed.
