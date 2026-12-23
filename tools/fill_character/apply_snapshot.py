#!/usr/bin/env python3
"""Copy enchants and artifact traits from a character snapshot onto a Chronicles character (#296).

The snapshot is the answer of the in-client console chunk character.lua (GEAR, ARTIFACT and TRAITS sections).
This script reads the target character from the characters database, checks it against the snapshot and writes
two files: fix_<name>.sql and undo_<name>.sql. It applies nothing. Apply the fix with the character OFFLINE:
online data is overwritten when the character saves.

  python apply_snapshot.py <snapshot.txt> <character name> [--out DIR]
  python apply_snapshot.py --selftest

The mysql client is taken from the environment variable CHRONICLES_MYSQL (a shell command that reads SQL on
stdin and prints tab-separated rows without a header), default "mysql -N -B". Only SELECTs are sent.

Written: the permanent enchant of each equipped item whose item id equals the snapshot's item in that slot, and
for the equipped artifact its points spent and the purchased rank of every trait (rank minus bonus ranks from
relics). Not written: gems, relics, Netherlight Crucible.
"""
import argparse, os, re, shlex, subprocess, sys

ENCHANT_TOKENS = 39  # 13 enchantment slots x (id, duration, charges); slot 0 is the permanent enchant
MAINHAND_CLIENT_SLOT = 16


def parse_snapshot(text):
    text = text.replace("\\124", "|")
    gear, traits, artifact, section = {}, [], None, None
    for line in text.split("\n"):
        head = line.split("\t")[0].split(" ")[0]
        if head in ("GEAR", "TALENTS", "PVP", "STATS", "RELICS", "TRAITS", "CHARACTER", "SPEC", "ITEMLEVEL"):
            section = head
            continue
        if head == "ARTIFACT":
            m = re.search(r"itemId (\d+) .*points spent (\d+)", line)
            if m:
                artifact = (int(m.group(1)), int(m.group(2)))
            section = None
            continue
        p = line.split("\t")
        if section == "GEAR" and len(p) >= 7 and p[2].isdigit():
            m = re.search(r"Hitem:(\d+):(\d*):", p[6])
            gear[int(p[1])] = (int(p[2]), int(m.group(2) or 0) if m else 0, p[4])  # client slot -> item, enchant, name
        elif section == "TRAITS" and len(p) >= 6 and p[0].isdigit():
            start = len(p) > 7 and p[7] == "start"
            traits.append((int(p[0]), p[2], int(p[3]), int(p[5]) if p[5].isdigit() else 0, start))  # power, name, rank, bonus, free start trait
    return gear, artifact, traits


def set_enchant(enchantments, enchant):
    tokens = (enchantments.split() + ["0"] * ENCHANT_TOKENS)[:ENCHANT_TOKENS]
    tokens[0:3] = [str(enchant), "0", "0"]
    return " ".join(tokens) + " "


def q(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "''") + "'"


