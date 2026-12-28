extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Framing = preload("res://game/framing.gd")
const Objective = preload("res://game/objective.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")

const Mode = Rules.Mode
const MODE_NAMES := Rules.MODE_NAMES
enum Phase { READY, PLAY, RESULT, DONE }
# What the canyon does on a map: it stands, falls onto its back in the middle of the fight, or lies on it from the start.
enum Plan { STAND, FALL, LIE }
const MOVES := [&"", &"jump", &"flip", &"kick", &"dash", &"land", &"launch", &"warp", &"dive", &"thud", &"kip"]
const WARNING := 19.0
const SHRINK := 22.0
const SURGE_PERIOD := 0.61
const BLACKOUT := 33.0
# In a sword fight they're the ropes of a ring. They stop this far either side of the middle and leave the last ones this
# long, so it's a sword that wins the round.
const RING := 200.0
const STAND_OFF := 12.0
# How long the camera takes to the middle of the map once they start, so that they come from the sides of the picture.
const CENTRE := 3.0
# Somebody this far away from a rope is clear of it. Whoever has been behind it for longer than this until then is held up
# by some rock.
const CLEAR := 24.0
const HELD_UP := 0.2
# Whoever is sent through the rock is out of it once it's open that far ahead of them, and behind them up to the rope.
const WAY_FREE := 40.0
# This long before the ropes come it's too late to set off round the outside of the map.
const LAST_WAY_ROUND := 1.5
# How long somebody who's out has to wait until they can point out their partner's sword, because they're often still hammering
# the button they went down with. Then how long until they can do it again, and how often until their partner has it back.
const HUSH := 0.5
const PING := 2.0
const PINGS := 2
# Nobody who's out has to watch for long: in a sword fight sudden death comes this many seconds after the first of them at
# the latest, but never this early in a round.
const WATCH := 10.0
const TOO_SOON := 12.0
# When it comes in a duel, where it's the same two chasing each other all the time.
const DUEL_ENDS := 18.0
const HEADS_UP := 1.0
# How long before a wait is over a press already counts.
const EARLY := 0.10
const MAPS := 7
const JOB_MAPS := 3
# The canyon doesn't turn by itself in this many last seconds of a timed map.
const PHOTO := 5
const SOLO_STARTS := [[0, 2, 1, 3], [0, 1, 2, 3], [0, 1, 3, 2]]
const INTERMISSION := 1.38
const RESULT_GUARD := 0.38
# Nobody has won the round yet, and it isn't a draw either.
const UNDECIDED := -2
# Rock has to come at someone faster than this to hurt.
const CRUSH_SPEED := 60.0
## How long everything stands still when a sword gets somebody.
const CUT_FREEZE := 0.1
const DISARM_FREEZE := 0.05
# A slash that gets to somebody stands still there for this long, and only then does it do anything. So everybody sees who has
# met whom, and whoever slashes back by then has met the sword after all. It's a part of the time above, not on top of it.
const LAST_MOMENT := 0.05
## The cut that decides a round goes on in slow motion for this many seconds, and the one that decides the match for longer.
const SLOW := 0.6
const SLOW_FINAL := 0.9
# How fast everything goes then, as a share, and how much of that time has passed when it picks up speed again.
const SLOWEST := 0.18
const PICKS_UP := 0.6
# How long it takes to get close to it, in seconds, and to get back, and how close that is.
const GOES_IN := 0.2
const GOES_BACK := 0.22
const CLOSER := 1.5
const CLOSER_FINAL := 1.8
## This long before somebody gets up again, all that's left of them goes to where they're going to stand.
const GATHERS := 0.7
## How close to where somebody lies their partner has to be to stand on them, to the side and up or down. On a narrow ledge it's only as
## wide as that, but never less than this.
const BESIDE := Vector2(40, 26)
const NARROW := 12.0
# And how far to the other side they get up, clear of each other.
const ASIDE := 44.0
## How long whoever is down lies still, until all that's left of them has come down too, how fast they drag themselves along after that,
## which is a quarter as fast as everybody runs, and how fast they fall at most.
const LIES_STILL := 0.7
const CRAWL := 80.0
const FALLS := 920.0
# A computer drags itself to within this much of its partner.
const NEAR_ENOUGH := 20.0
# A lift can go this far in a tick and still take along whoever lies on it.
const HOLDS_ON := 8.0
# How often they look whether the ground they lie on has changed, in seconds, because somebody may dig there, and how finely, in pixels.
const LOOKS := 0.25
const FINE := 4.0
## From closer than this nobody could get out of the way of their own sword coming back. So it only gets knocked away.
const PARRY_ROOM := 110.0
# How fast a sword flies out of somebody's hand: past whoever did it, and up.
const LOSS := Vector2(280, 460)
const DISARM_LOSS := Vector2(280, 720)
# It starts this far from their middle: towards whoever did it, and up.
const LOOSE := Vector2(24, 26)
# A throw from a gamepad turns this far towards a rival, in radians, and a slash this much further than it cuts anyway.
const THROW_HELP := 0.2
const SLASH_HELP := 1.05
# Half of the way from one of eight directions to the next.
const EIGHTH := PI / 8.0
# That also makes up for winding up too much or too little. But it gets no further than this much of the way it would go.
const STRETCH := 1.2

signal event(kind: StringName, actor: int, target: int, at: Vector2, value: int)

var controls: Controls
var rules: Rules
var mode: Mode
var initial_seed: int
var players: Array[int]
var sides: Array[int] = []
var fighters: Array[Fighter] = []
## Every sword, wherever it is. Someone can have extra ones in the air.
var swords: Array[Sword] = []
## What everyone's power-ups do, or null without any.
var perks: Perks
## How much longer everything stands still.
var freeze := 0.0
# The slashes that have just got to somebody: whose sword, whom, and whether it's going to kill them.
var _touches: Array[Array] = []
# Who has been cut since everything last moved, and who did each of those.
var _felled: Array[Fighter] = []
var _fellers: Array[Fighter] = []
# Whose beam is out, one bit each.
var _doused := 0
# What did it, while a hit, a knockout or a block is being sent: slash, sword (thrown), blast (a power-up), ram (on a hook), punch, stomp,
# spikes, rock, roll (a round stone) or walls.
var how := &""
# The falling rock or the round stone behind the event being sent.
var boulder: Arena.Boulder
var roller: Arena.Roller
var arena: Arena
var scores: Array[int] = [0, 0, 0, 0]
var map_kos: Array[int] = [0, 0, 0, 0]
# Who was cut first on each side, in the last map where anybody there was, and which map that was.
var _fell: Dictionary[int, int] = {}
var _fell_in: Dictionary[int, int] = {}
var job: Objective
# The world prize someone has taken, and the seconds until it hits. Without Heads Up most hit at
# once, but the rock never turns without a warning.
var coming := Rules.World.NORMAL
var coming_in := 0.0
var map := 1
# Whether it's two against two. Otherwise everyone's a side of their own.
var pairs := false
# How many seconds someone is out for, or 0 for until the next map.
var out_for: int:
	get: return rules.return_delay(mode, players.size())
var timed: bool:
	get: return out_for > 0
# How many rounds win the match, or 0 where the points do.
var to_win: int:
	get: return rules.to_win if mode == Mode.LAST else 0
var map_limit: int:
	get: return JOB_MAPS if job else MAPS
var phase := Phase.READY
var clock := 0.0
# How long the break after this map lasts.
var intermission := INTERMISSION
# How long the cut that has decided this map goes on in slow motion, or 0 if no cut did. The clock of the break starts that much before
# RESULT_GUARD.
var slows := 0.0
var elapsed := 0.0
var round_winner := -1
var winner := -1
var edge := 0.0
## Whether the walls are on the move.
var closing := false
## When they start, and when the countdown to that does.
var walls_from := SHRINK
var countdown: float:
	get: return walls_from - (SHRINK - WARNING)
## When sudden death begins: as soon as the walls start, and from then on any cut is the end.
var sudden: float:
	get: return walls_from
## When they've closed for good, and not even a dash helps.
var blackout: float:
	get: return walls_from + (BLACKOUT - SHRINK) + STAND_OFF
var _next_surge := SHRINK
# How much longer everyone's pings stay off, and how often they've pointed out the sword that's lost now, by the number of the player.
var _hush: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _pings: Array[int] = [0, 0, 0, 0]
var _spiked := 0
var _bringer: Fighter
var _framing: Framing
# The next map, growing a bite a tick while this one is played, so that it opens without a stutter.
var _next: Arena.Survey
# What the canyon still has to do on this map, and what it does on the ones after it. Those have dice of their own.
var _plan := Plan.STAND
var _plans: Array[Plan] = []
var _dice := RandomNumberGenerator.new()


func _init(inputs: Controls, key: int, scoring: Mode, options := Rules.new()) -> void:
	controls = inputs
	mode = scoring
	rules = options.bared() as Rules
	initial_seed = key
	players = controls.lineup()
	pairs = players.size() == 4 and not rules.solo
	for id: int in players:
		if side_of(id) not in sides:
			sides.append(side_of(id))
	if mode == Mode.PAY:
		# Whoever has the golden sword has no hand free for a second one.
		rules.perks &= ~(1 << Perks.Perk.TWIN)
	if rules.perks or rules.all_turns:
		perks = Perks.new(self)
	_dice.seed = key ^ 0x7117
	_open_map()


func side_of(id: int) -> int:
	return id % 2 if pairs else id


func nearest_rival(actor: Fighter) -> Fighter:
	var nearest: Fighter
	var best := INF
	for other: Fighter in fighters:
		if other.side == actor.side or other.hp <= 0:
			continue
		var gap := arena.delta(actor.pos, other.pos).length_squared()
		if gap < best:
			nearest = other
			best = gap
	return nearest


func teammate(actor: Fighter) -> Fighter:
	for other: Fighter in fighters:
		if other != actor and other.side == actor.side and other.hp > 0:
			return other
	return null


# Never the same kind of canyon twice running.
func _seed_of(number: int) -> int:
	var key := posmod(initial_seed + (number - 1) * 104729, 1000000)
	var stride := 240 if key < 500000 else -240
	while arena and Arena.shape_for(key) == arena.shape:
		key += stride
	return key


# The other sides of this map come first, because they can be needed any moment, until the round is decided.
func _look_ahead() -> void:
	if (arena.growing and phase == Phase.PLAY) or (mode != Mode.LAST and map >= map_limit):
		return
	if not _next:
		_next = Arena.chart(_seed_of(map + 1), players.size(), rules)
	if not _next.done:
		_next.work()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and arena:
		arena.close()


