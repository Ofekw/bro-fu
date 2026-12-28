"""Try another number for a constant, a variable or a line of a table:
python tools/tweak.py fighter.TREAD=420.0 sword.REST=0.4 habits.late=[18,9,0] drive.TIMING=0.12"""
import pathlib
import re
import sys

for change in sys.argv[1:]:
    name, value = change.split("=")
    file, name = name.rsplit(".", 1)
    path = pathlib.Path("game") / (file + ".gd")
    if not path.exists():
        path = pathlib.Path("tests") / (file + ".gd")
    text = path.read_bytes().decode("utf-8")
    # A line of a table keeps the comma at its end.
    text, found = re.subn(r'^((?:\t*const|var|@export var) %s(?: := |: [^=\r\n]+ = )|\t&"%s": )[^\r\n]*?(?=,?\r?$)' % (name, name),
                          lambda m: m[1] + value, text, flags=re.M)
    if found != 1:
        sys.exit("%s: found %d times" % (change, found))
    path.write_bytes(text.encode("utf-8"))
    print(change)