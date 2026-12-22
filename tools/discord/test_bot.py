# python test_bot.py: reading, marking and splitting, without network
import json, os, tempfile
import bot

bot.STATE = os.path.join(tempfile.mkdtemp(), "state.json")
json.dump({"1": "10", "2": "0"}, open(bot.STATE, "w"))
msgs = [{"id": str(i), "type": 7 if i == 13 else 0, "author": {"username": "ann", "bot": i == 14}, "timestamp": "2026-12-22T10:00:00",
         "content": "text %d" % i, "attachments": []} for i in range(1, 251)]
marked = []


def fake(method, path, body=None):
    if method == "PUT":
        return marked.append(path.split("/")[4])
    after = int(path.rsplit("=", 1)[1])
    return [m for m in msgs if int(m["id"]) > after][:100][::-1] if path.startswith("/channels/1/") else []


bot.discord = fake
got = [m["id"] for m in bot.new_messages("1", "10")]
assert got == [str(i) for i in range(11, 251) if i not in (13, 14)]
assert "text 11" in bot.show(msgs[10], "1")
bot.main(["seen", "11", "20"])
assert marked == ["11", "20"] and bot.state() == {"1": "20", "2": "0"}

text = "\n".join("line %d " % i + "y" * 90 for i in range(60)) + "\n" + "z" * 4500
p = bot.parts(text)
assert all(0 < len(x) <= 2000 for x in p) and "".join(p).replace("\n", "") == text.replace("\n", "")
print("ok")
