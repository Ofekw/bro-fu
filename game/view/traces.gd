## What's over in a moment: the way the gun of the opening demonstration shoots, the way the shot that knocked
## someone out came, the way a punch or a dive is about to go, and a mark of its own for a shot that was dodged
## or wasted. Two of them may cover someone in the fight: the way of thrown gold, so they can see that it's meant for
## them, and where a shot from right beside them came from, which would be hidden otherwise.
extends "res://game/view/air.gd"

const Beam = preload("res://game/view/beam.gd")
const Blast = preload("res://game/blast.gd")
const Cast = preload("res://game/cast.gd")
const Fall = preload("res://game/view/fall.gd")
const Gold = preload("res://game/view/gold.gd")
const Grave = preload("res://game/grave.gd")
const Icon = preload("res://game/ui/icons.gd")
const Powers = preload("res://game/powers.gd")
const Prize = preload("res://game/view/prize.gd")
const Rally = preload("res://game/view/rally.gd")
const Rescue = preload("res://game/view/rescue.gd")
const Rules = preload("res://game/rules.gd")

# How long the trails of a demonstration take to clear out, just before everyone can shoot.
const VANISH := 0.2
# No more knockouts than this show at once where they came from.
const SHOWN := 2
# How wide the line of that arrow is, and the dark rim round it.
const LINE := 4.0
const RIM := 2.5
# How near it hangs when a blast has done it: in front of its fire and smoke, and still behind everyone.
const OVER_FIRE := 0.81
# From less far away than this, the two of them would cover most of it, so it hangs in front of everyone.
const CLOSE := 120.0
# A disc comes home the way it went, so each way keeps this far to one side.
const LANE := 5.0
# The way of a punch: where it starts and ends, counted from the middle of whoever is about to do it, how wide its
# line is and how tall the fist at its end is. It ends where a punch still hits.
const PUNCH := Vector2(34, 116)
const THICK := 9.0
const FIST := 22.0
# The arrow for thrown gold goes this far. The gold itself flies on for longer.
const THROW := 170.0
# How near that hangs, which is in front of everyone. A punch hangs right behind them, so nobody loses sight of who's in it.
const FRONT := 5.5
const BEHIND := 1.1
# The way a zombie is about to leap: how far apart the dots along it are, how many there can be, and how big the first
# and the last are.
const STEP := 26.0
const DOTS := 20
const DOT := Vector2(4.5, 3.0)
# Half the size of the plate on the floor where a dive will end, which is as wide as the boots hit, and how much its
# bright edge and the dark one round that add. It takes this long to fill up.
const PLATE := Vector2(24, 6)
const EDGE := Vector2(4, 2)
const DARK := Vector2(6.5, 4)
const FILL := 0.4
# How wide the line down to it is, and how near it comes to the feet.
const DROP := 10.0
const NEAR := 28.0
# With no floor in sight there's no plate, and the line only shows where the boots get in this time. The last bit of
# it, this long, runs out to a point.
const SOON := 0.3
const TAPER := 110.0
# How tall the boot is that comes down beside the line, how far away, and how thick its arm is.
const BOOT := 28.0
const BESIDE := PLATE.x + DARK.x + RIM + BOOT * 0.5
const ARM := 5.0

var _splinters := _part(Models.splinter(), 128)
var _plates := _part(Models.disc(1.0), 256)
var _cells := _part(Models.cell(), 8)
var _darts := _part(Models.dart(), 768)
var _tips := _part(Models.tip(), 16)
var _tip_backs := _part(Models.tip(3.0), 16)
var _fists := _part(Models.emblem(Icon.FIST, FIST), 16)
var _fist_backs := _part(Models.emblem(Icon.FIST, FIST, 3.0), 16)
var _boots := _part(Models.emblem(Icon.BOOT, BOOT), 16)
var _boot_backs := _part(Models.emblem(Icon.BOOT, BOOT, 3.0), 16)
var _tapers := _part(Models.taper(), 16)
# On which side of the line each diver's boot comes down, or 0 for anyone who isn't diving.
var _sides: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _prize := Prize.new()
var _rescue := Rescue.new()
var _beam := Beam.new()
var _rally := Rally.new()
var _gold := Gold.new()

