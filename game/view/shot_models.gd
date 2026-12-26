extends RefCounted
## The shapes of every shot, of the trail behind it and of the mark where it will land. Sizes are in
## pixels with y up, and everything flies to the right. shot.gdshader says what the layers are.

const Icon = preload("res://game/ui/icons.gd")
const Letters = preload("res://game/ui/letters.gd")
const Shape = preload("res://game/view/shape.gd")

enum Layer { RIM, INK, OWNER, CORE }
enum Kind { ROUND, RING, TRAIL, PATCH }

# How far each layer reaches past the white-hot shape in the middle, and how far apart they lie.
const REACH := [5.7, 4.5, 2.9, 0.0]
const STEP := 0.7
# Half as wide as each layer of a ring that's 1 thick, and of the front of one of Hype Man's waves.
const LINE := [6.2, 4.9, 3.3, 1.5]
const WAVE := [11.2, 9.8, 8.2, 3.9]
# The same for a line that only warns. It has no core.
const WARNING := [1.9, 1.9, 1.25, 0.0]
# How far each layer of a trail starts out from its middle, how far down it ends in a point, and how it narrows on
# the way there: evenly at 1, and sooner above that.
const TAIL := [0.0, 9.0, 7.6, 5.0]
const TIP := [0.0, 1.0, 0.95, 0.62]
const TAPER := [0.0, 1.3, 1.3, 0.9]


class Form extends RefCounted:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var layers := PackedVector2Array()
	var offsets := PackedVector2Array()
	var kind: Kind

	func _init(made := Kind.ROUND) -> void:
		kind = made

	func corner(at: Vector3, normal: Vector3, layer: int, offset := Vector2.ZERO) -> void:
		points.append(at)
		normals.append(normal)
		colors.append(Color.WHITE)
		layers.append(Vector2(layer, kind))
		offsets.append(offset)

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

	# A cut stone with a flat back: white-hot facets from a peak down to this outline, then the layers
	# round it. The outline runs counter-clockwise, and all of it can be seen from below the peak.
	func stone(rim: PackedVector2Array, peak: Vector3) -> void:
		const EDGE := -1.0
		var out := PackedVector2Array()
		for i: int in rim.size():
			var one := (rim[i] - rim[i - 1]).orthogonal().normalized()
			var two := (rim[(i + 1) % rim.size()] - rim[i]).orthogonal().normalized()
			out.append((one + two) / maxf(0.5, 1.0 + one.dot(two)))
		var wide: float = REACH[Layer.OWNER]
		for i: int in rim.size():
			var k := (i + 1) % rim.size()
			tri(peak, _flat(rim[k]), _flat(rim[i]), Layer.CORE)
			quad(_flat(rim[i]), _flat(rim[k]), _flat(rim[k] + out[k] * wide, EDGE), _flat(rim[i] + out[i] * wide, EDGE), Layer.OWNER)
		for layer: int in [Layer.INK, Layer.RIM]:
			plate(rim, REACH[layer], EDGE - STEP * (Layer.OWNER - layer), layer)

	# A closed shape with its outlines: the same shape again, larger each time and inside out.
	func solid(corners: PackedVector3Array) -> void:
		var faces := PackedVector3Array()
		var ways: Dictionary[Vector3i, Vector3] = {}
		for i: int in range(0, corners.size(), 3):
			var normal := (corners[i + 2] - corners[i]).cross(corners[i + 1] - corners[i]).normalized()
			faces.append(normal)
			for k: int in 3:
				var at := corners[i + k]
				var wide := (corners[i + (k + 1) % 3] - at).angle_to(corners[i + (k + 2) % 3] - at)
				ways[_key(at)] = ways.get(_key(at), Vector3.ZERO) + normal * wide
		# How square each corner stands to its flattest face. Sharp ones have to move further.
		var least: Dictionary[Vector3i, float] = {}
		for i: int in corners.size():
			var key := _key(corners[i])
			least[key] = minf(least.get(key, 1.0), ways[key].normalized().dot(faces[i / 3]))
		var out := PackedVector3Array()
		for at: Vector3 in corners:
			out.append(ways[_key(at)].normalized() / maxf(0.6, least[_key(at)]))
		for i: int in range(0, corners.size(), 3):
			tri(corners[i], corners[i + 1], corners[i + 2], Layer.CORE)
			for layer: int in range(Layer.CORE):
				var far: float = REACH[layer]
				tri(corners[i] + out[i] * far, corners[i + 2] + out[i + 2] * far, corners[i + 1] + out[i + 1] * far,
						layer, faces[i / 3])

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = layers
		arrays[Mesh.ARRAY_TEX_UV2] = offsets
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made

	static func _key(at: Vector3) -> Vector3i:
		return Vector3i((at * 64.0).round())

	static func _flat(at: Vector2, z := 0.0) -> Vector3:
		return Vector3(at.x, at.y, z)


