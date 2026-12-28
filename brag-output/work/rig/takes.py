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


def rides(text, sx, sy, high, **more):
    """A word that goes along with the camera, nearly."""
    return {"text": text, "sx": sx, "sy": sy, "high": high, "z": -3.2, "style": "rock", "enters": "slam", "rides": 0.92, **more}


# --- Staged: everybody does what the tape says, and nothing else happens on the map ------------------------------------------------

BARE = "solo:true,restless:false,tilt:0,perks:0,doors:false,pods:false,lifts:false,glass:false"
FOUR = {**LOOK, "seats": "tape,tape,tape,tape", "rules": BARE, "hide": ["hud", "way"], "lag": 0.1}
# How high up the ledge in the middle of each stage is, all of them with free sky above, and where it begins and ends:
# 108, 122, 133, 142, 166, 168, 194 by day (122, 133 and 194 with a rainbow), 153 and 219 by night.
GROUND = {108: 368, 122: 352, 133: 344, 142: 360, 153: 360, 166: 360, 168: 336, 194: 344, 219: 360}


def on(seed, seat, x, facing, tick=72):
    """Stands somebody on the ledge."""
    return [tick, seat, x, GROUND[seed] - 20, facing]


def parked(*seats):
    """Everybody who isn't in the picture waits far away at the edge of the map, where it doesn't matter what they land on."""
    return [[72, seat, x, 300, 1] for seat, x in zip(seats, (1010, 1090))]


TAKES = {}

# The Chosen Bro in front of the sun. The Major's sword is on its way to him, and goes through him on the first beat. Everything sticks
# there for half a beat, then his upper half goes up, sees his legs, and drops with the band.
CUT, G = f(1), GROUND[108]
TAKES["chosen"] = {
    **FOUR, "seed": 108, "from": 86, "frames": f(3) + TAIL, "pace": [[0, 0.2], [CUT - 1, 0.2], [CUT, 0.12], [f(1.45) - 1, 0.12], [f(1.45), 2.2], [f(1.75), 2.2], [f(1.85), 1.55]], "sync": ["ko", 92, CUT],
    "puts": parked(3, 4) + [on(108, 1, 520, 1), on(108, 2, 612, 1)], "moves": "82:1:B,86:1:",
    "eye": [{"f": 0, "x": 609, "y": G - 39, "zoom": 6.2, "yaw": -8, "pitch": -2, "ease": "out"}, {"f": f(1.45), "x": 610, "y": G - 43, "zoom": 6.6, "yaw": 1, "pitch": 0},
            {"f": f(2.0), "on": "W", "x": 2, "y": 9, "zoom": 6.8, "yaw": 4, "pitch": 0}, {"f": f(2.75), "on": "W", "x": 2, "y": 7, "zoom": 7.6, "yaw": 7, "pitch": 0},
            {"f": f(2.8), "on": "hold", "zoom": 7.6, "yaw": 7, "pitch": 0}, {"f": f(3.4), "on": "hold", "zoom": 7.7, "yaw": 8, "pitch": 0}],
    "words": [behind("THE CHOSEN BRO", 652, 112, 88, (609, G - 41, 6.4), yaw=-3, cut=CUT / FPS, angle=-9, tint=INKS[1])],
    "shake": [[CUT, 16]], "stills": [0, 20, CUT + 4, f(1.5), f(2.4), f(2.8)]}

# The Major in his own card, by night. A sword lands in front of his feet, and it hums. He has a major problem. It blows up, and so does his name.
LANDS, BOOM = f(1.25), f(2.5)
G = GROUND[153]
TAKES["broblem"] = {
    **FOUR, "seed": 153, "rules": BARE.replace("perks:0", "perks:128"), "kits": ",,BLAST,", "prize": 1040, "from": 93, "frames": f(4) + TAIL, "sync": ["boom", 150, BOOM],
    "pace": [[0, 1.0], [LANDS + 1, 1.0], [LANDS + 2, 0.58], [BOOM, 0.58], [BOOM + 1, 1.0]],
    "puts": parked(2, 4) + [on(153, 1, 548, 1), [72, 3, 1050, 300, -1], [110, 3, 870, G - 30, -1]], "moves": "106:3:B,111:3:",
    "eye": [{"f": 0, "x": 566, "y": G - 41, "zoom": 5.4, "yaw": 11, "pitch": 2}, {"f": LANDS, "x": 566, "y": G - 41, "zoom": 5.5, "yaw": 5, "pitch": 0}, {"f": BOOM - 1, "x": 566, "y": G - 38, "zoom": 6.0, "yaw": 1, "pitch": 0, "ease": "snap"},
            {"f": BOOM + 14, "x": 556, "y": G - 54, "zoom": 4.4, "yaw": -1, "pitch": 0}, {"f": f(4) + TAIL, "x": 552, "y": G - 50, "zoom": 4.9, "yaw": -6, "pitch": 0}],
    "words": [behind("MAJOR BROBLEM", 630, 128, 94, (566, G - 41, 5.5), yaw=7, f=0, enters="slam", burst=[BOOM / FPS, 590, G - 5])],
    "shake": [[0, 8], [LANDS, 5], [BOOM, 28]], "stills": [24, LANDS + 6, BOOM - 2, BOOM + 3, BOOM + 12, f(3.6)]}

