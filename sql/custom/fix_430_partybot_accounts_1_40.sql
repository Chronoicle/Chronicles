-- 40 bot accounts PARTYBOT1@BOT .. PARTYBOT40@BOT for the artifact and quest test bots (#430). The accounts of the old
-- server (partybot1..144) did not move with the realm. One account holds one bot: 36 specs, plus spares, because a new
-- test character is made before the previous one of its race and class is deleted.
-- Same columns the core's account create fills (username, sha_pass_hash, joindate). The hash is random (one per account), so no password
-- logs in: bot sessions have no socket and never authenticate. No GM level. Read live (FreeBotAccount), no restart needed.
-- Undo: undo_430_partybot_accounts_1_40.sql
INSERT IGNORE INTO auth.account (username, sha_pass_hash, joindate)
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 40)
SELECT CONCAT('PARTYBOT', i, '@BOT'), UPPER(SHA2(CONCAT(i, HEX(RANDOM_BYTES(32))), 256)), NOW() FROM n;
