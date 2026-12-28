## The sign on a prize that turns the canyon: a toy canyon in a square frame, with its sky and its sun, and it does what the real one is
## about to do. It's flat faces seen in 3D, so it can be drawn over a fight as well as on a page of the menus.

const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rules = preload("res://game/rules.gd")
# It stands there, turns, stays that way and goes back, and that takes this long.
const WAITS := 0.7
const TURNS := 0.6
const HOLDS := 0.8
const RETURNS := 0.35
# How far it is in a fight from its middle to each of its sides, in pixels. Everything else here is in halves of the card.
const HALF := 19.0
# From how far away it's seen, a little from the side and from above so that its rock stands out, and how far over it is on its back.
const VIEW := 3.6
const YAW := deg_to_rad(-16.0)
const PITCH := deg_to_rad(-8.0)
const LIES := deg_to_rad(50.0)
# Its rims, and how far they reach. The white one is the ring round every prize.
const RIMS: Dictionary[Color, float] = {Look.PAPER: 0.33, Look.INK: 0.23}
# A light sky, lighter still from here down, because the rock in front of it has to stand out by day as well as at night. Then the
# middle of the sun and how big that is.
const SKY := Color("d5c8ff")
const HAZE := Color("f3eeff")
const HORIZON := 0.1
const SUN := Color("fff07a")
const SUN_AT := Vector3(0.54, -0.46, 0.34)
# The ground and a mesa stand out of both its sides. For each of them the left and right edge at the top and at the foot, how far it
# stands out at the top and at the foot, how far down each of its layers starts, and their tones. As at night, only the top is lit.
const EDGES: Array[Vector4] = [Vector4(-1.0, 1.0, -1.0, 1.0), Vector4(-0.68, 0.14, -1.0, 0.54)]
const DEPTHS: Array[Vector2] = [Vector2(0.22, 0.3), Vector2(0.24, 0.42)]
const LAYERS: Array[Array] = [[0.66, 0.84], [-0.54, -0.36, -0.1, 0.5]]
const TONES: Array[Array] = [[Look.PLUM, Look.INK], [Look.BUTTER, Look.ORANGE, Look.PLUM, Look.INK]]
const TOP := Color("fff6d0")
const SHADE := Look.VIOLET
# How far a face reaches over the next one, in pixels, so that nothing shines through between them.
const SEAM := 0.35
# A whole turn has this many steps. Each is cut once and kept, because the card is drawn again every tick.
const STEPS := 48

static var _steps: Dictionary[Vector3i, ArrayMesh] = {}


# How far one that has been there this long has turned.
static func share(age: float) -> float:
	var stays := WAITS + TURNS + HOLDS
	var now := fmod(age, stays + RETURNS)
	return smoothstep(WAITS, WAITS + TURNS, now) - smoothstep(stays, stays + RETURNS, now)


# This far into a turn, with this many pixels from its middle to each side.
static func paint(on: CanvasItem, turn: Rules.World, middle: Vector2, half: float, turned: float, way := 1) -> void:
	var step := Vector3i(turn, roundi(turned * STEPS), way)
	if not _steps.has(step):
		_steps[step] = _cut(turn, step.y / float(STEPS), way)
	on.draw_mesh(_steps[step], null, Transform2D(0.0, Vector2.ONE * half / HALF, 0.0, middle))