# One scene and three tricks. He throws it through one of them. Now he stands there with empty hands and the next one is on him, so he
# calls it back, and that one's in the way. And then he throws it at the third, who slashes it back at him.
G = GROUND[166]
AGAIN, BACK = f(6), f(7)
TAKES["recall"] = {
    **FOUR, "seed": 166, "from": 77, "frames": f(10) + TAIL, "hold": True, "sync": ["ko", 105, f(1)],
    "pace": [[0, 1.0], [AGAIN - 1, 1.0], [AGAIN + 1, 0.325], [BACK, 0.325], [BACK + 1, 1.0], [BACK + 3, 2.2], [BACK + 8, 2.2], [BACK + 10, 1.15], [BACK + 18, 1.15], [BACK + 22, 2.0], [BACK + 46, 2.0], [BACK + 50, 1.1]],
    "puts": [[72, 3, 1010, 300, 1], on(166, 2, 490, 1, 74), on(166, 1, 612, 1, 74), [74, 4, 1090, 300, 1], [130, 4, 576, G - 250, -1], [204, 3, 664, G - 160, -1]],
    "moves": "94:2:B,100:2:,177:2:B,215:2:,243:2:B,247:2:,252:3:F,255:3:",
    "eye": [{"f": 0, "x": 560, "y": G - 40, "zoom": 4.6, "yaw": 10, "pitch": 0}, {"f": f(2), "x": 576, "y": G - 42, "zoom": 4.4, "yaw": 2, "pitch": 0}, {"f": f(4), "x": 553, "y": G - 42, "zoom": 5.0, "yaw": -4, "pitch": 0},
            {"f": f(5.2), "x": 572, "y": G - 42, "zoom": 4.5, "yaw": -7, "pitch": 0}, {"f": BACK, "x": 574, "y": G - 42, "zoom": 4.7, "yaw": -2, "pitch": 0}, {"f": f(7.7), "x": 560, "y": G - 86, "zoom": 3.7, "yaw": 2, "pitch": 0},
            {"f": f(8.9), "x": 558, "y": G - 82, "zoom": 3.85, "yaw": 4, "pitch": 0}, {"f": f(10) + TAIL, "x": 566, "y": G - 58, "zoom": 4.6, "yaw": 7, "pitch": 0}],
    "words": [behind("THROW IT.", 640, 116, 116, (570, G - 41, 4.5), f=0, enters="slam", cut=f(1) / FPS, angle=-6, tint=INKS[2], until=f(2.7)),
              behind("CALL IT BACK.", 640, 112, 104, (560, G - 42, 4.8), f=f(2.8), enters="slam", cut=(f(4) - f(2.8)) / FPS, angle=5, tint=INKS[2], until=f(5.1)),
              behind("OR GET IT BACK.", 640, 112, 98, (573, G - 42, 4.6), yaw=-4, f=f(5.1), enters="slam", cut=(BACK - f(5.1)) / FPS, angle=-6, tint=INKS[2])],
    "shake": [[f(1), 10], [f(4), 12], [BACK, 14]], "every": 10, "stills": [f(1) + 3, f(3.5), f(4) + 3, f(6.5), BACK + 4, f(8.5), f(9.5)]}

# Two of them go for the Bro-800. He takes what hangs there, and on the next beat he has a bigger sword. By night, where it shines.
G = GROUND[219]
TAKES["giant"] = {
    **FOUR, "seed": 219, "rules": BARE.replace("perks:0", "perks:4"), "prize": 526, "from": 128, "frames": f(4) + TAIL, "sync": ["ko", 186, f(2)],
    "puts": parked(3) + [on(219, 4, 480, 1), on(219, 1, 644, -1), on(219, 2, 658, -1)], "moves": "150:4:R,158:4:,172:1:L,172:2:L,204:1:,204:2:,180:4:F,184:4:",
    "eye": [{"f": 0, "x": 562, "y": G - 44, "zoom": 4.8, "yaw": 6, "pitch": 2}, {"f": f(2), "x": 562, "y": G - 46, "zoom": 4.7, "yaw": 2, "pitch": 0}, {"f": f(4) + TAIL, "x": 552, "y": G - 46, "zoom": 5.1, "yaw": -4, "pitch": 0}],
    "words": [behind("OR GET A BIGGER ONE.", 640, 108, 78, (562, G - 45, 4.75), yaw=3, f=4, enters="slam", cut=(f(2) - 4) / FPS, angle=-3, tint=INKS[4])],
    "shake": [[f(2), 18]], "stills": [f(0.5), f(1) + 4, f(2) + 1, f(2) + 6, f(3), f(3.8)]}

