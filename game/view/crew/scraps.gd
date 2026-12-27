extends RefCounted

# What spills out of the fallen: letters from the courier, cards from the trickster, keys and
# springs from the computer, feathers from the acrobat. A bro loses a few things of his own instead,
# larger than life, so that everybody can see whose they are. They flutter or bounce in the simulation's
# pixels, y down, and shrink away soon after they land, so nobody mistakes the litter for a fighter.

const Surfaces := preload("res://game/view/crew/surfaces.gd")

enum Kind {
	LETTER, CARD, EYE, KEY, SPRING, FEATHER,
	GLASSES, RED_PILL, BLUE_PILL,
	VISOR, BADGE, BOLT,
	HEADBAND, TAGS, CARTRIDGE,
	SHADES, LAMP, GEAR, PISTON,
}

const MOST := 96
# What each player is full of.
const SORTS := [Kind.LETTER, Kind.CARD, Kind.KEY, Kind.FEATHER]
# What each bro has on him, by his number. The first of it flies highest.
const OWN := [
	[Kind.GLASSES, Kind.RED_PILL, Kind.BLUE_PILL],
	[Kind.VISOR, Kind.BADGE, Kind.BOLT, Kind.BOLT, Kind.BOLT],
	[Kind.HEADBAND, Kind.TAGS, Kind.CARTRIDGE, Kind.CARTRIDGE, Kind.CARTRIDGE, Kind.CARTRIDGE],
	[Kind.LAMP, Kind.SHADES, Kind.GEAR, Kind.PISTON, Kind.GEAR],
]
# What of it comes off his head, and what's round and lies on its side.
const WORN := [Kind.GLASSES, Kind.VISOR, Kind.HEADBAND, Kind.SHADES, Kind.LAMP]
const ROUND := [Kind.RED_PILL, Kind.BLUE_PILL, Kind.BOLT, Kind.CARTRIDGE, Kind.PISTON]
# By kind: how hard the air holds it back, how high it bounces, and how far its middle is from the
# floor once it lies there.
const DRAG := [
	8.0, 8.0, 0.0, 0.0, 0.0, 14.0,
	0.0, 0.0, 0.0,
	0.0, 0.0, 0.0,
	5.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0,
]
const BOUNCE := [
	0.0, 0.0, 0.5, 0.42, 0.55, 0.0,
	0.3, 0.5, 0.5,
	0.3, 0.4, 0.5,
	0.0, 0.2, 0.5,
	0.3, 0.45, 0.4, 0.3,
]
const REST := [
	2.4, 3.2, 2.5, 2.6, 2.2, 2.2,
	3.2, 3.0, 3.0,
	3.2, 5.2, 3.5,
	4.0, 6.3, 3.1,
	3.6, 4.0, 5.3, 3.0,
]
# How many seconds something lasts at most, and how many it lies there. There's less of what a bro loses, and more to see
# in it.
const LIFE := Vector2(2.2, 3.0)
const LIES := 0.6
const STAYS := 1.0
# The dark rim. See scrap.gdshader for the missing alpha.
const EDGE := Color("05054d", 0.0)
# What's left of a red light that's out.
const OUT := Color(0.34, 0.22, 0.40)


class Scrap:
	var kind: Kind
	var at: Vector2
	var depth := 0.0
	# Pixels a second, y down and z toward the camera.
	var go := Vector3.ZERO
	var turn := Quaternion.IDENTITY
	var axis := Vector3.BACK
	var rate := 0.0
	var size := 1.0
	var age := 0.0
	var life := LIFE.y
	# How long it hangs in the air first.
	var wait := 0.0
	var dice := 0.0
	var beat := 6.0
	# Which of the two eyes it is.
	var side := 1.0
	var lying := false
	var ledge: Surfaces.Ledge
	# How it's going to lie, and whether it does yet.
	var goal := Quaternion.IDENTITY
	var flat := false


