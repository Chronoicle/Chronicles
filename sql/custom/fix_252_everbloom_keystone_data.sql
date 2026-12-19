-- fix_252_everbloom_keystone_data.sql
-- #252 WP6: The Everbloom (map 1279, MapChallengeMode 168, scenario 430) as a Mythic keystone dungeon, uwow values.
--
-- !!! APPLY ONLY AFTER WP1 (crash guard) IS LIVE. !!!
-- The MapChallengeMode row below sets Flags 4. Any row with Flags other than 2 joins the random keystone pool
-- (DB2Stores.cpp:1694). With Dungeon.WeightedMythicKeystone.Enabled = 0 the pick is uniform, so Everbloom keys would be handed out,
-- and without WP1 the missing start position / scenario paths can crash the worldserver (ASSERT in Scenario::CreateChallenge).
--
-- Run with the mysql client in default mode (aborts on the first error). The file is one transaction; every INSERT is
-- a plain INSERT so an existing row (primary key) makes it fail instead of overwriting. Tables: hotfixes.* and scenario_data.
-- Run the pre-check SELECTs from the WP2 report first; all must return 0 rows.
--
-- Overlay rows replace the whole record, so every column is written: stock value unless a "differs" comment says uwow changed it.
-- hotfix_data Ids 2344539-2344558 (2344524-2344538 are used by fix_252_sbg_keystone_data.sql; the ranges do not overlap, either file can go first). Timestamp 0 as in sql/old/hotfixes/0003.
-- Undo: undo_252_everbloom_keystone_data.sql.
-- NOT in this file (needs a code/owner decision): credit of the Ancient Protectors encounter 1757, see the WP6 report.
START TRANSACTION;

-- map_challenge_mode (table hash 0xC5261662)
--   168: differs from stock: CriteriaCount1 3600->1980, CriteriaCount2 1800->1584, CriteriaCount3 1050->1188, Flags 2->4
INSERT INTO hotfixes.map_challenge_mode (ID, Name, MapID, CriteriaCount1, CriteriaCount2, CriteriaCount3, Flags) VALUES
(168, 'The Everbloom', 1279, 1980, 1584, 1188, 4);

-- scenario (table hash 0xD052232A)
--   430: differs from stock: Flags 1->3
INSERT INTO hotfixes.scenario (ID, Name, AreaTableID, Flags, Type) VALUES
(430, 'The Everbloom', 0, 3, 1);

-- criteria_tree (table hash 0x0A1B99C2)
--   35410: differs from stock: Amount 1->25, OrderIndex 0->9
--   35411: differs from stock: Description Enemies->Enemy Forces, Amount 30->300, Operator 5->9
--   35412: differs from stock: Amount 50->4, OrderIndex 1->4
--   40311: differs from stock: Amount 50->4, OrderIndex 2->7
--   40312: differs from stock: Amount 50->3, OrderIndex 3->5
--   40313: differs from stock: Amount 50->1, OrderIndex 4->10
--   40314: differs from stock: Amount 50->5, OrderIndex 5->6
--   40315: differs from stock: Amount 50->5, OrderIndex 6->14
--   40316: differs from stock: Amount 50->5, OrderIndex 7->15
--   40317: differs from stock: Amount 50->5, OrderIndex 8->13
--   40318: differs from stock: Amount 50->8, OrderIndex 9->8
--   40319: differs from stock: Amount 50->8, OrderIndex 10->16
--   40322: differs from stock: Parent 35409->0
--   66002: NEW record (not in stock)
--   66003: NEW record (not in stock)
INSERT INTO hotfixes.criteria_tree (ID, Description, Amount, Flags, Operator, CriteriaID, Parent, OrderIndex) VALUES
(35410, '', 25, 0, 0, 26554, 35411, 9),
(35411, 'Enemy Forces', 300, 0, 9, 0, 35409, 5),
(35412, '', 4, 0, 0, 26555, 35411, 4),
(40311, '', 4, 0, 0, 26556, 35411, 7),
(40312, '', 3, 0, 0, 26557, 35411, 5),
(40313, '', 1, 0, 0, 26558, 35411, 10),
(40314, '', 5, 0, 0, 26559, 35411, 6),
(40315, '', 5, 0, 0, 26560, 35411, 14),
(40316, '', 5, 0, 0, 26561, 35411, 15),
(40317, '', 5, 0, 0, 26562, 35411, 13),
(40318, '', 8, 0, 0, 26563, 35411, 8),
(40319, '', 8, 0, 0, 26564, 35411, 16),
(40322, 'Xeri''tac', 1, 0, 0, 25277, 0, 2),
(66002, '', 3, 0, 0, 43000, 35411, 11),
(66003, '', 3, 0, 0, 43001, 35411, 12);

-- criteria (table hash 0xA87A5BB9)
--   26558: differs from stock: Asset 81983->81864
--   43000: NEW record (not in stock)
--   43001: NEW record (not in stock)
INSERT INTO hotfixes.criteria (ID, Asset, StartAsset, FailAsset, ModifierTreeId, StartTimer, EligibilityWorldStateId, Type, StartEvent, FailEvent, Flags, EligibilityWorldStateValue) VALUES
(26558, 81864, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
(43000, 82039, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
(43001, 212981, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

-- hotfix_data: one row per changed record so connected clients fetch it
INSERT INTO hotfixes.hotfix_data (Id, TableHash, RecordID, Timestamp, Deleted) VALUES
(2344539, 3307607650, 168, 0, 0),
(2344540, 3495043882, 430, 0, 0),
(2344541, 169580994, 35410, 0, 0),
(2344542, 169580994, 35411, 0, 0),
(2344543, 169580994, 35412, 0, 0),
(2344544, 169580994, 40311, 0, 0),
(2344545, 169580994, 40312, 0, 0),
(2344546, 169580994, 40313, 0, 0),
(2344547, 169580994, 40314, 0, 0),
(2344548, 169580994, 40315, 0, 0),
(2344549, 169580994, 40316, 0, 0),
(2344550, 169580994, 40317, 0, 0),
(2344551, 169580994, 40318, 0, 0),
(2344552, 169580994, 40319, 0, 0),
(2344553, 169580994, 40322, 0, 0),
(2344554, 169580994, 66002, 0, 0),
(2344555, 169580994, 66003, 0, 0),
(2344556, 2826591161, 26558, 0, 0),
(2344557, 2826591161, 43000, 0, 0),
(2344558, 2826591161, 43001, 0, 0);

-- world: Scenario::CreateChallenge looks the scenario up by (MapID, difficulty 8 = Mythic keystone)
INSERT INTO scenario_data (ScenarioID, MapID, DifficultyID, Team, Class, LfgDungeonID) VALUES
(430, 1279, 8, 0, 0, 0);

COMMIT;
