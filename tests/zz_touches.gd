extends RefCounted
## What everybody can see of a hit against what the rules say about it. For every slash and every sword in the air: how far its
## light goes into the figure of a rival, picture by picture, and what the rules made of it.

const Actors = preload("res://game/view/actors.gd")
const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Perks = preload("res://game/perks.gd")
const Physique = preload("res://game/view/crew/physique.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Relief = preload("res://game/relief.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const STEP := 1.0 / 60.0
# Nobody further away than this gets touched.
const NEAR := 150.0
# How many pictures after the press a slash is still looked at: it's over after 9, and what it leaves fades by 15.
const LASTS := 18
# Where the light of a sword in the air starts and ends, from its middle, see Blades._loose().
const AIR := Vector2(-10.2, 23.8)
# The pieces that nobody can miss: trunk, head and legs, but no arms.
const CORE := [Physique.PELVIS, Physique.RIBS, Physique.SKULL, Physique.LEG, Physique.CALF, Physique.FAR_LEG, Physique.FAR_CALF]
const FEET := [Physique.CALF, Physique.FAR_CALF]
const BUST := [Physique.PELVIS, Physique.RIBS, Physique.SKULL]

var root: Node
var _models: Dictionary[int, FighterModel] = {}
# Which corners every bone of a mesh has.
var _corners := {}
var _still := false
var _held := false
var _slashes := {}
var _throws := {}
var _holds := {}
var _boots := {}
# What happened on this tick, before anybody sees it: [kind, actor, target].
var _news: Array[Array] = []
var _shapes := {}
# How far in front of the fight everybody stands, as Actors.line_up() has it.
var _stands := {}
# Swords in a hand of which hardly anything shows, by whose they are, and for this round how many pictures everybody has had one, how
# much of it was hidden in all of them and in how many it was hardly to be seen: [pictures, hidden, gone] for each state.
var _hidden := {}
var _hands := {}
# Everybody's figure on the picture before this one and where it was, for whoever a sword in the air has just cut.
var _was := {}
var _spots := {}


func note(_frame: int, bout: Series, kind: StringName, actor: int, target: int, data: int) -> void:
	if kind in [&"touch", &"clash", &"ko", &"parry"]:
		_news.append([kind, actor, target, data, str(bout.how) if kind == &"ko" else ""])


func tick(frame: int, bout: Series) -> void:
	# The picture stands still for as long as the game does, but not when a slash that everything stood still for has killed.
	var still := _still and not (_held and not bout.holds() and bout.freeze > 0.0001)
	_still = bout.freeze > 0.0001
	_held = bout.holds()
	if not still:
		_was.clear()
		if bout.swords.any(func(sword: Sword) -> bool: return sword.state == Sword.State.FLYING) or _throws:
			for body: Fighter in bout.fighters:
				if body.id in _spots:
					_was[body.id] = [_shape(body, Vector2.ZERO), _spots[body.id]]
	if bout.phase != Series.Phase.PLAY:
		_end(bout)
		if bout.phase == Series.Phase.DONE:
			return
	if still:
		return
	_shapes.clear()
	for body: Fighter in bout.fighters:
		if body.id not in _models:
			var made: FighterModel = FighterModel.build(body.id, body.power)
			made.put_back(Actors.BACK)
			root.add_child(made)
			_models[body.id] = made
		_stands[body.id] = Actors.ahead(body, bout.fighters, bout.arena.tilt >= 1.0)
		_models[body.id].set(&"stands", _stands[body.id])
	for body: Fighter in bout.fighters:
		_pose(bout, body)
		_spots[body.id] = body.center()
	if bout.phase != Series.Phase.PLAY:
		return
	for body: Fighter in bout.fighters:
		_watch_slash(frame, bout, body)
	for body: Fighter in bout.fighters:
		_watch_held(frame, bout, body)
	for body: Fighter in bout.fighters:
		_watch_hidden(frame, bout, body)
	for body: Fighter in bout.fighters:
		_watch_boots(frame, bout, body)
	_watch_throws(frame, bout)
	_news.clear()


# The round is over, often because of what's being watched right now.
func _end(bout: Series) -> void:
	for id: int in _slashes:
		for rival: int in _slashes[id].rivals:
			_find_fate(_slashes[id], id, rival, _slashes[id].pic)
		_tell_slash(_slashes[id])
	for sword: Sword in _throws:
		for rival: int in _throws[sword].rivals:
			var seen: Dictionary = _throws[sword].rivals[rival]
			var before: String = seen.fate
			_find_fate(_throws[sword], _throws[sword].by - 1, rival, _throws[sword].pic)
			if seen.fate == "cut" and not before:
				_look_at_kill(bout, sword, _find(bout, rival), seen)
		_tell_throw(_throws[sword])
	for pair: int in _holds:
		print(JSON.stringify(_holds[pair]))
	for pair: int in _boots:
		_stomped(_boots[pair])
		print(JSON.stringify(_boots[pair]))
	for id: int in _hidden:
		print(JSON.stringify(_hidden[id]))
	if _hands:
		print(JSON.stringify({"event": "hands", "map": bout.map, "lies": bout.arena.leant > 0.5, "states": _hands}))
	_hidden.clear()
	_hands.clear()
	_news.clear()
	_slashes.clear()
	_throws.clear()
	_holds.clear()
	_boots.clear()


# What has become of this rival, if anything has.
func _find_fate(what: Dictionary, by: int, rival: int, pic: int) -> void:
	var seen: Dictionary = what.rivals[rival]
	if seen.fate:
		return
	for news: Array in _news:
		var fate := ""
		if what.what == "slash":
			if news[0] == &"touch" and news[1] == by and news[2] == rival:
				fate = "cut" if news[3] else "disarm"
			elif news[0] == &"clash" and news[3] == 1 and by in [news[1], news[2]] and rival in [news[1], news[2]]:
				fate = "clash"
		elif news[0] == &"ko" and news[1] == by and news[2] == rival and news[4] == "sword":
			fate = "cut"
		elif news[0] == &"parry" and news[1] == rival:
			fate = "parry"
		elif news[0] == &"clash" and news[3] == 2 and rival in [news[1], news[2]]:
			fate = "clash"
		if fate:
			seen.fate = fate
			seen.fate_at = pic
			return


# As Actors.tick() and Actors.line_up() do it, for an eye that's far away.
func _pose(bout: Series, body: Fighter) -> void:
	var model := _models[body.id]
	var lain := bout.arena.leant
	var larger := Actors.SIZE * lerpf(1.0, Actors.TALLER, lain)
	var stand := body.pos.y - body.settle * (Actors.SIZE - 1.0)
	if lain > 0.0:
		var high := body.height + Fall.soars(body)
		var lowers := body.settle * larger * cos(Actors.LEAN * lain) if body.hp > 0 else 0.0
		stand = lerpf(stand, body.center().y - Relief.RISE * high - lowers, lain)
	model.position = Vector3(body.pos.x, -stand, 0) / FighterModel.UNIT
	model.rotation.x = Actors.LEAN * lain
	model.scale = Vector3.ONE * larger
	model.whirl(bout.arena.turn)
	model.pixel = Basis(Vector3.RIGHT, -Actors.LEAN * lain) / (FighterModel.UNIT * larger)
	model.pose(body, STEP)


# Every beam of somebody's sword in two pieces, seen from the stage: [from, to, how far in front of the fight it's drawn]. A piece can be
# empty.
func _pieces(body: Fighter) -> Array[Array]:
	var model := _models[body.id]
	var pieces: Array[Array] = []
	if not model._lights[0].visible or not model._inner.visible:
		return pieces
	for i: int in 2 if model._two else 1:
		var place: Transform3D = model.transform * model._inner.transform * model._lights[i].transform
		for lower: bool in [false, true] if Perks.Perk.DOUBLE in body.kit else [false]:
			var end := model._beam_end(lower)
			var share := 1.0
			var level := -1.0
			var passes: Variant = model.get(&"_passes")
			if passes:
				level = passes[i].x
				if level >= 0.0:
					share = 0.0 if passes[i].y <= -1000.0 else clampf(passes[i][2 if lower else 1] / end.x, 0.0, 1.0)
			elif model.get(&"_behind"):
				level = model._back
				share = 0.0
			var from := _flat(place.origin)
			var to := _flat(place * end)
			var middle := from.lerp(to, share)
			pieces.append([from, middle, INF if model._struck else _stands[body.id]])
			pieces.append([middle, to, level])
	return pieces


# How many pixels of his sword are drawn right in front of somebody, and how far it stays away from them if none are.
func _in_front(body: Fighter, rival: Fighter, shape: Array) -> Vector2:
	var most := Vector2(0.0, 999.0)
	var sum := 0.0
	var beams := _pieces(body)
	for i: int in beams.size():
		var piece := beams[i]
		if i % 2 == 0:
			sum = 0.0
		if piece[0].distance_to(piece[1]) < 0.5:
			continue
		var inside := _inside(piece[0], piece[1], shape)
		if piece[2] > _stands[rival.id]:
			sum += inside.x
			most = Vector2(maxf(most.x, sum), minf(most.y, inside.y))
	return most


# Swords in a hand of which hardly anything shows because they're behind somebody, and for how long.
func _watch_hidden(frame: int, bout: Series, body: Fighter) -> void:
	var model := _models[body.id]
	var hidden: Dictionary = _hidden.get(body.id, {})
	var share := 0.0
	var state := "slash" if body.slashing() else "dull" if model._is_dull() else "ready"
	var beams: Array[Array] = []
	if body.hp > 0 and body.sword.in_hand():
		beams = _pieces(body)
	if beams:
		var all := 0.0
		var gone := 0.0
		for piece: Array in beams:
			var long: float = piece[0].distance_to(piece[1])
			if long < 0.5:
				continue
			all += long
			var hulls: Array[PackedVector2Array] = []
			for other: Fighter in bout.fighters:
				var gap := bout.arena.delta(body.center(), other.center())
				if other.hp > 0 and gap.length() <= NEAR and (_stands[other.id] > piece[2] if other != body else piece[2] < _stands[body.id]):
					hulls.append_array(_shape(other, gap - (other.center() - body.center()))[0])
			gone += _inside(piece[0], piece[1], [hulls, 0.0]).x if hulls else 0.0
		share = gone / maxf(all, 1.0)
		var sums: Array = _hands.get_or_add(state, [0, 0.0, 0])
		sums[0] += 1
		sums[1] = snappedf(sums[1] + share, 0.001)
		sums[2] += int(share >= 0.6)
	if share >= 0.6:
		if hidden.is_empty():
			hidden = {"event": "hidden", "frame": frame, "by": body.id + 1, "map": bout.map, "in_map": roundi(bout.elapsed * 60.0), "kit": body.kit.duplicate(),
				"lies": bout.arena.leant > 0.5, "pics": 0, "most": 0.0, "states": {}, "sent": 0}
			_hidden[body.id] = hidden
		hidden.pics += 1
		hidden.most = snappedf(maxf(hidden.most, share), 0.01)
		hidden.states[state] = hidden.states.get(state, 0) + 1
		# Whether it's his own doing that it's behind them, or he stands there himself.
		hidden.sent += int(beams.any(func(piece: Array) -> bool: return piece[2] >= 0.0 and piece[2] < _stands[body.id] and piece[0].distance_to(piece[1]) > 0.5))
	elif not hidden.is_empty():
		print(JSON.stringify(hidden))
		_hidden.erase(body.id)


func _watch_slash(frame: int, bout: Series, body: Fighter) -> void:
	var slash: Dictionary = _slashes.get(body.id, {})
	var sword := body.sword
	if body.hp > 0 and sword.state == Sword.State.SLASH and (slash.is_empty() or sword.age < slash.age):
		_tell_slash(slash)
		slash = {"event": "seen", "what": "slash", "frame": frame, "by": body.id + 1, "map": bout.map, "in_map": roundi(bout.elapsed * 60.0),
			"kit": body.kit.duplicate(), "reach": sword.reach, "arc": sword.arc, "pic": 0, "age": 0.0, "lies": bout.arena.leant > 0.5, "rivals": {},
			"tips": [], "aim": snappedf(body.swing.angle(), 0.01)}
		_slashes[body.id] = slash
	if slash.is_empty():
		return
	slash.age = sword.age if sword.state == Sword.State.SLASH else INF
	slash.pic += 1
	if slash.pic > LASTS or body.hp <= 0 or not sword.in_hand():
		_tell_slash(slash)
		_slashes.erase(body.id)
		return
	var model := _models[body.id]
	if model._lights[0].visible and model._inner.visible:
		var held: Transform3D = model.transform * model._inner.transform * model._lights[0].transform
		var tip := _flat(held * model._beam_end()) - body.center()
		var hand := _flat(held.origin) - body.center()
		var feet := _flat(model.position) - body.center()
		slash.tips.append([roundi(tip.x), roundi(tip.y), roundi(hand.x), roundi(hand.y), snappedf(model._kindled.y, 0.01), int(body.slashing()), snappedf(sword.rest, 0.01),
			roundi(feet.x), roundi(feet.y)])
	else:
		slash.tips.append([])
	for rival: Fighter in bout.fighters:
		if rival.side == body.side:
			continue
		var gap := bout.arena.delta(body.center(), rival.center())
		if gap.length() > NEAR:
			continue
		var seen: Dictionary = slash.rivals.get(rival.id, {})
		if seen.is_empty():
			seen = {"most": 0.0, "share": 0.0, "miss": 999.0, "why": "", "why_share": "", "first": 0, "fate": "", "fate_at": 0, "gap": [0, 0], "core": 0.0, "why_core": "", "at_core": 0, "lit": 0.0, "runs": [], "said": []}
			slash.rivals[rival.id] = seen
		if seen.fate:
			continue
		_find_fate(slash, body.id, rival.id, slash.pic)
		if rival.hp <= 0:
			# Something else got them first.
			seen.fate = seen.fate if seen.fate else "gone"
			continue
		var shape := _shape(rival, bout.arena.delta(body.center(), rival.center()) - (rival.center() - body.center()))
		var why := _why_not(bout, body, rival)
		if slash.pic <= 10 and (not seen.said or seen.said[-1][1].get_slice(" ", 0) != why.get_slice(" ", 0)):
			seen.said.append([slash.pic, why])
		if model._lights[0].visible and model._inner.visible:
			var inside := _in_front(body, rival, shape)
			var trunk := _in_front(body, rival, [shape[2], 0.0]).x
			seen.miss = minf(seen.miss, inside.y)
			if inside.x >= 3.0 and not seen.first:
				seen.first = slash.pic
			if inside.x > seen.most:
				seen.most = inside.x
				seen.why = why
				seen.at = slash.pic
				seen.gap = [roundi(gap.x), roundi(gap.y)]
			if trunk > seen.core:
				seen.core = trunk
				seen.why_core = why
				seen.at_core = slash.pic
				seen.lit = model._kindled.y
			if trunk >= 4.0:
				seen.runs.append([slash.pic, roundi(trunk), snappedf(model._kindled.y, 0.01), why])
		if model._lights[2].visible:
			var share := _covered(_crescent(body, model), shape)
			if share > seen.share:
				seen.share = share
				seen.why_share = why
				seen.at_share = slash.pic
				seen.gap_share = [roundi(gap.x), roundi(gap.y)]


func _map(frame: int, pic: int, bout: Series, body: Fighter, rival: Fighter) -> void:
	var stage := bout.arena
	var gap := stage.delta(body.center(), rival.center())
	var lines: Array[String] = []
	for lift: int in [10, 0, -10, -24]:
		var from := body.center() + Vector2(0, lift * body.down)
		lines.append("%d all %.2f ground %.2f" % [lift, minf(9.0, stage.shot_cover(from, gap, 0.0, false, false, body.hand_level()).fraction), minf(9.0, stage.ground.sweep(from, gap, Vector2.ZERO).x)])
	var rows: Array[String] = []
	for y: int in range(-60, 61, 8):
		var row := ""
		for x: int in range(-80, 101, 4):
			var off := Vector2(x, y)
			var mark := "."
			if stage.ground.at(body.center() + off):
				mark = "#"
			elif stage.shot_cover(body.center() + off, Vector2.ONE * 0.01).fraction <= 1.0:
				mark = "P"
			if absf(x) <= 2 and absf(y) <= 14:
				mark = "S" if mark == "." else "s"
			elif absf(x - gap.x) <= 2 and absf(y - gap.y) <= 14:
				mark = "R" if mark == "." else "r"
			row += mark
		rows.append(row)
	print(JSON.stringify({"event": "map", "frame": frame, "pic": pic, "by": body.id + 1, "rival": rival.id + 1, "gap": [roundi(gap.x), roundi(gap.y)], "down": body.down, "lies": stage.lies,
		"lines": lines, "rows": rows}))


# A sword that's only held and lies in somebody all the same: for how many pictures, how deep and how bright it was.
func _watch_held(frame: int, bout: Series, body: Fighter) -> void:
	var model := _models[body.id]
	var shows := body.hp > 0 and body.id not in _slashes and body.sword.in_hand() and model._lights[0].visible and model._inner.visible
	for rival: Fighter in bout.fighters:
		if rival.side == body.side:
			continue
		var gap := bout.arena.delta(body.center(), rival.center())
		var deep := 0.0
		if shows and rival.hp > 0 and gap.length() <= NEAR:
			deep = _in_front(body, rival, [_shape(rival, gap - (rival.center() - body.center()))[2], 0.0]).x
		var pair := body.id * 8 + rival.id
		var held: Dictionary = _holds.get(pair, {})
		if deep >= 4.0:
			if held.is_empty():
				held = {"event": "held", "frame": frame, "by": body.id + 1, "rival": rival.id + 1, "map": bout.map, "in_map": roundi(bout.elapsed * 60.0),
					"kit": body.kit.duplicate(), "lies": bout.arena.leant > 0.5, "pics": 0, "most": 0.0, "gap": [0, 0], "lit": 0.0, "guards": 0}
				_holds[pair] = held
			held.pics += 1
			held.guards += int(rival.guards())
			held.lit = snappedf(maxf(held.lit, model._kindled.y), 0.01)
			if deep > held.most:
				held.most = snappedf(deep, 0.1)
				held.gap = [roundi(gap.x), roundi(gap.y)]
		elif not held.is_empty():
			print(JSON.stringify(held))
			_holds.erase(pair)


# Somebody who comes down on a rival, from the first picture on which a foot is in his head or trunk: for how many pictures, how far
# below the top of his head the lowest foot gets, and what the rules made of it.
func _watch_boots(frame: int, bout: Series, body: Fighter) -> void:
	for rival: Fighter in bout.fighters:
		if rival.side == body.side:
			continue
		var pair := body.id * 8 + rival.id
		var boots: Dictionary = _boots.get(pair, {})
		if not boots.is_empty():
			_stomped(boots)
		var gap := bout.arena.delta(rival.center(), body.center())
		var falls := (body.velocity.y - rival.velocity.y) * body.down
		var deep := 0.0
		var size := 0.0
		if body.hp > 0 and rival.hp > 0 and not body.ground and body.dash <= 0.0 and body.daze <= 0.0 and body.hang <= 0.0 and gap.length() <= NEAR \
				and (falls > 0.0 if not bout.arena.lies else true) and not body.tow:
			var his := _shape(rival, Vector2.ZERO)
			var mine := _shape(body, gap - (body.center() - rival.center()))
			var top := INF
			for hull: PackedVector2Array in his[4]:
				for corner: Vector2 in hull:
					top = minf(top, corner.y * body.down)
			for foot: PackedVector2Array in mine[3]:
				for hull: PackedVector2Array in his[4]:
					for piece: PackedVector2Array in Geometry2D.intersect_polygons(foot, hull):
						size += _size(piece)
						for corner: Vector2 in piece:
							deep = maxf(deep, corner.y * body.down - top)
		if size >= 6.0:
			if boots.is_empty():
				boots = {"event": "boots", "frame": frame, "by": body.id + 1, "rival": rival.id + 1, "map": bout.map, "in_map": roundi(bout.elapsed * 60.0),
					"lies": bout.arena.leant > 0.5, "pics": 0, "deep": 0.0, "size": 0.0, "falls": roundi(falls), "gap": [roundi(gap.x), roundi(gap.y)],
					"high": roundi(body.height), "guards": 0, "treads": 0, "fate": "", "last": [0, 0]}
				_boots[pair] = boots
			boots.pics += 1
			boots.guards += int(rival.guards() or rival.entry > 0.0 or rival.protection > 0.0)
			boots.treads += int(body.treads())
			boots.deep = snappedf(maxf(boots.deep, deep), 0.1)
			boots.size = snappedf(maxf(boots.size, size), 0.1)
			boots.last = [roundi(gap.x), roundi(gap.y)]
		elif not boots.is_empty():
			print(JSON.stringify(boots))
			_boots.erase(pair)


func _stomped(boots: Dictionary) -> void:
	for news: Array in _news:
		if news[0] == &"ko" and news[2] == boots.rival - 1 and not boots.fate:
			boots.fate = news[4] if news[1] == boots.by - 1 else "gone"
		elif news[0] == &"ko" and news[2] == boots.by - 1 and not boots.fate:
			boots.fate = "fell"


# Why the rules don't let this slash get somebody right now. "hit" if they do.
func _why_not(bout: Series, body: Fighter, rival: Fighter) -> String:
	if rival.entry > 0.0 or rival.protection > 0.0:
		return "safe"
	if rival.guards():
		return "dash"
	if body.sword.has_cut(rival.id):
		return "spent"
	if bout._clears(rival, body.sword, &"slash"):
		# How high whoever hops is over the ground, and how much higher than the one who slashes if that one is up there as well.
		var up := roundi(rival.height - bout.arena.relief.at(rival.center()))
		return "hop %d %d" % [up, roundi(rival.height - body.height)] if body.aloft() else "hop %d" % up
	if body.sword.state != Sword.State.SLASH:
		return "over"
	if body.dash > 0.0:
		return "own dash"
	# Newer versions want to know which line through a body counts.
	var bit: Vector2 = body.callv(&"_nearest_bit", [rival.center(), body._spine()] if body.get_method_argument_count(&"_nearest_bit") > 1 else [rival.center()])
	var reach: float = body.call(&"slash_reach") if body.has_method(&"slash_reach") else body.sword.reach
	var far := bit.length() - reach - body._girth()
	if far > 0.0:
		return "short %d" % ceili(far)
	if not body._ahead(bit, body.sword.arc):
		return "aside %d" % roundi(rad_to_deg(absf(body.swing.angle_to(bit)) - body.sword.arc))
	if body.in_reach(rival.center()) == Vector2.INF:
		return "rock"
	return "early" if body.sword.age < Sword.LANDS else "hit"


func _tell_slash(slash: Dictionary) -> void:
	if slash.is_empty():
		return
	print(JSON.stringify({"event": "seen", "what": "tips", "by": slash.by, "kit": slash.kit, "reach": slash.reach, "arc": slash.arc,
		"lies": slash.lies, "aim": slash.aim, "tips": slash.tips}))
	var rivals: Dictionary = slash.rivals
	for id: int in rivals:
		var seen: Dictionary = rivals[id]
		if seen.most > 0.0 or seen.share > 0.0 or seen.fate in ["cut", "disarm", "clash"]:
			_say(slash, id, seen)


func _watch_throws(frame: int, bout: Series) -> void:
	for sword: Sword in bout.swords:
		var throw: Dictionary = _throws.get(sword, {})
		var flies := sword.state == Sword.State.FLYING and sword.hot
		if not throw.is_empty() and (not flies or throw.side != bout.side_of(sword.by) or throw.called != sword.called):
			# It may have killed somebody and stopped on the same tick.
			_look_at_throw(bout, sword, throw)
			_tell_throw(throw)
			_throws.erase(sword)
			throw = {}
		if not flies:
			continue
		if throw.is_empty():
			throw = {"event": "seen", "what": "throw", "frame": frame, "by": sword.by + 1, "map": bout.map, "in_map": roundi(bout.elapsed * 60.0),
				"kit": bout.fighters[sword.by].kit.duplicate(), "called": sword.called, "gold": sword.golden, "side": bout.side_of(sword.by), "pic": 0,
				"lies": bout.arena.leant > 0.5, "rivals": {}}
			_throws[sword] = throw
		throw.pic += 1
		_look_at_throw(bout, sword, throw)


func _look_at_throw(bout: Series, sword: Sword, throw: Dictionary) -> void:
	for rival: Fighter in bout.fighters:
		if rival.side == throw.side:
			continue
		var gap := bout.arena.delta(sword.pos, rival.center())
		if gap.length() > NEAR:
			continue
		var seen: Dictionary = throw.rivals.get(rival.id, {})
		if seen.is_empty():
			seen = {"most": 0.0, "share": 0.0, "miss": 999.0, "why": "", "first": 0, "fate": "", "fate_at": 0, "gap": [0, 0]}
			throw.rivals[rival.id] = seen
		if seen.fate:
			continue
		_find_fate(throw, throw.by - 1, rival.id, throw.pic)
		if rival.hp <= 0:
			if seen.fate != "cut":
				seen.fate = "gone"
			else:
				_look_at_kill(bout, sword, rival, seen)
			continue
		var from := sword.pos if not bout.arena.leant else Fall.seen(sword)
		var shape := _shape(rival, gap - (rival.center() - sword.pos))
		var inside := _inside(from + sword.way * AIR.x, from + sword.way * AIR.y, shape)
		seen.miss = minf(seen.miss, inside.y)
		if inside.x >= 3.0 and not seen.first:
			seen.first = throw.pic
		if inside.x > seen.most:
			seen.most = inside.x
			seen.at = throw.pic
			seen.gap = [roundi(gap.x), roundi(gap.y)]
			if rival.entry > 0.0 or rival.protection > 0.0:
				seen.why = "safe"
			elif rival.guards():
				seen.why = "dash"
			elif sword.has_cut(rival.id):
				seen.why = "spent"
			elif bout._clears(rival, sword, &"sword"):
				seen.why = "hop %d" % roundi(rival.height - bout.arena.relief.at(rival.center()))
			elif not sword.hot:
				seen.why = "over"
			elif rival.id == sword.owner:
				seen.why = "own"
			else:
				seen.why = "hit" if sword.touches(rival.center()) else "short"


# How far into somebody a sword has gone on the picture on which they fall apart: they're still taken as they were before.
func _look_at_kill(bout: Series, sword: Sword, rival: Fighter, seen: Dictionary) -> void:
	seen.hits = 0.0
	seen.off = 999.0
	if rival.id not in _was:
		return
	var from := sword.pos if not bout.arena.leant else Fall.seen(sword)
	var gap := bout.arena.delta(sword.pos, rival.center())
	var shape := _moved(_was[rival.id][0], gap - (_was[rival.id][1] - sword.pos))
	var inside := _inside(from + sword.way * AIR.x, from + sword.way * AIR.y, shape)
	seen.hits = inside.x
	seen.off = inside.y
	seen.gap = [roundi(gap.x), roundi(gap.y)]
	seen.speed = roundi(sword.velocity.length())


func _find(bout: Series, id: int) -> Fighter:
	for body: Fighter in bout.fighters:
		if body.id == id:
			return body
	return null


func _tell_throw(throw: Dictionary) -> void:
	var rivals: Dictionary = throw.rivals
	for id: int in rivals:
		var seen: Dictionary = rivals[id]
		if seen.most > 0.0 or seen.fate == "cut":
			_say(throw, id, seen)


func _say(what: Dictionary, id: int, seen: Dictionary) -> void:
	var row := what.duplicate()
	row.erase("rivals")
	row.erase("age")
	row["rival"] = id + 1
	for key: String in seen:
		row[key] = snappedf(seen[key], 0.01) if seen[key] is float else seen[key]
	print(JSON.stringify(row))


# --- What there is to see ------------------------------------------------------------------------

static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, -at.y) * FighterModel.UNIT


