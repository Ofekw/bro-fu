"""Runs suites with one line of the game changed at a time, each in a copy of its own, to show that they notice.

    python lab/withouts.py CHANGES.json [OUT]

CHANGES.json is a list of {"name", "file", "old", "new", "suite"}, or "script" with a path of its own instead
of "suite". It passes when every suite fails.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
changes = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
top = Path(tempfile.mkdtemp())


def attempt(change):
    home = top / change["name"]
    copy = home / "game"
    shutil.copytree(GAME, copy, ignore=shutil.ignore_patterns(".git", "OUT"))
    path = copy / change["file"]
    before = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    if before.count(change["old"]) != 1:
        return change["name"], None, f"{change['old']!r} is in there {before.count(change['old'])} times"
    path.write_text(before.replace(change["old"], change["new"]), encoding="utf-8")
    env = dict(os.environ, HOME=str(home), XDG_DATA_HOME=str(home / "data"), XDG_CONFIG_HOME=str(home / "config"))
    try:
        run = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", str(copy), "--script", change.get("script") or f"tests/{change['suite']}.gd"],
                             capture_output=True, text=True, env=env, timeout=900)
    except subprocess.TimeoutExpired:
        return change["name"], None, "took too long"
    lines = [line for line in (run.stdout + run.stderr).splitlines() if "ERROR" in line or "Parse" in line]
    return change["name"], run.returncode, "\n    ".join(lines[:4])


with ThreadPoolExecutor(4) as pool:
    results = list(pool.map(attempt, changes))
for name, code, said in results:
    print(f"{name}: {'NOTICED' if code else 'NOT NOTICED' if code == 0 else 'BROKEN'}\n    {said}")
sys.exit(0 if all(code for _, code, _ in results) else 1)