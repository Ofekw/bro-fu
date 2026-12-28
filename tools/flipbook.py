"""Turns whole matches of the sword game into picture books, for testers who can't watch a film.

    python tools\\flipbook.py OUT --seed=204 --light=day
    python tools\\flipbook.py OUT --seed=77 --light=night --seats=guest,cpu,guest,cpu --rules=tilt:1

Every round is in it from GO until just before the next one, so nobody has picked the good moments: two pictures a second,
twelve to a sheet, each with its round and its time. story.txt beside them tells what happened when, in the same times
(tale.py). --rounds=3-5 makes a shorter book.

An agent only sees the last 50 pictures or so that it has opened. After that it goes by the story, whatever it says. So give
nobody more than 40 sheets, and ask for something that's only in the pictures.

A match is thousands of pictures, so run it on GitHub:

    python bench.py arm C:\\shots\\book --minutes=45 "python tools\\flipbook.py OUT --seed=204 --light=day"
"""
import argparse
import json
import sys
import tempfile
from pathlib import Path

import clutter
import quiet
import tale

GAME = Path(__file__).resolve().parent.parent
LIGHTS = {"day": "light:1", "night": "light:2"}
EVERY = 30  # Ticks between two pictures; there are 60 in a second.
AFTER = 140  # How long a round goes on once it's over. The break shows who gets what for the next one.
WARM = 8  # Ticks drawn before each picture, so that trails and signs are where they belong.
COLUMNS, ROWS = 3, 4
CELL, GAP = (480, 270), 6


def play(flags, *engine):
    """Plays a match and returns its lines of JSON as text. Drawing one can take half an hour."""
    code, text = quiet.godot([*engine, "--path", GAME, "--script", GAME / "tests" / "drive.gd", "--",
                              "--detail", "--seconds=900", *flags], 2400)
    lines = [line for line in text.splitlines() if line.startswith("{")]
    if code or not lines:
        words = "\n".join(line for line in text.splitlines() if not line.startswith("{"))
        sys.exit(f"The match ended with code {code}:\n{words[-3000:]}")
    return lines


def spans(rounds):
    """The ticks of every round that get a picture, as (the tick of GO, all of them)."""
    last = rounds[-1][-1]["frame"]  # The match is over there, and nothing gets drawn after that.
    for events in rounds:
        go = events[0]["frame"]
        # next() takes the first one that fits, or the default behind the comma, like FirstOrDefault.
        end = next((row["frame"] for row in events if row["event"] == "result"), events[-1]["frame"] - AFTER)
        yield go, list(range(go, min(end + AFTER, last), EVERY))


def bind(pages, out):
    """Puts all the pictures on sheets, one round after the other, and returns how many sheets that made. Each page is a
    round, its time in seconds and its picture."""
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.load_default(17)
    count = COLUMNS * ROWS
    sheets = [pages[i:i + count] for i in range(0, len(pages), count)]
    for part, some in enumerate(sheets, 1):
        rows = -(-len(some) // COLUMNS)  # Rounded up: // always rounds down, also below zero.
        sheet = Image.new("RGB", (COLUMNS * (CELL[0] + GAP) - GAP, rows * (CELL[1] + GAP) - GAP), "#20242c")
        draw = ImageDraw.Draw(sheet)
        for i, (number, time, path) in enumerate(some):
            row, column = divmod(i, COLUMNS)
            x, y = column * (CELL[0] + GAP), row * (CELL[1] + GAP)
            with Image.open(path) as picture:  # Like using: it's closed at the end of the block.
                sheet.paste(picture.convert("RGB").resize(CELL, Image.LANCZOS), (x, y))
            words = f"Round {number}  {time:.1f} s"
            # The first picture of a round is marked, because it's in the middle of a sheet.
            back, front = ("#ffd23c", "#20242c") if not time else ("#20242c", "white")
            draw.rectangle((x, y + CELL[1] - 24, x + 16 + draw.textlength(words, font), y + CELL[1]), back)
            draw.text((x + 8, y + CELL[1] - 22), words, front, font)
        sheet.save(out / f"sheet-{part:02}.jpg", quality=84)
    return len(sheets)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("out", type=Path)
    parser.add_argument("--seed", default="204")
    parser.add_argument("--light", choices=LIGHTS, default="day")
    parser.add_argument("--seats", default="guest,cpu,guest,cpu", help="who plays, as in tests\\drive.gd")
    parser.add_argument("--rules", default="", help="more house rules, as in tests\\drive.gd")
    parser.add_argument("--rounds", default="", help="only these, such as 3-5")
    parser.add_argument("--drive", action="append", default=[], help="any other flag of tests\\drive.gd")
    given = parser.parse_args()
    clutter.gear()  # Gets Pillow on GitHub's computers.
    given.out.mkdir(parents=True, exist_ok=True)
    rules = ",".join(filter(None, ["swords:true", LIGHTS[given.light], given.rules]))  # Leaves out the empty ones.
    flags = [f"--seed={given.seed}", f"--seats={given.seats}", f"--rules={rules}", *given.drive]

    log = given.out / "log.jsonl"
    log.write_text("\n".join(play(flags, "--headless")) + "\n", encoding="utf-8")
    rounds = tale.rounds(log)
    first, _, last = given.rounds.partition("-")  # Always three parts, empty if there's no dash.
    chosen = range(int(first or 1), int(last or first or len(rounds)) + 1)
    book = {number: span for number, span in enumerate(spans(rounds), 1) if number in chosen}
    story = [f"Round {number}\n" + "\n".join(tale.tell(rounds[number - 1])) for number in book]
    (given.out / "story.txt").write_text("\n\n".join(story) + "\n", encoding="utf-8")

    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        stills = {tick: str(Path(folder) / f"{tick}.png") for _, ticks in book.values() for tick in ticks}
        plan = Path(folder) / "plan.json"
        plan.write_text(json.dumps({"warm": WARM, "stills": stills, "sheets": [], "clip": None}), encoding="utf-8")
        drawn = play([*flags, f"--plan={plan}"], "--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync")
        wins = [[(row["frame"], row["winner"]) for row in map(json.loads, lines) if row["event"] == "result"
                 and row["frame"] <= max(stills)] for lines in (drawn, log.read_text(encoding="utf-8").splitlines())]
        if wins[0] != wins[1]:
            sys.exit("The match went differently when it was drawn, so the story doesn't fit the pictures.")
        sheets = bind([(number, (tick - go) / 60, stills[tick]) for number, (go, ticks) in book.items() for tick in ticks], given.out)
    for number, (_, ticks) in book.items():
        print(f"Round {number}: {len(ticks) * EVERY / 60:5.1f} s")
    print(f"{sheets} sheets in {given.out}")


if __name__ == "__main__":
    main()
