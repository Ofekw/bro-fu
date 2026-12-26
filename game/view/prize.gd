## The prize up on its rope: a target with the sign of what's inside in its heart, held up by a bird that brings it in
## from deep in the canyon. When it's full it lights up and the bird unfolds its crest. Every hit costs the outermost
## ring and the feather of the same colour. The last one sends the heart up, and it comes down on a parachute in all
## of those colours, for whoever catches it.
extends "res://game/view/air.gd"

const Icon = preload("res://game/ui/icons.gd")
const Pinata = preload("res://game/pinata.gd")
const Powers = preload("res://game/powers.gd")
const Rounds = preload("res://game/view/shot_models.gd")

# Where in the canyon a bird may start: how far to the side and up, and how deep.
const WAYS: Array[Vector3] = [
	Vector3(15, 9, -70), Vector3(-15, 9, -70), Vector3(28, 5, -70), Vector3(-28, 5, -70), Vector3(0, 15, -70),
]
# How many seconds one needs to leave again.
const LEAVE := 1.1
# How tall the sign on the heart is, how big that heart is, and how much bigger it gets once it's loose.
const SIGN := 21.0
const HEART := 16.0
const LOOSE := 1.35
# How far the light round it reaches then, and its rays.
const GLOW := 62.0
const RAY := 22.0
# How far what isn't lit yet has sunk into the dark, like everything else that's asleep.
const DIM := 0.62
# How far up a bird its crest starts, and how far each of the feathers leans over once it's open.
const CROWN := 31.0
const CREST := [0.0, 0.66, -0.66]
# A bird takes only half of its light from the sky, so that it shows at night.
const PLUMAGE := Color(1, 1, 1, 0.5)

var _rings := _part(Models.disc(1.0), 32)
var _gores: Array[Part] = [_part(Models.gore(0), 4), _part(Models.gore(1), 4), _part(Models.gore(2), 4)]
var _canopies := _part(Models.canopy(), 4)
var _feathers := _part(Models.feather(), 32)
var _signs := _part(Models.emblem("0", SIGN), 4)
var _hearts := _part(Models.disc(HEART), 4)
var _heart_backs := _part(Models.disc(HEART + 3.0), 4)
var _shards := _part(Models.shard(), 32)
var _glows := Part.new(Rounds.disc(), 4, Look.glow())
var _birds := _part(Models.bird(), 8)
var _wings := _part(Models.wing(), 16)
var _eyes := _part(Models.disc(4.0), 48)

var _flock: Array[Bird] = []
# The way the last one came.
var _way := WAYS[1]
var _letter := ""
var _clock := 0.0
# How long a loose one has been there for the taking, and how far its parachute has come down after it landed.
var _open := 0.0
var _slack := 0.0


# A bird on its way to a hook, or off again.
class Bird:
	var cargo: Pinata
	var hook: Vector2
	# Where in the canyon it comes from and goes back to.
	var way: Vector3
	# 0 deep in the canyon, 1 at the hook.
	var near := 0.0
	var beat := 0.0
	# How long what it carries has been lit.
	var lit := 0.0
	# How many feathers it has left, and how long ago it lost one.
	var crest: int
	var shock := 9.0

	func _init(prize: Pinata, from: Vector3) -> void:
		cargo = prize
		hook = prize.hook
		way = from
		crest = prize.bands
		# One that's hung up again is there at once, so its bird is too, almost.
		near = 0.6 if prize.size >= 1.0 else 0.0


func _init() -> void:
	_parts.append(_glows)
	add_child(_glows)


func show_match(flat: Overlay) -> void:
	super(flat)
	_flock.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_clock += dt
		var up := _series.pinata if not _series.arena.turn else null
		_arena = _series.arena
		if up and not up.loose and (not _flock or _flock[-1].cargo != up):
			_way = _clearest(up.hook)
			_flock.append(Bird.new(up, _way))
		for i: int in range(_flock.size() - 1, -1, -1):
			if not _fly(_flock[i], _flock[i].cargo == up and not up.loose, dt):
				_flock.remove_at(i)
		if up and up.loose:
			_draw_loose(up, dt)
		else:
			_open = 0.0
			_slack = 0.0
	for part: Part in _parts:
		part.finish()


