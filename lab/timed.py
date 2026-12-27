"""Writes a copy of tests/sound.gd that says how long each of its tests takes: lab/timed_sound.gd."""
import io
import re

source = io.open("tests/sound.gd", encoding="utf-8", newline="").read().replace("\r\n", "\n")
start = source.index("func _run() -> void:\n")
end = source.index("\nfunc ", start + 10)
run = source[start:end]
run = run.replace("\tvar errors := Errors.new()\n", "\tvar errors := Errors.new()\n\tvar before := Time.get_ticks_msec()\n", 1)
run = re.sub(r"^\t(_\w+)\(\)\n", r'''\t\1()
\tprint("%7.1f s  \1" % ((Time.get_ticks_msec() - before) / 1000.0))
\tbefore = Time.get_ticks_msec()
''', run, flags=re.M)
source = source[:start] + run + source[end:]
# Each match on its own, with how many ticks it took and how much of that was the sound's.
source = source.replace("\tfor tick: int in LONGEST:\n\t\tif game.phase == Series.Phase.PLAY:\n",
    "\tvar began := Time.get_ticks_usec()\n\tvar spent := [0, 0, 0, 0]\n\tfor tick: int in LONGEST:\n\t\tspent[3] = tick\n\t\tvar t0 := Time.get_ticks_usec()\n\t\tif game.phase == Series.Phase.PLAY:\n", 1)
assert "spent[3]" in source
source = source.replace("\t\tgame.step(STEP)\n\t\tinputs.end_tick()\n\t\tif sound:\n\t\t\tsound.tick(STEP, game)\n\t\tif game.phase == Series.Phase.DONE:\n\t\t\tbreak\n",
    "\t\tvar t1 := Time.get_ticks_usec()\n\t\tgame.step(STEP)\n\t\tinputs.end_tick()\n\t\tvar t2 := Time.get_ticks_usec()\n\t\tif sound:\n\t\t\tsound.tick(STEP, game)\n\t\tspent[0] += t1 - t0\n\t\tspent[1] += t2 - t1\n\t\tspent[2] += Time.get_ticks_usec() - t2\n\t\tif game.phase == Series.Phase.DONE:\n\t\t\tbreak\n"
    "\tprint(\"%7.1f s  match %s heard=%s swords=%s: %d ticks, %d maps, computers %.1f s, rules %.1f s, sound %.1f s\" % [(Time.get_ticks_usec() - began) / 1e6, Series.MODE_NAMES[mode], heard, swords, spent[3], game.map, spent[0] / 1e6, spent[1] / 1e6, spent[2] / 1e6])\n", 1)
assert "computers %.1f s" in source
io.open("lab/timed_sound.gd", "w", encoding="utf-8", newline="\n").write(source)
print("ok")