# Officer Brotocol stands to attention in his card, and somebody comes down on his head. His name can't take that either.
SQUASH = f(2.5)
G = GROUND[122]
TAKES["brotocol"] = {
    **FOUR, "seed": 122, "from": 118, "frames": f(4) + TAIL, "sync": ["ko", 190, SQUASH],
    "puts": parked(1, 2) + [on(122, 3, 566, 1), [72, 4, 1050, 300, 1], [162, 4, 566, G - 246, 1]], "moves": "214:4:R,232:4:",
    "eye": [{"f": 0, "x": 566, "y": G - 41, "zoom": 5.7, "yaw": -12, "pitch": 2}, {"f": SQUASH - 2, "x": 566, "y": G - 41, "zoom": 5.9, "yaw": -4, "pitch": 0}, {"f": SQUASH + 10, "x": 566, "y": G - 38, "zoom": 5.6, "yaw": -2, "pitch": -2},
            {"f": f(4) + TAIL, "x": 568, "y": G - 30, "zoom": 7.0, "yaw": 5, "pitch": -7}],
    "words": [behind("OFFICER BROTOCOL", 640, 128, 84, (566, G - 41, 5.8), yaw=-8, f=0, enters="slam", flat=SQUASH / FPS, tint=INKS[4])],
    "shake": [[0, 8], [SQUASH, 16]], "stills": [24, SQUASH + 1, SQUASH + 8, f(3.4)]}

# Two swords meet, and meet again. Then the canyon falls onto its back. And then the two of them go on as if nothing had happened.
SLAM, TIPS = f(7), 288
G = GROUND[194]
TAKES["fall"] = {
    **FOUR, "seed": 194, "from": 159, "frames": f(12) + TAIL, "turns": [[TIPS - 60, 1, 8]], "sync": ["clash", 188, f(1)], "out_of_it": [[74, 3], [74, 4]],
    "puts": [[72, 3, 1126, 300, 1], [72, 4, 8, 300, 1]] + [on(194, 2, 492, 1), on(194, 1, 652, -1)],
    "moves": "176:2:R,176:1:L,186:2:RF,186:1:LF,188:2:,188:1:,200:2:R,200:1:L,214:2:RF,214:1:LF,216:2:,216:1:,361:2:R,361:1:L,378:2:RF,378:1:LF,380:2:,380:1:,392:2:R,392:1:L,404:2:RF,409:1:,409:2:",
    "pace": [[0, 1.0], [f(4.5), 1.0], [f(4.5) + 1, 0.60], [180, 0.36], [SLAM - 1, 0.36], [SLAM, 1.05]],
    "eye": [{"f": 0, "x": 572, "y": G - 36, "zoom": 3.2, "yaw": -6}, {"f": f(2.2), "x": 572, "y": G - 40, "zoom": 3.5, "yaw": 2}, {"f": f(4.5), "x": 572, "y": G - 30, "zoom": 2.5, "yaw": 0}, {"f": SLAM, "x": 572, "y": G - 14, "zoom": 2.2, "ease": "out"},
            {"f": SLAM + 24, "x": 572, "y": G - 74, "zoom": 2.4}, {"f": f(9), "x": 574, "y": G - 84, "zoom": 3.3}, {"f": f(12) + TAIL, "x": 578, "y": G - 88, "zoom": 4.0}],
    "words": [behind("SOMETIMES", 640, 104, 104, (572, G - 38, 3.2), z=0.8, f=f(2.6), enters="slam", until=f(4.1)), behind("THE CANYON", 640, 104, 104, (572, G - 27, 2.4), z=0.8, f=f(4.1), enters="slam", until=SLAM),
              behind("FALLS OVER.", 640, 126, 104, (572, G - 62, 2.36), z=0.8, f=SLAM, enters="slam", until=f(8.3)), rides("ANYWAY.", 640, 112, 116, z=0.8, f=f(8.3))],
    "shake": [[f(1), 9], [f(2), 9], [SLAM, 26], [f(9), 9], [f(10), 12]], "every": 11, "stills": [f(1) + 2, f(3.5), f(5.5), f(6.4), SLAM + 4, f(8), f(9) + 3]}

