extends "res://game/ui/moves.gd"
## What they do with a sword on the stage of the controls guide. One cut or a pair of boots on the head is the end of somebody,
## unless two swords meet. A sword that was thrown comes back when it's called, and whoever has none still has their fists.

const Fighter = preload("res://game/fighter.gd")
const Hilts = preload("res://game/view/crew/hilts.gd")
const Marker = preload("res://game/ui/marker.gd")
const Pancake = preload("res://game/view/crew/pancake.gd")
const Star = preload("res://game/ui/star.gd")
const Sword = preload("res://game/sword.gd")
const Victim = preload("res://game/ui/victim.gd")

# When they slash or punch. The first time is there right away for whoever has just pressed the button, and only meets air if
# nobody is close yet. The second time somebody else swings as well and their swords meet, or they lose theirs. The third one is
# their end. And how long all of that takes.
const CUTS := [0.06, 0.8, 2.4]
const DUEL := 4.0
# How long before the one that counts it begins, if nobody has asked for it.
const CALM := 0.35
# How much closer they come for the last cut, and where somebody stands who has just been thrown back or lost their sword.
const CLOSER := 0.6
const SHOVED := 4.6
# How far two swords that meet throw whoever pressed the button back, and how long that takes.
const RECOIL := 0.55
const BOUNCES := 0.3
# How long a picture without a skull shows what has just happened to somebody, and where the skull then hangs, seen from the boots
# of whoever has been cut in two or trodden flat. Halves fly on the way the blade went, so there it keeps to the other side.
const SPLASH := 0.1
const SKULL := Vector2(-2.3, 4.3)
const SQUASHED := Vector2(-0.6, 1.0)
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
# When he starts to slash at nothing after that, how long it is from one to the next, and how long he stands there once his sword is
# back. It takes as many as put it out.
const WASTES := DUEL - 0.2
const HASTE := 0.4
const RELIEF := 0.55
# Where a sword comes down behind the attacker, how long it's in the air and how high it gets, at which angle it sticks in the
# ground, with y up, how deep, and how far behind everybody it is, so it never hides a face.
const AWAY := -4.0
const WHIRLS := 0.7
const SOARS := 2.6
const STICKS := -1.9
const SINKS := 0.6
const BEHIND := -1.6
# When a thrown sword leaves the hand, because by then they're wound up all the way, how long it's in the air and how high its arc
# gets. How high up it hits the rock, and how deep it gets into it.
const FLINGS: float = CUTS[0] + Fighter.WIND_TIME + FighterModel.FLASHES
const SAILS := 0.6
const LOBS := 1.6
const LODGED := 1.0
const DEEP := 0.8
# When they hold the button again, when that has torn it loose, when it cuts whoever is in its way, when they have it, and how long
# all of it takes.
const CALLS := 2.2
const LOOSE: float = CALLS + Fighter.CALL_TIME
const KILLS: float = LOOSE + 0.28
const HAS: float = LOOSE + 0.5
const HURLS := 4.3
const HURLING := [[CUTS[0], Act.IDLE, Vector2.ZERO, 1.0], [HURLS, Act.IDLE, Vector2.ZERO, 1.0]]
# How high the shoulder is that they call it from.
const SHOULDER := 2.4
# Whoever is cut by a sword on its way back falls towards whoever has called it: how much of their speed the halves keep, sideways
# and up, and how close they get.
const NEARBY := Vector2(0.15, 0.36)
const KEEPS := 1.3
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
# How big the tag over somebody without a sword is.
const TAG := 2.0

# How much of the scene is left out at its beginning, because nobody has to wait for it.
var _ahead := 0.0
# Whoever has no sword right now and gets the tag with the fist, or -1, and how high their head is, in units.
var _bare := -1
var _top := 0.0
# Whoever is out and gets the skull, or -1, what it hangs above, and whether they've been killed in this scene.
var _out := -1
var _head := Vector3.ZERO
var _slain := false
# How high the head is that they're about to jump on, and how high their boots still are once he's flat.
var _lid := 3.2
var _soles := 0.5
var _rules: Rules
# A loose sword for everybody, and whose hilt it has.
var _swords: Array[Node3D] = [null, null, null, null]
var _kinds: Array[int] = [-1, -1, -1, -1]
var _victim := Victim.new()
var _star := Star.new()


func _init() -> void:
	super()
	add_child(_victim)
	add_child(_star)


func chores() -> Array[Callable]:
	var list := super()
	for id: int in 4:
		list.append(_blade.bind(id))
	return list


