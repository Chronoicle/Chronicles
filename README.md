# Chronicles

## Working together

Christian, Gabriel and their agents use [GitHub Issues](https://github.com/Chronoicle/Chronicles/issues) as the shared task list. Check [assigned issues](https://github.com/Chronoicle/Chronicles/issues?q=is%3Aissue+is%3Aopen+assignee%3A*) and [open PRs](https://github.com/Chronoicle/Chronicles/pulls) before editing.

1. Find or open an issue. Keep existing approvals. Assign one owner after approval (Christian = Chronoicle, Gabriel = GabrielBlg). Record person, agent/session, branch and affected files, SQL tables or services. Refresh and check for competing claims. If scope overlaps, pause and agree on a split or handoff in the issue. Never overwrite another claim.
2. Fetch the latest private main. Use one branch per issue, e.g. gabriel/123-quest, and separate worktrees for concurrent sessions. Open a draft PR early with Refs #123. Push only your own changes to your branch. No direct pushes to main.
3. Check main and overlapping PRs again before merging through GitHub. Record tests. When pausing, post the last commit and remaining work. Confirm a handoff before reassigning.
4. Keep deployment locks and restart approvals. Record the deployed commit and verification on the issue. Close gameplay issues only after live confirmation. Keep secrets, player data and dumps out of GitHub.

Private World of Warcraft: Legion 7.3.5 (build 26972) server, based on [LegionCore](https://github.com/The-Legion-Preservation-Project/LegionCore-7.3.5) (see `README.LegionCore.md`).

This repository holds the server core with all Chronicles changes: premium system, custom scripts, crash fixes, creature scaling and dungeon/boss fixes.

Working on this repository (people and AI agents): the rules, server map and build/deploy steps are in `AGENTS.md`, the current state in `HANDOFF.md`, what went live in `CHANGES.md`, and the current direction (matching uwow.biz Legion x100) in `docs/uwow-parity.md`. Every change is a commit with a message saying who changed what and why.
