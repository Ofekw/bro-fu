"""The same presses at the same wall for all four, whatever version of the game this is run in. After Ground's wall_gym.py.

python lab/cling_gym.py OUT/NAME [--only=arrive,slide] [--who=0,1,2,3] [--window=1920x1080]

Saves one strip for each scene and player.
"""
import json
import pathlib
import sys

GAME = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import quiet  # noqa: E402

# The canyons change from one version to the next, so the gym brings its own wall: a straight one at x 792 with 200 px of air to its
# right and, where a scene wants one, a floor at its foot.
WALL, TOP, FOOT = 792, 288, 696
ROOM = [[WALL - 96, TOP - 32, 312, FOOT + 64 - TOP, 0], [WALL - 96, TOP, 96, FOOT + 32 - TOP, 1]]
FLOOR = [WALL, FOOT, 216, 32, 1]
NO_FLOOR = [WALL, FOOT, 216, 32, 0]
OTHER = [WALL + 96, TOP, 48, FOOT - TOP, 1]
NO_OTHER = [WALL + 96, TOP, 48, FOOT - TOP, 0]
L, R = -1.0, 1.0


def scene(name, at, stick, buttons, ticks, long=0, floor=False, fill=(FLOOR, NO_OTHER), centre=None, size=(124, 132), way=-1, big=1.6):
    return {"name": name, "at": at, "stick": stick, "buttons": buttons, "long": long or ticks[-1] + 1, "every": 1, "ticks": ticks, "floor": floor,
            "fill": ROOM + list(fill), "centre": centre or [0, 0], "follow": centre is None, "size": size,
            "cell": [int(size[0] * big), int(size[1] * big)], "park": [420, 200], "way": way}


SCENES = [
    # He flies at the wall in an arc and gets hold of it, about 11 ticks in.
    scene("arrive", (WALL + 60, 560), [[0, L, 0]], [[1, "J"], [9, ""]], [18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 40, 46], centre=(836, 530), size=(110, 200), big=1.4),
    # Falls past it at full speed and grabs it.
    scene("grab", (WALL + 12, 330), [[25, L, 0]], [], [24, 25, 26, 27, 28, 30, 32, 34, 37, 41, 46, 60], fill=(NO_FLOOR, NO_OTHER)),
    # Holds on for a while.
    scene("slide", (WALL + 8, 470), [[0, L, 0]], [], [8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96], centre=(830, 540), size=(100, 220), big=1.4),
    # Lets go of the stick.
    scene("off", (WALL + 8, 520), [[0, L, 0], [30, 0, 0]], [], [28, 29, 30, 31, 32, 33, 34, 36, 38, 41, 45, 50], centre=(830, 580), size=(110, 200), big=1.4),
    # Jumps off away from it.
    scene("kick", (WALL + 8, 600), [[0, L, 0], [30, R, 0]], [[30, "J"], [44, ""]], [28, 29, 30, 31, 32, 33, 34, 36, 38, 41, 45, 50], centre=(860, 560), size=(160, 190), big=1.2),
    # Slashes and throws from it.
    scene("slash", (WALL + 8, 560), [[0, L, 0]], [[30, "F"], [36, ""]], [28, 29, 30, 31, 32, 33, 35, 37, 39, 42, 46, 52], size=(150, 132), big=1.3),
    scene("throw", (WALL + 8, 560), [[0, L, 0]], [[30, "B"], [44, ""]], [28, 30, 31, 33, 36, 40, 43, 44, 45, 46, 48, 52], size=(190, 132), big=1.1),
    # Arrives at the wall on the right.
    scene("right", (WALL + 40, 560), [[0, R, 0]], [[1, "J"], [9, ""]], [14, 16, 18, 20, 22, 24, 26, 28, 30, 34, 40, 48], fill=(FLOOR, OTHER), centre=(842, 470), size=(110, 200), way=1,
          big=1.4),
    # Up between two walls.
    scene("chimney", (WALL + 20, FOOT - 16), [[0, L, 0], [44, 1, 0], [66, L, 0], [88, 1, 0], [110, L, 0]],
          [[4, "J"], [18, ""], [40, "J"], [54, ""], [62, "J"], [76, ""], [84, "J"], [98, ""], [106, "J"], [120, ""]],
          [21, 28, 35, 38, 40, 42, 46, 52, 58, 62, 64, 68], floor=True, fill=(FLOOR, OTHER), centre=(840, 540), size=(108, 300), big=1.2),
]


def main(out, *flags):
    out = pathlib.Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    scenes, window, who = SCENES, [1920, 1080], [0, 1, 2, 3]
    for flag in flags:
        name, _, value = flag.partition("=")
        if name == "--only":
            scenes = [one for one in scenes if one["name"] in value.split(",")]
        elif name == "--who":
            who = [int(one) for one in value.split(",")]
        elif name == "--window":
            window = [int(side) for side in value.split("x")]
        else:
            sys.exit(f"What's {flag}?")
    plan = {"folder": out.as_posix(), "window": window, "scenes": [{**one, "who": player} for one in scenes for player in who]}
    (out / "scenes.json").write_text(json.dumps(plan, indent=1), encoding="utf-8")
    code, text = quiet.godot(["--audio-driver", "Dummy", "--disable-vsync", "--fixed-fps", "60", "--path", GAME, "--script", GAME / "lab" / "cling_gym.gd", "--", "--seed=84",
                              "--mode=slayer", "--seconds=170", "--set=stage_night:0", f"--gym={(out / 'scenes.json').as_posix()}"], 1500)
    print(text)
    pictures = len(list(out.glob("*.jpg")))
    print(f"{pictures} strips of {len(plan['scenes'])}")
    return code or int(pictures < len(plan["scenes"]))


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
