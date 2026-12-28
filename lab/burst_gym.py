"""One slashes another whose shield takes it, on a flat floor in a real match, whatever version of the game this is run in.

python lab/burst_gym.py OUT/NAME [--only=1,2] [--lies=1] [--window=1920x1080] [--night=1]

Saves one sheet of pictures for each scene.
"""
import json
import pathlib
import sys

GAME = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import quiet  # noqa: E402

LEFT, FLOOR = 520, 696
ROOM = [[LEFT, FLOOR - 240, 600, 240, 0], [LEFT, FLOOR, 600, 40, 1]]
SEEN = [5, 9, 14, 18, 23, 28, 34, 41, 49, 58, 68, 80]


def scene(name, one, other, stick=(), buttons=(), ticks=SEEN, size=(330, 112), big=1.5, middle=840, eye=8, apart=44, lift=0, shield=1, kit=(), columns=3):
    """`one` slashes, `other` has the shield. What they press afterwards: [tick, 0 or 1, …]."""
    return {"name": name, "who": [one, other], "at": [[middle - apart / 2, FLOOR - 16], [middle + apart / 2, FLOOR - 16 - lift]], "stick": list(stick),
            "buttons": [[4, 0, "F"], [10, 0, ""], *buttons], "ticks": list(ticks), "long": ticks[-1] + 1, "fill": ROOM, "centre": [middle + eye, FLOOR - 40],
            "size": size, "cell": [int(size[0] * big), int(size[1] * big)], "columns": columns, "park": [420, 200], "shield": shield, "kit": list(kit), "lift": lift}


# 0 is the Major, 1 the Chosen Bro, 2 Brotocol and 3 the Bro-800. 0 and 2 are partners, and so are 1 and 3.
BOTH = [[4, 1, "F"], [10, 1, ""]]
MEET = [5, 6, 7, 8, 10, 12, 14, 17]
SCENES = [
    scene("1", 1, 0),
    scene("2", 2, 1),
    scene("3", 3, 2),
    scene("4", 0, 3),
    # The one who was spared runs for it, the other one after him.
    scene("5", 0, 1, stick=[[16, 1, 1, 0], [22, 0, 1, 0]], middle=700, eye=95, size=(420, 112), big=1.1, ticks=[5, 9, 14, 18, 22, 26, 30, 35, 40, 45, 50, 56]),
    # The one who was spared strikes back as soon as he can.
    scene("6", 2, 3, stick=[[16, 1, -1, 0]], buttons=[[30, 1, "F"], [36, 1, ""]], ticks=[5, 9, 14, 18, 23, 28, 31, 33, 36, 42, 50, 60]),
    # Two swords meet.
    scene("7", 0, 1, buttons=BOTH, ticks=MEET, eye=0, shield=0, size=(200, 112), big=2.2, columns=4),
    scene("8", 2, 3, buttons=BOTH, ticks=MEET, eye=0, shield=0, size=(200, 112), big=2.2, columns=4),
    scene("9", 1, 2, buttons=BOTH, ticks=MEET, eye=0, shield=0, size=(200, 112), big=2.2, columns=4, lift=30, apart=36, stick=[[0, 0, 0, -1], [0, 1, 0, 1]]),
    scene("10", 3, 0, buttons=BOTH, ticks=MEET, eye=0, shield=0, size=(200, 112), big=2.2, columns=4, kit=("DOUBLE",)),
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
    code, text = quiet.godot(["--audio-driver", "Dummy", "--disable-vsync", "--fixed-fps", "60", "--path", GAME, "--script", GAME / "lab" / "burst_gym.gd", "--", "--seed=84",
                              "--mode=slayer", "--seconds=170", f"--set=stage_night:{night}", f"--gym={(out / 'scenes.json').as_posix()}"], 1500)
    print(text)
    pictures = len(list(out.glob("*.jpg")))
    print(f"{pictures} sheets of {len(scenes)}")
    return code or int(pictures < len(scenes))


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))