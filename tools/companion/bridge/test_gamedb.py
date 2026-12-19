import json
import os
import subprocess
import tempfile
import unittest

import bridge
import gamedb


class FakeRun:
    def __init__(self, stdout=""):
        self.stdout, self.args = stdout, None

    def __call__(self, args, **kw):
        self.args = args
        return subprocess.CompletedProcess(args, 0, stdout=self.stdout)


class GameDbTest(unittest.TestCase):
    def test_name_is_hex_encoded_never_raw(self):
        evil = "Gul'dan'; DROP TABLE x; -- %_\\"
        sql = gamedb._sql(evil)
        self.assertNotIn("DROP", sql)
        self.assertNotIn("Gul'dan", sql)
        self.assertIn("UNHEX('" + "Gul'dan'; DROP TABLE x; --".encode().hex(), sql)
        self.assertTrue(sql.startswith("SELECT ") and "world.creature_template_wdb" in sql and "LIMIT 15" in sql)

    def test_numeric_matches_entry_and_display(self):
        sql = gamedb._sql("68245")
        self.assertIn("Entry = 68245", sql)
        self.assertIn("Displayid1 = 68245", sql)

    def test_empty_or_wildcard_only_does_not_query(self):
        run = FakeRun()
        self.assertEqual(gamedb.lookup_creature("  %%__ ", run=run), [])
        self.assertIsNone(run.args)

    def test_parses_rows_and_uses_readonly_user(self):
        run = FakeRun("104154\tGul'dan\tLord of the Shadow Council\t68500\n17008\tGul'dan\t\t16642\nbad line\n")
        rows = gamedb.lookup_creature("Gul'dan", run=run)
        self.assertIn("--user=companion_ro", run.args)
        self.assertEqual(rows[0], {"entry": "104154", "name": "Gul'dan", "title": "Lord of the Shadow Council",
                                   "display_ids": "68500"})
        self.assertEqual(len(rows), 2)
        self.assertIn("display 68500", gamedb.format_rows(rows))
        self.assertEqual(gamedb.format_rows([]), "no creature matches")


class ToolProvider:
    """First call asks lookup_creature, second answers with what the tool returned."""

    def __init__(self):
        self.calls = []

    def complete(self, messages, tools):
        self.calls.append((messages, [t["name"] for t in tools]))
        if len(self.calls) == 1:
            return {"stop_reason": "tool_use", "content": [
                {"type": "tool_use", "id": "toolu_1", "name": "lookup_creature", "input": {"query": "Gul'dan"}}]}
        result = messages[-1]["content"][0]["content"]
        return {"stop_reason": "end_turn", "content": [{"type": "text", "text": "Found: " + result.splitlines()[0]}]}


class BridgeLookupTest(unittest.TestCase):
    def run_say(self, lookup):
        d = tempfile.mkdtemp()
        os.makedirs(os.path.join(d, "events"))
        ev = {"v": 1, "id": "7-1797646829792-3", "ts": "2026-12-19T02:30:00.000Z", "type": "say",
              "owner": {"guid": 7, "account": 1, "name": "Chrond"},
              "where": {"map": 1220, "zone": 7502, "area": 7502, "instance": 0, "x": 0, "y": 0, "z": 0, "o": 0,
                        "difficulty": 0},
              "data": {"text": "find me a Gul'dan morph"}}
        with open(os.path.join(d, "events", "20261219-02.jsonl"), "w", encoding="utf-8") as f:
            f.write(json.dumps(ev) + "\n")
        provider = ToolProvider()
        b = bridge.Bridge(d, provider, lookup=lookup)
        b.poll()
        b.store.close()
        with open(os.path.join(d, "replies", ev["id"] + ".json"), encoding="utf-8") as f:
            return provider, json.load(f)["text"]

    def test_lookup_tool_offered_and_used(self):
        provider, text = self.run_say(lambda q: [{"entry": "104154", "name": "Gul'dan", "title": "", "display_ids": "68500"}])
        self.assertIn("lookup_creature", provider.calls[0][1])
        self.assertIn("display 68500", text)

    def test_lookup_failure_is_reported_to_model(self):
        def boom(q):
            raise subprocess.CalledProcessError(1, "mysql")
        provider, text = self.run_say(boom)
        self.assertIn("lookup unavailable", text)

    def test_no_lookup_tool_without_gamedb(self):
        b = bridge.Bridge(tempfile.mkdtemp(), None)
        self.assertNotIn("lookup_creature", [t["name"] for t in b.tools])
        b.store.close()


if __name__ == "__main__":
    unittest.main()
