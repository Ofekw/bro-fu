"""Looks for good matches to record: python lab/scout.py OUT/scout.json FIRST LAST [record.gd flags ...]

Plays each seed's match without a window and prints its maps: d or n for day or night, ! when it could settle the
match, how long the fight lasted, and what the world did.
"""
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
import os

out, first, last, *flags = sys.argv[1:]
GODOT = os.environ.get("GODOT", "godot")
SHOWN = ["disarm", "draw", "perk", "unperk", "ricochet", "recall", "hum", "boom", "slash", "stick", "fetch", "parry", "knock", "boop", "whistle", "pop", "rescue", "leap", "punt", "butt", "fizzle", "windup", "punch", "clash", "throw", "clonk", "loot", "dive", "stomp", "thud", "whack", "offer", "answer", "waver", "snub", "beam", "loose", "crash", "rally", "swat", "fuse", "blast", "hand", "rise", "rear", "pounce", "bite"]


def play(seed):
    run = subprocess.run([GODOT, "--headless", "--fixed-fps", "60", "--path", ".", "--script", "lab/scout.gd", "--",
                          f"--seed={seed}", "--seconds=240", "--title=2", *flags], capture_output=True, text=True, timeout=600)
    events = [json.loads(line) for line in run.stdout.splitlines() if line.startswith("{")]
    trouble = [line for line in (run.stdout + run.stderr).splitlines() if "ERROR" in line and "at exit" not in line]
    maps, now = [], None
    for e in events:
        if e["kind"] == "go":
            now = {"map": e["map"], "go": e["frame"] / 60, "night": e["night"], "scores": e["scores"], "decider": max(e["scores"]) >= 3, "kos": [], "worlds": []}
            maps.append(now)
        elif now and e["kind"] == "ko":
            now["kos"].append(round(e["frame"] / 60 - now["go"], 2))
        elif now and e["kind"] == "world":
            now["worlds"].append([e["value"], round(e["frame"] / 60 - now["go"], 2)])
        elif now and e["kind"] == "result":
            now["length"] = round(e["frame"] / 60 - now["go"], 2)
    tally = next((e["tally"] for e in events if e["kind"] == "tally"), {})
    ends = [e["frame"] / 60 for e in events if e["kind"] == "done"]
    return {"seed": seed, "maps": maps, "tally": tally, "events": events, "end": ends[0] if ends else None, "trouble": trouble[:3]}


with ThreadPoolExecutor(4) as pool:
    found = list(pool.map(play, range(int(first), int(last) + 1)))
with open(out, "w", encoding="utf-8") as file:
    json.dump(found, file)
for m in found:
    hows = {}
    for e in m["events"]:
        if e["kind"] == "ko":
            hows[e["how"]] = hows.get(e["how"], 0) + 1
    print(m["seed"], f"{m['end']:.0f} s" if m["end"] else "no end", " ".join(
        f"{'n' if p['night'] else 'd'}{'!' if p['decider'] else ''}{p.get('length', 0):.0f}" + (f"w{len(p['worlds'])}" if p["worlds"] else "") for p in m["maps"]), "|", " ".join(f"{k}{m['tally'][k]}" for k in SHOWN if m["tally"].get(k)), "| ko", *(f"{k}{n}" for k, n in sorted(hows.items())), *m["trouble"])