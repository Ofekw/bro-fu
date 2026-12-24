extends RefCounted
## Cuts layered canyon rock into big flat facets: loose stones, mesas, giant letters and
## walls with letters punched through them.
##
## Light is baked into each face as it is cut, so everything here draws unshaded.

const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")

# Thickness and colour of each layer from the top down. The list repeats. A layer with a third
# item glows: light and shade don't touch it.
const LAYERS := [
	[1.5, Look.MAGENTA], [1.25, Look.ORANGE], [0.45, Look.BUTTER], [0.95, Look.TEAL],
	[1.2, Look.MAGENTA], [0.35, Look.PLUM], [1.35, Look.ORANGE], [0.6, Look.BUTTER],
]
# A face this level is ground to stand on, which the sun has bleached.
const LEVEL := 0.82

var shape := Shape.new()
var random := RandomNumberGenerator.new()
# Points towards the light.
var sun := Vector3(-0.46, 0.7, 0.55).normalized()
var layers := LAYERS
# Where the first layer starts, and how much thicker or thinner the layers run.
var top := 0.0
var grain := 1.0
# How far the layers wander up and down.
var sway := 0.32
var bleached := true
# What a face turns towards in full light.
var gleam := Look.CLOUD
# What a face turns into as it turns away from the light, halfway and then fully.
var shade := [Look.PLUM, Look.COBALT.lerp(Look.NAVY, 0.55)]
# What distance or darkness fades the rock into.
var haze := Look.LILAC
var fade := 0.0
# Colours faces from their middle point instead of from the layers.
var dye := Callable()
# Lights close by, each [place, reach, colour].
var lamps := []
# Hands the lamps to the shader instead of baking them in, so they can flicker: a corner's UV holds
# how much light it gets and which lamp it comes from.
var live := false
# Leaves out all light, for stones that turn over in the scene's own.
var raw := false
# Rings of colour down the sides of a hole, each [how deep it ends from 0 to 1, colour].
var rings := []
# Moves every corner, to bend a wall or roughen its edge.
var warp := Callable()

var _spill := Color(0, 0, 0, 0)
var _kind := Shape.PLAIN
# The ring being cut, clear when there is none.
var _ring := Color(0, 0, 0, 0)


func _init(key := 1) -> void:
	random.seed = key


func mesh() -> ArrayMesh:
	return shape.mesh()


# One flat triangle, clockwise from outside, split wherever it passes from layer to layer.
func face(a: Vector3, b: Vector3, c: Vector3) -> void:
	if warp.is_valid():
		a = warp.call(a)
		b = warp.call(b)
		c = warp.call(c)
	var normal := (c - a).cross(b - a).normalized()
	if normal == Vector3.ZERO:
		return
	var middle := (a + b + c) / 3.0
	_spill.a = 0.0
	var nearest := 0
	for i: int in lamps.size():
		var lamp: Array = lamps[i]
		var to: Vector3 = lamp[0] - middle
		var near := pow(clampf(1.0 - to.length() / float(lamp[1]), 0.0, 1.0), 1.5) * clampf(normal.dot(to.normalized()) + 0.4, 0.0, 1.0)
		if near > _spill.a:
			_spill = Color(lamp[2], near)
			nearest = i
	if live:
		_kind = Vector2(_spill.a, nearest)
		_spill.a = 0.0
	if _ring.a > 0.0:
		# Daylight from the far end soaks into every side of a hole.
		shape.tri(a, b, c, lit(_ring, (normal + sun * 1.3).normalized()), _kind)
		return
	if dye.is_valid():
		shape.tri(a, b, c, lit(dye.call(middle), normal), _kind)
		return
	if bleached and normal.y > LEVEL:
		shape.tri(a, b, c, lit(Look.CREAM, normal), _kind)
		return
	var depths := PackedFloat32Array([_depth(a), _depth(b), _depth(c)])
	var at := minf(depths[0], minf(depths[1], depths[2]))
	var end := maxf(depths[0], maxf(depths[1], depths[2]))
	var whole := 0.0
	for layer: Array in layers:
		whole += layer[0]
	var points := PackedVector3Array([a, b, c])
	var floor_at := floorf(at / whole) * whole
	while floor_at < end:
		for layer: Array in layers:
			var next: float = floor_at + layer[0]
			if next > at and floor_at < end:
				_fan(_between(points, depths, floor_at, next), layer[1] if layer.size() > 2 else lit(layer[1], normal))
			floor_at = next


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	face(a, b, c)
	face(a, c, d)


