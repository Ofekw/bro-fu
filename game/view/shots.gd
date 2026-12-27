extends Node3D
## Every shot in the air: the round, its trail, the light round it, and a mark where it will land. There's the same
## light round a fist or a pair of boots that can hit, and a loose head in a leap burns like a shot.
## Shots are in front of everyone, so nothing ever covers them but whoever fired them, for as long as they're still on
## top of each other. The rest lies behind everyone: the light, the marks, and the part of a volley that hasn't left yet.

const Actors = preload("res://game/view/actors.gd")
const Blast = preload("res://game/blast.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/shot_models.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Rally = preload("res://game/rally.gd")
const Series = preload("res://game/series.gd")
const Powers = preload("res://game/powers.gd")
const Family = Powers.Family

const UNIT := 32.0
# How far in front of the fight each of the two layers lies: clear of every fighter, and just clear of
# the rock.
const AHEAD := 6.0
const BEHIND := 0.3
# How far behind whoever fired it a shot lies while it's still on top of them, and how near their middle that is.
const TUCK := 0.6
const CLEAR := 30.0
# How much of their depth shapes keep. Without most of it they'd come apart at the edges of the screen.
const DEPTH := 0.1
# Shots lie this many pixels apart, so that two in one place don't flicker. Their trails lie behind them all, and the
# fronts of waves and the rings of bursts further still, so that a shot flying across one can still be followed.
const LANE := 0.4
const LANES := 16
const TRAIL := -32.0
const WAVE := -44.0
# How many ticks of flight a trail shows, how long it is at the very least, and how wide it is for each family.
const TICKS := 10
const LEAST := 52.0
const TRAILS := [0.85, 1.15, 0.8, 1.4, 0.0, 0.9, 1.1, 1.05, 0.9]
# How much wider it is on a shot that's just leaving, and for how many seconds.
const BLAZE := 0.7
const BLAZES := 0.12
const GLOW := 34.0
# The same two for one that was sent back, and how much smaller it is while it still has the longest to hang.
const BALL_TRAIL := 1.5
const BALL_GLOW := 46.0
const SMALL := 0.5
# How long the flame at the barrel lasts, and how far behind the shots it lies: past everything that can hit.
const FLASH := 0.1
const FLARE := -56.0
# How far the light of a fist or a pair of boots reaches.
const BLOW := 46.0
# How many ticks of its leap the tail of a head shows, how far behind its front that lies so that the two become one
# shape, how far its light reaches and how far the front can turn in a tick.
const LEAP := 11
const SEAM := -1.9
const LEAP_GLOW := 58.0
const TIP_OVER := 0.35
# How long it burns where a head has bowled someone over, and how far that lights up.
const CRASH := 0.12
const CRASH_LIT := 92.0
# How long the floor burns once a pair of boots has hit it, and how far that lights up.
const SPARK := 0.08
const LIT := 66.0
# When Late Fee goes off, and how large it is by then.
const LATE := 0.76
const LATE_REACH := 71.0
const LATE_HEAVY := 84.0
# The most zones the shader can tell apart.
const ZONES := 24
# More of one kind than can ever be in the air, counting those drawn on both sides of the map. One too many
# wouldn't be drawn at all.
const MOST := 96
# How far from the spot Skip Ad will jump to its marks stand, and how far if someone's there.
const SKIP := 24.0
const SKIP_WIDE := 36.0
# Where the marks don't go: round a fighter and the shots counted over their head, from the middle of
# their body up.
const ROOM := Vector2(30, 44)
const RAISED := 22.0


# Where a shot has been, newest first.
class Path extends RefCounted:
	var spots := PackedVector2Array()
	var age := -INF
	var landed := -INF
	# Whose gun it is, if it's one that was thrown.
	var hero := 0
	var _returning := false
	var _falling := false

	func follow(shot: Cast.Pulse, at: Vector2, down: float) -> void:
		# Nothing moves while a hit holds the game still.
		if shot.age == age:
			return
		age = shot.age
		if shot.returning != _returning:
			_returning = shot.returning
			spots.clear()
		var falling := shot.velocity.y * down > 0
		if _falling and not falling:
			landed = age
		_falling = falling
		spots.insert(0, at)
		if spots.size() > TICKS + 1:
			spots.resize(TICKS + 1)


# A loose head in a leap: where it has been since it took off, newest first, and the way its front points.
class Leap extends RefCounted:
	var spots := PackedVector2Array()
	var angle: float


# A shot has just left from here, or a head has hit someone. The star stays behind when it flies on.
class Flash extends RefCounted:
	var at: Vector2
	var way: Vector2
	var tint: Color
	var size: float
	var start: float
	var id: int


var _front := Node3D.new()
var _back := Node3D.new()
var _parts: Array[Part] = []
var _paths: Dictionary[Cast.Pulse, Path] = {}
var _flashes: Array[Flash] = []
var _crashes: Array[Flash] = []
# What the shaders need to know of the zones of bursts and waves, and of the bursts still to come.
var _blasts := PackedVector4Array()
var _zones := PackedVector4Array()
# From the front to right behind each fighter and, last, behind the heads of those who are out.
var _tucks: Array[Transform3D] = []
# Every head that's in a leap, by whose it is.
var _leaps: Dictionary[int, Leap] = {}
# One wave for each player and way that some are flying.
var _swells: Array[Cast.Pulse] = []
# In the order of Family.
var _rounds: Array[Part] = [
	_part(Models.bolt()), _part(Models.saw()), _part(Models.horn()), _part(Models.comet()), _part(Models.arrow()),
	_part(Models.wasp()), _part(Models.frog()), _part(Models.planet()), _part(Models.clock()),
]
var _buzz := _part(Models.wasp(true))
# Every hero's own.
var _guns: Array[Part] = []
var _balls := _part(Models.ball(), 32)
var _gems := _part(Models.gem(), MOST, false, _back)
var _stars := _part(Models.flash(), 32)
var _sparks := _part(Models.spark(), 16)
var _bangs := _part(Models.crash(), 16)
var _waves := _part(Models.ring([0.0], 1.2, 24, Models.WAVE, true), MOST, true)
var _rings := _part(Models.ring([0.0]), MOST, true)
var _trails := _part(Models.trail(), MOST, true)
var _noses := _part(Models.nose(), 24)
var _tails := _part(Models.trail(Models.LEAP), 24, true)
var _glows := _part(Models.disc(), MOST * 3, false, _back, Look.glow())
var _fills := _part(Models.disc(Models.Kind.PATCH), MOST, false, _back, Look.glow())
var _marks := _part(Models.ring([0.0], PI, 64, Models.WARNING), MOST, true, _back, Look.mark())
var _brackets := _part(Models.ring([0.0, PI], 0.56, 10), MOST, true, _back, Look.mark())


func _init() -> void:
	add_child(_front)
	add_child(_back)
	# After the patches that calm the rock behind a shot, and before the flat picture with the rubble.
	Look.glow().render_priority = 2
	_glows.sorting_offset = -500
	_fills.sorting_offset = -501
	for ink: ShaderMaterial in [Look.shot(), Look.mark()]:
		ink.set_shader_parameter(&"depth", DEPTH)
	for hero: int in Family.size():
		_guns.append(_part(Models.gun(hero), 8, true))


func _part(shape: ArrayMesh, most := MOST, custom := false, home := _front, ink := Look.shot()) -> Part:
	var made := Part.new(shape, most, ink, custom)
	home.add_child(made)
	_parts.append(made)
	return made


# Call it once the camera has moved and "flat" knows how far each shot still is from the barrel.
func tick(flat: Overlay, eye: Vector3) -> void:
	_front.transform = _layer(AHEAD, eye)
	_back.transform = _layer(BEHIND, eye)
	var back := _front.transform.affine_inverse()
	_tucks.resize(Look.CREW.size() + 1)
	_tucks.fill(back * _layer(Actors.AHEAD + Look.CREW.size() * Actors.APART - TUCK, eye))
	if flat.series:
		for body: Fighter in flat.series.fighters:
			_tucks[body.id] = back * _layer(Actors.ahead(body, flat.series.fighters) - TUCK, eye)
	var paths: Dictionary[Cast.Pulse, Path] = {}
	_blasts.clear()
	_zones.clear()
	_swells.clear()
	if flat.series:
		var lane := 0
		for shot: Cast.Pulse in flat.series.pulses:
			if shot.hidden or shot.dead:
				continue
			lane = (lane + 1) % LANES
			if shot.age < 0:
				_wait(flat, shot, lane)
				continue
			if shot is Blast:
				_warn(flat, shot, lane * LANE)
				continue
			var path: Path = _paths.get(shot)
			if not path:
				path = Path.new()
				path.hero = Powers.family(shot.caster.power)
				if shot.age < 0.05 and not shot.empty_gun:
					_leave(flat, shot)
			path.follow(shot, flat.led(shot, shot.pos), flat.arena.down)
			paths[shot] = path
			_fly(flat, shot, path, lane)
		_flare(flat)
		_strike(flat)
		_leap(flat)
		_bowl(flat)
		_land(flat)
		_stay_clear(flat)
	_paths = paths
	for part: Part in _parts:
		part.finish()


# Brings a layer nearer to the eye without moving anything in it on screen.
static func _layer(ahead: float, eye: Vector3) -> Transform3D:
	var share := 1.0 - ahead / eye.z
	return Transform3D(Basis.from_scale(Vector3(share, share, share * DEPTH)), eye * (1.0 - share))


func _stay_clear(flat: Overlay) -> void:
	var boxes := PackedVector4Array()
	for body: Fighter in flat.series.fighters:
		if body.hp <= 0:
			continue
		for at: Vector2 in flat._images(body.center() - Vector2(0, RAISED * flat.arena.down), 80).slice(0, 2):
			var middle := _back.transform * (Vector3(at.x, -at.y, 0) / UNIT)
			var half := ROOM * _back.scale.x / UNIT
			boxes.append(Vector4(middle.x, middle.y, half.x, half.y))
	Look.mark().set_shader_parameter(&"kept", boxes.size())
	boxes.resize(8)
	Look.mark().set_shader_parameter(&"keep", boxes)
	for one: Array in [[Look.shot(), _blasts], [Look.mark(), _zones]]:
		var zones: PackedVector4Array = one[1]
		one[0].set_shader_parameter(&"zoned", zones.size())
		if zones:
			zones.resize(ZONES)
			one[0].set_shader_parameter(&"zones", zones)


# Lets the shaders know of a zone, so that those of one player share an outline where they overlap.
# Says no if there's one just like it already.
func _claim(zones: PackedVector4Array, layer: Node3D, at: Vector2, reach: float, id: int) -> bool:
	var middle := layer.transform * (Vector3(at.x, -at.y, 0) / UNIT)
	var zone := Vector4(middle.x, middle.y, reach * layer.scale.x / UNIT, id + 1)
	for other: Vector4 in zones:
		if (other - zone).length() < 0.12:
			return false
	if zones.size() < ZONES:
		zones.append(zone)
	return true


func _leave(flat: Overlay, shot: Cast.Pulse) -> void:
	var flash := Flash.new()
	flash.at = flat.barrel(shot)
	flash.way = shot._direction
	flash.tint = Color(Look.CREW[shot.caster.id][0], 0.5)
	flash.size = flat._round_size(shot)
	flash.start = flat.time
	flash.id = shot.caster.id
	_flashes.append(flash)


# It's there at once, and shuts to a line along the shot's way. It can't hurt anyone, so it isn't white-hot.
func _flare(flat: Overlay) -> void:
	for i: int in range(_flashes.size() - 1, -1, -1):
		var flash := _flashes[i]
		var share := (flat.time - flash.start) / FLASH
		if share < 0 or share >= 1:
			_flashes.remove_at(i)
			continue
		var turn := _facing(flash.way) * Basis.from_scale(Vector3(1.1 - 0.25 * share, 1.1 * pow(1.0 - share, 0.8), 1))
		for at: Vector2 in flat._images(flash.at, 90):
			_stars.put(_tucks[flash.id] * _at(turn, flash.size, at, FLARE - i % LANES * LANE), Color(flash.tint, 0))
			_glows.put(_at(Basis.IDENTITY, GLOW * flash.size * (1.0 - 0.5 * share), at), flash.tint)


# The light round every fist and pair of boots that can hit. They burn themselves (facet.gdshader).
func _strike(flat: Overlay) -> void:
	for body: Fighter in flat.series.fighters:
		var limb := flat.strike(body)
		if limb.is_finite():
			for at: Vector2 in flat._images(limb, 60):
				_glows.put(_at(Basis.IDENTITY, BLOW, at), Color(Look.CREW[body.id][0], 1.0))


# A loose head in a leap bowls over any rival it hits, so it burns like a shot. One that somebody kicked doesn't.
func _leap(flat: Overlay) -> void:
	for body: Fighter in flat.series.fighters:
		var head := body.head
		if not head or not head.leaping:
			_leaps.erase(body.id)
			continue
		if not _leaps.has(body.id):
			_leaps[body.id] = Leap.new()
			_leaps[body.id].angle = head.velocity.angle()
		var leap := _leaps[body.id]
		# It has gone through a door if that's too far for a tick.
		if leap.spots and flat.arena.delta(leap.spots[0], head.pos).length() > 60:
			leap.spots.clear()
		if leap.spots.is_empty() or leap.spots[0] != head.pos:
			leap.spots.insert(0, head.pos)
			if leap.spots.size() > LEAP + 1:
				leap.spots.resize(LEAP + 1)
			# At the top of a steep leap it tips over.
			leap.angle = rotate_toward(leap.angle, head.velocity.angle(), TIP_OVER)
		var tint := Color(Look.CREW[body.id][0], 1.0)
		var place := _tucks[Look.CREW.size()]
		var way := _bend(flat, leap.spots)
		var end := Vector2(way.z, -way.w)
		for at: Vector2 in flat._images(head.pos, 200):
			_noses.put(place * _at(_facing(Vector2.from_angle(leap.angle)), 1.0, at), tint)
			_glows.put(_at(Basis.IDENTITY, LEAP_GLOW, at), tint)
			if end.length() > 8:
				_tails.put(place * _at(Basis.IDENTITY, 1.0, at, SEAM), tint, Color(way.x, way.y, way.z, way.w))
				var light := _facing(end) * Basis.from_scale(Vector3(end.length() * 0.62, 40, 1))
				_glows.put(_at(light, 1.0, at + end * 0.3), Color(tint, 0.9))


# Someone's head has bowled over a rival.
func crash(flat: Overlay, id: int, rival: Fighter, at: Vector2) -> void:
	var flash := Flash.new()
	flash.at = at
	flash.way = rival.impact
	flash.tint = Color(Look.CREW[id][0], 1.0)
	flash.start = flat.time
	_crashes.append(flash)


# All of its heat goes into whoever it hit, and the head stays in front of it, so that everyone sees whose it is.
func _bowl(flat: Overlay) -> void:
	for i: int in range(_crashes.size() - 1, -1, -1):
		var flash := _crashes[i]
		var share := (flat.time - flash.start) / CRASH
		if share < 0 or share >= 1:
			_crashes.remove_at(i)
			continue
		var left := 1.0 - share * share
		for at: Vector2 in flat._images(flash.at, 100):
			_bangs.put(_tucks[Look.CREW.size()] * _at(_facing(flash.way), left, at), flash.tint)
			_glows.put(_at(Basis.IDENTITY, CRASH_LIT * left, at), flash.tint)


# A dive ends in the floor. All of its heat goes into that at once, right where the boots are and no wider, and then
# there's only what it broke (blows.gd).
func _land(flat: Overlay) -> void:
	# Nobody dives while the canyon lies on its back. Whoever is down on one knee there has fallen into a pit.
	if flat.arena.tilt > 0.0:
		return
	for body: Fighter in flat.series.fighters:
		var left := 1.0 - (Fighter.KNEE_TIME - body.knee) / SPARK
		if body.hp <= 0 or body.knee <= 0 or left <= 0:
			continue
		var turn := _facing(Vector2(0, -body.down)) * Basis.from_scale(Vector3(left, 0.75 + 0.25 * left, 1))
		for at: Vector2 in flat._images(body.pos - Vector2(0, 2 * body.down), 90):
			_sparks.put(_at(turn, 1, at), Color(Look.CREW[body.id][0], 1.0))
			_glows.put(_at(Basis.IDENTITY, LIT * (0.5 + 0.5 * left), at), Color(Look.CREW[body.id][0], left))


# One of a volley that hasn't left yet, or one that was sent back and swells until it's off.
func _wait(flat: Overlay, shot: Cast.Pulse, lane: int) -> void:
	var tint := Color(Look.CREW[shot.caster.id][0], 0)
	var part := _gems
	var size := flat._round_size(shot)
	var ball := shot as Rally
	if ball:
		part = _balls
		size *= lerpf(1.0, SMALL, clampf(-ball.age / Rally.NOTICE, 0, 1))
		# Until it's off it's in the colour of whoever sent it. That shows whose shot it was, and keeps it apart from
		# the hands that hold it.
		if ball.target:
			tint = Color(Look.CREW[ball.target.id][0], 0)
	for at: Vector2 in flat._images(shot.pos, 24):
		part.put(_at(Basis(Vector3.UP, shot.age * 9), size, at, lane * LANE), tint)


func _fly(flat: Overlay, shot: Cast.Pulse, path: Path, lane: int) -> void:
	# All but a thrown gun burn. One of Late Fee's can't hit until it goes off, but then it does.
	var burns := not shot.empty_gun
	var tint := Color(Look.CREW[shot.caster.id][0], 1.0 if burns else 0.0)
	var size := flat._round_size(shot)
	var lift := lane * LANE
	var spot := path.spots[0]
	if shot.burst:
		_burst(flat, shot, tint, lift)
		return
	_mark(flat, shot, tint, size, lift)
	var part := _rounds[shot.family]
	var turn := Basis.IDENTITY
	var trail: float = TRAILS[shot.family]
	var glow := GLOW
	match shot.family:
		_ when shot.empty_gun:
			part = _guns[path.hero]
			turn = Basis(Vector3.BACK, shot.age * -14.0 * signf(shot.velocity.x))
		_ when shot is Rally:
			part = _balls
			turn = Basis(Vector3.UP, shot.age * 9)
			trail = BALL_TRAIL
			glow = BALL_GLOW
		Family.TEMP:
			turn = _facing(shot.velocity) * Basis(Vector3.RIGHT, shot.age * 16)
		Family.SPIN:
			# Any faster and its teeth would seem to stand still.
			turn = Basis(Vector3.BACK, shot.age * (15.0 if shot.returning else -15.0))
		Family.HYPE:
			turn = _facing(shot.velocity) * Basis.from_scale(Vector3.ONE * (1.0 + 0.1 * sin(shot.age * 40)))
			_wave(flat, shot, spot, tint, lift)
		Family.COMET:
			turn = Basis(Vector3(0.42, 0.5, -0.76).normalized(), shot.age * 9)
		Family.SKIP:
			turn = _facing(shot.velocity)
		Family.BUZZ:
			turn = _facing(shot._direction)
			part = _buzz if int(shot.age * 20) % 2 else part
		Family.CASH:
			turn = Basis(Vector3.BACK, clampf(shot.velocity.x / 690.0, -1, 1) * flat.arena.down * -0.6 + (0.0 if flat.arena.down > 0 else PI))
			var squash := maxf(0.0, 1.0 - (shot.age - path.landed) / 0.1)
			turn *= Basis.from_scale(Vector3(1.0 + 0.3 * squash, 1.0 - 0.35 * squash, 1))
		Family.ORBIT:
			turn = Basis(Vector3.BACK, shot.age * -7)
		Family.LAG:
			# It swells just before it goes off.
			turn = Basis(Vector3.BACK, -TAU * minf(1.0, shot.age / LATE)).scaled(Vector3.ONE * (1.0 + 0.3 * smoothstep(LATE - 0.2, LATE, shot.age)))
	var wide := trail * size * (1.0 + BLAZE * maxf(0.0, 1.0 - shot.age / BLAZES))
	var way := _way_back(flat, shot, path)
	var end := Vector2(way.z, -way.w)
	# From the shot to whoever fired it. Nobody should vanish in their own fire.
	var home := flat.arena.delta(spot, shot.caster.center())
	var place := _tucks[shot.caster.id] if home.length() < CLEAR + 14 * size else Transform3D.IDENTITY
	var gap := home.distance_to(Geometry2D.get_closest_point_to_segment(home, Vector2.ZERO, end))
	var past := _tucks[shot.caster.id] if gap < CLEAR else Transform3D.IDENTITY
	for at: Vector2 in flat._images(spot, 170):
		# A gun has colours of its own.
		part.put(place * _at(turn, size, at, lift), Color(Color.WHITE, 0) if shot.empty_gun else tint, tint)
		if burns:
			_glows.put(_at(Basis.IDENTITY, glow * size, at), tint)
		if wide and end.length() > 8:
			_trails.put(past * _at(Basis.IDENTITY, wide, at, TRAIL - lift), tint, Color(way.x, way.y, way.z, way.w) / wide)
			if burns:
				# The light keeps close to the white part.
				var light := _facing(end) * Basis.from_scale(Vector3(end.length() * 0.62, 20 * wide, 1))
				_glows.put(_at(light, 1.0, at + end * 0.3), Color(tint, 0.9))


# Where a shot was halfway along its trail and at the end, from where it is now and with y up.
func _way_back(flat: Overlay, shot: Cast.Pulse, path: Path) -> Vector4:
	var way := _bend(flat, path.spots)
	# One that has only just left hasn't come far, but it has to show at once which way it's off to. Orbit's go
	# round their owner first.
	if path.spots.size() <= TICKS and (shot.empty_gun or shot.family != Family.ORBIT):
		var rest := shot.velocity.normalized() * maxf(0.0, LEAST - Vector2(way.z, way.w).length())
		way -= Vector4(rest.x * 0.5, rest.y * -0.5, rest.x, -rest.y)
	return way


# The same for anything that has been in these places, newest first.
func _bend(flat: Overlay, spots: PackedVector2Array) -> Vector4:
	var last := spots.size() - 1
	var end := flat.arena.delta(spots[0], spots[last])
	var halfway := (flat.arena.delta(spots[0], spots[last / 2]) + flat.arena.delta(spots[0], spots[(last + 1) / 2])) * 0.5
	return Vector4(halfway.x, -halfway.y, end.x, -end.y)


# The front of a wave, as far out as it hits. Those of one player that fly the same way make up a single
# front, with a bulge for each.
func _wave(flat: Overlay, shot: Cast.Pulse, spot: Vector2, tint: Color, lift: float) -> void:
	var swell := 0
	while swell < _swells.size() and (_swells[swell].caster != shot.caster or _swells[swell].velocity.dot(shot.velocity) < 0):
		swell += 1
	if swell == _swells.size():
		_swells.append(shot)
	# Bursts go by their owner's number.
	var id := flat.series.fighters.size() + swell
	var reach := shot.radius - 2.0
	var thick := remap(shot.radius, 14, 42, 0.5, 0.8)
	for at: Vector2 in flat._images(spot, reach + 14):
		if _claim(_blasts, _front, at, reach, id):
			_waves.put(_at(_facing(shot.velocity), 1.0, at, WAVE - lift), tint, Color(reach, thick, id + 1, 0))


# Something in the rock that burns, with the same sign as Late Fee's clock. What burns is one of the props.
func _warn(flat: Overlay, blast: Cast.Pulse, lift: float) -> void:
	var tint: Color = Look.CREW[blast.caster.id][0]
	if blast.burst:
		_burst(flat, blast, tint, lift)
		return
	_mark(flat, blast, tint, 1.0, lift)
	# There's no clock to watch, so the disc gets an edge. It goes off when that meets the ring.
	var grown := LATE_REACH * clampf(blast.age / LATE, 0.02, 1)
	for at: Vector2 in flat._images(blast.pos, LATE_REACH + 14):
		_marks.put(_at(Basis.IDENTITY, 1.0, at, lift), Color(tint, 0), Color(grown, 0.6, 0, 0))
		_fills.put(_at(Basis.IDENTITY, grown, at), Color(tint, 0.18))


# Everything inside the ring gets hit, for as long as it's there. It starts with a flash that fills it.
func _burst(flat: Overlay, shot: Cast.Pulse, tint: Color, lift: float) -> void:
	var since := shot.age - (LATE if shot.family == Family.LAG else 0.65)
	var thick := lerpf(1.5, 0.6, clampf(since / 0.2, 0, 1))
	var flash := 1.0 - smoothstep(0.0, 0.1, since)
	for at: Vector2 in flat._images(shot.pos, shot.radius + 60):
		if _claim(_blasts, _front, at, shot.radius, shot.caster.id):
			_rings.put(_at(Basis.IDENTITY, 1.0, at, WAVE - lift), tint, Color(shot.radius, thick, shot.caster.id + 1, 0))
			_fills.put(_at(Basis.IDENTITY, shot.radius, at), Color(tint.lerp(Look.HOT, flash), lerpf(0.16, 0.9, flash)))
			_glows.put(_at(Basis.IDENTITY, shot.radius * 1.25, at), Color(tint, 0.35))


# Shows where someone shouldn't be standing. It never looks like something that hits right now.
func _mark(flat: Overlay, shot: Cast.Pulse, tint: Color, size: float, lift: float) -> void:
	if shot.family != Family.LAG and shot.family != Family.SKIP:
		return
	var ahead := flat.landing(shot)
	if not ahead.is_finite():
		return
	var goal := flat.arena.wrap_point(shot.pos + ahead)
	var id := shot.caster.id
	if shot.family == Family.SKIP:
		var apart := size * (SKIP_WIDE if _taken(flat, goal) else SKIP)
		for at: Vector2 in flat._images(goal, 60):
			if _claim(_zones, _back, at, apart, id):
				_brackets.put(_at(_facing(shot.velocity), 1.0, at, lift), Color(tint, 0), Color(apart, 0.42, id + 1, 0))
		return
	# A thin line round all it will hit. It goes off when the disc that grows inside has filled it.
	var reach := LATE_HEAVY if shot.heavy else LATE_REACH
	var thick := minf(1.0, shot.age / 0.08)
	for at: Vector2 in flat._images(goal, reach + 14):
		if _claim(_zones, _back, at, reach, id):
			_marks.put(_at(Basis.IDENTITY, 1.0, at, lift), Color(tint, 0), Color(reach, thick, id + 1, 0))
			# The disc is too faint to tell the time by without an edge of its own.
			var grown := reach * clampf(shot.age / LATE, 0.02, 1)
			_marks.put(_at(Basis.IDENTITY, 1.0, at, lift), Color(tint, 0), Color(grown, 0.6, 0, 0))
			_fills.put(_at(Basis.IDENTITY, grown, at), Color(tint, 0.18))


# Whether a mark here would vanish behind someone.
func _taken(flat: Overlay, at: Vector2) -> bool:
	for body: Fighter in flat.series.fighters:
		if body.hp > 0 and flat.arena.delta(at, body.center()).length() < SKIP_WIDE:
			return true
	return false


static func _facing(way: Vector2) -> Basis:
	return Basis(Vector3.BACK, -way.angle())


# A shape this many times its size, at a point of the map.
static func _at(turn: Basis, size: float, at: Vector2, lift := 0.0) -> Transform3D:
	return Transform3D(turn.scaled(Vector3.ONE * size / UNIT), Vector3(at.x, -at.y, lift) / UNIT)
