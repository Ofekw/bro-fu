"""Films the same presses: zz_scenes.py OUT here|COMMIT [FROM TO]"""
import json
import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, "tools")
import capture
import jpeg

out, which = Path(sys.argv[1]), sys.argv[2].removeprefix("--rev=")
first, last = (int(n) for n in sys.argv[3:5]) if len(sys.argv) > 4 else (1, 99)
project = Path(".").resolve() if which == "here" else capture.revision(which)
if not (project / ".godot").exists():
    capture.import_assets(project)
out.mkdir(parents=True, exist_ok=True)
tapes = Path("tests/tapes").resolve()
for number, line in enumerate((tapes / "scenes.txt").read_text().split("\n"), 1):
    if not line.strip() or not first <= number <= last:
        continue
    seed, tape, press, who = line.split()
    press, who = int(press), int(who)
    with tempfile.TemporaryDirectory() as scratch:
        plan = {"warm": 40, "stills": {}, "clip": None, "sheets": [
            {"ticks": list(range(press - 2, press + 14)), "zero": press, "columns": 4, "cell": [480, 320], "crop": [480, 320], "follow": who,
             "at": [640, 360], "file": f"{scratch}/{number:02}-close.png"},
            {"ticks": list(range(press - 42, press + 43, 6)), "zero": press, "columns": 3, "cell": [640, 360], "crop": [960, 540], "follow": who,
             "at": [640, 360], "file": f"{scratch}/{number:02}-wide.png"}]}
        Path(scratch, "plan.json").write_text(json.dumps(plan))
        flags = ["--mode=last", "--seconds=45", "--seats=guest,cpu", f"--seed={seed}", "--rules=swords:true,skill:1",
                 f"--replay={tapes / f'{tape}-{seed}.tape'}", f"--plan={scratch}/plan.json", f"--where={press}"]
        try:
            events = capture.drive(project, flags, drawn=True)
        except capture.Problem as problem:
            print(number, line, "FAILED", problem)
            continue
        for name in ("close", "wide"):
            jpeg.save([(Path(scratch, f"{number:02}-{name}.png"), out / f"{number:02}-{name}.jpg")])
        print(number, line, "|", "  ".join(f'{e["frame"]}:{e["event"]} {e.get("player", "")}>{e.get("target", "")} {e.get("how", "")}' for e in events
              if e["event"] in ("slash", "disarm", "ko", "clash", "parry", "knock", "throw") and press - 20 <= e["frame"] <= press + 45), flush=True)