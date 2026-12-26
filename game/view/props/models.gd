extends RefCounted
## The shapes the arena's props and the marks in the air are made of, each built where it belongs: x from
## its middle, y up from the ground and z from the face of the rock, in pixels. White ones are coloured
## when drawn.

const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Solid = preload("res://game/view/props/solid.gd")

# The lift's old green, which no band of rock comes near.
const MINT := Color("4dfbd6")
# Teal in shade, so the top of the lift is darker than its lit edge.
const DECK := Color("0a5e8c")
# How much colour is left on the lower arm of an arrowhead, on the edge of a gold plank (which turns
# orange), in the dish of a gong and at the root of a spike (which turns red).
const FOLD := Color(0.93, 0.78, 0.97)
const PLANK := Color(0.92, 0.60, 0.25)
const DISH := Color(0.80, 0.64, 0.84)
const ROOT := Color(1.0, 0.32, 0.42)

# The tip comes last but two, at the origin.
const CHEVRON := [Vector2(-7, 0), Vector2(-16, 13), Vector2(-9, 13), Vector2(0, 0), Vector2(-9, -13), Vector2(-16, -13)]
const BOARD := [Vector2(-33, -15), Vector2(-33, -1), Vector2(33, -1), Vector2(33, -15)]
const HULL := [Vector2(-48, 0), Vector2(48, 0), Vector2(48, -9), Vector2(40, -18), Vector2(-40, -18), Vector2(-48, -9)]
# Once round the ring of a door: half its width, half its height, and how far in front of its middle.
const GATE := [
	Vector3(16.5, 23, 8), Vector3(18.5, 25, 11), Vector3(22, 29, 11), Vector3(24, 31, 8),
	Vector3(24, 31, -8), Vector3(22, 29, -11), Vector3(18.5, 25, -11), Vector3(16.5, 23, -8),
]
# The rings of the light in a door, each a radius and a twist, and three tones for the band inside
# each, from ink at 0 to white at 1. The middle is dark, so the arrows over it show.
const SWIRL := [Vector2(1, 0), Vector2(0.72, 0.5), Vector2(0.42, 1.1), Vector2(0.16, 1.8)]
const TONES := [[0.80, 0.67, 0.50], [0.67, 0.50, 0.36], [0.45, 0.33, 0.25], [0.2]]
const ARMS := 9
# The colours of a piñata, the one that holds out longest first.
const BANDS := [Color("12d7ff"), Color("ffd21f"), Color("ff5cf0")]
# The right wing of the bird that carries it, from the shoulder out.
const WING := [Vector2(0, 4), Vector2(12, 9), Vector2(27, 3), Vector2(21, -2), Vector2(12, -3), Vector2(0, -4)]
# One of the feathers on its head, from the root up.
const FEATHER := [
	Vector2(-1.5, 0), Vector2(-4.5, 12), Vector2(-4, 20), Vector2(0, 26), Vector2(4, 20), Vector2(4.5, 12), Vector2(1.5, 0),
]
# A dart that points right, for the way a shot went.
const DART := [Vector2(-4, -4.5), Vector2(-2, 0), Vector2(-4, 4.5), Vector2(6, 0)]
# The head of an arrow that points right, with its tip at the origin.
const TIP := [Vector2(-21, 0), Vector2(-28, 17), Vector2(0, 0), Vector2(-28, -17)]
# From the middle of a gong to its edge: a radius, and how far that ring stands out.
const GONG := [Vector2(4.5, 6), Vector2(7.5, 3), Vector2(14, 3), Vector2(16, 5), Vector2(18.5, 2.5)]
# Where the corners of a square made of two triangles lie on it.
const CORNERS := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]
# A bar of gold at its foot and at its top: half as long, how high, half as deep. It's tipped this far towards the
# viewer, so its top shows.
const INGOT := [Vector3(13, -5, 6.5), Vector3(10, 5, 4)]
const TIPPED := 0.5


# A cube one pixel wide, for stretching into beams, bars and boards.
static func block() -> ArrayMesh:
	var solid := Solid.new()
	solid.box(Vector3.ONE * -0.5, Vector3.ONE * 0.5, Color.WHITE)
	solid.shade()
	return solid.model()


