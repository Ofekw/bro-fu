extends SceneTree

# Rock that's been shot loose shakes, drops and comes down on whoever is under it.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Paths = preload("res://game/paths.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")
const Boulder = Arena.Boulder
const Ground = Arena.Ground

const STEP := 1.0 / 60
const FLOOR := Stage.FLOOR
const NORMAL := Rules.World.NORMAL
const FLIP := Rules.World.FLIP
const SWING := Rules.World.SWING
const ROLL := Rules.World.ROLL

var failures := 0
var uncracked := PackedInt32Array()
var starts := PackedFloat32Array()


func _initialize() -> void:
	_check_what_falls()
	_check_rule()
	_check_drop()
	_check_ledges()
	_check_moving_ledge()
	_check_hits()
	_check_dodging()
	_check_sides()
	print("Rockfall checks finished with %d failure(s)" % failures)
	quit(failures)


# Random rock and random blasts. A part with nothing left to hold on to has to come loose whole,
# and nothing else may. Of an island, the biggest part stays.
func _check_what_falls() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var held := 0
	var hung := 0
	for trial: int in 60:
		var ground := Ground.new(Vector2(0, 88), 40, 30)
		for spot: int in 14:
			var corner := Vector2i(dice.randi_range(0, 39), dice.randi_range(0, 29))
			ground.fill(Rect2i(corner, Vector2i(dice.randi_range(2, 14), dice.randi_range(2, 5))), Ground.DIRT)
		ground.fill(Rect2i(dice.randi_range(0, 39), dice.randi_range(0, 29), 6, 2), Ground.BEDROCK)
		ground.settle()
		# Which mass every cell belonged to before the first blast, and the one with the bedrock.
		var homes := PackedInt32Array()
		homes.resize(ground.cells.size())
		var firm := 0
		var masses := _masses(ground)
		for i: int in masses.size():
			for index: int in masses[i]:
				homes[index] = i
			if _is_firm(ground, masses[i]):
				firm = i
		for blast: int in 10:
			ground.dig(Vector2(dice.randf_range(0, 320), dice.randf_range(88, 328)), dice.randf_range(10, 40))
			masses = _masses(ground)
			var pieces := ground.cut_loose()
			var cells := 0
			var fell: Dictionary[int, int] = {}
			for piece: PackedInt32Array in pieces:
				cells += piece.size()
				var home := homes[piece[0]]
				fell[home] = maxi(fell.get(home, 0), piece.size())
				held += int(home == firm)
				hung += int(home != firm)
				var area := ground.around(piece)
				for index: int in piece:
					if posmod(index % 40 - area.position.x, 40) >= area.size.x or posmod(index / 40 - area.position.y, 30) >= area.size.y:
						_fail("Trial %d: %s isn't the box round a piece" % [trial, area])
						return
				piece.sort()
				if piece not in masses:
					_fail("Trial %d: %d cells came loose that aren't a whole part" % [trial, piece.size()])
			if ground.loose.count(1) != cells:
				_fail("Trial %d: %d cells are marked loose, not %d" % [trial, ground.loose.count(1), cells])
			for piece: PackedInt32Array in pieces:
				if piece.size() >= Boulder.LEAST:
					_check_cracks(trial, ground, piece)
				ground.take(piece)
			var stayed: Dictionary[int, int] = {}
			for mass: PackedInt32Array in _masses(ground):
				var home := homes[mass[0]]
				if not _is_firm(ground, mass) and (home == firm or stayed.has(home)):
					_fail("Trial %d: %d cells were left hanging" % [trial, mass.size()])
					return
				stayed[home] = mass.size()
			for home: int in fell:
				if home != firm and fell[home] > stayed.get(home, 0):
					_fail("Trial %d: the biggest part of an island fell" % trial)
			if ground.cut_loose() or ground.loose.count(1):
				_fail("Trial %d: what has fallen is still coming loose" % trial)
	print("Came loose: %d pieces of the rock on bedrock, %d pieces of islands" % [held, hung])
	uncracked.sort()
	starts.sort()
	print("Cracked: %d pieces, starting %s px from the rim; not cracked: %s" % [starts.size(), starts, uncracked])
	if held < 20 or hung < 20:
		_fail("Too few pieces came loose to prove anything")


