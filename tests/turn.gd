extends SceneTree

# Swing, Roll, the fall and the flip: every map has other sides, and the fight carries on from one to another. About once a
# round the canyon turns by itself. What the prizes do that turn it is in perks.gd.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Framing = preload("res://game/framing.gd")
const Ground = preload("res://game/ground.gd")
const Landing = preload("res://game/landing.gd")
const Paths = preload("res://game/paths.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")

const STEP := 1.0 / 60
const SWING := Rules.World.SWING
const ROLL := Rules.World.ROLL
const TILT := Rules.World.TILT
const FLIP := Rules.World.FLIP
const NORMAL := Rules.World.NORMAL
# In ticks: how long a turn takes and how long half a turn does, how soon after a map opens its first prize can be one that turns
# it, and how long people wait at the least before a map starts.
const TURN := 42
const HALF := 63
const TO_PRIZE := 150
const WAIT := 44

var _failed := false


func _initialize() -> void:
	for effect: Rules.World in [SWING, ROLL, FLIP]:
		_check_growing(effect)
		_check_handover(effect)
		_check_landing(effect)
		_check_marks(effect)
		_check_edges(effect)
		_check_freeze(effect)
		if effect != SWING:
			_check_holes(effect)
			_check_camera(effect)
	_check_edges(TILT)
	_check_both()
	_check_leaks()
	for flip: Rules.Flip in [Rules.Flip.UP, Rules.Flip.OVER]:
		Rules.upends = flip == Rules.Flip.OVER
		_check_restless(Series.Mode.LAST, flip)
		_check_restless(Series.Mode.SLAYER, flip)
		_check_cpus(flip)
	Rules.upends = true
	_check_restless(Series.Mode.LAST)
	_check_restless(Series.Mode.PAY)
	_check_patience()
	_check_switched_off()
	_check_cut_short()
	_check_owed()
	_check_plans()
	_check_falls()
	_check_cpus()
	quit(int(_failed))


# The far side grows a bite at a time while people fight. It's ready for the first prize that turns to it, and it
# comes out as if it were done in one go.
func _check_growing(effect: Rules.World) -> void:
	var slowest := 0
	var level := 0
	for key: int in 24:
		var rules := _rules(key % 2 == 0, effect)
		var players := 2 + key % 3
		var arena := Arena.new(key, players, rules)
		arena.expect(effect)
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
		if effect == FLIP and not _turned_round(arena, side):
			_fail("Seed %d: on its head it isn't the same canyon" % key)
		level += int(absf(side.heart.y - arena.heart.y) <= 32)
		var fresh := Paths.new(side.ground, side.platforms)
		if side._paths.tough != fresh.tough or side._paths.height != fresh.height or side._paths.holds != fresh.holds:
			_fail("Seed %d: the far side's paths don't match its rock" % key)
		if side.reach != fresh.field(fresh.node_at(side.heart - Vector2(0, Paths.STEP))):
			_fail("Seed %d: the far side's ways to the middle don't match its rock" % key)
	print("%s: grown in up to %d ticks, %d of 24 middles level with the near one" % [Rules.WORLD_NAMES[effect], slowest, level])
	if slowest > TO_PRIZE:
		_fail("A far side can still be growing when the first prize is due")
	if effect != SWING:
		return
	if level < 20:
		_fail("Too few far sides have their middle level with the near one")
	var still := _rules(true)
	still.restless = true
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


# Whether one side is exactly the other turned by half. The base rock lies across the seam, so it comes to lie where it was.
func _turned_round(arena: Arena, side: Arena.Slice) -> bool:
	var rock := arena.ground
	for row: int in rock.rows:
		for column: int in rock.columns:
			if rock.value(column, row) != side.ground.value(rock.columns - 1 - column, posmod(-2 - row, rock.rows)):
				return false
	return true


