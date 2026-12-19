"""Validate a companion spool directory against docs/companion/PROTOCOL.md (Refs #236).

    python contract_check.py <spool>      exit 0 = no errors (warnings are printed but allowed)

Works on spools from fake_worldserver.py or the real worldserver + bridge.
"""
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

ID_RE = re.compile(r"^(\d+)-(\d+)-(\d+)$")
TS_RE = re.compile(r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d{1,6})?Z$")
FILE_RE = re.compile(r"^\d{8}-\d{2}\.jsonl$")
I, S, B, N = "int", "str", "bool", "num"
OWNER = {"guid": I, "account": I, "name": S}
WHERE = {"map": I, "map_name": S, "zone": I, "zone_name": S, "area": I, "area_name": S, "instance": I, "x": N, "y": N, "z": N, "o": N, "difficulty": I}
LEVEL = {"level": I, "class": I, "race": I}
DATA = {
    "summon": {}, "dismiss": {}, "login": LEVEL, "logout": LEVEL, "map": {"from_map": I},
    "say": {"text": S}, "note": {"text": S}, "search": {"query": S},
    "kill": {"entry": I, "guid": S, "name": S, "level": I, "elite": B},
    "death": {"killer_entry": I, "killer_name": S},
    "loot": {"item": I, "name": S, "count": I, "source": S},
    "quest_accept": {"quest": I, "title": S}, "quest_reward": {"quest": I, "title": S},
    "xp": {"amount": I, "victim_entry": I},
    "reputation": {"faction": I, "standing": I, "incremental": B},
    "currency": {"currency": I, "count": I}, "spell_fail": {"spell": I, "result": I},
}
SECRET_RE = re.compile(rb"sk-ant-|password=|api[_-]?key", re.I)


def _is(v, t):
    if t == B:
        return isinstance(v, bool)
    if isinstance(v, bool):
        return False
    return {I: isinstance(v, int), S: isinstance(v, str), N: isinstance(v, (int, float))}[t]


def _fields(obj, spec, where, errs):
    if not isinstance(obj, dict):
        return errs.append(f"{where}: not an object")
    for k, t in spec.items():
        if k not in obj:
            errs.append(f"{where}.{k}: missing")
        elif not _is(obj[k], t):
            errs.append(f"{where}.{k}: expected {t}, got {type(obj[k]).__name__}")


def check_event(ev, errs, warns, at=""):
    if not isinstance(ev, dict):
        return errs.append(f"{at}: line is not a JSON object")
    _fields(ev, {"v": I, "id": S, "ts": S, "type": S}, at, errs)
    if ev.get("v") != 1:
        errs.append(f"{at}: v must be 1, got {ev.get('v')!r}")
    _fields(ev.get("owner"), OWNER, f"{at} owner", errs)
    _fields(ev.get("where"), WHERE, f"{at} where", errs)
    m = ID_RE.match(str(ev.get("id")))
    if not m:
        errs.append(f"{at}: id {ev.get('id')!r} is not <owner_guid>-<unix_ms>-<seq>")
    elif isinstance(ev.get("owner"), dict) and m.group(1) != str(ev["owner"].get("guid")):
        errs.append(f"{at}: id guid {m.group(1)} != owner.guid {ev['owner'].get('guid')}")
    if not TS_RE.match(str(ev.get("ts"))):
        errs.append(f"{at}: ts {ev.get('ts')!r} is not UTC ISO 8601 with Z")
    data = ev.get("data")
    if not isinstance(data, dict):
        return errs.append(f"{at}: data is not an object")
    if ev.get("type") not in DATA:
        warns.append(f"{at}: unknown type {ev.get('type')!r} (not in PROTOCOL.md)")
    else:
        _fields(data, DATA[ev["type"]], f"{at} data", errs)
    for k, v in data.items():
        if isinstance(v, str) and len(v.encode("utf-8")) > 500:
            errs.append(f"{at}: data.{k} is {len(v.encode('utf-8'))} bytes (max 500)")


def check_reply(path, errs):
    at = f"replies/{path.name}"
    try:
        r = json.loads(path.read_bytes().decode("utf-8"))
    except (UnicodeDecodeError, ValueError) as e:
        return errs.append(f"{at}: not UTF-8 JSON ({e})")
    _fields(r, {"v": I, "id": S, "owner_guid": I, "text": S, "ts": S}, at, errs)
    if not isinstance(r, dict):
        return
    if r.get("v") != 1:
        errs.append(f"{at}: v must be 1")
    if not ID_RE.match(str(r.get("id"))) or path.stem != r.get("id"):
        errs.append(f"{at}: id {r.get('id')!r} must be an event id and equal the file name")
    lines = str(r.get("text", "")).split("\n")
    if len(lines) > 8:
        errs.append(f"{at}: {len(lines)} lines (max 8)")
    for n, line in enumerate(lines, 1):
        if len(line.encode("utf-8")) > 255:
            errs.append(f"{at}: line {n} is {len(line.encode('utf-8'))} bytes (max 255)")


def check_spool(spool):
    """Return (errors, warnings) as lists of strings."""
    spool, errs, warns, seen = Path(spool), [], [], set()
    if not (spool / "events").is_dir():
        errs.append("events/ missing")
    for f in sorted((spool / "events").glob("*")) if (spool / "events").is_dir() else ():
        if not FILE_RE.match(f.name):
            warns.append(f"events/{f.name}: name is not YYYYMMDD-HH.jsonl")
            continue
        raw = f.read_bytes()
        lines = raw.split(b"\n")
        if lines[-1]:
            warns.append(f"events/{f.name}: partial last line ({len(lines[-1])} bytes), allowed while writing")
        for n, line in enumerate(lines[:-1], 1):
            at = f"events/{f.name}:{n}"
            try:
                ev = json.loads(line.decode("utf-8"))
            except (UnicodeDecodeError, ValueError) as e:
                errs.append(f"{at}: not UTF-8 JSON ({e})")
                continue
            check_event(ev, errs, warns, at)
            if isinstance(ev, dict):
                if ev.get("id") in seen:
                    errs.append(f"{at}: duplicate id {ev.get('id')}")
                seen.add(ev.get("id"))
                m = ID_RE.match(str(ev.get("id")))
                if m:
                    hour = datetime.fromtimestamp(int(m.group(2)) / 1000, timezone.utc).strftime("%Y%m%d-%H")
                    if not f.name.startswith(hour):
                        warns.append(f"{at}: event UTC hour {hour} differs from file name")
    for p in sorted((spool / "replies").glob("*.json")) if (spool / "replies").is_dir() else ():
        check_reply(p, errs)
    for p in [*spool.glob("events/*"), *spool.glob("replies/*")]:
        if p.is_file() and SECRET_RE.search(p.read_bytes()):
            errs.append(f"{p.relative_to(spool)}: looks like it contains a secret")
    return errs, warns


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if len(argv) != 1:
        print(__doc__)
        return 2
    errs, warns = check_spool(argv[0])
    for w in warns:
        print("warning:", w)
    for e in errs:
        print("error:", e)
    print(f"{len(errs)} errors, {len(warns)} warnings")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
