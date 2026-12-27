extends SceneTree

# Swing and Roll: every map has other sides, and the fight carries on from one to another. Whoever takes the prize for it
# turns the rock, and about once a round it turns by itself.

const Arena = preload("res://game/arena.gd")
const Blueprint = preload("res://game/blueprint.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Framing = preload("res://game/framing.gd")
const Ground = preload("res://game/ground.gd")
const Head = preload("res://game/head.gd")
const Landing = preload("res://game/landing.gd")
const Paths = preload("res://game/paths.gd")
const Pinata = preload("res://game/pinata.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")

const STEP := 1.0 / 60
const SWING := Rules.World.SWING
const ROLL := Rules.World.ROLL
const TILT := Rules.World.TILT
const NORMAL := Rules.World.NORMAL
# In ticks: how long a turn takes, how soon after a map opens somebody can take its first prize, and how long people
# wait at the least before a map starts.
const TURN := 42
const TO_PRIZE := 148
const WAIT := 44

var _failed := false


func _initialize() -> void:
	for effect: Rules.World in [SWING, ROLL]:
		_check_growing(effect)
		_check_handover(effect)
		_check_landing(effect)
		_check_blueprint(effect)
		_check_marks(effect)
		_check_freeze(effect)
		_check_timing(effect)
		_check_jobs(effect)
		_check_closing(effect)
		_check_cpus(effect)
	_check_holes()
	_check_both()
	_check_order()
	_check_camera()
	_check_leaks()
	_check_restless(Series.Mode.LAST)
	_check_restless(Series.Mode.DESK)
	_check_patience()
	_check_put_away()
	_check_along()
	_check_switched_off()
	_check_cut_short()
	_check_plans()
	_check_falls()
	_check_cpus(NORMAL)
	quit(int(_failed))


# The far side grows a bite at a time while people fight. It's ready for the first prize, and it
# comes out as if it were done in one go.
func _check_growing(effect: Rules.World) -> void:
	var slowest := 0
	var level := 0
	for key: int in 24:
		var rules := _rules(key % 2 == 0, effect)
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
		if _layout(side) != _layout(Arena.new(key, players, rules).other_side(effect)):
			_fail("Seed %d: the far side depends on how it's grown" % key)
		if effect == ROLL:
			var same := _alike(arena.ground, side.ground)
			if same < 0.9:
				_fail("Seed %d: only %d%% of the rock is still the same once it's tipped over" % [key, same * 100])
		level += int(absf(side.heart.y - arena.heart.y) <= 32)
		var fresh := Paths.new(side.ground, side.platforms)
		if side._paths.tough != fresh.tough or side._paths.height != fresh.height or side._paths.holds != fresh.holds:
			_fail("Seed %d: the far side's paths don't match its rock" % key)
		if side.reach != fresh.field(fresh.node_at(side.heart - Vector2(0, Paths.STEP))):
			_fail("Seed %d: the far side's ways to the middle don't match its rock" % key)
	print("%s: grown in up to %d ticks, %d of 24 middles level with the near one" % [Rules.WORLD_NAMES[effect], slowest, level])
	if slowest > TO_PRIZE:
		_fail("A far side can still be growing when somebody takes the first prize")
	if effect == ROLL:
		return
	if level < 20:
		_fail("Too few far sides have their middle level with the near one")
	var still := _rules(true)
	still.worlds = (1 << (SWING - 1)) - 1
	var calm := Arena.new(3, 4, still)
	for tick: int in 200:
		calm.work()
	if calm.far or calm._surveys:
		_fail("A map that never turns grows a far side")


# The share of the square in the middle that's the same as it was before it was tipped over.
func _alike(level: Ground, tipped: Ground) -> float:
	var same := 0
	for row: int in level.rows:
		for column: int in level.rows:
			var there := Vector2i(level.rows - 1 - row, column) if tipped.tipped > 0 else Vector2i(row, level.rows - 1 - column)
			same += int(bool(level.value(level.wing + column, row)) == bool(tipped.value(level.wing + there.x, there.y)))
	return float(same) / (level.rows * level.rows)


func _layout(side: Arena.Slice) -> Array:
	var spots: Array[Vector2] = side.spawns + side.reserve_spawns + side._crate_shelter
	for list: Array in [side.platforms, side.circuit, side.caches]:
		for thing: Variant in list:
			spots.append(thing.pos)
	return [side.ground.cells, side.ground.back, side.heart, side.reach, spots]


# Each side keeps everything fixed to it, holes and all, however often the rock turns. No map has both a lift and doors, so
# that takes two.
func _check_handover(effect: Rules.World) -> void:
	for toy: StringName in [&"lift", &"doors"]:
		var arena: Arena
		for key: int in 60:
			arena = Arena.new(key, 4, _rules(true))
			if arena.get(toy):
				break
		if not arena.get(toy):
			_fail("No %s on 60 maps" % toy)
			return
		arena.other_side(effect)
		var here := _fixtures(arena)
		var there := _fixtures(arena.far)
		for i: int in 4:
			var back := i % 2 == 1
			arena.spikes_in = 0.1
			arena.set_world(NORMAL if back else effect)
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
func _check_landing(effect: Rules.World) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var people := 0
	var moved := 0
	var holes := 0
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
			_turn(game, effect)
			if not arena.turn:
				_fail("Seed %d: the rock didn't turn" % key)
				return
			for j: int in 4:
				moved += int(arena.turn.aside[j] != Vector2.ZERO)
			holes += arena.turn.holes.size()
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
	print("%s: %d people landed, %d moved aside, %d holes made, %d shut in" % [Rules.WORLD_NAMES[effect], people, moved, holes, shut])
	if shut * 50 > people:
		_fail("Too many people have to dig their way out after a turn")


# What's drawn a second ahead is what comes: the ledges carry people, and somebody who does nothing
# comes down on their mark.
func _check_blueprint(effect: Rules.World) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var marks := 0
	var ledges := 0
	for key: int in 10:
		# Nothing that moves by itself, throws people about or knocks them out before they're down.
		var rules := _rules(key % 2 == 0)
		for part: StringName in [&"spikes", &"pods", &"lifts", &"glass", &"doors", &"rockfall"]:
			rules.set(part, false)
		var game := _match(key, rules, 4)
		var arena := game.arena
		var preview := Blueprint.new()
		for i: int in 6:
			var there := i % 2 == 0
			var paths := arena.paths()
			for body: Fighter in game.fighters:
				var node := dice.randi_range(0, paths.tough.size() - 1)
				while paths.tough[node]:
					node = dice.randi_range(0, paths.tough.size() - 1)
				body.center_on(paths.point(node))
				body.velocity = Vector2.ZERO
				body.ground = null
			if there:
				arena.other_side(effect)
				game.coming = effect
				game.coming_in = STEP
				game._bringer = game.fighters[0]
			else:
				arena.world_left = STEP
			var round_trip := ceili(float(arena.ground.rows) / Blueprint.ROWS)
			for tick: int in round_trip:
				preview.tick(STEP, game)
			var middles := []
			for j: int in 4:
				middles.append(Blueprint.middle(preview._side, game, j))
			_tick(game)
			if not arena.turn:
				_fail("Seed %d: the rock didn't turn" % key)
				return
			var turn := arena.turn
			# Holes for people who'd be stuck are dug just now, so it has to read everything again.
			for tick: int in round_trip:
				preview.tick(STEP, game)
			var feet := []
			for j: int in 4:
				var spot := turn.hung[j] + turn.aside[j]
				# A hole for somebody close by can make room for this one too.
				var beside := range(4).any(func(k: int) -> bool:
					return not middles[k].is_finite() and arena.delta(turn.hung[k], spot).length() < 130)
				if not beside and middles[j].is_finite() and not middles[j].is_equal_approx(spot):
					_fail("Seed %d: P%d is put at %s, not at %s" % [key, j + 1, spot, middles[j]])
				var fall := Blueprint.drop(preview._side, arena, spot)
				feet.append(spot + Vector2(0, Fighter.HALF_HEIGHT + fall) if is_finite(fall) else Vector2.INF)
			for row: int in arena.ground.rows:
				var ends := preview._ledges[row]
				for j: int in range(0, ends.size(), 2):
					ledges += 1
					var stand := arena.ground.corner(ends[j], row) + Vector2(Ground.CELL, 0)
					if Fighter.new(0, 0, stand, arena).ground == null:
						_fail("Seed %d: nobody can stand on the ledge at %s" % [key, stand])
						return
			_ticks(game, TURN + 2)
			var landed := [false, false, false, false]
			for tick: int in 150:
				_tick(game)
				for j: int in 4:
					var body := game.fighters[j]
					if landed[j] or not body.ground or not feet[j].is_finite():
						continue
					landed[j] = true
					marks += 1
					var miss := arena.delta(feet[j], body.pos)
					if miss.length() > 2:
						_fail("Seed %d: P%d comes down %s from their mark at %s" % [key, j + 1, miss, feet[j]])
	print("%s: %d ledges, %d marks" % [Rules.WORLD_NAMES[effect], ledges, marks])
	if marks < 200:
		_fail("Too few people came down on a mark")


# In the sword game each person sees where they'll be, and nobody else gets a mark. Whoever does nothing comes down right on
# theirs, and then it goes.
func _check_marks(effect: Rules.World) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var landed := 0
	for key: int in 12:
		var rules := _rules(key % 2 == 0)
		rules.swords = true
		for part: StringName in [&"spikes", &"pods", &"lifts", &"glass", &"doors", &"rockfall"]:
			rules.set(part, false)
		var game := _match(key, rules, 4)
		var arena := game.arena
		for id: int in [1, 3]:
			game.controls.seats[id].assign(Controls.CPU)
		var paths := arena.paths()
		for body: Fighter in game.fighters:
			var node := dice.randi_range(0, paths.tough.size() - 1)
			while paths.tough[node]:
				node = dice.randi_range(0, paths.tough.size() - 1)
			body.center_on(paths.point(node))
			body.ground = null
		arena.other_side(effect)
		game.coming = effect
		game.coming_in = Series.HEADS_UP
		var preview := Landing.new()
		var down := {}
		for tick: int in 60 + TURN + 45:
			_tick(game)
			preview.tick(STEP, game)
			var there := preview.marks.keys()
			there.sort()
			if tick in [20, 60 + TURN / 2] and there != [0, 2]:
				_fail("Seed %d: %d ticks after the warning the marks are those of %s" % [key, tick, there])
				return
			for body: Fighter in game.fighters:
				if tick < 60 + TURN or not body.ground or body.id in down or body.id not in preview.marks:
					continue
				down[body.id] = true
				landed += 1
				var mark: Landing.Mark = preview.marks[body.id]
				if mark.lands and arena.delta(mark.at, body.pos).length() > 3.0:
					_fail("Seed %d: P%d comes down at %s, and their mark is at %s" % [key, body.id + 1, body.pos, mark.at])
		for tick: int in 60:
			_tick(game)
			preview.tick(STEP, game)
		if preview.marks:
			_fail("Seed %d: a second later there are still marks: %s" % [key, preview.marks.keys()])
	print("%s: %d people came down on their mark" % [Rules.WORLD_NAMES[effect], landed])
	if landed < 12:
		_fail("Too few people came down on their mark")


# Whatever is left of a fighter: their loose head, or all of them.
func _left_of(body: Fighter) -> Variant:
	return body.head if body.head else body


func _middles(game: Series) -> Array:
	return game.fighters.map(func(body: Fighter) -> Vector2: return _left_of(body).center())


# While the rock turns nothing else happens, and only a press near the end still counts.
func _check_freeze(effect: Rules.World) -> void:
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
		_turn(game, effect)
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


# A second's warning each way. The rock swings the way whoever took the prize is facing, then back.
# It only ever rolls the way it grew. Meanwhile the canyon doesn't turn by itself as well.
func _check_timing(effect: Rules.World) -> void:
	var due := [
		[0, &"omen", 0, effect], [60, &"world", 0, effect], [102, &"turned", -1, effect],
		[282, &"omen", -1, NORMAL], [342, &"world", -1, NORMAL], [384, &"turned", -1, NORMAL],
	]
	for facing: int in [-1, 1]:
		var rules := _rules(true, effect)
		rules.pinata = false
		rules.restless = facing > 0
		var game := _match(6, rules, 2)
		var arena := game.arena
		var taker := Fighter.new(0, 0, arena.pickups[0].pos, arena)
		taker.facing = facing
		taker.ammo = 0
		game.fighters[0] = taker
		arena.pickups[0].cooldown = STEP
		var clock := [0]
		var told := []
		game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, data: int) -> void:
			if kind in [&"omen", &"world", &"turned"]:
				told.append([clock[0], kind, actor, data])
		)
		_tick(game)
		if taker.ammo != rules.ammo:
			_fail("Whoever takes a prize that turns the rock has all their shots back, not %d" % taker.ammo)
		if not arena.far:
			_fail("The far side has to be there as soon as the warning is")
		var out := arena.far.ground.tipped if effect == ROLL else facing
		if arena.way != out:
			_fail("Taken facing %d, the prize says the rock turns %d" % [facing, arena.way])
		var ways := []
		var turning := false
		for tick: int in 460:
			clock[0] = tick + 1
			_tick(game)
			if arena.turn and not turning:
				ways.append(arena.turn.way)
				if arena.turn.kind != effect:
					_fail("Turn %d is a %s" % [ways.size(), Rules.WORLD_NAMES[arena.turn.kind]])
			turning = arena.turn != null
		var right := told.size() == due.size()
		for i: int in mini(told.size(), due.size()):
			right = right and absi(told[i][0] - due[i][0]) <= 1 and told[i].slice(1) == due[i].slice(1)
		if not right:
			_fail("Expected %s, got %s" % [due, told])
		if ways != [out, -out]:
			_fail("Taken facing %d, the prize turned the rock %s" % [facing, ways])


