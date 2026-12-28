"""Finds moments in what scout.gd wrote down that already are on the beat: python onbeat.py FOLDER chain|fast [night|day]

chain   three kills in at most eight beats with everybody close together, for the shot that shows the whole game
fast    two or more kills in one or two beats in one place, for the fast part
Time may run up to a quarter faster or a tenth slower than in the game for that.
"""
import json
import math
import sys
from pathlib import Path

BEAT = 60 * 60 / 126  # Pictures in a beat.


def matches(folder):
    for path in sorted(Path(folder).glob("*.jsonl")):
        match = None
        for line in path.read_text(encoding="utf-8").splitlines():
            try:
                line = json.loads(line)
            except ValueError:
                continue
            if "match" in line:
                if match:
                    yield match
                match = {"seed": line["match"], "flags": " ".join(line["flags"]), "events": []}
            elif match and "e" in line:
                match["events"].append(line)
        if match:
            yield match


def fit(ticks, grid, speeds):
    """The speed at which these ticks are closest to a grid of beats, and by how many pictures they miss it at most."""
    best = (99.0, 1.0, [])
    for speed in speeds:
        beats = [(tick - ticks[0]) / speed / BEAT for tick in ticks]
        on = [round(beat / grid) * grid for beat in beats]
        if len(set(on)) < len(on):
            continue
        miss = max(abs(a - b) * BEAT for a, b in zip(beats, on))
        if miss < best[0] - 0.01:
            best = (miss, speed, on)
    return best


def spread(event, names=None):
    spots = [who[2:4] for who in event["who"] if names is None or who[0] in names]
    return max(x for x, _ in spots) - min(x for x, _ in spots), max(y for _, y in spots) - min(y for _, y in spots)


def rounds(match):
    """The kills of one round after the other, with what the map is like."""
    go, kills, clashes = None, [], []
    for event in match["events"]:
        if event["e"] == "go":
            if go:
                yield go, kills, clashes
            go, kills, clashes = event, [], []
        elif go and event["e"] == "ko" and "a" in event:
            kills.append(event)
        elif go and event["e"] in ("clash", "parry"):
            clashes.append(event)
    if go:
        yield go, kills, clashes


def tell(event):
    how = {"slash": "cuts", "stomp": "stomps", "sword": "throws at"}.get(event["how"], event["how"])
    if event["how"] == "sword" and event.get("called", 999) < 100:
        how = "calls back through"
    return f"P{event['a']} {how} P{event['t']} @{event['f']} {tuple(event['xy'])}"


def main():
    folder, kind = sys.argv[1], sys.argv[2]
    light = sys.argv[3] if len(sys.argv) > 3 else None
    found = []
    for match in matches(folder):
        for go, kills, clashes in rounds(match):
            when = "night" if go["night"] else "day"
            if light and when != light or go["lies"]:
                continue
            if kind == "chain" and len(kills) >= 3:
                three = kills[:3]
                ticks = [kill["f"] for kill in three]
                if ticks[-1] - ticks[0] > 6 * BEAT * 1.15 or any(kill["world"] for kill in three):
                    continue
                miss, speed, on = fit(ticks, 1.0, [0.9 + 0.02 * i for i in range(16)])
                wide, high = spread(three[0])
                xs, ys = [kill["xy"][0] for kill in three], [kill["xy"][1] for kill in three]
                moved = max(max(xs) - min(xs), max(ys) - min(ys))
                if miss <= 2.5 and wide < 420 and high < 330 and moved < 220:
                    ways = len({kill["how"] for kill in three})
                    score = wide + high + 1.2 * moved + 25 * miss + 12 * abs(on[-1] - 4) - 60 * ways + 150 * abs(speed - 1)
                    found.append((score, match["seed"], go["seed"], when, f"map {go['m']}", f"speed {speed:.2f} miss {miss:.1f}", f"beats {on}", f"spread {wide}x{high} moved {moved}", [tell(kill) for kill in three]))
            if kind == "fast":
                for first in range(len(kills)):
                    for count in (2, 3):
                        some = kills[first:first + count]
                        if len(some) < count or some[-1]["f"] - some[0]["f"] > 1.6 * BEAT * 1.25 or any(kill["world"] for kill in some):
                            continue
                        miss, speed, on = fit([kill["f"] for kill in some], 0.5, [0.9 + 0.02 * i for i in range(18)])
                        xs, ys = [kill["xy"][0] for kill in some], [kill["xy"][1] for kill in some]
                        wide = max(max(xs) - min(xs), max(ys) - min(ys))
                        if miss <= 1.8 and wide < 150:
                            ways = len({kill["how"] for kill in some})
                            score = wide + 20 * miss - 70 * count - 40 * ways + 120 * abs(speed - 1)
                            found.append((score, match["seed"], go["seed"], when, f"map {go['m']}", f"speed {speed:.2f} miss {miss:.1f}", f"beats {on}", f"wide {wide}", [tell(kill) for kill in some]))
    found.sort(key=lambda row: row[0])
    print(len(found), "found")
    for row in found[:30]:
        print(f"{row[0]:6.0f}", *row[1:-1], "|", "; ".join(row[-1]))


if __name__ == "__main__":
    main()