# Its cracks start at the hole that cut it loose, stay inside it, and are all the way through before it drops.
func _check_cracks(trial: int, ground: Ground, cells: PackedInt32Array) -> void:
	var piece := Boulder.new(ground, cells, 0)
	var lines := piece.cracks.lines
	if lines.is_empty():
		uncracked.append(cells.size())
		return
	var hole := ground.holes[-1]
	var start := lines[0].points[0]
	var lap := Vector2(ground.columns, ground.rows) * Ground.CELL
	var off := hole.at - start
	off -= (off / lap).round() * lap
	starts.append(off.length() - hole.radius)
	if piece.rock.at(start):
		_fail("Trial %d: the first crack starts inside a piece of %d cells" % [trial, cells.size()])
	var again := Boulder.new(ground, cells, 0).cracks.lines
	for i: int in lines.size():
		if again[i].points != lines[i].points:
			_fail("Trial %d: the same piece cracks in two ways" % trial)
		if piece.gap(lines[i], 0) > 0 and i == 0 and piece.gap(lines[i], 1) > 0:
			_fail("Trial %d: a piece is cracked before it starts to shake" % trial)
	piece.wait = 0
	for line: Arena.Boulder.Cracks.Line in lines:
		for i: int in range(line.points.size()):
			if not piece.rock.cells[line.cells[i]]:
				_fail("Trial %d: a crack leaves the rock at %s" % [trial, line.points[i]])
			if piece.gap(line, i) <= 0 and i < line.points.size() - 1:
				_fail("Trial %d: a crack isn't through at %s" % [trial, line.points[i]])


# All the rock that hangs together, mass by mass, found one cell at a time.
func _masses(ground: Ground) -> Array[PackedInt32Array]:
	var masses: Array[PackedInt32Array] = []
	var seen := PackedByteArray()
	seen.resize(ground.cells.size())
	for first: int in seen.size():
		if seen[first] or not ground.cells[first]:
			continue
		var mass := PackedInt32Array([first])
		seen[first] = 1
		var at := 0
		while at < mass.size():
			var column := mass[at] % ground.columns
			var row := mass[at] / ground.columns
			at += 1
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := posmod(row + way.y, ground.rows) * ground.columns + posmod(column + way.x, ground.columns)
				if ground.cells[next] and not seen[next]:
					seen[next] = 1
					mass.append(next)
		mass.sort()
		masses.append(mass)
	return masses


func _is_firm(ground: Ground, mass: PackedInt32Array) -> bool:
	for index: int in mass:
		if ground.cells[index] == Ground.BEDROCK:
			return true
	return false


# An island from x 480 to 800 and y 400 to 440, 208 px above a floor if there is one. It can have a
# thin leg at its right end that comes to 24 px from the floor.
func _room(arena: Arena, floored := true, leg := false) -> Arena:
	Stage.clear(arena)
	# Nothing here is on the back of anything.
	arena._sides.erase(ROLL)
	if floored:
		Stage.rock(arena, Vector2(0, FLOOR), Vector2(1280, FLOOR + 24))
	Stage.rock(arena, Vector2(480, 400), Vector2(800, 440), Ground.DIRT)
	if leg:
		Stage.rock(arena, Vector2(792, 440), Vector2(800, FLOOR - 24), Ground.DIRT)
	arena.ground.settle()
	return arena


# Cut the last 72 px off the island. Returns the piece, just starting to shake.
func _shoot(arena: Arena, digger := 0) -> Boulder:
	arena.dig(Vector2(700, 420), 30, Ground.YIELD, digger)
	arena.advance(STEP)
	return arena.boulders[0]


# A house rule keeps rock up wherever it's shot loose, on every side of the map.
func _check_rule() -> void:
	for effect: Rules.World in [NORMAL, SWING, ROLL]:
		for falls: bool in [true, false]:
			var rules := Rules.new()
			rules.rockfall = falls
			var dice := RandomNumberGenerator.new()
			var heard: Array[StringName] = []
			var gone := 0
			for key: int in 3:
				dice.seed = key
				var arena := Arena.new(key, 4, rules)
				if effect:
					arena.set_world(effect)
				arena.rockfall.connect(func(kind: StringName, _piece: Boulder) -> void: heard.append(kind))
				for shot: int in 50:
					gone += arena.dig(Vector2(dice.randf() * arena.width, dice.randf_range(Arena.TOP, arena.bottom)), dice.randf_range(26, 40))
					arena.advance(STEP)
			if heard.is_empty() == falls or gone < 500:
				_fail("With falling rock %s, %d cells dug on side %d brought about %s" % ["on" if falls else "off", gone, effect, heard])


