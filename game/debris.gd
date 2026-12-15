extends RefCounted

const Arena = preload("res://game/arena.gd")
const Ink = preload("res://game/ink.gd")
const MAX_BITS := 480
const MAX_SPLASHES := 260
const OIL := [Color("ff2448"), Color("d30b37"), Color("ff3856"), Color("9f0935"), Color("730d2f")]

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
	var tint: Color

var bits: Array[Bit] = []
var splashes: Array[Splash] = []
var _rng := RandomNumberGenerator.new()


func reset(key: int) -> void:
	_rng.seed = key ^ 7749
	bits.clear()
	splashes.clear()


func burst(at: Vector2, id: int, knockout: bool, direction: float) -> void:
	for i: int in (128 if knockout else 24):
		var speed := _rng.randf_range(85, 580 if knockout else 343)
		var v := Vector2(_rng.randf_range(-0.72, 0.72) + direction * 0.52, _rng.randf_range(-1.25, 0.45))
		_emit(Kind.DROP, at, speed * v, OIL[_rng.randi_range(0, 4)], _rng.randi_range(2, 6), 1.33)
	if knockout:
		for i: int in 7:
			var type: Kind = [Kind.ARM, Kind.BOOT, Kind.HELMET, Kind.BOOT, Kind.ARM, Kind.CHIP, Kind.CHIP][i]
			var impulse := Vector2(_rng.randf_range(-357, 357), _rng.randf_range(-657, -244))
			_emit(type, at, impulse, Ink.PAINT[id], 5, 1.65)
		sparks(at, Ink.PAPER, 16, 346)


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
	for i: int in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		b.life -= dt
		var previous := b.pos
		b.velocity.y += (280.0 if b.kind == Kind.SPARK else 1260.0) * dt
		b.pos += dt * b.velocity
		if b.kind != Kind.SPARK and b.velocity.y > 0:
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
		if b.life <= 0 or b.pos.y > 724 or b.pos.x < 0 or b.pos.x > 1280:
			bits.remove_at(i)


func _stain(bit: Bit, panel: Arena.Platform) -> void:
	if splashes.size() >= MAX_SPLASHES:
		splashes.pop_front()
	var mark := Splash.new()
	mark.panel = panel
	mark.x = roundf(bit.pos.x)
	mark.width = _rng.randi_range(3, 13)
	mark.depth = _rng.randi_range(3, 19) if _rng.randf() < 0.29 else 0
	mark.tint = OIL[_rng.randi_range(0, 4)]
	splashes.append(mark)


func paint(canvas: Ink) -> void:
	for mark: Splash in splashes:
		if mark.panel.solid:
			var y := mark.panel.pos.y
			canvas.box(mark.x - mark.width * 0.5, y - 2, mark.width, 4, mark.tint)
			if mark.depth:
				canvas.box(mark.x, y + 1, 3, mark.depth, mark.tint.darkened(0.15))
	for b: Bit in bits:
		var p := b.pos.round()
		if b.kind == Kind.SPARK:
			canvas.draw_line(p, p - b.velocity * 0.032, b.tint, b.size)
		elif b.kind == Kind.DROP:
			canvas.draw_line(p, p - b.velocity * 0.015, b.tint, b.size)
			canvas.box(p.x, p.y, b.size, b.size, b.tint)
		else:
			canvas.draw_set_transform(p, b.life * b.turn)
			canvas.box(-6, -5, 13, 10, Ink.INK)
			canvas.box(-5, -3, 10, 6, b.tint.darkened(0.12))
			match b.kind:
				Kind.HELMET:
					canvas.box(-7, -6, 16, 4, b.tint)
					canvas.box(-1, -2, 9, 4, Ink.PAPER)
				Kind.ARM:
					canvas.box(-10, -2, 6, 4, Ink.PAPER)
					canvas.box(3, -5, 5, 10, b.tint)
				Kind.BOOT:
					canvas.box(1, -3, 6, 11, b.tint)
					canvas.box(-4, 4, 12, 4, Ink.INK)
			canvas.draw_set_transform(Vector2.ZERO)
