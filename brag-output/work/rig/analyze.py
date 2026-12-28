"""Finds the moments worth filming in what scout.gd wrote down: python analyze.py FOLDER [kind ...]"""
import json
import sys
from pathlib import Path

folder = Path(sys.argv[1])
wanted = set(sys.argv[2:])
matches = []
for path in sorted(folder.glob("*.jsonl")):
    for line in path.read_text().splitlines():
        try:
            line = json.loads(line)
        except ValueError:
            continue
        if "match" in line:
            matches.append({"seed": line["match"], "flags": line["flags"], "events": []})
        elif matches:
            matches[-1]["events"].append(line)
print(len(matches), "matches")


def show(title, rows, key, limit=25):
    print(f"\n== {title}: {len(rows)}")
    for row in sorted(rows, key=key)[:limit]:
        print("  ", row)


def alive(event):
    return sum(who[1] for who in event["who"])


recalls, stomps, sprees, falls, longs, duels, multi = [], [], [], [], [], [], []
for match in matches:
    name = (match["seed"], " ".join(match["flags"]))
    go, kos, clashes, throws = None, [], [], {}
    for event in match["events"]:
        kind = event.get("e")
        if kind == "go":
            go, kos, clashes, throws, hops = event, [], [], {}, []
        if not go:
            continue
        light = ("night" if go["night"] else "day") + (" lies" if go["lies"] else "")
        if kind == "throw":
            throws[event["a"]] = event["f"]
        elif kind == "clash":
            clashes.append(event)
        elif kind == "bang":
            falls.append((name, event["f"], light, "map", event["m"], "in", event["in"], "dead before", len(kos), event.get("d")))
        elif kind == "ko":
            if "a" not in event:
                continue
            by, on = event["a"], event["t"]
            how = event["how"]
            if how == "sword" and event.get("called", 999) < 100:
                again = [ko for ko in kos if ko["a"] == by and ko["how"] == "sword" and event["f"] - ko["f"] < 100]
                recalls.append((name, event["f"], light, f"P{by}>P{on}", "called", event["called"], "more", len(again), "world", event["world"], "speed", event.get("sword", [0, 0])[:2]))
            if how == "sword" and by in throws and event.get("called", 999) >= 100:
                longs.append((name, event["f"], light, f"P{by}>P{on}", "flew", event["f"] - throws[by], "world", event["world"], "speed", event.get("sword", [0, 0])[:2]))
            if how == "stomp":
                chain = [ko for ko in kos if ko["a"] == by and ko["how"] == "stomp" and event["f"] - ko["f"] < 90]
                stomps.append((name, event["f"], light, f"P{by}>P{on}", "chain", len(chain) + 1, "world", event["world"], "lies", event["lies"]))
            near = [clash for clash in clashes if event["f"] - clash["f"] < 100]
            if len(near) >= 2:
                duels.append((name, event["f"], light, f"P{by}>P{on}", how, "clashes", len(near), "first", near[0]["f"], "world", event["world"]))
            kos.append(event)
            same = [ko for ko in kos if ko["a"] == by and event["f"] - ko["f"] <= 60]
            if len(same) >= 2:
                multi.append((name, event["f"], light, f"P{by}", [ko["how"] for ko in same], [ko["f"] for ko in same], "world", event["world"]))
            if len(kos) == 3 and kos[-1]["f"] - kos[0]["f"] <= 200:
                sprees.append((name, kos[0]["f"], kos[-1]["f"] - kos[0]["f"], light, [(f"P{ko['a']}>P{ko['t']}", ko["how"], ko["f"]) for ko in kos], "world", event["world"], "in", kos[0]["in"]))

if not wanted or "recall" in wanted:
    show("called back through somebody", recalls, lambda row: (-row[7], row[5]))
if not wanted or "stomp" in wanted:
    show("boots on heads", stomps, lambda row: -row[5])
if not wanted or "spree" in wanted:
    show("three down in no time", sprees, lambda row: row[2], 40)
if not wanted or "fall" in wanted:
    show("the canyon falls with everybody in it", [row for row in falls if row[8] == 0 and row[9] == 8], lambda row: row[2], 40)
if not wanted or "long" in wanted:
    show("long throws that got somebody", longs, lambda row: -row[5])
if not wanted or "duel" in wanted:
    show("clash, clash, cut", duels, lambda row: (-row[6], row[1] - row[8]))
if not wanted or "multi" in wanted:
    show("two or more at once", multi, lambda row: (-len(row[4]), row[5][-1] - row[5][0]), 40)