# The same for glass, whose shader draws a line round every face.
static func pane() -> ArrayMesh:
	var solid := Solid.new()
	solid.box(Vector3.ONE * -0.5, Vector3.ONE * 0.5, Color.WHITE)
	for i: int in solid.bands.size():
		solid.bands[i] = CORNERS[i % CORNERS.size()]
	return solid.model()


# An arrowhead pointing right, with its tip at the origin.
static func chevron() -> ArrayMesh:
	var solid := Solid.new()
	var near := Solid.at(CHEVRON, 4)
	var far := Solid.at(CHEVRON, -4)
	solid.quad(near[0], near[1], near[2], near[3], Color.WHITE)
	solid.quad(near[0], near[3], near[4], near[5], FOLD)
	solid.quad(far[3], far[2], far[1], far[0], Color.WHITE)
	solid.quad(far[5], far[4], far[3], far[0], FOLD)
	solid.walls(near, far, [Color.WHITE])
	solid.shade()
	return solid.model()


# A crystal 24 px tall. It's a spike, a flame or a ray of light.
static func shard() -> ArrayMesh:
	var solid := Solid.new()
	var hip := Solid.level(5, 5.6, 8, 0.3)
	var root := Solid.level(5, 4.4, -1, 0.3)
	for i: int in hip.size():
		solid.tri(Vector3(0.8, 24, 0), hip[i], hip[(i + 1) % hip.size()], Color.WHITE)
	solid.walls(hip, root, [ROOT])
	solid.cap(root, ROOT, true)
	solid.shade()
	return solid.model()


# What a launch pad's plank springs from.
static func pad_base() -> ArrayMesh:
	var solid := Solid.new()
	solid.plate(_slab(30, 6, 3), -2, -38, 3, Look.NAVY, [Look.COBALT], [Look.NAVY])
	return solid.model()


# The plank, about its own middle. Its top keeps its full colour.
static func pad_plank() -> ArrayMesh:
	var solid := Solid.new()
	solid.plate(_slab(28, 3, 3), 18, -18, 2, PLANK, [PLANK, Color.WHITE, Color.WHITE, Color.WHITE, PLANK, PLANK], [Color.WHITE])
	solid.shade()
	return solid.model()


# A round gate of ten blocks with a line of light along its opening, on a step.
static func gate() -> ArrayMesh:
	var solid := Solid.new()
	var rings := []
	for cut: Vector3 in GATE:
		rings.append(Solid.oval(10, Vector2(cut.x, cut.y), 30, cut.z - 12))
	var light := [Color(Look.NEON_VIOLET, 0)]
	var blocks := [Look.PLUM, Look.VIOLET]
	solid.hoop(rings, [light, blocks, blocks, blocks, blocks, blocks, light, light])
	solid.plate(_slab(22, 6, 4), 0, -26, 2.5, Look.PLUM, [Look.PLUM], [Look.PLUM])
	solid.shade(false)
	return solid.model()


# The light in a door: a dish one pixel in radius, with arms that wind in towards the middle.
static func swirl() -> ArrayMesh:
	var solid := Solid.new()
	var near := []
	var far := []
	for ring: Vector2 in SWIRL:
		near.append(_eddy(ring, 1.0))
		far.append(_eddy(ring, -1.0))
	for i: int in SWIRL.size():
		for arm: int in ARMS:
			var next := (arm + 1) % ARMS
			var tones: Array = TONES[i]
			var tone := _energy(tones[arm % tones.size()])
			if i + 1 < SWIRL.size():
				solid.quad(near[i + 1][arm], near[i][arm], near[i][next], near[i + 1][next], tone)
				solid.quad(far[i + 1][next], far[i][next], far[i][arm], far[i + 1][arm], tone)
			else:
				solid.tri(Vector3(0, 0, 1), near[i][arm], near[i][next], tone)
				solid.tri(Vector3(0, 0, -1), far[i][next], far[i][arm], tone)
	solid.walls(near[0], far[0], [_energy(0.67)])
	return solid.model()


static func _eddy(ring: Vector2, side: float) -> PackedVector3Array:
	var around := PackedVector3Array()
	for arm: int in ARMS:
		var angle := ring.y + TAU * arm / ARMS
		around.append(Vector3(sin(angle) * ring.x, cos(angle) * ring.x, side * (1.0 + 4.0 * ring.x)))
	return around


static func _energy(heat: float) -> Color:
	return Color(Look.along([Look.INK, Look.VIOLET, Look.NEON_VIOLET, Look.HOT], heat), 0)


