extends RefCounted

# Low-poly parts for one skinned mesh, drawn in a single call. Every point rides exactly one
# bone and is given in that bone's space. A facet may span two bones: that keeps knees closed.
# The shader finds each facet's normal, so facets stay flat however the bones move.

const FLESH := [Color("ff6a5a"), Color("ee1238"), Color("a00648")]
const RIND := [Color("e81040"), Color("b0063c"), Color("5c0450")]
const MARROW := [Color("ffffff"), Color("fff0d2"), Color("ffb0a0")]
# The body, its dark line and its neon line.
const LAYERS := 3
# Two facets are part of one plane as long as they face within this many degrees of each other, and a plane this small
# joins the one beside it, in units squared.
const ALIKE := 34.0
const SPECK := 0.008


class Ring:
	var bone: int
	var at: PackedVector3Array

	func _init(rider: int, points: PackedVector3Array) -> void:
		bone = rider
		at = points


var bone := 0
var place := Transform3D.IDENTITY
var ink: Array = [Color.WHITE, Color.CYAN, Color.BLUE]
var glow := 0.0
var grain := 0.05
# How far a part darkens on the far side of the body: 1 for a leg, 0 for one that must stay bright.
var gloom := 1.0
# How big whatever's on a bone gets, next to how it was drawn, where that isn't as big.
var scales := {}
# At play size the body turns into one colour. The first of these swatches hold their own instead, the
# next turn into its shade and the last into its palest tint.
var loud := []
var deep := []
var pale := []
# On these bones every swatch holds its own, for what has to be known by its colours.
var brash := []
# A swatch for every side of the rings that follow, for parts that are pale on top and dark below.
var around := []
# Parts with no line around them.
var bare := false
# Decoration so small that it's left away on somebody at play size, where it would only be specks. Bros only.
var petty := false
# Bones whose parts are drawn on another one for now: [that bone, how to get there]. A copy may be a lot bigger, so it has
# all of its decoration.
var moves := {}
# Which piece of the body each bone goes with. Facets between two pieces let go when it comes apart.
var pieces := PackedInt32Array()
# Where the bones are when the body stands at ease. It tells which way is out across a joint.
var rest: Array[Transform3D] = []
# Whether small facets that face nearly the same way are lit as one plane. Only the bros' shader can, and it has no neon line.
var whole := false
# What build() has made its mesh of, for whoever needs the same thing again somewhere else.
var arrays := []
var custom := 0
var _raw := false
var _joint := 0
var _wounds: Array[Array] = []
var _at := PackedVector3Array()
var _rides := PackedVector2Array()
var _lit := PackedColorArray()
var _middle := PackedByteArray()
var _shade := PackedByteArray()
var _lineless := PackedByteArray()
var _dice := RandomNumberGenerator.new()


func _init(serial := 1) -> void:
	_dice.seed = serial