# The way each shot has come so far. Those of a demonstration stay until they've faded.
var _trails: Dictionary[Cast.Pulse, Trail] = {}
var _blames: Array[Blame] = []
var _bits: Array[Bit] = []
var _dice := RandomNumberGenerator.new()


# The way a shot went. It runs on past the edges of the map. A demonstration shows it as darts in the colour of
# whoever fired. Each goes again soon after the shot has passed, so nobody's way gets lost under another.
class Trail:
	const GAP := 17.0
	# How high a hop goes for its length.
	const HUMP := 0.3
	# How long a dart stays whole, and when it's gone.
	const WHOLE := 0.25
	const GONE := 0.5

	var tint: Color
	var age := 0.0
	var start: Vector2
	var points := PackedVector2Array()
	var ways := PackedVector2Array()
	# How old the trail was at each of them.
	var born := PackedFloat32Array()
	var box: Rect2
	var end: Vector2
	# How far the shot has to go until the next dart.
	var _left := GAP

	func _init(from: Vector2, color: Color) -> void:
		tint = Color(color, 0)
		box = Rect2(from, Vector2.ZERO)
		start = from
		end = from

	func follow(step: Vector2, lane: float) -> void:
		var long := step.length()
		if long < 0.5:
			return
		var way := step / long
		while _left <= long:
			points.append(end + way * _left + way.orthogonal() * lane)
			ways.append(way)
			born.append(age)
			_left += GAP
		_left -= long
		end += step
		box = box.expand(end)

	# A shot that skips goes over everyone between two landings, like a stone over water.
	func hop(step: Vector2) -> void:
		var rise := step.orthogonal() * HUMP
		if rise.y > 0.0:
			rise = -rise
		var count := roundi(step.length() / GAP)
		for i: int in range(1, count + 1):
			var part := float(i) / count
			points.append(end + step * part + rise * 4.0 * part * (1.0 - part))
			ways.append((step + rise * 4.0 * (1.0 - 2.0 * part)).normalized())
			born.append(age)
		box = box.expand(end + step * 0.5 + rise).expand(end + step)
		end += step


# Where a knockout came from: one thin arrow in the colour of whoever fired, all the way from the gun to who's out.
# It stands still, because anything that moves could be a shot that still counts, and it's gone before the pieces
# have landed. From then on the skull says who fired.
class Blame:
	const LIFE := 0.4
	const WHOLE := 0.25
	# How big it is beside the line and the tip a warning has.
	const SIZE := 0.5
	# A shot can stray this far without a bend in the line, so a weave or a hop doesn't show.
	const SLACK := 26.0
	# How far from the middle of whoever is out its tip stands, and how much farther right above them, where
	# their skull hangs.
	const OUT := 30.0
	const OVER := 40.0
	const HEAD := 10.0
	const LEAST := 60.0

	var tint: Color
	var line: PackedVector2Array
	var way: Vector2
	var tip: Vector2
	var box: Rect2
	# How near it hangs.
	var front: float
	var age := 0.0

	func _init(trail: Trail, at: Vector2, near: float) -> void:
		tint = trail.tint
		front = near
		var points := PackedVector2Array([trail.start])
		points.append_array(trail.points)
		points.append(at)
		line = _bends(points, 0, points.size() - 1)
		# The head needs a straight stretch.
		while line.size() > 1 and line[-1].distance_to(at) < OUT + HEAD + 10.0:
			line.remove_at(line.size() - 1)
		way = (at - line[-1]).normalized()
		if not way:
			way = Vector2.RIGHT
		var above := maxf(0.0, way.y)
		var out := OUT + OVER * above * above
		tip = at - way * out
		if line.size() == 1 and line[0].distance_to(at) < out + LEAST:
			line[0] = tip - way * LEAST
		line.append(tip - way * HEAD)
		box = Rect2(tip, Vector2.ZERO)
		for point: Vector2 in line:
			box = box.expand(point)

	# The start of a stretch, and every bend up to its end.
	func _bends(points: PackedVector2Array, first: int, last: int) -> PackedVector2Array:
		var bend := -1
		var most := SLACK
		for i: int in range(first + 1, last):
			var off := points[i].distance_to(Geometry2D.get_closest_point_to_segment(points[i], points[first], points[last]))
			if off > most:
				most = off
				bend = i
		if bend < 0:
			return PackedVector2Array([points[first]])
		return _bends(points, first, bend) + _bends(points, bend, last)


