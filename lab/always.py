"""Golden Sword's music as it would be if the band never got stuck: python lab/always.py"""
from pathlib import Path

path = Path("game/audio/music.gd")
text = path.read_bytes().decode("utf-8")
old = "var stuck := gold and series.job.carrier == null"
assert text.count(old) == 1, text.count(old)
path.write_bytes(text.replace(old, "var stuck := false").encode("utf-8"))
print("the band always plays")