func tick(dt: float, still: bool) -> void:
	_bare = -1
	_out = -1
	_put_away()
	if drill.turn != _turn or not _rules:
		_rules = options.bared() as Rules
		_slain = false
		if still:
			_victim.clear()
		else:
			_victim.sink()
	options = _rules
	super(dt, still)
	_count(dt)
	if not still:
		_victim.tick(dt)
		_star.tick(dt)
	# Until somebody tries it, the page says what matters most.
	if drill.at == Move.SLASH and not options.disarms and not drill.goes():
		drill.extra = 1


func rest(dt: float, still: bool) -> void:
	_put_away()
	_victim.clear()
	_star.clear()
	_slain = false
	super(dt, still)


func _put_away() -> void:
	for sword: Node3D in _swords:
		if sword:
			sword.visible = false


func _pose(move: int) -> float:
	match move:
		Move.SLASH:
			return CUTS[2] + Sword.LANDS + 0.2
		Move.THROW:
			return FLINGS + SAILS * 0.5
		Move.DROP:
			return STRUCK + 0.9
		Move.PUNCH:
			return CUTS[1] + WINDS + HITTING + 0.01
	return super(move)


func _start(move: int, rushed: bool) -> void:
	super(move, rushed)
	_ahead = 0.0
	if _still or move not in [Move.SLASH, Move.THROW, Move.PUNCH]:
		return
	if rushed:
		# From where the scene is, even if they are still on their way back from the last time.
		_slip.x = _spot.x - _put(0.0).x
		_spot.x = _put(0.0).x
		_from = _spot
	if move == Move.THROW:
		return
	if not rushed:
		_ahead = CUTS[1] - CALM
	elif _stands(1 if move == Move.SLASH else 3):
		_ahead = CUTS[1] - CUTS[0]


# Whether that one is close enough for the first blow.
func _stands(step: int) -> bool:
	var id := (_id + step) % 4
	if not cast.hired(id):
		return false
	var actor := cast.hire(id)
	return actor.model.visible and actor.act in [Act.IDLE, Act.RUN] and absf(actor.model.position.x - _put(BESIDE).x) < 2.0 * _k


# Whoever it takes comes running.
func _wait(dt: float) -> void:
	super(dt)
	var since := drill.played + _led
	if drill.at in [Move.SLASH, Move.THROW]:
		_enter(1, _put(BESIDE).x, 1.0, since, dt)
	elif drill.at == Move.PUNCH:
		_enter(3, _put(BESIDE).x, 1.0, since, dt)
		# Theirs flies away before it begins.
		_bare = _id
		cast.hire(_id).model.figure.armed = 0.0
		_whirl(0, _spot, 1.0, AWAY, maxf(0.0, since) / Drill.LEADS * WHIRLS, 0.0)


func _act(move: int, dt: float) -> void:
	match move:
		Move.SLASH:
			_duel(dt)
		Move.THROW:
			_hurl(dt)
		Move.PUNCH:
			_box(dt)
		Move.DASH:
			_dodge(_dash_about(dt), dt)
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


# The steps of a fight. With a battery in his sword he goes on slashing until it's out, and waits until it's back.
func _fight() -> Array:
	var misses := options.battery
	if not misses:
		return DUELS
	var steps := DUELS.slice(0, 7) + [[WASTES, Act.IDLE, Vector2.ZERO, 1.0]]
	for i: int in misses - 1:
		steps.append([WASTES + HASTE * (i + 1), Act.IDLE, Vector2.ZERO, 1.0, true])
	steps.append([WASTES + HASTE * (misses - 1) + Sword.SLASH_TIME + Sword.OUT_TIME + RELIEF, Act.IDLE, Vector2.ZERO, 1.0, true])
	return steps


