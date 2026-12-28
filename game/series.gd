extends RefCounted

const Arena = preload("res://game/arena.gd")
const Bets = preload("res://game/bets.gd")
const Blast = preload("res://game/blast.gd")
const BroFu = preload("res://game/bro_fu.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Framing = preload("res://game/framing.gd")
const Grave = preload("res://game/grave.gd")
const Head = preload("res://game/head.gd")
const Objective = preload("res://game/objective.gd")
const Perks = preload("res://game/perks.gd")
const Pinata = preload("res://game/pinata.gd")
const Powers = preload("res://game/powers.gd")
const Rally = preload("res://game/rally.gd")
const Remote = preload("res://game/remote.gd")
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
# How far into the countdown one gun goes off, to show what everyone's does, and how long they all hold the pose.
const DEMO_AT := 0.10
const DEMO_POSE := 0.30
# How steeply it may shoot, and how much of the top of the map the score hides, as a share of the map's width.
const DEMO_CLIMBS := [0.35, 0.6, 0.1, 0.8]
const DEMO_SCORE := 57.0 / 1280
# How much of a shot may be out of sight, in twentieths of a second, for whoever chose the gun to be the one who shows it.
const DEMO_PICKER := 3.0
# With Hop Home on: how much further a teammate can reach for a head, and how fast its owner springs up.
const RESCUE_REACH := 8.0
const RESCUE_LIFT := 420.0
# How hard a headbutt shoves someone, and how long it leaves them reeling.
const BUTT_FORCE := 480.0
const BUTT_REEL := 0.4
# How long before someone who has just thrown the gold can shoot.
const HURL_REST := 0.2
# How close a zombie has to get to bite, and how much further away it looks to anyone picking who to go for.
const BITE := Vector2(18, 30)
const UNDEAD_FAR := 2.25
const MAPS := 7
const JOB_MAPS := 3
# With Photo Finish on: how many maps win a match of one of the jobs, how many seconds at the end of each pay double, and
# how long a map that's level can go on for after that.
const JOB_WIN := 2
const PHOTO := 5
const OVERTIME := 15.0
const SOLO_STARTS := [[0, 2, 1, 3], [0, 1, 2, 3], [0, 1, 3, 2]]
const INTERMISSION := 1.48
const RESULT_GUARD := 0.38
# Nobody has won the round yet, and it isn't a draw either.
const UNDECIDED := -2
# Rock has to come at someone faster than this to hurt.
const CRUSH_SPEED := 60.0
## How long everything stands still when a sword gets somebody, and when that decides the round.
const CUT_FREEZE := 0.1
const LAST_FREEZE := 0.25
const DISARM_FREEZE := 0.05
# A slash that gets to somebody stands still there for this long, and only then does it do anything. So everybody sees who has
# met whom, and whoever slashes back by then has met the sword after all. It's a part of the time above, not on top of it.
const LAST_MOMENT := 0.05
## From closer than this nobody could get out of the way of their own sword coming back. So it only gets knocked away.
const PARRY_ROOM := 110.0
# Trial: how close somebody has to stand to bring their partner back.
const BESIDE := 30.0
# With nobody this close, anybody who's digging can hammer on Slash as fast as they like.
const PEACE := 240.0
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
# In an arc that also makes up for winding up too much or too little. But it gets no further than this much of the way it would go.
const STRETCH := 1.2

signal event(kind: StringName, actor: int, target: int, at: Vector2, value: int)

var controls: Controls
var rules: Rules
var mode: Mode
var initial_seed: int
var players: Array[int]
var sides: Array[int] = []
var fighters: Array[Fighter] = []
var pulses: Array[Cast.Pulse] = []
## Every sword, wherever it is. Someone can have extra ones in the air. Empty in a gunfight.
var swords: Array[Sword] = []
## What everyone's power-ups do in a sword fight, or null without any.
var perks: Perks
## How much longer everything stands still.
var freeze := 0.0
# The slashes that have just got to somebody: whose sword, whom, and whether it's going to kill them.
var _touches: Array[Array] = []
# Whose beam is out, one bit each.
var _doused := 0
# The shot behind the event being sent. Fists, boots, spikes and the closing grid have none.
var cause: Cast.Pulse
# What did it, while a hit, a knockout or a block is being sent: slash, sword (thrown), shot, throw, rally (a shot that was sent back),
# blast (an explosive charge), gold (thrown), punch, stomp, bite, beam, spikes, rock, roll (a round stone) or walls. It's
# also set while the beam digs.
var how := &""
# The falling rock or the round stone behind the event being sent.
var boulder: Arena.Boulder
var roller: Arena.Roller
var arena: Arena
var scores: Array[int] = [0, 0, 0, 0]
var map_kos: Array[int] = [0, 0, 0, 0]
var job: Objective
# What everyone starts this map with.
var gun := 0
# With Piñata on: the prize, hanging up or flying loose. Null while there's none to win.
var pinata: Pinata
# With The Bro-Fu on and two against two: one for each side.
var bros: Array[BroFu] = []
# Which gun everyone starts the next map with, for whoever is out first to choose. Null while there's no choice.
var remote: Remote
# With Bets on, and everyone for themselves: who's backing whom. Null while there's nothing to win.
var bets: Bets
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
# Whether the jobs are won map by map, rather than by all the points of a match.
var by_map: bool:
	get: return job != null and rules.photo_finish
# How many maps win the match, or 0 where the points do.
var to_win: int:
	get: return rules.to_win if mode == Mode.LAST else JOB_WIN if by_map else 0
# Where nobody can win two maps before the others all have one, there's one more.
var map_limit: int:
	get: return sides.size() + 1 if by_map else JOB_MAPS if job else MAPS
# What a point is worth right now.
var pay := 1
# The points that count at the moment: this map's, or the whole match's.
var tally: Array[int]:
	get: return job.points if by_map else scores
var phase := Phase.READY
var clock := 0.0
# How long the break after this map lasts.
var intermission := INTERMISSION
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
## When sudden death begins. In a sword fight that's as soon as the walls start, and from then on any cut is the end.
var sudden: float:
	get: return walls_from if rules.swords else BLACKOUT
## When they've closed for good, and not even a dash helps.
var blackout: float:
	get: return walls_from + (BLACKOUT - SHRINK) + (STAND_OFF if rules.swords else 0.0)
var _next_surge := SHRINK
# How much longer everyone's pings stay off, and how often they've pointed out the sword that's lost now, by the number of the player.
var _hush: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _pings: Array[int] = [0, 0, 0, 0]
var _spiked := 0
var _bringer: Fighter
var _demonstrator: Fighter
# Who chose this map's gun, or -1.
var _picker := -1
# Who backed the winner of the last map.
var _paid: Array[int] = []
var _climb := 0.0
var _least_lost := INF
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
	rules = options.bared() as Rules if options.swords else options
	initial_seed = key
	players = controls.lineup()
	pairs = players.size() == 4 and not rules.solo
	for id: int in players:
		if side_of(id) not in sides:
			sides.append(side_of(id))
	if rules.swords and mode == Mode.PAY:
		# Whoever has the golden sword has no hand free for a second one.
		rules.perks &= ~(1 << Perks.Perk.TWIN)
	if rules.swords and (rules.perks or rules.all_turns):
		perks = Perks.new(self)
	_dice.seed = key ^ 0x7117
	_open_map()


func side_of(id: int) -> int:
	return id % 2 if pairs else id


# Until a side is halfway to winning, or for the first half of the maps. "ahead" asks about a later map, as if the
# leaders won every one until then.
func early(ahead := 0) -> bool:
	return (scores.max() + ahead) * 2 < to_win if mode == Mode.LAST else (map + ahead) * 2 <= map_limit


func nearest_rival(actor: Fighter) -> Fighter:
	var nearest: Fighter
	var best := INF
	for other: Fighter in fighters:
		if other.side == actor.side or other.hp <= 0 or (actor.undead and other.undead):
			continue
		var gap := arena.delta(actor.pos, other.pos).length_squared()
		if other.undead:
			gap *= UNDEAD_FAR
		if gap < best:
			nearest = other
			best = gap
	return nearest


func teammate(actor: Fighter) -> Fighter:
	for other: Fighter in fighters:
		if other != actor and other.side == actor.side and other.hp > 0:
			return other
	return null


# Who someone's loose head is on its way to: the teammate who can bring it home or, once nobody can, the nearest rival.
func heads_for(out: Fighter) -> Fighter:
	if not out.head.lost:
		return teammate(out)
	var nearest: Fighter
	var best := INF
	for rival: Fighter in fighters:
		if rival.side == out.side or rival.hp <= 0:
			continue
		var gap := arena.delta(out.head.pos, rival.center()).length_squared()
		if gap < best:
			nearest = rival
			best = gap
	return nearest


# Someone's half of The Bro-Fu, or null when there's none in this match.
func bro(id: int) -> BroFu:
	for pair: BroFu in bros:
		if id in pair.ids:
			return pair
	return null


# Whether this player is the one choosing the next gun.
func picks(id: int) -> bool:
	return remote != null and remote.holder == id


# Never the same kind of canyon twice running. Step by a full deck to keep the opening suit.
func _seed_of(number: int) -> int:
	var key := posmod(initial_seed + (number - 1) * 104729, 1000000)
	var stride := Powers.COUNT if key < 500000 else -Powers.COUNT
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
	if mode in [Mode.DESK, Mode.RUN, Mode.PAY]:
		job = Objective.new(arena, mode)
	gun = remote.guns[remote.pick] if remote else rules.starting_power(arena.map_seed, early())
	_picker = remote.holder if remote else -1
	remote = _next_remote()
	bets = Bets.new() if rules.bets and not timed and not pairs and players.size() > 2 and _goes_on() else null
	intermission = INTERMISSION
	fighters.clear()
	pulses.clear()
	swords.clear()
	_touches.clear()
	_doused = 0
	freeze = 0.0
	map_kos.fill(0)
	for i: int in players.size():
		var id := players[i]
		if controls.seats[id].source == Controls.CPU:
			controls.seats[id].release()
		var start := arena.spawns[_start_of(i)]
		var body := Fighter.new(id, side_of(id), start, arena)
		body.power = gun
		if id in _paid:
			body.capacity += 1
			body.ammo += 1
		fighters.append(body)
		if body.sword:
			swords.append(body.sword)
	if job and job.sword:
		swords.append(job.sword)
	_paid.clear()
	pay = 1
	_pair_up()
	_framing = Framing.new(arena, fighters, controls) if rules.dynamic_camera else null
	phase = Phase.READY
	round_winner = -1
	clock = 0.0
	elapsed = 0.0
	edge = 0.0
	closing = false
	walls_from = DUEL_ENDS if rules.swords and players.size() == 2 else SHRINK
	_next_surge = walls_from
	fallen.clear()
	_cutters.clear()
	_came_back.clear()
	_lain.clear()
	_lay_in = arena.world
	_spiked = 0
	coming = Rules.World.NORMAL
	coming_in = 0.0
	pinata = null
	_hang()
	if perks:
		perks.open()


# Of every four maps the canyon falls over on one of the first two, and lies there on one of the others. Nobody can tell
# which. Where the round was over before it fell, it does so on the next one instead.
func _next_plan() -> Plan:
	if rules.flip:
		return Plan.STAND
	if rules.tilt == Rules.Tilt.ALWAYS:
		return Plan.LIE
	if rules.tilt == Rules.Tilt.NEVER or not rules.swords or mode not in [Mode.LAST, Mode.SLAYER]:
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


# Whether there's sure to be another map, or could be.
func _goes_on() -> bool:
	return mode == Mode.LAST or map < map_limit


# Only where being out lasts until the next map, there is one, and the rules leave its gun open.
func _next_remote() -> Remote:
	if not rules.poison or timed or rules.start_form != Rules.RANDOM_FORM or not _goes_on():
		return null
	var key := _seed_of(map + 1)
	return Remote.new(rules.starting_power(key, early(1)), rules.starting_power(key, early(1), true))


func _pair_up() -> void:
	bros.clear()
	if not rules.bro_fu or not pairs:
		return
	for side: int in sides:
		var ids: Array[int] = []
		ids.assign(players.filter(func(id: int) -> bool: return side_of(id) == side))
		var pair := BroFu.new(ids, arena, BroFu.REST if timed else INF)
		pair.event.connect(event.emit)
		pair.follow(fighters)
		bros.append(pair)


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


func _ready_duration() -> float:
	return 1.12 if map == 1 or gun else 0.74


func queue_opens_at() -> float:
	return _ready_duration() - EARLY


func shot_ready(body: Fighter) -> bool:
	var open := phase == Phase.PLAY or (phase == Phase.READY and clock >= queue_opens_at())
	return open and body.ammo > 0 and body.cooldown <= 0.0 and not body.busy and not carrying(body)


func carrying(body: Fighter) -> bool:
	return job and not job.sword and job.carrier == body


## Whether fire would take the gold back that they have in their arms, to throw it.
func throw_ready(body: Fighter) -> bool:
	return phase == Phase.PLAY and body.laden and job.held >= Objective.GRIP and not body.busy


## Whether a slash has just got to somebody, and everything stands still until it's clear what comes of that.
func holds() -> bool:
	return not _touches.is_empty()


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
	clock += dt
	if remote:
		_use_remote(dt)
	if bets and phase == Phase.PLAY:
		_take_bets(dt)
	if phase == Phase.RESULT and clock >= intermission:
		advance_result()
		return
	if phase in [Phase.RESULT, Phase.DONE]:
		_wind_down(dt)
		return
	if phase == Phase.READY:
		_wait(dt, clock >= queue_opens_at())
		if gun:
			_demonstrate(dt)
		if clock >= _ready_duration():
			phase = Phase.PLAY
			clock = 0.0
			pulses.clear()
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
	var prize := arena.special()
	var charging := prize and prize.cooldown > 0
	if not arena.turn:
		arena.advance(dt)
	if previous != arena.world:
		if arena.turn:
			_uproot()
		event.emit(&"world", -1, -1, Vector2.ZERO, arena.world)
	elif (rules.heads_up or Rules.turns(arena.world)) and left > HEADS_UP and arena.world_left <= HEADS_UP:
		event.emit(&"omen", -1, -1, Vector2.ZERO, Rules.World.NORMAL)
	if arena.turn:
		# The match clock stops for a turn, from the tick it starts on.
		elapsed -= dt
		return
	_stir()
	_hang(dt)
	if charging and prize.cooldown <= 0:
		event.emit(&"gong", -1, -1, pinata.pos if pinata else prize.pos, prize.world)
	if timed:
		_returns(dt)
	var pointer_pilot := _run(dt)
	# Heads and graves wait until it stands again.
	if (rules.hop_home or rules.zombies) and not arena.lies:
		_heads(dt)
	if rules.zombies and not arena.lies:
		_graves(dt)
	_bros(dt)
	# Only a landing this tick leaves a pane its full time.
	for pane: Arena.Platform in arena.platforms:
		if pane.timer == Arena.GLASS_WARNING:
			event.emit(&"crack", -1, -1, pane.pos, int(pane.width))
	if _framing:
		_framing.advance(dt, arena, fighters, _middle_in(), true, _turns_half())
	# Clicks use the image at input time. A resting cursor tracks the new image.
	if pointer_pilot:
		_aim(pointer_pilot, pointer_pilot.center())
	if pinata:
		_bash()
	_collect()
	for body: Fighter in fighters:
		if body.laden and body.hp > 0:
			_throw_gold(body, dt)
		elif body.hp > 0 and body.wants_attack() and not carrying(body):
			Cast.fire(body, pulses)
			event.emit(&"cast", body.id, -1, body.center(), body.power)
	_empty_hands(dt)
	if rules.swords:
		_fence(dt)
		_beams()
	# Before the shots, so one that's already on its way still counts.
	if rules.fists or rules.boots:
		_blows()
	_resolve_pulses(dt)
	_spikes(dt)
	_crush()
	_run_over()
	if rules.zombies:
		_bites()
	if timed:
		var before: Arena.Platform = job.stop if job else null
		if job:
			_work(dt)
		if _time_up():
			_end_map(_leader(job.points if job else map_kos))
			return
		if job and before != job.stop:
			event.emit(&"move", -1, -1, job.target, 0)
		if by_map:
			_hurry(dt)
		return
	_standoff(dt)
	_lifts(dt)
	# Process the entire tick before choosing a winner: the last two can trade.
	_check_survivors()


func _work(dt: float) -> void:
	var holder := job.carrier
	for worker: Fighter in job.advance(dt, fighters):
		job.points[worker.side] += pay
		if not by_map:
			scores[worker.side] += pay
		event.emit(&"point", worker.id, -1, worker.center(), tally[worker.side])
	if holder != job.carrier:
		if holder:
			event.emit(&"drop", holder.id, -1, job.cash, 0)
		else:
			event.emit(&"carry", job.carrier.id, -1, job.cash, job.take)
	if job.gold and job.gold.hot:
		_gold_hits()


# With Photo Finish on, a map that's level goes on until somebody scores, though not for ever.
func _time_up() -> bool:
	if elapsed + 0.00001 < rules.seconds:
		return false
	return not by_map or _leader(job.points) >= 0 or elapsed + 0.00001 >= rules.seconds + OVERTIME


# The last seconds pay double, and each of them shakes the canyon.
func _hurry(dt: float) -> void:
	var left := ceili(rules.seconds - elapsed - 0.00001)
	if left > PHOTO or left < 0:
		return
	pay = 2
	if left == ceili(rules.seconds - elapsed + dt - 0.00001):
		return
	event.emit(&"double" if left else &"overtime", -1, -1, job.target, left)


# Everyone standing runs, jumps and aims. Returns whoever aims with the mouse, who has to once the camera has moved.
func _run(dt: float) -> Fighter:
	var pointer_pilot: Fighter
	for body: Fighter in fighters:
		if body.hp <= 0:
			if rules.swords and phase == Phase.PLAY:
				_point_out(body, dt)
			continue
		_hush[body.id] = HUSH
		var seat := _seat(body.id)
		var track_aim := body.tracks_aim(seat)
		seat.pressed |= seat.queued
		seat.queued = 0
		var before := body.center()
		body.laden = rules.throw_gold and carrying(body)
		if not body.laden:
			body.heave = 0.0
		body.lure = _lure(body)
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


# The round is decided, so nobody can be hurt any more. The map stands still, but whoever is left runs about,
# heads roll, shots fly on and loose rock comes down.
func _wind_down(dt: float) -> void:
	if phase == Phase.RESULT:
		_look_ahead()
	# Anyone still hanging in the air after a flip comes down, too.
	arena.flipped += dt
	arena.bring_down(dt)
	var pointer_pilot := _run(dt)
	_heads(dt)
	_bros(dt)
	_light_fuses()
	_fly(dt)
	if job:
		job.drift(dt)
	if rules.swords:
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
		_framing.advance(dt, arena, fighters, INF, false)
	if pointer_pilot:
		_aim(pointer_pilot, pointer_pilot.center())


# Everyone raises their gun, and one of them fires it. The shots cost nothing and touch nobody.
func _demonstrate(dt: float) -> void:
	var before := clock - dt
	var fires := clock >= DEMO_AT and before < DEMO_AT
	_choose_demo(roundi(before / dt))
	for body: Fighter in fighters:
		body.cooldown = maxf(0.0, body.cooldown - dt)
		if clock >= DEMO_AT and before < DEMO_AT + DEMO_POSE:
			body.aim = _demo_aim(body, _climb) if clock < DEMO_AT + DEMO_POSE else Vector2(body.facing, 0)
	if fires:
		_demonstrator.cooldown = Powers.interval(gun)
		Cast.launch(_demonstrator, _demonstrator.aim, pulses, true)
		event.emit(&"demo", _demonstrator.id, -1, _demonstrator.center(), gun)
	_fly(dt)


# Moves shots that can't touch anyone, until they hit rock or run out.
func _fly(dt: float) -> void:
	for i: int in range(pulses.size() - 1, -1, -1):
		cause = pulses[i]
		cause.advance(dt, arena)
		_cue(cause)
		_fling(cause as Blast, true)
		if cause.dead or cause.blocked:
			pulses.remove_at(i)
	cause = null


# Who fires, and how steeply: whichever way the shots are easiest to follow, by whoever is nearest the middle.
# It weighs up one fighter a tick, so that a round doesn't open with a stutter.
func _choose_demo(tick: int) -> void:
	if tick == 0:
		_least_lost = INF
	if tick >= fighters.size():
		return
	var body := fighters[tick]
	for climb: float in DEMO_CLIMBS:
		var lost := _lost(body, _demo_aim(body, climb)) + absf(body.pos.x / arena.width - 0.5)
		if body.id == _picker:
			lost -= DEMO_PICKER
		if lost < _least_lost:
			_least_lost = lost
			_demonstrator = body
			_climb = climb


# How long a shot fired this way would be out of sight, in twentieths of a second: behind rock, under the score or
# anywhere at all once it has left by one edge of the map and come back by another.
func _lost(body: Fighter, aim: Vector2) -> int:
	var trial: Array[Cast.Pulse] = []
	Cast.launch(body, aim, trial, true)
	var top := Arena.TOP + arena.width * DEMO_SCORE
	var lost := 0
	for shot: Cast.Pulse in trial:
		var left := false
		for i: int in 16:
			var before := shot.pos.x
			if not shot.blocked:
				shot.advance(0.05, arena)
			if shot.dead:
				break
			var box := Rect2(shot.pos, Vector2.ZERO).grow(Cast.Pulse.CORE)
			left = left or box.position.y < top or box.end.y > arena.bottom or absf(shot.pos.x - before) > arena.width / 2
			if shot.age >= 0 and (left or shot.blocked or arena.ground.hits(box)):
				lost += 1
	return lost


# Cashback's skims the ground, to bounce, and a gun that also fires backwards stays level.
func _demo_aim(body: Fighter, climb: float) -> Vector2:
	if Powers.family(gun) == Powers.Family.CASH:
		return Vector2(body.facing, 0.5 * body.down).normalized()
	if Powers.pattern(gun) == Powers.Pattern.BACK:
		return Vector2(body.facing, 0)
	return Vector2(body.facing * sqrt(1 - climb * climb), -climb * body.down)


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
	seat.queued |= seat.pressed & (Controls.JUMP | Controls.ATTACK | Controls.DODGE | Controls.DROP | Controls.HOP
			| (Controls.THROW if rules.swords else 0))


# How long the camera has until it must be on the middle of the map: that's where the rock tips over, and where the last of a
# sword fight have their ring. INF if there's no hurry.
func _middle_in() -> float:
	return maxf(0.0, walls_from + CENTRE - elapsed) if rules.swords and not timed and elapsed >= walls_from else _tips_in()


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
	var goal := job.target - Vector2(0, Fighter.HALF_HEIGHT * arena.down) if job else rival.center()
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
		if turn.kind == Rules.World.TILT:
			Slopes.let_go(body)
		var middle := body.center()
		var room := body.box()
		if body.head:
			middle = body.head.center()
			body.head.center_on(middle)
			# Room for all of them, because this is where they might come back.
			room = body.head.box().grow_side(SIDE_TOP, (Fighter.HALF_HEIGHT - Head.HALF.y) * 2)
		turn.hung.append(middle)
		turn.aside.append(arena.let_out(room) if not falls and (body.hp > 0 or body.head) else Vector2.ZERO)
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
	for pair: BroFu in bros:
		pair.lower(fighters)
	# Charges stay with their side of the rock, so one that's burning goes out.
	pulses.assign(pulses.filter(func(pulse: Cast.Pulse) -> bool: return pulse is not Blast))
	if job and turn.kind != Rules.World.TILT:
		job.turn()


# Everyone hangs where they are while the rock goes round. Anyone it would land on is moved clear
# of it on the way. When it falls onto its back, the landing throws them.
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
	for i: int in fighters.size():
		if not turn.aside[i]:
			continue
		var spot := turn.hung[i] + turn.aside[i] * share
		if fighters[i].head:
			fighters[i].head.center_on(spot)
		else:
			fighters[i].center_on(spot)
			if falls:
				Slopes.hang(fighters[i])
	for sword: Sword in swords:
		if sword.aside:
			sword.pos = arena.wrap_point(sword.hung + sword.aside * share)
			sword.last = sword.pos
	if turn.kind == Rules.World.TILT and not arena.lies:
		# They lift off first, so the wall can come up under them.
		for body: Fighter in fighters:
			Slopes.lift(body, dt / turn.length)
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
		if out.hp > 0:
			continue
		out.return_in = maxf(0.0, out.return_in - dt)
		if out.return_in <= 0.00001:
			_bring_back(i, _return_spot(out))


# Trial: whoever has been cut lies where they fell, and comes back once a round if their partner stands beside them for long enough.
class Fallen:
	extends Arena.Drop

	var done := 0.0

	func _init(point: Vector2) -> void:
		pos = point


var fallen: Dictionary[int, Fallen] = {}
# Who has cut somebody in this tick, and how often everyone has been brought back in this round.
var _cutters: Array[int] = []
var _came_back: Dictionary[int, int] = {}
# How long everyone who's out has been lying there.
var _lain: Dictionary[int, float] = {}
var _lay_in := Rules.World.NORMAL


# Trial: as in dodgeball, whoever cuts a rival gets their partner back.
func _avenges() -> void:
	for id: int in _cutters:
		for i: int in fighters.size():
			var out := fighters[i]
			if out.id == id or out.side != side_of(id) or out.hp > 0 or _came_back.get(out.id, 0) >= rules.avenge:
				continue
			_stand_up(i, fighters[players.find(id)])
	_cutters.clear()


# Trial: as long as one of them stands, the other one gets up again.
func _get_up(dt: float) -> void:
	if not rules.gets_up or not pairs or timed or elapsed >= walls_from:
		return
	for i: int in fighters.size():
		var out := fighters[i]
		if out.hp > 0:
			_lain.erase(out.id)
			continue
		var mate := teammate(out)
		if not mate or _came_back.get(out.id, 0) >= rules.again:
			continue
		_lain[out.id] = _lain.get(out.id, 0.0) + dt
		if _lain[out.id] >= rules.gets_up / 60.0:
			_stand_up(i, mate)


## Whether somebody only has to stay alive until their partner is up again, with more than one rival after them.
func holds_out(body: Fighter) -> bool:
	if not rules.gets_up or not rules.hold or not pairs or timed or elapsed >= walls_from:
		return false
	var rivals := 0
	var coming := false
	for other: Fighter in fighters:
		if other.side != body.side:
			rivals += int(other.hp > 0)
		elif other != body:
			coming = other.hp <= 0 and _came_back.get(other.id, 0) < rules.again
	return coming and rivals > 1


func _stand_up(i: int, mate: Fighter) -> void:
	var out := fighters[i]
	_came_back[out.id] = _came_back.get(out.id, 0) + 1
	_lain.erase(out.id)
	var back := _return_spot(out)
	if rules.here:
		var there := Fighter.new(out.id, out.side, out.pos, arena)
		if arena.lies:
			there.height = arena.relief.at(there.center())
		if arena.lies or not arena.ground.hits(there.box()):
			back = there
	event.emit(&"rescue", mate.id, out.id, back.center(), 0)
	_bring_back(i, back)
	if mate.heir and perks:
		mate.heir = false
		perks.outfit(mate)


func _lifts(dt: float) -> void:
	_avenges()
	_get_up(dt)
	var turned := _lay_in != arena.world
	_lay_in = arena.world
	for id: int in fallen.keys():
		var i := players.find(id)
		var out := fighters[i]
		var spot := fallen[id]
		var mate := teammate(out)
		if not mate or out.hp > 0:
			fallen.erase(id)
			continue
		if turned:
			spot.pos = out.center()
			spot.air = 0.0
		if not arena.lies:
			arena.settle(spot, dt)
		var near: bool = mate.gap(spot.pos) <= BESIDE and mate.daze <= 0.0 and mate.dash <= 0.0 and mate.entry <= 0.0
		spot.done = spot.done + dt if near else maxf(0.0, spot.done - dt * 0.5)
		if spot.done < rules.revive / 60.0:
			continue
		fallen.erase(id)
		var back := Fighter.new(id, out.side, arena.wrap_point(spot.pos + Vector2(0, Fighter.HALF_HEIGHT * arena.down)), arena)
		if not arena.lies and arena.ground.hits(back.box()):
			back = Fighter.new(id, out.side, mate.pos, arena)
		back.rescued = true
		if arena.lies:
			back.height = arena.relief.at(back.center())
		event.emit(&"rescue", mate.id, id, back.center(), 0)
		_bring_back(i, back)


## Where this one's partner lies and can still be brought back, or INF.
func calls_for(body: Fighter) -> Vector2:
	for id: int in fallen:
		if side_of(id) == body.side and id != body.id:
			return fallen[id].pos
	return Vector2.INF


# Someone who was knocked out takes their place in the fight again.
func _bring_back(i: int, back: Fighter) -> void:
	_replace(i, back)
	back.entry = Fighter.ENTRY_TIME
	back.power = gun
	event.emit(&"return", back.id, -1, back.center(), 0)


func _replace(i: int, back: Fighter) -> void:
	var out := fighters[i]
	# Detached shots keep their original life for credit, never the new pilot.
	for j: int in range(pulses.size() - 1, -1, -1):
		var shot := pulses[j]
		if shot.caster == out and shot.tethered():
			pulses.remove_at(j)
			event.emit(&"unlink", out.id, -1, shot.pos, shot.power)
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


func _collect() -> void:
	for crate: Arena.Cache in arena.caches:
		for body: Fighter in fighters:
			if body.id not in crate.visitors:
				continue
			# One visit covers both faces. A flip moves the feet, not the center.
			var gap := arena.delta(crate.pos, body.center())
			gap.y -= clampf(gap.y, -Fighter.HALF_HEIGHT, Arena.UNDERSIDE + Fighter.HALF_HEIGHT)
			if not body.hp or gap.length() > 48:
				crate.visitors.erase(body.id)
		if crate.cooldown > 0:
			continue
		var taker := _claimant(crate.pos, crate)
		if taker:
			var amount := mini(rules.cache_amount, taker.capacity - taker.ammo)
			taker.ammo += amount
			taker.refill_flash = 0.24
			crate.cooldown = rules.cache_delay
			crate.visitors.append(taker.id)
			event.emit(&"ammo", taker.id, -1, taker.center(), amount)
	var pad := arena.special()
	if not pad or pad.cooldown > 0 or coming_in > 0:
		return
	var winner := _catcher() if rules.pinata else _claimant(pad.pos)
	if not winner:
		return
	# Three hits can cost three shots, so whoever gets it has them all back, whatever it is.
	winner.ammo = winner.capacity
	if pad.power:
		winner.volley += 1
		winner.power = pad.power
	if pad.shield:
		winner.shielded = true
	if pad.world == Rules.World.NORMAL:
		event.emit(&"pickup", winner.id, -1, winner.center(), winner.power)
	elif rules.heads_up or Rules.turns(pad.world):
		if Rules.turns(pad.world):
			# Everyone gets to see the other side before it comes round. A swing goes the taker's way.
			var side := arena.other_side(pad.world)
			arena.way = side.ground.tipped if side.ground.tipped else int(winner.facing)
		coming = pad.world
		coming_in = HEADS_UP
		_bringer = winner
		event.emit(&"omen", winner.id, -1, winner.center(), coming)
	else:
		_change_world(pad.world, winner)
	pinata = null
	if not pad.take():
		arena.pickups.clear()


# About once a round the canyon turns by itself, with the same warning as for a prize, and stays like that. Never while a
# prize is in the air, and never so late that it would get in the way of the end.
func _stir() -> void:
	var left := rules.seconds - PHOTO - elapsed if timed else countdown - elapsed
	if coming or left <= HEADS_UP or (pinata and pinata.loose):
		return
	coming = arena.stirs(pinata != null and pinata.bands < Pinata.BANDS,
		fighters.any(func(body: Fighter) -> bool: return body.hp <= 0))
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
	var side := arena.other_side(world)
	if world != Rules.World.TILT:
		arena.way = side.ground.tipped if side.ground.tipped else int(taker.facing)
	coming = world
	coming_in = HEADS_UP
	event.emit(&"omen", taker.id, -1, taker.center(), coming)


# Keeps the prize up, swinging, or flying once it has burst. One that nobody catches goes back up a hit from bursting.
func _hang(dt := 0.0) -> void:
	var pad := arena.special() if rules.pinata and (coming_in <= 0 or not _bringer) else null
	if not pad:
		pinata = null
		return
	if not pinata or pinata.prize != pad:
		pinata = Pinata.new(pad, arena)
	elif pinata.loose:
		if pinata.lost() or (edge > 0 and (pinata.pos.x <= edge or pinata.pos.x >= arena.width - edge)):
			pinata = Pinata.new(pad, arena, 1)
	elif pinata.moved():
		pinata = Pinata.new(pad, arena, pinata.bands)
	pinata.advance(dt)


# Anyone who dashes, lunges or dives through the piñata hits it, once each time.
func _bash() -> void:
	for body: Fighter in fighters:
		var bit := 1 << body.id
		if body.hp <= 0 or not (body.dash > 0 or body.lunge > 0 or body.diving) or body.gap(pinata.pos) > pinata.reach():
			pinata.bumped &= ~bit
		elif pinata.hanging() and not pinata.bumped & bit:
			pinata.bumped |= bit
			_whack(body, body.velocity.normalized())


# Every hit on the piñata puts a shot in the gun of whoever landed it.
func _whack(body: Fighter, way: Vector2) -> void:
	pinata.whack(way)
	if body.hp > 0 and body.ammo < body.capacity:
		body.ammo += 1
		body.refill_flash = 0.24
	event.emit(&"whack", body.id, -1, pinata.pos, pinata.bands)


# Whoever is closest to the loose prize. A seeded order keeps a tie fair.
func _catcher() -> Fighter:
	var nearest: Fighter
	if not pinata or not pinata.catchable():
		return nearest
	var best := INF
	for i: int in fighters.size():
		var body := fighters[(i + arena.map_seed) % fighters.size()]
		var gap := arena.delta(pinata.pos, body.center()).length()
		if body.hp > 0 and not body.undead and gap < best \
				and (body.gap(pinata.pos) <= Pinata.CATCH or body.grabs(pinata.pos)):
			nearest = body
			best = gap
	return nearest


# Knocked out with a teammate left to save them: their head comes off and hops on, once a round each.
func _pop(out: Fighter, source: int) -> void:
	if timed or out.rescued or elapsed >= walls_from or not teammate(out):
		return
	_behead(out, source, false)


func _behead(out: Fighter, source: int, lost: bool) -> void:
	# Where their legs were, so it can't start inside rock.
	var spot := out.center() + Vector2(0, (Fighter.HALF_HEIGHT - Head.HALF.y) * out.down)
	out.head = Head.new(spot, out.impact, out.facing, arena)
	out.head.lost = lost
	var seat := controls.seats[out.id]
	if seat.source == Controls.CPU:
		seat.release()
	event.emit(&"pop", out.id, source, spot, int(lost))


# Heads move after everyone else. A teammate picks theirs up and a rival boots it away.
func _heads(dt: float) -> void:
	for i: int in fighters.size():
		var out := fighters[i]
		var head := out.head
		# It lies still for the beam, like everyone who has an arm up for it.
		if not head or out.posing or out.firing:
			continue
		# Without anyone to go to, the round is over.
		var goal := heads_for(out)
		match head.advance(dt, _seat(out.id), goal.center() if goal else Vector2.INF):
			Head.Move.COIL:
				event.emit(&"coil", out.id, -1, head.pos, 0)
			Head.Move.HOP:
				event.emit(&"hop", out.id, -1, head.pos, 0)
			Head.Move.LEAP:
				event.emit(&"leap", out.id, -1, head.pos, 0)
		if head.left <= 0.0 or (edge > 0 and (head.pos.x <= edge or head.pos.x >= arena.width - edge)):
			out.head = null
			event.emit(&"fizzle", out.id, -1, head.pos, 0)
		elif head.loose():
			if goal and not head.lost and (_meets(head, goal, RESCUE_REACH) or goal.grabs(head.pos)):
				_rescue(i, goal)
			else:
				_scuffle(out)


func _meets(head: Head, body: Fighter, extra := 0.0) -> bool:
	return body.gap(head.pos) <= Head.RADIUS + extra


# Back in the fight with one shot. Caught in mid-air out of a leap, they each get one more.
func _rescue(i: int, mate: Fighter) -> void:
	var out := fighters[i]
	var head := out.head
	var caught := head.leaping and not mate.ground
	var back := Fighter.new(out.id, out.side, head.pos + Vector2(0, Head.HALF.y * head.down), arena)
	if arena.ground.hits(back.box()):
		back = Fighter.new(out.id, out.side, mate.pos, arena)
	back.rescued = true
	back.arm = out.arm
	back.ammo = mini(2 if caught else 1, back.capacity)
	back.facing = head.facing
	back.aim = Vector2(back.facing, 0)
	back.ground = null
	back.velocity.y = -RESCUE_LIFT * back.down
	if caught and mate.ammo < mate.capacity:
		mate.ammo += 1
		mate.refill_flash = 0.24
	event.emit(&"rescue", mate.id, out.id, back.center(), int(caught))
	_bring_back(i, back)


# Out of a leap, a head bowls a rival over. Any other time, a rival who runs into it boots it away.
func _scuffle(out: Fighter) -> void:
	var head := out.head
	for rival: Fighter in fighters:
		if rival.side == out.side or rival.hp <= 0 or not _meets(head, rival):
			continue
		var gap := arena.delta(head.pos, rival.center()).x
		if head.leaping:
			if rival.guards() or rival.entry > 0 or rival.protection > 0:
				continue
			var way := _shunt(head.velocity.x, gap, head.facing)
			rival.impact = Vector2(way, 0)
			rival.stagger(rival.impact, BUTT_FORCE, BUTT_REEL)
			head.rebound(-way)
			event.emit(&"butt", out.id, rival.id, head.pos, 0)
		elif not rival.busy and head.punt(rival.id, _shunt(rival.velocity.x, -gap, rival.facing)):
			event.emit(&"punt", rival.id, out.id, head.pos, 0)


# Knocked out on a night map: they lie where they fell, and come back up as a zombie, once a round each. After that all
# they have left is their head, and nobody can bring it home.
func _bury(out: Fighter, source: int) -> void:
	if elapsed >= walls_from:
		return
	if out.rescued:
		if _survivor() == UNDECIDED:
			_behead(out, source, true)
		return
	out.grave = Grave.new(out.center(), out.aim, out.facing)
	var seat := controls.seats[out.id]
	if seat.source == Controls.CPU:
		seat.release()


# Whoever lies in the ground crawls along under it. Then their hand comes out, and they leap out after it.
func _graves(dt: float) -> void:
	for i: int in fighters.size():
		var out := fighters[i]
		var grave := out.grave
		if not grave:
			continue
		if grave.seen():
			out.ride()
		# With an arm up for The Bro-Fu they stay where they are.
		if out.arm > 0.0:
			continue
		var before := grave.pos
		if _walled_in(before.x):
			out.grave = null
			event.emit(&"fizzle", out.id, -1, before, 0)
			continue
		var seat := _seat(out.id)
		if grave.seen():
			var inland := out.inland()
			var travel := (float(inland) if inland else seat.move_axis()) * Grave.CRAWL * dt
			if grave.out <= 0.0 and not _walled_in(before.x + travel):
				out.burrow(travel)
			# So that only the floor itself can move too far.
			grave.pos = arena.wrap_point(out.center())
		var spot := out.floor_below(grave.pos)
		_point(seat, before, spot if spot.is_finite() else grave.pos)
		var move := grave.advance(dt, seat, arena.down, spot)
		if move == Grave.Move.BURROW or (grave.seen() and out.center() != grave.pos):
			out.lie(grave.pos)
		match move:
			Grave.Move.BURROW:
				event.emit(&"burrow", out.id, -1, grave.pos, 0)
			Grave.Move.HAND:
				event.emit(&"hand", out.id, -1, grave.pos, 0)
			Grave.Move.LEAP:
				_rise(i)


# Whether the walls that close in are here already.
func _walled_in(x: float) -> bool:
	return edge > 0 and (x <= edge or x >= arena.width - edge)


func _rise(i: int) -> void:
	var out := fighters[i]
	var back := Fighter.new(out.id, out.side, out.grave.pos + Vector2(0, Fighter.HALF_HEIGHT * arena.down), arena)
	back.rescued = true
	back.undead = true
	back.ammo = 0
	back.shielded = false
	back.power = gun
	back.aim = out.grave.aim
	back.spring(out.grave.aim, Grave.LEAP_SPEED)
	_replace(i, back)
	event.emit(&"rise", back.id, -1, back.center(), 0)


# A zombie bites whoever it touches. They swap places: it's breathing again, and they lie in the ground.
func _bites() -> void:
	for ghoul: Fighter in fighters:
		if ghoul.hp <= 0 or not ghoul.undead or ghoul.reel > 0.0:
			continue
		for rival: Fighter in fighters:
			if rival.hp <= 0 or rival.undead or rival.side == ghoul.side:
				continue
			var gap := arena.delta(ghoul.center(), rival.center())
			if absf(gap.x) > BITE.x or absf(gap.y) > BITE.y or arena.shot_cover(ghoul.center(), gap).fraction <= 1:
				continue
			var way := Vector2(_shunt(ghoul.velocity.x, gap.x, ghoul.facing), 0)
			var hit := rival.strike(0, way)
			if hit == Fighter.Hit.NONE:
				continue
			if hit == Fighter.Hit.KO:
				ghoul.wake()
			else:
				ghoul.stagger(-way)
			_impact(hit, rival, ghoul, 0, &"bite")
			if hit == Fighter.Hit.KO:
				event.emit(&"bite", ghoul.id, rival.id, ghoul.center(), 0)
			break


# Two arms up make a beam. It digs, and it takes every rival between the two of them.
func _bros(dt: float) -> void:
	for pair: BroFu in bros:
		var held: Array[bool] = []
		for id: int in pair.ids:
			held.append(phase == Phase.PLAY and bool(_seat(id).held & Controls.BRO) and not carrying(fighters[id]))
		pair.advance(dt, fighters, held, edge)
	# After both of them, so two beams at once can take each other's owners.
	for pair: BroFu in bros:
		if pair.front > 0.0:
			_burn(pair)


func _burn(pair: BroFu) -> void:
	how = &"beam"
	var points := pair.holes()
	for i: int in points.size():
		if arena.dig(points[i], BroFu.HOLE, Arena.Ground.YIELD, pair.ids[i % 2]):
			event.emit(&"dig", pair.ids[i % 2], -1, points[i], roundi(BroFu.HOLE))
	how = &""
	if phase != Phase.PLAY:
		return
	for rival: Fighter in fighters:
		if rival.hp <= 0 or rival.id in pair.ids:
			continue
		var end := pair.reaches(rival.id, rival.center())
		if end < 0:
			continue
		var hit := rival.strike(0, pair.way_from(end))
		if hit != Fighter.Hit.NONE:
			pair.strike(rival.id)
			_impact(hit, rival, fighters[pair.ids[end]], 0, &"beam")


# Which way one thing knocks another: the way it's going, or straight away from it if it's hardly moving.
func _shunt(speed: float, gap: float, facing: float) -> float:
	return signf(speed) if absf(speed) > 60 else signf(gap) if gap else facing


func _change_world(world: Rules.World, taker: Fighter) -> void:
	coming = Rules.World.NORMAL
	coming_in = 0.0
	if world == Rules.World.TILT:
		_plan = Plan.STAND
	var before := arena.down
	# What nobody brought is there to stay, and so is every turn in a sword fight. Any other prize wears off.
	arena.set_world(world, not taker or rules.swords)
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


func _claimant(point: Vector2, crate: Arena.Cache = null) -> Fighter:
	# Compare all seats after movement. A seeded tie is fair to both approaches.
	var closest := INF
	var tied: Array[Fighter] = []
	for body: Fighter in fighters:
		if body.hp == 0 or body.undead or (crate and (body.ammo >= body.capacity or body.id in crate.visitors)):
			continue
		var spot := arena.face(point) + Arena.Pickup.CONTACT_OFFSET * body.down
		var gap := arena.delta(body.pos, spot).length()
		if gap > 31 and not body.grabs(spot):
			continue
		if gap < closest - 0.01:
			closest = gap
			tied.clear()
		if absf(gap - closest) <= 0.01:
			tied.append(body)
	return null if tied.is_empty() else tied[arena.map_seed % tied.size()]


# Whoever set off a charge owns its blast.
func _light_fuses() -> void:
	for charge: Arena.Charge in arena.lit:
		var blast := Blast.new(fighters[players.find(arena.lit[charge])], charge)
		pulses.append(blast)
		cause = blast
		event.emit(&"fuse", blast.caster.id, -1, blast.pos, 0)
	cause = null
	arena.lit.clear()


# When a blast goes off, everyone who's near it but not in it flies, and so do loose heads.
func _fling(blast: Blast, harmless: bool) -> void:
	if not blast or not blast.bang:
		return
	for body: Fighter in fighters:
		if blast.flings(body, harmless):
			event.emit(&"fling", blast.caster.id, body.id, body.center(), roundi(blast.blow(body.center()).length()))
		elif body.head and body.head.loose():
			body.head.fling(blast.blow(body.head.pos))


func _way_of(pulse: Cast.Pulse) -> StringName:
	return &"rally" if pulse is Rally else &"blast" if pulse is Blast else &"throw" if pulse.empty_gun else &"shot"


func _resolve_pulses(dt: float) -> void:
	_light_fuses()
	var returned: Array[Rally] = []
	for pulse: Cast.Pulse in pulses:
		cause = pulse
		pulse.advance(dt, arena)
		_cue(pulse)
		var owner := pulse.caster
		if pulse.caught and pulse.primary_volley == owner.volley:
			owner.recharge = maxf(0.0, owner.recharge - 0.24)
			owner.cooldown = maxf(0.0, owner.cooldown - 0.13)
			event.emit(&"catch", owner.id, -1, owner.center(), pulse.power)
		if pulse.live():
			for target: Fighter in pulse.contact_order(fighters):
				if pulse.dead:
					break
				var hit := pulse.contact(target)
				if hit != Fighter.Hit.NONE:
					# Blowing up yourself, or your own side, is nobody's point.
					_impact(hit, target, owner if target.side != owner.side else null, pulse.power, _way_of(pulse))
					if hit == Fighter.Hit.ABSORB and _catches(target, pulse):
						returned.append(_send_back(target, pulse))
				elif pulse.slips(target):
					event.emit(&"dodge", target.id, owner.id, pulse.brush, pulse.power)
			if pinata and pinata.hanging() and pulse.whacks_prize(pinata.pos, pinata.reach()):
				_whack(owner, pulse.push(pinata.pos))
			for charge: Arena.Charge in arena.charges.duplicate():
				if pulse.sets_off(charge.pos, Arena.Charge.SIZE):
					arena.set_off(charge, owner.id)
			_fling(pulse as Blast, false)
		if pulse.blocked and not pulse.dead:
			pulse.dead = true
			event.emit(&"cover", owner.id, -1, pulse.pos, pulse.power)
		elif pulse.missed():
			event.emit(&"miss", owner.id, -1, pulse.pos, pulse.power)
		if pulse.crater.is_finite():
			var radius := pulse.crater_radius()
			if arena.dig(pulse.crater, radius, Arena.Ground.YIELD, owner.id):
				event.emit(&"dig", owner.id, -1, arena.wrap_point(pulse.crater), roundi(radius))
			pulse.crater = Vector2.INF
	_swat()
	for i: int in range(pulses.size() - 1, -1, -1):
		if pulses[i].dead:
			pulses.remove_at(i)
	for ball: Rally in returned:
		pulses.append(ball)
		cause = ball
		event.emit(&"rally", ball.caster.id, ball.target.id if ball.target else -1, ball.pos, ball.count)
	cause = null


# Which way the nearest ball is that's after them, once they can catch it. Whoever it's after dashes straight at it,
# so nobody ever dashes past underneath.
func _lure(body: Fighter) -> Vector2:
	var way := Vector2.ZERO
	for shot: Cast.Pulse in pulses:
		var ball := shot as Rally
		if ball and ball.target == body and ball.in_reach():
			var gap := arena.delta(body.center(), ball.pos)
			if not way or gap.length() < way.length():
				way = gap
	return way.normalized()


func _catches(body: Fighter, pulse: Cast.Pulse) -> bool:
	return rules.rally and not pulse.burst and not pulse.empty_gun and body.meets(pulse.push(body.center()))


# It goes after whoever it came from, or whoever is nearest if they're out.
func _send_back(body: Fighter, pulse: Cast.Pulse) -> Rally:
	var sender := fighters[players.find(pulse.caster.id)]
	if sender.hp <= 0:
		sender = nearest_rival(body)
	var ball := Rally.new(body, sender, (pulse as Rally).count + 1 if pulse is Rally else 1)
	body.hold_shot(-ball.age)
	return ball


func _swat() -> void:
	for ball: Cast.Pulse in pulses:
		if not ball is Rally:
			continue
		cause = ball
		for shot: Cast.Pulse in pulses:
			if not shot is Rally and (ball as Rally).swats(shot):
				shot.dead = true
				event.emit(&"swat", ball.caster.id, shot.caster.id, shot.pos, (ball as Rally).count)


# Passes on what a shot has just done on its way.
func _cue(pulse: Cast.Pulse) -> void:
	if pulse.cue:
		event.emit(pulse.cue, pulse.caster.id, -1, pulse.pos, pulse.power)
		pulse.cue = &""


# Fire takes the gold back, and then it flies the way they aim. A press from around the moment they got it doesn't count.
func _throw_gold(body: Fighter, dt: float) -> void:
	if job.held < Objective.GRIP:
		body.spend_fire()
		return
	match body.lug(dt, controls.seats[body.id]):
		Fighter.Fist.WINDUP:
			event.emit(&"heave", body.id, -1, body.center(), 0)
		Fighter.Fist.THROW:
			job.hurl()
			body.cooldown = maxf(body.cooldown, HURL_REST)
			event.emit(&"hurl", body.id, -1, body.center(), 0)


# Thrown gold knocks out the first rival it flies into and bounces far away. In a dash they'd have caught it.
func _gold_hits() -> void:
	var gold := job.gold
	var way := gold.velocity.normalized()
	for rival: Fighter in fighters:
		if rival.hp <= 0 or rival.side == gold.thrower.side or rival.guards() or rival.gap(gold.pos) > Objective.Gold.REACH:
			continue
		var hit := rival.strike(0, way)
		if hit != Fighter.Hit.NONE:
			gold.bounce()
			_impact(hit, rival, gold.thrower, 0, &"gold")
			return


# Pressing fire with nothing left: throw the gun, wind up a punch or just click.
func _empty_hands(dt: float) -> void:
	for sword: Sword in swords:
		sword.tick(dt)
	for body: Fighter in fighters:
		if body.hp <= 0:
			continue
		if body.undead:
			match body.stalk(dt):
				Fighter.Fist.WINDUP:
					event.emit(&"rear", body.id, -1, body.center(), 0)
				Fighter.Fist.PUNCH:
					event.emit(&"pounce", body.id, -1, body.center(), 0)
			continue
		if carrying(body):
			body.windup = 0.0
			continue
		if body.sword and body.sword.in_hand():
			body.calling = 0.0
			if body.other:
				body.other.tug = 0.0
			_handle(body, dt)
			continue
		if body.sword:
			_call_back(body, dt)
		var move := body.brawl(dt, controls.seats[body.id]) if rules.fists else Fighter.Fist.NONE
		match move:
			Fighter.Fist.WINDUP:
				event.emit(&"windup", body.id, -1, body.center(), 0)
			Fighter.Fist.THROW:
				Cast.toss(body, pulses)
				event.emit(&"throw", body.id, -1, body.center(), 0)
			Fighter.Fist.PUNCH:
				if arena.lies:
					body.turn_to(Slopes.punch(body, fighters))
				event.emit(&"punch", body.id, -1, body.center(), 0)
			_:
				if body.dry and body.windup <= 0.0 and not body.sword:
					event.emit(&"empty", body.id, -1, body.center(), 0)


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
			event.emit(&"slash", body.id, -1, body.center(), body.sword.turn)
		Fighter.Blade.DRAW:
			event.emit(&"draw", body.id, -1, body.center(), 0)
		Fighter.Blade.THROW:
			_help_throw(body)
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
		var hops := rival.aloft()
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


# A stick is hard to aim with, so a throw that's nearly right gets there.
func _help_throw(body: Fighter) -> void:
	if rules.arc:
		body.sword.set_out(sets_out(body, body.swing, body.sword.wound))
		return
	if controls.seats[body.id].source < 0:
		return
	var best := THROW_HELP
	var way := Vector2.ZERO
	for rival: Fighter in fighters:
		if rival.hp <= 0 or rival.side == body.side or rival.entry > 0.0:
			continue
		var gap := Slopes.towards(body, rival)
		gap += rival.estimated_travel(gap.length() / body.sword.speed, Fighter.SPEED)
		var off := absf(body.swing.angle_to(gap))
		if off < best and arena.shot_cover(body.center(), gap, 2.0, true, false, body.hand_level()).fraction > 1:
			best = off
			way = gap
	if way:
		body.swing = way.normalized()
		body.sword.steer(body.swing)


## How their sword sets out in an arc if they throw it this way, wound up this far. The dots that show the way ask this too, so they
## bend to whoever it's going to get to.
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
		if body.hp <= 0 or not (body.slashing() or body.on_guard()):
			continue
		for sword: Sword in swords:
			if sword.hot and side_of(sword.by) != body.side and body.parries(sword) and _stronger(sword, body.sword) != sword:
				_parry(body, sword)
		if not body.slashing() or body.sword.age < Sword.LANDS:
			continue
		for rival: Fighter in fighters:
			if rival.hp > 0 and rival.side != body.side and not body.sword.has_cut(rival.id) and body.cuts(rival.center()):
				hits.append([body.sword, rival])
		var rock := body.carve()
		if rock.is_finite() and arena.dig(rock, body.sword.bite, Arena.Ground.YIELD, body.id):
			var rival := nearest_rival(body)
			if rival and arena.delta(body.center(), rival.center()).length() < PEACE:
				body.sword.dug = true
			else:
				body.sword.met = true
			event.emit(&"dig", body.id, -1, rock, roundi(body.sword.bite))
	for hit: Array in hits:
		var sword: Sword = hit[0]
		var rival: Fighter = hit[1]
		if _clears(rival, sword, &"slash") or rival.guards() or rival.entry > 0.0 or rival.protection > 0.0:
			cut(sword, rival, &"slash")
			continue
		sword.mark(rival.id)
		var kills := not only_disarms() or not rival.sword.in_hand()
		_touches.append([sword, rival, kills])
		freeze = rules.late_block / 60.0
		event.emit(&"touch", sword.by, rival.id, rival.center(), int(kills))
	_fly_swords(dt, true)
	_fetch()
	if job and job.sword:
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
		sword.meet()
		if not _slashes_back(rival, by):
			cut(sword, rival, &"slash")
			continue
		controls.seats[rival.id].queued &= ~Controls.ATTACK
		rival.turn_to(Slopes.towards(rival, by).normalized())
		rival.sword.slash()
		event.emit(&"slash", rival.id, -1, rival.center(), rival.sword.turn)
		if by.id < rival.id:
			_lock(by, rival)
		else:
			_lock(rival, by)
	if not timed:
		_check_survivors()
	freeze = maxf(0.0, freeze - rules.late_block / 60.0)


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
			if not one.fends(other.center()) or not other.fends(one.center()) or not (one.slashing() or other.slashing()):
				continue
			if maxf(one.sword.age if one.slashing() else 0.0, other.sword.age if other.slashing() else 0.0) < Sword.LANDS:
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
	one.sword.guard = 0.0
	other.sword.guard = 0.0
	one.lock_blades(-away)
	other.lock_blades(away)
	event.emit(&"clash", one.id, other.id, arena.wrap_point(one.center() + apart * 0.5), 1)


func _parry(body: Fighter, sword: Sword) -> void:
	body.sword.meet()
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
	if not rival.aloft():
		return false
	var by := fighters[players.find(sword.by)]
	return means != &"slash" or rival.prey != by.id or rival.rising > 0.0 or not by.wards(rival)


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
	if only_disarms() and rival.hp > 0 and rival.sword.in_hand():
		if _holds_on(sword, rival, by, means):
			return Fighter.Hit.CLONK
		return _disarm(sword, rival, by, means, way)
	var hit := rival.strike(0, way)
	_impact(hit, rival, by if by.side != rival.side else null, 0, means)
	if hit == Fighter.Hit.KO:
		freeze = CUT_FREEZE
		if rules.spent and means == &"slash":
			sword.spend(rules.spent / 60.0)
		elif rules.spent and means == &"sword" and sword.hot and not sword.called:
			sword.drop(sword.pos, sword.velocity * 0.15)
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
	var middle := rival.center()
	var high := rival.height
	if body.sword:
		if blow.boots:
			_tread(body, rival)
		elif knock_down(rival, body, body.swing, &"punch") != Fighter.Hit.NONE:
			body.landed_on(rival.id)
		return
	var loot := 1 if blow.boots else clampi(rival.ammo, 1, 2)
	var hit := rival.strike(0, Vector2(0, body.down) if blow.boots else body.swing)
	if hit == Fighter.Hit.NONE:
		return
	body.landed_on(rival.id)
	if blow.boots and hit != Fighter.Hit.ABSORB:
		event.emit(&"stomp", body.id, rival.id, arena.wrap_point(middle - Vector2(0, Fighter.HALF_HEIGHT * rival.down)), 0)
		if body.hp > 0:
			body.perch(middle, high)
	_impact(hit, rival, body, 0, &"stomp" if blow.boots else &"punch")
	loot = mini(loot, body.capacity - body.ammo)
	if hit == Fighter.Hit.KO and body.hp > 0 and loot > 0:
		body.ammo += loot
		body.refill_flash = 0.24
		event.emit(&"loot", body.id, rival.id, body.center(), loot)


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
		var hit := rival.strike(0, way)
		if hit == Fighter.Hit.KO and not body.tow:
			event.emit(&"stomp", body.id, rival.id, arena.wrap_point(head), 0)
		_impact(hit, rival, body, 0, &"ram" if body.tow else &"stomp")
		if hit == Fighter.Hit.KO:
			freeze = CUT_FREEZE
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
			event.emit(&"hit", source, target.id, target.center(), power)
		Fighter.Hit.KO:
			target.ko_how = way
			if timed:
				target.return_in = out_for
			if attacker and mode == Mode.SLAYER:
				scores[attacker.side] += 1
				map_kos[attacker.side] += 1
				if pairs:
					target.ko_by = source
			event.emit(&"ko", source, target.id, target.center(), power)
			if target.sword and target.sword.golden:
				_lose_sword(target, attacker, target.impact)
				_let_go(target)
			# Their sword goes with them, unless it's still on its way to somebody else.
			for sword: Sword in [target.sword, target.other]:
				if sword and (not sword.hot or sword.called):
					swords.erase(sword)
			if rules.revive and pairs and not timed and not target.rescued and elapsed < walls_from and teammate(target):
				fallen[target.id] = Fallen.new(target.center())
			if rules.avenge and attacker and pairs and not timed and elapsed < walls_from:
				_cutters.append(source)
			if rules.heir and perks and pairs and not timed and teammate(target):
				teammate(target).heir = true
				perks.outfit(teammate(target))
			if rules.zombies and arena.night and not timed:
				_bury(target, source)
			elif rules.hop_home:
				_pop(target, source)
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
			var hit := body.strike(0, Vector2.UP * body.down)
			if hit != Fighter.Hit.NONE:
				_spiked |= 1 << body.id
				_impact(hit, body, null, 0, &"spikes")
			break


# Falling rock knocks out whoever has their head in the way, or in a sword fight only squashes them. Whoever is on top just
# comes down too.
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
			if rules.swords:
				if knock_down(body, digger, Vector2(0, way), &"rock") != Fighter.Hit.NONE:
					piece.struck |= 1 << body.id
					# It comes down round them and has a hole in the shape of them.
					piece.dig(body.center(), 20.0, Arena.Ground.YIELD)
				continue
			var hit := body.strike(0, Vector2(0, way))
			if hit == Fighter.Hit.NONE:
				continue
			piece.struck |= 1 << body.id
			_impact(hit, body, digger, 0, &"rock")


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
			var hit := body.strike(0, Vector2(stone.way, 0))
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
	if rules.swords and walls_from == SHRINK and elapsed < SHRINK - WATCH \
			and fighters.any(func(body: Fighter) -> bool: return body.hp <= 0):
		walls_from = maxf(elapsed + WATCH, TOO_SOON)
		_next_surge = walls_from
	if elapsed >= countdown and elapsed - dt < countdown:
		event.emit(&"warning", -1, -1, Vector2.ZERO, 0)
	if rules.swords and not arena.lies and elapsed >= walls_from - LAST_WAY_ROUND:
		arena.paths().close(maxf(edge, 1.0))
	if elapsed < walls_from:
		return
	if elapsed - dt < walls_from:
		if rules.swords:
			event.emit(&"sudden", -1, -1, Vector2.ZERO, 0)
		arena.pull_in()
	var before := edge
	edge = _walls_at(elapsed)
	if rules.swords:
		edge = minf(edge, maxf(arena.width * 0.5 - RING, _walls_at(elapsed - STAND_OFF)))
		_call_swords()
		_throw_back(dt)
	closing = edge > before
	arena.close_in(edge)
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
		if body.hp > 0 and (body.cornered >= SURGE_PERIOD if rules.swords and elapsed < blackout else behind):
			caught.append(body)
	if rules.swords:
		var middle := arena.width * 0.5
		caught.sort_custom(func(one: Fighter, other: Fighter) -> bool:
			return absf(one.pos.x - middle) > absf(other.pos.x - middle))
	for body: Fighter in caught:
		if rules.swords and _survivor() != UNDECIDED:
			return
		var hit := body.strike(0, Vector2.UP, elapsed >= blackout)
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


# The side that has won the round, -1 for nobody, or UNDECIDED. A side is beaten once nobody of theirs is up. A zombie
# counts, and so does a hand that has come up, because a bite can still turn the round. It's over all the same when nobody
# is left to bite.
func _survivor() -> int:
	var survivor := -1
	var rivals := false
	var breathing := false
	for body: Fighter in fighters:
		if body.hp <= 0 and (not body.grave or body.grave.out <= 0.0):
			continue
		rivals = rivals or (survivor >= 0 and body.side != survivor)
		breathing = breathing or (body.hp > 0 and not body.undead)
		survivor = body.side
	if not rivals:
		return survivor
	return UNDECIDED if breathing else -1


# During the break it stays with whoever has it.
func _use_remote(dt: float) -> void:
	if phase == Phase.PLAY:
		_pass_remote()
	if remote.holder < 0:
		return
	remote.held += dt
	if remote.held >= Remote.REFLEX and controls.seats[remote.holder].pressed & Controls.DODGE:
		remote.swap()
		event.emit(&"pick", remote.holder, -1, Vector2.ZERO, remote.pick)


# It goes to whoever has been out longest, but to a computer only if no player is out.
func _pass_remote() -> void:
	var fresh: Array[Fighter] = []
	for body: Fighter in fighters:
		if body.hp > 0:
			remote.out.erase(body.id)
		elif body.id not in remote.out:
			fresh.append(body)
	fresh.sort_custom(_picks_before)
	for body: Fighter in fresh:
		remote.out.append(body.id)
	var holder := -1
	for id: int in remote.out:
		if controls.seats[id].source != Controls.CPU:
			holder = id
			break
	if holder < 0 and remote.out:
		holder = remote.out[0]
	if holder == remote.holder:
		return
	remote.holder = holder
	remote.held = 0.0
	remote.pressed = false
	if holder >= 0:
		event.emit(&"remote", holder, -1, Vector2.ZERO, remote.pick)


# Whoever is out can back one of the others. A computer goes by who has most shots left. While there's a hand to bring up
# or a head to steer, that needs the same keys.
func _take_bets(dt: float) -> void:
	var up: Array[Fighter] = []
	var out: Array[Fighter] = []
	for body: Fighter in fighters:
		if body.hp > 0 or (body.grave and body.grave.out > 0.0):
			up.append(body)
		elif not body.grave and not body.head:
			out.append(body)
	bets.follow(up, arena)
	for body: Fighter in out:
		if bets.row.is_empty():
			return
		var best: Fighter
		for i: int in up.size():
			var other := up[posmod(arena.map_seed + body.id + i, up.size())]
			if not best or other.ammo > best.ammo:
				best = other
		if bets.take(body.id, controls.seats[body.id], best.id, dt):
			var pick := bets.backed[body.id]
			event.emit(&"bet", body.id, pick, fighters[players.find(pick)].center(), bets.way_to(pick))


# Out on the same tick, the side that's behind goes first.
func _picks_before(one: Fighter, other: Fighter) -> bool:
	if scores[one.side] != scores[other.side]:
		return scores[one.side] < scores[other.side]
	return posmod(one.id + map, 4) < posmod(other.id + map, 4)


func _over() -> bool:
	return (to_win and scores.max() >= to_win) or (mode != Mode.LAST and map >= map_limit)


func _end_map(side: int) -> void:
	round_winner = side
	if by_map and side >= 0:
		scores[side] += 1
	phase = Phase.RESULT
	clock = 0.0
	if freeze > 0.0:
		freeze = LAST_FREEZE
	# Lifts stop, still pointing the way they were going.
	for panel: Arena.Platform in arena.platforms:
		panel.last_y = lerpf(panel.pos.y, panel.last_y, 0.001)
		panel.shift_x = 0.0
	for body: Fighter in fighters:
		body.windup = 0.0
		body.drawn = 0.0
		if body.sword and body.sword.in_hand():
			body.sword.go(Sword.State.HAND)
			body.sword.light()
		if controls.seats[body.id].source == Controls.CPU:
			controls.seats[body.id].release()
	# A beam that's burning burns out.
	for pair: BroFu in bros:
		if pair.beam <= 0.0:
			pair.lower(fighters)
	if remote and _over():
		remote = null
	if remote:
		# Whoever went down last thing still gets time to choose.
		_pass_remote()
		if remote.holder >= 0 and controls.seats[remote.holder].source != Controls.CPU:
			intermission = maxf(INTERMISSION, Remote.LEAST - remote.held)
	event.emit(&"result", side, -1, Vector2.ZERO, map)
	if perks and not _over():
		perks.console(side)
	if bets and not _over():
		for id: int in bets.backed:
			if side_of(bets.backed[id]) == side:
				_paid.append(id)
				event.emit(&"paid", id, bets.backed[id], Vector2.ZERO, 1)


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