def build(gear, artifact, traits, state, start_power=0):
    """state: guid, online, items {server slot: (item guid, entry, enchantments)}, art (row or None), powers {id: row}.
    Returns (fix lines, undo lines, notes)."""
    fix, undo, notes = [], [], []
    for cslot, (entry, enchant, name) in sorted(gear.items()):
        if not enchant:
            continue
        have = state["items"].get(cslot - 1)
        if not have or have[1] != entry:
            notes.append("slot %d: snapshot has %s (%d), the character has %s: enchant %d skipped"
                         % (cslot, name, entry, have[1] if have else "nothing", enchant))
            continue
        new = set_enchant(have[2], enchant)
        if new.split() == have[2].split():
            notes.append("slot %d: %s already has enchant %d" % (cslot, name, enchant))
            continue
        fix.append("UPDATE item_instance SET enchantments = %s WHERE guid = %d AND enchantments = %s;" % (q(new), have[0], q(have[2])))
        undo.append("UPDATE item_instance SET enchantments = %s WHERE guid = %d;" % (q(have[2]), have[0]))
        notes.append("slot %d: %s gets enchant %d" % (cslot, name, enchant))

    main = state["items"].get(MAINHAND_CLIENT_SLOT - 1)
    if not artifact or not traits:
        notes.append("snapshot has no artifact traits: artifact skipped")
    elif not main or main[1] != artifact[0]:
        notes.append("main hand is %s, the snapshot's artifact is %d: artifact skipped" % (main[1] if main else "empty", artifact[0]))
    else:
        g, entry, guid = main[0], artifact[0], state["guid"]
        art = state["art"]
        # the realm stores the free first trait with purchased rank 0 (it costs no point)
        purchased = {pid: 0 if (start or pid == start_power) else rank - bonus for pid, _, rank, bonus, start in traits}
        if sum(purchased.values()) != artifact[1]:
            raise SystemExit("purchased ranks sum %d but points spent is %d: the snapshot does not mark the free first trait; "
                             "give it with --start-power <powerId>" % (sum(purchased.values()), artifact[1]))
        if art:
            fix.append("UPDATE item_instance_artifact SET tier = 1, totalrank = %d WHERE itemGuid = %d;" % (artifact[1], g))
            undo.append("UPDATE item_instance_artifact SET tier = %s, totalrank = %s WHERE itemGuid = %d;" % (art[4], art[6], g))
        else:
            fix.append("INSERT INTO item_instance_artifact (itemGuid, xp, artifactAppearanceId, itemEntry, tier, char_guid, totalrank) "
                       "VALUES (%d, 0, 0, %d, 1, %d, %d);" % (g, entry, guid, artifact[1]))
            undo.append("DELETE FROM item_instance_artifact WHERE itemGuid = %d;" % g)
        for pid in sorted(purchased):
            old = state["powers"].get(pid)
            fix.append("REPLACE INTO item_instance_artifact_powers (itemGuid, artifactPowerId, purchasedRank, itemEntry, char_guid, totalrank) "
                       "VALUES (%d, %d, %d, %d, %d, %s);" % (g, pid, purchased[pid], entry, guid, old[5] if old else "0"))
            if old:
                undo.append("UPDATE item_instance_artifact_powers SET purchasedRank = %s WHERE itemGuid = %d AND artifactPowerId = %d;" % (old[2], g, pid))
            else:
                undo.append("DELETE FROM item_instance_artifact_powers WHERE itemGuid = %d AND artifactPowerId = %d;" % (g, pid))
        notes.append("artifact %d (item guid %d): %d traits, purchased ranks sum %d, points spent %d"
                     % (entry, g, len(purchased), sum(purchased.values()), artifact[1]))
    return fix, undo, notes


def rows(query):
    cmd = os.environ.get("CHRONICLES_MYSQL", "mysql -N -B")
    p = subprocess.run(cmd if os.name == "nt" else shlex.split(cmd), input=query, capture_output=True, text=True, shell=os.name == "nt")
    if p.returncode:
        raise SystemExit("mysql failed: " + p.stderr.strip()[:300])
    return [l.split("\t") for l in p.stdout.split("\n") if l]


def read_state(name):
    if not re.fullmatch(r"[^\W\d_]{2,12}", name):
        raise SystemExit("not a character name: %r" % name)
    r = rows("SELECT guid, online FROM characters.characters WHERE name = %s;" % q(name))
    if len(r) != 1:
        raise SystemExit("character %s: %d rows" % (name, len(r)))
    guid = int(r[0][0])
    state = {"guid": guid, "online": r[0][1] != "0", "items": {}, "art": None, "powers": {}}
    for slot, g, entry, ench in rows("SELECT ci.slot, ii.guid, ii.itemEntry, ii.enchantments FROM characters.character_inventory ci "
                                     "JOIN characters.item_instance ii ON ii.guid = ci.item WHERE ci.guid = %d AND ci.bag = 0 AND ci.slot < 19;" % guid):
        state["items"][int(slot)] = (int(g), int(entry), ench)
    main = state["items"].get(MAINHAND_CLIENT_SLOT - 1)
    if main:
        a = rows("SELECT itemGuid, xp, artifactAppearanceId, itemEntry, tier, char_guid, totalrank FROM characters.item_instance_artifact WHERE itemGuid = %d;" % main[0])
        state["art"] = a[0] if a else None
        for r in rows("SELECT itemGuid, artifactPowerId, purchasedRank, itemEntry, char_guid, totalrank FROM characters.item_instance_artifact_powers WHERE itemGuid = %d;" % main[0]):
            state["powers"][int(r[1])] = r
    return state