# A scrap in the air that shrinks away. With a home, its place is measured from that fighter.
class Bit:
	var part: Part
	var pos: Vector2
	var velocity: Vector2
	var size: Vector3
	var tint: Color
	var life: float
	var home: Fighter
	var age := 0.0
	# How it's turned, and how fast it tumbles and falls. One that doesn't tumble points the way it flies.
	var turn := 0.0
	var spin := 0.0
	var weight := 0.0

	func _init(shape: Part, at: Vector2, way: Vector2, scale: Vector3, color: Color, time: float, owner: Fighter = null) -> void:
		part = shape
		pos = at
		velocity = way
		size = scale
		tint = Color(color, 0)
		life = time
		home = owner


func _ready() -> void:
	add_child(_prize)
	add_child(_rescue)
	add_child(_beam)
	add_child(_rally)
	add_child(_gold)


func show_match(flat: Overlay) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	super(flat)
	_prize.show_match(flat)
	_rescue.show_match(flat)
	_beam.show_match(flat)
	_rally.show_match(flat)
	_gold.show_match(flat)
	_clear()
	if _series:
		_series.event.connect(_event)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_follow()
		_draw_trails(dt)
		_draw_blames(dt)
		_warn()
		_draw_bits(dt)
	for part: Part in _parts:
		part.finish()
	_prize.tick(dt, eye)
	_rescue.tick(dt, eye)
	_beam.tick(dt, eye)
	_rally.tick(dt, eye)
	_gold.tick(dt, eye)


func _clear() -> void:
	_trails.clear()
	_blames.clear()
	_bits.clear()
	_beam.clear()
	_rally.clear()
	_gold.clear()
	_dice.seed = _arena.map_seed if _arena else 1


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	at = Fall.moved(_series, kind, actor, target, at)
	match kind:
		&"map":
			_arena = _series.arena
			_clear()
		&"world" when Rules.turns(value):
			_clear()
		&"ko" when _series.cause:
			var trail := _lead(_series.cause)
			var out := trail.end + _arena.delta(_arena.wrap_point(trail.end), at)
			var near := OVER_FIRE if _series.cause is Blast else FRONT if trail.start.distance_to(out) < CLOSE else DEPTH + 0.1
			_blames.append(Blame.new(trail, out, near))
			if _blames.size() > SHOWN:
				_blames.pop_front()
		&"dodge" when _series.cause:
			_graze(_series.cause, at)
		&"miss":
			_spray(at, 3, 90.0, 0.45, _color(actor), 0.18)
		&"thud":
			_spray(at, 7, 170.0, 0.7, Look.PAPER, 0.28)
		&"stomp", &"clonk":
			_spray(at, 6, 220.0, 0.8, Look.PAPER, 0.24)
		&"clash", &"rally":
			_spray(at, 9, 320.0, 1.1, Look.PAPER, 0.26)
		&"disarm":
			_spray(Fall.seen(_series.fighters[_series.players.find(target)].sword), 4, 260.0, 0.8, Look.PAPER, 0.2)
		&"swat":
			_spray(at, 7, 240.0, 0.9, _color(target), 0.22)
		&"whack":
			_smash(_series.fighters[_series.players.find(actor)], at, value)


func _follow() -> void:
	var trails: Dictionary[Cast.Pulse, Trail] = {}
	if _series.phase == Series.Phase.READY:
		trails = _trails
	for shot: Cast.Pulse in _series.pulses:
		if shot.age >= 0.0:
			trails[shot] = _lead(shot)
	_trails = trails


