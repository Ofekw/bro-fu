extends RefCounted
## One line for every slash: what became of it, and where the one it was meant for was before, during and after.

const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const BEFORE := 12
const AFTER := 30

var styles: PackedStringArray
var _past: Array[Dictionary] = []
var _open: Array[Dictionary] = []


func tick(frame: int, bout: Series) -> void:
	if bout.freeze > 0.0001:
		return
	var now := {}
	for body: Fighter in bout.fighters:
		for rival: Fighter in bout.fighters:
			if rival.side != body.side:
				now[Vector2i(body.id, rival.id)] = _apart(bout, body, rival)
	_past.append(now)
	if _past.size() > BEFORE + 1:
		_past.pop_front()
	for slash: Dictionary in _open.duplicate():
		var body: Fighter = slash.body
		if slash.from == frame:
			continue
		slash.age += 1
		for id: int in slash.tracks:
			slash.tracks[id].append(now[Vector2i(body.id, id)])
		if slash.end == "" and slash.age <= 18:
			if body.hp <= 0:
				slash.end = "died"
			elif not body.sword.in_hand():
				slash.end = "lost it"
			elif body.dash > 0.0:
				slash.end = "own dash"
			elif body.daze > 0.0:
				slash.end = "knocked"
			elif body.sword.state != Sword.State.SLASH:
				slash.end = "over"
			slash.ended = slash.age
			slash.mine.append([roundi(body.velocity.x), roundi(body.velocity.y)])
		if body.slashing() and body.sword.age >= Sword.LANDS:
			slash.live.append(slash.age)
		if slash.age <= 11:
			for id: int in slash.tracks:
				if body.sword.has_cut(id) and id not in slash.marked and body.sword.state == Sword.State.SLASH:
					slash.marked.append(id)
		if slash.age > AFTER or bout.phase != Series.Phase.PLAY:
			_tell(slash)
			_open.erase(slash)


# The nearest bit of them, whether there's rock in between, and what they're up to.
func _apart(bout: Series, body: Fighter, rival: Fighter) -> Array:
	var bit: Vector2 = body.callv(&"_nearest_bit", [rival.center(), body._spine()] if body.get_method_argument_count(&"_nearest_bit") > 1 else [rival.center()])
	var wall := bit.length() < 200.0 and bout.arena.shot_cover(body.center(), bit, 0.0, false, false, body.hand_level()).fraction <= 1
	return [roundi(bit.x), roundi(bit.y), int(wall), int(rival.dash > 0.0), int(rival.protection > 0.0 or rival.entry > 0.0), int(rival.hp > 0),
		int(rival.sword.in_hand()), int(rival.daze > 0.0), roundi(rival.velocity.x), roundi(rival.velocity.y)]


func note(frame: int, bout: Series, kind: StringName, actor: int, target: int, data: int) -> void:
	match kind:
		&"slash":
			var body := bout.fighters[bout.players.find(actor)]
			var tracks := {}
			for rival: Fighter in bout.fighters:
				if rival.side == body.side or rival.hp <= 0:
					continue
				var track: Array = []
				for past: Dictionary in _past:
					track.append(past[Vector2i(body.id, rival.id)])
				track.append(_apart(bout, body, rival))
				tracks[rival.id] = track
			_open.append({"body": body, "from": frame, "age": 0, "tracks": tracks, "live": [], "marked": [], "map": bout.map,
				"swing": body.swing, "reach": body.sword.reach, "arc": body.sword.arc, "ground": body.ground != null,
				"step": body._cast_step != Vector2.ZERO, "velocity": body.velocity, "sudden": bout.elapsed >= bout.sudden,
				"lead": _past.size(), "outcome": "nothing", "lies": bout.arena.lies, "end": "", "ended": 0, "mine": []})
		&"disarm":
			if data == 0:
				_became(actor, "hit")
		&"ko":
			if bout.how == &"slash":
				_became(actor, "hit")
		&"absorb":
			_became(target, "shield")
		&"clash":
			if data == 1:
				_became(actor, "clash")
				_became(target, "clash")
			elif data == 2:
				_became(actor, "parry")
		&"parry":
			_became(actor, "parry")
		&"dig":
			_became(actor, "rock")


func _became(id: int, what: String) -> void:
	for slash: Dictionary in _open:
		if slash.body.id == id and slash.age <= 11 and (slash.outcome == "nothing" or (slash.outcome == "rock" and what != "rock")):
			slash.outcome = what


func _tell(slash: Dictionary) -> void:
	var body: Fighter = slash.body
	print(JSON.stringify({"event": "swing", "player": body.id + 1, "style": styles[body.id], "from": slash.from, "map": slash.map,
		"outcome": slash.outcome, "marked": slash.marked, "live": slash.live, "lead": slash.lead,
		"swing": [snappedf(slash.swing.x, 0.001), snappedf(slash.swing.y, 0.001)], "reach": slash.reach, "arc": snappedf(slash.arc, 0.001),
		"ground": slash.ground, "step": slash.step, "v": [roundi(slash.velocity.x), roundi(slash.velocity.y)], "sudden": slash.sudden,
		"lies": slash.lies, "end": slash.end, "ended": slash.ended, "mine": slash.mine, "tracks": slash.tracks}))
