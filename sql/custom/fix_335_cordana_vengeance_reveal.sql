-- Vault of the Wardens, Cordana Felsong (Refs #335, Claude 2026-12-20). Undo: undo_335_cordana_vengeance_reveal.sql
-- Avatars of Vengeance (100351) are now Veiled in Shadow (204461) when summoned (boss_cordana.cpp, JustSummoned).
-- The dungeon journal (section 12399) says they "must be revealed by Elune's Light". Elune's Light's areatrigger
-- 4948 already removes 204461 from the Avatar of Shadow (104293, id 0) and the Creeping Doom spirits (100336, id 1)
-- on enter. This row does the same for the Avatar of Vengeance (copy of id 0, filter `amount` = 100351).
-- The realm export of 19 Dec 2026 has ids 0 to 3 for entry 4948, customEntry 0; id 4 is free.
-- Apply together with the core change: without this row a veiled Avatar could not be revealed.
INSERT INTO world.areatrigger_actions (entry, customEntry, id, moment, actionType, targetFlags, spellId, maxCharges, hasAura, hasAura2, hasAura3, hasspell, chargeRecoveryTime, scaleStep, scaleMin, scaleMax, scaleVisualUpdate, hitMaxCount, amount, onDespawn, auraCaster, minDistance, comment) VALUES
(4948, 0, 4, 1025, 1, 262144, 204461, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 100351, 0, 0, 0, 'Cordana - Elunes: reveal Avatar of Vengeance');
