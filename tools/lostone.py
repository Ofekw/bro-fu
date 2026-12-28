"""Moments by day in which this player's sword lies about, sticks or falls, drawn for loose.py: lostone.py OUT day|night PLAYER [clutter.py flags]."""
import random, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import clutter

def fits(match, who):
    found = []
    for last in match["states"]:
        looks = [match["states"].get(tick) for tick in range(last - clutter.SPAN, last + 1, clutter.WATCH)]
        if None in looks or len({look["map"] for look in looks}) > 1 or not all(look["live"] for look in looks): continue
        up = [one for one in looks[-1]["fighters"] if one["up"] and one["at"]]
        whole = [one for one in up if one["player"] != who and all(any(o["player"] == one["player"] and o["up"] and o["at"] for o in look["fighters"]) for look in looks)]
        # The last five looks: without a sword, and it's lying about or falling, wherever it can be seen.
        def gone(look): return any(o["player"] == who and o["up"] and not o["armed"] for o in look["fighters"]) and any(s["player"] == who and not s["hot"] and not s["spare"] and s["at"] for s in look["swords"])
        if len(up) >= 3 and whole and any(one["player"] == who for one in up) and all(gone(look) for look in looks[-5:]): found.append(last)
    return found

if __name__ == "__main__":
    clutter.gear()
    out, light, who, flags = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3]), sys.argv[4:]; many = next((int(a[8:]) for a in flags if a.startswith("--seeds=")), 64); flags = [a for a in flags if not a.startswith("--seeds=")]
    chosen = {"mode": "last", "seats": "pilot,pilot,pilot,pilot", "rules": next((a[8:] for a in flags if a.startswith("--rules=")), ""), "set": "", "seconds": 80, "drive": []}
    with ThreadPoolExecutor(4) as pool: matches = list(pool.map(lambda seed: clutter.play(clutter.HERE.parent, seed, "day", chosen), range(600, 600 + many)))
    picked = []
    for match in matches:
        found = fits(match, who)
        if found: picked.append(f"{match['seed']}:{light}:{random.Random(match['seed']).choice(found)}")
        print(match["seed"], len(found), "moments", flush=True)
    sys.argv = ["clutter.py", "draw", str(out), "--like=" + ",".join(picked[:20]), *flags]
    clutter.main()
