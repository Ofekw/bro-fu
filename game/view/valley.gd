extends RefCounted
## The floor of the canyon: flat steps of rock down to a river, which runs through the gate. Its two
## parts repeat sideways without a seam. The far one is coarser, since the haze leaves little of it.

const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")

const WIDTH := 560.0
# How far off it begins, how far the finer part reaches and how far off it ends. It begins close by, because
# on its side the canyon shows the floor from much nearer than when that lies far below.
const NEAR := 26.0
const MEET := 430.0
const FAR := 1180.0
# How far off each part has its middle. A part repeats by the place of that, and a Swing slants the canyon.
const MIDDLE := (NEAR + MEET) * 0.5
const FAR_MIDDLE := (MEET + FAR) * 0.5
const ROWS := Vector2i(20, 10)
const COLUMNS := Vector2i(32, 16)
# How high a step is, how far its foot stands out from its edge, how much of it is the lip on top and how
# many units each layer of the rock in it counts for.
const RISE := 4.0
const LEAN := 1.5
const LIP := 0.2
const GRAIN := 2.5
# Where in Look's "terraces" the colour of an edge is. The two beside it are for stretches that are lit.
const EDGE := 7.0

var _noise := FastNoiseLite.new()
var _random := RandomNumberGenerator.new()
# The corners of the finer part, row by row: how far along, how many steps up and how deep.
var _corners: Array[PackedVector3Array] = []
var _shape: Shape


func _init() -> void:
	_noise.seed = 5
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_octaves = 2
	_noise.frequency = 1.0 / 110.0
	for i: int in ROWS.x:
		_corners.append(_row(i, NEAR, MEET, ROWS.x, COLUMNS.x))
	# Where the two parts meet they share their corners, with one more halfway between each two.
	var last := PackedVector3Array()
	for at: Vector3 in _row(0, MEET, FAR, ROWS.y, COLUMNS.y):
		if last:
			last.append((last[-1] + at) * 0.5)
		last.append(at)
	_corners.append(last)


func near() -> ArrayMesh:
	return _build(_corners, MIDDLE)


func far() -> ArrayMesh:
	var corners: Array[PackedVector3Array] = []
	for i: int in ROWS.y + 1:
		corners.append(_row(i, MEET, FAR, ROWS.y, COLUMNS.y))
	return _build(corners, FAR_MIDDLE)


## How high above the water something has to stand there to be in the ground all round, if it reaches that far.
func under(x: float, z: float, reach: float) -> float:
	var wide := WIDTH / COLUMNS.x
	var least := INF
	for i: int in range(1, ROWS.x):
		if _corners[i - 1][0].z + wide > z - reach and _corners[i + 1][0].z - wide < z + reach:
			for j: int in range(floori((x - reach) / wide - 0.3), ceili((x + reach) / wide + 0.3) + 1):
				least = minf(least, _corners[i][posmod(j + COLUMNS.x / 2, COLUMNS.x)].y)
	return RISE * floorf(least)


# The corners of one row of the grid. Each is off its place by up to a quarter of a square, and the last
# is the first one again.
func _row(i: int, from: float, to: float, rows: int, columns: int) -> PackedVector3Array:
	_random.seed = hash(Vector3(i, from, columns))
	var row := PackedVector3Array()
	var gap := (_depth(from, to, (i + 1.0) / rows) - _depth(from, to, float(i) / rows)) * 0.25
	if i % rows == 0:
		gap = 0.0
	for j: int in columns:
		var x := (j + _random.randf_range(-0.25, 0.25)) * WIDTH / columns - WIDTH * 0.5
		var depth := _depth(from, to, float(i) / rows) + _random.randf_range(-gap, gap)
		row.append(Vector3(x, _height(x, depth), -depth))
	row.append(row[0] + Vector3(WIDTH, 0, 0))
	return row


# The rows lie further apart the further off they are.
static func _depth(from: float, to: float, share: float) -> float:
	return (from + 50.0) * pow((to + 50.0) / (from + 50.0), share) - 50.0


# How many steps up the ground is there. Below one there's water.
func _height(x: float, depth: float) -> float:
	var bend := 4.2 * log(depth / 230.0)
	var slant := 0.18 * (sin(bend) + 4.2 * cos(bend))
	var off := absf(wrapf(x - 0.18 * depth * sin(bend), -WIDTH * 0.5, WIDTH * 0.5)) / sqrt(1.0 + slant * slant)
	# Further off it's wider, or nothing of it would be left to see.
	off /= 0.7 + 0.3 * smoothstep(50.0, 120.0, depth) + 0.8 * smoothstep(260.0, 430.0, depth)
	var away := maxf(off - 16.0, 0.0)
	# The bank, the steps beyond it, the ones that lead away from us, and hills and hollows.
	var high := 0.4 + 0.9 * clampf((off - 8.0) / 10.0, 0.0, 1.0) + 3.2 * (1.0 - exp(-away / 70.0))
	high += 2.0 * smoothstep(130.0, 430.0, depth) * clampf(away / 40.0, 0.0, 1.0)
	high += 1.7 * _rough(x, depth, 0.0) * clampf(off / 35.0, 0.0, 1.0)
	# Close by it has to stay low, or its edge comes into view when the canyon lies on its side.
	return clampf(high, 0.05, lerpf(2.9, 6.9, smoothstep(50.0, 150.0, depth)))


