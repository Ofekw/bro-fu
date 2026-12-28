"""The couch test at the moments when the canyon lands on its back, instead of at the busiest ones.

    python tools/landings.py gate OUT --rules=tilt:3 --moments=16

Everything else is the same as in clutter.py. The six pictures are 45, 27 and 9 ticks before the landing and 9, 27 and 45 after.
"""
import sys
from concurrent.futures import ThreadPoolExecutor

import clutter

AFTER = 45


def landings(project, arguments, chosen):
    lights, seeds = arguments.light.split(","), [int(seed) for seed in arguments.seeds.split(",")]
    with ThreadPoolExecutor(4) as pool:
        matches = list(pool.map(lambda seed: clutter.play(project, seed, lights[0], chosen), seeds))
    found = []
    for match in matches:
        for event in match["events"]:
            if event["event"] != "bang" or event.get("world") != "TILT WORLD":
                continue
            last = -(-(event["frame"] + AFTER) // clutter.WATCH) * clutter.WATCH
            looks = [match["states"].get(tick) for tick in range(last - clutter.SPAN, last + 1, clutter.WATCH)]
            if None in looks or len({look["map"] for look in looks}) > 1:
                continue
            standing = min(sum(one["up"] for one in look["fighters"]) for look in looks)
            print(f"seed {match['seed']}: lands at {event['frame']}, {standing} standing", flush=True)
            found.append((standing, last, match["seed"]))
            break
    # Those with the most people in them first.
    found.sort(key=lambda one: -one[0])
    return [(*moment, lights[i % len(lights)]) for i, moment in enumerate(found)][:arguments.moments]


clutter.choose = landings
try:
    clutter.main()
except clutter.Problem as problem:
    sys.exit(f"error: {problem}")
