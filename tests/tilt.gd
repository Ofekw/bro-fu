extends SceneTree

# Tilt: the canyon falls onto its back. How high the ground is then, and how everyone gets there and back.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Ground = preload("res://game/ground.gd")
const Landing = preload("res://game/landing.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")

const STEP := 1.0 / 60
const NORMAL := Rules.World.NORMAL
const ROLL := Rules.World.ROLL
const TILT := Rules.World.TILT
# How many ticks it takes to fall over or get up again, and after how many of them it hits the ground or locks upright.
const FALL := 66
const HITS := 34
const LOCKS := 60

var _failed := false


func _initialize() -> void:
	_check_heights()
	_check_holes()
	_check_pits()
	_check_turn()
	_check_landing()
	_check_marks()
	quit(int(_failed))


# Every corner is a cliff's height times the share of rock round it above the hills, and nothing is steep enough to hide
# what's behind it.
func _check_heights() -> void:
	for key: int in 6:
		var arena := Arena.new(key, 4, _rules(key % 2 == 0))
		var relief := Relief.new(arena.ground)
		var ticks := 0
		while not relief.done:
			relief.work()
			ticks += 1
			if ticks == 3:
				# One in the part that's done, one in the part that isn't, and both across the edge.
				for row: int in [2, arena.ground.rows - 2]:
					arena.ground.dig(arena.ground.corner(0, row), 21)
					relief.update(Rect2i(-3, row - 3, 6, 6))
		if ticks > 14:
			_fail("Seed %d: it takes %d ticks to work out how high everything is" % [key, ticks])
		_compare(relief, "Seed %d" % key)
		var rock := arena.ground
		var tallest := 0.0
		var open := 0.0
		for i: int in relief.heights.size():
			tallest = maxf(tallest, relief.heights[i])
			if relief.heights[i] == relief.hills[i]:
				open = maxf(open, relief.hills[i])
		if tallest < Relief.HIGH + 6 or open < 12:
			_fail("Seed %d: rocks only go up to %f, and hills in the open to %f" % [key, tallest, open])
		for row: int in rock.rows:
			for column: int in rock.columns:
				var middle := rock.corner(column, row) + Vector2.ONE * Ground.CELL * 0.5
				var up := relief.slope(middle)
				if absf(up.y) * Relief.RISE > 0.95:
					_fail("Seed %d: it's too steep at %s: %s" % [key, middle, up])
					return
				var ahead := relief.at(middle + Vector2(2, 0)) - relief.at(middle - Vector2(2, 0))
				if absf(ahead - up.x * 4) > 0.01:
					_fail("Seed %d: the slope at %s isn't how the ground goes up" % [key, middle])
					return


# Every hole is a hollow at once, wherever it was made from.
func _check_holes() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for key: int in 4:
		var arena := Arena.new(key, 4, _rules(key % 2 == 0))
		arena.other_side(TILT)
		for change: Rect2i in arena.relief.changes:
			_check_inside(arena.ground, change)
		var tipped := key % 2 == 1
		if tipped:
			arena.set_world(ROLL)
			arena.turn = null
		arena.relief.changes.clear()
		var before := arena.relief.heights.duplicate()
		var hills := arena.relief.hills.duplicate()
		for i: int in 60:
			arena.dig(Vector2(dice.randf_range(0, arena.width), dice.randf_range(arena.TOP, arena.bottom)), 21)
		for tick: int in 60:
			arena.work()
		_compare(arena.relief, "Seed %d after some holes" % key)
		if arena.relief.hills != hills:
			_fail("Seed %d: digging moved the hills" % key)
		var told := PackedByteArray()
		told.resize(before.size())
		for change: Rect2i in arena.relief.changes:
			_check_inside(arena.ground, change)
			for row: int in range(change.position.y, change.end.y):
				for column: int in range(change.position.x, change.end.x):
					told[row * arena.relief.ground.columns + column] = 1
		var changed := 0
		for i: int in before.size():
			if before[i] == arena.relief.heights[i]:
				continue
			changed += 1
			if not told[i]:
				_fail("Seed %d: a corner changed and nobody was told" % key)
				return
		if changed < 200:
			_fail("Seed %d: only %d corners changed" % [key, changed])