# A plain round: a long cut stone, sharper in front.
static func bolt() -> ArrayMesh:
	var form := Form.new()
	var corners := PackedVector3Array()
	for at: Vector3 in _lathe([Vector2(0, -12), Vector2(6.2, 3), Vector2(0, 13)], 6):
		corners.append(Vector3(at.y, -at.x, at.z))
	form.solid(corners)
	return form.mesh()


# A lump of burning rock.
static func comet() -> ArrayMesh:
	var form := Form.new()
	form.solid(_scaled(Shape.sphere(1, 0.22, 7), 8.8))
	return form.mesh()


# Spin Doc's disc is the sawblade of his gun, with a hub in its owner's colour. Its teeth lean the way it turns.
static func saw() -> ArrayMesh:
	const TEETH := 8
	const SIZE := 12.0
	var rim := PackedVector2Array()
	for tooth: int in TEETH:
		for at: Vector2 in [Vector2(0, 0.66), Vector2(0.04, 1.0), Vector2(0.5, 0.78)]:
			rim.append(Vector2.from_angle(TAU * (tooth + at.x) / TEETH) * at.y * SIZE)
	var form := Form.new()
	form.stone(rim, Vector3(0, 0, 4))
	var hub := _oval(4.6, 4.6, 12)
	form.sheet(hub, Geometry2D.triangulate_polygon(hub), 4.2, Layer.OWNER)
	return form.mesh()


# What sends out Hype Man's wave: the smallest of the arcs on his sign.
static func horn() -> ArrayMesh:
	var side: PackedVector2Array = [Vector2(7.2, 2.8), Vector2(4.6, 6.4), Vector2(0, 8.8), Vector2(-4.8, 8.8), Vector2(-2.2, 3.6)]
	var rim := side.duplicate()
	for i: int in range(side.size() - 1, -1, -1):
		rim.append(side[i] * Vector2(1, -1))
	var form := Form.new()
	form.stone(rim, Vector3(2.2, 0, 4))
	return form.mesh()


# Skip Ad's, one of the arrows on its button.
static func arrow() -> ArrayMesh:
	var form := Form.new()
	form.stone([Vector2(9.4, 0), Vector2(0.6, 8.4), Vector2(-7, 8.4), Vector2(-2.4, 0), Vector2(-7, -8.4), Vector2(0.6, -8.4)],
			Vector3(2, 0, 4))
	return form.mesh()


# Buzz CEO's wasp, with one wing up. The other way round it's the other wing.
static func wasp(mirrored := false) -> ArrayMesh:
	var rim: PackedVector2Array = [Vector2(9.6, 0), Vector2(4.4, 4.4), Vector2(-0.5, 11), Vector2(-4.4, 4.2), Vector2(-9.4, 0),
			Vector2(-4.4, -4.2), Vector2(0, -6.6), Vector2(4.4, -4.2)]
	if mirrored:
		for i: int in rim.size():
			rim[i].y *= -1
		rim.reverse()
	var form := Form.new()
	form.stone(rim, Vector3(0, 0, 4))
	return form.mesh()


