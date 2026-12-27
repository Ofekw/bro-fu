extends Node3D
## What flies up as the canyon lands on its back: a curtain of dust along its far edge, flat jets of it from under the
## cliffs, and loose stones. And what comes off it as it gets up again. Every piece has a place on the map and a height
## above it, so it goes along with the canyon however that leans.

const Arena = preload("res://game/arena.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Part = preload("res://game/view/props/part.gd")

const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
# Dust comes out from under a cliff once for this many square pixels of the map, and never closer together than this.
const ROOM := 42000.0
const APART := 96.0
# How steep the ground is at the foot of a cliff, at least.
const STEEP := 0.5
# How far to either side the far edge shows as it lands, and how far apart the plumes along it are.
const BROAD := 990.0
const GAP := 70.0
# By which share of its life a plume is as long as it gets.
const BURST := 0.22
# How far it reaches to either side, as a share of how long it is.
const GIRTH := 0.32
# How far towards the eye it gets, in units. People are further forward.
const FRONT := 1.2
# How much faster a stone falls after a second, in pixels.
const WEIGHT := 2400.0
# Seconds from one puff to the next while it creaks.
const CREAK := 0.05


class Piece:
	var part: Part
	# Across the map, down it and up from it, in pixels.
	var at: Vector3
	var speed: Vector3
	var pull := Vector3.ZERO
	var size: float
	var life: float
	# Less than 0 until it sets off.
	var age: float
	var turn := 0.0
	# Where a plume points, and how wide and how thick it is next to one that's round.
	var way: Vector3
	var wide := 1.0
	var thick := 1.0
	# For stones and drops.
	var spin := 0.0
	var inks: Array


var _pieces: Array[Piece] = []
var _dust := Part.new(Models.plume(), 160, Look.puffs(), true)
var _stones := Part.new(Models.clod(), 60, Look.blow(), true)
var _drops := Part.new(Models.puff(), 100, Look.blow(), true)
var _dice := RandomNumberGenerator.new()
var _next := 0.0


func _init() -> void:
	for part: Part in [_dust, _stones, _drops]:
		add_child(part)


## It's all gone at once.
func clear() -> void:
	_pieces.clear()
	_finish()


## The canyon is about to go. "soon" goes from 0 to 1.
func creak(arena: Arena, soon: float, dt: float) -> void:
	_next -= dt * soon
	if _next > 0.0:
		return
	_next += CREAK
	var box := _map(arena)
	var foot := Vector2(box.position.x + box.size.x * _dice.randf(), box.end.y)
	_burst(foot, Vector3(_dice.randf_range(-0.8, 0.8), -1, 0.2), _dice.randf_range(18, 44), _dice.randf_range(0.3, 0.5))
	_trickle(arena, box)


## The canyon has landed on its back.
func land(arena: Arena) -> void:
	var box := _map(arena)
	for edge: Vector4 in _edges(arena, box):
		var foot := Vector2(edge.x, edge.y)
		var out := Vector2(edge.z, edge.w)
		for side: int in [-1, 0, 1]:
			_jet(foot, out.rotated(side * 0.44 + _dice.randf_range(-0.12, 0.12)), _dice.randf_range(50, 96) * (1.0 if side else 1.2))
		if _dice.randf() < 0.6:
			_stone(foot, Vector3(out.x * 190, out.y * 190, _dice.randf_range(320, 700)), _dice.randf_range(0.5, 1.1), 0.7).pull.z = -WEIGHT
	# The far edge came down from the highest, so most of it bursts up from there.
	var middle := box.get_center().x
	var count := int(2.0 * BROAD / GAP)
	for i: int in count:
		var side := (i + _dice.randf()) / count * 2.0 - 1.0
		var edge := Vector2(middle + side * BROAD, box.position.y)
		_burst(edge - Vector2(0, _dice.randf_range(0, 40)), Vector3(side * 0.55 + _dice.randf_range(-0.2, 0.2), _dice.randf_range(-0.6, -0.2), 1),
				lerpf(110, 300, pow(_dice.randf(), 1.5)), _dice.randf_range(0.5, 0.68), _dice.randf_range(0.0, 0.03))
		if i % 2:
			_burst(edge, Vector3(side * 1.4, -0.2, 0.6), _dice.randf_range(60, 90), _dice.randf_range(0.4, 0.55)).wide = 1.4
		if i % 3 == 0:
			_stone(edge, Vector3(side * 260 + _dice.randf_range(-160, 160), _dice.randf_range(-200, 90), _dice.randf_range(500, 1050)),
					_dice.randf_range(0.8, 2.0), 0.9).pull.z = -WEIGHT


## It starts to get up, and everything loose slides off.
func shed(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 24:
		var slide := _burst(box.position + box.size * Vector2(_dice.randf(), _dice.randf()), Vector3(_dice.randf_range(-0.3, 0.3), 1, 0.15),
				lerpf(18, 70, pow(_dice.randf(), 2.0)), _dice.randf_range(0.36, 0.6), _dice.randf_range(0.0, 0.3))
		slide.speed.y = 160.0
		slide.pull.y = 1500.0
	for i: int in 12:
		_stone(box.position + box.size * Vector2(_dice.randf(), _dice.randf()), Vector3(_dice.randf_range(-70, 70), 60, 40),
				_dice.randf_range(0.4, 1.0), 0.6, _dice.randf_range(0.0, 0.3)).pull.y = WEIGHT * 0.7


## It stands again.
func lock(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 7:
		var foot := Vector2(box.position.x + box.size.x * (i + _dice.randf()) / 7.0, box.end.y)
		for side: float in [-1.5, 0.0, 1.5]:
			_burst(foot, Vector3(side + _dice.randf_range(-0.4, 0.4), -1, 0.4), _dice.randf_range(36, 100), _dice.randf_range(0.36, 0.52))
	for i: int in 14:
		_trickle(arena, box)


## Somebody's foot comes down in the river.
func splash(at: Vector2) -> void:
	for i: int in 5:
		var drop := _piece(_drops, at + Vector2(_dice.randf_range(-9, 9), _dice.randf_range(-4, 4)),
				Vector3(_dice.randf_range(-75, 75), _dice.randf_range(-35, 35), _dice.randf_range(130, 270)), _dice.randf_range(2.2, 4.0), 0.6)
		drop.inks = [Look.hour.lying.glint, Look.hour.lying.shallow]
		drop.pull.z = -1000.0


## Once a tick. "frame" is how the canyon leans, and "rise" and "nearer" are how far a pixel of height shows up the map
## and towards the eye.
func tick(dt: float, frame: Transform3D, rise := 0.0, nearer := 1.0) -> void:
	if not _pieces:
		return
	for piece: Piece in _pieces:
		piece.age += dt
		if piece.age <= 0.0 or piece.age >= piece.life:
			continue
		piece.speed += piece.pull * dt
		piece.at += piece.speed * dt
		piece.turn += piece.spin * dt
		var share := piece.age / piece.life
		var place := frame * (Vector3(piece.at.x, rise * piece.at.z - piece.at.y, nearer * piece.at.z) / UNIT)
		if piece.part == _dust:
			var ahead := Vector3(piece.way.x, rise * piece.way.z - piece.way.y, nearer * piece.way.z)
			var shape := frame.basis * _shape(piece, share, ahead)
			place.z = minf(place.z, FRONT - maxf(shape.x.z, 0.0) - GIRTH * (absf(shape.y.z) + absf(shape.z.z)))
			_dust.put(Transform3D(shape, place), Color.WHITE, Color(share, 0, 0, 0))
		elif piece.at.z < 0.0:
			piece.age = piece.life
		else:
			var size := piece.size * minf(1.0, (1.0 - share) * 6.0) / UNIT
			place.z = minf(place.z, FRONT)
			piece.part.put(Transform3D(Basis(Vector3.BACK, piece.turn).scaled(Vector3.ONE * size), place), piece.inks[0], piece.inks[1])
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < piece.life)
	_finish()


func _finish() -> void:
	for part: Part in [_dust, _stones, _drops]:
		part.finish()


# A plume shoots out at once and then hardly gets any longer. Its lumps go one by one, which is up to the shader.
static func _shape(piece: Piece, share: float, ahead: Vector3) -> Basis:
	var reach := 1.0 - pow(1.0 - minf(share / BURST, 1.0), 3.0)
	var long := piece.size * lerpf(0.3, 1.0, reach) * (1.0 + 0.15 * share) * ahead.length() / UNIT
	var width := piece.size * piece.wide * (0.55 + 0.45 * reach + 0.35 * share) / UNIT
	ahead = ahead.normalized()
	var across := Vector3.BACK.cross(ahead)
	across = across.normalized() if across.length() > 0.05 else Vector3.RIGHT
	return Basis(ahead * long, across * width, ahead.cross(across) * width * piece.thick) * Basis(Vector3.RIGHT, piece.turn)


# Places in the open right at the foot of a cliff, and the way out from under it.
func _edges(arena: Arena, box: Rect2) -> PackedVector4Array:
	var all := PackedVector4Array()
	var most := int(box.get_area() / ROOM)
	for i: int in most * 14:
		var at := box.position + box.size * Vector2(_dice.randf(), _dice.randf())
		var way := -arena.relief.slope(at)
		if way.length() < STEEP or arena.ground.at(at) != Arena.Ground.AIR:
			continue
		var clear := true
		for other: Vector4 in all:
			clear = clear and at.distance_to(Vector2(other.x, other.y)) > APART
		if clear:
			way = way.normalized()
			all.append(Vector4(at.x, at.y, way.x, way.y))
			if all.size() == most:
				break
	return all


# The lap of the map in the middle of the view.
func _map(arena: Arena) -> Rect2:
	var middle := arena.view.affine_inverse() * (SCREEN * 0.5)
	return Rect2(middle.x - arena.width * 0.5, Arena.TOP, arena.width, arena.height)


# A little of it comes down from under a ledge.
func _trickle(arena: Arena, box: Rect2) -> void:
	for i: int in 12:
		var at := box.position + box.size * Vector2(_dice.randf(), _dice.randf())
		if arena.ground.at(at) != Arena.Ground.AIR and arena.ground.at(at + Vector2(0, 16)) == Arena.Ground.AIR:
			var trickle := _burst(at + Vector2(0, 12), Vector3(_dice.randf_range(-0.2, 0.2), 1, 0.1), _dice.randf_range(12, 28), _dice.randf_range(0.3, 0.55))
			trickle.pull.y = 700.0
			return


# A round plume that bursts out of its foot at a place on the map.
func _burst(at: Vector2, way: Vector3, long: float, life: float, late := 0.0) -> Piece:
	way = way.normalized()
	var piece := _piece(_dust, at, way * long * 0.3, long, life, late)
	piece.way = way
	piece.turn = _dice.randf_range(0.0, TAU)
	return piece


# A flat one that shoots out along the ground.
func _jet(at: Vector2, way: Vector2, long: float) -> void:
	var piece := _burst(at, Vector3(way.x, way.y, 0.06), long, _dice.randf_range(0.35, 0.45))
	piece.thick = 0.3
	piece.turn = PI * _dice.randi_range(0, 1)


func _stone(at: Vector2, speed: Vector3, size: float, life: float, late := 0.0) -> Piece:
	var piece := _piece(_stones, at, speed, size, life, late)
	var inks: Array = Look.hour.slam.stones
	piece.inks = inks[_dice.randi() % inks.size()]
	piece.turn = _dice.randf_range(0.0, TAU)
	piece.spin = _dice.randf_range(-14, 14)
	return piece


func _piece(part: Part, at: Vector2, speed: Vector3, size: float, life: float, late := 0.0) -> Piece:
	var piece := Piece.new()
	piece.part = part
	piece.at = Vector3(at.x, at.y, 0.0)
	piece.speed = speed
	piece.size = size
	piece.life = life
	piece.age = -late
	_pieces.append(piece)
	return piece