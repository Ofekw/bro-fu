extends RefCounted
## The shapes of a blow: the rays of a knockout, the plates of a guard, the blades of a perfect block, sparks,
## dust, and what a pair of boots does to the floor. Sizes are in pixels with y up, and everything points the way it
## flies, to the right. The layers are those in forms.gd, for blow.gdshader.

const Shape = preload("res://game/view/shape.gd")
const Forms = preload("res://game/view/forms.gd")
const Form = Forms.Form
const Layer = Forms.Layer

## How long a wake is before anything stretches it.
const WAKE := 60.0

# How far below the far edge of a canyon that lands that point is where all the dust behind it comes from, as in burst.gdshader.
const HUB := 1.1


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


# The way someone has come in a dash, as comics draw speed: three stripes that break up towards where it started.
# They're blunt, because a point would look as if it could hurt.
static func wake() -> ArrayMesh:
	var form := Form.new()
	# From and to along the way, then across it.
	for piece: Array in [
		[10.0, 36.0, -3.4, 3.4], [41.0, 51.0, -3.0, 3.0], [55.5, WAKE + 1.5, -2.6, 2.6],
		[6.0, 28.0, 5.8, 11.0], [34.0, 43.0, 6.0, 10.4],
		[8.0, 33.0, -11.0, -5.8], [39.0, 47.0, -10.4, -6.0],
	]:
		var near: float = piece[0]
		var far: float = piece[1]
		var low: float = piece[2]
		var high: float = piece[3]
		var mid := (low + high) * 0.5
		var lean := (high - low) * 0.3
		form.quad(Vector3(far + lean, high, 0), Vector3(far, mid, 3), Vector3(near, mid, 3), Vector3(near + lean, high, 0), Layer.CORE)
		form.quad(Vector3(far, mid, 3), Vector3(far - lean, low, 0), Vector3(near - lean, low, 0), Vector3(near, mid, 3), Layer.OWNER)
		form.quad(Vector3(far + lean + 1.4, high + 1.2, -1), Vector3(far - lean + 0.8, low - 1.2, -1),
				Vector3(near - lean - 1.4, low - 1.2, -1), Vector3(near + lean - 0.8, high + 1.2, -1), Layer.INK)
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


