-- #66: We Meet at Light's Hope 42811 (Retribution, taken from Tyrosus 91144 in the Ashbringer scenario) could not be turned in.
-- Both steps after the flight were tied to 38576, the version of the quest for the other two specializations.
-- Needs a worldserver restart (conditions are read at startup). Undo: sql/custom/undo_66_ashbringer_turn_in.sql.
-- Only adds alternative ElseGroups; the 38576 rows stay. A second run changes nothing.

DELETE FROM world.conditions WHERE Comment LIKE '#66 42811:%' AND
  ((SourceTypeOrReferenceId = 22 AND SourceGroup = 1 AND SourceEntry = 118 AND SourceId = 13 AND ElseGroup = 1) OR
   (SourceTypeOrReferenceId = 23 AND SourceGroup = 139 AND SourceEntry = 3 AND SourceId = 0 AND ElseGroup IN (3, 4, 5)));

INSERT INTO world.conditions (SourceTypeOrReferenceId, SourceGroup, SourceEntry, SourceId, ElseGroup, ConditionTypeOrReference,
  ConditionTarget, ConditionValue1, ConditionValue2, ConditionValue3, NegativeCondition, ErrorTextId, ScriptName, Comment) VALUES
-- 1) Objective 100337 (enter the Sanctum): event object 118 at the chapel casts the credit spell 197423.
(22, 1, 118, 13, 1, 9, 0, 42811, 0, 0, 0, 0, '', '#66 42811: chapel credit while the quest is taken'),
-- 2) The only turn-in NPC, Tyrosus 100031 in the Sanctum, is in phase 4689 (phase_definitions zone 139, entry 3).
--    Same three cases as 38576: taken, complete, and turned in until he has been spoken to for A United Force 38566,
--    which he also starts.
(23, 139, 3, 0, 3, 9, 0, 42811, 0, 0, 0, 0, '', '#66 42811: Tyrosus phase, quest taken'),
(23, 139, 3, 0, 4, 28, 0, 42811, 0, 0, 0, 0, '', '#66 42811: Tyrosus phase, quest complete'),
(23, 139, 3, 0, 5, 8, 0, 42811, 0, 0, 0, 0, '', '#66 42811: Tyrosus phase, quest turned in'),
(23, 139, 3, 0, 5, 8, 0, 38566, 0, 0, 1, 0, '', '#66 42811: Tyrosus phase, 38566 not turned in'),
(23, 139, 3, 0, 5, 28, 0, 38566, 0, 0, 1, 0, '', '#66 42811: Tyrosus phase, 38566 not complete'),
(23, 139, 3, 0, 5, 41, 0, 38566, 100031, 1, 1, 0, '', '#66 42811: Tyrosus phase, 38566 first objective not done');