# A swing turns it like a door, a roll tips it over to that side, and TILT lays it on its back, away from whoever looks at it.
static func _cut(turn: Rules.World, turned: float, way: int) -> ArrayMesh:
	var yaw := YAW
	var pitch := PITCH
	var roll := 0.0
	match turn:
		Rules.World.SWING:
			yaw += PI * turned * way
		Rules.World.ROLL:
			roll = PI * 0.5 * turned * way
		_:
			yaw *= 1.0 - turned
			pitch = lerpf(PITCH, LIES, turned)
	var pose := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll)
	var show := func(corners: PackedVector3Array) -> PackedVector2Array:
		var spots := PackedVector2Array()
		for corner: Vector3 in corners:
			var at := pose * corner
			spots.append(Vector2(at.x, at.y) * HALF * VIEW / (VIEW - at.z))
		return spots
	var plate: PackedVector2Array = show.call(_across(-1.0))
	var near := 1 if _faces_us(plate) else -1
	var corners := _across(-1.0)
	for rock: int in EDGES.size():
		for side: int in [-1, 1]:
			corners += _corners(rock, LAYERS[rock][0], side) + _corners(rock, 1.0, side)
	var outline := Geometry2D.convex_hull(show.call(corners))
	outline.resize(outline.size() - 1) # Its last corner is the first one again.
	var sheet := Pen.Sheet.new()
	for tone: Color in RIMS:
		_fill(sheet, outline, tone, RIMS[tone] * HALF)
	for side: int in [-near, near]:
		if side == near:
			var disc := PackedVector3Array()
			for i: int in 10:
				var spot := Vector2.from_angle(TAU * i / 10.0) * SUN_AT.z
				disc.append(Vector3(SUN_AT.x + spot.x, SUN_AT.y + spot.y, 0.0))
			# A little smaller, or it would shine out from under its own foot.
			_fill(sheet, plate, SKY, -SEAM)
			_fill(sheet, show.call(_across(HORIZON)), HAZE, -SEAM)
			_fill(sheet, show.call(disc), SUN)
		for rock: int in EDGES.size():
			var faces := _faces(rock, side)
			for i: int in faces.size():
				var spots: PackedVector2Array = show.call(faces[i])
				if _faces_us(spots) == (side > 0):
					_fill(sheet, spots, SHADE if i < 3 else TOP if i == 3 else TONES[rock][i - 4])
	return sheet.bake()


# The picture from this far down to its foot.
static func _across(top: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-1, top, 0), Vector3(1, top, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])


# A rock's corners this far down on one side of the picture: left and right on the picture, then left and right in front. It gets
# narrower towards us, so that seen from the front it covers just what it stands on, and the frame stays square.
static func _corners(rock: int, y: float, side: int) -> PackedVector3Array:
	var down := inverse_lerp(LAYERS[rock][0], 1.0, y)
	var left := Vector3(lerpf(EDGES[rock].x, EDGES[rock].z, down), y, 0.0)
	var right := Vector3(lerpf(EDGES[rock].y, EDGES[rock].w, down), y, 0.0)
	var out := lerpf(DEPTHS[rock].x, DEPTHS[rock].y, down)
	var front := Vector3(0, 0, out * side)
	return PackedVector3Array([left, right, left * (1.0 - out / VIEW) + front, right * (1.0 - out / VIEW) + front])


# What there is of a rock on one side of the picture: left, right and below, then its top, then its layers from the top down.
static func _faces(rock: int, side: int) -> Array[PackedVector3Array]:
	var starts: Array = LAYERS[rock] + [1.0]
	var top := _corners(rock, starts[0], side)
	var foot := _corners(rock, 1.0, side)
	var faces: Array[PackedVector3Array] = [
		PackedVector3Array([top[0], top[2], foot[2], foot[0]]),
		PackedVector3Array([top[3], top[1], foot[1], foot[3]]),
		PackedVector3Array([foot[2], foot[3], foot[1], foot[0]]),
		PackedVector3Array([top[0], top[1], top[3], top[2]]),
	]
	for i: int in starts.size() - 1:
		var from := _corners(rock, starts[i], side)
		var to := _corners(rock, starts[i + 1], side)
		faces.append(PackedVector3Array([from[2], from[3], to[3], to[2]]))
	return faces


# Its corners go round clockwise if we see the front of it.
static func _faces_us(spots: PackedVector2Array) -> bool:
	return (spots[2] - spots[0]).cross(spots[3] - spots[1]) > 0.0


static func _fill(sheet: Pen.Sheet, spots: PackedVector2Array, tone: Color, grow := SEAM) -> void:
	if not _faces_us(spots):
		spots.reverse()
	sheet.fill(spots, [tone], grow)
