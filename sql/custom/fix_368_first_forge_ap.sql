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

-- Warlock 40731 has no prerequisite (only RewardNextQuest of 40712/41156), so it could be taken and turned in before
-- the artifact and the 100 AP would be lost (RewardQuest skips it without an artifact). Offer it only to a Warlock who
-- carries one of the three artifacts (equipped or in bags, not the bank: RewardQuest pays AP only there): Scepter of Sargeras 128941, Ulthalesh 128942, Skull of the Man'ari 128943.
INSERT IGNORE INTO world.conditions (SourceTypeOrReferenceId, SourceGroup, SourceEntry, SourceId, ElseGroup, ConditionTypeOrReference,
  ConditionTarget, ConditionValue1, ConditionValue2, ConditionValue3, NegativeCondition, ErrorTextId, ScriptName, Comment) VALUES
(19, 0, 40731, 0, 0, 2, 0, 128941, 1, 0, 0, 0, '', '#368 40731 needs a Warlock artifact: Scepter of Sargeras'),
(19, 0, 40731, 0, 1, 2, 0, 128942, 1, 0, 0, 0, '', '#368 40731 needs a Warlock artifact: Ulthalesh'),
(19, 0, 40731, 0, 2, 2, 0, 128943, 1, 0, 0, 0, '', '#368 40731 needs a Warlock artifact: Skull of the Man''ari');
