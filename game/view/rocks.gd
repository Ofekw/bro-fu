extends RefCounted
## Low-poly rock, all cut from the same layer cake: mesas, spires, islands, arches and
## boulders. Everything is centred on x = z = 0 and stands on y = 0.

const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")


# A mesa worn into steps: cliffs with slopes of rubble between them. Each ring is its radius and how high
# it lies, from the foot up. Every other corner lies further in, so the flanks are all buttresses
# and gullies, and the light catches one side of each. Grain is how many units one band-unit covers,
# and squash flattens the rock from front to back.
static func mesa(shape: Shape, key: int, rings: Array, sides := 14, grain := 6.0, crease := 0.2, squash := 0.8) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var lift := random.randf() * 19.0
	var ways: Array[Vector3] = []
	var level := PackedFloat32Array()
	for i: int in sides:
		var angle := TAU * (i + random.randf_range(-0.28, 0.28)) / sides
		ways.append(Vector3(cos(angle), 0, sin(angle) * squash) * (1.0 - crease * (i % 2) * random.randf_range(0.7, 1.3)))
		# Bands kink at every crease because each corner is knocked a little out of level.
		level.append(lift + random.randf_range(-0.2, 0.2))
	var low := PackedVector3Array()
	var middle := Vector3.ZERO
	for r: int in rings.size():
		var ring: Vector2 = rings[r]
		var high := PackedVector3Array()
		middle.y = ring.y
		for i: int in sides:
			var at := middle + ways[i] * ring.x * random.randf_range(0.94, 1.06)
			if r:
				at.y += random.randf_range(-0.015, 0.015) * rings[-1].y
			high.append(at)
		for i: int in sides if r else 0:
			var j := (i + 1) % sides
			var corners := [low[i], low[j], high[j], high[i]]
			var heights := [level[i] + low[i].y / grain, level[j] + low[j].y / grain, level[j] + high[j].y / grain, level[i] + high[i].y / grain]
			# Two facets, cut one way or the other.
			for half: Array in [[0, 1, 2], [0, 2, 3]] if random.randf() < 0.5 else [[0, 1, 3], [1, 2, 3]]:
				shape.chip(corners[half[0]], corners[half[1]], corners[half[2]], random.randi() % Look.TONES,
					Vector3(heights[half[0]], heights[half[1]], heights[half[2]]))
		low = high
		# The next step may sit a little to one side.
		if r % 2 == 0:
			middle.x += random.randf_range(-0.05, 0.05) * ring.x
	middle.y = rings[-1].y
	for i: int in sides:
		shape.tri(middle, low[i], low[(i + 1) % sides], Look.CREAM.lerp(Look.ORANGE, random.randf_range(0.0, 0.22)))


# A slab that hangs in the air, flat on top and coming to a crooked point below.
static func island(shape: Shape, key: int, radius: float, depth: float, grain := 1.6, sides := 11) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var lift := random.randf() * 19.0
	var rings: Array[PackedVector3Array] = []
	var level := PackedFloat32Array()
	var ways: Array[Vector3] = []
	var turn := random.randf() * TAU
	for i: int in sides:
		var angle := turn + TAU * (i + random.randf_range(-0.3, 0.3)) / sides
		ways.append(Vector3(cos(angle), 0, sin(angle) * 0.62) * random.randf_range(0.88, 1.1))
		level.append(lift + random.randf_range(-0.25, 0.25))
	for ring: Vector2 in [Vector2(1.0, 0.0), Vector2(0.96, -0.22), Vector2(0.74, -0.52), Vector2(0.4, -0.8)]:
		var corners := PackedVector3Array()
		for way: Vector3 in ways:
			corners.append(way * radius * ring.x * random.randf_range(0.93, 1.05)
				+ Vector3(0, depth * ring.y * random.randf_range(0.88, 1.1), 0))
		rings.append(corners)
	var tip := Vector3(random.randf_range(-0.12, 0.12) * radius, -depth, 0)
	for i: int in sides:
		var j := (i + 1) % sides
		shape.tri(Vector3.ZERO, rings[0][i], rings[0][j], Look.CREAM.lerp(Look.ORANGE, random.randf_range(0.0, 0.15)))
		for r: int in rings.size() - 1:
			var low := rings[r + 1]
			var high := rings[r]
			shape.wall(low[i], low[j], high[j], high[i], random.randi() % Look.TONES, Vector4(
				level[i] + low[i].y / grain, level[j] + low[j].y / grain, level[j] + high[j].y / grain, level[i] + high[i].y / grain))
		var last := rings[-1]
		var end := level[i] + tip.y / grain
		shape.wall(last[i], tip, tip, last[j], random.randi() % Look.TONES, Vector4(
			level[i] + last[i].y / grain, end, end, level[j] + last[j].y / grain))


