-- fix_252_sbg_keystone_data.sql
-- #252 WP2: Shadowmoon Burial Grounds (map 1176, MapChallengeMode 165, scenario 428) as a Mythic keystone dungeon, uwow values.
--
-- !!! APPLY ONLY AFTER WP1 (crash guard) IS LIVE. !!!
-- The MapChallengeMode row below sets Flags 4. Any row with Flags other than 2 joins the random keystone pool
-- (DB2Stores.cpp:1694). With Dungeon.WeightedMythicKeystone.Enabled = 0 the pick is uniform, so SBG keys would be handed out,
-- and without WP1 the missing start position / scenario paths can crash the worldserver (ASSERT in Scenario::CreateChallenge).
--
-- Run with the mysql client in default mode (aborts on the first error). The file is one transaction; every INSERT is
-- a plain INSERT so an existing row (primary key) makes it fail instead of overwriting. Tables: hotfixes.* and scenario_data.
-- Run the pre-check SELECTs from the WP2 report first; all must return 0 rows.
--
-- Overlay rows replace the whole record, so every column is written: stock value unless a "differs" comment says uwow changed it.
-- hotfix_data Ids 2344524-2344538 (current max was 2344523 on 2026-12-19). Timestamp 0 as in sql/old/hotfixes/0003.
-- Undo: undo_252_sbg_keystone_data.sql.
START TRANSACTION;

-- map_challenge_mode (table hash 0xC5261662)
--   165: differs from stock: CriteriaCount1 3600->1980, CriteriaCount2 1800->1584, CriteriaCount3 1050->1188, Flags 2->4
INSERT INTO hotfixes.map_challenge_mode (ID, Name, MapID, CriteriaCount1, CriteriaCount2, CriteriaCount3, Flags) VALUES
(165, 'Shadowmoon Burial Grounds', 1176, 1980, 1584, 1188, 4);

-- scenario (table hash 0xD052232A)
--   428: differs from stock: Flags 1->3
INSERT INTO hotfixes.scenario (ID, Name, AreaTableID, Flags, Type) VALUES
(428, 'Shadowmoon Burial Grounds', 0, 3, 1);

-- criteria_tree (table hash 0x0A1B99C2)
--   35403: differs from stock: Description Enemies->Enemy Forces, Amount 36->300, Operator 5->9
--   35404: differs from stock: Amount 1->6
--   39362: differs from stock: Amount 1->3
--   39363: differs from stock: Amount 1->5
--   39364: differs from stock: Amount 1->5
--   39365: differs from stock: Amount 1->10
--   39366: differs from stock: Amount 1->5
--   39368: differs from stock: Amount 1->6, OrderIndex 7->6
--   39369: differs from stock: Amount 1->4, OrderIndex 8->7
--   39370: differs from stock: Amount 1->6, OrderIndex 9->8
--   39371: differs from stock: Amount 1->8, OrderIndex 10->9
--   66026: NEW record (not in stock)
INSERT INTO hotfixes.criteria_tree (ID, Description, Amount, Flags, Operator, CriteriaID, Parent, OrderIndex) VALUES
(35403, 'Enemy Forces', 300, 0, 9, 0, 35401, 4),
(35404, '', 6, 0, 0, 26008, 35403, 0),
(39362, '', 3, 0, 0, 26009, 35403, 1),
(39363, '', 5, 0, 0, 26010, 35403, 2),
(39364, '', 5, 0, 0, 26011, 35403, 3),
(39365, '', 10, 0, 0, 26012, 35403, 4),
(39366, '', 5, 0, 0, 26013, 35403, 5),
(39368, '', 6, 0, 0, 26015, 35403, 6),
(39369, '', 4, 0, 0, 26016, 35403, 7),
(39370, '', 6, 0, 0, 26017, 35403, 8),
(39371, '', 8, 0, 0, 26018, 35403, 9),
(66026, '', 1, 0, 0, 40006, 35403, 10);

-- criteria (table hash 0xA87A5BB9)
--   40006: NEW record (not in stock)
INSERT INTO hotfixes.criteria (ID, Asset, StartAsset, FailAsset, ModifierTreeId, StartTimer, EligibilityWorldStateId, Type, StartEvent, FailEvent, Flags, EligibilityWorldStateValue) VALUES
(40006, 77006, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

-- hotfix_data: one row per changed record so connected clients fetch it
INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordID, Timestamp, Deleted) VALUES
(2344524, 3307607650, 165, 0, 0),
(2344525, 3495043882, 428, 0, 0),
(2344526, 169580994, 35403, 0, 0),
(2344527, 169580994, 35404, 0, 0),
(2344528, 169580994, 39362, 0, 0),
(2344529, 169580994, 39363, 0, 0),
(2344530, 169580994, 39364, 0, 0),
(2344531, 169580994, 39365, 0, 0),
(2344532, 169580994, 39366, 0, 0),
(2344533, 169580994, 39368, 0, 0),
(2344534, 169580994, 39369, 0, 0),
(2344535, 169580994, 39370, 0, 0),
(2344536, 169580994, 39371, 0, 0),
(2344537, 169580994, 66026, 0, 0),
(2344538, 2826591161, 40006, 0, 0);

-- world: Scenario::CreateChallenge looks the scenario up by (MapID, difficulty 8 = Mythic keystone)
INSERT INTO scenario_data (ScenarioID, MapID, DifficultyID, Team, Class, LfgDungeonID) VALUES
(428, 1176, 8, 0, 0, 0);

COMMIT;
