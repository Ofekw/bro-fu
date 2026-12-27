"""Changes numbers in game/sound.gd before a recording: python lab/tweak.py NEWER=6.0 AWE=0.3 slash=-12.0

A name in capitals is a constant, any other a cue's level in MIX. It stops if it can't find one."""
import re
import sys
from pathlib import Path

path = Path(__file__).resolve().parents[1] / "game" / "sound.gd"
text = path.read_bytes().decode("utf-8")
for change in sys.argv[1:]:
    name, value = change.split("=", 1)
    if name.isupper():
        text, n = re.subn(rf"(?m)^(const {name}\b[^=]*= )[-\d.]+", lambda hit: hit[1] + value, text)
    else:
        text, n = re.subn(rf'(?m)^(\t&"{name}": \[&"\w+", )[-\d.]+', lambda hit: hit[1] + value, text)
    if n != 1:
        sys.exit(f"{name} is in there {n} times")
    print(f"{name} is {value}")
path.write_bytes(text.encode("utf-8"))