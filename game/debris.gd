extends RefCounted

const Arena = preload("res://game/arena.gd")
const Boulder = preload("res://game/boulder.gd")
const Ink = preload("res://game/ink.gd")
const Look = preload("res://game/view/look.gd")
const CELL := Boulder.CELL
const MAX_BITS := 800
const MAX_SPLASHES := 390
const WRAP_REACH := 18.0
const OIL := [Color("ff183d"), Color("ed003d"), Color("ff4a57"), Color("bd073b"), Color("800d36")]
const GLINT := Color("ff9a92")
const RIM := Vector2(-5, 9)
const PART_LIFE := 1.82
# Which way the light is, across the screen. It's where the 3D rock's own light comes from.
const LIGHT := Vector2(0.66, -0.75)
# How long chips rain off rock when it cracks or comes loose, in seconds.
const SHOWER := 0.13

enum Kind { DROP, SPARK, ARM, BOOT, HELMET, CHIP, RUBBLE }

class Bit:
	var pos: Vector2
	var velocity: Vector2
	var kind: Kind
	var tint: Color
	# A stone in full light, half light and shade.
	var tones: Array[PackedColorArray]
	var size: int
	var life: float
	var turn: float
	var bounced := false
	var finisher := false

	func angle() -> float:
		if kind == Kind.HELMET:
			return snappedf((life - PART_LIFE) * turn, PI / 12)
		return life * turn if kind == Kind.RUBBLE else snappedf(life * turn, PI / 8)

class Splash:
	# A stain on rock has a panel of its own, which goes when a shot takes the rock from under it.
	var panel: Arena.Platform
	# The side of the rock it's on. It only shows while that side is in play.
	var ground: Arena.Ground
	var down: float
	var x: float
	var width: int
	var depth: int
	var drip := 0.0
	var tint: Color

# A few shapes of stone, each as the three sides of it that show. A side starts at the corner
# nearest the eye, and its third point is the way it faces.
static var _stones := _cut_stones()

var bits: Array[Bit] = []
var splashes: Array[Splash] = []
var _rng := RandomNumberGenerator.new()
var _previous_y: Dictionary[Arena.Platform, float] = {}
var _ground: Arena.Ground
var _edits := -1


func reset(key: int) -> void:
	_rng.seed = key ^ 7749
	_edits = -1
	_previous_y.clear()
	bits.clear()
	splashes.clear()


func burst(at: Vector2, id: int, direction: Vector2, down: float = 1.0) -> void:
	# Only the fountain and lift flip. The hit is already in world space.
	for i: int in 82:
		var speed := _rng.randf_range(215, 760)
		var v := direction.rotated(_rng.randf_range(-0.61, 0.61)) * speed
		_drop(at, v, 7)
	for i: int in 96:
		var fan := Vector2(_rng.randf_range(-438, 438), _rng.randf_range(-660, 96) * down)
		_drop(at, fan + direction * 104, 5)
	for part: Kind in [Kind.ARM, Kind.BOOT, Kind.BOOT, Kind.ARM, Kind.CHIP, Kind.CHIP]:
		var impulse := Vector2(_rng.randf_range(-338, 338), _rng.randf_range(-557, -244))
		impulse.y *= down
		# The sleeves follow the shell; the boots and chips tear off at contact.
		if part == Kind.ARM:
			impulse = impulse * 0.55 + direction * 557
		else:
			impulse += direction * 152
		_emit(part, at, impulse, Ink.PAINT[id], 5, PART_LIFE)
	# Start at head height so a downward blow can drive the shell into the floor.
	var kick := Vector2(_rng.randf_range(-140, 140), -380 * absf(direction.x) * down)
	_emit(Kind.HELMET, at - Vector2(0, 14 * down), kick + direction * 740, Ink.PAINT[id], 5, PART_LIFE)
	sparks(at, Ink.PAPER, 12, 360)


# Their head came off and is still in play, so the empty helmet they just lost goes.
func keep_head() -> void:
	for i: int in range(bits.size() - 1, -1, -1):
		if bits[i].kind == Kind.HELMET:
			bits.remove_at(i)
			return


func _drop(at: Vector2, velocity: Vector2, size: int) -> void:
	_emit(Kind.DROP, at, velocity, OIL[_rng.randi_range(0, OIL.size() - 1)], _rng.randi_range(2, size), 1.25)


