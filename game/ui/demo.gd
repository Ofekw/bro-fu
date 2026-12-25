extends Node3D
## The fighter beside the settings, who acts out the rule that is chosen. A second one joins in where
## a rule takes two.

const Bolts = preload("res://game/ui/bolts.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const Cast = preload("res://game/ui/cast.gd")
const Letters = preload("res://game/ui/letters.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")
const Settings = preload("res://game/settings.gd")
const Shape = preload("res://game/view/shape.gd")
const Act = Cast.Act

# Where the fighter stands, how tall it is in pixels, and how tall where an act needs more room.
const HOME := Vector3(12.8, 0, -0.6)
const TALL := 170.0
const SMALL := 130.0
const TINY := 105.0
# How high anything may reach, in units. The words begin above that.
const CEILING := 7.2
# Shots disappear behind the panel here.
const PANEL := 3.0
# How far into its act a fighter is shown when nothing may move.
const POSED := 1.3
# Seconds between two shots, and how much bigger one of the warm-up is.
const APART := 0.28
const BIG := 2.2
# How far out the plates of a shield are, how many there are and how fast they go round.
const RING := 3.0
const PLATES := 8
const SPIN := 0.9
# How far from HOME the wall's face is, and how wide and high the wall is.
const WALL := -2.2
const WIDE := 2.4
const HIGH := 5.6
# How long a fighter stays between two times out.
const STAYS := 1.8

var canyon: Canyon
var cast: Cast
var bolts: Bolts
# How long this act has been going on, its number for the cast, and the twist the lobby has to act
# out, or 0.
var since := 0.0
var place := 10000
var twist := 0
# The rule and its value. A new one starts the act over with a hop.
var _said := []
var _arrived := false
var _wears := 0
var _pair := false
# How thick the line between two fists is, or 0 without one.
var _thick := 0.0
var _pillar := Lineup.Riser.new()
var _shield := Node3D.new()
var _beam := Node3D.new()


func chores() -> Array[Callable]:
	var list: Array[Callable] = [_build_pillar, _build_shield, _build_beam]
	return list


# Once a tick, before the cast's own.
func tick(dt: float, still: bool, settings: Settings) -> void:
	var table := settings.page == Settings.Page.CONTROLS
	var said := [settings.page, settings.index, "" if table else settings.value(settings.index)]
	if said != _said:
		_said = said
		place += 1
		since = 0.0
		_arrived = false
	elif _arrived or cast.there(0):
		_arrived = true
		since += dt
	if still:
		since = POSED
	_tidy()
	# There is no room for anybody beside the table of keys.
	if not table:
		_act(settings, 0.0 if still else dt)
	cast.hire(0).model.wear(_wears)
	_pillar.tick(dt, still)


# Another page has the canyon.
func rest(dt: float, still: bool) -> void:
	if _said:
		_said = []
		_tidy()
		cast.hire(0).model.wear(0)
	_pillar.tick(dt, still)


# After the cast's tick: the line between the two fists, and the shield round the fighter.
func follow() -> void:
	_beam.visible = _thick > 0.0
	if _beam.visible:
		var left := cast.hire(2).model
		var right := cast.hire(0).model
		var from := left.transform * left.fist()
		var way := right.transform * right.fist() - from
		_beam.position = from + Vector3(0, 0, 0.6)
		_beam.rotation.z = atan2(way.y, way.x)
		_beam.scale = Vector3(way.length(), _thick, 1)
	if _shield.visible:
		_shield.position = cast.hire(0).model.position + Vector3(0, SMALL / Cast.PIXELS * 0.5, 1.2)
		_shield.rotation.z = -since * SPIN
		_shield.scale = Vector3.ONE * (1.6 - 0.6 * smoothstep(0.0, 0.2, since))


func _tidy() -> void:
	for id: int in ([0, 2] if _pair else [0]):
		var model := cast.hire(id).model
		model.windup = 0.0
		model.arm = 0.0
		model.hum = 0.0
		model.beam = 0.0
		model.figure.armed = 1.0
		model.figure.climb = 0.0
	_pair = false
	_wears = 0
	_thick = 0.0
	twist = 0
	_pillar.up = false
	_shield.visible = false


func _act(settings: Settings, dt: float) -> void:
	var draft := settings.draft
	var i := settings.index
	var on: bool = _said[2] != "OFF"
	if settings.page == Settings.Page.FORMS:
		_wears = i if i else _pick(draft.forms)
		_shoot(1 if on else 0, dt)
		return
	if settings.page == Settings.Page.WORLDS:
		if i and on:
			twist = i
		else:
			_stand()
		return
	match Settings.ROWS[settings.page][i]:
		&"ammo":
			_shoot(draft.ammo, dt)
		&"start_form":
			_wears = _pick(255) if draft.start_form == Rules.RANDOM_FORM else draft.start_form
			_shoot(1, dt)
		&"warm_up":
			_shoot(1, dt, BIG if on else 1.0)
		&"start_shield", &"shield":
			_ask(HOME, SMALL)
			_shield.visible = on
		&"respawn":
			# Out, and back after as long as it's set to.
			var out := float(draft.respawn if draft.respawn else draft.return_delay(draft.mode))
			if fposmod(since, (out if out > 0.0 else 8.0) + STAYS) < STAYS:
				_stand()
		&"flow":
			_dash(draft.flow)
		&"climb":
			_climb(on)
		&"fists":
			_punch(on, dt)
		&"boots":
			_stomp(on, dt)
		&"hop_home":
			_come_home(on)
		&"bro_fu":
			_both_arms(on)
		&"music_volume":
			_ask(HOME, SMALL, Act.WIN if on else Act.IDLE)
		&"effects_volume":
			_shoot(1 if on else 0, dt)
		&"rumble":
			_ask(HOME + Vector3(0.012 * draft.rumble * sin(since * 90.0), 0, 0), TALL)
		_:
			_stand()


func _stand() -> void:
	_ask(HOME, TALL)


# The fighter looks at the settings unless it's told to turn round.
func _ask(spot: Vector3, tall: float, act := Act.IDLE, side := -1.0) -> Cast.Actor:
	return cast.ask(0, place, spot, tall, act, side)


# Whether a loop has just got to this moment.
static func _passes(at: float, beat: float, dt: float) -> bool:
	return beat >= at and beat - dt < at


# One suit after another, out of those that are on.
func _pick(mask: int) -> int:
	var pool: Array = range(1, Powers.HEROES.size()).filter(func(suit: int) -> bool: return mask & (1 << (suit - 1)) != 0)
	return pool[int(since / 1.6) % pool.size()] if pool else 0


func _shoot(many: int, dt: float, size := 1.0) -> void:
	var star := _ask(HOME, TALL).model
	var beat := fposmod(since, 1.4 + many * APART)
	for i: int in many:
		if _passes(0.3 + i * APART, beat, dt):
			star.fire()
			bolts.fire(star.transform * star.muzzle(), -1.0, size)


func _dash(glide: bool) -> void:
	const FROM := 3.6
	const TO := -1.6
	var ends := -FROM if glide else TO
	var beat := fposmod(since, 2.8)
	if beat < 0.4:
		_ask(HOME + Vector3(FROM, 0, 0), SMALL)
	elif beat < 0.6:
		_ask(HOME + Vector3(lerpf(FROM, TO, (beat - 0.4) / 0.2), 0, 0), SMALL, Act.DASH)
	elif beat < 0.95 and glide:
		_ask(HOME + Vector3(lerpf(TO, ends, ease((beat - 0.6) / 0.35, 0.4)), 0, 0), SMALL, Act.SLIDE)
	elif beat < 2.2:
		_ask(HOME + Vector3(ends, 0, 0), SMALL)
	else:
		_ask(HOME + Vector3(lerpf(ends, FROM, (beat - 2.2) / 0.6), 0, 0), SMALL, Act.RUN, 1.0)


# Jumps at a wall. With the rule it holds on, climbs a bit and slides, and without it it kicks off.
func _climb(grip: bool) -> void:
	_pillar.up = true
	var start := HOME + Vector3(2, 0, 0)
	var hold := HOME + Vector3(WALL + 0.8, 0.7, 0)
	var lets_go := 2.2 if grip else 0.86
	var beat := fposmod(since, lets_go + 1.3)
	var back := (beat - lets_go) / 0.4
	if beat < 0.5 or back >= 1.0:
		_ask(start, SMALL)
	elif beat < 0.76:
		_ask(start.lerp(hold, (beat - 0.5) / 0.26), SMALL, Act.LEAP)
	elif back >= 0.0:
		_ask(hold.lerp(start, back) + Vector3(0, 4.8 * back * (1.0 - back), 0), SMALL, Act.LEAP if back < 0.5 else Act.FALL, 1.0)
	elif grip:
		var climbed := 1.4 * (smoothstep(0.76, 1.04, beat) - smoothstep(1.3, 2.2, beat))
		_ask(hold + Vector3(0, climbed, 0), SMALL, Act.CLING).model.figure.climb = beat - 0.76
	else:
		_ask(hold, SMALL, Act.KICK)


# Throws the empty gun away, winds up and punches.
func _punch(on: bool, dt: float) -> void:
	const FAR := 1.5
	var beat := fposmod(since, 2.7)
	if not on or beat < 1.0 or beat >= 2.3:
		_ask(HOME, TALL)
	elif beat < 1.28:
		_ask(HOME, TALL).model.windup = (beat - 1.0) / 0.28
	elif beat < 1.4:
		_ask(HOME - Vector3(FAR * (beat - 1.28) / 0.12, 0, 0), TALL, Act.LUNGE)
	elif beat < 2.0:
		_ask(HOME - Vector3(FAR, 0, 0), TALL)
	else:
		_ask(HOME - Vector3(FAR * (2.3 - beat) / 0.3, 0, 0), TALL, Act.RUN, 1.0)
	if on:
		var model := cast.hire(0).model
		if _passes(0.4, beat, dt):
			model.throw()
		model.figure.armed = 0.0 if beat >= 0.4 and beat < 2.3 else 1.0


# Jumps, tucks its legs in and comes down with both boots.
func _stomp(on: bool, dt: float) -> void:
	const UP := 2.9
	var beat := fposmod(since, 2.3)
	var act := Act.IDLE
	var up := 0.0
	if beat >= 0.3 and beat < 0.65:
		act = Act.LEAP
		up = sin((beat - 0.3) / 0.35 * PI * 0.5)
	elif on and beat >= 0.65 and beat < 0.8:
		act = Act.TUCK
		up = 1.0
	elif on and beat >= 0.8 and beat < 0.92:
		act = Act.BOOTS
		up = (0.92 - beat) / 0.12
	elif not on and beat >= 0.65 and beat < 1.0:
		act = Act.FALL
		up = 1.0 - pow((beat - 0.65) / 0.35, 2.0)
	elif beat >= 0.92 and beat < 1.15:
		act = Act.LAND
	if on and _passes(0.92, beat, dt):
		canyon.crumble(Vector3(HOME.x, 0, 0.4), 2.0, 8, true)
	_ask(HOME + Vector3(0, UP * up, 0), SMALL, act)


# One is out, the other kneels down and helps them up.
func _come_home(on: bool) -> void:
	const APART_BY := 1.9
	var beat := fposmod(since, 4.0)
	_pair = true
	var act := Act.IDLE
	if on and beat >= 1.6:
		act = Act.KNEEL if beat < 2.5 else Act.WIN
	cast.ask(2, place, HOME - Vector3(APART_BY, 0, 0), SMALL, act, 1.0)
	if not on or beat < 0.6 or beat >= 2.0:
		_ask(HOME + Vector3(APART_BY, 0, 0), SMALL, Act.WIN if on and beat >= 2.6 else Act.IDLE)


# One arm goes up, then the other, and a beam joins the two.
func _both_arms(on: bool) -> void:
	const APART_BY := 3.7
	const ANSWER := 1.0
	const FIRE := 1.5
	const OVER := 1.83
	var beat := fposmod(since, 3.4)
	var act := Act.LUNGE if on and beat >= FIRE and beat < OVER else Act.IDLE
	_pair = true
	for id: int in [0, 2]:
		var side := 1.0 if id == 0 else -1.0
		var model := cast.ask(id, place, HOME + Vector3(APART_BY * side, 0, 0), TINY, act, -side).model
		var up := 0.4 if id == 0 else ANSWER
		if on and beat >= up and beat < OVER:
			model.arm = beat - up
			model.mate = Vector2(-side, 0)
			model.hum = clampf((beat - ANSWER) / (FIRE - ANSWER), 0.0, 1.0)
			model.beam = OVER - beat if beat >= FIRE else 0.0
	if on and beat >= 0.4 and beat < OVER:
		_thick = 1.6 if beat >= FIRE else 0.4 if beat >= ANSWER else 0.25


# A pillar of banded rock to jump at.
func _build_pillar() -> void:
	var wide := WIDE / HIGH * 100.0
	var outline := Letters.piece(PackedVector2Array([Vector2(0, 7), Vector2(6, 0), Vector2(wide - 5, 0), Vector2(wide, 5),
		Vector2(wide, 100), Vector2(0, 100)]))
	var layers := Plinth.BANDS.map(func(band: Array) -> Array: return [band[0] * HIGH, band[1]])
	canyon.add(Plinth.hew(outline, Vector2(WIDE, HIGH), layers, 420), Vector3.ZERO, canyon.rock, _pillar.node)
	_pillar.stands = HOME + Vector3(WALL - WIDE * 0.5, 0, -0.4)
	_pillar.deep = HIGH + 0.5
	_pillar.node.visible = false
	add_child(_pillar.node)


# The ring of plates that a shield is in a match.
func _build_shield() -> void:
	# They are cut for a ring 30 pixels out, like those in blow_models.gd: the outer edge, the ridge and the inner one.
	var out := [Vector2(3.6, 8.4), Vector2(4.8, 0), Vector2(3.6, -8.4)]
	var top := [Vector2(0.4, 7.6), Vector2(1.2, 0), Vector2(0.4, -7.6)]
	var low := [Vector2(-3.8, 6.8), Vector2(-2.8, 0), Vector2(-3.8, -6.8)]
	var rim := func(spot: Vector2) -> Vector3: return _in_ring(spot, 0.0)
	var ridge := func(spot: Vector2) -> Vector3: return _in_ring(spot, 3.0)
	var back := func(spot: Vector2) -> Vector3: return _in_ring(spot + Vector2(1.6 * signf(spot.x), 1.5 * signf(spot.y)), -1.0)
	var plate := Shape.new()
	for i: int in 2:
		plate.quad(back.call(low[i]), back.call(out[i]), back.call(out[i + 1]), back.call(low[i + 1]), Look.INK)
		plate.quad(rim.call(out[i]), rim.call(out[i + 1]), ridge.call(top[i + 1]), ridge.call(top[i]), Look.GOLD[0])
		plate.quad(ridge.call(top[i]), ridge.call(top[i + 1]), rim.call(low[i + 1]), rim.call(low[i]), Look.GOLD[1])
	plate.tri(rim.call(low[0]), rim.call(out[0]), ridge.call(top[0]), Look.GOLD[1])
	plate.tri(rim.call(out[2]), rim.call(low[2]), ridge.call(top[2]), Look.GOLD[2])
	var mesh := plate.mesh()
	for i: int in PLATES:
		var turn := TAU * i / PLATES
		canyon.add(mesh, Vector3(cos(turn), sin(turn), 0) * RING, canyon.rock, _shield).rotation.z = turn
	_shield.visible = false
	add_child(_shield)


static func _in_ring(spot: Vector2, high: float) -> Vector3:
	return Vector3(spot.x, spot.y, high) * RING / 30.0


# A line one unit long and thick, for between two fists.
func _build_beam() -> void:
	var made := Shape.new()
	for band: Array in [[0.34, -0.05, Look.GLOW], [0.16, 0.0, Look.HOT]]:
		var half: float = band[0]
		var z: float = band[1]
		made.quad(Vector3(0, -half, z), Vector3(0, half, z), Vector3(1, half, z), Vector3(1, -half, z), band[2])
	canyon.add(made.mesh(), Vector3.ZERO, canyon.rock, _beam)
	_beam.visible = false
	add_child(_beam)
