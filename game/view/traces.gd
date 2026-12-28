## Splinters that fly off where two fists meet, where a sword is knocked out of a hand, and where a pair of boots hits the floor.
extends "res://game/view/air.gd"

const Fall = preload("res://game/view/fall.gd")
const Rules = preload("res://game/rules.gd")

# How much room a punch and a dive take, for whatever has to stay out of their way (see ui/marks.gd): where a punch starts and ends,
# counted from the middle of whoever throws it, half the size of the spot where a dive ends and how much a rim round it adds, and
# how far a dive gets that ends nowhere, in seconds.
const PUNCH := Vector2(34, 116)
const PLATE := Vector2(24, 6)
const DARK := Vector2(6.5, 4)
const SOON := 0.3

var _splinters := _part(Models.splinter(), 128)
var _bits: Array[Bit] = []
var _dice := RandomNumberGenerator.new()


# One that points the way it flies and shrinks away.
class Bit:
	var pos: Vector2
	var velocity: Vector2
	var size: float
	var life: float
	var age := 0.0

	func _init(at: Vector2, way: Vector2, large: float, time: float) -> void:
		pos = at
		velocity = way
		size = large
		life = time


func show_match(flat: Overlay) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	super(flat)
	_clear()
	if _series:
		_series.event.connect(_event)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_draw_bits(dt)
	for part: Part in _parts:
		part.finish()


func _clear() -> void:
	_bits.clear()
	_dice.seed = _arena.map_seed if _arena else 1


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	at = Fall.moved(_series, kind, actor, target, at)
	match kind:
		&"map":
			_arena = _series.arena
			_clear()
		&"world" when Rules.turns(value):
			_clear()
		&"thud":
			_spray(at, 7, 170.0, 0.7, 0.28)
		&"clash" when value != 1:
			meet(actor, target, at)
		&"disarm":
			_spray(Fall.seen(_series.fighters[_series.players.find(target)].sword), 4, 260.0, 0.8, 0.2)


## Two swords in two hands cross here, and that's for whoever shows them to say. See Actors.met.
func meet(_one: int, _other: int, at: Vector2) -> void:
	_spray(at, 9, 320.0, 1.1, 0.26)


func _spray(at: Vector2, count: int, speed: float, size: float, life: float) -> void:
	for i: int in count:
		var way := Vector2.from_angle(TAU * (i + _dice.randf()) / count)
		_bits.append(Bit.new(at, way * speed * _dice.randf_range(0.7, 1.3), size, life))


func _draw_bits(dt: float) -> void:
	for i: int in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		var form := Basis(Vector3.BACK, -bit.velocity.angle()) * (bit.size * minf(1.0, 2.0 - 2.0 * bit.age / bit.life))
		for shift: Vector2 in _shifts(Rect2(bit.pos, Vector2.ZERO).grow(30)):
			_splinters.put(Transform3D(form, _spot(bit.pos + shift, DEPTH)), Color(Look.PAPER, 0))
		bit.pos += bit.velocity * dt
		bit.age += dt
		if bit.age >= bit.life:
			_bits.remove_at(i)
