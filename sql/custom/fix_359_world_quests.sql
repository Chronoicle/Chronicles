-- #359 (owner OK 2026-12-21): world quests. Audit worldquests/REPORT.md 2026-12-21 (F1, F3, F4).
-- Needs a worldserver restart (world quest pool, conditions and game events are read at startup).
-- Undo: sql/custom/undo_359_world_quests.sql. Every statement is guarded on the old values: a second run changes nothing.

-- F1: Uniting the Isles (43341) could only be taken at exactly Friendly (rank mask 16) with the five Broken Isles
-- factions; Honored or higher with any one of them blocked it. 240 = Friendly, Honored, Revered, Exalted (the mask
-- the other "Friendly or better" conditions in this DB use). ConditionMgr.cpp CONDITION_REPUTATION_RANK tests
-- ConditionValue2 & (1 << rank).
UPDATE world.conditions SET ConditionValue2 = 240
WHERE SourceTypeOrReferenceId = 19 AND SourceGroup = 0 AND SourceEntry = 43341 AND ConditionTypeOrReference = 5
  AND ConditionValue1 IN (1828, 1859, 1883, 1900, 1948) AND ConditionValue2 = 16;

-- F3: pool rows with an EventID are never picked by the random generator (QuestDataStoreMgr::CanBeActivate); they are
-- meant to be started by their game event (GameEventMgr::UpdateEventWorldQuest -> GenerateNewWorldQuest on start,
-- ResetWorldQuest on stop), which reads game_event_worldquest, empty until now.
-- The 15 world boss world quests pointed at events 206-225 that do not exist. They go to the world boss rotation that
-- spawns their bosses (102/103/104, one week each, fix_world_boss_rotation.sql), keeping the uwow grouping of their old
-- "numbers: 206-211 -> 102, 212-217 -> 103, 221-225 -> 104. Two bosses do not match their week: Withered J'im (102075)
-- spawns only with event 151 (1 h every 18 h) and Ana-Mouz (109943) spawns in weeks 102 and 104; their world quest
-- shows all week 104 (needs an in-game look).

UPDATE world.world_quest_update SET EventID = 102 WHERE QuestID = 42819 AND VariableID = 12007 AND EventID = 206; -- Humongris
UPDATE world.world_quest_update SET EventID = 102 WHERE QuestID = 43193 AND VariableID = 11979 AND EventID = 208; -- Calamir
UPDATE world.world_quest_update SET EventID = 102 WHERE QuestID = 46945 AND VariableID = 12963 AND EventID = 210; -- Si'vash
UPDATE world.world_quest_update SET EventID = 102 WHERE QuestID = 47061 AND VariableID = 13427 AND EventID = 211; -- Apocron
UPDATE world.world_quest_update SET EventID = 103 WHERE QuestID = 42269 AND VariableID = 11682 AND EventID = 212; -- Soultakers
UPDATE world.world_quest_update SET EventID = 103 WHERE QuestID = 42270 AND VariableID = 11683 AND EventID = 213; -- Nithogg
UPDATE world.world_quest_update SET EventID = 103 WHERE QuestID = 43985 AND VariableID = 12389 AND EventID = 214; -- Flotsam
UPDATE world.world_quest_update SET EventID = 103 WHERE QuestID = 43192 AND VariableID = 11978 AND EventID = 215; -- Levantus
UPDATE world.world_quest_update SET EventID = 103 WHERE QuestID = 43513 AND VariableID = 12250 AND EventID = 216; -- Na'zak
UPDATE world.world_quest_update SET EventID = 103 WHERE QuestID = 46947 AND VariableID = 12938 AND EventID = 217; -- Brutallus
UPDATE world.world_quest_update SET EventID = 104 WHERE QuestID = 44287 AND VariableID = 12418 AND EventID = 221; -- Withered J'im
UPDATE world.world_quest_update SET EventID = 104 WHERE QuestID = 42779 AND VariableID = 11973 AND EventID = 222; -- Shar'thos
UPDATE world.world_quest_update SET EventID = 104 WHERE QuestID = 43448 AND VariableID = 12210 AND EventID = 223; -- Drugon
UPDATE world.world_quest_update SET EventID = 104 WHERE QuestID = 43512 AND VariableID = 12249 AND EventID = 224; -- Ana-Mouz
UPDATE world.world_quest_update SET EventID = 104 WHERE QuestID = 46948 AND VariableID = 12939 AND EventID = 225; -- Malificus

