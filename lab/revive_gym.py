"""In teams somebody is cut, and his partner stands on him until he's up again, in a real match in whatever version of the game this is run in.

python lab/revive_gym.py OUT/NAME [--only=1,2] [--window=1920x1080] [--night=1]

Saves one sheet of pictures for each scene: before anybody came, and then at these ticks since his partner got there.
"""
import json
import pathlib
import sys

GAME = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import quiet  # noqa: E402

LEFT, FLOOR = 520, 696
ROOM = [[LEFT, FLOOR - 240, 600, 240, 0], [LEFT, FLOOR, 600, 40, 1]]
SEEN = [1, 5, 10, 16, 22, 28, 34, 40, 46, 52, 57, 59, 61, 64, 68, 74, 82, 92, 104]


def scene(name, kills, falls, helps, ticks=SEEN, size=(190, 112), big=2.0, middle=820, eye=10, apart=44, lift=0, leaves=(), stops=6, room=ROOM, columns=5):
    return {"name": name, "who": [kills, falls, helps],
            "at": [[middle - apart / 2, FLOOR - 16 - lift], [middle + (apart / 2 if not lift else -apart / 2), FLOOR - 16], [middle + 170, FLOOR - 16]],
            "ticks": list(ticks), "fill": room, "centre": [middle + eye, FLOOR - 40], "size": size, "cell": [int(size[0] * big), int(size[1] * big)],
            "columns": columns, "park": [420, 200], "lift": lift, "leaves": [list(leave) for leave in leaves], "stops": stops}


# 0 is the Major, 1 the Chosen Bro, 2 Brotocol and 3 the Bro-800. 0 and 2 are partners, and so are 1 and 3.
LATE = [1, 8, 16, 24, 30, 36, 44, 52, 62, 74, 84, 92, 100, 108, 114, 118, 122, 128, 136]
SCENES = [
    scene("1", 1, 0, 2),
    scene("2", 0, 1, 3),
    scene("3", 3, 2, 0),
    scene("4", 2, 3, 1),
    # His partner has to go away in the middle of it, and comes back.
    scene("5", 1, 2, 0, leaves=[[28, 1, ""], [44, -1, ""], [62, 0, ""]], ticks=LATE),
    # Somebody has jumped on his head.
    scene("6", 1, 0, 2, lift=110, apart=0),
]


def main(out, *flags):
    out = pathlib.Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    scenes, window, night = SCENES, [1920, 1080], 0
    for flag in flags:
        name, _, value = flag.partition("=")
        if name == "--only":
            scenes = [one for one in scenes if one["name"] in value.split(",")]
        elif name == "--window":
            window = [int(side) for side in value.split("x")]
        elif name == "--night":
            night = int(value)
        else:
            sys.exit(f"What's {flag}?")
    (out / "scenes.json").write_text(json.dumps({"folder": out.as_posix(), "window": window, "scenes": scenes}, indent=1), encoding="utf-8")
    code, text = quiet.godot(["--audio-driver", "Dummy", "--disable-vsync", "--fixed-fps", "60", "--path", GAME, "--script", GAME / "lab" / "revive_gym.gd", "--", "--seed=84",
                              "--mode=slayer", "--seconds=170", f"--set=stage_night:{night}", f"--gym={(out / 'scenes.json').as_posix()}"], 1500)
    print(text)
    pictures = len(list(out.glob("*.jpg")))
    print(f"{pictures} sheets of {len(scenes)}")
    return code or int(pictures < len(scenes))


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
