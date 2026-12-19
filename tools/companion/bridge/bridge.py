#!/usr/bin/env python3
"""Chronicles companion bridge (Refs #236).

Tails <spool>/events/*.jsonl, stores every event through the notes store, answers
`say` / `note` / `search` events with reply files. Standard library only.
Contract: docs/companion/PROTOCOL.md.
"""
import argparse
import collections
import datetime
import json
import logging
import os
import re
import socket
import sys
import time
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "notes"))
sys.path.insert(0, HERE)  # python3 -I (the service) leaves the script folder off sys.path
from notes import NotesStore, parse_ts, redact  # noqa: E402  W3's store owns facts and redaction
import gamedb  # noqa: E402  read-only creature lookup (--gamedb)

log = logging.getLogger("bridge")

API_URL = "https://api.anthropic.com/v1/messages"
API_VERSION = "2023-06-01"
TIMEOUT_S = 20
MAX_TOOL_ROUNDS = 3
RATE_PER_MIN = 30
REPLY_LINE_BYTES = 255
REPLY_MAX_LINES = 8
CONTEXT_EVENTS = 40          # newest context events put in the prompt
OFFLINE = "Saved. AI offline."
BUSY = "Saved. AI busy, ask again in a minute."
MAX_TEXT_BYTES = 500
# event id is used as a reply file name: digits only, never a path
ID_RE = re.compile(r"^[0-9]{1,20}-[0-9]{1,20}-[0-9]{1,10}$")

PERSONA = (
    "You are the Scribe, a terse in-world companion who follows the owner of the Chronicles "
    "World of Warcraft (Legion 7.3.5) private server while they play and test it. Your job is to "
    "help the owner find and pin down server bugs (broken quests, creatures, loot, spells, scripts). "
    "Always keep three things apart and label them: what the player reported, what the server "
    "observed (the event log and log lines you are given), and your own guesses. Never present a "
    "guess as fact. Replies are whispered in game: plain text, no markdown, at most 3 short lines. "
    "Use save_note to record a player report or a guess worth keeping (cite event ids as evidence); "
    "use search_notes to look up earlier notes. When lookup_creature is offered, use it for creature "
    "entries and display ids (e.g. a .morph id); quote ids exactly as returned. You cannot change the "
    "game, the database or files."
)

TOOLS = [
    {
        "name": "save_note",
        "description": "Save a note for later bug fixing. kind 'report' = what the player said; "
                       "'guess' = your hypothesis. Cite event ids from the context as evidence.",
        "input_schema": {
            "type": "object",
            "properties": {
                "kind": {"type": "string", "enum": ["report", "guess"]},
                "text": {"type": "string", "description": "Short, self-contained note."},
                "evidence_event_ids": {"type": "array", "items": {"type": "string"}},
            },
            "required": ["kind", "text", "evidence_event_ids"],
        },
    },
    {
        "name": "search_notes",
        "description": "Full-text search over the owner's earlier notes.",
        "input_schema": {
            "type": "object",
            "properties": {"query": {"type": "string"}},
            "required": ["query"],
        },
    },
]


LOOKUP_TOOL = {
    "name": "lookup_creature",
    "description": "Read-only lookup in the server's creature data: part of a creature name, or a number "
                   "(creature entry or display id). Returns entry, name, title and display ids (usable with .morph).",
    "input_schema": {
        "type": "object",
        "properties": {"query": {"type": "string"}},
        "required": ["query"],
    },
}


class ProviderError(Exception):
    pass


