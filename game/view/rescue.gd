## The way back for someone who's only a loose head: arrows from it to the teammate who can catch it, a heart
## behind them, and dots along the way its leap will go. The moment they're back, the heart opens around both.
extends "res://game/view/air.gd"

const Head = preload("res://game/head.gd")
const Icon = preload("res://game/ui/icons.gd")

# How tall the heart behind a teammate is, and how much bigger it gets when it opens. It lies behind everything else
# that hangs there, like the prize.
const HEART := 58.0
const BURST := 1.45
const BEHIND := 0.08
# How long that lasts, how much of it is one flash, and how long its rays fly.
const LIFE := 0.42
const FLASH := 0.06
const RAYS := 0.28
# How far from the middle of a head the tip of its first arrow is, and how much farther right above it, where
# its number hangs.
const OUT := 42.0
const OVER := 22.0
# Nobody needs arrows any nearer than this.
const NEAR := 70.0
# How far the second arrow is ahead of the first, and how far apart the dots are.
const AHEAD := 12.0
const GAP := 17.0

var _heart_backs := _part(Models.emblem(Icon.HEART, HEART, 5.5), 24)
var _hearts := _part(Models.emblem(Icon.HEART, HEART), 24)
var _open_backs := _part(Models.edge(Icon.HEART, HEART, 4.0, 4.0), 16)
var _open_hearts := _part(Models.edge(Icon.HEART, HEART, 2.2, 2.2), 16)
var _arrow_backs := _part(Models.pointer(3.0), 32)
var _arrows := _part(Models.pointer(), 32)
var _dot_backs := _part(Models.disc(5.5), 256)
var _dots := _part(Models.disc(3.5), 256)
var _rays := _part(Models.splinter(), 96)

var _saves: Array[Save] = []
var _clock := 0.0


# Someone who has just been brought back.
class Save:
	var who: int
	var at: Vector2
	var age := 0.0

	func _init(id: int, from: Vector2) -> void:
		who = id
		at = from


## This player is back in the fight, from here.
func burst(who: int, at: Vector2) -> void:
	_saves.append(Save.new(who, at))


func clear() -> void:
	_saves.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_clock += dt
		_arena = _series.arena
		if _series.phase == Series.Phase.PLAY and not _arena.turn:
			for body: Fighter in _series.fighters:
				var goal := _series.heads_for(body) if body.head else null
				if goal:
					_guide(body.head, goal, Color(Look.CREW[body.id][0], 0))
		_draw_saves(dt)
	for part: Part in _parts:
		part.finish()


func _guide(head: Head, goal: Fighter, tint: Color) -> void:
	# Nobody brings a lost one home, so all there is to see is where it leaps.
	if not head.lost:
		# The heart grows while the head comes off. From then on it beats.
		var size := maxf(0.01, smoothstep(0.0, Head.LOOSE, Head.LIFE - head.left))
		if not _flat.still:
			size *= 1.0 + 0.12 * pow(absf(sin(_clock * 5.0)), 8.0)
		_draw_heart(goal.center() + Vector2(0, goal.settle), size, tint)
	if not head.loose():
		return
	var gap := _arena.delta(head.pos, goal.center())
	if head.leaping or head.windup > 0.0:
		_draw_leap(head, gap, tint)
	elif not head.lost and gap.length() > NEAR:
		_draw_arrows(head.pos, gap.normalized(), tint)


# An open one is only an outline, so whoever is in it stands out from it.
func _draw_heart(at: Vector2, size: float, tint: Color, open := false) -> void:
	var form := Basis.from_scale(Vector3.ONE * size)
	for shift: Vector2 in _shifts(Rect2(at, Vector2.ZERO).grow(HEART * size)):
		(_open_backs if open else _heart_backs).put(Transform3D(form, _spot(at + shift, BEHIND)), Color(Look.INK, 0))
		(_open_hearts if open else _hearts).put(Transform3D(form, _spot(at + shift, BEHIND + 0.04)), tint)


