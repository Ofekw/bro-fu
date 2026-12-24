"""Turns two capture sets into a blind test for a judge.

    python tools\\blind.py pack BEFORE AFTER --goal="Fighters stand out from the rock" --bar="You can find all four in a second"
    python tools\\blind.py reveal PACK

`pack` copies both sets into folders called A and B in a random order. The answer key goes somewhere
else and is never printed. Pack again for every new judge, so each one gets a fresh order. Run
`reveal` only once the judge has answered.
"""
import argparse
import json
import os
import re
import secrets
import shutil
import sys
import time
from pathlib import Path

STORE = Path(os.environ["LOCALAPPDATA"]) / "bro-fu"
KEYS = STORE / "blind"
# Settings that have to be equal, or a judge would be comparing the pictures and not the game.
MATCHING = ("mode", "seats", "drive", "cells", "every", "lead", "crop", "zoom", "follow")

BRIEF = """# Compare two versions of a game

Bro-Fu is a couch brawler for two to four players. One clean hit knocks you out. Folders `A` and `B` hold
pictures of two versions, in random order.

**Goal:** {goal}

**Bar:** {bar}

Use only the files in this folder. Don't open any other folder, the game's code or its history, and don't
try to work out which version is newer.

## What the game has to be

This is what the person it's made for asked for. Hold both versions to it as well.

- Four players fit without it feeling crowded.
- Anyone can start playing at once, and there is a lot to master.
- Movement is fast, responsive and fun: wall jumps, and a dash that soaks up a shot.
- The view is zoomed out and the gore is over the top, like Soldat. There are hundreds of weapon variations.
- It looks like low-poly neon 3D with strong depth. The fighters are striking and easy to tell apart.
- Icons do the work of words wherever they can.
- The chaos comes from the fighting. The screen itself isn't cluttered.

## Pictures

{same}

The same file name shows the same kind of moment in both folders. In a `-sheet` file, the number in each corner
counts ticks (60 a second) from that moment, and 0 is the moment itself.

{pictures}

Open every picture in both folders before you decide.

## Answer in this form

- **Better:** A or B. Pick one, even if it's close.
- **Decided by:** what you saw that settled it, with the file names.
- **Reaches the bar:** yes or no, for the better one.
- **Breaks the list:** anything under "What the game has to be" that the better one fails, or "nothing".
- **Biggest gap:** the one change that would most improve the better one.
"""


def read(folder):
    path = folder / "set.json"
    if not path.exists():
        sys.exit(f"error: {folder} is not a capture set. Make one with tools\\capture.py.")
    return json.loads(path.read_text(encoding="utf-8"))


def moments(entry):
    """Every moment in a set, keyed by its match and how it was asked for, so the two sets can be lined up."""
    return {(take["label"], moment["spec"]): {**moment, "story": take["story"]}
            for take in entry["takes"] for moment in take["moments"]}


def caption(label, spec, first, second):
    """Says what a pair of pictures shows, but never more than is true of both."""
    if first["story"] == second["story"]:
        return f"{label}, {first['shows']}"
    parts = re.match(r"([a-z]+)(?::(\d+|last))?", spec)
    if not parts:
        return f"{label}, {first['tick'] / 60:.1f} s in"
    what = {"go": "map to open", "ko": "knockout", "hit": "broken shield", "busy": "peak of shots in the air",
            "result": "map to end", "done": "end of the match"}.get(parts[1], f"\"{parts[1]}\"")
    which = parts[2] or "1"
    return f"{label}, " + ("the last" if which == "last" else "the first" if which == "1" else f"number {which}:") + f" {what}"