# Gates, desks and gold are where people can use them on either side.
func _check_jobs(effect: Rules.World) -> void:
	for mode: Series.Mode in [Series.Mode.DESK, Series.Mode.RUN, Series.Mode.PAY]:
		for key: int in 6:
			var game := _match(key, _rules(key % 2 == 0), 2, mode)
			var arena := game.arena
			var job := game.job
			if mode == Series.Mode.PAY:
				job.cash = arena.circuit[key].pos - Vector2(0, 24)
				_turn(game, effect)
				if not arena.in_reach(job.cash):
					_fail("Seed %d: a turn left the gold out of reach at %s" % [key, job.cash])
				continue
			_turn(game, effect)
			for i: int in 6:
				job._index = i
				var stop := job.target
				arena.dig(stop + Vector2(0, 8), 30)
				if not Fighter.new(0, 0, stop, arena).ground:
					_fail("Seed %d, %s: people can shoot away stop %d on the far side" % [key, Series.MODE_NAMES[mode], i + 1])


# Once the edges are closing in, the far side's crates wait in the middle too.
func _check_closing(effect: Rules.World) -> void:
	for grown: bool in [false, true]:
		var arena := Arena.new(9, 4, _rules(true))
		if grown:
			arena.other_side(effect)
		arena.pull_in()
		var side := arena.other_side(effect)
		for i: int in side.caches.size():
			if side.caches[i].pos != side._crate_shelter[i]:
				_fail("The far side's crate %d stayed out at %s (grown first: %s)" % [i + 1, side.caches[i].pos, grown])