# It has to come down until there's nothing left, never more than half a cell into the floor.
func _check_drop() -> void:
	for floored: bool in [true, false]:
		for effect: Rules.World in [NORMAL, FLIP]:
			var arena := _room(Arena.new(91, 2), floored)
			arena.set_world(effect)
			var heard: Array[StringName] = []
			var gone := {}
			arena.rockfall.connect(func(kind: StringName, piece: Boulder) -> void:
				if not kind in heard.slice(-1):
					heard.append(kind)
				if kind == &"grind" or kind == &"crumble":
					for cell: int in piece.lost if kind == &"grind" else piece.cells:
						gone[cell] = gone.get(cell, 0) + 1)
			var piece := _shoot(arena)
			if piece.cells.size() != 45:
				_fail("%d cells came loose, not 45" % piece.cells.size())
			var shook := 0
			while piece.wait > 0 and shook < 200:
				if not arena.ground.hits(Rect2(750, 410, 10, 10)):
					_fail("Rock that's only shaking has to hold people up")
				arena.advance(STEP)
				shook += 1
			if arena.ground.hits(Rect2(728, 400, 72, 40)) or shook < 20:
				_fail("The rock let go after %d ticks, and what's left of it is in the way" % shook)
			var stop := FLOOR if effect == NORMAL else FLOOR + 24 - arena.height
			var deepest := -INF
			var fell := 0
			while piece in arena.boulders and fell < 200:
				arena.advance(STEP)
				fell += 1
				if piece.cells:
					var face := piece.box().end.y if effect == NORMAL else piece.box().position.y
					deepest = maxf(deepest, (face - stop) * arena.down)
			if floored and absf(deepest) > Ground.CELL * 0.5 + 0.01:
				_fail("The piece got %.1f px into the floor" % deepest)
			if not floored and (fell >= 200 or absf(piece.fallen) < arena.height or absf(piece.fallen) > arena.height + 16):
				_fail("With nothing under it, a piece should break up after one lap, not %.0f px" % piece.fallen)
			# The last few cells may all go in one tick, and then there's nothing left to crumble.
			heard.erase(&"crumble")
			if heard != ([&"loose", &"fall", &"crash", &"grind"] if floored else [&"loose", &"fall"]):
				_fail("A piece should come loose, fall, crash and be ground away, not %s" % [heard])
			if gone.size() != 45 or gone.values().max() > 1 or arena.boulders:
				_fail("%d of 45 cells were seen to go" % gone.size())


# A ledge is shelter, and the rock comes down on either side of it. Glass only breaks.
func _check_ledges() -> void:
	for kind: Arena.Kind in [Arena.Kind.ROOF, Arena.Kind.GLASS]:
		var arena := _room(Arena.new(91, 2))
		var panel := Arena.Platform.new(764, 560, 30, kind)
		arena.platforms.append(panel)
		var piece := _shoot(arena)
		var spots: Array[Rect2] = [Rect2(729, 590, 20, 50), Rect2(753, 590, 22, 50), Rect2(777, 590, 20, 50)]
		var reached: Array[bool] = [false, false, false]
		while piece in arena.boulders:
			arena.advance(STEP)
			for i: int in spots.size():
				reached[i] = reached[i] or piece.falling and piece.rock.hits(spots[i])
		var open := kind == Arena.Kind.GLASS
		if reached != [true, open, true] or panel.solid == open:
			_fail("Left, under and right of a %s, the rock gets there: %s" % ["pane of glass" if open else "ledge", reached])


