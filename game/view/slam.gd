extends Node3D
## What flies up as the canyon lands on its back: a bank of dust along the line where the ground ends for now, and loose
## stones. And what comes off it as it gets up again. Every piece has a place on the map and a height above it, so it goes
## along with the canyon however that leans.

const Arena = preload("res://game/arena.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Part = preload("res://game/view/props/part.gd")

const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
# The heaps of the bank, one row behind the other: how many there are, how far they go to either side, how high they are at
# least and at most, and how much paler they are. The second to the fourth are shares of how tall the map is.
const ROWS := [[11, 0.22, 0.14, 0.2, 0.0], [15, 0.15, 0.06, 0.1, 0.22]]
# How far the bank goes to either side, as the same kind of share, and how much larger it gets for every map it's further
# away, so that it stays as large on the screen.
const BROAD := 1.5
const GROWS := 0.22
# A stone comes loose from under a cliff for this many square pixels of the map, and never closer together than this.
const ROOM := 42000.0
const APART := 96.0
# How steep the ground is at the foot of a cliff, at least.
const STEEP := 0.5
# How far towards the eye it gets, in units. People are further forward.
const FRONT := 1.2
# How much faster a stone falls after a second, in pixels, and sand.
const WEIGHT := 2400.0
const SLIDE := 900.0
# How long running sand is for every pixel it goes in a second, and at least and at most.
const POUR := 0.1
const LENGTH := Vector2(8, 110)
# How wide and how thick a small heap is next to how high it is.
const FLAT := Vector3(2.4, 1.0, 1.2)
# Seconds from one trickle to the next while it creaks.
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
	var axis := Vector3.BACK
	var turn := 0.0
	var spin := 0.0
	var inks: Array


var _pieces: Array[Piece] = []
var _dust := Part.new(Models.heap(), 40, Look.puffs(), true)
var _stones := Part.new(Models.chunk(), 60, Look.blow(), true)
var _sand := Part.new(Models.stream(), 120, Look.blow(), true)
var _drops := Part.new(Models.puff(), 100, Look.blow(), true)
var _dice := RandomNumberGenerator.new()
var _next := 0.0


func _init() -> void:
	for part: Part in [_dust, _stones, _sand, _drops]:
		add_child(part)


## It's all gone at once.
func clear() -> void:
	_pieces.clear()
	_finish()


## The canyon is about to go. "soon" goes from 0 to 1.
func creak(arena: Arena, soon: float, dt: float) -> void:
	_next -= dt * soon
	if _next <= 0.0:
		_next += CREAK
		_trickle(arena, _map(arena))


## The canyon has landed on its back.
func land(arena: Arena) -> void:
	var box := _map(arena)
	for edge: Vector4 in _edges(arena, box):
		for i: int in _dice.randi_range(1, 2):
			var out := Vector2(edge.z, edge.w) * _dice.randf_range(120, 220)
			_stone(Vector2(edge.x, edge.y), Vector3(out.x, out.y, _dice.randf_range(320, 700)), _dice.randf_range(0.5, 1.1), 0.7).pull.z = -WEIGHT
	# The far edge came down from the highest.
	for i: int in 12:
		var side := (i + _dice.randf()) / 6.0 - 1.0
		_stone(Vector2(box.get_center().x + side * BROAD * box.size.y, box.position.y),
				Vector3(side * 260 + _dice.randf_range(-160, 160), _dice.randf_range(-200, 90), _dice.randf_range(500, 1050)),
				_dice.randf_range(0.8, 2.0), 0.9).pull.z = -WEIGHT


## Once a tick while there's a bank of dust where the ground ends, so many maps from the near edge. "frame" is how the ground
## lies there, "up" how much of the bank has come up, and "gone" how much of it has settled.
func bank(arena: Arena, frame: Transform3D, laps: float, up: float, gone: float) -> void:
	var box := _map(arena)
	var grown := box.size.y * (1.0 + GROWS * (laps - 1.0))
	# The same heaps every time.
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for row: Array in ROWS:
		var count: int = row[0]
		for i: int in count:
			var side := (i + dice.randf_range(0.2, 0.8)) / count * 2.0 - 1.0
			var wide: float = row[1] * dice.randf_range(0.85, 1.2) * grown
			var high := dice.randf_range(row[2], row[3]) * lerpf(1.25, 0.7, absf(side)) * grown
			var own := dice.randf()
			var come := 1.0 - pow(1.0 - clampf(up * 1.4 - own * 0.4, 0.0, 1.0), 3.0)
			# They stand upright right behind the edge, whichever way the ground leans.
			var foot := frame * (Vector3(box.get_center().x + side * BROAD * grown, box.size.y * laps - box.end.y, 0) / UNIT)
			foot += Vector3(0, -0.08 * high, -0.36 * wide) / UNIT
			_dust.put(Transform3D(Basis.from_scale(Vector3(wide, high, wide * 0.5) / UNIT), foot), Color.WHITE,
					Color(gone, come, row[4], own + laps * 0.35))


## It starts to get up, and everything loose slides off.
func shed(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 22:
		_trickle(arena, box, _dice.randf_range(0.0, 0.35))
	for i: int in 12:
		_stone(box.position + box.size * Vector2(_dice.randf(), _dice.randf()), Vector3(_dice.randf_range(-70, 70), 60, 40),
				_dice.randf_range(0.4, 1.0), 0.6, _dice.randf_range(0.0, 0.3)).pull.y = WEIGHT * 0.7


## It stands again.
func lock(arena: Arena) -> void:
	var box := _map(arena)
	for i: int in 9:
		var foot := Vector2(box.position.x + box.size.x * (i + _dice.randf()) / 9.0, box.end.y)
		_piece(_dust, foot, Vector3.ZERO, _dice.randf_range(14, 38), _dice.randf_range(0.4, 0.5)).turn = _dice.randf()
	for i: int in 16:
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
			_dust.put(Transform3D(Basis.from_scale(FLAT * piece.size / UNIT), place), Color.WHITE, Color(share, smoothstep(0.0, 0.25, share), 0.1, piece.turn))
		elif piece.part == _sand:
			var along := frame.basis * Vector3.DOWN * clampf(piece.speed.y * POUR, LENGTH.x, LENGTH.y) / UNIT
			var across := Vector3.RIGHT * piece.size * minf(1.0, (1.0 - share) * 3.0) / UNIT
			_sand.put(Transform3D(Basis(along, across, along.cross(across).normalized()), place), piece.inks[0], piece.inks[1])
		elif piece.at.z < 0.0:
			piece.age = piece.life
		else:
			var size := piece.size * minf(1.0, (1.0 - share) * 6.0) / UNIT
			place.z = minf(place.z, FRONT)
			piece.part.put(Transform3D(Basis(piece.axis, piece.turn).scaled(Vector3.ONE * size), place), piece.inks[0], piece.inks[1])
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < piece.life)
	_finish()


func _finish() -> void:
	for part: Part in [_dust, _stones, _sand, _drops]:
		part.finish()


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


# A little sand runs down from under a ledge, in one stream or a few that aren't alike.
func _trickle(arena: Arena, box: Rect2, late := 0.0) -> void:
	for i: int in 12:
		var at := box.position + box.size * Vector2(_dice.randf(), _dice.randf())
		if arena.ground.at(at) == Arena.Ground.AIR or arena.ground.at(at + Vector2(0, 16)) != Arena.Ground.AIR:
			continue
		var aside := 0.0
		for k: int in _dice.randi_range(1, 3):
			var stream := _piece(_sand, at + Vector2(aside, _dice.randf_range(6, 14)), Vector3(0, _dice.randf_range(20, 150), 0),
					_dice.randf_range(1.6, 5.4), _dice.randf_range(0.25, 0.6), late + _dice.randf_range(0.0, 0.14))
			aside = _dice.randf_range(4, 13) * (1 if k else -1)
			stream.at.z = 3.0
			stream.pull.y = SLIDE
			stream.inks = [Look.hour.slam.dust[0].lerp(Look.hour.slam.dust[1], 0.6), Look.hour.slam.dust[1]]
		return


func _stone(at: Vector2, speed: Vector3, size: float, life: float, late := 0.0) -> Piece:
	var piece := _piece(_stones, at, speed, size, life, late)
	piece.inks = Look.hour.slam.stones[_dice.randi() % Look.hour.slam.stones.size()]
	piece.axis = Vector3(_dice.randf_range(-1, 1), _dice.randf_range(-1, 1), _dice.randf_range(0.2, 1)).normalized()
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
