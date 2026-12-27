"""Turns two sets of pictures into a blind test for a judge.

    python tools\\blind.py pack BEFORE AFTER --goal="Fighters stand out from the rock" --bar="You can find all four in a second"
    python tools\\blind.py reveal PACK

BEFORE and AFTER are two capture sets, or two folders of plain pictures such as a fighter on its own or a menu.
Plain pictures are paired by file name, and the judge sees those names, so call them what they show.

`pack` saves both as JPEGs in folders called A and B, in a random order. The answer key goes somewhere
else and is never printed. Pack again for every new judge, so each one gets a fresh order. Run
`reveal` only once the judge has answered.

The app keeps every picture an agent opens in memory, so a pack of captures has 12: the busiest moments and
the knockouts, from every light and camera. Pick the moments that test the change with --at, spelled the way
they were captured, or ask for more with --pictures.
"""
import argparse
import collections
import filecmp
import json
import os
import re
import secrets
import sys
import time
from pathlib import Path

import jpeg

STORE = Path(os.environ["LOCALAPPDATA"]) / "bro-fu"
KEYS = STORE / "blind"
# Judges stopped being able to open pictures after about 40, so stay well under it.
LIMIT = 32
# Each one also costs the app memory that it doesn't give back, so a pack is much smaller unless you ask.
USUAL = 12
# Settings that have to be equal, or a judge would be comparing the pictures and not the game.
MATCHING = ("mode", "seats", "drive", "cells", "every", "lead", "crop", "zoom", "follow")

BRIEF = """# Compare two versions of a game

{game} Folders `A` and `B` hold pictures of two versions, in random order.

**Goal:** {goal}

**Bar:** {bar}

Use only the files in this folder. Don't open any other folder, the game's code or its history, and don't
try to work out which version is newer.

## What the game has to be

This is what the person it's made for asked for. Hold both versions to it as well.

{wishes}

They have played it with friends and said: "there is slightly too much visual clutter - especially with 4 people it's hard
to keep track of what's going on on the screen". So more isn't better. An effect, a sign or a detail only counts in favour
of a version if it tells the players something they need at that moment, or if the fight itself is more fun with it.
Anything else on the screen counts against it. If both show the same thing, the one that needs less for it is better.

## Pictures

{guide}

{pictures}

Open every picture in both folders once before you decide.

## Answer in this form

- **Better:** A or B. Pick one, even if it's close.
- **Decided by:** what you saw that settled it, with the file names.
- **Reaches the bar:** yes or no, for the better one.
- **Breaks the list:** anything under "What the game has to be" that the better one fails, or "nothing".
- **Should go:** what you'd take out of the better one, or "nothing".
- **Biggest gap:** the one change that would most improve the better one.
"""

# What a fight is about, with swords, with guns, and for comparing one with the other.
GAMES = {
    True: """Bro-Fu is a couch brawler for two to four players. Everyone has one laser sword in their own color, and one hit
with it knocks a rival out, as a slash or as a throw. A thrown sword stays where it lands until its owner fetches it. A
punch or a jump on somebody's head only knocks them down.""",
    False: "Bro-Fu is a couch brawler for two to four players. One clean hit knocks you out.",
}
GAMES[None] = GAMES[False]

SHARED_WISHES = """- It's fun: you want one more match, and people laugh together on the couch.
- With four people playing, you never lose track of who is where and what is happening to whom. The picture is calm. The
  chaos comes from the fighting, never from what is drawn around it.
- Anyone can start playing at once, and there is a lot to master.
- Movement is fast, responsive and fun: wall jumps, and a dash that gets you through an attack."""

MATCH_WISHES = {
    True: SHARED_WISHES + """
- You can always tell who has their sword in hand, who hasn't, and where the lost ones are.
- The swords are clean, straight beams of light, all of one length. The only jokes are the fighters and what happens to them.
- The fighters wear natural colors, and only the sword has the player's color. Nothing else glows in it.
- It looks like low-poly neon 3D with strong depth. The fighters are striking, tall and easy to tell apart.
- Icons do the work of words wherever they can.""",
    False: SHARED_WISHES + """
- It looks like low-poly neon 3D with strong depth. The fighters are striking and easy to tell apart.
- Icons do the work of words wherever they can.""",
}
MATCH_WISHES[None] = MATCH_WISHES[False]

