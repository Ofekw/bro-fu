extends RefCounted
# Shakes the pads, each one only for its own player. Like the sound, it listens to the match and never changes it.

const Choice = preload("res://game/ui/choice.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")

# How hard the heavy and the light motor turn, from 0 to 1, and for how many seconds. There are few of these and
# they're far apart, because hands can't tell small differences. Going down is a thump, then the splatter.
const DOWN := [[1.0, 0.6, 0.18], [0.4, 0.6, 0.2]]
const KICK := [[0.7, 0.4, 0.18]]
const KNOCK := [[0.5, 0.4, 0.14]]
const TAP := [[0.2, 0.4, 0.1]]
# Two short shakes, which nothing else does: get out of there.
const RATTLE := [[0.3, 0.6, 0.1], [0.0, 0.0, 0.07], [0.3, 0.6, 0.1]]
# The Bro-Fu fills up in both arms until it goes off. That's a kick, and the hardest one there is follows when its two
# fists meet.
const HUM := [[0.2, 0.3, 0.11], [0.35, 0.45, 0.11], [0.5, 0.6, 0.11], [0.7, 0.8, 0.11]]
# Two blades meet and throw each other back. A sword that's back in its owner's hand clicks into place.
const CLASH := [[0.9, 0.7, 0.16]]
const CLICK := [[0.0, 0.7, 0.04], [0.0, 0.0, 0.05], [0.3, 0.9, 0.07]]
# One they call tears loose and pulls harder and harder on their arm, until it knocks into their palm. So does a hook that
# takes them along.
const PULL := [[0.45, 0.2, 0.06], [0.1, 0.25, 0.12], [0.15, 0.35, 0.12], [0.2, 0.5, 0.12]]
const BLAST := [[1.0, 0.6, 0.5 * Series.BroFu.BURN_TIME], [0.0, 0.3, 0.5 * Series.BroFu.BURN_TIME], [1.0, 1.0, 0.22]]
# A power-up is three steps up, and a sword that's knocked out of their hand is three steps down. If something comes down on
# their head, they're squashed. Unless that was the end, they feel it again when they pop up.
const GAIN := [[0.1, 0.4, 0.06], [0.0, 0.0, 0.04], [0.2, 0.7, 0.06], [0.0, 0.0, 0.04], [0.4, 1.0, 0.09]]
const LOSS := [[0.8, 0.9, 0.08], [0.0, 0.0, 0.04], [0.4, 0.6, 0.06], [0.0, 0.0, 0.04], [0.1, 0.4, 0.06]]
# If only their beam goes out, that's two small ones. Having it back clicks the way the whole sword does.
const OUT := [[0.3, 0.5, 0.05], [0.0, 0.0, 0.04], [0.1, 0.25, 0.05]]
const SQUASH := [[0.5, 0.4, 0.12]]
const POP := [[0.1, 0.6, 0.08]]
# Whoever springs out of a pit has only just come down in it. It goes still, so that the snap can be felt on its own.
const SNAP := [[0.0, 0.0, 0.03], [0.5, 1.0, 0.06]]
# Winding up for a throw clicks harder from step to step, and then it snaps into place. The throw itself is never lost in that.
const WINDS := [[[0.05, 0.2, 0.05]], [[0.07, 0.3, 0.05]], [[0.09, 0.4, 0.05]], [[0.11, 0.5, 0.05]], [[0.13, 0.6, 0.05]],
	[[0.15, 0.7, 0.05]], [[0.0, 0.0, 0.04], [0.2, 1.0, 0.06]]]