# CPUs get going again on the new side, and a match that turns still plays out the same every time. Without an effect
# to bring, the rock turns by itself.
func _check_cpus(effect: Rules.World) -> void:
	var turns := 0
	var watched := 0
	var idle := 0
	var ends := {}
	# By itself it turns about once a round, so that takes more of them.
	var ticks := 1700 if effect else 3400
	for key: int in [0, 1, 2, 0]:
		var rules := _rules(key % 2 == 0, effect)
		rules.restless = not effect
		var game := _match(key, rules, 4, Series.Mode.SLAYER, true)
		var minds: Array[Cpu] = []
		for id: int in 4:
			minds.append(Cpu.new(key, id))
		# Where everyone was when the last turn ended, until they've left.
		var spots := {}
		var since := 0
		for tick: int in ticks:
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
	print("%s: CPUs turned it %d times, %d of %d still where they landed after 1.5 s" % [Rules.WORLD_NAMES[effect] if effect else "ANY", turns, idle, watched])
	if turns < 8:
		_fail("The rock hardly ever turns while CPUs play")
	if idle * 4 > watched:
		_fail("CPUs stand about after a turn")


# Tipped over it's still the same rock, so a hole in one side goes through the other as well: one
# from before that grew, one from while it did, one from after, and one from the tipped side. The
# view rounds off the holes on the list, so each has to be on it.
func _check_holes() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var open := 0
	var made := 0
	var listed := 0
	var through := 0
	for key: int in 8:
		# No prize brings the tipped side here, so it's up to us when it grows.
		var arena := Arena.new(key, 4, _rules(key % 2 == 0, SWING))
		for effect: Rules.World in [ROLL, NORMAL]:
			var dug: Array[Vector2] = []
			for i: int in 30:
				var spot := Vector2(dice.randf_range(0, arena.width), dice.randf_range(Arena.TOP, arena.bottom))
				if arena.dig(spot, 32) and absf(spot.x - arena.width * 0.5) < arena.height * 0.5 - Ground.CELL:
					dug.append(spot)
				for tick: int in 10:
					arena.work()
					if i >= 10 and not arena._sides.has(ROLL):
						arena._explore(ROLL)
			arena.set_world(effect)
			var turn := arena.turn
			arena.turn = null
			var holes := arena.ground.holes
			for spot: Vector2 in dug:
				var off := spot - turn.pivot
				var there := turn.pivot + Vector2(-off.y, off.x) * turn.way
				# Rough floors get smoothed as that side grows, so what's under the middle may be back.
				for near: Vector2 in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, -8)]:
					var value := arena.ground.at(there + near)
					if value not in [Ground.AIR, Ground.BEDROCK]:
						_fail("Seed %d: a hole at %s didn't go through to %s after the turn to %s" % [key, spot, there, Rules.WORLD_NAMES[effect]])
						return
					open += int(value == Ground.AIR)
					made += 1
				through += 1
				listed += int(holes.any(func(hole: Ground.Hole) -> bool: return hole.at.distance_to(there) < 0.1))
	print("Holes: %d of %d places dug on one side are open on the other, %d of %d on its list" % [open, made, listed, through])
	if open < made * 0.9:
		_fail("Too much bedrock turns up where there was a hole")
	# The odd one comes out where there was no rock left to dig.
	if listed < through * 0.9:
		_fail("The view can't round off holes it doesn't know about")


