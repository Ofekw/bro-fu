extends Node3D
## Somebody who has just been cut in two or trodden flat in a menu, the way it looks in a match: the game's own wreck, on a floor of
## its own and as big as the fighters here.

const Actors = preload("res://game/view/actors.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Surfaces = preload("res://game/view/crew/surfaces.gd")
const Wreck = preload("res://game/view/crew/wreck.gd")

# How wide the floor is and where, in the simulation's pixels, so that nothing ever gets to its end.
const WIDE := 4000.0
const STANDS := 2000.0
# How far the halves fly next to a match, sideways and up. A menu's stage is small and has signs above it.
const SHORT := Vector2(0.45, 0.36)
# Between which two places everything of him stays, in a menu's units: the ends of the picture.
const ROOM := Vector2(-20, 20)
# How long the picture stands still when somebody dies (Series.CUT_FREEZE).
const STILL := 0.1


class Floor extends "res://game/arena.gd":
	# Not the parent's, because that one digs a whole canyon.
	func _init(across: float, stands: float) -> void:
		rules = Rules.new()
		width = across
		# So that Surfaces.middle() is the floor.
		bottom = stands * 2.0 - TOP
		height = bottom - TOP
		view = Transform2D(0.0, Vector2((SCREEN.x - across) * 0.5, 0.0))
		platforms = [Platform.new(across * 0.5, stands, across, Kind.ROCK)]


var wreck: Wreck
var _id := -1
var _waits := 0.0
var _short := SHORT
var _room := ROOM
var _floor := Floor.new(WIDE, STANDS)
var _surfaces := Surfaces.new(_floor)
var _dice := RandomNumberGenerator.new()


# How many of a menu's units are one of a match's, for whoever stands there.
static func large(model: FighterModel) -> float:
	return model.scale.y / Actors.SIZE


# How high above the ground the boots end up of whoever has just trodden that one flat.
static func treads(model: FighterModel) -> float:
	return Actors.TREADS / FighterModel.UNIT * large(model)


# Takes the body of whoever a model shows, right where it stands. The model has a new one at once. "way" is the blow's, y down,
# "short" how far his halves fly, and "room" where they have to stay.
func fall(model: FighterModel, id: int, how: StringName, way: Vector2, short := SHORT, room := ROOM) -> void:
	clear()
	_id = id
	var body := Fighter.new(id, id, Vector2(WIDE * 0.5, STANDS), _floor)
	body.ko_how = how
	body.impact = way * 300.0
	model._fall(body)
	var left: FighterModel.Remains = FighterModel.fallen.pop_back()
	var big := large(model)
	scale = Vector3.ONE * big
	position = model.position - left.place * big
	wreck = Wreck.new(left, Actors.SIZE, _surfaces, _dice, Wreck.Style.PANCAKE if how == &"stomp" else Wreck.Style.CUT)
	# In a match the blood comes first, and nobody flies before that.
	wreck.ways.clear()
	_waits = STILL
	_short = short
	_room = (room - Vector2.ONE * position.x) * FighterModel.UNIT / big
	add_child(wreck)


# False once nothing is left.
func tick(dt: float) -> bool:
	if not wreck:
		return false
	if _waits > 0.0:
		_waits -= dt
		wreck.slide(dt)
		return true
	var whole := wreck.parting()
	var stays := wreck.tick(dt)
	if whole and not wreck.parting():
		_rein_in()
	for piece: Wreck.Piece in wreck.pieces:
		_keep_in(piece)
	if not stays:
		clear()
	return stays


# As far as he'd be after so many seconds, for a picture in which nothing moves.
func skip(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		tick(1.0 / 60.0)


func _rein_in() -> void:
	for piece: Wreck.Piece in wreck.pieces:
		piece.go *= Vector3(_short.x, _short.y, 1.0)


# Legs that march off and whoever rolls over get no further than the end of their room.
func _keep_in(piece: Wreck.Piece) -> void:
	var at := clampf(piece.at.x, _room.x + piece.reach(Vector3.LEFT), _room.y - piece.reach(Vector3.RIGHT))
	if at != piece.at.x:
		piece.at.x = at
		piece.go.x = 0.0


# Lets it sink into the floor, which takes half a second.
func sink() -> void:
	if wreck:
		wreck.bury(_id)


func clear() -> void:
	if wreck:
		wreck.queue_free()
		wreck = null