# A lift moves as well. Whatever has gone past its face by more than half a cell is cut out, and
# everything else has to come through whole.
func _check_moving_ledge() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var cut := 0
	for trial: int in 80:
		var way := 1.0 if trial % 2 else -1.0
		var ground := Ground.new(Vector2(0, 88), 40, 30)
		for spot: int in 4:
			ground.fill(Rect2i(dice.randi_range(10, 24), dice.randi_range(11, 17), dice.randi_range(2, 9), dice.randi_range(1, 3)), Ground.DIRT)
		var cells := PackedInt32Array()
		for index: int in ground.cells.size():
			if ground.cells[index]:
				cells.append(index)
		var piece := Boulder.new(ground, cells.duplicate(), -1)
		var ledge := Rect2(dice.randf_range(60, 200), 0, dice.randf_range(20, 90), 22)
		ledge.position.y = 248 + dice.randf_range(0, 40) if way > 0 else 154 - dice.randf_range(0, 40)
		var face := ledge.position.y if way > 0 else ledge.end.y
		var nothing := Ground.new(Vector2(0, 88), 40, 30)
		var gap := 0.0
		var closest := 0.0
		for tick: int in 14:
			var lifted := dice.randf_range(-3, 3)
			ledge.position.y += lifted
			piece.move(dice.randf_range(0, 15) * way, nothing)
			piece.rub(ledge, lifted)
			gap += (piece.step - lifted) * way
			closest = maxf(closest, gap)
			piece.look()
		var left := PackedInt32Array()
		for index: int in cells:
			var corner := ground.corner(index % 40, index / 40)
			var edge := (corner.y + (8 if way > 0 else 0) - face) * way + closest
			var over := corner.x + 4 >= ledge.position.x and corner.x + 4 <= ledge.end.x
			if not over or edge <= 4:
				left.append(index)
		cut += cells.size() - left.size()
		if piece.cells != left:
			_fail("Trial %d: a ledge leaves %d of %d cells, not %d" % [trial, piece.cells.size(), cells.size(), left.size()])
	print("Cut out by a moving ledge: %d cells" % cut)
	if cut < 500:
		_fail("Too few cells hit a ledge to prove anything")


# One fighter shoots the rock loose, and the other is somewhere near.
func _check_hits() -> void:
	for case: Array in [
		# Where they are, who did it, whether they get away with it, and what else there is.
		["under it", Vector2(764, FLOOR), 0, false, &""],
		["under it, and it's their own", Vector2(764, FLOOR), 1, false, &""],
		["under it, and a leg of it lands first", Vector2(764, FLOOR), 0, false, &"leg"],
		["under it with a shield", Vector2(764, FLOOR), 0, true, &"shield"],
		["under a ledge", Vector2(764, FLOOR), 0, true, &"ledge"],
		["right beside it", Vector2(808, FLOOR), 0, true, &""],
		["on top of it", Vector2(764, 400), 0, true, &""],
		["inside it, from the top", Vector2(764, 400), 0, true, &"dive"],
	]:
		var controls := Controls.new()
		controls.seats[0].assign(0)
		controls.seats[1].assign(1)
		var game := Series.new(controls, 91, Series.Mode.SLAYER)
		var arena := _room(game.arena, true, case[4] == &"leg")
		if case[4] == &"ledge":
			arena.platforms.append(Arena.Platform.new(764, 560, 40, Arena.Kind.ROOF))
		var body := Fighter.new(1, 1, case[1], arena)
		body.shielded = case[4] == &"shield"
		game.fighters = [Fighter.new(0, 0, Vector2(100, FLOOR), arena), body]
		game.phase = Series.Phase.PLAY
		arena.dig(Vector2(700, 420), 30, Ground.YIELD, case[2])
		var loosest := 0.0
		var sunk := 24.0 if case[4] == &"dive" else 0.0
		for tick: int in 90:
			game.step(STEP)
			controls.end_tick()
			for piece: Boulder in arena.boulders:
				# Only whoever starts on top. Anyone it hits is thrown.
				if case[1].y == FLOOR or not piece.falling or body.pos.y >= FLOOR:
					continue
				if absf(piece.fallen) < 1:
					body.pos.y += sunk
				loosest = maxf(loosest, absf(body.pos.y - sunk - piece.box().position.y))
		var points := int(case[2] == 0 and not case[3])
		if (body.hp > 0) != case[3] or body.ko_how != (&"" if case[3] else &"rock"):
			_fail("Someone %s ends up with %d hp, out by '%s'" % [case[0], body.hp, body.ko_how])
		if game.scores[0] != points or game.scores[1] or body.shielded:
			_fail("Someone %s makes it %s, not %d-0, shield %s" % [case[0], game.scores, points, body.shielded])
		if loosest > 0.5:
			_fail("Someone on top of a falling piece drifts %.1f px away from it" % loosest)