# The whole canyon lands on its back.
const FLAT := [[1.0, 0.8, 0.22]]
const NOTHING := []
# What whoever did it feels, then whoever it happened to.
const FELT := {
	&"ko": [KICK, DOWN],
	&"hit": [TAP, KICK],
	&"rescue": [KICK, KICK],
	&"clash": [KNOCK, KNOCK],
	&"slash": [TAP, NOTHING],
	&"touch": [TAP, TAP],
	&"parry": [KNOCK, TAP],
	&"disarm": [KNOCK, LOSS],
	&"fetch": [CLICK, NOTHING],
	&"snuff": [OUT, NOTHING],
	&"relight": [CLICK, NOTHING],
	&"ping": [NOTHING, TAP],
	&"knock": [TAP, KICK],
	&"boop": [TAP, SQUASH],
	&"stomp": [TAP, SQUASH],
	&"tumble": [KNOCK, NOTHING],
	&"kip": [SNAP, NOTHING],
	&"hook": [PULL, NOTHING],
	&"butt": [KNOCK, KNOCK],
	&"clonk": [TAP, KNOCK],
	&"punt": [TAP, KNOCK],
	&"cast": [TAP, NOTHING],
	&"volley": [TAP, NOTHING],
	&"catch": [TAP, NOTHING],
	&"absorb": [TAP, NOTHING],
	&"perfect": [KNOCK, NOTHING],
	&"thud": [TAP, NOTHING],
	&"return": [TAP, NOTHING],
	&"pickup": [TAP, NOTHING],
	&"perk": [GAIN, NOTHING],
	&"omen": [TAP, NOTHING],
	&"world": [TAP, NOTHING],
	&"split": [TAP, NOTHING],
	&"offer": [TAP, KNOCK],
	&"answer": [HUM, HUM],
	&"beam": [BLAST, BLAST],
	&"fling": [NOTHING, KICK],
	&"rally": [KNOCK, TAP],
	&"swat": [TAP, NOTHING],
	&"heave": [TAP, NOTHING],
	&"hurl": [KNOCK, NOTHING],
	&"carry": [TAP, NOTHING],
	&"burrow": [TAP, NOTHING],
	&"hand": [TAP, NOTHING],
	&"rise": [KNOCK, NOTHING],
	&"pick": [TAP, NOTHING],
	&"rev": [TAP, NOTHING],
	&"boing": [KNOCK, NOTHING],
	&"bet": [TAP, NOTHING],
	&"paid": [TAP, NOTHING],
}
# How far up a rock can hang and still be somebody's problem, and how far away dynamite can.
const LOOK_UP := 480.0
const TOO_CLOSE := 1.5 * Series.Blast.REACH
# A step that has another behind it runs on this much longer, so a slow computer leaves no gap between them.
const OVERLAP := 0.05

# The RUMBLE setting, from 0 to 1.
var level := 1.0
# Takes a pad, both strengths and the seconds. Tests listen here.
var shake: Callable = _shake
var series: Series
var _controls: Controls
# The strongest jolt each pad is due this tick.
var _due := {}
# Per pad, the steps left of its jolt, the running one first, and how long that one still runs.
var _running := {}
# Who has cut whom, or come down on their head. The blow comes once the picture moves on.
var _cuts: Array[Vector2i] = []
# Who's flat.
var _flat: Array[int] = []
# How often everyone's wind-up has clicked so far.
var _clicks: Dictionary[int, int] = {}
# Who has hold of a wall.
var _grips: Array[int] = []
# Whether the canyon has hit something since it began to turn.
var _banged := false
# Who gets the switch for the next gun, and how long until it's there.
var _next := -1
var _flies := 0.0


func _init(controls: Controls) -> void:
	_controls = controls


func event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		# Swords, not fists. An empty gun that's thrown is nothing to feel either.
		&"clash" when value == 1:
			_feel(actor, CLASH)
			_feel(target, CLASH)
		&"throw" when value: _feel(actor, TAP)
		&"slash" when value == 2: _feel(actor, KNOCK) # The big one of three.
		&"recall" when value: _feel(actor, PULL)
		&"boop" when series: _flat.append(target)
		&"fetch" when value == 2: _feel(actor, KNOCK)
		&"ko" when series and series.how in [&"slash", &"sword", &"stomp", &"ram"]:
			# They've felt a slash already, when it got to them, and so they have the boots.
			if series.how in [&"sword", &"ram"]:
				_feel(actor, TAP)
				_feel(target, TAP)
			_cuts.append(Vector2i(actor, target))
			return
		&"world": _banged = false
		# When the whole canyon falls over, it hits the ground before it has finished turning, and it locks upright before
		# that too.
		&"bang":
			_banged = true
			_everyone(FLAT if value else KNOCK)
		&"turned" when _banged: pass
		# The whole canyon locks into place, something goes through it, or the bell strikes for sudden death.
		&"turned", &"blast", &"smash", &"sudden": _everyone(KNOCK)
		&"beam": _everyone(KICK)
		# The last seconds of a map, which pay double, and a giant stone head that comes down.
		&"double", &"slam": _everyone(TAP)
		&"waver":
			_break_off(actor)
			_break_off(target)
		&"unhook" when not value: _break_off(actor)
		&"loose":
			for body: Fighter in series.fighters:
				if body.hp > 0 and _hangs_over(body):
					_feel(body.id, RATTLE)
		# Get away from it.
		&"fuse": _around(at, TOO_CLOSE, RATTLE)
		&"hum": _around(at, 1.5 * value, RATTLE)
		&"boom": _around(at, 3.0 * value, KNOCK)
		&"remote":
			_next = actor
			_flies = Choice.FLY
	if FELT.has(kind):
		_feel(actor, FELT[kind][0])
		_feel(target, FELT[kind][1])