# The outlines of everything solid of somebody, one for each bone, and how large all of them are. Hair, coats and whatever else
# only hangs from them don't count.
func _shape(rival: Fighter, shift: Vector2) -> Array:
	if rival.id not in _shapes:
		var model := _models[rival.id]
		var hulls: Array[PackedVector2Array] = []
		var trunk: Array[PackedVector2Array] = []
		var feet: Array[PackedVector2Array] = []
		var bust: Array[PackedVector2Array] = []
		var size := 0.0
		if model._inner.visible:
			var owners := model.figure.pieces()
			var place: Transform3D = model.transform * model._inner.transform
			for i: int in [0, 1, 3]:
				var part: MeshInstance3D = model._parts[i]
				if not part.visible or not part.mesh:
					continue
				if part.mesh not in _corners:
					_corners[part.mesh] = _by_bone(part.mesh)
				for bone: int in _corners[part.mesh]:
					if owners[bone] >= Physique.LOOSE:
						continue
					var at: Transform3D = place * model.figure.bones[bone]
					var flat := PackedVector2Array()
					for corner: Vector3 in _corners[part.mesh][bone]:
						flat.append(_flat(at * corner))
					var hull := Geometry2D.convex_hull(flat)
					if hull.size() < 4:
						continue
					hull.remove_at(hull.size() - 1)
					var large := _size(hull)
					if large > 0.5:
						hulls.append(hull)
						if owners[bone] in CORE:
							trunk.append(hull)
						if owners[bone] in FEET:
							feet.append(hull)
						if owners[bone] in BUST:
							bust.append(hull)
						size += large
		_shapes[rival.id] = [hulls, size, trunk, feet, bust]
	return _moved(_shapes[rival.id], shift)


