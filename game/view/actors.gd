extends Node3D
## The fighters on the stage, as models.

## Two blades have met, each in somebody's hand. They cross here, as a place on the map, in the picture that's about to show it, and
## these are the ways the two of them point.
signal met(one: int, other: int, at: Vector2, ways: PackedVector2Array)

const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Pancake = preload("res://game/view/crew/pancake.gd")
const Relief = preload("res://game/relief.gd")
const Series = preload("res://game/series.gd")

# Taller than the 32 px hitbox. A blade cuts within 22 px of the body's middle, so a figure
# this size still only gets hit where it is.
const SIZE := 1.35
# A body this many pixels from a seam shows on the far side of the world too.
const REACH := 112.0
# How far apart fighters stand from front to back, so two on one spot don't cut through each other.
const APART := 1.0
# How far in front of the fight the first one stands, so nothing flat cuts into a model's outline.
const AHEAD := 1.3
# And how far in front of it the way of a slash hangs, whoever's it is: behind them all, and before the rock and the blows.
const BACK := 0.65
# How much further a fist or a pair of boots comes forward while it can hit: past everyone else.
const FORE := 6.0
# When the canyon lies on its back they're seen from above: this much larger, and leaning back this far.
const TALLER := 1.25
const LEAN := 0.454
# Whoever jumps on somebody's head goes down with him, until his boots are this many pixels above the ground. How long it takes him
# to get back to where he is by the rules, once he has pushed off, in seconds.
const TREADS := 7.0
const SPRINGS := 0.07
# Whoever takes a prize is flooded with his own colour for this long and stands in front of everybody else meanwhile. People get there
# together and overlap, and so do the numbers over their heads.
const TAKES := 0.5

var series: Series
var _models: Dictionary[int, FighterModel] = {}
var _clock := 0.0
# How much of that they show by now.
var _lain := 0.0
# Who's standing on somebody he has just killed: for how long, and how much of that the game didn't stand still.
var _trod: Dictionary[int, Vector2] = {}
var _froze := 0.0
## Who has just taken a prize, and how much of that moment is left: from 1 to 0.
var takes: Dictionary[int, float] = {}
# Whose blades have met since the last picture, and where that is between the two.
var _meets: Array[Array] = []


func show_match(flat: Overlay) -> void:
	if series and series.event.is_connected(_event):
		series.event.disconnect(_event)
	series = flat.series
	for id: int in _models:
		_models[id].queue_free()
	_models.clear()
	_trod.clear()
	_meets.clear()
	takes.clear()
	if not series:
		return
	if not series.event.is_connected(_event):
		series.event.connect(_event)
	for body: Fighter in series.fighters:
		_models[body.id] = FighterModel.build(body.id)
		_models[body.id].scale = Vector3.ONE * SIZE
		_models[body.id].paint(&"fore", FORE)
		_models[body.id].put_back(BACK)
		add_child(_models[body.id])
	tick(flat, 1.0 / Engine.physics_ticks_per_second)


func dress(night: bool) -> void:
	for id: int in _models:
		_models[id].dress(night)


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	if kind == &"stomp":
		_trod[actor] = Vector2.ZERO
	elif kind == &"clash" and value == 1:
		_meets.append([actor, target, Fall.moved(series, kind, actor, target, at)])
	elif (kind == &"perk" and target < 0) or (kind == &"omen" and actor >= 0):
		takes[actor] = 1.0
	elif kind == &"burst":
		_models[target].spare()
		if _models.has(actor):
			_models[actor].deny()


# While the game stands still for a kill nothing ticks, but the boots go on down.
func _process(_dt: float) -> void:
	if not series:
		return
	var left := maxf(0.0, series.freeze)
	if left < _froze:
		for body: Fighter in series.fighters:
			if _trod.has(body.id):
				var was := _sinks(body)
				_trod[body.id].x += _froze - left
				_models[body.id].position.y -= (_sinks(body) - was) / FighterModel.UNIT
	_froze = left


