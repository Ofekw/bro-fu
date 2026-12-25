## The Bro-Fu as everyone sees it: dashes that run from someone with an arm up to the teammate who can answer, then
## the line that hums between the two, with a rail on each side that shows how wide the beam will be, then the beam.
extends "res://game/view/air.gd"

const BroFu = preload("res://game/bro_fu.gd")

# How wide the line is, the dark rim round everything here, and how far it keeps from the middle of the two.
const LINE := 4.0
const RIM := 2.5
const CLEAR := 26.0
# How far the knuckles of someone who points are from their middle. The beam starts right there, so both fists show.
const FIST := 30.0
# How long a dash is, how far apart two of them start, and how fast they run.
const DASH := 14.0
const GAP := 34.0
const PACE := 170.0
# How wide a rail is, and how far from the line it starts out. Both have closed in on the edges of the beam by the time
# the two stand still, and then the line fills the room between them.
const RAIL := 3.0
const OPEN := 46.0
const STILL := 1.0 - BroFu.POSE_TIME / BroFu.HUM_TIME
# The line swings like a string: in this many pieces, over this many waves, this far and this fast at the end.
const PIECES := 18
const WAVES := 3.0
const SWING := 5.0
const PITCH := 95.0
# The beam hangs in front of everyone, like a shot. The white in it is this much of its width, and the round flames at
# its ends are this big.
const FRONT := 5.8
const HOT := 0.56
const FLAME := 0.75
# How long the light it leaves behind takes to go out.
const GLOW := 0.2

var _rounds := _part(Models.disc(1.0), 96)
var _embers: Dictionary[BroFu, Ember] = {}
var _clock := 0.0


# What a beam leaves behind.
class Ember:
	var from: Vector2
	var to: Vector2
	var age := 0.0

	func _init(pair: BroFu) -> void:
		from = pair.from
		to = pair.to


func clear() -> void:
	_embers.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_clock += dt
		_arena = _series.arena
		for pair: BroFu in _series.bros:
			if pair.beam > 0.0:
				_embers[pair] = Ember.new(pair)
				_draw_beam(pair)
			elif pair.hum > 0.0:
				_draw_hum(pair)
			elif pair.caller >= 0:
				_draw_call(pair)
		_draw_embers(dt)
	for part: Part in _parts:
		part.finish()


# Whoever has an arm up is asking the other one.
func _draw_call(pair: BroFu) -> void:
	var first := pair.caller == pair.ids[0]
	var start := pair.from if first else pair.to
	var gap := (pair.to - pair.from) * (1.0 if first else -1.0)
	var long := gap.length() - 2.0 * CLEAR
	var way := gap.normalized()
	var off := 0.0 if _flat.still else fposmod(_clock * PACE, GAP) - GAP
	for shift: Vector2 in _shifts(_box(pair.from, pair.to)):
		for i: int in maxi(0, ceili(long / GAP) + 1):
			var near := maxf(0.0, off + i * GAP)
			var far := minf(long, off + i * GAP + DASH)
			if far > near:
				_stroke(start + shift + way * (CLEAR + near), start + shift + way * (CLEAR + far), LINE, _tint(pair.caller))


# Each half is the colour of the one it starts from.
func _draw_hum(pair: BroFu) -> void:
	var way := (pair.to - pair.from).normalized()
	var start := pair.from + way * CLEAR
	var end := pair.to - way * CLEAR
	if (end - start).dot(way) <= 0.0:
		return
	var middle := (start + end) * 0.5
	var side := way.orthogonal() * lerpf(OPEN, BroFu.WIDE, smoothstep(0.0, STILL, pair.hum))
	var full := clampf((pair.hum - STILL) / (1.0 - STILL), 0.0, 1.0)
	var swing := way.orthogonal() * SWING * pair.hum * (1.0 - full) * sin(_clock * PITCH)
	if _flat.still:
		swing = Vector2.ZERO
	for shift: Vector2 in _shifts(_box(pair.from, pair.to)):
		for i: int in 2:
			var tint := _tint(pair.ids[i])
			var from := (start if i == 0 else end) + shift
			for rail: Vector2 in [side, -side]:
				_stroke(from + rail, middle + shift + rail, RAIL, tint)
		var last := start + shift
		for i: int in range(1, PIECES + 1):
			var share := float(i) / PIECES
			var next := start.lerp(end, share) + swing * sin(share * PI * WAVES) + shift
			_stroke(last, next, lerpf(LINE, 2.0 * BroFu.WIDE - RAIL, full), _tint(pair.ids[0 if share <= 0.5 else 1]))
			last = next


