extends SceneTree

# Swing: every map has a far side, and the fight carries on from one side to the other.

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Head = preload("res://game/head.gd")
const Paths = preload("res://game/paths.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")

const STEP := 1.0 / 60
const SWING := Rules.World.SWING
const NORMAL := Rules.World.NORMAL
# In ticks: how long a turn takes, and how soon after a map opens somebody can take its first prize.
const TURN := 42
const TO_PRIZE := 148

var _failed := false


func _initialize() -> void:
	_check_growing()
	_check_handover()
	_check_landing()
	_check_freeze()
	_check_timing()
	_check_jobs()
	_check_closing()
	_check_cpus()
	_check_leaks()
	quit(int(_failed))


# The far side grows a bite at a time while people fight. It's ready for the first prize, and it
# comes out as if it were done in one go.
func _check_growing() -> void:
	var slowest := 0
	var level := 0
	for key: int in 24:
		var rules := _rules(key % 2 == 0, true)
		var players := 2 + key % 3
		var arena := Arena.new(key, players, rules)
		var ticks := 0
		while not arena.far and ticks < 1000:
			arena.work()
			ticks += 1
		slowest = maxi(slowest, ticks)
		var side := arena.far
		if not side:
			_fail("Seed %d: the far side never finishes growing" % key)
			return
		if _layout(side) != _layout(Arena.new(key, players, rules).other_side()):
			_fail("Seed %d: the far side depends on how it's grown" % key)
		level += int(absf(side.heart.y - arena.heart.y) <= 32)
		var fresh := Paths.new(side.ground, side.platforms)
		if side._paths.tough != fresh.tough or side._paths.height != fresh.height or side._paths.holds != fresh.holds:
			_fail("Seed %d: the far side's paths don't match its rock" % key)
		if side.reach != fresh.field(fresh.node_at(side.heart - Vector2(0, Paths.STEP))):
			_fail("Seed %d: the far side's ways to the middle don't match its rock" % key)
	print("Far sides: grown in up to %d ticks, %d of 24 middles level with the near one" % [slowest, level])
	if slowest > TO_PRIZE:
		_fail("A far side can still be growing when somebody takes the first prize")
	if level < 20:
		_fail("Too few far sides have their middle level with the near one")
	var still := _rules(true)
	still.worlds = (1 << (SWING - 1)) - 1
	var calm := Arena.new(3, 4, still)
	for tick: int in 200:
		calm.work()
	if calm.far or calm._survey:
		_fail("A map that never turns grows a far side")


func _layout(side: Arena.Slice) -> Array:
	var spots: Array[Vector2] = side.spawns + side.reserve_spawns + side._crate_shelter
	for list: Array in [side.platforms, side.circuit, side.caches]:
		for thing: Variant in list:
			spots.append(thing.pos)
	return [side.ground.cells, side.ground.back, side.heart, side.reach, spots]


# Each side keeps everything fixed to it, holes and all, however often the rock turns.
func _check_handover() -> void:
	var arena: Arena
	for key: int in 60:
		arena = Arena.new(key, 4, _rules(true))
		if arena.lift and arena.doors:
			break
	if not arena.lift or not arena.doors:
		_fail("No map with a lift and doors to turn")
		return
	arena.other_side()
	var here := _fixtures(arena)
	var there := _fixtures(arena.far)
	for i: int in 4:
		var back := i % 2 == 1
		arena.spikes_in = 0.1
		arena.set_world(NORMAL if back else SWING)
		arena.turn = null
		var near := _fixtures(arena)
		var far := _fixtures(arena.far)
		for j: int in Arena.FIXTURES.size():
			if not is_same(near[j], here[j] if back else there[j]) or not is_same(far[j], there[j] if back else here[j]):
				_fail("Turn %d mixed up the two sides' %s" % [i + 1, Arena.FIXTURES[j]])
		if arena.spikes_in <= Arena.SPIKE_WARNING:
			_fail("Spikes can come out without a warning after a turn")


func _fixtures(side: Object) -> Array:
	return Arena.FIXTURES.map(func(field: StringName) -> Variant: return side.get(field))


