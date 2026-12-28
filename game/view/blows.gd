extends Node3D
## What a blow leaves in the air: the rays of a knockout, the plates of a dash and a block, the streaks of a punch and a dive,
## the wake of a dash, the floor that a pair of boots breaks, and the sparks and dust of all the rest. Everything has the
## colours of whoever it's about and lies behind the fight, just in front of the rock. White-hot means that it hurts, so
## nothing here is white.

const Arena = preload("res://game/arena.gd")
const Bubbles = preload("res://game/view/bubbles.gd")
const Fall = preload("res://game/view/fall.gd")
const Fighter = preload("res://game/fighter.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Hang = preload("res://game/view/hang.gd")

const AHEAD := 0.24
const RAYS := 8
# How far out from the middle of a body the plates of its guard stand, and those of a second one round it. Then how many there
# are and how large.
const RADIUS := 30.0
const OUTER := 37.0
const LINKS := 10
const NARROW := 0.8
# How long the streaks above a dive get.
const DROP := 96.0
# How long the wake of a dash is at least and at most, and how long it stays once the dash is over.
const BRIEF := 44.0
const WAKE := 92.0
const CALM := 0.14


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
		return Hang.facing(Vector2.from_angle(turn) if spin else velocity) * Basis.from_scale(Vector3(now.x, now.y, now.y))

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


# The air behind a dash, from where it started to where whoever is in it has got to.
class Wake extends RefCounted:
	var from: Vector2
	var to: Vector2
	var way: Vector2
	# Seconds since the dash was over.
	var age := 0.0


# How far somebody slides down a wall from one puff of dust under his hand to the next.
const RUBS := 4.0

var _parts: Array[Part] = []
# From the rock outwards, in pixels.
var _wakes := _part(Models.wake(), 48, -4.0)
var _rays := _part(Models.ray(), 192, 0.0)
var _puffs := _part(Models.puff(), 128, 4.0)
var _plates := _part(Models.plate(), 384, 8.0)
var _blades := _part(Models.blade(), 64, 10.0)
var _shards := _part(Models.shard(), 192, 11.0)
var _chips := _part(Models.chip(), 512, 14.0)
var _flat: Overlay
var _series: Series
var _arena: Arena
var _pieces: Array[Piece] = []
# When everyone last blocked something.
var _blocks: Dictionary[int, float] = {}
var _dashes: Dictionary[int, Wake] = {}
# Where everyone was a tick ago.
var _places: Dictionary[int, Vector2] = {}
# How far everyone on a wall has slid since the last one.
var _rubbed: Dictionary[int, float] = {}
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	Look.blow().set_shader_parameter(&"depth", Hang.DEPTH)


func _part(shape: ArrayMesh, most: int, lift: float) -> Part:
	var made := Part.new(shape, most, Look.blow(), true)
	made.position.z = lift / Hang.UNIT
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
	transform = Transform3D(Basis.from_scale(Vector3(share, share, share * Hang.DEPTH)), eye * (1.0 - share))
	if _series:
		var passed := 0.0 if _arena.turn else dt
		for body: Fighter in _series.fighters:
			_guard(body)
			_stream(body)
			_trail(body, passed)
			_scrape(body, passed)
		_fly(passed)
	for part: Part in _parts:
		part.finish()


func _clear() -> void:
	_pieces.clear()
	_blocks.clear()
	_dashes.clear()
	_places.clear()
	_rubbed.clear()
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
		&"burst":
			_shatter(_body(target))
		&"absorb":
			_block(_body(actor))
		&"punch":
			# The air behind them, where they pushed off.
			var back := -_body(actor).swing
			for i: int in 5:
				_ray(at + back * 8, back.angle() + (i - 2) * 0.42, 0.56 - 0.1 * absi(i - 2), 0.8, 240.0, _crew(actor, 0.3), 0.2)
		&"clash" when value != 1:
			meet(actor, target, at)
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
		&"return":
			_spray(at, _color(actor), 8, 230)
		&"point":
			_spray(at, Look.GOOD, 4, 132)
		&"carry", &"drop", &"move":
			_spray(at, Look.GOOD, 10, 219)
		&"glass":
			for i: int in 8:
				_spray(at + Vector2((i / 7.0 - 0.5) * value, 0), Color("a2d0ff"), 2, 133)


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


## Two fists meet, or two blades, and each side of the star has the colour of who it flies back to. Where two swords in two hands
## cross is for whoever shows them to say: see Actors.met.
func meet(one: int, other: int, at: Vector2, _ways := PackedVector2Array()) -> void:
	# The way the first of the two came.
	var swing := _body(one).swing
	for i: int in RAYS:
		var way := Vector2.from_angle(TAU * (i + 0.5) / RAYS)
		var near := one if way.dot(swing) < 0 else other
		_ray(at, way.angle(), (0.6 if i % 2 else 0.42) * (0.85 + 0.3 * absf(way.dot(swing))), 0.85, 270.0, _crew(near, 0.3), 0.1)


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


# A pair of boots hits the floor (heat.gd has the heat of that), and it breaks up round them: splinters stand up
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


# One ray of a star, this many times as long and as wide as in a knockout.
func _ray(at: Vector2, angle: float, long: float, wide: float, speed: float, inks: Array[Color], life: float) -> Piece:
	var ray := _throw(_rays, at, Vector2.from_angle(angle) * speed * long, Vector2(long, wide), inks, life)
	ray.drag = 9.0
	ray.fade = Vector2(0, 1)
	return ray


# The ring that caught a blade flies apart, still round whoever it saved. One caught at the last moment is gold, inside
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


# Somebody's shield flies apart. The blow takes most of it along as splinters, and a few fly back at whoever did it. They're fast and
# soon gone: later they'd only hide who strikes next.
func _shatter(body: Fighter) -> void:
	var middle := Bubbles.middle(body)
	var out := Bubbles.radius(body)
	var blow := body.impact.normalized()
	var inks := _crew(body.id, 0.3)
	var pale: Array[Color] = [Look.CREW[body.id][0].lerp(Look.PAPER, 0.6), inks[1]]
	for i: int in 18:
		var side := Vector2.from_angle(TAU * (i + _dice.randf_range(-0.4, 0.4)) / 18)
		var way := (side * 0.8 + blow * 0.7).normalized()
		var force := _dice.randf_range(0.45, 1.0) * (1.0 + 0.6 * side.dot(blow))
		var piece := _throw(_shards, middle + side * out * _dice.randf_range(0.75, 1.0), way * 950 * force,
				Vector2(_dice.randf_range(0.6, 2.2), _dice.randf_range(0.4, 0.95)), pale if i % 3 == 0 else inks, _dice.randf_range(0.14, 0.28))
		piece.drag = 4.0
		piece.weight = 700.0 * _arena.down
		piece.turn = way.angle() + _dice.randf_range(-1.2, 1.2)
		piece.spin = _dice.randf_range(-16, 16)
		piece.rest = 0.3
	for i: int in 5:
		_ray(middle - blow * out * 0.9, (-blow).angle() + (i - 2) * 0.55, 0.7 if i % 2 else 0.45, 0.8, 420.0, pale, 0.18)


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


# Whoever slides down a wall rubs rock off it with his hand. That stays in the air where it happened, so there's a trail above him,
# the longer the faster he is. When he has only just got there, there's more of it at once, and at his boots too.
func _scrape(body: Fighter, dt: float) -> void:
	if not body.gripping or body.hp <= 0:
		_rubbed.erase(body.id)
		return
	var out := signf(body.wall)
	var inks: Array[Color] = [Look.hour.top[0], Look.hour.top[2]]
	var rock := _middle(body) - Vector2(6.0 * out, 0)
	var hand := rock - Vector2(0, 40.0 * body.down)
	var boots := rock + Vector2(0, 14.0 * body.down)
	if not _rubbed.has(body.id):
		for at: Vector2 in [hand, boots]:
			var puff := _throw(_puffs, at, Vector2(out * 70.0, 0), Vector2(1.25, 0.8) * 2.2, inks, 0.24)
			puff.swell = 14.0
			puff.drag = 5.0
			_crumb(at, out)
			_crumb(at, out)
	var slid: float = _rubbed.get(body.id, 0.0) + absf(body.velocity.y) * dt
	while slid >= RUBS:
		slid -= RUBS
		var puff := _throw(_puffs, hand + Vector2(out * _dice.randf_range(0, 3), 0), Vector2(out * _dice.randf_range(6, 26), 0),
				Vector2(1.25, 0.8) * _dice.randf_range(1.0, 1.7), inks, _dice.randf_range(0.26, 0.38))
		puff.swell = 7.0
		puff.drag = 3.0
	_rubbed[body.id] = slid


# A bit of rock that jumps out of a wall and drops.
func _crumb(at: Vector2, out: float) -> void:
	var way := Vector2(out * _dice.randf_range(30, 90), -_arena.down * _dice.randf_range(20, 90))
	var bit := _throw(_shards, at, way, Vector2(0.4, 0.85) * _dice.randf_range(0.6, 0.9), [Look.hour.chips[0], Look.hour.chips[1]], _dice.randf_range(0.25, 0.40))
	bit.weight = 1700.0 * _arena.down
	bit.turn = way.angle()
	bit.spin = _dice.randf_range(-12, 12)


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
			piece.part.put(Hang.at(pose, 1.0, spot), piece.color(), piece.dark)
		piece.advance(dt)
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < piece.life)


