"""Every sudden death with the long silence, as it was before the short form: python lab/whole.py"""
from pathlib import Path

path = Path("game/audio/music.gd")
text = path.read_bytes().decode("utf-8")
old = "return not _struck or deciding(_series)"
assert text.count(old) == 1, text.count(old)
path.write_bytes(text.replace(old, "return true").encode("utf-8"))
print("every sudden death gets the long silence")