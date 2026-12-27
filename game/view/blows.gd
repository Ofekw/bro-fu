extends Node3D
## What a blow leaves in the air: the rays of a knockout, the plates of a shield, a dash and a block, the streaks
## of a punch and a dive, the wake of a dash, the floor that a pair of boots breaks, the ribbon behind a loose head and
## the confetti when it gets home, and the sparks and dust of all the rest. Everything has the colours of whoever it's
## about and lies behind the fight, just in front of the rock. White-hot means that it hurts, so nothing here is white,
## but for the blink in which the two halves of a heart meet.

const Arena = preload("res://game/arena.gd")
const Debris = preload("res://game/debris.gd")
const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const Head = preload("res://game/head.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Shots = preload("res://game/view/shots.gd")

const AHEAD := 0.24
const RAYS := 12
# How far out from the middle of a body the plates of its guard stand, and those of a second one round it.
const RADIUS := 30.0
const OUTER := 37.0
# A shield has a few large plates. Everything else that guards has more of them, this much smaller.
const PLATES := 8
const LINKS := 10
const NARROW := 0.8
# How long a new shield takes to close, and how far out its plates come from.
const CLOSE := 0.15
const OPEN := 26.0
# How fast a shield goes round.
const SPIN := 0.9
# How long the streaks above a dive get.
const DROP := 96.0
# How long the wake of a dash is at least and at most, and how long it stays once the dash is over.
const BRIEF := 44.0
const WAKE := 92.0
const CALM := 0.14
# How far the floor opens round a hand that comes up through it.
const LID := 0.95
# How far someone gets under the floor before it leaves another ridge behind them, and how long those stay.
const STRIDE := 12.0
const SINK := 0.7
# How many ticks of its flight the ribbon behind a head goes back, and how wide it is to either side: of one that was
# knocked about, and of one in a leap.
const RIBBON := 13
const LOOSE := 6.5
const LEAP := 9.0
# The heart round someone who has just been brought back: how large it is, when its two halves meet, how long it's
# white-hot from then on and how far that shines, when it bursts and how long it takes to be gone, how far out each half
# comes from, and how far it may be from whoever is back.
const WIDE := 0.85
const MEET := 0.08
const HOT := 0.12
const SHINE := 130.0
const BURST := 0.2
const GOING := 0.08
const APART := 44.0
const NEAR := 18.0


# Something that flies off. It points the way it goes, unless it tumbles, and shrinks away.
class Piece extends RefCounted:
	var part: Part
	var at: Vector2
	# With a home, its place is counted from the middle of that fighter.
	var home: Fighter
	var velocity: Vector2
	var tint: Color
	# The same in the shade, and how much ink there is in its edge.
	var dark: Color
	var life: float
	var age := 0.0
	# How many times its size it is, along the way it flies and across.
	var size: Vector2
	# How much that grows in a second, and how much of each is gone by the end.
	var swell := 0.0
	var fade := Vector2.ONE
	# How much of its life it stays as it is before it starts to go.
	var rest := 0.0
	var drag := 0.0
	var weight := 0.0
	var turn := 0.0
	var spin := 0.0
	# How far it swings to and fro and how fast, and whether it turns over as it does, like a scrap of paper.
	var sway := 0.0
	var beat := 0.0
	var flips := false

	func _init(shape: Part, start: Vector2, speed: Vector2, large: Vector2, inks: Array[Color], lasts: float) -> void:
		part = shape
		at = start
		velocity = speed
		size = large
		tint = inks[0]
		dark = inks[1]
		life = lasts

	func pose() -> Basis:
		var t := maxf(0.0, age / life - rest) / (1.0 - rest)
		var now := (size + Vector2.ONE * swell * age) * (Vector2.ONE - fade * t * t)
		if flips:
			now.y *= maxf(0.2, absf(cos(beat * age)))
		return Shots._facing(Vector2.from_angle(turn) if spin else velocity) * Basis.from_scale(Vector3(now.x, now.y, now.y))

	func place() -> Vector2:
		return at + Vector2(sway * sin(beat * age), 0)

	# Its back is in the shade.
	func color() -> Color:
		return dark if flips and cos(beat * age) < 0.0 else tint

	func advance(dt: float) -> void:
		age += dt
		velocity = velocity * exp(-drag * dt) + Vector2(0, weight * dt)
		at += velocity * dt
		turn += spin * dt


# Someone who's back in the fight, and the teammate who brought them home. By id, because whoever comes back gets a new
# body, and only after the event.
class Reunion extends RefCounted:
	var back: int
	var mate: int
	# On which side of the one who's back that teammate is.
	var side: float
	# Whether they were caught in mid-air.
	var caught: bool
	var age := 0.0

	# Which of the two is on the left (less than 0) or the right.
	func whose(x: float) -> int:
		return mate if (x > 0.0) == (side > 0.0) else back


# The air behind a dash, from where it started to where whoever is in it has got to.
class Wake extends RefCounted:
	var from: Vector2
	var to: Vector2
	var way: Vector2
	# Seconds since the dash was over.
	var age := 0.0


var _parts: Array[Part] = []
# From the rock outwards, in pixels.
var _wakes := _part(Models.wake(), 48, -4.0)
var _ribbon := _part(Models.ribbon(), 256, -3.0)
var _rays := _part(Models.ray(), 192, 0.0)
var _puffs := _part(Models.puff(), 128, 4.0)
var _plates := _part(Models.plate(), 384, 8.0)
var _blades := _part(Models.blade(), 64, 10.0)
var _shards := _part(Models.shard(), 192, 11.0)
var _clods := _part(Models.clod(), 96, 12.0)
var _slabs := _part(Models.slab(), 24, 13.0)
var _chips := _part(Models.chip(), 512, 14.0)
var _ridges := _part(Models.ridge(), 128, 15.0)
var _mounds := _part(Models.mound(), 12, 16.0)
var _scraps := _part(Models.scrap(), 192, 17.0)
var _stars := _part(Models.star(), 64, 18.0)
var _hearts := _part(Models.heart(), 48, 19.0)
var _ghosts := _part(Models.ghost(), 16, 20.0)
var _smacks := _part(Models.smack(), 16, 21.0)
var _halves: Array[Part] = [_part(Models.half(false), 8, 22.0), _part(Models.half(true), 8, 22.0)]
var _eyes := _part(Models.eye(), 24, 28.0)
var _shine := _part(Shots.Models.disc(), 16, -5.0, Look.glow())
var _flat: Overlay
var _series: Series
var _arena: Arena
var _pieces: Array[Piece] = []
var _reunions: Array[Reunion] = []
# How long everyone has had their shield, and when they last blocked something.
var _shields: Dictionary[int, float] = {}
var _blocks: Dictionary[int, float] = {}
var _dashes: Dictionary[int, Wake] = {}
# Where everyone was a tick ago, and where those under the floor last left a ridge.
var _places: Dictionary[int, Vector2] = {}
var _heaps: Dictionary[int, Vector2] = {}
# Where everyone's head has been in its last few ticks, and how wide its ribbon was there.
var _flights: Dictionary[int, PackedVector3Array] = {}
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	Look.blow().set_shader_parameter(&"depth", Shots.DEPTH)


func _part(shape: ArrayMesh, most: int, lift: float, ink := Look.blow()) -> Part:
	var made := Part.new(shape, most, ink, ink == Look.blow())
	made.position.z = lift / Shots.UNIT
	add_child(made)
	_parts.append(made)
	return made


func show_match(flat: Overlay) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	_flat = flat
	_series = flat.series
	_arena = flat.arena
	_clear()
	if _series:
		_series.event.connect(_event)


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	# They take up the same part of the picture as they would right on the rock.
	var share := 1.0 - AHEAD / eye.z
	transform = Transform3D(Basis.from_scale(Vector3(share, share, share * Shots.DEPTH)), eye * (1.0 - share))
	if _series:
		var passed := 0.0 if _arena.turn else dt
		for body: Fighter in _series.fighters:
			_guard(body, dt)
			_open(body)
			_stream(body)
			_trail(body, passed)
			_pull(body, passed)
		_reunite(passed)
		_fly(passed)
	for part: Part in _parts:
		part.finish()


func _clear() -> void:
	_pieces.clear()
	_reunions.clear()
	_shields.clear()
	_blocks.clear()
	_dashes.clear()
	_places.clear()
	_heaps.clear()
	_flights.clear()
	_dice.seed = _arena.map_seed if _arena else 1


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	var up := -_series.arena.down
	at = Fall.moved(_series, kind, actor, target, at)
	match kind:
		&"map":
			_arena = _series.arena
			_clear()
		&"world" when Rules.turns(value):
			_clear()
		&"world" when value:
			_spray(at, Look.NEON_VIOLET, 12, 280)
		&"ko":
			_burst(_body(target), at)
		&"hit":
			_shatter(_body(target))
		&"absorb":
			_block(_body(actor))
		&"punch":
			# The air behind them, where they pushed off.
			var back := -_body(actor).swing
			for i: int in 5:
				_ray(at + back * 8, back.angle() + (i - 2) * 0.42, 0.56 - 0.1 * absi(i - 2), 0.8, 240.0, _crew(actor, 0.3), 0.2)
		&"stomp":
			_skid(at, up, 0.62, _crew(actor, 0.3))
		&"clash":
			_clash(at, _body(actor).swing, actor, target)
		&"disarm":
			_loosen(_body(target))
		&"boom":
			_bang(at, value, actor)
		&"thud":
			_dust(at, up, 9, 1.7)
			_smash(at, up)
		&"throw":
			_ray(at, _body(actor).aim.angle(), 0.42, 0.8, 380.0, _crew(actor, 0.3), 0.16)
		&"jump", &"land", &"kick":
			_dust(at, up)
		&"flip":
			_spray(at, _color(actor), 4, 125)
		&"dash":
			# There's only something to kick up where they pushed off a floor.
			var body := _body(actor)
			var room := body.room_below(24.0)
			if room < 24.0:
				_dust(at - Vector2(0, room * up), up, 5, 1.0, -signf(body.dash_way.x))
		&"launch":
			for pod: Vector2 in _arena.pods:
				if absf(_arena.delta(at, pod).x) < 40:
					_spray(_arena.mount(pod), Look.GOLD[1], 10, 223)
		&"warp":
			for door: Vector2 in _arena.doors:
				_spray(_arena.mount(door) + Vector2(0, 22 * up), Look.NEON_VIOLET, 8, 241)
		&"dig" when actor >= 0:
			_spray(at, _color(actor), 5, 260)
		&"catch":
			_spray(at, _color(actor), 8, 275)
		&"cover":
			_spray(at, _color(actor), 4, 148)
		&"return" when not _reunited(actor):
			_spray(at, _color(actor), 8, 230)
		&"unlink":
			_spray(at, _color(actor), 5, 117)
		&"pickup":
			_spray(at, Look.POWER[Powers.family(value)], 8, 230)
		&"ammo":
			_spray(at, Look.NEON_CYAN, 6, 165)
		&"point":
			_spray(at, Look.GOOD, 4, 132)
		&"carry", &"drop", &"move":
			_spray(at, Look.GOOD, 10, 219)
		&"glass":
			for i: int in 8:
				_spray(at + Vector2((i / 7.0 - 0.5) * value, 0), Color("a2d0ff"), 2, 133)
		&"burrow":
			var soles := at - Vector2(0, Fighter.HALF_HEIGHT * up)
			_unearth(soles, Vector2(0, 300 * up), 6, Vector2(0.4, 1.0))
			_dust(soles, up, 4)
		&"hand":
			var soles := at - Vector2(0, Fighter.HALF_HEIGHT * up)
			_unearth(soles, Vector2(0, 560 * up), 12, Vector2(0.4, 1.0))
			_dust(soles, up, 7, 1.3)
		&"rise":
			var soles := at - Vector2(0, Fighter.HALF_HEIGHT * up)
			_unearth(soles, _body(actor).velocity * 0.75, 18, Vector2(0, 0.6))
			for side: float in [-1.0, 1.0]:
				var way := Vector2(-up * cos(LID), side * sin(LID))
				var slab := _throw(_slabs, _hinged(soles, side, way), Vector2(side * 220, 320 * up), Vector2.ONE, _lip(soles, side), 0.4)
				slab.weight = 1700.0 * _arena.down
				slab.turn = way.angle()
				slab.spin = -9.0 * side * up
			_smash(soles, up)
			_dust(soles, up, 9, 1.7)
		&"coil":
			_dust(at - Vector2(0, Head.HALF.y * up), up, 3, 0.7)
		&"hop":
			_dust(at - Vector2(0, Head.HALF.y * up), up, 2, 0.6)
		&"leap":
			var soles := at - Vector2(0, Head.HALF.y * up)
			_skid(soles, up, 0.66, _crew(actor, 0.3))
			_dust(soles, up, 7, 1.3)
		&"punt":
			_boot(at, _body(target).head.velocity.normalized(), actor)
		&"butt":
			# Whoever gets bowled over sees stars. The two sides of the burst are the other way round here: a head is
			# so small that it would get lost in front of its own colour.
			var rival := _body(target)
			_clash(at + _arena.delta(at, rival.center()) * 0.4, rival.impact, target, actor)
			_dazzle(rival.center() + Vector2(0, 14 * up), up)
		&"rescue":
			var pair := Reunion.new()
			pair.back = target
			pair.mate = actor
			pair.side = 1.0 if _arena.delta(at, _body(actor).center()).x > 0.0 else -1.0
			pair.caught = value > 0
			_reunions.append(pair)
		&"fizzle":
			_haunt(at, up, actor)
		&"bite":
			# Breathing again, so a small sun comes up behind them.
			for i: int in RAYS:
				var angle := TAU * i / RAYS
				_ray(Vector2.from_angle(angle) * OUTER, angle, 0.55 if i % 2 else 0.35, 1.0, 330.0, _crew(actor, 0.3), 0.25).home = _body(actor)


# Four short rays out of whoever it was, two on either side of the way they were hit, which leaves the middle to
# their blood. What comes down on their head can't knock them through the floor. Their blood runs along that to
# both sides, so the rays stand up from it.
func _burst(victim: Fighter, at: Vector2) -> void:
	var inks := _crew(victim.id, 0.3)
	var down := _arena.down
	var flattened := victim.impact.normalized().y * down > 0.9
	for side: float in [-1.0, 1.0]:
		for off: float in [0.38, 0.8]:
			var way := Vector2(side * cos(off), -down * sin(off)) if flattened else victim.impact.rotated(side * off)
			_ray(at + way * 12, way.angle(), 0.95 - 0.3 * off, 1.0, 380.0, inks, 0.17)


# Two fists meet, or a head and whoever is in its way, and each side of the star has the colour of who it flies back to.
# "swing" is the way the first of the two came.
func _clash(at: Vector2, swing: Vector2, one: int, other: int) -> void:
	for i: int in RAYS:
		var way := Vector2.from_angle(TAU * (i + 0.5) / RAYS)
		var near := one if way.dot(swing) < 0 else other
		_ray(at, way.angle(), (0.9 if i % 2 else 0.6) * (0.85 + 0.3 * absf(way.dot(swing))), 1.1, 330.0, _crew(near, 0.3), 0.28)


# A sword flies out of a hand, with three short rays behind it in the colour of whoever has lost it. They're still on
# their feet, so nothing bursts out of them as it does in a knockout.
func _loosen(loser: Fighter) -> void:
	var way := loser.sword.velocity.normalized()
	for i: int in 3:
		_ray(Fall.seen(loser.sword) - way * 28, way.angle() + (i - 1) * 0.5, 0.52 if i == 1 else 0.36, 0.9, 420.0, _crew(loser.id, 0.3), 0.2)


# A sword blows up, with a star that stays inside of how far it reaches, in the colour of whoever threw it, and sparks.
func _bang(at: Vector2, reach: float, id: int) -> void:
	var size := reach / 80.0
	for i: int in 14:
		var way := Vector2.from_angle(TAU * (i + _dice.randf_range(-0.25, 0.25)) / 14)
		var long := size * (0.74 if i % 2 else 0.5) * _dice.randf_range(0.9, 1.05)
		_ray(at + way * 14 * size, way.angle(), long, 1.9 * size, 330.0, _crew(id, 0.3), 0.17)
	_spray(at, _color(id), 12, 380)


# A boot sends a head off this way. The star of that has the colour of whoever did it, and none of it is hot.
func _boot(at: Vector2, way: Vector2, id: int) -> void:
	var star := _throw(_smacks, at - way * 10, Vector2.ZERO, Vector2.ONE * 1.15, _crew(id, 1), 0.2)
	star.rest = 0.5
	star.turn = way.angle()
	star.spin = 1.5
	for i: int in 6:
		var angle := way.angle() + TAU * (i + 0.5) / 6
		_ray(at - way * 10 + Vector2.from_angle(angle) * 34, angle, 0.62 if i % 2 else 0.42, 1.0, 380.0, _crew(id, 0.3), 0.2)


# Gold stars that hop off someone's head to both sides and drop.
func _dazzle(at: Vector2, up: float) -> void:
	for i: int in 5:
		var way := Vector2(0, up).rotated((i - 2) * 0.6)
		var star := _throw(_stars, at + way * 12, way * _dice.randf_range(280, 400), Vector2.ONE * _dice.randf_range(0.75, 1.15), _gold(1), 0.6)
		star.drag = 1.5
		star.weight = 900.0 * _arena.down
		star.turn = _dice.randf_range(0, TAU)
		star.spin = _dice.randf_range(5, 10) * (1 if i % 2 else -1)


func _reunited(id: int) -> bool:
	return _reunions.any(func(pair: Reunion) -> bool: return pair.back == id)


# Two halves of a heart close behind someone who's back and the teammate who brought them home, each on the side and in
# the colour of one of them. They're white-hot where they meet, and then it all bursts.
func _reunite(dt: float) -> void:
	for pair: Reunion in _reunions:
		if pair.age >= BURST + GOING:
			pair.age += dt
			continue
		var back := _body(pair.back)
		var middle := _middle(back) + (_arena.delta(back.center(), _body(pair.mate).center()) * 0.5).limit_length(NEAR)
		var since := pair.age - MEET
		var apart := 0.0 if _flat.still else 1.0 - minf(1.0, pow(pair.age / MEET, 2))
		var heat := 0.0
		var size := 1.0 - 0.3 * apart
		if not _flat.still and since >= 0.0:
			heat = 1.0 - smoothstep(0.25, 1.0, since / HOT)
			size += 0.28 * exp(-14.0 * since) * cos(30.0 * since)
		size *= WIDE * (1.0 - pow(clampf((pair.age - BURST) / GOING, 0.0, 1.0), 2))
		for i: int in 2:
			var side := i * 2.0 - 1.0
			var inks := _crew(pair.whose(side), 1)
			var form := Basis(Vector3.BACK, -side * 0.6 * apart)
			for spot: Vector2 in _flat.spots(middle + Vector2(side * APART * apart, 0), SHINE):
				_halves[i].put(Shots._at(form, maxf(0.01, size), spot), Color(inks[0], 1.0 - heat), inks[1])
				if heat:
					_shine.put(Shots._at(Basis.IDENTITY, SHINE, spot + Vector2(side * 32, 0)), Color(inks[0], heat))
		var age := pair.age + dt
		if pair.age < BURST and age >= BURST:
			_cheer(middle, -_arena.down, pair)
		pair.age = age
	_reunions = _reunions.filter(func(pair: Reunion) -> bool: return pair.age < Fighter.ENTRY_TIME and _body(pair.back).hp > 0)


# That heart bursts into small ones, which shoot out past the two of them and are gone before they can hide what comes
# next, and confetti, which takes its time to come down. All of it has the colour of whoever is on that side, and there's
# more of it for a catch in mid-air.
func _cheer(at: Vector2, up: float, pair: Reunion) -> void:
	var most := 11 if pair.caught else 8
	for i: int in most:
		var way := Vector2.from_angle(TAU * (i + 0.5) / most)
		var heart := _throw(_hearts, at + way * 36, way * _dice.randf_range(520, 700), Vector2.ONE * _dice.randf_range(1.0, 1.4),
				_crew(pair.whose(way.x), 1), _dice.randf_range(0.2, 0.28))
		heart.drag = 6.5
		# They stay upright, more or less.
		heart.turn = -PI * 0.5
		heart.spin = _dice.randf_range(-1.5, 1.5)
	for i: int in 34 if pair.caught else 22:
		var way := Vector2(0, up).rotated(_dice.randf_range(-1.9, 1.9))
		var scrap := _throw(_scraps, at + way * 44, way * _dice.randf_range(180, 720), Vector2.ONE * _dice.randf_range(0.7, 1.25),
				_crew(pair.whose(way.x), 0), _dice.randf_range(0.7, 1.1))
		scrap.drag = 4.5
		scrap.weight = 430.0 * _arena.down
		scrap.turn = _dice.randf_range(0, TAU)
		scrap.spin = _dice.randf_range(-4, 4)
		scrap.sway = _dice.randf_range(3, 9)
		scrap.beat = _dice.randf_range(9, 16)
		scrap.flips = true


# Someone is out for good, and their ghost goes up from where they were last.
func _haunt(at: Vector2, up: float, id: int) -> void:
	var ghost := _throw(_ghosts, at + Vector2(0, 18 * up), Vector2(0, 105 * up), Vector2.ONE * 1.4, _crew(id, 1), 1.5)
	ghost.sway = 8.0
	ghost.beat = 6.0
	_spray(at, _color(id), 6, 160)


# Rays that shoot away along a floor, or the top of a head, to both sides.
func _skid(at: Vector2, up: float, long: float, inks: Array[Color]) -> void:
	for i: int in 6:
		var way := Vector2(-1 if i % 2 else 1, up * (0.1 + 0.3 * (i / 2)))
		_ray(at + way * 6, way.angle(), long * (1.0 - 0.22 * (i / 2)), 0.8, 420.0, inks, 0.26)


# A pair of boots hits the floor (shots.gd has the heat of that), and it breaks up round them: splinters stand up
# like a crown and are gone at once, and a few bits jump out and drop back.
func _smash(at: Vector2, up: float) -> void:
	var chips: Array[Color] = [Look.hour.chips[0], Look.hour.chips[1]]
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var steep := 0.5 + 0.36 * i
			var way := Vector2(side * cos(steep), up * sin(steep))
			var shard := _throw(_shards, at + Vector2(side * (21 - 6 * i), 0) + way * 7, way * 340, Vector2(0.9 + 0.12 * i, 1), chips, 0.15)
			shard.drag = 12.0
		for i: int in 3:
			var way := Vector2(side * _dice.randf_range(40, 120), up * _dice.randf_range(170, 330))
			var bit := _throw(_shards, at + Vector2(side * (12 + 8 * i), 4 * up), way, Vector2(0.4, 0.85) * _dice.randf_range(0.7, 1.1),
					chips, _dice.randf_range(0.22, 0.32))
			bit.weight = 1700.0 * _arena.down
			bit.turn = way.angle()
			bit.spin = _dice.randf_range(-12, 12)


# For as long as a hand is up out of the ground, the floor round it stands open: two slabs of it, crust and all, lean
# away from the hand over a dark hole. Before that it only bulges.
func _open(body: Fighter) -> void:
	var grave := body.grave
	if body.hp > 0 or not grave or not grave.seen() or body.arm > 0.0:
		_heaps.erase(body.id)
		return
	var down := _arena.down
	var soles := grave.pos + Vector2(0, Fighter.HALF_HEIGHT * down)
	if grave.out <= 0.0:
		_bulge(body, soles)
		return
	_heaps.erase(body.id)
	var open := LID * (1.0 - exp(-16.0 * grave.out))
	var level := Vector2(down, 0)
	var hole := Shots._facing(level) * Basis.from_scale(Vector3(1.9 * open / LID, 0.9, 0.2))
	var dark := Color(Look.hour.cave[0], 1)
	for spot: Vector2 in _flat.spots(soles + Vector2(0, 5 * down), 90):
		_slabs.put(Shots._at(hole, 1.0, spot, -8.0), dark, dark)
	for side: float in [-1.0, 1.0]:
		var way := Vector2(down * cos(open), side * sin(open))
		var inks := _lip(soles, side)
		for spot: Vector2 in _flat.spots(_hinged(soles, side, way), 90):
			_slabs.put(Shots._at(Shots._facing(way), 1.0, spot), inks[0], inks[1])


# Someone crawls along under the floor: it stands up over them in their colour, with two eyes that look where they'll
# leap, and sinks back behind them.
func _bulge(body: Fighter, soles: Vector2) -> void:
	var grave := body.grave
	var up := -_arena.down
	var level := Vector2(_arena.down, 0)
	var inks := _crew(body.id, 1)
	var last: Vector2 = _heaps.get_or_add(body.id, soles)
	var travel := _arena.delta(last, soles).x
	if absf(travel) >= STRIDE:
		_heaps[body.id] = soles
		var ridge := _throw(_ridges, last, level * 0.01, Vector2(1, _dice.randf_range(0.8, 1.2)), inks, SINK)
		ridge.fade = Vector2(0, 1)
		var back := -signf(travel)
		_unearth(soles + Vector2(back * 14, 0), Vector2(back * 130, 260 * up), 1, Vector2(-0.4, 0.4))
		_dust(soles + Vector2(back * 14, 0), up, 1, 0.8, back)
	var grown := 1.0 - exp(-14.0 * grave.dug)
	var shake := 0.0 if _flat.still else 0.08 * sin(grave.dug * 55.0)
	var heap := Shots._facing(level) * Basis.from_scale(Vector3(1.0 - 0.5 * shake, grown + shake, 1))
	for spot: Vector2 in _flat.spots(soles, 90):
		_mounds.put(Shots._at(heap, 1.0, spot), inks[0], inks[1])
	for side: float in [-1.0, 1.0]:
		var eye := soles + Vector2(side * 6.5, 10.0 * up * (grown + shake)) + grave.aim * 2.5
		for spot: Vector2 in _flat.spots(eye, 90):
			_eyes.put(Shots._at(Shots._facing(grave.aim), grown, spot), Look.PAPER, Color(Look.PAPER, 1))


# Where the middle of such a slab is when it points this way. It turns about the end that's further from the hand.
func _hinged(soles: Vector2, side: float, way: Vector2) -> Vector2:
	return soles + Vector2(side * 31, 5 * _arena.down) - way * 15 * side * _arena.down


# The colours of the floor's crust and of the rock right below it. By night the shader lets some of the first into
# the second, so this takes it out again.
func _lip(soles: Vector2, side: float) -> Array[Color]:
	var crust: Color = Look.hour.chips[0]
	var stone := Debris.tint_of(soles + Vector2(side * 16, 14 * _arena.down), _flat._soil())
	var share: float = 0.05 + 0.3 * Look.hour.neon
	return [crust, Color((stone - crust * share) / (1.0 - share), 1).clamp()]


# Someone comes up through the floor, and lumps of it fly ahead of them: its crust, and the rock right below that.
# "Off" is how far to either side of the way they come, from the least to the most.
func _unearth(at: Vector2, leap: Vector2, count: int, off: Vector2) -> void:
	var deep: Color = Look.hour.deep
	for i: int in count:
		var big := _dice.randf()
		var side := _dice.randf_range(off.x, off.y) * (1 if i % 2 else -1)
		var inks: Array[Color] = [Look.hour.chips[0], Look.hour.chips[1]]
		if i % 3:
			var stone := Debris.tint_of(at + Vector2(side * 20, _dice.randf_range(10, 40) * _arena.down), _flat._soil())
			inks = [stone, Color(stone * deep.a + deep, 1)]
		var clod := _throw(_clods, at + Vector2(side * 20, 0), leap.rotated(side) * lerpf(1.0, 0.5, big),
				Vector2(1, _dice.randf_range(0.65, 1)) * lerpf(0.4, 0.95, big), inks, _dice.randf_range(0.4, 0.6))
		clod.weight = 1700.0 * _arena.down
		clod.turn = _dice.randf_range(0, TAU)
		clod.spin = _dice.randf_range(-12, 12)


# A shield breaks into its plates, with a small star behind whoever it saved.
func _shatter(body: Fighter) -> void:
	var middle := body.center()
	for i: int in PLATES:
		var way := Vector2.from_angle(_lap(i))
		var plate := _throw(_plates, middle + way * (RADIUS + 4), way * 170 + body.impact * 170 - Vector2(0, 90 * _arena.down),
				Vector2.ONE * 1.15, _gold(1), 0.5)
		plate.weight = 900.0 * _arena.down
		plate.turn = way.angle() + _dice.randf_range(0.2, 0.6)
		plate.spin = _dice.randf_range(6, 14)
		_ray(middle, _lap(i + 0.5), 0.62 + 0.16 * (i % 2), 1.15, 260.0, _gold(0.3), 0.24)


# One ray of a star, this many times as long and as wide as in a knockout.
func _ray(at: Vector2, angle: float, long: float, wide: float, speed: float, inks: Array[Color], life: float) -> Piece:
	var ray := _throw(_rays, at, Vector2.from_angle(angle) * speed * long, Vector2(long, wide), inks, life)
	ray.drag = 9.0
	ray.fade = Vector2(0, 1)
	return ray


# The ring that caught it flies apart, still round whoever it saved. One caught at the last moment is gold, inside
# a diamond.
func _block(body: Fighter) -> void:
	# All of a volley can be caught at once.
	if _blocks.get(body.id, -1.0) == _flat.time:
		return
	_blocks[body.id] = _flat.time
	var inks := _gold(1) if body.precise else _crew(body.id, 1)
	for i: int in LINKS:
		var way := Vector2.from_angle(TAU * i / LINKS)
		_throw(_plates, way * RADIUS, way * 130, Vector2.ONE * NARROW * 1.15, inks, 0.3).home = body
	for i: int in 4 if body.precise else 0:
		var way := Vector2.from_angle(body.velocity.angle() + PI * (0.25 + 0.5 * i))
		var blade := _throw(_blades, way * 33, way * 90, Vector2.ONE * 1.1, inks, 0.3)
		blade.fade = Vector2(1, 0)
		blade.home = body
	_spray(body.center(), inks[0], 6, 275)


# In all directions, some further than others.
func _spray(at: Vector2, color: Color, count: int, speed: float) -> void:
	var first := _dice.randf_range(0, TAU)
	for i: int in count:
		var way := Vector2.from_angle(first + TAU * (i + _dice.randf_range(-0.3, 0.3)) / count)
		var chip := _throw(_chips, at + way * 4, way * speed * _dice.randf_range(0.4, 1.0), Vector2(0.6 + speed / 300, 1),
				_deep(color), _dice.randf_range(0.16, 0.34))
		chip.drag = 3.0
		chip.weight = 280.0 * _arena.down


# It rolls away to both sides, or only to the one it's blown to, this many times as hard as after a jump.
func _dust(at: Vector2, up: float, count := 5, force := 1.0, blown := 0.0) -> void:
	for i: int in count:
		# Big and slow by the feet, small and fast further out, or it's a string of pearls.
		var far := _dice.randf()
		var side := (blown if blown else 1.0 if i % 2 else -1.0) * lerpf(0.15, 1.0, far)
		var large := Vector2(1.25, 0.8) * lerpf(4.2, 1.7, far) * sqrt(force)
		var puff := _throw(_puffs, at + Vector2(side * 12, large.y * up), Vector2(side * 150, _dice.randf_range(4, 44) * up) * force,
				large, [Look.hour.top[0], Look.hour.top[2]], lerpf(0.36, 0.18, far))
		puff.swell = 16.0
		puff.drag = 4.0


func _throw(part: Part, at: Vector2, velocity: Vector2, size: Vector2, inks: Array[Color], life: float) -> Piece:
	var piece := Piece.new(part, at, velocity, size, inks, life)
	_pieces.append(piece)
	return piece


# Draws first, so the picture of the moment itself shows them where they started.
func _fly(dt: float) -> void:
	for piece: Piece in _pieces:
		var pose := piece.pose()
		var at := piece.place() + (_middle(piece.home) if piece.home else Vector2.ZERO)
		for spot: Vector2 in _flat.spots(at, 90):
			piece.part.put(Shots._at(pose, 1.0, spot), piece.color(), piece.dark)
		piece.advance(dt)
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < piece.life)


