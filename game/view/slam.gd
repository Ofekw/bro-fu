extends Node3D
## What flies up as the canyon lands on its back: dust that shoots out from under the edges of the rock, a bank of it
## that rolls away behind the far edge, and loose stones. And what comes off it as it gets up again. Every piece has a
## place on the map and a height above it, so it goes along with the canyon however that leans.

const Arena = preload("res://game/arena.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Part = preload("res://game/view/props/part.gd")

const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
# Dust comes out from under the rock once for this many square pixels of the map, and never closer together than this.
const ROOM := 42000.0
const APART := 96.0
# How steep the ground is at the foot of a cliff, at least.
const STEEP := 0.5
# How many lumps make the bank behind the far edge.
const BANK := 10
# How fast dust is when it's stretched as long as it gets, in pixels per second.
const QUICK := 700.0
# How far towards the eye it gets, in units. People are further forward.
const FRONT := 1.2
# How much faster a stone falls after a second, in pixels.
const WEIGHT := 2400.0
# Seconds from one puff to the next while it creaks.
const CREAK := 0.05


class Piece:
	# Across the map, down it and up from it, in pixels.
	var at: Vector3
	var speed: Vector3
	var pull := Vector3.ZERO
	# How much of its speed it loses in a second.
	var drag := 0.0
	var size: float
	var inks: Array
	var stone := false
	# Whether it's gone when it comes down.
	var falls := false
	var turn := 0.0
	var spin := 0.0
	var life: float
	# Less than 0 until it sets off.
	var age: float

	# It puffs up at once and then takes its time to go.
	func grown() -> float:
		var share := age / life
		if falls:
			return minf(1.0, (1.0 - share) * 6.0)
		return (1.0 - pow(1.0 - minf(share / 0.3, 1.0), 3.0)) * (1.0 - pow(maxf(share - 0.35, 0.0) / 0.65, 2.0))


var _pieces: Array[Piece] = []
var _puffs := Part.new(Models.billow(), 150, Look.blow(), true)
var _stones := Part.new(Models.clod(), 60, Look.blow(), true)
var _dice := RandomNumberGenerator.new()
var _next := 0.0


func _init() -> void:
	add_child(_puffs)
	add_child(_stones)


## It's all gone at once.
func clear() -> void:
	_pieces.clear()
	_puffs.finish()
	_stones.finish()


## The canyon is about to go. "soon" goes from 0 to 1.
func creak(arena: Arena, soon: float, dt: float) -> void:
	_next -= dt * soon
	if _next > 0.0:
		return
	_next += CREAK
	var box := _map(arena)
	var side := _dice.randf_range(-1, 1)
	var foot := Vector2(box.position.x + box.size.x * _dice.randf(), box.end.y)
	_puff(foot, Vector3(side * 90, _dice.randf_range(-200, -60), 30), _dice.randf_range(7, 17), _dice.randf_range(0.3, 0.5))
	_trickle(arena, box)


## The canyon has landed on its back.
func land(arena: Arena) -> void:
	var box := _map(arena)
	for edge: Vector4 in _edges(arena, box):
		_gust(Vector2(edge.x, edge.y), Vector2(edge.z, edge.w), 1.0)
		if _dice.randf() < 0.6:
			_stone(Vector2(edge.x, edge.y), Vector3(edge.z * 190, edge.w * 190, _dice.randf_range(320, 700)), _dice.randf_range(0.5, 1.1), 0.7).pull.z = -WEIGHT
	# The far edge came down from the highest, so most of it rolls away from there.
	for i: int in BANK:
		var side := (i + _dice.randf_range(0.1, 0.9)) / BANK * 2.0 - 1.0
		var at := Vector2(box.get_center().x + side * box.size.x * 0.52, box.position.y)
		var size := _dice.randf_range(46, 104)
		_puff(at - Vector2(0, size * 0.5), Vector3(side * 380, _dice.randf_range(-380, -120), _dice.randf_range(120, 420)), size,
				_dice.randf_range(0.42, 0.72), _dice.randf_range(0.0, 0.04))
		_puff(at, Vector3(side * 700 + _dice.randf_range(-160, 160), _dice.randf_range(-620, -260), _dice.randf_range(420, 980)),
				_dice.randf_range(12, 30), _dice.randf_range(0.3, 0.5))


## It starts to get up, and everything loose slides off.
func shed(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 24:
		_puff(box.position + box.size * Vector2(_dice.randf(), _dice.randf()), Vector3(_dice.randf_range(-50, 50), 160, _dice.randf_range(10, 60)),
				lerpf(7, 28, pow(_dice.randf(), 2.0)), _dice.randf_range(0.36, 0.6), _dice.randf_range(0.0, 0.3)).pull.y = 1500.0
	for i: int in 12:
		_stone(box.position + box.size * Vector2(_dice.randf(), _dice.randf()), Vector3(_dice.randf_range(-70, 70), 60, 40),
				_dice.randf_range(0.4, 1.0), 0.6, _dice.randf_range(0.0, 0.3)).pull.y = WEIGHT * 0.7


## It stands again.
func lock(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 6:
		var at := Vector2(box.position.x + box.size.x * (i + _dice.randf()) / 6.0, box.end.y)
		_gust(at, Vector2(1, -0.1), 1.2)
		_gust(at, Vector2(-1, -0.1), 1.2)
	for i: int in 14:
		_trickle(arena, box)


## Somebody's foot comes down in the river.
func splash(at: Vector2) -> void:
	for i: int in 5:
		var drop := _piece(at + Vector2(_dice.randf_range(-9, 9), _dice.randf_range(-4, 4)),
				Vector3(_dice.randf_range(-75, 75), _dice.randf_range(-35, 35), _dice.randf_range(130, 270)), _dice.randf_range(2.2, 4.0), 0.6, 0.0)
		drop.inks = [Look.hour.lying.glint, Look.hour.lying.shallow]
		drop.pull.z = -1000.0
		drop.falls = true


## Once a tick. "frame" is how the canyon leans, "rise" and "nearer" how far a pixel of height shows up the map and
## towards the eye, and "thick" how deep the dust is, as a share of how wide it is.
func tick(dt: float, frame: Transform3D, rise := 0.0, nearer := 1.0, thick := 1.0) -> void:
	if not _pieces:
		return
	for piece: Piece in _pieces:
		piece.age += dt
		if piece.age <= 0.0 or piece.age >= piece.life:
			continue
		piece.speed = piece.speed * exp(-piece.drag * dt) + piece.pull * dt
		piece.at += piece.speed * dt
		piece.turn += piece.spin * dt
		if piece.falls and piece.at.z < 0.0:
			piece.age = piece.life
			continue
		var size := piece.size * piece.grown() / UNIT
		var shape := Basis(Vector3.BACK, piece.turn).scaled(Vector3.ONE * size)
		if not piece.falls:
			var way := Vector3(piece.speed.x, rise * piece.speed.z - piece.speed.y, nearer * piece.speed.z)
			shape = frame.basis * _along(way, piece.turn, thick).scaled(Vector3.ONE * size)
		var place := frame * (Vector3(piece.at.x, rise * piece.at.z - piece.at.y, nearer * piece.at.z) / UNIT)
		place.z = minf(place.z, FRONT - Vector3(shape.x.z, shape.y.z, shape.z.z).length())
		(_stones if piece.stone else _puffs).put(Transform3D(shape, place), piece.inks[0], piece.inks[1])
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < piece.life)
	_puffs.finish()
	_stones.finish()


# Dust is flat and long while it's fast, and gets round as it slows down.
static func _along(way: Vector3, turn: float, thick: float) -> Basis:
	var fast := minf(way.length() / QUICK, 1.0)
	var ahead := way.normalized()
	var across := Vector3.BACK.cross(ahead)
	across = across.normalized() if across.length() > 0.05 else Vector3.RIGHT
	var long := Vector3(lerpf(1.1, 1.9, fast), lerpf(1.0, 0.6, fast), lerpf(0.75, 0.45, fast) * thick)
	return Basis(ahead, across, ahead.cross(across)) * Basis.from_scale(long) * Basis(Vector3.RIGHT, turn)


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


# Big and slow where it comes from, small and fast further out.
func _gust(at: Vector2, way: Vector2, force: float) -> void:
	_puff(at, Vector3(way.x, way.y, 0.1) * _dice.randf_range(260, 420) * force, _dice.randf_range(18, 34) * force, _dice.randf_range(0.4, 0.62))
	for side: float in [-1.0, 1.0]:
		var out := way.rotated(side * _dice.randf_range(0.1, 0.5))
		_puff(at + out * 10, Vector3(out.x, out.y, 0.06) * _dice.randf_range(560, 960) * force, _dice.randf_range(7, 16) * force, _dice.randf_range(0.28, 0.44))


# The lap of the map in the middle of the view.
func _map(arena: Arena) -> Rect2:
	var middle := arena.view.affine_inverse() * (SCREEN * 0.5)
	return Rect2(middle.x - arena.width * 0.5, Arena.TOP, arena.width, arena.height)


# A little of it comes down from under a ledge.
func _trickle(arena: Arena, box: Rect2) -> void:
	for i: int in 12:
		var at := box.position + box.size * Vector2(_dice.randf(), _dice.randf())
		if arena.ground.at(at) != Arena.Ground.AIR and arena.ground.at(at + Vector2(0, 16)) == Arena.Ground.AIR:
			_puff(at + Vector2(0, 14), Vector3(_dice.randf_range(-14, 14), 40, 10), _dice.randf_range(4, 10), _dice.randf_range(0.3, 0.55)).pull.y = 700.0
			return


func _puff(at: Vector2, speed: Vector3, size: float, life: float, late := 0.0) -> Piece:
	var piece := _piece(at, speed, size, life, late)
	var inks: Array = Look.hour.slam.dust
	piece.inks = [inks[0].lerp(inks[1], _dice.randf() * 0.35), inks[1]]
	piece.drag = 5.0
	piece.turn = _dice.randf_range(0.0, TAU)
	return piece


func _stone(at: Vector2, speed: Vector3, size: float, life: float, late := 0.0) -> Piece:
	var piece := _piece(at, speed, size, life, late)
	var inks: Array = Look.hour.slam.stones
	piece.inks = inks[_dice.randi() % inks.size()]
	piece.stone = true
	piece.falls = true
	piece.turn = _dice.randf_range(0.0, TAU)
	piece.spin = _dice.randf_range(-14, 14)
	return piece


func _piece(at: Vector2, speed: Vector3, size: float, life: float, late: float) -> Piece:
	var piece := Piece.new()
	piece.at = Vector3(at.x, at.y, 0.0)
	piece.speed = speed
	piece.size = size
	piece.life = life
	piece.age = -late
	_pieces.append(piece)
	return piece