# Someone joined or asked which seat is theirs.
func greet(id: int) -> void:
	_feel(id, KNOCK)


# Lets whoever changes the setting feel what it does.
func sample(pad: int) -> void:
	_jolt(pad, DOWN)


func tick(dt: float) -> void:
	# Whoever is out may have looked away, but there's something to do again.
	if _flies > 0.0:
		_flies -= dt
		if _flies <= 0.0:
			_feel(_next, TAP)
	if _cuts and series.freeze <= 0.0001:
		for cut: Vector2i in _cuts:
			_feel(cut.x, FELT[&"ko"][0])
			_feel(cut.y, FELT[&"ko"][1])
		_cuts.clear()
	for id: int in _flat.duplicate():
		var fights := series.phase == Series.Phase.PLAY and series.fighters[id].hp > 0
		if fights and series.fighters[id].daze > POP[0][2]:
			continue
		_flat.erase(id)
		if fights:
			_feel(id, POP)
	for body: Fighter in series.fighters if series else []:
		var clicks := body.clicks()
		if clicks > _clicks.get(body.id, 0):
			_feel(body.id, WINDS[clicks - 1])
		_clicks[body.id] = clicks
		# That's a hand on the rock, and they can jump again.
		if body.gripping and body.id not in _grips:
			_grips.append(body.id)
			_feel(body.id, TAP)
		elif not body.hold():
			_grips.erase(body.id)
	for pad: int in _running.keys():
		_running[pad][1] -= dt
		if _running[pad][1] > 0.001:
			continue
		var steps: Array = _running[pad][0].slice(1)
		if steps:
			_play(pad, steps)
		else:
			_running.erase(pad)
	for pad: int in _due:
		# A tap never cuts a kick short.
		if not _running.has(pad) or _strength(_due[pad]) >= _strength(_running[pad][0]):
			_play(pad, _due[pad])
	_due.clear()


func _everyone(jolt: Array) -> void:
	for id: int in _controls.seats.size():
		_feel(id, jolt)


# Everyone who's still in and this close to it.
func _around(at: Vector2, reach: float, jolt: Array) -> void:
	for body: Fighter in series.fighters:
		if body.hp > 0 and series.arena.delta(body.center(), at).length() < reach:
			_feel(body.id, jolt)


# Leaves a hum or a pull at the step it's in, which soon runs out.
func _break_off(id: int) -> void:
	var now: Array = _running.get(_controls.seats[id].source, [NOTHING])
	if now[0] and now[0][-1] in [HUM[-1], PULL[-1]]:
		now[0] = now[0].slice(0, 1)


# Whether the rock that has just come loose will land on them if they stay there. A ledge in between would catch it.
func _hangs_over(body: Fighter) -> bool:
	var up := Vector2(0, -LOOK_UP * series.arena.down)
	var cover := series.arena.shot_cover(body.center(), up, 4)
	return cover.fraction <= 1 and series.boulder.rock.hits(Rect2(body.center() + up * cover.fraction, Vector2.ZERO).grow(8))


func _feel(id: int, jolt: Array) -> void:
	if id >= 0:
		_jolt(_controls.seats[id].source, jolt)


func _jolt(pad: int, jolt: Array) -> void:
	# The keyboard and the CPUs have numbers below 0.
	if pad >= 0 and _strength(jolt) > _strength(_due.get(pad, NOTHING)):
		_due[pad] = jolt


# How hard a jolt still gets.
func _strength(steps: Array) -> float:
	return steps.reduce(func(most: float, step: Array) -> float: return maxf(most, step[0]), 0.0)


func _play(pad: int, steps: Array) -> void:
	_running[pad] = [steps, steps[0][2]]
	if level <= 0.0:
		return
	# A motor shakes with the square of its speed, so half the setting takes more than half the speed.
	var speed := sqrt(level)
	shake.call(pad, steps[0][0] * speed, steps[0][1] * speed, steps[0][2] + (OVERLAP if steps.size() > 1 else 0.0))


# Godot's own call does nothing on the web, so there the browser is asked. One that can't shake a pad does nothing.
static func _shake(pad: int, heavy: float, light: float, seconds: float) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval('navigator.getGamepads()[%d]?.vibrationActuator?.playEffect?.("dual-rumble", {strongMagnitude: %.2f, weakMagnitude: %.2f, duration: %d})?.catch(() => {})'
			% [pad, heavy, light, roundi(seconds * 1000)], true)
	else:
		Input.start_joy_vibration(pad, light, heavy, seconds)