# Whatever keeps someone from harm right now: their shield, the calm after they came back, or a dash.
func _guard(body: Fighter, dt: float) -> void:
	_shields[body.id] = _shields.get(body.id, 0.0) + dt if body.shielded and body.hp > 0 else 0.0
	if body.hp <= 0 or not body.shielded and body.entry <= 0 and body.dash <= 0:
		return
	var inks := _crew(body.id, 1)
	var spots := _flat.spots(_middle(body), 60)
	var radius := RADIUS
	if body.shielded:
		var closed := smoothstep(0.0, CLOSE, _shields[body.id])
		for i: int in PLATES:
			_link(spots, _lap(i), radius + OPEN * (1.0 - closed), closed * clampf(_flat._shield_opacity(body), 0, 1), _gold(1))
		radius = OUTER
	# Whoever was brought home has the heart round them for that.
	if body.entry > 0 and not _reunited(body.id):
		# It runs out like a clock.
		for i: int in LINKS:
			_link(spots, TAU * i / LINKS - PI * 0.5, radius, NARROW * clampf(LINKS * body.entry / Fighter.ENTRY_TIME - i, 0, 1), inks)
		radius = OUTER
	if body.dash > 0:
		_rush(body, spots, radius, inks)


# A dash pushes its plates ahead of it, and there are fewer of them as it runs out. Only on that side, or you
# couldn't tell which way it goes.
func _rush(body: Fighter, spots: Array[Vector2], radius: float, inks: Array[Color]) -> void:
	var span := 0.48 + 0.92 * body.dash / Fighter.DASH_WINDOW
	# None straight ahead, where their hand is.
	for i: int in range(1, LINKS):
		var off := wrapf(TAU * i / LINKS, -PI, PI)
		_link(spots, body.dash_way.angle() + off, radius, NARROW * clampf((span - absf(off)) / 0.3 + 0.5, 0, 1), inks)


