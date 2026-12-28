"""Moments in which somebody's beam is thinner or out, for a judge: spentone.py OUT day|night MANY [clutter.py flags]. As many with one that's out as with one that has a single slash left, two left, and with nothing special at all."""
import random, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import clutter

def fits(match, left):
    found = []
    for last in match["states"]:
        looks = [match["states"].get(tick) for tick in range(last - clutter.SPAN, last + 1, clutter.WATCH)]
        if None in looks or len({look["map"] for look in looks}) > 1 or not all(look["live"] for look in looks): continue
        up = [one for one in looks[-1]["fighters"] if one["up"] and one["at"]]; armed = [one.get("left") for one in up if one["armed"] and not one["golden"]]
        # Somebody to compare with has to be there.
        if len(up) >= 3 and len(armed) >= 2 and left in armed and any(o != left for o in armed) and all(o is not None for o in armed): found.append(last)
    return found

if __name__ == "__main__":
    clutter.gear()
    out, light, many, flags = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3]), sys.argv[4:]
    chosen = {"mode": "last", "seats": "pilot,pilot,pilot,pilot", "rules": next((a[8:] for a in flags if a.startswith("--rules=")), ""), "set": "", "seconds": 80, "drive": []}
    with ThreadPoolExecutor(4) as pool: matches = list(pool.map(lambda seed: clutter.play(clutter.HERE.parent, seed, "day", chosen), range(740, 740 + 3 * many)))
    picked = []; dice = random.Random(7)
    counts = {left: sum(len(fits(m, left)) for m in matches) for left in (0, 1, 2, 3)}; print("moments with somebody who has that many left:", counts, flush=True)
    for i, match in enumerate(matches):
        if len(picked) >= many: break
        for left in [(0, 1)[(len(picked) + k) % 2] for k in range(2)]:
            found = fits(match, left)
            if found: picked.append(f"{match['seed']}:{light}:{dice.choice(found)}"); break
    print(picked, flush=True)
    sys.argv = ["clutter.py", "draw", str(out), "--like=" + ",".join(picked), *flags]
    clutter.main()
