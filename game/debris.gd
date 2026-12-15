extends RefCounted

const Arena = preload("res://game/arena.gd")
const Ink = preload("res://game/ink.gd")
const MAX_BITS := 800
const MAX_SPLASHES := 390
const OIL := [Color("ff183d"), Color("ed003d"), Color("ff4a57"), Color("bd073b"), Color("800d36")]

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

class Splash:
	var panel: Arena.Platform
	var x: float
	var width: int
	var depth: int
	var drip := 0.0
	var tint: Color

var bits: Array[Bit] = []
var splashes: Array[Splash] = []
var _rng := RandomNumberGenerator.new()


func reset(key: int) -> void:
	_rng.seed = key ^ 7749
	bits.clear()
	splashes.clear()


func burst(at: Vector2, id: int, direction: Vector2) -> void:
	# A tight streak along the hit, then a wider, slower fountain.
	for i: int in 82:
		var speed := _rng.randf_range(215, 760)
		var v := direction.rotated(_rng.randf_range(-0.61, 0.61)) * speed
		_drop(at, v, 7)
	for i: int in 96:
		var fan := Vector2(_rng.randf_range(-438, 438), _rng.randf_range(-660, 96))
		_drop(at, fan + direction * 104, 5)
	for part: Kind in [Kind.ARM, Kind.BOOT, Kind.BOOT, Kind.ARM, Kind.CHIP, Kind.CHIP, Kind.HELMET]:
		var impulse := Vector2(_rng.randf_range(-338, 338), _rng.randf_range(-557, -244))
		if part == Kind.HELMET:
			impulse = Vector2(_rng.randf_range(-140, 140), -700)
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
	bit.turn = _rng.randf_range(-17, 17)
	bits.append(bit)


func advance(dt: float, arena: Arena) -> void:
	for mark: Splash in splashes:
		if mark.drip < mark.depth:
			mark.drip = minf(mark.depth, mark.drip + dt * (25 + mark.width * 2))
	for i: int in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		b.life -= dt
		var previous := b.pos
		b.velocity.y += (280.0 if b.kind == Kind.SPARK else 1260.0) * dt
		b.pos = Arena.wrap_point(b.pos + dt * b.velocity)
		if b.kind == Kind.HELMET and b.life > 1.28 and b.life < 1.68 and bits.size() < MAX_BITS:
			_drop(b.pos, Vector2(_rng.randf_range(-95, 95), _rng.randf_range(36, 126)), 4)
		if b.kind != Kind.SPARK and b.velocity.y > 0 and previous.y < b.pos.y:
			for panel: Arena.Platform in arena.platforms:
				if not panel.solid or b.pos.x < panel.left() or b.pos.x > panel.right():
					continue
				if previous.y > panel.last_y + 1 or b.pos.y < panel.pos.y:
					continue
				if b.kind != Kind.DROP and not b.bounced:
					b.bounced = true
					b.pos.y = panel.pos.y - 1
					b.velocity *= Vector2(0.58, -0.39)
				else:
					_stain(b, panel)
					b.life = 0.0
				break
		if b.life <= 0:
			bits.remove_at(i)


func _stain(bit: Bit, panel: Arena.Platform) -> void:
	if splashes.size() >= MAX_SPLASHES:
		splashes.pop_front()
	var mark := Splash.new()
	mark.panel = panel
	mark.x = roundf(bit.pos.x)
	mark.width = _rng.randi_range(3, 16)
	mark.depth = _rng.randi_range(5, 34) if _rng.randf() < 0.25 else 0
	mark.tint = OIL[_rng.randi_range(0, 4)]
	splashes.append(mark)


func paint(canvas: Ink) -> void:
	for mark: Splash in splashes:
		if mark.panel.solid:
			var y := mark.panel.pos.y
			canvas.box(mark.x - mark.width * 0.5, y - 2, mark.width, 4, mark.tint)
			if mark.drip >= 1:
				canvas.box(mark.x, y + 1, 3, mark.drip, mark.tint.darkened(0.16))
				canvas.box(mark.x - 1, y + mark.drip, 5, 4, mark.tint)
	for b: Bit in bits:
		var p := b.pos.round()
		if b.kind == Kind.SPARK:
			canvas.draw_line(p, p - b.velocity * 0.032, b.tint, b.size)
		elif b.kind == Kind.DROP:
			var trail := b.velocity.limit_length(710) * 0.006
			for i: int in 3:
				var pixel := p - trail * i
				canvas.box(pixel.x, pixel.y, maxi(2, b.size - i), maxi(2, b.size - i), b.tint)
			if b.size > 5:
				canvas.box(p.x, p.y, 3, 2, Color("ff9a92"))
		else:
			canvas.draw_set_transform(p, snappedf(b.life * b.turn, PI / 8))
			canvas.box(-6, -5, 13, 10, Ink.INK)
			canvas.box(-5, -3, 10, 6, b.tint.darkened(0.12))
			match b.kind:
				Kind.HELMET:
					canvas.box(-11, -8, 22, 15, Ink.INK)
					canvas.box(-8, -11, 15, 20, Ink.INK)
					canvas.box(-9, -6, 17, 11, b.tint.darkened(0.4))
					canvas.box(-7, -9, 13, 5, b.tint)
					canvas.box(-5, -8, 6, 2, Ink.PAPER)
					canvas.box(-3, -4, 15, 6, Ink.INK)
					canvas.box(0, -3, 9, 3, Ink.PAPER)
					canvas.box(-5, 5, 10, 2, b.tint)
				Kind.ARM:
					canvas.box(-10, -2, 6, 4, Ink.PAPER)
					canvas.box(3, -5, 5, 10, b.tint)
				Kind.BOOT:
					canvas.box(1, -3, 6, 11, b.tint)
					canvas.box(-4, 4, 12, 4, Ink.INK)
			canvas.draw_set_transform(Vector2.ZERO)