# Shade turns violet and then cobalt instead of black, and light turns to cream.
func lit(base: Color, normal: Vector3) -> Color:
	if raw:
		return base
	var facing := normal.dot(sun)
	var out := base
	if facing > 0.55:
		out = base.lerp(gleam, (facing - 0.55) * 0.7)
	else:
		var gloom := clampf((0.55 - facing) / 1.15, 0.0, 1.0)
		out = Look.along([base, base.lerp(shade[0], 0.62), shade[1]], gloom)
	return out.lerp(haze, fade).lerp(Color(_spill, 1), _spill.a)


# A letter standing on "at", which is its bottom left corner.
func letter(glyph: Letters.Glyph, at: Vector3, tall: float, deep: float, bevel := 3.4, bump := 5.0) -> void:
	var unit := tall / 100.0
	for piece: Letters.Piece in glyph.pieces:
		var rims := _rims(piece, -1.0, bevel, 17.0)
		var rim: Array[PackedVector2Array] = rims[0]
		var lip: Array[PackedVector2Array] = rims[1]
		var solid := func(spot: Vector2) -> bool: return _inside(spot, lip)
		var sheet := _sheet(rim, lip, PackedVector2Array(), _bounds(lip[0]), 21.0, 8.0, solid)
		_front(sheet, at, unit, bump, tall)
		_walls(rim, lip, at, unit, bevel, deep, tall)


# A wall of rock covering "area" (letter units, y down) with holes punched through it.
# Each hole is [Letters.Piece, shift], and "at" is where the point (0, 100) goes.
func pierced(area: Rect2, holes: Array, at: Vector3, tall: float, deep: float, bevel := 4.0, bump := 16.0, step := 9.0,
		gap := 26.0) -> void:
	var unit := tall / 100.0
	var rims: Array[PackedVector2Array] = []
	var lips: Array[PackedVector2Array] = []
	for hole: Array in holes:
		var found := _rims(hole[0], 1.0, bevel, step, hole[1])
		rims.append_array(found[0])
		lips.append_array(found[1])
	var edge := PackedVector2Array()
	for i: int in 24:
		var t := i / 24.0
		edge.append(area.position + Vector2(area.size.x * t, 0))
		edge.append(area.position + Vector2(area.size.x, area.size.y * t))
		edge.append(area.end - Vector2(area.size.x * t, 0))
		edge.append(area.end - Vector2(area.size.x, area.size.y * t))
	var solid := func(spot: Vector2) -> bool: return not _inside(spot, lips)
	_front(_sheet(rims, lips, edge, area, gap, gap * 0.35, solid), at, unit, bump, tall)
	_walls(rims, lips, at, unit, bevel, deep, tall, true)


# A loose stone. "size" is its half extent on each axis.
func stone(at: Vector3, size: Vector3, rounds := 1, jitter := 0.3) -> void:
	var turn := Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, random.randf() * TAU))
	var faces := ball(rounds, jitter, random.randi() % 9999)
	for i: int in range(0, faces.size(), 3):
		face(at + turn * faces[i] * size, at + turn * faces[i + 1] * size, at + turn * faces[i + 2] * size)


# The corners of a rough ball, clockwise from outside. Faces that jitter has folded over keep
# their turn, so nothing shows through.
static func ball(rounds: int, jitter: float, key: int) -> PackedVector3Array:
	var faces := Shape.sphere(rounds, jitter, key)
	var out := 0.0
	for i: int in range(0, faces.size(), 3):
		out += (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).dot(faces[i])
	if out < 0.0:
		faces.reverse()
	return faces


# A stepped tower of rock standing on "at".
func mesa(at: Vector3, wide: float, tall: float, steps := 3, sides := 8, squash := 0.7) -> void:
	var low := 0.0
	var reach := wide
	var turn := random.randf() * TAU
	for step: int in steps:
		var high := low + tall * (0.5 if step == 0 else 0.5 / (steps - 1)) if steps > 1 else tall
		var foot := PackedVector3Array()
		var waist := PackedVector3Array()
		var head := PackedVector3Array()
		for side: int in sides:
			var angle := turn + TAU * (side + random.randf_range(-0.22, 0.22)) / sides
			var out := Vector3(cos(angle), 0, sin(angle) * squash)
			var wobble := random.randf_range(0.9, 1.1)
			foot.append(at + out * reach * wobble + Vector3.UP * low)
			waist.append(at + out * reach * wobble * random.randf_range(0.86, 0.97)
				+ Vector3.UP * lerpf(low, high, random.randf_range(0.4, 0.62)))
			head.append(at + out * reach * wobble * random.randf_range(0.78, 0.88) + Vector3.UP * high)
		var middle := at + Vector3.UP * high
		for side: int in sides:
			var next := (side + 1) % sides
			quad(foot[side], waist[side], waist[next], foot[next])
			quad(waist[side], head[side], head[next], waist[next])
			face(middle, head[next], head[side])
		low = high
		reach *= 0.74


