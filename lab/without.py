"""Runs a suite with one line of the game changed, to show that the suite notices.

    python lab/without.py FILE OLD NEW SUITE

It passes when the suite fails.
"""
import os
import subprocess
import sys
from pathlib import Path

path, old, new, suite = Path(sys.argv[1]), *sys.argv[2:5]
before = path.read_text(encoding="utf-8")
if before.count(old) != 1:
    sys.exit(f"{old!r} is in there {before.count(old)} times")
path.write_text(before.replace(old, new), encoding="utf-8")
try:
    run = subprocess.run([os.environ["GODOT"], "--headless", "--path", ".", "--script", f"tests/{suite}.gd"], capture_output=True, text=True)
finally:
    path.write_text(before, encoding="utf-8")
print("\n".join(line for line in (run.stdout + run.stderr).splitlines() if "ERROR" in line or "slow computer" in line)[:4000])
print("exit code", run.returncode)
sys.exit(0 if run.returncode else 1)