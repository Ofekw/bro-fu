"""Which stretch of which match shows the most: python lab/rank.py OUT/scout.json [--least=20] [--most=29] [--fall] [--top=12]

A stretch is a few whole rounds in a row. --fall wants one in which the canyon falls over and everybody lands.
"""
import json
import sys
from collections import Counter

path = sys.argv[1]
flags = dict((a[2:].split("=") + ["1"])[:2] for a in sys.argv[2:])
LEAST, MOST = float(flags.get("least", 20)), float(flags.get("most", 29))
WORTH = {"ricochet": (2, 5), "recall": (3, 3), "boom": (4, 3), "clash": (2, 4), "fetch": (1.5, 4), "parry": (3, 2), "boop": (1.5, 2), "perk": (2, 3), "disarm": (2, 4), "windup": (-1.5, 9), "punch": (1, 2)}
found = []
for run in json.load(open(path, encoding="utf-8")):
    maps = [m for m in run["maps"] if "length" in m]
    events = [e for e in run["events"] if "actor" in e]
    for i in range(len(maps)):
        for j in range(i, min(i + 4, len(maps))):
            if any(maps[k + 1]["go"] < maps[k]["go"] for k in range(i, j)):
                continue
            start, end = maps[i]["go"] - 1.3, maps[j]["go"] + maps[j]["length"] + 1.6
            if not LEAST <= end - start <= MOST:
                continue
            seen = [e for e in events if start <= e["frame"] / 60 <= end]
            n = Counter(e["kind"] for e in seen)
            blast = sum(e["kind"] == "ko" and e["how"] == "blast" for e in seen)
            falls = [round(e["frame"] / 60 - start, 1) for e in seen if e["kind"] == "bang" and e["value"]]
            lands = [round(e["frame"] / 60 - start, 1) for e in seen if e["kind"] == "bang" and not e["value"]]
            busy = sum(m["length"] for m in maps[i:j + 1]) / (end - start)
            score = sum(w * min(n[k], most) for k, (w, most) in WORTH.items()) + 6 * min(blast, 2) + 20 * busy + (15 if falls else 0) + (8 if lands else 0)
            if "fall" in flags and not falls:
                continue
            found.append((score, run["seed"], maps[i]["map"], j - i + 1, end - start, busy, falls, lands, "".join("n" if m["night"] else "d" for m in maps[i:j + 1]), dict(n), blast))
found.sort(key=lambda row: row[0], reverse=True)
best = {}
for row in found:
    best.setdefault(row[1], row)
for score, seed, first, count, long, busy, falls, lands, sky, n, blast in list(best.values())[:int(flags.get("top", 12))]:
    kinds = " ".join(f"{k}{n[k]}" for k in ["disarm", "ko", "clash", "parry", "fetch", "throw", "slash", "ricochet", "recall", "boom", "perk", "boop", "knock", "omen", "punch", "windup"] if n.get(k))
    print(f"{score:5.1f}  seed {seed:2d}  round {first} x{count} {sky:<4}  {long:4.1f} s  {busy:.0%}  falls at {falls} up at {lands}  | {kinds} blast{blast}")