func sparks(at: Vector2, c: Color, count: int, speed := 169.0) -> void:
	for i: int in count:
		var velocity := Vector2.RIGHT.rotated(_rng.randf_range(0, TAU)) * _rng.randf_range(speed * 0.25, speed)
		_emit(Kind.SPARK, at, velocity, c, _rng.randi_range(2, 4), _rng.randf_range(0.11, 0.32))


# Blow the rock out of a hole. It bounces about and crumbles, and never stains. Soil gives the
# colour of the rock at a point.
func rubble(at: Vector2, radius: float, soil: Callable, down: float) -> void:
	for i: int in roundi(radius * 0.25):
		var out := Vector2.RIGHT.rotated(_rng.randf_range(0, TAU))
		var velocity := out * _rng.randf_range(80, 430) - Vector2(0, 150 * down)
		var from := at + out * radius * _rng.randf_range(0.1, 0.7)
		var size := _rng.randi_range(3, 6) if i % 3 else _rng.randi_range(7, 11)
		_stone(from, velocity, size, _rng.randf_range(0.3, 0.7), tint_of(from, soil))


# A round stone throws whatever it ploughs through up and back over its head. Way is which way it's rolling.
func plough(at: Vector2, way: float, soil: Callable, down: float) -> void:
	for i: int in 7:
		var from := at + Vector2(way * _rng.randf_range(0, 14), _rng.randf_range(-34, 30))
		var velocity := Vector2(-way * _rng.randf_range(40, 360), -_rng.randf_range(180, 560) * down)
		var size := _rng.randi_range(3, 6) if i % 3 else _rng.randi_range(7, 12)
		_stone(from, velocity, size, _rng.randf_range(0.5, 1.1), tint_of(from, soil))


# A round stone that spins on the spot kicks up what it lies on, out behind it.
func kick_up(at: Vector2, way: float, soil: Callable, down: float) -> void:
	for i: int in 2:
		var from := at - Vector2(way * _rng.randf_range(0, 20), 3 * down)
		var velocity := Vector2(-way * _rng.randf_range(140, 520), -_rng.randf_range(60, 380) * down)
		_stone(from, velocity, _rng.randi_range(3, 7), _rng.randf_range(0.3, 0.7), tint_of(at + Vector2(0, 5 * down), soil))


# The end of a round stone. It's all the same rock but for what's left of the sunglasses.
func smash(at: Vector2, tint: Color, down: float) -> void:
	for i: int in 34:
		var out := Vector2.RIGHT.rotated(_rng.randf_range(0, TAU))
		var velocity := out * _rng.randf_range(140, 620) - Vector2(0, 160 * down)
		var size := _rng.randi_range(5, 8) if i % 3 else _rng.randi_range(10, 15)
		var stone := Look.INK if i < 4 else tint if i < 8 else Look.CREAM if i % 2 else Look.BUTTER
		_stone(at + out * _rng.randf_range(4, 30), velocity, size, _rng.randf_range(0.7, 1.4), stone)


# Pebbles drop off the bottom of a piece of rock that has come loose, more the wider it is. First
# there's a shower of chips off all of it, which shows where it's going to land. Call it every tick it
# shakes.
func trickle(piece: Boulder, soil: Callable, arena: Arena) -> void:
	var edge := piece.soles if arena.down > 0 else piece.crowns
	var shower := piece.warning - piece.wait < SHOWER
	for i: int in ceili(edge.size() * 0.08) if shower else int(_rng.randf() < edge.size() * 0.03):
		_shed(_within(piece.rock, edge[_rng.randi_range(0, edge.size() - 1)]), shower, soil, arena)


# The same for an island that has only been cracked, with far fewer pebbles, because it can hang there
# for a while.
func shed(island: Arena.Ground.Island, soil: Callable, arena: Arena) -> void:
	var shower := island.since < SHOWER
	for i: int in ceili(island.cells.size() * 0.01) if shower else int(_rng.randf() < 0.012):
		var at := _within(arena.ground, island.cells[_rng.randi_range(0, island.cells.size() - 1)])
		for row: int in arena.ground.rows:
			if not arena.ground.at(at + Vector2(0, CELL * arena.down)):
				break
			at.y += CELL * arena.down
		_shed(at, shower, soil, arena)


# Drop one of those from just below a spot in the lowest rock.
func _shed(from: Vector2, shower: bool, soil: Callable, arena: Arena) -> void:
	var at := from + Vector2(0, CELL * arena.down)
	var size := _rng.randi_range(4, 7) if shower else _rng.randi_range(3, 4)
	_stone(arena.wrap_point(at), Vector2(_rng.randf_range(-24, 24), 0), size, _rng.randf_range(0.4, 0.8), tint_of(at, soil))


