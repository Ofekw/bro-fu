"""How much an ear has to follow in recorded sword matches: python bustle.py FOLDER [FOLDER ...]

FOLDER holds stem-*/ recordings. A kind of sound counts as heard while some third octave of it stands 6 dB above everything
else together, which is about when an ear can pick it out. For every folder it prints:
  at once   how many kinds are heard on average, and how much of the time it's two or more, three or more
  long      how many times a minute two or more go on together for over 0.3 s, and three or more for over 0.2 s
  new       how many times a second something starts to stand out
  rest      how much of the time only the music is heard, and how many times a minute that lasts over 0.4 s
  attacks   how many times a second the effects start something new at all, heard or not, by how fast their spectrum grows"""
import sys
from pathlib import Path

import numpy as np

from duels import stems_of
from levels import RATE, STEP, cells, fights

LANES = {
    "kill": ("kill", "chunk", "head"), "meet": ("duel", "blast"), "sword": ("sword", "flight", "fuse"), "silly": ("silly", "fist", "whistle", "arm"),
    "prize": ("prize",), "world": ("world", "round", "hazard"), "steps": ("move", "feet", "rock", "pad", "guard"),
}


def runs(on):
    """Where every stretch of True starts and how long it is, in steps."""
    edge = np.flatnonzero(np.diff(np.concatenate([[0], on.astype(int), [0]])))
    return edge[::2], edge[1::2] - edge[::2]


def tidy(on, gap, least):
    """Closes gaps of up to `gap` steps, then drops what's shorter than `least`."""
    on = on.copy()
    for value, most in ((False, gap), (True, least - 1)):
        for a, n in zip(*runs(on == value)):
            if n <= most and a > 0 and a + n < len(on):
                on[a:a + n] = not value
    return on


def attacks(x):
    """Moments at which the energy of many third octaves grows at once."""
    c = np.maximum(cells(x), -78)
    flux = np.maximum(0, np.diff(c, axis=1, prepend=c[:, :1])).mean(axis=0)
    at = [k for k in range(2, len(flux) - 2) if flux[k] > 3.0 and flux[k] == flux[k - 2:k + 3].max()]
    out = np.zeros(len(flux), bool)
    out[at] = True
    return out


def follow(folder):
    full, stems, music = stems_of(folder)
    on = []
    for groups in LANES.values():
        own = [stems[g] for g in groups if g in stems]
        if not own:
            on.append(None)
            continue
        mine = sum(own)
        ours, rest = cells(mine), cells(full - mine)
        on.append(tidy((ours > np.maximum(np.maximum(rest, ours.max(axis=0) - 40), -76) + 6).any(axis=0), 3, 2))
    size = min(len(v) for v in on if v is not None)
    grid = np.stack([v[:size] if v is not None else np.zeros(size, bool) for v in on])
    hits = attacks(full - music)[:size]
    pick = np.concatenate([np.arange(int(a / STEP), int(b / STEP)) for a, b in fights(folder, len(full) / RATE)])
    pick = pick[pick < size]
    return grid[:, pick], hits[pick]


def report(folder):
    grids, hits = zip(*(follow(p) for p in sorted(Path(folder).glob("stem-*"))))
    grid, hit = np.concatenate(grids, axis=1), np.concatenate(hits)
    seconds, count = grid.shape[1] * STEP, grid.sum(axis=0)
    a_minute = lambda on, least: (runs(on)[1] * STEP > least).sum() / seconds * 60
    print(f"{'/'.join(Path(folder).parts[-3:]):28} at once {count.mean():.2f}, 2+ {np.mean(count >= 2):.0%}, 3+ {np.mean(count >= 3):.1%} | long 2+ {a_minute(count >= 2, 0.3):.0f}, 3+ {a_minute(count >= 3, 0.2):.0f} a minute"
          f" | new {sum(len(runs(tidy(g, 5, 2))[0]) for g in grid) / seconds:.2f}/s | rest {np.mean(count == 0):.0%}, {a_minute(count == 0, 0.4):.0f} a minute | attacks {hit.sum() / seconds:.2f}/s")
    print("   heard: " + ", ".join(f"{name} {np.mean(g):.0%} ({len(runs(tidy(g, 5, 2))[0]) / seconds * 60:.0f})" for name, g in zip(LANES, grid)))


for folder in sys.argv[1:]:
    report(folder)