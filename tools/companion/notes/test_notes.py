"""Run: python -m unittest discover -s tools/companion/notes"""
import contextlib
import io
import sqlite3
import os
import sys
import tempfile
import threading
import unittest
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import notes  # noqa: E402
import notes_cli  # noqa: E402
from notes import NotesStore, fmt_ts  # noqa: E402

ME, OTHER = 123, 456
T0 = datetime(2026, 12, 19, 21, 0, 0, tzinfo=timezone.utc)
WHERE = {"map": 1501, "map_name": "Black Rook Hold", "zone": 7805, "zone_name": "Black Rook Hold", "area": 7811,
         "area_name": "", "instance": 7, "x": 1.0, "y": 2.0, "z": 3.0}
_seq = [0]


def ev(etype, sec, data=None, owner=ME, name="Chronoicle", where=WHERE):
    _seq[0] += 1
    ts = T0 + timedelta(seconds=sec)
    return {"v": 1, "id": "%d-%d-%d" % (owner, int(ts.timestamp() * 1000), _seq[0]), "ts": fmt_ts(ts),
            "type": etype, "owner": {"guid": owner, "account": 1, "name": name}, "where": dict(where),
            "data": data or {}}


FELHOUND = {"entry": 98280, "guid": "Creature-0-1-1501-7-98280-0001", "name": "Bloodscent Felhound", "level": 110}