# CPUs look up. Standing still under it is a certain knockout, so most have to get away, but it has to be
# worth trying. Nobody buries themselves.
func _check_dodging() -> void:
	var cases: Array[Array] = [
		# Where it starts and where its rival is, who did it, and how many of 40 it may knock out.
		["under a rival's rock", 764, 874, 0, 3, 24],
		["under its own", 764, 874, 1, 0, 6],
		["on its way under some", 500, 1000, 0, 0, 10],
	]
	var hits: Array[int] = [0, 0, 0]
	for key: int in 40:
		var controls := Controls.new()
		controls.seats[0].assign(0)
		controls.seats[1].assign(Controls.CPU)
		var game := Series.new(controls, key, Series.Mode.SLAYER)
		for i: int in cases.size():
			var arena := _room(game.arena)
			var body := Fighter.new(1, 1, Vector2(cases[i][1], FLOOR), arena)
			game.fighters = [Fighter.new(0, 0, Vector2(cases[i][2], FLOOR), arena), body]
			game.phase = Series.Phase.PLAY
			var cpu := Cpu.new(key, 1)
			arena.dig(Vector2(700, 420), 30, Ground.YIELD, cases[i][3])
			for tick: int in 90:
				cpu.drive(STEP, game, body, controls.seats[1])
				game.step(STEP)
				controls.end_tick()
			hits[i] += int(body.ko_how == &"rock")
	for i: int in cases.size():
		print("Knocked out %s: %d of 40" % [cases[i][0], hits[i]])
		if hits[i] < cases[i][4] or hits[i] > cases[i][5]:
			_fail("%d of 40 CPUs are knocked out %s, not %d to %d" % [hits[i], cases[i][0], cases[i][4], cases[i][5]])


# Once it's tipped over it's still the same rock, so what fell on one side is gone from the other.
func _check_sides() -> void:
	var rules := Rules.new()
	rules.worlds = 1 << (ROLL - 1)
	var dice := RandomNumberGenerator.new()
	var carried := 0
	var cut_short := 0
	for key: int in 12:
		dice.seed = key
		rules.wide = key % 2 == 0
		var arena := Arena.new(key, 4, rules)
		arena.other_side(ROLL)
		var level := arena._near
		var gone := PackedInt32Array()
		arena.rockfall.connect(func(_kind: StringName, piece: Boulder) -> void: gone.append_array(piece.cells))
		for shot: int in 60:
			arena.dig(Vector2(dice.randf_range(0.2, 0.8) * arena.width, dice.randf_range(Arena.TOP, arena.bottom)), dice.randf_range(26, 52))
			arena.advance(STEP)
		# Whatever is still up when the rock starts to turn breaks up on the spot.
		cut_short += arena.boulders.size()
		arena.set_world(ROLL)
		if arena.boulders or level.ground.loose.count(1):
			_fail("Seed %d: a piece hangs on while the rock turns" % key)
		for index: int in gone:
			if level.ground.cells[index]:
				_fail("Seed %d: some of what came loose is still there" % key)
				return
		var there := arena.ground.tip_cells(gone, arena.ground.tipped)
		carried += there.size()
		for index: int in there:
			if arena.ground.cells[index] and arena.ground.cells[index] != Ground.BEDROCK:
				_fail("Seed %d: a piece that fell is still up on the other side" % key)
				return
		for side: Variant in [level, arena]:
			# Lifts and glass aren't footing to count on.
			var fixed: Array = side.platforms.filter(func(panel: Arena.Platform) -> bool: return panel.kind == Arena.Kind.ROOF)
			var fresh := Paths.new(side.ground, fixed)
			if side._paths.tough != fresh.tough or side._paths.height != fresh.height or side._paths.holds != fresh.holds:
				_fail("Seed %d: the paths don't match the rock that's left" % key)
	print("Tipped over: %d cells of fallen rock, %d pieces cut short" % [carried, cut_short])
	if carried < 300 or not cut_short:
		_fail("Too little rock fell to prove anything")


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
