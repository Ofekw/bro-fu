extends RefCounted

const Arena = preload("res://game/arena.gd")
const Ink = preload("res://game/ink.gd")
const MAX_BITS := 800
const MAX_SPLASHES := 390
const WRAP_REACH := 18.0
const OIL := [Color("ff183d"), Color("ed003d"), Color("ff4a57"), Color("bd073b"), Color("800d36")]
const GLINT := Color("ff9a92")
const RIM := Vector2(-5, 9)

enum Kind { DROP, SPARK, ARM, BOOT, HELMET, CHIP }

class Bit:
	var pos: Vector2
	var velocity: Vector2
	var kind: Kind
	var tint: Color
	var size: int
	var life: float
	var turn: float
	var bounced := false

	func angle() -> float:
		return snappedf(life * turn, PI / 12 if kind == Kind.HELMET else PI / 8)

class Splash:
	var panel: Arena.Platform
	var down: float
	var x: float
	var width: int
	var depth: int
	var drip := 0.0
	var tint: Color

var bits: Array[Bit] = []
var splashes: Array[Splash] = []
var _rng := RandomNumberGenerator.new()
var _height := Arena.HEIGHT
var _previous_y: Dictionary[Arena.Platform, float] = {}


func reset(key: int) -> void:
	_rng.seed = key ^ 7749
	_height = Arena.HEIGHT
	_previous_y.clear()
	bits.clear()
	splashes.clear()


func burst(at: Vector2, id: int, direction: Vector2, down: float = 1.0) -> void:
	# Only the fountain and loose parts flip. The hit is already in world space.
	for i: int in 82:
		var speed := _rng.randf_range(215, 760)
		var v := direction.rotated(_rng.randf_range(-0.61, 0.61)) * speed
		_drop(at, v, 7)
	for i: int in 96:
		var fan := Vector2(_rng.randf_range(-438, 438), _rng.randf_range(-660, 96) * down)
		_drop(at, fan + direction * 104, 5)
	for part: Kind in [Kind.ARM, Kind.BOOT, Kind.BOOT, Kind.ARM, Kind.CHIP, Kind.CHIP, Kind.HELMET]:
		var impulse := Vector2(_rng.randf_range(-338, 338), _rng.randf_range(-557, -244))
		if part == Kind.HELMET:
			impulse = Vector2(_rng.randf_range(-140, 140), -700)
		impulse.y *= down
		_emit(part, at, impulse + direction * 152, Ink.PAINT[id], 5, 1.82)
	sparks(at, Ink.PAPER, 12, 360)


func _drop(at: Vector2, velocity: Vector2, size: int) -> void:
	_emit(Kind.DROP, at, velocity, OIL[_rng.randi_range(0, OIL.size() - 1)], _rng.randi_range(2, size), 1.25)


func sparks(at: Vector2, c: Color, count: int, speed := 169.0) -> void:
	for i: int in count:
		var velocity := Vector2.RIGHT.rotated(_rng.randf_range(0, TAU)) * _rng.randf_range(speed * 0.25, speed)
		_emit(Kind.SPARK, at, velocity, c, _rng.randi_range(2, 4), _rng.randf_range(0.11, 0.32))


func _emit(kind: Kind, point: Vector2, velocity: Vector2, color: Color, size: int, life: float) -> void:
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


func advance(dt: float, arena: Arena) -> void:
	if dt == 0:
		return
	var down := arena.down
	var fall := dt * arena.gravity
	for mark: Splash in splashes:
		if mark.depth:
			var target := mark.depth if mark.down == down else 0
			mark.drip = move_toward(mark.drip, target, fall * (25 + mark.width * 2))
	if bits.is_empty():
		_previous_y.clear()
		return
	_height = arena.height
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
	if hit_index < 0:
		return
	var hit := arena.platforms[hit_index]
	if bit.kind == Kind.DROP or bit.bounced:
		_stain(bit, hit, down)
		bit.life = 0.0
	else:
		bit.bounced = true
		bit.pos.y = wrapf(hit.surface(down) - (radius + 1) * down, Arena.TOP, arena.bottom)
		var speed := faces[hit_index].y * down / dt
		bit.velocity.x *= 0.58
		bit.velocity.y = speed - (bit.velocity.y - speed) * 0.39


func _stain(bit: Bit, panel: Arena.Platform, down: float) -> void:
	if splashes.size() >= MAX_SPLASHES:
		splashes.pop_front()
	var mark := Splash.new()
	mark.panel = panel
	mark.down = down
	mark.x = roundf(bit.pos.x) - panel.pos.x
	mark.width = _rng.randi_range(3, 16)
	mark.depth = _rng.randi_range(5, 34) if _rng.randf() < 0.25 else 0
	mark.tint = OIL[_rng.randi_range(0, 4)]
	splashes.append(mark)


func paint(canvas: Ink) -> void:
	for mark: Splash in splashes:
		if mark.panel.solid:
			var x := roundf(mark.panel.pos.x + mark.x)
			var y := roundf(mark.panel.surface(mark.down))
			canvas.box(x - mark.width * 0.5, y - 2 if mark.down > 0 else y, mark.width, 3, mark.tint)
			if mark.drip >= 1:
				var end := y + roundf(mark.drip) * mark.down
				canvas.box(x - 1, minf(y, end), 3, mark.drip, mark.tint.darkened(0.16))
				canvas.box(x - 2, end - 2, 5, 5, mark.tint)
				if mark.drip >= 6:
					canvas.box(x - 1, end - 1 + 2 * mark.down, 3, 3, mark.tint)
					canvas.box(x - 1, end - 1 - mark.down, 2, 2, GLINT)
	for b: Bit in bits:
		var p := b.pos.round()
		_paint_bit(canvas, b, p)
		if p.y < Arena.TOP + WRAP_REACH:
			_paint_bit(canvas, b, p + Vector2(0, _height))
		elif p.y > Arena.TOP + _height - WRAP_REACH:
			_paint_bit(canvas, b, p - Vector2(0, _height))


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
	else:
		canvas.draw_set_transform(p, b.angle())
		if b.kind == Kind.HELMET:
			_helmet(canvas, b)
		else:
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


func _helmet(canvas: Ink, b: Bit) -> void:
	# The near visor slides across the shell as the open collar turns away.
	var shift := roundf(sin(b.life * b.turn * 0.5) * 2)
	var shade := b.tint.darkened(0.48)
	canvas.box(-11, -8, 22, 16, Ink.INK)
	canvas.box(-8, -11, 16, 22, Ink.INK)
	canvas.box(-13, -5, 26, 11, Ink.INK)
	canvas.box(-11, -4, 20, 9, shade)
	canvas.box(-9, -6, 18, 12, b.tint)
	canvas.box(-6, -9, 12, 6, b.tint)
	canvas.box(-4 - shift, -8, 7, 2, Ink.PAPER)
	canvas.box(-8, 2, 15, 6, shade)
	canvas.box(-4, 4, 11, 3, b.tint)
	canvas.box(RIM.x - 2, RIM.y - 2, 5, 5, OIL[0])
	canvas.box(RIM.x - 1, RIM.y - 1, 2, 2, GLINT)
	canvas.box(-4 + shift, -4, 17, 8, Ink.INK)
	canvas.box(-2 + shift, -2, 13, 4, shade)
	canvas.box(2 * shift, -2, 8, 3, Ink.PAPER)
	canvas.box(-2 + 2 * shift, 0, 5, 2, b.tint.lightened(0.45))