# What a falling piece loses against the ground flies up and out from under it.
func grind(piece: Boulder, soil: Callable, arena: Arena) -> void:
	var share := clampf(90.0 / piece.whole, 0, 0.5)
	for cell: int in piece.lost:
		if _rng.randf() > share:
			continue
		var at := _within(piece.rock, cell)
		# It would never get away if it started off inside the ground.
		for i: int in 3:
			if arena.ground.at(at):
				at.y -= CELL * arena.down
		_fly(piece, at, Vector2(220, 130), Vector2(-430, -80), soil, arena)


# A piece of rock crumbles where it is, and the bits just drop.
func break_up(piece: Boulder, soil: Callable, arena: Arena) -> void:
	var cells := piece.cells.size()
	for i: int in mini(cells, clampi(cells / 3, 8, 70)):
		_fly(piece, _within(piece.rock, piece.cells[_rng.randi_range(0, cells - 1)]), Vector2(40, 50), Vector2(-30, 90), soil, arena)


# Throw a stone out of a loose piece. Sideways that's away from its middle, give or take the second
# number, and it drops at a speed between the two.
func _fly(piece: Boulder, at: Vector2, aside: Vector2, drop: Vector2, soil: Callable, arena: Arena) -> void:
	var box := piece.box()
	var out := (at.x - box.get_center().x) / box.size.x * 2.0
	var velocity := Vector2(out * aside.x + _rng.randf_range(-aside.y, aside.y), _rng.randf_range(drop.x, drop.y) * arena.down)
	var size := _rng.randi_range(4, 7) if _rng.randi() % 3 else _rng.randi_range(9, 13)
	_stone(arena.wrap_point(at), velocity, size, _rng.randf_range(0.5, 1.1), tint_of(at - Vector2(0, piece.fallen), soil))


# Somewhere in one of the cells of the rock, or of a loose piece where that has got to.
func _within(rock: Arena.Ground, cell: int) -> Vector2:
	return rock.corner(cell % rock.columns, cell / rock.columns) + Vector2(_rng.randf_range(0, CELL), _rng.randf_range(0, CELL))


func _stone(at: Vector2, velocity: Vector2, size: int, life: float, stone: Color) -> void:
	var bit := _emit(Kind.RUBBLE, at, velocity, stone, size, life)
	bit.turn *= 3.0 / size if size > 5 else 0.6
	bit.tones = light(stone)


## The colour for a stone from here. Only shots are bright. The seams between layers are too, so it
## takes the darker of two spots.
static func tint_of(from: Vector2, soil: Callable) -> Color:
	var stone: Color = soil.call(from)
	var below: Color = soil.call(from + Vector2(0, 12))
	return below if below.get_luminance() < stone.get_luminance() else stone


## What the 3D rock's light makes of a colour in the sun, half in it and out of it, as in light.gdshaderinc.
static func light(stone: Color) -> Array[PackedColorArray]:
	var gain: Vector3 = Look.hour.mid_gain
	var lift: Vector3 = Look.hour.mid_lift
	var deep: Color = Look.hour.deep
	var half := stone * Color(gain.x, gain.y, gain.z) + Color(lift.x, lift.y, lift.z)
	return [PackedColorArray([stone]), PackedColorArray([Color(half, 1)]), PackedColorArray([Color(stone * deep.a + deep, 1)])]


static func _cut_stones() -> Array[Array]:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var stones: Array[Array] = []
	for shape: int in 5:
		var near := Vector2.from_angle(random.randf_range(0, TAU)) * 0.2
		var rim := PackedVector2Array()
		for i: int in 6:
			var corner := Vector2.from_angle(TAU * (i + random.randf_range(-0.24, 0.24)) / 6)
			rim.append(corner * random.randf_range(0.75, 1.15) * Vector2(1, 0.8))
		stones.append([0, 2, 4].map(func(i: int) -> PackedVector2Array:
			return PackedVector2Array([near, rim[i], rim[i + 1], rim[(i + 2) % 6]])))
	return stones


func _emit(kind: Kind, point: Vector2, velocity: Vector2, color: Color, size: int, life: float) -> Bit:
	if bits.size() >= MAX_BITS:
		bits.pop_front()
	var bit := Bit.new()
	bit.kind = kind
	bit.pos = point
	bit.velocity = velocity
	bit.tint = color
	bit.size = size
	bit.life = life
	if kind == Kind.HELMET:
		bit.turn = _rng.randf_range(8, 16) * (-1 if velocity.x * velocity.y < 0 else 1)
	else:
		bit.turn = _rng.randf_range(-17, 17)
	bits.append(bit)
	return bit