# Hills and hollows from -1 to 1, the same again after a whole width.
func _rough(x: float, depth: float, layer: float) -> float:
	var turn := TAU * x / WIDTH
	return clampf(1.7 * _noise.get_noise_3d(cos(turn) * WIDTH / TAU, sin(turn) * WIDTH / TAU + layer, 250.0 * log(depth + 50.0)), -1.0, 1.0)


func _build(corners: Array[PackedVector3Array], middle: float) -> ArrayMesh:
	_shape = Shape.new()
	_random.seed = 7
	for i: int in corners.size() - 1:
		for j: int in corners[i].size() - 1:
			var a := corners[i][j]
			var b := corners[i + 1][j]
			var c := corners[i + 1][j + 1]
			var d := corners[i][j + 1]
			# Split along the lower way across, so the river doesn't break off.
			if a.y + c.y < b.y + d.y:
				_tile(a, b, c)
				_tile(a, c, d)
			else:
				_tile(a, b, d)
				_tile(d, b, c)
	for i: int in _shape.points.size():
		_shape.points[i].z += middle
	return _shape.mesh()


# One triangle of the grid, cut into a flat piece for every step it takes and the walls between them.
func _tile(a: Vector3, b: Vector3, c: Vector3) -> void:
	var corners: Array[Vector3] = [a, b, c]
	var low := floori(minf(a.y, minf(b.y, c.y)))
	for level: int in range(low, floori(maxf(a.y, maxf(b.y, c.y))) + 1):
		var rim := PackedVector3Array()
		var left := PackedVector3Array()
		var right := PackedVector3Array()
		for i: int in 3:
			var from := corners[i]
			var to := corners[(i + 1) % 3]
			var start := floori(from.y)
			var stop := floori(to.y)
			if start == level:
				rim.append(Vector3(from.x, level * RISE, from.z))
			if start < level and level <= stop:
				left = _cut(from, to, level)
				rim.append(left[1])
			if start <= level and level < stop:
				rim.append(_cut(from, to, level + 1)[0])
			if stop <= level and level < start:
				rim.append(_cut(to, from, level + 1)[0])
			if stop < level and level <= start:
				right = _cut(to, from, level)
				rim.append(right[1])
		_flat(rim, level)
		if level > low:
			_wall(left, right, level)


# Where the wall up to a step crosses the way between two corners, the lower one first: its foot and its edge.
static func _cut(low: Vector3, high: Vector3, level: int) -> PackedVector3Array:
	var climb := high.y - low.y
	var edge := (level - low.y) / climb
	var foot := maxf(edge - LEAN / Vector2(high.x - low.x, high.z - low.z).length(), (edge + maxf(edge - 1.0 / climb, 0.0)) * 0.5)
	return [Vector3(lerpf(low.x, high.x, foot), (level - 1) * RISE, lerpf(low.z, high.z, foot)),
		Vector3(lerpf(low.x, high.x, edge), level * RISE, lerpf(low.z, high.z, edge))]


# The top of a step, no two in a row of the same colour, or the water, which has more of the sky in it further off.
func _flat(rim: PackedVector3Array, level: int) -> void:
	var tone := _random.randf_range(0.94 if level else 0.98, 1.0)
	var ink := clampf(2 + (level - 1) % 4 + _random.randf_range(-0.12, 0.12), 2.0, 5.0)
	var inks := PackedFloat32Array()
	for at: Vector3 in rim:
		inks.append(ink if level else 0.85 * smoothstep(120.0, 430.0, -at.z))
	for i: int in range(1, rim.size() - 1):
		_shape.step(rim[0], rim[i], rim[i + 1], Vector3.UP, tone, Vector3(inks[0], inks[i], inks[i + 1]))


func _wall(left: PackedVector3Array, right: PackedVector3Array, level: int) -> void:
	var foot := (level - 1) * RISE / GRAIN
	var top := (level - LIP) * RISE / GRAIN
	var a := left[0].lerp(left[1], 1.0 - LIP)
	var d := right[0].lerp(right[1], 1.0 - LIP)
	_shape.wall(left[0], a, d, right[0], _random.randi() % Look.TONES, Vector4(foot, top, top, foot))
	var normal := (d - left[1]).cross(right[1] - a).normalized()
	var one := _lit(left[1], level)
	var other := _lit(right[1], level)
	_shape.step(a, left[1], right[1], normal, 1.0, Vector3(one, one, other))
	_shape.step(a, right[1], d, normal, 1.0, Vector3(one, other, other))


# The colour of an edge. Some stretches are lit, most of all along the river.
func _lit(at: Vector3, level: int) -> float:
	var rough := _rough(at.x, -at.z, 1000.0)
	return EDGE + signf(rough) * smoothstep(0.1 if level == 1 else 0.35, 0.6, absf(rough)) * smoothstep(80.0, 130.0, -at.z)