# The trail of a shot, up to where it is now.
func _lead(shot: Cast.Pulse) -> Trail:
	var trail: Trail = _trails.get(shot)
	# In a fight, one that still circles its owner has just come from them.
	var circles := shot.family == Powers.Family.ORBIT and shot.tethered()
	if not trail or circles and not shot.demo:
		trail = Trail.new(shot.caster.center() if circles else shot.origin, _color(shot.caster.id))
	var step := _arena.delta(_arena.wrap_point(trail.end), shot.pos)
	if shot.family == Powers.Family.SKIP:
		trail.hop(step)
	else:
		trail.follow(step, LANE if shot.family == Powers.Family.SPIN else 0.0)
	return trail


# A shot that slips past someone leaves two streaks there.
func _graze(shot: Cast.Pulse, at: Vector2) -> void:
	var step := _arena.delta(shot.last, shot.pos)
	var way := (step if step else shot.velocity).normalized()
	for side: float in [-1.0, 1.0]:
		var start := at + (way.orthogonal() * 4.0 - way * 9.0) * side
		_bits.append(Bit.new(_splinters, start, way * 220.0, Vector3(1.7, 0.6, 0.6), Look.PAPER, 0.2))


func _spray(at: Vector2, count: int, speed: float, size: float, color: Color, life: float) -> void:
	for i: int in count:
		var way := Vector2.from_angle(TAU * (i + _dice.randf()) / count)
		_bits.append(Bit.new(_splinters, at, way * speed * _dice.randf_range(0.7, 1.3), Vector3.ONE * size, color, life))


# A hit on the piñata costs it its outermost ring, and its bird a feather of the same colour. Both go to shreds
# at once, so whatever is still whole is a hit to go. It also sends a shot home to whoever hit it. The last
# hit bursts the rest, in a shower of every colour.
func _smash(hitter: Fighter, at: Vector2, left: int) -> void:
	var from := _arena.delta(hitter.center(), at)
	var way := from.normalized()
	_bits.append(Bit.new(_cells, from, -from / 0.22, Vector3.ONE, Look.PAPER, 0.22, hitter))
	_shred(at, 16, way * 140.0, 180.0, 420.0, [Models.BANDS[left]], Series.Pinata.RADIUS + Series.Pinata.RING * (left + 1))
	_shred(_series.pinata.hook - Vector2(0, Prize.CROWN + 10), 5, Vector2(0, -60), 90.0, 160.0, [Models.BANDS[left]])
	if not left:
		_shred(at, 24, way * 120.0, 260.0, 420.0, Models.BANDS)


# Scraps of paper that fly off this way and that, then tumble down. They start this far from here.
func _shred(at: Vector2, count: int, push: Vector2, speed: float, weight: float, colors: Array, reach := 0.0) -> void:
	for i: int in count:
		var side := Vector2.from_angle(_dice.randf() * TAU)
		var way := push + side * _dice.randf_range(0.25, 1.0) * speed
		var paper := Bit.new(_bars, at + side * reach, way, Vector3(7, 5, 1), colors[i % colors.size()], _dice.randf_range(0.5, 1.0))
		paper.spin = _dice.randf_range(-14.0, 14.0)
		paper.weight = weight
		_bits.append(paper)


# The way the demonstrated gun shoots.
func _draw_trails(dt: float) -> void:
	if _series.phase != Series.Phase.READY:
		return
	var left := clampf((_series.queue_opens_at() - _series.clock) / VANISH, 0.0, 1.0)
	for trail: Trail in _trails.values():
		for shift: Vector2 in _shifts(trail.box.grow(10)):
			for i: int in trail.points.size():
				var size := left * (1.0 - smoothstep(Trail.WHOLE, Trail.GONE, trail.age - trail.born[i]))
				if size < 0.02:
					continue
				var form := Basis(Vector3.BACK, -trail.ways[i].angle()) * size
				_darts.put(Transform3D(form * 1.55, _spot(trail.points[i] + shift, DEPTH - 0.05)), Color(Look.INK, 0))
				_darts.put(Transform3D(form, _spot(trail.points[i] + shift, DEPTH)), trail.tint)
		trail.age += dt


