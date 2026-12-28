"""Plays many matches side by side and keeps the lines about slashes: zz_many.py GODOT OUT NAME SEATS SKILL FROM TO [MORE...]"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

godot, out, name, seats, skill, first, last, *more = sys.argv[1:]
trial = next((word[6:] for word in more if word.startswith("trial=")), "")
rules = "".join("," + word[6:] for word in more if word.startswith("rules="))
fights = "1" if "fights" in more else ""
touches = "1" if "touches" in more else ""
more = [word for word in more if not word.startswith(("trial=", "rules=")) and word not in ("fights", "touches")]


def play(seed):
    # A script that doesn't compile leaves Godot running for good, so every match has a limit.
    try:
        return watch(seed)
    except subprocess.TimeoutExpired as late:
        said = (late.stdout or b"").decode("utf-8", "replace") + (late.stderr or b"").decode("utf-8", "replace")
        return seed, [], ["NEVER ENDED", *[line for line in said.splitlines() if "ERROR" in line]]


def watch(seed):
    run = subprocess.run([godot, "--headless", "--path", ".", "--script", "tests/drive.gd", "--", "--mode=last", "--seconds=600",
                          f"--seats={seats}", f"--seed={seed}", f"--rules=swords:true,skill:{skill}{rules}", *more], timeout=300, capture_output=True, text=True, encoding="utf-8", errors="replace", env={**os.environ, "BROFU_V": trial, "BROFU_FIGHTS": fights, "BROFU_TOUCHES": touches})
    keep = [line for line in run.stdout.splitlines() if any(f'"event":"{kind}"' in line for kind in ("swing", "ko", "summary", "result", "clash", "disarm", "parry", "fight", "seen", "held", "boots", "map", "hidden", "hands"))]
    wrong = [line for line in (run.stdout + run.stderr).splitlines() if "ERROR" in line]
    return seed, keep, wrong


# Nobody plays with a script that doesn't compile. Every match would only end at its limit.
for script in ("drive", "zz_touches", "zz_swings", "zz_fights"):
    look = subprocess.run([godot, "--headless", "--path", ".", "--check-only", "--script", f"tests/{script}.gd"], timeout=120, capture_output=True, text=True, encoding="utf-8", errors="replace")
    broken = [line for line in (look.stdout + look.stderr).splitlines() if "ERROR" in line]
    if broken:
        sys.exit(f"tests/{script}.gd doesn't compile:\n" + "\n".join(broken[:6]))

with ThreadPoolExecutor(4) as pool, open(Path(out) / f"{name}.jsonl", "w", encoding="utf-8") as file:
    for seed, keep, wrong in pool.map(play, range(int(first), int(last) + 1)):
        file.write("\n".join(keep) + "\n")
        print(seed, len(keep), "lines", *wrong[:3], flush=True)
