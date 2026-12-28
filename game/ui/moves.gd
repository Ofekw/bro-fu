extends Node3D
## The stage of the controls guide. One fighter, big enough to see from across the room, acts out one move at a time,
## with somebody to hit or something to climb. When a player tries a move, their own fighter does it right there. How they get
## about is here, and what they do with a sword is in fencing.gd.

const Canyon = preload("res://game/ui/canyon.gd")
const Cast = preload("res://game/ui/cast.gd")
const Demo = preload("res://game/ui/demo.gd")
const Drill = preload("res://game/ui/drill.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Letters = preload("res://game/ui/letters.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Rules = preload("res://game/rules.gd")
const Shape = preload("res://game/view/shape.gd")
const Act = Cast.Act
const Move = Drill.Move

# A fighter does what a player has just tried, at a point on the screen. The kinds are those of Series.event, plus cling
# and scrape for a hand on a wall. The value of a dash is whether it goes up (-1), level (0) or down (1).
signal acted(kind: StringName, id: int, at: Vector2, value: int)

# What players hear when an act begins. The others are quiet.
const HEARD := {
	Act.LEAP: &"jump", Act.FLIP: &"flip", Act.KICK: &"kick", Act.LAND: &"land", Act.TUCK: &"dive", Act.DASH: &"dash",
	Act.LUNGE: &"punch", Act.CLING: &"cling",
}
# How many pixels tall the fighters are in each move, and in the numbers below. Those grow along with them. When somebody jumps
# they're smaller, because nobody should do that behind the signs up there.
const TALL: Array[float] = [220.0, 168.0, 147.0, 215.0, 180.0, 200.0, 215.0]
const ONCE := 110.0
# Bros take up more room than that. They are shown this much smaller, so everything still happens where the tables say.
const SLIM := 0.86
# The moment that says most about each move, for when nothing may move.
const POSES := {Move.MOVE: 0.05, Move.JUMP: 0.4, Move.DASH: 0.86}
const DEPTH := -0.6
# One number for all of it in the cast, so that nobody leaps from one move to the next.
const PLACE := 20000
# Nobody this far out is in the picture, in units. How fast a runner crosses it, how fast everybody else gets to their
# places, and how long the runner rests in the middle.
const EXIT := 22.8
# Further out than this a body is no longer all in the picture. A dash that somebody tries ends before that.
const SEEN := 18.0
const ENDS := 15.0
const SPRINT := 36.0
const HURRY := 30.0
const STOPS := 0.4
# How long before a move begins they have to be there, and how fast they get to where they belong after skipping ahead.
const READY := 0.15
const GLIDES := 20.0
# How far from the middle a scene may be, if it begins where somebody has pressed a button.
const LEFTMOST := -8.0
const RIGHTMOST := 3.0
# The acts, step by step: when a step ends, what the fighter does, where that takes it, how its height gets there,
# for ease(), and whether it presses the button to begin with.
const JUMP := [
	[0.24, Act.LEAP, Vector2(0, 1.5), 0.5, true],
	[0.62, Act.FLIP, Vector2(0, 2.6), 0.5, true],
	[0.88, Act.FALL, Vector2.ZERO, 2.0],
	[0.98, Act.LAND, Vector2.ZERO, 1.0],
	[1.35, Act.IDLE, Vector2.ZERO, 1.0],
]
# Then at a wall. They hold on to it for as long as they push that way, sliding down slowly, and from there a jump takes them up
# to a ledge that two jumps in the air don't reach.
const GRIPS := [
	[1.65, Act.LEAP, Vector2(HOLD, 2.2), 0.5, true],
	[2.75, Act.CLING, Vector2(HOLD, 1.0), 1.0],
	[3.1, Act.KICK, Vector2(-1.3, LEDGE + 0.4), 0.5, true],
	[3.25, Act.FALL, Vector2(LEDGED, LEDGE), 2.0],
	[3.35, Act.LAND, Vector2(LEDGED, LEDGE), 1.0],
	[4.1, Act.IDLE, Vector2(LEDGED, LEDGE), 1.0],
	[4.25, Act.LEAP, Vector2(-0.6, LEDGE + 0.35), 0.5],
	[4.5, Act.FALL, Vector2.ZERO, 2.0],
	[4.6, Act.LAND, Vector2.ZERO, 1.0],
	[5.0, Act.IDLE, Vector2.ZERO, 1.0],
]
const DROP := [
	[0.22, Act.LEAP, Vector2(SHELVED, SHELF + 0.5), 0.5],
	[0.3, Act.FALL, Vector2(SHELVED, SHELF), 2.0],
	[0.38, Act.LAND, Vector2(SHELVED, SHELF), 1.0],
	[0.46, Act.IDLE, Vector2(SHELVED, SHELF), 1.0],
	[0.72, Act.DROP, Vector2(SHELVED, 0), 2.0, true],
	[0.82, Act.LAND, Vector2(SHELVED, 0), 1.0],
	[1.2, Act.IDLE, Vector2(SHELVED, 0), 1.0],
]
# One dash along the ground and one up out of a stand, or just there and back if a dash can't go any way.
const WAYS := [
	[0.25, Act.IDLE, Vector2.ZERO, 1.0],
	[0.45, Act.DASH, Vector2(FAR, 0), 1.0, true],
	[0.75, Act.IDLE, Vector2(FAR, 0), 1.0],
	[0.95, Act.DASH, Vector2(0.94, 2.26), 1.0, true],
	[1.2, Act.FALL, Vector2.ZERO, 2.0],
	[1.3, Act.LAND, Vector2.ZERO, 1.0],
	[1.4, Act.IDLE, Vector2.ZERO, 1.0],
]
const LEVEL := [
	[0.25, Act.IDLE, Vector2.ZERO, 1.0],
	[0.45, Act.DASH, Vector2(FAR, 0), 1.0, true],
	[0.8, Act.IDLE, Vector2(FAR, 0), 1.0],
	[1.0, Act.DASH, Vector2.ZERO, 1.0, true],
	[1.4, Act.IDLE, Vector2.ZERO, 1.0],
]
# Then somebody's sword comes. A dash goes right through it.
const THROUGH := [
	[2.0, Act.DASH, Vector2(1.2, 0), 1.0, true],
	[LEAVES, Act.IDLE, Vector2(1.2, 0), 1.0],
	[3.35, Act.RUN, Vector2.ZERO, 1.0],
	[3.8, Act.IDLE, Vector2.ZERO, 1.0],
]
# Where the one who dashes waits for it, when that begins, when they are right in it, and when they run back.
const LEFT := -1.6
const MEETS := 1.8
const PASSES := 1.92
const LEAVES := 3.0
# How far a dash goes, and how high up one has to begin that goes down.
const FAR := 3.2
const BELOW := 2.3
# How high the middle of a body is.
const WAIST := 1.81
# The wall to hold on to: how far away its face is, and where a fighter hangs there. In a match the pose starts this far in as well.
const FACE := 2.15
const HOLD := FACE - 0.56
const PILLAR := Vector2(0.85, 5.4)
const GRIPPED := 0.32
# When their hand scrapes down it, which is as often as in a match.
const SCRAPES := [1.75, 1.97, 2.19, 2.41, 2.63]
# The ledge to reach from there: how high its top is, and where they stand on it.
const LEDGE := 2.75
const LEDGED := -2.4
# The plank to drop through: its size, how high its top is, and where they stand on it.
const PLANK := Vector2(2.2, 0.5)
const SHELF := 2.1
const SHELVED := 0.9
# Whoever gets stomped on, when that one comes in and when the boots get there.
const UNDER := -2.2
const COMES := 0.62
const STRUCK := 1.68
# The rock to throw at, whoever comes close enough for a slash or a punch, and the one who throws at them.
const TARGET := 4.3
const ROCK := Vector2(0.9, 2.7)
const BESIDE := 3.85
const SNIPER := 8.0
# How fast their own sword flies, and the one that comes at them.
const FAST := 14.0
const SLOW := 10.0
# How long before a dash they push that way, and how long the wind trails behind it.
const POINTS := 0.2
const TRAILS := 0.15
# The colors that the sun takes on for whoever tries something, lighter than they are so they stand out from it, and how
# quickly it does that and loses them again.
const SUNS: Array[Color] = [Color("9dff74", 0.85), Color("ff6f86", 0.8), Color("7db4ff", 0.85), Color("ffe34a", 0.85)]
const LIGHTS := 7.0
const DIMS := 1.6

# The interface sets canyon and cast once, and before every tick what the readers are trying and the house rules.
var canyon: Canyon
var cast: Cast
var drill: Drill
var options: Rules
# What hangs in front of the sun: air, or the color of whoever is trying something.
var haze: Color = Canyon.AIR[2]
# Who shows the move, how tall they are and how much bigger than in the tables, where the scene is, and which turn of
# the page and which move that was for.
var _id := -1
var _tall := ONCE
var _k := 1.0
var _base := 0.0
var _turn := -1
var _last := -1
# Where the fighter is, where it was when the move began, and how far along it was, in units and seconds.
var _spot := Vector2.ZERO
var _from := Vector2.ZERO
var _was := INF
var _still := false
# How far it still is from where it belongs, because it has skipped ahead in its move.
var _slip := Vector2.ZERO
# How far everybody else has come in this scene, or INF for those who aren't in it yet. And how long whoever is in it
# from the start had to get there before it began.
var _came: Array[float] = [INF, INF, INF, INF]
var _led := 0.0
var _pillar := Lineup.Riser.new()
var _plank := Lineup.Riser.new()
var _ledge := Lineup.Riser.new()
var _rock := Lineup.Riser.new()
var _risers: Array[Lineup.Riser] = [_pillar, _plank, _ledge, _rock]
var _wind := Node3D.new()


func _init() -> void:
	# Whoever throws right away needs it.
	_rock.takes = 0.18


func chores() -> Array[Callable]:
	var list: Array[Callable] = [
		_stand_up.bind(_pillar, PILLAR * TALL[Move.JUMP] / ONCE, 431), _stand_up.bind(_rock, ROCK * TALL[Move.SLASH] / ONCE, 433),
		_build_plank.bind(_plank, SHELF, TALL[Move.DROP] / ONCE), _build_plank.bind(_ledge, LEDGE, TALL[Move.JUMP] / ONCE),
		_build_wind,
	]
	return list


# Once a tick, before the cast's own.
func tick(dt: float, still: bool) -> void:
	_still = still
	_wind.visible = false
	drill.extra = 0
	drill.next = INF
	var move := drill.at
	_k = TALL[move] / ONCE
	_tall = TALL[move] * SLIM
	var turned := drill.turn != _turn
	var rushed := turned and drill.played >= 0.0
	if _id >= 0:
		_change(drill.who, rushed)
	_id = drill.who
	if turned:
		_start(move, rushed)
	for one: int in 4:
		if cast.hired(one):
			Demo.settle(cast.hire(one).model)
	# They can still be on their way while it gets ready, but it only begins once they are there. After that it goes on
	# even while they are out of the picture.
	var on := cast.there(_id) or drill.played > 0.0 or drill.played < -READY
	if on and not still:
		drill.play(dt)
	if drill.played < 0.0 and not still:
		_wait(dt)
	else:
		_act(move, dt if on and drill.goes() else 0.0)
	if not still and not drill.goes():
		# While it waits for somebody to try, it says again how it works.
		drill.extra = 0
	drill.inward = -1.0 if _spot.x > 0.0 else 1.0
	_set_up(move, rushed)
	_settle(dt, still)
	# The sun is a spotlight on whoever has just tried something.
	_tint(SUNS[_id] if drill.asked else Canyon.AIR[2], LIGHTS if drill.asked else DIMS, dt)


# Whose turn it is now. Whoever has pressed something is there at once, in the middle of whatever the one before was
# doing. Otherwise that one leaves and the next one comes in.
func _change(to: int, rushed: bool) -> void:
	var actor := cast.hire(_id)
	if rushed and not cast.there(_id):
		# They don't have to land first.
		_spot = _where(actor.model)
		actor.share = 1.0
		actor.landed = INF
	if to == _id:
		return
	if _still or drill.played >= 0.0:
		cast.swap(_id, to)
		return
	var model := cast.hire(to).model
	_spot = _where(model) if model.visible and absf(model.position.x) < EXIT else Vector2.ZERO


static func _where(model: FighterModel) -> Vector2:
	return Vector2(model.position.x, maxf(0.0, model.position.y))


# The page has turned. Everybody goes on from where they are, and whoever has pressed something does it right there.
func _start(move: int, rushed: bool) -> void:
	if _still or not rushed:
		_base = 0.0
	elif move != _last:
		_base = clampf(_spot.x, LEFTMOST, RIGHTMOST)
	_slip = Vector2.ZERO
	if _still:
		_spot = Vector2.ZERO
	elif rushed and move == Move.DASH:
		# It ends where everybody can see it.
		var far := drill.dashes.x * FAR * _k
		var x := clampf(_spot.x, -ENDS - minf(far, 0.0), ENDS - maxf(far, 0.0))
		_slip.x = _spot.x - x
		_spot.x = x
	elif rushed and move != Move.MOVE and absf(_spot.x) > SEEN:
		# Out there nobody would see what they do.
		_spot.x = _base
	_from = _spot
	_was = INF
	_led = 0.0 if rushed and not _still else Drill.LEADS
	_came.fill(INF)
	_turn = drill.turn
	_last = move


func _tint(to: Color, pace: float, dt: float) -> void:
	haze = to if _still else haze.lerp(to, 1.0 - exp(-pace * dt))


# Another page has the canyon, and finds everybody as they always are.
func rest(dt: float, still: bool) -> void:
	if _id >= 0:
		for one: int in 4:
			if cast.hired(one):
				Demo.settle(cast.hire(one).model)
	_id = -1
	_turn = -1
	_last = -1
	_spot = Vector2.ZERO
	_still = still
	_tint(Canyon.AIR[2], DIMS, dt)
	_wind.visible = false
	for part in _risers:
		part.up = false
	_settle(dt, still)


# What this move takes comes out of the ledge, right away if somebody has just pressed the button.
func _set_up(move: int, rushed: bool) -> void:
	_pillar.up = move == Move.JUMP
	_ledge.up = move == Move.JUMP
	_plank.up = move == Move.DROP
	_rock.up = move == Move.THROW
	match move:
		Move.JUMP:
			_pillar.stands = _at(_put(FACE + PILLAR.x * 0.5), -0.4)
			_ledge.stands = _at(_put(LEDGED, LEDGE - PLANK.y), 0.8)
		Move.DROP:
			_plank.stands = _at(_put(SHELVED, SHELF - PLANK.y), 0.8)
		Move.THROW:
			_rock.stands = _at(_put(TARGET + ROCK.x * 0.5), -0.4)
	if rushed:
		for part in _risers:
			if part.up:
				part.share = maxf(part.share, 0.01)


func _settle(dt: float, still: bool) -> void:
	for part in _risers:
		part.tick(dt, still)


static func _at(spot: Vector2, near := 0.0) -> Vector3:
	return Vector3(spot.x, spot.y, DEPTH + near)


# A place of the tables, in units.
func _put(x: float, y := 0.0) -> Vector2:
	return Vector2(_base + x * _k, y * _k)


# Gets to the middle, where every move begins, while whatever it takes comes out of the ledge. They fall to the ground first.
func _wait(dt: float) -> void:
	var act := Act.FALL if _spot.y > 0.01 else Act.RUN if absf(_spot.x) > 0.01 else Act.IDLE
	var side := -signf(_spot.x) if act == Act.RUN else 1.0
	_spot = Vector2(move_toward(_spot.x, 0.0, HURRY * dt), move_toward(_spot.y, 0.0, HURRY * dt))
	_from = _spot
	var actor := cast.ask(_id, PLACE, _at(_spot), _tall, act, side)
	if act == Act.RUN:
		_jog(actor, HURRY)


# Runs this fast, in units a second. Its act already tells its loose clothes, so the way there mustn't tell them again.
func _jog(actor: Cast.Actor, pace: float) -> void:
	actor.tempo = pace / (Cast.PACES[Act.RUN].x * _tall / Cast.PIXELS)
	if actor.share >= 1.0:
		actor.model.position = actor.to


func _act(move: int, dt: float) -> void:
	match move:
		Move.MOVE:
			_run(dt)
		Move.JUMP:
			var beat := _walk(JUMP + GRIPS, dt)
			drill.extra = int(beat >= JUMP[-1][0]) + int(beat >= GRIPS[1][0])
			# Another press is the second jump, or the one off the wall.
			if beat < JUMP[0][0]:
				drill.next = JUMP[0][0]
			elif beat >= GRIPS[0][0] and beat < GRIPS[1][0]:
				drill.next = GRIPS[1][0]
			if SCRAPES.any(func(at: float) -> bool: return Demo.passes(at, beat, dt)):
				_say(&"scrape", _at(_spot + Vector2(0, WAIST * _k)))
			var actor := cast.hire(_id)
			if actor.act == Act.CLING:
				actor.model.figure.climb = GRIPPED + actor.into


# Only what somebody asks for makes a sound. While the page goes through the moves by itself it's quiet. "step" is who does it, counted
# from whoever is trying the move.
func _say(kind: StringName, at: Vector3, value := 0, step := 0) -> void:
	if not _still and drill.asked:
		acted.emit(kind, (_id + step) % 4, canyon.on_screen(at), value)


# How far into the move the fighter is, if it takes this long.
func _beat(lasts: float) -> float:
	# A dash that somebody tries is over sooner than the one that's shown.
	var beat: float = 0.14 if drill.dashes else _pose(drill.at)
	if not _still:
		drill.lasts = lasts
		beat = drill.beat()
		if beat < _was:
			# From the top, wherever the fighter is.
			_from = _spot
	_was = beat
	return beat


# How far into a move they are shown when nothing may move.
func _pose(move: int) -> float:
	return POSES[move]


# Out on one side and in on the other, first the way somebody pushed, and then all the way back.
func _run(dt: float) -> void:
	var way := drill.way
	var first := (EXIT * 2.0 - _from.x * way) / SPRINT
	var second := first + STOPS + EXIT * 2.0 / SPRINT
	var beat := _beat(second + STOPS)
	var back := beat >= first + STOPS
	var runs := beat < first or (back and beat < second)
	var side := -way if back else way
	var far := SPRINT * minf(beat - first - STOPS, second - first - STOPS) if back else _from.x * way + SPRINT * minf(beat, first)
	_spot = Vector2(side * wrapf(far, -EXIT, EXIT), move_toward(_spot.y, 0.0, HURRY * dt))
	var act := Act.FALL if _spot.y > 0.01 else Act.RUN if runs else Act.IDLE
	var actor := cast.ask(_id, PLACE, _at(_spot), _tall, act, side)
	if act == Act.RUN:
		_jog(actor, SPRINT)
	if runs and dt > 0.0:
		drill.press(Move.MOVE, Vector2(side, 0))


# Two dashes, or the one that somebody tries, and in the end one through a sword that comes flying. Returns how far along that is.
func _dash_about(dt: float) -> float:
	var steps: Array = _open_with(drill.dashes) if drill.dashes else (WAYS if options.dash_ways else LEVEL).duplicate()
	var over: float = steps[-1][0]
	# How much later than in the tables that comes.
	var later := maxf(0.0, over - 1.0)
	steps.append_array([[over + 0.12, Act.RUN, Vector2(LEFT, 0), 1.0], [MEETS + later, Act.IDLE, Vector2(LEFT, 0), 1.0]])
	steps.append_array(_after(THROUGH, later))
	var beat := _walk(steps, dt)
	_blow(beat, steps)
	drill.extra = int(beat >= later + 1.1)
	return beat - later


# The same steps, but later.
static func _after(steps: Array, seconds: float) -> Array:
	return steps.map(func(step: Array) -> Array: return [step[0] + seconds] + step.slice(1))


# A dash that somebody tries, from wherever they are, and back to the middle. To go down, they have to be up first.
func _open_with(way: Vector2) -> Array:
	var from := Vector2((_from.x - _base) / _k, maxf(_from.y / _k, BELOW * maxf(way.y, 0.0)))
	var to := Vector2(from.x + way.x * FAR, clampf(from.y - way.y * FAR, 0.0, FAR))
	var rises := from.y > _from.y / _k + 0.1
	var starts := 0.14 if rises else 0.04
	return [
		[starts, Act.LEAP if rises else Act.IDLE, from, 0.5],
		[starts + 0.2, Act.DASH, to, 1.0, true],
		[0.6, Act.FALL if to.y else Act.LAND, Vector2(to.x, 0), 2.0],
		[0.72, Act.LAND, Vector2(to.x, 0), 1.0],
		[0.9, Act.IDLE, Vector2(to.x, 0), 1.0],
		[0.9 + maxf(0.05, absf(to.x) * _k / HURRY), Act.RUN, Vector2.ZERO, 1.0],
	]


# Takes the fighter through its steps, and returns how far along it is.
func _walk(steps: Array, dt: float) -> float:
	var was := _was
	var beat := _beat(steps[-1][0])
	var i := 0
	while i < steps.size() - 1 and beat >= steps[i][0]:
		i += 1
	var began: float = steps[i - 1][0] if i else 0.0
	var from: Vector2 = _put(steps[i - 1][2].x, steps[i - 1][2].y) if i else _from
	var to: Vector2 = _put(steps[i][2].x, steps[i][2].y)
	var share: float = (beat - began) / (steps[i][0] - began)
	var before_that := _spot
	_spot = Vector2(lerpf(from.x, to.x, share), lerpf(from.y, to.y, ease(share, steps[i][3])))
	if drill.skips:
		_slip = before_that - _spot
		drill.skips = false
	_slip *= exp(-GLIDES * dt)
	_spot += _slip
	var act: Act = steps[i][1]
	var way := _way(act, from, to)
	if steps[i].size() > 4 and beat - dt < began:
		drill.press(drill.at, way)
	elif i + 1 < steps.size() and steps[i + 1].size() > 4 and beat > steps[i][0] - POINTS:
		var ahead := _way(steps[i + 1][1], to, _put(steps[i + 1][2].x, steps[i + 1][2].y))
		if ahead:
			drill.point(drill.at, ahead)
	var actor := cast.ask(_id, PLACE, _at(_spot), _tall, act, -1.0 if to.x < from.x - 0.01 else 1.0)
	if act == Act.DASH:
		actor.aim = way if way else Vector2.RIGHT
	elif act == Act.LAND:
		actor.model.figure.thud = 0.5
	elif act == Act.RUN:
		_jog(actor, HURRY)
	# Whoever was on the ground already only comes to a stop.
	if dt and (beat < was or was < began) and HEARD.has(act) and (act != Act.LAND or before_that.y > 0.0):
		_say(HEARD[act], _at(_spot + Vector2(0, WAIST * _k)), roundi(way.y))
	if act != Act.IDLE and act != Act.RUN:
		while i and steps[i - 1][1] == act:
			i -= 1
		actor.into = beat - (steps[i - 1][0] if i else 0.0)
	return beat


# Which way a dash goes on the screen, where down is down. Zero if it's no dash.
static func _way(act: Act, from: Vector2, to: Vector2) -> Vector2:
	return ((to - from) * Vector2(1, -1)).normalized() if act == Act.DASH else Vector2.ZERO


# Somebody else on the stage, exactly there. Null until the cast has them.
func _other(step: int, spot: Vector2, act: Act, side: float) -> Cast.Actor:
	var id := (_id + step) % 4
	if not cast.hired(id):
		return null
	var actor := cast.ask(id, PLACE, _at(spot), _tall, act, side)
	actor.share = 1.0
	actor.landed = INF
	return actor


# Runs in from one side, or from where they already are, stops there and faces the middle. "since" is how long ago they
# set out, for a scene that doesn't begin at its beginning.
func _enter(step: int, x: float, side: float, since: float, dt: float) -> Cast.Actor:
	var id := (_id + step) % 4
	if since < 0.0 or not cast.hired(id):
		_came[id] = INF
		return null
	if _came[id] < INF and not _still:
		_came[id] = move_toward(_came[id], x, HURRY * dt)
	else:
		var was := cast.hire(id)
		var at := was.model.position
		var here := was.model.visible and at.y < 0.5 and absf(at.x) < EXIT and not _still
		_came[id] = move_toward(at.x if here else EXIT * side, x, HURRY * since)
	var left := x - _came[id]
	var runs := absf(left) > 0.01
	var actor := _other(step, Vector2(_came[id], 0), Act.RUN if runs else Act.IDLE, signf(left) if runs else -side)
	if runs:
		_jog(actor, HURRY)
	return actor


# The wind that trails behind a dash, whichever way it goes.
func _blow(beat: float, steps: Array) -> void:
	for i: int in range(1, steps.size()):
		var way: Vector2 = (steps[i][2] - steps[i - 1][2]) * _k
		var far := way.length()
		if steps[i][1] != Act.DASH or not far:
			continue
		var began: float = steps[i - 1][0]
		var takes: float = steps[i][0] - began
		var head := far * clampf((beat - began) / takes, 0.0, 1.0)
		var tail := far * clampf((beat - began - TRAILS) / takes, 0.0, 1.0)
		if head - tail > 0.05:
			# It starts behind the body, not in the middle of it.
			var back := 1.7 * minf(_k, head - tail)
			way /= far
			var from := _put(steps[i - 1][2].x, steps[i - 1][2].y + WAIST) + way * (tail - back)
			_wind.visible = true
			_wind.position = _at(from, -0.3)
			_wind.rotation.z = way.angle()
			_wind.scale = Vector3(head - tail + back, _k, 1)


# Cuts a pillar of banded rock that rises out of the ledge.
func _stand_up(riser: Lineup.Riser, size: Vector2, key: int) -> void:
	var wide := size.x / size.y * 100.0
	var outline := Letters.piece(PackedVector2Array([Vector2(0, 7), Vector2(6, 0), Vector2(wide - 5, 0), Vector2(wide, 5),
		Vector2(wide, 100), Vector2(0, 100)]))
	var layers := Plinth.BANDS.map(func(band: Array) -> Array: return [band[0] * size.y, band[1]])
	canyon.add(Plinth.hew(outline, size, layers, key), Vector3.ZERO, canyon.rock, riser.node)
	riser.deep = size.y + 0.5
	riser.node.visible = false
	add_child(riser.node)


func _build_plank(riser: Lineup.Riser, high: float, k: float) -> void:
	var wide := PLANK.x / PLANK.y * 100.0
	var outline := Letters.piece(PackedVector2Array([Vector2(0, 20), Vector2(18, 0), Vector2(wide - 22, 0), Vector2(wide, 24),
		Vector2(wide - 10, 64), Vector2(wide - 46, 100), Vector2(38, 100), Vector2(8, 60)]))
	canyon.add(Plinth.hew(outline, PLANK * k, [[0.17 * k, Look.CREAM], [0.17 * k, Look.MAGENTA], [0.3 * k, Look.ORANGE]], 435),
		Vector3.ZERO, canyon.rock, riser.node)
	riser.deep = high * k + 0.6
	riser.takes = 0.22
	riser.node.visible = false
	add_child(riser.node)


# The wind behind a dash to the right: one unit long, and thinner towards its tail.
func _build_wind() -> void:
	var made := Shape.new()
	for streak: Array in [[-0.95, 0.0, 0.05], [-0.45, 0.25, 0.08], [0.0, 0.0, 0.1], [0.5, 0.15, 0.08], [0.95, 0.35, 0.05]]:
		var high: float = streak[0]
		var half: float = streak[2]
		made.tri(Vector3(streak[1], high, 0), Vector3(1, high + half, 0), Vector3(1, high - half, 0), Look.CLOUD)
	canyon.add(made.mesh(), Vector3.ZERO, canyon.rock, _wind)
	_wind.visible = false
	add_child(_wind)
