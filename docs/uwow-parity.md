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

## Comparison results (2026-12-19, read-only)

Two comparisons were run against a stock 26972 client. Nothing was changed on the realm or on any client. The full reports, scripts and row-level TSV files are on Christian's PC in `Documents\Codex\uwow-parity-20261219\` (`casc\REPORT.md` and `dbcache\REPORT.md`); they stay off GitHub.

Table layouts of client build 26124 and build 26972 are the same (no layout hash differs), so rows compare field by field.

### The base numbers are stock

The uwow client holds two families of game data, both named build 26124. Which one the client loads for the Legion x100 realm could not be proven from disk. In both families:

- The tables that turn item level into stats are equal to stock, value for value: RandPropPoints, ItemArmorTotal, ItemArmorQuality, ItemArmorShield, all ItemDamage tables, ItemSparse, SandboxScaling.
- Every game table present in both clients is byte-identical: CombatRatings, CombatRatingsMultByILvl, NpcTotalHp and NpcDamageByClass (all expansions), SpellScaling, ArmorMitigationByLvl, HpPerSta, ChallengeModeHealth, ChallengeModeDamage, ItemSocketCostPerLevel, ArtifactLevelXP, ArtifactKnowledgeMultiplier, xp.
- ArtifactPower, PvpScalingEffect and PvpTalent are identical.

So uwow does not rescale items, ratings, creatures or keystones through the client. With the same core formulas (the leak), the remaining differences are in server data and in the list below.

### What does differ

| Where | Difference | Meaning for parity |
|---|---|---|
| Client, family A (smaller) | SpellEffect: 119 existing rows changed (51 base points, 45 PvP multipliers), 1,955 added. SpellMisc: 43 changed. ItemEffect: 3 changed. 38 cosmetic tables | A short list of spell tuning changes to review and port |
| Client, family B (larger) | Adds 640 ItemBonus, 472 ItemBonusTreeNode, 151 ItemLevelSelector, 7,988 CurvePoint, about 28,000 spells. Changes 389 SpellEffect rows and 211 SpellCooldowns rows (207 remove the global cooldown) | Looks like Legion Plus content (a guess). Not part of plain parity unless family B turns out to be what Legion x100 loads |
| Server hotfixes of the Legion x100 realm (cache of Christian's session of 2026-12-19, 129,263 records, 230 tables) | ItemSparse: 4,149 new items, and on existing items mostly stack size (744 rows), a few prices and requirements. Item level of existing items never changes. ItemBonus: 260 new rows, including lists 30001 to 30005 for +5 to +25 item levels. ItemXBonusTree: 272 new and 111 changed. ArtifactPowerRank: 8 rows lowered to 30%. Difficulty 18: minimum players 40 to 0. New keystone affix and challenge map rows | Custom items and the upgrade lists are uwow additions. The stack sizes and the 8 artifact rows are candidates to port |
| Files | About 259,000 files that stock lacks (newer-expansion models and textures) | Cosmetic; not needed for parity |

New custom items include Shadowmourne 290009 (item level 9999) and Battle for Azeroth raid items at item level 930 (160613 and up).

### Not answered by client data

- Creature health and damage per creature, loot tables, spell scripts and rates are server-side. They need the leak or measurement in game.
- Which data family the Legion x100 realm uses. A file-access trace of one uwow login would settle it.
- The hotfix cache is from one session; it shows only what that server sent that client.
- The race restriction field of 11,290 cached items differs from stock. The two analyses read it differently (a wider race mask, or invalid values). Do not copy that field until it is understood.
- 25 hotfixed tables were not decoded (visual and sound tables, 3 or 4 unknown table hashes).

### Follow-up work (approved 2026-12-19)

1. #245: review and port the 119 changed SpellEffect rows, 43 SpellMisc rows and 3 ItemEffect rows of family A.
2. #246: port the stack sizes and check the 8 ArtifactPowerRank rows against our data.
3. #247: compare our rates and realm settings with uwow's Legion x100 and set x100.
4. #248: measure creature health and damage on uwow for a fixed list of dungeons and raid bosses, as was done for Vault of the Wardens.
5. #249: go through uwow's monthly fix lists since 2020 for fixes that players notice.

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
- Which data family the Legion x100 realm loads (the hotfix cache is confirmed to be from Legion x100).
- Which of uwow's post-2020 fixes matter most to players (the monthly lists are long).
