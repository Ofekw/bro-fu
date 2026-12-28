extends Node3D
## The fighters on the stage, as models.

const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Relief = preload("res://game/relief.gd")
const Series = preload("res://game/series.gd")

# Taller than the 32 px hitbox. A shot lands within 22 px of the body's middle, so a figure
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
# How much further a fist or a pair of boots comes forward while it can hit: past everyone else and the shots.
const FORE := 6.0
# When the canyon lies on its back they're seen from above: this much larger, and leaning back this far.
const TALLER := 1.25
const LEAN := 0.454

var series: Series
var _models: Dictionary[int, FighterModel] = {}
var _clock := 0.0
# How much of that they show by now.
var _lain := 0.0


func show_match(flat: Overlay) -> void:
	series = flat.series
	for id: int in _models:
		_models[id].queue_free()
	_models.clear()
	if not series:
		return
	for body: Fighter in series.fighters:
		_models[body.id] = FighterModel.build(body.id, body.power)
		_models[body.id].scale = Vector3.ONE * SIZE
		_models[body.id].paint(&"fore", FORE)
		_models[body.id].put_back(BACK)
		add_child(_models[body.id])
	tick(flat, 1.0 / Engine.physics_ticks_per_second)


func dress(night: bool) -> void:
	for id: int in _models:
		_models[id].dress(night)


# The flat picture knows where a fighter shows: first nearest the middle of the screen, then again
# past any edge they're close to.
func tick(flat: Overlay, dt: float) -> void:
	if not series:
		return
	_clock += dt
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
		var pair := series.bro(body.id)
		# It stands on its feet. The model lowers itself by "settle", but at its own size.
		var middle := body.center()
		var stand := body.pos.y - body.settle * (SIZE - 1.0)
		var high := body.height + Fall.soars(body)
		if body.head:
			# It's only a loose head, with its middle here.
			middle = body.head.pos
			stand = middle.y
		elif body.hp <= 0 and body.arm > 0.0:
			# All there is of it is an arm for a Bro-Fu, which comes out of the floor.
			middle = pair.place(body.id)
			stand = middle.y + Fighter.HALF_HEIGHT * body.down
		elif body.hp <= 0 and body.grave and body.grave.out > 0.0:
			# Or the hand it points with from its grave.
			middle = body.grave.pos
			stand = middle.y + Fighter.HALF_HEIGHT * body.down
		if _lain > 0.0:
			# It leans back there, so what it lowers itself by looks a little shorter.
			var lowers := body.settle * SIZE * lerpf(1.0, TALLER, _lain) * cos(LEAN * _lain) if body.hp > 0 else 0.0
			stand = lerpf(stand, middle.y - Relief.RISE * high - lowers, _lain)
		# Whoever is high up shows further up as well, and whoever is in a pit further down, so they're over an edge sooner.
		var places := flat._images(middle, REACH + absf(Relief.RISE * high))
		# While the canyon lies on its back the camera goes round the map this way too.
		stand += series.arena.nearest(middle).y - middle.y
		model.position = Vector3(places[0].x, -stand, 0) / FighterModel.UNIT
		model.whirl(series.arena.turn)
		model.bond(pair, body.id)
		# The model's own space leans back with it and is as much larger.
		var own := Basis(Vector3.RIGHT, -LEAN * _lain) / (FighterModel.UNIT * SIZE * lerpf(1.0, TALLER, _lain))
		model.pixel = own
		model.pose(body, dt)
		var copies := PackedVector3Array()
		for at: Vector2 in places.slice(1):
			var away := at - places[0]
			copies.append(own * Vector3(away.x, -away.y, 0))
		model.echo(copies)
		model.paint(&"wash", _wash(body, model.bro >= 0) if body.hp > 0 else Color(1, 1, 1, 0))


# How far in front of the fight somebody stands. Whoever has just come in is in front of the others for a moment, so that
# they find themselves at once. The head or hand of someone who's out comes in front of them all, because any body could
# cover all of it. Seen from above, whoever is further down the screen is in front.
static func ahead(body: Fighter, everyone: Array[Fighter], above := false) -> float:
	var behind := Look.CREW.size()
	if body.hp > 0:
		behind = 0
		for other: Fighter in everyone:
			var newer := int(body.entry > 0) - int(other.entry > 0)
			if above and not newer:
				newer = int(signf(body.stage.nearest(body.center()).y - other.stage.nearest(other.center()).y))
			behind += int(newer > 0 or newer == 0 and body.id > other.id)
	return AHEAD + behind * APART


# Moves everyone nearer the eye, each more than the last, and shrinks them to match, which leaves
# them where they were on screen. Call it once the camera has moved.
func line_up(eye: Vector3) -> void:
	if not series:
		return
	for body: Fighter in series.fighters:
		var share := 1.0 - ahead(body, series.fighters, series.arena.tilt >= 1.0) / eye.z
		_models[body.id].position = eye.lerp(_models[body.id].position, share)
		_models[body.id].rotation.x = LEAN * _lain
		_models[body.id].scale = Vector3.ONE * SIZE * share * lerpf(1.0, TALLER, _lain)


# Where a fighter's shots leave the barrel, in pixels, as seen by this eye. That's on the copy of
# the map the model stands on, which can be any number of laps along.
func muzzle(id: int, eye: Vector3) -> Vector2:
	var at := _models[id].transform * _models[id].muzzle()
	at = eye.lerp(at, eye.z / (eye.z - at.z))
	return Vector2(at.x, -at.y) * FighterModel.UNIT


# The colour that floods a body for a moment, and how much of it.
func _wash(body: Fighter, bro: bool) -> Color:
	# A bro's pose tells what has just happened to him, so that has to stay clear.
	if bro and (body.entry > 0 or body.protection > 0):
		return Color(Look.CREW[body.id][0], 0.1 + 0.05 * sin(_clock * 34.0))
	if body.protection > 0 and not body.sword:
		return Color(_bright(body), 0.9 * body.protection / Fighter.SHIELD_FLASH)
	# Not while they hold a shot they've caught, or the hands and the face would drown in it.
	if body.perfect_flash > 0 and body.catching <= 0:
		return Color(_bright(body), minf(0.8, body.perfect_flash * 5.0))
	# Nobody can hurt them just now.
	if body.entry > 0 or body.protection > 0:
		return Color(Look.CREW[body.id][0], 0.35 + 0.25 * sin(_clock * 34.0))
	if body.frost > 0:
		return Color(Look.POWER[4], 0.5 * minf(1.0, body.frost * 5.0))
	return Color(1, 1, 1, 0)


# Their own colour lit up, so it's still clear who it was.
func _bright(body: Fighter) -> Color:
	return Look.CREW[body.id][0].lerp(Look.HOT, 0.35)
