-- Undo fix_430_partybot_accounts_1_40.sql. First `.partybot artifacttest stop`, and delete the Qt* test characters on these
-- accounts in game (.character erase), or they stay in characters.characters without an account.
DELETE FROM auth.account WHERE username REGEXP '^PARTYBOT([1-9]|[1-3][0-9]|40)@BOT$';
