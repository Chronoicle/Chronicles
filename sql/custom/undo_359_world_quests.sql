-- #359 (owner OK 2026-12-21): world quests. Audit worldquests/REPORT.md 2026-12-21 (F1, F3, F4).
-- Needs a worldserver restart (world quest pool, conditions and game events are read at startup).
-- Undo of sql/custom/fix_359_world_quests.sql.

UPDATE world.conditions SET ConditionValue2 = 16
WHERE SourceTypeOrReferenceId = 19 AND SourceGroup = 0 AND SourceEntry = 43341 AND ConditionTypeOrReference = 5
  AND ConditionValue1 IN (1828, 1859, 1883, 1900, 1948) AND ConditionValue2 = 240;

UPDATE world.world_quest_update SET EventID = 206 WHERE QuestID = 42819 AND VariableID = 12007 AND EventID = 102;
UPDATE world.world_quest_update SET EventID = 208 WHERE QuestID = 43193 AND VariableID = 11979 AND EventID = 102;
UPDATE world.world_quest_update SET EventID = 210 WHERE QuestID = 46945 AND VariableID = 12963 AND EventID = 102;
UPDATE world.world_quest_update SET EventID = 211 WHERE QuestID = 47061 AND VariableID = 13427 AND EventID = 102;
UPDATE world.world_quest_update SET EventID = 212 WHERE QuestID = 42269 AND VariableID = 11682 AND EventID = 103;
UPDATE world.world_quest_update SET EventID = 213 WHERE QuestID = 42270 AND VariableID = 11683 AND EventID = 103;
UPDATE world.world_quest_update SET EventID = 214 WHERE QuestID = 43985 AND VariableID = 12389 AND EventID = 103;
UPDATE world.world_quest_update SET EventID = 215 WHERE QuestID = 43192 AND VariableID = 11978 AND EventID = 103;
UPDATE world.world_quest_update SET EventID = 216 WHERE QuestID = 43513 AND VariableID = 12250 AND EventID = 103;
UPDATE world.world_quest_update SET EventID = 217 WHERE QuestID = 46947 AND VariableID = 12938 AND EventID = 103;
UPDATE world.world_quest_update SET EventID = 221 WHERE QuestID = 44287 AND VariableID = 12418 AND EventID = 104;
UPDATE world.world_quest_update SET EventID = 222 WHERE QuestID = 42779 AND VariableID = 11973 AND EventID = 104;
UPDATE world.world_quest_update SET EventID = 223 WHERE QuestID = 43448 AND VariableID = 12210 AND EventID = 104;
UPDATE world.world_quest_update SET EventID = 224 WHERE QuestID = 43512 AND VariableID = 12249 AND EventID = 104;
UPDATE world.world_quest_update SET EventID = 225 WHERE QuestID = 46948 AND VariableID = 12939 AND EventID = 104;

DELETE FROM world.game_event_worldquest WHERE (eventEntry, quest, VariableID) IN (SELECT n.e, n.q, n.v FROM (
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
) n);

UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 40277 AND VariableID = 11430 AND AreaID = '7590';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 40279 AND VariableID = 11412 AND AreaID = '8332';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41225 AND VariableID = 10891 AND AreaID = '7729';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41239 AND VariableID = 10901 AND AreaID = '7728';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41243 AND VariableID = 10916 AND AreaID = '7731';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41252 AND VariableID = 10917 AND AreaID = '7833';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41266 AND VariableID = 10932 AND AreaID = '7334';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41270 AND VariableID = 10936 AND AreaID = '7617';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41275 AND VariableID = 10941 AND AreaID = '8337';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41279 AND VariableID = 10945 AND AreaID = '7840';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41287 AND VariableID = 10957 AND AreaID = '7355';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41290 AND VariableID = 10960 AND AreaID = '7352';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41292 AND VariableID = 10962 AND AreaID = '7600';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41297 AND VariableID = 10967 AND AreaID = '7803';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41304 AND VariableID = 10974 AND AreaID = '8039';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41316 AND VariableID = 10982 AND AreaID = '7600';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41317 AND VariableID = 10983 AND AreaID = '7803';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41333 AND VariableID = 10992 AND AreaID = '7558';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41338 AND VariableID = 10996 AND AreaID = '7600';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41343 AND VariableID = 11001 AND AreaID = '7944';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41344 AND VariableID = 11002 AND AreaID = '7803';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41522 AND VariableID = 11169 AND AreaID = '7637';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41523 AND VariableID = 11170 AND AreaID = '7844';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41524 AND VariableID = 11171 AND AreaID = '8087';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41605 AND VariableID = 11253 AND AreaID = '7637';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41609 AND VariableID = 11255 AND AreaID = '7729';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41610 AND VariableID = 11256 AND AreaID = '7352';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41611 AND VariableID = 11257 AND AreaID = '7334';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41612 AND VariableID = 11258 AND AreaID = '7668';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41613 AND VariableID = 11259 AND AreaID = '8332';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41615 AND VariableID = 11261 AND AreaID = '7541';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41616 AND VariableID = 11262 AND AreaID = '8231';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41642 AND VariableID = 11285 AND AreaID = '7803';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41666 AND VariableID = 11309 AND AreaID = '7803';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41669 AND VariableID = 11312 AND AreaID = '7355';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41670 AND VariableID = 11313 AND AreaID = '7600';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41675 AND VariableID = 11318 AND AreaID = '7355';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41676 AND VariableID = 11319 AND AreaID = '7600';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41678 AND VariableID = 11321 AND AreaID = '7803';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41766 AND VariableID = 11368 AND AreaID = '7924';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41860 AND VariableID = 11423 AND AreaID = '7647';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41861 AND VariableID = 11424 AND AreaID = '7746';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41886 AND VariableID = 11434 AND AreaID = '7590';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41914 AND VariableID = 11446 AND AreaID = '8400';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41944 AND VariableID = 11480 AND AreaID = '7847';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 41948 AND VariableID = 11490 AND AreaID = '7736';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 42062 AND VariableID = 11557 AND AreaID = '7590';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 42064 AND VariableID = 11559 AND AreaID = '7883';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 42067 AND VariableID = 11560 AND AreaID = '7563';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 42154 AND VariableID = 11626 AND AreaID = '7361';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 43346 AND VariableID = 23424 AND AreaID = '7664';
UPDATE world.world_quest_update SET AreaID = '' WHERE QuestID = 43607 AND VariableID = 12098 AND AreaID = '7571';
