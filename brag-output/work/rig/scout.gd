extends "res://tests/drive.gd"
## Plays matches without drawing them and writes down, for everything that could be a shot, what it would look like: who, how, how
## fast, how close together, on what kind of map, by day or by night, standing, turned or lying.

const Canyon = preload("res://game/canyon.gd")
const KINDS := [&"go", &"ko", &"stomp", &"clash", &"parry", &"disarm", &"recall", &"throw", &"world", &"bang", &"turned", &"omen", &"absorb", &"perk",
	&"boom", &"fall", &"crash", &"split", &"tumble", &"result", &"knock", &"sudden", &"fetch", &"stick", &"hook", &"unhook", &"ricochet", &"slash", &"warp", &"flip", &"land", &"kick", &"dash"]
const SHAPES := ["mesa", "cut", "arch", "pillars", "isles", "cavern"]

var _went := {}


func _event(kind: StringName, actor: int, target: int, at: Vector2, data: int) -> void:
	totals[kind] = totals.get(kind, 0) + 1
	if kind not in KINDS:
		return
	var bout := game.series
	var arena := bout.arena
	if kind == &"go":
		map_start = frame
	var line := {"e":kind, "f":frame, "m":bout.map, "in":frame - map_start}
	if actor >= 0:
		line.a = actor + 1
	if target >= 0:
		line.t = target + 1
	line.xy = [roundi(at.x), roundi(at.y)]
	if data:
		line.d = data
	if kind == &"go":
		line.seed = arena.map_seed
		line.shape = int(arena.shape)
		line.night = arena.night
		line.lies = arena.lies
	if kind == &"recall":
		_went[actor] = frame
	if kind in [&"ko", &"stomp", &"clash", &"parry"]:
		line.how = str(bout.how)
		line.world = int(arena.world)
		line.lies = arena.lies
		line.down = arena.down
		line.who = []
		for body: Fighter in bout.fighters:
			line.who.append([body.id + 1, int(body.hp > 0), roundi(body.center().x), roundi(body.center().y), roundi(body.velocity.x), roundi(body.velocity.y),
				int(body.ground != null), body.facing, int(body.sword.in_hand()), snappedf(body.dash, 0.01), roundi(body.height)])
		if kind == &"ko" and bout.how == &"sword":
			for sword: Object in bout.swords:
				if sword.by == actor and sword.has_cut(target):
					line.sword = [roundi(sword.velocity.x), roundi(sword.velocity.y), sword.returns, int(sword.state), snappedf(sword.age, 0.01)]
			line.called = frame - _went.get(actor, -1000)
	print(JSON.stringify(line))