# A heap of dust 2 wide and 1 tall with its foot at 0: a big lump, two at its shoulders, and small ones at its ends and its feet.
# The light runs over the whole of it and not over each lump, or it would be a pile of balls. For puffs.gdshader every lump knows
# its middle and when it goes, the small ones first.
static func heap() -> ArrayMesh:
	# The middle of each lump and how big it is.
	var lumps: PackedVector4Array = [Vector4(-0.04, 0.42, -0.12, 0.56), Vector4(-0.5, 0.24, -0.06, 0.42), Vector4(0.47, 0.28, -0.06, 0.4),
			Vector4(-0.86, 0.07, 0, 0.23), Vector4(0.83, 0.09, 0, 0.25), Vector4(-0.28, 0.05, 0.36, 0.25), Vector4(0.17, 0.03, 0.42, 0.21),
			Vector4(0.55, 0.03, 0.3, 0.22), Vector4(-0.64, 0.02, 0.28, 0.19)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in lumps.size():
		var middle := Vector3(lumps[i].x, lumps[i].y, lumps[i].z)
		var size := lumps[i].w
		var ball := Shape.sphere(1, 0.1, i + 1)
		tool.set_uv(Vector2(middle.x, middle.y))
		tool.set_uv2(Vector2(middle.z, 0.2 + 0.9 * size))
		for j: int in range(0, ball.size(), 3):
			var corners: Array[Vector3] = [middle + ball[j] * size, middle + ball[j + 1] * size, middle + ball[j + 2] * size]
			# Nobody ever sees its back, what's under the ground and what's inside a bigger lump.
			var hidden := corners.all(func(at: Vector3) -> bool: return at.z < -0.35 or at.y < -0.12)
			for other: Vector4 in lumps:
				if other.w > size and not hidden:
					hidden = corners.all(func(at: Vector3) -> bool: return at.distance_to(Vector3(other.x, other.y, other.z)) < other.w * 0.85)
			if hidden:
				continue
			for n: int in 3:
				var at := corners[n]
				tool.set_color(Color(clampf(at.y, 0.0, 1.0), 0, 0))
				tool.set_normal(ball[j + n].lerp(Vector3(at.x, at.y / 0.9, at.z / 0.4).normalized(), 0.55).normalized())
				tool.add_vertex(at)
	tool.index()
	return tool.commit()


# The wave of dust behind the far edge of a canyon that lands, for burst.gdshader: a crown of long points from one end of the
# view to the other, and a taller one behind it. Together they're high enough everywhere to hide what's behind. Sizes are
# shares of how tall the map is.
static func surge() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	_crown(tool, dice, 11, Vector2(0.54, 0.62), Vector2(0.95, 1.5), -0.16, 1.0)
	_crown(tool, dice, 12, Vector2(0.24, 0.32), Vector2(0.5, 0.92), 0.0, 0.0)
	return tool.commit()


# One of the two. The notches and the tips are so high, at least and at most.
static func _crown(tool: SurfaceTool, dice: RandomNumberGenerator, count: int, notches: Vector2, tips: Vector2, near: float, back: float) -> void:
	const BROAD := 1.62
	var places := PackedFloat32Array()
	for i: int in count * 2 + 1:
		places.append(((i + (dice.randf_range(-0.28, 0.28) if i % (count * 2) else 0.0)) / count - 1.0) * BROAD)
	# The foot, a point halfway up and the end of every notch.
	var valleys: Array[PackedVector3Array] = []
	for i: int in count + 1:
		var high := dice.randf_range(notches.x, notches.y)
		valleys.append([Vector3(places[i * 2], 0, 0), _along(places[i * 2], high * 0.5, -0.03), _along(places[i * 2], high, 0.0)])
	for i: int in count:
		var x := places[i * 2 + 1]
		# A long one, then a short one.
		var high := lerpf(tips.x, tips.y, dice.randf_range(0.0, 0.3) + (0.7 if i & 1 else 0.0))
		var foot := Vector3(x, 0, 0.13)
		var fold := _along(x, high * 0.4, 0.14)
		var tip := _along(x, high, 0.02)
		for valley: PackedVector3Array in [valleys[i], valleys[i + 1]]:
			# It gets thin soon.
			var waist := _along(lerpf(valley[0].x, x, 0.64), lerpf(valley[2].y, high, 0.4), 0.03)
			for corners: PackedVector3Array in [[valley[0], valley[1], foot], [foot, valley[1], fold], [valley[1], valley[2], fold], [valley[2], waist, fold], [waist, tip, fold]]:
				_facet(tool, dice, corners, near, back)
		# A shard that has come off it.
		var off := _along(x + dice.randf_range(-0.02, 0.02), high * dice.randf_range(1.1, 1.2), 0.02)
		var way := (off - tip).normalized() * dice.randf_range(0.03, 0.06)
		var aside := Vector3(way.y, -way.x, 0) * dice.randf_range(0.3, 0.45)
		_facet(tool, dice, [off - way, off - aside, off + way * 1.6], near, back)
		_facet(tool, dice, [off - way, off + way * 1.6, off + aside], near, back)


# Where the way out over a place on the line is so high up.
static func _along(x: float, high: float, near: float) -> Vector3:
	return Vector3(x * (1.0 + high / HUB), high, near)


static func _facet(tool: SurfaceTool, dice: RandomNumberGenerator, corners: PackedVector3Array, near: float, back: float) -> void:
	tool.set_color(Color(dice.randf(), clampf((corners[0].y + corners[1].y + corners[2].y) / 3.6, 0.0, 1.0), back))
	for corner: Vector3 in corners:
		tool.add_vertex(corner + Vector3(0, 0, near))


# Sand that runs down, 1 long and 1 wide. Its head is at 0, and it gets thin towards where it comes from.
static func stream() -> ArrayMesh:
	var form := Form.new()
	var rim: PackedVector2Array = [Vector2(0, 0), Vector2(-0.12, 0.5), Vector2(-0.6, 0.36), Vector2(-1, 0), Vector2(-0.6, -0.36), Vector2(-0.12, -0.5)]
	form.sheet(rim, Geometry2D.triangulate_polygon(rim), 0.0, Layer.OWNER)
	return form.mesh()


# A splinter of the floor.
static func shard() -> ArrayMesh:
	return _kite(Vector3(-11, 2, 19), 5.4, 5, Vector3(3.4, 2.1, 4)).mesh()


# The floor standing up over someone who crawls along under it, some 50 pixels wide. The floor itself is at 0.
static func mound() -> ArrayMesh:
	var form := Form.new()
	var rim: PackedVector2Array = [Vector2(-26, -3), Vector2(-20, 7), Vector2(-10, 16), Vector2(1, 20), Vector2(12, 15), Vector2(21, 7), Vector2(26, -3)]
	var low := Vector2(0, -4)
	var peaks := [_at(Vector2(-11, 5), 8), _at(Vector2(1, 9), 10), _at(Vector2(12, 4), 8)]
	for i: int in 3:
		form.tri(peaks[i], _at(rim[2 * i]), _at(rim[2 * i + 1]), Layer.OWNER)
		form.tri(peaks[i], _at(rim[2 * i + 1]), _at(rim[2 * i + 2]), Layer.CORE if i == 1 else Layer.OWNER)
	for i: int in 2:
		form.tri(peaks[i + 1], peaks[i], _at(rim[2 * i + 2]), Layer.OWNER)
		form.tri(peaks[i], peaks[i + 1], _at(low), Layer.OWNER)
	form.tri(peaks[0], _at(low), _at(rim[0]), Layer.OWNER)
	form.tri(peaks[2], _at(rim[6]), _at(low), Layer.OWNER)
	rim.append(low)
	form.plate(rim, 2.2, -1.0, Layer.INK)
	return form.mesh()


# An eye that looks to the right, some 10 pixels wide.
static func eye() -> ArrayMesh:
	var form := Form.new()
	var ball := _round(Vector2.ZERO, 5.0, 8)
	var pupil := _round(Vector2(1.9, 0), 2.6, 6)
	form.sheet(ball, Geometry2D.triangulate_polygon(ball), 0.0, Layer.CORE)
	form.sheet(pupil, Geometry2D.triangulate_polygon(pupil), 1.0, Layer.INK)
	form.plate(ball, 1.7, -1.0, Layer.INK)
	return form.mesh()


static func _round(middle: Vector2, radius: float, sides: int) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in sides:
		ring.append(middle + Vector2.from_angle(TAU * (i + 0.5) / sides) * radius)
	return ring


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
