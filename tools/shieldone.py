"""Moments in which some of them have a shield and others don't, and a few in which nobody has: shieldone.py OUT day|night MANY [clutter.py flags]."""
import random, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import clutter

def fits(match, many):
    found = []
    for last in match["states"]:
        looks = [match["states"].get(tick) for tick in range(last - clutter.SPAN, last + 1, clutter.WATCH)]
        if None in looks or len({look["map"] for look in looks}) > 1 or not all(look["live"] for look in looks): continue
        up = [one for one in looks[-1]["fighters"] if one["up"] and one["at"]]
        if len(up) >= 3 and sum(bool(one["shield"]) for one in up) == many: found.append(last)
    return found

if __name__ == "__main__":
    clutter.gear()
    out, light, most, flags = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3]), sys.argv[4:]
    chosen = {"mode": "last", "seats": "pilot,pilot,pilot,pilot", "rules": next((a[8:] for a in flags if a.startswith("--rules=")), ""), "set": "", "seconds": 80, "drive": []}
    with ThreadPoolExecutor(4) as pool: matches = list(pool.map(lambda seed: clutter.play(clutter.HERE.parent, seed, "day", chosen), range(900, 900 + 2 * most)))
    print("moments with that many shields:", {n: sum(len(fits(m, n)) for m in matches) for n in range(4)}, flush=True); picked = []; dice = random.Random(3)
    for match in matches:
        if len(picked) >= most: break
        for n in [(1, 2, 1, 0)[(len(picked) + k) % 4] for k in range(4)]:
            found = fits(match, n)
            if found: picked.append(f"{match['seed']}:{light}:{dice.choice(found)}"); break
    sys.argv = ["clutter.py", "draw", str(out), "--like=" + ",".join(picked), *flags]
    clutter.main()
