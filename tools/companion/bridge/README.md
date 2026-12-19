# Companion bridge (Refs #236)

Reads the worldserver spool, stores every event in the notes store, answers `say` / `note` / `search`
with reply files. Contract: `docs/companion/PROTOCOL.md`. Python 3.10+, standard library only.

## Run

```sh
python3 bridge.py --spool /home/wow/companion-spool --key-file /home/wow/.config/chronicles-companion/anthropic.key \
    [--model claude-haiku-5-5] [--log /home/wow/legion/logs/Server.log]... [--once] [--verbose]
```

- `--fake`: no network. Uses W4's `tools/companion/tests/fake_provider.py` (mode from `COMPANION_FAKE_MODE`, default `guess`) when present, else a built-in canned provider.
- `--once`: process pending lines and exit. Without it the bridge polls every second.
- `--verbose`: debug logging, which includes full prompts. Leave it off in production.
- No key file, HTTP error or 20 s timeout: the owner's text is saved as a `report` and the reply is
  "Saved. AI offline.". More than 30 AI calls per minute: saved, reply "AI busy".
- Requires `tools/companion/notes/notes.py` (W3): the store also writes fact snapshots and redacts secrets.

Tests: `python3 tools/companion/run_tests.py` (all parts) or `python3 -m unittest test_bridge -v` here (no network). Entry point for harnesses: `bridge.run_once(spool, provider=...)`.

## Key file

One line, the Anthropic API key. Keep it outside the repo and the spool, owned by the user that runs the bridge:

```sh
mkdir -p ~/.config/chronicles-companion && chmod 700 ~/.config/chronicles-companion
install -m 600 /dev/null ~/.config/chronicles-companion/anthropic.key   # then paste the key with an editor
```

The bridge refuses to start if the file is readable by group or others. The key is never logged and never
written to the spool or notes.

## systemd unit (example, not installed)

```ini
# ~/.config/systemd/user/chronicles-companion.service
[Unit]
Description=Chronicles companion bridge
After=network-online.target

[Service]
ExecStart=/usr/bin/python3 /home/wow/LegionCore/tools/companion/bridge/bridge.py \
  --spool /home/wow/companion-spool \
  --key-file /home/wow/.config/chronicles-companion/anthropic.key \
  --log /home/wow/legion/logs/Server.log
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
```

`systemctl --user daemon-reload && systemctl --user enable --now chronicles-companion` (owner approval first).
Logs: `journalctl --user -u chronicles-companion`.