func _draw_arrows(from: Vector2, way: Vector2, tint: Color) -> void:
	var form := Basis(Vector3.BACK, -way.angle())
	var out := OUT + OVER * maxf(0.0, -way.y)
	if not _flat.still:
		out += 4.0 * sin(_clock * 10.0)
	for shift: Vector2 in _shifts(Rect2(from, Vector2.ZERO).grow(90)):
		for k: int in 2:
			var tip := from + way * (out + AHEAD * k) + shift
			_arrow_backs.put(Transform3D(form, _spot(tip, DEPTH)), Color(Look.INK, 0))
			_arrows.put(Transform3D(form, _spot(tip, DEPTH + 0.05)), tint)


# The way a leap will go, as much of it as is wound up already. In the air, that's whatever is left of it.
func _draw_leap(head: Head, gap: Vector2, tint: Color) -> void:
	var pull := Head.GRAVITY * _arena.gravity
	var rise := -head.velocity.y * head.down if head.leaping else Head.LEAP_SPEED.y * sqrt(_arena.gravity)
	var time := head.flight(gap.y, rise)
	var speed := head.velocity.x
	if not head.leaping:
		speed = clampf(gap.x / maxf(time, 0.05), -Head.LEAP_SPEED.x, Head.LEAP_SPEED.x)
		time *= head.windup
	var dots := PackedVector2Array()
	var box := Rect2(head.pos, Vector2.ZERO)
	var at := Vector2.ZERO
	var left := GAP
	for i: int in range(1, int(time * 60.0)):
		var t := i / 60.0
		var next := Vector2(speed * t, -(rise - pull * t * 0.5) * t * head.down)
		if _arena.ground.hits(head.box(next)):
			break
		left -= at.distance_to(next)
		at = next
		if left <= 0.0:
			left += GAP
			dots.append(head.pos + at)
			box = box.expand(head.pos + at)
	for shift: Vector2 in _shifts(box.grow(8)):
		for dot: Vector2 in dots:
			_dot_backs.put(Transform3D(Basis.IDENTITY, _spot(dot + shift, DEPTH)), Color(Look.INK, 0))
			_dots.put(Transform3D(Basis.IDENTITY, _spot(dot + shift, DEPTH + 0.05)), tint)


func _draw_saves(dt: float) -> void:
	for i: int in range(_saves.size() - 1, -1, -1):
		var save := _saves[i]
		var body := _series.fighters[_series.players.find(save.who)]
		if body.hp > 0:
			save.at = body.center()
		var tint := Color(Look.CREW[save.who][0], 0)
		# It springs open a little too far, and shrinks away at the end.
		var t := save.age + 0.03
		var open := 1.0 if _flat.still else 1.0 - exp(-16.0 * t) * cos(20.0 * t)
		open *= minf(1.0, (1.0 - save.age / LIFE) / 0.3)
		var flash := save.age < FLASH
		# Their colour, lighter. Solid white would mean that it can hurt someone.
		var fill := Color(tint.lerp(Look.HOT, 0.35), 0) if flash else tint
		_draw_heart(save.at, maxf(0.01, BURST * open), fill, not flash)
		if save.age < RAYS and not _flat.still:
			_draw_rays(save.at, save.age / RAYS, tint)
		save.age += dt
		if save.age >= LIFE:
			_saves.remove_at(i)


func _draw_rays(at: Vector2, part: float, tint: Color) -> void:
	var far := lerpf(85.0, 32.0, (1.0 - part) * (1.0 - part))
	var size := Basis.from_scale(Vector3(1.6, 1.2, 1) * (1.0 - part))
	for shift: Vector2 in _shifts(Rect2(at, Vector2.ZERO).grow(140)):
		for k: int in 12:
			var way := Vector2.from_angle(TAU * (k + 0.5) / 12)
			var color := Color(Look.PAPER, 0) if k % 2 else tint
			_rays.put(Transform3D(Basis(Vector3.BACK, -way.angle()) * size, _spot(at + way * far + shift, BEHIND + 0.04)), color)