# One map can do both. Each time, the side that's next is the one on show for the next turn.
func _check_both() -> void:
	var rules := _rules(true, SWING)
	rules.worlds |= 1 << (ROLL - 1)
	rules.forms = 0
	rules.shield = false
	var arena := Arena.new(2, 4, rules)
	var prize := arena.pickups[0]
	for i: int in 4:
		for tick: int in 300:
			arena.work()
		var effect := prize.world
		if arena.far != arena._sides.get(effect):
			_fail("Prize %d brings %s, but another side is next" % [i + 1, Rules.WORLD_NAMES[effect]])
			return
		var next := arena.other_side(effect)
		prize.take()
		for tick: int in 60:
			arena.work()
		if arena.far != next:
			_fail("The side to turn to changed during the warning before turn %d" % (i + 1))
		arena.set_world(effect)
		if bool(arena.ground.tipped) != (effect == ROLL) or arena.turn.kind != effect:
			_fail("Prize %d brought %s, but turned to the wrong side" % [i + 1, Rules.WORLD_NAMES[effect]])
		arena.turn = null
		for tick: int in 60:
			arena.work()
		if arena.far != arena._sides[NORMAL]:
			_fail("After turn %d the way back isn't next" % (i + 1))
		arena.set_world(NORMAL)
		arena.turn = null


