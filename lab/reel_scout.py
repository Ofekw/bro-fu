"""Looks for good moments to film: python lab/reel_scout.py OUT/reel_scout.json

Plays whole matches of several kinds without a window and keeps everything that happened in them.
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

GODOT = os.environ.get("GODOT", "godot")
KINDS = [
    ("pairs", range(1, 41), ["--mode=last"]),
    ("solo", range(1, 25), ["--mode=last", "--rules=solo:true"]),
    ("pay", range(1, 17), ["--mode=pay"]),
    ("run", range(1, 11), ["--mode=run"]),
    ("desk", range(1, 11), ["--mode=desk"]),
]
if "--more" in sys.argv: # Level with the time up is rare.
    KINDS = [("run", range(11, 71), ["--mode=run"]), ("desk", range(11, 61), ["--mode=desk"]), ("pay", range(17, 57), ["--mode=pay"])]
SHOWN = ["rev", "roll", "ram", "slam", "smash", "boing", "beam", "burrow", "hand", "rise", "pounce", "bite", "fuse", "blast", "fling", "heave", "hurl", "carry", "double", "overtime", "remote", "pick", "bet", "paid"]


def play(job):
    name, seed, flags = job
    run = subprocess.run([GODOT, "--headless", "--fixed-fps", "60", "--path", ".", "--script", "lab/reel_scout.gd", "--",
                          f"--seed={seed}", "--seconds=200", "--title=2", *flags], capture_output=True, text=True, timeout=900)
    events = [json.loads(line) for line in run.stdout.splitlines() if line.startswith("{")]
    trouble = [line for line in (run.stdout + run.stderr).splitlines() if "ERROR" in line and "at exit" not in line]
    start = next((e["frame"] for e in events if e["kind"] == "start"), 0)
    tally = next((e["tally"] for e in events if e["kind"] == "tally"), {})
    events = [dict(e, t=round((e["frame"] - start) / 60, 3)) for e in events if "frame" in e]
    return {"name": name, "seed": seed, "flags": flags, "events": events, "tally": tally, "trouble": trouble[:3]}


jobs = [(name, seed, flags) for name, seeds, flags in KINDS for seed in seeds]
with ThreadPoolExecutor(4) as pool:
    found = list(pool.map(play, jobs))
with open(sys.argv[1], "w", encoding="utf-8") as file:
    json.dump(found, file)
for m in found:
    counts = {}
    for e in m["events"]:
        counts[e["kind"]] = counts.get(e["kind"], 0) + 1
    print(m["name"], m["seed"], f"{m['events'][-1].get('t', 0):.0f} s" if m["events"] else "nothing", " ".join(f"{k}{counts[k]}" for k in SHOWN if counts.get(k)), *m["trouble"])