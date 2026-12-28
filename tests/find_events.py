"""Lists where something happens in many matches, so the clear ones can be filmed with capture.py:
python tests/find_events.py OUT stomp 100-130 RULES [drive.gd flags]"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import capture

out, kind, seeds, rules, *flags = sys.argv[1:]
Path(out).mkdir(parents=True, exist_ok=True)
first, last = map(int, seeds.split("-"))
lines = []
for seed in range(first, last + 1):
    try:
        events = capture.drive(ROOT, [f"--seed={seed}", "--mode=last", "--seats=cpu,cpu,cpu,cpu", f"--rules={rules}", *flags])
    except Exception as problem:
        print(seed, str(problem)[:200], flush=True)
        continue
    n = 0
    for e in events[1:-1]:
        if e["event"] != kind:
            continue
        n += 1
        near = [f"{o['event']}{o['frame'] - e['frame']:+d}" for o in events[1:-1]
                if o is not e and o["event"] in ("ko", "round", "result", "go", "stomp") and -90 <= o["frame"] - e["frame"] <= 60]
        rest = {k: v for k, v in e.items() if k not in ("event", "frame")}
        lines.append(f"seed {seed} {kind}:{n} frame {e['frame']} near: {' '.join(near)} | {str(rest)[:260]}")
    print(seed, n, flush=True)
Path(out, "found.txt").write_text("\n".join(lines))
print("\n".join(lines))