func advance(dt: float, arena: Arena, round_over: bool) -> void:
	if dt == 0:
		return
	var down := arena.down
	var fall := dt * arena.gravity
	var dug := _ground != arena.ground or _edits != arena.ground.edits
	_ground = arena.ground
	_edits = arena.ground.edits
	for mark: Splash in splashes:
		if mark.ground != _ground:
			continue
		if dug and mark.panel.kind == Arena.Kind.ROCK:
			mark.panel.solid = arena.ground.at(mark.panel.pos + Vector2(0, mark.down)) != Arena.Ground.AIR
		if mark.depth:
			var target := mark.depth if mark.down == down else 0
			mark.drip = move_toward(mark.drip, target, fall * (25 + mark.width * 2))
	if bits.is_empty():
		_previous_y.clear()
		return
	# Share each face's starting height and travel in gravity space across the burst.
	var faces := PackedVector2Array()
	faces.resize(arena.platforms.size())
	for i: int in faces.size():
		var panel := arena.platforms[i]
		# The result freezes the lift (including last_y), but the last KO keeps moving.
		var previous: float = _previous_y.get(panel, panel.last_y)
		_previous_y[panel] = panel.pos.y
		var shift := (panel.pos.y - previous) * down
		faces[i] = Vector2(panel.surface(down) * down - shift, shift)
	for i: int in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		if b.kind == Kind.HELMET:
			# The winner is decided after all hits. Don't relight an older shell at round end.
			if b.life == PART_LIFE:
				b.finisher = round_over
			b.velocity.x = move_toward(b.velocity.x, 0, 840 * dt)
		b.life -= dt
		b.velocity.y += (280.0 if b.kind == Kind.SPARK else 1260.0) * fall * down
		_move(b, arena, down, dt, faces)
		if b.kind == Kind.HELMET and b.life > 1.28 and b.life < 1.68 and bits.size() < MAX_BITS:
			# Fling oil from the chipped rim, tangent to the same turn we paint.
			var rim := RIM.rotated(b.angle())
			var fling := rim.orthogonal() * b.turn + Vector2(_rng.randf_range(-28, 28), _rng.randf_range(36, 126) * down)
			_drop(arena.wrap_point(b.pos + rim), b.velocity * 0.35 + fling, 5)
		if b.life <= 0:
			bits.remove_at(i)


func _move(bit: Bit, arena: Arena, down: float, dt: float, faces: PackedVector2Array) -> void:
	var step := bit.velocity * dt
	var start := bit.pos
	bit.pos = arena.wrap_point(start + step)
	if bit.kind == Kind.SPARK:
		return
	var hit_index := -1
	var first := 1.0
	var origin := start.y * down
	var travel := step.y * down
	var radius := 10.0 if bit.kind == Kind.HELMET else 0.0
	for i: int in faces.size():
		var approach := travel - faces[i].y
		if approach <= 0:
			continue
		# Sweep to the next image of the face, never across the long chord of a wrap.
		var gap := faces[i].x - origin
		if gap < 0:
			gap += arena.height
		if gap > approach * first + radius:
			continue
		var panel := arena.platforms[i]
		var t := maxf(0, gap - radius) / approach
		var x := wrapf(start.x + step.x * t, 0, arena.width)
		if panel.solid and x >= panel.left() and x <= panel.right():
			first = t
			hit_index = i
			bit.pos.x = x
	if radius or not arena.ground.open(start, step):
		var rock := arena.ground.sweep(start, step, Vector2.ONE * radius)
		if rock.x < first:
			_hit_rock(bit, arena, start + step * rock.x, Vector2(rock.y, rock.z), radius, down)
			return
	if hit_index < 0:
		return
	var hit := arena.platforms[hit_index]
	if bit.kind == Kind.DROP or bit.bounced:
		_stain(bit, hit, down)
		bit.life = 0.0
	else:
		bit.bounced = bit.kind != Kind.RUBBLE
		bit.pos.y = wrapf(hit.surface(down) - (radius + 1) * down, Arena.TOP, arena.bottom)
		var speed := faces[hit_index].y * down / dt
		bit.velocity.x *= 0.58
		# Deflect a straight floor slam out of the rising spray.
		if bit.kind == Kind.HELMET and absf(bit.velocity.x) < 100 and absf(bit.velocity.y - speed) > 650:
			bit.velocity.x = -signf(bit.turn) * 310
		bit.velocity.y = speed - (bit.velocity.y - speed) * 0.39


