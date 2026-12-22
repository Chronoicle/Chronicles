-- Issue #405: 41217 The Future of Gnomeregan (gnome Hunter) gave its reward twice. quest_template listed item 134123
-- both as RewardItem1 (always given) and as the only RewardChoiceItemID1 (chosen at hand-in), so the player got two.
-- The four parallel class quests with explicit item rewards (26197, 26199, 26202, 26203) all use a single choice item:
-- keep the choice, clear the fixed reward. Same row shape exists on 40988 (a cooking quest, not reported, left alone).
-- Undo: sql/custom/undo_405_41217_reward.sql. Live after a restart.
UPDATE world.quest_template SET RewardItem1 = 0, RewardAmount1 = 0
WHERE ID = 41217 AND RewardItem1 = 134123 AND RewardAmount1 = 1 AND RewardChoiceItemID1 = 134123;
