"""In-memory stand-in for W3's notes.NotesStore. Tests and local runs only; bridge.py imports the
real tools/companion/notes/notes.py whenever it exists."""
import datetime


class NotesStore:
    def __init__(self, path=None, log_files=()):
        self.events, self.notes, self.log_files = {}, [], list(log_files)

    def ingest_event(self, event):
        self.events.setdefault(event["id"], event)

    def add_note(self, owner_guid, kind, text, *, event_id=None, evidence=(), entities=(), where=None,
                 source="player"):
        nid = len(self.notes) + 1
        self.notes.append({"id": nid, "ts": datetime.datetime.now(datetime.timezone.utc).isoformat(),
                           "owner_guid": owner_guid, "kind": kind, "text": text, "event_id": event_id,
                           "evidence": list(evidence), "entities": list(entities), "where": where,
                           "source": source})
        return nid

    def context(self, owner_guid, minutes=15, limit=200):
        return [e for e in self.events.values() if e["owner"]["guid"] == owner_guid][-limit:]

    def search(self, owner_guid, query, limit=10):
        words = query.lower().split()
        hits = [n for n in self.notes if n["owner_guid"] == owner_guid and words
                and all(w in n["text"].lower() for w in words)]
        return hits[::-1][:limit]

    def log_lines(self, owner_guid, since, until, where=None):
        return []
