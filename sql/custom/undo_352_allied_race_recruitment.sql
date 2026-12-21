-- #352: undo of sql/custom/fix_352_allied_race_recruitment.sql. Live with a worldserver restart.
-- Characters that already completed a gate quest keep it in character_queststatus_rewarded.

UPDATE world.quest_template SET Flags = Flags & ~0x400
WHERE ID IN (47957, 47958, 48602, 48603) AND Flags = 33621000;

DELETE FROM world.creature_queststarter WHERE id = 129914 AND quest IN (49756, 48079);
DELETE FROM world.creature_questender WHERE id = 129914 AND quest = 49756;

DELETE FROM world.conditions WHERE SourceTypeOrReferenceId = 33 AND SourceEntry IN (752, 753, 783, 784) AND Comment LIKE '#352 %';
