"""Not for main: makes one mistake at a time in the game and sees whether the checks notice it."""
import os
import subprocess
import sys

MISTAKES = [
    ("none", None, "", "", "_slides_along,_which_way,_makes_way,_over_their_heads,_turn_ahead,_falls_over,_under_their_feet"),
    ("the other way", "game/ui/herald.gd", "if _arena.turn else _arena.way", "if _arena.turn else -_arena.way", "_which_way"),
    ("sign at the wrong end", "game/ui/herald.gd", "if _icon and _way <= 0:", "if _icon and _way >= 0:", "_which_way"),
    ("roll tips the wrong way", "game/ui/herald.gd", "Basis(Vector3.BACK, -PI * 0.5 * _way", "Basis(Vector3.BACK, PI * 0.5 * _way", "_which_way"),
    ("door turns the wrong way", "game/ui/herald.gd", "(view + spot.x * sin(over) * _way)", "(view - spot.x * sin(over) * _way)", "_which_way"),
    ("word tips the wrong way", "game/ui/herald.gd", "spot.rotated(-over * _way)", "spot.rotated(over * _way)", "_which_way"),
    ("word off the screen", "game/ui/herald.gd", "Rect2(96, 610, 1088, 64)", "Rect2(96, 640, 1088, 64)", "_which_way"),
    ("a robot's height", "game/ui/marks.gd", "const BRO := 62.0", "const BRO := 46.0", "_over_their_heads"),
    ("no room for the empty hand", "game/ui/marks.gd", "const ROBBED := 0.6", "const ROBBED := 0.0", "_over_their_heads"),
    ("stays up", "game/ui/marks.gd", "const ROBBED := 0.6", "const ROBBED := 6.0", "_over_their_heads"),
    ("word falls towards us", "game/ui/herald.gd", "var away := spot.y * sin(over)", "var away := -spot.y * sin(over)", "_falls_over"),
    ("nothing below its foot", "game/ui/herald.gd", "const DEEP := 22.0", "const DEEP := 4.0", "_falls_over"),
    ("word stands still", "game/ui/herald.gd", "(cosh(FALLS * _told) - 1.0)", "(cosh(FALLS) - 1.0)", "_falls_over"),
    ("falls evenly", "game/ui/herald.gd", "(cosh(FALLS * _told) - 1.0) / (cosh(FALLS) - 1.0)", "_told", "_falls_over"),
    ("small sign", "game/ui/herald.gd", "const POINTS := 1.6", "const POINTS := 1.0", "_which_way"),
    ("only one picture", "game/ui/herald.gd", "* (PAGES - 1)), 0, PAGES - 1)", "* (PAGES - 1)), 0, 0)", "_falls_over"),
    ("cut too late", "game/ui/herald.gd", "			for page: int in PAGES:", "			for page: int in 1:", "_falls_over"),
    ("grows out of nothing", "game/ui/herald.gd", "middle.y += RISES * (1.0 - eased)", "size *= eased", "_makes_way"),
    ("slides across", "game/ui/marks.gd", "not mark.placed or swaps or", "not mark.placed or", "_under_their_feet"),
    ("to and fro", "game/ui/marks.gd", "var whole := mark.half / _popped(mark)", "var whole := mark.half", "_under_their_feet"),
    ("word in the fight", "game/ui/herald.gd", "		room = EDGE.grow_side(SIDE_TOP, shape.size.y - EDGE.size.y)", "		room = ROOM", "_which_way"),
    ("doesn't make way", "game/ui/herald.gd", "_told < LATEST and _in_front(_place)", "_told < LATEST and false", "_makes_way"),
    ("jumps out of the way", "game/ui/herald.gd", "		_glides = 0.0", "		_glides = GLIDES", "_makes_way"),
    ("glides with motion off", "game/ui/herald.gd", "_place if still or _glides >= GLIDES else _was.lerp(", "_place if _glides >= GLIDES else _was.lerp(", "_makes_way"),
    ("slides the wrong way", "game/ui/herald.gd", "_slides = SLIDES * _way if", "_slides = -SLIDES * _way if", "_slides_along"),
    ("hardly slides", "game/ui/herald.gd", "const SLIDES := 420.0", "const SLIDES := 120.0", "_slides_along"),
    ("slides with motion off", "game/ui/herald.gd", "and _series.rules.swords and not still else 0.0", "and _series.rules.swords else 0.0", "_slides_along"),
    ("starts slowly", "game/ui/herald.gd", "_place.x += speed * _pace * dt", "_place.x += speed * _pace * dt * 2.0 * _told", "_slides_along"),
    ("goes back", "game/ui/herald.gd", "	elif from.is_finite() and _effect == World.SWING:", "	elif false:", "_slides_along"),
    ("slides on", "game/ui/herald.gd", "front < EDGE.end.x and not _in_front(ahead)", "front < EDGE.end.x", "_slides_along"),
    ("slides off the edge", "game/ui/herald.gd", "front > EDGE.position.x and front < EDGE.end.x and ", "", "_slides_along"),
    ("stops for good", "game/ui/herald.gd", "_pace = move_toward(_pace, float(free), dt / STOPS)", "_pace = move_toward(_pace, float(free), dt / STOPS)\n	if not free:\n		_slides = 0.0", "_slides_along"),
    ("forgets how it turns", "game/ui/herald.gd", "	var over := _over()\n	var size := _tall / 100.0\n	for cut", "	var over := 0.0\n	var size := _tall / 100.0\n	for cut", "_slides_along"),
    ("stops too late", "game/ui/herald.gd", "var ahead := _place + Vector2(speed * AHEAD, 0)", "var ahead := _place", "_slides_along"),
    ("minds nobody", "game/ui/herald.gd", "	var others := _others()", "	var others: Array[Rect2] = []", "_slides_along"),
    ("ring in the score", "game/ui/board.gd", "if series.rules.swords:", "if false:", "_turn_ahead"),
    ("sign in the score", "game/ui/board.gd", "_way = series.arena.way", "_way = 1", "_turn_ahead"),
    ("arrows and ledges", "game/field.gd", "if not series.rules.swords:", "if true:", "_turn_ahead"),
    ("no skull", "game/ui/marks.gd", "else Marker.Holds.DOOM if doomed and not mark.exposed", "else Marker.Holds.NOTHING if doomed and not mark.exposed", "_one_hit"),
    ("skull folds away", "game/ui/marker.gd", " or holds == Holds.DOOM", "", "_one_hit"),
    ("markers stay small", "game/ui/marks.gd", "_marks[body.id].news = TOLLS", "pass", "_one_hit"),
    ("no news with a sword", "game/ui/marks.gd", "		if not doomed:\n", "		if true:\n", "_one_hit"),
    ("markers stay big", "game/ui/marks.gd", "const TOLLS := 1.3", "const TOLLS := 5.0", "_one_hit"),
    ("skull before the bell", "game/ui/marks.gd", "and series.elapsed >= series.sudden", "and series.elapsed >= 0.0", "_one_hit"),
    ("skull after the round", "game/ui/marks.gd", "not series.timed and series.phase == Series.Phase.PLAY \\\n", "not series.timed \\\n", "_one_hit"),
    ("skull hides the fist", "game/ui/marks.gd", "DOOM if doomed and not mark.exposed", "DOOM if doomed", "_one_hit"),
    ("skull where every cut kills", "game/ui/marks.gd", "series.rules.swords and series.rules.disarms and not series.timed", "series.rules.swords and not series.timed", "_one_hit"),
    ("bigger where every cut kills", "game/ui/marks.gd", "&\"sudden\" when series.rules.disarms:", "&\"sudden\":", "_one_hit"),
    ("no big word", "game/ui/herald.gd", "_announce(ONE_HIT, -1, at)", "pass", "_one_hit"),
    ("word stays", "game/ui/herald.gd", "const TOLLS := 1.3", "const TOLLS := 5.0", "_one_hit"),
    ("word where every cut kills", "game/ui/herald.gd", "&\"sudden\" when _series.rules.disarms:", "&\"sudden\":", "_one_hit"),
    ("word without a skull", "game/ui/herald.gd", "	var pen := 0.0\n", "	var pen := 0.0\n	_icon = \"\" if effect == ONE_HIT else _icon\n", "_one_hit"),
    ("small skull", "game/ui/herald.gd", "if (_way or effect == ONE_HIT) and", "if _way and", "_one_hit"),
    ("said twice", "game/ui/board.gd", "if not series.rules.swords or not series.rules.disarms:", "if true:", "_one_hit"),
    ("never said", "game/ui/board.gd", "if not series.rules.swords or not series.rules.disarms:", "if false:", "_one_hit"),
]
# Only the mistakes in this file, and only these checks for the pass without a mistake.
WANTED = sys.argv[1] if len(sys.argv) > 1 else ""
CHECKS = sys.argv[2] if len(sys.argv) > 2 else ""

for name, path, old, new, checks in MISTAKES:
    if path and (WANTED not in path or (CHECKS and checks not in CHECKS.split(","))):
        continue
    if not path and CHECKS:
        checks = CHECKS
    if path:
        with open(path, encoding="utf-8", newline="") as file:
            text = file.read()
        if "\r\n" in text:
            old, new = old.replace("\n", "\r\n"), new.replace("\n", "\r\n")
        assert old in text, f"{name}: \"{old}\" isn't in {path}"
        with open(path, "w", encoding="utf-8", newline="") as file:
            file.write(text.replace(old, new))
    done = subprocess.run([os.environ.get("GODOT", "godot"), "--audio-driver", "Dummy", "--path", ".", "--script", "try_checks.gd", "--",
                           "--out=wrong-pictures", f"--checks={checks}"], capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
    print(f"=== {name}: {'noticed' if done.returncode else 'passes'}")
    for line in (done.stdout + done.stderr).splitlines():
        if "failed" in line or "should" in line or "SCRIPT ERROR" in line or "Parse Error" in line:
            print("   ", line.strip()[:260])
    if path:
        with open(path, "w", encoding="utf-8", newline="") as file:
            file.write(text)
