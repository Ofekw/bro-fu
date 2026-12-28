"""Writes down the takes of the film: python takes.py NAME ... > FILE.json. Everything is timed in beats of the song."""
import json
import math
import sys

FPS, TEMPO = 60, 126
INKS = {1: "4dfa9c", 2: "ff2c62", 3: "2fa2ff", 4: "ffcc18"}


def f(beat):
    """The picture that a beat falls on."""
    return round(beat * 60 / TEMPO * FPS)


TAIL = 14  # How many pictures every take goes on for, so that the next one can cut it in two.
LOOK = {"every": 8, "columns": 5, "rows": 6, "cell": 384, "lead": 40}


# --- Words ------------------------------------------------------------------------------------------------------------------------------


def rock(text, x, y, tall, **more):
    """A word that stands in the canyon: its middle and how tall it is, in pixels of the map."""
    return {"f": 0, "text": text, "x": x, "y": y, "tall": tall, "z": -3.2, "style": "rock", "enters": "none", **more}


def behind(text, sx, sy, high, cam, z=-3.2, yaw=0.0, **more):
    """The same, but said by where it shows on a screen of 1280 x 720 when the camera is at (x, y, zoom), turned by "yaw": its middle and
    how high it is."""
    x, y, zoom = cam
    x -= 32 * z * math.tan(math.radians(yaw))
    reach = 720 / (64 * zoom * math.tan(math.radians(20)))
    scale = zoom * reach / (reach - z)
    return rock(text, x + (sx - 640) / scale, y + (sy - 360) / scale, high / scale, z=z, **more)


# --- Staged: everybody does what the tape says, and nothing else happens on the map ------------------------------------------------

BARE = "solo:true,restless:false,tilt:0,perks:0,doors:false,pods:false,lifts:false,glass:false"
FOUR = {**LOOK, "seats": "tape,tape,tape,tape", "rules": BARE, "hide": ["hud", "way"], "lag": 0.1}
# Ledges far away from the one we film, where whoever isn't in the picture waits: two spots for each stage.
AWAY = {112: [(940, 192), (990, 192)], 114: [(1060, 288), (1110, 288)], 116: [(860, 208), (930, 208)], 119: [(980, 304), (1070, 304)], 120: [(1050, 272), (1110, 272)], 128: [(870, 280), (960, 280)]}


def parked(seed, *seats):
    """Everybody who isn't in the picture stands far away."""
    return [[72, seat, x, y, 1] for seat, (x, y) in zip(seats, AWAY[seed])]


TAKES = {}

# The Chosen Bro in front of the sun. The Major's sword is on its way to him, and goes through him on the first beat. Everything sticks
# there for half a beat, then his upper half goes up, sees his legs, and drops with the band.
CUT = f(1)
TAKES["chosen"] = {
    **FOUR, "seed": 120, "from": 86, "frames": f(3) + TAIL, "pace": [[0, 0.2], [CUT - 1, 0.2], [CUT, 0.12], [f(1.45) - 1, 0.12], [f(1.45), 2.2], [f(1.75), 2.2], [f(1.85), 1.55]], "sync": ["ko", 92, CUT],
    "puts": parked(120, 3, 4) + [[72, 1, 520, 340, 1], [72, 2, 612, 340, 1]], "moves": "82:1:B,86:1:",
    "eye": [{"f": 0, "x": 609, "y": 321, "zoom": 6.2, "yaw": -8, "pitch": -2, "ease": "out"}, {"f": f(1.45), "x": 610, "y": 317, "zoom": 6.6, "yaw": 1, "pitch": 0},
            {"f": f(2.0), "on": "W", "x": 2, "y": 9, "zoom": 6.8, "yaw": 4, "pitch": 0}, {"f": f(2.75), "on": "W", "x": 2, "y": 7, "zoom": 7.6, "yaw": 7, "pitch": 0},
            {"f": f(2.8), "on": "hold", "zoom": 7.6, "yaw": 7, "pitch": 0}, {"f": f(3.4), "on": "hold", "zoom": 7.7, "yaw": 8, "pitch": 0}],
    "words": [behind("THE CHOSEN BRO", 652, 112, 88, (609, 319, 6.4), yaw=-3, cut=CUT / FPS, angle=-9, tint=INKS[1])],
    "shake": [[CUT, 16]], "stills": [0, 20, CUT + 4, f(1.5), f(2.4), f(2.8)]}

# Three more of them, each in his own card. They all charge, and each is cut by the hero of the next one. His upper half flies a little
# faster than it would, to have more time for what it does once it has landed.
KILL = f(1.5)
FLIES = [[0, 1.0], [KILL + 8, 1.0], [KILL + 12, 1.5], [KILL + 36, 1.5], [KILL + 42, 1.0]]


