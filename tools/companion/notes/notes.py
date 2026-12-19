"""Chronicles companion notes store (Refs #236).

SQLite + FTS5, standard library only. One writer (the bridge) and any number of
readers (the CLI) can use <spool>/notes.db at the same time (WAL mode).
One NotesStore per thread: the connection is not shared across threads.
"""
import json
import os
import re
import sqlite3
from datetime import datetime, timedelta, timezone

KINDS = ("report", "fact", "guess", "chat")
WHERE_KEYS = ("map", "zone", "area", "instance", "x", "y", "z", "map_name", "zone_name", "area_name")
SOURCES = ("player", "server", "ai")
LOOT_WINDOW_S = 60
SNAPSHOT_WINDOW_MIN = 15   # report snapshots look this far back (900 s)
SNAPSHOT_MAX = 5           # and keep at most this many events
MAX_TEXT = 4000
MAX_EVIDENCE = 32
MAX_EVENTS_PER_OWNER = 50000
PRUNE_EVERY = 500

MIGRATIONS = [
    # v1
    """
    CREATE TABLE events(
        id TEXT PRIMARY KEY, ts TEXT NOT NULL, owner_guid INTEGER NOT NULL, type TEXT NOT NULL,
        map INTEGER, zone INTEGER, area INTEGER, instance INTEGER, x REAL, y REAL, z REAL,
        data TEXT NOT NULL DEFAULT '{}');
    CREATE INDEX events_owner_ts ON events(owner_guid, ts);
    CREATE TABLE owners(guid INTEGER PRIMARY KEY, name TEXT);
    CREATE TABLE notes(
        id INTEGER PRIMARY KEY, ts TEXT NOT NULL, owner_guid INTEGER NOT NULL,
        kind TEXT NOT NULL CHECK (kind IN ('report','fact','guess','chat')),
        text TEXT NOT NULL,
        map INTEGER, zone INTEGER, area INTEGER, instance INTEGER, x REAL, y REAL, z REAL,
        entities TEXT NOT NULL DEFAULT '[]', evidence TEXT NOT NULL DEFAULT '[]',
        source TEXT NOT NULL DEFAULT 'player', event_id TEXT,
        about_note_id INTEGER REFERENCES notes(id));
    CREATE INDEX notes_owner_ts ON notes(owner_guid, ts);
    CREATE INDEX notes_about ON notes(about_note_id);
    CREATE TABLE log_sources(path TEXT PRIMARY KEY, utc_offset_minutes INTEGER NOT NULL DEFAULT 0);
    -- ents = every scalar value in the entities JSON (names and IDs), so both are searchable.
    CREATE VIRTUAL TABLE notes_fts USING fts5(text, ents, tokenize='unicode61');
    CREATE TRIGGER notes_ai AFTER INSERT ON notes BEGIN
        INSERT INTO notes_fts(rowid, text, ents) VALUES (new.id, new.text,
            (SELECT group_concat(value, ' ') FROM json_tree(new.entities) WHERE type NOT IN ('object','array')));
    END;
    CREATE TRIGGER notes_ad AFTER DELETE ON notes BEGIN
        DELETE FROM notes_fts WHERE rowid = old.id;
    END;
    CREATE TRIGGER notes_au AFTER UPDATE OF text, entities ON notes BEGIN
        DELETE FROM notes_fts WHERE rowid = old.id;
        INSERT INTO notes_fts(rowid, text, ents) VALUES (new.id, new.text,
            (SELECT group_concat(value, ' ') FROM json_tree(new.entities) WHERE type NOT IN ('object','array')));
    END;
    """,
    # v2: place names (where.map_name/zone_name/area_name) stored and searchable (FTS column `place`).
    # FTS5 has no ADD COLUMN: rebuild the index and its triggers.
    """
    ALTER TABLE events ADD COLUMN map_name TEXT;
    ALTER TABLE events ADD COLUMN zone_name TEXT;
    ALTER TABLE events ADD COLUMN area_name TEXT;
    ALTER TABLE notes ADD COLUMN map_name TEXT;
    ALTER TABLE notes ADD COLUMN zone_name TEXT;
    ALTER TABLE notes ADD COLUMN area_name TEXT;
    DROP TRIGGER notes_ai;
    DROP TRIGGER notes_au;
    DROP TRIGGER notes_ad;
    DROP TABLE notes_fts;
    CREATE VIRTUAL TABLE notes_fts USING fts5(text, ents, place, tokenize='unicode61');
    CREATE TRIGGER notes_ai AFTER INSERT ON notes BEGIN
        INSERT INTO notes_fts(rowid, text, ents, place) VALUES (new.id, new.text,
            (SELECT group_concat(value, ' ') FROM json_tree(new.entities) WHERE type NOT IN ('object','array')),
            ifnull(new.map_name, '') || ' ' || ifnull(new.zone_name, '') || ' ' || ifnull(new.area_name, ''));
    END;
    CREATE TRIGGER notes_ad AFTER DELETE ON notes BEGIN
        DELETE FROM notes_fts WHERE rowid = old.id;
    END;
    CREATE TRIGGER notes_au AFTER UPDATE OF text, entities, map_name, zone_name, area_name ON notes BEGIN
        DELETE FROM notes_fts WHERE rowid = old.id;
        INSERT INTO notes_fts(rowid, text, ents, place) VALUES (new.id, new.text,
            (SELECT group_concat(value, ' ') FROM json_tree(new.entities) WHERE type NOT IN ('object','array')),
            ifnull(new.map_name, '') || ' ' || ifnull(new.zone_name, '') || ' ' || ifnull(new.area_name, ''));
    END;
    INSERT INTO notes_fts(rowid, text, ents, place) SELECT id, text,
        (SELECT group_concat(value, ' ') FROM json_tree(notes.entities) WHERE type NOT IN ('object','array')),
        ifnull(map_name, '') || ' ' || ifnull(zone_name, '') || ' ' || ifnull(area_name, '') FROM notes;
    """,
]

