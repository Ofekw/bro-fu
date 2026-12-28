"""Shows that a change leaves the sword game exactly as it was, for when code goes that nobody should miss.

    python tools/same.py OUT                      400 matches in your version and in the one before it
    python tools/same.py OUT --sounds             the same for every sound they make: when, where, how loud and how high
    python tools/same.py OUT --pictures           films of both, dot by dot (only on Windows)

Every match is boiled down to one number that stands for all that happened in every tick of it (see tests/same.gd). One number
that's different means that somebody somewhere stood somewhere else, so that's all it takes to show that a change isn't harmless.
OUT keeps the numbers and the films of both, and the pictures that differ the most side by side. Run it on GitHub:

    python bench.py linux C:\\shots\\same "python tools/same.py OUT"
"""
import argparse
import collections
import json
import os
import shutil
import subprocess
import sys
import tarfile
import io
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parent
CHUNK = 10  # Matches for one Godot. Small ones keep every core busy until the end.
# There's a film of every way to play, by day and by night: the mode, the light and the rules.
WAYS = [("last", "day", ""), ("slayer", "night", ""), ("pay", "day", ""), ("last", "night", "tilt:1")]
SEEDS = range(1, 9)  # The matches to choose from for each.
MOMENTS = 9  # In a film, besides the start and the last knockout.
DULL = {"start", "go", "map", "result", "done", "point", "move", "stats", "summary"}  # Nothing to see there.
# How far two dots may be apart, in steps of 255, before they count as different, and what share of a picture may be that far off.
CLOSE, FEW = 24, 0.001


def unpack(rev, folder):
    """Puts another version of the game beside this one, with the test that plays the matches from this one."""
    data = subprocess.run(["git", "archive", rev], cwd=GAME, capture_output=True, check=True).stdout
    with tarfile.open(fileobj=io.BytesIO(data)) as archive:
        archive.extractall(folder, filter="data")
    shutil.copy(GAME / "tests" / "same.gd", folder / "tests")
    subprocess.run([godot(), "--headless", "--path", str(folder), "--import"], capture_output=True, check=True)


def godot():
    return os.environ.get("GODOT", "godot")


def play(project, first, count, listens):
    """Plays some matches in a Godot of their own. Returns what it says about each."""
    run = subprocess.run([godot(), "--headless", "--path", str(project), "--script", "tests/same.gd", "--", f"--from={first}",
                          f"--matches={count}", *(["--listen"] if listens else [])], capture_output=True, text=True, encoding="utf-8", errors="replace")
    lines = [json.loads(line) for line in run.stdout.splitlines() if line.startswith('{"')]
    if run.returncode or len(lines) != count or "SCRIPT ERROR" in run.stderr:
        raise SystemExit(f"Match {first} and up failed:\n{run.stdout[-1500:]}\n{run.stderr[-3000:]}")
    return lines


def compare_matches(given, old):
    played = []
    for name, project in (("before", old), ("after", GAME)):
        with ThreadPoolExecutor(os.cpu_count()) as pool:  # Like Parallel.ForEach in C#; the work itself happens in the Godots.
            some = list(pool.map(lambda first: play(project, first, min(CHUNK, given.matches - first), given.sounds), range(0, given.matches, CHUNK)))
        played.append([one for lines in some for one in lines])
        (given.out / f"{name}.jsonl").write_text("".join(json.dumps(one) + "\n" for one in played[-1]), encoding="utf-8")
    before, after = played
    hours = sum(one["ticks"] for one in after) / 60 / 3600
    kinds = sorted({kind for one in after for kind in one["events"]})
    print(f"{len(after)} matches each, {hours:.1f} hours of play, {len(kinds)} kinds of {'sounds' if given.sounds else 'events'}: {' '.join(kinds)}")
    # zip pairs them up, like Enumerable.Zip in C#.
    other = [new["match"] for one, new in zip(before, after) if (one["print"], one["ticks"]) != (new["print"], new["ticks"])]
    print(f"DIFFERENT: {len(other)} matches, starting with number {other[:5]}" if other else "THE SAME, tick for tick.")
    return not other


