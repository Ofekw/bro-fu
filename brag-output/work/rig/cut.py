"""The edit: which shot comes when, how one goes over into the next, and what the music does meanwhile. Everything is in beats.

    python cut.py > cut.json

Every cut is on a beat, and so is every blow that matters.
"""
import json
import sys

from takes import BACK, ENDS, FAST, FPS, HITS, SLAM, SQUASH, TAKES, TEMPO, f

BEATS = 63  # Thirty seconds.
OUT = 62  # The film goes the way everybody in it does: a last blade cuts the picture in two, and what's behind it is nothing.
BEAT = 60 / TEMPO


def blade(who, angle, **more):
    """The light of a sword goes through the picture, and its halves slide apart."""
    return {"kind": "blade", "tint": who, "angle": angle, "frames": 12, **more}


def blow(*pictures, zoom=0.05, flash=0.0):
    return [{"f": picture, "zoom": zoom, "flash": flash} for picture in pictures]


def kills(zoom=0.05, flash=0.0):
    """The same for every kill in the shot, whenever that is."""
    return [{"on": "ko", "zoom": zoom, "flash": flash}]


# From which beat, which take, how it comes in, and where the picture jumps. Whoever gets a card cuts his own way in.
EDIT = [
    (0, "chosen", None, blow(f(1), zoom=0.06, flash=0.5)),
    (3, "chain", None, kills(zoom=0.04)),
    (8, "recall", blade("P2", 12), blow(f(1), f(4), BACK, flash=0.25)),
    (18, "giant", blade("P4", -10), blow(f(2), zoom=0.09, flash=0.45)),
    (22, "brotocol", blade("P3", 14), blow(SQUASH, zoom=0.08, flash=0.35)),
    (26, "fall", None, blow(f(1), f(2), f(9), f(10), zoom=0.045, flash=0.2) + blow(SLAM, zoom=0.08, flash=0.4)),
    (37.5, "broblem", blade("P1", -14), blow(ENDS, flash=0.35)),
    *[(42 + beat, take, None, kills(zoom=0.05)) for beat, take in FAST],
    (49, "finale", blade("P4", -12), blow(*HITS, zoom=0.045, flash=0.3)),
]


def shots():
    made = []
    for number, (beat, take, change, hits) in enumerate(EDIT):
        until = EDIT[number + 1][0] if number + 1 < len(EDIT) else BEATS
        shot = {"take": take, "beat": beat, "frames": f(until) - f(beat), "hits": hits}
        if change:
            shot["change"] = change
        if TAKES[take].get("speed", 1.0) != 1.0:
            shot["speed"] = TAKES[take]["speed"]
        if take in ("chosen", "finale"):
            shot["slow"] = 0.5
        if take != "fall":
            shot["mute"] = ["omen"]  # The canyon only turns in the shot that's about it.
        made.append(shot)
    made[-1]["ends"] = {"f": f(OUT) - f(EDIT[-1][0]), "tint": "P2", "angle": -11, "frames": 14, "ease": 1.7}
    return made


# --- The music --------------------------------------------------------------------------------------------------------------------------

FULL = {"band": 0, "tune": 0}
FAST = {"band": 0, "tune": 0, "close": -4}


def song(start, end, first, layers, sticks=(), **more):
    """A stretch of the song from one beat of the film to another. It sticks for half a beat on some of them, the way a kill makes it stick
    in the game, and is where it would have been anyway after that."""
    edges = [start] + [at for stick in sticks for at in (stick, stick + 0.5)] + [end]
    pieces = []
    for number, (a, b) in enumerate(zip(edges, edges[1:])):
        if b - a <= 0:
            continue
        pieces.append({"from": a, "to": b, "song": first + a - start, "layers": {"stutter": 0} if number % 2 else layers, "joins": a > start, "goes": b < end, **more})
    return pieces