func _open_map() -> void:
	if arena:
		arena.close()
	arena = Arena.new(_seed_of(map), players.size(), rules, _next)
	_next = null
	arena.shattered.connect(_glass)
	arena.rockfall.connect(_rockfall)
	arena.split.connect(_split)
	arena.rolled.connect(_rolled)
	_plan = _next_plan()
	if _plan == Plan.LIE:
		arena.start_lying()
	else:
		arena.wind(timed, _plan == Plan.FALL)
	if mode == Mode.PAY:
		job = Objective.new(arena)
	intermission = INTERMISSION
	fighters.clear()
	swords.clear()
	_touches.clear()
	_felled.clear()
	_fellers.clear()
	slows = 0.0
	_doused = 0
	freeze = 0.0
	map_kos.fill(0)
	for i: int in players.size():
		var id := players[i]
		if controls.seats[id].source == Controls.CPU:
			controls.seats[id].release()
		var start := arena.spawns[_start_of(i)]
		var body := Fighter.new(id, side_of(id), start, arena)
		body.shielded = gets_shield(id)
		fighters.append(body)
		if body.sword:
			swords.append(body.sword)
	if job:
		swords.append(job.sword)
	_framing = Framing.new(arena, fighters, controls) if rules.dynamic_camera else null
	phase = Phase.READY
	round_winner = -1
	clock = 0.0
	elapsed = 0.0
	edge = 0.0
	closing = false
	walls_from = DUEL_ENDS if players.size() == 2 else SHRINK
	_next_surge = walls_from
	_spiked = 0
	coming = Rules.World.NORMAL
	coming_in = 0.0
	if perks:
		perks.open()


# Of every four maps the canyon falls over on one of the first two, and lies there on one of the others. Nobody can tell
# which. Where the round was over before it fell, it does so on the next one instead.
func _next_plan() -> Plan:
	if rules.flip:
		return Plan.STAND
	if rules.tilt == Rules.Tilt.ALWAYS:
		return Plan.LIE
	if rules.tilt == Rules.Tilt.NEVER or mode not in [Mode.LAST, Mode.SLAYER]:
		return Plan.STAND
	if _plan == Plan.FALL or rules.tilt == Rules.Tilt.FALLS:
		return Plan.FALL
	if _plans.is_empty():
		for special: Plan in [Plan.FALL, Plan.LIE]:
			_plans.append(special)
			_plans.insert(_plans.size() - _dice.randi_range(0, 1), Plan.STAND)
	return _plans.pop_front()


# Which of the map's starts is for this place in the line-up. With four, the first and third are close together, and so
# are the second and fourth. Partners keep those. On your own you change around, and so does who's beside you.
func _start_of(place: int) -> int:
	if pairs or players.size() < 3:
		return place
	var turn := posmod(initial_seed + map - 1, 6)
	return (place + turn) % 3 if players.size() == 3 else SOLO_STARTS[turn % 3][(place + turn % 2 * 2) % 4]


func _glass(panel: Arena.Platform) -> void:
	event.emit(&"glass", -1, -1, panel.pos, int(panel.width))


func _rockfall(kind: StringName, piece: Arena.Boulder) -> void:
	boulder = piece
	var cells := piece.lost if kind == &"grind" else piece.cells
	event.emit(kind, piece.digger, -1, arena.wrap_point(piece.box().get_center()), cells.size())
	boulder = null


func _split(island: Arena.Ground.Island, digger: int) -> void:
	event.emit(&"split", digger, -1, arena.wrap_point(island.hole), island.cells.size())


func _rolled(kind: StringName, stone: Arena.Roller) -> void:
	roller = stone
	var at := stone.pos
	if kind == &"plough":
		at = arena.wrap_point(at + Vector2(stone.way * Arena.Roller.RADIUS, 0))
	event.emit(kind, stone.digger, -1, at, int(Arena.Roller.RADIUS))
	roller = null


func _ready_duration(which := map) -> float:
	return 1.12 if which == 1 else 0.74


func queue_opens_at() -> float:
	return _ready_duration() - EARLY


## How many seconds it is until they can fight. That's none while they do, and it never comes once the match is over.
func fights_in() -> float:
	match phase:
		Phase.PLAY:
			return 0.0
		Phase.READY:
			return _ready_duration() - clock
		Phase.RESULT when not _over():
			return maxf(freeze, 0.0) + intermission - clock + _ready_duration(map + 1)
	return INF


## Whether a slash has just got to somebody, and everything stands still until it's clear what comes of that.
func holds() -> bool:
	return not _touches.is_empty()


## How fast everything goes, as a share: 0 while it stands still, and less than 1 only right after the cut that decides a round.
func pace() -> float:
	if freeze > 0.0001:
		return 0.0
	return lerpf(SLOWEST, 1.0, smoothstep(PICKS_UP, 1.0, _slowed() / slows)) if slows and phase == Phase.RESULT else 1.0


## How many seconds it is until that's over, with the moment in which everything stands still.
func slow_left() -> float:
	return maxf(freeze, 0.0) + maxf(0.0, slows - _slowed()) if slows and phase == Phase.RESULT else 0.0


## How close everybody is to look at that cut: from 0 to 1 and back, and always 0 without one.
func closeness() -> float:
	if not slows or phase != Phase.RESULT:
		return 0.0
	return smoothstep(0.0, GOES_IN, _slowed()) * (1.0 - smoothstep(slows - GOES_BACK, slows, _slowed()))


# How many seconds of the slow motion have passed.
func _slowed() -> float:
	return clock - (RESULT_GUARD - slows)


func step(dt: float) -> void:
	if freeze > 0.0001:
		freeze -= dt
		for body: Fighter in fighters:
			if body.hp > 0:
				# Whatever they press goes where they point right now.
				if body.tracks_aim(controls.seats[body.id]):
					_aim(body, body.center())
				_keep_press(controls.seats[body.id])
		if _touches and freeze <= 0.0001:
			_settle()
		return
	_felled.clear()
	_fellers.clear()
	clock += dt
	if phase == Phase.RESULT and clock >= intermission:
		advance_result()
		return
	if phase in [Phase.RESULT, Phase.DONE]:
		_wind_down(dt * pace())
		return
	if phase == Phase.READY:
		_wait(dt, clock >= queue_opens_at())
		if clock >= _ready_duration():
			phase = Phase.PLAY
			clock = 0.0
			event.emit(&"go", -1, -1, Vector2.ZERO, arena.map_seed)
		return
	if phase != Phase.PLAY:
		return
	if arena.turn:
		_turn(dt)
		return
	elapsed += dt
	_look_ahead()
	if coming_in > 0:
		coming_in -= dt
		if coming_in <= 0.00001:
			_change_world(coming, _bringer)
	var previous := arena.world
	var left := arena.world_left
	if not arena.turn:
		arena.advance(dt)
	if previous != arena.world:
		if arena.turn:
			_uproot()
		event.emit(&"world", -1, -1, Vector2.ZERO, arena.world)
	elif left > HEADS_UP and arena.world_left <= HEADS_UP:
		event.emit(&"omen", -1, -1, Vector2.ZERO, Rules.World.NORMAL)
	if arena.turn:
		# The match clock stops for a turn, from the tick it starts on.
		elapsed -= dt
		return
	_stir()
	if timed or rules.revive:
		_returns(dt)
	var pointer_pilot := _run(dt)
	# Only a landing this tick leaves a pane its full time.
	for pane: Arena.Platform in arena.platforms:
		if pane.timer == Arena.GLASS_WARNING:
			event.emit(&"crack", -1, -1, pane.pos, int(pane.width))
	if _framing:
		_framing.advance(dt, arena, fighters, _middle_in(), true, _turns_half())
	# Clicks use the image at input time. A resting cursor tracks the new image.
	if pointer_pilot:
		_aim(pointer_pilot, pointer_pilot.center())
	_empty_hands(dt)
	_fence(dt)
	_beams()
	_blows()
	_spikes(dt)
	_crush()
	_run_over()
	if timed:
		var before: Arena.Platform = job.stop if job else null
		if job:
			_work(dt)
		if _time_up():
			_end_map(_leader(job.points if job else map_kos))
			return
		if job and before != job.stop:
			event.emit(&"move", -1, -1, job.cash, 0)
		return
	_standoff(dt)
	# Process the entire tick before choosing a winner: the last two can trade.
	_check_survivors()


func _work(dt: float) -> void:
	var holder := job.carrier
	for worker: Fighter in job.advance(dt, fighters):
		job.points[worker.side] += 1
		scores[worker.side] += 1
		event.emit(&"point", worker.id, -1, worker.center(), scores[worker.side])
	if holder != job.carrier:
		if holder:
			event.emit(&"drop", holder.id, -1, job.cash, 0)
		else:
			event.emit(&"carry", job.carrier.id, -1, job.cash, job.take)


func _time_up() -> bool:
	return elapsed + 0.00001 >= rules.seconds


# Everyone standing runs, jumps and aims. Returns whoever aims with the mouse, who has to once the camera has moved.
func _run(dt: float) -> Fighter:
	var pointer_pilot: Fighter
	for body: Fighter in fighters:
		if body.hp <= 0:
			if phase == Phase.PLAY:
				_point_out(body, dt)
			continue
		_hush[body.id] = HUSH
		var seat := _seat(body.id)
		var track_aim := body.tracks_aim(seat)
		seat.pressed |= seat.queued
		seat.queued = 0
		var before := body.center()
		if arena.lies:
			Slopes.budge(body, fighters)
			Slopes.stalk(body, seat.lean(), fighters)
		var motion := body.advance(dt, seat, arena)
		if arena.lies:
			body.landing = Slopes.touchdown(body)
		if track_aim:
			if seat.source == Controls.WASD and not controls.click.is_finite():
				pointer_pilot = body
			else:
				_aim(body, before)
		if motion != Fighter.Move.NONE:
			event.emit(MOVES[motion], body.id, -1, body.pos, 0)
			if arena.lies and motion == Fighter.Move.LAND and Slopes.sunk(body):
				event.emit(&"tumble", body.id, -1, body.center(), 0)
			if perks and motion == Fighter.Move.DASH:
				perks.dash(body)
			elif perks and motion in [Fighter.Move.JUMP, Fighter.Move.FLIP, Fighter.Move.KICK]:
				perks.jump(body)
	return pointer_pilot


# With Slash or Throw, whoever is out shows their partner where the sword is that they've lost. It changes nothing about the fight.
func _point_out(out: Fighter, dt: float) -> void:
	var seat := controls.seats[out.id]
	var pressed := (seat.pressed | seat.queued) & (Controls.ATTACK | Controls.THROW)
	seat.queued = 0
	_hush[out.id] -= dt
	var partner := teammate(out)
	var lost: Sword
	for sword: Sword in [partner.other, partner.sword] if partner else []:
		if sword and not sword.in_hand():
			lost = sword
	if not lost:
		_pings[out.id] = 0
	elif pressed and _hush[out.id] <= 0.0 and _pings[out.id] < PINGS and seat.source != Controls.CPU:
		_hush[out.id] = PING
		_pings[out.id] += 1
		event.emit(&"ping", out.id, partner.id, lost.pos, 0)


# After the match, whatever people press is for the menu.
func _seat(id: int) -> Controls.Seat:
	return Controls.Seat.new() if phase == Phase.DONE else controls.seats[id]


# The round is decided, so nobody can be hurt any more. The map stands still, but whoever is left runs about, swords fly on
# and loose rock comes down.
func _wind_down(dt: float) -> void:
	if phase == Phase.RESULT:
		_look_ahead()
	# Anyone still hanging in the air after a flip comes down, too.
	arena.flipped += dt
	arena.bring_down(dt)
	var pointer_pilot := _run(dt)
	if job:
		job.drift()
	for sword: Sword in swords:
		sword.tick(dt)
	for body: Fighter in fighters:
		if body.hp > 0 and not body.sword.in_hand():
			_call_back(body, dt)
	_fly_swords(dt, false)
	_fetch()
	if perks:
		perks.step(dt)
	if _framing:
		_framing.near = 0.0 if rules.still else closeness()
		_framing.advance(dt, arena, fighters, INF, false)
	if pointer_pilot:
		_aim(pointer_pilot, pointer_pilot.center())


