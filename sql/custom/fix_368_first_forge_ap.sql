-- #368 (Claude, forgefix): the first artifact-forge quest of every class ("empower your artifact" = buy one trait,
-- objective type 14, criterion CRITERIA_TYPE_OPEN_ARTIFACT_POWERS) needs 100 Artifact Power (ArtifactLevelXP.txt rank 1 = 100),
-- and nothing before it gives any. Same fix as #192 for Paladin (A United Force 38566): the quest just before each
-- forge quest, turned in after the artifact is held, rewards 100 AP (category 0 = no Artifact Knowledge bonus).
-- Player::RewardQuest gives it to the equipped or bagged artifact. Retail made the first trait a freebie.
--   Warrior 39530 -> 39192   Death Knight 39757 -> 39761   Demon Hunter 41062 -> 41064   Hunter 41053 -> 41047
--   Rogue 40994 -> 40995     Shaman 40225 -> 40276         Monk 40570 / 41003 / 42765 (one per spec) -> 40698
--   Priest 41015 -> 41017    Mage 41114 -> 41125           Warlock 40731 -> 40821        Druid 41255 -> 40651
UPDATE world.quest_template SET RewardArtifactXP = 100
WHERE ID IN (39530, 39757, 41062, 41053, 40994, 40225, 40570, 41003, 42765, 41015, 41114, 40731, 41255)
  AND RewardArtifactXP = 0 AND RewardArtifactXPMultiplier = 1 AND RewardArtifactCategoryID = 0;
