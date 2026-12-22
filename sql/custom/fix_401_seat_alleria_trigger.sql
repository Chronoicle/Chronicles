-- #401 (Claude seat member, 2026-12-22): Seat of the Triumvirate, after Zuraal the Ascended Alleria (123743, guid
-- 12914817, phase 8683 = Zuraal DONE) never offers "We are ready.", so the void wall 273789 stays shut.
-- Undo: sql/custom/undo_401_seat_alleria_trigger.sql. Live with a worldserver restart (templates load at startup).
--
-- Chain (boss_zuraal_the_ascended.cpp): Alleria's AI removes her gossip flag at spawn. Only eventobject 1602
-- ("Alleria start assault conversation", guid 12003 at 5693.7 10756.1) gives it back: a player inside its radius
-- -> DoAction(2) -> conversation 5632 -> gossip flag 18 s later -> gossip -> wall spell + boss state ALLERIA1 DONE
-- -> door 273789 opens. The radius was 4 yards around a point 5.9 yards south of Alleria, toward the wall. Players
-- who come out of the corridor (ends near 5676 10760) and walk up to Alleria stop 6-10 yards from that point, so
-- nothing fires and she stays without gossip for the whole run. 20 yards covers every approach to her and to the wall;
-- the script still picks the nearest 123743 within 20 yards of the point, which is the waiting Alleria (5.9 yards),
-- not the running copy Zuraal summons (it never comes closer than 17.6 yards and despawns after 15 s).

UPDATE world.eventobject_template SET radius = 20 WHERE entry = 1602 AND radius = 4;
