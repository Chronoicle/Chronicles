# Chronicles companion: shared contract (Refs #236)

Owner-only in-game AI companion. It follows the owner, talks with them while they play, records relevant game
context, and keeps searchable notes for later server fixes. This file is the contract between the four parts.
Change it only through the integrator (the Claude session leading #236).

## Parts and owners

| Part | Path | Owner |
|---|---|---|
| W1 worldserver side: follower, commands, event capture, spool IO thread | `src/server/scripts/Custom/companion/`, plus one line each in `custom_script_loader.cpp` and `worldserver.conf.dist`, and `sql/custom/companion/` | worker 1 |
| W2 bridge: reads the spool, calls the AI, writes replies, offline fallback | `tools/companion/bridge/` | worker 2 |
| W3 notes: SQLite store, FTS search, log correlation, CLI and Markdown export | `tools/companion/notes/` | worker 3 |
| W4 tests: fake AI provider, spool replay, end-to-end harness | `tools/companion/tests/` | worker 4 |

Python parts use the **standard library only** (Python 3.10+, `sqlite3` with FTS5, `urllib`, `json`). No pip
dependencies. All of it runs on the host that runs the worldserver, next to the spool directory.

## Rules (from the owner, not negotiable)

- Owner-only and private by default. Only accounts in `Companion.OwnerAccounts` can summon or talk to it. Never
  record other players' chat, account data, passwords, tokens or any secret.
- The AI is never called on the game thread. The worldserver only reads and writes the spool from its own IO thread.
- If the bridge or the AI is down, nothing is lost: events and messages stay in the spool, and notes are saved
  without the AI ("Saved. AI offline.").
- Chat never changes the server. The AI has no tool that changes the game, the DB or files outside the notes store.
- No live DB changes, deploys, external log uploads or paid signups without the owner's separate approval.
- The API key is read from a file (`Companion.KeyFile` style path in the bridge config, mode 0600). Never logged,
  never in the spool, never in notes.

## Spool directory

One directory, configured in `worldserver.conf` as `Companion.SpoolDir` (absolute path; empty = companion off) and
passed to the bridge and notes tools with `--spool <dir>`.

```
<spool>/events/YYYYMMDD-HH.jsonl      worldserver appends, one JSON object per line (UTF-8, \n)
<spool>/replies/<id>.json             bridge writes (tmp file + rename), worldserver reads and deletes
<spool>/notes.db                      W3's SQLite store (bridge and CLI open it through W3's module)
<spool>/bridge.offset                 bridge's read position (file name + byte offset)
```

The worldserver writes event lines in full (one `write` per line, flushed), so a reader never sees half a line
except at the end of the file; readers keep any partial last line for the next read.

## Event line (worldserver to bridge)

Every line has these fields. `id` matches `^\d+-\d+-\d+$` (it becomes the reply file name):

```json
{"v":1,"id":"<owner_guid>-<unix_ms>-<seq>","ts":"2026-12-19T21:14:03.120Z","type":"kill",
 "owner":{"guid":123,"account":1,"name":"Chronoicle"},
 "where":{"map":1501,"map_name":"Black Rook Hold","zone":7805,"zone_name":"Black Rook Hold","area":7811,
           "area_name":"...","instance":7,"x":1.0,"y":2.0,"z":3.0,"o":0.0,"difficulty":2},
 "data":{}}
```

`type` and `data`:

| type | when | data |
|---|---|---|
| `summon` / `dismiss` | companion appears / leaves | `{}` |
| `login` / `logout` | owner session | `{"level":110,"class":5,"race":1}` |
| `map` | owner changed map | `{"from_map":1220}` |
| `say` | owner talks to the companion (`.c <text>`) | `{"text":"..."}`. The bridge answers it. |
| `note` | `.companion note <text>` | `{"text":"..."}`. Stored as a player report, the bridge answers "Noted". |
| `search` | `.companion notes <query>` | `{"query":"..."}`. The bridge answers with matching notes. |
| `kill` | owner (or group with owner) killed a creature | `{"entry":98280,"guid":"Creature-0-...","name":"Bloodscent Felhound","level":110,"elite":true}` |
| `death` | owner died | `{"killer_entry":98280,"killer_name":"..."}` (0 / "" if not a creature) |
| `loot` | owner looted an item | `{"item":124124,"name":"...","count":1,"source":"<creature or object guid>"}` |
| `quest_accept` / `quest_reward` | quest | `{"quest":12345,"title":"..."}` |
| `xp` | XP gained | `{"amount":1234,"victim_entry":98280}` |
| `reputation` | reputation changed | `{"faction":1900,"standing":350,"incremental":true}` |
| `currency` | currency changed | `{"currency":1220,"count":100}` |
| `spell_fail` | owner's cast failed | `{"spell":12345,"result":12}` |

`map_name`, `zone_name` and `area_name` come from the client data (enUS) and may be empty. The notes store indexes
them, so a search for a place name finds notes made there. Text fields are UTF-8, at most 500 bytes, cut at a character boundary. W1 may add fields to `data`; nobody removes
or renames one without changing this file.

## Reply file (bridge to worldserver)

```json
{"v":1,"id":"<event id it answers>","owner_guid":123,"text":"Noted. You killed ...","ts":"..."}
```

`text`: plain text, at most 255 bytes per line (the worldserver splits on `\n` and sends each line as one whisper,
at most 8 lines). The worldserver makes the companion whisper the owner. When the companion is not summoned or the
owner is offline it drops the reply after logging it at debug level (the note is already stored).

## Notes store (W3 module `tools/companion/notes/notes.py`, imported by the bridge)

```python
store = NotesStore(path)                       # opens or creates <spool>/notes.db, schema migrations inside
store.ingest_event(event: dict) -> None        # every spool line, idempotent on event id
store.add_note(owner_guid, kind, text, *, event_id=None, evidence=(), entities=(), where=None, source="player",
               about_note_id=None, ts=None, auto_facts=True) -> int
    # a report automatically gets one linked server fact snapshot (5 most relevant events of the prior 900 s);
    # a guess needs about_note_id (the same owner's report) and source="ai"; a fact never has source="player"
    # kind: "report" (what the player said), "fact" (observed by the server: events, log lines),
    #       "guess" (AI hypothesis, never shown as fact), "chat" (conversation turn, kept for context)
store.context(owner_guid, minutes=15, limit=200) -> list[dict]   # recent events for the AI prompt
store.search(owner_guid, query, limit=10) -> list[dict]          # FTS over notes, newest first on ties
store.log_lines(owner_guid, since, until, where=None) -> list[str]  # matching worldserver log lines (see below)
store.add_log_source(path, utc_offset_minutes=0)                    # register a worldserver log once
# readers open NotesStore(path, readonly=True); one NotesStore per thread
```

Every note row keeps: id, ts, owner_guid, kind, text, where (map/zone/area/instance/x/y/z), entities (entry, guid,
item, quest, spell IDs), evidence (event ids and log line references), source (player, server, ai) and the event id
that caused it. A `guess` always points at the `report` it is about.

Log correlation: the notes tool reads worldserver log files given with `--log <file>` (read-only), keeps only lines
that name the owner's GUID, character name, or the map/instance in the time window, and strips anything that looks
like a secret (password=, token, key=). Log lines are evidence, never sent anywhere except the AI prompt in short
excerpts.

## Bridge and AI

- Provider: Anthropic Messages API over HTTPS with `urllib` (owner chose a Claude API key, 2026-12-19). Model
  configurable, default `claude-haiku-5-5` for speed; key from a file. `--fake` uses W4's fake provider.
- For `say`: prompt = companion persona + owner's text + `store.context()` + relevant `store.search()` hits. The model
  may call two tools only: `save_note(kind, text, evidence_event_ids)` with kind `report` or `guess`, and
  `search_notes(query)`. Facts come only from the notes store (the report snapshot), never from the model and never from the bridge.
- AI down, timeout (20 s) or no key: store the owner's text as a `report` note, reply "Saved. AI offline." and keep
  going. Retry nothing automatically except the next message.
- Rate limit: one request in flight per owner, and at most 30 requests per minute overall. Over the limit: store the
  text as a report and reply "Saved. AI busy, ask again in a minute."
