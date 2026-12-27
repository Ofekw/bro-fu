"""Puts older versions of some files into this checkout: python lab/swap.py REV FILE ... [--sub=FILE::OLD::NEW ...]

For recordings that differ in nothing but the sound: the newest game with the sounds it used to have. Give bench.py the
commit as well, with --rev=REV somewhere in a command, so that it sends it along."""
import subprocess
import sys
from pathlib import Path

names = [a for a in sys.argv[1:] if not a.startswith("--")]
rev = names[0]
for name in names[1:]:
    Path(name).write_bytes(subprocess.run(["git", "show", f"{rev}:{name}"], check=True, capture_output=True).stdout)
    print(name, "as in", rev)
for sub in (a[6:] for a in sys.argv[1:] if a.startswith("--sub=")):
    name, old, new = sub.split("::")
    text = Path(name).read_text(encoding="utf-8")
    assert text.count(old) >= 1, f"{old} isn't in {name}"
    Path(name).write_text(text.replace(old, new), encoding="utf-8", newline="\n")
    print(name, old, "->", new, text.count(old), "times")