extends Node3D
## What flies over the canyon: a few striped balloons that go with the wind, and a flock of birds that
## crosses the sky. All of it is far behind the fight and belongs to the backdrop, so it goes over with
## the rock.

const Look = preload("res://game/view/look.gd")
const Part = preload("res://game/view/props/part.gd")
const Shape = preload("res://game/view/shape.gd")

# The depths balloons fly at, clear of every mesa: in front of the gate and beyond the tall ones. Each
# with how wide the sky is there before whatever left it comes back, and with how many there are.
const HEIGHTS := [
	[Vector2(-212, -185), 560.0, 2],
	[Vector2(-440, -400), 960.0, 4],
]
const GORES := 12
const BIRDS := 7
const BIRD_WIDTH := 560.0
const BIRD_SPEED := 15.0

var birds: Part
var _balloons: Part
var _random := RandomNumberGenerator.new()
# Each balloon's place, size and colour, and how wide its sky is.
var _spots: Array[Array] = []
var _flock := Vector3.ZERO
var _way := 1.0
var _age := 0.0


func _init() -> void:
	_balloons = Part.new(_balloon(), 6, Look.far_rock(), true)
	birds = Part.new(_bird(), BIRDS, Look.far_rock(), true)
	add_child(_balloons)
	add_child(birds)


func arrange(key: int) -> void:
	_random.seed = key ^ 0x0F1E5
	_age = 0.0
	_spots.clear()
	for layer: Array in HEIGHTS:
		var depths: Vector2 = layer[0]
		for i: int in layer[2]:
			# One on either side of the middle to begin with, the rest wherever.
			var x := _some(45, 130) * (1.0 if i else -1.0) if i < 2 else _some(180, layer[1] - 180.0)
			_spots.append([Vector3(x, _some(12, 74), _some(depths.x, depths.y)), _some(5.2, 7.4),
				Look.hour.balloons[_random.randi() % Look.hour.balloons.size()], layer[1]])
	_way = 1.0 if _random.randf() < 0.5 else -1.0
	_flock = Vector3(_some(-140, 40) * _way, _some(34, 66), -198)
	tick(0.0, 0.0)


# "Blown" is how far the wind has gone so far.
func tick(dt: float, blown: float) -> void:
	_age += dt
	for i: int in _spots.size():
		var spot := _spots[i]
		var at: Vector3 = spot[0] + Vector3(blown * 0.45, sin(_age * 0.55 + i * 2.1) * 1.3, 0)
		var size: float = spot[1]
		_balloons.put(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * size), at), spot[2],
			Color(spot[3], at.y, size, 0))
	_balloons.finish()
	for i: int in BIRDS:
		# Behind the first one they line up in two rows, never quite in step.
		var rank := (i + 1) / 2
		var side := 1.0 if i % 2 else -1.0
		var at := _flock + Vector3(
			_way * (_age * BIRD_SPEED - rank * 4.6) + sin(_age * 0.9 + i) * 0.8,
			side * rank * 2.2 + sin(_age * 0.5) * 3.0 + sin(_age * 1.3 + i * 2.0) * 0.6, side * rank * 1.5)
		# They beat their wings for a while, then glide. A bird squashed flat would have no body either.
		var beat := lerpf(0.45, sin(_age * 9.0 + i * 1.3), smoothstep(-0.3, 0.3, sin(_age * 0.8 + i * 0.35)))
		beat = maxf(absf(beat), 0.25) * (1.0 if beat > 0.0 else -1.0)
		var size := 2.1 + 0.35 * sin(i * 2.4)
		birds.put(Transform3D(Basis(Vector3.UP, 0.75 if _way > 0.0 else PI - 0.75) * Basis.from_scale(Vector3(size, size * beat, size)), at),
			Look.hour.birds, Color(BIRD_WIDTH, at.y, 1, 0))
	birds.finish()


func _some(low: float, high: float) -> float:
	return _random.randf_range(low, high)


# Gores in two colours round a pear, and a basket on ropes. It's 2 units across, and the light of the
# burner shines through it from below, if the hour lets it.
static func _balloon() -> ArrayMesh:
	var shape := Shape.new()
	var rings := [Vector2(0.2, -1.12), Vector2(0.62, -0.62), Vector2(0.94, -0.08), Vector2(1.0, 0.3),
		Vector2(0.84, 0.72), Vector2(0.46, 1.0), Vector2(0.0, 1.09)]
	for i: int in GORES:
		var from := Vector3(sin(TAU * i / GORES), 0, cos(TAU * i / GORES))
		var to := Vector3(sin(TAU * (i + 1) / GORES), 0, cos(TAU * (i + 1) / GORES))
		for r: int in rings.size() - 1:
			var low: Vector2 = rings[r]
			var high: Vector2 = rings[r + 1]
			var ink := Color(Color.WHITE if i % 2 else Color("ff7c9c"), lerpf(0.2, 0.9, r / 5.0))
			shape.quad(from * low.x + Vector3.UP * low.y, from * high.x + Vector3.UP * high.y,
				to * high.x + Vector3.UP * high.y, to * low.x + Vector3.UP * low.y, ink)
	shape.box(Vector3(-0.19, -1.78, -0.19), Vector3(0.19, -1.5, 0.19), Color("a8506c"))
	for x: float in [-0.17, 0.14]:
		for z: float in [-0.17, 0.14]:
			shape.box(Vector3(x, -1.5, z), Vector3(x + 0.03, -1.1, z + 0.03), Color("a8506c"))
	return shape.mesh()


# Flying along +x, 2 units from tip to tip. The wings rise to y = 1, so stretching it upwards beats them.
static func _bird() -> ArrayMesh:
	var shape := Shape.new()
	var beak := Vector3(0.5, 0, 0)
	var tail := Vector3(-0.5, 0.06, 0)
	for side: float in [-1.0, 1.0]:
		var hip := Vector3(-0.02, 0.2 * side, 0.1 * side)
		var front := Vector3(0.2, 0, 0.07 * side)
		var elbow := Vector3(0.26, 0.62, 0.5 * side)
		var crook := Vector3(-0.06, 0.55, 0.5 * side)
		var tip := Vector3(-0.2, 1.0, side)
		for face: Array in [[beak, hip, tail], [front, elbow, crook], [front, crook, hip], [elbow, tip, crook]]:
			shape.tri(face[0], face[1], face[2], Color(Color.WHITE, 0.0), Shape.EXACT)
			shape.tri(face[0], face[2], face[1], Color(Color.WHITE, 0.0), Shape.EXACT)
	return shape.mesh()
