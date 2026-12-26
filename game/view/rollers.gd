## The round stones that are rolling: a bro's head that screams its way through the rock. Its sunglasses, its headband and
## the streaks behind it have the colour of whoever sent it, and its rim is white-hot for as long as it can knock someone out.
## While it still spins on the spot swooshes go round it and close in on it, and the arrows ahead of it light up one after
## another until it goes.
extends "res://game/view/air.gd"

const BroFu = preload("res://game/bro_fu.gd")
const Heads = preload("res://game/view/props/heads.gd")
const Roller = preload("res://game/roller.gd")

# How far in front of the fight its middle is. All of it stays behind the fighters.
const FRONT := 0.3
const MOST := 8
# How far it draws back while it spins on the spot, and how much it shakes by then.
const BACK := 7.0
const SHAKE := 1.5
# The swooshes round it and the arrows along the way it's about to take hang here: in front of the hands of light a Bro-Fu
# leaves behind, and still behind the fighters. The arms and the fists of one that burns are nearer than anyone, so whatever
# they'd cover comes up past them, and nothing else does. The fists reach this far to each side of the line.
const WARNING := 0.5
const PAST_BEAM := 5.96
const FIST := 23.0
const LONG := 46.0
# How many times their usual size the arrows are, and how dark before they light up.
const ARROW := 1.5
const UNLIT := 0.6
# How many swooshes go round it, how fast, and how much their dark rim adds. How much farther out they start, and how long
# they flash together with the marker of whoever sent it.
const SWOOSHES := 2
const WHIRL := 22.0
const AROUND := 2.5
const FAR := 1.5
const FLASH := 0.1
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
		var size := arrow.get_scale().x * ARROW
		for shift: Vector2 in _shifts(Rect2(arrow.origin, Vector2.ZERO).grow(30)):
			var at := arrow.origin + shift + arrow.x * 12
			var z := PAST_BEAM if _burns(at, 16) else WARNING
			var ahead := Basis(Vector3.BACK, -arrow.get_rotation()) * Basis.from_scale(Vector3.ONE * size * _shrink(z))
			_arrow_backs.put(Transform3D(ahead, _spot(at, z)), Color(Look.INK, 0))
			_arrows.put(Transform3D(ahead, _spot(at, z + 0.02)), tint if stone.lit(nth) else tint.darkened(UNLIT))


# When they touch it, it goes.
func _swoosh(stone: Roller, at: Vector2, tint: Color) -> void:
	var out := lerpf(FAR, 1.0, stone.wound())
	var shade := tint.lerp(Color(Look.HOT, 0), 1 - smoothstep(0.0, FLASH, stone.since()))
	for nth: int in SWOOSHES:
		var turned := -stone.way * WHIRL * stone.age + TAU * nth / SWOOSHES
		var size := out * _shrink(WARNING)
		var form := Basis(Vector3.BACK, turned) * Basis.from_scale(Vector3(stone.way * size, size, 1))
		_swoosh_backs.put(Transform3D(form, _spot(at, WARNING)), Color(Look.INK, 0))
		_swooshes.put(Transform3D(form, _spot(at, WARNING + 0.02)), shade)
		var last := Vector2.INF
		for bend: int in Heads.BENDS + 1:
			var part := float(bend) / Heads.BENDS
			var spoke := Vector2.from_angle(-part * Heads.SWEEP) * Vector2(stone.way, 1)
			var spot := at + spoke.rotated(-turned) * Heads.SWOOSH.x * out
			if last.is_finite() and _burns((last + spot) * 0.5, 6):
				var wide := Heads.thick(part - 0.5 / Heads.BENDS) * out
				# The rim ends where the piece does, or there'd be a line across the swoosh wherever the next one stays behind.
				var rim := (spot - last).normalized() * AROUND
				_bar(last + rim, spot - rim, wide + 2 * AROUND, PAST_BEAM, Color(Look.INK, 0))
				_bar(last, spot, wide, PAST_BEAM + 0.02, shade)
			last = spot


# Whether the light of a Bro-Fu covers this point, or comes this close to it.
func _burns(point: Vector2, close: float) -> bool:
	for pair: BroFu in _series.bros:
		var half := (pair.to - pair.from) * 0.5
		var way := half.normalized()
		var gap := _arena.delta(pair.from + half, point)
		var along := absf(gap.dot(way))
		if pair.beam > 0 and absf(gap.cross(way)) < FIST + close and along < half.length() \
				and along > half.length() * (1 - pair.front) - LONG - close:
			return true
	return false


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
