-- Undo for fix_405_41217_reward.sql
UPDATE world.quest_template SET RewardChoiceItemID1 = 134123, RewardChoiceItemQuantity1 = 1
WHERE ID = 41217 AND RewardItem1 = 134123 AND RewardChoiceItemID1 = 0;