PLAIN_WISHES = """- It looks like low-poly neon 3D, and like no other game.
- The fighters are caricatures of action-movie heroes in natural colors: striking, tall, funny at a glance and impossible to
  mix up.
- Everyone has one laser sword, a clean and straight beam of light in the player's color. No jokes or ornaments on the swords.
- The view is zoomed out, so things still have to read when they're small.
- The picture is calm. Everything on it has a job.
- Icons do the work of words wherever they can.
- A first-timer knows what to do at once.

Skip any that these pictures can't show."""

MATCH_GUIDE = """{same}

The same file name shows the same kind of moment in both folders. In a `-sheet` file, the number in each corner
counts ticks (60 a second) from that moment, and 0 is the moment itself."""


def has_swords(entry):
    """Whether a capture set shows the sword game."""
    return "swords:true" in entry["chosen"].get("rules", "").split(",")


def moments(entry):
    """Every moment in a set, keyed by its match and how it was asked for, so the two sets can be lined up."""
    return {(take["label"], moment["spec"]): {**moment, "story": take["story"]}
            for take in entry["takes"] for moment in take["moments"]}


def caption(label, spec, first, second):
    """Says what a pair of pictures shows, but never more than is true of both."""
    if first["story"] == second["story"]:
        return f"{label}, {first['shows']}"
    parts = re.match(r"([a-z]+)(?::(\d+|last))?(?:@(\d))?([+-]\d+)?", spec)
    if not parts:
        return f"{label}, {first['tick'] / 60:.1f} s in"
    what = {"go": "map to open", "ko": "knockout", "hit": "broken shield", "busy": "peak of shots in the air",
            "result": "map to end", "done": "end of the match"}.get(parts[1], f"\"{parts[1]}\"")
    which = parts[2] or "1"
    which = "the last" if which == "last" else "the first" if which == "1" else f"number {which}:"
    shift = int(parts[4] or 0)
    return (f"{label}, {which} {what}" + (f" by P{parts[3]}" if parts[3] else "")
            + (f", {abs(shift)} ticks {'later' if shift > 0 else 'earlier'}" if shift else ""))


def spread(keys, favourites):
    """Puts the favourite kinds of moment first, taking turns between the matches so none is left out."""
    # "ko:1+4" is a favourite if "ko" is, but "busy+12" is only a near-copy of "busy", so it isn't.
    kinds = [key[1].partition(":")[0] for key in keys]
    ranked = [key for kind in favourites for key, its in zip(keys, kinds) if its == kind]
    ranked += [key for key, its in zip(keys, kinds) if its not in favourites]
    seen = collections.Counter()
    turns = []
    for key in ranked:
        turns.append((seen[key[0]], key))
        seen[key[0]] += 1
    # Sorting keeps ties in order, so within a turn the matches stay as they were.
    return [key for _, key in sorted(turns, key=lambda turn: turn[0])]