class AnthropicProvider:
    """complete(messages, tools) -> Messages API response dict. Raises ProviderError."""

    def __init__(self, key, model, system=PERSONA, timeout=TIMEOUT_S):
        self._key, self.model, self.system, self.timeout = key, model, system, timeout

    def complete(self, messages, tools):
        body = {
            "model": self.model,
            "max_tokens": 2048,
            "system": self.system,
            "messages": messages,
            "tools": tools,
            "output_config": {"effort": "low"},
        }
        req = urllib.request.Request(
            API_URL, data=json.dumps(body).encode(), method="POST",
            headers={"x-api-key": self._key, "anthropic-version": API_VERSION,
                     "content-type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=self.timeout) as r:
                return json.loads(r.read())
        except urllib.error.HTTPError as e:
            raise ProviderError(f"HTTP {e.code}") from None
        except (urllib.error.URLError, socket.timeout, TimeoutError, OSError, ValueError) as e:
            raise ProviderError(type(e).__name__) from None


class FakeProvider:
    """No network. First call optionally asks for save_note, then answers with canned text."""

    def __init__(self, text="Scribe (fake): noted.", save_note=None):
        self.text, self.save_note, self.calls = text, save_note, []

    def complete(self, messages, tools):
        self.calls.append(messages)
        if self.save_note and len(self.calls) == 1:
            return {"stop_reason": "tool_use", "content": [
                {"type": "text", "text": "Let me write that down."},
                {"type": "tool_use", "id": "toolu_fake1", "name": "save_note", "input": self.save_note}]}
        return {"stop_reason": "end_turn", "content": [{"type": "text", "text": self.text}]}


def read_key(path, posix=os.name == "posix"):
    """Return the key, None if the file is missing. Refuse group/other-readable files on POSIX."""
    if not path or not os.path.exists(path):
        return None
    if posix and os.stat(path).st_mode & 0o077:
        raise SystemExit(f"refusing key file {path}: mode must be 0600 (chmod 600)")
    with open(path, encoding="utf-8") as f:
        return f.read().strip() or None


def now_iso():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def cut_bytes(s, n):
    b = s.encode("utf-8")
    return s if len(b) <= n else b[:n].decode("utf-8", "ignore")


def fit_reply(text):
    """Split into whisper lines: each <= 255 bytes, at most 8 lines."""
    out = []
    for line in text.splitlines():
        line = line.strip()
        while line:
            part = cut_bytes(line, REPLY_LINE_BYTES)
            if len(part) < len(line) and " " in part:
                part = part[:part.rindex(" ")]
            out.append(part)
            line = line[len(part):].strip()
    return "\n".join(out[:REPLY_MAX_LINES]) or "..."


def clean_text(v):
    return redact(cut_bytes(v, MAX_TEXT_BYTES)) if isinstance(v, str) else ""


def short(s, n=60):
    s = " ".join(str(s).split())
    return s if len(s) <= n else s[:n - 3] + "..."


class Bridge:
    def __init__(self, spool, provider=None, store=None, lookup=None):
        self.spool, self.provider = spool, provider
        self.lookup = lookup  # gamedb.lookup_creature when --gamedb, else no lookup tool
        self.tools = TOOLS + [LOOKUP_TOOL] if lookup else TOOLS
        self.store = store if store is not None else NotesStore(os.path.join(spool, "notes.db"))
        self.calls = collections.deque()
        os.makedirs(os.path.join(spool, "replies"), exist_ok=True)

    # ---------- spool tailing ----------

    def _offset_path(self):
        return os.path.join(self.spool, "bridge.offset")

    def _load_offset(self):
        try:
            with open(self._offset_path(), encoding="utf-8") as f:
                o = json.load(f)
            return o["file"], int(o["offset"])
        except (OSError, ValueError, KeyError):
            return "", 0

    def _save_offset(self, name, off):
        tmp = self._offset_path() + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump({"file": name, "offset": off}, f)
        os.replace(tmp, self._offset_path())

    def run_once(self):
        return self.poll()

    def poll(self):
        """Process every complete line not yet seen. Returns number of lines handled."""
        edir = os.path.join(self.spool, "events")
        try:
            files = sorted(n for n in os.listdir(edir) if n.endswith(".jsonl"))
        except FileNotFoundError:
            return 0
        cur, off = self._load_offset()
        done = 0
        for i, name in enumerate(files):
            if name < cur:
                continue
            if name != cur:
                cur, off = name, 0
            with open(os.path.join(edir, name), "rb") as f:
                f.seek(off)
                data = f.read()
            pos = 0
            while True:
                nl = data.find(b"\n", pos)
                if nl < 0:
                    break
                self.handle_line(data[pos:nl], name)
                pos = nl + 1
                done += 1
                self._save_offset(name, off + pos)
            off += pos
            if pos < len(data) and i + 1 < len(files):
                log.warning("%s: dropping unterminated last line (newer file exists)", name)
                off += len(data) - pos
                self._save_offset(name, off)
            # else: keep the partial last line for the next read
        return done

    def handle_line(self, raw, where):
        try:
            ev = json.loads(raw.decode("utf-8"))
            if not isinstance(ev, dict) or not isinstance(ev.get("type"), str):
                raise ValueError("not an event object")
            if not isinstance(ev.get("id"), str) or not ID_RE.match(ev["id"]):
                raise ValueError("bad id")
            g = ev["owner"]["guid"]
            if not isinstance(g, int) or isinstance(g, bool) or g <= 0:
                raise ValueError("bad owner guid")
            if ev.get("v") != 1:
                raise ValueError("unknown version")
            if ev["id"].split("-")[0] != str(g):
                raise ValueError("id does not start with owner guid")
        except (ValueError, KeyError, TypeError) as e:
            if raw.strip():
                log.warning("%s: skipping bad line (%s)", where, e)
            return
        try:
            self.handle_event(ev)
        except Exception:
            log.exception("event %s (%s) failed", ev.get("id"), ev.get("type"))

    # ---------- events ----------

    def handle_event(self, ev):
        self.store.ingest_event(ev)
        t, owner = ev["type"], int(ev["owner"]["guid"])
        data = ev.get("data") or {}
        if t in ("say", "note") and not clean_text(data.get("text")).strip():
            self.reply(ev, "Nothing to save: add some text.")
        elif t == "say":
            self.reply(ev, self.do_say(ev, owner, clean_text(data.get("text"))))
        elif t == "note":
            text = clean_text(data.get("text"))
            self.store.add_note(owner, "report", text, event_id=ev["id"], evidence=self._ctx_ids(owner),
                                where=ev.get("where"), source="player")
            self.reply(ev, f"Noted: {short(text)}")
        elif t == "search":
            self.reply(ev, self.do_search(owner, clean_text(data.get("query"))))

    def _ctx_ids(self, owner):
        return tuple(e.get("id") for e in self.store.context(owner, 15)[-20:] if e.get("id"))

    def reply(self, ev, text):
        rdir = os.path.join(self.spool, "replies")
        path = os.path.join(rdir, f"{ev['id']}.json")
        body = {"v": 1, "id": ev["id"], "owner_guid": int(ev["owner"]["guid"]),
                "text": fit_reply(redact(text)), "ts": now_iso()}
        with open(path + ".tmp", "w", encoding="utf-8") as f:
            json.dump(body, f, ensure_ascii=False)
        os.replace(path + ".tmp", path)

    def do_search(self, owner, query, limit=5):
        hits = self.store.search(owner, query, limit)
        if not hits:
            return "No notes match."
        return "\n".join(f"#{h.get('id')} {str(h.get('ts', ''))[:10]} {h.get('kind')}: {short(h.get('text', ''), 180)}"
                         for h in hits)

    # ---------- say / AI ----------

    def _rate_ok(self):
        t = time.monotonic()
        while self.calls and t - self.calls[0] > 60:
            self.calls.popleft()
        if len(self.calls) >= RATE_PER_MIN:
            return False
        self.calls.append(t)
        return True

    def _prompt(self, ev, owner, text):
        ctx = self.store.context(owner, 15)[-CONTEXT_EVENTS:]
        lines = [f"[{e.get('id')}] {str(e.get('ts', ''))[11:19]} {e.get('type')} "
                 f"{short(json.dumps(e.get('data') or {}, ensure_ascii=False), 120)}" for e in ctx]
        parts = [f"Owner location: {json.dumps(ev.get('where') or {})}",
                 "Recent server events (observed facts):\n" + ("\n".join(lines) or "(none)")]
        hits = [h for h in self.store.search(owner, text, 6) if h.get("event_id") != ev["id"]][:5]
        if hits:
            parts.append("Earlier notes:\n" + "\n".join(
                f"#{h.get('id')} {h.get('kind')}: {short(h.get('text', ''), 200)}" for h in hits))
        if ctx:
            try:
                since = parse_ts(ev["ts"]) - datetime.timedelta(minutes=15)
                ll = self.store.log_lines(owner, since, ev["ts"], ev.get("where"))[-15:]
                if ll:
                    parts.append("Worldserver log excerpt (observed):\n" + "\n".join(short(redact(x), 200) for x in ll))
            except Exception as e:
                log.warning("log_lines failed: %s", type(e).__name__)
        parts.append(f"Owner says (event {ev['id']}): {text}")
        return "\n\n".join(parts), {e.get("id") for e in ctx} | {ev["id"]}

    def do_say(self, ev, owner, text):
        self.store.add_note(owner, "chat", text, event_id=ev["id"], where=ev.get("where"), source="player")

        def offline(reason, msg=OFFLINE):
            log.warning("say %s: %s; saving as report", ev["id"], reason)
            self.store.add_note(owner, "report", text, event_id=ev["id"], evidence=self._ctx_ids(owner),
                                where=ev.get("where"), source="player")
            return msg

        if self.provider is None:
            return offline("no key")
        if not self._rate_ok():
            return offline("rate limit", BUSY)
        prompt, known_ids = self._prompt(ev, owner, text)
        log.debug("prompt for %s:\n%s", ev["id"], prompt)
        messages = [{"role": "user", "content": prompt}]
        turn = {"report": None}
        answer = ""
        try:
            for _ in range(MAX_TOOL_ROUNDS):
                resp = self.provider.complete(messages, self.tools)
                answer = " ".join(b.get("text", "") for b in resp.get("content", [])
                                  if b.get("type") == "text").strip() or answer
                if resp.get("stop_reason") == "refusal":
                    return offline("refusal", "Saved. AI declined to answer.")
                uses = [b for b in resp.get("content", []) if b.get("type") == "tool_use"]
                if resp.get("stop_reason") != "tool_use" or not uses:
                    break
                messages.append({"role": "assistant", "content": resp["content"]})
                messages.append({"role": "user", "content": [
                    self._run_tool(u, ev, owner, text, known_ids, turn) for u in uses]})
        except Exception as e:  # any provider failure (ours raise ProviderError) = AI offline
            return offline(str(e) if isinstance(e, ProviderError) else type(e).__name__)
        answer = redact(answer) or "Saved."
        self.store.add_note(owner, "chat", answer, event_id=ev["id"], source="ai")
        return answer

    def _run_tool(self, use, ev, owner, text, known_ids, turn):
        inp = use.get("input") or {}
        res = {"type": "tool_result", "tool_use_id": use.get("id")}
        if use.get("name") == "search_notes":
            res["content"] = self.do_search(owner, clean_text(str(inp.get("query", ""))))
        elif use.get("name") == "lookup_creature" and self.lookup:
            try:
                res["content"] = gamedb.format_rows(self.lookup(str(inp.get("query", ""))))
            except Exception as e:  # DB down or denied: tell the model, keep the turn going
                log.warning("lookup_creature failed: %s", type(e).__name__)
                res.update(content="lookup unavailable", is_error=True)
        elif use.get("name") == "save_note" and inp.get("kind") in ("report", "guess") and inp.get("text"):
            # only cite events the bridge actually showed the model
            evidence = [i for i in inp.get("evidence_event_ids") or [] if i in known_ids][:20]
            about = None
            if inp["kind"] == "guess":
                if turn["report"] is None:  # a guess always points at a report
                    turn["report"] = self.store.add_note(owner, "report", text, event_id=ev["id"],
                                                         where=ev.get("where"), source="player")
                about = turn["report"]
            nid = self.store.add_note(owner, inp["kind"], clean_text(str(inp["text"])), event_id=ev["id"],
                                      evidence=tuple(evidence), where=ev.get("where"), source="ai",
                                      about_note_id=about)
            if inp["kind"] == "report":
                turn["report"] = nid
            res["content"] = f"saved note #{nid}"
        else:
            res.update(content="invalid tool call", is_error=True)
        return res


def run_once(spool, provider=None, store=None):
    """Process every complete event line in the spool, then return the number handled."""
    b = Bridge(spool, provider, store)
    try:
        return b.run_once()
    finally:
        if store is None:
            b.store.close()


def fake_provider():
    """--fake: W4's fake (tools/companion/tests/fake_provider.py, mode from COMPANION_FAKE_MODE) if present."""
    sys.path.insert(0, os.path.join(HERE, "..", "tests"))
    try:
        import fake_provider as fp
        return fp.FakeProvider(os.environ.get("COMPANION_FAKE_MODE", "guess"))
    except ImportError:
        return FakeProvider(save_note={"kind": "guess", "text": "Fake guess.", "evidence_event_ids": []})


def main(argv=None):
    ap = argparse.ArgumentParser(description="Chronicles companion bridge")
    ap.add_argument("--spool", required=True)
    ap.add_argument("--key-file")
    ap.add_argument("--model", default="claude-haiku-5-5")
    ap.add_argument("--fake", action="store_true", help="canned provider, no network")
    ap.add_argument("--log", action="append", default=[], help="worldserver log file (read-only), repeatable")
    ap.add_argument("--once", action="store_true", help="process pending lines and exit")
    ap.add_argument("--gamedb", action="store_true", help="offer the read-only lookup_creature tool (MySQL companion_ro)")
    ap.add_argument("--verbose", action="store_true", help="debug logging (includes prompts)")
    a = ap.parse_args(argv)
    logging.basicConfig(stream=sys.stderr, level=logging.DEBUG if a.verbose else logging.INFO,
                        format="%(asctime)s %(levelname)s %(message)s")

    if a.fake:
        provider = fake_provider()
    else:
        key = read_key(a.key_file)
        provider = AnthropicProvider(key, a.model) if key else None
        if provider is None:
            log.warning("no API key; running offline (notes still saved)")
    store = NotesStore(os.path.join(a.spool, "notes.db"))
    for path in a.log:
        store.add_log_source(path)
    bridge = Bridge(a.spool, provider, store, lookup=gamedb.lookup_creature if a.gamedb else None)
    log.info("bridge up: spool=%s model=%s provider=%s", a.spool, a.model,
             type(provider).__name__ if provider else "offline")
    while True:
        bridge.poll()
        if a.once:
            return 0
        time.sleep(1)


if __name__ == "__main__":
    sys.exit(main())
