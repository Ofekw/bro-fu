"""Plays matches without drawing them and lists the events that fit. Never committed.

python find_events.py MODE FROM TO FILTER [drive.gd flags]    FILTER such as event=ko,how=gold
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

mode, first, last, text, *more = sys.argv[1:]
wanted = dict(pair.split("=") for pair in text.split(","))


def play(seed):
    done = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", ".", "--script", "tests/drive.gd", "--", "--detail",
                           f"--seed={seed}", f"--mode={mode}", "--seats=cpu,cpu,cpu,cpu", "--set=stage_3d:true", *more],
                          capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
    events = [json.loads(line) for line in done.stdout.splitlines() if line.startswith("{")]
    counts = {}
    found = []
    for event in events:
        name = event.get("event")
        counts[name] = counts.get(name, 0) + 1
        if all(str(event.get(key)) == value for key, value in wanted.items()):
            found.append(f"  seed {seed} {name}:{counts[name]} {json.dumps(event)}")
    return found or [f"  seed {seed}: none ({len(events)} events)"]


with ThreadPoolExecutor(4) as pool:
    for lines in pool.map(play, range(int(first), int(last) + 1)):
        print("\n".join(lines), flush=True)
