#!/usr/bin/env python3
"""Chronicles Discord bot. Standard library only. The lead agent runs it and files the GitHub issues itself.

  bot.py new               prints the messages in #bug-reports and #suggestions that came after the last `seen`
  bot.py seen ID...        after filing: remembers how far each channel is done and puts a check mark on these messages
  bot.py changelog FILE    posts FILE to #changelog ("-" = stdin)

.env next to this file (chmod 600) holds DISCORD_TOKEN. state.json holds the last message done per channel.
"""
import json, os, sys, time, urllib.error, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
STATE = os.path.join(HERE, "state.json")
GUILD = "1552349612726161459"
REPORTS = ("bug-reports", "suggestions")


def discord(method, path, body=None):
    with open(os.path.join(HERE, ".env")) as f:
        token = next(l.split("=", 1)[1].strip() for l in f if l.startswith("DISCORD_TOKEN="))
    headers = {"Authorization": "Bot " + token, "User-Agent": "DiscordBot (private, 1)", "Content-Type": "application/json"}
    for _ in range(5):
        req = urllib.request.Request("https://discord.com/api/v10" + path, method=method, headers=headers,
                                     data=json.dumps(body).encode() if body is not None else None)
        try:
            with urllib.request.urlopen(req, timeout=20) as r:
                return json.loads(r.read() or "null")
        except urllib.error.HTTPError as e:
            if e.code != 429:
                raise
            time.sleep(float(e.headers.get("Retry-After") or 5))
    sys.exit("still rate limited: " + path)


def channel(name):
    """The ID of the text channel whose name ends in `name` (channels can have an emoji in front)."""
    found = [c["id"] for c in discord("GET", "/guilds/%s/channels" % GUILD) if c["name"].endswith(name) and c["type"] in (0, 5)]
    if len(found) != 1:
        sys.exit("expected one text channel named %s, found %d" % (name, len(found)))
    return found[0]


def state():
    with open(STATE) as f:
        return json.load(f)


def new_messages(cid, after):
    out = []
    while True:
        page = sorted(discord("GET", "/channels/%s/messages?limit=100&after=%s" % (cid, after)), key=lambda m: int(m["id"]))
        out += page
        if len(page) < 100:
            return [m for m in out if m["type"] in (0, 19) and not m["author"].get("bot")]
        after = page[-1]["id"]


def show(m, cid):
    reply = (m.get("message_reference") or {}).get("message_id") if m["type"] == 19 else None
    lines = ["[%s] %s, %s%s" % (m["id"], m["author"]["username"], m["timestamp"][:16], ", reply to " + reply if reply else ""),
             "https://discord.com/channels/%s/%s/%s" % (GUILD, cid, m["id"])]
    return "\n".join(lines + [m["content"]] + ["(attachment) " + a["url"] for a in m["attachments"]]) + "\n"


def parts(text, limit=2000):
    """Splits at line ends into messages Discord accepts."""
    out = [""]
    for line in text.strip().splitlines():
        while len(line) > limit:
            out.append(line[:limit])
            line = line[limit:]
        if len(out[-1]) + len(line) + 1 > limit:
            out.append("")
        out[-1] += ("\n" if out[-1] else "") + line
    return [p for p in out if p.strip()]


def main(args):
    if args == ["new"]:
        done = state()
        for name in REPORTS:
            cid = channel(name)
            print("## #%s" % name)
            for m in new_messages(cid, done[cid]):
                print(show(m, cid))
    elif args[:1] == ["seen"] and len(args) > 1:
        done = state()
        for cid in done:
            for m in new_messages(cid, done[cid]):
                if m["id"] in args:
                    discord("PUT", "/channels/%s/messages/%s/reactions/%%E2%%9C%%85/@me" % (cid, m["id"]))
                    done[cid] = m["id"]
        with open(STATE + ".new", "w") as f:
            json.dump(done, f)
        os.replace(STATE + ".new", STATE)
    elif args[:1] == ["changelog"] and len(args) == 2:
        with (sys.stdin if args[1] == "-" else open(args[1], encoding="utf-8")) as f:
            text = f.read()
        cid = channel("changelog")
        for p in parts(text):
            print(discord("POST", "/channels/%s/messages" % cid, {"content": p, "allowed_mentions": {"parse": []}})["id"])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