# The arrow is thick for a blink, then it shrinks away.
func _draw_blames(dt: float) -> void:
	for i: int in range(_blames.size() - 1, -1, -1):
		var blame := _blames[i]
		var fresh := 0.0 if _flat.still else maxf(0.0, 1.0 - blame.age / 0.12)
		var left := Blame.SIZE * (1.0 - smoothstep(Blame.WHOLE, Blame.LIFE, blame.age))
		var wide := (1.0 + 1.5 * fresh) * left
		var size := maxf(0.02, (1.0 + 0.4 * fresh) * left)
		var form := Basis(Vector3.BACK, -blame.way.angle()) * size
		for shift: Vector2 in _shifts(blame.box.grow(30)):
			for k: int in blame.line.size() - 1 if wide > 0.05 else 0:
				var from := blame.line[k] + shift
				var to := blame.line[k + 1] + shift
				_bar(from, to, (LINE + 2.0 * RIM) * wide, blame.front, Color(Look.INK, 0))
				_bar(from, to, LINE * wide, blame.front + 0.03, blame.tint)
			_tip_backs.put(Transform3D(form, _spot(blame.tip + shift, blame.front)), Color(Look.INK, 0))
			_tips.put(Transform3D(form, _spot(blame.tip + shift, blame.front + 0.03)), blame.tint)
		blame.age += dt
		if blame.age >= Blame.LIFE:
			_blames.remove_at(i)


func _color(id: int) -> Color:
	return Look.CREW[id][0] if id >= 0 else Look.PAPER


# Where a punch, a dive or a zombie's leap is about to go, in the colour of whoever is about to do it. In a sword fight
# fists and boots only knock people down, so there they have to do without.
func _warn() -> void:
	if _series.rules.swords:
		return
	for body: Fighter in _series.fighters:
		if not body.diving:
			_sides[body.id] = 0.0
	for body: Fighter in _series.fighters:
		if body.diving:
			# A dive after the last knockout can't hit anyone.
			if _series.phase == Series.Phase.PLAY:
				_warn_below(body)
		elif body.windup > 0.0 and body.undead:
			_warn_leap(body, body.center(), body.pounce_way() * Fighter.POUNCE_SPEED, body.windup)
		elif body.windup > 0.0:
			_warn_ahead(body)
		elif body.heave > 0.0:
			_warn_throw(body)
		elif body.grave and body.grave.seen() and _series.phase == Series.Phase.PLAY:
			_warn_leap(body, body.grave.pos, body.grave.aim * Grave.LEAP_SPEED, body.grave.ripe())


# A fist at the end of a line, as far as the punch will get, or up to the first rock. The line fills up on the way
# there. Then the fist itself takes over.
func _warn_ahead(body: Fighter) -> void:
	var way := body.punch_way()
	var from := body.center()
	var reach := PUNCH.y * minf(1.0, _arena.ground.sweep(from, way * PUNCH.y, Vector2.ZERO).x)
	if reach < PUNCH.x + THICK:
		return
	var tint := Color(_color(body.id), 0)
	var form := Basis(Vector3.BACK, atan2(-way.x, -way.y)) * Basis.from_scale(Vector3.ONE * _shrink(BEHIND))
	# A bar sticks out half its width past both its ends.
	var line := Vector2(PUNCH.x + THICK * 0.5, reach - FIST)
	var full := lerpf(line.x, line.y, body.windup)
	for shift: Vector2 in _shifts(Rect2(from, Vector2.ZERO).expand(from + way * reach).grow(20)):
		var start := from + shift
		if line.y > line.x:
			_bar(start + way * line.x, start + way * line.y, THICK + 2.0 * RIM, BEHIND, Color(Look.INK, 0))
			_bar(start + way * line.x, start + way * full, THICK, BEHIND + 0.05, tint)
		var end := start + way * (reach - FIST * 0.5)
		_fist_backs.put(Transform3D(form, _spot(end, BEHIND + 0.1)), Color(Look.INK, 0))
		_fists.put(Transform3D(form, _spot(end, BEHIND + 0.15)), tint)


