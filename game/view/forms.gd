extends RefCounted
## Shapes in layers, each with an outline of its own: what a blow leaves in the air (blow_models.gd), and two that burn, which are
## the way a sword came that knocked somebody out and the flash where a dive ends in the floor. Sizes are in pixels with y up, and
## everything flies to the right. burn.gdshader says what the layers are.

enum Layer { INK = 1, OWNER, CORE }
enum Kind { SOLID, TRAIL }

# How far apart the layers lie.
const STEP := 0.7


class Form extends RefCounted:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var layers := PackedVector2Array()
	var kind: Kind

	func _init(made := Kind.SOLID) -> void:
		kind = made

	func corner(at: Vector3, normal: Vector3, layer: int) -> void:
		points.append(at)
		normals.append(normal)
		colors.append(Color.WHITE)
		layers.append(Vector2(layer, kind))

	# Corners run clockwise seen from outside.
	func tri(a: Vector3, b: Vector3, c: Vector3, layer: int, normal := Vector3.ZERO) -> void:
		if not normal:
			normal = (c - a).cross(b - a).normalized()
		for at: Vector3 in [a, b, c]:
			corner(at, normal, layer)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, layer: int) -> void:
		tri(a, b, c, layer)
		tri(a, c, d, layer)

	# A flat sheet facing the viewer.
	func sheet(ring: PackedVector2Array, faces: PackedInt32Array, z: float, layer: int) -> void:
		for i: int in range(0, faces.size(), 3):
			var a := ring[faces[i]]
			var b := ring[faces[i + 1]]
			var c := ring[faces[i + 2]]
			if (c - a).cross(b - a) < 0:
				var swap := b
				b = c
				c = swap
			tri(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), layer)

	# What shows past an outline that has been pushed out by this much.
	func plate(outline: PackedVector2Array, out: float, z: float, layer: int) -> void:
		var ring := outline.duplicate()
		if Geometry2D.is_polygon_clockwise(ring):
			ring.reverse()
		for grown: PackedVector2Array in Geometry2D.offset_polygon(ring, out, Geometry2D.JOIN_MITER):
			# The other way round it's a hole, which stays filled.
			if not Geometry2D.is_polygon_clockwise(grown):
				sheet(grown, Geometry2D.triangulate_polygon(grown), z, layer)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = layers
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made


# "wide" is half as wide as each layer is where it starts, from the outside in.
static func trail(wide: Array) -> ArrayMesh:
	const STEPS := 8
	# How far down each layer ends in a point, and how it narrows on the way there: evenly at 1, and sooner above that.
	const TIP := [1.0, 0.95, 0.62]
	const TAPER := [1.3, 1.3, 0.9]
	var form := Form.new(Kind.TRAIL)
	for k: int in wide.size():
		var layer := Layer.INK + k
		var spots: Array[Vector2] = []
		for i: int in STEPS + 1:
			var share := float(i) / STEPS
			spots.append(Vector2(TIP[k] * share, wide[k] * pow(1.0 - share, TAPER[k])))
		for i: int in STEPS:
			var a := spots[i]
			var b := spots[i + 1]
			for side: float in [1.0, -1.0]:
				var corners := [Vector2(a.x, 0), Vector2(a.x, a.y * side), Vector2(b.x, b.y * side), Vector2(b.x, 0)]
				if side < 0:
					corners.reverse()
				for corner: int in [0, 1, 2, 0, 2, 3]:
					form.corner(_at(corners[corner], layer * STEP), Vector3(0, side, 1), layer)
	return form.mesh()


# What a pair of boots strikes from the floor: a star as wide as they are, but for its tips.
static func spark() -> ArrayMesh:
	# An angle in degrees and a length each, for one half: tips and the notches between them, by turns.
	const HALF := [Vector2(0, 21), Vector2(16, 10), Vector2(36, 16), Vector2(62, 9.5), Vector2(90, 27), Vector2(118, 7), Vector2(180, 9)]
	# How much further out each layer goes.
	const OUT := [4.4, 3.0, 0.0]
	var form := Form.new()
	for step: int in OUT.size():
		var layer := Layer.INK + step
		var rim := PackedVector2Array()
		for i: int in HALF.size() * 2 - 2:
			var k := mini(i, HALF.size() * 2 - 2 - i)
			var length: float = HALF[k].y + OUT[step] * (1.0 if k % 2 else 2.2)
			rim.append(Vector2.from_angle(deg_to_rad(HALF[k].x) * (1 if i == k else -1)) * length)
		var peak := Vector3(0, 0, layer * STEP + (5.0 if layer == Layer.CORE else 0.0))
		for i: int in rim.size():
			form.tri(peak, _at(rim[(i + 1) % rim.size()], layer * STEP), _at(rim[i], layer * STEP), layer)
	return form.mesh()


# What light is drawn on: just large enough for a circle of 1.
static func disc() -> ArrayMesh:
	const SIDES := 8
	var rim := PackedVector2Array()
	for i: int in SIDES:
		rim.append(Vector2.from_angle(TAU * i / SIDES) / cos(PI / SIDES))
	var form := Form.new()
	form.sheet(rim, Geometry2D.triangulate_polygon(rim), 0.0, Layer.CORE)
	return form.mesh()


static func _at(point: Vector2, z: float) -> Vector3:
	return Vector3(point.x, point.y, z)