func _layout(side: Arena.Slice) -> Array:
	var spots: Array[Vector2] = side.spawns + side.reserve_spawns
	for list: Array in [side.platforms, side.circuit]:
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
		for i: int in 8:
			var paths := arena.paths()
			for body: Fighter in game.fighters:
				var node := dice.randi_range(0, paths.tough.size() - 1)
				while paths.tough[node]:
					node = dice.randi_range(0, paths.tough.size() - 1)
				body.center_on(paths.point(node))
				body.ground = null
			_turn(game, effect)
			if not arena.turn:
				_fail("Seed %d: the rock didn't turn" % key)
				return
			for j: int in 4:
				moved += int(arena.turn.aside[j] != Vector2.ZERO)
			holes += arena.turn.holes.size()
			_ticks(game, _long(effect) - 6)
			var spots := _middles(game)
			for tick: int in 8:
				if arena.turn:
					_tick(game)
			if arena.turn:
				_fail("Seed %d: still turning after %d ticks" % [key, _long(effect) + 2])
				return
			if _middles(game) != spots:
				_fail("Seed %d: people are still being moved at the very end of a turn" % key)
			paths = arena.paths()
			var home := paths.field(paths.node_at(arena.heart - Vector2(0, Paths.STEP)))
			for body: Fighter in game.fighters:
				people += 1
				shut += int(home[paths.node_at(body.center())] >= Paths.NONE)
				if arena.ground.hits(body.box()):
					_fail("Seed %d: P%d is inside the rock at %s after turn %d" % [key, body.id + 1, body.center(), i + 1])
					return
	print("%s: %d people landed, %d moved aside, %d holes made, %d shut in" % [Rules.WORLD_NAMES[effect], people, moved, holes, shut])
	if shut * 50 > people:
		_fail("Too many people have to dig their way out after a turn")


# Each person sees where they'll be, and nobody else gets a mark. Whoever does nothing comes down right on theirs, and then it
# goes.
func _check_marks(effect: Rules.World) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var landed := 0
	for key: int in 12:
		var rules := _rules(key % 2 == 0)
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
			# The round has to last.
			body.protection = 5.0
		arena.other_side(effect)
		game.coming = effect
		game.coming_in = Series.HEADS_UP
		var preview := Landing.new()
		var down := {}
		var over := 60 + _long(effect)
		for tick: int in over + 45:
			_tick(game)
			preview.tick(STEP, game)
			var there := preview.marks.keys()
			there.sort()
			if tick in [20, 60 + _long(effect) / 2] and there != [0, 2]:
				_fail("Seed %d: %d ticks after the warning the marks are those of %s" % [key, tick, there])
				return
			for body: Fighter in game.fighters:
				if tick < over or not body.ground or body.id in down or body.id not in preview.marks:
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


# Whoever hangs at an edge of the picture when it turns, there or back, comes in from there at once, so it doesn't cut them in two.
func _check_edges(effect: Rules.World) -> void:
	# How far they hang from the left edge and from the top, or INF for anywhere. That's where the right edge and the bottom are, too.
	var spots := [Vector2(1, INF), Vector2(-24, INF), Vector2(INF, 3), Vector2(INF, -12), Vector2(-6, 20)]
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	for key: int in 6:
		var rules := _rules(key % 2 == 0)
		# In the other turns the camera carries on as it likes.
		rules.dynamic_camera = effect == ROLL or effect == FLIP
		var game := _match(key, rules, 4)
		var arena := game.arena
		arena.other_side(effect)
		for back: bool in [false, true]:
			game.turn_over(game.fighters[0], effect)
			var waited := 0
			while not arena.turn and waited < 70:
				var shown := arena.view.affine_inverse() * arena.frame()
				for body: Fighter in game.fighters:
					if waited == 58:
						var spot: Vector2 = spots[(body.id + key) % spots.size()]
						var at := Vector2.ZERO
						for tries: int in 60:
							at.x = shown.position.x + (spot.x if is_finite(spot.x) else dice.randf_range(20, shown.size.x - 20))
							at.y = shown.position.y + (spot.y if is_finite(spot.y) else dice.randf_range(20, shown.size.y - 20))
							if arena.lies or not arena.ground.hits(Rect2(at - Vector2(6, 16), Vector2(12, 32))):
								break
						body.center_on(at)
						body.ground = null
						body.velocity = Vector2.ZERO
					body.protection = 5.0
				_tick(game)
				waited += 1
			if not arena.turn:
				_fail("Seed %d: the canyon didn't turn" % key)
				return
			for lifted: bool in [false, true] if effect == TILT and back else [false]:
				while arena.turn.progress * arena.turn.length < (Slopes.LIFT_OFF * Arena.FALL_TIME if lifted else Arena.COMES_IN):
					_tick(game)
				for body: Fighter in game.fighters:
					# High above the rock they show further up.
					var place := body.center() - Vector2(0, Relief.RISE * body.height * arena.leant if lifted else 0.0)
					if not arena.shows_whole(place) or not arena.frame().encloses(_figure(arena, place)):
						_fail("Seed %d: %s to %s, P%d hangs at %s in the picture and is cut in two" % [key, Rules.world_name(effect),
								Rules.world_name(arena.world), body.id + 1, arena.on_screen(place)])
			while arena.turn:
				_tick(game)
			_ticks(game, 5)


