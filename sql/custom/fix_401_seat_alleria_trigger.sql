-- #401 (Claude seat member, 2026-12-22, revised after review): Seat of the Triumvirate, after Zuraal the Ascended
-- Alleria (123743, guid 12914817, PhaseId 8683 = Zuraal DONE) never offers "We are ready.", so the void wall 273789
-- stays shut. Undo: sql/custom/undo_401_seat_alleria_trigger.sql. Live with a worldserver restart.
--
-- Chain (boss_zuraal_the_ascended.cpp): Alleria's AI removes her gossip flag at spawn. Only eventobject 1602
-- (guid 12003, script eventobject_sott_alleria_conversation) gives it back: player inside radius + Zuraal DONE +
-- FindNearestCreature(123743, 20) from the event object -> DoAction(2) -> conversation 5632 -> gossip flag 18 s
-- later -> gossip -> boss state ALLERIA1 DONE -> door 273789 opens.
--
-- Cause: the event object had no PhaseId, Alleria has 8683. Between two non-player objects InSamePhaseId rejects
-- empty against non-empty (Object.cpp InSamePhaseId), and IsWithinDistInMap uses it, so the search never found her
-- at any radius. Its 4-yard circle was also 5.9 yards from her, toward the wall.
--
-- Fix: the event object gets PhaseId 8683. Then it finds only the waiting Alleria (not the unphased running copy
-- Zuraal summons), and a player sets it off only once the player has 8683, i.e. after Zuraal is DONE (phase
-- definition 8910/3). Its centre moves onto Alleria and the radius becomes 8: anyone close enough to talk to her
-- (5 yards) is inside, and with object sizes it reaches ~10 yards, short of the wall origin (10.7 yards flat,
-- 11.6 in 3D from her).

UPDATE world.eventobject SET PhaseId = '8683', position_x = 5693.68, position_y = 10762, position_z = 23.3071
  WHERE guid = 12003 AND id = 1602 AND PhaseId = '';
UPDATE world.eventobject_template SET radius = 8 WHERE entry = 1602 AND radius = 4;
