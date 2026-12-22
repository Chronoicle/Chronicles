-- #427 (Claude for Gabriel): Druid, Feral artifact chain, Seeds of Renewal (42438) could not be completed.
-- It needs 3 Tel'andu Seeds (item 140772). The only source is "Search the Body" (224870 / 224876 / 224883) on three dead
-- Ashen, and those creatures had no template, no spawn and no spellclick. Needs a worldserver restart.

-- Dead, not attackable, clickable: same flags and aura as the searchable dead Shala'nir Druid 97548 (130966 = feign death).
INSERT INTO world.creature_template (entry, minlevel, maxlevel, exp, HealthScalingExpansion, faction, unit_class, unit_flags, unit_flags2, WorldEffects, PassiveSpells) VALUES
(113000, 110, 110, 6, 6, 35, 1, 537133824, 2049, '', ''), -- Asthalor Duskmoon
(113002, 110, 110, 6, 6, 35, 1, 537133824, 2049, '', ''), -- Iyseelar Dewsong
(113006, 110, 110, 6, 6, 35, 1, 537133824, 2049, '', ''); -- Emtheas Trueeye

INSERT INTO world.creature_template_addon (entry, bytes1, auras) VALUES
(113000, 262144, '130966'),
(113002, 262144, '130966'),
(113006, 262144, '130966');

-- Positions are derived, not sniffed: three Felflame Minion pairs (372004/372006, 372008/372009, 372025/372026) face a
-- point with nothing on it, while every other group faces a Legion Flames. Which druid lies at which point is a guess.
-- Phase 6581 is the attack on Ashamane's Fall (42428 taken until 42440 is complete).
INSERT INTO world.creature (guid, id, map, zoneId, areaId, spawnMask, phaseMask, PhaseId, position_x, position_y, position_z, orientation, spawntimesecs) VALUES
(25683800, 113000, 1220, 7558, 7710, 1, 1, '6581', 3439.2, 5592.2, 310.7, 1.5, 180),
(25683801, 113002, 1220, 7558, 7710, 1, 1, '6581', 3435.8, 5642.9, 310.5, 5.5, 180),
(25683802, 113006, 1220, 7558, 7710, 1, 1, '6581', 3359.1, 5622.1, 313.7, 5.6, 180);

-- The player casts the search on the body.
INSERT INTO world.npc_spellclick_spells (npc_entry, spell_id, cast_flags, user_type, add_npc_flag) VALUES
(113000, 224870, 1, 0, 1),
(113002, 224876, 1, 0, 1),
(113006, 224883, 1, 0, 1);

-- Only on the quest, and each body once (its own hidden objective is not done yet).
INSERT INTO world.conditions (SourceTypeOrReferenceId, SourceGroup, SourceEntry, SourceId, ElseGroup, ConditionTypeOrReference,
  ConditionTarget, ConditionValue1, ConditionValue2, ConditionValue3, NegativeCondition, ErrorTextId, ScriptName, Comment) VALUES
(18, 113000, 224870, 0, 0, 9, 0, 42438, 0, 0, 0, 0, '', '#427 Asthalor Duskmoon: Seeds of Renewal taken'),
(18, 113000, 224870, 0, 0, 41, 0, 42438, 113000, 1, 1, 0, '', '#427 Asthalor Duskmoon: not searched yet'),
(18, 113002, 224876, 0, 0, 9, 0, 42438, 0, 0, 0, 0, '', '#427 Iyseelar Dewsong: Seeds of Renewal taken'),
(18, 113002, 224876, 0, 0, 41, 0, 42438, 113002, 1, 1, 0, '', '#427 Iyseelar Dewsong: not searched yet'),
(18, 113006, 224883, 0, 0, 9, 0, 42438, 0, 0, 0, 0, '', '#427 Emtheas Trueeye: Seeds of Renewal taken'),
(18, 113006, 224883, 0, 0, 41, 0, 42438, 113006, 1, 1, 0, '', '#427 Emtheas Trueeye: not searched yet');

-- Leftover text from an earlier build. Empty = the client shows the item name, as on 7,878 other item objectives.
UPDATE world.quest_objectives_locale SET Description = ''
WHERE ID = 284218 AND locale = 'enUS' AND Description = 'Fires extinguished';