def pack(arguments):
    folders = [arguments.first.resolve(), arguments.second.resolve()]
    sets = [read(folder) for folder in folders]
    uneven = [name for name in MATCHING if sets[0]["chosen"][name] != sets[1]["chosen"][name]]
    if uneven:
        sys.exit(f"error: these sets differ in {', '.join(uneven)}. Capture the second one with --like=<the first>.")
    first, second = (moments(entry) for entry in sets)
    shared = [key for key in first if key in second]
    if not shared:
        sys.exit("error: these sets show different moments. Capture the second one with --like=<the first>.")
    dropped = len(first) + len(second) - 2 * len(shared)
    if dropped:
        print(f"Left out {dropped} moment(s) that only one set has.")
    same = all(first[key]["story"] == second[key]["story"] for key in shared)

    token = secrets.token_hex(4)
    out = (arguments.out or STORE / "packs" / token).resolve()
    if out.exists() and any(out.iterdir()):
        sys.exit(f"error: {out} is not empty.")
    order = [0, 1] if secrets.randbelow(2) else [1, 0]  # The system's random source, so no seed gives it away.
    stamp = time.time()
    for name, index in zip("AB", order):  # zip pairs two sequences up, like Enumerable.Zip.
        (out / name).mkdir(parents=True)
        for number, key in enumerate(shared, 1):  # Counts from 1 alongside the items.
            shown = (first, second)[index][key]
            for kind, suffix in (("still", ""), ("contact", "-sheet")):
                copy = out / name / f"{number:02}{suffix}.png"
                shutil.copyfile(folders[index] / shown[kind], copy)
                os.utime(copy, (stamp, stamp))
    bar = arguments.bar
    if arguments.bar_image:
        shutil.copyfile(arguments.bar_image, out / f"bar{arguments.bar_image.suffix.lower()}")
        bar += f" `bar{arguments.bar_image.suffix.lower()}` shows it."
    pictures = "\n".join(f"- `{number:02}.png` and `{number:02}-sheet.png`: {caption(*key, first[key], second[key])}"
                         for number, key in enumerate(shared, 1))  # *key passes the pair as two arguments.
    (out / "brief.md").write_text(BRIEF.format(
        goal=arguments.goal, bar=bar, pictures=pictures,
        same="Both versions play the same match, blow for blow." if same else
        "Both versions start from the same match, but the fight goes differently in each."), encoding="utf-8")
    KEYS.mkdir(parents=True, exist_ok=True)
    (KEYS / f"{token}.json").write_text(json.dumps({"pack": str(out), **{
        name: {"folder": str(folders[index]), "source": sets[index]["source"], "set": sets[index]["chosen"]["set"]}
        for name, index in zip("AB", order)}}, indent=1), encoding="utf-8")
    print(f"Pack ready. Start a brand-new sub-agent on gpt-6.3-astra with exactly this prompt:\n\n"
          f"Read {out}\\brief.md and do what it says.\n\n"
          f"When it has answered: python tools\\blind.py reveal {out}")


def reveal(arguments):
    wanted = str(arguments.pack.resolve())
    for path in KEYS.glob("*.json"):
        key = json.loads(path.read_text(encoding="utf-8"))
        if key["pack"].lower() == wanted.lower():
            for name in "AB":
                extra = f" with {key[name]['set']}" if key[name]["set"] else ""
                print(f"{name}: {key[name]['folder']} ({key[name]['source']}{extra})")
            return
    sys.exit(f"error: no answer key for {wanted}.")


def main():
    parser = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter, description=__doc__)
    commands = parser.add_subparsers(required=True, metavar="pack|reveal")
    make = commands.add_parser("pack", help="make a blind pack from two capture sets")
    make.add_argument("first", type=Path)
    make.add_argument("second", type=Path)
    make.add_argument("--goal", required=True, help="what the change is for, in one sentence, without naming the change")
    make.add_argument("--bar", required=True, help="how good it has to be, as concretely as you can")
    make.add_argument("--bar-image", type=Path, help="a picture of the bar, such as the concept frame")
    make.add_argument("--out", type=Path, help="where to put the pack; keep hints out of the name")
    make.set_defaults(run=pack)  # Functions are values, so the chosen command carries its own handler.
    show = commands.add_parser("reveal", help="say which was which")
    show.add_argument("pack", type=Path)
    show.set_defaults(run=reveal)
    chosen = parser.parse_args()
    chosen.run(chosen)


if __name__ == "__main__":
    main()
