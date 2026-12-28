"""Draws every page of two versions and says which pictures differ: pagetour.py OUT OLD [NEW]. NEW is the working tree if it's left out."""
import subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
import capture, clutter, quiet
clutter.gear()
import numpy as np
from PIL import Image
words = [a.removeprefix("--rev=") for a in sys.argv[1:]]; out = Path(words[0]); old = words[1]; new = words[2] if len(words) > 2 else ""
def rows(tab, count, name):
    keys = ["O", "WAIT:1"] + ["TAB", "WAIT:0.3"] * tab
    for i in range(count):
        keys += ["WAIT:0.5", f"SHOT:{name}{i:02}a", "WAIT:0.7", f"SHOT:{name}{i:02}b", "WAIT:0.9", f"SHOT:{name}{i:02}c", "RIGHT", "WAIT:0.8", f"SHOT:{name}{i:02}d", "WAIT:1", f"SHOT:{name}{i:02}e", "DOWN"]
    return keys
def moves(first, last, name):
    keys = ["H", "WAIT:0.4"] + ["ENTER", "WAIT:0.2"] * first
    for i in range(first, last):
        for k in range(7): keys += ["WAIT:0.55", f"SHOT:{name}{i}{'abcdefg'[k]}"]
        keys += ["ENTER"]
    return keys
def tries(name):
    keys = ["H", "WAIT:1"]
    for i, key in enumerate(["CLICK:640:400", "E", "W", "SPACE", "S", "D", "A", "W", "CLICK:640:400", "CLICK:640:400", "E"]):
        keys += [key, "WAIT:0.12", f"SHOT:{name}{i:02}a", "WAIT:0.35", f"SHOT:{name}{i:02}b", "WAIT:0.7", f"SHOT:{name}{i:02}c", "WAIT:1.2", f"SHOT:{name}{i:02}d"]
    return keys
TOURS = {
    "menus": ["WAIT:3", "SHOT:title", "ENTER", "WAIT:1.5", "SHOT:mode1", "RIGHT", "WAIT:1.4", "SHOT:mode2", "RIGHT", "WAIT:1.6", "SHOT:mode3", "RIGHT", "ENTER", "WAIT:2", "SHOT:fighters", "F", "WAIT:2", "SHOT:joined",
              "V", "WAIT:1", "SHOT:level", "C", "WAIT:1", "SHOT:cpu", "C", "WAIT:1", "T", "WAIT:1", "SHOT:teams", "ENTER", "WAIT:6", "SHOT:fight", "ESCAPE", "WAIT:1", "SHOT:pause", "O", "WAIT:1", "SHOT:pauseset", "TAB", "WAIT:1",
              "SHOT:pausekeys", "ESCAPE", "WAIT:0.5", "H", "WAIT:1", "SHOT:pauseguide", "WAIT:3", "SHOT:pauseguide2", "ESCAPE", "WAIT:0.5"],
    "set0": rows(0, 8, "set0-"), "set1a": rows(1, 7, "set1-"), "set2": rows(2, 9, "set2-"), "set3": rows(3, 3, "set3-"), "set4": rows(4, 8, "set4-"),
    "moves1": moves(0, 4, "move"), "moves2": moves(4, 7, "move"), "tries": tries("try"),
    "end2": ["ENTER", "ENTER", "WAIT:1", "F", "ENTER", "WAIT:5", "WIN:0", "WAIT:1", "SHOT:end2a", "WAIT:2", "SHOT:end2b"],
    "end4": ["ENTER", "RIGHT", "ENTER", "WAIT:1", "F", "C", "C", "C", "ENTER", "WAIT:5", "WIN:1", "WAIT:1", "SHOT:end4a", "WAIT:2", "SHOT:end4b"],
    "gold": ["ENTER", "RIGHT", "RIGHT", "ENTER", "WAIT:1", "F", "C", "C", "ENTER", "WAIT:9", "SHOT:gold1", "WAIT:4", "SHOT:gold2", "WIN:1", "WAIT:1", "SHOT:gold3"],
}
STILL = ["set0", "set1a", "set2", "moves1", "moves2", "tries"]
def draw(project, folder, tour, still):
    folder.mkdir(parents=True, exist_ok=True)
    flags = [f"--out={folder}", "--times=0.1", "--seed=117", f"--name=last-{tour}{'-still' if still else ''}", "--keys=" + ",".join(k.replace("SHOT:", "SHOT:still-") if still else k for k in TOURS[tour])] + (["--still"] if still else [])
    code, text = quiet.godot(["--audio-driver", "Dummy", "--fixed-fps", "60", "--disable-vsync", "--path", str(project), "--script", "shoot_keys.gd", "--", *flags])
    bad = [l for l in text.splitlines() if "ERROR" in l and "Parse error" not in l]
    if code or bad: print(f"{folder.name} {tour}{' still' if still else ''}: code {code}", *bad[:4], sep="\n   ", flush=True)
def project(rev):
    if not rev: return HERE.parent
    p = capture.revision(rev)
    (p / "shoot_keys.gd").write_bytes((HERE.parent / "shoot_keys.gd").read_bytes())
    if not (p / ".godot").exists(): capture.import_assets(p)
    return p
def even(p):
    """Halves fall by chance. Here they fall the same way every time, so pictures can be compared."""
    v = p / "game/ui/victim.gd"; t = v.read_bytes().decode("utf-8"); line = "var _dice := RandomNumberGenerator.new()"
    if line in t: v.write_bytes(t.replace(line, "var _dice := _loaded()\n\n\nstatic func _loaded() -> RandomNumberGenerator:\n\tvar dice := RandomNumberGenerator.new()\n\tdice.seed = 7\n\treturn dice\n\n").encode("utf-8"))
    elif "_loaded" not in t: raise SystemExit("victim.gd has changed")
    return p
if not __import__("os").environ.get("CI"): raise SystemExit("Only on GitHub: it changes victim.gd")
sides = {"old": even(project(old)), "new": even(project(new))}
with ThreadPoolExecutor(4) as pool:
    list(pool.map(lambda job: draw(sides[job[0]], out / job[0], job[1], job[2]), [(side, tour, still) for tour in TOURS for still in ((False, True) if tour in STILL else (False,)) for side in sides]))
names = sorted({p.name for side in sides for p in (out / side).glob("*") if p.suffix in (".jpg", ".png")}); differ = []
for name in names:
    pair = [out / side / name for side in sides]
    if not all(p.exists() for p in pair): differ.append((name, 1.0, "missing in " + ", ".join(p.parent.name for p in pair if not p.exists()))); continue
    a, b = (np.asarray(Image.open(p).convert("RGB"), dtype=np.int16) for p in pair); off = np.abs(a - b).max(axis=2)
    if off.max() > 12:
        y, x = np.nonzero(off > 12); differ.append((name, (off > 12).mean(), f"up to {off.max()}, {x.min()}..{x.max()} x {y.min()}..{y.max()}"))
        Image.fromarray(np.concatenate([a, b], axis=1).astype(np.uint8)).save(out / f"differs-{Path(name).stem}.jpg", quality=85)
print(f"{len(names)} pictures, {len(differ)} differ")
for name, share, where in sorted(differ, key=lambda d: -d[1])[:80]: print(f"  {name}: {100 * share:.2f}% {where}")
for side in sides:
    for p in (out / side).glob("*"):
        if not any(p.stem in d[0] for d in differ) and p.stem not in ("title", "mode1", "set0-00b", "move0c", "end4a"): p.unlink()
