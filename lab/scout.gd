extends "res://tests/record.gd"
# Plays the match a recording would, without a window, and says what each map was like.

const WANTED := [&"sudden", &"boing", &"warning", &"omen", &"bang", &"turned", &"disarm", &"draw", &"perk", &"unperk", &"ricochet", &"recall", &"hum", &"boom", &"slash", &"throw", &"fetch", &"parry", &"knock", &"boop", &"go", &"ko", &"result", &"done", &"world", &"map", &"rescue", &"fizzle", &"windup", &"punch", &"clash", &"clonk", &"loot", &"stomp", &"thud", &"leap", &"punt", &"butt", &"whack", &"offer", &"answer", &"waver", &"snub", &"beam", &"split", &"loose", &"crash", &"rally", &"swat", &"gong", &"pickup", &"fuse", &"blast", &"hand", &"rise", &"rear", &"pounce", &"bite", &"pop"]
var tally := {}


func _event(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
	tally[kind] = tally.get(kind, 0) + 1
	if kind in WANTED:
		print(JSON.stringify({"kind":kind, "frame":Engine.get_process_frames(), "actor":actor, "target":target, "value":value,
			"how":game.series.how if kind == &"ko" else &"", "map":game.series.map, "night":game.series.arena.night, "scores":game.series.scores}))
	if kind == &"done":
		print(JSON.stringify({"kind":"tally", "tally":tally}))
		quit.call_deferred()