-- One row per event-started world quest: fishing (15), Call of the Scarab (78), PvP brawl world quests (105-116),
-- world bosses (102-104), Argus Invasion Points (180-191, their scenario runs on these events in
-- invasion_point_argus.cpp), Thousand Boat Bash (307). Greater Invasion Points (150, old events 226-231) are left
-- out: no scenario script exists for them.
INSERT INTO world.game_event_worldquest (eventEntry, quest, VariableID)
SELECT n.e, n.q, n.v FROM (
  SELECT 15 AS e, 44765 AS q, 13203 AS v
  UNION ALL SELECT 78, 45651, 12955
  UNION ALL SELECT 78, 45654, 12956
  UNION ALL SELECT 78, 45655, 12957
  UNION ALL SELECT 78, 45656, 12958
  UNION ALL SELECT 78, 45657, 12958
  UNION ALL SELECT 78, 45674, 12976
  UNION ALL SELECT 78, 45675, 12977
  UNION ALL SELECT 78, 45736, 12955
  UNION ALL SELECT 78, 45737, 12956
  UNION ALL SELECT 78, 45738, 12957
  UNION ALL SELECT 78, 45739, 12958
  UNION ALL SELECT 78, 45740, 12958
  UNION ALL SELECT 78, 45741, 12976
  UNION ALL SELECT 78, 45742, 12977
  UNION ALL SELECT 102, 42819, 12007
  UNION ALL SELECT 102, 43193, 11979
  UNION ALL SELECT 102, 46945, 12963
  UNION ALL SELECT 102, 47061, 13427
  UNION ALL SELECT 103, 42269, 11682
  UNION ALL SELECT 103, 42270, 11683
  UNION ALL SELECT 103, 43192, 11978
  UNION ALL SELECT 103, 43513, 12250
  UNION ALL SELECT 103, 43985, 12389
  UNION ALL SELECT 103, 46947, 12938
  UNION ALL SELECT 104, 42779, 11973
  UNION ALL SELECT 104, 43448, 12210
  UNION ALL SELECT 104, 43512, 12249
  UNION ALL SELECT 104, 44287, 12418
  UNION ALL SELECT 104, 46948, 12939
  UNION ALL SELECT 105, 43247, 11084
  UNION ALL SELECT 106, 43248, 11084
  UNION ALL SELECT 107, 43183, 11084
  UNION ALL SELECT 108, 42070, 11084
  UNION ALL SELECT 109, 41227, 10893
  UNION ALL SELECT 110, 41257, 10893
  UNION ALL SELECT 111, 43601, 11187
  UNION ALL SELECT 112, 43600, 11187
  UNION ALL SELECT 113, 41420, 10893
  UNION ALL SELECT 114, 41421, 10893
  UNION ALL SELECT 115, 43599, 11187
  UNION ALL SELECT 116, 43598, 11187
  UNION ALL SELECT 180, 49098, 14064
  UNION ALL SELECT 181, 49091, 14245
  UNION ALL SELECT 182, 49099, 14063
  UNION ALL SELECT 183, 48982, 14246
  UNION ALL SELECT 184, 49096, 14060
  UNION ALL SELECT 185, 49091, 14062
  UNION ALL SELECT 186, 49098, 14243
  UNION ALL SELECT 187, 49097, 14065
  UNION ALL SELECT 188, 48982, 14061
  UNION ALL SELECT 189, 49099, 14244
  UNION ALL SELECT 190, 49096, 14247
  UNION ALL SELECT 191, 49097, 14242
  UNION ALL SELECT 307, 45806, 13008
  UNION ALL SELECT 307, 45807, 13009
  UNION ALL SELECT 307, 45808, 13012
  UNION ALL SELECT 307, 45809, 13010
  UNION ALL SELECT 307, 45810, 13011
  UNION ALL SELECT 307, 45811, 13011
) n
WHERE NOT EXISTS (SELECT 1 FROM world.game_event_worldquest g WHERE g.eventEntry = n.e AND g.quest = n.q AND g.VariableID = n.v);

