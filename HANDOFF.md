# Handoff: current state (update at the end of every task)

Last updated: 2026-12-19 evening by Claude (Christian's lead session in Orca).

History up to 2026-11-03 (the old Contabo server) is in `docs/archive/HANDOFF-until-2026-11-03.md`. It is useful for how a fix was made, not for what is live: the world database was rebuilt in December 2026 (see `AGENTS.md`, "Database notes").

## Where we are

- **One public realm, "Chronicles"**, at `chronicles-wow.com` since 2026-12-16: Gigahost gateway, then the homelab VM. Server map and access are in `AGENTS.md`.
- **The live worldserver is still 5f5c501** (PR #237, deployed 2026-12-19 02:18 UTC). Rollback binary `/opt/chronicles/bin/worldserver.bak-pre237-20261219-0217`.
- **`main` is ahead of live**: the crash guard for keystones, thirteen gameplay fixes and two keystone code changes were merged on 2026-12-19 (list below). None of it has been built on the homelab, deployed or tested in game. One build, one deploy and one restart (owner's "restart now") bring it live.
- **Staged config, applies at the next restart of any kind:** experience rates 3 to 100 in the guest's `worldserver.conf` (#247). Backup `worldserver.conf.bak-rates247-20261219-1645`. Reputation, drop, honor and gold stay at 1 (owner).
- **Direction (owner, 2026-12-19):** match uwow.biz's plain Legion x100 realm, then go our own way. Tracking issue #243, document `docs/uwow-parity.md` (draft PR #244, behind the findings below).
- No deploy lock is held.

## Merged on 2026-12-19, not deployed

Each was written by a team member, reviewed by a different model (GPT) and built by GitHub. None is tested in game. The in-game test for each is in its issue.

| Issue | Change |
|---|---|
| #252 step 1 | A keystone for a dungeon without keystone scenario data gives an error and no longer asserts; only dungeons with a weight enter the random key pool |
| #252 | Shadowmoon Burial Grounds: keystone start position and scenario mapping (weight 0, GM key only) |
| #257 | Incarnation, Ascendance and other ignore-cooldown spells keep their first cooldown on recast |
| #258 | Mythic+ battle resurrection uses shared charges and has no personal cooldown. Also in raids: a Soulstone self-resurrection in a boss fight uses a charge |
| #259 | Pet cooldowns survive dismiss, relog and revive (keep `CharacterDatabase.WorkerThreads = 1`) |
| #261 | Mastery: Lightbringer works between 30 and 40 yards |
| #262 | Bonus armor item stat gives armor |
| #263 | Glaidalis applies Grievous Tear only on the first leap (owner: follow uwow, differs from retail) |
| #264 | Viz'aduum phase changes cannot be skipped or doubled; no damage below the next threshold while he flies |
| #266 | SQL `sql/custom/fix_266_hunters_advantage.sql` (+ undo): **merged as a file, not applied to the database** |
| #267 | Killing Spree keeps going when its victim dies and never targets the rogue |
| #268 | Prayer of Mending jumps only on hits that deal or absorb damage |
| #269 | Normalized weapon speed 3.3 (two-handers) and 1.7 (daggers), as on uwow (owner): two-hander abilities lose 8.3 percent of their attack-power part, daggers 5.6 |
| #270 | Master of Subtlety lasts 5 seconds |
| #271 | A kill by a pet or totem fires the owner's on-kill effects once |

## Open pull requests

| PR | What | State |
|---|---|---|
| #293 | The Everbloom keystone code (Ancient Protectors credit, start position, scenario) | Built; second-model review running |
| #255 (draft) | Shadowmoon Burial Grounds keystone data SQL | Apply only after the crash guard is live. Uses fixed `hotfix_data` Ids 2344524 to 2344538 |
| #265 (draft) | #246 stack sizes for 663 items and the Affliction Warlock artifact trait at 30 percent | Owner: port both. Takes `hotfix_data` Ids as MAX+1 at apply time, so apply #255 first |
| #244 (draft) | `docs/uwow-parity.md` | Draft on the owner's wish; needs the results of #245, #249 and #252 |
| branch `chronoicle/252-wp6-everbloom-data` | The Everbloom keystone data SQL | Pushed, no pull request yet |

## Keystones for Warlords dungeons (#252)

Plan: `Documents\Codex\uwow-parity-20261219\wodkeys\PLAN.md` on the owner's desktop. Owner decisions: Legion rewards, creatures scale to 110 only inside keys, uwow's retuned spell rows only if test runs need them, weight 6.5 once a dungeon is tested, Grimrail Depot last.

Still missing before a key run works in Shadowmoon Burial Grounds:
1. Deploy `main`, then apply the data SQL of #255.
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

- #216 shop: catalogue held back, shop stays closed.
- #217 party bots: command registrations and test roster to verify.
- #215 auction house bot: market price table empty.
- #218 arena: `.challenge` registration to verify.
- #219, #220: two quest details to reconcile.
- #221 characters database: migration history and legacy tables.
- Older dungeon and quest issues labelled `live` + `needs-test` were fixed on the old database. Their core-code parts are in `main`; their SQL parts must be checked against the current database before anyone calls them live.

## Waiting for the owner

- **"restart now"** after a homelab build of `main`: brings the merged fixes and the x100 experience rate live. Then the SQL of #266, #255 and #265 can be applied (each needs a restart to take effect).
- #248: the measuring runs on uwow.
- The custom items and item-level bonus lists that uwow's Legion x100 sends as hotfixes (4,149 items, 260 bonus rows): port or not.
- #260 and #278: fix or leave.
- Players still need to be told once to get the new launcher (#222). There is no Discord bot (dropped 2026-12-19).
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
