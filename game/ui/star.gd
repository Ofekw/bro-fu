extends Node3D
## The rays of a blow in a menu, the same as in a match (blows.gd): the star where two blades meet, and the ones out of whoever has
## just been killed.

const Blows = preload("res://game/view/blows.gd")
const Hang = preload("res://game/view/hang.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Part = preload("res://game/view/props/part.gd")

# How big they are next to a match's, where whoever gets hit is as small as a hand here.
const SHARE := 0.5

var _part := Part.new(Models.ray(), Blows.RAYS, Look.blow(), true)
var _rays: Array[Blows.Piece] = []


func _init() -> void:
	add_child(_part)


# Each side has the colour of who flies back there. The first one stands on the left. "large" is how many units here are one of a
# match's.
func clash(at: Vector3, large: float, one: int, other: int) -> void:
	_open(at, large)
	for i: int in Blows.RAYS:
		var way := Vector2.from_angle(TAU * (i + 0.5) / Blows.RAYS)
		var long := (0.9 if i % 2 else 0.6) * (0.85 + 0.3 * absf(way.x))
		_ray(Vector2.ZERO, way, Vector2(long, 1.1), 330.0, one if way.x < 0 else other, 0.28)


# Two on either side of the way they were hit, y down. What comes down on a head doesn't go through the floor, so there they stand up.
func kill(at: Vector3, large: float, id: int, blow: Vector2) -> void:
	_open(at, large)
	for side: float in [-1.0, 1.0]:
		for off: float in [0.38, 0.8]:
			var way := Vector2(side * cos(off), -sin(off)) if blow.y > 0.9 else blow.rotated(side * off)
			_ray(way * 12.0, way, Vector2(0.95 - 0.3 * off, 1.0), 380.0, id, 0.17)


func tick(dt: float) -> void:
	for ray: Blows.Piece in _rays:
		_part.put(Hang.at(ray.pose(), 1.0, ray.place()), ray.color(), ray.dark)
		ray.advance(dt)
	_part.finish()
	_rays = _rays.filter(func(ray: Blows.Piece) -> bool: return ray.age < ray.life)


func clear() -> void:
	_rays.clear()
	_part.finish()


func _open(at: Vector3, large: float) -> void:
	position = at
	# As flat as in a match, or its rays would come apart towards the edges of the screen.
	scale = Vector3(1, 1, Hang.DEPTH) * large * SHARE
	_rays.clear()


func _ray(at: Vector2, way: Vector2, size: Vector2, speed: float, id: int, life: float) -> void:
	var ray := Blows.Piece.new(_part, at, way * speed * size.x, size, Blows._crew(id, 0.3), life)
	ray.drag = 9.0
	ray.fade = Vector2(0, 1)
	_rays.append(ray)