# Cashback hops like a frog, so it is one.
static func frog() -> ArrayMesh:
	const EYE := Vector2(4.9, 5.2)
	var side: PackedVector2Array = [Vector2(6, -7.6), Vector2(9.4, -2), Vector2(8, 2), Vector2(8.6, 5.6), Vector2(6.2, 8),
			Vector2(3.4, 8), Vector2(1.2, 4)]
	var rim := side.duplicate()
	for i: int in range(side.size() - 1, -1, -1):
		rim.append(side[i] * Vector2(-1, 1))
	var form := Form.new()
	form.stone(rim, Vector3(0, -1, 4))
	for x: float in [-EYE.x, EYE.x]:
		var spots := PackedVector3Array()
		for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
			spots.append(_at(Vector2(x, EYE.y) + way * 1.7, 4.5))
		form.quad(spots[0], spots[1], spots[2], spots[3], Layer.INK)
	return form.mesh()


# Late Fee's bomb is a clock. When its hand is back at the top, it goes off.
static func clock() -> ArrayMesh:
	const HAND := 1.2
	const TOP := 3.4
	var form := Form.new()
	form.stone(_oval(9.0, 9.0, 10), Vector3(0, 0, 3))
	for hand: Rect2 in [Rect2(-HAND, -HAND, HAND * 2, 7.6), Rect2(HAND, -HAND, 3.8, HAND * 2)]:
		form.quad(_at(Vector2(hand.position.x, hand.end.y), TOP), _at(hand.end, TOP),
				_at(Vector2(hand.end.x, hand.position.y), TOP), _at(hand.position, TOP), Layer.INK)
	return form.mesh()


# One that hasn't left yet.
static func gem() -> ArrayMesh:
	var form := Form.new()
	form.solid(_lathe([Vector2(0, -5.5), Vector2(4, 0), Vector2(0, 5.5)], 4))
	return form.mesh()


# A white-hot ball with a ring round it in its owner's colour, tipped towards the viewer.
static func planet() -> ArrayMesh:
	const BALL := 7.6
	const RING := 12.2
	const TUBE := 1.5
	const TIPPED := 0.3
	var form := Form.new()
	var ball := _scaled(Shape.sphere(1), BALL)
	for i: int in range(0, ball.size(), 3):
		form.tri(ball[i], ball[i + 1], ball[i + 2], Layer.CORE)
	var tip := Basis(Vector3.RIGHT, TIPPED)
	var ring := _lathe([Vector2(RING, -TUBE), Vector2(RING + TUBE, 0), Vector2(RING, TUBE), Vector2(RING - TUBE, 0),
			Vector2(RING, -TUBE)], 14)
	for i: int in range(0, ring.size(), 3):
		form.tri(tip * ring[i], tip * ring[i + 1], tip * ring[i + 2], Layer.OWNER)
	var edge := BALL + REACH[Layer.OWNER]
	var rim := _oval(edge, edge)
	var both := Geometry2D.merge_polygons(rim, _oval(RING + TUBE, RING * sin(TIPPED) + TUBE))
	var behind := -RING - TUBE
	form.plate(rim, 0.0, behind, Layer.OWNER)
	for layer: int in [Layer.INK, Layer.RIM]:
		form.plate(both[0], REACH[layer] - REACH[Layer.OWNER], behind - STEP * (Layer.OWNER - layer), layer)
	return form.mesh()