# With every world in play, every other one turns the rock, and all of them get their turn.
func _check_order() -> void:
	for key: int in 12:
		var rules := Rules.new()
		rules.forms = 0
		var prize := Arena.new(key, 2, rules).pickups[0]
		var seen := {}
		for i: int in 10:
			var before := prize.world
			seen[before] = true
			prize.take()
			if Rules.turns(prize.world) == Rules.turns(before):
				_fail("Seed %d: %s follows %s" % [key, Rules.WORLD_NAMES[prize.world], Rules.WORLD_NAMES[before]])
				return
		if seen.size() != Rules.WORLD_NAMES.size() - 1:
			_fail("Seed %d: ten prizes bring only %d different worlds" % [key, seen.size()])


# The rock tips over about the middle of the map, so by then the camera has glided there.
func _check_camera() -> void:
	for where: float in [0.02, 0.3, 0.55, 0.97]:
		var rules := _rules(true, ROLL)
		rules.dynamic_camera = true
		var game := _match(6, rules, 2)
		var arena := game.arena
		for i: int in 2:
			game.fighters[i].center_on(Vector2(arena.width * where, Arena.TOP + 60 + i * 80))
		game._framing = Framing.new(arena, game.fighters)
		arena.other_side(ROLL)
		game.coming = ROLL
		game.coming_in = 1.0
		game._bringer = game.fighters[0]
		var scale := arena.view.get_scale().x
		var middle := arena.view.affine_inverse() * Vector2(Arena.SCREEN.x * 0.5, 0)
		var fastest := 0.0
		for tick: int in 90:
			_tick(game)
			var now := arena.view.affine_inverse() * Vector2(Arena.SCREEN.x * 0.5, 0)
			fastest = maxf(fastest, absf(now.x - middle.x) * scale / STEP)
			middle = now
			if arena.turn and absf(fposmod(middle.x, arena.width) - arena.width * 0.5) > 0.01:
				_fail("With the fight at %.2f, the rock tips over while the camera is still at %.1f" % [where, middle.x])
				return
		if not arena.turn:
			_fail("The rock never tipped over")
		if fastest > 1000:
			_fail("With the fight at %.2f, the camera races to the middle at %d px/s" % [where, fastest])


# A match that has turned goes when nobody needs it any more, and so does a far side half grown.
func _check_leaks() -> void:
	var held := _leave()
	for thing: String in held:
		if held[thing].get_ref():
			_fail("The %s outlives its match" % thing)


func _leave() -> Dictionary:
	var arena := Arena.new(11, 4, _rules(true, SWING))
	var tipped := Arena.new(11, 4, _rules(true, ROLL))
	for tick: int in 5:
		arena.work()
		tipped.work()
	var game := _match(5, _rules(true), 2, Series.Mode.RUN)
	_turn(game, SWING)
	_ticks(game, TURN + 2)
	return {
		"half-grown side": weakref(arena._surveys[SWING]),
		"half-tipped side": weakref(tipped._surveys[ROLL]),
		"match": weakref(game),
		"arena": weakref(game.arena),
		"far side": weakref(game.arena.far),
		"near side": weakref(game.arena._near),
		"job": weakref(game.job),
	}


# With nobody taking anything, the canyon turns by itself once: inside its window, with a full second's warning, to a side
# that has grown by then. It stays like that until the map is over.
func _check_restless(mode: Series.Mode) -> void:
	var timed := mode == Series.Mode.DESK
	var window := Arena.FIRST_TIMED_STIR if timed else Arena.FIRST_STIR
	var kinds := {}
	for key: int in 24:
		var rules := _rules(key % 2 == 0)
		rules.restless = true
		# A sword fight never has a prize for the canyon to go by.
		rules.swords = key % 5 == 4
		var game := _match(key, rules, 2 + key % 3, mode)
		var arena := game.arena
		for tick: int in WAIT:
			arena.work()
		var told := _heard(game, rules.seconds if timed else game.walls_from)
		var kind: int = told[0][3] if told else NORMAL
		var story := told.map(func(part: Array) -> Array: return part.slice(1, 4))
		if story != [[&"omen", -1, kind], [&"world", -1, kind], [&"turned", -1, kind]] or arena.world != kind or arena.world_left != INF:
			_fail("Seed %d: left alone, the canyon should turn once and stay like that, but %s" % [key, told])
			continue
		kinds[kind] = true
		# The match clock stops for a turn.
		if (told[0][0] < window.x - 2 * STEP or told[0][0] > window.y + 2 * STEP
				or absf(told[1][0] - told[0][0] - Series.HEADS_UP) > 2 * STEP or told[2][0] - told[1][0] > 2 * STEP):
			_fail("Seed %d: left alone, the canyon did this: %s" % [key, told])
		if kind == ROLL and told[0][4] != arena._sides[ROLL].ground.tipped:
			_fail("Seed %d: the canyon says it rolls the way it didn't grow" % key)
		if not told[0][5]:
			_fail("Seed %d: the side the canyon turns to was still growing when it said so" % key)
	if kinds.size() != Arena.STIRS.size() or kinds.has(NORMAL):
		_fail("Left alone, the canyon only makes these turns: %s" % [kinds.keys()])