# When both swing, their swords meet and throw both of them back. Whoever doesn't swing is cut in two, or only loses his sword the
# first time, if that's how they play.
func _duel(dt: float) -> void:
	var robs := options.disarms
	var misses := options.battery
	var beat := _walk(_cut(_fight(), 1), dt) + _ahead
	var actor := cast.hire(_id)
	var meets: float = CUTS[1] + Sword.LANDS
	var kills: float = CUTS[2] + Sword.LANDS
	var cuts: Array = CUTS + range(misses).map(func(i: int) -> float: return WASTES + HASTE * i)
	for cut: float in cuts:
		if Demo.passes(cut, beat, dt):
			_say(&"slash", _chest(_spot))
		if beat < cut:
			# Another press is the next one, once there's somebody to hit or nobody any more.
			if cut >= WASTES or _stands(1):
				drill.next = cut - _ahead
			break
		var since := beat - cut
		if cut == CUTS[1] and beat >= meets and not robs:
			actor.model.clash(beat - meets)
		else:
			# The blade stands still in whoever it kills, like the rest of the picture.
			actor.model.swing(maxf(Sword.LANDS, since - Victim.STILL) if cut == CUTS[2] and beat >= kills else since)
		# From one slash at nothing to the next it takes as long as in a match.
		if since < (Sword.REST if cut >= WASTES else Sword.LANDS + (Fighter.LOCK_TIME + BOUNCES if cut == CUTS[1] else 0.0)):
			_carry_on()
			break
	if misses:
		var dries := Demo.waste(actor.model, misses, WASTES, HASTE, beat)
		if beat >= dries and beat < dries + Sword.OUT_TIME:
			_carry_on()
	var beside := _put(BESIDE)
	var shoved := _put(SHOVED)
	var other := (_id + 1) % 4
	drill.extra = int(beat >= CUTS[2] - 0.5) + int(misses > 0 and beat >= WASTES - 0.3)
	if robs and beat >= meets and cast.hired(other):
		cast.hire(other).model.figure.armed = 0.0
	if beat < meets:
		_slain = false
		var rival := _enter(1, beside.x, 1.0, beat - _ahead + _led, dt)
		if rival and not robs and beat >= CUTS[1]:
			rival.model.swing(beat - CUTS[1])
	elif beat < kills:
		_slain = false
		var gone := beat - meets
		# Blade across blade they push for a moment before it throws them back.
		var back := ease(clampf((gone - (0.0 if robs else Fighter.LOCK_TIME)) / BOUNCES, 0.0, 1.0), 0.4)
		var rival := _other(1, beside.lerp(shoved, back), Act.IDLE, -1.0)
		if rival and robs:
			rival.model.rob(gone, Vector2.RIGHT, Vector2(-0.6, -0.8))
			_bare = other
		elif rival:
			rival.model.clash(gone)
			# It's no step of its own, because whoever walks to the left turns round.
			actor.to.x -= RECOIL * _k * back * (1.0 - clampf((beat - CUTS[2] + 0.5) / 0.2, 0.0, 1.0))
	else:
		_slay(1, shoved, -1.0, &"slash", Vector2.RIGHT, beat - kills, Victim.STILL + SPLASH)
		# Once it's about the battery, nobody has to know any more who has killed whom.
		if misses and beat >= WASTES - 0.3:
			_out = -1
	# It goes with whoever has lost it.
	if robs and beat >= meets and beat < kills:
		_whirl(1, beside, -1.0, AWAY, beat - meets, dt)
	if Demo.passes(meets, beat, dt):
		if robs:
			_say(&"disarm", _chest(beside))
			_say(&"lost", _chest(beside), 0, 1)
		else:
			var between := _chest(_spot.lerp(beside, 0.5) + Vector2(0, _k))
			_say(&"clash", between)
			_star.clash(between + Vector3(0, 0, BEHIND), Victim.large(actor.model), _id, other)
	if Demo.passes(kills, beat, dt):
		_say(&"cut", _chest(shoved), 0, 1)