# One of the spikes, 24 px from its root to its point, with a ridge down its front and an outline behind it.
static func blade() -> ArrayMesh:
	var solid := Solid.new()
	var point := Vector3(0, 24, 0)
	var ridge := Vector3(0.9, 0, 2.5)
	solid.tri(Vector3(-5.1, 0, 0), point, ridge, Color(1, 1, 1, 0))
	solid.tri(ridge, point, Vector3(5.1, 0, 0), Color(0.6, 0.52, 0.86, 0))
	solid.tri(Vector3(-6.9, -1, -1), Vector3(0, 30, -1), Vector3(6.9, -1, -1), Color(Look.INK, 0))
	return solid.model()


# What spikes come out of, with the back of their housing on the face of the rock.
static func bed() -> ArrayMesh:
	var solid := Solid.new()
	solid.plate(_slab(34, 2, 1), -1, -26, 2, Look.PLUM, [Look.PLUM], [Look.PLUM])
	solid.plate(BOARD, 3.5, -14, 1.5, Look.INK, [Look.NAVY], [Look.NAVY])
	return solid.model()


# An open rack for ammo: a tray, a post at each corner and an empty gauge along the front.
static func rack(wide: float) -> ArrayMesh:
	var solid := Solid.new()
	var half := wide * 0.5
	solid.plate(_slab(half, 9, 3), -1, -27, 2, Look.NAVY, [Look.COBALT], [Look.NAVY])
	for x: float in [3.0 - half, half - 3.0]:
		for z: float in [-7.0, -21.0]:
			var middle := Vector2(x, z)
			var post := [Solid.level(4, 2.2, 22, PI / 4, middle), Solid.level(4, 3.9, 20, PI / 4, middle), Solid.level(4, 3.9, 2, PI / 4, middle)]
			solid.loft(post, Look.COBALT, [[Look.COBALT], [Look.COBALT]], Look.COBALT)
	solid.box(Vector3(3.0 - half, 2, -4), Vector3(half - 3.0, 7, 0.5), Look.INK)
	return solid.model()


# One round of ammo, with an edge towards the viewer so it shows two facets.
static func cell() -> ArrayMesh:
	var solid := Solid.new()
	var rings := []
	for cut: Vector2 in [Vector2(3, 17), Vector2(5.8, 14), Vector2(5.8, 3.5), Vector2(5.8, 0)]:
		rings.append(Solid.level(6, cut.x, cut.y, PI / 6))
	var foot := Look.NEON_CYAN.lerp(Look.COBALT, 0.5)
	solid.loft(rings, Look.HOT, [[Look.HOT], [Look.NEON_CYAN], [foot]], foot)
	solid.shade()
	return solid.model()


# A gong about its own middle, the same on both sides.
static func gong() -> ArrayMesh:
	var solid := Solid.new()
	var rings := []
	for cut: Vector2 in GONG:
		rings.append(Solid.oval(10, Vector2(cut.x, cut.x), 0, cut.y))
	for i: int in GONG.size():
		var cut: Vector2 = GONG[-1 - i]
		rings.append(Solid.oval(10, Vector2(cut.x, cut.x), 0, -cut.y))
	var rim := [Color.WHITE]
	solid.loft(rings, Color.WHITE, [rim, [DISH], rim, rim, rim, rim, rim, [DISH], rim], Color.WHITE)
	solid.shade()
	return solid.model()


# The lift from its deck down, with a thruster under each end.
static func hull() -> ArrayMesh:
	var solid := Solid.new()
	var edges := [Color(MINT, 0), Look.COBALT, Look.COBALT, Look.NAVY, Look.COBALT, Look.COBALT]
	var sides := [DECK, Look.COBALT, Look.NAVY, Look.INK, Look.NAVY, Look.COBALT]
	solid.plate(HULL, 4, -52, 4, Look.NAVY, edges, sides)
	for x: float in [-36.0, 36.0]:
		var middle := Vector2(x, -20)
		var nozzle := [Solid.level(6, 7, -13, 0, middle), Solid.level(6, 7.5, -18, 0, middle), Solid.level(6, 5.5, -22, 0, middle)]
		solid.loft(nozzle, Look.NAVY, [[Look.COBALT], [Look.NAVY]], Color(Look.HOT, 0))
	solid.shade(false)
	return solid.model()


