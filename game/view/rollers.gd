## The round stones that are rolling: a bro's head that screams its way through the rock. Its sunglasses, its headband and
## the streaks behind it have the colour of whoever sent it, and its rim is white-hot for as long as it can knock someone out.
## While it still spins on the spot swooshes go round it, a line shows who sent it, and the arrows ahead of it light up one
## after another until it goes.
extends "res://game/view/air.gd"

const Heads = preload("res://game/view/props/heads.gd")
const Roller = preload("res://game/roller.gd")

# How far in front of the fight its middle is. All of it stays behind the fighters.
const FRONT := 0.3
const MOST := 8
# How far it draws back while it spins on the spot, and how much it shakes by then.
const BACK := 7.0
const SHAKE := 1.5
# The arrows along the way it's about to take lie on the rock, this many times their usual size, and how dark they are
# before they light up.
const ON_ROCK := 0.12
const ARROW := 1.5
const UNLIT := 0.6
# How many swooshes go round it, how fast, and how much their dark rim adds.
const SWOOSHES := 2
const WHIRL := 22.0
const AROUND := 2.5
# The line from whoever sent it to the stone: how wide it is and how much its dark rim adds, how big its tip is, how near it
# comes to either of them, how long it has to be at least, and how long it's there.
const LINE := 3.5
const RIM := 2.0
const TIP := 0.7
const CLEAR := Vector2(28, 64)
const LEAST := 30.0
const THERE := 0.4
# Its white-hot rim and the dark one outside of it.
const HOT := 3.0
const DARK := 5.5
# The streaks behind it at full speed: how far to one side, how long and how wide, and how much the dark rim adds.
const STREAKS: Array[Vector3] = [Vector3(-23, 50, 8), Vector3(1, 84, 11), Vector3(24, 58, 8)]
const EDGE := 3.0
const GAP := 7.0

var _faces := _part(Heads.face(true), MOST)
var _bands := _part(Heads.band(true), MOST)
var _glasses := _part(Heads.lenses(true), MOST)
var _rims := _part(Heads.rim(HOT), MOST)
var _backs := _part(Heads.rim(DARK), MOST)
var _streaks := _part(Heads.streak(), MOST * STREAKS.size() * 2)
var _arrows := _part(Models.pointer(), MOST * Roller.ARROWS)
var _arrow_backs := _part(Models.pointer(3.0), MOST * Roller.ARROWS)
var _swooshes := _part(Heads.swoosh(), MOST * SWOOSHES)
var _swoosh_backs := _part(Heads.swoosh(AROUND), MOST * SWOOSHES)
var _tips := _part(Models.tip(), MOST)
var _tip_backs := _part(Models.tip(RIM / TIP), MOST)


## Once a tick, when the camera has found its place.
func tick(eye: Vector3) -> void:
	_eye = eye
	if _series:
		_arena = _series.arena
		for stone: Roller in _arena.rollers:
			_draw(stone)
	for part: Part in _parts:
		part.finish()