# They hold the button until they're wound up all the way, and it flies over whoever stands there and sticks in the rock behind him.
# When they hold it again, it tears itself loose and comes straight back, right through him.
func _hurl(dt: float) -> void:
	var beat := _walk(HURLING, dt)
	var actor := cast.hire(_id)
	var model := actor.model
	var big := _tall / Cast.PIXELS
	drill.extra = int(beat >= FLINGS) + int(beat >= CALLS - 0.1)
	if beat >= CUTS[0] and beat < FLINGS or beat >= CALLS and beat < HAS:
		drill.press(Move.THROW)
	if beat >= FLINGS + SAILS and beat < CALLS:
		drill.next = CALLS
	elif beat < HAS:
		# Nobody throws again before they have it back.
		_carry_on()
	var goal := _put(TARGET, LODGED)
	var rises := Vector2(0, 4.0 * LOBS * _k)
	var rests := goal - (goal - _put(0.0, WAIST) - rises).normalized() * (_reach() - DEEP)
	var leaves := (rests - _put(0.0, WAIST) + rises).normalized()
	var aim := leaves * Vector2(1, -1)
	var there := (rests - _put(0.0, SHOULDER)) * Vector2(1, -1)
	if beat >= CUTS[0] and beat < FLINGS:
		var held: float = beat - CUTS[0]
		var full := held - Fighter.WIND_TIME
		var wound := clampf((held - Fighter.TAP) / (Fighter.WIND_TIME - Fighter.TAP), 0.0, 1.0)
		model.wind(wound, 1.0 - full / FighterModel.FLASHES if full >= 0.0 else 0.0)
	if beat >= CUTS[0] and beat < FLINGS + FighterModel.HURL:
		actor.aim = aim
	if Demo.passes(FLINGS, beat, dt):
		model.throw()
		_say(&"sling", _chest(_spot))
	if beat >= FLINGS and beat < HAS:
		var hand := Cast.hands(_at(_put(0.0)), _tall, aim)
		# Its hilt is in their hand when it leaves.
		var from := Vector2(hand.x, hand.y) + leaves * Hilts.MIDDLE * big
		var share := clampf((beat - FLINGS) / SAILS, 0.0, 1.0)
		var middle := from.lerp(rests, share) + rises * share * (1.0 - share)
		var angle := (rests - from + rises * (1.0 - 2.0 * share)).angle()
		var near := -0.4
		model.figure.armed = 0.0
		if beat < CALLS:
			# The tag waits until they stand still again after throwing.
			if beat >= FLINGS + FighterModel.HURL:
				_bare = _id
		else:
			# Here it would hide the hand they call it with.
			var tug := minf(1.0, (beat - CALLS) / Fighter.CALL_TIME)
			actor.aim = there.normalized()
			model.beckon(beat - CALLS, there, tug if beat < LOOSE else 0.0, beat - LOOSE if beat >= LOOSE else -1.0)
			if beat < LOOSE:
				angle += 0.06 * tug * sin(beat * 90.0)
			else:
				# It stops for a moment in whoever it kills, like everything else then.
				var flown := minf(beat, KILLS) - LOOSE + maxf(0.0, beat - KILLS - Victim.STILL)
				var back := ease(flown / (HAS - LOOSE - Victim.STILL), 1.6)
				var open := model.transform * model.palm()
				var palm := Vector2(open.x, open.y)
				var trails := (rests - palm).angle()
				# The hilt comes first.
				angle = lerp_angle(angle, trails, smoothstep(0.0, 0.4, back))
				middle = rests.lerp(palm + Vector2.from_angle(trails) * Hilts.MIDDLE * big, back)
				near = lerpf(near, -0.05, back)
		_lay(_id, middle, angle, near)
	elif beat >= HAS:
		model.seize(beat - HAS, there)
	var hole := _at(goal, 0.6)
	if Demo.passes(FLINGS + SAILS, beat, dt):
		_say(&"stick", hole)
		canyon.crumble(hole, 0.5 * _k, 5, true)
	if Demo.passes(LOOSE, beat, dt):
		_say(&"recall", hole)
		canyon.crumble(hole, 0.3 * _k, 3, true)
	if Demo.passes(HAS, beat, dt):
		_say(&"fetch", _chest(_spot))
	var beside := _put(BESIDE)
	if beat < KILLS:
		_slain = false
		_enter(1, beside.x, 1.0, beat + _led, dt)
	else:
		_slay(1, beside, -1.0, &"sword", Vector2.LEFT, beat - KILLS, 0.3)
	if Demo.passes(KILLS, beat, dt):
		_say(&"cut", _chest(beside), 0, 1)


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


# Down on somebody's head, however high that is, and down with him until he's flat. Then up again and on to the ledge. They stretch
# as they push off, so they don't go as high as before, or their own head would be behind the signs.
func _bounce() -> Array:
	var high := _lid + CLEARS
	var leaves := STRUCK + Victim.STILL + Pancake.HELD
	return [
		[1.5, Act.LEAP, Vector2(UNDER, high), 0.5],
		[1.64, Act.TUCK, Vector2(UNDER, high), 1.0, true],
		[STRUCK, Act.BOOTS, Vector2(UNDER, _lid), 1.0],
		[STRUCK + Pancake.FLATTENS, Act.PERCH, Vector2(UNDER, _soles), 0.5],
		[leaves, Act.PERCH, Vector2(UNDER, _soles), 1.0],
		[leaves + 0.27, Act.LAUNCH, Vector2(UNDER * 0.4, high - 0.3), 0.5],
		[leaves + 0.52, Act.FALL, Vector2(SHELVED, SHELF), 2.0],
		[leaves + 0.62, Act.LAND, Vector2(SHELVED, SHELF), 1.0],
		[leaves + 1.32, Act.IDLE, Vector2(SHELVED, SHELF), 1.0],
	]