# A symbol of the interface cut out of stone. Tall is the size of the box it was drawn in, and middle the
# point in there that it turns about.
static func icon(symbol: String, tall: float, middle: Vector2) -> ArrayMesh:
	const TOP := 4.0
	const EDGE := 2.0
	const BASE := -1.0
	var form := Form.new()
	var size := tall / 100.0
	# The interface has y down.
	var flip := Vector2(1, -1)
	for piece: Letters.Piece in Letters.glyph(symbol).pieces:
		var top := PackedVector2Array()
		for r: int in piece.rings.size():
			var ring := PackedVector2Array()
			var out := PackedVector2Array()
			for i: int in piece.rings[r].size():
				ring.append((piece.rings[r][i] - middle) * size * flip)
				out.append(piece.miters[r][i] * flip)
				top.append(ring[i] - out[i])
			var wide: float = REACH[Layer.OWNER]
			for a: int in ring.size():
				var b := (a + 1) % ring.size()
				form.quad(_at(ring[a], EDGE), _at(ring[b], EDGE), _at(ring[b] - out[b], TOP), _at(ring[a] - out[a], TOP), Layer.CORE)
				form.quad(_at(ring[a] + out[a] * wide, BASE), _at(ring[b] + out[b] * wide, BASE), _at(ring[b], EDGE), _at(ring[a], EDGE), Layer.OWNER)
			if r == 0:
				for layer: int in range(Layer.CORE):
					form.plate(ring, REACH[layer], BASE - STEP * (Layer.OWNER - layer), layer)
		form.sheet(top, piece.faces, TOP, Layer.CORE)
	return form.mesh()


# Pieces of a ring, one round each of these angles and as far as half to either side, with pointed ends.
# With a half of PI it's all of it. A crescent narrows all the way from its middle.
static func ring(middles: Array[float], half := PI, steps := 64, line := LINE, crescent := false) -> ArrayMesh:
	var form := Form.new(Kind.RING)
	var up := Vector3.BACK
	# The layers outside this one go round its ends, and it and the rest narrow to a point.
	var body: float = line[Layer.OWNER if crescent else Layer.CORE]
	for middle: float in middles:
		for layer: int in line.size():
			var edge := maxf(0.0, line[layer] - body)
			var ways := PackedVector3Array()
			var wide := PackedFloat32Array()
			for i: int in steps + 1:
				var share := 2.0 * i / steps - 1.0
				var way := Vector2.from_angle(middle + half * share)
				ways.append(Vector3(way.x, way.y, layer * STEP))
				var full := 1.0 if half == PI else 1.0 - share * share if crescent else minf(1.0, (1.0 - absf(share)) / 0.4)
				wide.append(edge + minf(body, line[layer]) * full)
			for i: int in steps:
				# The owner's colour is a ridge, with one side in the light.
				for part: Vector2i in ([Vector2i(-1, 0), Vector2i(0, 1)] if layer == Layer.OWNER else [Vector2i(-1, 1)]):
					var leans := part.x + part.y
					var normal := Vector3(0.7 * leans, 0, 0.7) if leans else up
					for spot: Vector2i in [Vector2i(i, part.x), Vector2i(i + 1, part.x), Vector2i(i + 1, part.y),
							Vector2i(i, part.x), Vector2i(i + 1, part.y), Vector2i(i, part.y)]:
						form.corner(ways[spot.x], normal, layer, Vector2(wide[spot.x] * spot.y, 0))
			if half == PI or edge == 0:
				continue
			var tip := Vector2(0, edge * 1.4)
			for offset: Vector2 in [Vector2(-edge, 0), Vector2(edge, 0), -tip]:
				form.corner(ways[0], up, layer, offset)
			for offset: Vector2 in [Vector2(-edge, 0), tip, Vector2(edge, 0)]:
				form.corner(ways[steps], up, layer, offset)
	return form.mesh()


static func trail() -> ArrayMesh:
	const STEPS := 8
	var form := Form.new(Kind.TRAIL)
	for layer: int in [Layer.INK, Layer.OWNER, Layer.CORE]:
		var spots: Array[Vector2] = []
		for i: int in STEPS + 1:
			var share := float(i) / STEPS
			spots.append(Vector2(TIP[layer] * share, TAIL[layer] * pow(1.0 - share, TAPER[layer])))
		for i: int in STEPS:
			var a := spots[i]
			var b := spots[i + 1]
			for side: float in [1.0, -1.0]:
				var corners := [Vector2(a.x, 0), Vector2(a.x, a.y * side), Vector2(b.x, b.y * side), Vector2(b.x, 0)]
				if side < 0:
					corners.reverse()
				for k: int in [0, 1, 2, 0, 2, 3]:
					form.corner(_at(corners[k], layer * STEP), Vector3(0, side, 1), layer)
	return form.mesh()