# How deep a point lies in the layers.
func _depth(at: Vector3) -> float:
	var drift := sin(at.x * 0.43 + at.z * 0.31) * sway + sin(at.x * 1.13 + 1.7) * sway * 0.4
	return (top - at.y + drift) / grain


func _fan(points: PackedVector3Array, color: Color) -> void:
	for i: int in range(2, points.size()):
		shape.tri(points[0], points[i - 1], points[i], color, _kind)


# The part of a flat polygon whose depth is between two levels.
static func _between(points: PackedVector3Array, depths: PackedFloat32Array, low: float, high: float) -> PackedVector3Array:
	var kept := PackedVector3Array()
	var kept_depths := PackedFloat32Array()
	for i: int in points.size():
		var j := (i + 1) % points.size()
		if depths[i] >= low:
			kept.append(points[i])
			kept_depths.append(depths[i])
		if (depths[i] >= low) != (depths[j] >= low):
			kept.append(points[i].lerp(points[j], (low - depths[i]) / (depths[j] - depths[i])))
			kept_depths.append(low)
	var out := PackedVector3Array()
	for i: int in kept.size():
		var j := (i + 1) % kept.size()
		if kept_depths[i] <= high:
			out.append(kept[i])
		if (kept_depths[i] <= high) != (kept_depths[j] <= high):
			out.append(kept[i].lerp(kept[j], (high - kept_depths[i]) / (kept_depths[j] - kept_depths[i])))
	return out


# Each ring as short steps, and a second line "bevel" away from it on the given side.
func _rims(piece: Letters.Piece, side: float, bevel: float, step: float, shift := Vector2.ZERO) -> Array:
	var rim: Array[PackedVector2Array] = []
	var lip: Array[PackedVector2Array] = []
	for ring: int in piece.rings.size():
		var corners := piece.rings[ring]
		var count := corners.size()
		var moved := PackedVector2Array()
		for i: int in count:
			# Every so often a corner has a chip knocked off it.
			var cut := random.randf_range(0.8, 1.35) if random.randf() > 0.16 else random.randf_range(1.8, 2.4)
			moved.append(corners[i] + piece.miters[ring][i] * bevel * cut * side)
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i: int in count:
			var j := (i + 1) % count
			var parts := maxi(1, roundi(corners[i].distance_to(corners[j]) / step))
			for k: int in parts:
				outer.append(shift + corners[i].lerp(corners[j], float(k) / parts))
				inner.append(shift + moved[i].lerp(moved[j], float(k) / parts))
		rim.append(outer)
		lip.append(inner)
	return [rim, lip]


# Triangles between the lips and "edge" with loose points scattered among them. The loose ones
# come last, so anything below "rim" lies on an outline.
func _sheet(rims: Array[PackedVector2Array], lips: Array[PackedVector2Array], edge: PackedVector2Array,
		area: Rect2, gap: float, clear: float, solid: Callable) -> Dictionary:
	var outline := edge.duplicate()
	for lip: PackedVector2Array in lips:
		outline.append_array(lip)
	var loose := PackedVector2Array()
	var row := 0
	var y := area.position.y + gap * 0.5
	while y < area.end.y:
		var x := area.position.x + gap * (0.25 if row % 2 else 0.75)
		while x < area.end.x:
			var spot := Vector2(x, y) + Vector2(random.randf_range(-0.3, 0.3), random.randf_range(-0.3, 0.3)) * gap
			if area.has_point(spot) and solid.call(spot) and _clear_of(spot, outline, clear):
				loose.append(spot)
			x += gap
		y += gap * 0.86
		row += 1
	var spots := PackedVector2Array()
	var found := PackedInt32Array()
	var rim := 0
	# Triangles may cut across an outline. Its edge gets a point in the middle until none do.
	for attempt: int in 12:
		spots = edge.duplicate()
		for lip: PackedVector2Array in lips:
			spots.append_array(lip)
		rim = spots.size()
		spots.append_array(loose)
		found = Geometry2D.triangulate_delaunay(spots)
		if not _split(rims, lips, edge.size(), found):
			break
	var faces := PackedInt32Array()
	for i: int in range(0, found.size(), 3):
		var a := spots[found[i]]
		var b := spots[found[i + 1]]
		var c := spots[found[i + 2]]
		var turn := (b - a).cross(c - a)
		if absf(turn) < 0.01 or not solid.call((a + b + c) / 3.0):
			continue
		if turn > 0.0:
			faces.append_array([found[i], found[i + 1], found[i + 2]])
		else:
			faces.append_array([found[i], found[i + 2], found[i + 1]])
	return {"spots": spots, "rim": rim, "faces": faces}


