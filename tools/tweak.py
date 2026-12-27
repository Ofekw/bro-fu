"""Try another number for a constant or a variable: python tools/tweak.py fighter.TREAD=420.0 sword.REST=0.4"""
import pathlib
import re
import sys

for change in sys.argv[1:]:
    name, value = change.split("=")
    file, name = name.rsplit(".", 1)
    path = pathlib.Path("game") / (file + ".gd")
    text = path.read_bytes().decode("utf-8")
    text, found = re.subn(r"^((?:const|var|@export var) %s := )[^\r\n]*" % name, lambda m: m[1] + value, text, flags=re.M)
    if found != 1:
        sys.exit("%s: found %d times" % (change, found))
    path.write_bytes(text.encode("utf-8"))
    print(change)