func on(rider: int, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> void:
	bone = rider
	place = Transform3D(Basis.from_euler(turn).scaled_local(size), at)


# A swatch runs from lit to shaded: two colours, or three to steer the middle.
func paint(swatch: Array, light := 0.0) -> void:
	ink = swatch
	glow = light


# Opposite hues average to grey, so push the middle back out to a clean colour.
static func between(lit: Color, shade: Color) -> Color:
	var mix := shade.lerp(lit, 0.5)
	return Color.from_hsv(mix.h, minf(1.0, maxf(mix.s * 1.25, (lit.s + shade.s) * 0.5)), minf(1.0, mix.v * 1.08))


func triangles() -> int:
	return _at.size() / 3


# Corners run counter-clockwise seen from outside. Godot's front faces are clockwise.
func tri(a: Vector3, b: Vector3, c: Vector3, ride_a := -1, ride_b := -1, ride_c := -1) -> void:
	if ride_a < 0:
		ride_a = bone
		ride_b = bone
		ride_c = bone
	if moves:
		a = _moved(ride_a) * a
		b = _moved(ride_b) * b
		c = _moved(ride_c) * c
		ride_a = _host(ride_a)
		ride_b = _host(ride_b)
		ride_c = _host(ride_c)
	# 0 always shows, 1 only while its joint holds and 2 only once that is cut. A joint goes by the
	# number of the piece farther from the hips, which is always the higher one.
	var spans := 2.0 + 64.0 * _joint if _raw else 0.0
	if not _raw and (_piece(ride_a) != _piece(ride_b) or _piece(ride_b) != _piece(ride_c)):
		spans = 1.0 + 64.0 * maxi(_piece(ride_a), maxi(_piece(ride_b), _piece(ride_c)))
	if _raw or ink in loud or ride_a in brash:
		spans += 8.0
	elif ink in deep:
		spans += 32.0
	elif ink in pale:
		spans += 40.0
	if petty and not moves:
		spans += 8.0
	var chance := _dice.randi_range(0, 255)
	var tone := 1.0 + _dice.randf_range(-grain, grain)
	var lit: Color = ink[0]
	var shade: Color = ink[-1]
	var middle: Color = ink[1] if ink.size() > 2 else between(lit, shade)
	lit = Color(minf(1, lit.r * tone), minf(1, lit.g * tone), minf(1, lit.b * tone), glow)
	middle = Color(minf(1, middle.r * tone), minf(1, middle.g * tone), minf(1, middle.b * tone))
	_lineless.append(int(bare))
	if scales:
		a *= float(scales.get(ride_a, 1.0))
		b *= float(scales.get(ride_b, 1.0))
		c *= float(scales.get(ride_c, 1.0))
	_at.append_array([a, c, b])
	_rides.append_array([Vector2(ride_a, spans), Vector2(ride_c, spans), Vector2(ride_b, spans)])
	for corner in 3:
		_lit.append(lit)
		_middle.append_array([middle.r8, middle.g8, middle.b8, int(gloom * 255.0)])
		_shade.append_array([shade.r8, shade.g8, shade.b8, chance])


func _host(rider: int) -> int:
	return moves[rider][0] if moves.has(rider) else rider


func _moved(rider: int) -> Transform3D:
	return moves[rider][1] if moves.has(rider) else Transform3D.IDENTITY


func _piece(rider: int) -> int:
	return pieces[rider] if rider < pieces.size() else rider


# The raw end of a limb, facing "out", with the bone sticking up in the middle. "joint" is the piece
# that comes off there, when that isn't the one the end is on.
func wound(rider: int, at: Vector3, out: Vector3, wide: float, joint := -1) -> void:
	_joint = joint if joint >= 0 else _piece(rider)
	var axis := out.normalized()
	_wounds.append([rider, at, axis, wide, _joint])
	var side := axis.cross(Vector3.BACK if absf(axis.z) < 0.8 else Vector3.RIGHT).normalized()
	bone = rider
	place = Transform3D(Basis(side, axis, side.cross(axis)), at)
	_raw = true
	paint(RIND, 0.2)
	skin([ring(-0.25 * wide, wide, wide, wide, 5, 0.0, Vector2.ZERO, 0.0, 0.1),
		ring(0.22 * wide, wide * 0.84, wide * 0.84, wide * 0.84, 5, 0.3, Vector2.ZERO, 0.0, 0.2)], false, true, [RIND])
	paint(FLESH, 0.45)
	skin([ring(0.20 * wide, wide * 0.62, wide * 0.62, wide * 0.62, 5, 0.6, Vector2.ZERO, 0.0, 0.2),
		ring(0.34 * wide, wide * 0.36, wide * 0.36, wide * 0.36, 5, 0.9)], false, true)
	paint(MARROW, 0.5)
	skin([ring(0.30 * wide, wide * 0.24, wide * 0.24, wide * 0.24, 4), ring(0.95 * wide, wide * 0.30, wide * 0.30, wide * 0.30, 4, 0.4)], false, true)
	_raw = false


# Same as tri, but in the current placement.
func facet(a: Vector3, b: Vector3, c: Vector3) -> void:
	if place.basis.determinant() < 0:
		tri(place * a, place * c, place * b)
	else:
		tri(place * a, place * b, place * c)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	facet(a, b, c)
	facet(a, c, d)


# A cross-section around +Y. Front is +X. "square" pulls the corners out toward a box.
func ring(y: float, front: float, back: float, side: float, sides := 6, turn := 0.0,
		shift := Vector2.ZERO, square := 0.0, rough := 0.0) -> Ring:
	var points := PackedVector3Array()
	for i in sides:
		var angle := TAU * i / sides + turn
		var spot := Vector2(cos(angle), sin(angle))
		if square:
			spot /= pow(maxf(absf(spot.x), absf(spot.y)), square)
		var wide := 1.0 + _dice.randf_range(-rough, rough)
		spot = Vector2(spot.x * (front if spot.x > 0 else back), spot.y * side) * wide + shift
		points.append(place * Vector3(spot.x, y, spot.y))
	return Ring.new(bone, points)


func outline(y: float, spots: PackedVector2Array) -> Ring:
	var points := PackedVector3Array()
	for spot: Vector2 in spots:
		points.append(place * Vector3(spot.x, y, spot.y))
	return Ring.new(bone, points)


# Joins rings from low to high. Each band takes its own swatch if given a list.
func skin(rings: Array, low := true, high := true, swatches := []) -> void:
	var mirrored := place.basis.determinant() < 0
	for level: int in rings.size() - 1:
		var a: Ring = rings[level]
		var b: Ring = rings[level + 1]
		if swatches:
			ink = swatches[mini(level, swatches.size() - 1)]
		var n := a.at.size()
		for i in n:
			if around:
				ink = around[i % around.size()]
			var j := (i + 1) % n
			var p := [a.at[i], b.at[i], b.at[j], a.at[j]]
			# Cut across the short diagonal so the facets follow the form.
			var swap: bool = a.bone == b.bone and p[0].distance_squared_to(p[2]) > p[1].distance_squared_to(p[3])
			if mirrored:
				if swap:
					tri(p[0], p[3], p[1], a.bone, a.bone, b.bone)
					tri(p[1], p[3], p[2], b.bone, a.bone, b.bone)
				else:
					tri(p[0], p[2], p[1], a.bone, b.bone, b.bone)
					tri(p[0], p[3], p[2], a.bone, a.bone, b.bone)
			elif swap:
				tri(p[0], p[1], p[3], a.bone, b.bone, a.bone)
				tri(p[1], p[2], p[3], b.bone, b.bone, a.bone)
			else:
				tri(p[0], p[1], p[2], a.bone, b.bone, b.bone)
				tri(p[0], p[2], p[3], a.bone, b.bone, a.bone)
	if low:
		_lid(rings[0], mirrored)
	if high:
		_lid(rings[-1], not mirrored)


func _lid(end: Ring, up: bool) -> void:
	for i in range(1, end.at.size() - 1):
		if up:
			tri(end.at[0], end.at[i + 1], end.at[i], end.bone, end.bone, end.bone)
		else:
			tri(end.at[0], end.at[i], end.at[i + 1], end.bone, end.bone, end.bone)


func spike(base: Ring, tip: Vector3) -> void:
	var peak := place * tip
	var mirrored := place.basis.determinant() < 0
	for i: int in base.at.size():
		var j := (i + 1) % base.at.size()
		if mirrored:
			tri(base.at[i], base.at[j], peak, base.bone, base.bone, bone)
		else:
			tri(base.at[i], peak, base.at[j], base.bone, bone, base.bone)


# A box with its far end scaled: monitors, bags, soles.
func box(size: Vector3, taper := Vector2.ONE, shift := Vector2.ZERO) -> void:
	var h := size * 0.5
	var low := PackedVector2Array([Vector2(h.x, -h.z), Vector2(h.x, h.z), Vector2(-h.x, h.z), Vector2(-h.x, -h.z)])
	var high := PackedVector2Array()
	for spot: Vector2 in low:
		high.append(spot * taper + shift)
	skin([outline(-h.y, low), outline(h.y, high)])


# A flat shape in XY with thickness along Z. A bevel pulls the two faces in.
func plate(shape: PackedVector2Array, thick: float, bevel := 1.0, lean := 0.0) -> void:
	var middle := Vector2.ZERO
	for spot: Vector2 in shape:
		middle += spot / shape.size()
	if _area(shape) < 0:
		shape = shape.duplicate()
		shape.reverse()
	var n := shape.size()
	var cuts := Geometry2D.triangulate_polygon(shape)
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []
	for spot: Vector2 in shape:
		var face := middle.lerp(spot, bevel)
		front.append(Vector3(face.x + lean, face.y, thick * 0.5))
		back.append(Vector3(face.x - lean, face.y, -thick * 0.5))
	for i in range(0, cuts.size(), 3):
		var a := cuts[i]
		var b := cuts[i + 1]
		var c := cuts[i + 2]
		if (shape[b] - shape[a]).cross(shape[c] - shape[a]) < 0:
			var keep := b
			b = c
			c = keep
		facet(front[a], front[b], front[c])
		facet(back[a], back[c], back[b])
	for i in n:
		var j := (i + 1) % n
		if bevel == 1.0:
			quad(front[i], back[i], back[j], front[j])
			continue
		var edge_a := Vector3(shape[i].x, shape[i].y, 0)
		var edge_b := Vector3(shape[j].x, shape[j].y, 0)
		quad(front[i], edge_a, edge_b, front[j])
		quad(edge_a, back[i], back[j], edge_b)


func _area(shape: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in shape.size():
		total += shape[i].cross(shape[(i + 1) % shape.size()])
	return total


# The smallest faceted shell around some points: shoulders, fists, shoes, rubble.
func hull(points: Array, rough := 0.002) -> void:
	var spots: Array[Vector3] = []
	var middle := Vector3.ZERO
	for point: Vector3 in points:
		# A hair of noise splits flat quads into two honest facets.
		var spot := point + Vector3(_dice.randf_range(-rough, rough), _dice.randf_range(-rough, rough), _dice.randf_range(-rough, rough))
		spots.append(spot)
		middle += spot / points.size()
	var n := spots.size()
	for i in n:
		for j in range(i + 1, n):
			for k in range(j + 1, n):
				var normal := (spots[j] - spots[i]).cross(spots[k] - spots[i])
				if normal.length_squared() < 1e-14:
					continue
				var outward := normal.dot(spots[i] - middle) > 0
				var alone := true
				for other in n:
					if other == i or other == j or other == k:
						continue
					if (normal.dot(spots[other] - spots[i]) > 0) == outward:
						alone = false
						break
				if alone:
					if outward:
						facet(spots[i], spots[j], spots[k])
					else:
						facet(spots[i], spots[k], spots[j])


# A lumpy ball: an octahedron cut once, with every corner pushed in or out.
func boulder(size: Vector3, rough := 0.1) -> void:
	var points: Array[Vector3] = []
	for axis: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		points.append(axis * size * (1.0 + _dice.randf_range(-rough, rough)))
	for spot: Vector3 in [Vector3(1, 1, 0), Vector3(-1, 1, 0), Vector3(1, -1, 0), Vector3(-1, -1, 0),
			Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1),
			Vector3(0, 1, 1), Vector3(0, -1, 1), Vector3(0, 1, -1), Vector3(0, -1, -1)]:
		points.append(spot.normalized() * size * (1.0 + _dice.randf_range(-rough, rough)))
	hull(points, 0.0)


func _layers() -> int:
	return LAYERS - int(whole)


# Everything twice more, inside out. The shader swells these by a pixel or two and stands them
# behind the body, which leaves a dark line around the silhouette and a neon one around that.
func _edge() -> PackedVector3Array:
	var count := _at.size()
	var outward := {}
	for i: int in range(0, count, 3):
		var spots: Array[Vector3] = []
		for j: int in 3:
			var ride := int(_rides[i + j].x)
			spots.append(rest[ride] * _at[i + j] if ride < rest.size() else _at[i + j])
		var normal := (spots[2] - spots[0]).cross(spots[1] - spots[0]).normalized()
		var middle := (spots[0] + spots[1] + spots[2]) / 3.0
		for j: int in 3:
			var key := _corner(i + j)
			var angle := (spots[(j + 1) % 3] - spots[j]).angle_to(spots[(j + 2) % 3] - spots[j])
			var sum: Array = outward.get_or_add(key, [Vector3.ZERO, Vector3.ZERO, 0.0])
			sum[0] += normal * angle
			sum[1] += (spots[j] - middle).normalized() * angle
			sum[2] += angle
	var ways := PackedVector3Array()
	ways.resize(count * _layers())
	for i: int in count:
		var sum: Array = outward[_corner(i)]
		var normal: Vector3 = sum[0] / maxf(sum[2], 0.0001)
		# The two sides of a sheet cancel out at its rim, so there it grows in its own plane.
		var way: Vector3 = normal + sum[1] / maxf(sum[2], 0.0001) * (1.0 - normal.length())
		var ride := int(_rides[i].x)
		if ride < rest.size():
			way = rest[ride].basis.inverse() * way
		ways[i] = way.normalized() if way.length_squared() > 0.000001 else Vector3.UP
		for layer: int in range(1, _layers()):
			ways[count * layer + i] = ways[i]
	return ways


# At play size a limb is only a few pixels wide, so its facets would be specks. Those that face nearly the same way make
# one plane instead. This is where the plane of every corner faces, in the space of its bone.
func _planes() -> PackedByteArray:
	var count := _at.size() / 3
	var names := {}
	var corners := PackedInt32Array()
	for i: int in _at.size():
		corners.append(names.get_or_add(_corner(i), names.size()))
	# How each facet faces, as long as it is large, and the facets along every edge.
	var faces := PackedVector3Array()
	var beside := {}
	for facing: int in count:
		var spots: Array[Vector3] = []
		for i: int in range(facing * 3, facing * 3 + 3):
			var ride := int(_rides[i].x)
			spots.append(rest[ride] * _at[i] if ride < rest.size() else _at[i])
		faces.append((spots[2] - spots[0]).cross(spots[1] - spots[0]) * 0.5)
		for edge: Vector2i in _sides(corners, facing):
			beside.get_or_add(edge, PackedInt32Array()).append(facing)
	var order := range(count)
	order.sort_custom(func(a: int, b: int) -> bool: return faces[a].length_squared() > faces[b].length_squared())
	var planes := PackedInt32Array()
	planes.resize(count)
	planes.fill(-1)
	var sums := PackedVector3Array()
	var groups: Array[PackedInt32Array] = []
	for first: int in order:
		if planes[first] >= 0:
			continue
		var plane := sums.size()
		var sum := faces[first]
		var group := PackedInt32Array([first])
		planes[first] = plane
		var at := 0
		while at < group.size():
			for edge: Vector2i in _sides(corners, group[at]):
				for other: int in beside[edge]:
					if planes[other] < 0 and faces[other].angle_to(sum) < deg_to_rad(ALIKE):
						planes[other] = plane
						sum += faces[other]
						group.append(other)
			at += 1
		sums.append(sum)
		groups.append(group)
	# The smallest are last.
	for plane: int in range(groups.size() - 1, -1, -1):
		if sums[plane].length() >= SPECK:
			continue
		var best := -1
		for facing: int in groups[plane]:
			for edge: Vector2i in _sides(corners, facing):
				for other: int in beside[edge]:
					var next := planes[other]
					if next != plane and (best < 0 or sums[next].angle_to(sums[plane]) < sums[best].angle_to(sums[plane])):
						best = next
		if best < 0:
			continue
		for facing: int in groups[plane]:
			planes[facing] = best
		groups[best].append_array(groups[plane])
		sums[best] += sums[plane]
	var ways := PackedByteArray()
	for i: int in _at.size():
		var ride := int(_rides[i].x)
		var way := sums[planes[i / 3]]
		# All sides of a small closed part together face nowhere. Then every facet is on its own.
		if way.length() < SPECK * 0.01:
			way = faces[i / 3]
		if ride < rest.size():
			way = rest[ride].basis.inverse() * way
		way = way.normalized() * 127.0
		ways.append_array([roundi(way.x) + 128, roundi(way.y) + 128, roundi(way.z) + 128, 0])
	return ways


func _sides(corners: PackedInt32Array, facing: int) -> Array[Vector2i]:
	var a := corners[facing * 3]
	var b := corners[facing * 3 + 1]
	var c := corners[facing * 3 + 2]
	return [Vector2i(mini(a, b), maxi(a, b)), Vector2i(mini(b, c), maxi(b, c)), Vector2i(mini(c, a), maxi(c, a))]


func _corner(i: int) -> Vector4:
	return Vector4(_at[i].x, _at[i].y, _at[i].z, _rides[i].x + (100.0 if int(_rides[i].y) % 4 == 2 else 0.0))


# How much room each bone's part takes up, in that bone's space.
func _boxes() -> Array[AABB]:
	var boxes: Array[AABB] = []
	for i: int in _at.size():
		var ride := int(_rides[i].x)
		while boxes.size() <= ride:
			boxes.append(AABB())
		boxes[ride] = boxes[ride].expand(_at[i]) if boxes[ride].size else AABB(_at[i], Vector3.ONE * 0.0001)
	return boxes


func build() -> ArrayMesh:
	var boxes := _boxes()
	var ways := _edge()
	var planes := _planes() if whole else PackedByteArray()
	var count := _at.size()
	for list: Variant in [_at, _rides, _lit, _middle, _shade, planes]:
		var once: Variant = list.duplicate()
		for layer: int in range(1, _layers()):
			list.append_array(once)
	for i: int in range(count, count * _layers(), 3):
		if _lineless[i % count / 3]:
			# Nothing is left to draw once its corners are all in one place.
			for j: int in [1, 2]:
				_at[i + j] = _at[i]
				_rides[i + j] = _rides[i]
				ways[i + j] = ways[i]
		var spot := _at[i + 1]
		var ride := _rides[i + 1]
		var way := ways[i + 1]
		_at[i + 1] = _at[i + 2]
		_rides[i + 1] = _rides[i + 2]
		ways[i + 1] = ways[i + 2]
		_at[i + 2] = spot
		_rides[i + 2] = ride
		ways[i + 2] = way
		for j: int in 3:
			_rides[i + j].y += 4.0 if i < count * 2 else 20.0
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _at
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_COLOR] = _lit
	arrays[Mesh.ARRAY_TEX_UV] = _rides
	arrays[Mesh.ARRAY_CUSTOM0] = _middle
	arrays[Mesh.ARRAY_CUSTOM1] = _shade
	custom = (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		| Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	if whole:
		arrays[Mesh.ARRAY_CUSTOM2] = planes
		custom |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	var mesh := ArrayMesh.new()
	mesh.set_meta(&"boxes", boxes)
	mesh.set_meta(&"wounds", _wounds)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, custom)
	# Bones move the points after this, so give culling the whole reach of a sprawl.
	mesh.custom_aabb = AABB(Vector3(-2.5, -2.0, -1.5), Vector3(5.0, 5.0, 3.0))
	return mesh