# Nobody can move for now. They can still aim, and a press right at the end counts once it's over.
func _wait(dt: float, ending: bool) -> void:
	if _framing:
		_framing.advance(dt, arena, fighters, _tips_in(), true, _turns_half())
	for body: Fighter in fighters:
		if body.hp <= 0:
			continue
		var seat := controls.seats[body.id]
		if body.tracks_aim(seat):
			_aim(body, body.center())
		if ending:
			_keep_press(seat)
		if seat.source == Controls.CPU:
			_scout(body)
	arena.work()
	if perks:
		perks.wait(dt)


# It counts as soon as everyone can move.
func _keep_press(seat: Controls.Seat) -> void:
	seat.queued |= seat.pressed & (Controls.JUMP | Controls.ATTACK | Controls.DODGE | Controls.DROP | Controls.HOP | Controls.THROW)


# How long the camera has until it must be on the middle of the map: that's where the rock tips over, and where the last of a
# sword fight have their ring. INF if there's no hurry.
func _middle_in() -> float:
	return maxf(0.0, walls_from + CENTRE - elapsed) if not timed and elapsed >= walls_from else _tips_in()


# How long until the rock tips over, either way. INF if it isn't about to.
func _tips_in() -> float:
	if arena.turn:
		return 0.0 if _wheels(arena.turn.kind) else INF
	if _wheels(coming):
		return coming_in
	return arena.world_left if _wheels(arena.world) and arena.world_left <= HEADS_UP else INF


# Whether the rock goes round like a wheel for this, about the middle of the map.
static func _wheels(world: Rules.World) -> bool:
	return world == Rules.World.ROLL or (Rules.upends and world == Rules.World.FLIP)


# Half a turn can go about the edge of the map as well as about its middle, so the camera has less far to go for one.
func _turns_half() -> bool:
	return (arena.turn.kind if arena.turn else coming if coming else arena.world) == Rules.World.FLIP and _tips_in() < INF


# CPUs work out their next move while everybody waits.
func _scout(body: Fighter) -> void:
	var rival := nearest_rival(body)
	if not job and not rival:
		return
	var paths := arena.paths()
	var goal := job.cash - Vector2(0, Fighter.HALF_HEIGHT * arena.down) if job else rival.center()
	paths.ask(paths.node_at(body.center()), paths.node_at(goal), true)


# The rock has begun to turn. Nobody's holding on to it now, and there has to be room for everyone
# on its other side. While it lies on its back there's room everywhere, but not all of that is in the picture.
func _uproot() -> void:
	var turn := arena.turn
	var falls := arena.world == Rules.World.TILT
	if perks:
		perks.uproot()
	for body: Fighter in fighters:
		body.uproot()
		_lie_still(body)
		if turn.kind == Rules.World.TILT:
			Slopes.let_go(body)
		var inward := arena.inward(body.center()) if body.hp > 0 else Vector2.ZERO
		turn.hung.append(body.center())
		turn.inward.append(inward)
		turn.aside.append(inward + arena.let_out(body.box(inward)) if not falls and (body.hp > 0 or waits(body)) else Vector2.ZERO)
		body.berth = 0.0
	for sword: Sword in swords:
		if not sword.in_hand():
			sword.drop()
			sword.hung = sword.pos
			if falls:
				sword.aside = Slopes.into_sight(arena, arena.nearest(sword.pos))
				sword.over = Slopes.DROP
				sword.rising = 0.0
			else:
				sword.aside = arena.let_out(Rect2(sword.pos - Vector2(6, 16), Vector2(12, 32)))
	if falls:
		turn.aside = Slopes.scatter(fighters)
	if job and turn.kind != Rules.World.TILT:
		job.turn()


# Everyone hangs where they are while the rock goes round. Anyone the edge of the picture would cut in two comes in from there
# first, and anyone the rock would land on is moved clear of it on the way. When it falls onto its back, the landing throws them.
func _turn(dt: float) -> void:
	var turn := arena.turn
	var before := turn.progress
	turn.progress = minf(1.0, before + dt / turn.length)
	var over := turn.progress > 0.9999
	var hits := Arena.SLAM if arena.lies else Arena.STANDS
	if turn.kind == Rules.World.TILT and before < hits and turn.progress >= hits:
		event.emit(&"bang", -1, -1, turn.pivot, arena.world)
	var falls := arena.world == Rules.World.TILT
	var share := arena.thrown if falls else smoothstep(0.35, 0.85, turn.progress)
	var comes := ease(turn.progress * turn.length / Arena.COMES_IN, 0.5)
	for i: int in fighters.size():
		if not turn.aside[i] and not turn.inward[i]:
			continue
		fighters[i].center_on(turn.hung[i] + turn.inward[i] * comes + (turn.aside[i] - turn.inward[i]) * share)
		if falls:
			Slopes.hang(fighters[i])
	for sword: Sword in swords:
		if sword.aside:
			sword.pos = arena.wrap_point(sword.hung + sword.aside * share)
			sword.last = sword.pos
	if turn.kind == Rules.World.TILT and not arena.lies:
		# They lift off first, so the wall can come up under them.
		var lifts := minf(1.0, (turn.progress - before) / maxf(0.001, Slopes.LIFT_OFF - before))
		for i: int in fighters.size():
			Slopes.lift(fighters[i], fighters[i].center() + turn.inward[i] * (1.0 - comes), lifts)
		for sword: Sword in swords:
			sword.over = minf(Slopes.DROP, sword.over + Slopes.DROP * dt / turn.length / Slopes.LIFT_OFF)
	_wait(dt, (1.0 - turn.progress) * turn.length <= EARLY)
	if not over:
		return
	arena.turn = null
	for sword: Sword in swords:
		sword.aside = Vector2.ZERO
	event.emit(&"turned", -1, -1, turn.pivot, arena.world)
	for body: Fighter in fighters:
		if not arena.lies:
			body.height = 0.0
		if body.hp > 0:
			body.find_footing()
	for hole: Vector2 in turn.holes:
		event.emit(&"dig", -1, -1, hole, roundi(Arena.WAY_OUT))


func _returns(dt: float) -> void:
	for i: int in fighters.size():
		var out := fighters[i]
		if waits(out):
			_revive(i, dt)
		elif timed and out.hp <= 0:
			out.return_in = maxf(0.0, out.return_in - dt)
			if out.return_in <= 0.00001:
				_bring_back(i, _return_spot(out))


# Whoever is cut in teams lies there until their partner has stood on them for long enough. What they've done of that is kept while
# they have to be somewhere else. The place comes along when the rock goes or turns, but nobody gets to it behind the ropes.
func _revive(i: int, dt: float) -> void:
	var out := fighters[i]
	var mate := teammate(out)
	if not mate or _walled_in(out.pos.x):
		out.return_in = 0.0
		out.lifted = false
		_lie_still(out)
		return
	if rules.crawl:
		_crawl(out, mate, dt)
	_find_place(out, dt)
	var stands := _stands_on(mate, out)
	if stands and (not out.lifted or arena.delta(mate.pos, out.pos + out.rises).length() < ASIDE * 0.6):
		# Their partner may walk over to that side meanwhile.
		out.rises = _room_beside(out, mate)
	out.lifted = stands
	if stands:
		out.return_in = maxf(0.0, out.return_in - dt)
		if out.return_in <= 0.00001:
			_bring_back(i, _up_again(out), mate.id)


# Whoever lies there drags themselves along with the stick, but not out from under their partner. If they let go of it right beside a
# wall or the end of a ledge, they come back from there until all of the place fits.
func _crawl(out: Fighter, mate: Fighter, dt: float) -> void:
	out.lies_for += dt
	out.crawls = Vector2.ZERO
	if out.lies_for < LIES_STILL or out.drops > 0.0 or _stands_on(mate, out):
		return
	var seat := controls.seats[out.id]
	var way := seat.lean() if arena.lies else Vector2(seat.move_axis(), 0)
	if seat.source == Controls.CPU:
		way = _creeps(out, arena.delta(out.pos, mate.pos))
	if not way and absf(out.short) >= FINE and not arena.lies:
		way = Vector2(signf(out.short), 0)
	if way and _drag(out, way * CRAWL * dt):
		out.crawls = way * CRAWL
		out.crept = true


# Which way a computer drags itself to get closer to its partner. It only goes over the end of a ledge if they're further down, and
# otherwise it leaves room for all of the place.
func _creeps(out: Fighter, gap: Vector2) -> Vector2:
	if arena.lies:
		return gap.normalized()
	var way := Vector2(signf(gap.x), 0)
	if absf(gap.x) < NEAR_ENOUGH or (gap.y * out.down < Fighter.HALF_HEIGHT and not _ground_beside(out, way.x * BESIDE.x).is_finite()):
		return Vector2.ZERO
	return way


# This far along the ground, and over the end of a ledge if there's a floor below that. Whoever lies on the canyon's back gets anywhere
# but into a pit. Returns whether there's a way.
func _drag(out: Fighter, step: Vector2) -> bool:
	if _walled_in(arena.wrap_point(out.pos + step).x):
		return false
	if arena.lies:
		out.center_on(out.center() + step)
		return true
	var along := _ground_beside(out, step.x)
	if along.is_finite():
		step = along
	elif arena.ground.hits(out.box(step)) or out.room_below(arena.height, step) >= arena.height:
		return false
	out.pos = arena.wrap_point(out.pos + step)
	return true


# The way along the ground to a place this far beside them, at most a step up or down. INF if there's none.
func _ground_beside(out: Fighter, far: float) -> Vector2:
	var step := Vector2(far, -Fighter.STEP * out.down)
	var room := out.room_below(2.0 * Fighter.STEP, step)
	return step + Vector2(0, room * out.down) if room < 2.0 * Fighter.STEP and not arena.ground.hits(out.box(step)) else Vector2.INF


func _lie_still(body: Fighter) -> void:
	body.crawls = Vector2.ZERO
	body.drops = 0.0
	body.crept = false
	body.short = 0.0


func _stands_on(body: Fighter, out: Fighter) -> bool:
	var gap := arena.delta(out.pos, body.pos).abs()
	if body.dash > 0.0:
		return false
	return body.rising <= 0.0 and gap.length() <= BESIDE.x if arena.lies else body.ground != null and gap.x <= out.berth + Fighter.HALF_WIDTH and gap.y <= BESIDE.y


# How far from where somebody lies there's room for them to get up: on the other side of there than their partner is, or else on that
# one. Without any room it's right there.
func _room_beside(out: Fighter, mate: Fighter) -> Vector2:
	var away := arena.delta(mate.pos, out.pos).x
	var side := signf(away) if away else -float(mate.facing)
	for far: float in [side * ASIDE, -side * ASIDE, side * ASIDE * 0.6, -side * ASIDE * 0.6]:
		if arena.lies:
			if not arena.relief.pit_at(out.center() + Vector2(far, 0), Slopes.LIP):
				return Vector2(far, 0)
			continue
		var there := _ground_beside(out, far)
		if there.is_finite():
			return there
	# On the edge of a narrow ledge it's off that.
	for far: float in [side * ASIDE, -side * ASIDE]:
		if not arena.lies and not arena.ground.hits(out.box(Vector2(far, 0))):
			return Vector2(far, 0)
	return Vector2.ZERO


