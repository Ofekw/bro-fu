extends RefCounted
## The shapes of a blow: the rays of a knockout, the plates of a guard, the blades of a perfect block, sparks,
## dust, and what a pair of boots does to the floor. Sizes are in pixels with y up, and everything points the way
## it flies, to the right. The layers are those of a shot, for blow.gdshader.

const Shape = preload("res://game/view/shape.gd")
const Shots = preload("res://game/view/shot_models.gd")
const Form = Shots.Form
const Layer = Shots.Layer

const HOT := Layer.CORE + 1


# One of the twelve that burst out of whoever is knocked out. Side by side they make a closed star.
static func ray() -> ArrayMesh:
	return _kite(Vector3(0, 22, 58), 6.1, 5.5, Vector3(0, 1.3, 4)).mesh()


static func chip() -> ArrayMesh:
	return _kite(Vector3(-7, 1, 5), 1.8, 1.6).mesh()


# One side of a diamond. It stands across the way it flies.
static func blade() -> ArrayMesh:
	var form := _kite(Vector3(-31, 0, 31), 4.2, 3.4, Vector3(3, 1.5, 3))
	var upright := Basis(Vector3.BACK, PI * 0.5)
	for i: int in form.points.size():
		form.points[i] = upright * form.points[i]
		form.normals[i] = upright * form.normals[i]
	return form.mesh()


# A piece of a ring some 30 pixels round: a roof with a paler side outwards.
static func plate() -> ArrayMesh:
	const RIDGE := 3.0
	var out: PackedVector2Array = [Vector2(3.6, -8.4), Vector2(4.8, 0), Vector2(3.6, 8.4)]
	var top: PackedVector2Array = [Vector2(0.4, -7.6), Vector2(1.2, 0), Vector2(0.4, 7.6)]
	var low: PackedVector2Array = [Vector2(-3.8, -6.8), Vector2(-2.8, 0), Vector2(-3.8, 6.8)]
	var form := Form.new()
	for i: int in 2:
		form.quad(_at(top[i], RIDGE), _at(top[i + 1], RIDGE), _at(out[i + 1]), _at(out[i]), Layer.CORE)
		form.quad(_at(low[i]), _at(low[i + 1]), _at(top[i + 1], RIDGE), _at(top[i], RIDGE), Layer.OWNER)
	form.tri(_at(low[2]), _at(out[2]), _at(top[2], RIDGE), Layer.CORE)
	form.tri(_at(out[0]), _at(low[0]), _at(top[0], RIDGE), Layer.OWNER)
	form.plate([out[0], out[1], out[2], low[2], low[1], low[0]], 1.5, -1.0, Layer.INK)
	return form.mesh()


# A lump of dust with a radius of 1.
static func puff() -> ArrayMesh:
	var form := Form.new()
	var ball := Shape.sphere(1, 0.12)
	for i: int in range(0, ball.size(), 3):
		form.tri(ball[i], ball[i + 1], ball[i + 2], Layer.OWNER)
	return form.mesh()


# A splinter of the floor.
static func shard() -> ArrayMesh:
	return _kite(Vector3(-11, 2, 19), 5.4, 5, Vector3(3.4, 2.1, 4)).mesh()


# Where a pair of boots hits the floor, as wide as they are. The upper half is behind them.
static func flash() -> ArrayMesh:
	var rim: PackedVector2Array = [Vector2(24, 0), Vector2(13, 6), Vector2(-13, 6), Vector2(-24, 0), Vector2(-13, -6),
			Vector2(13, -6)]
	var form := Form.new()
	form.sheet(rim, Geometry2D.triangulate_polygon(rim), 0, HOT)
	form.plate(rim, 3, -1, Layer.CORE)
	return form.mesh()


# A long stone with four facets and a flat back. "along" says where it starts, is thickest and ends, and "ink"
# how far its outline sticks out at the start, at the sides and at the end.
static func _kite(along: Vector3, half: float, high: float, ink := Vector3.ZERO) -> Form:
	var form := Form.new()
	var rim: PackedVector2Array = [Vector2(along.z, 0), Vector2(along.y, half), Vector2(along.x, 0), Vector2(along.y, -half)]
	for i: int in 4:
		form.tri(_at(Vector2(along.y, 0), high), _at(rim[(i + 1) % 4]), _at(rim[i]), Layer.CORE if i < 2 else Layer.OWNER)
	if ink:
		form.quad(Vector3(along.z + ink.z, 0, -1), Vector3(along.y, -half - ink.y, -1), Vector3(along.x - ink.x, 0, -1),
				Vector3(along.y, half + ink.y, -1), Layer.INK)
	return form


static func _at(point: Vector2, z := 0.0) -> Vector3:
	return Vector3(point.x, point.y, z)
