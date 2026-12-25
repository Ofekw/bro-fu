extends Node3D
## The fighters on the stage, as models. A seat whose model isn't finished yet is still
## drawn flat, by overlay.gd.

const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Look = preload("res://game/view/look.gd")
const Series = preload("res://game/series.gd")

const MODELLED: Array[int] = [0, 1, 3]
# Taller than the 32 px hitbox. A shot lands within 22 px of the body's middle, so a figure
# this size still only gets hit where it is.
const SIZE := 1.35
# A body this many pixels from a seam shows on the far side of the world too.
const REACH := 112.0
# How far apart fighters stand from front to back, so two on one spot don't cut through each other.
const APART := 1.0

var series: Series
var _models: Dictionary[int, FighterModel] = {}
var _clock := 0.0


func show_match(game: Series) -> void:
	series = game
	for id: int in _models:
		_models[id].queue_free()
	_models.clear()
	if not series:
		return
	for body: Fighter in series.fighters:
		if body.id in MODELLED:
			_models[body.id] = FighterModel.build(body.id, body.power)
			_models[body.id].scale = Vector3.ONE * SIZE
			add_child(_models[body.id])
	tick(1.0 / Engine.physics_ticks_per_second)


# Night puts a neon edge on them, and day a bolder outline.
func dress(night: bool) -> void:
	for id: int in _models:
		_models[id].paint(&"edge", Look.hour.edge)
		_models[id].paint(&"rim_ink", Vector3(1.0, 0.42, 0.95) if night else Vector3(0.75, 0.95, 1.0))
		_models[id].paint(&"rim", 0.75 if night else 0.35)


func tick(dt: float) -> void:
	if not series:
		return
	_clock += dt
	var victor := -1
	if series.phase == Series.Phase.RESULT:
		victor = series.round_winner
	elif series.phase == Series.Phase.DONE:
		victor = series.winner
	for body: Fighter in series.fighters:
		if body.id not in _models:
			continue
		var model := _models[body.id]
		model.winner = body.side == victor
		# The model lowers itself by "settle", but at its own size.
		var feet := body.pos.y - body.settle * (SIZE - 1.0)
		model.position = Vector3(body.pos.x, -feet, 0) / FighterModel.UNIT
		model.pose(body, dt)
		model.echo(_copies(body.center()))
		model.paint(&"wash", _wash(body))


# Moves each fighter nearer the eye than the last and shrinks them to match, which leaves
# everyone where they were on screen. Call it once the camera has moved.
func line_up(eye: Vector3) -> void:
	for id: int in _models:
		var share := 1.0 - id * APART / eye.z
		_models[id].position = eye.lerp(_models[id].position, share)
		_models[id].scale = Vector3.ONE * SIZE * share


# Where the same body shows again, in the model's own units, for each seam it is close to.
func _copies(point: Vector2) -> PackedVector3Array:
	var arena := series.arena
	var across := 0.0
	var along := 0.0
	if point.x < REACH:
		across = arena.width
	elif point.x > arena.width - REACH:
		across = -arena.width
	if point.y < arena.TOP + REACH:
		along = -arena.height
	elif point.y > arena.bottom - REACH:
		along = arena.height
	var copies := PackedVector3Array()
	if across:
		copies.append(Vector3(across, 0, 0))
	if along:
		copies.append(Vector3(0, along, 0))
	if across and along:
		copies.append(Vector3(across, along, 0))
	for i: int in copies.size():
		copies[i] /= FighterModel.UNIT * SIZE
	return copies


# The colour that floods a body for a moment, and how much of it.
func _wash(body: Fighter) -> Color:
	if body.protection > 0:
		return Color(Look.HOT, 0.9 * body.protection / Fighter.SHIELD_FLASH)
	if body.perfect_flash > 0:
		return Color(Look.POWER[1], minf(0.8, body.perfect_flash * 5.0))
	if body.entry > 0:
		return Color(Look.PAPER, 0.35 + 0.25 * sin(_clock * 34.0))
	if body.frost > 0:
		return Color(Look.POWER[4], 0.5 * minf(1.0, body.frost * 5.0))
	return Color(1, 1, 1, 0)
