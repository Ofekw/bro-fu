"""The same presses in several looks, one row each: zz_looks.py OUT LOOK,LOOK... SCENE,SCENE... [TICK,TICK...] [--kits=A,B]
A look is a value of BROFU_V, or --rev=COMMIT among the words for one more row above them all from another commit."""
import json
import os
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, "tools")
import capture
import clutter

clutter.gear()
from PIL import Image, ImageDraw, ImageFont

words = [word for word in sys.argv[1:] if not word.startswith("--")]
revs = [word.removeprefix("--rev=") for word in sys.argv[1:] if word.startswith("--rev=")]
more = [word for word in sys.argv[1:] if word.startswith("--") and not word.startswith("--rev=")]
out = Path(words[0])
looks = words[1].split(",")
wanted = [int(number) for number in words[2].split(",")]
ticks = [int(tick) for tick in words[3].split(",")] if len(words) > 3 else [0, 1, 3, 7, 9]
out.mkdir(parents=True, exist_ok=True)
tapes = Path("tests/tapes").resolve()
scenes = [line.split() for line in (tapes / "scenes.txt").read_text().split("\n") if line.strip()]
here = Path(".").resolve()
sides = [(revision, capture.revision(revision), "") for revision in revs] + [(look, here, look) for look in looks if look != "-"]
for _, project, _ in sides:
    if not (project / ".godot").exists():
        capture.import_assets(project)
CELL, CROP, LEFT = [384, 288], [288, 216], 64
path = Path("C:/Windows/Fonts/ariblk.ttf")
font = ImageFont.truetype(str(path), 22) if path.exists() else ImageFont.load_default(22)

for number in wanted:
    seed, tape, press, who = scenes[number - 1]
    press, who = int(press), int(who)
    sheet = Image.new("RGB", (LEFT + len(ticks) * (CELL[0] + 4) + 4, 30 + len(sides) * (CELL[1] + 4) + 4), "#1b1340")
    draw = ImageDraw.Draw(sheet)
    for column, tick in enumerate(ticks):
        draw.text((LEFT + column * (CELL[0] + 4) + CELL[0] / 2, 15), f"{tick:+}", font=font, fill="#fff6e6", anchor="mm")
    for row, (name, project, look) in enumerate(sides):
        os.environ["BROFU_V"] = look
        with tempfile.TemporaryDirectory() as scratch:
            plan = {"warm": 40, "stills": {}, "clip": None, "sheets": [
                {"ticks": [press + tick for tick in ticks], "zero": press, "columns": len(ticks), "cell": CELL, "crop": CROP, "follow": who,
                 "at": [640, 360], "file": f"{scratch}/row.png"}]}
            Path(scratch, "plan.json").write_text(json.dumps(plan))
            flags = ["--mode=last", "--seconds=45", "--seats=guest,cpu", f"--seed={seed}", "--rules=swords:true,skill:1",
                     f"--replay={tapes / f'{tape}-{seed}.tape'}", f"--plan={scratch}/plan.json", f"--where={press}"] + more
            try:
                events = capture.drive(project, flags, drawn=True)
            except capture.Problem as problem:
                print(number, name, "FAILED", problem, flush=True)
                continue
            with Image.open(Path(scratch, "row.png")) as strip:
                sheet.paste(strip.convert("RGB"), (LEFT, 30 + row * (CELL[1] + 4)))
        draw.text((LEFT / 2, 30 + row * (CELL[1] + 4) + CELL[1] / 2), name[:4], font=font, fill="#3df5a6", anchor="mm")
        print(number, name, "|", "  ".join(f'{e["frame"] - press:+}:{e["event"]} {e.get("player", "")}>{e.get("target", "")}' for e in events
              if e["event"] in ("slash", "touch", "disarm", "ko", "clash", "parry", "knock", "throw") and press - 20 <= e["frame"] <= press + 45), flush=True)
    sheet.save(out / f"{number:02}-looks.jpg", quality=90)