# The way someone has come in a dash: it points back to where it started. Afterwards it stays in the air for a
# moment and shrinks to where the dash ended.
func _trail(body: Fighter, dt: float) -> void:
	var wake: Wake = _dashes.get(body.id)
	var now := _middle(body)
	var before: Vector2 = _places.get(body.id, now)
	_places[body.id] = now
	if body.dash > 0 and body.hp > 0:
		if not wake or wake.age > 0:
			wake = Wake.new()
			wake.from = before
			_dashes[body.id] = wake
		# Through a door.
		if _arena.delta(before, now).length() > 60:
			wake.from = now
		wake.to = now
		wake.way = body.dash_way
	elif wake:
		wake.age += dt
	if not wake or wake.age >= CALM:
		_dashes.erase(body.id)
		return
	var left := 1.0 - wake.age / CALM
	var way := wake.way
	# Someone who dashes against a roof doesn't get anywhere, but it still shows which way they tried, unless
	# they've just pushed off from rock.
	var long := BRIEF
	while long > 0 and _arena.ground.at(wake.to - way * long):
		long -= 4
	long = clampf(way.dot(_arena.delta(wake.from, wake.to)), long, WAKE) * left
	var inks := _crew(body.id, 0.0)
	var streak := Shots._facing(-way) * Basis.from_scale(Vector3(long / Models.WAKE, sqrt(left), 1))
	for spot: Vector2 in _flat.spots(wake.to, 130):
		_wakes.put(Shots._at(streak, 1.0, spot), inks[0], inks[1])