# Wherever people are when the rock turns, they end up clear of it with a way out.
func _check_landing() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var people := 0
	var moved := 0
	var bored := 0
	var shut := 0
	for key: int in 10:
		var game := _match(key, _rules(key % 2 == 0), 4)
		var arena := game.arena
		# The last one is down to a loose head.
		game.fighters[3].hp = 0
		game.fighters[3].head = Head.new(arena.heart, Vector2.RIGHT, 1.0, arena)
		for i: int in 8:
			var paths := arena.paths()
			for body: Fighter in game.fighters:
				var node := dice.randi_range(0, paths.tough.size() - 1)
				while paths.tough[node]:
					node = dice.randi_range(0, paths.tough.size() - 1)
				_left_of(body).center_on(paths.point(node))
				body.ground = null
			_swing(game)
			if not arena.turn:
				_fail("Seed %d: the rock didn't turn" % key)
				return
			for j: int in 4:
				moved += int(arena.turn.aside[j] != Vector2.ZERO)
				bored += int(arena.turn.bored[j])
			_ticks(game, TURN - 6)
			var spots := _middles(game)
			for tick: int in 8:
				if arena.turn:
					_tick(game)
			if arena.turn:
				_fail("Seed %d: still turning after %d ticks" % [key, TURN + 2])
				return
			if _middles(game) != spots:
				_fail("Seed %d: people are still being moved at the very end of a turn" % key)
			paths = arena.paths()
			var home := paths.field(paths.node_at(arena.heart - Vector2(0, Paths.STEP)))
			for body: Fighter in game.fighters:
				people += 1
				shut += int(home[paths.node_at(_left_of(body).center())] >= Paths.NONE)
				if arena.ground.hits(_left_of(body).box()):
					_fail("Seed %d: P%d is inside the rock at %s after turn %d" % [key, body.id + 1, _left_of(body).center(), i + 1])
					return
	print("Landings: %d people, %d moved aside, %d given a hole, %d shut in" % [people, moved, bored, shut])
	if shut * 50 > people:
		_fail("Too many people have to dig their way out after a turn")


# Whatever is left of a fighter: their loose head, or all of them.
func _left_of(body: Fighter) -> Variant:
	return body.head if body.head else body


func _middles(game: Series) -> Array:
	return game.fighters.map(func(body: Fighter) -> Vector2: return _left_of(body).center())


# While the rock turns nothing else happens, and only a press near the end still counts.
func _check_freeze() -> void:
	for when: int in [20, TURN - 4]:
		var game := _match(4, _rules(true), 2)
		var dashes := []
		game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"dash":
				dashes.append(actor)
		)
		var body := game.fighters[0]
		body.velocity = Vector2(120, -40)
		body.cooldown = 0.5
		game.pulses.append(Cast.Pulse.new(body, game.arena.heart - Vector2(0, 60), Vector2.RIGHT))
		_swing(game)
		var before := _clocks(game)
		for tick: int in TURN:
			game.controls.seats[0].button(Controls.DODGE, tick == when)
			_tick(game)
			if game.arena.turn and _clocks(game) != before:
				_fail("Something still ran %d ticks into a turn" % (tick + 1))
				return
		_ticks(game, 2)
		if dashes != ([0] if when > 20 else []):
			_fail("A dash pressed %d ticks into a turn gave %s" % [when + 1, dashes])


func _clocks(game: Series) -> Array:
	var clocks := [game.elapsed, game.arena.world_left]
	for pulse: Cast.Pulse in game.pulses:
		clocks.append_array([pulse.pos, pulse.age])
	for body: Fighter in game.fighters:
		clocks.append_array([body.velocity, body.cooldown])
	return clocks


# A second's warning each way. The rock turns the way whoever took the prize is facing, then back.
func _check_timing() -> void:
	const DUE := [
		[0, &"omen", 0, SWING], [60, &"world", 0, SWING], [102, &"turned", -1, SWING],
		[282, &"omen", -1, NORMAL], [342, &"world", -1, NORMAL], [384, &"turned", -1, NORMAL],
	]
	for facing: int in [-1, 1]:
		var game := _match(6, _rules(true, true), 2)
		var arena := game.arena
		var taker := Fighter.new(0, 0, arena.pickups[0].pos, arena)
		taker.facing = facing
		game.fighters[0] = taker
		arena.pickups[0].cooldown = STEP
		var clock := [0]
		var told := []
		game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, data: int) -> void:
			if kind in [&"omen", &"world", &"turned"]:
				told.append([clock[0], kind, actor, data])
		)
		_tick(game)
		if not arena.far:
			_fail("The far side has to be there as soon as the warning is")
		var ways := []
		var turning := false
		for tick: int in 460:
			clock[0] = tick + 1
			_tick(game)
			if arena.turn and not turning:
				ways.append(arena.turn.way)
			turning = arena.turn != null
		var right := told.size() == DUE.size()
		for i: int in mini(told.size(), DUE.size()):
			right = right and absi(told[i][0] - DUE[i][0]) <= 1 and told[i].slice(1) == DUE[i].slice(1)
		if not right:
			_fail("Expected %s, got %s" % [DUE, told])
		if ways != [facing, -facing]:
			_fail("Taken facing %d, the prize turned the rock %s" % [facing, ways])