# Halves every edge of the lips, and of the rims beside them, that no triangle has as a side.
static func _split(rims: Array[PackedVector2Array], lips: Array[PackedVector2Array], from: int, found: PackedInt32Array) -> bool:
	var sides := {}
	for i: int in found.size():
		var a := found[i]
		var b := found[i + 1 if i % 3 < 2 else i - 2]
		sides[Vector2i(mini(a, b), maxi(a, b))] = true
	var any := false
	for ring: int in lips.size():
		var lip := lips[ring]
		var rim := rims[ring]
		var count := lip.size()
		for i: int in range(count - 1, -1, -1):
			var j := (i + 1) % count
			if not sides.has(Vector2i(from + mini(i, j), from + maxi(i, j))):
				lip.insert(i + 1, (lip[i] + lip[j]) * 0.5)
				rim.insert(i + 1, (rim[i] + rim[j]) * 0.5)
				any = true
		lips[ring] = lip
		rims[ring] = rim
		from += count
	return any


func _front(sheet: Dictionary, at: Vector3, unit: float, bump: float, tall: float) -> void:
	var spots: PackedVector2Array = sheet.spots
	var points := PackedVector3Array()
	for i: int in spots.size():
		var out := random.randf_range(0.0, bump) * unit if i >= int(sheet.rim) else 0.0
		points.append(at + Vector3(spots[i].x * unit, tall - spots[i].y * unit, out))
	var faces: PackedInt32Array = sheet.faces
	for i: int in range(0, faces.size(), 3):
		face(points[faces[i]], points[faces[i + 1]], points[faces[i + 2]])


# The bevel and the sides behind it. Around a hole they face inwards and make a tunnel.
func _walls(rim: Array[PackedVector2Array], lip: Array[PackedVector2Array], at: Vector3, unit: float,
		bevel: float, deep: float, tall: float, inwards := false) -> void:
	for ring: int in rim.size():
		var count := rim[ring].size()
		var cuts := rings if inwards and rings else [[0.48], [1.0]]
		var rows: Array[PackedVector3Array] = []
		for row: int in cuts.size() + 2:
			rows.append(PackedVector3Array())
		for i: int in count:
			var near := minf(rim[ring][i].distance_to(rim[ring][i - 1]), rim[ring][i].distance_to(rim[ring][(i + 1) % count]))
			var loose := minf(1.8, near * 0.25) * unit
			var edge := at + Vector3(rim[ring][i].x * unit, tall - rim[ring][i].y * unit, 0)
			var front := at + Vector3(lip[ring][i].x * unit, tall - lip[ring][i].y * unit, 0)
			rows[0].append(front)
			rows[1].append(edge + Vector3.BACK * -bevel * unit)
			for cut: int in cuts.size():
				var depth: float = cuts[cut][0]
				var rough := Vector3.ZERO
				if cut < cuts.size() - 1:
					depth += random.randf_range(-0.25, 0.25) * (float(cuts[cut + 1][0]) - depth)
					rough = Vector3(random.randf_range(-1, 1), random.randf_range(-1, 1), 0) * loose
				rows[cut + 2].append(edge + rough + Vector3.BACK * -lerpf(bevel * unit, deep, depth))
		for row: int in rows.size() - 1:
			if row and cuts[row - 1].size() > 1:
				_ring = cuts[row - 1][1]
			for i: int in count:
				var j := (i + 1) % count
				if inwards:
					quad(rows[row][i], rows[row][j], rows[row + 1][j], rows[row + 1][i])
				else:
					quad(rows[row][i], rows[row + 1][i], rows[row + 1][j], rows[row][j])
		_ring.a = 0.0


static func _bounds(ring: PackedVector2Array) -> Rect2:
	var box := Rect2(ring[0], Vector2.ZERO)
	for spot: Vector2 in ring:
		box = box.expand(spot)
	return box


# Inside an odd number of rings: in the outline but not in a hole, or on an island in a hole.
static func _inside(spot: Vector2, rings: Array[PackedVector2Array]) -> bool:
	var odd := false
	for ring: PackedVector2Array in rings:
		if Geometry2D.is_point_in_polygon(spot, ring):
			odd = not odd
	return odd


static func _clear_of(spot: Vector2, others: PackedVector2Array, gap: float) -> bool:
	for other: Vector2 in others:
		if other.distance_squared_to(spot) < gap * gap:
			return false
	return true
