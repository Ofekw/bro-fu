extends "res://tests/swords.gd"

# How long computers stand around in whole matches on real maps, over many seeds.


func _initialize() -> void:
	Bindings.swords = true
	for skill: Rules.Skill in [Rules.Skill.CHILLER, Rules.Skill.TRY_HARD, Rules.Skill.CRACKED]:
		var worst: Array[float] = []
		var walls: Array[float] = []
		var over := 0
		for key: int in range(1, 41):
			var most := _watch(key, skill)
			worst.append(most.x)
			walls.append(most.y)
			over += int(most.x > 3.0 or most.y > 0.6)
		print("TIMES %s %s" % [Rules.SKILL_NAMES[skill], worst])
		worst.sort()
		walls.sort()
		print("SORTED %s stands: middle %.2f, 36th %.2f, most %.2f; walls most %.2f; over the limit %d of 40" % [
			Rules.SKILL_NAMES[skill], worst[20], worst[35], worst[-1], walls[-1], over])
	Bindings.swords = false
	_game = null
	quit()


func _watch(key: int, skill: Rules.Skill) -> Vector2:
	var brains := _company(key, skill)
	var spots: Array[Vector2] = [Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF]
	var steps: Array[Vector2] = [Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF]
	var stands := [0, 0, 0, 0]
	var pushes := [0, 0, 0, 0]
	var notes: Array[String] = ["", "", "", ""]
	var most := Vector2.ZERO
	for tick: int in 2700:
		_think(_game.fighters, brains)
		_ticks(1)
		for body: Fighter in _game.fighters:
			var at := body.center()
			var out := _game.phase != Series.Phase.PLAY or body.hp <= 0
			if out or spots[body.id].distance_to(at) > 24.0:
				var long: float = (tick - stands[body.id]) * STEP
				if long > 2.5:
					print("STOOD %s seed %d P%d for %.2f s until tick %d (%s): %s" % [
						Rules.SKILL_NAMES[skill], key, body.id + 1, long, tick, "out" if out else "moved", notes[body.id]])
				spots[body.id] = at
				stands[body.id] = tick
				notes[body.id] = ""
			if (tick - stands[body.id]) % 40 == 20:
				notes[body.id] += _note(body)
			if out or not body.ground or body.daze > 0.0 or not _game.controls.seats[body.id].move_axis() \
					or steps[body.id].distance_to(at) > 0.5:
				pushes[body.id] = tick
			steps[body.id] = at
			most.x = maxf(most.x, (tick - stands[body.id]) * STEP)
			most.y = maxf(most.y, (tick - pushes[body.id]) * STEP)
	return most


# What somebody is up to: where, whether they have their sword, which way they push, and how far away everybody still alive is.
func _note(body: Fighter) -> String:
	var others: Array[String] = []
	for other: Fighter in _game.fighters:
		if other != body and other.hp > 0:
			var gap := other.center() - body.center()
			others.append("%s%d(%d,%d)" % ["p" if other.side == body.side else "r", other.id + 1, gap.x, gap.y])
	return " [%d,%d sword %s rest %.2f axis %.1f %s| %s]" % [body.center().x, body.center().y,
		"hand" if body.sword.in_hand() else "away", body.sword.rest, _game.controls.seats[body.id].move_axis(),
		"ground " if body.ground else "air ", " ".join(others)]