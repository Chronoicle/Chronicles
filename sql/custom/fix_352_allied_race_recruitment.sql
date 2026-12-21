-- #352 (owner decision 2026-12-21: allied races are earned the retail way; Claude team member alliedfix, 2026-12-21).
-- Data half of the allied race recruitment fix; the code half (same branch) auto-starts The Call for Allies at 110,
-- lets a flag quest completed by a spell credit its criteria, and re-enables the server allied race check.
-- Undo: sql/custom/undo_352_allied_race_recruitment.sql. Live with a worldserver restart (quest data is not reloaded).
--
-- 1. Gate quests. PlayerChoice 308 / 322 (A Choice of Allies 50242 / 50239) casts 247978 / 247980 / 251724 / 251725,
--    QUEST_COMPLETE on the hidden quests 47957 Highmountain, 47958 Nightborne, 48602 Void Elf, 48603 Lightforged.
--    They are never in the quest log, so Spell::EffectQuestComplete only marks them done with QUEST_FLAGS_TRACKING
--    (0x400, "serverside flag quest"). Without it the choice did nothing: 50242 / 50239 ("Choose an ally to pursue",
--    criteria type 27 on these quests) and the first race quests (PrevQuestID = these quests) never opened.
UPDATE world.quest_template SET Flags = Flags | 0x400
WHERE ID IN (47957, 47958, 48602, 48603) AND Flags = 33619976;

-- 2. Highmountain: Dark Forces (49756) and Return to Highmountain (48079) are given only by Honor Guard 130773, which
--    has no spawn (Wowhead: "location unknown"), so the chain stopped after Shadow Over Thunder Bluff (48067).
--    Baine Bloodhoof 129914 (Thunder Bluff, phase 8495 from 48066 until 48079 is rewarded) already ends 48067; he now
--    also gives and takes 49756 and gives 48079, so RewardNextQuest offers them at his turn-in. 130773 rows stay.
INSERT INTO world.creature_queststarter (id, quest)
SELECT 129914, 49756 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM world.creature_queststarter WHERE id = 129914 AND quest = 49756);
INSERT INTO world.creature_queststarter (id, quest)
SELECT 129914, 48079 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM world.creature_queststarter WHERE id = 129914 AND quest = 48079);
INSERT INTO world.creature_questender (id, quest)
SELECT 129914, 49756 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM world.creature_questender WHERE id = 129914 AND quest = 49756);

