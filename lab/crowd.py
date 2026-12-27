"""What the crowded moments of a sword match are made of: python crowd.py FOLDER [FOLDER ...]"""
import json
import sys
from collections import Counter
from pathlib import Path

import numpy as np

import measure as m
from duels import stems_of
from levels import RATE, STEP, fights

every, three, where = 0, 0, Counter()
triples, begins, length = Counter(), Counter(), []
for folder in [p for a in sys.argv[1:] for p in sorted(Path(a).glob("stem-*"))]:
    full, stems, music = stems_of(folder)
    spans = fights(folder, len(full) / RATE)
    loud = {g: m.curve(x, RATE, 0.1, STEP)[1] for g, x in stems.items()}
    song = m.curve(music, RATE, 0.1, STEP)[1]
    pick = np.concatenate([np.arange(int(a * 50), int(b * 50)) for a, b in spans])
    pick = pick[pick < min(len(v) for v in [*loud.values(), song])]
    names = list(loud)
    grid = np.stack([loud[g][pick] for g in names])
    top = np.maximum(grid.max(axis=0), song[pick])
    on = grid > np.maximum(top - 12, -50)
    count = on.sum(axis=0)
    every += len(pick)
    three += int((count >= 3).sum())
    for k in np.nonzero(count >= 3)[0]:
        there = [names[i] for i in np.nonzero(on[:, k])[0]]
        where.update(there)
        triples["+".join(sorted(there, key=lambda g: -grid[names.index(g), k])[:3])] += 1
    events = json.loads((folder / "events.json").read_text())
    frames = [(e["frame"] / 60, e["kind"]) for e in events if e["kind"] not in ("slap",)]
    busy = count >= 3
    starts = np.nonzero(busy & ~np.roll(busy, 1))[0]
    for s in starts:
        t = pick[s] / 50
        begins.update({k for when, k in frames if t - 0.25 <= when <= t + 0.02})
        run = 0
        while s + run < len(busy) and busy[s + run]:
            run += 1
        length.append(run / 50)
print(f"three or more at once: {three / every:.0%} of {every / 50:.0f} s, {len(length)} times, {np.mean(length):.2f} s each")
print("in them: " + ", ".join(f"{g} {n / three:.0%}" for g, n in where.most_common(14)))
print("loudest three: " + ", ".join(f"{t} {n / three:.0%}" for t, n in triples.most_common(14)))
print("just before: " + ", ".join(f"{k} {n / len(length):.0%}" for k, n in begins.most_common(18)))