## Whether they lie there and their partner can bring them back.
func waits(body: Fighter) -> bool:
	return body.hp <= 0 and body.return_in > 0.0 and not timed and phase == Phase.PLAY


## Whom this one can bring back, or null.
func fallen(body: Fighter) -> Fighter:
	for other: Fighter in fighters:
		if other != body and other.side == body.side and waits(other):
			return other
	return null


# It's on the ground under where they were cut, because that's where they've fallen, and never in a pit. If the ground there goes, or
# they've dragged themselves off it, they fall.
func _find_place(out: Fighter, dt: float) -> void:
	if arena.lies:
		out.center_on(arena.relief.beside(out.center(), Slopes.LIP))
		out.height = arena.relief.at(out.center())
		return
	if _rides(out):
		out.drops = 0.0
	else:
		var spot := out.floor_below(out.center())
		var fall := arena.delta(out.center(), spot) if spot.is_finite() else Vector2.ZERO
		var falls := out.lies_for > LIES_STILL and absf(fall.y) > 1.0 and absf(fall.x) < 1.0
		out.drops = minf(out.drops + Fighter.GRAVITY * arena.gravity * dt, FALLS) if falls else 0.0
		if out.drops * dt >= absf(fall.y):
			out.drops = 0.0
		if fall:
			out.center_on(out.center() + (Vector2(0, out.drops * dt * out.down) if out.drops else fall))
			out.berth = 0.0
	# As long as the ground is what it was, the place stays. Measured from where it is now it would climb every slope, a step at a time.
	var looks := fposmod(elapsed, LOOKS * (0.25 if out.crawls else 1.0)) < dt
	if not out.drops and (not out.berth or (looks and (out.crept or _ground_by(out) != out.bed))):
		_make_room(out)
		out.bed = _ground_by(out)


# Whether they lie on something that moves. Then it takes them along.
func _rides(out: Fighter) -> bool:
	for panel: Arena.Platform in arena.platforms:
		var gap := arena.delta(out.pos, Vector2(out.pos.x, panel.surface(out.down))).y
		if panel.solid and absf(gap) <= HOLDS_ON and out.overlaps_x(panel):
			out.pos = arena.wrap_point(out.pos + Vector2(0, gap))
			return true
	return false


# All of the place has ground under it where somebody can stand: near the end of a ledge or a wall it's further in, and on a narrow
# ledge it's narrower. Once they've dragged themselves along it's right where they are, even if it doesn't all fit there.
func _make_room(out: Fighter) -> void:
	var from := 0.0
	for off: float in [0.0, FINE, -FINE, FINE * 2.0, -FINE * 2.0]:
		# Whoever stands at the very edge has their middle over nothing.
		if _carries(out, off):
			from = off
			break
	var ends := [from, from]
	for i: int in 2:
		var step := FINE if i else -FINE
		while absf(ends[i] - from) < BESIDE.x * 2.0 and _carries(out, ends[i] + step):
			ends[i] += step
	out.berth = clampf((ends[1] - ends[0]) * 0.5, NARROW, BESIDE.x)
	var off := clampf(0.0, minf(ends[0] + out.berth, 0.5 * (ends[0] + ends[1])), maxf(ends[1] - out.berth, 0.5 * (ends[0] + ends[1])))
	var step := Vector2(off, -Fighter.LIP * out.down)
	if out.crept:
		out.short = off
		out.berth = clampf(minf(ends[1], -ends[0]), NARROW, out.berth)
	# On a ledge that's narrower than they are they stay where they are, or they'd be in the wall.
	elif off and not arena.ground.hits(out.box(step)):
		out.pos = arena.wrap_point(out.pos + step + Vector2(0, out.room_below(Fighter.LIP * 2.0, step) * out.down))


# Which parts of the ground on both sides of them carry somebody, a bit each.
func _ground_by(out: Fighter) -> int:
	var parts := 0
	for i: int in int(2.0 * BESIDE.x / FINE) + 1:
		parts |= int(_carries(out, i * FINE - BESIDE.x)) << i
	return parts


# Whether there's level ground this far beside them, and nothing in the way over it.
func _carries(out: Fighter, off: float) -> bool:
	var feet := out.pos + Vector2(off, 0)
	var over := Rect2(feet - Vector2(1, 0), Vector2(2, -24.0 * out.down)).abs()
	over = over.grow_side(SIDE_BOTTOM if out.down > 0.0 else SIDE_TOP, -Fighter.LIP)
	if arena.ground.hits(over):
		return false
	if absf(arena.ground.reach_y(over, Fighter.LIP * 2.0 * out.down + out.down)) <= Fighter.LIP * 2.0:
		return true
	return arena.platforms.any(func(panel: Arena.Platform) -> bool:
		var gap := arena.delta(feet, Vector2(panel.pos.x, panel.surface(out.down)))
		return panel.solid and absf(gap.x) <= panel.width * 0.5 and absf(gap.y) <= Fighter.LIP)


func _up_again(out: Fighter) -> Fighter:
	var back := Fighter.new(out.id, out.side, arena.wrap_point(out.pos + out.rises), arena)
	if arena.lies:
		back.height = arena.relief.at(back.center())
	elif arena.ground.hits(back.box()):
		return _return_spot(out)
	back.facing = out.facing
	back.aim = Vector2(back.facing, 0)
	return back


# Someone who was knocked out takes their place in the fight again, thanks to this partner if there's one.
func _bring_back(i: int, back: Fighter, by := -1) -> void:
	_replace(i, back)
	back.entry = Fighter.ENTRY_TIME
	event.emit(&"return", back.id, by, back.center(), 0)


func _replace(i: int, back: Fighter) -> void:
	var out := fighters[i]
	if out.sword:
		swords.erase(out.sword)
		if out.other:
			swords.erase(out.other)
		swords.append(back.sword)
	var seat := controls.seats[out.id]
	seat.queued = 0
	seat.pressed = 0
	if seat.source == Controls.CPU:
		seat.release()
	fighters[i] = back
	if perks:
		perks.outfit(back)


func _return_spot(out: Fighter) -> Fighter:
	var safest: Fighter
	var best := -1.0
	# Use the permanent center roofs only if the job and living players
	# (including this tick's earlier returns) have crowded out every start.
	for group: Array in [arena.spawns, arena.reserve_spawns]:
		for spawn: Vector2 in group:
			var pilot := Fighter.new(out.id, out.side, arena.entry(spawn), arena)
			if job and job.covers(pilot):
				continue
			var clearance := INF
			for other: Fighter in fighters:
				if other.hp > 0:
					clearance = minf(clearance, arena.delta(pilot.center(), other.center()).length_squared())
			if clearance > best:
				best = clearance
				safest = pilot
		if best >= 100 * 100:
			break
	return safest


func _aim(body: Fighter, before: Vector2) -> void:
	var seat := _seat(body.id)
	_point(seat, before, body.center(), arena.rise * (body.height + Slopes.HAND) if arena.lies else Vector2.ZERO)
	if body.sword and seat.source >= 0:
		body.aim = _steered_aim(body, seat)
	elif seat.aim:
		body.aim = seat.aim


# Whoever plays with a gamepad slashes, punches and throws the way they steer, or at rest the way they're facing. The other stick
# aims a throw for as long as they hold the button, and still on the tick on which they let go of it.
func _steered_aim(body: Fighter, seat: Controls.Seat) -> Vector2:
	if seat.pointed and body.aims_throw():
		return seat.pointed
	if arena.lies:
		return seat.aim if seat.aim else body.heading
	var way := seat.aim if seat.aim else Vector2(body.facing, 0)
	if body.outward:
		# To hold on to a wall they steer into it, and nobody wants to hit that.
		way.x = absf(way.x) * body.outward
	return way


# Whoever plays with the mouse aims at it from where they are now.
func _point(seat: Controls.Seat, before: Vector2, now: Vector2, lift := Vector2.ZERO) -> void:
	if seat.source == Controls.WASD and controls.pointer.is_finite():
		# On a wrap tick the click was aimed from the image still on screen.
		var ray := (controls.click - arena.on_screen(before) if controls.click.is_finite() else controls.pointer - arena.on_screen(now)) - lift
		if ray.length_squared() > 1.0:
			seat.aim = ray.normalized()


# About once a round the canyon turns by itself, with the same warning as for a prize, and stays like that. Never while a
# prize is in the air, and never so late that it would get in the way of the end.
func _stir() -> void:
	var left := rules.seconds - PHOTO - elapsed if timed else countdown - elapsed
	if coming or left <= HEADS_UP:
		return
	coming = arena.stirs(fighters.any(func(body: Fighter) -> bool: return body.hp <= 0))
	if coming:
		coming_in = HEADS_UP
		_bringer = null
		event.emit(&"omen", -1, -1, Vector2.ZERO, coming)


## Somebody has taken a prize that turns the canyon to this, or back if it's like that already. After the usual warning it does,
## and it stays that way.
func turn_over(taker: Fighter, world: Rules.World) -> void:
	_bringer = taker
	arena.settle_down()
	if arena.world == world:
		# Exactly that much, so its clock doesn't warn a second time.
		arena.world_left = HEADS_UP
		event.emit(&"omen", taker.id, -1, taker.center(), Rules.World.NORMAL)
		return
	# It goes the way its card has shown all along. It can only tip over the way that side has grown.
	var side := arena.other_side(world)
	if world != Rules.World.TILT and side.ground.tipped:
		arena.way = side.ground.tipped
	coming = world
	coming_in = HEADS_UP
	event.emit(&"omen", taker.id, -1, taker.center(), coming)


# Whether the walls that close in are here already.
func _walled_in(x: float) -> bool:
	return edge > 0 and (x <= edge or x >= arena.width - edge)


func _change_world(world: Rules.World, taker: Fighter) -> void:
	coming = Rules.World.NORMAL
	coming_in = 0.0
	if world == Rules.World.TILT:
		_plan = Plan.STAND
	var before := arena.down
	# Every turn is there to stay.
	arena.set_world(world, true)
	for body: Fighter in fighters:
		body.align_gravity()
	for sword: Sword in swords:
		# Whatever stood in the ground hangs from it now, and falls out.
		if arena.down != before and sword.state == Sword.State.STUCK and sword.way.y * arena.down < -0.3:
			sword.drop()
			sword.velocity.y = arena.down * Fighter.UPDRAFT
	if arena.turn:
		_uproot()
	event.emit(&"world", taker.id if taker else -1, -1, taker.center() if taker else Vector2.ZERO, world)