def card(who, seed, text, high, angle, by, yaw, sign, **more):
    """His name, his pose, his charge, his end, and what he does about it. "sign" is which way he charges."""
    ground = {112: 368, 114: 376, 128: 392}[seed]
    start, end = more.pop("runs")
    middle = (start + end) / 2
    return {
        **FOUR, "seed": seed, "frames": f(4) + TAIL, "pace": FLIES,
        "eye": [{"f": 0, "x": middle, "y": ground - 41, "zoom": 5.5, "yaw": yaw, "pitch": 2}, {"f": KILL - 8, "x": middle + 2 * sign, "y": ground - 40, "zoom": 5.6, "yaw": yaw * 0.4, "pitch": 0},
                {"f": KILL + 4, "x": middle + 12 * sign, "y": ground - 42, "zoom": 5.4, "yaw": yaw * 0.2, "pitch": 0}, {"f": KILL + 22, "on": "W", "x": 12 * sign, "y": 34, "zoom": 4.4, "yaw": -yaw * 0.1, "pitch": 0},
                {"f": KILL + 44, "on": "W", "x": 8 * sign, "y": -13, "zoom": 6.4, "yaw": -yaw * 0.3, "pitch": 0}, {"f": f(4) + TAIL, "on": "W", "x": 5 * sign, "y": -10, "zoom": 8.2, "yaw": -yaw * 0.6, "pitch": 0}],
        "words": [behind(text, 640, 128, high, (middle, ground - 40, 5.55), yaw=yaw * 0.65, f=6, enters="slam", cut=(KILL - 6) / FPS, angle=angle, tint=INKS[by])],
        "shake": [[6, 8], [KILL, 12]], "stills": [24, KILL + 3, f(2.3), f(3.6)], **more}


TAKES["broblem"] = card("P1", 112, "MAJOR BROBLEM", 100, 9, 3, 12, 1, runs=(520, 590), **{"from": 148}, sync=["ko", 192, KILL],
    puts=parked(112, 2, 4) + [[72, 1, 520, 348, 1], [72, 3, 682, 348, -1]], moves="176:1:R,192:1:,179:3:L,187:3:LF,190:3:L,195:3:")
TAKES["brotocol"] = card("P3", 114, "OFFICER BROTOCOL", 84, 7, 4, -12, 1, runs=(552, 622), **{"from": 148}, sync=["ko", 192, KILL],
    puts=parked(114, 1, 2) + [[72, 3, 552, 356, 1], [72, 4, 684, 356, -1]], moves="176:3:R,192:3:,178:4:L,187:4:LF,190:4:")
TAKES["bro800"] = card("P4", 128, "THE BRO-800", 112, -9, 2, 12, -1, runs=(640, 575), **{"from": 144}, sync=["ko", 188, KILL],
    puts=parked(128, 1, 3) + [[72, 4, 640, 372, -1], [72, 2, 472, 372, 1]], moves="176:4:L,192:4:,180:2:B,184:2:")

# Thrown through one of them. Now he stands there with empty hands and the next one is on him, so he calls it back, and that one's in the way.
TAKES["recall"] = {
    **FOUR, "seed": 116, "from": 77, "frames": f(6) + TAIL, "sync": ["ko", 105, f(1)],
    "puts": parked(116, 3) + [[74, 2, 482, 372, 1], [74, 1, 604, 372, 1], [74, 4, 930, 208, 1], [130, 4, 568, 140, -1]],
    "moves": "94:2:B,100:2:,177:2:B,215:2:",
    "eye": [{"f": 0, "x": 552, "y": 352, "zoom": 4.6, "yaw": 10, "pitch": 0}, {"f": f(2), "x": 568, "y": 350, "zoom": 4.4, "yaw": 2, "pitch": 0}, {"f": f(4), "x": 545, "y": 350, "zoom": 5.0, "yaw": -4, "pitch": 0},
            {"f": f(6) + TAIL, "x": 526, "y": 352, "zoom": 5.8, "yaw": -10, "pitch": 0}],
    "words": [behind("THROW IT.", 640, 116, 116, (562, 351, 4.5), f=4, enters="slam", cut=(f(1) - 4) / FPS, angle=-6, tint=INKS[2], until=f(2.7)),
              behind("CALL IT BACK.", 640, 112, 104, (552, 350, 4.8), f=f(2.8), enters="slam", cut=(f(4) - f(2.8)) / FPS, angle=5, tint=INKS[2])],
    "shake": [[f(1), 10], [f(4), 12]], "stills": [f(1) + 3, f(2.5), f(3.5), f(4) + 3, f(5)]}

