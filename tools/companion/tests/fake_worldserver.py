"""Fake worldserver for the Chronicles companion (Refs #236).

Writes contract-exact event lines into <spool>/events/YYYYMMDD-HH.jsonl (one full line per
write, flushed, file chosen by the event's UTC hour) and reads+deletes <spool>/replies/*.json,
printing what the companion would whisper. Contract: docs/companion/PROTOCOL.md.

    python fake_worldserver.py --spool DIR [--wait SECONDS]
"""
import argparse
import json
import os
import time
from datetime import datetime, timezone
from pathlib import Path

OWNER = {"guid": 123, "account": 1, "name": "Chronoicle"}
OWNER2 = {"guid": 456, "account": 2, "name": "Gabriel"}
DALARAN = {"map": 1220, "map_name": "Broken Isles", "zone": 7502, "zone_name": "Dalaran", "area": 7502,
           "area_name": "Dalaran", "instance": 0,
           "x": -853.0, "y": 4385.0, "z": 742.0, "o": 0.0, "difficulty": 0}
BRH = {"map": 1501, "map_name": "Black Rook Hold", "zone": 7805, "zone_name": "Black Rook Hold", "area": 7811,
       "area_name": "Black Rook Hold", "instance": 7,
       "x": 3121.5, "y": 7445.2, "z": 34.1, "o": 1.57, "difficulty": 2}
FELHOUND = {"entry": 98280, "guid": "Creature-0-3770-1501-7-98280-0000A1B2C3",
            "name": "Bloodscent Felhound", "level": 110, "elite": True}