# The way the gold is about to go: an arrow that fills up until it can leave their hands.
func _warn_throw(body: Fighter) -> void:
	var from := body.center()
	var way := body.aim
	var reach := THROW * minf(1.0, _arena.ground.sweep(from, way * THROW, Vector2.ZERO).x)
	var line := Vector2(PUNCH.x + THICK * 0.5, reach - FIST)
	if line.y <= line.x:
		return
	var tint := Color(_color(body.id), 0)
	var form := Basis(Vector3.BACK, -way.angle()) * Basis.from_scale(Vector3.ONE * _shrink(FRONT))
	var full := lerpf(line.x, line.y, body.heave)
	for shift: Vector2 in _shifts(Rect2(from, Vector2.ZERO).expand(from + way * reach).grow(20)):
		var start := from + shift
		_bar(start + way * line.x, start + way * line.y, THICK + 2.0 * RIM, FRONT, Color(Look.INK, 0))
		_bar(start + way * line.x, start + way * full, THICK, FRONT + 0.05, tint)
		_tip_backs.put(Transform3D(form, _spot(start + way * reach, FRONT + 0.1)), Color(Look.INK, 0))
		_tips.put(Transform3D(form, _spot(start + way * reach, FRONT + 0.15)), tint)


# Dots along the arc of a leap, up to the first rock. They fill up one after the other, and once they all have, it can
# come any moment.
func _warn_leap(body: Fighter, from: Vector2, velocity: Vector2, ready: float) -> void:
	var tint := Color(_color(body.id), 0)
	var dots := PackedVector2Array()
	var box := Rect2(from, Vector2.ZERO)
	var at := from
	for i: int in DOTS:
		var time := STEP / velocity.length()
		var step := velocity * time + Vector2(0, 0.5 * Fighter.GRAVITY * body.down * time * time)
		if not _arena.ground.open(_arena.wrap_point(at), step):
			break
		at += step
		velocity.y += Fighter.GRAVITY * body.down * time
		dots.append(at)
		box = box.expand(at)
	for shift: Vector2 in _shifts(box.grow(10)):
		# The first one would sit on the hand.
		for i: int in range(1, dots.size()):
			var half := lerpf(DOT.x, DOT.y, float(i) / DOTS)
			_plate(dots[i] + shift, Vector2.ONE * (half + RIM), 0.05, Color(Look.INK, 0))
			_plate(dots[i] + shift, Vector2.ONE * half * (1.0 if i < ready * dots.size() else 0.5), 0.1, tint)


# A line down to a plate on the floor. The line fills up while they curl, and the plate until the boots are where
# someone's head would be. Over an open shaft there's only a short line that falls with them, even if they'd come
# round to a floor in the end.
func _warn_below(body: Fighter) -> void:
	var tint := Color(_color(body.id), 0)
	var fall := (body.landing.y - body.pos.y) * body.down
	var soon := SOON * Fighter.DIVE_SPEED
	var open := fall > soon and (body.landing.y > _arena.bottom or body.landing.y < Arena.TOP)
	var filled := 1.0 - body.hang / Fighter.CURL_TIME
	var last := fall - PLATE.y - DARK.y - DROP * 0.5
	if open:
		last = soon - TAPER
		_boot(body, tint, NEAR + BOOT * 0.5)
	else:
		var left := body.hang + maxf(0.0, fall - Fighter.HALF_HEIGHT - Fighter.BOOTS.y) / Fighter.DIVE_SPEED
		for shift: Vector2 in _shifts(Rect2(body.landing - PLATE, PLATE * 2.0).grow(10)):
			var at := body.landing + shift
			_plate(at, PLATE + DARK, 0.05, Color(Look.INK, 0))
			_plate(at, PLATE + EDGE, 0.1, tint)
			_plate(at, PLATE, 0.15, Color(Look.INK, 0))
			_plate(at, PLATE * maxf(0.0, 1.0 - left / FILL), 0.2, tint)
		_boot(body, tint, fall * filled - BOOT * 0.5)
	var from := body.landing - Vector2(0, (fall - NEAR) * body.down)
	var way := Vector2(0, (last - NEAR) * body.down)
	if last <= NEAR:
		return
	for shift: Vector2 in _shifts(Rect2(from, Vector2.ZERO).expand(from + way).grow(TAPER if open else 20.0)):
		var start := from + shift
		_bar(start, start + way, DROP + 2.0 * RIM, DEPTH + 0.05, Color(Look.INK, 0))
		_bar(start, start + way * filled, DROP, DEPTH + 0.1, tint)
		if open:
			_taper(start + way, TAPER, DROP + 2.0 * RIM, DEPTH + 0.05, Color(Look.INK, 0), body.down)
			if body.hang <= 0.0:
				_taper(start + way, TAPER * DROP / (DROP + 2.0 * RIM), DROP, DEPTH + 0.1, tint, body.down)


