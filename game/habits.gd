## How somebody the computer plays for fights with a sword. The rules are the same for everyone. What differs is how late they
## see what others do, how often they get something right, and what they make of a chance.
extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const Perks = preload("res://game/perks.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
# How long they wander one way before they turn round, and the same in a panic.
const STROLL := Vector2(0.4, 0.9)
const PANIC := Vector2(0.15, 0.3)
# How far ahead they see that somebody will be close enough for a slash, in how many looks, and from when on there's no
# stopping it.
const AHEAD := 0.35
const LOOKS := 7
const SURE := 0.15
# How long after its moment a slash still comes, if something else was more important right then.
const OVER := 0.05
# How soon they think again about somebody they've let go by, and about somebody who has turned back.
const AGAIN := 0.4
const FOOLED := 0.2
## How often CRACKED taps Throw when a sword that can blow up only just misses.
const DEFT := 0.6
# How close somebody who slashes into nothing has to be for them to keep away until that sword goes out, and for how long at most.
# Closer than the third of these they dash away, and with no room left behind them they dash past from this far.
const KEEPS_OFF := 230.0
const SITS_OUT := 1.5
const PRESSED := 84.0
const CORNERED := 170.0
# How often anybody with a hook flies to their sword at least, because that's what they have it for. If somebody who can slash is
# this close to where they'd go, only the most daring do, and only this often.
const HOOKS := 0.7
const WIDE_OF := 90.0
const HEADLONG := 0.5
# How near they go to their partner to bring them back, and what share of the time they need for it is enough for them.
const THERE := 10.0
const NERVE := 0.4

# One habit a line, for CHILLER, TRY-HARD and CRACKED. Unless it says otherwise, that's how much of it they do compared with
# CRACKED.
const TABLE := {
	# How many ticks late they see everyone else, and how much of that they make up for by guessing.
	&"late": [18, 16, 0],
	&"guess": [0.5, 1.0, 1.0],
	# How often they send a flying sword back or press Throw again at the right moment, how many seconds they need before they
	# could send back another, and how often they dash through one.
	&"sharp": [0.16, 0.3, 1.0],
	&"rest": [5.0, 2.5, 0.0],
	&"nimble": [0.2, 0.8, 1.0],
	# How often they slash at somebody who's about to be close enough, and by how many seconds they get the moment wrong.
	# CRACKED only slashes once somebody's there. How many seconds it takes them to slash again, how long they keep back after
	# it, and how long before they go in again.
	&"eager": [0.5, 0.8, 0.0],
	&"timing": [0.2, 0.1, 0.0],
	&"pause": [Vector2(0.4, 0.9), Vector2(0.4, 0.9), Vector2.ZERO],
	&"back_off": [0.5, 1.2, 1.0],
	&"patience": [0.5, 0.8, 1.0],
	# How often they keep away from somebody who slashes into nothing until that sword goes out.
	&"waits": [0.0, 0.8, 1.0],
	# How often they throw, and how far beside.
	&"tosses": [0.7, 1.0, 1.0],
	&"wild": [4.0, 2.6, 1.0],
	# Waiting beside a lost sword, jumping onto heads, dashing for things and dashing right through people.
	&"lurks": [0.0, 1.0, 1.0],
	&"dives": [0.05, 1.0, 1.0],
	&"snatch": [0.3, 1.0, 1.0],
	&"through": [0.3, 1.0, 1.0],
	# How long they look around at the start.
	&"opening": [1.3, 1.6, 1.0],
	# How far they keep from the walls that close in at the end.
	&"wary": [0.4, 1.0, 1.0],
	# How many seconds it takes them to see where their sword is once it's knocked away, and once they've thrown it.
	&"wits": [Vector2(0.7, 1.3), Vector2(0.6, 1.1), Vector2.ZERO],
	&"gaze": [Vector2(0.3, 0.6), Vector2(0.2, 0.45), Vector2.ZERO],
	# How many seconds they leave a person alone who's off their feet or without a sword.
	&"mercy": [2.4, 0.0, 0.0],
	# How often they notice in time that a sword hums and is about to blow up.
	&"heeds": [0.25, 0.85, 1.0],
	# Whether they wander about while they wait. Whether they hop when they're happy, and panic when their sword is gone.
	&"ambles": [true, true, false],
	&"jolly": [true, false, false],
	# While the canyon lies on its back: the odds of doing nothing, hopping, dashing or hitting back at what comes at them.
	&"answers": [[0.7, 0.15, 0.1, 0.05], [0.4, 0.2, 0.2, 0.2], [0.2, 0.25, 0.25, 0.3]],
	# How often they notice in time that somebody is about to land on their head.
	&"looks_up": [0.1, 0.5, 0.9],
	# How often they press Jump just as they come down in a pit, to spring straight out of it.
	&"kips": [0.1, 0.35, 0.9],
	# How often they call a sword they've thrown back instead of running for it.
	&"recalls": [0.05, 0.4, 1.0],
}

var late: int
var guess: float
var sharp: float
var rest: float
var nimble: float
var eager: float
var timing: float
var pause: Vector2
var back_off: float
var patience: float
var waits: float
var tosses: float
var wild: float
var lurks: float
var dives: float
var snatch: float
var through: float
var opening: float
var wary: float
var wits: Vector2
var gaze: Vector2
var mercy: float
var heeds: float
var ambles: bool
var jolly: bool
var answers: Array
var looks_up: float
var kips: float
var recalls: float

## How much longer they don't know where their own sword is.
var puzzled := 0.0
## Whether they'd dash to get this sword back.
var brisk := true
## Whether the sword they've been waiting for has just gone out, so now's the time.
var goes_in := false

# Their own dice, so that having habits changes nothing about how CRACKED plays.
var _dice := RandomNumberGenerator.new()
var _clock := 0.0
var _body: Fighter
var _armed := true
# Whether they mean to call back the sword they've just thrown, and whether they'd fly to it right through somebody.
var _calls := false
var _headlong := false
# Until when they leave somebody alone, and from when they'd send a sword back again.
var _until: Dictionary[int, float] = {}
var _fresh_at := 0.0
# Since when somebody has been slashing into nothing, and whether they mean to wait until that sword goes out.
var _wastes_since := INF
var _sits_out := false
# Which way they wander and until when, and when they could hop again.
var _way := 1.0
var _turn_at := 0.0
var _hop_at := 0.0
# When they mean to slash, and until when they've made up their mind about that.
var _swing_at := INF
var _decided := 0.0


func _init(skill: int, key := 0) -> void:
	for habit: StringName in TABLE:
		set(habit, TABLE[habit][skill])
	_dice.seed = key + 1


## Keep track of who has lost what. Comes before every decision, with everyone the way they see them.
func watch(dt: float, game: Series, body: Fighter) -> void:
	_clock += dt
	if _body != body:
		_body = body
		_armed = true
		puzzled = 0.0
		_swing_at = INF
		_until.clear()
	var armed := body.sword.in_hand()
	if armed:
		puzzled = 0.0
	elif _armed:
		puzzled = _among(gaze if body.sword.hot else wits)
		brisk = snatch >= 1.0 or _dice.randf() < snatch
		var keen := maxf(recalls, HOOKS) if body.has(Perks.Perk.HOOK) else recalls
		_calls = body.sword.thrown and (keen >= 1.0 or _dice.randf() < keen)
		_headlong = body.has(Perks.Perk.HOOK) and _dice.randf() < through * HEADLONG
		_turn_at = 0.0
	else:
		puzzled -= dt
	_armed = armed
	if mercy <= 0.0:
		return
	for other: Fighter in game.fighters:
		# Only people need a second chance. Among themselves they don't hold back.
		if other.hp <= 0 or (other.daze <= 0.0 and other.sword.in_hand()) or not game.controls.seats[other.id].used:
			_until.erase(other.id)
		elif not _until.has(other.id):
			_until[other.id] = _clock + mercy


## Whether they'd rather give somebody a second chance.
func spares(rival: Fighter) -> bool:
	return _until.get(rival.id, 0.0) > _clock


## Whether they notice that a sword hums.
func hears() -> bool:
	return _dice.randf() < heeds


## Whether they notice that somebody is about to land on their head.
func looks() -> bool:
	return _dice.randf() < looks_up


## Whether to keep away from somebody this far away who slashes into nothing: soon that one has no sword, and then it's easy.
func keeps_off(rival: Fighter, far: float) -> bool:
	var sword := rival.sword
	goes_in = false
	if not rival.stage.rules.battery or not sword.in_hand() or sword.out > 0.0 or rival.daze > 0.0:
		goes_in = _sits_out and _wastes_since < INF
		_wastes_since = INF
		return false
	if not sword.spent and not (rival.slashing() and far > sword.reach + 2.0 * Fighter.HALF_WIDTH):
		_wastes_since = INF
		return false
	if _wastes_since == INF:
		_wastes_since = _clock
		_sits_out = _dice.randf() < waits
	return _sits_out and _clock <= _wastes_since + SITS_OUT and far <= KEEPS_OFF


## Whether it's long enough since they last sent a sword back.
func fresh() -> bool:
	return _clock >= _fresh_at


func tire() -> void:
	_fresh_at = _clock + rest


## Whether to hold Throw now, so that the sword they've thrown comes back. Not while it may still hit somebody or is about to
## blow up.
func calls(game: Series, body: Fighter) -> bool:
	var sword := body.sword
	if not _calls or puzzled > 0.0 or not sword.thrown or sword.in_hand():
		return false
	if sword.called or body.tow:
		return true
	if sword.hot or (game.perks and game.perks.hums(sword)):
		return false
	# Once they've made up their mind to fly there, they do.
	_headlong = _headlong or not body.has(Perks.Perk.HOOK) or _free_to_fly(game, body)
	return _headlong


## Whether they have little to lose with a throw: there's another one in their other hand, or they can fly right after it.
static func carefree(body: Fighter) -> bool:
	return (body.other != null and body.other.in_hand()) or body.has(Perks.Perk.HOOK)


# Whether nobody would be waiting for them with a sword on the way to theirs.
static func _free_to_fly(game: Series, body: Fighter) -> bool:
	var way := game.arena.delta(body.center(), body.sword.pos)
	for rival: Fighter in game.fighters:
		if rival.hp <= 0 or rival.side == body.side or rival.daze > 0.0 or not rival.sword.in_hand():
			continue
		var gap := game.arena.delta(body.center(), rival.center())
		if gap.distance_to(Geometry2D.get_closest_point_to_segment(gap, Vector2.ZERO, way)) < WIDE_OF:
			return false
	return true


## How many seconds it is until somebody this far away is within [param reach], if we both carry on like this, or INF if that
## isn't soon. [param pull] is how much faster they fall than we do.
static func meets(gap: Vector2, speed: Vector2, pull: float, reach: float) -> float:
	for i: int in LOOKS + 1:
		var time := AHEAD * i / LOOKS
		if (gap + speed * time + Vector2(0, 0.5 * pull * time * time)).length() <= reach:
			return time
	return INF


## Whether to slash now at somebody who'll be close enough this soon, or INF if they won't be. People see that coming and time
## their slash for it, more or less well. Some they let go by, but nobody who can't slash back, and at the last moment there's no
## stopping it any more.
func swings(soon: float, helpless := false) -> bool:
	if _clock > _swing_at + OVER:
		_swing_at = INF
	if _clock >= _swing_at:
		_swing_at = INF
		_decided = _clock + _among(pause)
		return true
	if _swing_at < INF:
		if soon == INF and _swing_at - _clock > SURE:
			_swing_at = INF
			_decided = _clock + FOOLED
	elif soon < INF and (helpless or _clock >= _decided):
		_decided = _clock + soon + AGAIN
		if helpless or _dice.randf() < eager:
			_swing_at = maxf(_clock, _clock + soon + _dice.randfn(0.0, timing))
	return false


## Whether a sword of theirs has just gone past somebody who'd still get it if it blew up right now.
static func just_missed(game: Series, body: Fighter) -> bool:
	if not body.has(Perks.Perk.BLAST):
		return false
	for sword: Sword in game.swords:
		if sword.owner != body.id or sword.by != body.id or not sword.hot:
			continue
		for rival: Fighter in game.fighters:
			var gap := game.arena.delta(sword.pos, rival.center())
			if rival.hp > 0 and rival.side != body.side and gap.length() < Perks.BLAST * 0.85 and gap.dot(sword.velocity) < 0.0 \
					and game.arena.shot_cover(sword.pos, gap).fraction > 1:
				return true
	return false


## Whether they've lost their head over their sword.
func panics() -> bool:
	return jolly and puzzled > 0.0


## Which way they wander while there's only waiting to do: 1, -1, or 0 for standing still.
func stroll() -> float:
	if not ambles:
		return 0.0
	if _clock >= _turn_at:
		_turn_at = _clock + _among(PANIC if panics() else STROLL)
		_way = -_way
	return _way


## Whether to hop now, out of joy or in a panic.
func hops(body: Fighter) -> bool:
	if not jolly or not body.ground or _clock < _hop_at:
		return false
	_hop_at = _clock + _dice.randf_range(0.4, 0.7)
	return true


## Whether to run for the golden sword. Whoever is nearest to it on each side does, unless they have to fetch their own first.
static func covets(game: Series, body: Fighter) -> bool:
	var gold: Sword = game.job.sword if game.job else null
	if not gold or gold.in_hand() or (gold.hot and game.side_of(gold.by) != body.side):
		return false
	var far := game.arena.delta(body.center(), gold.pos).length()
	if not body.sword.in_hand() and game.arena.delta(body.center(), body.sword.pos).length() < far:
		return false
	return not game.fighters.any(func(mate: Fighter) -> bool:
		return mate != body and mate.side == body.side and mate.hp > 0 and game.arena.delta(mate.center(), gold.pos).length() < far)


## Whether to run to their partner and bring them back: nobody who could stop them may be there long before they're done. They don't
## wait until it's quite safe, because it hardly ever is.
static func revives(game: Series, body: Fighter) -> bool:
	var out := game.fallen(body)
	if not out:
		return false
	var takes := game.arena.delta(body.pos, out.pos).length() / Fighter.SPEED + out.return_in
	return not game.fighters.any(func(rival: Fighter) -> bool:
		return rival.side != body.side and rival.hp > 0 and rival.sword.in_hand() and rival.daze <= 0.0 \
				and game.arena.delta(rival.pos, out.pos).length() / Fighter.SPEED < takes * NERVE)


func _among(span: Vector2) -> float:
	return _dice.randf_range(span.x, span.y)