# Cuts things out of coloured paper, in pixels around their middle.
class Cutter:
	var kind := Kind.LETTER
	var _points := PackedVector3Array()
	var _ways := PackedVector3Array()
	var _inks := PackedColorArray()
	var _marks := PackedVector2Array()
	var _order := PackedInt32Array()

	# One flat face, with its corners anticlockwise as seen from outside.
	func face(corners: Array, ink: Color) -> void:
		var a: Vector3 = corners[0]
		var way := (corners[1] - a as Vector3).cross(corners[2] - a as Vector3).normalized()
		var first := _points.size()
		for corner: Vector3 in corners:
			_points.append(corner / 32.0)
			_ways.append(way)
			_inks.append(ink)
			_marks.append(Vector2(kind, 0))
		for i: int in range(1, corners.size() - 1):
			_order.append_array(PackedInt32Array([first, first + i + 1, first + i]))

	# A flat shape so far in front of the middle, or behind it and seen from there.
	func patch(shape: Array, ink: Color, high: float) -> void:
		var corners := []
		for spot: Vector2 in shape:
			corners.append(Vector3(spot.x, spot.y, high))
		if high < 0.0:
			corners.reverse()
		face(corners, ink)

	# A sheet with two sides and a dark rim.
	func sheet(shape: Array, front: Color, back: Color, rim := 1.1) -> void:
		var wider := grown(shape, rim)
		patch(wider, EDGE, 0.01)
		patch(wider, EDGE, -0.01)
		patch(shape, front, 0.6)
		patch(shape, back, -0.6)

	func strip(a: Vector2, b: Vector2, thick: float, ink: Color, high: float) -> void:
		patch(bar(a, b, thick), ink, high)

	# Something painted on both sides of a sheet.
	func mark(shape: Array, ink: Color, high := 0.9) -> void:
		patch(shape, ink, high)
		patch(shape, ink, -high)

	# Something round, turned on a lathe that only knows six sides, with a dark rim: its outline from the bottom to the top as
	# (radius, height), and the ink of each stretch of that.
	func lathe(outline: Array, inks: Array) -> void:
		for inside_out: bool in [false, true]:
			var spots := grown(outline, 1.1) if inside_out else outline
			for i: int in inks.size():
				for side: int in 6:
					var corners := []
					for corner: Vector2i in [Vector2i(i, side), Vector2i(i, side + 1), Vector2i(i + 1, side + 1), Vector2i(i + 1, side)]:
						var spot: Vector2 = spots[corner.x]
						var angle := corner.y * TAU / 6.0
						var point := Vector3(sin(angle), 0, cos(angle)) * maxf(0.0, spot.x) + Vector3.UP * spot.y
						if not corners or not point.is_equal_approx(corners[-1]) and not point.is_equal_approx(corners[0]):
							corners.append(point)
					if inside_out:
						corners.reverse()
					face(corners, EDGE if inside_out else inks[i])

	static func bar(a: Vector2, b: Vector2, thick: float) -> Array:
		var side := (b - a).normalized().orthogonal() * thick * 0.5
		return [a + side, b + side, b - side, a - side]

	static func disc(radius: float, sides: int, at := Vector2.ZERO) -> Array:
		return range(sides).map(func(i: int) -> Vector2: return at + Vector2.from_angle((i + 0.5) * TAU / sides) * radius)

	# The same shape, turned round its middle and put somewhere else.
	static func put(shape: Array, angle: float, at: Vector2) -> Array:
		return shape.map(func(spot: Vector2) -> Vector2: return spot.rotated(angle) + at)

	static func box(wide: float, high: float, at := Vector2.ZERO) -> Array:
		var x := wide * 0.5
		var y := high * 0.5
		return [at + Vector2(-x, -y), at + Vector2(x, -y), at + Vector2(x, y), at + Vector2(-x, y)]

	static func diamond(wide: float, high: float, at := Vector2.ZERO) -> Array:
		return [at + Vector2(0, -high * 0.5), at + Vector2(wide * 0.5, 0), at + Vector2(0, high * 0.5), at + Vector2(-wide * 0.5, 0)]

	# The same shape, larger by so much all round.
	static func grown(shape: Array, by: float) -> Array:
		var wider := []
		for i: int in shape.size():
			var here: Vector2 = shape[i]
			var before: Vector2 = (here - shape[i - 1]).normalized().orthogonal()
			var after: Vector2 = (shape[(i + 1) % shape.size()] - here).normalized().orthogonal()
			wider.append(here + (before + after) * by / (1.0 + before.dot(after)))
		return wider

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _ways
		arrays[Mesh.ARRAY_COLOR] = _inks
		arrays[Mesh.ARRAY_TEX_UV] = _marks
		arrays[Mesh.ARRAY_INDEX] = _order
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made


# Each is drawn by the instance with its number.
var all: Array[Scrap] = []

var _swarm: MultiMesh
var _dice: RandomNumberGenerator
var _spill := 0
var _down := 1.0


func _init(swarm: MultiMesh, dice: RandomNumberGenerator) -> void:
	_swarm = swarm
	_dice = dice
	for i: int in swarm.instance_count:
		# These multiply the mesh's own colours, and they start out black.
		swarm.set_instance_color(i, Color.WHITE)


