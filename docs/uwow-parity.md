# uwow parity

Tracking issue: #243. Started 2026-12-19.

## Owner decision (Christian, 2026-12-19)

- Chronicles should match **uwow.biz's plain Legion x100 realm**: items, scaling, damage and core behaviour.
- Rates: **x100**, as on that realm.
- Legion Plus (uwow's seasonal realm with reworked classes, upgrade sparks, raid keys and so on) is **not** the target. It is listed below only as a source of ideas for later.
- After parity, Chronicles goes its own way. Every deliberate difference from uwow is recorded as an owner decision on an issue.

## What we already share with uwow

Chronicles is built on LegionCore, which is the uwow core leak of 2020 (see `README.LegionCore.md`). uwow's scripts and formulas as of 2020 are our base. Differences come from three places:

1. What uwow changed after 2020 (monthly fix lists on legionbugs.com).
2. What uwow kept out of the leak or keeps only in its database (creature tuning, loot, hotfix rows).
3. What Chronicles changed itself (see `CHANGES.md` and `docs/NOTES.md`).

Earlier comparisons, from `docs/NOTES.md`: Vault of the Wardens Mythic 0 and keystone health matched uwow after the September 2026 corrections. Karazhan and Cathedral of Eternal Night health and damage already matched.

## Where uwow's numbers can be measured

| Source | What it gives | Limits |
|---|---|---|
| Hotfix cache of a uwow client (`Cache/ADB/enUS/DBCache.bin`) | Rows the uwow server sent to override client tables: items, item stats and others | Only what that client has been sent |
| uwow client tables (DB2 files in its game storage, client build 26124) | Items, spells, spell effects, scaling tables as the uwow client sees them | Build 26124 against our 26972; layouts must be checked per table |
| World caches of a uwow client (`Cache/WDB`) | Creature, object and quest data seen in game | Only what was seen |
| In-game measurement on uwow (combat log, Details) | Creature health and damage, real spell damage | By hand, one encounter at a time |
| The 2020 leak (this repo's history) | Server formulas and scripts | State of 2020 |
| uwow's public pages | Rates, rules, fix lists | Russian; dates are approximate by their own words |

Server-only values (creature health and damage, loot tables, formulas) are not in any client file. They come from the leak or from measuring in game.

Raw extracts and dumps stay off GitHub. Only summaries and tools go in this repo.

## Comparison in progress

Read-only, no change to the realm or to any client:

- Hotfix cache: count rows per table, decode the item tables, compare with stock.
- Client tables: compare uwow's item, spell, scaling and game tables with the stock 26972 client, row by row.

Results will be added here as a table of differences, with one follow-up issue per group (items, spells, scaling tables, rates).

## Public facts about uwow (checked 2026-12-19)

- Realms: Legion x100, Legion x5, a "FUN" realm, and seasonal Legion Plus x100 worlds. Four worlds closed on 14 December 2026 with transfers into Legion x100.
- The Legion x100 rates we could confirm from uwow's own pages are for the seasonal realm: experience x100, reputation x5, drop x3 (January 2026 season). The plain realm's reputation, drop, honor, gold and profession rates still have to be confirmed in game.
- uwow's Legion development plan (2020) lists all class hall campaigns and all Broken Isles zones as fully rescripted. That state is what the leak contains.

Sources:

- https://uwow.biz/ (news), https://uwow.biz/index.php?do=servers (realms)
- https://legionbugs.com/category/legion (monthly fix lists since 2020)
- https://legionbugs.com/post/plan-dalnejshej-razrabotki-legion (development plan)
- http://uwowhead.ru/ (uwow's item and spell database)

## Legion Plus: ideas for later, not part of parity

- No random legendaries or random item upgrades. A currency buys legendaries and fixed +5 item level upgrades from Arcanomancer Vridiel (106655), with a cap that rises per raid stage.
- Artifact Power goes to all of a character's artifacts (Chronicles has this: #224, #230).
- All Legion raids scaled to Antorus level. Mythic raids scale for 10 to 20 players. Keystone-style "raid keys".
- Mythic+ with Warlords and Battle for Azeroth dungeons, new affixes, a rating and a weekly vault.
- Dungeon finder with NPC helpers and a mixed random dungeon for levels 15 to 100 (compare our party bots #65 and dungeon bots #140).
- World scaling for levels 1 to 100, Hardcore seasons, any race with any class.
- Large class reworks, mostly tanks.

Sources: https://uwow.biz/1089-novyy-sezonnyy-mir-legion-plus-x100.html, https://uwow.biz/1136-sezonnyy-mir-2027-legion-plus-x100.html, https://legionbugs.com/post/legion-plus-izmeneniya-klassov-2026, https://legionbugs.com/post/dinamicheski-masshtabiruemye-epohalnye-rejdy

## Open questions

- The plain Legion x100 realm's exact rates other than experience.
- Whether tables of client build 26124 can be compared field by field with build 26972.
- Which of uwow's post-2020 fixes matter most to players (the monthly lists are long).