# Where a line up or down runs out to a point, from the end of a bar that's just as wide.
func _taper(from: Vector2, length: float, wide: float, z: float, tint: Color, down: float) -> void:
	var form := Basis(Vector3.BACK, -PI * 0.5 * down) * Basis.from_scale(Vector3(length, wide, 1) * _shrink(z))
	_tapers.put(Transform3D(form, _spot(from + Vector2(0, wide * 0.5 * down), z)), tint)


# A boot this far below their feet, held out from the line like a flag on its pole. It comes down with the curl and
# stays by the plate until they land. It's on the left, unless only the right is free.
func _boot(body: Fighter, tint: Color, below: float) -> void:
	if not _sides[body.id]:
		_sides[body.id] = 1.0 if _in_way(body, -1.0) and not _in_way(body, 1.0) else -1.0
	var pole := Vector2(body.landing.x, body.pos.y + below * body.down)
	var aside := Vector2(_sides[body.id] * BESIDE, 0)
	var form := Basis(Vector3.BACK, 0.0 if body.down > 0 else PI)
	for shift: Vector2 in _shifts(Rect2(pole, Vector2.ZERO).expand(pole + aside).grow(20)):
		var from := pole + shift
		_bar(from, from + aside, ARM + 2.0 * RIM, DEPTH + 0.05, Color(Look.INK, 0))
		_bar(from, from + aside, ARM, DEPTH + 0.1, tint)
		_boot_backs.put(Transform3D(form, _spot(from + aside, DEPTH + 0.25)), Color(Look.INK, 0))
		_boots.put(Transform3D(form, _spot(from + aside, DEPTH + 0.3)), tint)


# Whether someone else, or their own boot, is where this one would come down.
func _in_way(body: Fighter, side: float) -> bool:
	var spot := body.landing + Vector2(side * BESIDE, 0)
	var fall := absf(body.landing.y - body.pos.y)
	for other: Fighter in _series.fighters:
		if other == body or other.hp <= 0:
			continue
		var gap := _arena.delta(spot, other.center())
		if absf(gap.x) < BOOT and (other.diving or absf(gap.y) < fall):
			return true
		if absf(_arena.delta(spot, other.landing + Vector2(_sides[other.id] * BESIDE, 0)).x) < BOOT and _sides[other.id]:
			return true
	return false


func _plate(at: Vector2, half: Vector2, near: float, tint: Color) -> void:
	_plates.put(Transform3D(Basis.from_scale(Vector3(half.x, half.y, 1)), _spot(at, DEPTH + near)), tint)


func _draw_bits(dt: float) -> void:
	for i: int in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		var at := bit.pos + (bit.home.center() if bit.home else Vector2.ZERO)
		var size := bit.size * minf(1.0, 2.0 - 2.0 * bit.age / bit.life)
		var turn := bit.turn if bit.spin else -bit.velocity.angle()
		var form := Basis(Vector3.BACK, turn) * Basis.from_scale(size)
		for shift: Vector2 in _shifts(Rect2(at, Vector2.ZERO).grow(30)):
			bit.part.put(Transform3D(form, _spot(at + shift, DEPTH)), bit.tint)
		bit.turn += bit.spin * dt
		bit.velocity.y += bit.weight * dt
		bit.pos += bit.velocity * dt
		bit.age += dt
		if bit.age >= bit.life:
			_bits.remove_at(i)