# A head in the air pulls a ribbon behind it, so everyone sees whose it is and where it's going. In a leap, when it can
# bowl someone over, that's wider, and burns for the most part (shots.gd). A head that only hops along has none.
func _pull(body: Fighter, dt: float) -> void:
	var head := body.head
	var flight: PackedVector3Array = _flights.get(body.id, PackedVector3Array())
	if not head and flight.is_empty():
		return
	if dt > 0.0:
		var at := head.pos if head else Vector2(flight[-1].x, flight[-1].y)
		var wide := 0.0
		if head and not head.grounded:
			wide = LEAP if head.leaping else LOOSE if head.tumbling else 0.0
		elif head and flight and flight[-1].z == LEAP:
			# It missed.
			_dust(at + Vector2(0, Head.HALF.y * head.down), -head.down, 7, 1.3)
		flight.append(Vector3(at.x, at.y, wide))
		if flight.size() > RIBBON:
			flight = flight.slice(-RIBBON)
		_flights[body.id] = flight
	var inks := _crew(body.id, 0.3)
	var shown := false
	for i: int in range(1, flight.size()):
		var from := Vector2(flight[i - 1].x, flight[i - 1].y)
		var way := _arena.delta(from, Vector2(flight[i].x, flight[i].y))
		var wide := flight[i].z * (1.0 - float(flight.size() - 1 - i) / (RIBBON - 1))
		shown = shown or flight[i].z > 0.0
		# It has gone through a door if that's too far for a tick.
		if wide < 0.5 or way.length() < 0.5 or way.length() > 60:
			continue
		var piece := Shots._facing(way) * Basis.from_scale(Vector3(way.length() + 1.5, wide, wide))
		for spot: Vector2 in _flat.spots(from, 60):
			_ribbon.put(Shots._at(piece, 1.0, spot), inks[0], inks[1])
	if not head and not shown:
		_flights.erase(body.id)


