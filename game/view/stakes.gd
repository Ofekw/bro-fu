## The last seconds of a job pay double. A big golden ×2 says where: over the hot rock, the gate or the gold, and beyond
## the number of whoever carries that. It hangs in front of the rock but behind the fighters, jumps in as those seconds
## begin, and again every second and with every point.
extends "res://game/view/air.gd"

const Letters = Models.Letters
const Objective = preload("res://game/objective.gd")
const Solid = Models.Solid

# How tall it is, how wide the slope round its face, how much dark shows around it, and the gap between its signs.
const TALL := 48.0
const SLOPE := 3.4
const EDGE := 4.5
const GAP := 5.0
# How far its lower edge is above the hot rock, a gate and gold that lies there.
const OVER := { Series.Mode.DESK: 72.0, Series.Mode.RUN: 86.0, Series.Mode.PAY: 24.0 }
# How far it is from the middle of whoever carries the gold, so their number fits in between, and how big it is there.
const CARRIED := 62.0
const LOADED := 0.72
# How long it takes for a new size, how fast it moves up and down, and how much room it needs to come back over a head.
const RESIZES := 0.12
const CLIMBS := 900.0
const BACK := 24.0
# It stays this far inside the picture, and below the score.
const MARGIN := Vector2(52, 40)
const SCORE := Rect2(330, 0, 620, 62)
# How far in front of the fight it hangs, and where its light comes from.
const NEAR := 0.16
const LIGHT := Vector3(-0.35, 0.94, 0)
# How long it takes to come and go, how much bigger a second and a point make it, and how fast that wears off.
const COMES := 0.22
const GOES := 0.12
const BEAT := 0.24
const PAID := 0.14
const EASE := 7.0

var _signs: Array[Part] = [_part(_cast("×"), 4), _part(_cast("2"), 4)]
var _backs: Array[Part] = [_part(Models.emblem("×", TALL, EDGE), 4), _part(Models.emblem("2", TALL, EDGE), 4)]
# How far the middle of each sign is from the middle of both.
var _aside: Array[float] = [-0.5 * (_wide("2") + GAP), 0.5 * (_wide("×") + GAP)]
var _seen := 0.0
var _jump := 0.0
var _points := 0
var _at := Vector2.ZERO
# How far its middle is above what it's for, how big it is, and whether it hangs under a carrier's feet.
var _rise := 0.0
var _size := 1.0
var _under := false


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_arena = _series.arena
		var job: Objective = _series.job
		# A stop moves to the new side with the rock, and nobody can earn anything there meanwhile.
		var pays := job != null and _series.pay > 1 and _series.phase == Series.Phase.PLAY and not _arena.turn
		var since := _seen
		_seen = float(pays) if _flat.still else move_toward(_seen, float(pays), dt / (COMES if pays else GOES))
		if pays:
			_follow(job, dt if since > 0.0 and not _flat.still else INF)
			var earned: int = job.points.reduce(func(sum: int, more: int) -> int: return sum + more, 0)
			_jump = PAID if earned > _points else _jump * exp(-EASE * 2.0 * dt)
			_points = earned
		if _seen > 0.0:
			_put(_size * _grown())
	for part: Part in _parts:
		part.finish()


# Moves it to where it belongs. Without enough room over a carrier's head it hangs beyond their feet. Over anything else
# it only hangs lower then, where fighters pass in front of it.
func _follow(job: Objective, dt: float) -> void:
	var body := job.carrier
	var at := job.target
	var up := job.up
	if job.mode == Series.Mode.PAY:
		at = body.center() if body else job.cash
		up = body.down if body else _arena.down
	var full := LOADED if body else 1.0
	_size = move_toward(_size, full, dt / RESIZES)
	var rise: float = (CARRIED if body else OVER[job.mode]) + TALL * 0.5 * full
	var spot := _arena.on_screen(at - Vector2(0, (rise + (BACK if _under else 0.0)) * up))
	_under = body != null and not is_equal_approx(_inside(spot).y, spot.y)
	_rise = move_toward(_rise, -rise if _under else rise, dt * CLIMBS)
	_at = _arena.view.affine_inverse() * _inside(_arena.on_screen(at - Vector2(0, _rise * up)))


# The nearest place inside the picture that leaves the score alone.
func _inside(spot: Vector2) -> Vector2:
	spot = spot.clamp(MARGIN, _arena.SCREEN - MARGIN)
	if SCORE.grow_individual(MARGIN.x, 0, MARGIN.x, MARGIN.y).has_point(spot):
		spot.y = SCORE.end.y + MARGIN.y
	return spot


# It grows past its size as it comes, and jumps as each second begins.
func _grown() -> float:
	if _flat.still:
		return 1.0
	var since := 1.0 - fposmod(_series.rules.seconds - _series.elapsed, 1.0)
	return smoothstep(0.0, 1.0, _seen) * (1.0 + 0.5 * sin(PI * _seen)) + BEAT * exp(-EASE * since) + _jump


func _put(grown: float) -> void:
	# It stays upright on the screen, whichever way the view leans.
	var turn := Basis(Vector3.BACK, _arena.view.get_rotation())
	var size := maxf(0.02, grown * _shrink(NEAR))
	var form := turn * Basis.from_scale(Vector3(size, size, 0.1 * size))
	for shift: Vector2 in _shifts(Rect2(_at, Vector2.ZERO).grow(TALL)):
		for i: int in 2:
			var spot := _at + shift + Vector2.from_angle(-_arena.view.get_rotation()) * _aside[i] * grown
			_backs[i].put(Transform3D(form, _spot(spot, NEAR)), Color(Look.INK, 0))
			_signs[i].put(Transform3D(form, _spot(spot, NEAR + 0.02)), Color(1, 1, 1, 0))


static func _wide(letter: String) -> float:
	return Letters.glyph(letter).width * TALL / 100.0


# One of the game's own letters cut from gold: a flat face, and a slope all round it that catches the light.
static func _cast(letter: String) -> ArrayMesh:
	var solid := Solid.new()
	var drawn := Letters.glyph(letter)
	var size := TALL / 100.0
	var tones := Look.GOLD
	for piece: Letters.Piece in drawn.pieces:
		var face := PackedVector3Array()
		for i: int in piece.rings.size():
			var outside := PackedVector3Array()
			var inside := PackedVector3Array()
			for k: int in piece.rings[i].size():
				var corner := piece.rings[i][k] - Vector2(drawn.width * 0.5, 50.0)
				var slope := piece.miters[i][k] * SLOPE / size
				outside.append(Vector3(corner.x, -corner.y, 0) * size)
				inside.append(Vector3(corner.x - slope.x, slope.y - corner.y, 0) * size)
			for k: int in outside.size():
				var next := (k + 1) % outside.size()
				var out := outside[k] + outside[next] - inside[k] - inside[next]
				var lit := 0.5 + 0.5 * out.normalized().dot(LIGHT)
				var tone: Color = tones[2].lerp(tones[0], lit)
				solid.quad(outside[k], outside[next], inside[next], inside[k], tone)
			face.append_array(inside)
		for i: int in range(0, piece.faces.size(), 3):
			var a := face[piece.faces[i]]
			var b := face[piece.faces[i + 1]]
			var c := face[piece.faces[i + 2]]
			# They may run either way round, but only one of those faces the viewer.
			if (c - a).cross(b - a).z > 0.0:
				solid.tri(a, b, c, tones[1])
			else:
				solid.tri(a, c, b, tones[1])
	return solid.model()