# Gates, desks and gold are where people can use them on either side.
func _check_jobs() -> void:
	for mode: Series.Mode in [Series.Mode.DESK, Series.Mode.RUN, Series.Mode.PAY]:
		for key: int in 6:
			var game := _match(key, _rules(key % 2 == 0), 2, mode)
			var arena := game.arena
			var job := game.job
			if mode == Series.Mode.PAY:
				job.cash = arena.circuit[key].pos - Vector2(0, 24)
				_swing(game)
				if not arena.in_reach(job.cash):
					_fail("Seed %d: a turn left the gold out of reach at %s" % [key, job.cash])
				continue
			_swing(game)
			for i: int in 6:
				job._index = i
				var stop := job.target
				arena.dig(stop + Vector2(0, 8), 30)
				if not Fighter.new(0, 0, stop, arena).ground:
					_fail("Seed %d, %s: people can shoot away stop %d on the far side" % [key, Series.MODE_NAMES[mode], i + 1])


# Once the edges are closing in, the far side's crates wait in the middle too.
func _check_closing() -> void:
	for grown: bool in [false, true]:
		var arena := Arena.new(9, 4, _rules(true))
		if grown:
			arena.other_side()
		arena.pull_in()
		var side := arena.other_side()
		for i: int in side.caches.size():
			if side.caches[i].pos != side._crate_shelter[i]:
				_fail("The far side's crate %d stayed out at %s (grown first: %s)" % [i + 1, side.caches[i].pos, grown])


# CPUs get going again on the new side, and a match that turns still plays out the same every time.
func _check_cpus() -> void:
	var turns := 0
	var watched := 0
	var idle := 0
	var ends := {}
	for key: int in [0, 1, 2, 0]:
		var game := _match(key, _rules(key % 2 == 0, true), 4, Series.Mode.SLAYER, true)
		var minds: Array[Cpu] = []
		for id: int in 4:
			minds.append(Cpu.new(key, id))
		# Where everyone was when the last turn ended, until they've left.
		var spots := {}
		var since := 0
		for tick: int in 1700:
			for i: int in 4:
				if game.fighters[i].hp > 0:
					minds[i].drive(STEP, game, game.fighters[i], game.controls.seats[i])
			var turning := game.arena.turn != null
			_tick(game)
			since += 1
			if turning and not game.arena.turn:
				turns += 1
				since = 0
				spots.clear()
				for body: Fighter in game.fighters:
					if body.hp > 0:
						spots[body] = body.center()
				watched += spots.size()
			for body: Fighter in spots.keys():
				if body.hp <= 0 or game.arena.delta(spots[body], body.center()).length() > 60:
					spots.erase(body)
			if since == 90:
				idle += spots.size()
				spots.clear()
		var end := [_middles(game), game.scores]
		if ends.get_or_add(key, end) != end:
			_fail("Seed %d didn't play out the same way twice" % key)
	print("CPUs: %d turns, %d of %d still where they landed after 1.5 s" % [turns, idle, watched])
	if turns < 8:
		_fail("CPUs hardly ever take the prize that turns the rock")
	if idle * 4 > watched:
		_fail("CPUs stand about after a turn")


# A match that has turned goes when nobody needs it any more, and so does a far side half grown.
func _check_leaks() -> void:
	var held := _leave()
	for thing: String in held:
		if held[thing].get_ref():
			_fail("The %s outlives its match" % thing)


func _leave() -> Dictionary:
	var arena := Arena.new(11, 4, _rules(true, true))
	for tick: int in 5:
		arena.work()
	var game := _match(5, _rules(true), 2, Series.Mode.RUN)
	_swing(game)
	_ticks(game, TURN + 2)
	return {
		"half-grown side": weakref(arena._survey),
		"match": weakref(game),
		"arena": weakref(game.arena),
		"far side": weakref(game.arena.far),
		"near side": weakref(game.arena._near),
		"job": weakref(game.job),
	}


func _rules(wide: bool, swing := false) -> Rules:
	var rules := Rules.new()
	rules.wide = wide
	if swing:
		rules.worlds = 1 << (SWING - 1)
		rules.first = Rules.First.WORLD
		rules.duration = 4
	return rules


func _match(key: int, rules: Rules, players: int, mode := Series.Mode.LAST, cpus := false) -> Series:
	var controls := Controls.new()
	for id: int in players:
		controls.seats[id].assign(Controls.CPU if cpus else id)
	var game := Series.new(controls, key, mode, rules)
	game.phase = Series.Phase.PLAY
	return game


# Start the next turn: out as if for a prize, back because its time is up.
func _swing(game: Series) -> void:
	if game.arena.world == SWING:
		game.arena.world_left = STEP * 0.5
		_tick(game)
	else:
		game._change_world(SWING, game.fighters[0])


func _ticks(game: Series, count: int) -> void:
	for tick: int in count:
		_tick(game)


func _tick(game: Series) -> void:
	game.step(STEP)
	game.controls.end_tick()


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