# How many pixels further down he shows than he is.
func _sinks(body: Fighter) -> float:
	var since := _trod[body.id]
	var most := lerpf((Fighter.HALF_HEIGHT * 2.0 - TREADS) * body.down, Fighter.HALF_HEIGHT * 2.0 * Relief.RISE - TREADS, _lain)
	return most * Pancake.pressed(since.x) * (1.0 - smoothstep(0.0, SPRINGS, since.y - Pancake.HELD))


# The flat picture knows where a fighter shows: first nearest the middle of the screen, then again
# past any edge they're close to.
func tick(flat: Overlay, dt: float) -> void:
	if not series:
		return
	_clock += dt
	for id: int in takes.keys():
		takes[id] -= dt / TAKES
		if takes[id] <= 0.0:
			takes.erase(id)
	_lain = series.arena.leant
	var victor := -1
	if series.phase == Series.Phase.RESULT:
		victor = series.round_winner
	elif series.phase == Series.Phase.DONE:
		victor = series.winner
	for body: Fighter in series.fighters:
		var model := _models[body.id]
		model.winner = body.side == victor
		model.harmless = flat.harmless(body)
		# It stands on its feet. The model lowers itself by "settle", but at its own size.
		var middle := body.center()
		var stand := body.pos.y - body.settle * (SIZE - 1.0)
		var high := body.height + Fall.soars(body)
		if _lain > 0.0:
			# It leans back there, so what it lowers itself by looks a little shorter.
			var lowers := body.settle * SIZE * lerpf(1.0, TALLER, _lain) * cos(LEAN * _lain) if body.hp > 0 else 0.0
			stand = lerpf(stand, middle.y - Relief.RISE * high - lowers, _lain)
		# Whoever is high up shows further up as well, and whoever is in a pit further down, so they're over an edge sooner.
		var places := flat._images(middle, flat.reach(body, REACH + absf(Relief.RISE * high)))
		# While the canyon lies on its back the camera goes round the map this way too.
		stand += series.arena.nearest(middle).y - middle.y
		if _trod.has(body.id):
			_trod[body.id] += Vector2.ONE * dt
			stand += _sinks(body)
			if body.hp <= 0 or _trod[body.id].y > Pancake.HELD + SPRINGS:
				_trod.erase(body.id)
		model.position = Vector3(places[0].x, -stand, 0) / FighterModel.UNIT
		model.whirl(series.arena.turn)
		# The model's own space leans back with it and is as much larger.
		var own := Basis(Vector3.RIGHT, -LEAN * _lain) / (FighterModel.UNIT * SIZE * lerpf(1.0, TALLER, _lain))
		model.pixel = own
		model.pose(body, dt)
		var copies := PackedVector3Array()
		for at: Vector2 in places.slice(1):
			var away := at - places[0]
			copies.append(own * Vector3(away.x, -away.y, 0))
		model.echo(copies)
		model.paint(&"wash", _wash(body) if body.hp > 0 else Color(1, 1, 1, 0))
	for pair: Array in _meets:
		var cross := _crossing(_models[pair[0]], _models[pair[1]], pair[2])
		met.emit(pair[0], pair[1], cross[0], cross.slice(1))
	_meets.clear()


# Where the light of one crosses the light of the other, or comes closest to it, and then the ways the two of them point. It's "near" if
# one of them has none.
func _crossing(one: FighterModel, other: FighterModel, near: Vector2) -> PackedVector2Array:
	var cross := PackedVector2Array([near, Vector2(1, -1), Vector2(-1, -1)])
	var gap := INF
	for mine: PackedVector2Array in _lines(one, near):
		for theirs: PackedVector2Array in _lines(other, near):
			var ends := Geometry2D.get_closest_points_between_segments(mine[0], mine[1], theirs[0], theirs[1])
			if ends[0].distance_to(ends[1]) < gap:
				gap = ends[0].distance_to(ends[1])
				cross = PackedVector2Array([(ends[0] + ends[1]) * 0.5, mine[1] - mine[0], theirs[1] - theirs[0]])
	return cross


