"""End-to-end: fake worldserver -> real bridge (W2) + real notes store (W3) -> replies (Refs #236).

Skips with a message until tools/companion/bridge/bridge.py and tools/companion/notes/notes.py exist.

Bridge entry point this test expects (PROTOCOL.md does not name one yet), first match wins:
  bridge.run_once(spool_dir, provider=provider)              process every complete event line, then return
  bridge.Bridge(spool_dir, provider=provider).run_once()
The provider is fake_provider.FakeProvider (the same object `--fake` should build).
"""
import importlib.util
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
COMPANION = HERE.parent
sys.path.insert(0, str(HERE))
import contract_check  # noqa: E402
import fake_worldserver as fw  # noqa: E402
from fake_provider import FakeProvider  # noqa: E402

OFFLINE = "Saved. AI offline."


def _load(name, path):
    if not path.is_file():
        return None
    sys.path.insert(0, str(path.parent))  # so the module's own sibling imports work
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


notes = _load("companion_notes", COMPANION / "notes" / "notes.py")
bridge = _load("companion_bridge", COMPANION / "bridge" / "bridge.py")
MISSING = [p for p, m in (("tools/companion/notes/notes.py (W3)", notes),
                          ("tools/companion/bridge/bridge.py (W2)", bridge)) if m is None]


def run_bridge(spool, provider):
    if hasattr(bridge, "run_once"):
        return bridge.run_once(str(spool), provider=provider)
    if hasattr(bridge, "Bridge"):
        return bridge.Bridge(str(spool), provider=provider).run_once()
    raise unittest.SkipTest("bridge.py has no run_once(spool, provider=...) or Bridge(spool, provider=...).run_once()")


def blob(x):
    return json.dumps(x, ensure_ascii=False, default=str).lower()


