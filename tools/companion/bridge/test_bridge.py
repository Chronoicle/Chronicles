"""Bridge tests (stdlib unittest, no network). Run: python -m unittest test_bridge -v"""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bridge  # noqa: E402  (puts ../notes on sys.path)
from notes import NotesStore  # noqa: E402

OWNER = {"guid": 123, "account": 1, "name": "Chronoicle"}
WHERE = {"map": 1501, "zone": 7805, "area": 7811, "instance": 7, "x": 1.0, "y": 2.0, "z": 3.0}


def ev(seq, type_, **data):
    return {"v": 1, "id": f"123-1766178843120-{seq}", "ts": "2026-12-19T21:14:03.120Z", "type": type_,
            "owner": OWNER, "where": WHERE, "data": data}


def line(e):
    return (json.dumps(e) + "\n").encode()


class Down:
    def complete(self, messages, tools):
        raise bridge.ProviderError("timeout")


class BridgeTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.spool = self.tmp.name
        os.makedirs(os.path.join(self.spool, "events"))
        self.store = NotesStore(os.path.join(self.spool, "notes.db"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def notes(self, kind=None):
        rows = self.store.db.execute("SELECT id FROM notes ORDER BY id").fetchall()
        out = [self.store.note(123, r["id"]) for r in rows]
        return [n for n in out if kind is None or n["kind"] == kind]

    def make(self, provider=None):
        return bridge.Bridge(self.spool, provider, self.store)

    def append(self, name, data):
        with open(os.path.join(self.spool, "events", name), "ab") as f:
            f.write(data)

    def reply(self, e):
        with open(os.path.join(self.spool, "replies", e["id"] + ".json"), encoding="utf-8") as f:
            return json.load(f)

    def test_offset_resume_with_partial_line(self):
        a, b, c = ev(1, "kill", entry=1), ev(2, "kill", entry=2), ev(3, "kill", entry=3)
        lb = line(b)
        self.append("20261219-21.jsonl", line(a) + lb[:10])
        self.assertEqual(self.make().poll(), 1)
        self.append("20261219-21.jsonl", lb[10:])
        br = self.make()  # restart: resumes from bridge.offset
        self.assertEqual(br.poll(), 1)
        self.append("20261219-22.jsonl", line(c))
        self.assertEqual(br.poll(), 1)
        self.assertEqual(br.poll(), 0)
        self.assertEqual([e["id"] for e in self.store.context(123)], [a["id"], b["id"], c["id"]])
        with open(os.path.join(self.spool, "bridge.offset")) as f:
            self.assertEqual(json.load(f), {"file": "20261219-22.jsonl", "offset": len(line(c))})

    def test_say_reply_with_fake_provider_and_tool_call(self):
        kill = ev(1, "kill", entry=98280, name="Bloodscent Felhound")
        say = ev(2, "say", text="the felhound dropped no loot, bug?")
        fake = bridge.FakeProvider("Report saved. Guess: loot table empty.",
                                   save_note={"kind": "guess", "text": "Loot table for 98280 empty",
                                              "evidence_event_ids": [kill["id"], "999-1-1"]})
        self.append("20261219-21.jsonl", line(kill) + line(say))
        self.make(fake).poll()
        self.assertEqual(self.reply(say)["text"], "Report saved. Guess: loot table empty.")
        self.assertEqual(self.reply(say)["owner_guid"], 123)
        prompt = fake.calls[0][0]["content"]
        self.assertIn("Bloodscent Felhound", prompt)
        self.assertIn("the felhound dropped no loot", prompt)
        # second call carries the tool_result for the save_note call
        self.assertEqual(fake.calls[1][-1]["content"][0]["tool_use_id"], "toolu_fake1")
        kinds = {n["kind"]: n for n in self.notes()}
        self.assertEqual(kinds["guess"]["source"], "ai")
        self.assertIn(kill["id"], kinds["guess"]["evidence"])
        self.assertNotIn("999-1-1", kinds["guess"]["evidence"])  # invented evidence dropped
        self.assertEqual(kinds["guess"]["about_note_id"], kinds["report"]["id"])  # guess -> report
        self.assertEqual(kinds["report"]["text"], "the felhound dropped no loot, bug?")
        self.assertEqual(kinds["fact"]["about_note_id"], kinds["report"]["id"])  # store's snapshot
        self.assertEqual(kinds["fact"]["source"], "server")
        self.assertEqual([n["source"] for n in self.notes("chat")], ["player", "ai"])

    def test_note(self):
        e = ev(1, "note", text="Quest 12345 giver missing in Suramar")
        self.append("20261219-21.jsonl", line(ev(0, "kill", entry=1)) + line(e))
        fake = bridge.FakeProvider()
        self.make(fake).poll()
        self.assertEqual(self.reply(e)["text"], "Noted: Quest 12345 giver missing in Suramar")
        n = self.notes("report")[-1]
        self.assertEqual((n["kind"], n["source"], n["event_id"]), ("report", "player", e["id"]))
        self.assertIn("123-1766178843120-0", n["evidence"])
        self.assertEqual(fake.calls, [])  # no AI

    def test_search(self):
        self.store.add_note(123, "report", "Felhound loot missing")
        self.store.add_note(456, "report", "Felhound other owner")
        e = ev(1, "search", query="felhound")
        self.append("20261219-21.jsonl", line(e))
        self.make().poll()
        text = self.reply(e)["text"]
        self.assertRegex(text, r"^#1 \d{4}-\d\d-\d\d report: Felhound loot missing$")
        self.assertNotIn("other owner", text)
        e2 = ev(2, "search", query="nothing here")
        self.append("20261219-21.jsonl", line(e2))
        self.make().poll()
        self.assertEqual(self.reply(e2)["text"], "No notes match.")

    def test_outage_fallback(self):
        for i, provider in enumerate([None, Down()]):
            e = ev(i, "say", text=f"boss {i} evades")
            self.append("20261219-21.jsonl", line(e))
            self.make(provider).poll()
            self.assertEqual(self.reply(e)["text"], "Saved. AI offline.")
            self.assertEqual(self.notes("report")[-1]["text"], f"boss {i} evades")

    def test_rate_limit(self):
        br = self.make(bridge.FakeProvider())
        br.calls.extend([bridge.time.monotonic()] * bridge.RATE_PER_MIN)
        e = ev(1, "say", text="hi")
        self.append("20261219-21.jsonl", line(e))
        br.poll()
        self.assertEqual(self.reply(e)["text"], "Saved. AI busy, ask again in a minute.")
        self.assertEqual(self.notes("report")[-1]["text"], "hi")
        self.assertEqual(br.provider.calls, [])

    def test_key_file_permission_refusal(self):
        path = os.path.join(self.spool, "key")
        with open(path, "w") as f:
            f.write("sk-test\n")
        with mock.patch.object(bridge.os, "stat", return_value=mock.Mock(st_mode=0o100644)):
            with self.assertRaises(SystemExit) as cm:
                bridge.read_key(path, posix=True)
        self.assertNotIn("sk-test", str(cm.exception))
        with mock.patch.object(bridge.os, "stat", return_value=mock.Mock(st_mode=0o100600)):
            self.assertEqual(bridge.read_key(path, posix=True), "sk-test")
        self.assertIsNone(bridge.read_key(os.path.join(self.spool, "missing"), posix=True))

    def test_bad_lines_skipped(self):
        good = ev(9, "note", text="still works")
        traversal = dict(ev(1, "note", text="x"), id="../../evil")
        bad_owner = dict(ev(2, "note", text="x"), owner={"guid": "123"})
        self.append("20261219-21.jsonl", b"{not json\n" + b"[1,2]\n" + b"\xff\xfe\n" + line(traversal)
                    + line(bad_owner) + line(good))
        with self.assertLogs("bridge", "WARNING") as logs:
            self.assertEqual(self.make().poll(), 6)
        self.assertEqual(len(logs.output), 5)
        self.assertEqual(os.listdir(os.path.join(self.spool, "replies")), [good["id"] + ".json"])

    def test_secrets_redacted_and_reply_fits(self):
        e = ev(1, "note", text="login fails, password=hunter2 token: abc")
        self.append("20261219-21.jsonl", line(e))
        self.make().poll()
        for text in (self.notes("report")[-1]["text"], self.reply(e)["text"]):
            self.assertNotIn("hunter2", text)
            self.assertNotIn("abc", text)
        long = "\n".join(["ä" * 300] * 12)
        out = bridge.fit_reply(long).split("\n")
        self.assertEqual(len(out), 8)
        self.assertTrue(all(len(x.encode()) <= 255 for x in out))

    def test_anthropic_request_shape_no_network(self):
        resp = mock.MagicMock()
        resp.__enter__.return_value.read.return_value = b'{"stop_reason":"end_turn","content":[]}'
        with mock.patch.object(bridge.urllib.request, "urlopen", return_value=resp) as uo:
            bridge.AnthropicProvider("sk-x", "claude-haiku-5-5").complete([{"role": "user", "content": "hi"}],
                                                                         bridge.TOOLS)
        req, kw = uo.call_args[0][0], uo.call_args[1]
        self.assertEqual(req.full_url, "https://api.anthropic.com/v1/messages")
        self.assertEqual(req.get_header("X-api-key"), "sk-x")
        self.assertEqual(req.get_header("Anthropic-version"), "2023-06-01")
        self.assertEqual(kw["timeout"], 20)
        body = json.loads(req.data)
        self.assertEqual([t["name"] for t in body["tools"]], ["save_note", "search_notes"])
        err = bridge.urllib.error.HTTPError(bridge.API_URL, 529, "overloaded", {}, None)
        with mock.patch.object(bridge.urllib.request, "urlopen", side_effect=err):
            with self.assertRaises(bridge.ProviderError):
                bridge.AnthropicProvider("sk-x", "m").complete([], [])

    def test_log_excerpt_in_prompt(self):
        logf = os.path.join(self.spool, "Server.log")
        with open(logf, "w") as f:
            f.write("2026-12-19 21:14:00 Creature 98280 evade bug for player 123 password=hunter2\n")
        self.store.add_log_source(logf)
        say = ev(2, "say", text="boss evades")
        fake = bridge.FakeProvider()
        self.append("20261219-21.jsonl", line(ev(1, "kill", entry=98280)) + line(say))
        self.make(fake).poll()
        prompt = fake.calls[0][0]["content"]
        self.assertIn("Server.log:", prompt)
        self.assertIn("evade bug", prompt)
        self.assertNotIn("hunter2", prompt)

    def test_bridge_writes_no_facts_for_plain_events(self):
        self.append("20261219-21.jsonl", line(ev(1, "death", killer_entry=98280, killer_name="Felhound")))
        self.make().poll()
        self.assertEqual(self.notes(), [])

if __name__ == "__main__":
    unittest.main()