def pair_sets(folders, at, most):
    """Pairs two capture sets by match and moment."""
    sets = [json.loads((folder / "set.json").read_text(encoding="utf-8")) for folder in folders]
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
    if at:
        asked = at.split(",")
        known = sorted({spec for _, spec in shared})
        if unknown := [spec for spec in asked if spec not in known]:  # := assigns inside an expression.
            sys.exit(f"error: these sets have no moment {', '.join(unknown)}. They have {', '.join(known)}.")
        shared = [key for key in shared if key[1] in asked]
    side = max(1, min(most, LIMIT) // 2)
    stills = spread(shared, ("busy", "ko"))[:side - side // 3]
    sheets = spread(shared, ("ko",))[:side - len(stills)]
    print(f"The judge opens {2 * (len(stills) + len(sheets))} pictures: {len(stills)} still(s) and {len(sheets)} contact "
          f"sheet(s) of each version, from {len(shared)} moment(s).")
    if len(stills) < len(shared):
        # A dictionary keeps its keys in order, so this drops repeats without shuffling them.
        print(f"To choose them yourself, use --at with some of {','.join(dict.fromkeys(spec for _, spec in shared))}.")
    same = all(first[key]["story"] == second[key]["story"] for key in shared)
    files, lines = {}, []
    for number, key in enumerate([key for key in shared if key in stills or key in sheets], 1):  # Counts from 1.
        names = {}
        if key in stills:
            names["still"] = f"{number:02}.jpg"
        if key in sheets:
            names["contact"] = f"{number:02}-sheet.jpg"
        for kind, name in names.items():
            files[name] = (folders[0] / first[key][kind], folders[1] / second[key][kind])
        # *key passes the pair as two arguments.
        lines.append("- " + " and ".join(f"`{name}`" for name in names.values())
                     + f": {caption(*key, first[key], second[key])}")
    guide = MATCH_GUIDE.format(same="Both versions play the same match, blow for blow." if same else
                               "Both versions start from the same match, but the fight goes differently in each.")
    sources = [{"source": entry["source"], "set": entry["chosen"]["set"]} for entry in sets]
    swords = [has_swords(entry) for entry in sets]
    kind = swords[0] if swords[0] == swords[1] else None  # None: one of each.
    return files, sources, {"game": GAMES[kind], "wishes": MATCH_WISHES[kind], "guide": guide, "pictures": "\n".join(lines)}


def pictures(folder):
    """The pictures in a folder by name. If one is there both as a JPEG and as a PNG, the PNG comes last and wins."""
    return {path.stem.lower(): path for path in sorted(folder.iterdir()) if path.suffix.lower() in (".jpg", ".png")}


def pair_pictures(folders, most):
    """Pairs two folders of plain pictures by file name."""
    first, second = (pictures(folder) for folder in folders)
    shared = [name for name in first if name in second]
    if not shared:
        sys.exit("error: no picture has the same name in both folders. Save each view under the same name in both.")
    alone = [path.name for name, path in (first | second).items() if name not in shared]  # | merges two dictionaries.
    if alone:
        print(f"Left out {', '.join(alone)}: only one folder has it.")
    files = {}
    for name in shared:
        pair = (first[name], second[name])
        sizes = [jpeg.size(path) for path in pair]
        if filecmp.cmp(*pair, shallow=False):
            print(f"Left out {pair[0].name}: it's the same picture in both folders.")
            continue
        if sizes[0] != sizes[1]:
            print(f"Careful: {pair[0].name} is {sizes[0]} in the first folder and {sizes[1]} in the second. "
                  "The judge may pick on size alone.")
        files[f"{pair[0].stem}.jpg"] = pair
    if len(files) * 2 > most:
        print(f"Careful: this pack has {len(files) * 2} pictures, and the app keeps each one in memory. Leave out the "
              "ones that don't test the change, or put several views in one picture.")
    return files, [{}, {}], {"game": GAMES[True], "wishes": PLAIN_WISHES, "guide": "The same file name shows the same thing in both folders.",
                             "pictures": "\n".join(f"- `{name}`" for name in files)}


def pack(arguments):
    folders = [arguments.first.resolve(), arguments.second.resolve()]
    for folder in folders:
        if not folder.is_dir():
            sys.exit(f"error: there is no folder {folder}.")
    captured = [(folder / "set.json").exists() for folder in folders]
    if captured[0] != captured[1]:
        sys.exit("error: only one of these is a capture set. Give two capture sets, or two folders of plain pictures.")
    files, sources, words = (pair_sets(folders, arguments.at, arguments.pictures) if captured[0]
                             else pair_pictures(folders, arguments.pictures))
    if all(filecmp.cmp(*pair, shallow=False) for pair in files.values()):  # Also true when files is empty.
        sys.exit("error: both folders hold the same pictures, so there is nothing to judge.")

    token = secrets.token_hex(4)
    out = (arguments.out or STORE / "packs" / token).resolve()
    if out.exists() and any(out.iterdir()):
        sys.exit(f"error: {out} is not empty.")
    order = [0, 1] if secrets.randbelow(2) else [1, 0]  # The system's random source, so no seed gives it away.
    stamp = time.time()
    for name in "AB":
        (out / name).mkdir(parents=True)
    for file, pair in files.items():
        # zip pairs two sequences up, like Enumerable.Zip. Both versions are saved equally sharp.
        jpeg.save([(pair[index], out / name / file) for name, index in zip("AB", order)])
        for name in "AB":
            os.utime(out / name / file, (stamp, stamp))
    bar = arguments.bar
    if arguments.bar_image:
        jpeg.save([(arguments.bar_image, out / "bar.jpg")])
        bar += ("" if bar.endswith((".", "!", "?")) else ".") + " `bar.jpg` shows it."
    if arguments.note:
        words["guide"] += f"\n\n{arguments.note}"
    (out / "brief.md").write_text(BRIEF.format(goal=arguments.goal, bar=bar, **words), encoding="utf-8")
    KEYS.mkdir(parents=True, exist_ok=True)
    (KEYS / f"{token}.json").write_text(json.dumps({"pack": str(out), **{
        name: {"folder": str(folders[index]), **sources[index]} for name, index in zip("AB", order)}}, indent=1),
        encoding="utf-8")
    print(f"Pack ready. Start a brand-new sub-agent on gpt-6.3-astra with exactly this prompt:\n\n"
          f"Read {out}\\brief.md and do what it says.\n\n"
          f"When it has answered: python tools\\blind.py reveal {out}")


def reveal(arguments):
    wanted = str(arguments.pack.resolve())
    # The newest key first: a pack that was made again in the same place leaves its old one behind.
    # The key= function picks what to sort by, like OrderByDescending.
    for path in sorted(KEYS.glob("*.json"), key=lambda file: file.stat().st_mtime, reverse=True):
        key = json.loads(path.read_text(encoding="utf-8"))
        if key["pack"].lower() == wanted.lower():
            for name in "AB":
                side = key[name]
                extra = f" with {side['set']}" if side.get("set") else ""
                print(f"{name}: {side['folder']}" + (f" ({side['source']}{extra})" if "source" in side else ""))
            return
    sys.exit(f"error: no answer key for {wanted}.")


def main():
    parser = argparse.ArgumentParser(formatter_class=argparse.RawDescriptionHelpFormatter, description=__doc__)
    commands = parser.add_subparsers(required=True, metavar="pack|reveal")
    make = commands.add_parser("pack", help="make a blind pack from two capture sets or two folders of pictures")
    make.add_argument("first", type=Path)
    make.add_argument("second", type=Path)
    make.add_argument("--goal", required=True, help="what the change is for, in one sentence, without naming the change")
    make.add_argument("--bar", required=True, help="how good it has to be, as concretely as you can")
    make.add_argument("--bar-image", type=Path, help="a picture of the bar, such as the concept frame")
    make.add_argument("--at", metavar="MOMENTS", help="only these moments of two capture sets, such as busy,ko:1+4")
    make.add_argument("--pictures", type=int, default=USUAL, metavar="N",
                      help=f"how many pictures the judge opens in all, {USUAL} unless you say, {LIMIT} at most")
    make.add_argument("--note", help="what the judge needs to read the pictures, such as what each row of a sheet shows")
    make.add_argument("--out", type=Path, help="where to put the pack; keep hints out of the name")
    make.set_defaults(run=pack)  # Functions are values, so the chosen command carries its own handler.
    show = commands.add_parser("reveal", help="say which was which")
    show.add_argument("pack", type=Path)
    show.set_defaults(run=reveal)
    chosen = parser.parse_args()
    chosen.run(chosen)


if __name__ == "__main__":
    main()