# Boots on the head are the end of somebody, and whoever jumped bounces off. Once he's out of the way, there's a skull.
func _stomp(beat: float, dt: float) -> void:
	drill.extra = int(beat >= DROP[-1][0])
	var under := _put(UNDER)
	if Demo.passes(STRUCK, beat, dt):
		_say(&"stomp", _at(under + Vector2(0, _lid * _k)))
	if beat >= STRUCK:
		var jumper := cast.hire(_id)
		if jumper.act == Act.PERCH:
			# The picture stands still for a moment, and so do their knees.
			jumper.into = maxf(0.0, beat - STRUCK - Victim.STILL)
		_slay(1, under, 1.0, &"stomp", Vector2.DOWN, beat - STRUCK, 0.5)
		return
	_slain = false
	var rival := _enter(1, under.x, -1.0, beat - COMES, dt)
	if rival:
		_lid = Lineup._crown(rival.model) * rival.model.scale.y / _k
		_soles = Victim.treads(rival.model) / _k


# Somebody throws their sword at them from the right, and they dash right through it.
func _dodge(beat: float, dt: float) -> void:
	var sniper := _put(SNIPER)
	var from := Cast.hands(_at(sniper), _tall, Vector2.LEFT)
	var pace := SLOW * _k
	var flings := PASSES - (from.x - _put(0.15).x) / pace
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
	if Demo.passes(PASSES, beat, dt):
		_say(&"dodge", _chest(_spot))


# The tag of whoever has no sword, right above their head, or the skull of whoever has just been killed.
func _count(dt: float) -> void:
	var out := _out >= 0
	var who := _out if out else _bare
	var on := out or who >= 0 and cast.there(who)
	var tag := drill.tag
	var fresh := drill.tagged <= 0.0 or on and (tag.id != who or tag.lone != out)
	# A sword that's back needs no sign any more.
	drill.tagged = move_toward(drill.tagged, float(on), dt / (0.2 if on or tag.lone else 0.05))
	if on:
		tag.id = who
		tag.lone = out
		tag.by = _id if out else -1
		tag.holds = Marker.Holds.NOTHING if out else Marker.Holds.FISTS
		tag.exposed = not out
	if drill.tagged <= 0.0 or not tag.lone and not cast.there(tag.id):
		return
	tag.tick(dt, _still)
	tag.zoom = TAG
	tag.measure(dt)
	if tag.lone:
		tag.at = canyon.on_screen(_head) - Vector2(0, tag.half.y + 12.0)
		return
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
	Cast.lay(_blade(id), _at(middle, near), angle, _tall)


func _blade(id: int) -> Node3D:
	var bro := FighterModel.bro_of(id)
	if _kinds[id] != bro:
		if _swords[id]:
			_swords[id].queue_free()
		_kinds[id] = bro
		_swords[id] = Cast.loose(id)
		_swords[id].visible = false
		add_child(_swords[id])
	return _swords[id]


# Somebody is cut in two or trodden flat where he stands. From then on only his remains are there, and after "late" seconds a
# skull beside the stone of whoever did it.
func _slay(step: int, spot: Vector2, side: float, how: StringName, way: Vector2, gone: float, late: float) -> void:
	var id := (_id + step) % 4
	if not _slain:
		var rival := _other(step, spot, Act.IDLE, side)
		# Without motion he still has to get there.
		if not rival or _still and absf(rival.model.position.x - spot.x) > 0.1:
			return
		var model := rival.model
		_slain = true
		var cut := how != &"stomp"
		_head = _at(spot + (SKULL * Vector2(signf(way.x), 1) if cut else SQUASHED) * _k)
		if how == &"sword":
			_victim.fall(model, id, how, way, NEARBY, Vector2(_put(KEEPS).x, Victim.ROOM.y))
		else:
			_victim.fall(model, id, how, way)
		if _still:
			# The halves have just come apart, and whoever is flat has his face back up.
			_victim.skip(0.25 if cut else 0.5)
		else:
			_star.kill(_chest(spot) + Vector3(0, 0, BEHIND), Victim.large(model), id, way)
		model.visible = false
		_came[id] = INF
	if gone >= late or _still:
		_out = id