# A mesa with a hole worn right through it. The outline and the hole each run from the left
# foot, over the top, to the right foot.
static func gate(shape: Shape, key: int, outline: Array, hole: Array, deep: float, grain := 6.0) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var lift := random.randf() * 19.0
	var rim: Array[Vector3] = []
	var lip: Array[Vector3] = []
	var ridge: Array[Vector3] = []
	var rough := func(size: float) -> Vector3:
		return Vector3(random.randf_range(-size, size), random.randf_range(-size, size), 0)
	for at: Vector2 in hole:
		lip.append(Vector3(at.x, at.y, deep * random.randf_range(0.5, 0.72)) + rough.call(0.5))
	for at: Vector2 in outline:
		var edge: Vector3 = Vector3(at.x, at.y, deep * random.randf_range(0.2, 0.45)) + rough.call(0.6)
		var close := lip[0]
		for spot: Vector3 in lip:
			if spot.distance_squared_to(edge) < close.distance_squared_to(edge):
				close = spot
		rim.append(edge)
		ridge.append(edge.lerp(close, random.randf_range(0.38, 0.62)) + Vector3(0, 0, deep * random.randf_range(0.3, 0.55)))
	var level := func(at: Vector3) -> float: return lift + at.y / grain + 0.16 * sin(at.x * 1.7) + 0.05 * at.z
	var facet := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		shape.chip(a, b, c, random.randi() % Look.TONES, Vector3(level.call(a), level.call(b), level.call(c)))
	# The front, out from the hole to the ridge and from there to the edge.
	var i := 0
	var j := 0
	while i < ridge.size() - 1 or j < lip.size() - 1:
		if i < ridge.size() - 1 and (j == lip.size() - 1 or ridge[i + 1].distance_squared_to(lip[j]) < lip[j + 1].distance_squared_to(ridge[i])):
			facet.call(lip[j], ridge[i], ridge[i + 1])
			i += 1
		else:
			facet.call(lip[j], ridge[i], lip[j + 1])
			j += 1
	var back := Vector3(0, 0, -deep * 1.7)
	for at: int in rim.size() - 1:
		facet.call(ridge[at], rim[at], rim[at + 1])
		facet.call(ridge[at], rim[at + 1], ridge[at + 1])
		var a := rim[at]
		var b := rim[at + 1]
		if absf(b.y - a.y) < absf(b.x - a.x) * 0.7:
			shape.quad(a, a + back, b + back, b, Look.CREAM.lerp(Look.ORANGE, random.randf_range(0.0, 0.2)))
		else:
			facet.call(a, a + back, b + back)
			facet.call(a, b + back, b)
	for at: int in lip.size() - 1:
		facet.call(lip[at] + back, lip[at], lip[at + 1])
		facet.call(lip[at] + back, lip[at + 1], lip[at + 1] + back)

# A loose lump, one unit across. Its own light does the rest: warm on top, cobalt below.
static func boulder(shape: Shape, key: int, at := Vector3.ZERO, size := Vector3.ONE, color := Look.ORANGE) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var faces := Shape.sphere(0, 0.42, key)
	var turn := Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, 0))
	for i: int in range(0, faces.size(), 3):
		var tone := color.lerp(Look.MAGENTA if random.randf() < 0.35 else Look.BUTTER, random.randf_range(0.0, 0.3))
		shape.tri(at + turn * faces[i] * size * 0.5, at + turn * faces[i + 1] * size * 0.5, at + turn * faces[i + 2] * size * 0.5, tone)
