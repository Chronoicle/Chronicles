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