# It burns in from both ends, with a round flame in front. Where the two meet, there's a flash.
func _draw_beam(pair: BroFu) -> void:
	var gap := pair.to - pair.from
	var middle := (pair.from + pair.to) * 0.5
	var flutter := 0.0 if _flat.still else sin(_clock * PITCH) * 1.5
	var wide := 2.0 * BroFu.WIDE + flutter
	var start := gap.normalized() * minf(FIST + wide * FLAME, gap.length() * 0.5)
	var met := BroFu.BEAM_TIME - BroFu.BURN_TIME - pair.beam
	var burst := maxf(0.0, 1.0 - met / 0.1) if pair.front >= 1.0 else 0.0
	for shift: Vector2 in _shifts(_box(pair.from, pair.to)):
		for i: int in 2:
			var from := (pair.from + start if i == 0 else pair.to - start) + shift
			var tip := from.lerp(middle + shift, pair.front)
			var tint := _tint(pair.ids[i])
			_bar(from, tip, wide + 2.0 * RIM, FRONT, Color(Look.INK, 0))
			_bar(from, tip, wide, FRONT + 0.05, tint)
			_bar(from, tip, wide * HOT, FRONT + 0.1, Color(Look.HOT, 0))
			for at: Vector2 in [from, tip]:
				var size := wide * (FLAME + 0.9 * burst if at == tip else FLAME)
				_round(at, size + RIM, FRONT, Look.INK)
				_round(at, size, FRONT + 0.05, tint)
				_round(at, size * 0.66, FRONT + 0.1, Look.HOT)


# White is only for what can still hurt, so what's left is in the colours of the two.
func _draw_embers(dt: float) -> void:
	for pair: BroFu in _embers.keys():
		if pair.beam > 0.0:
			continue
		var ember := _embers[pair]
		var left := 1.0 - ember.age / GLOW
		if left < 0.05:
			_embers.erase(pair)
			continue
		var way := (ember.to - ember.from).normalized() * CLEAR
		var middle := (ember.from + ember.to) * 0.5
		for shift: Vector2 in _shifts(_box(ember.from, ember.to)):
			_stroke(ember.from + way + shift, middle + shift, 1.2 * BroFu.WIDE * left, _tint(pair.ids[0]))
			_stroke(ember.to - way + shift, middle + shift, 1.2 * BroFu.WIDE * left, _tint(pair.ids[1]))
		ember.age += dt


func _box(from: Vector2, to: Vector2) -> Rect2:
	return Rect2(from, Vector2.ZERO).expand(to).grow(OPEN + 10.0)


# A bar with a dark rim.
func _stroke(from: Vector2, to: Vector2, wide: float, tint: Color) -> void:
	_bar(from, to, wide + 2.0 * RIM, DEPTH, Color(Look.INK, 0))
	_bar(from, to, wide, DEPTH + 0.05, tint)


func _round(at: Vector2, radius: float, z: float, tint: Color) -> void:
	var size := radius * _shrink(z)
	_rounds.put(Transform3D(Basis.from_scale(Vector3(size, size, 1)), _spot(at, z)), Color(tint, 0))


func _tint(id: int) -> Color:
	return Color(Look.CREW[id][0], 0)