# The end: three of them go for the last one. One throw goes through all three, and each of them brings a piece of the name.
HITS = [f(2), f(3), f(4)]
END = (566, 420, 3.8)
TAKES["finale"] = {
    **FOUR, "seed": 119, "from": 92, "frames": f(13), "hold": True, "without": [[696, 304]], "sync": ["ko", 142, HITS[0]],
    "pace": [[0, 1.0], [HITS[0] - 12, 1.0], [HITS[0] - 4, 0.28], [HITS[2] + 4, 0.28], [HITS[2] + 12, 1.0]],
    "puts": [[74, 4, 450, 452, 1], [74, 3, 560, 452, -1], [74, 2, 608, 452, -1], [74, 1, 654, 452, -1]],
    "moves": "104:4:B,144:4:,136:3:L,136:2:L,136:1:L,170:3:,170:2:,170:1:", "aim": "104:4:1:0.3",
    "eye": [{"f": 0, "x": 556, "y": 430, "zoom": 4.9, "yaw": -9, "pitch": 2}, {"f": HITS[0] - 4, "x": 562, "y": 412, "zoom": 4.0, "yaw": -4, "pitch": 0}, {"f": HITS[2] + 6, "x": 566, "y": 412, "zoom": 3.95, "yaw": 0, "pitch": 0, "ease": "snap"},
            {"f": HITS[2] + 40, "x": END[0], "y": END[1] - 8, "zoom": 3.5, "yaw": 1, "pitch": 0}, {"f": f(13), "x": END[0] - 2, "y": END[1] - 5, "zoom": 3.75, "yaw": 3, "pitch": 0}],
    "words": [behind("BRO", 408, 140, 196, END, f=HITS[0], enters="slam"), behind("FU", 972, 140, 196, END, f=HITS[2], enters="slam")],
    "swords": [{"f": HITS[1] - 8, "ink": "ff2f58", "hilt": 0, "dx": -330, "dy": -60, "takes": 8 / 60, "turns": 0}],
    "shake": [[hit, 12] for hit in HITS], "every": 13, "stills": [f(1), HITS[0] + 6, HITS[1] + 6, HITS[2] + 6, f(5.5), f(7), f(9), f(12)]}
# The sword between them hangs a little nearer than the letters, and reaches a little into both.
hyphen = behind("-", 738, 150, 260, END, z=-2.6)
TAKES["finale"]["swords"][0] |= {"x": hyphen["x"], "y": hyphen["y"], "z": -2.6, "long": hyphen["tall"]}


# --- Real matches between four of the game's own pilots -----------------------------------------------------------------------------


def wild(seed, tick, picture, frames, speed=1.0, **more):
    """A moment of a match that nobody has touched: what happens on that tick is on that picture of the shot. It has to be played tick by
    tick, or it would go another way, so any change of speed is made later, by leaving pictures out."""
    return {**LOOK, "seed": seed, "rules": "solo:true", "hide": ["hud", "way"], "from": tick - 1 - round(picture * speed), "frames": math.ceil(frames * speed) + TAIL, "speed": speed, "lag": 0.12, **more}


# Everybody in one picture. Three die one after the other, and all of it is on the beat by itself.
ONE, TWO = (497, 316, 2.1), (499, 300, 2.25)
TAKES["chain"] = wild(1190, 174, f(2), f(6),
    eye=[{"f": 0, "x": 505, "y": 345, "zoom": 1.55, "yaw": -8}, {"f": f(1.8), "x": 495, "y": 312, "zoom": 2.2, "yaw": -3}, {"f": f(3.6), "x": 500, "y": 290, "zoom": 2.35, "yaw": 1}, {"f": f(4.7), "x": 548, "y": 226, "zoom": 2.7, "yaw": 3},
         {"f": f(6), "x": 556, "y": 226, "zoom": 3.0, "yaw": 5}],
    words=[behind("4 PLAYERS", 350, 92, 84, ONE, f=2, enters="slam", until=f(2)), behind("1 SCREEN", 948, 92, 84, ONE, f=f(0.5), enters="slam", until=f(2)),
           behind("1 CUT", 330, 92, 96, TWO, f=f(2), enters="slam", until=f(4.5)), behind("2 HALVES", 850, 92, 96, TWO, f=f(3), enters="slam", cut=0.2, angle=-8, tint=INKS[1])],
    stills=[f(0.8), f(1.8), f(2.5), f(3.5), f(5.3)])