# The end. The Bro-800 gets a card as well, but he's the one who throws, and it goes through all three who come for him. Every blow does
# something to his name, too: it loses THE, then a sword knocks the hyphen out of it and the number goes, and then there's the game's.
# At the very end he calls his sword back, and that's what cuts the film itself in two.
HITS = [f(3), f(4), f(5)]
HOME = f(62) - f(49)  # When the sword is back in his hand.
G = GROUND[168]
END = (566, G - 52, 3.8)
# The name as on the title: its letters this high on the screen, and BRO, the gap and FU side by side in the middle of it.
HIGH, GAP, WIDE = 222, 104, (2.5725, 1.5402)
LEFT = 640 - (WIDE[0] * HIGH + GAP + WIDE[1] * HIGH) / 2
EDGE = LEFT + WIDE[0] * HIGH + GAP  # Where the F begins.
NAME = {key: behind("BRO", LEFT + WIDE[0] * HIGH / 2, 146, HIGH, END)[key] for key in ("x", "y", "tall")}
WHOLE = {key: behind("BRO-800", 640, 146, 165, END)[key] for key in ("x", "y", "tall")}
STUCK = behind("F", EDGE, 146, HIGH, END)
TAKES["finale"] = {
    **FOUR, "seed": 168, "from": 64, "frames": f(14), "hold": True, "sync": ["ko", 172, HITS[0]],
    "pace": [[0, 1.0], [HITS[0] - 12, 1.0], [HITS[0] - 4, 0.28], [HITS[2] + 4, 0.28], [HITS[2] + 12, 1.0], [HOME - 21, 1.0], [HOME - 19, 0.6], [HOME + 2, 0.6], [HOME + 4, 1.0]],
    "puts": [on(168, 4, 456, 1, 74), on(168, 3, 578, -1, 74), on(168, 2, 630, -1, 74), on(168, 1, 678, -1, 74)],
    "moves": "134:4:B,174:4:,160:3:L,160:2:L,160:1:L,200:3:,200:2:,200:1:,384:4:B,430:4:", "aim": "134:4:1:0.3",
    "eye": [{"f": 0, "x": 496, "y": G - 42, "zoom": 5.6, "yaw": 12, "pitch": 2}, {"f": f(1.9), "x": 500, "y": G - 42, "zoom": 5.8, "yaw": 4, "pitch": 0, "ease": "io"}, {"f": HITS[0] - 3, "x": 564, "y": G - 60, "zoom": 4.0, "yaw": -3, "pitch": 0},
            {"f": HITS[2] + 6, "x": 566, "y": G - 60, "zoom": 3.95, "yaw": 0, "pitch": 0, "ease": "snap"}, {"f": HITS[2] + 40, "x": END[0], "y": END[1] - 8, "zoom": 3.5, "yaw": 1, "pitch": 0}, {"f": f(14), "x": END[0] - 2, "y": END[1] - 5, "zoom": 3.75, "yaw": 3, "pitch": 0}],
    "words": [behind("THE BRO-800", 640, 124, 108, (499, G - 42, 5.7), yaw=7, f=6, enters="slam",
                     goes=[{"at": (HITS[0] - 6) / FPS, "letters": [4, 10], **WHOLE}, {"at": (HITS[1] - 6) / FPS, "letters": [4, 6], **NAME}],
                     loses=[[(HITS[0] - 6) / FPS, [0, 1, 2]], [(HITS[1] - 6) / FPS, [7, 8, 9, 10]]]),
              behind("FU", EDGE + WIDE[1] * HIGH / 2, 146, HIGH, END, f=HITS[2], enters="slam")],
    "swords": [{"f": HITS[1] - 8, "takes": 8 / 60, "ink": "38e8ff", "rim": 0.06, "halo": 0.12, "hilt": 2, "x": STUCK["x"], "y": STUCK["y"], "z": -3.6, "size": STUCK["tall"] * 0.6, "dx": -260, "dy": -20, "dz": 8}],
    "shake": [[6, 8]] + [[hit, 12] for hit in HITS], "every": 13, "stills": [f(1), HITS[0] + 8, HITS[1] + 8, HITS[2] + 8, f(6.5), f(8), f(10), f(13)]}

# --- Real matches between four of the game's own pilots -----------------------------------------------------------------------------


