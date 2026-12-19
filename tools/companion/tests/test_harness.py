"""Self-tests for the W4 harness: fake worldserver, fake provider, contract_check (Refs #236)."""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import contract_check  # noqa: E402
import fake_worldserver as fw  # noqa: E402
from fake_provider import FakeProvider  # noqa: E402

TOOLS = [{"name": "save_note", "description": "x", "input_schema": {"type": "object"}},
         {"name": "search_notes", "description": "x", "input_schema": {"type": "object"}}]


def read_events(spool):
    """Reference reader: complete lines only, partial last line kept back."""
    out = []
    for f in sorted(Path(spool, "events").glob("*.jsonl")):
        *full, _rest = f.read_bytes().split(b"\n")
        out += [json.loads(line) for line in full]
    return out


class Harness(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.spool = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def test_play_through_is_contract_exact(self):
        ev = fw.play_through(fw.FakeWorldserver(self.spool))
        fw.second_owner(fw.FakeWorldserver(self.spool, owner=fw.OWNER2, where=fw.BRH))
        errs, warns = contract_check.check_spool(self.spool)
        self.assertEqual(errs, [])
        self.assertEqual(warns, [])
        events = read_events(self.spool)
        types = [e["type"] for e in events if e["owner"]["guid"] == 123]
        self.assertEqual(types, ["login", "summon", "map", "kill", "xp", "say", "note", "logout", "login", "search"])
        self.assertNotIn("loot", types)
        self.assertEqual(ev["kill"]["where"]["map"], 1501)
        self.assertEqual(ev["kill"]["where"]["instance"], 7)
        self.assertEqual(ev["kill"]["data"]["entry"], 98280)
        self.assertEqual(ev["map"]["data"], {"from_map": 1220})
        self.assertEqual(len({e["id"] for e in events}), len(events))

    def test_partial_last_line(self):
        ws = fw.FakeWorldserver(self.spool)
        ws.emit("summon")
        ev = ws.emit_partial("say", {"text": "half"})
        errs, warns = contract_check.check_spool(self.spool)
        self.assertEqual(errs, [])
        self.assertTrue(any("partial last line" in w for w in warns))
        self.assertEqual([e["type"] for e in read_events(self.spool)], ["summon"])
        with self.assertRaises(AssertionError):
            ws.emit("summon")
        ws.finish_partial()
        self.assertEqual(read_events(self.spool)[-1], ev)
        self.assertEqual(contract_check.check_spool(self.spool), ([], []))

    def test_text_cut_at_500_bytes_on_char_boundary(self):
        two_byte = "å"
        ev = fw.FakeWorldserver(self.spool).emit("say", {"text": two_byte * 400})
        self.assertEqual(ev["data"]["text"], two_byte * 250)

    def test_bad_stream_fails_contract(self):
        n = fw.bad_stream(self.spool)
        errs, _ = contract_check.check_spool(self.spool)
        text = "\n".join(errs)
        for needle in ("not UTF-8 JSON", "not a JSON object", "v must be 1", "owner: not an object",
                       "is not <owner_guid>", "id guid 123 != owner.guid 999", "max 500"):
            self.assertIn(needle, text)
        self.assertGreaterEqual(len(errs), n)

    def test_reply_files_read_deleted_and_checked(self):
        rep = Path(self.spool, "replies")
        rep.mkdir(parents=True)
        Path(self.spool, "events").mkdir()
        good = {"v": 1, "id": "123-1766178843120-6", "owner_guid": 123, "text": "Noted.\nSecond line", "ts": "x"}
        (rep / f"{good['id']}.json").write_text(json.dumps(good), encoding="utf-8")
        self.assertEqual(contract_check.check_spool(self.spool)[0], [])
        bad = dict(good, id="123-1766178843120-7", text="\n".join(["y" * 300] + ["z"] * 9))
        (rep / f"{bad['id']}.json").write_text(json.dumps(bad), encoding="utf-8")
        errs = contract_check.check_spool(self.spool)[0]
        self.assertTrue(any("max 8" in e for e in errs) and any("max 255" in e for e in errs))
        seen = []
        replies = fw.collect_replies(self.spool, out=seen.append)
        self.assertEqual([r["id"] for r in replies], [good["id"], bad["id"]])
        self.assertEqual(seen[:2], ["[Companion whispers to 123]: Noted.", "[Companion whispers to 123]: Second line"])
        self.assertEqual(len(seen), 2 + 8)  # worldserver whispers at most 8 lines
        self.assertEqual(list(rep.iterdir()), [])

    def test_secret_in_spool_is_an_error(self):
        fw.FakeWorldserver(self.spool).emit("say", {"text": "my key is sk-ant-api03-xyz"})
        self.assertTrue(any("secret" in e for e in contract_check.check_spool(self.spool)[0]))


class Provider(unittest.TestCase):
    def msgs(self, text="that Felhound dropped nothing; context: kill 123-1766178843120-4 entry 98280"):
        return [{"role": "user", "content": text}]

    def test_guess_tool_use_shape(self):
        p = FakeProvider("guess")
        r = p.complete(self.msgs(), TOOLS)
        self.assertEqual((r["type"], r["role"], r["stop_reason"]), ("message", "assistant", "tool_use"))
        self.assertTrue(r["id"].startswith("msg_") and r["stop_sequence"] is None)
        self.assertEqual(set(r["usage"]), {"input_tokens", "output_tokens"})
        text, tool = r["content"]
        self.assertEqual(text["type"], "text")
        self.assertEqual(set(tool), {"type", "id", "name", "input"})
        self.assertEqual((tool["type"], tool["name"]), ("tool_use", "save_note"))
        self.assertTrue(tool["id"].startswith("toolu_"))
        self.assertEqual(tool["input"]["kind"], "guess")
        self.assertEqual(tool["input"]["evidence_event_ids"], ["123-1766178843120-4"])
        # second turn: assistant content echoed back, tool_result answered -> plain text
        follow = self.msgs() + [{"role": "assistant", "content": r["content"]},
                                {"role": "user", "content": [{"type": "tool_result", "tool_use_id": tool["id"],
                                                              "content": "saved note 7"}]}]
        r2 = p.complete(follow, TOOLS)
        self.assertEqual(r2["stop_reason"], "end_turn")
        self.assertEqual([b["type"] for b in r2["content"]], ["text"])

    def test_no_tool_use_without_tools_or_in_text_mode(self):
        self.assertEqual(FakeProvider("guess").complete(self.msgs(), [])["stop_reason"], "end_turn")
        self.assertEqual(FakeProvider("text").complete(self.msgs(), TOOLS)["stop_reason"], "end_turn")

    def test_rejects_bad_request_shapes(self):
        p = FakeProvider("text")
        for bad in ([], [{"role": "system", "content": "x"}],
                    [{"role": "user", "content": [{"type": "tool_result", "tool_use_id": "toolu_nope"}]}]):
            with self.assertRaises(ValueError):
                p.complete(bad, TOOLS)

    def test_failure_modes(self):
        with self.assertRaises(ConnectionError):
            FakeProvider("raise").complete(self.msgs(), TOOLS)
        with self.assertRaises(TimeoutError):
            FakeProvider("timeout", delay=0.01).complete(self.msgs(), TOOLS)

    def test_env_mode(self):
        os.environ["COMPANION_FAKE_MODE"] = "raise"
        try:
            self.assertEqual(FakeProvider().mode, "raise")
        finally:
            del os.environ["COMPANION_FAKE_MODE"]


if __name__ == "__main__":
    unittest.main()