class Base(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        self.path = os.path.join(self.dir, "notes.db")
        self.s = NotesStore(self.path)

    def tearDown(self):
        self.s.close()

    def put(self, *events):
        for e in events:
            self.s.ingest_event(e)
        return events


class StoreTest(Base):
    def test_ingest_is_idempotent(self):
        e = ev("kill", 0, FELHOUND)
        for _ in range(3):
            self.s.ingest_event(e)
        self.assertEqual(self.s.db.execute("SELECT count(*) FROM events").fetchone()[0], 1)
        ctx = self.s.context(ME)
        self.assertEqual([c["id"] for c in ctx], [e["id"]])
        self.assertEqual(ctx[0]["data"]["entry"], 98280)

    def test_malformed_event_rejected(self):
        for bad in ({}, {"id": "x", "ts": "nope", "type": "kill", "owner": {"guid": 1}}, {"id": "x", "owner": 5}):
            with self.assertRaises(ValueError):
                self.s.ingest_event(bad)

    def test_context_window_and_order(self):
        self.put(ev("map", -3600, {"from_map": 1220}), ev("kill", -60, FELHOUND), ev("xp", -59, {"amount": 5}))
        self.assertEqual([c["type"] for c in self.s.context(ME, minutes=15)], ["kill", "xp"])
        self.assertEqual(self.s.context(OTHER), [])

    def test_fts_search_and_hostile_query(self):
        self.s.add_note(ME, "report", "The Felhound near the portal dropped nothing", auto_facts=False)
        self.s.add_note(ME, "chat", "hello there", auto_facts=False)
        self.assertEqual(len(self.s.search(ME, "felhound")), 1)
        for q in ['"felhound', "felhound)", "(felhound OR", "felhound NEAR portal", "felh*", "NEAR(a b)",
                  "text:felhound", "' OR 1=1 --", "AND", "^felhound", "felhound\x00"]:
            res = self.s.search(ME, q)  # must never raise
            self.assertIsInstance(res, list)
        self.assertEqual(self.s.search(ME, "felhound NEAR portal")[0]["kind"], "report")
        hit = self.s.search(ME, "felhound")[0]
        self.assertEqual(set(hit) >= {"id", "ts", "kind", "text", "where", "entities", "evidence"}, True)

    def test_empty_query_returns_newest(self):
        a = self.s.add_note(ME, "chat", "one", ts=T0, auto_facts=False)
        b = self.s.add_note(ME, "chat", "two", ts=T0 + timedelta(seconds=1), auto_facts=False)
        self.assertEqual([n["id"] for n in self.s.search(ME, "  ** ")], [b, a])

    def test_newest_first_on_ties(self):
        a = self.s.add_note(ME, "chat", "felhound", ts=T0, auto_facts=False)
        b = self.s.add_note(ME, "chat", "felhound", ts=T0 + timedelta(minutes=1), auto_facts=False)
        self.assertEqual([n["id"] for n in self.s.search(ME, "felhound")], [b, a])

    def test_numeric_id_search(self):
        k = ev("kill", 0, FELHOUND)
        self.put(k)
        by_entity = self.s.add_note(ME, "report", "this one is odd", entities=[{"entry": 98280}], auto_facts=False)
        by_event = self.s.add_note(ME, "report", "weird thing", evidence=[k["id"]], auto_facts=False)
        by_map = self.s.add_note(ME, "report", "map is broken", where={"map": 1220}, auto_facts=False)
        ids = {n["id"] for n in self.s.search(ME, "npc 98280")}
        self.assertEqual(ids, {by_entity, by_event})
        self.assertEqual([n["id"] for n in self.s.search(ME, "1220")], [by_map])

    def test_entity_names_are_searchable(self):
        n = self.s.add_note(ME, "report", "it did not drop", entities=[{"entry": 98280, "name": "Bloodscent Felhound"}],
                            auto_facts=False)
        self.assertEqual([h["id"] for h in self.s.search(ME, "bloodscent")], [n])

    def test_guess_requires_report(self):
        with self.assertRaises(ValueError):
            self.s.add_note(ME, "guess", "loot table empty")
        chat = self.s.add_note(ME, "chat", "hi", auto_facts=False)
        with self.assertRaises(ValueError):
            self.s.add_note(ME, "guess", "x", about_note_id=chat, source="ai")
        other = self.s.add_note(OTHER, "report", "theirs", auto_facts=False)
        with self.assertRaises(ValueError):
            self.s.add_note(ME, "guess", "x", about_note_id=other, source="ai")
        rep = self.s.add_note(ME, "report", "mine", auto_facts=False)
        g = self.s.add_note(ME, "guess", "loot table empty", about_note_id=rep, source="ai")
        self.assertEqual(self.s.note(ME, g)["about_note_id"], rep)

    def test_kind_and_source_separation(self):
        with self.assertRaises(ValueError):
            self.s.add_note(ME, "fact", "I am level 200")  # player words never become facts
        with self.assertRaises(ValueError):
            self.s.add_note(ME, "hypothesis", "x")
        with self.assertRaises(sqlite_error()):
            self.s.db.execute("INSERT INTO notes(ts, owner_guid, kind, text) VALUES ('t', 1, 'rumour', 'x')")

    def test_rejects_bad_notes(self):
        for kw in ({"text": ""}, {"text": "x" * (notes.MAX_TEXT + 1)}, {"text": "ok", "evidence": [1]},
                   {"text": "ok", "evidence": ["e"] * (notes.MAX_EVIDENCE + 1)}, {"text": "ok", "entities": [98280]},
                   {"text": "ok", "source": "admin"}):
            with self.assertRaises(ValueError, msg=kw):
                self.s.add_note(ME, "report", **kw)
        with self.assertRaises(ValueError):
            self.s.add_note("123", "report", "ok")

    def test_secrets_redacted_in_notes(self):
        n = self.s.add_note(ME, "report", "my password=hunter2 and token: abc", auto_facts=False)
        text = self.s.note(ME, n)["text"]
        self.assertNotIn("hunter2", text)
        self.assertNotIn("abc", text)

    def test_owner_isolation(self):
        self.put(ev("kill", 0, FELHOUND, owner=OTHER, name="Gabriel"))
        self.s.add_note(OTHER, "report", "felhound bug", ts=T0 + timedelta(seconds=5))
        mine = self.s.add_note(ME, "report", "felhound bug too", ts=T0 + timedelta(seconds=5))
        self.assertEqual([n["id"] for n in self.s.search(ME, "felhound")], [mine])
        self.assertIsNone(self.s.note(ME, mine - 2))
        self.assertEqual(self.s.evidence_for(ME, T0 + timedelta(seconds=5)), [])
        self.assertEqual(self.s.related(ME, mine), [])  # OTHER's kill is no evidence for ME
        self.assertEqual(self.s.search(ME, "98280"), [])


class PlaceTest(Base):
    def test_place_names_searchable(self):
        k = ev("kill", 0, FELHOUND)
        self.put(k)
        brh = self.s.add_note(ME, "report", "BRH loot missing", event_id=k["id"], auto_facts=False)
        dal = self.s.add_note(ME, "report", "vendor odd", where={"map": 1220, "map_name": "Broken Isles",
                                                                 "zone_name": "Dalaran"}, auto_facts=False)
        self.assertEqual([n["id"] for n in self.s.search(ME, "Black Rook Hold")], [brh])
        self.assertEqual([n["id"] for n in self.s.search(ME, '"black rook hold"')], [brh])
        self.assertEqual([n["id"] for n in self.s.search(ME, "rook")], [brh])
        self.assertEqual([n["id"] for n in self.s.search(ME, '"Rook Black"')], [])  # phrase is ordered
        self.assertEqual([n["id"] for n in self.s.search(ME, 'dalaran "broken isles"')], [dal])
        n = self.s.note(ME, brh)
        self.assertEqual(n["where"]["map_name"], "Black Rook Hold")
        self.assertNotIn("area_name", n["where"])  # empty name stored as NULL
        self.assertEqual(self.s.context(ME)[0]["where"]["zone_name"], "Black Rook Hold")

    def test_report_fact_names_place(self):
        self.put(ev("kill", 0, FELHOUND))
        rep = self.s.add_note(ME, "report", "BRH felhound", ts=T0 + timedelta(seconds=30))
        fact = self.s.related(ME, rep)[0]
        self.assertTrue(fact["text"].startswith("Place: Black Rook Hold (map 1501, instance 7)"), fact["text"])

    def test_migrates_v1_db(self):
        old = os.path.join(self.dir, "old.db")
        db = sqlite3.connect(old)
        db.executescript("CREATE TABLE schema_version(version INTEGER NOT NULL); INSERT INTO schema_version VALUES (1);"
                         + notes.MIGRATIONS[0])
        db.execute("INSERT INTO notes(ts, owner_guid, kind, text, map, entities) VALUES (?,?,?,?,?,?)",
                   (fmt_ts(T0), ME, "report", "old felhound note", 1501, '[{"entry": 98280}]'))
        db.commit()
        db.close()
        with NotesStore(old) as s:
            self.assertEqual(s.db.execute("SELECT max(version) FROM schema_version").fetchone()[0], 2)
            self.assertEqual(len(s.search(ME, "felhound")), 1)
            self.assertEqual(len(s.search(ME, "98280")), 1)
            s.ingest_event(ev("kill", 0, FELHOUND))
            n = s.add_note(ME, "report", "BRH again", ts=T0 + timedelta(seconds=1))
            self.assertIn(n, [h["id"] for h in s.search(ME, "Black Rook Hold")])


class EvidenceTest(Base):
    def test_kill_without_loot(self):
        self.put(ev("kill", 0, FELHOUND), ev("xp", 0, {"amount": 900, "victim_entry": 98280}))
        items = self.s.evidence_for(ME, T0 + timedelta(seconds=90))
        kill = [i for i in items if i["type"] == "kill"][0]
        self.assertIn("no loot event within 60 s of kill", kill["text"])
        self.assertEqual(kill["ids"]["entry"], 98280)
        self.assertEqual(kill["ts"], fmt_ts(T0))

    def test_kill_with_loot(self):
        self.put(ev("kill", 0, FELHOUND),
                 ev("loot", 5, {"item": 124124, "name": "Blood of Sargeras", "count": 1, "source": FELHOUND["guid"]}),
                 ev("loot", 6, {"item": 1, "name": "other mob", "count": 1, "source": "Creature-other"}))
        kill = [i for i in self.s.evidence_for(ME, T0 + timedelta(seconds=30)) if i["type"] == "kill"][0]
        self.assertIn("item 124124", kill["text"])
        self.assertNotIn("other mob", kill["text"])
        self.assertEqual(kill["ids"]["items"], [124124])

    def test_report_freezes_relevant_snapshot(self):
        """Prototype behaviour: a report snapshots up to 5 relevant events of the prior 900 s."""
        self.put(ev("map", -1000, {"from_map": 1220}))  # outside 900 s
        self.put(ev("kill", -300, FELHOUND))
        for i in range(8):
            self.put(ev("currency", -200 + i, {"currency": 1220, "count": i}))
        rep = self.s.add_note(ME, "report", "that Felhound dropped nothing", ts=T0)
        facts = self.s.related(ME, rep)
        self.assertEqual(len(facts), 1)
        fact = facts[0]
        self.assertEqual((fact["kind"], fact["source"]), ("fact", "server"))
        self.assertEqual(len(fact["evidence"]), notes.SNAPSHOT_MAX)
        self.assertIn("no loot event within 60 s", fact["text"])
        self.assertNotIn("entered map", fact["text"])
        self.assertEqual(fact["where"]["map"], 1501)
        # durable: the snapshot survives pruning of the raw events
        self.s.prune_events(ME, keep=0)
        self.assertEqual(self.s.context(ME), [])
        again = self.s.related(ME, rep)[0]
        self.assertIn("Bloodscent Felhound", again["text"])
        self.assertIn(again["id"], [n["id"] for n in self.s.search(ME, "98280")])  # IDs frozen in entities

    def test_report_without_events_has_no_fact(self):
        rep = self.s.add_note(ME, "report", "quiet", ts=T0)
        self.assertEqual(self.s.related(ME, rep), [])

    def test_durable_across_reopen(self):
        rep = self.s.add_note(ME, "report", "felhound", ts=T0)
        self.s.close()
        self.s = NotesStore(self.path)
        self.assertEqual(self.s.search(ME, "felhound")[0]["id"], rep)
        self.assertEqual(self.s.db.execute("SELECT max(version) FROM schema_version").fetchone()[0],
                         len(notes.MIGRATIONS))


class LogTest(Base):
    def write_log(self, lines, name="Server.log"):
        p = os.path.join(self.dir, name)
        with open(p, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
        return p

    def test_filter_window_and_redaction(self):
        self.put(ev("login", 0, {"level": 110}))  # teaches the store the owner's name
        p = self.write_log([
            "2026-12-19_20:00:00 Chronoicle too early",
            "2026-12-19_21:00:05 Player Chronoicle (GUID 123) logged in",
            "2026-12-19 21:00:06 Map 1501 instance 7 created",
            "2026-12-19 21:00:07 unrelated player Gabriel did a thing",
            "2026-12-19 21:00:08 Chronoicle auth password=hunter2 key=abc123 token: zzz",
            "  continuation for 123 Authorization: Bearer sk-ant-secretsecret",
            "2026-12-19 21:00:09 Player 1234 is not the owner",
            "2026-12-19 23:00:00 Chronoicle too late",
        ])
        self.s.add_log_source(p)
        lines = self.s.log_lines(ME, T0, T0 + timedelta(minutes=5), where={"map": 1501, "instance": 7})
        joined = "\n".join(lines)
        self.assertEqual(len(lines), 4, joined)
        for secret in ("hunter2", "abc123", "zzz", "sk-ant", "secretsecret"):
            self.assertNotIn(secret, joined)
        self.assertIn("[REDACTED]", joined)
        self.assertNotIn("too early", joined)
        self.assertNotIn("too late", joined)
        self.assertNotIn("Gabriel", joined)
        self.assertNotIn("1234", joined)
        self.assertTrue(lines[0].startswith("Server.log:2: "))
        self.assertEqual(len(self.s.log_lines(ME, T0, T0 + timedelta(minutes=5), limit=1)), 1)

    def test_large_log_seeks(self):
        start = T0 - timedelta(days=2)
        p = os.path.join(self.dir, "big.log")
        with open(p, "w", encoding="utf-8") as f:
            for i in range(172000):
                f.write("%s filler line %d\n" % ((start + timedelta(seconds=i)).strftime("%Y-%m-%d_%H:%M:%S"), i))
            f.write("%s GUID 123 target\n" % (T0 + timedelta(seconds=1)).strftime("%Y-%m-%d_%H:%M:%S"))
        lines = self.s.log_lines(ME, T0, T0 + timedelta(minutes=1), paths=[(p, 0)])
        self.assertEqual(len(lines), 1)
        self.assertRegex(lines[0], r"^big\.log:@\d+: .*target$")

    def test_utc_offset(self):
        p = self.write_log(["2026-12-19 22:00:05 GUID 123 local clock"])  # log in UTC+1
        self.s.add_log_source(p, utc_offset_minutes=60)
        self.assertEqual(len(self.s.log_lines(ME, T0, T0 + timedelta(minutes=1))), 1)

    def test_missing_log_is_ignored(self):
        self.assertEqual(self.s.log_lines(ME, T0, T0, paths=[(os.path.join(self.dir, "nope.log"), 0)]), [])


class CliTest(Base):
    def run_cli(self, *args):
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            notes_cli.main(["--spool", self.dir, *args])
        return buf.getvalue()

    def test_export_markdown_shape(self):
        self.put(ev("kill", 0, FELHOUND))
        log = os.path.join(self.dir, "Server.log")
        with open(log, "w") as f:
            f.write("2026-12-19 21:00:01 Chronoicle killed creature 98280 pass=secret1\n")
        rep = self.s.add_note(ME, "report", "that Felhound dropped nothing", ts=T0 + timedelta(seconds=90))
        self.s.add_note(ME, "guess", "loot template for 98280 may be empty", about_note_id=rep, source="ai")
        md = self.run_cli("--log", log, "export", str(rep), "--md")
        for part in ("### Companion report #%d" % rep, "**Reporter:** owner", "**Where:** Black Rook Hold, map 1501, zone 7805", "Place: Black Rook Hold (map 1501",
                     "> that Felhound dropped nothing", "**Observed facts**", "no loot event within 60 s",
                     "`entry 98280`", "**AI guesses** (hypotheses, not verified)",
                     "- GUESS: loot template for 98280 may be empty", "**Log excerpts**", "```text"):
            self.assertIn(part, md)
        self.assertNotIn("secret1", md)
        self.assertNotIn("Chronoicle (", md.split("**Log excerpts**")[0])  # no account details in header
        self.assertLess(md.index("**Observed facts**"), md.index("**AI guesses**"))
        # by query, and through the guess, lands on the same report
        self.assertIn("### Companion report #%d" % rep, self.run_cli("export", "felhound", "--md"))

    def test_search_show_recent_add(self):
        self.put(ev("kill", 0, FELHOUND))
        now = datetime.now(timezone.utc)
        rep = self.s.add_note(ME, "report", "felhound weird", ts=T0 + timedelta(seconds=5))
        self.s.db.execute("UPDATE notes SET ts=?", (fmt_ts(now - timedelta(days=3)),))
        self.s.db.commit()
        self.s.add_note(ME, "chat", "recent chat", ts=now, auto_facts=False)
        self.assertIn("#%d" % rep, self.run_cli("search", "felhound"))
        shown = self.run_cli("show", str(rep))
        self.assertIn("felhound weird", shown)
        self.assertIn("fact", shown)
        self.assertIn("recent chat", self.run_cli("recent", "--days", "1"))
        self.assertNotIn("felhound weird", self.run_cli("recent", "--days", "1"))
        new_id = int(self.run_cli("add", "report", "manual", "note").strip())
        self.assertEqual(self.s.note(ME, new_id)["text"], "manual note")

    def test_cli_is_read_only(self):
        self.s.add_note(ME, "chat", "x", auto_facts=False)
        ro = NotesStore(self.path, readonly=True)
        with self.assertRaises(sqlite_error()):
            ro.db.execute("DELETE FROM notes")
        ro.close()


class ConcurrencyTest(Base):
    def test_reader_while_writer_writes(self):
        errors, done = [], threading.Event()

        def writer():
            try:
                w = NotesStore(self.path)
                for i in range(300):
                    w.ingest_event(ev("kill", i, FELHOUND))
                    if i % 20 == 0:
                        w.add_note(ME, "report", "felhound %d" % i, ts=T0 + timedelta(seconds=i))
                w.close()
            except Exception as e:  # noqa: BLE001
                errors.append(e)
            finally:
                done.set()

        def reader():
            try:
                r = NotesStore(self.path, readonly=True)
                while not done.is_set():
                    r.search(ME, "felhound 98280")
                    r.context(ME)
                r.close()
            except Exception as e:  # noqa: BLE001
                errors.append(e)

        threads = [threading.Thread(target=writer)] + [threading.Thread(target=reader) for _ in range(2)]
        for t in threads:
            t.start()
        for t in threads:
            t.join(60)
        self.assertEqual(errors, [])
        self.assertEqual(len(self.s.search(ME, "felhound", limit=100)) >= 15, True)


def sqlite_error():
    import sqlite3
    return sqlite3.Error


if __name__ == "__main__":
    unittest.main()