# Play on until this far into the map, and list what the match says about its world: when, what, who brought it, which,
# the way the rock goes, and whether that side had grown by then. A round that's over goes on until the next map opens.
func _heard(game: Series, until: float) -> Array:
	var told := []
	var now := [0.0, []]
	var here := game.arena
	var listen := func(kind: StringName, actor: int, _b: int, _p: Vector2, data: int) -> void:
		if kind in [&"omen", &"world", &"turned"]:
			told.append([now[0], kind, actor, data, here.way, data in now[1]])
	game.event.connect(listen)
	while game.arena == here and game.elapsed < until and game.phase != Series.Phase.DONE:
		now[0] = game.elapsed
		now[1] = here._sides.keys()
		if here.relief and here.relief.done:
			now[1].append(TILT)
		_tick(game)
	game.event.disconnect(listen)
	return told


# It holds back until the other side has grown, a while for whoever has begun on the prize, and for as long as it takes
# while that's in the air.
func _check_patience() -> void:
	var rules := _rules(true)
	rules.restless = true
	var twin := _match(6, rules, 2).arena
	var growing := 0.0
	while not twin._sides.has(twin._stir):
		twin.work()
		growing += STEP
	var early := _match(6, rules, 2)
	early.arena._stir_in = 0.0
	while not early.coming and early.phase == Series.Phase.PLAY:
		_tick(early)
	if growing < 0.5 or absf(early.elapsed - growing) > 2 * STEP:
		_fail("The other side takes %.2f s to grow, and the canyon waited %.2f s for it" % [growing, early.elapsed])
	for hits: int in Pinata.BANDS + 1:
		var game := _match(6, rules, 2)
		_grow(game.arena)
		while not game.pinata.hanging():
			_tick(game)
		for i: int in hits:
			game._whack(game.fighters[0], Vector2.RIGHT)
		game.arena._stir_in = 0.0
		var start := game.elapsed
		while not game.coming and game.phase == Series.Phase.PLAY:
			_tick(game)
		var due: float = Pinata.LIFE if hits == Pinata.BANDS else Arena.PATIENCE if hits else 0.0
		if absf(game.elapsed - start - due) > 0.1:
			_fail("After %d hits on the prize the canyon waited %.2f s, not %.2f" % [hits, game.elapsed - start, due])


# Nobody gets the prize during that second, not even if it was about to ring with them right there. After that it rings for
# whoever stands in the middle, again and again, and none of them turns the canyon any more. Only where a prize has turned
# it does the canyon's clock run again, once the rock is back.
func _check_put_away() -> void:
	var rules := _rules(true, SWING)
	rules.restless = true
	rules.pinata = false
	var game := _match(6, rules, 2)
	var pad := game.arena.pickups[0]
	var takers := []
	game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind == &"pickup":
			takers.append([game.elapsed, actor]))
	_grow(game.arena)
	pad.cooldown = STEP
	game.arena._stir_in = 0.0
	var told := []
	for until: float in [1.5, 5.0, 9.0]:
		# Whatever has happened to them, somebody's standing there again.
		game.fighters[0] = Fighter.new(0, 0, pad.pos, game.arena)
		told.append_array(_heard(game, until))
	if told.map(func(news: Array) -> int: return news[2]) != [-1, -1, -1]:
		_fail("With somebody at the prize while the canyon turns by itself: %s" % [told])
	if takers.size() != 2 or takers.any(func(news: Array) -> bool: return news[1] != 0) or absf(takers[0][0] - told[1][0] - Arena.PRIZE_PREVIEW) > 0.05:
		_fail("In a canyon that has turned for good, somebody in the middle should get one prize after another, but %s" % [takers])
	var other := _match(6, rules, 2)
	_turn(other, SWING)
	var due := [other.arena._stir_in]
	_ticks(other, TURN + 2)
	_turn(other, SWING)
	due.append(other.arena._stir_in)
	if due[0] != INF or due[1] < Arena.NEXT_STIR.x or due[1] > Arena.NEXT_STIR.y:
		_fail("During a turn somebody brought and after it, the canyon's own is this far off: %s" % [due])