func _hit_rock(bit: Bit, arena: Arena, at: Vector2, normal: Vector2, radius: float, down: float) -> void:
	bit.pos = arena.wrap_point(at + normal)
	var on_floor := normal.y == -down
	if bit.kind == Kind.DROP or bit.bounced or not normal:
		if on_floor:
			var surface := arena.wrap_point(at + Vector2(0, radius * down))
			_stain(bit, Arena.Platform.new(surface.x, surface.y, 0, Arena.Kind.ROCK), down)
		bit.life = 0.0
	elif normal.x:
		bit.velocity.x *= -0.39
	else:
		bit.bounced = on_floor and bit.kind != Kind.RUBBLE
		bit.velocity = Vector2(bit.velocity.x * 0.58, bit.velocity.y * -0.39)


func _stain(bit: Bit, panel: Arena.Platform, down: float) -> void:
	if splashes.size() >= MAX_SPLASHES:
		splashes.pop_front()
	var mark := Splash.new()
	mark.panel = panel
	mark.ground = _ground
	mark.down = down
	mark.x = roundf(bit.pos.x) - panel.pos.x
	mark.width = _rng.randi_range(3, 16)
	mark.depth = _rng.randi_range(5, 34) if _rng.randf() < 0.25 else 0
	mark.tint = OIL[_rng.randi_range(0, 4)]
	splashes.append(mark)


# Draw everything but the helmets, which go over the fixtures. Shown is the stretch of the endless
# map on screen: whatever is near enough to one side turns up past the other too. While the rock
# turns, side is the one that shows, and card is how a map looks from the front. Stains have to wait
# until it has tipped over.
func paint(canvas: Ink, arena: Arena, shown: Rect2, side: Arena.Slice = null, card := Transform2D.IDENTITY) -> Array[Bit]:
	var helmets: Array[Bit] = []
	var lap := arena.lap()
	var early := shown.end.x - arena.width + WRAP_REACH
	var late := shown.position.x + arena.width - WRAP_REACH
	var ground: Arena.Ground = side.ground if side else arena.ground
	for mark: Splash in splashes:
		if mark.panel.solid and mark.ground == ground and not card.get_rotation():
			var x := lap + roundf((card * Vector2(mark.panel.pos.x + mark.x, 0)).x)
			_paint_stain(canvas, mark, x)
			if x < early:
				_paint_stain(canvas, mark, x + arena.width)
			if x > late:
				_paint_stain(canvas, mark, x - arena.width)
	for b: Bit in bits:
		if b.kind == Kind.HELMET:
			helmets.append(b)
			continue
		var p := b.pos.round() + Vector2(lap, arena.nearest(b.pos).y - b.pos.y)
		_paint_bit(canvas, b, p)
		var across := arena.width if p.x < early else -arena.width if p.x > late else 0.0
		var y := p.y - arena.slid
		var over := arena.height if y < Arena.TOP + WRAP_REACH else -arena.height if y > arena.bottom - WRAP_REACH else 0.0
		if across:
			_paint_bit(canvas, b, p + Vector2(across, 0))
		if over:
			_paint_bit(canvas, b, p + Vector2(0, over))
			if across:
				_paint_bit(canvas, b, p + Vector2(across, over))
	return helmets


func _paint_stain(canvas: Ink, mark: Splash, x: float) -> void:
	var y := roundf(mark.panel.surface(mark.down))
	canvas.box(x - mark.width * 0.5, y - 2 if mark.down > 0 else y, mark.width, 3, mark.tint)
	if mark.drip < 1:
		return
	var end := y + roundf(mark.drip) * mark.down
	canvas.box(x - 1, minf(y, end), 3, mark.drip, mark.tint.darkened(0.16))
	canvas.box(x - 2, end - 2, 5, 5, mark.tint)
	if mark.drip >= 6:
		canvas.box(x - 1, end - 1 + 2 * mark.down, 3, 3, mark.tint)
		canvas.box(x - 1, end - 1 - mark.down, 2, 2, GLINT)