-- F4: these world quests had no area to be picked up in: no AreaGroupID, no world_quest_update.AreaID and no spawn
-- of an objective creature or object in their zone (QuestDataStoreMgr::AddWorldQuestTask), so entering the place
-- never added them to the log. Area = the area of the spawn nearest to the quest's own POI point (quest_poi_points,
-- map 1220; nearest spawn 0-35 yd away). For 41239 and 41669 the other pool row of the same quest already had this
-- area. Profession, fishing and pet battle quests, plus the rares 43346 (Ealdis) and 43607 (Brogozog).
UPDATE world.world_quest_update SET AreaID = '7590' WHERE QuestID = 40277 AND VariableID = 11430 AND AreaID = ''; -- info 115 zone 7502, 4 yd
UPDATE world.world_quest_update SET AreaID = '8332' WHERE QuestID = 40279 AND VariableID = 11412 AND AreaID = ''; -- info 115 zone 7558, 3 yd
UPDATE world.world_quest_update SET AreaID = '7729' WHERE QuestID = 41225 AND VariableID = 10891 AND AreaID = ''; -- info 119 zone 7503, 11 yd
UPDATE world.world_quest_update SET AreaID = '7728' WHERE QuestID = 41239 AND VariableID = 10901 AND AreaID = ''; -- info 124 zone 7503, 5 yd
UPDATE world.world_quest_update SET AreaID = '7731' WHERE QuestID = 41243 AND VariableID = 10916 AND AreaID = ''; -- info 130 zone 7503, 8 yd
UPDATE world.world_quest_update SET AreaID = '7833' WHERE QuestID = 41252 AND VariableID = 10917 AND AreaID = ''; -- info 130 zone 7503, 9 yd
UPDATE world.world_quest_update SET AreaID = '7334' WHERE QuestID = 41266 AND VariableID = 10932 AND AreaID = ''; -- info 130 zone 7334, 13 yd
UPDATE world.world_quest_update SET AreaID = '7617' WHERE QuestID = 41270 AND VariableID = 10936 AND AreaID = ''; -- info 130 zone 7558, 0 yd
UPDATE world.world_quest_update SET AreaID = '8337' WHERE QuestID = 41275 AND VariableID = 10941 AND AreaID = ''; -- info 130 zone 7541, 6 yd
UPDATE world.world_quest_update SET AreaID = '7840' WHERE QuestID = 41279 AND VariableID = 10945 AND AreaID = ''; -- info 130 zone 7637, 3 yd
UPDATE world.world_quest_update SET AreaID = '7355' WHERE QuestID = 41287 AND VariableID = 10957 AND AreaID = ''; -- info 119 zone 7334, 0 yd
UPDATE world.world_quest_update SET AreaID = '7352' WHERE QuestID = 41290 AND VariableID = 10960 AND AreaID = ''; -- info 119 zone 7334, 6 yd
UPDATE world.world_quest_update SET AreaID = '7600' WHERE QuestID = 41292 AND VariableID = 10962 AND AreaID = ''; -- info 119 zone 7558, 0 yd
UPDATE world.world_quest_update SET AreaID = '7803' WHERE QuestID = 41297 AND VariableID = 10967 AND AreaID = ''; -- info 119 zone 7541, 0 yd
UPDATE world.world_quest_update SET AreaID = '8039' WHERE QuestID = 41304 AND VariableID = 10974 AND AreaID = ''; -- info 119 zone 7637, 5 yd
UPDATE world.world_quest_update SET AreaID = '7600' WHERE QuestID = 41316 AND VariableID = 10982 AND AreaID = ''; -- info 120 zone 7558, 0 yd
UPDATE world.world_quest_update SET AreaID = '7803' WHERE QuestID = 41317 AND VariableID = 10983 AND AreaID = ''; -- info 120 zone 7541, 0 yd
UPDATE world.world_quest_update SET AreaID = '7558' WHERE QuestID = 41333 AND VariableID = 10992 AND AreaID = ''; -- info 124 zone 7558, 27 yd
UPDATE world.world_quest_update SET AreaID = '7600' WHERE QuestID = 41338 AND VariableID = 10996 AND AreaID = ''; -- info 124 zone 7558, 0 yd
UPDATE world.world_quest_update SET AreaID = '7944' WHERE QuestID = 41343 AND VariableID = 11001 AND AreaID = ''; -- info 124 zone 7541, 12 yd
UPDATE world.world_quest_update SET AreaID = '7803' WHERE QuestID = 41344 AND VariableID = 11002 AND AreaID = ''; -- info 124 zone 7541, 0 yd
UPDATE world.world_quest_update SET AreaID = '7637' WHERE QuestID = 41522 AND VariableID = 11169 AND AreaID = ''; -- info 119 zone 7637, 2 yd
UPDATE world.world_quest_update SET AreaID = '7844' WHERE QuestID = 41523 AND VariableID = 11170 AND AreaID = ''; -- info 119 zone 7637, 2 yd
UPDATE world.world_quest_update SET AreaID = '8087' WHERE QuestID = 41524 AND VariableID = 11171 AND AreaID = ''; -- info 119 zone 7637, 3 yd
UPDATE world.world_quest_update SET AreaID = '7637' WHERE QuestID = 41605 AND VariableID = 11253 AND AreaID = ''; -- info 130 zone 7637, 7 yd
UPDATE world.world_quest_update SET AreaID = '7729' WHERE QuestID = 41609 AND VariableID = 11255 AND AreaID = ''; -- info 130 zone 7503, 5 yd
UPDATE world.world_quest_update SET AreaID = '7352' WHERE QuestID = 41610 AND VariableID = 11256 AND AreaID = ''; -- info 130 zone 7334, 3 yd
UPDATE world.world_quest_update SET AreaID = '7334' WHERE QuestID = 41611 AND VariableID = 11257 AND AreaID = ''; -- info 130 zone 7334, 7 yd
UPDATE world.world_quest_update SET AreaID = '7668' WHERE QuestID = 41612 AND VariableID = 11258 AND AreaID = ''; -- info 130 zone 7558, 7 yd
UPDATE world.world_quest_update SET AreaID = '8332' WHERE QuestID = 41613 AND VariableID = 11259 AND AreaID = ''; -- info 130 zone 7558, 11 yd
UPDATE world.world_quest_update SET AreaID = '7541' WHERE QuestID = 41615 AND VariableID = 11261 AND AreaID = ''; -- info 130 zone 7541, 20 yd
UPDATE world.world_quest_update SET AreaID = '8231' WHERE QuestID = 41616 AND VariableID = 11262 AND AreaID = ''; -- info 130 zone 7637, 4 yd
UPDATE world.world_quest_update SET AreaID = '7803' WHERE QuestID = 41642 AND VariableID = 11285 AND AreaID = ''; -- info 117 zone 7541, 0 yd
UPDATE world.world_quest_update SET AreaID = '7803' WHERE QuestID = 41666 AND VariableID = 11309 AND AreaID = ''; -- info 126 zone 7541, 0 yd
UPDATE world.world_quest_update SET AreaID = '7355' WHERE QuestID = 41669 AND VariableID = 11312 AND AreaID = ''; -- info 123 zone 7334, 0 yd
UPDATE world.world_quest_update SET AreaID = '7600' WHERE QuestID = 41670 AND VariableID = 11313 AND AreaID = ''; -- info 123 zone 7558, 0 yd
UPDATE world.world_quest_update SET AreaID = '7355' WHERE QuestID = 41675 AND VariableID = 11318 AND AreaID = ''; -- info 122 zone 7334, 0 yd
UPDATE world.world_quest_update SET AreaID = '7600' WHERE QuestID = 41676 AND VariableID = 11319 AND AreaID = ''; -- info 122 zone 7558, 0 yd
UPDATE world.world_quest_update SET AreaID = '7803' WHERE QuestID = 41678 AND VariableID = 11321 AND AreaID = ''; -- info 122 zone 7541, 0 yd
UPDATE world.world_quest_update SET AreaID = '7924' WHERE QuestID = 41766 AND VariableID = 11368 AND AreaID = ''; -- info 115 zone 7503, 9 yd
UPDATE world.world_quest_update SET AreaID = '7647' WHERE QuestID = 41860 AND VariableID = 11423 AND AreaID = ''; -- info 115 zone 7558, 35 yd
UPDATE world.world_quest_update SET AreaID = '7746' WHERE QuestID = 41861 AND VariableID = 11424 AND AreaID = ''; -- info 115 zone 7558, 27 yd
UPDATE world.world_quest_update SET AreaID = '7590' WHERE QuestID = 41886 AND VariableID = 11434 AND AreaID = ''; -- info 115 zone 7502, 4 yd
UPDATE world.world_quest_update SET AreaID = '8400' WHERE QuestID = 41914 AND VariableID = 11446 AND AreaID = ''; -- info 115 zone 7637, 5 yd
UPDATE world.world_quest_update SET AreaID = '7847' WHERE QuestID = 41944 AND VariableID = 11480 AND AreaID = ''; -- info 115 zone 7541, 10 yd
UPDATE world.world_quest_update SET AreaID = '7736' WHERE QuestID = 41948 AND VariableID = 11490 AND AreaID = ''; -- info 115 zone 7541, 10 yd
UPDATE world.world_quest_update SET AreaID = '7590' WHERE QuestID = 42062 AND VariableID = 11557 AND AreaID = ''; -- info 115 zone 7502, 5 yd
UPDATE world.world_quest_update SET AreaID = '7883' WHERE QuestID = 42064 AND VariableID = 11559 AND AreaID = ''; -- info 115 zone 7503, 2 yd
UPDATE world.world_quest_update SET AreaID = '7563' WHERE QuestID = 42067 AND VariableID = 11560 AND AreaID = ''; -- info 115 zone 7541, 5 yd
UPDATE world.world_quest_update SET AreaID = '7361' WHERE QuestID = 42154 AND VariableID = 11626 AND AreaID = ''; -- info 115 zone 7334, 6 yd
UPDATE world.world_quest_update SET AreaID = '7664' WHERE QuestID = 43346 AND VariableID = 23424 AND AreaID = ''; -- info 136 zone 7558, 10 yd
UPDATE world.world_quest_update SET AreaID = '7571' WHERE QuestID = 43607 AND VariableID = 12098 AND AreaID = ''; -- info 135 zone 7334, 4 yd
