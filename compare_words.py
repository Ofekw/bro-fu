"""Compares places for the word about a turn over many fights. Never committed.

python compare_words.py FROM TO [drive.gd flags]
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

first, last, *more = sys.argv[1:]


def play(seed):
    done = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", ".", "--script", "measure_words.gd", "--",
                           f"--seed={seed}", "--mode=last", "--seats=cpu,cpu,cpu,cpu", "--set=stage_3d:true", "--seconds=150", *more],
                          capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=1500)
    for line in done.stdout.splitlines():
        if line.startswith("{") and '"words"' in line:
            return seed, json.loads(line)["done"], done.stderr[-600:]
    return seed, [], done.stdout[-600:] + done.stderr[-2500:]


def mean(values):
    values = list(values)
    return sum(values) / len(values) if values else 0.0


found = []
with ThreadPoolExecutor(4) as pool:
    for seed, words, said in pool.map(play, range(int(first), int(last) + 1)):
        if not words:
            print("NOTHING", seed, said, flush=True)
        for one in words:
            one["seed"] = seed
            found.append(one)

whole = [one for one in found if one["ticks"] >= 45]
print(f"{len(found)} warnings, {len(whole)} seen to the end")
for effect in ("SWING", "ROLL", "TILT", "all"):
    seen = [one for one in whole if effect in (one["effect"], "all")]
    if not seen:
        continue
    print(f"\n{effect}: {len(seen)} warnings")
    for plan in seen[0]["plans"]:
        rows = [one["plans"][plan] for one in seen]
        ticks = [one["ticks"] for one in seen]
        print(f"  {plan:22} hides somebody {100 * mean(r[0] / t for r, t in zip(rows, ticks)):5.1f} % of the time, almost wholly {100 * mean(r[1] / t for r, t in zip(rows, ticks)):5.1f} %, near {100 * mean(r[2] / t for r, t in zip(rows, ticks)):5.1f} %;"
              f" warnings that hide somebody for over 0.2 s {100 * mean(r[0] > 12 for r in rows):4.0f} %; moves {mean(r[3] for r in rows):.2f}, {mean(r[4] for r in rows):.0f} px")
        if plan == "built" and effect == "SWING":
            slid = sorted(r[7] for r in rows)
            print(f"  slides {mean(slid):.0f} px, a tenth of them under {slid[len(slid) // 10]}, half under {slid[len(slid) // 2]}; under 100 px {100 * mean(s < 100 for s in slid):.0f} %, under 200 px {100 * mean(s < 200 for s in slid):.0f} %, under 300 px {100 * mean(s < 300 for s in slid):.0f} %")
            for one in seen:
                r = one["plans"][plan]
                if r[7] < 200 or r[0] > 6:
                    print(f"    seed {one['seed']} tick {one['frame']}: slides {r[7]} px, hides somebody for {r[0]} ticks, ends up at {r[5]}, makes way {r[3]} times")
print()
for plan in list(whole[0]["plans"])[:3]:
    worst = sorted(whole, key=lambda one: -one["plans"][plan][0])[:6]
    print(plan, "worst:", ", ".join(f"seed {one['seed']} tick {one['frame']} {one['effect']} {one['plans'][plan][0]}" for one in worst))