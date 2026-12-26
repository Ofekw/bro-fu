## A shot that was sent back: a ball that swells while it hangs and then flies with a tail, and one spark round it for
## every time it has been returned. A ring closes in on whoever it goes after, with the sign for a dash on it that
## points at the ball. Once the sign beats, a dash that way catches it.
extends "res://game/view/air.gd"

const Cast = preload("res://game/cast.gd")
const Icon = preload("res://game/ui/icons.gd")
const Rally = preload("res://game/rally.gd")

const LINE := 4.0
const RIM := 2.5
# The ball hangs in front of everyone, just behind the shots.
const FRONT := 5.8
# How much smaller it is when it has the longest to hang.
const SMALL := 0.5
# How many ticks long its tail is. The faster it flies, the longer that gets.
const TAIL := 8
# The sparks: how far from its middle, how big, how fast they go round, and how many there's room for.
const ORBIT := 22.0
const SPARK := 3.5
const TURN := 7.0
const MOST := 8
# The ring round whoever it goes after: how wide it is in the end, how much wider it can start out, how much of the
# way the ball still has to come shows in it, and how thick it is once a dash would do.
const TIGHT := 32.0
const WIDE := 84.0
const SHARE := 0.28
const THICK := 7.0
const ROUND := 24
# The sign on the ring: how big, and how much smaller while it's too early. After that it beats this many times a
# second. Every beat starts this much bigger and pushes it this far towards the ball.
const SIGN := 32.0
const EARLY := 0.6
const BEATS := 5.0
const KICK := 0.4
const PUSH := 9.0

var _rounds := _part(Models.disc(1.0), 128)
var _signs := _part(Models.emblem(Icon.DASH, SIGN), 8)
var _sign_backs := _part(Models.emblem(Icon.DASH, SIGN, 3.0), 8)
# Where each ball was in the last few ticks, newest first.
var _tails: Dictionary[Rally, PackedVector2Array] = {}
# For how long a dash would have caught each ball.
var _near: Dictionary[Rally, float] = {}
var _clock := 0.0


func clear() -> void:
	_tails.clear()
	_near.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	var tails: Dictionary[Rally, PackedVector2Array] = {}
	var near: Dictionary[Rally, float] = {}
	if _series:
		_clock += dt
		_arena = _series.arena
		for shot: Cast.Pulse in _series.pulses:
			var ball := shot as Rally
			if ball:
				tails[ball] = _follow(ball)
				_draw_ball(ball, tails[ball])
				if _series.phase == Series.Phase.PLAY and ball.chases():
					if ball.in_reach() and ball.target.recharge <= 0.0:
						near[ball] = _near.get(ball, -dt) + dt
					_draw_alarm(ball, near.get(ball, -1.0))
	_tails = tails
	_near = near
	for part: Part in _parts:
		part.finish()


func _follow(ball: Rally) -> PackedVector2Array:
	var tail: PackedVector2Array = _tails.get(ball, PackedVector2Array())
	# Nothing moves while a hit holds the game still.
	if not tail or tail[0] != ball.pos:
		tail.insert(0, ball.pos)
	if tail.size() > TAIL:
		tail.resize(TAIL)
	return tail


func _draw_ball(ball: Rally, tail: PackedVector2Array) -> void:
	var tint := _tint(ball.caster.id)
	var hangs := ball.age < 0.0
	var size := ball.radius * lerpf(1.0, SMALL, clampf(-ball.age / Rally.NOTICE, 0.0, 1.0))
	for shift: Vector2 in _shifts(Rect2(ball.pos, Vector2.ZERO).grow(200.0)):
		var at := ball.pos + shift
		if not hangs:
			for i: int in range(1, tail.size()):
				var left := size * (1.0 - float(i) / TAIL)
				var spot := at + _arena.delta(ball.pos, tail[i])
				_round(spot, left + RIM, FRONT, Look.INK)
				_round(spot, left, FRONT + 0.05, tint)
		_round(at, size + 2.0 * RIM, FRONT, Look.INK)
		_round(at, size + RIM, FRONT + 0.05, tint)
		if not hangs:
			_round(at, size - 1.5, FRONT + 0.1, Look.HOT)
		var sparks := mini(ball.count, MOST)
		for i: int in sparks:
			var way := Vector2.from_angle((0.0 if _flat.still else _clock * TURN) + TAU * i / sparks)
			_round(at + way * ORBIT, SPARK + RIM, FRONT + 0.1, Look.INK)
			_round(at + way * ORBIT, SPARK, FRONT + 0.15, tint)


# The ring is in the colour of whoever sent the ball, and the sign in that of whoever has to dash. Since is how long
# a dash would have caught it, or -1 while it's too early.
func _draw_alarm(ball: Rally, since: float) -> void:
	var body := ball.target
	var gap := _arena.delta(body.center(), ball.pos)
	var far := maxf(0.0, gap.length() - ball.reach())
	var now := since >= 0.0
	var beat := 0.5 if _flat.still else 1.0 - fposmod(since * BEATS, 1.0)
	var big := 1.0 + KICK * beat * beat if now else EARLY
	var size := TIGHT + minf(WIDE, far * SHARE)
	var out := size + THICK + SIGN * 0.5 * big + (PUSH * (1.0 - beat) if now else 0.0)
	var form := Basis(Vector3.BACK, -gap.angle()) * Basis.from_scale(Vector3(big, big, 1))
	for shift: Vector2 in _shifts(Rect2(body.center(), Vector2.ZERO).grow(out + SIGN)):
		var at := body.center() + shift
		var spot := at + gap.normalized() * out
		_ring(at, size, THICK if now else LINE, _tint(ball.caster.id))
		_sign_backs.put(Transform3D(form, _spot(spot, DEPTH + 0.1)), Color(Look.INK, 0))
		_signs.put(Transform3D(form, _spot(spot, DEPTH + 0.15)), _tint(body.id))


# As thin when it's wide as when it's small.
func _ring(at: Vector2, radius: float, wide: float, tint: Color) -> void:
	for k: int in ROUND:
		var from := at + radius * Vector2.from_angle(TAU * k / ROUND)
		var to := at + radius * Vector2.from_angle(TAU * (k + 1) / ROUND)
		_bar(from, to, wide + 2.0 * RIM, DEPTH, Color(Look.INK, 0))
		_bar(from, to, wide, DEPTH + 0.05, tint)


func _round(at: Vector2, radius: float, z: float, tint: Color) -> void:
	var size := radius * _shrink(z)
	_rounds.put(Transform3D(Basis.from_scale(Vector3(size, size, 1)), _spot(at, z)), Color(tint, 0))


func _tint(id: int) -> Color:
	return Color(Look.CREW[id][0], 0)
