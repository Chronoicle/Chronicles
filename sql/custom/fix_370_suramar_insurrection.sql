-- #370 Suramar: Insurrection chapters and A Change of Seasons (Claude team member suramarfix, 2026-12-21).
-- Undo: sql/custom/undo_370_suramar_insurrection.sql. Live with a worldserver restart.
--
-- F1 BLOCKER. The nine "Insurrection: <chapter>" quests 45271..45287 had no giver. In 7.3.5 the hidden 1-hour buff
-- 232262 "7.1 Suramar Chapter Quests" pushed them (9x QUEST_START plus a server-side dummy aura, Wowhead spell=232262);
-- nothing casts it here. Every gate quest is "Speak with First Arcanist Thalyssra", has no objectives and already
-- ends at Thalyssra 115736 (45271 also at 97140), and its PrevQuestID already names the last quest of the chapter
-- before it (45272 <- 44955, 45277 <- 44814, 45278 <- 44756, 45280 <- 44845, 45281 <- 44790, 45282 <- 45317,
-- 45285 <- 44833, 45287 <- 45064). So Thalyssra offers each gate only when its chapter is due, and players who
-- finished a chapter before this fix get the next one too (a push on reward would skip them).
-- 115736 is visible from 45260 on (phase 4480, then 4481 after 44833); she already gives 45261..45269.
-- 45271 (PrevQuestID 0, needs achievement 11124 via conditions 19) goes to 97140, the giver of 45260.
INSERT INTO world.creature_queststarter (id, quest)
SELECT 115736, t.ID FROM world.quest_template t
WHERE t.ID IN (45272, 45277, 45278, 45280, 45281, 45282, 45285, 45287)
  AND NOT EXISTS (SELECT 1 FROM world.creature_queststarter s WHERE s.quest = t.ID);

INSERT INTO world.creature_queststarter (id, quest)
SELECT 97140, t.ID FROM world.quest_template t
WHERE t.ID = 45271
  AND NOT EXISTS (SELECT 1 FROM world.creature_queststarter s WHERE s.quest = t.ID);

-- F2 MAJOR. Suramar Refugees 111901 (objective of 45260..45269) and the rest of the Insurrection camp are in phase 7901
-- (phase_definitions 7637/123), which shows only after 40972 (Moon Guard side story) or 43532 (Nighthold raid quest).
-- 45260 One Day at a Time is due right after 43568 Arcan'dor, so add an OR group: 43568 rewarded.
INSERT INTO world.conditions (SourceTypeOrReferenceId, SourceGroup, SourceEntry, SourceId, ElseGroup, ConditionTypeOrReference, ConditionTarget,
  ConditionValue1, ConditionValue2, ConditionValue3, NegativeCondition, ErrorTextId, ScriptName, Comment)
SELECT 23, 7637, 123, 0, 3, 8, 0, 43568, 0, 0, 0, 0, '', 'Phase 7901 Insurrection camp: Arcan''dor 43568 rewarded (#370)'
FROM world.phase_definitions p
WHERE p.zoneId = 7637 AND p.entry = 123 AND p.phaseId = '7901'
  AND NOT EXISTS (SELECT 1 FROM world.conditions c WHERE c.SourceTypeOrReferenceId = 23 AND c.SourceGroup = 7637
                  AND c.SourceEntry = 123 AND c.ElseGroup = 3);

-- F3 MAJOR. 43502 A Change of Seasons had PrevQuestID 43362, the Emerald Nightmare raid quest (kill Xavius). Wowhead
-- lists 43502 as the first quest of its series with no requirement; it locked Arcan'dor and all of Insurrection.
UPDATE world.quest_template_addon SET PrevQuestID = 0 WHERE ID = 43502 AND PrevQuestID = 43362;
