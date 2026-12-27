## The gold in Gold Rush: a bar that whoever has it holds in front of them and takes back before a throw. Thrown, it
## tumbles, and it's white-hot for as long as it can knock someone out.
extends "res://game/view/air.gd"

const Objective = preload("res://game/objective.gd")

# In front of everyone, so nobody loses sight of it.
const FRONT := 5.5
# How far out they hold it, and where it is once they've taken it back: behind them, and up.
const OUT := 15.0
const BEHIND := 12.0
const OVER := 22.0
# For this long after someone got it, it's bigger, at first by this much.
const POP := 0.2
const SWELL := 0.5
# How fast it tumbles, and how fast it comes to lie flat, in radians a second.
const TUMBLE := 16.0
const SETTLE := 24.0
# How far it drifts up and down at its stop, and how fast.
const DRIFT := 3.0
const SWAY := 2.6
# How long it takes to shrink away when nobody has fetched it.
const FADE := 0.3
# The trail of a throw: how many ticks long it is, how wide at the bar and at its end, how much the dark rim adds on
# either side, and how much of it is white.
const TAIL := 9
const WIDE := Vector2(13, 2)
const RIM := 2.5
const CORE := 0.45

var _ingots := _part(Models.ingot(Look.GOLD), 4)
var _hot := _part(Models.ingot([Look.HOT, Look.HOT, Look.PAPER]), 4)
var _backs := _part(Models.ingot_back(2.5), 4)
var _rims := _part(Models.ingot_back(5.0), 4)
var _rim_backs := _part(Models.ingot_back(7.5), 4)
var _tail := PackedVector2Array()
# Whose throw the trail belongs to.
var _thrower := 0
var _turn := 0.0
var _clock := 0.0


func clear() -> void:
	_tail.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_arena = _series.arena
		_clock += dt
		var job: Objective = _series.job
		if job and job.mode == Series.Mode.PAY and not job.sword:
			_draw_gold(dt, job)
	for part: Part in _parts:
		part.finish()


func _draw_gold(dt: float, job: Objective) -> void:
	var at := job.cash
	var size := 1.0
	var level := 0.0 if _arena.down > 0.0 else PI
	var holder := job.carrier
	var gold := job.gold
	var flying := gold != null and gold.hot
	if holder:
		var back := 1.0 - pow(1.0 - holder.heave, 5.0)
		var held := holder.aim * OUT
		at = holder.center() + held.lerp(Vector2(0, -OVER * holder.down) - holder.aim * BEHIND, back)
		# Its top stays up.
		_turn = holder.aim.angle() + (PI if holder.aim.x * holder.down < 0.0 else 0.0)
		size += SWELL * maxf(0.0, 1.0 - job.held / POP)
	elif gold and not gold.home:
		if gold.grounded:
			_turn = rotate_toward(_turn, level, SETTLE * dt)
		elif not _flat.still:
			_turn += TUMBLE * dt * (signf(gold.velocity.x) if gold.velocity.x else 1.0)
		size = clampf((Objective.Gold.LIFE - gold._age) / FADE, 0.0, 1.0)
	else:
		_turn = level
		if not _flat.still:
			at.y += DRIFT * sin(_clock * SWAY)
	if flying:
		_thrower = gold.thrower.id
		var last := _tail[_tail.size() - 1] if _tail else at
		_tail.append(last + _arena.delta(_arena.wrap_point(last), at))
	elif _tail:
		_tail.remove_at(0)
	if _tail.size() > TAIL:
		_tail.remove_at(0)
	_draw_tail()
	var ready := holder != null and holder.heave >= 1.0
	var owner_id := _thrower if flying else holder.id if holder and holder.heave > 0.0 else -1
	_put(at, size, flying or ready, owner_id)


func _draw_tail() -> void:
	if _tail.size() < 2:
		return
	var tint := Color(Look.CREW[_thrower][0], 0)
	var box := Rect2(_tail[0], Vector2.ZERO)
	for point: Vector2 in _tail:
		box = box.expand(point)
	for shift: Vector2 in _shifts(box.grow(WIDE.x)):
		for i: int in _tail.size() - 1:
			var wide := lerpf(WIDE.y, WIDE.x, float(i + 1) / TAIL)
			var from := _tail[i] + shift
			var to := _tail[i + 1] + shift
			_bar(from, to, wide + 2.0 * RIM, FRONT - 0.2, Color(Look.INK, 0))
			_bar(from, to, wide, FRONT - 0.15, tint)
			_bar(from, to, wide * CORE, FRONT - 0.1, Color(Look.HOT, 0))


# White-hot if it can hurt, and with a rim in the colour of whoever throws it.
func _put(at: Vector2, grown: float, hot: bool, owner_id: int) -> void:
	var size := maxf(0.02, grown * _shrink(FRONT))
	var form := Basis(Vector3.BACK, -_turn) * Basis.from_scale(Vector3(size, size, 0.1 * size))
	for shift: Vector2 in _shifts(Rect2(at, Vector2.ZERO).grow(24)):
		var spot := at + shift
		if owner_id >= 0:
			_rim_backs.put(Transform3D(form, _spot(spot, FRONT)), Color(Look.INK, 0))
			_rims.put(Transform3D(form, _spot(spot, FRONT + 0.05)), Color(Look.CREW[owner_id][0], 0))
		else:
			_backs.put(Transform3D(form, _spot(spot, FRONT)), Color(Look.INK, 0))
		(_hot if hot else _ingots).put(Transform3D(form, _spot(spot, FRONT + 0.1)), Color(1, 1, 1, 0))