# A few pits lie about in the open, away from all rock and from each other. Where people have blown a hole into the rock,
# there's one right beside it. A blast on low ground opens one if there's room.
func _check_pits() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var fewest := 9
	var beside := 0
	for key: int in 12:
		var arena := Arena.new(key, 4, _rules(key % 2 == 0))
		var rock := arena.ground
		var relief := Relief.new(rock, arena.map_seed)
		relief.finish()
		fewest = mini(fewest, relief.pits.size())
		_check_places(relief, "Seed %d" % key)
		var opened := false
		relief.changes.clear()
		for i: int in 40:
			var spot := rock.origin + Vector2(dice.randf(), dice.randf()) * Vector2(rock.columns, rock.rows) * Ground.CELL
			if relief.tear(spot):
				opened = true
				_check_places(relief, "Seed %d after a blast" % key, 110.0)
		if opened == relief.changes.is_empty():
			_fail("Seed %d: a pit opens and nobody is told" % key)
		for change: Rect2i in relief.changes:
			_check_inside(rock, change)
		var hole := Vector2.INF
		while hole == Vector2.INF or not _is_rock(rock, hole):
			hole = rock.origin + Vector2(dice.randf(), dice.randf()) * Vector2(rock.columns, rock.rows) * Ground.CELL
		arena.dig(hole, 47)
		relief = Relief.new(rock, arena.map_seed)
		relief.finish()
		_check_places(relief, "Seed %d with a hole" % key)
		beside += int(relief.pits.any(func(pit: Relief.Pit) -> bool: return relief.off(pit, hole).length() < 130))
	if fewest < 1 or beside < 8:
		_fail("The map with the fewest pits has %d, and %d of 12 have one beside a hole that was blown into the rock" % [fewest, beside])


func _check_places(relief: Relief, name: String, apart := 200.0) -> void:
	var rock := relief.ground
	for pit: Relief.Pit in relief.pits:
		var lowest := INF
		for i: int in 32:
			lowest = minf(lowest, relief.at(pit.at + Vector2.from_angle(i * TAU / 32) * pit.radius))
			for far: float in [0.4, 0.8, 1.1]:
				if _is_rock(rock, pit.at + Vector2.from_angle(i * TAU / 32) * pit.radius * far):
					_fail("%s: there's rock in or right beside the pit at %s" % [name, pit.at])
					return
		if absf(lowest - pit.bottom - Relief.DEEP) > 1.0 or relief.under(pit.at) != pit.bottom:
			_fail("%s: the floor of the pit at %s is at %f, and its edge at %f" % [name, pit.at, relief.under(pit.at), lowest])
		for other: Relief.Pit in relief.pits:
			if other != pit and relief.off(pit, other.at).length() < apart:
				_fail("%s: two pits are %.0f px apart" % [name, relief.off(pit, other.at).length()])


func _is_rock(rock: Ground, point: Vector2) -> bool:
	var cell := Vector2i(((point - rock.origin) / Ground.CELL).floor())
	return rock.value(cell.x, cell.y) not in [Ground.AIR, Ground.STONE]


func _check_inside(rock: Ground, area: Rect2i) -> void:
	if not Rect2i(0, 0, rock.columns, rock.rows).encloses(area) or not area.has_area():
		_fail("%s isn't an area of the grid" % area)


func _compare(relief: Relief, name: String) -> void:
	var rock := relief.ground
	for row: int in rock.rows:
		for column: int in rock.columns:
			var count := 0
			for y: int in range(row - 3, row + 3):
				for x: int in range(column - 3, column + 3):
					count += int(rock.value(x, y) not in [Ground.AIR, Ground.STONE])
			var high := relief.hills[row * rock.columns + column] + Relief.HIGH * count / 36.0
			if absf(relief.at(rock.corner(column, row)) - high) > 0.001:
				_fail("%s: corner %d, %d is %f high instead of %f" % [name, column, row, relief.at(rock.corner(column, row)), high])
				return


# It falls and gets up at a steady rate. Only the rock is left while it lies there, and whatever is cut out of it stays cut.
func _check_turn() -> void:
	var game: Series
	for key: int in 60:
		game = _match(key, _rules(true))
		if game.arena.charges:
			break
	var arena := game.arena
	arena.other_side(ROLL)
	var before := _fixtures(arena)
	var charge: Arena.Charge = arena.charges[0]
	game._change_world(TILT, game.fighters[0])
	_check_way(game, 0.0, 1.0)
	if not arena.relief.done or arena.relief.ground != arena.ground or arena.ground != before[0]:
		_fail("It isn't the same rock on its back")
	if arena.platforms or arena.lift or arena.caches or arena.charges or arena.stones or arena.spikes or arena.doors or arena.pods:
		_fail("There's more than rock while it lies there")
	if arena.rise != arena.view.basis_xform(Vector2(0, -Relief.RISE)) or arena.rise.y >= 0:
		_fail("High ground doesn't show higher up")
	arena.dig(charge.pos, 40)
	if arena.lit:
		_fail("Dynamite that isn't there went off")
	var warnings: Array[float] = []
	game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind == &"omen":
			warnings.append(arena.world_left))
	for tick: int in roundi(game.rules.duration / STEP) + 2:
		if not arena.turn:
			_tick(game)
	if not arena.turn or warnings.size() != 1 or absf(warnings[0] - Series.HEADS_UP) > STEP:
		_fail("It got up with these warnings: %s" % [warnings])
		return
	_check_way(game, 1.0, 0.0)
	var after := _fixtures(arena)
	for i: int in before.size():
		if not is_same(before[i], after[i]):
			_fail("Its %s aren't what they were before it fell" % Arena.FIXTURES[i])
	if charge in arena.charges:
		_fail("Dynamite hangs on to rock that's gone")
	for tick: int in 20:
		arena.work()
	arena.set_world(ROLL)
	arena.turn = null
	for hole: Ground.Hole in arena._sides[NORMAL].ground.holes:
		for there: Ground.Hole in arena.ground.tipped_over(hole, arena.ground.tipped):
			if arena.ground.at(there.at) == Ground.DIRT:
				_fail("A hole made while it lay on its back isn't there once it's tipped over")


