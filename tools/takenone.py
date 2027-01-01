"""Moments right after somebody has taken a prize with somebody else on top of them, drawn for taken.py: takenone.py OUT day|night MANY [--seeds=N] [clutter.py flags]."""
import json, random, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import clutter

NEAR = 64  # As close on the screen as this, in pixels: they overlap, and so do the numbers over their heads.

def fits(match):
    found = []
    for event in match["events"]:
        if event["event"] != "perk" or "target" in event or "player" not in event: continue
        last = -(-(event["frame"] + 8) // clutter.WATCH) * clutter.WATCH
        looks = [match["states"].get(tick) for tick in range(last - clutter.SPAN, last + 1, clutter.WATCH)]
        if None in looks or len({look["map"] for look in looks}) > 1 or not all(look["live"] for look in looks): continue
        end = {one["player"]: one for one in looks[-1]["fighters"] if one["up"] and one["at"]}; who = event["player"]
        if who not in end or len(end) < 3: continue
        def far(o): return min(((ax - bx) ** 2 + (ay - by) ** 2) ** 0.5 for ax, ay in end[who]["at"] for bx, by in end[o]["at"])
        near = [o for o in end if o != who and far(o) <= NEAR]
        # Somebody has to be watching who's in it all the way through and isn't the one who took it.
        eyes = [o for o in end if o != who and all(any(x["player"] == o and x["up"] and x["at"] for x in look["fighters"]) for look in looks)]
        if near and eyes: found.append({"last": last, "who": who, "near": near, "eyes": [o for o in eyes if o not in near] or eyes, "what": event.get("perk")})
    return found

if __name__ == "__main__":
    clutter.gear()
    out, light, most = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3]); flags = sys.argv[4:]; many = next((int(a[8:]) for a in flags if a.startswith("--seeds=")), 40); flags = [a for a in flags if not a.startswith("--seeds=")]
    chosen = {"mode": "last", "seats": "pilot,pilot,pilot,pilot", "rules": next((a[8:] for a in flags if a.startswith("--rules=")), ""), "set": "", "seconds": 80, "drive": []}
    with ThreadPoolExecutor(4) as pool: matches = list(pool.map(lambda seed: clutter.play(clutter.HERE.parent, seed, light, chosen), range(800, 800 + many)))
    picked = {}; found = [(m["seed"], fits(m)) for m in matches]; print("moments:", sum(len(f) for _, f in found), "in", len(found), "matches", flush=True)
    for turn in range(4):  # One of each match first, then a second one, so that there's as much of a mix as possible.
        for seed, some in found:
            if turn < len(some) and len(picked) < most: one = random.Random(seed).sample(some, len(some))[turn]; picked[f"{seed}:{light}:{one['last']}"] = one
    sys.argv = ["clutter.py", "draw", str(out), "--like=" + ",".join(picked), *flags]
    clutter.main()
    (out / "taken.json").write_text(json.dumps(picked), encoding="utf-8")
