"""Films moments of the recorded matches from close by, picture by picture:
zz_shots.py OUT NAME:SEED:SEATS:LIES:FIRST:COUNT:FOLLOW [...]

FIRST is the first tick that's shown, SEATS is duel or four, LIES is 1 for the lying canyon.
"""
import json
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, "tools")
import capture
import jpeg

out = Path(sys.argv[1])
here = Path(".").resolve()
for case in sys.argv[2:]:
    name, seed, seats, lies, first, count, follow = case.split(":")
    first, count = int(first), int(count)
    flags = ["--mode=last", f"--seconds={(first + count + 60) / 60:.0f}", f"--seats={'guest,cpu' if seats == 'duel' else 'guest,cpu,guest,cpu'}", f"--seed={seed}",
             "--rules=swords:true,skill:1" + (",tilt:1" if lies == "1" else "") + (",to_win:4" if b"to_win" in Path("game/rules.gd").read_bytes() else "")]
    with tempfile.TemporaryDirectory() as scratch:
        plan = {"warm": 40, "stills": {}, "clip": None, "sheets": [
            {"ticks": list(range(first, first + count)), "zero": first, "columns": 4, "cell": [480, 360], "crop": [320, 240], "follow": int(follow),
             "at": [640, 360], "file": f"{scratch}/close.png"}]}
        Path(scratch, "plan.json").write_text(json.dumps(plan))
        played = capture.drive(here, [*flags, f"--plan={scratch}/plan.json", f"--where={first}"], drawn=True)
        jpeg.save([(Path(scratch, "close.png"), out / f"{name}.jpg")])
    print(name, "|", "  ".join(f'{e["frame"] - first}:{e["event"]} {e.get("player", "")}>{e.get("target", "")}' for e in played
          if first - 25 <= e.get("frame", -999) <= first + count + 5 and e["event"] in ("slash", "touch", "clash", "parry", "ko", "throw", "dash", "jump", "disarm")), flush=True)