# The part of the picture that a bro covers who's 62 px tall and 48 wide. From above it's 70 px, and he stands on his middle.
func _figure(arena: Arena, place: Vector2) -> Rect2:
	var tall := lerpf(62.0, 70.0, arena.leant)
	var feet := place + Vector2(0, lerpf(16.0, 0.0, arena.leant))
	return Rect2(arena.on_screen(feet) - Vector2(24, tall) * arena.view.x.x, Vector2(48, tall) * arena.view.x.x)


# How many ticks this turn takes.
func _long(effect: Rules.World) -> int:
	return HALF if effect == FLIP else TURN


func _middles(game: Series) -> Array:
	return game.fighters.map(func(body: Fighter) -> Vector2: return body.center())


# While the rock turns nothing else happens, and only a press near the end still counts.
func _check_freeze(effect: Rules.World) -> void:
	for when: int in [20, _long(effect) - 4]:
		var game := _match(4, _rules(true), 2)
		var dashes := []
		game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"dash":
				dashes.append(actor)
		)
		var body := game.fighters[0]
		body.velocity = Vector2(120, -40)
		game.fighters[1].recharge = 0.5
		game.fighters[1].sword.rest = 0.25
		_turn(game, effect)
		var before := _clocks(game)
		for tick: int in _long(effect):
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
	for body: Fighter in game.fighters:
		clocks.append_array([body.velocity, body.recharge, body.sword.rest])
	return clocks


# Computers get going again on the new side, and a match that turns still plays out the same every time.
func _check_cpus(flip := Rules.Flip.OFF) -> void:
	var turns := 0
	var watched := 0
	var idle := 0
	var ends := {}
	for key: int in [0, 1, 2, 0]:
		var rules := _rules(key % 2 == 0)
		rules.restless = true
		rules.flip = flip
		var game := _match(key, rules, 4, Series.Mode.SLAYER, true)
		var minds: Array[Cpu] = []
		for id: int in 4:
			minds.append(Cpu.new(key, id))
		# Where everyone was when the last turn ended, until they've left.
		var spots := {}
		var since := 0
		for tick: int in 3400:
			for i: int in 4:
				if game.fighters[i].hp > 0:
					minds[i].drive(STEP, game, game.fighters[i], game.controls.seats[i])
			var turning := game.arena.turn != null or game.coming == FLIP
			_tick(game)
			since += 1
			if turning and not game.arena.turn and not game.coming:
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
		var end := [game.fighters.map(func(body: Fighter) -> Vector2: return body.center()), game.scores]
		if ends.get_or_add(key, end) != end:
			_fail("Seed %d didn't play out the same way twice" % key)
	print("%s: computers saw it turn %d times, %d of %d were still where they landed after 1.5 s" % [Rules.Flip.find_key(flip), turns, idle, watched])
	if turns < 6:
		_fail("The rock hardly ever turns while computers play")
	if idle * 4 > watched:
		_fail("Computers stand about after a turn")


# Tipped over it's still the same rock, so a hole in one side goes through the other as well: one
# from before that grew, one from while it did, one from after, and one from the tipped side. The
# view rounds off the holes on the list, so each has to be on it. The same goes for a canyon on its head, from end to end.
func _check_holes(kind: Rules.World) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var open := 0
	var made := 0
	var listed := 0
	var through := 0
	for key: int in 8:
		# No prize brings the tipped side here, so it's up to us when it grows.
		var arena := Arena.new(key, 4, _rules(key % 2 == 0, SWING))
		for effect: Rules.World in [kind, NORMAL]:
			var dug: Array[Vector2] = []
			for i: int in 30:
				var spot := Vector2(dice.randf_range(0, arena.width), dice.randf_range(Arena.TOP, arena.bottom))
				if arena.dig(spot, 32) and (kind == FLIP or absf(spot.x - arena.width * 0.5) < arena.height * 0.5 - Ground.CELL):
					dug.append(spot)
				for tick: int in 10:
					arena.work()
					if i >= 10 and not arena._sides.has(kind):
						arena._explore(kind)
			var here := arena.ground
			arena.set_world(effect)
			var turn := arena.turn
			arena.turn = null
			var holes := arena.ground.holes
			for spot: Vector2 in dug:
				var off := spot - turn.pivot
				var there := turn.pivot + (-off if kind == FLIP else Vector2(-off.y, off.x) * turn.way)
				# Rough floors get smoothed as that side grows, so what's under the middle may be back.
				for near: Vector2 in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, -8)]:
					if here.at(spot + (-near if kind == FLIP else Vector2(near.y, -near.x) * turn.way)) == Ground.BEDROCK:
						# What holds up a toy on this side didn't get dug, and on the other it's rock like any other.
						continue
					var value := arena.ground.at(there + near)
					if value not in [Ground.AIR, Ground.BEDROCK]:
						_fail("Seed %d: a hole at %s didn't go through to %s after the turn to %s" % [key, spot, there, Rules.WORLD_NAMES[effect]])
						return
					open += int(value == Ground.AIR)
					made += 1
				through += 1
				listed += int(holes.any(func(hole: Ground.Hole) -> bool: return hole.at.distance_to(there) < 0.1))
	print("%s: %d of %d places dug on one side are open on the other, %d of %d on its list" % [Rules.WORLD_NAMES[kind], open, made, listed, through])
	if open < made * 0.9:
		_fail("Too much bedrock turns up where there was a hole")
	# The odd one comes out where there was no rock left to dig.
	if listed < through * 0.9:
		_fail("The view can't round off holes it doesn't know about")