func _draw(stone: Roller) -> void:
	var tint := Color(Look.CREW[stone.digger][0] if stone.digger >= 0 else Look.PAPER, 0)
	var form := Basis(Vector3.BACK, -stone.spin) * Basis.from_scale(Vector3.ONE * _shrink(FRONT))
	var pace := minf(stone.velocity.length() / Roller.SPEED, 1.2)
	var off := 0.0
	if stone.rev > 0:
		off = sin(stone.age * 150) * SHAKE * stone.wound() - stone.way * BACK * sqrt(stone.wound())
	for shift: Vector2 in _shifts(Rect2(stone.pos, Vector2.ZERO).grow(Roller.RADIUS + STREAKS[1].y)):
		var at := stone.pos + shift + Vector2(off, 0)
		_streak(at, stone.velocity, pace, tint)
		_backs.put(Transform3D(form, _spot(at, FRONT - 0.12)), Color(Look.INK, 0))
		_rims.put(Transform3D(form, _spot(at, FRONT - 0.08)), Color(Look.HOT, 0) if stone.deadly() else tint)
		_faces.put(Transform3D(form, _spot(at, FRONT)), Color.WHITE)
		_bands.put(Transform3D(form, _spot(at, FRONT)), Color(tint, 1))
		_glasses.put(Transform3D(form, _spot(at, FRONT)), tint)
		if stone.rev > 0:
			_swoosh(stone, at, tint)
	var arrows := stone.arrows()
	for nth: int in arrows.size():
		var arrow := arrows[nth]
		var size := arrow.get_scale().x * ARROW * _shrink(ON_ROCK)
		var ahead := Basis(Vector3.BACK, -arrow.get_rotation()) * Basis.from_scale(Vector3.ONE * size)
		for shift: Vector2 in _shifts(Rect2(arrow.origin, Vector2.ZERO).grow(30)):
			var at := arrow.origin + shift + arrow.x * 12
			_arrow_backs.put(Transform3D(ahead, _spot(at, ON_ROCK)), Color(Look.INK, 0))
			_arrows.put(Transform3D(ahead, _spot(at, ON_ROCK + 0.02)), tint if stone.lit(nth) else tint.darkened(UNLIT))
	for body: Fighter in _series.fighters:
		if body.id == stone.digger and body.hp > 0 and stone.since() < THERE:
			_link(body, stone, tint)


func _swoosh(stone: Roller, at: Vector2, tint: Color) -> void:
	var size := Vector3(stone.way, 1, 1) * smoothstep(0.0, 0.15, stone.wound()) * _shrink(FRONT - 0.1)
	for nth: int in SWOOSHES if size.y else 0:
		var turned := -stone.way * WHIRL * stone.age + TAU * nth / SWOOSHES
		var form := Basis(Vector3.BACK, turned) * Basis.from_scale(size)
		_swoosh_backs.put(Transform3D(form, _spot(at, FRONT - 0.12)), Color(Look.INK, 0))
		_swooshes.put(Transform3D(form, _spot(at, FRONT - 0.1)), tint)


# Who sent it. Whoever hits it with their own body is right there anyway.
func _link(body: Fighter, stone: Roller, tint: Color) -> void:
	var way := _arena.delta(body.center(), stone.pos)
	if way.length() < CLEAR.x + CLEAR.y + LEAST:
		return
	var along := way.normalized()
	var from := body.center() + along * CLEAR.x
	var tip := body.center() + along * (way.length() - CLEAR.y)
	var left := 1 - smoothstep(THERE * 0.7, THERE, stone.since())
	var form := Basis(Vector3.BACK, -way.angle()) * Basis.from_scale(Vector3.ONE * maxf(0.02, TIP * left))
	for shift: Vector2 in _shifts(Rect2(from, Vector2.ZERO).expand(tip).grow(20)):
		var to := tip + shift - along * 12
		_bar(from + shift, to, (LINE + RIM * 2) * left, FRONT - 0.03, Color(Look.INK, 0))
		_bar(from + shift, to, LINE * left, FRONT, tint)
		_tip_backs.put(Transform3D(form, _spot(tip + shift, FRONT - 0.03)), Color(Look.INK, 0))
		_tips.put(Transform3D(form, _spot(tip + shift, FRONT)), tint)


func _streak(at: Vector2, velocity: Vector2, pace: float, tint: Color) -> void:
	if pace < 0.3:
		return
	var back := -velocity.normalized()
	var turn := Basis(Vector3.BACK, -back.angle())
	for line: Vector3 in STREAKS:
		var out := sqrt(pow(Roller.RADIUS + GAP, 2) - line.x * line.x)
		var from := at + back * out + back.orthogonal() * line.x
		for rim: float in [EDGE, 0.0]:
			var z := FRONT - 0.2 - rim * 0.01
			var size := Vector3(line.y * pace + rim * 4.0, line.z + rim * 2.0, 1) * _shrink(z)
			_streaks.put(Transform3D(turn * Basis.from_scale(size), _spot(from - back * rim, z)), Color(Look.INK, 0) if rim else tint)