func _check_way(game: Series, from: float, to: float) -> void:
	var now := [0]
	var bangs := []
	var listen := func(kind: StringName, actor: int, _target: int, at: Vector2, value: int) -> void:
		if kind == &"bang":
			bangs.append([now[0], actor, at, value])
	game.event.connect(listen)
	var pivot := game.arena.turn.pivot
	for tick: int in FALL:
		var share := lerpf(from, to, float(tick) / FALL)
		if not game.arena.turn or absf(game.arena.tilt - share) > 0.001:
			_fail("After %d ticks it's %f over instead of %f" % [tick, game.arena.tilt, share])
			return
		now[0] = tick + 1
		_tick(game)
	game.event.disconnect(listen)
	if game.arena.turn or game.arena.tilt != to:
		_fail("It isn't done falling after %d ticks" % FALL)
	var when := HITS if to else LOCKS
	if bangs != [[when, -1, pivot, game.arena.world]]:
		_fail("It should hit something once, after %d ticks, but %s" % [when, bangs])


func _fixtures(side: Object) -> Array:
	return Arena.FIXTURES.map(func(field: StringName) -> Variant: return side.get(field))


# Wherever people are when it gets up, they end up clear of the rock.
func _check_landing() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for key: int in 6:
		var rules := _rules(key % 2 == 0)
		rules.rockfall = false
		var game := _match(key, rules)
		var arena := game.arena
		for i: int in 5:
			game._change_world(TILT, game.fighters[0])
			for tick: int in FALL + 1:
				_tick(game)
			for body: Fighter in game.fighters:
				body.center_on(Vector2(dice.randf_range(0, arena.width), dice.randf_range(arena.TOP, arena.bottom)))
				body.ground = null
			arena.world_left = STEP * 0.5
			for tick: int in FALL + 1:
				_tick(game)
			if arena.turn or arena.world != NORMAL:
				_fail("Seed %d: it didn't get up" % key)
				return
			for body: Fighter in game.fighters:
				if body.hp > 0 and arena.ground.hits(body.box()):
					_fail("Seed %d: P%d is inside the rock at %s" % [key, body.id + 1, body.center()])
					return


# From the moment it hits the ground, each person sees where they've been thrown to. Two of them never share a place.
func _check_marks() -> void:
	for key: int in 6:
		var rules := _rules(key % 2 == 0)
		rules.swords = true
		var game := _match(key, rules)
		var arena := game.arena
		game.controls.seats[1].assign(Controls.CPU)
		for body: Fighter in game.fighters:
			body.center_on(arena.heart - Vector2(body.id * 9.0, 60))
		game._change_world(TILT, game.fighters[0])
		var preview := Landing.new()
		var down := {}
		for tick: int in FALL + 60:
			_tick(game)
			preview.tick(STEP, game)
			var there := preview.marks.keys()
			there.sort()
			if tick < HITS - 3 and there or tick == HITS + 4 and there != [0, 2, 3]:
				_fail("Seed %d: after %d ticks of the fall the marks are those of %s" % [key, tick + 1, there])
				return
			for body: Fighter in game.fighters:
				if tick < FALL or not body.ground or body.id in down or body.id not in preview.marks:
					continue
				down[body.id] = true
				if arena.delta(preview.marks[body.id].at, body.center()).length() > 3.0:
					_fail("Seed %d: P%d comes down at %s, and their mark is at %s" % [
						key, body.id + 1, body.center(), preview.marks[body.id].at])
		if down.size() != 3 or preview.marks:
			_fail("Seed %d: %s are down, and there are still marks for %s" % [key, down.keys(), preview.marks.keys()])


func _rules(wide: bool) -> Rules:
	var rules := Rules.new()
	rules.wide = wide
	rules.restless = false
	return rules


func _match(key: int, rules: Rules) -> Series:
	var controls := Controls.new()
	for id: int in 4:
		controls.seats[id].assign(id)
	var game := Series.new(controls, key, Series.Mode.LAST, rules)
	game.phase = Series.Phase.PLAY
	return game


func _tick(game: Series) -> void:
	game.step(STEP)
	game.controls.end_tick()


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
