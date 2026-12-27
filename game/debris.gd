extends RefCounted
## The rubble that flies about in the flat picture behind the fighters: what a blow breaks out of the rock, pebbles that rain off
## a piece before it comes down, and what's left of it then.

const Arena = preload("res://game/arena.gd")
const Boulder = preload("res://game/boulder.gd")
const Look = preload("res://game/view/look.gd")
const CELL := Boulder.CELL
const MAX_BITS := 800
const WRAP_REACH := 18.0
# Which way the light is, across the screen. It's where the 3D rock's own light comes from.
const LIGHT := Vector2(0.66, -0.75)
# How long chips rain off rock when it cracks or comes loose, in seconds.
const SHOWER := 0.13


class Bit:
	var pos: Vector2
	var velocity: Vector2
	var tint: Color
	# A stone in full light, half light and shade.
	var tones: Array[PackedColorArray]
	var size: int
	var life: float
	var turn: float


# A few shapes of stone, each as the three sides of it that show. A side starts at the corner
# nearest the eye, and its third point is the way it faces.
static var _stones := _cut_stones()

var bits: Array[Bit] = []
var _rng := RandomNumberGenerator.new()
var _previous_y: Dictionary[Arena.Platform, float] = {}


func reset(key: int) -> void:
	_rng.seed = key ^ 7749
	_previous_y.clear()
	bits.clear()


# Blow the rock out of a hole. It bounces about and crumbles. Soil gives the colour of the rock at a point.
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
	if bits.size() >= MAX_BITS:
		bits.pop_front()
	var bit := Bit.new()
	bit.pos = at
	bit.velocity = velocity
	bit.tint = stone
	bit.tones = light(stone)
	bit.size = size
	bit.life = life
	bit.turn = _rng.randf_range(-17, 17) * (3.0 / size if size > 5 else 0.6)
	bits.append(bit)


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


func advance(dt: float, arena: Arena) -> void:
	if dt == 0:
		return
	if bits.is_empty():
		_previous_y.clear()
		return
	var down := arena.down
	var fall := dt * arena.gravity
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
		b.life -= dt
		b.velocity.y += 1260.0 * fall * down
		_move(b, arena, down, dt, faces)
		if b.life <= 0:
			bits.remove_at(i)


func _move(bit: Bit, arena: Arena, down: float, dt: float, faces: PackedVector2Array) -> void:
	var step := bit.velocity * dt
	var start := bit.pos
	bit.pos = arena.wrap_point(start + step)
	var hit_index := -1
	var first := 1.0
	var origin := start.y * down
	var travel := step.y * down
	for i: int in faces.size():
		var approach := travel - faces[i].y
		if approach <= 0:
			continue
		# Sweep to the next image of the face, never across the long chord of a wrap.
		var gap := faces[i].x - origin
		if gap < 0:
			gap += arena.height
		if gap > approach * first:
			continue
		var panel := arena.platforms[i]
		var t := gap / approach
		var x := wrapf(start.x + step.x * t, 0, arena.width)
		if panel.solid and x >= panel.left() and x <= panel.right():
			first = t
			hit_index = i
			bit.pos.x = x
	if not arena.ground.open(start, step):
		var rock := arena.ground.sweep(start, step, Vector2.ZERO)
		if rock.x < first:
			_hit_rock(bit, arena, start + step * rock.x, Vector2(rock.y, rock.z))
			return
	if hit_index < 0:
		return
	bit.pos.y = wrapf(arena.platforms[hit_index].surface(down) - down, Arena.TOP, arena.bottom)
	var speed := faces[hit_index].y * down / dt
	bit.velocity = Vector2(bit.velocity.x * 0.58, speed - (bit.velocity.y - speed) * 0.39)


func _hit_rock(bit: Bit, arena: Arena, at: Vector2, normal: Vector2) -> void:
	bit.pos = arena.wrap_point(at + normal)
	if not normal:
		bit.life = 0.0
	elif normal.x:
		bit.velocity.x *= -0.39
	else:
		bit.velocity = Vector2(bit.velocity.x * 0.58, bit.velocity.y * -0.39)


# Shown is the stretch of the endless map on screen: whatever is near enough to one side turns up past the other too.
func paint(canvas: CanvasItem, arena: Arena, shown: Rect2) -> void:
	var lap := arena.lap()
	var early := shown.end.x - arena.width + WRAP_REACH
	var late := shown.position.x + arena.width - WRAP_REACH
	for b: Bit in bits:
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


# Drawn as primitives because they share one batch. Every polygon makes buffers of its own.
func _paint_bit(canvas: CanvasItem, b: Bit, p: Vector2) -> void:
	var angle := b.life * b.turn
	canvas.draw_set_transform(p, angle, Vector2.ONE * b.size * minf(1.0, b.life * 5))
	for side: PackedVector2Array in _stones[b.size % _stones.size()]:
		var facing := side[2].rotated(angle).dot(LIGHT)
		canvas.draw_primitive(side, b.tones[0 if facing > -0.2 else 1 if facing > -0.65 else 2], PackedVector2Array())
	canvas.draw_set_transform(Vector2.ZERO)