# The star at a barrel that has just gone off. It can't hurt anyone, so it has no rim.
static func flash() -> ArrayMesh:
	return _star([Vector2(0, 21), Vector2(18, 7), Vector2(38, 13), Vector2(66, 6), Vector2(100, 9), Vector2(140, 4), Vector2(180, 5)], 3.0)


# What a pair of boots strikes from the floor: as wide as they are, but for its tips.
static func spark() -> ArrayMesh:
	return _star([Vector2(0, 21), Vector2(16, 10), Vector2(36, 16), Vector2(62, 9.5), Vector2(90, 27), Vector2(118, 7),
			Vector2(180, 9)], 0.0)


# An angle in degrees and a length each, for one half: tips and the notches between them, by turns.
static func _star(half: Array[Vector2], middle: float) -> ArrayMesh:
	var form := Form.new()
	for layer: int in [Layer.INK, Layer.OWNER, Layer.CORE]:
		var out: float = [0.0, 4.4, 3.0, 0.0][layer]
		var rim := PackedVector2Array()
		for i: int in half.size() * 2 - 2:
			var k := mini(i, half.size() * 2 - 2 - i)
			var length := half[k].y + out * (1.0 if k % 2 else 2.2)
			rim.append(Vector2.from_angle(deg_to_rad(half[k].x) * (1 if i == k else -1)) * length)
		var peak := Vector3(middle, 0, layer * STEP + (5.0 if layer == Layer.CORE else 0.0))
		for i: int in rim.size():
			form.tri(peak, _at(rim[(i + 1) % rim.size()], layer * STEP), _at(rim[i], layer * STEP), layer)
	return form.mesh()


# What light is drawn on: just large enough for a circle of 1.
static func disc(kind := Kind.ROUND) -> ArrayMesh:
	var form := Form.new(kind)
	var rim := _oval(1.0, 1.0, 8)
	for i: int in rim.size():
		rim[i] /= cos(PI / 8)
	form.sheet(rim, Geometry2D.triangulate_polygon(rim), 0.0, Layer.CORE)
	return form.mesh()


static func _at(point: Vector2, z: float) -> Vector3:
	return Vector3(point.x, point.y, z)


static func _oval(wide: float, tall: float, sides := 24) -> PackedVector2Array:
	var rim := PackedVector2Array()
	for i: int in sides:
		rim.append(Vector2.from_angle(TAU * i / sides) * Vector2(wide, tall))
	return rim


static func _scaled(corners: PackedVector3Array, size: float) -> PackedVector3Array:
	for i: int in corners.size():
		corners[i] *= size
	return corners


# Turns an outline about the y axis. Each of its corners is a radius and a height, from the bottom up.
static func _lathe(outline: PackedVector2Array, sides: int) -> PackedVector3Array:
	var corners := PackedVector3Array()
	for k: int in sides:
		var one := Vector3.BACK.rotated(Vector3.UP, TAU * k / sides)
		var two := Vector3.BACK.rotated(Vector3.UP, TAU * (k + 1) / sides)
		for i: int in outline.size() - 1:
			var low := outline[i]
			var high := outline[i + 1]
			var a := one * low.x + Vector3.UP * low.y
			var b := one * high.x + Vector3.UP * high.y
			var c := two * high.x + Vector3.UP * high.y
			var d := two * low.x + Vector3.UP * low.y
			if high.x > 0:
				corners.append_array([a, b, c])
			if low.x > 0:
				corners.append_array([a, c, d])
	return corners
