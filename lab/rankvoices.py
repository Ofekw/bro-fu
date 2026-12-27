"""Which match ends with the most different lines by the bros: python lab/rankvoices.py OUT/scout.json [--least=20] [--most=34] [--top=12]

A stretch is the last few rounds of a match up to its winner's line. Player 1 is the only person.
"""
import json
import sys

path = sys.argv[1]
flags = dict((a[2:].split("=") + ["1"])[:2] for a in sys.argv[2:])
LEAST, MOST = float(flags.get("least", 20)), float(flags.get("most", 34))
BRO = ["chosen", "chosen", "brotocol", "brotocol"]
found = []
for run in json.load(open(path, encoding="utf-8")):
    if not run["end"]:
        continue
    events = [e for e in run["events"] if "actor" in e]
    lines, quiet, champion = [], -9, None
    for e in events:
        at = e["frame"] / 60
        if e["kind"] == "ko" and e["actor"] >= 0 and e["actor"] != e["target"]:
            lines.append((at + 0.6, BRO[e["actor"]], "ko", e["actor"]))
            quiet, champion = at + 3.0, e["actor"]
        elif e["kind"] == "disarm" and e["target"] == 0 and at > quiet:
            lines.append((at + 0.5, BRO[0], "robbed", 0))
            quiet = at + 3.0
        elif e["kind"] == "done":
            lines.append((at + 1.84, BRO[champion or 0], "win", champion))
    maps = [m for m in run["maps"] if "length" in m]
    for i in range(len(maps)):
        start, end = maps[i]["go"] - 0.6, run["end"] + 4.6
        if not LEAST <= end - start <= MOST:
            continue
        said = [line for line in lines if start <= line[0] <= end]
        falls = [round(e["frame"] / 60 - start, 1) for e in events if e["kind"] == "bang" and e["value"] and start <= e["frame"] / 60 <= end]
        gaps = [b[0] - a[0] for a, b in zip([(start,)] + said, said)]
        score = 6 * len({line[1:3] for line in said}) + min(len(said), 7) + (6 if falls else 0) + (3 if any(line[3] == 0 and line[2] != "robbed" for line in said) else 0) - max(0, max(gaps, default=20) - 7)
        found.append((score, run["seed"], i, len(maps) - i, end - start, falls, "".join("n" if m["night"] else "d" for m in maps[i:]), said, start))
found.sort(key=lambda row: row[0], reverse=True)
best = {}
for row in found:
    best.setdefault(row[1], row)
for score, seed, first, count, long, falls, sky, said, start in list(best.values())[:int(flags.get("top", 12))]:
    print(f"{score:5.1f}  seed {seed:3d}  nth {first} x{count} {sky:<4} {long:4.1f} s from {start:5.1f}  falls at {falls}  | " + "  ".join(f"{at - start:.1f} P{who + 1} {bro} {about}" for at, bro, about, who in said))