@unittest.skipIf(MISSING, "waiting for " + ", ".join(MISSING))
class EndToEnd(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)  # sqlite may hold notes.db open on Windows
        self.spool = Path(self.tmp.name)
        self.replies = []

    def tearDown(self):
        self.tmp.cleanup()

    def pump(self, provider):
        """Run the bridge once (a fresh instance each time, like a restart), check the spool while reply
        files still exist, then let the 'worldserver' read and delete them."""
        run_bridge(self.spool, provider)
        errs, _ = contract_check.check_spool(self.spool)
        self.assertEqual(errs, [], "contract_check on produced spool")
        got = fw.collect_replies(self.spool, out=None)
        self.replies += got
        return got

    def store(self):
        return notes.NotesStore(str(self.spool / "notes.db"))

    def reply_to(self, ev):
        hits = [r for r in self.replies if r["id"] == ev["id"]]
        self.assertEqual(len(hits), 1, f"exactly one reply to {ev['type']} {ev['id']}, got {hits}")
        self.assertEqual(hits[0]["owner_guid"], ev["owner"]["guid"])
        return hits[0]["text"]

    def test_play_through(self):
        ai = FakeProvider("guess")
        ws = fw.FakeWorldserver(self.spool)
        ev = fw.play_through(ws, pump=lambda: self.pump(ai))
        ev2 = fw.second_owner(fw.FakeWorldserver(self.spool, owner=fw.OWNER2, where=fw.BRH),
                              pump=lambda: self.pump(ai))
        # a partial last line must not break the bridge, and is processed once complete
        part = ws.emit_partial("xp", {"amount": 10, "victim_entry": 98280})
        self.pump(ai)
        ws.finish_partial()
        self.pump(ai)

        kill_id = ev["kill"]["id"]
        # replies: one per say/note/search, none for anything else, none twice
        answered = {ev[k]["id"] for k in ("say", "note", "search")} | {ev2[k]["id"] for k in ("note", "search")}
        self.assertEqual(sorted(r["id"] for r in self.replies), sorted(answered))
        self.assertTrue(self.reply_to(ev["say"]).strip())
        self.assertTrue(self.reply_to(ev["note"]).startswith("Noted"))

        # the AI saw the kill in its context
        self.assertIn("98280", blob([c[0] for c in ai.calls]))

        s = self.store()
        found = s.search(123, "felhound", limit=50)
        reports = [n for n in found if n["kind"] == "report" and "brh felhound loot missing" in n["text"].lower()]
        self.assertEqual(len(reports), 1, found)
        report = reports[0]
        self.assertEqual(report["owner_guid"], 123)
        self.assertEqual(report["event_id"], ev["note"]["id"])
        for key in ("id", "ts", "where", "entities", "evidence", "source"):
            self.assertIn(key, report)

        # evidence: the kill (entry 98280) and a server fact "no loot after kill"
        facts = [n for n in s.search(123, "loot", limit=50) if n["kind"] == "fact" and "no loot" in n["text"].lower()]
        self.assertTrue(facts, "a 'no loot after kill' fact note")
        self.assertIn(kill_id, blob(facts[0]["evidence"]))
        self.assertIn("98280", blob(facts[0]["entities"]))
        self.assertTrue(kill_id in blob(report["evidence"]) or str(facts[0]["id"]) in blob(report["evidence"]),
                        "report evidence links the kill event or the no-loot fact")

        # AI guess stored as guess (never fact), pointing at a report
        guesses = [n for n in s.search(123, "reputation", limit=50) if n["kind"] == "guess"]
        self.assertTrue(guesses, "the fake provider's save_note(kind=guess) was stored")
        g = guesses[0]
        self.assertEqual(g["source"], "ai")
        report_refs = {str(n["id"]) for n in s.search(123, "felhound", limit=50) if n["kind"] == "report"}
        report_refs |= {ev["say"]["id"], ev["note"]["id"]}
        self.assertTrue(any(r in blob(g) for r in report_refs), f"guess links a report: {g}")

        # after relog: search finds the note, reply carries its id
        hits = s.search(123, "Black Rook Hold", limit=50)  # note text says "BRH": map 1501 must be searchable by name
        self.assertIn(report["id"], [h["id"] for h in hits])
        self.assertTrue(all(h["id"] and h["ts"] for h in hits))
        self.assertIn(str(report["id"]), self.reply_to(ev["search"]))

        # isolation: owner 2 never sees owner 1's notes, and the other way round
        self.assertTrue(all(n["owner_guid"] == 456 for n in s.search(456, "felhound", limit=50)))
        self.assertNotIn("brh felhound loot missing", self.reply_to(ev2["search"]).lower())
        self.assertFalse([n for n in s.search(123, "Suramar", limit=50)])
        self.assertTrue(all(n["owner_guid"] == 123 for n in s.search(123, "felhound", limit=50)))
        ctx = blob(s.context(123, minutes=60))
        self.assertFalse([e["id"] for e in ev2.values() if e["id"] in ctx], "owner 2 events in owner 1 context")
        self.assertIn(part["id"], ctx)

    def test_offline_ai(self):
        for mode in ("raise", "timeout"):
            with self.subTest(mode=mode):
                ws = fw.FakeWorldserver(self.spool)
                ws.emit("login", {"level": 110, "class": 5, "race": 1})
                say = ws.emit("say", {"text": f"offline {mode} report felhound"})
                self.pump(FakeProvider(mode, delay=0.05))
                self.assertIn(OFFLINE, self.reply_to(say))
                saved = [n for n in self.store().search(123, mode, limit=10) if n["kind"] == "report"]
                self.assertEqual(len(saved), 1, f"report stored without the AI ({mode})")
                self.assertEqual(saved[0]["event_id"], say["id"])

    def test_bad_lines_are_ignored(self):
        n = fw.bad_stream(self.spool)
        self.assertGreater(n, 0)
        run_bridge(self.spool, FakeProvider("guess"))
        self.assertEqual(list((self.spool / "replies").glob("*.json")), [], "no reply to malformed lines")
        ws = fw.FakeWorldserver(self.spool)
        say = ws.emit("say", {"text": "still alive after junk"})
        run_bridge(self.spool, FakeProvider("text"))  # no contract_check: this spool is broken on purpose
        self.replies += fw.collect_replies(self.spool, out=None)
        self.assertTrue(self.reply_to(say))


if __name__ == "__main__":
    unittest.main()