func clear() -> void:
	all.clear()
	_spill = 0
	_swarm.visible_instance_count = 0


# Every kind in one mesh. See scrap.gdshader, which shows one of them.
static func mesh() -> ArrayMesh:
	var cut := Cutter.new()
	cut.kind = Kind.LETTER
	var paper := Color("eafff2")
	cut.sheet(Cutter.box(11.0, 7.5), paper, paper)
	cut.patch([Vector2(-5.5, 3.75), Vector2(0, -0.6), Vector2(5.5, 3.75)], Color("a8f0cc"), 0.9)
	cut.patch(Cutter.diamond(2.8, 2.8, Vector2(0, -0.4)), Color("1fb070"), 1.2)
	cut.patch(Cutter.box(2.6, 2.4, Vector2(-3.4, 1.9)), Color("1fb070"), -0.9)
	cut.patch(Cutter.box(5.6, 1.0, Vector2(0.8, -0.9)), Color("7fd9b0"), -0.9)
	cut.patch(Cutter.box(3.8, 1.0, Vector2(1.7, -2.5)), Color("7fd9b0"), -0.9)

	cut.kind = Kind.CARD
	var rose := Color("f0184c")
	cut.sheet(Cutter.box(7.2, 10.0), Color("fff6ee"), Color("ffe0e6"))
	cut.patch(Cutter.diamond(4.4, 6.0), rose, 0.9)
	cut.patch(Cutter.box(5.2, 8.0), rose, -0.9)
	cut.patch(Cutter.diamond(2.6, 3.8), Color("ffc4d2"), -1.2)

	# The right one, as you look at it. The left one is the same turned round.
	cut.kind = Kind.EYE
	cut.sheet([Vector2(-2.6, -2.8), Vector2(2.4, -0.5), Vector2(2.8, 3.8), Vector2(-2.5, -0.5)], Color("ffe62a"), Color("ffe62a"), 1.2)

	cut.kind = Kind.KEY
	_key(cut, 3.8, 2.7, -2.4, 2.0, [Color("f2f8ff"), Color("2f8bff"), Color("0a3ee0")], false)
	_key(cut, 5.0, 3.9, -3.6, 3.2, [EDGE, EDGE, EDGE], true)
	cut.patch(Cutter.box(2.2, 1.4, Vector2(-0.3, 0.4)), Color("2f8bff"), 2.3)

	cut.kind = Kind.SPRING
	for i: int in 5:
		var a := Vector2(2.6 if i % 2 else -2.6, -6.0 + 2.4 * i)
		var b := Vector2(-a.x, a.y + 2.4)
		var past := (b - a).normalized()
		for front: float in [1.0, -1.0]:
			cut.strip(a - past, b + past, 3.7, EDGE, 0.01 * front)
			cut.strip(a - past * 0.4, b + past * 0.4, 1.7, Color("4f9cff") if i % 2 else Color("cdeaff"), 0.6 * front)

	cut.kind = Kind.FEATHER
	var right := [Vector2(0, -6.0), Vector2(2.0, -3.4), Vector2(2.6, 1.0), Vector2(1.4, 5.0), Vector2(0, 7.2)]
	var left := [Vector2(0, 7.2), Vector2(-1.4, 5.0), Vector2(-2.6, 1.0), Vector2(-2.0, -3.4), Vector2(0, -6.0)]
	var whole := Cutter.grown(right + left.slice(1, 4), 1.1)
	for front: float in [1.0, -1.0]:
		cut.patch(whole, EDGE, 0.01 * front)
		cut.strip(Vector2(0, -10.0), Vector2(0, -4.0), 2.8, EDGE, 0.01 * front)
		cut.patch(right, Color("ffd21c"), 0.6 * front)
		cut.patch(left, Color("f89a14"), 0.6 * front)
		cut.strip(Vector2(0, -9.0), Vector2(0, 4.6), 0.9, Color("fff3c0"), 0.9 * front)
	_chosen(cut)
	_officer(cut)
	_major(cut)
	_machine(cut)
	return cut.mesh()