-- 3. Choice responses (review of PR #363). PlayerChoice responses 752 / 753 / 783 / 784 already need the retail unlock
--    requirement achievements 12445-12448 (CriteriaTree: Exalted with the race's faction + the zone achievement), and
--    the core now honours CONDITION_SOURCE_TYPE_PLAYER_CHOICE_RESPONS (33) when it shows a choice and again when the
--    response arrives. Each response also needs: its choice quest in the log (A Choice of Allies 50242 / 50239, or
--    A Second Ally for the Cause 50254 / 50248 as ElseGroup 1), no ally chosen for that quest yet (objective
--    65016 / 64946 / 65104 / 65024 not done), and its own gate quest not done (so the second choice offers only the
--    other race). ElseGroup 1 repeats the achievement row because condition groups are ORed.
--    The first SELECT names every column: MySQL needs unique derived-table column names.
INSERT INTO world.conditions (SourceTypeOrReferenceId, SourceGroup, SourceEntry, SourceId, ElseGroup, ConditionTypeOrReference, ConditionTarget,
  ConditionValue1, ConditionValue2, ConditionValue3, NegativeCondition, ErrorTextId, ScriptName, Comment)
SELECT * FROM (
SELECT 33 AS SourceTypeOrReferenceId, 0 AS SourceGroup, 752 AS SourceEntry, 0 AS SourceId, 0 AS ElseGroup, 9 AS ConditionTypeOrReference,
  0 AS ConditionTarget, 50242 AS ConditionValue1, 0 AS ConditionValue2, 0 AS ConditionValue3, 0 AS NegativeCondition, 0 AS ErrorTextId,
  '' AS ScriptName, '#352 Highmountain: choice quest 50242 in the log' AS Comment
UNION ALL SELECT 33, 0, 752, 0, 0, 41, 0, 50242, 65016, 0, 1, 0, '', '#352 Highmountain: ally of 50242 not chosen yet'
UNION ALL SELECT 33, 0, 752, 0, 0, 8, 0, 47957, 0, 0, 1, 0, '', '#352 Highmountain: gate 47957 not done'
UNION ALL SELECT 33, 0, 752, 0, 1, 17, 0, 12445, 0, 0, 0, 0, '', '#352 Highmountain: unlock requirements achievement'
UNION ALL SELECT 33, 0, 752, 0, 1, 9, 0, 50254, 0, 0, 0, 0, '', '#352 Highmountain: choice quest 50254 in the log'
UNION ALL SELECT 33, 0, 752, 0, 1, 41, 0, 50254, 65104, 0, 1, 0, '', '#352 Highmountain: ally of 50254 not chosen yet'
UNION ALL SELECT 33, 0, 752, 0, 1, 8, 0, 47957, 0, 0, 1, 0, '', '#352 Highmountain: gate 47957 not done'
UNION ALL SELECT 33, 0, 753, 0, 0, 9, 0, 50242, 0, 0, 0, 0, '', '#352 Nightborne: choice quest 50242 in the log'
UNION ALL SELECT 33, 0, 753, 0, 0, 41, 0, 50242, 65016, 0, 1, 0, '', '#352 Nightborne: ally of 50242 not chosen yet'
UNION ALL SELECT 33, 0, 753, 0, 0, 8, 0, 47958, 0, 0, 1, 0, '', '#352 Nightborne: gate 47958 not done'
UNION ALL SELECT 33, 0, 753, 0, 1, 17, 0, 12446, 0, 0, 0, 0, '', '#352 Nightborne: unlock requirements achievement'
UNION ALL SELECT 33, 0, 753, 0, 1, 9, 0, 50254, 0, 0, 0, 0, '', '#352 Nightborne: choice quest 50254 in the log'
UNION ALL SELECT 33, 0, 753, 0, 1, 41, 0, 50254, 65104, 0, 1, 0, '', '#352 Nightborne: ally of 50254 not chosen yet'
UNION ALL SELECT 33, 0, 753, 0, 1, 8, 0, 47958, 0, 0, 1, 0, '', '#352 Nightborne: gate 47958 not done'
UNION ALL SELECT 33, 0, 783, 0, 0, 9, 0, 50239, 0, 0, 0, 0, '', '#352 Void Elf: choice quest 50239 in the log'
UNION ALL SELECT 33, 0, 783, 0, 0, 41, 0, 50239, 64946, 0, 1, 0, '', '#352 Void Elf: ally of 50239 not chosen yet'
UNION ALL SELECT 33, 0, 783, 0, 0, 8, 0, 48602, 0, 0, 1, 0, '', '#352 Void Elf: gate 48602 not done'
UNION ALL SELECT 33, 0, 783, 0, 1, 17, 0, 12447, 0, 0, 0, 0, '', '#352 Void Elf: unlock requirements achievement'
UNION ALL SELECT 33, 0, 783, 0, 1, 9, 0, 50248, 0, 0, 0, 0, '', '#352 Void Elf: choice quest 50248 in the log'
UNION ALL SELECT 33, 0, 783, 0, 1, 41, 0, 50248, 65024, 0, 1, 0, '', '#352 Void Elf: ally of 50248 not chosen yet'
UNION ALL SELECT 33, 0, 783, 0, 1, 8, 0, 48602, 0, 0, 1, 0, '', '#352 Void Elf: gate 48602 not done'
UNION ALL SELECT 33, 0, 784, 0, 0, 9, 0, 50239, 0, 0, 0, 0, '', '#352 Lightforged: choice quest 50239 in the log'
UNION ALL SELECT 33, 0, 784, 0, 0, 41, 0, 50239, 64946, 0, 1, 0, '', '#352 Lightforged: ally of 50239 not chosen yet'
UNION ALL SELECT 33, 0, 784, 0, 0, 8, 0, 48603, 0, 0, 1, 0, '', '#352 Lightforged: gate 48603 not done'
UNION ALL SELECT 33, 0, 784, 0, 1, 17, 0, 12448, 0, 0, 0, 0, '', '#352 Lightforged: unlock requirements achievement'
UNION ALL SELECT 33, 0, 784, 0, 1, 9, 0, 50248, 0, 0, 0, 0, '', '#352 Lightforged: choice quest 50248 in the log'
UNION ALL SELECT 33, 0, 784, 0, 1, 41, 0, 50248, 65024, 0, 1, 0, '', '#352 Lightforged: ally of 50248 not chosen yet'
UNION ALL SELECT 33, 0, 784, 0, 1, 8, 0, 48603, 0, 0, 1, 0, '', '#352 Lightforged: gate 48603 not done'
) AS n
WHERE NOT EXISTS (SELECT 1 FROM world.conditions WHERE SourceTypeOrReferenceId = 33 AND SourceEntry IN (752, 753, 783, 784) AND Comment LIKE '#352 %');
