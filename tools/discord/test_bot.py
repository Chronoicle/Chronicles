# python test_bot.py: message handling and changelog splitting, without network
import bot

filed = []
bot.github = lambda path, body: filed.append((path, body)) or {"number": 500 + len(filed)}
T = (1_800_000_000 - 1420070400) * 1000


def msg(sec, author, text, type=0, reply=None, bot_=False, files=()):
    return {"id": str((T + sec * 1000) << 22), "author": {"id": author, "username": author, "bot": bot_}, "type": type,
            "content": text, "attachments": [{"filename": f} for f in files], "message_reference": {"message_id": reply} if reply else None}


s = {"seen": {}, "issues": {}, "last": {}}
h = lambda m: bot.handle(m, "1", "bug", s)
first = msg(0, "ann", "Quest X is broken @octocat\nstep 2")
assert h(first) == 501 and filed[-1][0] == "/issues" and filed[-1][1]["labels"] == ["bug"]
assert "@octocat" not in filed[-1][1]["body"] + filed[-1][1]["title"] and "> step 2" in filed[-1][1]["body"]
assert h(msg(60, "ann", "also here")) == 501 and filed[-1][0] == "/issues/501/comments"
assert h(msg(70, "bob", "same for me", 19, first["id"])) == 501 and filed[-1][0] == "/issues/501/comments"
assert h(msg(65, "ann", "Another quest right after it, with a text long enough to be a report")) == 504
n = len(filed)
assert h(first) is None      # already filed
old = msg(-20_000_000, "eve", "an old report that the old bot has read")
assert h({**old, "reactions": [{"emoji": {"name": "📝"}}]}) is None
assert h(msg(80, "bob", "thanks, that is a very long answer", 19, "999")) is None      # reply to something unknown
assert h(msg(90, "bob", "lol")) is None and h(msg(95, "b", "a long enough text here", bot_=True)) is None
assert h(msg(96, "bob", "a long enough text here", 7)) is None and len(filed) == n     # join message
assert h(msg(2000, "ann", "Another bug, much later")) == 500 + n + 1 and filed[-1][0] == "/issues"
assert h(msg(9000, "cat", "", files=["a.png"])) and "a.png" in filed[-1][1]["body"]
assert h(msg(9900, "dan", "x" * 300)) and len(filed[-1][1]["title"]) == 100

text = "\n".join("line %d " % i + "y" * 90 for i in range(60)) + "\n" + "z" * 4500
p = bot.parts(text)
assert all(0 < len(x) <= 2000 for x in p) and "".join(p).replace("\n", "") == text.replace("\n", "")
print("ok")