# Whoever has their sword in their hand slashes and throws it. The others punch, and call theirs back.
func _empty_hands(dt: float) -> void:
	for sword: Sword in swords:
		sword.tick(dt)
	for body: Fighter in fighters:
		if body.hp <= 0:
			continue
		if body.sword.in_hand():
			body.calling = 0.0
			if body.other:
				body.other.tug = 0.0
			_handle(body, dt)
			continue
		_call_back(body, dt)
		match body.brawl(dt):
			Fighter.Fist.WINDUP:
				event.emit(&"windup", body.id, -1, body.center(), 0)
			Fighter.Fist.PUNCH:
				if arena.lies:
					body.turn_to(Slopes.punch(body, fighters))
				event.emit(&"punch", body.id, -1, body.center(), 0)


# Holding Throw calls back whatever they've thrown: it comes loose, flies straight to their hand and cuts whoever is in its
# way. That works from anywhere, down in a pit as well. A tap is only for what a power-up does with a sword that's away.
func _call_back(body: Fighter, dt: float) -> void:
	var seat := _seat(body.id)
	var out: Array[Sword] = []
	for sword: Sword in [body.sword, body.other]:
		if sword and sword.thrown and not sword.in_hand():
			out.append(sword)
	if body.daze > 0.0:
		# Knocked down, they lose their hold on it.
		body.calling = 0.0
		for sword: Sword in out:
			sword.tug = 0.0
			if sword.called and sword.hot:
				sword.drop()
		return
	var pressed := bool(seat.pressed & Controls.THROW)
	if not out:
		body.calling = 0.0
		if pressed and not (perks and perks.whistle(body)):
			event.emit(&"whistle", body.id, -1, body.sword.pos, 0)
		return
	var held := bool(seat.held & Controls.THROW)
	if body.calling <= 0.0:
		if not pressed and not held:
			return
		event.emit(&"whistle", body.id, -1, out[0].pos, 1)
	if not held and not out.any(func(sword: Sword) -> bool: return sword.called):
		if body.tow:
			body.cast_off()
		elif body.calling < Fighter.CALL_TIME and perks:
			perks.whistle(body)
		body.calling = 0.0
		for sword: Sword in out:
			sword.tug = 0.0
		return
	body.calling += dt
	for sword: Sword in out:
		# One that a rival has sent back is theirs until it sticks.
		if sword.called or (sword.hot and sword.by != body.id):
			continue
		sword.tug = minf(1.0, sword.tug + dt / Fighter.CALL_TIME) if held else 0.0
		if sword.tug >= 0.9999 and not (perks and perks.pulls(body, sword)):
			recall(sword)


## This sword sets out for whoever has thrown it.
func recall(sword: Sword) -> void:
	if perks:
		perks.called(sword)
	sword.call_home(true)
	event.emit(&"recall", sword.owner, -1, sword.pos, 1)


func _handle(body: Fighter, dt: float) -> void:
	match body.wield(dt, controls.seats[body.id]):
		Fighter.Blade.SLASH:
			_reach_for(body)
			if perks:
				perks.slash(body)
			event.emit(&"slash", body.id, -1, body.center(), 0)
		Fighter.Blade.DRAW:
			event.emit(&"draw", body.id, -1, body.center(), 0)
		Fighter.Blade.THROW:
			body.sword.set_out(sets_out(body, body.swing, body.sword.wound))
			body.sword.thrown = not body.sword.golden
			if perks:
				perks.throw(body.sword)
			event.emit(&"throw", body.id, -1, body.center(), 1)
			_let_go(body)
		Fighter.Blade.NONE:
			if controls.seats[body.id].steers and body.turns_slash():
				_reach_for(body)


# Turns a slash that has just begun to whoever it can still get, and takes a step towards somebody who's only just too far away.
func _reach_for(body: Fighter) -> void:
	var rival := _help_slash(body)
	if not rival:
		rival = nearest_rival(body)
	if rival and body.cuts(rival.center(), Fighter.STEP_ROOM) and not body.cuts(rival.center()):
		body.step_in()


# The way they run is also the way they slash, and that's hard to get right with a stick when somebody's right beside them. So
# a slash that would go past everyone turns to whoever it misses by the least. Returns who that is.
func _help_slash(body: Fighter) -> Fighter:
	if controls.seats[body.id].source < 0 or _sends_back(body):
		return null
	var best := body.sword.arc + SLASH_HELP
	var way := Vector2.ZERO
	var whom: Fighter
	for rival: Fighter in fighters:
		if rival.hp <= 0 or rival.side == body.side or rival.entry > 0.0:
			continue
		# In a hop they're out of reach, unless they're about to come down on this very head.
		var hops := rival.over(body)
		if hops and (rival.prey != body.id or rival.rising > 0.0):
			continue
		if body.wards(rival) if hops else body.cuts(rival.center()):
			return null
		var bit := -rival.velocity if rival.velocity.length() > 60.0 else Vector2.UP
		if not hops:
			bit = body.in_reach(rival.center(), Fighter.STEP_ROOM)
			if not bit.is_finite():
				continue
		var off := absf(body.swing.angle_to(bit))
		if off < best:
			best = off
			way = bit
			whom = rival
	if whom:
		body.turn_to(way.normalized())
	return whom


# Whether the slash they've just begun is about to meet a sword that's flying at them.
func _sends_back(body: Fighter) -> bool:
	for sword: Sword in swords:
		var gap := arena.delta(sword.pos, body.center())
		if sword.hot and side_of(sword.by) != body.side and sword.velocity.dot(gap) > 0.0 \
				and gap.length() <= body.sword.reach + sword.velocity.length() * Sword.SLASH_TIME \
				and absf(body.swing.angle_to(-gap)) <= body.sword.arc:
			return true
	return false


## How their sword sets out if they throw it this way, wound up this far. A stick is hard to aim with, so one that's nearly right gets
## there. The dots that show the way ask this too, so they bend to whoever it's going to get to.
func sets_out(body: Fighter, heading: Vector2, wound: float) -> Vector2:
	var sword := body.sword
	var how := sword.launch(heading, wound)
	if controls.seats[body.id].source < 0:
		return how
	var pace := sword.power(wound)
	var best := THROW_HELP
	var right := how
	# With eight ways to aim they're up to this far off at best, and that's not their fault.
	var off_by := 0.0 if arena.lies or controls.seats[body.id].pointed else EIGHTH
	for rival: Fighter in fighters:
		if rival.hp <= 0 or rival.side == body.side or rival.entry > 0.0:
			continue
		var gap := Slopes.towards(body, rival)
		gap += rival.estimated_travel(gap.length() / pace, Fighter.SPEED)
		if gap.length() > sword.reach_of(wound) * STRETCH:
			continue
		var there := sword.launch_at(gap, pace)
		var meant := sword.launch(gap.normalized(), wound) if absf(heading.angle_to(gap)) <= off_by else how
		var off := absf(meant.angle_to(there)) if there else INF
		if off < best and sword.clear_to(body.center(), there, gap, body.hand_level()):
			best = off
			right = there
	return right


func _fence(dt: float) -> void:
	_cross_blades()
	var hits: Array[Array] = []
	for body: Fighter in fighters:
		if body.hp <= 0 or not body.slashing():
			continue
		for sword: Sword in swords:
			if sword.hot and side_of(sword.by) != body.side and body.parries(sword) and _stronger(sword, body.sword) != sword:
				_parry(body, sword)
		if body.sword.age < Sword.LANDS:
			continue
		for rival: Fighter in fighters:
			if rival.hp > 0 and rival.side != body.side and not body.sword.has_cut(rival.id) and body.cuts(rival.center()):
				hits.append([body.sword, rival])
		var rock := body.carve()
		if rock.is_finite():
			# Rock counts as well, even if it's too hard to give way.
			body.sword.dug = true
			if arena.dig(rock, Sword.BITE, Arena.Ground.YIELD, body.id):
				event.emit(&"dig", body.id, -1, rock, roundi(Sword.BITE))
	for hit: Array in hits:
		var sword: Sword = hit[0]
		var rival: Fighter = hit[1]
		if _clears(rival, sword, &"slash") or rival.guards() or rival.entry > 0.0 or rival.protection > 0.0:
			cut(sword, rival, &"slash")
			continue
		sword.mark(rival.id)
		var kills := not only_disarms() or not rival.sword.in_hand()
		_touches.append([sword, rival, kills])
		freeze = LAST_MOMENT
		event.emit(&"touch", sword.by, rival.id, rival.center(), int(kills))
	_fly_swords(dt, true)
	_fetch()
	if job:
		_take_gold(job.sword)
	if perks:
		perks.step(dt)


# What becomes of the slashes that have got to somebody, now that everything has stood still for a moment.
func _settle() -> void:
	var touches := _touches
	_touches = []
	# Something else may have ended the round on that very tick.
	if phase != Phase.PLAY:
		return
	for hit: Array in touches:
		var sword: Sword = hit[0]
		var rival: Fighter = hit[1]
		var by := fighters[players.find(sword.by)]
		# Something else may also have got them on that very tick. Nobody who still had their sword then dies of this one.
		if rival.hp <= 0 or (not hit[2] and not rival.sword.in_hand()):
			continue
		sword.met = true
		if not _slashes_back(rival, by):
			cut(sword, rival, &"slash")
			continue
		controls.seats[rival.id].queued &= ~Controls.ATTACK
		rival.turn_to(Slopes.towards(rival, by).normalized())
		rival.sword.slash()
		event.emit(&"slash", rival.id, -1, rival.center(), 0)
		if by.id < rival.id:
			_lock(by, rival)
		else:
			_lock(rival, by)
	if not timed:
		_check_survivors()
	freeze = maxf(0.0, freeze - LAST_MOMENT)


# Whether they've pressed Slash since this one's sword has got to them, and have one that can stop it.
func _slashes_back(body: Fighter, rival: Fighter) -> bool:
	return bool(controls.seats[body.id].queued & Controls.ATTACK) and rival.hp > 0 and rival.slashing() \
		and body.hp > 0 and not body.busy and body.sword.in_hand() and body.sword.rest <= 0.0 \
		and _stronger(rival.sword, body.sword) != rival.sword


# Which of two swords goes right through the other one, or null if they stop each other. Where one cut is the end, a slash is
# all that saves anyone, so it stops every sword.
func _stronger(one: Sword, other: Sword) -> Sword:
	return perks.stronger(one, other) if perks and only_disarms() else null


# Two slashes at each other never kill anyone, whoever started: the swords lock, and then both fly apart.
func _cross_blades() -> void:
	var meetings: Array[Array] = []
	for i: int in fighters.size():
		for j: int in range(i + 1, fighters.size()):
			var one := fighters[i]
			var other := fighters[j]
			if one.hp <= 0 or other.hp <= 0 or one.side == other.side:
				continue
			if not one.fends(other.center()) or not other.fends(one.center()):
				continue
			if maxf(one.sword.age, other.sword.age) < Sword.LANDS:
				continue
			if one.cuts(other.center(), Fighter.CLASH_ROOM) or other.cuts(one.center(), Fighter.CLASH_ROOM):
				meetings.append([one, other])
	for pair: Array in meetings:
		var one: Fighter = pair[0]
		var other: Fighter = pair[1]
		var strong := _stronger(one.sword, other.sword)
		if strong:
			# It goes right through the other one and knocks it out of their hand.
			cut(strong, other if strong == one.sword else one, &"slash")
			continue
		_lock(one, other)