# The way someone has come on a punch or a dive.
func _stream(body: Fighter) -> void:
	if body.hp <= 0:
		return
	var way := body.swing
	var long := (Fighter.LUNGE_TIME - body.lunge) * Fighter.LUNGE_SPEED
	if body.diving and body.hang <= 0:
		way = Vector2(0, body.down)
		long = minf((Fighter.DIVE_TIME - body._dive_left) * Fighter.DIVE_SPEED, DROP)
	elif body.lunge <= 0:
		return
	if long < 8:
		return
	var inks := _crew(body.id, 1)
	for side: int in [-1, 0, 1]:
		var far := long * (0.7 if side else 1.0)
		var streak := Shots._facing(way) * Basis.from_scale(Vector3(far / 12.0, 1.7, 1.7))
		for spot: Vector2 in _flat.spots(_middle(body), 130):
			_chips.put(Shots._at(streak, 1.0, spot - way * (6 + far * 0.5) + way.orthogonal() * side * 11), inks[0], inks[1])


func _link(spots: Array[Vector2], angle: float, radius: float, size: float, inks: Array[Color]) -> void:
	if size < 0.05:
		return
	var way := Vector2.from_angle(angle)
	for spot: Vector2 in spots:
		_plates.put(Shots._at(Shots._facing(way), size, spot + way * radius), inks[0], inks[1])


# Where the plates of a shield are by now.
func _lap(i: float) -> float:
	return TAU * i / PLATES + (0.0 if _flat.still else _flat.time * SPIN)


# Where the middle of someone is drawn.
func _middle(body: Fighter) -> Vector2:
	return body.center() + Vector2(0, body.settle) + Fall.shift(body)


func _body(id: int) -> Fighter:
	return _series.fighters[_series.players.find(id)]


func _color(id: int) -> Color:
	return Look.CREW[id][0] if id >= 0 else Look.GOLD[1]


# Someone's own colour and what it is in the shade, with this much ink in the edge.
static func _crew(id: int, edge: float) -> Array[Color]:
	return [Look.CREW[id][0], Color(Look.CREW[id][1], edge)]


static func _gold(edge: float) -> Array[Color]:
	return [Look.GOLD[1], Color(Look.GOLD[1].lerp(Look.GOLD[2], 0.7), edge)]


# A colour that has no shades of its own, and a darker one for it.
static func _deep(color: Color) -> Array[Color]:
	return [color, color.lerp(color * color * 0.8, 0.6)]