static func _moved(shape: Array, shift: Vector2) -> Array:
	if shift.length_squared() < 0.01:
		return shape
	var moved := shape.duplicate()
	for i: int in [0, 2, 3, 4]:
		var hulls: Array[PackedVector2Array] = []
		for hull: PackedVector2Array in shape[i]:
			hulls.append(Transform2D(0.0, shift) * hull)
		moved[i] = hulls
	return moved


static func _by_bone(mesh: Mesh) -> Dictionary:
	var arrays: Array = mesh.surface_get_arrays(0)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var riders: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var found := {}
	for i: int in spots.size():
		var bone := roundi(riders[i].x)
		if bone not in found:
			found[bone] = {}
		found[bone][spots[i].snappedf(0.001)] = true
	var all := {}
	for bone: int in found:
		all[bone] = PackedVector3Array(found[bone].keys())
	return all


static func _size(shape: PackedVector2Array) -> float:
	var twice := 0.0
	for i: int in shape.size():
		twice += shape[i - 1].cross(shape[i])
	return absf(twice) * 0.5


# How many pixels of this line are inside somebody, and how far it is from them if none are.
static func _inside(from: Vector2, to: Vector2, shape: Array) -> Vector2:
	var along := to - from
	var long := along.length_squared()
	var spans: Array[Vector2] = []
	var near := INF
	for hull: PackedVector2Array in shape[0]:
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([from, to]), hull):
			var one := (piece[0] - from).dot(along) / long
			var other := (piece[-1] - from).dot(along) / long
			spans.append(Vector2(minf(one, other), maxf(one, other)))
		if spans.is_empty():
			for i: int in hull.size():
				var pair := Geometry2D.get_closest_points_between_segments(from, to, hull[i - 1], hull[i])
				near = minf(near, pair[0].distance_to(pair[1]))
	if spans.is_empty():
		return Vector2(0.0, near)
	spans.sort()
	var sum := 0.0
	var until := -INF
	for span: Vector2 in spans:
		sum += maxf(0.0, span.y - maxf(span.x, until))
		until = maxf(until, span.y)
	return Vector2(sum * along.length(), 0.0)


# The way of a slash as Rays.route() draws it, without the dark line around it.
func _crescent(body: Fighter, model: FighterModel) -> PackedVector2Array:
	var middle := _flat(model.transform * Vector3(0, FighterModel.MIDDLE * model._down + model._lift, 0))
	var route: Vector3 = model._route
	var ends := minf(route.y, PI)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i: int in Rays.PIECES + 1:
		var angle := lerpf(-ends, ends, float(i) / Rays.PIECES)
		var wide: float = (Rays.RING if route.y >= PI else Rays.WIDE * pow(maxf(0.0, cos(PI * 0.5 * angle / ends)), Rays.BLUNT)) * model._lingers
		var out := Vector2.from_angle(-route.x + angle) * route.z
		outer.append(middle + out)
		if wide > 0.001:
			inner.append(middle + out * (1.0 - wide))
	inner.reverse()
	outer.append_array(inner)
	return outer


# How much of somebody is in front of that, as a share.
static func _covered(crescent: PackedVector2Array, shape: Array) -> float:
	var sum := 0.0
	for hull: PackedVector2Array in shape[0]:
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(crescent, hull):
			sum += _size(piece)
	return sum / maxf(1.0, shape[1])