# The Chosen Bro's narrow glasses, broken in the middle, and both of the pills. Black glass alone would be a black blot at
# this size, so it has a wire rim here and shines.
static func _chosen(cut: Cutter) -> void:
	var wire := Color("c3d0ee")
	cut.kind = Kind.GLASSES
	cut.sheet(Cutter.bar(Vector2(8.6, 1.2), Vector2(12.6, -1.0), 1.2), wire, wire)
	cut.sheet(Cutter.bar(Vector2(3.0, 1.6), Vector2(-0.6, 2.8), 1.2), wire, wire)
	for half: Array in [[-0.08, Vector2(5.6, 0.7)], [0.45, Vector2(-5.2, -0.9)]]:
		var lens := [Vector2(-3.3, 0.3), Vector2(-2.5, -1.7), Vector2(2.4, -1.7), Vector2(3.4, 0.1), Vector2(2.8, 1.7), Vector2(-2.8, 1.7)]
		cut.sheet(Cutter.put(Cutter.grown(lens, 0.8), half[0], half[1]), wire, wire)
		cut.mark(Cutter.put(lens, half[0], half[1]), Color("15172c"))
		cut.mark(Cutter.put([Vector2(-1.7, -1.7), Vector2(-0.1, -1.7), Vector2(1.5, 1.7), Vector2(-0.1, 1.7)], half[0], half[1]), Color("f4f8ff"), 1.2)
	for pill: Array in [[Kind.RED_PILL, Color("e0121c"), Color("ffb9ae")], [Kind.BLUE_PILL, Color("1f49f0"), Color("b4caff")]]:
		cut.kind = pill[0]
		var outline := [Vector2(0, -5.8), Vector2(1.7, -5.4), Vector2(2.9, -3.6), Vector2(2.9, 0), Vector2(2.9, 3.6), Vector2(1.7, 5.4), Vector2(0, 5.8)]
		cut.lathe(outline, [pill[1], pill[1], pill[1], pill[2], pill[2], pill[2]])


# Officer Brotocol's badge, a piece of his visor with the red light still in it, and what he's bolted together with.
static func _officer(cut: Cutter) -> void:
	cut.kind = Kind.VISOR
	var glass := Color("20223f")
	# Straight above and below, and all splinters where it broke.
	for part: Array in [
		[Vector2(-4.4, -3.4), Vector2(3.4, -3.4), Vector2(3.4, 3.4), Vector2(-4.4, 3.4)],
		[Vector2(3.0, -3.4), Vector2(5.4, -2.6), Vector2(3.0, 0.4)],
		[Vector2(3.0, -0.6), Vector2(9.0, 2.4), Vector2(3.0, 3.4)],
		[Vector2(-4.0, 3.4), Vector2(-6.2, 2.6), Vector2(-4.0, 0.8)],
		[Vector2(-4.0, 1.4), Vector2(-9.4, -1.8), Vector2(-4.0, -3.4)],
	]:
		cut.sheet(part, glass, glass)
	cut.mark(Cutter.box(10.2, 1.7, Vector2(-0.9, -0.8)), Color("ff2a3a"))
	cut.mark(Cutter.box(8.6, 1.0, Vector2(0.2, 1.9)), Color("a9c0f4"))

	cut.kind = Kind.BADGE
	var shield := [Vector2(0, 6.4), Vector2(-5.4, 4.4), Vector2(-4.9, -1.8), Vector2(0, -6.6), Vector2(4.9, -1.8), Vector2(5.4, 4.4)]
	cut.sheet(shield, Color("e8a42a"), Color("e8a42a"))
	cut.mark(Cutter.grown(shield, -1.3), Color("ffe27c"))
	for i: int in 5:
		var way := PI / 2 + i * TAU / 5
		var point := [Vector2.ZERO, Vector2.from_angle(way - PI / 5) * 1.4, Vector2.from_angle(way) * 3.5, Vector2.from_angle(way + PI / 5) * 1.4]
		cut.mark(Cutter.put(point, 0, Vector2(0, 0.4)), Color("8a4a12"), 1.2)

	cut.kind = Kind.BOLT
	var steel := Color("a2c0dd")
	var shade := Color("546894")
	cut.lathe([Vector2(0, -5.2), Vector2(1.6, -5.2), Vector2(1.6, 0.8), Vector2(3.5, 0.8), Vector2(3.5, 4.0), Vector2(0, 4.0)], [shade, steel, shade, Color("e6f4fd"), Color.WHITE])


