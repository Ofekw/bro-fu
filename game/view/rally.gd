## What goes with a ball, a shot that was sent back (shots.gd draws the ball itself): one spark round it for every time it
## has been returned, and a ring that closes in on whoever it goes after, with the sign for a dash on it that points at
## the ball. Once the sign beats, a dash that way catches it.
extends "res://game/view/air.gd"

const Cast = preload("res://game/cast.gd")
const Icon = preload("res://game/ui/icons.gd")
const Rally = preload("res://game/rally.gd")

const LINE := 4.0
const RIM := 2.5
# The sparks are in front of everyone, between the shots and their trails.
const FRONT := 5.94
# How far they are from the ball's middle, how big, how fast they go round, and how many there's room for.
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
# For how long a dash would have caught each ball.
var _near: Dictionary[Rally, float] = {}
var _clock := 0.0


func clear() -> void:
	_near.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	var near: Dictionary[Rally, float] = {}
	if _series:
		_clock += dt
		_arena = _series.arena
		for shot: Cast.Pulse in _series.pulses:
			var ball := shot as Rally
			if ball:
				_draw_sparks(ball)
				if _series.phase == Series.Phase.PLAY and ball.chases():
					if ball.in_reach() and ball.target.recharge <= 0.0:
						near[ball] = _near.get(ball, -dt) + dt
					_draw_alarm(ball, near.get(ball, -1.0))
	_near = near
	for part: Part in _parts:
		part.finish()


func _draw_sparks(ball: Rally) -> void:
	var tint := _tint(ball.caster.id)
	var sparks := mini(ball.count, MOST)
	for shift: Vector2 in _shifts(Rect2(ball.pos, Vector2.ZERO).grow(ORBIT + SPARK + RIM)):
		for i: int in sparks:
			var way := Vector2.from_angle((0.0 if _flat.still else _clock * TURN) + TAU * i / sparks)
			var at := ball.pos + shift + way * ORBIT
			_round(at, SPARK + RIM, FRONT, Look.INK)
			_round(at, SPARK, FRONT + 0.03, tint)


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
