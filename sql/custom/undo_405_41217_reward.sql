-- Undo for fix_405_41217_reward.sql
UPDATE world.quest_template SET RewardItem1 = 134123, RewardAmount1 = 1
WHERE ID = 41217 AND RewardItem1 = 0 AND RewardChoiceItemID1 = 134123;