def selftest():
    snap = ("GEAR slot\tslotId\titemId\tilvl\tname\tgems\tlink\n"
            "Back\t15\t152119\t985\tFelreaper Drape\t151584\t\\124cffa335ee\\124Hitem:152119:5312:151584::::::110:577:::4:1527:3563:1808:42:::\\124h[Felreaper Drape]\\124h\\124r\n"
            "Chest\t5\t152118\t985\tFelreaper Vest\t\t\\124cffa335ee\\124Hitem:152118::151584::::::110:577:::1:1527:::\\124h[Felreaper Vest]\\124h\\124r\n"
            "Finger0\t11\t134528\t985\tBand\t\t\\124cffa335ee\\124Hitem:134528:5429:::::::110:577::::::\\124h[Band]\\124h\\124r\n"
            "ARTIFACT itemId 127829 Twinblades of the Deceiver points spent 4 unspent power 5\n"
            "TRAITS powerId\tspellId\tname\trank\tmaxRank\tbonusRanks\ttier\n"
            "1001\t201455\tCritical Chaos\t7\t7\t3\t1\n1010\t201467\tFury of the Illidari\t1\t1\t0\t1\tstart\n")
    gear, artifact, traits = parse_snapshot(snap)
    assert gear[15] == (152119, 5312, "Felreaper Drape") and gear[5][1] == 0 and artifact == (127829, 4), (gear, artifact)
    assert traits == [(1001, "Critical Chaos", 7, 3, False), (1010, "Fury of the Illidari", 1, 0, True)]
    old = "0 0 0 0 0 0 5928 0 0 " + "0 " * 30
    state = {"guid": 12, "online": False,
             "items": {14: (500, 152119, old), 10: (501, 999, old), 15: (502, 127829, old)},
             "art": ["502", "9", "26", "127829", "0", "12", "50"], "powers": {1001: ["502", "1001", "1", "127829", "12", "0"]}}
    fix, undo, notes = build(gear, artifact, traits, state)
    cloak = [l for l in fix if "guid = 500" in l][0]
    assert "'5312 0 0 0 0 0 5928 0 0 " in cloak and cloak.count(" ") > 39, cloak  # gem slot kept, 39 tokens
    assert len(set_enchant(old, 1).split()) == ENCHANT_TOKENS
    assert not any("guid = 501" in l for l in fix) and any("skipped" in n and "134528" in n for n in notes)  # wrong ring: untouched
    assert any("VALUES (502, 1001, 4, 127829, 12, 0)" in l for l in fix) and any("totalrank = 4" in l for l in fix)
    assert any("VALUES (502, 1010, 0, 127829, 12, 0)" in l for l in fix)  # free first trait stored as 0
    assert "SET purchasedRank = 1 WHERE itemGuid = 502 AND artifactPowerId = 1001" in "\n".join(undo)
    assert "DELETE FROM item_instance_artifact_powers WHERE itemGuid = 502 AND artifactPowerId = 1010" in "\n".join(undo)
    try:
        build(gear, (127829, 9), traits, state); raise AssertionError("rank mismatch not refused")
    except SystemExit:
        pass
    print("selftest ok")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("snapshot", nargs="?"); ap.add_argument("name", nargs="?")
    ap.add_argument("--out", default="."); ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--start-power", type=int, default=0, help="power id of the free first trait, for snapshots that do not mark it")
    a = ap.parse_args()
    if a.selftest:
        return selftest()
    if not a.snapshot or not a.name:
        ap.error("snapshot and character name are required")
    gear, artifact, traits = parse_snapshot(open(a.snapshot, encoding="utf-8").read())
    state = read_state(a.name)
    fix, undo, notes = build(gear, artifact, traits, state, a.start_power)
    print("\n".join(notes))
    if not fix:
        return print("nothing to change")
    if state["online"]:
        raise SystemExit("%s is online: nothing written. Log the character out, then run again." % a.name)
    guard = "-- %s (guid %d). Apply only while the character is offline.\nSTART TRANSACTION;\n" % (a.name, state["guid"])
    for kind, lines in (("fix", fix), ("undo", list(reversed(undo)))):
        path = os.path.join(a.out, "%s_snapshot_%s.sql" % (kind, a.name))
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(guard + "\n".join(lines) + "\nCOMMIT;\n")
        print("wrote", path)


if __name__ == "__main__":
    main()