# The last of them, from close by: flat, and still flexing.
TAKES["flat"] = {**wild(1190, 289, 0, f(2)), "hold": True,
    "eye": [{"f": 0, "x": 556, "y": 424, "zoom": 4.6, "yaw": -8, "pitch": -4}, {"f": f(2) + TAIL, "x": 556, "y": 430, "zoom": 5.6, "yaw": 4, "pitch": -7}], "stills": [f(1), f(1.8)]}
# Boots on a head, and more boots on the head of whoever that was.
TAKES["stomps"] = wild(1024, 188, f(1), f(3),
    eye=[{"f": 0, "x": 552, "y": 415, "zoom": 2.7, "yaw": 7}, {"f": f(1), "x": 550, "y": 438, "zoom": 3.5, "yaw": 2}, {"f": f(3), "x": 545, "y": 420, "zoom": 4.0, "yaw": -5}], stills=[f(1) + 6, f(2) + 6])
# The canyon falls onto its back with everybody in it. The game's own camera follows that, only slower. The match stands still for it.
SLAM = f(7)
TAKES["fall"] = {**wild(1013, 169, 0, f(9.5)), "lanes": False,
    "pace": [[0, 1.0], [131, 1.0], [132, 0.61], [180, 0.413], [SLAM - 1, 0.413], [SLAM, 1.0]],
    "eye": [{"f": 0, "x": 478, "y": 300, "zoom": 2.0}, {"f": f(2.5), "x": 545, "y": 320, "zoom": 1.6}, {"f": f(4.5), "x": 540, "y": 370, "zoom": 1.5}, {"f": SLAM, "x": 566, "y": 400, "zoom": 1.22, "ease": "out"},
            {"f": f(9.5) + TAIL, "x": 545, "y": 394, "zoom": 1.36}],
    "words": [behind("SOMETIMES", 780, 108, 104, (510, 310, 1.8), z=0.8, f=f(0.5), enters="slam", until=f(2.7)), rock("THE CANYON", 650, 178, 66, z=0.8, f=f(2.7), enters="slam", until=SLAM + 16),
              rock("FALLS OVER.", 660, 252, 66, z=0.8, f=SLAM, enters="slam")],
    "shake": [[SLAM, 26]], "every": 9, "stills": [f(1.5), f(3.6), f(5.5), f(6.3), SLAM + 4, f(8), f(9.3)]}
# On its back everybody fights on. Three swords, three kills.
TAKES["fallen"] = wild(1013, 473, f(0.5), f(2), speed=1.33, lanes=False,
    eye=[{"f": 0, "x": 520, "y": 95, "zoom": 2.4}, {"f": f(2.7), "x": 530, "y": 85, "zoom": 3.0}], stills=[24, 44, 62])
# The fast part: a kill on every beat, and then on every half.
TAKES["night1"] = wild(1077, 177, f(0.5), f(2), speed=1.155, eye=[{"f": 0, "x": 530, "y": 302, "zoom": 3.4, "yaw": -8}, {"f": f(2.4), "x": 526, "y": 292, "zoom": 4.3, "yaw": 4}], stills=[24, 54])
TAKES["night2"] = wild(1093, 714, f(0.5), f(2), speed=1.12, eye=[{"f": 0, "x": 496, "y": 264, "zoom": 3.4, "yaw": 8}, {"f": f(2.4), "x": 482, "y": 254, "zoom": 4.3, "yaw": -4}], stills=[24, 54])
TAKES["night3"] = {**wild(128, 178, f(0.5), f(0.75), eye=[{"f": 0, "x": 585, "y": 226, "zoom": 3.6, "yaw": -6}, {"f": f(1), "x": 583, "y": 220, "zoom": 4.2, "yaw": 0}], stills=[20]), "rules": ""}
TAKES["night4"] = wild(1138, 183, f(0.25), f(0.5), eye=[{"f": 0, "x": 572, "y": 378, "zoom": 3.7, "yaw": 5}, {"f": f(0.8), "x": 580, "y": 380, "zoom": 4.2, "yaw": 0}], stills=[12])
TAKES["day1"] = wild(1040, 2741, f(0.25), f(0.5), eye=[{"f": 0, "x": 496, "y": 356, "zoom": 3.4, "yaw": -5}, {"f": f(0.8), "x": 506, "y": 354, "zoom": 3.9, "yaw": 0}], stills=[12])
TAKES["day2"] = wild(1238, 3779, f(0.25), f(0.75), eye=[{"f": 0, "x": 90, "y": 236, "zoom": 3.4, "yaw": 5}, {"f": f(1), "x": 96, "y": 232, "zoom": 4.0, "yaw": -2}], stills=[12, 20])

if __name__ == "__main__":
    json.dump([{**TAKES[name], "name": name} for name in sys.argv[1:]], sys.stdout, indent=1)