# What's left of Major Broblem's headband, his two tags on their chain, and rounds from his belt.
static func _major(cut: Cutter) -> void:
	cut.kind = Kind.HEADBAND
	var red := Color("ee2f2c")
	var fold := Color("c01f2a")
	# Torn at one end, and the knot with two loose ends at the other.
	cut.sheet([Vector2(-7.4, -2.4), Vector2(-3.0, -1.2), Vector2(-3.0, 2.6), Vector2(-7.4, 1.4)], fold, fold)
	cut.sheet([Vector2(-3.0, -1.2), Vector2(2.4, -2.2), Vector2(2.4, 1.6), Vector2(-3.0, 2.6)], red, red)
	cut.sheet([Vector2(-7.4, -2.4), Vector2(-7.4, -0.5), Vector2(-9.6, -2.2)], fold, fold)
	cut.sheet([Vector2(-7.4, -0.3), Vector2(-7.4, 1.4), Vector2(-9.8, 1.2)], fold, fold)
	cut.sheet([Vector2(3.2, -0.8), Vector2(9.8, 1.2), Vector2(9.0, 4.4), Vector2(3.2, 1.2)], red, red)
	cut.sheet([Vector2(3.0, -1.8), Vector2(6.4, -6.2), Vector2(9.0, -4.8), Vector2(4.4, -0.8)], fold, fold)
	cut.mark(Cutter.diamond(5.0, 5.6, Vector2(2.8, -0.3)), Color("ff6a58"))

	cut.kind = Kind.TAGS
	var plate := [Vector2(-2.5, -2.6), Vector2(-1.3, -3.9), Vector2(1.3, -3.9), Vector2(2.5, -2.6), Vector2(2.5, 2.6), Vector2(1.3, 3.9), Vector2(-1.3, 3.9), Vector2(-2.5, 2.6)]
	var chain := [Vector2(-1.6, -0.6), Vector2(-3.7, 3.2), Vector2(-3.2, 6.4), Vector2(0, 8.0), Vector2(3.2, 6.4), Vector2(3.7, 3.2), Vector2(1.6, -0.6)]
	for i: int in chain.size() - 1:
		cut.sheet(Cutter.bar(chain[i], chain[i + 1], 1.1), Color("c4ccda"), Color("c4ccda"))
	for side: float in [-1.0, 1.0]:
		var spot := Vector2(3.0 * side, -3.4)
		cut.sheet(Cutter.put(plate, 0.3 * side, spot), Color("f2f5f8"), Color("f2f5f8"))
		for row: float in [0.9, -0.9]:
			cut.mark(Cutter.put(Cutter.box(3.2, 0.9, Vector2(0, row)), 0.3 * side, spot), Color("7c86a0"))

	# Short, thick and round in front, or it's a pencil.
	cut.kind = Kind.CARTRIDGE
	var copper := Color("c4562c")
	var outline := [Vector2(0, -5.8), Vector2(2.9, -5.8), Vector2(2.9, -4.7), Vector2(2.9, -3.8), Vector2(2.9, 1.0), Vector2(2.3, 1.4), Vector2(2.1, 3.6), Vector2(1.3, 5.3), Vector2(0, 5.8)]
	cut.lathe(outline, [Color("a86a1a"), Color("f6c04a"), Color("7c4a16"), Color("f6c04a"), Color("7c4a16"), copper, Color("d9683a"), Color("d9683a")])


# What the Bro-800 has in him: an eye that goes out, wheels and a rod. And what was left of his glasses.
static func _machine(cut: Cutter) -> void:
	var steel := Color("c9dcea")
	var shade := Color("7f9dbb")
	# One loose wire: with two of them it's a rosette.
	cut.kind = Kind.LAMP
	var wire := [Vector2(-3.4, 2.4), Vector2(-7.0, 3.2), Vector2(-8.4, 6.4), Vector2(-11.6, 6.0)]
	for i: int in wire.size() - 1:
		cut.sheet(Cutter.bar(wire[i], wire[i + 1], 1.2), Color("c3d0ee"), Color("c3d0ee"))
	cut.sheet(Cutter.disc(5.0, 8), Color("5b6688"), Color("5b6688"))
	cut.mark(Cutter.disc(3.9, 8), Color("ff1a26"))
	cut.mark(Cutter.disc(1.7, 6), Color("ffd2c2"), 1.2)

	cut.kind = Kind.SHADES
	var black := Color("1b1d36")
	cut.sheet([Vector2(-9.6, 1.6), Vector2(9.6, 1.6), Vector2(9.2, 3.6), Vector2(-9.2, 3.6)], black, black)
	cut.sheet([Vector2(-8.8, 1.8), Vector2(-7.9, -2.6), Vector2(-6.4, -3.8), Vector2(-3.8, -3.8), Vector2(-2.5, -2.4), Vector2(-2.1, 1.8)], black, black)
	# There's a corner missing from the other one.
	cut.sheet([Vector2(2.1, 1.8), Vector2(2.5, -2.4), Vector2(3.8, -3.8), Vector2(4.6, -1.2), Vector2(6.2, -2.6), Vector2(6.4, -0.2), Vector2(8.6, -1.0), Vector2(8.8, 1.8)], black, black)
	cut.mark(Cutter.box(17.4, 0.9, Vector2(0, 2.8)), Color("a9c0f4"))
	cut.mark([Vector2(-7.0, -2.6), Vector2(-4.9, -3.4), Vector2(-3.4, 1.4), Vector2(-5.6, 1.4)], Color("f4f8ff"))
	cut.mark([Vector2(3.0, -2.2), Vector2(3.9, -2.8), Vector2(5.4, 1.4), Vector2(4.2, 1.4)], Color("f4f8ff"))

	cut.kind = Kind.GEAR
	for i: int in 3:
		cut.sheet(Cutter.put(Cutter.box(13.4, 3.2), i * TAU / 6, Vector2.ZERO), shade, shade)
	cut.sheet(Cutter.disc(5.0, 12), shade, shade)
	cut.mark(Cutter.disc(4.2, 12), steel)
	cut.mark(Cutter.disc(1.9, 6), EDGE, 1.2)

	cut.kind = Kind.PISTON
	cut.lathe([Vector2(0, -8.0), Vector2(2.8, -8.0), Vector2(2.8, -0.6), Vector2(1.3, -0.6), Vector2(1.3, 5.4), Vector2(0, 5.4)], [Color("546894"), shade, Color("546894"), Color.WHITE, Color.WHITE])
	cut.sheet(Cutter.disc(2.8, 8, Vector2(0, 7.2)), steel, steel)
	cut.mark(Cutter.disc(1.2, 6, Vector2(0, 7.2)), EDGE)