def wild(seed, tick, picture, frames, speed=1.0, **more):
    """A moment of a match that nobody has touched: what happens on that tick is on that picture of the shot. It has to be played tick by
    tick, or it would go another way, so any change of speed is made later, by leaving pictures out. So everything is moved here to
    where it has to be for that."""
    def there(at):
        return round(at * speed)
    eye = [{**key, "f": there(key["f"])} for key in more.pop("eye")]
    words = [{**word, **{key: there(word[key]) for key in ("f", "until") if key in word}, **{key: word[key] * speed for key in ("cut", "flat", "drops") if key in word}} for word in more.pop("words", [])]
    stills = [there(at) for at in more.pop("stills", [])]
    return {**LOOK, "seed": seed, "rules": "solo:true", "hide": ["hud", "way"], "from": tick - 1 - there(picture), "frames": math.ceil(frames * speed) + TAIL, "speed": speed, "lag": 0.12,
            "eye": eye, "words": words, "stills": stills, **more}


# Everybody in one picture. Then the camera stays with the Major, who gets one after the other, and shows us what he's made of.
TAKES["chain"] = {**wild(1516, 133, f(3), f(8), speed=0.94,
    eye=[{"f": 0, "x": 588, "y": 300, "zoom": 1.5, "yaw": -8}, {"f": f(2.2), "x": 604, "y": 284, "zoom": 1.62, "yaw": -4}, {"f": f(3), "on": "P1", "x": 6, "y": 4, "zoom": 2.9, "yaw": -2}, {"f": f(5.8), "on": "P1", "x": 4, "y": 4, "zoom": 3.1, "yaw": 2},
         {"f": f(6.9), "on": "P1", "x": 4, "y": -14, "zoom": 4.4, "yaw": 5}, {"f": f(8) + TAIL, "on": "P1", "x": 4, "y": -20, "zoom": 5.2, "yaw": 9}],
    words=[rides("4 PLAYERS", 300, 92, 84, f=2, until=f(2.9)), rides("1 SCREEN", 985, 92, 84, f=f(0.7), until=f(2.9)), rides("1 BRO LEFT.", 640, 140, 104, f=f(6.2))],
    stills=[f(0.8), f(2), f(3.3), f(4.3), f(6), f(7.6)]), "hold": True, "lag": 0.16}

# The canyon can do more than fall over: it rolls onto its side, and it swings round like a door. Nobody lets that stop them.
TAKES["roll"] = wild(1156, 8646, f(0.5), f(4), speed=1.05, lanes=False, stills=[f(1), f(1.9), f(3.2)],
    eye=[{"f": 0, "x": 640, "y": 480, "zoom": 2.6}, {"f": f(1.4), "x": 602, "y": 446, "zoom": 1.8}, {"f": f(3), "x": 605, "y": 478, "zoom": 2.9}, {"f": f(4.4), "x": 605, "y": 462, "zoom": 3.4}])
TAKES["swing"] = wild(1142, 5640, f(2), f(3), speed=1.0, lanes=False, stills=[f(0.9), f(2.1), f(2.6)],
    eye=[{"f": 0, "x": 560, "y": 344, "zoom": 2.0}, {"f": f(1.2), "x": 560, "y": 342, "zoom": 1.8}, {"f": f(2), "x": 566, "y": 342, "zoom": 2.9}, {"f": f(3.2), "x": 552, "y": 326, "zoom": 3.4}])
# Toys, all from real matches: a sword that bounces and gets two, a hook that flies whoever holds it right through people, and one that blows up.
for name, seed, tick, x, y in [("bounce1", 1267, 4391, 590, 267), ("bounce2", 1205, 9505, 517, 392), ("hook1", 1311, 7469, 580, 565), ("hook2", 1374, 5457, 724, 352), ("blast1", 1209, 9601, 576, 251), ("blast2", 1148, 11508, 500, 304)]:
    TAKES[name] = wild(seed, tick, f(1), f(1.75), eye=[{"f": 0, "x": x, "y": y, "zoom": 2.6, "yaw": -5}, {"f": f(2), "x": x, "y": y, "zoom": 3.2, "yaw": 3}], stills=[f(1)])
FAST = [(0, "roll")]

# Two hyphens to compare, both with the dark line that the letters have: the title's cyan, and red.
for name, more in {"hyphen-a": {"rim": 0.06, "halo": 0.12}, "hyphen-b": {"rim": 0.06, "halo": 0.12, "ink": "ff2f58"}}.items():
    TAKES[name] = {**TAKES["finale"], "swords": [{**TAKES["finale"]["swords"][0], **more}], "every": 57, "columns": 4, "rows": 2, "cell": 640}

if __name__ == "__main__":
    json.dump([{**TAKES[name], "name": name} for name in sys.argv[1:]], sys.stdout, indent=1)