# --- secrets ------------------------------------------------------------------
_SECRET_RES = [
    (re.compile(r"(?i)(authorization)\s*[:=].*$"), r"\1: [REDACTED]"),
    (re.compile(r"(?i)\b(bearer)\s+\S+"), r"\1 [REDACTED]"),
    (re.compile(r"(?i)\b(password|passwd|pass|pwd|secret|token|api[_-]?key|x-api-key|key)\b(\s*[=:]\s*|\s+)(\"[^\"]*\"|'[^']*'|\S+)"),
     r"\1=[REDACTED]"),
    (re.compile(r"\bsk-[A-Za-z0-9_\-]{8,}"), "[REDACTED]"),
]


def redact(text):
    for rx, rep in _SECRET_RES:
        text = rx.sub(rep, text)
    return text


# --- time ---------------------------------------------------------------------
def parse_ts(value):
    """ISO string or datetime -> aware UTC datetime."""
    if isinstance(value, datetime):
        dt = value
    else:
        s = str(value).strip().replace("Z", "+00:00").replace("_", " ")
        dt = datetime.fromisoformat(s)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def fmt_ts(dt):
    """Canonical stored form, sorts as text: 2026-12-19T21:14:03.120Z"""
    dt = parse_ts(dt)
    return dt.strftime("%Y-%m-%dT%H:%M:%S.") + "%03dZ" % (dt.microsecond // 1000)


def _now():
    return datetime.now(timezone.utc)


# --- store --------------------------------------------------------------------
class NotesStore:
    def __init__(self, path, readonly=False, timeout=10.0):
        self.path = str(path)
        if readonly:
            if not os.path.exists(self.path):
                raise FileNotFoundError(self.path)
            uri = "file:" + os.path.abspath(self.path).replace("\\", "/") + "?mode=ro"
            self.db = sqlite3.connect(uri, uri=True, timeout=timeout)
        else:
            self.db = sqlite3.connect(self.path, timeout=timeout)
        self.db.row_factory = sqlite3.Row
        self._inserts = 0
        self.db.execute("PRAGMA busy_timeout=%d" % int(timeout * 1000))
        if not readonly:
            self.db.execute("PRAGMA journal_mode=WAL")
            self.db.execute("PRAGMA foreign_keys=ON")
            self._migrate()

    def close(self):
        self.db.close()

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()

    def _migrate(self):
        with self.db:
            self.db.execute("CREATE TABLE IF NOT EXISTS schema_version(version INTEGER NOT NULL)")
            row = self.db.execute("SELECT max(version) FROM schema_version").fetchone()
            current = row[0] or 0
        for version, sql in enumerate(MIGRATIONS, start=1):
            if version <= current:
                continue
            # executescript commits on its own; wrap so a failed migration rolls back.
            self.db.executescript("BEGIN;\n" + sql + "\nINSERT INTO schema_version VALUES (%d);\nCOMMIT;" % version)

    # --- events ---------------------------------------------------------------
    def ingest_event(self, event):
        """Store one spool line. Idempotent on event id. Raises ValueError on a malformed event."""
        try:
            eid = str(event["id"])
            owner = event["owner"]
            guid = int(owner["guid"])
            ts = fmt_ts(event["ts"])
            etype = str(event["type"])
        except (KeyError, TypeError, ValueError) as e:
            raise ValueError("malformed event: %r" % (e,)) from None
        where = event.get("where") or {}
        with self.db:
            cur = self.db.execute(
                "INSERT OR IGNORE INTO events(id, ts, owner_guid, type, %s, data) VALUES (?,?,?,?,%s?)"
                % (", ".join(WHERE_KEYS), "?," * len(WHERE_KEYS)),
                (eid, ts, guid, etype, *[_where_val(where, k) for k in WHERE_KEYS],
                 json.dumps(event.get("data") or {}, ensure_ascii=False)))
            if cur.rowcount:
                self._inserts += 1
                if self._inserts % PRUNE_EVERY == 0:
                    self.prune_events(guid)
            if owner.get("name"):
                self.db.execute("INSERT INTO owners(guid, name) VALUES (?,?)"
                                " ON CONFLICT(guid) DO UPDATE SET name=excluded.name", (guid, owner["name"]))

    def prune_events(self, owner_guid, keep=MAX_EVENTS_PER_OWNER):
        """Drop the owner's oldest events beyond `keep`. Notes keep their frozen fact snapshots."""
        with self.db:
            self.db.execute(
                "DELETE FROM events WHERE id IN (SELECT id FROM events WHERE owner_guid=?"
                " ORDER BY ts DESC, id DESC LIMIT -1 OFFSET ?)", (owner_guid, keep))

    def _event(self, eid):
        return self.db.execute("SELECT * FROM events WHERE id=?", (eid,)).fetchone()

    def context(self, owner_guid, minutes=15, limit=200):
        """Recent events (oldest first) for the AI prompt. The window ends at the owner's newest event,
        so replayed spools work the same as live play."""
        last = self.db.execute("SELECT max(ts) FROM events WHERE owner_guid=?", (owner_guid,)).fetchone()[0]
        if not last:
            return []
        since = fmt_ts(parse_ts(last) - timedelta(minutes=minutes))
        rows = self.db.execute(
            "SELECT * FROM events WHERE owner_guid=? AND ts>=? ORDER BY ts DESC, id DESC LIMIT ?",
            (owner_guid, since, limit)).fetchall()
        return [_event_dict(r) for r in reversed(rows)]

    # --- notes ----------------------------------------------------------------
    def add_note(self, owner_guid, kind, text, *, event_id=None, evidence=(), entities=(), where=None,
                 source="player", about_note_id=None, ts=None, auto_facts=True):
        """Store a note and return its id.

        A guess must name the report it is about (about_note_id). A report automatically gets one
        linked `fact` note with the server evidence around it (see record_facts), unless auto_facts=False.
        """
        if isinstance(owner_guid, bool) or not isinstance(owner_guid, int):
            raise ValueError("owner_guid must be an int")
        if kind not in KINDS:
            raise ValueError("kind must be one of %s" % (KINDS,))
        if source not in SOURCES:
            raise ValueError("source must be one of %s" % (SOURCES,))
        if kind == "fact" and source == "player":
            raise ValueError("a player's words are a report, never a fact")
        if not isinstance(text, str) or not text.strip() or len(text) > MAX_TEXT:
            raise ValueError("text must be a non-empty string of at most %d chars" % MAX_TEXT)
        evidence, entities = list(evidence), list(entities)
        if len(evidence) > MAX_EVIDENCE or not all(isinstance(e, str) for e in evidence):
            raise ValueError("evidence must be at most %d strings (event ids or log refs)" % MAX_EVIDENCE)
        if not all(isinstance(e, dict) for e in entities):
            raise ValueError("entities must be dicts like {\"entry\": 98280, \"name\": \"...\"}")
        if kind == "guess":
            if about_note_id is None:
                raise ValueError("a guess must reference the report it is about (about_note_id)")
            about = self.db.execute("SELECT kind, owner_guid FROM notes WHERE id=?", (about_note_id,)).fetchone()
            if not about or about["kind"] != "report" or about["owner_guid"] != owner_guid:
                raise ValueError("about_note_id must be a report of the same owner")
        ev = self._event(event_id) if event_id else None
        if where is None and ev is not None:
            where = {k: ev[k] for k in WHERE_KEYS}
        if ts is None:
            ts = ev["ts"] if ev is not None else _now()
        if where is None:  # where the owner was at that moment
            last = self.db.execute("SELECT * FROM events WHERE owner_guid=? AND ts<=? ORDER BY ts DESC, id DESC"
                                   " LIMIT 1", (owner_guid, fmt_ts(ts))).fetchone()
            where = {k: last[k] for k in WHERE_KEYS} if last else {}
        with self.db:
            cur = self.db.execute(
                "INSERT INTO notes(ts, owner_guid, kind, text, %s, entities, evidence, source, event_id,"
                " about_note_id) VALUES (?,?,?,?,%s?,?,?,?,?)" % (", ".join(WHERE_KEYS), "?," * len(WHERE_KEYS)),
                (fmt_ts(ts), owner_guid, kind, redact(text), *[_where_val(where, k) for k in WHERE_KEYS],
                 json.dumps(entities, ensure_ascii=False), json.dumps(evidence, ensure_ascii=False),
                 source, event_id, about_note_id))
            note_id = cur.lastrowid
        if kind == "report" and auto_facts:
            self.record_facts(owner_guid, note_id)
        return note_id

    def note(self, owner_guid, note_id):
        row = self.db.execute("SELECT * FROM notes WHERE id=? AND owner_guid=?", (note_id, owner_guid)).fetchone()
        return _note_dict(row) if row else None

    def related(self, owner_guid, note_id):
        rows = self.db.execute("SELECT * FROM notes WHERE about_note_id=? AND owner_guid=? ORDER BY ts, id",
                               (note_id, owner_guid)).fetchall()
        return [_note_dict(r) for r in rows]

    def recent(self, owner_guid=None, days=7, limit=50):
        since = fmt_ts(_now() - timedelta(days=days))
        sql, args = "SELECT * FROM notes WHERE ts>=?", [since]
        if owner_guid is not None:
            sql += " AND owner_guid=?"
            args.append(owner_guid)
        rows = self.db.execute(sql + " ORDER BY ts DESC, id DESC LIMIT ?", (*args, limit)).fetchall()
        return [_note_dict(r) for r in rows]

    def owners(self):
        return {r["guid"]: r["name"] for r in self.db.execute("SELECT guid, name FROM owners")}

    def events(self, ids):
        out = []
        for eid in ids:
            r = self._event(eid) if isinstance(eid, str) else None
            if r is not None:
                out.append(_event_dict(r))
        return out

    # --- search ---------------------------------------------------------------
    def search(self, owner_guid, query, limit=10):
        """Free-text search over the owner's notes. User text is never passed as FTS syntax:
        every word is quoted. Numbers also match entity IDs, the note's map/instance and the
        data of events cited as evidence. Best match first, newest first on ties."""
        limit = max(1, min(int(limit), 100))
        query = str(query or "")
        # "quoted parts" are phrases, the rest single words; only \w tokens ever reach FTS syntax
        phrases = [re.findall(r"\w+", p) for p in re.findall(r'"([^"]*)"', query)]
        words = re.findall(r"\w+", re.sub(r'"[^"]*"', " ", query))
        terms = ['"%s"' % " ".join(p) for p in phrases if p] + ['"%s"' % w for w in words]
        words += [w for p in phrases for w in p]
        if not terms:  # no query: newest notes
            rows = self.db.execute("SELECT * FROM notes WHERE owner_guid=? ORDER BY ts DESC, id DESC LIMIT ?",
                                   (owner_guid, limit)).fetchall()
            return [_note_dict(r) for r in rows]
        numbers = sorted({int(w) for w in words if w.isdigit()})
        match = " OR ".join(terms)  # \w+ tokens contain no quotes, so this is safe
        rows = self.db.execute(
            "SELECT n.*, bm25(notes_fts) AS rank FROM notes_fts JOIN notes n ON n.id = notes_fts.rowid"
            " WHERE notes_fts MATCH ? AND n.owner_guid=? ORDER BY rank, n.ts DESC, n.id DESC LIMIT ?",
            (match, owner_guid, limit)).fetchall()
        hits = {r["id"]: r for r in rows}
        order = list(hits)
        if numbers and len(order) < limit:
            marks = ",".join("?" * len(numbers))
            extra = self.db.execute(
                "SELECT n.* FROM notes n WHERE n.owner_guid=? AND (n.map IN (%s) OR n.instance IN (%s)"
                " OR EXISTS (SELECT 1 FROM json_each(n.evidence) ev JOIN events e ON e.id = ev.value"
                "   JOIN json_tree(e.data) d WHERE e.owner_guid = n.owner_guid AND d.type='integer' AND d.atom IN (%s))"
                ") ORDER BY n.ts DESC, n.id DESC LIMIT ?" % (marks, marks, marks),
                (owner_guid, *numbers, *numbers, *numbers, limit)).fetchall()
            for r in extra:
                if r["id"] not in hits:
                    hits[r["id"]] = r
                    order.append(r["id"])
        return [_note_dict(hits[i]) for i in order[:limit]]

    # --- automatic facts --------------------------------------------------------
    def evidence_for(self, owner_guid, around_ts, minutes=10):
        """Notable events in [around_ts - minutes, around_ts], oldest first, as dicts:
        {"event_id", "ts", "type", "text", "ids"}. Each kill says whether a loot event from that
        creature followed within 60 s ("no loot event within 60 s of kill ...")."""
        end = parse_ts(around_ts)
        rows = self.db.execute(
            "SELECT * FROM events WHERE owner_guid=? AND ts>=? AND ts<=? ORDER BY ts, id",
            (owner_guid, fmt_ts(end - timedelta(minutes=minutes)), fmt_ts(end))).fetchall()
        out = []
        for r in rows:
            d = json.loads(r["data"] or "{}")
            t, ids = r["type"], {}
            if t == "kill":
                ids = {"entry": d.get("entry"), "guid": d.get("guid")}
                loot = self._loot_after(owner_guid, r["ts"], d.get("guid"))
                text = "killed %s (entry %s, guid %s)" % (d.get("name", "?"), d.get("entry"), d.get("guid"))
                if loot:
                    text += "; looted " + ", ".join("%s x%s (item %s)" % (l.get("name", "?"), l.get("count", 1),
                                                                         l.get("item")) for l in loot)
                    ids["items"] = [l.get("item") for l in loot]
                else:
                    text += "; no loot event within %d s of kill" % LOOT_WINDOW_S
            elif t == "loot":
                continue  # reported with its kill
            elif t == "death":
                ids = {"entry": d.get("killer_entry")}
                text = "died (killer %s, entry %s)" % (d.get("killer_name") or "not a creature", d.get("killer_entry"))
            elif t == "map":
                ids = {"map": r["map"], "from_map": d.get("from_map")}
                place = place_name(_where(r))
                text = "entered map %s%s (from map %s), instance %s" % (
                    r["map"], " " + place if place else "", d.get("from_map"), r["instance"])
            elif t == "xp":
                ids = {"entry": d.get("victim_entry")}
                text = "gained %s XP (victim entry %s)" % (d.get("amount"), d.get("victim_entry"))
            elif t == "reputation":
                ids = {"faction": d.get("faction")}
                text = "reputation faction %s: standing %s" % (d.get("faction"), d.get("standing"))
            elif t == "currency":
                ids = {"currency": d.get("currency")}
                text = "currency %s: count %s" % (d.get("currency"), d.get("count"))
            elif t in ("quest_accept", "quest_reward"):
                ids = {"quest": d.get("quest")}
                text = "%s quest %s (%s)" % ("accepted" if t == "quest_accept" else "completed", d.get("quest"),
                                             d.get("title", ""))
            elif t == "spell_fail":
                ids = {"spell": d.get("spell")}
                text = "cast failed: spell %s, result %s" % (d.get("spell"), d.get("result"))
            else:
                continue
            out.append({"event_id": r["id"], "ts": r["ts"], "type": t, "text": text,
                        "ids": {k: v for k, v in ids.items() if v not in (None, "", [])}})
        return out

    def _loot_after(self, owner_guid, kill_ts, creature_guid):
        until = fmt_ts(parse_ts(kill_ts) + timedelta(seconds=LOOT_WINDOW_S))
        rows = self.db.execute(
            "SELECT data FROM events WHERE owner_guid=? AND type='loot' AND ts>=? AND ts<=? ORDER BY ts, id",
            (owner_guid, kill_ts, until)).fetchall()
        loot = [json.loads(r["data"] or "{}") for r in rows]
        if creature_guid:
            loot = [l for l in loot if l.get("source") == creature_guid]
        return loot

    def record_facts(self, owner_guid, report_id, minutes=SNAPSHOT_WINDOW_MIN, max_items=SNAPSHOT_MAX):
        """Freeze the evidence for a report: one `fact` note (source=server, about_note_id=report) with the
        `max_items` most relevant events of the prior `minutes`, as text + entity IDs. It survives event
        pruning. Relevance: shares a word or ID with the report, then kill without loot / death, then newest.
        Returns the fact note id, or None when there is no evidence."""
        rep = self.note(owner_guid, report_id)
        if rep is None:
            return None
        words = {w.lower() for w in re.findall(r"\w+", rep["text"])}

        def score(item):
            mine = {w.lower() for w in re.findall(r"\w+", item["text"])}
            alarming = item["type"] == "death" or "no loot event" in item["text"]
            return (len(words & mine) > 0, alarming, item["ts"])

        items = self.evidence_for(owner_guid, rep["ts"], minutes)
        items = sorted(sorted(items, key=score, reverse=True)[:max_items], key=lambda i: (i["ts"], i["event_id"]))
        if not items:
            return None
        text = "\n".join("%s %s" % (i["ts"], i["text"]) for i in items)
        place = place_name(rep["where"])
        if place:
            text = "Place: %s (map %s, instance %s)\n" % (place, rep["where"].get("map"),
                                                         rep["where"].get("instance")) + text
        entities = [dict(i["ids"], type=i["type"]) for i in items if i["ids"]]
        return self.add_note(owner_guid, "fact", text, evidence=[i["event_id"] for i in items], entities=entities,
                             where=rep["where"], source="server", about_note_id=report_id, ts=rep["ts"])

    # --- logs -----------------------------------------------------------------
    def add_log_source(self, path, utc_offset_minutes=0):
        """Register a worldserver log file. utc_offset_minutes = log clock minus UTC (server local time)."""
        with self.db:
            self.db.execute("INSERT INTO log_sources(path, utc_offset_minutes) VALUES (?,?) ON CONFLICT(path)"
                            " DO UPDATE SET utc_offset_minutes=excluded.utc_offset_minutes",
                            (os.path.abspath(str(path)), int(utc_offset_minutes)))

    def log_sources(self):
        return [(r["path"], r["utc_offset_minutes"]) for r in self.db.execute("SELECT * FROM log_sources")]

    def log_lines(self, owner_guid, since, until, where=None, limit=200, paths=None):
        """Lines from registered log files (or `paths`: [(path, utc_offset_minutes)]) inside [since, until]
        that name the owner's GUID, character name, or where's map/instance. Redacted, capped."""
        since, until = parse_ts(since), parse_ts(until)
        pats = [r"\b%d\b" % int(owner_guid)]  # ponytail: a small GUID can match unrelated numbers
        name = self.owners().get(owner_guid)
        if name:
            pats.append(r"\b%s\b" % re.escape(name))
        where = where or {}
        if where.get("map") is not None:
            pats.append(r"(?i)\bmap(?:\s*id)?\W{0,3}%d\b" % int(where["map"]))
        if where.get("instance") is not None:
            pats.append(r"(?i)\binstance(?:\s*id)?\W{0,3}%d\b" % int(where["instance"]))
        rxs = [re.compile(p) for p in pats]
        out = []
        for path, offset in (paths if paths is not None else self.log_sources()):
            shift = timedelta(minutes=offset)
            for ref, text in _scan_log(path, since + shift, until + shift):
                if any(rx.search(text) for rx in rxs):
                    out.append("%s:%s: %s" % (os.path.basename(path), ref, redact(text)[:500]))
                    if len(out) >= limit:
                        return out
        return out


# --- log scanning -----------------------------------------------------------------
_LOG_TS = re.compile(rb"^(\d{4}-\d{2}-\d{2})[ _](\d{2}:\d{2}:\d{2})")


def _line_ts(raw):
    m = _LOG_TS.match(raw)
    if not m:
        return None
    return datetime.strptime((m.group(1) + b" " + m.group(2)).decode(), "%Y-%m-%d %H:%M:%S").replace(
        tzinfo=timezone.utc)


def _ts_from(f, pos):
    """First timestamp at or after byte pos (skipping the partial line), or None."""
    f.seek(pos)
    if pos:
        f.readline()
    for _ in range(200):
        raw = f.readline()
        if not raw:
            return None
        ts = _line_ts(raw)
        if ts:
            return ts
    return None


def _scan_log(path, since, until):
    """Yield (ref, text) with since <= ts <= until. Bisects by byte offset to skip old data; lines
    without a timestamp belong to the previous one. ref is the line number when read from the start,
    else "@<byte offset>"."""
    try:
        f = open(path, "rb")
    except OSError:
        return
    with f:
        size = os.fstat(f.fileno()).st_size
        lo, hi = 0, size
        while hi - lo > 65536:
            mid = (lo + hi) // 2
            ts = _ts_from(f, mid)
            if ts is not None and ts < since:
                lo = mid
            else:
                hi = mid
        f.seek(lo)
        if lo:
            f.readline()
        lineno, cur = 0, None
        while True:
            pos = f.tell()
            raw = f.readline()
            if not raw:
                break
            lineno += 1
            ts = _line_ts(raw)
            if ts:
                cur = ts
            if cur is None or cur < since:
                continue
            if cur > until:
                break
            yield (str(lineno) if lo == 0 else "@%d" % pos), raw.decode("utf-8", "replace").rstrip("\r\n")


# --- row helpers --------------------------------------------------------------------
def _where_val(where, key):
    v = where.get(key)
    if key.endswith("_name"):
        return str(v)[:200] if v else None  # names may be empty per contract: store NULL
    return v


def place_name(where):
    """Distinct area, zone and map names: 'Black Rook Hold' or 'Dalaran, Broken Isles'."""
    names = []
    for k in ("area_name", "zone_name", "map_name"):
        if where.get(k) and where[k] not in names:
            names.append(where[k])
    return ", ".join(names)


def _where(row):
    return {k: row[k] for k in WHERE_KEYS if row[k] is not None}


def _event_dict(r):
    return {"id": r["id"], "ts": r["ts"], "type": r["type"], "where": _where(r), "data": json.loads(r["data"] or "{}")}


def _note_dict(r):
    return {"id": r["id"], "ts": r["ts"], "owner_guid": r["owner_guid"], "kind": r["kind"], "text": r["text"],
            "where": _where(r), "entities": json.loads(r["entities"]), "evidence": json.loads(r["evidence"]),
            "source": r["source"], "event_id": r["event_id"], "about_note_id": r["about_note_id"]}
