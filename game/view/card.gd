## The sign on a prize that turns the canyon: a toy canyon in a square frame, with its sky and its sun, and it does what the real one is
## about to do. It's flat faces seen in 3D, so it can be drawn over a fight as well as on a page of the menus.

const Look = preload("res://game/view/look.gd")
const Rules = preload("res://game/rules.gd")
# It stands there, turns, stays that way and goes back, and that takes this long.
const WAITS := 0.7
const TURNS := 0.6
const HOLDS := 0.8
const RETURNS := 0.35
# From how far away it's seen. Everything here is in halves of the card.
const VIEW := 3.6
# It's seen a little from the side and from above, so that its rocks stand out. How far over it is on its back.
const YAW := deg_to_rad(-20.0)
const PITCH := deg_to_rad(-12.0)
const LIES := deg_to_rad(48.0)
# Its rims, and how far they reach. The white one is the ring round every prize.
const RIMS: Dictionary[Color, float] = {Look.PAPER: 0.26, Look.INK: 0.14}
# Its sky is the violet of the big words, and lighter from here down. Then the middle of the sun and how big that is.
const SKY := Color("b7a2ff")
const HAZE := Color("e4dbff")
const HORIZON := 0.04
const SUN := Color("fff07a")
const SUN_AT := Vector3(0.4, -0.44, 0.34)
# The ground, a butte and a mesa stand out of both its sides, this far at the foot. For each of them the left and right edge at the top
# and at the foot, how much less it stands out at the top, and how far down each of its layers starts.
const DEEP := 0.38
const EDGES: Array[Vector4] = [Vector4(-1.0, 1.0, -1.0, 1.0), Vector4(0.5, 0.84, 0.4, 0.96), Vector4(-0.76, 0.0, -0.98, 0.26)]
const SLANTS: Array[float] = [0.8, 0.62, 0.62]
const LAYERS: Array[Array] = [[0.62, 0.76], [0.1, 0.24, 0.56], [-0.52, -0.34, 0.1, 0.56]]
const TONES: Array[Color] = [Look.BUTTER, Look.ORANGE, Look.MAGENTA, Look.PLUM]
const TOP := Color("fff6d0")
const SHADE := Look.VIOLET


# How far one that has been there this long has turned.
static func share(age: float) -> float:
	var stays := WAITS + TURNS + HOLDS
	var now := fmod(age, stays + RETURNS)
	return smoothstep(WAITS, WAITS + TURNS, now) - smoothstep(stays, stays + RETURNS, now)


# This far into a turn, in pixels of what it's drawn on. A swing turns it like a door, a roll tips it over to that side, and TILT lays
# it on its back, away from whoever looks at it.
static func paint(on: CanvasItem, turn: Rules.World, middle: Vector2, half: float, turned: float, way := 1) -> void:
	var yaw := YAW
	var pitch := PITCH
	var roll := 0.0
	match turn:
		Rules.World.SWING:
			yaw += PI * turned * way
		Rules.World.ROLL:
			roll = PI * 0.5 * turned * way
		_:
			pitch = lerpf(PITCH, LIES, turned)
	var pose := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll)
	var show := func(corners: PackedVector3Array) -> PackedVector2Array:
		var spots := PackedVector2Array()
		for corner: Vector3 in corners:
			var at := pose * corner
			spots.append(middle + Vector2(at.x, at.y) * VIEW / (VIEW - at.z) * half)
		return spots
	var sheet: PackedVector2Array = show.call(_across(-1.0, 1.0, -1.0))
	var near := 1 if _faces_us(sheet) else -1
	# The ground is behind the two rocks, and the one of them that's closer to us goes last.
	var close := 2 if pose.x.z < 0.0 else 1
	var rocks: Array[int] = [0, 3 - close, close]
	var shapes: Array[PackedVector2Array] = [sheet]
	for rock: int in rocks:
		var top: float = LAYERS[rock][0]
		shapes.append(show.call(_edges(rock, top, 1) + _edges(rock, 1.0, 1) + _edges(rock, top, -1) + _edges(rock, 1.0, -1)))
	for tone: Color in RIMS:
		for shape: PackedVector2Array in shapes:
			for rim: PackedVector2Array in Geometry2D.offset_polygon(Geometry2D.convex_hull(shape), RIMS[tone] * half, Geometry2D.JOIN_SQUARE):
				_fill(on, rim, tone)
	for side: int in [-near, near]:
		if side == near:
			_fill(on, sheet, SKY)
			_fill(on, show.call(_across(HORIZON, 1.0, -1.0)), HAZE)
			var disc := PackedVector3Array()
			for i: int in 10:
				var spot := Vector2.from_angle(TAU * i / 10.0) * SUN_AT.z
				disc.append(Vector3(SUN_AT.x + spot.x, SUN_AT.y + spot.y, 0.0))
			_fill(on, show.call(disc), SUN)
		for rock: int in rocks:
			var faces := _rock(rock, side)
			for i: int in faces.size():
				var spots: PackedVector2Array = show.call(faces[i])
				if _faces_us(spots) == (side > 0):
					_fill(on, spots, SHADE if i < 3 else TOP if i == 3 else TONES[i - 4])


# A strip across the whole picture.
static func _across(top: float, foot: float, left: float) -> PackedVector3Array:
	return [Vector3(left, top, 0), Vector3(-left, top, 0), Vector3(-left, foot, 0), Vector3(left, foot, 0)]


# Where a rock's left and right edge are this far down, on one side of the picture.
static func _edges(rock: int, y: float, side: int) -> PackedVector3Array:
	var down := inverse_lerp(LAYERS[rock][0], 1.0, y)
	var out := lerpf(SLANTS[rock], 1.0, down) * DEEP * side
	return [Vector3(lerpf(EDGES[rock].x, EDGES[rock].z, down), y, out), Vector3(lerpf(EDGES[rock].y, EDGES[rock].w, down), y, out)]


# What there is of a rock on one side of the picture: left, right and below, then its top, then its layers from the top down.
static func _rock(rock: int, side: int) -> Array[PackedVector3Array]:
	var starts: Array = LAYERS[rock] + [1.0]
	var top := _edges(rock, starts[0], side)
	var foot := _edges(rock, 1.0, side)
	var inside := Vector3(1, 1, 0)
	var faces: Array[PackedVector3Array] = [
		PackedVector3Array([top[0] * inside, top[0], foot[0], foot[0] * inside]),
		PackedVector3Array([top[1], top[1] * inside, foot[1] * inside, foot[1]]),
		PackedVector3Array([foot[0], foot[1], foot[1] * inside, foot[0] * inside]),
		PackedVector3Array([top[0] * inside, top[1] * inside, top[1], top[0]]),
	]
	for i: int in starts.size() - 1:
		var from := _edges(rock, starts[i], side)
		var to := _edges(rock, starts[i + 1], side)
		faces.append(PackedVector3Array([from[0], from[1], to[1], to[0]]))
	return faces


# Its corners go round clockwise if we see the front of it.
static func _faces_us(spots: PackedVector2Array) -> bool:
	return (spots[2] - spots[0]).cross(spots[3] - spots[1]) > 0.0


# A face without a hollow, with a soft edge.
static func _fill(on: CanvasItem, spots: PackedVector2Array, tone: Color) -> void:
	var last := spots.size() - 1
	for i: int in range(1, last, 2):
		on.draw_primitive([spots[0], spots[i], spots[i + 1], spots[mini(i + 2, last)]], [tone, tone, tone, tone], [])
	on.draw_polyline(spots + spots.slice(0, 1), tone, 1.0, true)