# A keycap from "low" to "high", so wide at the bottom and at the top. Its top, sides and bottom.
static func _key(cut: Cutter, wide: float, narrow: float, low: float, high: float, inks: Array, inside_out: bool) -> void:
	var top := []
	var bottom := []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		top.append(Vector3(corner.x * narrow, corner.y * narrow, high))
		bottom.append(Vector3(corner.x * wide, corner.y * wide, low))
	var faces := [[top, inks[0]], [[bottom[3], bottom[2], bottom[1], bottom[0]], inks[2]]]
	for i: int in 4:
		var j := (i + 1) % 4
		faces.append([[bottom[i], bottom[j], top[j], top[i]], inks[1]])
	for one: Array in faces:
		var corners: Array = one[0].duplicate()
		if inside_out:
			corners.reverse()
		cut.face(corners, one[1])


# --- Spilling out ---------------------------------------------------------------------------------


# "ways" is where the blood goes, and a share of 1 is a whole body's worth.
func burst(player: int, at: Vector2, ways: Array, share: float, down: float) -> void:
	for i: int in roundi(16.0 * share):
		var kind: Kind = SORTS[player]
		if kind == Kind.KEY and i % 6 == 5:
			kind = Kind.SPRING
		var one := _add(kind, at + Vector2(_dice.randf_range(-4, 4), _dice.randf_range(-4, 4)))
		var go := Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(60, 240)
		go += ways[i % ways.size()] * _dice.randf_range(200, 640)
		one.go = Vector3(go.x, go.y - down * _dice.randf_range(140, 440), _dice.randf_range(-70, 70))
		one.size = _dice.randf_range(0.9, 1.25)
		one.axis = Vector3(_dice.randf_range(-1, 1), _dice.randf_range(-1, 1), _dice.randf_range(0.2, 1)).normalized()
		one.rate = _dice.randf_range(9, 20) * (1.0 if _dice.randf() < 0.5 else -1.0)
		one.turn = Quaternion(Vector3.BACK, _dice.randf() * TAU)


# A pair of eyes with nobody behind them any more. They hang there, blink, and drop.
func stare(face: Vector2, down: float) -> void:
	for side: float in [-1.0, 1.0]:
		var one := _add(Kind.EYE, face + Vector2(3.4 * side * down, 0))
		one.side = side
		one.wait = 0.45
		one.go = Vector3(side * down * _dice.randf_range(20, 70), -down * 90.0, 0)
		one.turn = _upright(side, down)
		one.rate = -side * down * _dice.randf_range(4, 9)


