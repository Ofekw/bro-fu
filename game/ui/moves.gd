extends Node3D
## The fighters on the controls guide: one for each move, frozen in the middle of it. One after the other they
## show what it's good for. When a player tries a move, their own fighter does it right there.

const Bolts = preload("res://game/ui/bolts.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const Cast = preload("res://game/ui/cast.gd")
const Demo = preload("res://game/ui/demo.gd")
const Drill = preload("res://game/ui/drill.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Gift = preload("res://game/ui/gift.gd")
const Letters = preload("res://game/ui/letters.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Marker = preload("res://game/ui/marker.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Rules = preload("res://game/rules.gd")
const Shape = preload("res://game/view/shape.gd")
const Stage = preload("res://game/view/stage.gd")
const Act = Cast.Act
const Move = Drill.Move

# A fighter does what a player has just tried, at a point on the screen. The kinds are those of Series.event. The
# value of a cast is how many shots are left, that of a dash whether it goes up (-1), level (0) or down (1), and that
# of a pickup the suit.
signal acted(kind: StringName, id: int, at: Vector2, value: int)

# What players hear when an act begins. The others are quiet.
const HEARD := {
	Act.LEAP: &"jump", Act.FLIP: &"flip", Act.LAND: &"land", Act.TUCK: &"dive", Act.DASH: &"dash", Act.LUNGE: &"punch",
}
# How many pixels tall they are, and the two of a Bro-Fu.
const TALL := 110.0
const SMALL := 104.0
const DEPTH := -0.6
# Their numbers in the cast: a double of each player for every move, and then those who answer a Bro-Fu.
const FIRST := 40
const MATES := FIRST + 28
const PLACE := 20000
# The acts, step by step: when a step ends, what the fighter does, where that takes it from the middle of its
# column, how its height gets there, for ease(), and whether it presses the button to begin with. Every
# move ends where it started.
const JUMP := [
	[0.24, Act.LEAP, Vector2(-0.8, 1.9), 0.5, true],
	[0.62, Act.FLIP, Vector2(-0.8, 3.4), 0.5, true],
	[0.86, Act.FALL, Vector2(-0.8, 0), 2.0],
	[0.96, Act.LAND, Vector2(-0.8, 0), 1.0],
	[1.3, Act.IDLE, Vector2(-0.8, 0), 1.0],
]
const CLIMB := [
	[1.54, Act.LEAP, Vector2(HOLD, 0.7), 1.0, true],
	[1.9, Act.CLING, Vector2(HOLD, 2.0), 1.0],
	[2.2, Act.CLING, Vector2(HOLD, 2.0), 1.0],
	[2.7, Act.CLING, Vector2(HOLD, 0.9), 1.0],
	[2.9, Act.LEAP, Vector2(-0.2, 1.6), 0.5, true],
	[3.1, Act.FALL, Vector2(-0.8, 0), 2.0],
	[3.2, Act.LAND, Vector2(-0.8, 0), 1.0],
	[3.5, Act.IDLE, Vector2(-0.8, 0), 1.0],
]
const DROP := [
	[0.06, Act.IDLE, Vector2(0.7, SHELF), 1.0],
	[0.3, Act.DROP, Vector2(0.7, 0), 2.0, true],
	[0.4, Act.LAND, Vector2(0.7, 0), 1.0],
	[0.7, Act.IDLE, Vector2(0.7, 0), 1.0],
]
const STOMP := [
	[1.0, Act.LEAP, Vector2(-1, 3), 0.5],
	[1.14, Act.TUCK, Vector2(-1, 3), 1.0, true],
	[1.26, Act.BOOTS, Vector2(-1, 0), 1.0],
	[1.5, Act.LAND, Vector2(-1, 0), 1.0],
	[1.8, Act.IDLE, Vector2(-1, 0), 1.0],
	[2.1, Act.LEAP, Vector2(0.3, 3), 0.5],
	[2.3, Act.FALL, Vector2(0.7, SHELF), 2.0],
	[2.4, Act.LAND, Vector2(0.7, SHELF), 1.0],
	[2.9, Act.IDLE, Vector2(0.7, SHELF), 1.0],
]
const BACK_UP := [
	[1.0, Act.LEAP, Vector2(0.7, 3), 0.5],
	[1.12, Act.FALL, Vector2(0.7, SHELF), 2.0],
	[1.22, Act.LAND, Vector2(0.7, SHELF), 1.0],
	[1.7, Act.IDLE, Vector2(0.7, SHELF), 1.0],
]
const SHOOT := [
	[SHOTS[0], Act.IDLE, Vector2(-1.8, 0), 1.0],
	[SHOTS[1], Act.IDLE, Vector2(-1.8, 0), 1.0, true],
	[THROWS, Act.IDLE, Vector2(-1.8, 0), 1.0, true],
]
const PUNCH := [
	[WINDS_UP, Act.IDLE, Vector2(-1.8, 0), 1.0, true],
	[PUNCHES, Act.IDLE, Vector2(-1.8, 0), 1.0],
	[1.42, Act.LUNGE, Vector2(-0.55, 0), 1.0],
	[1.9, Act.IDLE, Vector2(-0.55, 0), 1.0],
	[2.2, Act.RUN, Vector2(-1.8, 0), 1.0],
	[2.5, Act.IDLE, Vector2(-1.8, 0), 1.0],
]
# Up to the prize and out of the fall down to the left, as far to the side as down, or just along the ground if a
# dash can't go any way.
const RISE := [
	[0.2, Act.IDLE, Vector2(MIDDLE, 0), 1.0],
	[0.4, Act.DASH, Vector2(MIDDLE, 3.2), 1.0, true],
	[0.72, Act.FALL, Vector2(LEFT + 2.0, 2), 2.0],
	[0.9, Act.DASH, Vector2(LEFT, 0), 1.0, true],
	[1.02, Act.LAND, Vector2(LEFT, 0), 1.0],
	[MEETS, Act.IDLE, Vector2(LEFT, 0), 1.0],
]
const LEVEL := [
	[0.05, Act.IDLE, Vector2(LEFT, 0), 1.0],
	[0.25, Act.DASH, Vector2(RIGHT, 0), 1.0, true],
	[0.55, Act.IDLE, Vector2(RIGHT, 0), 1.0],
	[0.95, Act.RUN, Vector2(LEFT, 0), 1.0],
	[MEETS, Act.IDLE, Vector2(LEFT, 0), 1.0],
]
# Then a shot comes. A dash goes right through it. With Return to Sender it ends in front of the shot, and stays
# there until that flies back.
const THROUGH := [
	[1.6, Act.DASH, Vector2(RIGHT, 0), 1.0, true],
	[LEAVES, Act.IDLE, Vector2(RIGHT, 0), 1.0],
]
const RETURN := [
	[CAUGHT, Act.DASH, Vector2(CATCHES, 0), 1.0, true],
	[SENDS, Act.CATCH, Vector2(CATCHES, 0), 1.0],
	[LEAVES, Act.IDLE, Vector2(CATCHES, 0), 1.0],
]
# Where the one who dashes waits, how far to each side there's room, where a caught shot stops them, and when that
# shot is on its way.
const MIDDLE := -0.25
const LEFT := -1.7
const RIGHT := 0.9
const CATCHES := -0.8
const MEETS := 1.4
const LEAVES := 2.2
# How far a dash that somebody tries goes to each side, up, and down.
const ASIDE := 1.15
const ABOVE := 3.2
const BELOW := 2.3
# How high the prize hangs, how big it is, and when the next one drops in.
const PRIZE := 5.75
const BULK := 0.9
const NEXT := 2.3
# How high the middle of a body is, and how far the hand of the one who dashes is from there.
const WAIST := 1.81
const ARM := 2.18
# How long the moves without steps take once: running to and fro, aiming all round and a Bro-Fu.
const RUNS := 1.6
const LOOKS := 2.4
const GREETS := 2.5
# When it shoots, when it throws away the empty gun, when it winds up and when it punches.
const SHOTS := [0.06, 0.4]
const THROWS := 0.8
const WINDS_UP := 1.02
const PUNCHES := 1.3
# How big the marker that counts those shots is, and how high its middle hangs, in pixels.
const TAG := 1.5
const HANG := 336.0
# The pillar to climb: how far from the middle its face is, and where a fighter holds on to it.
const FACE := 1.35
const HOLD := FACE - 0.75
const PILLAR := Vector2(0.85, 4.6)
# The plank to drop through: its left end and how high its top is.
const PLANK := Vector2(2.2, 0.5)
const LEDGE := -0.3
const SHELF := 2.1
# The rock to shoot at.
const TARGET := 2.5
const ROCK := Vector2(0.9, 2.7)
# How big the holes of a shot and a fist are in a match, which is what they sound like here.
const SHOT_HOLE := 28
const FIST_HOLE := 22
# How big a bolt is, how far it reaches ahead and how fast it flies.
const BOLT := 0.7
const TIP := 1.2
const FAST := 14.0
# The one that comes to be caught: how far from the middle it appears, how fast it is, and when somebody
# dashes through it.
const EDGE := 3.3
const SLOW := 6.0
const CAUGHT := 1.5
# Or they send it back, as a ball: when that goes and how fast it flies.
const SENDS := 1.86
const BACK := 6.0
# Where the runner's middle is, how far to each side of it they get, and how fast they may move to get where
# they should be.
const ASTERN := -0.35
const STRIDE := 0.9
const PACE := 4.5
# How long before a dash they push that way, how long the wind trails behind it, and how far apart the two of a
# Bro-Fu stand.
const POINTS := 0.2
const TRAILS := 0.15
const APART := 1.6

# The interface sets these before every tick: canyon, cast and bolts once, then what the readers are
# trying and the house rules.
var canyon: Canyon
var cast: Cast
var bolts: Bolts
var drill: Drill
var options: Rules
# Who shows each move, how far along it was, where the fighter is and where it was when the act began.
var _ids: Array[int] = []
var _beats: Array[float] = []
var _spots: Array[Vector2] = []
var _from: Array[Vector2] = []
# Where the last shot left the gun.
var _muzzle := Vector3.ZERO
# Making a fighter takes a moment, so there's one a tick at most.
var _made := false
var _still := false
# How thick the line between the two fists is, or 0 without one, and how thick it was a tick ago.
var _thick := 0.0
var _thin := 0.0
var _pillar := Lineup.Riser.new()
var _plank := Lineup.Riser.new()
var _rock := Lineup.Riser.new()
var _beam: Node3D
var _wind := Node3D.new()
var _gift := Gift.new()


func _init() -> void:
	for list: Array in [_ids, _beats, _spots, _from]:
		list.resize(Move.size())
	_ids.fill(-1)
	_gift.bulk = BULK
	add_child(_gift)


func chores() -> Array[Callable]:
	var list: Array[Callable] = [
		_stand_up.bind(_pillar, PILLAR, 431), _stand_up.bind(_rock, ROCK, 433), _build_plank, _build_lines, _gift.build,
	]
	return list


# Once a tick, before the cast's own.
func tick(dt: float, still: bool) -> void:
	_made = false
	_still = still
	_thin = _thick
	_thick = 0.0
	_wind.visible = false
	_gift.visible = false
	drill.extra.fill(false)
	var middles := drill.columns()
	for move: int in middles.size():
		_act(move, _home(middles[move]), dt)
	_count(middles[Move.SHOOT] + _spots[Move.SHOOT].x * Stage.UNIT, dt)
	_pillar.up = options.climb
	_plank.up = true
	_rock.up = true
	_pillar.stands = _home(middles[Move.JUMP]) + Vector3(FACE + PILLAR.x * 0.5, 0, -0.4)
	_plank.stands = _home(middles[Move.DROP]) + Vector3(LEDGE + PLANK.x * 0.5, SHELF - PLANK.y, 0.8)
	_rock.stands = _home(middles[Move.SHOOT]) + Vector3(TARGET + ROCK.x * 0.5, 0, -0.4)
	_settle(dt, still)


# Another page has the canyon. The doubles go for good as soon as they are out of the picture.
func rest(dt: float, still: bool) -> void:
	for id: int in range(FIRST, MATES + 4):
		if cast.hired(id) and not cast.hire(id).model.visible:
			cast.dismiss(id)
	_ids.fill(-1)
	_thick = 0.0
	_wind.visible = false
	_gift.visible = false
	for part: Lineup.Riser in [_pillar, _plank, _rock]:
		part.up = false
	_settle(dt, still)


# After the cast's tick: the line between the two fists.
func follow() -> void:
	if _beam:
		var who := drill.who[Move.BRO] if _thick > 0.0 else 0
		Demo.join(_beam, cast, MATES + (who + 2) % 4, FIRST + Move.BRO * 4 + who, _thick)


func _settle(dt: float, still: bool) -> void:
	for part: Lineup.Riser in [_pillar, _plank, _rock]:
		part.tick(dt, still)


static func _home(pixel: float) -> Vector3:
	return Vector3((pixel - Canyon.ORIGIN.x) / Stage.UNIT, 0, DEPTH)


# Whether this fighter can come.
func _comes(id: int) -> bool:
	if cast.hired(id):
		return true
	if _made:
		return false
	_made = true
	cast.hire(id)
	return true


func _act(move: int, home: Vector3, dt: float) -> void:
	var id := FIRST + move * 4 + drill.who[move]
	var mate := MATES + (drill.who[move] + 2) % 4
	if not _comes(id) or (move == Move.BRO and not _comes(mate)):
		return
	var fresh := id != _ids[move]
	if fresh and _ids[move] >= 0 and not _still:
		# Whoever has pressed a button sees their own fighter do it at once.
		cast.swap(_ids[move], id)
		if move == Move.BRO:
			cast.swap(MATES + (_ids[move] - FIRST + 2) % 4, mate)
		fresh = false
	_ids[move] = id
	if _still:
		drill.since[move] = Drill.POSES[move]
	elif not fresh and cast.there(id):
		drill.play(move, dt)
	var goes := drill.goes(move) and cast.there(id)
	if not goes:
		dt = 0.0
	var model := cast.hire(id).model
	Demo.settle(model)
	# A gun would only be in the way where nobody shoots.
	model.figure.armed = 1.0 if move == Move.AIM or move == Move.SHOOT else 0.0
	match move:
		Move.MOVE:
			_run(id, home, dt)
		Move.JUMP:
			var beat := _walk(move, JUMP + CLIMB if options.climb else JUMP, home, fresh, dt)
			drill.extra[move] = beat >= JUMP[-1][0] and beat < CLIMB[3][0]
			if cast.hire(id).act == Act.CLING:
				model.figure.climb = cast.hire(id).into
		Move.DROP:
			var beat := _walk(move, DROP + (STOMP if options.boots else BACK_UP), home, fresh, dt)
			drill.extra[move] = options.boots and beat >= DROP[-1][0] and beat < STOMP[3][0]
			if options.boots and Demo.passes(STOMP[2][0], beat, dt):
				canyon.crumble(home + Vector3(-1, 0, 1), 0.8, 7, true)
		Move.AIM:
			_beat(move, LOOKS)
			var looks := drill.looks()
			# This stance is the narrowest one they can aim in.
			var actor := cast.ask(id, PLACE + move, home, TALL, Act.LAND, -1.0 if looks.x < 0.0 else 1.0)
			actor.aim = looks
			actor.stopped = not drill.aims()
			if goes:
				drill.press(move)
		Move.SHOOT:
			var beat := _walk(move, SHOOT + PUNCH if options.fists else SHOOT, home, fresh, dt)
			_fire(model, home, beat, dt)
			if options.fists:
				_punch(model, home, beat, dt)
		Move.DASH:
			var rest := Vector2(MIDDLE if options.dash_ways else LEFT, 0)
			var steps: Array = _open_with(drill.dashes) if drill.dashes else RISE if options.dash_ways else LEVEL
			steps = steps + (RETURN if options.rally else THROUGH) + [[2.6, Act.RUN, rest, 1.0], [2.9, Act.IDLE, rest, 1.0]]
			var beat := _walk(move, steps, home, fresh, dt)
			drill.extra[move] = beat >= MEETS and beat < LEAVES
			_catch(home, beat, dt)
			_blow(home, beat, steps)
			if options.dash_ways and options.pinata:
				_offer(model, home, beat, dt)
		Move.BRO:
			Demo.settle(cast.hire(mate).model)
			_thick = Demo.both_arms(cast, [id, mate], PLACE + move, home, APART, SMALL, _beat(move, GREETS))
			if _thick > _thin:
				_say(move, &"beam" if _thick > 1.0 else &"answer" if _thin else &"offer", home + Vector3(0, WAIST, 0))
			for one: int in [id, mate]:
				# They're too close to stretch an arm out to each other, so both fists stay up.
				var actor := cast.hire(one)
				actor.act = Act.IDLE
				actor.aim = Vector2(0.15 * actor.side, -1)
				actor.stopped = not goes
			drill.extra[move] = goes and _thick > 1.0
			if goes and _thick > 0.0:
				drill.press(move)


# Only what somebody tries makes a sound, and only once. The fighters who show their moves by themselves are quiet.
func _say(move: int, kind: StringName, at: Vector3, value := 0) -> void:
	if not _still and drill.tried[move] < drill.lasts[move]:
		acted.emit(kind, drill.who[move], Canyon.ORIGIN + Vector2(at.x, -at.y) * Stage.UNIT, value)


# How far into a move its fighter is, if that takes this long.
func _beat(move: int, lasts: float) -> float:
	if _still:
		return Drill.POSES[move]
	drill.lasts[move] = lasts
	return drill.beat(move)


# To and fro, first the way somebody pushed it.
func _run(id: int, home: Vector3, dt: float) -> void:
	var share := _beat(Move.MOVE, RUNS) / RUNS
	var side := drill.way if share < 0.25 or share >= 0.75 else -drill.way
	var goal := STRIDE * drill.way * (pingpong(share * 4.0 + 1.0, 2.0) - 1.0)
	_spots[Move.MOVE].x = move_toward(_spots[Move.MOVE].x, goal, PACE * dt)
	cast.ask(id, PLACE + Move.MOVE, home + Vector3(ASTERN + _spots[Move.MOVE].x, 0, 0), TALL, Act.RUN, side).stopped = dt == 0.0
	if dt > 0.0:
		drill.press(Move.MOVE, Vector2(side, 0))


# A dash that somebody tries, whichever way it goes, and back to where the shot comes. Up, it ends under the prize.
# To go down, they have to be up first.
static func _open_with(way: Vector2) -> Array:
	var up := maxf(-way.y, 0.0)
	var from := Vector2(MIDDLE - ASIDE * way.x * (1.0 + up), BELOW * maxf(way.y, 0.0))
	var to := Vector2(from.x + ASIDE * way.x * 2.0, ABOVE * up)
	var starts := 0.14 if from.y else 0.04
	return [
		[starts, Act.LEAP if from.y else Act.IDLE, from, 0.5],
		[starts + 0.2, Act.DASH, to, 1.0, true],
		[0.5, Act.FALL if to.y else Act.LAND, Vector2(to.x, 0), 2.0],
		[0.62, Act.LAND, Vector2(to.x, 0), 1.0],
		[0.85, Act.IDLE, Vector2(to.x, 0), 1.0],
		[1.15, Act.RUN, Vector2(LEFT, 0), 1.0],
		[MEETS, Act.IDLE, Vector2(LEFT, 0), 1.0],
	]


# Takes a fighter through its steps, and returns how far along it is.
func _walk(move: int, steps: Array, home: Vector3, fresh: bool, dt: float) -> float:
	var beat := _beat(move, steps[-1][0])
	if fresh:
		_from[move] = steps[-1][2]
	elif beat < _beats[move]:
		# From the top, wherever the fighter is.
		_from[move] = _spots[move]
	var was := _beats[move]
	_beats[move] = beat
	var i := 0
	while i < steps.size() - 1 and beat >= steps[i][0]:
		i += 1
	var began: float = steps[i - 1][0] if i else 0.0
	var from: Vector2 = steps[i - 1][2] if i else _from[move]
	var to: Vector2 = steps[i][2]
	var share: float = (beat - began) / (steps[i][0] - began)
	var spot := Vector2(lerpf(from.x, to.x, share), lerpf(from.y, to.y, ease(share, steps[i][3])))
	var high := _spots[move].y
	_spots[move] = spot
	var act: Act = steps[i][1]
	var way := _way(steps, i, from)
	if steps[i].size() > 4 and beat - dt < began:
		drill.press(move, way)
	elif i + 1 < steps.size() and steps[i + 1].size() > 4 and _way(steps, i + 1, to) and beat > steps[i][0] - POINTS:
		drill.point(move, _way(steps, i + 1, to))
	var actor := cast.ask(_ids[move], PLACE + move, home + Vector3(spot.x, spot.y, 0), TALL, act, -1.0 if to.x < from.x - 0.01 else 1.0)
	if act == Act.DASH:
		actor.aim = way if way else Vector2.RIGHT
	elif act == Act.LAND:
		actor.model.figure.thud = 0.5
	# Whoever was on the ground already only comes to a stop.
	if dt and (beat < was or was < began) and HEARD.has(act) and (act != Act.LAND or high > 0.0):
		var before: Act = steps[i - 1][1] if i else Act.IDLE
		var kind: StringName = &"kick" if before == Act.CLING else &"thud" if before == Act.BOOTS else HEARD[act]
		_say(move, kind, home + Vector3(spot.x, spot.y + WAIST, 0), roundi(way.y))
	if act != Act.IDLE and act != Act.RUN:
		while i and steps[i - 1][1] == act:
			i -= 1
		actor.into = beat - (steps[i - 1][0] if i else 0.0)
	actor.stopped = dt == 0.0
	return beat


# Which way a step that starts here dashes on the screen, where down is down. Zero if it's no dash.
static func _way(steps: Array, i: int, from: Vector2) -> Vector2:
	if steps[i][1] != Act.DASH:
		return Vector2.ZERO
	return ((steps[i][2] - from) * Vector2(1, -1)).normalized()


# Two shots into the rock.
func _fire(model: FighterModel, home: Vector3, beat: float, dt: float) -> void:
	var face := home + Vector3(TARGET, 1.9, 0.6)
	for i: int in SHOTS.size():
		if Demo.passes(SHOTS[i], beat, dt):
			model.fire()
			_muzzle = model.transform * model.muzzle()
			_say(Move.SHOOT, &"cast", _muzzle, SHOTS.size() - 1 - i)
		elif _still:
			_muzzle = model.transform * model.muzzle()
		var gone: float = (beat - SHOTS[i]) * FAST
		var way := face.x - _muzzle.x - TIP
		if gone >= 0.0 and gone < way:
			bolts.hold(i, _muzzle + Vector3(gone, 0, 0), 1.0, BOLT)
		elif gone >= way and gone - dt * FAST < way:
			canyon.crumble(face, 0.1, 3, true)
			_say(Move.SHOOT, &"dig", face, SHOT_HOLE)


# What the marker over a fighter says in a match: how many shots are left, and then that there's a fist.
func _count(x: float, dt: float) -> void:
	var id := _ids[Move.SHOOT]
	var beat := _beats[Move.SHOOT]
	var tag := drill.tag
	drill.tagged = move_toward(drill.tagged, float(id >= 0 and cast.there(id)), dt / 0.2)
	tag.id = drill.who[Move.SHOOT]
	tag.capacity = SHOTS.size()
	tag.take(int(beat < SHOTS[0]) + int(beat < SHOTS[1]))
	var bare := options.fists and not tag.ammo
	if bare and tag.holds == Marker.Holds.SHOTS and not _still:
		tag.bump = 0.3
	tag.holds = Marker.Holds.FISTS if bare else Marker.Holds.SHOTS
	# The fighter holds it large enough.
	tag.gun_left = false
	tag.tick(dt, _still)
	tag.zoom = TAG
	tag.measure(dt)
	tag.at = Vector2(x, HANG)


# Without any shots left, a fist does it too.
func _punch(model: FighterModel, home: Vector3, beat: float, dt: float) -> void:
	drill.extra[Move.SHOOT] = beat >= THROWS and beat < PUNCH[3][0]
	if beat >= THROWS and beat < PUNCH[4][0]:
		model.figure.armed = 0.0
	if beat >= WINDS_UP and beat < PUNCHES:
		model.windup = (beat - WINDS_UP) / (PUNCHES - WINDS_UP)
		drill.press(Move.SHOOT)
	if Demo.passes(THROWS, beat, dt):
		model.throw()
		_say(Move.SHOOT, &"throw", home + Vector3(0, WAIST, 0))
	if Demo.passes(WINDS_UP, beat, dt):
		_say(Move.SHOOT, &"windup", home + Vector3(0, WAIST, 0))
	if Demo.passes(PUNCHES + 0.1, beat, dt):
		var face := home + Vector3(TARGET, 1.9, 0.6)
		canyon.crumble(face, 0.3, 8, true)
		_say(Move.SHOOT, &"dig", face, FIST_HOLE)


# The shot that comes for the one who dashes, until it's caught or sent back.
func _catch(home: Vector3, beat: float, dt: float) -> void:
	var at := home + Vector3(0.25, (Canyon.ORIGIN.y - Drill.CHEST) / Stage.UNIT, 0.4)
	if options.rally:
		at = Cast.hands(home + Vector3(CATCHES, 0, 0), TALL, Vector2.RIGHT)
	var x := at.x - home.x
	if beat < CAUGHT:
		var comes := (CAUGHT - beat) * SLOW
		if x + comes < EDGE:
			bolts.hold(SHOTS.size(), at + Vector3(comes, 0, 0), -1.0, BOLT * _near(x + comes))
	elif options.rally:
		var gone := maxf(0.0, beat - SENDS) * BACK
		if x + gone < EDGE:
			bolts.send_back(drill.who[Move.DASH], at, 1.0, TALL / Cast.PIXELS * _near(x + gone),
				(beat - CAUGHT) / (SENDS - CAUGHT), gone)
	drill.gain = beat - CAUGHT if beat >= CAUGHT and not options.rally else INF
	if Demo.passes(CAUGHT, beat, dt):
		_say(Move.DASH, &"rally" if options.rally else &"dodge", at)


# The wind that trails behind a dash, whichever way it goes.
func _blow(home: Vector3, beat: float, steps: Array) -> void:
	for i: int in range(1, steps.size()):
		var way: Vector2 = steps[i][2] - steps[i - 1][2]
		var far := way.length()
		if steps[i][1] != Act.DASH or not far:
			continue
		var began: float = steps[i - 1][0]
		var takes: float = steps[i][0] - began
		var head := far * clampf((beat - began) / takes, 0.0, 1.0)
		var tail := far * clampf((beat - began - TRAILS) / takes, 0.0, 1.0)
		if head - tail > 0.05:
			# It starts behind the body, not in the middle of it.
			var back := 1.7 * minf(1.0, head - tail)
			way /= far
			var from: Vector2 = steps[i - 1][2] + Vector2(0, WAIST) + way * (tail - back)
			_wind.visible = true
			_wind.position = home + Vector3(from.x, from.y, -0.3)
			_wind.rotation.z = way.angle()
			_wind.scale = Vector3(head - tail + back, 1, 1)


# The prize over the one who dashes. On the way up they take it along, and wear what was in it until the end.
func _offer(model: FighterModel, home: Vector3, beat: float, dt: float) -> void:
	var taken := 0.315
	var aim := Vector2.UP
	if drill.dashes:
		aim = drill.dashes
		taken = 0.16 if aim.y < -0.6 else INF
	var spot := _spots[Move.DASH] + Vector2(0, WAIST) + Vector2(aim.x, -aim.y) * ARM
	var worn := _gift.offer(home + Vector3(MIDDLE, PRIZE, 0.6), home + Vector3(spot.x, spot.y, 0.6), beat - taken, beat - NEXT)
	model.wear(Gift.SUIT if worn else 0)
	if Demo.passes(taken, beat, dt):
		_say(Move.DASH, &"pickup", home + Vector3(spot.x, spot.y, 0), Gift.SUIT)


# Shots come out of nowhere at the edge of the column, and that's where they go.
static func _near(x: float) -> float:
	return smoothstep(EDGE, EDGE - 0.6, x)


func _stand_up(riser: Lineup.Riser, size: Vector2, key: int) -> void:
	Demo.pillar(riser, canyon, size, key)
	add_child(riser.node)


func _build_plank() -> void:
	var wide := PLANK.x / PLANK.y * 100.0
	var outline := Letters.piece(PackedVector2Array([Vector2(0, 20), Vector2(18, 0), Vector2(wide - 22, 0), Vector2(wide, 24),
		Vector2(wide - 10, 64), Vector2(wide - 46, 100), Vector2(38, 100), Vector2(8, 60)]))
	canyon.add(Plinth.hew(outline, PLANK, [[0.17, Look.CREAM], [0.17, Look.MAGENTA], [0.3, Look.ORANGE]], 435),
		Vector3.ZERO, canyon.rock, _plank.node)
	_plank.deep = SHELF + 0.6
	_plank.node.visible = false
	add_child(_plank.node)


# The Bro-Fu's line, and the wind behind a dash to the right: one unit long, and thinner towards its tail.
func _build_lines() -> void:
	_beam = Demo.line(canyon)
	add_child(_beam)
	var made := Shape.new()
	for streak: Array in [[-0.95, 0.0, 0.05], [-0.45, 0.25, 0.08], [0.0, 0.0, 0.1], [0.5, 0.15, 0.08], [0.95, 0.35, 0.05]]:
		var high: float = streak[0]
		var half: float = streak[2]
		made.tri(Vector3(streak[1], high, 0), Vector3(1, high + half, 0), Vector3(1, high - half, 0), Look.CLOUD)
	canyon.add(made.mesh(), Vector3.ZERO, canyon.rock, _wind)
	_wind.visible = false
	add_child(_wind)