# One map can do both, one after the other. Each time, the side that's next is the one on show for the next turn.
func _check_both() -> void:
	var arena := Arena.new(2, 4, _rules(true))
	for effect: Rules.World in [SWING, ROLL, FLIP, SWING]:
		arena.expect(effect)
		_grow(arena)
		for there: bool in [true, false]:
			var next := arena._sides[effect if there else NORMAL]
			if arena.far != next:
				_fail("%s is due, but another side is next" % (Rules.WORLD_NAMES[effect] if there else "The way back"))
				return
			arena.set_world(effect if there else NORMAL, true)
			if arena.turn.kind != effect or arena.turn.to != next or bool(arena.ground.tipped) != (there and effect == ROLL):
				_fail("%s has turned the canyon to the wrong side" % Rules.WORLD_NAMES[effect])
			arena.turn = null
			_grow(arena)


# The rock tips over about the middle of the map, so by then the camera has glided there. Half a turn can go about the edge of the
# map as well, whichever is nearer.
func _check_camera(effect: Rules.World) -> void:
	for where: float in [0.02, 0.3, 0.55, 0.97]:
		var rules := _rules(true, effect)
		rules.dynamic_camera = true
		var game := _match(6, rules, 2)
		var arena := game.arena
		# Side by side, because whoever falls on somebody's head ends the round.
		for i: int in 2:
			game.fighters[i].center_on(Vector2(arena.width * where + i * 40, Arena.TOP + 60))
		game._framing = Framing.new(arena, game.fighters)
		arena.other_side(effect)
		game.coming = effect
		game.coming_in = 1.0
		game._bringer = game.fighters[0]
		var scale := arena.view.get_scale().x
		var middle := arena.view.affine_inverse() * Vector2(Arena.SCREEN.x * 0.5, 0)
		var start := middle.x
		var fastest := 0.0
		for tick: int in 90:
			_tick(game)
			var now := arena.view.affine_inverse() * Vector2(Arena.SCREEN.x * 0.5, 0)
			fastest = maxf(fastest, absf(now.x - middle.x) * scale / STEP)
			middle = now
			if arena.turn and absf(arena.delta(arena.turn.pivot, middle).x) > 0.01:
				_fail("With the fight at %.2f, the rock tips over while the camera is still at %.1f" % [where, middle.x])
				return
		if not arena.turn:
			_fail("The rock never tipped over")
		if fastest > 1000:
			_fail("With the fight at %.2f, the camera races to the middle at %d px/s" % [where, fastest])
		if effect == FLIP and absf(middle.x - start) > arena.width * 0.26:
			_fail("With the fight at %.2f, the camera goes %d px for half a turn" % [where, middle.x - start])


# A match that has turned goes when nobody needs it any more, and so does a far side half grown.
func _check_leaks() -> void:
	var held := _leave()
	for thing: String in held:
		if held[thing].get_ref():
			_fail("The %s outlives its match" % thing)


