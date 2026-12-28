"""The same presses at the same wall, whatever version of the game this is run in.

python lab/wall_gym.py OUT/NAME [--only=hold,off] [--scenes=FILE.json] [--window=1920x1080] [--tune=SLIDE=110,KICK=340]

Saves pictures of always the same bit of the canyon and prints where player 1 is on every tick. wall_sheets.py makes strips
of them. FILE.json is a list of scenes like the ones below, for somebody who wants to try out other presses. --tune changes
numbers in game/fighter.gd first; KICK is how fast the jump off a wall goes sideways.
"""
import json
import pathlib
import re
import sys

GAME = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import quiet  # noqa: E402

# Seed 84 has a straight wall at x 792 from y 464 down to the bottom edge of the map, with 200 px of air to its right. For the
# gym it gets a floor at its foot and goes on up to y 288, and the island beside it is gone.
WALL, TOP, FOOT = 792, 288, 696
ROOM = [[840, 272, 160, 112, 0], [WALL - 48, TOP, 48, 176, 1]]
FLOOR = [WALL, FOOT, 216, 32, 1]
NO_FLOOR = [WALL, FOOT, 216, 32, 0]
OTHER = [WALL + 96, TOP, 48, FOOT - TOP, 1]
NO_OTHER = [WALL + 96, TOP, 48, FOOT - TOP, 0]
LEFT = -1.0


def scene(name, title, at, stick, buttons, long, every, floor=False, fill=(FLOOR,), centre=(872, 574), size=(232, 308)):
    return {"name": name, "title": title, "at": at, "stick": stick, "buttons": buttons, "long": long, "every": every, "floor": floor,
            "fill": ROOM + list(fill), "centre": centre, "size": size, "cell": [int(size[0] * 1.5), int(size[1] * 1.5)],
            "park": [420, 200], "way": -1}


SCENES = [
    scene("hold", "Jump at the wall and keep pushing the stick towards it. After two seconds, let go of the stick.",
          (WALL + 40, FOOT - 16), [[0, LEFT, 0], [120, 0, 0]], [[5, "J"], [25, ""]], 144, 12, True),
    scene("off", "Hold on, press Jump with the stick still pushed towards the wall, hold on again, and jump away with the stick the other way.",
          (WALL + 40, FOOT - 16), [[0, LEFT, 0], [90, 1, 0]], [[5, "J"], [13, ""], [48, "J"], [66, ""], [90, "J"], [108, ""]], 120, 6, True,
          centre=(880, 484), size=(256, 488)),
    scene("beside", "In the air right beside the wall with the stick at rest: press Jump, and again a moment later.",
          (WALL + 10, 640), [], [[4, "J"], [16, ""], [26, "J"], [36, ""]], 54, 3),
    scene("again", "Hold on, let go of the stick for a moment, push towards the wall again, twice.",
          (WALL + 8, 520), [[0, LEFT, 0], [30, 0, 0], [38, LEFT, 0], [68, 0, 0], [76, LEFT, 0]], [], 108, 9),
    scene("slash", "Hold on and slash with the stick pushed towards the wall. Then jump off, stick still towards the wall, and slash again.",
          (WALL + 8, 560), [[0, LEFT, 0]], [[24, "F"], [30, ""], [66, "J"], [70, "JF"], [76, "J"], [84, ""]], 96, 4),
    scene("dash", "Hold on and dash with the stick pushed towards the wall.",
          (WALL + 8, 560), [[0, LEFT, 0]], [[24, "D"], [30, ""]], 60, 5),
    scene("late", "Hold on, let go of the stick, and press Jump a moment (0.07 s) later.",
          (WALL + 8, 600), [[0, LEFT, 0], [30, 0, 0]], [[34, "J"], [50, ""]], 72, 4),
    scene("early", "Fly towards the wall and press Jump a moment (0.05 s) before touching it.",
          (WALL + 46, 600), [[0, LEFT, 0]], [[6, "J"], [23, ""]], 60, 4),
    scene("chimney", "Up between two walls: hold on, jump off, stick over to the other wall, hold on, and so on.",
          (WALL + 20, FOOT - 16), [[0, LEFT, 0], [44, 1, 0], [66, LEFT, 0], [88, 1, 0], [110, LEFT, 0]],
          [[4, "J"], [18, ""], [40, "J"], [54, ""], [62, "J"], [76, ""], [84, "J"], [98, ""], [106, "J"], [120, ""]], 140, 7, True,
          [FLOOR, OTHER], (840, 484), (208, 488)),
    scene("catch", "Fall past the wall at full speed, then push the stick towards it. A second later, let go.",
          (WALL + 12, 300), [[25, LEFT, 0], [92, 0, 0]], [], 108, 6, False, [NO_FLOOR, NO_OTHER], (866, 484), (232, 440)),
]


def tune(changes):
    file = GAME / "game" / "fighter.gd"
    text = file.read_bytes().decode("utf-8")
    for change in changes.split(","):
        name, value = change.split("=")
        if name == "KICK":
            text, times = re.subn(r"Vector2\(425\.0 \* facing", f"Vector2({float(value)} * facing", text)
        else:
            text, times = re.subn(rf"(?m)^const {name} := [0-9.]+", f"const {name} := {float(value)}", text)
        if times != 1:
            sys.exit(f"{name} is there {times} times")
    file.write_bytes(text.encode("utf-8"))


def main(out, *flags):
    out = pathlib.Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    scenes, window = SCENES, [1920, 1080]
    for flag in flags:
        name, _, value = flag.partition("=")
        if name == "--only":
            scenes = [one for one in scenes if one["name"] in value.split(",")]
        elif name == "--scenes":
            scenes = json.loads(pathlib.Path(value).read_text(encoding="utf-8"))
        elif name == "--tune":
            tune(value)
        elif name == "--window":
            window = [int(side) for side in value.split("x")]
        else:
            sys.exit(f"What's {flag}?")
    plan = {"folder": out.as_posix(), "window": window, "scenes": scenes}
    (out / "scenes.json").write_text(json.dumps(plan, indent=1), encoding="utf-8")
    code, text = quiet.godot(["--audio-driver", "Dummy", "--disable-vsync", "--path", GAME, "--script", GAME / "lab" / "wall_gym.gd", "--", "--seed=84",
                              "--mode=slayer", "--seconds=85", "--set=stage_night:0", f"--gym={(out / 'scenes.json').as_posix()}"], 1500)
    print(text)
    pictures = len(list(out.glob("*.jpg")))
    print(f"{pictures} pictures")
    return code or int(not pictures)


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