def films():
    """Picks a match for each way to play, and what to look at in it, so that together they show as much as possible of what can
    happen. Whatever hardly ever does comes first."""
    import capture  # Only runs on Windows.

    def happens(entry):
        (mode, _, rules), seed = entry
        chosen = [f"--rules={rules}"] if rules else []
        events = capture.drive(GAME, [f"--mode={mode}", *chosen, f"--seed={seed}", "--seconds=100"])  # * lays out what's in the list.
        return {event["event"] for event in events if event["event"].isalpha()} - DULL  # Every kind once, like a HashSet.

    entries = [(way, seed) for way in WAYS for seed in SEEDS]
    with ThreadPoolExecutor(4) as pool:
        kinds = dict(zip(entries, pool.map(happens, entries)))
    often = collections.Counter(kind for found in kinds.values() for kind in found)
    shown = set()
    for way in WAYS:
        seed = max(SEEDS, key=lambda one: sum(1 / often[kind] for kind in kinds[way, one] - shown))
        rare = sorted(kinds[way, seed] - shown, key=lambda kind: (often[kind], kind))[:MOMENTS]
        shown |= set(rare)  # Adds them all.
        yield way, seed, rare  # Hands out one film at a time, like yield return.
    print(f"The films show {len(shown)} of {len(often)} kinds of events. Missing: {' '.join(sorted(set(often) - shown)) or 'none'}")


def compare_pictures(given, rev):
    import clutter
    clutter.gear()  # A fresh computer has no Pillow.
    from PIL import Image, ImageChops
    worst = []
    for number, ((mode, light, rules), seed, kinds) in enumerate(films()):
        moments = ["go:1+30", *(f"{kind}:1+6" for kind in kinds), "ko:last+4"]
        film = [f"--mode={mode}", f"--light={light}", f"--rules={rules}", f"--seed={seed}", f"--at={','.join(moments)}"]
        sets = [given.out / f"{name}{number}" for name in ("before", "after")]
        for folder, extra in zip(sets, ([f"--rev={rev}"], [])):
            subprocess.run([sys.executable, HERE / "capture.py", folder, *extra, *film, "--clip=off", "--crop=screen",
                            "--cells=6", "--every=9"], check=True, stdout=subprocess.DEVNULL)
        for path in sorted(sets[0].glob("*.png")):
            one, two = (Image.open(folder / path.name).convert("RGB") for folder in sets)
            # The largest of the three colors' differences at every dot.
            red, green, blue = ImageChops.difference(one, two).split()
            apart = ImageChops.lighter(ImageChops.lighter(red, green), blue).point(lambda step: 255 if step > CLOSE else 0)
            worst.append((apart.histogram()[255] / (one.width * one.height), f"{sets[0].name}/{path.name}", one, two))
    worst.sort(key=lambda entry: -entry[0])
    print(f"{len(worst)} pictures, the most different: " + ", ".join(f"{name} {share:.2%}" for share, name, *_ in worst[:5]))
    sheet = Image.new("RGB", (1280, 360 * min(4, len(worst))))
    for row, (_, _, one, two) in enumerate(worst[:4]):
        sheet.paste(one.resize((640, 360)), (0, row * 360))
        sheet.paste(two.resize((640, 360)), (640, row * 360))
    sheet.save(given.out / "worst.jpg", quality=88)
    alike = all(share <= FEW for share, *_ in worst)
    print("THE SAME PICTURES." if alike else "DIFFERENT PICTURES: look at worst.jpg, before on the left and after on the right.")
    return alike


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("out", type=Path, help="folder outside the game for all it finds")
    parser.add_argument("--rev", default="HEAD^", help="the version to compare with (default: the one before yours, as on GitHub)")
    parser.add_argument("--matches", type=int, help="how many (default: 400, or 120 with --sounds)")
    parser.add_argument("--sounds", action="store_true", help="compare every sound of the matches, too")
    parser.add_argument("--pictures", action="store_true", help="compare films instead of matches")
    given = parser.parse_args()
    given.matches = given.matches or (120 if given.sounds else 400)
    given.out = given.out.resolve()
    given.out.mkdir(parents=True, exist_ok=True)
    if given.pictures:
        commit = subprocess.run(["git", "rev-parse", "--short=10", given.rev], cwd=GAME, capture_output=True, text=True, check=True)
        same = compare_pictures(given, commit.stdout.strip())
    else:
        old = given.out / "old"
        try:
            unpack(given.rev, old)
            same = compare_matches(given, old)
        finally:
            shutil.rmtree(old, ignore_errors=True)
    raise SystemExit(0 if same else 1)


if __name__ == "__main__":
    main()