func _lock(one: Fighter, other: Fighter) -> void:
	var apart := arena.delta(one.center(), other.center())
	var away := apart.normalized() if apart.length_squared() > 1.0 else Vector2(one.facing, 0)
	one.lock_blades(-away)
	other.lock_blades(away)
	event.emit(&"clash", one.id, other.id, arena.wrap_point(one.center() + apart * 0.5), 1)


func _parry(body: Fighter, sword: Sword) -> void:
	body.sword.met = true
	if sword.spare:
		# The light ones that SPLIT makes are gone. With all three on their way back nobody could get out of the way.
		sword.hot = false
		event.emit(&"clash", body.id, sword.owner, sword.pos, 2)
		return
	var sender := fighters[players.find(sword.by)]
	var way := Slopes.towards(body, sender).normalized()
	var gap := arena.delta(body.center(), sender.center())
	if sender.hp > 0 and gap.length() < PARRY_ROOM:
		var whose := sword.owner
		_knock_away(sword, sword.pos, -gap.normalized(), LOSS)
		event.emit(&"clash", body.id, whose, sword.pos, 2)
		return
	var back := arena.delta(sword.pos, sender.center())
	if arena.lies:
		back = way * back.length()
	if sender.hp <= 0 or absf(body.swing.angle_to(way)) > 0.7:
		way = body.swing
		back = Vector2.ZERO
	sword.send_back(way, body.id, back)
	event.emit(&"parry", body.id, sword.owner, sword.pos, sword.returns)


# Says whose beam goes out, and whose is back.
func _beams() -> void:
	for body: Fighter in fighters:
		var out := body.hp > 0 and body.sword.out > 0.0
		if out == bool(_doused & 1 << body.id):
			continue
		_doused ^= 1 << body.id
		if body.hp > 0:
			event.emit(&"snuff" if out else &"relight", body.id, -1, body.center(), 0)


# Whether a cut takes the sword out of a hand that holds one, and no more than that.
func only_disarms() -> bool:
	return rules.disarms and (timed or elapsed < sudden)


# Whether somebody's hop takes them over it. On their way down onto a head they come right into a slash at them.
func _clears(rival: Fighter, sword: Sword, means: StringName) -> bool:
	if means != &"slash":
		return rival.aloft()
	var by := fighters[players.find(sword.by)]
	return rival.over(by) and (rival.prey != by.id or rival.rising > 0.0 or not by.wards(rival))


## This sword gets this rival, and knocks them this way unless that's the way it goes itself. Whoever swung it or threw it
## last has the credit.
func cut(sword: Sword, rival: Fighter, means: StringName, way := Vector2.ZERO) -> Fighter.Hit:
	if _clears(rival, sword, means):
		return Fighter.Hit.NONE
	sword.mark(rival.id)
	var by := fighters[players.find(sword.by)]
	if perks and rival.hp > 0 and perks.struck(rival, by, means, sword):
		return Fighter.Hit.ABSORB
	if not way:
		way = by.swing if means == &"slash" else sword.velocity.normalized()
	if only_disarms() and rival.hp > 0 and not rival.shielded and rival.sword.in_hand():
		if _holds_on(sword, rival, by, means):
			return Fighter.Hit.CLONK
		return _disarm(sword, rival, by, means, way)
	var hit := rival.strike(way)
	_impact(hit, rival, by if by.side != rival.side else null, 0, means)
	if hit in [Fighter.Hit.KO, Fighter.Hit.HURT]:
		freeze = CUT_FREEZE
	if hit == Fighter.Hit.KO:
		_felled.append(rival)
		_fellers.append(by)
	if hit == Fighter.Hit.HURT and means == &"slash":
		# A shield throws them apart as if two swords had met.
		var apart := arena.delta(by.center(), rival.center())
		apart = apart.normalized() if apart else way
		by.lock_blades(-apart)
		rival.lock_blades(apart)
	elif hit == Fighter.Hit.HURT and means == &"sword" and not sword.called and not (perks and perks.rebound(sword, rival)):
		_bounce(sword)
	return hit


# A sword that somebody has only just caught holds once. Whatever would have knocked it away again clashes with it.
func _holds_on(sword: Sword, rival: Fighter, by: Fighter, means: StringName) -> bool:
	if rival.firm <= 0.0 or means == &"blast" or rival.guards() or rival.entry > 0.0 or rival.protection > 0.0:
		return false
	if (means == &"slash" and (by.hp <= 0 or not by.slashing())) or _stronger(sword, rival.sword) == sword:
		return false
	rival.firm = 0.0
	if means == &"slash":
		_lock(by, rival)
		return true
	# A golden one belongs to nobody once it's dropped, so ask first whose it is.
	var whose := sword.owner
	if not sword.called and not (perks and perks.rebound(sword, rival)):
		_bounce(sword)
	event.emit(&"clash", rival.id, whose, sword.pos, 2)
	return true


# Their sword takes the hit for them and flies off, over whoever did it. One that was thrown at them bounces off, but one
# that's on its way to whoever has called it flies on.
func _disarm(sword: Sword, rival: Fighter, by: Fighter, means: StringName, way: Vector2) -> Fighter.Hit:
	var hit := rival.disarm(way)
	if hit == Fighter.Hit.ABSORB:
		_impact(hit, rival, by, 0, means)
	if hit != Fighter.Hit.CLONK:
		return hit
	var lost := rival.sword
	_lose_sword(rival, by, way, DISARM_LOSS)
	if means == &"sword" and not sword.called and not (perks and perks.rebound(sword, rival)):
		_bounce(sword)
	freeze = DISARM_FREEZE
	event.emit(&"disarm", by.id, rival.id, rival.center(), [&"slash", &"sword", &"blast"].find(means))
	if perks:
		perks.disarm(rival, lost, by)
	_let_go(rival)
	return hit


# It flies out of their hand and over whoever knocked them this way, so they have to get past them to fetch it. It
# starts clear of their body, point up, so anyone can see at once that their hand is empty.
func _lose_sword(body: Fighter, by: Fighter, way: Vector2, push := LOSS) -> void:
	var back := -way if way.x or arena.lies else Vector2(by.facing if by else 1.0, 0)
	var out := back * LOOSE.x if arena.lies else Vector2(signf(back.x) * LOOSE.x, -LOOSE.y * arena.down)
	var rock := arena.shot_cover(body.center(), out, 2.0)
	if arena.lies:
		body.sword.over = Slopes.HAND + LOOSE.y
	body.sword.way = out.orthogonal().normalized() * signf(out.x if out.x else 1.0) * arena.down
	_knock_away(body.sword, arena.wrap_point(body.center() + out * clampf(rock.fraction - 0.1, 0.0, 1.0)), back, push)


# Without the golden sword it's their own again that counts, wherever that is.
func _let_go(body: Fighter) -> void:
	if body.sword.golden:
		body.sword = body.own


# It goes to that side and up. While the canyon lies on its back it goes any way along the ground, and not as high.
func _knock_away(sword: Sword, from: Vector2, way: Vector2, push: Vector2) -> void:
	sword.thrown = false
	if arena.lies:
		sword.drop(from, way * push.x)
		sword.rising = push.y * 0.6
	else:
		sword.drop(from, Vector2(signf(way.x) * push.x, -push.y * arena.down))


# It has met something and comes down right there.
func _bounce(sword: Sword) -> void:
	sword.drop(sword.pos, sword.velocity * -0.3 - (Vector2.ZERO if arena.lies else Vector2(0, 200.0 * arena.down)))


## A punch or falling rock knocks them down. It hurts nobody, but they lose hold of their sword.
func knock_down(rival: Fighter, by: Fighter, way: Vector2, means: StringName) -> Fighter.Hit:
	if rival.aloft():
		return Fighter.Hit.NONE
	if perks and rival.hp > 0 and perks.struck(rival, by, means):
		return Fighter.Hit.ABSORB
	var rock := means == &"rock"
	var force := 0.0 if rock else Slopes.KNOCK if arena.lies else Fighter.KNOCK
	var hit := rival.knock_down(way, force, Fighter.SQUASH_TIME if rock else Fighter.DAZE_TIME)
	if hit == Fighter.Hit.ABSORB:
		_impact(hit, rival, by, 0, means)
	if hit != Fighter.Hit.CLONK:
		return hit
	how = means
	event.emit(&"boop" if rock else &"knock", by.id if by else -1, rival.id, rival.center(), 0)
	how = &""
	if rival.sword.in_hand():
		_lose_sword(rival, by, way)
		_let_go(rival)
	if perks and by and not rock:
		perks.punch(by, rival)
	return hit


# Moves every sword that's out of its owner's hand. While the round is on they also hit people and each other.
func _fly_swords(dt: float, live: bool) -> void:
	var out: Array[Sword] = []
	var ends: Array[Vector2] = []
	for sword: Sword in swords.duplicate():
		if sword.in_hand() or sword not in swords:
			continue
		if perks and sword.state == Sword.State.FLYING:
			perks.fly(sword, dt)
		if sword.called:
			var home := fighters[players.find(sword.owner)].center()
			sword.come(home, dt)
			if sword.hot:
				# No rock stops it, but people and other swords can be in its way.
				out.append(sword)
				ends.append(Vector2.INF)
			continue
		out.append(sword)
		ends.append(sword.advance(dt))
	# Before any of them gets to anyone, so two people who throw at each other from close by don't both go down.
	for i: int in out.size() if live else 0:
		for j: int in range(i + 1, out.size()):
			if _cross_in_flight(out[i], out[j]):
				ends[i] = Vector2.INF
				ends[j] = Vector2.INF
	for i: int in out.size():
		if live and out[i].hot:
			_run_through(out[i])
			if not out[i].hot:
				continue
		if ends[i].is_finite():
			_run_into(out[i], ends[i])


# Two swords that meet in the air knock each other down.
func _cross_in_flight(one: Sword, other: Sword) -> bool:
	if not one.hot or not other.hot or side_of(one.by) == side_of(other.by) or not one.crosses(other):
		return false
	var middle := arena.wrap_point(one.pos + arena.delta(one.pos, other.pos) * 0.5)
	var strong: Sword = perks.stronger(one, other) if perks else null
	# A golden one belongs to nobody once it's dropped, so ask first whose they are.
	var whose := [one.owner, other.owner]
	for sword: Sword in [one, other]:
		if sword != strong:
			_bounce(sword)
	event.emit(&"clash", whose[0], whose[1], middle, 2)
	return true


func _run_through(sword: Sword) -> void:
	for rival: Fighter in fighters:
		if rival.hp <= 0 or rival.side == side_of(sword.by) or sword.has_cut(rival.id) or not sword.touches(rival.center()):
			continue
		# Whoever dashes into their own takes it back, and anyone who dashes into the golden one has it.
		if (sword.golden or rival.id == sword.owner) and rival.dash > 0.0:
			continue
		cut(sword, rival, &"sword")
		if not sword.hot:
			return