# A splinter 24 px long that points right, for anything that flies or flashes by.
static func splinter() -> ArrayMesh:
	var solid := Solid.new()
	var hip := [Vector3(4, 3, 0), Vector3(4, 0, 3), Vector3(4, -3, 0), Vector3(4, 0, -3)]
	for i: int in hip.size():
		var next: Vector3 = hip[(i + 1) % hip.size()]
		solid.tri(Vector3(12, 0, 0), next, hip[i], Color.WHITE)
		solid.tri(Vector3(-12, 0, 0), hip[i], next, Color.WHITE)
	solid.shade()
	return solid.model()


# A sign of the game's own alphabet, this many pixels high and never much wider. Grown a little, it's
# the dark board behind that sign.
static func emblem(letter: String, tall: float, grow := 0.0) -> ArrayMesh:
	var solid := Solid.new()
	var drawn := Letters.glyph(letter)
	var size := minf(tall / 100.0, tall * 1.15 / drawn.width)
	for piece: Letters.Piece in drawn.pieces:
		var outlines := []
		for i: int in piece.rings.size():
			var outline := []
			for k: int in piece.rings[i].size():
				var corner := piece.rings[i][k] + piece.miters[i][k] * grow / size
				outline.append(Vector2(corner.x - drawn.width * 0.5, 50.0 - corner.y) * size)
			outlines.append(outline)
		_board(solid, outlines, piece.faces)
	return solid.model()


# Only the edge of such a sign, from this far inside its outline to this far outside.
static func edge(letter: String, tall: float, inside: float, outside: float) -> ArrayMesh:
	var solid := Solid.new()
	var drawn := Letters.glyph(letter)
	var size := minf(tall / 100.0, tall * 1.15 / drawn.width)
	for piece: Letters.Piece in drawn.pieces:
		for i: int in piece.rings.size():
			var lines := [PackedVector3Array(), PackedVector3Array()]
			for k: int in piece.rings[i].size():
				for side: int in 2:
					var corner := piece.rings[i][k] + piece.miters[i][k] * (outside if side else -inside) / size
					lines[side].append(Vector3(corner.x - drawn.width * 0.5, 50.0 - corner.y, 0) * size)
			for k: int in lines[0].size():
				var next: int = (k + 1) % lines[0].size()
				solid.quad(lines[1][k], lines[1][next], lines[0][next], lines[0][k], Color.WHITE)
	return solid.model()


# An eight-sided board, for the middle of a piñata or a dot in a line.
static func disc(radius: float) -> ArrayMesh:
	var outline := []
	for i: int in 8:
		outline.append(Vector2.from_angle(PI / 8 - TAU * i / 8) * radius)
	return _cut(outline)


# One of the strips a parachute is made of, from left to right. The origin is in the middle of the hem.
static func gore(k: int) -> ArrayMesh:
	return _cut(_gores(k, k))


# The dark board behind all of them.
static func canopy() -> ArrayMesh:
	return _cut(Solid.inset(_gores(0, BANDS.size() - 1), -3.0))


# Round the strips from this one to that one: along the top, then back along the hem, which is hollow in every strip.
static func _gores(first: int, last: int) -> Array:
	var outline := []
	for i: int in range(4 * first, 4 * last + 5):
		var x := -27.0 + 4.5 * i
		outline.append(Vector2(x, 24.0 * sqrt(1.0 - pow(x / 28.0, 2.0))))
	for k: int in range(last, first - 1, -1):
		outline.append_array([Vector2(18.0 * k - 9.0, 0), Vector2(18.0 * k - 18.0, 5)])
	outline.append(Vector2(18.0 * first - 27.0, 0))
	return outline


static func feather() -> ArrayMesh:
	return _cut(FEATHER)


static func dart() -> ArrayMesh:
	return _cut(DART)


# The head of the arrow to a knockout. Grown a little, it's the dark board behind it.
static func tip(grow := 0.0) -> ArrayMesh:
	return _cut(Solid.inset(TIP, -grow))


# The same for an arrowhead that says "this way".
static func pointer(grow := 0.0) -> ArrayMesh:
	return _cut(Solid.inset(CHEVRON, -grow))


# What a line runs out into, one pixel wide where they meet and one pixel long, for stretching.
static func taper() -> ArrayMesh:
	return _cut([Vector2(0, -0.5), Vector2(0, 0.5), Vector2(1, 0)])


