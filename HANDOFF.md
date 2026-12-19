# Handoff: current state (update at the end of every task)

Last updated: 2026-12-19 by Claude (Christian's lead session in Orca), #250.

History up to 2026-11-03 (the old Contabo server) is in `docs/archive/HANDOFF-until-2026-11-03.md`. It is useful for how a fix was made, not for what is live: the world database was rebuilt in December 2026 (see `AGENTS.md`, "Database notes").

## Where we are

- **One public realm, "Chronicles"**, at `chronicles-wow.com` since 2026-12-16: Gigahost gateway, then the homelab VM. Server map and access are in `AGENTS.md`.
- **Live worldserver = `main` at 5f5c501** (PR #237, deployed 2026-12-19 02:18 UTC). Rollback binary `/opt/chronicles/bin/worldserver.bak-pre237-20261219-0217`.
- **Direction (owner, 2026-12-19):** match uwow.biz's plain Legion x100 realm with x100 rates, then go our own way. Tracking issue #243, document `docs/uwow-parity.md` (draft PR #244).
- No deploy lock is held. Nothing is waiting for a restart.

## In progress

| Issue | What | Who | State |
|---|---|---|---|
| #243 / PR #244 | uwow parity research document | Christian (Claude lead) | Draft on the owner's wish; comparison results are in it |
| #245 | Review list of uwow's changed spell rows (389 SpellEffect, 211 SpellCooldowns, 98 SpellMisc, 11 SpellAuraOptions, 6 ItemEffect) | Christian (Claude team member) | Read-only review started 2026-12-19; nothing ported |
| #249 | uwow's monthly fix lists since 2020, ranked | Christian (Claude team member) | Research started 2026-12-19 |
| #250 / PR #251 | `AGENTS.md`, this file, the team file and the `deploy` and `review-core-change` skills for the current realm and way of working | Christian (Claude lead) | Pull request open; Gabriel to check the deploy steps |
| #236 | Owner-only AI companion (`.companion`, creature 900500) | Christian | Live; the owner's in-game test is still to do |
| #222 | Launcher and patches from Gigahost | Christian | Live; open: player announcement, full-client hosting |
| #224, #226, #230, #231, #232 | Artifact Power auto-use and all artifacts, quest reset DELETE, monk Zen Meditation and Transcendence | Gabriel | Merged and deployed; in-game checks pending (see each issue) |

## Approved and not started

- #246: stack sizes on 744 items and 8 artifact trait ranks from uwow's Legion x100 hotfixes (SQL with undo).
- #247: set x100 rates and compare realm settings with uwow. Needs a config change and a restart with the owner's OK.
- #248: measure creature health and damage on uwow for a fixed list of dungeons and bosses. Needs a person in game on uwow.

## Open from the move (content the rebuilt database lost)

- #216 shop: catalogue held back, shop stays closed.
- #217 party bots: command registrations and test roster to verify.
- #215 auction house bot: market price table empty.
- #218 arena: `.challenge` registration to verify.
- #219, #220: two quest details to reconcile.
- #221 characters database: migration history and legacy tables.
- Older dungeon and quest issues labelled `live` + `needs-test` were fixed on the old database. Their core-code parts are in `main`; their SQL parts must be checked against the current database before anyone calls them live.

## Waiting for the owner

- PR #244: stays a draft until Christian says otherwise.
- #245: which reviewed spell rows to port (the uwow client loads one data set for all its Legion realms, so some rows may be Legion Plus only).
- The custom items and item-level bonus lists that uwow's Legion x100 sends as hotfixes (4,149 items, 260 bonus rows): port or not.
- Players still need to be told once to get the new launcher (#222). There is no Discord bot any more (dropped 2026-12-19); Christian or Gabriel post by hand.
- Off-site backups: none yet; all backups are on the homelab's single disk.
- Passwords of the friend accounts that were shared in chat should be changed.
- Crash evidence: the guest has no gdb and keeps no core dumps. Decide whether to set that up before the next crash.

## Notes for the next session

- Reports and working files outside the repo, on the owner's Windows desktop: `Documents\Codex\` (phase reports `Chronicles-6CNN`, handbacks `HANDBACK-to-ChatGPT-*.md`, `uwow-parity-20261219\` with the comparison reports, scripts and row-level files).
- uwow reference client: `E:\WoW_7.3.5_26124` (read-only use). Stock lab client: `E:\Chronicles-Lab\Client`. Play client: `E:\WoW Legion 7.3.5.26792` (never modify).
- Python 3.12 is on the desktop (`%LOCALAPPDATA%\Programs\Python\Python312\python.exe`). Go is not installed there; `caspatch.exe` works but cannot be rebuilt on that PC.
- Git on the desktop has no global identity: commit with `git -c user.name=Chronoicle -c user.email=<owner's address>` or set it per repository.
- Windows PowerShell 5.1 splits arguments at embedded double quotes, and long shell heredocs with apostrophes break: write text to a file and use `--body-file` / `git commit -F`.
- Separate worktrees per issue live next to the checkout (`..\Chronicles-<issue>`).
- Team members: write the task to a `TASK.md` and send a one-line pointer (`AGENTS.md`, "How the team works"). Until Orca's terminal shell is set to Git Bash, the first message to a new member arrives empty; send it again with `agent-team send`.
