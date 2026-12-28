"""Temporary: pictures of people who get up again. For every moment one sheet of whole pictures and one close up.

    python tools\\comeback.py OUT --at=601:1234:640:360,... --rules=gets_up:2 [--seats=...] [--before=130] [--every=10] [--count=18]
At is seed:tick of the return:x:y on the screen.
"""
import argparse
import json
import tempfile
from pathlib import Path

import clutter
import flipbook

parser = argparse.ArgumentParser()
parser.add_argument("out", type=Path)
parser.add_argument("--at", default="")
parser.add_argument("--seats", default="guest,guest,guest,guest")
parser.add_argument("--rules", default="")
parser.add_argument("--before", type=int, default=130)
parser.add_argument("--every", type=int, default=10)
parser.add_argument("--count", type=int, default=18)
parser.add_argument("--wide", action="store_true")
parser.add_argument("--film", default="", help="ticks before and after to film, like 170,80, instead of pictures")
parser.add_argument("--event", default="return")
parser.add_argument("--find", default="", help="seeds with what to look for in each, like 601=stands+lies+stomp,602=stands")
given = parser.parse_args()
given.out.mkdir(parents=True, exist_ok=True)

clutter.gear()
from PIL import Image, ImageDraw, ImageFont

font = ImageFont.load_default(18)
wanted = {}
for one in filter(None, given.at.split(",")):
    seed, tick, x, y = map(int, one.split(":"))
    wanted.setdefault(seed, []).append((tick, x, y))


def flags(seed):
    rules = ",".join(filter(None, ["swords:true", f"light:{1 + seed % 2}", given.rules]))
    return [f"--seed={seed}", f"--seats={given.seats}", f"--rules={rules}"]


# Look for the moments in a quick pass without pictures. Each kind is only used once per seed, and never the same moment twice.
for one in filter(None, given.find.split(",")):
    seed, kinds = one.split("=")
    seed, kinds = int(seed), kinds.split("+")
    lies, down = False, {}
    for line in flipbook.play(flags(seed), "--headless"):
        if '"event"' not in line:
            continue
        row = json.loads(line)
        if row["event"] == "go":
            lies, down = bool(row.get("lies")), {}
        elif row["event"] == "world":
            lies = row.get("world") == "TILT WORLD"
        elif row["event"] == "ko":
            down[row["target"]] = row
        elif row["event"] == given.event and (given.event != "return" or row["player"] in down):
            fell = down[row["player"]] if given.event == "return" else row
            row.setdefault("player", row.get("target"))
            x, y = row["screen"]
            ways = {"lies" if lies else "stands", fell.get("how"), ("lies" if lies else "stands") + "-" + str(fell.get("how"))}
            hit = next((kind for kind in kinds if kind in ways), None)
            if hit and 170 < x < 1110 and 140 < y < 580 and row["frame"] - fell["frame"] < 135:
                kinds.remove(hit)
                wanted.setdefault(seed, []).append((row["frame"], x, y))
                print("FOUND", seed, row["frame"], hit, f"P{row['player']}", flush=True)


if given.film:
    # A film of each moment instead, with the tool that everybody uses for that.
    import subprocess
    import sys

    before, after = map(int, given.film.split(","))
    for seed, moments in wanted.items():
        for tick, _, _ in moments:
            subprocess.run([sys.executable, str(Path(__file__).with_name("capture.py")), str(given.out / f"{seed}-{tick}"), f"--seed={seed}",
                            f"--light={'night' if seed % 2 else 'day'}", f"--seats={given.seats}", f"--rules=swords:true,{given.rules}",
                            f"--at={tick - 8}", f"--clip={tick - before}..{tick + after}"], check=True)
    raise SystemExit(0)


def sheet(span, stills, cell, columns, crop=None):
    rows = -(-len(span) // columns)
    page = Image.new("RGB", (columns * (cell[0] + 6) - 6, rows * (cell[1] + 6) - 6), "#20242c")
    draw = ImageDraw.Draw(page)
    for i, tick in enumerate(span):
        x, y = i % columns * (cell[0] + 6), i // columns * (cell[1] + 6)
        with Image.open(stills[tick]) as picture:
            picture = picture.convert("RGB")
            if crop:
                picture = picture.crop(crop)
            page.paste(picture.resize(cell, Image.LANCZOS), (x, y))
        words = f"{(tick - span[0]) / 60:.2f} s"
        draw.rectangle((x, y + cell[1] - 24, x + 14 + draw.textlength(words, font), y + cell[1]), "#20242c")
        draw.text((x + 7, y + cell[1] - 23), words, "white", font)
    return page


for seed, moments in wanted.items():
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        spans = {tick: [tick - given.before + i * given.every for i in range(given.count)] for tick, _, _ in moments}
        stills = {tick: str(Path(folder) / f"{tick}.png") for span in spans.values() for tick in span}
        plan = Path(folder) / "plan.json"
        plan.write_text(json.dumps({"warm": flipbook.WARM, "stills": stills, "sheets": [], "clip": None}), encoding="utf-8")
        flipbook.play([*flags(seed), f"--plan={plan}"],
                      "--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync")
        for tick, x, y in moments:
            if given.wide:
                sheet(spans[tick], stills, (640, 360), 3).save(given.out / f"{seed}-{tick}-wide.jpg", quality=88)
            left, top = max(0, min(1280 - 320, x - 160)), max(0, min(720 - 240, y - 130))
            sheet(spans[tick], stills, (480, 360), 4, (left, top, left + 320, top + 240)).save(given.out / f"{seed}-{tick}-near.jpg", quality=90)
            print("saved", seed, tick, flush=True)
