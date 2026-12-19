"""Fake AI provider for the companion bridge (Refs #236). No network.

`FakeProvider().complete(messages, tools)` returns a dict shaped like an Anthropic Messages API
response: {"id","type":"message","role":"assistant","model","content":[...],"stop_reason",
"stop_sequence","usage"}. Content blocks are {"type":"text","text"} and
{"type":"tool_use","id":"toolu_...","name","input"}.

Modes (constructor arg, or env COMPANION_FAKE_MODE when the bridge builds it for --fake):
  text     reply with text only (stop_reason "end_turn")
  guess    first turn: text + tool_use save_note(kind="guess") if the request offers save_note
           (stop_reason "tool_use"); after a tool_result: text only
  raise    raise ConnectionError (AI down)
  timeout  sleep `delay` seconds then raise TimeoutError (AI slow)
"""
import json
import os
import re
import time

ID_RE = re.compile(r"\b\d+-\d{10,}-\d+\b")
GUESS = "Guess: entry 98280 may have no creature_loot_template rows and no reputation on kill."


def _text(content):
    if isinstance(content, str):
        return content
    return "\n".join(b.get("text", "") or json.dumps(b.get("input", b.get("content", "")))
                     for b in content if isinstance(b, dict))


class FakeProvider:
    def __init__(self, mode=None, delay=0.0, model="claude-haiku-5-5"):
        self.mode = mode or os.environ.get("COMPANION_FAKE_MODE", "guess")
        self.delay = delay
        self.model = model
        self.calls = []        # (messages, tools, kwargs) for assertions
        self._issued = set()   # tool_use ids handed out

    def complete(self, messages, tools=None, **kwargs):
        self.calls.append((messages, tools, kwargs))
        if self.mode == "raise":
            raise ConnectionError("fake provider: AI offline")
        if self.mode == "timeout":
            time.sleep(self.delay)
            raise TimeoutError("fake provider: timed out")
        self._validate(messages)
        last = messages[-1]["content"]
        answered = isinstance(last, list) and any(b.get("type") == "tool_result" for b in last)
        offers_save = any(t.get("name") == "save_note" for t in tools or ())
        if self.mode == "guess" and offers_save and not answered:
            prompt = "\n".join(_text(m["content"]) for m in messages)
            near = [i for line in prompt.splitlines() if "98280" in line for i in ID_RE.findall(line)]
            ids = list(dict.fromkeys(near or ID_RE.findall(prompt)[-3:]))
            tid = f"toolu_fake{len(self.calls):04d}"
            self._issued.add(tid)
            content = [{"type": "text", "text": "Sounds like a loot table gap. Saving a guess."},
                       {"type": "tool_use", "id": tid, "name": "save_note",
                        "input": {"kind": "guess", "text": GUESS, "evidence_event_ids": ids}}]
            return self._message(content, "tool_use")
        text = "Saved your report and my guess." if answered else "Fake AI here. I hear you."
        return self._message([{"type": "text", "text": text}], "end_turn")

    def _validate(self, messages):
        """Reject request shapes the real API rejects, so bridge bugs show up in tests."""
        if not messages or messages[0].get("role") != "user":
            raise ValueError("messages must start with a user turn")
        for m in messages:
            if m.get("role") not in ("user", "assistant"):
                raise ValueError(f"bad role {m.get('role')!r} (system goes in the system parameter)")
            if isinstance(m["content"], list):
                for b in m["content"]:
                    if b.get("type") == "tool_result" and b.get("tool_use_id") not in self._issued:
                        raise ValueError(f"tool_result for unknown tool_use_id {b.get('tool_use_id')!r}")

    def _message(self, content, stop_reason):
        return {"id": f"msg_fake{len(self.calls):04d}", "type": "message", "role": "assistant",
                "model": self.model, "content": content, "stop_reason": stop_reason, "stop_sequence": None,
                "usage": {"input_tokens": 100, "output_tokens": 20}}