# Moves a bird along and draws it. False when it's gone.
func _fly(bird: Bird, stays: bool, dt: float) -> bool:
	bird.shock = bird.shock + dt if bird.crest <= bird.cargo.bands else 0.0
	bird.crest = bird.cargo.bands
	if stays:
		# It comes in no faster than its load fills up, and then sits where that hangs.
		bird.near = move_toward(bird.near, bird.cargo.size, dt * 2.5)
		bird.hook = bird.cargo.hook
		bird.lit = bird.lit + dt if bird.cargo.hanging() else 0.0
	else:
		bird.near -= dt / LEAVE
		if bird.near <= 0.0:
			return false
	bird.beat += dt * (11.0 + 12.0 * absf(bird.cargo.angle) if stays else 24.0)
	var away := _away(bird.way, bird.near)
	# From far off, the next lap of the map would show too.
	var shifts: Array[Vector2] = [_arena.nearest(bird.hook) - bird.hook]
	if bird.near >= 1.0:
		shifts = _shifts(Rect2(bird.hook, Vector2.ZERO).expand(bird.hook + Vector2(0, bird.cargo.length)).grow(70))
	for shift: Vector2 in shifts:
		var root := _spot(bird.hook + shift, DEPTH) + away
		# It hops at every hit.
		var hop := 9.0 * sin(PI * minf(bird.shock / 0.3, 1.0))
		var feet := root + Vector3(0, hop - (0.0 if _flat.still else cos(bird.beat) * 1.5), 0) / UNIT
		_draw_bird(feet, bird)
		if stays:
			_draw_cargo(root, feet, bird)
	return true


# How far a bird on this way still is from its hook.
func _away(way: Vector3, near: float) -> Vector3:
	return way * (1.0 - pow(near, 0.8))


# The way in with the least rock in front of it. When two are as good, it isn't the last one again.
func _clearest(hook: Vector2) -> Vector3:
	var root := _spot(_arena.nearest(hook), DEPTH)
	var best := _way
	var least := INF
	for way: Vector3 in WAYS:
		var hidden := 0.5 if way == _way else 0.0
		for i: int in range(2, 10):
			# Where it shows on the plane of the fight.
			var at := root + _away(way, i * 0.1)
			var seen := _eye.lerp(at, _eye.z / (_eye.z - at.z))
			hidden += float(_arena.ground.hits(Rect2(seen.x * UNIT, -seen.y * UNIT, 0, 0).grow(12)))
		if hidden < least:
			least = hidden
			best = way
	return best


func _draw_bird(feet: Vector3, bird: Bird) -> void:
	_birds.put(Transform3D(Basis.IDENTITY, feet), PLUMAGE)
	var flap := 0.15 if _flat.still else sin(bird.beat) * 0.65 + 0.15
	# Its eyes follow whoever is closest, and pop when it gets a fright.
	var pop := 1.0 + 0.7 * exp(-6.0 * bird.shock)
	var glance := _glance(bird.hook) * 1.6
	for side: float in [1.0, -1.0]:
		var form := Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.BACK, flap)
		_wings.put(Transform3D(form, feet + Vector3(6.0 * side, 12, -1) / UNIT), PLUMAGE)
		var eye := feet + Vector3(4.6 * side, 28, 8) / UNIT
		_eyes.put(Transform3D(Basis.from_scale(Vector3.ONE * pop * 1.3), eye - Vector3(0, 0, 0.05)), Color(Look.INK, 0))
		_eyes.put(Transform3D(Basis.from_scale(Vector3.ONE * pop), eye), Color(Look.PAPER, 0))
		var pupil := eye + Vector3(glance.x, -glance.y, 3.0 * pop) / UNIT
		_eyes.put(Transform3D(Basis.from_scale(Vector3.ONE * 0.45), pupil), Color(Look.INK, 0))
	# Folded up until there's something to hit.
	var open := 1.0 - exp(-8.0 * bird.lit) * cos(14.0 * bird.lit)
	var jolt := 0.5 * exp(-6.0 * bird.shock) * sin(24.0 * bird.shock)
	for k: int in bird.crest:
		var form := Basis(Vector3.BACK, CREST[k] * lerpf(0.3, 1.0, open) + jolt) * lerpf(0.45, 1.0, open)
		var root := feet + Vector3(0, CROWN, -2) / UNIT
		_feathers.put(Transform3D(form, root), _shine(k, bird.lit > 0.0))
		_feathers.put(Transform3D(form * Basis.from_scale(Vector3(1.5, 1.09, 1)), root - Vector3(0, 0, 0.1)), Color(Look.INK, 0))