# What a bro had on him goes up like a fountain and comes down on both sides of him, each thing at its own distance. "crown"
# is where his head is, or Vector2.INF if that came off before he died, together with what was on it. "drift" is how fast all
# of it goes to the side.
func shed(bro: int, crown: Vector2, heart: Vector2, drift: float, down: float) -> void:
	var lean := 0.0
	for kind: Kind in OWN[bro]:
		if kind in WORN and not crown.is_finite():
			continue
		var one := _add(kind, crown if kind in WORN else heart)
		one.go = Vector3(drift + 62.0 * lean, -down * (460.0 - 34.0 * absf(lean)), 0) * _dice.randf_range(0.94, 1.06)
		# It turns in the picture for the most part, or one would only see its edge.
		one.axis = Vector3(_dice.randf_range(-0.3, 0.3), _dice.randf_range(-0.3, 0.3), 1).normalized()
		one.rate = _dice.randf_range(5, 9) * (-down if one.go.x > 0.0 else down)
		one.turn = Quaternion(Vector3.BACK, _dice.randf_range(-0.6, 0.6)) * _upright(1.0, down)
		one.size = _dice.randf_range(1.0, 1.1)
		# The next one goes to the other side, and farther.
		lean = -lean if lean > 0.0 else 1.0 - lean


func _add(kind: Kind, at: Vector2) -> Scrap:
	var one := Scrap.new()
	one.kind = kind
	one.at = at
	# A low roll has blood on it. Eyes stay clean, and so does what has to be made out.
	one.dice = _dice.randf_range(0.5 if kind == Kind.EYE or kind > Kind.FEATHER else 0.0, 1.0)
	one.beat = _dice.randf_range(5.0, 7.0)
	one.life = _dice.randf_range(LIFE.x, LIFE.y)
	var slot := all.size()
	if slot < MOST:
		all.append(one)
		_swarm.visible_instance_count = slot + 1
	else:
		# Full, so something has to go.
		slot = _spill
		_spill = (_spill + 1) % MOST
		all[slot] = one
	_mark(slot)
	return one


# --- Every tick ---------------------------------------------------------------------------------


func tick(dt: float, surfaces: Surfaces) -> void:
	if _down != surfaces.down:
		_down = surfaces.down
		for one: Scrap in all:
			if one.lying:
				_let_go(one)
	for i: int in range(all.size() - 1, -1, -1):
		var one := all[i]
		one.age += dt
		if one.age >= one.life:
			_remove(i)
			continue
		var moved := true
		if one.lying:
			moved = _lie(one, dt)
		elif one.age > one.wait:
			_fly(one, dt, surfaces)
		if moved or one.kind in [Kind.EYE, Kind.LAMP] or one.life - one.age < 0.5:
			_write(i)


# The last one takes its place, so that the live ones stay together at the front.
func _remove(i: int) -> void:
	var last: Scrap = all.pop_back()
	if i < all.size():
		all[i] = last
		_mark(i)
		_write(i)
	_swarm.visible_instance_count = all.size()


func _mark(i: int) -> void:
	_swarm.set_instance_custom_data(i, Color(all[i].kind, all[i].dice, 0, 0))
	_swarm.set_instance_color(i, Color.WHITE)


func _write(i: int) -> void:
	var one := all[i]
	var axes := Basis(one.turn) * (one.size * minf(1.0, 0.4 + one.age * 6.0) * minf(1.0, (one.life - one.age) * 2.0))
	if one.kind == Kind.EYE and fposmod(one.age - 0.26, 1.5) < 0.08:
		axes.y *= 0.12
	if one.kind == Kind.LAMP and one.lying:
		# It flickers, and then it goes out for good.
		_swarm.set_instance_color(i, Color.WHITE if fposmod(one.age * 5.0, 1.0) < 0.6 and one.life - one.age > 0.4 else OUT)
	_swarm.set_instance_transform(i, Transform3D(axes, Vector3(one.at.x, one.at.y, one.depth)))


func _fly(one: Scrap, dt: float, surfaces: Surfaces) -> void:
	var down := surfaces.down
	var hold: float = DRAG[one.kind]
	var rest: float = REST[one.kind]
	one.go.y += surfaces.pull * dt
	if hold > 0.0:
		# It bursts out, and then the air catches it and it rocks down like a leaf.
		var caught := minf(1.0, 0.3 + 2.0 * one.age)
		var kept := exp(-hold * caught * dt)
		var phase := one.dice * TAU
		var tip := sin(one.age * one.beat + phase)
		one.go.x = one.go.x * kept + tip * 620.0 * dt
		one.go.y *= kept
		var leaf := Quaternion(Vector3.BACK, -0.8 * tip * down) * Quaternion(Vector3.UP, one.age * 1.7 + phase) * Quaternion(Vector3.RIGHT, -0.7 * down)
		one.turn = Quaternion(one.axis, one.rate * (1.0 - caught) * dt) * one.turn
		one.turn = one.turn.normalized().slerp(leaf.normalized(), 1.0 - exp(-9.0 * caught * caught * dt)).normalized()
	else:
		one.turn = (Quaternion(one.axis, one.rate * dt) * one.turn).normalized()
	one.go.z -= (one.depth * 20.0 + one.go.z * 4.0) * dt
	one.depth += one.go.z * dt
	one.at = surfaces.arena.wrap_point(surfaces.move(one.at, Vector2(one.go.x, one.go.y) * dt, rest, 2.0))
	if surfaces.wall:
		one.go.x *= -0.4
	if surfaces.bumped:
		one.go.y *= -0.3
	if not surfaces.landed:
		return
	var ride := surfaces.ledge.shift / dt if surfaces.ledge else 0.0
	var again: float = (one.go.y * down - ride) * BOUNCE[one.kind]
	if again > 60.0:
		one.go.y = -down * (again - ride)
		one.go.x *= 0.7
		one.rate *= 0.75
	else:
		_settle(one, surfaces.ledge)


