import os, subprocess, sys, json
from concurrent.futures import ThreadPoolExecutor
def run(seed):
    r = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", ".", "--script", "tests/spot.gd", "--", f"--seed={seed}", "--mode=last", "--seats=pilot,pilot,pilot,pilot", "--seconds=80", "--detail"], capture_output=True, text=True)
    l = [json.loads(x) for x in r.stdout.splitlines() if x.startswith("{")]; return [x["off"] for x in l if "off" in x], sum(x.get("event") == "ko" for x in l)
with ThreadPoolExecutor(4) as pool: all = list(pool.map(run, range(1, 25)))
offs = sorted(o for a, _ in all for o in a); kos = sum(k for _, k in all); print("matches", len(all), "knockouts", kos, "swords drawn beside their place after a cut", len(offs))
if offs: print("median", offs[len(offs) // 2], "a tenth is over", offs[int(len(offs) * 0.9)], "most", offs[-1], "over 8 px", sum(o > 8 for o in offs), "over 16 px", sum(o > 16 for o in offs))
