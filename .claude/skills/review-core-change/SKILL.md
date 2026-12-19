---
name: review-core-change
description: Review a Chronicles core, script, SQL or addon change before it is merged and built - find real bugs through fixed lenses, then try to refute each finding. Use before merging any non-trivial change; best run by a team member on a different model than the one that wrote the change.
---

# Review a core change

Read-only. The reviewer changes no files and never touches the realm.

Input: a commit, a range or a pull request (`git show <ref>`, `git diff <range>`, `gh pr diff <N>`), and one sentence saying what the change is meant to do. Read the whole functions the change touches and the core code they call, not only the diff.

## Lenses

Use `crash` and `logic` always; add the others when the change touches that area.

- **crash**: null or dangling pointers, past-the-end iterators, empty containers, thread safety, shutdown order, recursion, very slow loops on a map thread.
- **logic**: does it do what was intended in every case (states, timers, retries, dead, offline or teleporting units, other maps, groups and raids), and does it break existing behaviour of the code it touches?
- **money**: free items or currency, double spend, charge without delivery, forged client messages, checks done only on the client, overflow (balances are `uint32`), missing log rows.
- **lua**: every client API, template and function exists in the 7.3.5 client with that signature; nil access before server data arrives; uncached items; taint of protected actions; the addon and server agree on the message format.
- **data**: every fix file has an undo file that restores the exact previous values; IDs exist in the current database (the world database was rebuilt in December 2026, so check, do not assume); DB2 IDs and field positions are right; realm DB users have no DROP (`DELETE`, not `TRUNCATE`).

## Known weak spots of this core

- Sessions, packet handlers, addon messages (`OnPlayerChat`) and party bot AI run on **map threads**, not the world thread (`World::UpdateSessions` skips sessions that have a map). Shared statics need a mutex.
- Past-the-end iterators: `do`/`while` loops that `++` before checking `end`, and `SelectRandomContainerElement` on an empty container.
- A `Unit*` kept across ticks or captured in a lambda after the unit is gone.
- Work that runs after the databases closed at shutdown.
- Hotfix tables are written through `WorldDatabase` with a `hotfixes.` prefix; the HotfixDatabase connection crashes at runtime.

## Method

1. For each lens, list findings: title, `file:line`, the concrete scenario (inputs and state that lead to the wrong result), severity (high = can happen in normal play and hurts: crash, data or currency loss; medium = rarer or milder; low = cosmetic or theoretical), and the fix.
2. Then take each finding and try to **refute** it: read the code again and look for the guard, lock or invariant that makes the scenario impossible. Drop refuted findings; correct the fix where the first one was wrong.
3. Report only what survived, most severe first, and say what you could not check (for example the live database, or client behaviour).

No praise, no style remarks, nothing outside the change.