# Whatever keeps someone from harm right now: the calm after they came back, or a dash.
func _guard(body: Fighter) -> void:
	if body.hp <= 0 or body.entry <= 0 and body.dash <= 0:
		return
	var inks := _crew(body.id, 1)
	var spots := _flat.spots(_middle(body), 60)
	var radius := RADIUS
	if body.entry > 0:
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


# The way someone has come in a dash or on the line to their sword: it points back to where it started. Afterwards it stays in the
# air for a moment and shrinks to where that ended.
func _trail(body: Fighter, dt: float) -> void:
	var wake: Wake = _dashes.get(body.id)
	var now := _middle(body)
	var before: Vector2 = _places.get(body.id, now)
	_places[body.id] = now
	if (body.dash > 0 or body.tow) and body.hp > 0:
		if not wake or wake.age > 0:
			wake = Wake.new()
			wake.from = before
			_dashes[body.id] = wake
		# Through a door.
		if _arena.delta(before, now).length() > 60:
			wake.from = now
		wake.to = now
		wake.way = body.velocity.normalized() if body.tow else body.dash_way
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
	var streak := Hang.facing(-way) * Basis.from_scale(Vector3(long / Models.WAKE, sqrt(left), 1))
	for spot: Vector2 in _flat.spots(wake.to, 130):
		_wakes.put(Hang.at(streak, 1.0, spot), inks[0], inks[1])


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
		var streak := Hang.facing(way) * Basis.from_scale(Vector3(far / 12.0, 1.7, 1.7))
		for spot: Vector2 in _flat.spots(_middle(body), 130):
			_chips.put(Hang.at(streak, 1.0, spot - way * (6 + far * 0.5) + way.orthogonal() * side * 11), inks[0], inks[1])


func _link(spots: Array[Vector2], angle: float, radius: float, size: float, inks: Array[Color]) -> void:
	if size < 0.05:
		return
	var way := Vector2.from_angle(angle)
	for spot: Vector2 in spots:
		_plates.put(Hang.at(Hang.facing(way), size, spot + way * radius), inks[0], inks[1])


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
