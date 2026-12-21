-- Undo for fix_358_legionfall_campaign.sql (#358): restores the old values of every row the fix changed.
UPDATE world.quest_objectives SET Amount = 10 WHERE ID = 289574 AND QuestID = 46769 AND ObjectID = 120317 AND Amount = 3;
UPDATE world.quest_objectives SET Amount = 100 WHERE ID = 290021 AND QuestID = 47139 AND ObjectID = 147582 AND Amount = 50;

UPDATE world.smart_scripts SET event_flags = event_flags & ~0x80
WHERE entryorguid = 120183 AND source_type = 0 AND id IN (3, 5, 7) AND event_type = 62 AND event_param1 = 120183
  AND action_type = 215 AND action_param1 = 1342 AND event_flags = 0x80;
INSERT INTO world.gossip_menu_option (MenuID, OptionID, OptionNpc, OptionText, OptionBroadcastTextID, ActionMenuID, ActionPoiID, BoxCoded, BoxMoney, BoxText, BoxBroadcastTextID, VerifiedBuild) VALUES
(120183, 4, 5, 'Mage Tower: Contribute 100 war supplies.', 0, 0, 0, 0, 0, 'You pay |cFF9400D3[100 Legionfall War Supplies]|r', 0, 0),
(120183, 5, 5, 'Command Center: Contribute 100 war supplies.', 0, 0, 0, 0, 0, 'You pay |cFF9400D3[100 Legionfall War Supplies]|r', 0, 0),
(120183, 6, 5, 'Nether Disruptor: Contribute 100 war supplies.', 0, 0, 0, 0, 0, 'You pay |cFF9400D3[100 Legionfall War Supplies]|r', 0, 0);

UPDATE world.quest_template_addon SET PrevQuestID = 0, SpecialFlags = SpecialFlags & ~1
WHERE ID IN (46277, 46735, 46736) AND PrevQuestID = 46286 AND SpecialFlags & 1 = 1;

INSERT INTO world.creature_queststarter (id, quest) VALUES (116302, 47067);
UPDATE world.quest_template_addon SET PrevQuestID = 47067 WHERE ID IN (46286, 46832) AND PrevQuestID = 46734;
