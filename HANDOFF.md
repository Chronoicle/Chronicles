# Handoff: current state (update at the end of every task)

Last updated: 2026-12-22 19:45 UTC by Claude (Christian's lead session in Orca).

History up to 2026-11-03 (the old Contabo server) is in `docs/archive/HANDOFF-until-2026-11-03.md`. It is useful for how a fix was made, not for what is live: the world database was rebuilt in December 2026 (see `AGENTS.md`, "Database notes").

## Where we are

- **One public realm, "Chronicles"**, at `chronicles-wow.com` since 2026-12-16: Gigahost gateway, then the homelab VM. Server map and access are in `AGENTS.md`.
- **The live worldserver is `main` at fc195c2**, deployed 2026-12-22 19:39 UTC (owner: "restart now"). Binary sha256 `89f702000dcf56ae...`, homelab build `~/chronicles-build/build-bugs1222`. Rollback binary `/opt/chronicles/bin/worldserver.bak-fc195c2-20261222-1939` (that is `d9eb00e`, live before since 2026-12-22 15:59 UTC).
- **Direction (owner, 2026-12-19):** match uwow.biz's plain Legion x100 realm, then go our own way. Tracking issue #243, document `docs/uwow-parity.md` (draft PR #244).
- The deploy lock is `/opt/chronicles/DEPLOY.lock` (PR #305). None is held.
- Every deploy has a `Live:` comment on its issues with sha256, backup, checks and undo. `CHANGES.md` has one line per deploy.

## Deploys of 2026-12-19 to 2026-12-22 (UTC)

| When | Build | What went live |
|---|---|---|
| 19 Dec 02:18 | `5f5c501` | PR #237 |
| 19 Dec 18:33 | `7ae1118` | Keystone crash guard, Shadowmoon Burial Grounds keystone code (#252), fixes #257 #258 #259 #261 #262 #263 #264 #267 #268 #269 #270 #271, experience x100 (#247) |
| 19 Dec 20:31 | same | SQL only: #255 Shadowmoon keystone data, #266 Hunter's Advantage, #246 stack sizes (663 items) and artifact ranks, #298 HealthScalingExpansion 6 on 4,932 Legion creatures |
| 19 Dec 21:41 | same | SQL: #300 Normal-difficulty health rows (516) |
| 19 Dec 23:06 | `8b1805c` | Tyrannical 30 percent and tooltip row (#302), The Everbloom keystone code (#293) |
| 20 Dec 03:23 | `2338106` | #240, #241, boss timers #323 #324, fixes #275 #276 #283 (with SQL) #284, deploy lock docs #305 |
| 20 Dec 03:58 | `ce0d016` | Jarvis gossip crash #337 (PR #338, review waived by the owner), Path of Flame #282 (with SQL), aura 270 per caster #329, Warglaives name #219 (SQL) |
| 20 Dec 05:13 | launcher manifest | Clients on base builds `3b0517b5...` and `363cbcdc...` accepted, two blobs added (#339). Undo: `manifest_before_oldbase_20261220.json` on the VPS |
| 20 Dec 14:36 | `19663e5` | PvP item scale #278, Contagion #277 (with SQL), Undead Paladin #331 (with SQL; client behaviour untested) |
| 21 Dec 15:54 | same | SQL: DK start `spell_area` rows #347 |
| 21 Dec 22:35 | `ea6f270` | #367 #368 #369 #370 #371 (PRs #372 to #376), four SQL fixes incl. the `mission_reward` key change |
| 21 Dec 21:42 | `586ee2a` | #349 #351 #352 #355 #356 #358 #359 #360 (PRs #353 #354 #357 #361 #363 #364 #365 #366), seven SQL fixes |
| 22 Dec 12:03 | `a6a6eb9` | SQL only: shop catalogue #64 #216 |
| 22 Dec 13:52 | `c0e9fc5` | PRs #390 to #394 (#335, #64, #249, #248, #300), ten SQL fixes |
| 22 Dec 13:53 | launcher manifest | ChroniclesShop addon for every player (#64). Undo: `manifest_before_shop_20261222.json` on the VPS |
| 22 Dec 15:59 | `d9eb00e` | Discord bug reports #398 to #402 and #405 to #407 (PRs #410 #412 #413 #414 #416 #417 #418), seven SQL fixes |
| 22 Dec 19:39 | `fc195c2` | Stuck loading screen #103 #404 (PR #378), Premium Helper #422 (PR #423), hotfix rows for three test mounts #424 (PR #425) |
| 22 Dec 22:13 | `fc195c2` | Same binary; 651 more mounts #424 (PR #429, SQL) |

Still open from the Discord reports: #403 (`needs-info`), 26205 in #405, and the follow-ups #411, #415, #419 and #420. The suggestions #408 and #409 wait for the owner. Quests 27670 and 24469 are closed for now by the owner until a player reports them again.

Confirmed in game by the owner: #282, #337, #339. Almost everything else is labelled `live` + `needs-test`.

## Starting-zone and Legion quest audit (2026-12-21)

Read-only audit by the team on a copy of the live world DB (`Documents\Codex\startzones-20261221\world.sqlite`, from the 05:20 UTC backup): every starting zone, DK and DH, class quests, allied races, Legion class halls and artifacts, zone storylines, dungeon, raid and world quest unlocks. Reports are `<role>/REPORT.md` in that folder; Codex reviews are in `review/`. Fixes from it went live on 2026-12-21 (see the table above).

Second batch (#367 to #371, PRs #372 to #376) went live 2026-12-21 22:35 UTC.

Val'sharah (#380): Tyrande 102938 and Elothir 92783 are not missing. They ride 103001 and 97052 through `vehicle_template_accessory`, which the audit did not read, so do not spawn them. Check that table before calling any NPC unspawned. The real break, three quests Horde could not take, is fixed in `fix_380_valsharah_horde_quests.sql` (not applied yet), and `fix_380_elothir_position.sql` puts Elothir on the ground (not applied yet).

Still open from the audit, not assigned: Azsuna (42370, 42371, 37530 credits), Highmountain 40520 item, Stormheim 38624 credit, Argus 47883, Cathedral Aegis #198, dungeon bonus-quest spawns, Shaman hall scenario 1038, artifact chests without loot, allied race scenarios (Void Elf, Lightforged, Nightborne), #350 cosmetic leftovers. The DB2 data in the reports says retail values; check before fixing.

## Mounts from later expansions (#424)

Live since 22 Dec 22:13 UTC: launcher build f4054c29 with the models of 654 mounts, the server rows (`fix_424_all_mounts.sql`) and 655 shop products (`fix_424_shop_mounts.sql`). The Brutosaur was seen working in game on the new build; the 651 others still need a test in game. Rules for the next port: (1) the client drops a local index file with more than about 60,000 entries, so check a new build again after the game has been started; only a few thousand files still fit. (2) The core sizes tables by the highest row ID, so give new hotfix rows low free IDs, but keep the highest SpellEffect ID above the highest spell ID. (3) `hotfix_data` must stay below 8,190 rows (6,084 after this): the client asks for all of them in one packet and the server refuses packets of 64 KB.

The uwow client holds 714 mounts that the stock client lacks, already in the Legion model format. Three are being tested: Ivory Cloud Serpent (spell 315014), Mighty Caravan Brutosaur (264058), Alunira (447213). Their server rows are live. The models are only in `E:\Chronicles-Lab\MountTest` on the owner's PC, so do not teach these mounts to players before a client update ships them. Scripts: `Documents\Codex\mount-port-20261222`.

After a stuck login, look in `Server.log` for `no connection initializer from client` and whether `HandleConnectToFailed` follows. If it does not, the server has to send a new `SMSG_CONNECT_TO` itself (separate change).

## Open pull requests

| PR | What | State |
|---|---|---|
| Harpoon, branch `claude/project-thread-65ljhr` (draft) | #55: `Spell::LinkedSpell` picks the target per row, so Harpoon roots the enemy and not the hunter. C++ only, no SQL | Draft, needs review on a different model, a build and an in-game test |
| #383 (draft) | Val'sharah: three quests for Horde, Elothir's position (SQL) | Draft, needs review, owner OK and a restart |
| #297 (draft) | Tool: apply a character snapshot | Draft |
| #244 (draft) | `docs/uwow-parity.md` | Draft on the owner's wish |
| #242 | Companion: read-only creature lookup | Open |
| #384 | #198: Cathedral bats fly down after Domatrax, so Mephistroth can appear. `fix_198_bats_path.sql`, 4 rows, no build needed | SQL not applied, not tested in game |

Branches without a pull request: `chronoicle/335-tormentorum`, `-335-ashgolm`, `-335-cordana` (Vault of the Wardens, not reviewed; Cordana's code and SQL go together), `chronoicle/334-object-names` (17 of 551 garbled object names), `chronoicle/252-wp6-everbloom-data`, `chronoicle/209-english-quest-texts` (owner: do not apply; #336 keeps the 200 rows).

The sections below were written on 2026-12-19 and may be behind; the issues are the source of truth.

## Keystones for Warlords dungeons (#252)

Plan: `Documents\Codex\uwow-parity-20261219\wodkeys\PLAN.md` on the owner's desktop. Owner decisions: Legion rewards, creatures scale to 110 only inside keys, uwow's retuned spell rows only if test runs need them, weight 6.5 once a dungeon is tested, Grimrail Depot last.

Still missing before a key run works in Shadowmoon Burial Grounds:
1. Apply the data SQL of #255 (the crash guard is live now), then restart.
2. Font of Power (246779), start door (239323) and end chest (252676) spawns in map 1176; their positions have to be taken in game with `.gps`. The chest has no loot yet.
3. Scaling: the creatures are level 100 to 103 with a fixed scaling row.
4. Test with `.addmythickey 1176 <level>`; only then give the map a weight.

Grimrail Depot (map 1208) has no creature or object spawns and no scripts. Freehold and The Underrot are a later project (#253).

## uwow's fixes checked against our code (#249)

Reports: `Documents\Codex\uwow-parity-20261219\verify\`. 50 class and core rows decided (19 bugs), 48 of 124 raid and dungeon rows decided (2 bugs). Not read: 207 medium class rows, 76 raid rows.

Confirmed and not started: #275 spell charges ignore haste while recharging (needs a design), #276 Hammer-Forged internal cooldown, #277 Contagion and Fatal Echoes, #282 Path of Flame target, #283 Lunar Glide legendary, #284 Quaking procs. Waiting for the owner: #260 (latent), #278 (PvP rules rescale worn items).

## Approved and not started

- #248: measure creature health and damage on uwow with the combat log (`/console advancedCombatLogging 1`, `/combatlog`); the owner plays, the lead reads `Logs\WoWCombatLog.txt`. First targets: Neltharion's Lair Heroic, Shade of Xavius Mythic 0.
- #254: crash evidence in the guest (no gdb, no core dumps).

## Open from the move (content the rebuilt database lost)

- #216 shop: uwow's catalogue is live since 2026-12-22 at normal prices (3,391 products, `fix_64_uwow_catalogue.sql`), but the shop stays closed (`Shop.OpenToPlayers = 0`, GM accounts only). Not in it: uwow's custom items, 67 morphs, auras, vote rewards, guild rename and prestige services, artifact levels (uwow's price unknown). The window follows uwow's four layouts since #64 (from the owner's recording of 2026-12-22). `auth.donate_products.old_token` (normal price while on sale) and the new addon are live. Not tested in game yet.
- #217 party bots: command registrations and test roster to verify.
- #215 auction house bot: market price table empty.
- #218 arena: `.challenge` registration to verify.
- #219, #220: two quest details to reconcile.
- #221 characters database: migration history and legacy tables.
- Older dungeon and quest issues labelled `live` + `needs-test` were fixed on the old database. Their core-code parts are in `main`; their SQL parts must be checked against the current database before anyone calls them live.

## Waiting for the owner

- OK to apply `sql/custom/fix_66_ashbringer_turn_in.sql` (#66, PR #385: Ashbringer quest 42811 can be turned in) after a DB backup, then a restart. Not tested in game.
- In-game tests of what went live on 2026-12-19 (see the issues labelled `live` + `needs-test`).
- OK to apply the SQL of #266, #255 and #265 and a second "restart now".
- #248: the measuring runs on uwow.
- The custom items and item-level bonus lists that uwow's Legion x100 sends as hotfixes (4,149 items, 260 bonus rows): port or not.
- #260 and #278: fix or leave.
- Players still need to be told once to get the new launcher (#222). The Discord bot is in `~/discord-bot` on the homelab since 2026-12-22 (#396, see `AGENTS.md`).
- Off-site backups: none yet.
- Passwords of the friend accounts that were shared in chat should be changed.

## Notes for the next session

- Reports and working files outside the repo, on the owner's Windows desktop: `Documents\Codex\` (phase reports `Chronicles-6CNN`, handbacks `HANDBACK-to-ChatGPT-*.md`, `uwow-parity-20261219\` with the comparison reports, scripts and row-level files).
- uwow reference client: `E:\WoW_7.3.5_26124` (read-only use). Stock lab client: `E:\Chronicles-Lab\Client`. Play client: `E:\WoW Legion 7.3.5.26792` (never modify).
- Python 3.12 is on the desktop (`%LOCALAPPDATA%\Programs\Python\Python312\python.exe`). Go is not installed there; `caspatch.exe` works but cannot be rebuilt on that PC.
- Git on the desktop has no global identity: commit with `git -c user.name=Chronoicle -c user.email=<owner's address>` or set it per repository.
- Windows PowerShell 5.1 splits arguments at embedded double quotes, and long shell heredocs with apostrophes break: write text to a file and use `--body-file` / `git commit -F`.
- Separate worktrees per issue live next to the checkout (`..\Chronicles-<issue>`).
- Team members: write the task to a `TASK.md` and send a one-line pointer (`AGENTS.md`, "How the team works"). Until Orca's terminal shell is set to Git Bash, the first message to a new member arrives empty; send it again with `agent-team send`.
