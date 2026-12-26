extends RefCounted
## A bundle of dynamite, about its own middle, in pixels. The white shape is coloured when drawn.

const Look = preload("res://game/view/look.gd")
const Solid = preload("res://game/view/props/solid.gd")

# Sticks of dynamite, side by side: where each one stands, starts and ends.
const STICKS: Array[Vector3] = [Vector3(-9.4, -14, 9), Vector3(0, -15.5, 12), Vector3(9.4, -13, 7.5)]
const STICK := 4.1
const RIM := 2.2

const PAPER := Color("d8163c", 0.55)
const CORD := Color("fddb90", 0.4)
## How far dynamite leans away from the rock, and where its fuse runs, from the end that's in there.
const LEAN := 0.22
const FUSE: Array[Vector2] = [Vector2(0, 11), Vector2(-0.5, 16.5), Vector2(3, 21), Vector2(8.5, 21.5), Vector2(13, 18), Vector2(14.5, 13)]


static func sticks() -> ArrayMesh:
	var solid := Solid.new()
	for stick: Vector3 in STICKS:
		_stick(solid, stick, 0, 0.0, Color.WHITE)
	solid.shade()
	return solid.model()


# Their paper ends, the strap round them and a dark rim round everything.
static func strap() -> ArrayMesh:
	var solid := Solid.new()
	for stick: Vector3 in STICKS:
		_stick(solid, stick, -7, RIM, Color(Look.INK, 0))
		_stick(solid, Vector3(stick.x, stick.z - 2.8, stick.z), 0.3, 0.2, Color(Look.CREAM, 0.5))
	solid.box(Vector3(-14, -5.5, -4), Vector3(14, -1.5, 5.4), Color(Look.INK, 0))
	return solid.model()


static func _stick(solid: Solid, stick: Vector3, z: float, grown: float, tone: Color) -> void:
	var middle := Vector2(stick.x, z)
	var rings := []
	for cut: Vector2 in [Vector2(-1.3, stick.z + grown), Vector2(0, stick.z + grown - 1.3), Vector2(0, stick.y - grown + 1.3), Vector2(-1.3, stick.y - grown)]:
		rings.append(Solid.level(6, STICK + grown + cut.x, cut.y, 0.0, middle))
	solid.loft(rings, tone, [[tone], [tone], [tone]], tone)
