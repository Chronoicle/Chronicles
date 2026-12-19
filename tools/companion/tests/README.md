# Companion tests (W4, Refs #236)

Standard library only, Python 3.10+. Contract: `docs/companion/PROTOCOL.md`.

Run everything from the repo root:

```
python tools/companion/run_tests.py
```

It runs the tests of `notes/`, `bridge/` and `tests/`, each with its own folder as the import root (`notes/notes.py`
would clash with a `notes` package, so the folders stay plain directories).

| File | What it is |
|---|---|
| `fake_worldserver.py` | Writes contract-exact event lines to `<spool>/events/YYYYMMDD-HH.jsonl` (one flushed write per line, file picked by the event's UTC hour, optional partial last line). Reads and deletes `<spool>/replies/*.json` and prints the whispers. Includes the scripted play-through (`play_through`), a second owner (`second_owner`) and a broken or foreign stream (`bad_stream`). Run it by hand: `python tools/companion/tests/fake_worldserver.py --spool DIR --wait 30` while the bridge runs on the same DIR. |
| `fake_provider.py` | `FakeProvider(mode).complete(messages, tools)` returns an Anthropic Messages-shaped dict. Modes: `guess` (default: text plus a `tool_use` `save_note(kind="guess")` when `save_note` is offered, then text after the `tool_result`), `text`, `raise` (AI down), `timeout`. If the bridge builds the provider for `--fake`, it can read the mode from the env var `COMPANION_FAKE_MODE`. It rejects request shapes the real API rejects. `.calls` records every request. |
| `contract_check.py` | `python tools/companion/tests/contract_check.py <spool>` checks events (fields, types, id format, UTC ts, UTF-8, text at most 500 bytes, duplicate ids), replies (at most 8 lines, at most 255 bytes per line, file name = id) and looks for secrets. Exit 1 on errors. A partial last line or an unknown `type` is only a warning. Use it on a spool from the real worldserver too. |
| `test_harness.py` | Tests the three files above. Passes now. |
| `test_e2e.py` | Play-through with the real bridge and notes store: replies, report, kill and "no loot" evidence, AI guess, search after relog, offline AI, owner isolation, malformed lines, contract on the produced spool. Skipped until `bridge/bridge.py` and `notes/notes.py` exist. |

`test_e2e.py` calls the bridge as `bridge.run_once(spool_dir, provider=...)`, or
`bridge.Bridge(spool_dir, provider=...).run_once()` if there is no `run_once`. Either one must process every
complete event line and then return.
