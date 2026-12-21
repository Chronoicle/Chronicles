-- Also undoes the mission 1313 item fix (140472 back to 140179).
-- Undo #371: remove the 32 ToS / Antorus raid mission reward rows and restore PRIMARY KEY (MissionID).
-- The key can only be restored while every mission has at most one row again (true after this delete unless
-- other multi-row missions were added since). Idempotent.
DELETE FROM `mission_reward` WHERE `MissionID` IN (1680, 1681, 1682, 1683, 1704, 1708, 1709, 1710)
    AND (`RewardItemID` BETWEEN 147497 AND 147512 OR `RewardItemID` BETWEEN 152313 AND 152328);
-- Expected: 32 rows deleted on the first run.
-- The primary key comes back only if no mission still has several rows; otherwise the unique key stays (both cores work with it).
SET @uk = (SELECT COUNT(*) > 0 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mission_reward' AND INDEX_NAME = 'MissionReward')
      AND (SELECT COUNT(*) FROM (SELECT `MissionID` FROM `mission_reward` GROUP BY `MissionID` HAVING COUNT(*) > 1) d) = 0;
SET @q = IF(@uk, 'ALTER TABLE `mission_reward` DROP INDEX `MissionReward`, ADD PRIMARY KEY (`MissionID`)', 'SELECT 1');
PREPARE s FROM @q; EXECUTE s; DEALLOCATE PREPARE s;
UPDATE `mission_reward` SET `RewardItemID` = 140179, `Unknown` = 0 WHERE `MissionID` = 1313 AND `RewardItemID` = 140472;