MUSIC = [
    {"from": 0, "to": 1, "song": 60, "short": 28, "layers": {"band": 2, "tune": 2}, "filter": [700, 4000]},
    {"from": 1, "to": 1.5, "song": 61, "short": 29, "layers": {"stutter": 0}},
    *song(3, 30.5, 0, FULL, sticks=(6, 9, 12, 15, 20, 24.5, 27)),
    {"from": 30.5, "to": 32.4, "song": 27.5, "layers": FULL, "tape": 0.08, "filter": [9000, 220]},
    # It has landed, and for a moment there's nothing. The band is back when their swords meet again.
    {"from": 34, "to": 35, "song": 43, "layers": {"under": -2}, "filter": [200, 1500]},
    *song(35, 49, 44, FAST, sticks=(36, 39.5)),
    {"from": 49, "to": 52, "song": 57, "short": 25, "layers": {"under": -1}, "filter": [320, 1400]},
    {"from": 52, "to": 56, "song": 60, "short": 28, "layers": FULL},
    {"from": 56, "to": OUT, "song": 4.042, "layers": {"fanfare": [0, -7]}},
]


def at(beat, late=0.0):
    return round(beat * BEAT + late, 4)


# What nobody in a match does: air before the drop, weight under what's heavy, and each of them saying the only word he knows.
EXTRA = [
    {"at": at(1.6), "clip": "riser", "db": -17, "long": 1.4 * BEAT},
    {"at": at(3), "clip": "boom", "db": -20},
    {"at": at(2.12), "clip": "says_chosen_ko_2", "db": -4},
    {"at": at(15.9), "clip": "says_chosen_ko_3", "db": -6},
    {"at": at(22.7), "clip": "says_brotocol_ko_1", "db": -8},
    {"at": at(32.0), "clip": "riser", "db": -19, "long": 1.0 * BEAT, "low": 120, "high": 2500},
    {"at": at(33), "clip": "boom", "db": -14, "long": 2.2},
    {"at": at(38.0), "clip": "says_broblem_ko_2", "db": -8, "long": 0.75, "fade": 0.12},
    {"at": at(49.4), "clip": "says_bro800_ko_1", "db": -8},
    {"at": at(50.2), "clip": "riser", "db": -18, "long": 1.8 * BEAT},
    *[{"at": at(beat), "clip": "boom", "db": -19, "long": 1.1} for beat in (52, 53, 54)],
    {"at": at(56.3), "clip": "says_bro800_win_1", "db": -5},
    {"at": at(OUT, -0.05), "clip": "slash_glass_2", "db": -13},
    {"at": at(OUT), "clip": "cut_5", "db": -8},
    {"at": at(OUT + 0.55), "clip": "plop_2", "db": -13},
]
# A blade that goes through the picture can be heard as well.
SLASHES = {"P1": "slash_deep_1", "P2": "slash_glass_1", "P3": "slash_steel_1", "P4": "slash_hot_1"}
for beat, _, change, _ in EDIT:
    if change:
        EXTRA += [{"at": at(beat, -0.05), "clip": SLASHES[change["tint"]], "db": -14}, {"at": at(beat, -0.02), "clip": "whoosh_1", "db": -15}]


def cut():
    needed = [name for _, name, _, _ in EDIT]
    return {"takes": [{**TAKES[name], "name": name} for name in dict.fromkeys(needed)], "shots": shots(), "poster": 58.5 * BEAT, "every": 10,
            "sound": {"beats": BEATS, "music": MUSIC, "extra": EXTRA, "dips": [], "loud": 3.0, "effects": -1.0, "lufs": -14, "fade": 0.04}}


if __name__ == "__main__":
    made = cut()
    total = sum(shot["frames"] for shot in made["shots"])
    assert total == BEATS / TEMPO * 60 * FPS == 1800, total
    for shot in made["shots"]:
        take = TAKES[shot["take"]]
        needs = shot["frames"] * shot.get("speed", 1.0)
        assert take["frames"] >= needs, (shot["take"], take["frames"], needs)
    json.dump(made, sys.stdout, indent=1)