# His beams from one end to the other, as places on the map, on the same side of a seam as "near". Only before line_up: until then
# he's right in the plane of the fight.
func _lines(model: FighterModel, near: Vector2) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	var kit: Array = series.fighters[series.players.find(_models.find_key(model))].kit
	var tip := FighterModel.Rays.tip(kit)
	var flat := model.pixel.inverse()
	var feet := Vector2(model.position.x, -model.position.y) * FighterModel.UNIT
	feet += series.arena.delta(near, feet) - (feet - near)
	for hilt: Transform3D in model.hilts():
		var from := flat * (hilt * (-tip if FighterModel.Perks.Perk.DOUBLE in kit else Vector3.ZERO))
		var to := flat * (hilt * tip)
		lines.append(PackedVector2Array([feet + Vector2(from.x, -from.y), feet + Vector2(to.x, -to.y)]))
	return lines


## Where the beams in somebody's hands show in this camera's picture, each from one end to the other. A double one has both on one line.
func beams(id: int, camera: Camera3D) -> PackedVector2Array:
	var ends := PackedVector2Array()
	if not series or id not in _models:
		return ends
	var kit: Array = series.fighters[series.players.find(id)].kit
	var tip := FighterModel.Rays.tip(kit)
	for hilt: Transform3D in _models[id].hilts():
		var light := _models[id].global_transform * hilt
		ends.append(camera.unproject_position(light * (-tip if FighterModel.Perks.Perk.DOUBLE in kit else Vector3.ZERO)))
		ends.append(camera.unproject_position(light * tip))
	return ends


## Where the fist that somebody throws a sword with shows in this camera's picture.
func fist(id: int, camera: Camera3D) -> Vector2:
	return camera.unproject_position(_models[id].global_transform * _models[id].fist()) if series and id in _models else Vector2.INF


# How far in front of the fight somebody stands. Whoever has just come in is in front of the others for a moment, so that
# they find themselves at once, and so is whoever has just taken a prize. Then comes whoever has the golden sword, so that it's never in
# anybody else's hand. Seen from above, whoever is further down the screen is in front.
static func ahead(body: Fighter, everyone: Array[Fighter], above := false, taking: Dictionary[int, float] = {}) -> float:
	var behind := Look.CREW.size()
	if body.hp > 0:
		behind = 0
		for other: Fighter in everyone:
			var newer := int(body.entry > 0) - int(other.entry > 0)
			if not newer:
				newer = int(taking.has(body.id)) - int(taking.has(other.id))
			if not newer:
				newer = int(_gilded(body)) - int(_gilded(other))
			if above and not newer:
				newer = int(signf(body.stage.nearest(body.center()).y - other.stage.nearest(other.center()).y))
			behind += int(newer > 0 or newer == 0 and body.id > other.id)
	return AHEAD + behind * APART


static func _gilded(body: Fighter) -> bool:
	return body.sword and body.sword.golden and body.sword.in_hand()


# Moves everyone nearer the eye, each more than the last, and shrinks them to match, which leaves
# them where they were on screen. Call it once the camera has moved.
func line_up(eye: Vector3) -> void:
	if not series:
		return
	for body: Fighter in series.fighters:
		var share := 1.0 - ahead(body, series.fighters, series.arena.tilt >= 1.0, takes) / eye.z
		_models[body.id].position = eye.lerp(_models[body.id].position, share)
		_models[body.id].rotation.x = LEAN * _lain
		_models[body.id].scale = Vector3.ONE * SIZE * share * lerpf(1.0, TALLER, _lain)


# The colour that floods a body for a moment, and how much of it.
func _wash(body: Fighter) -> Color:
	if takes.has(body.id):
		return Color(Look.CREW[body.id][0].lerp(Look.HOT, 0.35), 0.9 * smoothstep(0.0, 0.5, takes[body.id]))
	# Nobody can hurt them just now. Their pose tells what has happened to them, so that has to stay clear.
	if body.entry > 0 or body.protection > 0:
		return Color(Look.CREW[body.id][0], 0.1 + 0.05 * sin(_clock * 34.0))
	# They've just taken a hit in the first moment of a dash. It's their own colour lit up, so it's still clear who that was.
	if body.perfect_flash > 0:
		return Color(Look.CREW[body.id][0].lerp(Look.HOT, 0.35), minf(0.8, body.perfect_flash * 5.0))
	return Color(1, 1, 1, 0)