func _run_into(sword: Sword, at: Vector2) -> void:
	var was := sword.hot
	var hard := arena.ground.at(arena.wrap_point(at - sword.normal * 4.0)) >= Arena.Ground.BEDROCK
	if was:
		if arena.dig(at, sword.hole, Arena.Ground.YIELD, sword.by):
			event.emit(&"dig", sword.by, -1, at, roundi(sword.hole))
		if perks and perks.rock(sword, at, sword.normal):
			return
	if not sword.drive_in(at):
		return
	var whose := sword.owner if sword.owner >= 0 else sword.by
	event.emit(&"stick", whose, -1, sword.point(), int(hard or sword.on_slab()) + 2 * int(not was))
	if perks:
		perks.land(sword)
	if sword.golden:
		sword.owner = -1
	elif sword.spare or fighters[players.find(sword.owner)].hp <= 0:
		swords.erase(sword)


# Whoever touches their own sword has it back. From close by it jumps into their hand, and one they've called comes all the way.
func _fetch() -> void:
	for sword: Sword in swords:
		if sword.in_hand() or sword.spare or sword.golden or sword.away < Sword.SLIP:
			continue
		var body := fighters[players.find(sword.owner)]
		if body.hp <= 0 or body.daze > 0.0 or sword not in [body.sword, body.other]:
			continue
		# One that's coming back at them has to be sent back, dodged or caught in a dash.
		if sword.hot and side_of(sword.by) != body.side and body.dash <= 0.0:
			continue
		var called := (sword.called and sword.hot) or body.tow == sword
		if not (_lands_in_hand(sword, body) if called else _reaches(sword, body)):
			continue
		var from := sword.pos
		sword.home()
		if body.tow:
			body.arrive()
		body.firm = Fighter.FIRM
		body.windup = 0.0
		body.calling = 0.0
		body.spend_fire()
		if perks:
			perks.fetch(body, sword)
		event.emit(&"fetch", body.id, -1, from, 2 if called else 0)


# Whether they get hold of a sword from where they are.
func _reaches(sword: Sword, body: Fighter) -> bool:
	if sword.distance(body.gap) > Sword.FETCH and not body.grabs(sword.pos) and not _leaps(sword, body):
		return false
	return not (arena.lies and (Slopes.overhead(sword, body) or Slopes.sunk(body)))


# One they've called is there once its handle is as close as their palm. By then it has cut whoever was in its way, or they've run
# into them on the way to it.
func _lands_in_hand(sword: Sword, body: Fighter) -> bool:
	var handle := arena.wrap_point(sword.pos - sword.way * sword.length * 0.5)
	return body.grabs(sword.pos) \
			or minf(arena.delta(body.center(), handle).length(), arena.delta(body.center(), sword.pos).length()) <= Sword.PALM


# Anyone can take the golden sword. If they have their own in their hand, that one stays standing in its place.
func _take_gold(gold: Sword) -> void:
	if gold.in_hand() or gold.away < Sword.SLIP:
		return
	var taker: Fighter
	var best := INF
	for body: Fighter in fighters:
		if body.hp <= 0 or body.entry > 0.0 or body.daze > 0.0:
			continue
		# Whatever they're doing with their own comes first.
		if body.slashing() or body.drawn > 0.0:
			continue
		# One that a rival has thrown has to be sent back, dodged or caught in a dash.
		if gold.hot and side_of(gold.by) != body.side and body.dash <= 0.0:
			continue
		if not _reaches(gold, body):
			continue
		var far := arena.delta(body.center(), gold.pos).length()
		if absf(far - best) <= 0.01:
			# Nobody gets it in a dead heat.
			taker = null
		elif far < best:
			taker = body
		best = minf(best, far)
	if not taker:
		return
	job.take = Objective.Take.FOUND
	if gold.hot:
		job.take = Objective.Take.CAUGHT if side_of(gold.by) == taker.side else Objective.Take.SNATCHED
	var from := gold.pos
	if taker.own.in_hand():
		if gold.state == Sword.State.STUCK:
			taker.own.take_place(gold)
		else:
			_knock_away(taker.own, taker.center(), Vector2(-taker.facing, 0), LOSS)
	elif taker.own.called:
		# On its way to a hand that's full now.
		taker.own.drop()
	taker.own.tug = 0.0
	gold.owner = taker.id
	gold.home()
	taker.sword = gold
	taker.firm = Fighter.FIRM
	taker.windup = 0.0
	taker.drawn = 0.0
	taker.spend_fire()
	if perks:
		perks.fetch(taker, gold)
	event.emit(&"fetch", taker.id, -1, from, 1)


func _leaps(sword: Sword, body: Fighter) -> bool:
	var end := sword.ends()[0]
	return body.gap(end) <= Sword.LEAP and arena.shot_cover(body.center(), arena.delta(body.center(), end)).fraction > 1


class Blow:
	var body: Fighter
	var rival: Fighter
	var boots: bool

	func _init(from: Fighter, to: Fighter) -> void:
		body = from
		rival = to
		boots = from.lunge <= 0.0


# Everyone's punches and dives land at once, so two people can knock each other out.
func _blows() -> void:
	var blows: Array[Blow] = []
	for body: Fighter in fighters:
		if body.hp <= 0 or (body.lunge <= 0.0 and not body.diving and not body.treads()):
			continue
		for rival: Fighter in fighters:
			# Boots bounce off a partner's head as well.
			if rival.hp > 0 and rival != body and (rival.side != body.side or (body.sword and body.lunge <= 0.0)) \
					and body.reaches(rival):
				blows.append(Blow.new(body, rival))
	var clashed: Array[Fighter] = []
	for blow: Blow in blows:
		if blow.body in clashed or blow.rival in clashed or not _fists_meet(blow):
			continue
		clashed.append(blow.body)
		clashed.append(blow.rival)
		var apart := arena.delta(blow.body.center(), blow.rival.center())
		var point := arena.wrap_point(blow.body.center() + apart * 0.5)
		blow.body.stagger(-blow.body.swing)
		blow.rival.stagger(-blow.rival.swing)
		event.emit(&"clash", blow.body.id, blow.rival.id, point, 0)
	for blow: Blow in blows:
		if blow.body not in clashed:
			_land(blow)
	for body: Fighter in fighters:
		if body.hp <= 0:
			continue
		var point := body.smash()
		if point.is_finite() and arena.dig(point, Fighter.FIST_HOLE, Arena.Ground.YIELD, body.id):
			event.emit(&"dig", body.id, -1, point, roundi(Fighter.FIST_HOLE))
		if body.diving:
			body.landing = body.find_landing()


# Two punches coming at each other bounce off.
func _fists_meet(blow: Blow) -> bool:
	return blow.body.lunge > 0.0 and blow.rival.lunge > 0.0 and blow.body.swing.dot(blow.rival.swing) < -0.5


func _land(blow: Blow) -> void:
	var body := blow.body
	var rival := blow.rival
	if blow.boots:
		_tread(body, rival)
	elif knock_down(rival, body, body.swing, &"punch") != Fighter.Hit.NONE:
		body.landed_on(rival.id)


# Boots on somebody's head kill them, armed or not. A dash saves them, and so does a slash at whoever is coming, which gets
# the one who jumps. However little it does to them, everybody bounces off a head, and off a partner's that's all.
func _tread(body: Fighter, rival: Fighter) -> void:
	var middle := rival.center()
	var high := rival.height
	if rival.side == body.side:
		event.emit(&"boing", body.id, rival.id, body.pos, 1)
	elif rival.wards(body) or _touches.any(func(hit: Array) -> bool: return hit[0] == rival.sword and hit[1] == body):
		return
	elif not (perks and perks.struck(rival, body, &"stomp")):
		var way := Vector2(0, body.down)
		var head := middle - way * Fighter.HALF_HEIGHT
		if arena.lies or body.tow:
			way = body.velocity.normalized() if body.velocity else body.heading
			head = middle
		var hit := rival.strike(way)
		if hit == Fighter.Hit.KO and not body.tow:
			event.emit(&"stomp", body.id, rival.id, arena.wrap_point(head), 0)
		_impact(hit, rival, body, 0, &"ram" if body.tow else &"stomp")
		if hit in [Fighter.Hit.KO, Fighter.Hit.HURT]:
			freeze = CUT_FREEZE
		if hit == Fighter.Hit.KO:
			_felled.append(rival)
			_fellers.append(body)
			if perks:
				perks.stomp(body, rival)
	if body.tow:
		# On through whoever that was.
		body.landed_on(rival.id)
	elif body.hp > 0:
		body.perch(middle, high)


func _impact(hit: Fighter.Hit, target: Fighter, attacker: Fighter, power: int, way: StringName) -> void:
	var source := attacker.id if attacker else -1
	how = way
	match hit:
		Fighter.Hit.CLONK:
			event.emit(&"clonk", source, target.id, target.center(), power)
		Fighter.Hit.ABSORB:
			event.emit(&"absorb", target.id, source, target.center(), power)
			if target.precise:
				event.emit(&"perfect", target.id, source, target.center(), power)
		Fighter.Hit.HURT:
			# Only a shield keeps somebody alive, and that's the end of it.
			event.emit(&"burst", source, target.id, target.center(), power)
		Fighter.Hit.KO:
			target.ko_how = way
			if _fell_in.get(target.side) != map:
				_fell_in[target.side] = map
				_fell[target.side] = target.id
			if timed:
				target.return_in = out_for
			elif pairs and teammate(target):
				target.return_in = rules.revive
			if attacker and mode == Mode.SLAYER:
				scores[attacker.side] += 1
				map_kos[attacker.side] += 1
				if pairs:
					target.ko_by = source
			event.emit(&"ko", source, target.id, target.center(), power)
			if target.sword and target.sword.golden:
				_lose_sword(target, attacker, target.impact)
				_let_go(target)
			# Their sword goes with them, unless it's still on its way to somebody else. Nobody calls that one any more.
			for sword: Sword in [target.sword, target.other]:
				if sword and (not sword.hot or sword.called):
					swords.erase(sword)
				elif sword:
					sword.tug = 0.0
	how = &""


func _spikes(dt: float) -> void:
	if not arena.spikes:
		return
	if arena.spikes_in > 0:
		_spiked = 0
		if arena.spikes_in <= Arena.SPIKE_WARNING and arena.spikes_in + dt > Arena.SPIKE_WARNING:
			event.emit(&"teeth", -1, -1, Vector2.ZERO, 0)
		return
	if arena.spikes_in + dt > 0:
		event.emit(&"spikes", -1, -1, Vector2.ZERO, 0)
	for body: Fighter in fighters:
		if not body.hp or body.guards() or (_spiked & (1 << body.id)):
			continue
		for point: Vector2 in arena.spikes:
			var gap := arena.delta(body.pos, arena.mount(point))
			if absf(gap.x) > 32 or gap.y * body.down < -3 or gap.y * body.down > 18:
				continue
			var hit := body.strike(Vector2.UP * body.down)
			if hit != Fighter.Hit.NONE:
				_spiked |= 1 << body.id
				_impact(hit, body, null, 0, &"spikes")
			break


