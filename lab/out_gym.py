"""A real match of four CPUs in which somebody's beam goes out every couple of seconds, whatever version of the game this is run in.

python lab/out_gym.py OUT/NAME [--seed=84] [--scenes=12] [--swing=2] [--night=0] [--seconds=150]
"""
import json
import pathlib
import sys

GAME = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(GAME / "tools"))
import quiet  # noqa: E402


def main(out, *flags):
    out = pathlib.Path(out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    given = {"seed": "84", "scenes": "12", "swing": "2", "night": "0", "seconds": "150"}
    given.update(flag.removeprefix("--").split("=", 1) for flag in flags)
    plan = {"folder": out.as_posix(), "window": [1280, 720], "scenes": int(given["scenes"]), "calm": 40, "long": 62, "swing": int(given["swing"]),
            "stills": [6, 24, 44], "cells": [0, 1, 2, 4, 6, 9, 12, 16, 20, 24, 29, 34, 40, 46, 52, 60],
            "size": [130, 120], "cell": [240, 221]}
    (out / "plan.json").write_text(json.dumps(plan, indent=1), encoding="utf-8")
    code, text = quiet.godot(["--audio-driver", "Dummy", "--disable-vsync", "--fixed-fps", "60", "--path", GAME, "--script", GAME / "lab" / "out_gym.gd", "--",
                              f"--seed={given['seed']}", "--mode=slayer", f"--seconds={given['seconds']}", f"--set=stage_night:{given['night']}",
                              f"--gym={(out / 'plan.json').as_posix()}"], 1500)
    print(text)
    films = len(list(out.glob("film-*.jpg")))
    print(f"{films} scenes of {plan['scenes']}")
    return code if films == 0 else 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
