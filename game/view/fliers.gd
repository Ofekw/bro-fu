extends Node3D
## What flies over the canyon: a few striped balloons that go with the wind. They're far behind the fight and
## belong to the backdrop, so they go over with the rock.

const Look = preload("res://game/view/look.gd")
const Part = preload("res://game/view/props/part.gd")
const Shape = preload("res://game/view/shape.gd")

# The depths they fly at, beyond the tall mesas, how wide the sky is there before whatever left it comes back, and
# how many there are. More of them, or nearer ones, would draw the eye off the fight.
const DEPTHS := Vector2(-440, -400)
const WIDTH := 960.0
const COUNT := 3
const GORES := 12

var _balloons: Part
var _random := RandomNumberGenerator.new()
# Each balloon's place, size and colour.
var _spots: Array[Array] = []
var _age := 0.0


func _init() -> void:
	_balloons = Part.new(_balloon(), COUNT, Look.far_rock(), true)
	add_child(_balloons)


func arrange(key: int) -> void:
	_random.seed = key ^ 0x0F1E5
	_age = 0.0
	_spots.clear()
	for i: int in COUNT:
		# One on either side of the middle to begin with, the rest wherever.
		var x := _some(45, 130) * (1.0 if i else -1.0) if i < 2 else _some(180, WIDTH - 180.0)
		_spots.append([Vector3(x, _some(12, 74), _some(DEPTHS.x, DEPTHS.y)), _some(5.2, 7.4),
			Look.hour.balloons[_random.randi() % Look.hour.balloons.size()]])
	tick(0.0, 0.0)


# "Blown" is how far the wind has gone so far.
func tick(dt: float, blown: float) -> void:
	_age += dt
	for i: int in _spots.size():
		var spot := _spots[i]
		var at: Vector3 = spot[0] + Vector3(blown * 0.45, sin(_age * 0.55 + i * 2.1) * 1.3, 0)
		var size: float = spot[1]
		_balloons.put(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * size), at), spot[2],
			Color(WIDTH, at.y, size, 0))
	_balloons.finish()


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