func _settle(one: Scrap, ledge: Surfaces.Ledge) -> void:
	one.lying = true
	one.life = minf(one.life, one.age + (STAYS if one.kind > Kind.FEATHER else LIES))
	one.flat = false
	one.ledge = ledge
	one.go = Vector3.ZERO
	if one.kind in ROUND:
		var end := signf((one.turn * Vector3.UP).x)
		one.goal = Quaternion(Vector3.UP, _dice.randf_range(-0.5, 0.5)) * Quaternion(Vector3.BACK, -PI / 2.0 * (end if end else 1.0))
		return
	if one.kind > Kind.FEATHER:
		# The right way up, and its front to you.
		var tilt := Quaternion(Vector3.BACK, _dice.randf_range(-0.25, 0.25)) * Quaternion(Vector3.RIGHT, -0.7 * _down)
		one.goal = (tilt * _upright(1.0, _down)).normalized()
		return
	if one.kind == Kind.EYE:
		# It goes on looking at you.
		var lean := Quaternion(Vector3.BACK, _dice.randf_range(-0.3, 0.3)) * Quaternion(Vector3.RIGHT, -0.25 * _down)
		one.goal = (lean * _upright(one.side, _down)).normalized()
		return
	# Flat on the floor you'd only see its edge, so it leans toward the camera. A key always ends up
	# the right way up, and the rest on whichever side they came down.
	var way := Vector3(0, 0.81 * _down, 0.58).normalized().rotated(Vector3.UP, _dice.randf_range(-0.6, 0.6))
	var front := (one.turn * Vector3.BACK).normalized()
	if one.kind != Kind.KEY and front.dot(way) < 0.0:
		front = -front
	one.goal = (Quaternion(front, way) * one.turn).normalized()


# How an eye looks at you: the left one turned round, and both on their heads on a ceiling.
func _upright(side: float, down: float) -> Quaternion:
	return Quaternion(Vector3.BACK, 0.0 if down > 0.0 else PI) * Quaternion(Vector3.UP, 0.0 if side > 0.0 else PI)


# True if it moved.
func _lie(one: Scrap, dt: float) -> bool:
	var moved := not one.flat
	var ledge := one.ledge
	if ledge:
		if not ledge.panel.solid:
			_let_go(one)
			return true
		if ledge.shift or ledge.slide:
			moved = true
			var rest: float = REST[one.kind]
			one.at = Vector2(one.at.x + ledge.slide, (ledge.face - rest) * _down)
	if not one.flat:
		one.turn = one.turn.slerp(one.goal, 1.0 - exp(-14.0 * dt)).normalized()
		one.depth *= exp(-6.0 * dt)
		one.flat = absf(one.turn.dot(one.goal)) > 0.9999 and absf(one.depth) < 0.5
	return moved


func _let_go(one: Scrap) -> void:
	one.lying = false
	one.ledge = null
	one.go = Vector3(_dice.randf_range(-40, 40), 0, 0)


# The map has turned to its other side. What's inside rock now goes, and the rest falls.
func uproot(surfaces: Surfaces) -> void:
	for one: Scrap in all:
		if surfaces.buried(one.at):
			one.life = minf(one.life, one.age + 0.3)
		elif one.lying:
			_let_go(one)


# The rock was shot away here, so whatever lay on it falls.
func undermine(at: Vector2, radius: float, surfaces: Surfaces) -> void:
	for one: Scrap in all:
		if not one.lying or one.ledge or surfaces.arena.delta(at, one.at).length() > radius + 12.0:
			continue
		var rest: float = REST[one.kind]
		if not surfaces.arena.ground.at(one.at + Vector2(0, (rest + 3.0) * _down)):
			_let_go(one)
