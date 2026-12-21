-- undo fix_368_first_forge_ap.sql
UPDATE world.quest_template SET RewardArtifactXP = 0
WHERE ID IN (39530, 39757, 41062, 41053, 40994, 40225, 40570, 41003, 42765, 41015, 41114, 40731, 41255)
  AND RewardArtifactXP = 100;

DELETE FROM world.conditions WHERE SourceTypeOrReferenceId = 19 AND SourceGroup = 0 AND SourceEntry = 40731 AND SourceId = 0
  AND ConditionTypeOrReference = 2 AND ConditionValue1 IN (128941, 128942, 128943) AND Comment LIKE '#368 %';