# Which way to look to see whoever is closest to this point.
func _glance(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for body: Fighter in _series.fighters:
		var way := _arena.delta(from, body.center())
		if body.hp > 0 and way.length_squared() < best.length_squared():
			best = way
	return best.normalized() if best.is_finite() else Vector2.ZERO


# The colour of a ring and of its feather.
func _shine(k: int, lit: bool) -> Color:
	return Color(Models.BANDS[k] if lit else Models.BANDS[k].lerp(Look.INK, DIM), 0)


func _draw_cargo(root: Vector3, feet: Vector3, bird: Bird) -> void:
	var cargo := bird.cargo
	var lit := bird.lit > 0.0
	var swing := Basis(Vector3.BACK, cargo.angle)
	var middle := root - swing.y * cargo.length / UNIT
	# It jumps when it lights up.
	var size := 1.0 + (0.45 * exp(-9.0 * bird.lit) if lit else 0.0)
	var form := swing * size
	if cargo.length > 0.0:
		var rope := swing * Basis.from_scale(Vector3(2.5, cargo.length + (feet.y - root.y) * UNIT, 1))
		_bars.put(Transform3D(rope, (feet + middle) * 0.5 - Vector3(0, 0, 0.4)), Look.PAPER)
	_draw_heart(form, middle, cargo.prize, lit)
	for k: int in cargo.bands:
		var edge := Pinata.RADIUS + Pinata.RING * (k + 1)
		var back := middle - Vector3(0, 0, 3.0 * k + 3.0) / UNIT
		_rings.put(Transform3D(form * Basis.from_scale(Vector3(edge, edge, 1)), back), _shine(k, lit))
		edge += 1.5
		back.z -= 1.5 / UNIT
		_rings.put(Transform3D(form * Basis.from_scale(Vector3(edge, edge, 1)), back), Color(Look.INK, 0))


# Dark with a bright sign until it's ready, then the other way round.
func _draw_heart(form: Basis, middle: Vector3, prize: Arena.Pickup, lit: bool) -> void:
	_set_sign(prize)
	var tint := _tint(prize)
	_heart_backs.put(Transform3D(form, middle), Color(Look.INK if lit else tint.lerp(Look.INK, 0.4), 0))
	_hearts.put(Transform3D(form, middle + Vector3(0, 0, 3) / UNIT), Color(tint if lit else Look.INK, 0))
	_signs.put(Transform3D(form, middle + Vector3(0, 0, 6) / UNIT), Color(Look.INK if lit else tint, 0))


# What was inside. It goes up as dark as it was before it was ready, so nobody thinks they can take it yet. At the
# top its parachute opens and it lights up and grows, in front of turning rays: now it's there for anyone.
func _draw_loose(prize: Pinata, dt: float) -> void:
	_open = _open + dt if prize.catchable() else 0.0
	_slack = move_toward(_slack, float(prize.grounded), dt / 0.2)
	var tint := _tint(prize.prize)
	var open := 1.0 - exp(-12.0 * _open) * cos(16.0 * _open)
	var sway := 0.0 if _flat.still or prize.grounded else 0.16 * sin(_clock * 3.2)
	var form := Basis(Vector3.BACK, sway) * lerpf(1.0, LOOSE, open)
	for shift: Vector2 in _shifts(Rect2(prize.pos, Vector2.ZERO).grow(75)):
		var middle := _spot(prize.pos + shift, DEPTH)
		_draw_heart(form, middle, prize.prize, _open > 0.0)
		if not _open:
			continue
		_glows.put(Transform3D(Basis.from_scale(Vector3.ONE * GLOW * open / UNIT), middle - Vector3(0, 0, 0.16)), tint)
		if _slack < 1.0:
			_draw_chute(prize.pos + shift, sway + (0.0 if prize.down > 0.0 else PI), Vector2(open * (1.0 + 0.4 * _slack), open * (1.0 - _slack)))
		for i: int in 8:
			var way := Basis(Vector3.BACK, TAU * i / 8 + (0.0 if _flat.still else _clock * 1.2))
			# The long ones and the short ones take turns.
			var long := 0.85 if _flat.still else 0.85 + 0.25 * sin(_clock * 9.0 + PI * i)
			var ray := way * Basis.from_scale(Vector3(1.1, long * open, 0.3))
			_shards.put(Transform3D(ray, middle + way.y * RAY / UNIT - Vector3(0, 0, 0.15)), Color(tint.lerp(Look.HOT, 0.4), 0))


# A parachute over something here, leaning this far to the left.
func _draw_chute(at: Vector2, lean: float, size: Vector2) -> void:
	var turn := Basis(Vector3.BACK, lean)
	var over := Vector2(turn.y.x, -turn.y.y)
	var side := Vector2(turn.x.x, -turn.x.y)
	var hem := at + over * 32.0
	var form := turn * Basis.from_scale(Vector3(size.x, maxf(size.y, 0.05), 1))
	for reach: float in [-1.0, 1.0]:
		_bar(at + over * 15.0 + side * 12.0 * reach, hem + side * 25.0 * size.x * reach, 2.0, DEPTH - 0.12, Color(Look.PAPER, 0))
	_canopies.put(Transform3D(form, _spot(hem, DEPTH - 0.1)), Color(Look.INK, 0))
	for k: int in _gores.size():
		_gores[k].put(Transform3D(form, _spot(hem, DEPTH - 0.05)), Color(Models.BANDS[k], 0))


# The colour of the sign, as it is everywhere else.
func _tint(prize: Arena.Pickup) -> Color:
	if prize.world:
		return Look.NEON_PINK
	return Look.POWER[Powers.family(prize.power)] if prize.power else Look.PAPER


func _set_sign(prize: Arena.Pickup) -> void:
	var letter: String = Icon.world(prize.world) if prize.world else Icon.POWERS[Powers.family(prize.power)]
	if letter == _letter or not letter:
		return
	_letter = letter
	_signs.multimesh.mesh = Models.emblem(letter, SIGN)