# Falling rock squashes whoever has their head in the way. Whoever is on top just comes down too.
func _crush() -> void:
	for piece: Arena.Boulder in arena.boulders:
		if piece.wait > 0:
			continue
		var way := signf(piece.speed)
		for body: Fighter in fighters:
			if body.hp <= 0 or piece.struck & (1 << body.id):
				continue
			var head := Rect2(body.center() - Vector2(3, 16 if body.down > 0 else 4), Vector2(6, 20))
			if not piece.rock.hits(head):
				continue
			if (piece.speed - body.velocity.y) * way < CRUSH_SPEED:
				# They dropped into it from the top, so it mustn't get them once they land.
				if absf(piece.fallen) > Arena.Boulder.CELL:
					piece.struck |= 1 << body.id
				continue
			var digger: Fighter
			for other: Fighter in fighters:
				# Bringing it down on yourself, or on your own side, is nobody's point.
				if other.id == piece.digger and other.side != body.side:
					digger = other
			if knock_down(body, digger, Vector2(0, way), &"rock") != Fighter.Hit.NONE:
				piece.struck |= 1 << body.id
				# It comes down round them and has a hole in the shape of them.
				piece.dig(body.center(), 20.0, Arena.Ground.YIELD)


# A round stone knocks out whoever it rolls or falls towards. Coming down on top of it only bounces them off, and so does
# standing there when it goes. A dash sends it the other way, or sets it off while it's still in its place.
func _run_over() -> void:
	for middle: Vector2 in arena.lying():
		for body: Fighter in fighters:
			var way := arena.delta(body.center(), middle)
			if body.hp > 0 and body.dash > 0 and body.dash_way.x * way.x > 0 and body.gap(middle) < Arena.Roller.RADIUS + 6:
				arena.shove(middle, signf(way.x), body.id).struck = 1 << body.id
				break
	for stone: Arena.Roller in arena.rollers:
		if stone.lies:
			continue
		var reach := Arena.Roller.RADIUS + (2 if stone.away else -4)
		for body: Fighter in fighters:
			var gap := body.gap(stone.pos)
			if gap > Arena.Roller.RADIUS * 2:
				# It can come round again.
				stone.struck &= ~(1 << body.id)
			if body.hp <= 0 or stone.struck & (1 << body.id) or gap > reach:
				continue
			var off := arena.delta(stone.pos, body.center())
			var pace := stone.velocity - body.velocity
			if off.y * body.down < -0.8 * Arena.Roller.RADIUS and pace.y * body.down <= 0:
				# Only once each time, even if they don't get away because they're about to fire the beam.
				stone.struck |= 1 << body.id
				body.spring(Vector2(stone.way * 0.4, -body.down).normalized(), 760.0)
				event.emit(&"boing", body.id, stone.digger, body.pos, 0)
				continue
			if not stone.deadly() or pace.dot(off) <= 0:
				continue
			var hit := body.strike(Vector2(stone.way, 0))
			if hit == Fighter.Hit.NONE:
				continue
			var digger: Fighter
			for other: Fighter in fighters:
				if other.id == stone.digger and other.side != body.side:
					digger = other
			if hit == Fighter.Hit.ABSORB:
				arena.send(stone, -signf(off.x) if off.x else -stone.way, body.id)
				if body.dash > 0:
					# It's too heavy to get through, so they bounce off it.
					body.dash = 0
					body.velocity.x = 0
					body.fling(Vector2(-stone.way * Arena.Roller.SPEED, 0))
			stone.struck |= 1 << body.id
			_impact(hit, body, digger, 0, &"roll")


func _standoff(dt: float) -> void:
	if walls_from == SHRINK and elapsed < SHRINK - WATCH \
			and fighters.any(func(body: Fighter) -> bool: return body.hp <= 0):
		walls_from = maxf(elapsed + WATCH, TOO_SOON)
		_next_surge = walls_from
	if elapsed >= countdown and elapsed - dt < countdown:
		event.emit(&"warning", -1, -1, Vector2.ZERO, 0)
	if not arena.lies and elapsed >= walls_from - LAST_WAY_ROUND:
		arena.paths().close(maxf(edge, 1.0))
	if elapsed < walls_from:
		return
	if elapsed - dt < walls_from:
		event.emit(&"sudden", -1, -1, Vector2.ZERO, 0)
		arena.pull_in()
	var before := edge
	edge = _walls_at(elapsed)
	edge = minf(edge, maxf(arena.width * 0.5 - RING, _walls_at(elapsed - STAND_OFF)))
	_call_swords()
	_throw_back(dt)
	closing = edge > before
	if elapsed >= _next_surge:
		_next_surge += SURGE_PERIOD
		_surge()


# How far in the walls are by then, if nothing stops them.
func _walls_at(time: float) -> float:
	return (arena.width * 0.5 + 10) * clampf((time - walls_from) / (BLACKOUT - SHRINK), 0.0, 1.0)


# Whoever runs or gets knocked into one of the ropes comes flying back. If there's rock right in the way, they bounce to and
# fro, and then they go through it in one go, however much there is of it.
func _throw_back(dt: float) -> void:
	for body: Fighter in fighters:
		if body.ramming and _breaks_through(body):
			continue
		var way := signf(arena.width * 0.5 - body.pos.x)
		if body.hp <= 0 or not _walled_in(body.pos.x - way * CLEAR):
			body.cornered = 0.0
			continue
		var behind := _walled_in(body.pos.x)
		# Whoever has their sword locked with somebody else's stays where they are.
		if behind and body.lock <= 0.0 and body.bounce(way):
			if not body.cornered:
				event.emit(&"boing", body.id, -1, body.center(), 1)
			elif body.cornered > HELD_UP and not arena.lies and _blocked(body, way):
				body.ram(way)
				if _breaks_through(body):
					event.emit(&"boing", body.id, -1, body.center(), 1)
		# The way to rock that throws them straight back counts too.
		if behind or (body.cornered and body.flung):
			body.cornered += dt


# Another step through the rock. Returns false once they're out of it, or if what's left is too hard.
func _breaks_through(body: Fighter) -> bool:
	var way := body.ramming
	var rope := edge if way > 0.0 else arena.width - edge
	var going := body.hp > 0 and body.lock <= 0.0 and (_blocked(body, way) or (body.pos.x - rope) * way < WAY_FREE)
	# From the other rope they'd only come straight back.
	going = going and (arena.width - rope - body.pos.x) * way > 0.0
	if going and arena.ground.hits(body.box(Vector2(way * Fighter.HALF_WIDTH * 2, 0))):
		# From their soles up, so the floor stays as it is. A round hole leaves corners down there, which they'd trip over.
		var hole := body.center() + Vector2(way * 20.0, (Fighter.HALF_HEIGHT - Arena.WAY_OUT) * body.down)
		going = arena.dig(hole, Arena.WAY_OUT, Arena.Ground.MAKE_WAY, body.id) > 0
		if arena.ground.carve(body.box().merge(body.box(Vector2(way * WAY_FREE, 0)))):
			going = true
		if going:
			event.emit(&"dig", body.id, -1, hole, roundi(Arena.WAY_OUT))
	if not going:
		body.ram(0.0)
	return going


# Whether there's rock in their way that they couldn't just step over.
func _blocked(body: Fighter, way: float) -> bool:
	var ahead := body.box().merge(body.box(Vector2(way * WAY_FREE, 0)))
	var step := Fighter.STEP if body.ground else Fighter.LIP
	ahead.size.y -= step
	if body.down < 0.0:
		ahead.position.y += step
	return arena.ground.hits(ahead)


# Whoever is behind the walls is out. In a sword fight that's only somebody who has been stuck there for a while, or anybody
# once they've closed. Whoever is furthest out goes first, and never the last side that's up.
func _surge() -> void:
	var caught: Array[Fighter] = []
	for body: Fighter in fighters:
		var behind := body.pos.x <= edge or body.pos.x >= arena.width - edge
		if body.hp > 0 and (body.cornered >= SURGE_PERIOD if elapsed < blackout else behind):
			caught.append(body)
	var middle := arena.width * 0.5
	caught.sort_custom(func(one: Fighter, other: Fighter) -> bool:
		return absf(one.pos.x - middle) > absf(other.pos.x - middle))
	for body: Fighter in caught:
		if _survivor() != UNDECIDED:
			return
		var hit := body.strike(Vector2.UP, elapsed >= blackout)
		_impact(hit, body, null, 0, &"walls")


# When the walls start, every sword that's lying about flies home, because without one nobody can win. After that only
# those do that end up behind the walls.
func _call_swords() -> void:
	for sword: Sword in swords:
		if sword.in_hand() or sword.called or sword.spare or sword.hot or sword.away < Sword.SLIP \
				or fighters[players.find(sword.owner)].hp <= 0:
			continue
		var lay := sword.away >= elapsed - walls_from
		if lay or (_walled_in(sword.pos.x) and (sword.state == Sword.State.STUCK or sword.age > 1.0)):
			sword.call_home()
			event.emit(&"recall", sword.owner, -1, sword.pos, 0)


func _check_survivors() -> void:
	var survivor := _survivor()
	if survivor == UNDECIDED:
		return
	if mode == Mode.LAST and survivor >= 0:
		scores[survivor] += 1
	_end_map(survivor)


# The side that has won the round, -1 for nobody, or UNDECIDED. A side is beaten once nobody of theirs is up.
func _survivor() -> int:
	var survivor := -1
	for body: Fighter in fighters:
		if body.hp <= 0:
			continue
		if survivor >= 0 and body.side != survivor:
			return UNDECIDED
		survivor = body.side
	return survivor


func _over() -> bool:
	return (to_win and scores.max() >= to_win) or (mode != Mode.LAST and map >= map_limit)


func _end_map(side: int) -> void:
	round_winner = side
	phase = Phase.RESULT
	if _felled and not timed:
		slows = SLOW_FINAL if _over() else SLOW
		if _framing:
			_framing.close_in(arena, _felled, _fellers, CLOSER_FINAL if _over() else CLOSER)
	clock = RESULT_GUARD - slows if slows else 0.0
	# Lifts stop, still pointing the way they were going.
	for panel: Arena.Platform in arena.platforms:
		panel.last_y = lerpf(panel.pos.y, panel.last_y, 0.001)
		panel.shift_x = 0.0
	for body: Fighter in fighters:
		body.windup = 0.0
		body.drawn = 0.0
		_lie_still(body)
		if body.sword and body.sword.in_hand():
			body.sword.go(Sword.State.HAND)
			body.sword.light()
		if controls.seats[body.id].source == Controls.CPU:
			controls.seats[body.id].release()
	event.emit(&"result", side, -1, Vector2.ZERO, map)


## Whether somebody starts the next round with a shield, the way the score is now, because they're so far behind. Two partners have one
## between them, and it's for whoever of them was cut first.
func gets_shield(id: int) -> bool:
	var side := side_of(id)
	if mode != Mode.LAST or not rules.handicap or scores.max() - scores[side] < rules.handicap:
		return false
	return not pairs or id == (_fell[side] if side in _fell else players.filter(func(other: int) -> bool: return side_of(other) == side)[0])


func _leader(points: Array[int]) -> int:
	var best := -1
	var leader := -1
	for side: int in sides:
		if points[side] > best:
			leader = side
			best = points[side]
		elif points[side] == best:
			leader = -1
	return leader


func advance_result() -> void:
	if phase != Phase.RESULT or clock < RESULT_GUARD:
		return
	if not _over():
		map += 1
		_open_map()
		event.emit(&"map", -1, -1, Vector2.ZERO, arena.map_seed)
		return
	winner = _leader(scores)
	phase = Phase.DONE
	clock = 0.0
	event.emit(&"done", winner, -1, Vector2.ZERO, map)
