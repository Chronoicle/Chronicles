-- #371 Order hall raid missions: the Tomb of Sargeras (1680-1683) and Antorus (1704, 1708-1710) missions give
-- four raid quest start items each in 7.3.5 (Wowhead mission pages), but mission_reward had PRIMARY KEY (MissionID)
-- and GarrisonMgr kept one row per mission, so these missions had no rows and could never be offered.
-- 1. Replace PRIMARY KEY (MissionID) by UNIQUE KEY MissionReward (MissionID, RewardItemID, CurrencyID), so a
--    mission can have several reward rows. Existing rows keep their values.
-- 2. Add the 32 item rows (ItemAmount 1, Unknown = the item's IconFileDataID from Item.db2, like the existing rows).
-- Needs the #371 core (GarrisonMgr keeps every row). An older core loads only one row per mission.
-- Idempotent. Takes effect after a worldserver restart. Run with the world schema selected; the ALTER commits
-- implicitly, so take a backup of mission_reward first. The key changes only when the table has exactly
-- PRIMARY KEY (MissionID); any other layout is left alone (the inserts then fail on a duplicate key, loudly).
SET @pk = (SELECT COUNT(*) = 1 AND MAX(`COLUMN_NAME`) = 'MissionID' FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mission_reward' AND INDEX_NAME = 'PRIMARY');
SET @q = IF(@pk, 'ALTER TABLE `mission_reward` DROP PRIMARY KEY, ADD UNIQUE KEY `MissionReward` (`MissionID`, `RewardItemID`, `CurrencyID`)', 'SELECT 1');
PREPARE s FROM @q; EXECUTE s; DEALLOCATE PREPARE s;

INSERT INTO `mission_reward` (`MissionID`, `RewardXP`, `RewardItemID`, `ItemAmount`, `CurrencyID`, `CurrencyValue`, `BonusAbilityID`, `KillCredit`, `Unknown`)
SELECT v.`MissionID`, 0, v.`ItemID`, 1, 0, 0, 0, 0, v.`Icon` FROM (
              SELECT 1680 AS `MissionID`, 147497 AS `ItemID`, 1526617 AS `Icon` -- Encrusted Naga Scale
    UNION ALL SELECT 1680, 147498, 1526617 UNION ALL SELECT 1680, 147499, 1526617 UNION ALL SELECT 1680, 147500, 1526617
    UNION ALL SELECT 1681, 147501, 1505957 -- Worshipper's Scrawlings
    UNION ALL SELECT 1681, 147502, 1505957 UNION ALL SELECT 1681, 147503, 1505957 UNION ALL SELECT 1681, 147504, 1505957
    UNION ALL SELECT 1682, 147505, 135864  -- Wailing Soul
    UNION ALL SELECT 1682, 147506, 135864  UNION ALL SELECT 1682, 147507, 135864  UNION ALL SELECT 1682, 147508, 135864
    UNION ALL SELECT 1683, 147509, 135824  -- Seal of the Deceiver
    UNION ALL SELECT 1683, 147510, 135824  UNION ALL SELECT 1683, 147511, 135824  UNION ALL SELECT 1683, 147512, 135824
    UNION ALL SELECT 1704, 152313, 237385  -- Azeroth Invasion Plans
    UNION ALL SELECT 1704, 152314, 237385  UNION ALL SELECT 1704, 152315, 237385  UNION ALL SELECT 1704, 152316, 237385
    UNION ALL SELECT 1708, 152317, 135568  -- Discharged Shock Lance
    UNION ALL SELECT 1708, 152318, 135568  UNION ALL SELECT 1708, 152319, 135568  UNION ALL SELECT 1708, 152320, 135568
    UNION ALL SELECT 1709, 152321, 666475  -- Sargerei Manifesto
    UNION ALL SELECT 1709, 152322, 666475  UNION ALL SELECT 1709, 152323, 666475  UNION ALL SELECT 1709, 152324, 666475
    UNION ALL SELECT 1710, 152325, 512905  -- Sanguine Argunite
    UNION ALL SELECT 1710, 152326, 512905  UNION ALL SELECT 1710, 152327, 512905  UNION ALL SELECT 1710, 152328, 512905
) v
WHERE NOT EXISTS (SELECT 1 FROM `mission_reward` r WHERE r.`MissionID` = v.`MissionID` AND r.`RewardItemID` = v.`ItemID`);
-- Expected: 32 rows inserted on the first run, 0 on a second run.

-- 3. Nighthold mission 1313 gives 140472 Ancient Nightborne Tome (Wowhead mission=1313; ItemSparse StartQuestID 43917),
--    not 140179 (starts no quest). Unknown = 140472 IconFileDataID.
UPDATE `mission_reward` SET `RewardItemID` = 140472, `Unknown` = 442732 WHERE `MissionID` = 1313 AND `RewardItemID` = 140179;
-- Expected: 1 row changed on the first run, 0 on a second run.
