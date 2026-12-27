"""The same presses in two versions: records matches on both, plays each recording on the other and says where they part.
zz_same.py GODOT OUT SEATS SKILL FROM TO --rev=COMMIT"""
import json
import subprocess
import sys
import tarfile
import io
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

godot, out, seats, skill, first, last, rev = sys.argv[1:]
out = Path(out).resolve()
old = Path("../old").resolve()
driver = Path("tests/drive.gd").resolve()
if not old.exists():
    pack = subprocess.run(["git", "archive", rev.removeprefix("--rev=")], capture_output=True, check=True).stdout
    with tarfile.open(fileobj=io.BytesIO(pack)) as archive:
        archive.extractall(old, filter="data")
    subprocess.run([godot, "--headless", "--path", str(old), "--import"], capture_output=True)


def play(where, seed, *more):
    run = subprocess.run([godot, "--headless", "--path", str(where), "--script", str(driver), "--", "--mode=last", "--seconds=45", "--detail",
                          f"--seats={seats}", f"--seed={seed}", f"--rules=swords:true,skill:{skill}", *more], capture_output=True, text=True, encoding="utf-8", errors="replace")
    lines = [json.loads(line) for line in run.stdout.splitlines() if line.startswith("{")]
    if not lines or lines[-1]["event"] != "summary":
        print(run.stdout[-1500:], run.stderr[-1500:])
    return [line for line in lines if line["event"] not in ("summary", "start")]


def part(a, b):
    """Where the first line is that only one of them has, for what matters: who's cut, what clashes, who's knocked."""
    keep = ("slash", "disarm", "ko", "clash", "parry", "knock", "stick", "throw", "windup", "blade", "recall", "fetch", "go", "result", "dig")
    a = [line for line in a if line["event"] in keep]
    b = [line for line in b if line["event"] in keep]
    for one, two in zip(a, b):
        if one != two:
            return min(one["frame"], two["frame"])
    return None


def both(seed):
    said = []
    tapes = {}
    logs = {}
    for name, where in (("new", Path(".")), ("old", old)):
        tapes[name] = out / f"{name}-{seed}.tape"
        logs[name, name] = play(where, seed, f"--record={tapes[name]}")
    logs["new", "old"] = play(old, seed, f"--replay={tapes['new']}")
    logs["old", "new"] = play(Path("."), seed, f"--replay={tapes['old']}")
    if seed == int(first):
        again = play(Path("."), seed, f"--replay={tapes['new']}")
        said.append({"check": "a recording played on its own version comes out the same", "same": again == logs["new", "new"], "lines": len(again)})
    for name in ("new", "old"):
        here, there = logs[name, "new"], logs[name, "old"]
        at = part(here, there)
        view = lambda log: [{k: v for k, v in line.items() if k not in ("t", "map")} for line in log if at - 45 <= line["frame"] <= at + 50]
        said.append({"seed": seed, "tape": name, "parts": at, "map": next((line["map"] for line in here if at and line["frame"] >= at), None),
                     "new": view(here) if at else [], "old": view(there) if at else []})
    return said


with ThreadPoolExecutor(4) as pool, open(out / "same.jsonl", "w", encoding="utf-8") as file:
    for said in pool.map(both, range(int(first), int(last) + 1)):
        for line in said:
            file.write(json.dumps(line) + "\n")
        print(*[(line.get("seed"), line.get("tape"), line.get("parts"), line.get("same")) for line in said])