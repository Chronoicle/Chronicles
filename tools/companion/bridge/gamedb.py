"""Read-only game data lookups for the companion (#236).

Uses the `mysql` client over the local socket as MySQL user `companion_ro`, which authenticates by OS user
(auth_socket, no password) and may only SELECT from world.creature_template_wdb. The search text never reaches the
SQL as text: it is sent hex-encoded (UNHEX) so it cannot change the query.
"""
import re
import subprocess

MAX_ROWS = 15
MAX_QUERY = 60
COLUMNS = ("entry", "name", "title", "display_ids")


def _sql(query):
    q = query.strip()[:MAX_QUERY]
    if not q:
        return None
    if q.isdigit():
        n = int(q)
        where = (f"Entry = {n} OR Displayid1 = {n} OR Displayid2 = {n} OR Displayid3 = {n} OR Displayid4 = {n}")
    else:
        q = re.sub(r"[%_\\]", " ", q).strip()  # wildcards and escapes become plain spaces
        if not q:
            return None
        where = f"Name1 LIKE CONCAT('%', CONVERT(UNHEX('{q.encode('utf-8').hex()}') USING utf8mb4), '%')"
    return ("SELECT Entry, Name1, IFNULL(Title, ''), "
            "CONCAT_WS(',', NULLIF(Displayid1, 0), NULLIF(Displayid2, 0), NULLIF(Displayid3, 0), NULLIF(Displayid4, 0)) "
            f"FROM world.creature_template_wdb WHERE {where} ORDER BY Entry DESC LIMIT {MAX_ROWS}")


def lookup_creature(query, run=subprocess.run):
    """Rows {entry, name, title, display_ids} for a creature name (part) or a numeric entry / display id."""
    sql = _sql(query)
    if sql is None:
        return []
    out = run(["mysql", "--user=companion_ro", "--batch", "--skip-column-names", "--default-character-set=utf8mb4",
               "-e", sql], capture_output=True, text=True, timeout=10, check=True).stdout
    return [dict(zip(COLUMNS, line.split("\t"))) for line in out.splitlines() if line.count("\t") == 3]


def format_rows(rows):
    if not rows:
        return "no creature matches"
    return "\n".join(f"entry {r['entry']}: {r['name']}" + (f" <{r['title']}>" if r["title"] else "")
                     + f", display {r['display_ids'] or 'none'}" for r in rows)
