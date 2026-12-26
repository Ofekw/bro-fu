extends "res://tests/record.gd"
# Plays a match without a window and says everything that happened in it, apart from what happens all the time.

const DULL := [&"cast", &"volley", &"jump", &"flip", &"land", &"kick", &"dash", &"dig", &"plough", &"knock", &"miss", &"cover", &"bounce", &"burst", &"comeback", &"unlink", &"empty", &"ammo", &"hop", &"grind"]
var tally := {}


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	tally[kind] = tally.get(kind, 0) + 1
	if kind not in DULL:
		var spot := game.series.arena.on_screen(at)
		print(JSON.stringify({"kind":kind, "frame":Engine.get_process_frames(), "actor":actor, "target":target, "value":value, "at":[roundi(spot.x), roundi(spot.y)],
			"how":game.series.how if kind == &"ko" else &"", "map":game.series.map, "night":game.series.arena.night, "scores":game.series.scores,
			"rolls":game.series.arena.rollers.size()}))
	if kind == &"done":
		print(JSON.stringify({"kind":"tally", "tally":tally}))
		quit.call_deferred()