func _leave() -> Dictionary:
	var arena := Arena.new(11, 4, _rules(true, SWING))
	var tipped := Arena.new(11, 4, _rules(true, ROLL))
	arena.expect(SWING)
	tipped.expect(ROLL)
	for tick: int in 5:
		arena.work()
		tipped.work()
	var game := _match(5, _rules(true), 2, Series.Mode.PAY)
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
# that has grown by then. It stays like that until the map is over. While a flip is being tried out, that's all it ever does. If
# everybody falls up the rock stays put, so that one needs no other side.
func _check_restless(mode: Series.Mode, flip := Rules.Flip.OFF) -> void:
	var timed := mode != Series.Mode.LAST
	var window := Arena.FIRST_TIMED_STIR if timed else Arena.FIRST_STIR
	var kinds := {}
	for key: int in 24:
		var rules := _rules(key % 2 == 0)
		rules.restless = true
		rules.flip = flip
		var game := _match(key, rules, 2 + key % 3, mode)
		var arena := game.arena
		for tick: int in WAIT:
			arena.work()
		var told := _heard(game, rules.seconds if timed else game.walls_from)
		var kind: int = told[0][3] if told else NORMAL
		var story := told.map(func(part: Array) -> Array: return part.slice(1, 4))
		var wanted := [[&"omen", -1, kind], [&"world", -1, kind], [&"turned", -1, kind]].slice(0, 2 if flip == Rules.Flip.UP else 3)
		if story != wanted or arena.world != kind or arena.world_left != INF:
			_fail("Seed %d: left alone, the canyon should turn once and stay like that, but %s" % [key, told])
			continue
		if arena.down != (-1.0 if flip == Rules.Flip.UP else 1.0) or bool(arena.ground.upended) != (kind == FLIP and flip != Rules.Flip.UP):
			_fail("Seed %d: with flip %d, down is %d and the canyon on its head: %s" % [key, flip, arena.down, arena.ground.upended])
		kinds[kind] = true
		# The match clock stops for a turn.
		if (told[0][0] < window.x - 2 * STEP or told[0][0] > window.y + 2 * STEP
				or absf(told[1][0] - told[0][0] - Series.HEADS_UP) > 2 * STEP or told[-1][0] - told[1][0] > 2 * STEP):
			_fail("Seed %d: left alone, the canyon did this: %s" % [key, told])
		if kind == ROLL and told[0][4] != arena._sides[ROLL].ground.tipped:
			_fail("Seed %d: the canyon says it rolls the way it didn't grow" % key)
		if not told[0][5] and flip != Rules.Flip.UP:
			_fail("Seed %d: the side the canyon turns to was still growing when it said so" % key)
	if not kinds.has(FLIP) or kinds.size() != (1 if flip else Arena.STIRS.size()) or kinds.has(NORMAL):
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


# It holds back until the other side has grown.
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


# Without the rule only people turn the rock, and nothing else about the match changes. With only one of the turns left on it's
# always that one, and with none of them it doesn't turn at all.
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