# A bar of gold. The tones are for its top, its front and its other sides.
static func ingot(tones: Array) -> ArrayMesh:
	var solid := Solid.new()
	var rings := _ingot()
	solid.cap(rings[1], tones[0])
	solid.walls(rings[1], rings[0], [tones[2], tones[2], tones[1], tones[2]])
	return solid.model()


# The board behind it, this much bigger.
static func ingot_back(grow: float) -> ArrayMesh:
	var rings := _ingot()
	var outline := []
	for corner: Vector3 in [rings[1][0], rings[1][1], rings[0][1], rings[0][2], rings[0][3], rings[0][0]]:
		outline.append(Vector2(corner.x, corner.y))
	return _cut(Solid.inset(outline, -grow))


static func _ingot() -> Array[PackedVector3Array]:
	var rings: Array[PackedVector3Array] = []
	for size: Vector3 in INGOT:
		var ring := PackedVector3Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			ring.append(Vector3(corner.x * size.x, size.y, corner.y * size.z).rotated(Vector3.RIGHT, TIPPED))
		rings.append(ring)
	return rings


# The bird that holds a piñata up, seen from the front. It stands on the end of the rope. Its eyes and
# its feathers move, so they aren't part of it.
static func bird() -> ArrayMesh:
	var solid := Solid.new()
	var shade := Color("d9c6ff")
	var beak := Color("ff7a1a")
	solid.loft([
		Solid.oval(6, Vector2(4, 5), 9, 6), Solid.oval(6, Vector2(8.5, 9), 10, 1), Solid.oval(6, Vector2(6, 7), 11, -8),
	], Look.PAPER, [[Look.PAPER, Look.PAPER, shade, shade, shade, Look.PAPER], [shade]], shade)
	solid.loft([
		Solid.oval(6, Vector2(6, 5.5), 26, 8), Solid.oval(6, Vector2(9.5, 8.5), 26, 3), Solid.oval(6, Vector2(7, 6.5), 26, -5),
	], Look.PAPER, [[Look.PAPER, Look.PAPER, shade, shade, shade, Look.PAPER], [shade]], shade)
	var tip := Vector3(0, 14, 17)
	var root := [Vector3(-3.6, 24, 8), Vector3(3.6, 24, 8), Vector3(0, 19, 8)]
	for i: int in 3:
		solid.tri(tip, root[i], root[(i + 1) % 3], beak)
	for x: float in [-3.0, 3.0]:
		solid.box(Vector3(x - 0.9, -1, 0), Vector3(x + 0.9, 5, 1.8), beak)
	solid.shade()
	return solid.model()


# Its right wing. Turned round, it's the left one.
static func wing() -> ArrayMesh:
	var solid := Solid.new()
	solid.plate(WING, 1.6, -1.6, 0.8, Look.PAPER, [Look.PAPER, Look.PAPER, Look.INK, Look.INK, Color("d9c6ff"), Look.PAPER], [Look.INK])
	solid.shade()
	return solid.model()


# One shape cut out of a board.
static func _cut(outline: Array) -> ArrayMesh:
	var solid := Solid.new()
	_board(solid, [outline], Geometry2D.triangulate_polygon(PackedVector2Array(outline)))
	return solid.model()


# A sign cut out of a board. The faces are corners of its outlines, counted on from one to the next.
static func _board(solid: Solid, outlines: Array, faces: PackedInt32Array) -> void:
	var corners := PackedVector3Array()
	for outline: Array in outlines:
		corners.append_array(Solid.at(outline, 2))
		solid.walls(Solid.at(outline, 2), Solid.at(outline, -2), [Color(0.62, 0.5, 0.82)])
	for i: int in range(0, faces.size(), 3):
		var a := corners[faces[i]]
		var b := corners[faces[i + 1]]
		var c := corners[faces[i + 2]]
		# They may run either way round, but only one of those faces the viewer.
		if (c - a).cross(b - a).z > 0.0:
			solid.tri(a, b, c, Color.WHITE)
		else:
			solid.tri(a, c, b, Color.WHITE)


# The outline of a slab that sinks a little into the ground, with its top corners cut off.
static func _slab(half: float, top: float, cut: float) -> Array:
	return [
		Vector2(-half, -3), Vector2(-half, top - cut), Vector2(cut - half, top),
		Vector2(half - cut, top), Vector2(half, top - cut), Vector2(half, -3),
	]