def iso_ms(unix_ms):
    return datetime.fromtimestamp(unix_ms / 1000, timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z"


def cut_utf8(text, limit=500):
    """Cut text to at most `limit` UTF-8 bytes at a character boundary (contract rule)."""
    return text.encode("utf-8")[:limit].decode("utf-8", "ignore")


class FakeWorldserver:
    """One owner's event writer. Several instances may share a spool (like several owners online)."""

    def __init__(self, spool, owner=OWNER, where=DALARAN, start_ms=None, step_ms=1500):
        self.spool = Path(spool)
        self.owner = dict(owner)
        self.where = dict(where)
        self.now_ms = int(time.time() * 1000) if start_ms is None else start_ms
        self.step_ms = step_ms
        self.seq = 0
        self._partial = None
        (self.spool / "events").mkdir(parents=True, exist_ok=True)
        (self.spool / "replies").mkdir(parents=True, exist_ok=True)

    def make(self, type_, data=None):
        self.now_ms += self.step_ms
        self.seq += 1
        data = {k: cut_utf8(v) if isinstance(v, str) else v for k, v in (data or {}).items()}
        return {"v": 1, "id": f"{self.owner['guid']}-{self.now_ms}-{self.seq}", "ts": iso_ms(self.now_ms),
                "type": type_, "owner": dict(self.owner), "where": dict(self.where), "data": data}

    def path_for(self, event):
        hour = datetime.fromtimestamp(int(event["id"].split("-")[1]) / 1000, timezone.utc)
        return self.spool / "events" / hour.strftime("%Y%m%d-%H.jsonl")

    def write_raw(self, path, raw: bytes):
        with open(path, "ab") as f:  # one write per call, flushed
            f.write(raw)
            f.flush()

    def emit(self, type_, data=None):
        assert self._partial is None, "finish_partial() first: a partial line must stay the last bytes"
        ev = self.make(type_, data)
        line = json.dumps(ev, ensure_ascii=False, separators=(",", ":")) + "\n"
        self.write_raw(self.path_for(ev), line.encode("utf-8"))
        return ev

    def emit_partial(self, type_, data=None):
        """Write the first half of a line without its newline, as a reader may see mid-write."""
        ev = self.make(type_, data)
        raw = (json.dumps(ev, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8")
        half = len(raw) // 2
        self.write_raw(self.path_for(ev), raw[:half])
        self._partial = (self.path_for(ev), raw[half:])
        return ev

    def finish_partial(self):
        path, rest = self._partial
        self._partial = None
        self.write_raw(path, rest)

    def move(self, where):
        from_map = self.where["map"]
        self.where = dict(where)
        return self.emit("map", {"from_map": from_map})


def collect_replies(spool, out=print):
    """Read and delete every reply file, like the worldserver; print the whispers. Returns reply dicts."""
    replies = []
    for p in sorted(Path(spool, "replies").glob("*.json")):
        reply = json.loads(p.read_text(encoding="utf-8"))
        os.remove(p)
        replies.append(reply)
        if out:
            for line in reply.get("text", "").split("\n")[:8]:
                out(f"[Companion whispers to {reply.get('owner_guid')}]: {line}")
    return replies


def play_through(ws, pump=lambda: None):
    """Owner 1 script from issue #236. `pump()` runs after each event the bridge must answer.
    Returns the events by name."""
    ev = {}
    ev["login"] = ws.emit("login", {"level": 110, "class": 5, "race": 1})
    ev["summon"] = ws.emit("summon")
    ev["map"] = ws.move(BRH)
    ev["kill"] = ws.emit("kill", FELHOUND)          # deliberately no loot event
    ev["xp"] = ws.emit("xp", {"amount": 1234, "victim_entry": 98280})
    ev["say"] = ws.emit("say", {"text": "that Felhound dropped nothing and gave no rep"})
    pump()
    ev["note"] = ws.emit("note", {"text": "BRH felhound loot missing"})
    pump()
    ev["logout"] = ws.emit("logout", {"level": 110, "class": 5, "race": 1})
    ev["login2"] = ws.emit("login", {"level": 110, "class": 5, "race": 1})
    ev["search"] = ws.emit("search", {"query": "Black Rook Hold"})
    pump()
    return ev


def second_owner(ws, pump=lambda: None):
    """Owner 2: own note and a search that must never show owner 1's notes."""
    ev = {}
    ev["login"] = ws.emit("login", {"level": 110, "class": 1, "race": 2})
    ev["summon"] = ws.emit("summon")
    ev["note"] = ws.emit("note", {"text": "Gabriel private: Suramar portal sends me to the wrong spot"})
    pump()
    ev["search"] = ws.emit("search", {"query": "Felhound"})
    pump()
    return ev


def bad_stream(spool):
    """Lines that must never reach the AI or produce replies: not contract-shaped, foreign or broken.
    Returns the number of lines written. Use a separate spool: contract_check rightly fails on it."""
    ws = FakeWorldserver(spool, owner={"guid": 999, "account": 77, "name": "Randomplayer"})
    path = ws.path_for(ws.make("say"))
    good = ws.make("say", {"text": "hi"})
    lines = [
        b"not json at all\n",
        b'["a","list"]\n',
        json.dumps({**good, "v": 2}).encode() + b"\n",                          # unknown version
        json.dumps({k: v for k, v in good.items() if k != "owner"}).encode() + b"\n",  # no owner
        json.dumps({**good, "id": "abc"}).encode() + b"\n",                     # bad id
        json.dumps({**good, "id": "123-1-1"}).encode() + b"\n",                 # id guid != owner guid
        b'{"v":1,"text":"\xff\xfe broken utf8"}\n',
        json.dumps({**good, "v": 2, "data": {"text": "x" * 600}}).encode() + b"\n",     # text > 500 bytes
    ]
    for line in lines:
        ws.write_raw(path, line)
    return len(lines)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--spool", required=True)
    ap.add_argument("--wait", type=float, default=0, help="seconds to keep polling replies after the script")
    a = ap.parse_args()
    ws = FakeWorldserver(a.spool)
    poll = lambda: collect_replies(a.spool)
    for name, e in play_through(ws, poll).items():
        print(f"event {name}: {e['id']} {e['type']}")
    second_owner(FakeWorldserver(a.spool, owner=OWNER2, where=BRH), poll)
    end = time.time() + a.wait
    while time.time() < end:
        poll()
        time.sleep(0.5)


if __name__ == "__main__":
    main()
