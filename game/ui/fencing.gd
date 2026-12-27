extends "res://game/ui/moves.gd"
## The stage of the controls guide in a sword fight. A cut first costs somebody their sword and only then their head, a sword that
## was thrown has to be fetched, and whoever has none still has their fists.

const Hilts = preload("res://game/view/crew/hilts.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Sword = preload("res://game/sword.gd")

# When they slash or punch. The first time is there right away for whoever has just pressed the button, and only meets air if
# nobody is close yet. The second one counts, and the third one takes a head. And how long all of that takes.
const CUTS := [0.06, 0.8, 2.4]
const DUEL := 4.0
# How long before the one that counts it begins, if nobody has asked for it.
const CALM := 0.35
# How much closer they come for the last cut, and where somebody stands who has just lost their sword.
const CLOSER := 0.6
const SHOVED := 4.6
const DUELS := [
	[CUTS[0], Act.IDLE, Vector2.ZERO, 1.0],
	[CUTS[1], Act.IDLE, Vector2.ZERO, 1.0, true],
	[CUTS[2] - 0.5, Act.IDLE, Vector2.ZERO, 1.0, true],
	[CUTS[2] - 0.3, Act.RUN, Vector2(CLOSER, 0), 1.0],
	[CUTS[2], Act.IDLE, Vector2(CLOSER, 0), 1.0],
	[DUEL - 0.6, Act.IDLE, Vector2(CLOSER, 0), 1.0, true],
	[DUEL - 0.4, Act.RUN, Vector2.ZERO, 1.0],
	[DUEL, Act.IDLE, Vector2.ZERO, 1.0],
]
# Where a sword comes down behind the attacker, how long it's in the air and how high it gets, at which angle it sticks in the
# ground, with y up, how deep, and how far behind everybody it is, so it never hides a face.
const AWAY := -4.0
const WHIRLS := 0.7
const SOARS := 2.6
const STICKS := -1.9
const SINKS := 0.6
const BEHIND := -1.6
# When a thrown sword leaves the hand, when they run after it and have it again, how long all of it takes, and how deep it gets
# into the rock.
const FLINGS := 0.2
const CHASES := 1.25
const HAS := 1.5
const HURLS := 2.8
const DEEP := 0.8
const HURLING := [
	[CUTS[0], Act.IDLE, Vector2.ZERO, 1.0],
	[CHASES, Act.IDLE, Vector2.ZERO, 1.0, true],
	[HAS, Act.RUN, Vector2(TARGET - 0.9, 0), 1.0],
	[2.1, Act.IDLE, Vector2(TARGET - 0.9, 0), 1.0],
	[2.35, Act.RUN, Vector2.ZERO, 1.0],
	[HURLS, Act.IDLE, Vector2.ZERO, 1.0],
]
# How long they wind up for a punch and when it hits after that, how long whoever it hits flies and lies there, when they run to
# their own sword and have it, and how long all of it takes. And how far a punch sends somebody, where their sword sticks,
# in front of their boots, and how long they take back to it.
const WINDS := 0.1
const HITTING := 0.1
const TUMBLES := 0.3
const GROGGY := 2.0
const KNOCKS := 1.9
const DROPPED := BESIDE - 0.5
const BEFORE := 1.3
const RETURNS := 0.3
const SEEKS := 2.3
const FINDS := 2.62
const BOXES := 4.2
const BOXING := [
	[CUTS[0], Act.IDLE, Vector2.ZERO, 1.0],
	[CUTS[0] + WINDS, Act.IDLE, Vector2.ZERO, 1.0, true],
	[CUTS[0] + WINDS + 0.12, Act.LUNGE, Vector2(1.25, 0), 1.0],
	[0.5, Act.IDLE, Vector2(1.25, 0), 1.0],
	[0.62, Act.RUN, Vector2.ZERO, 1.0],
	[CUTS[1], Act.IDLE, Vector2.ZERO, 1.0],
	[CUTS[1] + WINDS, Act.IDLE, Vector2.ZERO, 1.0, true],
	[CUTS[1] + WINDS + 0.12, Act.LUNGE, Vector2(1.25, 0), 1.0],
	[SEEKS, Act.IDLE, Vector2(1.25, 0), 1.0],
	[FINDS, Act.RUN, Vector2(AWAY + 0.5, 0), 1.0],
	[3.1, Act.IDLE, Vector2(AWAY + 0.5, 0), 1.0],
	[3.4, Act.RUN, Vector2.ZERO, 1.0],
	[BOXES, Act.IDLE, Vector2.ZERO, 1.0],
]
# How far above a head a jump on it starts and ends.
const CLEARS := 0.7

# How much of the scene is left out at its beginning, because nobody has to wait for it.
var _ahead := 0.0
# Whoever has no sword right now and gets the tag with the fist, or -1, and how high their head is, in units.
var _bare := -1
var _top := 0.0
# How high the head is that they're about to jump on.
var _lid := 3.2
var _rules: Rules
# A loose sword for everybody, and whose hilt it has.
var _swords: Array[Node3D] = [null, null, null, null]
var _kinds: Array[int] = [-1, -1, -1, -1]


func _init() -> void:
	super()
	# Bros are wider and taller than the fighters with guns, and nobody jumps behind the signs up there.
	_grows = 0.86
	_sizes[Move.JUMP] = 168.0
	_sizes[Move.DROP] = 147.0


func chores() -> Array[Callable]:
	var list := super()
	for id: int in 4:
		list.append(_blade.bind(id))
	return list


func tick(dt: float, still: bool) -> void:
	_bare = -1
	_put_away()
	if drill.turn != _turn or not _rules:
		_rules = options.bared() as Rules
	options = _rules
	super(dt, still)


func rest(dt: float, still: bool) -> void:
	_put_away()
	super(dt, still)


func _put_away() -> void:
	for sword: Node3D in _swords:
		if sword:
			sword.visible = false


func _tidy(model: FighterModel) -> void:
	super(model)
	model.figure.armed = 1.0
	model.swing(INF)
	model.rob(INF)
	model.regain(INF)


func _begins(_move: int) -> float:
	return 0.0


func _pose(move: int) -> float:
	match move:
		Move.SHOOT:
			return CUTS[1] + Sword.LANDS + 0.06
		Move.BRO:
			return 0.9
		Move.PUNCH:
			return CUTS[1] + WINDS + HITTING + 0.01
	return super(move)


# The dive only ends on a head here.
func _say(kind: StringName, at: Vector3, value := 0, step := 0) -> void:
	super(&"boop" if kind == &"thud" else kind, at, value, step)


func _start(move: int, rushed: bool) -> void:
	super(move, rushed)
	# Nobody shoots at a rock.
	_broken = true
	_ahead = 0.0
	if _still or move not in [Move.SHOOT, Move.BRO, Move.PUNCH]:
		return
	if rushed:
		# From where the scene is, even if they are still on their way back from the last time.
		_slip.x = _spot.x - _put(0.0).x
		_spot.x = _put(0.0).x
		_from = _spot
	if move == Move.BRO:
		return
	if not rushed:
		_ahead = CUTS[1] - CALM
	elif _stands(1 if move == Move.SHOOT else 3):
		_ahead = CUTS[1] - CUTS[0]


# Whether that one is close enough for the first blow.
func _stands(step: int) -> bool:
	var id := (_id + step) % 4
	if not cast.hired(id):
		return false
	var actor := cast.hire(id)
	return actor.model.visible and actor.act in [Act.IDLE, Act.RUN] and absf(actor.model.position.x - _put(BESIDE).x) < 2.0 * _k


func _set_up(move: int, rushed: bool) -> void:
	super(move, rushed)
	if move == Move.BRO:
		_rock.up = true
		_rock.stands = _at(_put(TARGET + ROCK.x * 0.5), -0.4)
		if rushed:
			_rock.share = maxf(_rock.share, 0.01)


func _wait(dt: float) -> void:
	var model := cast.hire(_id).model
	model.figure.armed = 1.0
	_go_to(0.0, dt)
	_from = _spot
	var since := drill.played + _led
	if drill.at == Move.SHOOT:
		_enter(1, _put(BESIDE).x, 1.0, since, dt)
	elif drill.at == Move.PUNCH:
		_enter(3, _put(BESIDE).x, 1.0, since, dt)
		# Theirs flies away before it begins.
		_bare = _id
		model.figure.armed = 0.0
		_whirl(0, _spot, 1.0, AWAY, maxf(0.0, since) / Drill.LEADS * WHIRLS, 0.0)


func _act(move: int, dt: float) -> void:
	cast.hire(_id).model.figure.armed = 1.0
	match move:
		Move.SHOOT:
			_duel(dt)
		Move.BRO:
			_hurl(dt)
		Move.PUNCH:
			_box(dt)
		Move.DROP:
			_stomp(_walk(DROP + _bounce(), dt), dt)
		_:
			super(move, dt)


# The steps of a scene, or only those from the one before the blow that counts.
func _cut(steps: Array, first: int) -> Array:
	return steps if _ahead <= 0.0 else _after([steps[first].slice(0, 4)] + steps.slice(first + 1), -_ahead)


# Another press changes nothing while this one is still at work, as in a match. So whoever hammers the button sees it land.
func _carry_on() -> void:
	drill.next = drill.played + 0.001


# The middle of a body in front, for what's heard there.
func _chest(spot: Vector2) -> Vector3:
	return _at(spot + Vector2(0, WAIST * _k))


# The first cut takes a sword, and the next one a head. Or the first one does, if that's how they play.
func _duel(dt: float) -> void:
	var robs := options.disarms
	# Long enough that it's only shown once, because the other one has to come in again.
	var steps: Array = DUELS if robs else DUELS.slice(0, 2) + [[CUTS[1] + 2.2, Act.IDLE, Vector2.ZERO, 1.0, true]]
	var beat := _walk(_cut(steps, 1), dt) + _ahead
	var model := cast.hire(_id).model
	for cut: float in (CUTS if robs else CUTS.slice(0, 2)):
		if Demo.passes(cut, beat, dt):
			_say(&"slash", _chest(_spot))
		if beat < cut:
			# Another press is the next one, once there's somebody to hit.
			if _stands(1):
				drill.next = cut - _ahead
			break
		model.swing(beat - cut)
		if beat < cut + Sword.LANDS:
			_carry_on()
			break
	var takes: float = CUTS[1] + Sword.LANDS
	var kills: float = (CUTS[2] if robs else CUTS[1]) + Sword.LANDS
	var beside := _put(BESIDE)
	var other := (_id + 1) % 4
	drill.extra = int(robs and beat >= CUTS[2] - 0.5)
	if beat < takes:
		_enter(1, beside.x, 1.0, beat - _ahead + _led, dt)
	elif beat < kills:
		var gone := beat - takes
		var rival := _other(1, beside.lerp(_put(SHOVED), ease(minf(1.0, gone / 0.3), 0.4)), Act.IDLE, -1.0)
		if rival:
			rival.model.rob(gone, Vector2.RIGHT, Vector2(-0.6, -0.8))
			_bare = other
	else:
		_fly(1, _put(SHOVED) if robs else beside, 1.0, beat - kills)
	if beat >= takes and cast.hired(other):
		cast.hire(other).model.figure.armed = 0.0
	if robs and beat >= takes:
		_whirl(1, beside, -1.0, AWAY, beat - takes, dt)
	if robs and Demo.passes(takes, beat, dt):
		_say(&"disarm", _chest(beside))
		_say(&"lost", _chest(beside), 0, 1)
	if Demo.passes(kills, beat, dt):
		_say(&"cut", _chest(beside), 0, 1)


# It flies straight ahead and sticks in the rock, and there it stays until they've fetched it.
func _hurl(dt: float) -> void:
	var beat := _walk(HURLING, dt)
	var model := cast.hire(_id).model
	drill.extra = int(beat >= CHASES - 0.3)
	if beat < HAS:
		# Nobody throws again before they have it back.
		_carry_on()
	if beat >= CUTS[0] and beat < FLINGS:
		model.windup = (beat - CUTS[0]) / (FLINGS - CUTS[0])
	if Demo.passes(FLINGS, beat, dt):
		model.throw()
		_say(&"sling", _chest(_spot))
	if beat >= FLINGS and beat < HAS:
		model.figure.armed = 0.0
		_bare = _id
		var from := Cast.hands(_at(_put(0.0)), _tall, Vector2.RIGHT)
		var ends := _put(TARGET).x + DEEP - _reach()
		var sticks := FLINGS + (ends - from.x) / (FAST * _k)
		if beat >= sticks and beat < CHASES:
			drill.next = CHASES
		_lay(_id, Vector2(minf(ends, from.x + (beat - FLINGS) * FAST * _k), from.y), 0.0, -0.4)
		if Demo.passes(sticks, beat, dt):
			var hole := _at(Vector2(_put(TARGET).x, from.y), 0.6)
			_say(&"stick", hole)
			canyon.crumble(hole, 0.5 * _k, 5, true)
	elif beat >= HAS:
		model.regain(beat - HAS)
	if Demo.passes(HAS, beat, dt):
		_say(&"fetch", _chest(_spot))


# Without a sword they punch. That only knocks somebody down, but it's time enough to get their own back.
func _box(dt: float) -> void:
	var beat := _walk(_cut(BOXING, 5), dt) + _ahead
	var model := cast.hire(_id).model
	var hits: float = CUTS[1] + WINDS + HITTING
	drill.extra = int(beat >= hits + 0.3) + int(beat >= SEEKS)
	for blow: float in CUTS.slice(0, 2):
		if beat < blow:
			if _stands(3):
				drill.next = blow - _ahead
			break
		if beat < blow + WINDS:
			model.windup = (beat - blow) / WINDS
		if beat < blow + WINDS + HITTING + (TUMBLES if blow == CUTS[1] else 0.0):
			_carry_on()
			break
	if beat < FINDS:
		model.figure.armed = 0.0
		_bare = _id
		_whirl(0, _put(0.0), 1.0, AWAY, INF, 0.0)
	else:
		model.regain(beat - FINDS)
	if Demo.passes(FINDS, beat, dt):
		_say(&"fetch", _chest(_spot))
	var beside := _put(BESIDE)
	if Demo.passes(hits, beat, dt):
		_say(&"sock", _chest(beside), 0, 3)
	if beat < hits:
		_enter(3, beside.x, 1.0, beat - _ahead + _led, dt)
		return
	var gone := beat - hits
	var share := minf(1.0, gone / TUMBLES)
	var back := clampf((gone - GROGGY) / RETURNS, 0.0, 1.0)
	var spot := beside + Vector2(KNOCKS * ease(share, 0.6) * (1.0 - back), 4.8 * share * (1.0 - share)) * _k
	var act := Act.FLUNG if share < 1.0 else Act.DAZE if gone < GROGGY else Act.RUN if back < 1.0 else Act.IDLE
	var rival := _other(3, spot, act, -1.0)
	if rival:
		if act == Act.RUN:
			_jog(rival, KNOCKS * _k / RETURNS)
		if back < 1.0:
			rival.model.figure.armed = 0.0
			_whirl(3, beside, -1.0, DROPPED, gone, dt, 0.35, 0.8, BEFORE)
		else:
			rival.model.regain(gone - GROGGY - RETURNS)


# Down on somebody's head, however high that is, up again and on to the ledge.
func _bounce() -> Array:
	var high := _lid + CLEARS
	return [
		[1.5, Act.LEAP, Vector2(UNDER, high), 0.5],
		[1.64, Act.TUCK, Vector2(UNDER, high), 1.0, true],
		[STRUCK + 0.02, Act.BOOTS, Vector2(UNDER, _lid - 0.4), 1.0],
		[1.95, Act.LEAP, Vector2(UNDER * 0.4, high), 0.5],
		[2.2, Act.FALL, Vector2(SHELVED, SHELF), 2.0],
		[2.3, Act.LAND, Vector2(SHELVED, SHELF), 1.0],
		[3.0, Act.IDLE, Vector2(SHELVED, SHELF), 1.0],
	]


# A jump on the head folds somebody up, and they drop their sword.
func _stomp(beat: float, dt: float) -> void:
	drill.extra = int(beat >= DROP[-1][0])
	var under := _put(UNDER)
	if beat < STRUCK:
		var victim := _enter(1, under.x, -1.0, beat - COMES, dt)
		if victim:
			_lid = Lineup._crown(victim.model) * victim.model.scale.y / _k
		return
	var rival := _other(1, under, Act.SQUASH, 1.0)
	if rival:
		rival.model.figure.armed = 0.0
		_whirl(1, under, 1.0, UNDER - 1.7, beat - STRUCK, dt, 0.35, 0.8)


# Somebody throws their sword at them from the right, and they dash right through it.
func _catch(beat: float, dt: float) -> void:
	var sniper := _put(SNIPER)
	var from := Cast.hands(_at(sniper), _tall, Vector2.LEFT)
	var pace := SLOW * _k
	var flings := CAUGHT - (from.x - _put(0.15).x) / pace
	var other := (_id + 1) % 4
	if beat < LEAVES:
		var rival := _enter(1, sniper.x, 1.0, beat - 0.3, dt)
		if rival:
			if beat >= flings - 0.15 and beat < flings:
				rival.model.windup = (beat - flings + 0.15) / 0.15
			if Demo.passes(flings, beat, dt):
				rival.model.throw()
				_say(&"sling", from, 0, 1)
			if beat >= flings:
				_bare = other
	if beat >= flings and cast.hired(other):
		cast.hire(other).model.figure.armed = 0.0
		var x := from.x - (beat - flings) * pace
		if x > -EXIT - _reach():
			_lay(other, Vector2(x, from.y), PI, -0.3)
	if Demo.passes(CAUGHT, beat, dt):
		_say(&"dodge", _chest(_spot))


# The tag of whoever has no sword, right above their head.
func _count(dt: float) -> void:
	var on := _bare >= 0 and cast.there(_bare)
	var tag := drill.tag
	var fresh := drill.tagged <= 0.0 or on and tag.id != _bare
	drill.tagged = move_toward(drill.tagged, float(on), dt / 0.2)
	if on:
		tag.id = _bare
		tag.gun_left = false
		tag.holds = Marker.Holds.FISTS
		tag.exposed = true
	if drill.tagged <= 0.0 or not cast.there(tag.id):
		return
	tag.tick(dt, _still)
	tag.zoom = TAG
	tag.measure(dt)
	var model := cast.hire(tag.id).model
	var head := Lineup._crown(model) * model.scale.y
	# It doesn't bob along with every breath, but nobody's head bumps into it either.
	_top = head if fresh or _still else maxf(head, lerpf(_top, head, 1.0 - exp(-dt * 10.0)))
	tag.at = canyon.on_screen(model.position + Vector3(0, _top, 0)) - Vector2(0, tag.half.y + 12.0)


# How far the tip of a sword is from its middle.
func _reach() -> float:
	return (Hilts.MOUTH + Hilts.REACH - Hilts.MIDDLE) * _tall / Cast.PIXELS


# A sword that somebody has lost whirls through the air, the way it flies, and sticks where it comes down.
func _whirl(step: int, from: Vector2, side: float, x: float, gone: float, dt: float, lasts := WHIRLS, high := SOARS,
		near := BEHIND) -> void:
	var hand := Cast.hands(_at(from), _tall, Vector2(side, 0))
	var ends := Vector2(_put(x).x, -sin(STICKS) * _reach() - SINKS)
	var share := clampf(gone / lasts, 0.0, 1.0)
	var way := -1.0 if ends.x < hand.x else 1.0
	var stands := STICKS + TAU if way < 0.0 else -PI - STICKS
	if lasts >= WHIRLS:
		stands -= way * TAU
	var middle := Vector2(hand.x, hand.y).lerp(ends, share) + Vector2(0, high * _k * 4.0 * share * (1.0 - share))
	_lay((_id + step) % 4, middle, lerpf(PI * 0.5 - way * 0.6, stands, share), near)
	if Demo.passes(lasts, gone, dt):
		_say(&"stick", _at(Vector2(ends.x, 0)), 0, step)
		canyon.crumble(_at(Vector2(ends.x, 0), 1.0), 0.4 * _k, 4, true)


# Puts somebody's loose sword there. The angle has y up, like the rest of the stage.
func _lay(id: int, middle: Vector2, angle: float, near: float) -> void:
	var big := _tall / Cast.PIXELS
	var sword := _blade(id)
	sword.visible = true
	sword.position = _at(middle - Vector2.from_angle(angle) * Hilts.MIDDLE * big, near)
	sword.rotation.z = angle
	sword.scale = Vector3.ONE * big


func _blade(id: int) -> Node3D:
	var bro := maxi(0, FighterModel.bro_of(id))
	if _kinds[id] != bro:
		if _swords[id]:
			_swords[id].queue_free()
		_kinds[id] = bro
		_swords[id] = Hilts.build(Roster.LIST[bro].hilt)
		var light := Hilts.beam(Roster.INKS[id])
		light.transform = Hilts.mouth()
		_swords[id].add_child(light)
		_swords[id].visible = false
		add_child(_swords[id])
	return _swords[id]
