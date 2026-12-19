"""Companion notes CLI (Refs #236). Read-only on notes.db except `add`.

  python notes_cli.py --spool <dir> [--owner GUID] [--log FILE ...] search <query>
  python notes_cli.py --spool <dir> show <note id>
  python notes_cli.py --spool <dir> recent [--days N]
  python notes_cli.py --spool <dir> export <note id|query> --md
  python notes_cli.py --spool <dir> add <report|chat> <text>
"""
import argparse
import os
import sys
from datetime import timedelta

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from notes import NotesStore, parse_ts, place_name  # noqa: E402

LOG_BEFORE_MIN, LOG_AFTER_MIN, LOG_EXCERPT = 10, 1, 40


def _owner(store, wanted):
    if wanted is not None:
        return wanted
    guids = {r[0] for r in store.db.execute("SELECT guid FROM owners UNION SELECT DISTINCT owner_guid FROM notes")}
    if len(guids) != 1:
        sys.exit("pass --owner GUID (owners in this store: %s)" % (sorted(guids) or "none"))
    return guids.pop()


def _where(w):
    if not w:
        return "unknown"
    parts = ["%s %s" % (k, w[k]) for k in ("map", "zone", "area", "instance") if k in w]
    if place_name(w):
        parts.insert(0, place_name(w))
    if all(k in w for k in ("x", "y", "z")):
        parts.append("x %.1f y %.1f z %.1f" % (w["x"], w["y"], w["z"]))
    return ", ".join(parts)


def _line(n):
    first = n["text"].splitlines()[0] if n["text"] else ""
    return "#%d %s %-6s %s" % (n["id"], n["ts"], n["kind"], first[:120])


def _logs(store, owner, note, extra):
    ts = parse_ts(note["ts"])
    paths = store.log_sources() + [(os.path.abspath(p), 0) for p in extra]
    return store.log_lines(owner, ts - timedelta(minutes=LOG_BEFORE_MIN), ts + timedelta(minutes=LOG_AFTER_MIN),
                           note["where"], limit=LOG_EXCERPT, paths=paths)


def _report_of(store, owner, note):
    """A fact or guess is shown through the report it is about."""
    if note["kind"] in ("fact", "guess") and note["about_note_id"]:
        return store.note(owner, note["about_note_id"]) or note
    return note


def markdown(store, owner, note, extra_logs=()):
    report = _report_of(store, owner, note)
    related = store.related(owner, report["id"])
    facts = [n for n in related if n["kind"] == "fact"]
    guesses = [n for n in related if n["kind"] == "guess"]
    out = ["### Companion report #%d" % report["id"], "",
           "**Reporter:** owner", "**When:** %s (UTC)" % report["ts"], "**Where:** %s" % _where(report["where"]),
           "", "**What the player reported**", ""]
    out += ["> " + l for l in report["text"].splitlines()] or ["> (empty)"]
    out += ["", "**Observed facts** (server events, UTC)", ""]
    fact_lines = [l for f in facts for l in f["text"].splitlines()]
    if not fact_lines:  # no frozen snapshot: compute from the events still stored
        fact_lines = ["%s %s (event %s)" % (i["ts"], i["text"], i["event_id"])
                      for i in store.evidence_for(owner, report["ts"])]
    out += ["- " + l for l in fact_lines] or ["- none recorded"]
    ids = sorted({"%s %s" % (k, v) for f in facts for e in f["entities"] for k, v in e.items()
                  if k not in ("type", "name") and not isinstance(v, list)})
    if ids:
        out += ["", "IDs: " + ", ".join("`%s`" % i for i in ids)]
    out += ["", "**AI guesses** (hypotheses, not verified)", ""]
    out += ["- GUESS: " + g["text"].replace("\n", " ") for g in guesses] or ["- none"]
    logs = _logs(store, owner, report, extra_logs)
    out += ["", "**Log excerpts**", ""]
    out += ["```text"] + logs + ["```"] if logs else ["none"]
    return "\n".join(out) + "\n"


def main(argv=None):
    ap = argparse.ArgumentParser(description="Chronicles companion notes")
    ap.add_argument("--spool", required=True)
    ap.add_argument("--owner", type=int, help="owner character GUID (default: the only owner in the store)")
    ap.add_argument("--log", action="append", default=[], help="extra worldserver log file to correlate (read-only)")
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("search")
    p.add_argument("query", nargs="+")
    p.add_argument("--limit", type=int, default=10)
    p = sub.add_parser("show")
    p.add_argument("id", type=int)
    p = sub.add_parser("recent")
    p.add_argument("--days", type=float, default=7)
    p = sub.add_parser("export")
    p.add_argument("target", nargs="+", help="note id or search query")
    p.add_argument("--md", action="store_true", required=True)
    p = sub.add_parser("add", help="add a manual note (the only command that writes)")
    p.add_argument("kind", choices=("report", "chat"))
    p.add_argument("text", nargs="+")
    a = ap.parse_args(argv)

    path = os.path.join(a.spool, "notes.db")
    if a.cmd == "add":
        with NotesStore(path) as store:
            owner = _owner(store, a.owner)
            print(store.add_note(owner, a.kind, " ".join(a.text), source="player"))
        return 0

    with NotesStore(path, readonly=True) as store:
        owner = _owner(store, a.owner)
        if a.cmd == "search":
            for n in store.search(owner, " ".join(a.query), a.limit):
                print(_line(n))
        elif a.cmd == "recent":
            for n in store.recent(owner, a.days, limit=200):
                print(_line(n))
        elif a.cmd == "show":
            n = store.note(owner, a.id)
            if not n:
                sys.exit("no note #%d for owner %d" % (a.id, owner))
            print(_line(n))
            print("where: %s  source: %s  about: %s" % (_where(n["where"]), n["source"], n["about_note_id"]))
            print(n["text"])
            for r in store.related(owner, n["id"]):
                print("  " + _line(r))
            evs = store.events(n["evidence"])
            if evs:
                print("evidence events:")
                for e in evs:
                    print("  %s %s %s %s" % (e["ts"], e["type"], e["id"], e["data"]))
            logs = _logs(store, owner, n, a.log)
            if logs:
                print("log excerpts:")
                for l in logs:
                    print("  " + l)
        elif a.cmd == "export":
            target = " ".join(a.target)
            n = store.note(owner, int(target)) if target.isdigit() else None
            if n is None:
                hits = store.search(owner, target, 1)
                if not hits:
                    sys.exit("nothing matches %r" % target)
                n = hits[0]
            sys.stdout.write(markdown(store, owner, n, a.log))
    return 0


if __name__ == "__main__":
    sys.exit(main())