# Any other prize comes along to the middle of the other side, with the hits it has had, and stays there. The next one waits
# in the same place, and it's never another turn.
func _check_along() -> void:
	var rules := _rules(true)
	rules.restless = true
	rules.first = Rules.First.SUIT
	var game := _match(6, rules, 2)
	var arena := game.arena
	var pad := arena.pickups[0]
	_grow(arena)
	while not game.pinata.hanging():
		_tick(game)
	game._whack(game.fighters[0], Vector2.RIGHT)
	arena._stir_in = -Arena.PATIENCE
	_tick(game)
	if not game.coming or _bands(game) != 2 or game.pinata.hanging():
		_fail("The prize has to keep its hits while the canyon warns, and take no more")
	_ticks(game, 60 + TURN)
	# The edges are on their way. It's in the middle already.
	arena.pull_in()
	for ready: bool in [false, true]:
		_tick(game)
		if arena.special() != pad or pad.pos.distance_to(arena.heart) > 2 or _bands(game) != 2 or game.pinata.hanging() != ready:
			_fail("On the other side the prize is at %s with %d bands, and it should be ready: %s" % [pad.pos, _bands(game), ready])
			return
		_ticks(game, int(Arena.PRIZE_PREVIEW / STEP))
	for i: int in 2:
		game._whack(game.fighters[0], Vector2.RIGHT)
	game.fighters[1] = Fighter.new(1, 1, pad.pos, arena)
	game.pinata.pos = game.fighters[1].center()
	game.pinata.velocity = Vector2.ZERO
	_ticks(game, 15)
	if _bands(game) != 3 or game.pinata.hanging() or arena.special() != pad or pad.pos.distance_to(arena.heart) > 2 or pad.world:
		_fail("Somebody has the prize that came along. The next is at %s with %d bands, and changes the world to %d" % [pad.pos, _bands(game), pad.world])


# How many hits the prize still takes, or -1 while there's none up.
func _bands(game: Series) -> int:
	return game.pinata.bands if game.pinata else -1


# Without the rule only people turn the rock, and nothing else about the match changes. With only one of the two turns
# left on it's always that one, and with neither there's none.
func _check_switched_off() -> void:
	var played := []
	for restless: bool in [false, true]:
		var rules := _rules(true)
		rules.restless = restless
		var game := _match(3, rules, 4, Series.Mode.SLAYER, true)
		var minds := range(4).map(func(id: int) -> Cpu: return Cpu.new(3, id))
		var told := []
		game.event.connect(func(kind: StringName, actor: int, target: int, at: Vector2, data: int) -> void:
			told.append([kind, actor, target, at, data])
		)
		for tick: int in 1700:
			if restless:
				# This one has a clock, but it has stopped.
				game.arena._stir_in = INF
			for i: int in 4:
				if game.fighters[i].hp > 0:
					minds[i].drive(STEP, game, game.fighters[i], game.controls.seats[i])
			_tick(game)
		played.append(told)
	if played[0] != played[1]:
		_fail("Switching off the canyon's own turns changes more than that")
	for worlds: int in [0, 1 << (ROLL - 1)]:
		for key: int in 6:
			var rules := _rules(true)
			rules.restless = true
			rules.worlds = worlds
			var told := _heard(_match(key, rules, 2), Arena.FIRST_STIR.y + 0.1)
			if told.is_empty() != (worlds == 0) or (told and told[0][3] != ROLL):
				_fail("With %d as the worlds left on, the canyon did this by itself: %s" % [worlds, told])


# A round that's decided during the warning leaves the rock as it is, and the next map starts afresh.
func _check_cut_short() -> void:
	var rules := _rules(true)
	rules.restless = true
	var game := _match(6, rules, 2)
	_grow(game.arena)
	game.arena._stir_in = 0.0
	_ticks(game, 30)
	var said := game.coming
	game.fighters[1].hp = 0
	var told := _heard(game, INF)
	var due := game.arena._stir_in
	if not said or told or game.coming or due < Arena.FIRST_STIR.x or due > Arena.FIRST_STIR.y:
		_fail("Warned of %d as the round ended, then %s, and the next map turns in %.2f s" % [said, told, due])


# In a sword fight it falls onto its back on one of the first two maps, and lies there from the start on one of the next
# two, and so on. Guns and jobs never have that. The setting can rule it out or have nothing else, and with a fourth value
# it falls on every map.
func _check_plans() -> void:
	var stand := Series.Plan.STAND
	var fall := Series.Plan.FALL
	var lie := Series.Plan.LIE
	var firsts := {}
	for key: int in 12:
		var game := _match(key, _tilting(), 2)
		var plans: Array[int] = [game._plan]
		while plans.size() < 8:
			game._plan = stand # It has done what it had to do here
			plans.append(game._next_plan())
		for start: int in [0, 4]:
			var early := plans.slice(start, start + 2)
			var late := plans.slice(start + 2, start + 4)
			if early.count(fall) != 1 or late.count(lie) != 1 or early.count(stand) + late.count(stand) != 2:
				_fail("Match %d: over eight maps the canyon does %s" % [key, plans])
		firsts[plans.find(fall)] = true
	if firsts.size() != 2:
		_fail("The canyon always falls over on the same map of a match")
	for case: Array in [[Rules.Tilt.NEVER, true, Series.Mode.LAST, stand], [Rules.Tilt.SOMETIMES, false, Series.Mode.LAST, stand],
			[Rules.Tilt.SOMETIMES, true, Series.Mode.DESK, stand], [Rules.Tilt.ALWAYS, true, Series.Mode.LAST, lie],
			[Rules.Tilt.FALLS, true, Series.Mode.LAST, fall], [Rules.Tilt.FALLS, true, Series.Mode.DESK, stand]]:
		for key: int in 4:
			var rules := _tilting()
			rules.tilt = case[0]
			rules.swords = case[1]
			var game := _match(key, rules, 3, case[2])
			if game._plan != case[3] or game.arena.lies != (case[3] == lie):
				_fail("With tilt %d, swords %s and mode %d the first map is a %d" % [case[0], case[1], case[2], game._plan])
			game._plan = stand
			if game._next_plan() != case[3]:
				_fail("With tilt %d, swords %s and mode %d the second map isn't like the first" % [case[0], case[1], case[2]])