# Where somebody had taken a prize for that turn, the next round begins with it, the same way round: the warning comes before GO and
# the turn right after it. However short the rounds are it comes once, and never before that side has grown.
func _check_owed() -> void:
	var latest := 0.0
	var late := 0
	for effect: Rules.World in [SWING, ROLL, FLIP, TILT]:
		for key: int in 6:
			var players := 2 + key % 3
			var game := _match(key, _rules(key % 2 == 0), players)
			game.turn_over(game.fighters[0], effect)
			var way := game.arena.way
			_ticks(game, 30)
			for short: int in 1 + key / 3:
				while game.phase != Series.Phase.PLAY:
					_tick(game)
				# Whoever took it needn't be the one who's still up.
				if _end_round(game, (players - 1) * (key % 2)).any(func(part: Array) -> bool: return part[1] == &"world"):
					_fail("Seed %d: the canyon turns to %d after the round" % [key, effect])
			var told := _heard(game, 2.0)
			if _story(told) != [[&"omen", 0, effect], [&"world", 0, effect], [&"turned", -1, effect]]:
				_fail("Seed %d: a turn to %d is owed, but %s" % [key, effect, told])
				continue
			if told[0][4] != (game.arena.ground.tipped if effect == ROLL else way):
				_fail("Seed %d: the card for %d said way %d, and now %s" % [key, effect, way, told])
			var at: float = told[1][0]
			latest = maxf(latest, at)
			late += int(at > Series.OWED_AFTER + 2 * STEP)
			if (effect != ROLL and told[0][0] > 0.0) or at < Series.OWED_AFTER - 2 * STEP or at > 1.2 or not told[1][5]:
				_fail("Seed %d: the turn to %d that's owed comes like this: %s" % [key, effect, told])
			# That's settled now, and a turn back that comes too late is owed to nobody.
			game.turn_over(game.fighters[0], effect)
			_ticks(game, 30)
			_end_round(game, 0)
			told = _heard(game, 2.0)
			if told or game.owed:
				_fail("Seed %d: with nothing owed after %d, the next map does this: %s" % [key, effect, told])
	print("A turn that's owed comes %.2f s after GO, %d of 24 later than that, the last after %.2f s" % [Series.OWED_AFTER, late, latest])
	if late > 12:
		_fail("%d of 24 turns that are owed come late" % late)
	# Not once the match is over, and not where it always lies there.
	var done := _match(1, _rules(true), 2)
	done.scores[0] = done.to_win - 1
	done.turn_over(done.fighters[0], SWING)
	_ticks(done, 30)
	_end_round(done, 0)
	if done.phase != Series.Phase.DONE or done.owed:
		_fail("The match is over, and a turn to %d is still owed" % done.owed)
	var always := _tilting()
	always.tilt = Rules.Tilt.ALWAYS
	var flat := _match(2, always, 2)
	flat.owed = SWING
	flat._owed_by = 0
	_end_round(flat, 0)
	var heard := _heard(flat, 2.0)
	if heard or flat.owed or not flat.arena.lies:
		_fail("It should lie there on every map, but with a turn owed %s" % [heard])
	# A fall that was due waits until the map after that.
	var falls := 0
	for key: int in 12:
		var game := _match(key, _tilting(), 2)
		if game._plan != Series.Plan.FALL:
			continue
		falls += 1
		game.turn_over(game.fighters[0], SWING)
		_ticks(game, 30)
		_end_round(game, 0)
		var story := _story(_heard(game, 2.0))
		var plan := game._plan
		_end_round(game, 0)
		if story != [[&"omen", 0, SWING], [&"world", 0, SWING], [&"turned", -1, SWING]] or plan != Series.Plan.FALL or game.arena._stir != TILT:
			_fail("Seed %d: a fall was due and a turn owed. First %s, then the next map has plan %d and a turn to %d" % [key, story, plan, game.arena._stir])
	if not falls:
		_fail("None of 12 matches begin with a map it falls over on")


# Leave only this one up, so the round is over, and listen until the next map opens.
func _end_round(game: Series, up: int) -> Array:
	for i: int in game.fighters.size():
		if i != up:
			game.fighters[i].hp = 0
	return _heard(game, INF)


# What was heard, without the times: who did what to which side.
func _story(told: Array) -> Array:
	return told.map(func(part: Array) -> Array: return part.slice(1, 4))


# It falls onto its back on one of the first two maps, and lies there from the start on one of the next two, and so on. With
# the golden sword it never does. The setting can rule it out or have nothing else, and with a fourth value it falls on
# every map.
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
	for case: Array in [[Rules.Tilt.NEVER, Series.Mode.LAST, stand], [Rules.Tilt.SOMETIMES, Series.Mode.PAY, stand],
			[Rules.Tilt.ALWAYS, Series.Mode.LAST, lie], [Rules.Tilt.FALLS, Series.Mode.LAST, fall], [Rules.Tilt.FALLS, Series.Mode.PAY, stand]]:
		for key: int in 4:
			var rules := _tilting()
			rules.tilt = case[0]
			var game := _match(key, rules, 3, case[1])
			if game._plan != case[2] or game.arena.lies != (case[2] == lie):
				_fail("With tilt %d in mode %d the first map is a %d" % [case[0], case[1], game._plan])
			game._plan = stand
			if game._next_plan() != case[2]:
				_fail("With tilt %d in mode %d the second map isn't like the first" % [case[0], case[1]])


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
		if _story(told) != [[&"omen", -1, TILT], [&"world", -1, TILT], [&"turned", -1, TILT]] or not arena.lies or arena.world_left != INF:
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


# The canyon falls over now and then, as it comes.
func _tilting(wide := false) -> Rules:
	var rules := _rules(wide)
	rules.restless = true
	rules.tilt = Rules.Tilt.SOMETIMES
	return rules


# Nothing turns it by itself, and there are no prizes. With an effect, that's the only turn there is.
func _rules(wide: bool, effect := NORMAL) -> Rules:
	var rules := Rules.new()
	rules.perks = 0
	rules.wide = wide
	rules.restless = false
	rules.tilt = Rules.Tilt.NEVER
	if effect:
		rules.worlds = 1 << (effect - 1)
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


# Start the next turn: there as if somebody had brought it, back because its time is up.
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
