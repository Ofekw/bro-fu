extends MultiMeshInstance3D
## Paper for whoever won. Some of it is thrown up on both sides of them and the rest comes down out of
## the sky. It sways as it sinks, and stays where it lands.

const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")

# How many pieces there are, and how many of them are thrown.
const MANY := 240
const THROWN := 90
# In units and seconds, each from the least to the most: how fast a piece is thrown, how fast it sinks,
# how high above the picture the others start, and how far back or forward they are.
const PACE := Vector2(10, 18)
const SINKS := Vector2(2.6, 4.4)
const HIGH := Vector2(17, 40)
const DEEP := Vector2(-6, 4.5)
# How far from the middle the others come down at the most.
const SPREAD := 20.0
# How much speed a thrown piece loses each second, sideways and up.
const SLOWS := Vector2(3, 14)
# How far back a column reaches.
const COLUMN := 3.0
# How far above the ground a piece lies, and how much it leans there. Flat, it would hardly show.
const FLOOR := 0.1
const LEANS := 1.15

var _age := 0.0
var _spots := PackedVector3Array()
var _paces := PackedVector3Array()
var _sinks := PackedFloat32Array()
# The angle each piece starts at, which also sets when it sways.
var _turns := PackedFloat32Array()
var _floors := PackedFloat32Array()
var _down := PackedByteArray()
var _random := RandomNumberGenerator.new()


func build() -> void:
	var paper := Shape.new()
	var a := Vector3(0, 0.32, 0)
	var b := Vector3(0.2, 0, 0)
	# Both of its sides can be seen.
	paper.quad(a, b, -a, -b, Color.WHITE)
	paper.quad(-b, -a, b, a, Color.WHITE)
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_colors = true
	copies.mesh = paper.mesh()
	copies.instance_count = MANY
	multimesh = copies
	material_override = Look.paint()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The engine sizes this box before the paper moves.
	custom_aabb = AABB(Vector3.ONE * -45.0, Vector3.ONE * 90.0)
	_spots.resize(MANY)
	_paces.resize(MANY)
	_sinks.resize(MANY)
	_turns.resize(MANY)
	_floors.resize(MANY)
	_down.resize(MANY)
	visible = false


# Throws some of it up on both sides of a spot, that far from it, and lets go of the rest high above.
# Every one of the "tops" it can land on is where that begins and ends and how high it is.
func burst(at: Vector3, reach: float, colors: Array[Color], tops: Array[Vector3]) -> void:
	_random.seed = 5
	_age = 0.0
	visible = true
	for i: int in MANY:
		var spot := Vector3(_random.randf_range(-SPREAD, SPREAD), _random.randf_range(HIGH.x, HIGH.y), _random.randf_range(DEEP.x, DEEP.y))
		var pace := Vector3.ZERO
		if i < THROWN:
			var side := 1.0 if i % 2 else -1.0
			spot = at + Vector3(side * reach, 0, _random.randf_range(-2.0, 1.2))
			pace = Vector3(side * _random.randf_range(-2.5, 5.0), _random.randf_range(PACE.x, PACE.y), 0)
		_spots[i] = spot
		_paces[i] = pace
		_sinks[i] = _random.randf_range(SINKS.x, SINKS.y)
		_turns[i] = _random.randf() * TAU
		_down[i] = 0
		_floors[i] = FLOOR
		var lands := spot.x + pace.x * absf(pace.x) * 0.5 / SLOWS.x
		for top: Vector3 in tops:
			if lands > top.x and lands < top.y and spot.z < 0.0 and spot.z > -COLUMN:
				_floors[i] = top.z + FLOOR
		multimesh.set_instance_color(i, colors[(i >> 1) % colors.size()])


# "size" makes every piece smaller once the page goes.
func tick(dt: float, size: float) -> void:
	if not visible:
		return
	_age += dt
	for i: int in MANY:
		if _down[i] and size == 1.0:
			continue
		var turn := _turns[i]
		var pace := _paces[i]
		pace.x = move_toward(pace.x, 0.0, SLOWS.x * dt)
		pace.y = maxf(pace.y - SLOWS.y * dt, -_sinks[i])
		_paces[i] = pace
		var spot := _spots[i] + pace * dt
		var way := Vector3(_age * 5.0 + turn, turn * 3.0, _age * 3.0)
		if spot.y <= _floors[i] and pace.y < 0.0:
			_down[i] = 1
			spot.y = _floors[i]
			way = Vector3(LEANS, turn, 0)
		else:
			spot.x += sin(_age * 2.7 + turn) * 1.1 * dt
		_spots[i] = spot
		multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(way).scaled(Vector3.ONE * size), spot))