# It warns of a fall a few seconds in, or right after the first one goes down, once it knows how high everything will be.
# There it lies until the round is over, however long that takes. If the round is over sooner, it falls on the next map.
# In a duel it comes sooner.
func _check_falls() -> void:
	var out := 0.5
	var seen := 0
	var duels := 0
	for key: int in 24:
		var duel := key % 3 == 0
		var game := _match(key, _tilting(key % 4 < 2), 2 if duel else 4)
		if game._plan != Series.Plan.FALL:
			continue
		seen += 1
		duels += int(duel)
		var window := Arena.DUEL_FALL if duel else Arena.FIRST_FALL
		if seen % 2 and not duel:
			_ticks(game, roundi(out / STEP))
			game.fighters[3].hp = 0
			window = Vector2.ONE * (out + Arena.AFTERSHOCK)
		var told := _heard(game, game.countdown)
		game.elapsed = 2.0
		told.append_array(_heard(game, game.countdown))
		var arena := game.arena
		var story := told.map(func(part: Array) -> Array: return part.slice(1, 4))
		if story != [[&"omen", -1, TILT], [&"world", -1, TILT], [&"turned", -1, TILT]] or not arena.lies or arena.world_left != INF:
			_fail("Seed %d: it should fall over and stay like that, but %s" % [key, told])
			continue
		if game._plan != Series.Plan.STAND:
			_fail("Seed %d: it has fallen over, and is still going to" % key)
		if told[0][0] < window.x - 2 * STEP or told[0][0] > window.y + 2 * STEP or not told[0][5]:
			_fail("Seed %d: warned of the fall after %.2f s, not %s, with the heights done: %s" % [key, told[0][0], window, told[0][5]])
		if absf(told[1][0] - told[0][0] - Series.HEADS_UP) > 2 * STEP:
			_fail("Seed %d: it falls %.2f s after the warning" % [key, told[1][0] - told[0][0]])
	if seen < 6 or not duels:
		_fail("Only %d of 24 matches begin with a map it falls over on, and %d of those are duels" % [seen, duels])
	for warned: bool in [false, true]:
		var key := 0
		var game := _match(key, _tilting(), 2)
		while game._plan != Series.Plan.FALL:
			key += 1
			game = _match(key, _tilting(), 2)
		if warned:
			game.arena._stir_in = 0.0
		_ticks(game, 30)
		var said := game.coming
		game.fighters[1].hp = 0
		var told := _heard(game, INF)
		if (said == TILT) != warned or told or game.map != 2 or game._plan != Series.Plan.FALL or game.arena._stir != TILT or game.coming:
			_fail("Warned of %d as the round ended, then %s, and on map %d the plan is %d" % [said, told, game.map, game._plan])


# A sword fight in which the canyon falls over now and then, as it comes.
func _tilting(wide := false) -> Rules:
	var rules := _rules(wide)
	rules.swords = true
	rules.restless = true
	rules.tilt = Rules.Tilt.SOMETIMES
	return rules


# With an effect, that's the only one there is, and the first prize brings it.
func _rules(wide: bool, effect := NORMAL) -> Rules:
	var rules := Rules.new()
	rules.wide = wide
	rules.restless = false
	rules.tilt = Rules.Tilt.NEVER
	if effect:
		rules.worlds = 1 << (effect - 1)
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


# Let the side that comes round next finish growing.
func _grow(arena: Arena) -> void:
	arena.work()
	while arena.growing:
		arena.work()


# Start the next turn: out as if for a prize, back because its time is up.
func _turn(game: Series, effect: Rules.World) -> void:
	if game.arena.world == effect:
		game.arena.world_left = STEP * 0.5
		_tick(game)
	else:
		game._change_world(effect, game.fighters[0])


func _ticks(game: Series, count: int) -> void:
	for tick: int in count:
		_tick(game)


func _tick(game: Series) -> void:
	game.step(STEP)
	game.controls.end_tick()


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