func _paint_bit(canvas: Ink, b: Bit, p: Vector2) -> void:
	if b.kind == Kind.SPARK:
		canvas.draw_line(p, p - b.velocity * 0.032, b.tint, b.size)
	elif b.kind == Kind.DROP:
		var trail := b.velocity.limit_length(710) * 0.006
		for i: int in 3:
			var width := maxi(2, b.size - i)
			var pixel := p - trail * i - Vector2.ONE * (width * 0.5)
			canvas.box(pixel.x, pixel.y, width, width, b.tint)
		if b.size > 5:
			canvas.box(p.x - 2, p.y - 2, 3, 2, GLINT)
	elif b.kind == Kind.RUBBLE:
		# Drawn as primitives because they share one batch. Every polygon makes buffers of its own.
		var angle := b.angle()
		canvas.draw_set_transform(p, angle, Vector2.ONE * b.size * minf(1.0, b.life * 5))
		for side: PackedVector2Array in _stones[b.size % _stones.size()]:
			var facing := side[2].rotated(angle).dot(LIGHT)
			canvas.draw_primitive(side, b.tones[0 if facing > -0.2 else 1 if facing > -0.65 else 2], PackedVector2Array())
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		canvas.draw_set_transform(p, b.angle())
		canvas.box(-6, -5, 13, 10, Ink.INK)
		canvas.box(-5, -3, 10, 6, b.tint.darkened(0.12))
		match b.kind:
			Kind.ARM:
				canvas.box(-10, -2, 6, 4, Ink.PAPER)
				canvas.box(3, -5, 5, 10, b.tint)
			Kind.BOOT:
				canvas.box(1, -3, 6, 11, b.tint)
				canvas.box(-4, 4, 12, 4, Ink.INK)
		canvas.draw_set_transform(Vector2.ZERO)


func paint_helmet(canvas: Ink, b: Bit, at: Vector2) -> void:
	var carry := clampf(1.0 - (PART_LIFE - b.life) * 5, 0, 1)
	var spent := 0.0 if b.finisher else smoothstep(0.30, 0.70, 1.0 - carry)
	var enamel := b.tint.lerp(Ink.INK, 0.62 * spent)
	canvas.draw_set_transform(at, b.angle(), Vector2.ONE * (1 + 0.68 * carry))
	# The near visor slides across the shell as the open collar turns away.
	var shift := roundf(sin(b.life * b.turn * 0.5) * 2)
	var shade := enamel.darkened(0.48)
	canvas.box(-11, -8, 22, 16, Ink.INK)
	canvas.box(-8, -11, 16, 22, Ink.INK)
	canvas.box(-13, -5, 26, 11, Ink.INK)
	canvas.box(-11, -4, 20, 9, shade)
	canvas.box(-9, -6, 18, 12, enamel)
	canvas.box(-6, -9, 12, 6, enamel)
	canvas.box(-4 - shift, -8, 7, 2, Ink.PAPER.lerp(enamel, spent))
	canvas.box(-8, 2, 15, 6, shade)
	canvas.box(-4, 4, 11, 3, enamel)
	# Keep the cap, hood points, handle or swept crest as the empty shell tumbles.
	match b.tint:
		Ink.PAINT[0]:
			canvas.box(-3, -7, 20, 6, Ink.INK)
			canvas.box(-3, -6, 18, 3, enamel)
			canvas.box(-13, -3, 6, 9, Ink.INK)
			canvas.box(-11, -2, 3, 6, enamel)
		Ink.PAINT[1]:
			for x: int in [-11, 5]:
				canvas.box(x, -14, 6, 9, Ink.INK)
				canvas.box(x + 2, -12, 3, 8, enamel)
		Ink.PAINT[2]:
			canvas.box(-7, -15, 14, 6, Ink.INK)
			canvas.box(-5, -13, 10, 3, enamel)
			canvas.box(-3, -11, 6, 2, Ink.INK)
			canvas.box(-12, -8, 24, 3, enamel)
		Ink.PAINT[3]:
			for i: int in 3:
				canvas.box(-16 + i * 3, -13 + i * 3, 12, 6, Ink.INK)
				canvas.box(-14 + i * 3, -11 + i * 3, 11, 3, enamel)
	canvas.box(RIM.x - 2, RIM.y - 2, 5, 5, OIL[0])
	canvas.box(RIM.x - 1, RIM.y - 1, 2, 2, GLINT)
	canvas.box(-4 + shift, -4, 17, 8, Ink.INK)
	canvas.box(-2 + shift, -2, 13, 4, shade.lerp(Ink.INK, spent))
	canvas.box(2 * shift, -2, 5, 2, b.tint.lightened(0.45).lerp(Ink.INK, spent))
	canvas.draw_set_transform(Vector2.ZERO)
