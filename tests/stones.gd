extends SceneTree

# A round stone lies there until someone sends it off. Then it goes through rock and people until it bursts.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")
const Ground = Arena.Ground
const Roller = Arena.Roller

const STEP := 1.0 / 60
const FLOOR := Stage.FLOOR
# Where the stone lies in here, and where a shot from the left hits it.
const LIES := Vector2(644, FLOOR - Roller.RADIUS)
const SHOT := LIES - Vector2(44, 0)
# How many ticks it spins on the spot.
const REV := ceili(Roller.REV / STEP) + 1

var failures := 0


func _initialize() -> void:
	_check_rev()
	_check_rolling()
	_check_hits()
	_check_beam()
	_check_going_back()
	_check_bounce()
	_check_dash()
	_check_cpus()
	_check_foresight()
	_check_maps()
	_check_letting_go()
	print("Stone checks finished with %d failure(s)" % failures)
	quit(failures)


# A floor of bedrock all the way round with a stone on it.
func _room(arena: Arena) -> Arena:
	Stage.clear(arena)
	# Nothing here is on the back of anything.
	arena._sides.erase(Rules.World.ROLL)
	Stage.rock(arena, Vector2(0, FLOOR), Vector2(1280, FLOOR + 24))
	arena.ground.settle()
	arena.ground.lay_stone(LIES)
	arena.stones = [LIES]
	return arena


func _match(key := 91) -> Series:
	var controls := Controls.new()
	controls.seats[0].assign(0)
	controls.seats[1].assign(1)
	var game := Series.new(controls, key, Series.Mode.SLAYER)
	_room(game.arena)
	game.phase = Series.Phase.PLAY
	return game


# It spins in its place before it goes. Until then it hurts nobody, nobody gets past it, and arrows show the way it's going
# to take. Another shot turns it round, and that takes just as long again.
func _check_rev() -> void:
	for late: int in [0, REV - 6]:
		var game := _match()
		var arena := game.arena
		var body := Fighter.new(1, 1, Vector2(LIES.x + Roller.RADIUS + 7, FLOOR), arena)
		game.fighters = [Fighter.new(0, 0, Vector2(100, FLOOR), arena), body]
		arena.dig(SHOT, 21, Ground.YIELD, 0)
		var stone := arena.rollers[0]
		var towards := 1.0
		if late:
			for tick: int in late:
				game.step(STEP)
			towards = -1.0
			arena.dig(LIES + Vector2(44, 0), 21, Ground.YIELD, 1)
		for tick: int in REV - 3:
			game.step(STEP)
		if arena.delta(LIES, stone.pos).length() > 1 or stone.way != towards or body.hp <= 0 or stone.deadly():
			_fail("Shot %d time(s), it's %s off its place, going %d, and leaves %d hp" % [1 + int(late > 0), stone.pos - LIES,
				stone.way, body.hp])
		var arrows := stone.arrows()
		if arrows.size() != Roller.ARROWS or not stone.lit(Roller.ARROWS - 1):
			_fail("There are only %d arrows ahead of it, or the last one isn't lit yet" % arrows.size())
		for tick: int in 40:
			game.step(STEP)
			for arrow: Transform2D in arrows.duplicate():
				if arena.delta(stone.pos, arrow.origin).length() < 5 and arrow.x.dot(stone.velocity) > 0:
					arrows.erase(arrow)
			if tick == 4 and absf(stone.velocity.x) < Roller.SPEED - 1:
				_fail("It gets going at only %.0f" % stone.velocity.x)
		if arrows or stone.arrows():
			_fail("It misses %d of its arrows, and still shows %d" % [arrows.size(), stone.arrows().size()])
		if (body.hp > 0) != (late > 0):
			_fail("Shot %d time(s), it leaves %d hp to whoever stands on its right" % [1 + int(late > 0), body.hp])

	# Someone runs at it from behind, and someone else is standing on it. That's who it throws off when it goes.
	var game := _match()
	var runner := Fighter.new(0, 0, Vector2(560, FLOOR), game.arena)
	var rider := Fighter.new(1, 1, LIES - Vector2(0, Roller.RADIUS), game.arena)
	game.fighters = [runner, rider]
	for tick: int in 10:
		game.step(STEP)
	game.arena.dig(SHOT, 21, Ground.YIELD, 0)
	game.controls.seats[0].button(Controls.RIGHT, true)
	for tick: int in REV - 3:
		game.step(STEP)
		game.controls.end_tick()
	if absf(rider.pos.y - LIES.y + Roller.RADIUS) > 4:
		_fail("There's no standing on one: they're at %s" % rider.pos)
	if absf(runner.pos.x - LIES.x + Roller.RADIUS + Fighter.HALF_WIDTH) > 1:
		_fail("Whoever runs at one gets to x %.0f before it goes" % runner.pos.x)
	for tick: int in 14:
		game.step(STEP)
		game.controls.end_tick()
	if rider.hp <= 0 or rider.velocity.y > -300:
		_fail("Whoever stands on it is left with %d hp and a speed of %s" % [rider.hp, rider.velocity])
	if runner.hp <= 0 or runner.pos.x < LIES.x:
		_fail("With the stone gone they only get to x %.0f, with %d hp" % [runner.pos.x, runner.hp])

	# If the rock turns while one spins, there's nothing left of it on the side that goes.
	for key: int in range(1, 25):
		var arena := Arena.new(key, 4, Stage.only(&"stones"))
		if not arena.stones:
			continue
		arena.shove(arena.stones[0], 1, 0)
		arena.advance(STEP)
		arena.set_world(Rules.World.SWING)
		if arena.rollers or arena.far.ground.cells.count(Ground.STONE):
			_fail("A turn leaves %d stones and %d of their cells" % [arena.rollers.size(), arena.far.ground.cells.count(Ground.STONE)])
		break


func _check_rolling() -> void:
	for case: Array in [
		# What stands in its way, what it's made of, and which way the stone is going a second after the shot.
		["nothing", 0, 1],
		["dirt", Ground.DIRT, 1],
		["hard rock", Ground.ROCK, 1],
		["bedrock", Ground.BEDROCK, -1],
	]:
		var arena := _room(Arena.new(7, 2))
		if case[1]:
			Stage.rock(arena, Vector2(760, 440), Vector2(840, FLOOR), case[1])
			arena.ground.settle()
			arena.ground.lay_stone(LIES)
		var heard: Dictionary[StringName, int] = {}
		arena.rolled.connect(func(kind: StringName, _stone: Roller) -> void: heard[kind] = heard.get(kind, 0) + 1)
		arena.advance(STEP)
		if arena.rollers or heard:
			_fail("A stone goes off by itself with %s in its way" % case[0])
		arena.dig(SHOT, 21, Ground.YIELD, 1)
		if arena.stones or arena.rollers.size() != 1:
			_fail("A shot leaves %d stones lying and %d rolling" % [arena.stones.size(), arena.rollers.size()])
			continue
		var stone := arena.rollers[0]
		for tick: int in REV + 60:
			arena.advance(STEP)
		if arena.ground.cells.count(Ground.STONE):
			_fail("With %s in its way it leaves something of itself behind" % case[0])
		if stone.way != case[2] or stone.digger != 1:
			_fail("With %s in its way it goes %d for %d" % [case[0], stone.way, stone.digger])
		if case[2] > 0 and absf(stone.velocity.x) <= Fighter.SPEED:
			_fail("With %s in its way it's only doing %.0f" % [case[0], stone.velocity.x])
		# It leaves a level tunnel, as high as it is itself.
		for y: int in range(444, int(FLOOR), Ground.CELL):
			var left := arena.ground.cells[_cell(arena, Vector2(804, y))]
			var there := int(case[1]) if y < FLOOR - Roller.RADIUS * 2 or case[2] < 0 else 0
			if left != there:
				_fail("Going through %s leaves %d at y %d, not %d" % [case[0], left, y, there])
				break
		for tick: int in ceili(Roller.LASTS / STEP) - REV - 58:
			arena.advance(STEP)
		if arena.rollers or heard.get(&"smash", 0) != 1:
			_fail("With %s in its way it hasn't burst after %.0f s: %s" % [case[0], Roller.LASTS, heard])
		if (heard.get(&"plough", 0) > 0) != (case[1] in [Ground.DIRT, Ground.ROCK]) or (heard.get(&"ram", 0) > 0) != (case[1] != 0) \
				or heard.get(&"rev", 0) != 1 or heard.get(&"roll", 0) != 1:
			_fail("With %s in its way it's heard like this: %s" % [case[0], heard])


func _check_hits() -> void:
	for case: Array in [
		# Where they are, who sent it, whether they get away with it, and whether they have a shield.
		["in its way", Vector2(800, FLOOR), 0, false, false],
		["in the way of their own", Vector2(800, FLOOR), 1, false, false],
		["in its way with a shield", Vector2(800, FLOOR), 0, true, true],
		["over its head", Vector2(800, FLOOR - 100), 0, true, false],
		["right behind it", Vector2(600, FLOOR), 0, true, false],
	]:
		var game := _match()
		var arena := game.arena
		arena.platforms.append(Arena.Platform.new(800, FLOOR - 100, 60, Arena.Kind.ROOF))
		var body := Fighter.new(1, 1, case[1], arena)
		body.shielded = case[4]
		game.fighters = [Fighter.new(0, 0, Vector2(100, FLOOR), arena), body]
		arena.dig(SHOT, 21, Ground.YIELD, case[2])
		for tick: int in REV + 40:
			game.step(STEP)
			game.controls.end_tick()
		var points := int(case[2] == 0 and not case[3])
		if (body.hp > 0) != case[3] or body.ko_how != (&"" if case[3] else &"roll"):
			_fail("Someone %s ends up with %d hp, out by '%s'" % [case[0], body.hp, body.ko_how])
		if game.scores[0] != points or game.scores[1]:
			_fail("Someone %s makes it %s, not %d-0" % [case[0], game.scores, points])
		# That's what the shield was for. It doesn't stop the stone.
		if case[4] and (body.shielded or arena.rollers[0].way < 0):
			_fail("A shield is still there, or the stone goes %d" % arena.rollers[0].way)


# A beam digs all along its way and for several ticks. The stone goes the way it was pushed first, once, and another hit
# can still send it back later.
func _check_beam() -> void:
	var arena := _room(Arena.new(7, 2))
	var heard := []
	arena.rolled.connect(func(kind: StringName, _stone: Roller) -> void: heard.append(kind))
	for tick: int in 18:
		for along: int in range(-60, 200, 20):
			arena.dig(LIES + Vector2(along, 0), 21, Ground.YIELD, 2)
		arena.advance(STEP)
	for tick: int in REV:
		arena.advance(STEP)
	if heard.count(&"rev") != 1 or heard.count(&"roll") != 1 or arena.rollers[0].way < 0:
		_fail("A beam from the left wakes the stone %d times and sends it off %d times, and in the end it goes %d" % [
			heard.count(&"rev"), heard.count(&"roll"), arena.rollers[0].way])
	arena.dig(arena.rollers[0].pos + Vector2(44, 0), 21, Ground.YIELD, 2)
	if arena.rollers[0].way > 0:
		_fail("Whoever sent the stone off can't send it back")


# One that's rolling stops and spins before it goes back, and somebody right behind it has that long to get away. If it's hit
# from there it just goes on, for somebody else.
func _check_going_back() -> void:
	for ahead: int in [1, -1]:
		var game := _match()
		var arena := game.arena
		var body := Fighter.new(1, 1, Vector2(100, FLOOR), arena)
		game.fighters = [Fighter.new(0, 0, Vector2(1200, FLOOR), arena), body]
		arena.dig(SHOT, 21, Ground.YIELD, 1)
		for tick: int in REV + 20:
			game.step(STEP)
		var stone := arena.rollers[0]
		var heard := []
		arena.rolled.connect(func(kind: StringName, _stone: Roller) -> void: heard.append(kind))
		body.pos.x = stone.pos.x - 60
		arena.dig(stone.pos + Vector2(44 * ahead, 0), 21, Ground.YIELD, 0)
		var at := stone.pos.x
		for tick: int in roundi(Roller.TURN / STEP) - 2:
			game.step(STEP)
		if absf(stone.pos.x - at) > (1 if ahead > 0 else 100) or (absf(stone.pos.x - at) < 60 and ahead < 0) or body.hp <= 0:
			_fail("Hit from %s, it has gone %.0f px by the time it should go, and leaves %d hp behind it" % [
				"the front" if ahead > 0 else "behind", stone.pos.x - at, body.hp])
		for tick: int in 14:
			game.step(STEP)
		if stone.way != -ahead or stone.digger != 0 or absf(stone.velocity.x) < Roller.SPEED - 1 or (body.hp > 0) != (ahead < 0) \
				or heard != ([&"rev", &"roll"] if ahead > 0 else [&"roll"]):
			_fail("Hit from %s, it does %.0f for %d, leaves %d hp behind it and is heard like this: %s" % [
				"the front" if ahead > 0 else "behind", stone.velocity.x, stone.digger, body.hp, heard])


# A match with one that's rolling and somebody with their feet this far from the top of it.
func _above(off: Vector2) -> Series:
	var game := _match()
	var body := Fighter.new(1, 1, Vector2(1100, FLOOR), game.arena)
	game.fighters = [Fighter.new(0, 0, Vector2(100, FLOOR), game.arena), body]
	game.arena.dig(SHOT, 21, Ground.YIELD, 0)
	for tick: int in REV + 10:
		game.step(STEP)
	body.ground = null # Or the floor takes them back.
	body.pos = game.arena.rollers[0].pos + Vector2(0, -Roller.RADIUS) + off
	return game


# Coming down on one that's rolling throws them off its front and its top. Off its back they just drop.
func _check_bounce() -> void:
	for ahead: float in [-24, 0, 24]:
		var game := _above(Vector2(ahead, -8))
		var body := game.fighters[1]
		body.velocity = Vector2(0, 400)
		var highest := 0.0
		for tick: int in 12:
			game.step(STEP)
			highest = minf(highest, body.velocity.y)
		if body.hp <= 0 or (highest > -400 and ahead >= 0):
			_fail("Coming down %.0f px ahead of its middle leaves %d hp and a speed of %.0f" % [ahead, body.hp, highest])
	# About to fire a Bro-Fu they hang where they are while it rolls along underneath.
	var game := _above(Vector2(24, 6))
	var bounces: Array[int] = []
	game.event.connect(func(kind: StringName, actor: int, _target: int, _at: Vector2, _value: int) -> void:
		if kind == &"boing":
			bounces.append(actor))
	for tick: int in 12:
		game.fighters[1].posing = true
		game.step(STEP)
	if bounces != [1] or game.fighters[1].hp <= 0:
		_fail("One that rolls along under somebody who hangs there throws them off %d times and leaves %d hp" % [bounces.size(), game.fighters[1].hp])


# A dash sends one that lies there off, away from whoever did it, and one that's coming, or about to, back where it came
# from.
func _check_dash() -> void:
	for case: Array in [["lying there", 560, -1], ["about to come", 560, 4], ["coming", 460, REV + 1]]:
		var game := _match()
		var body := Fighter.new(0, 0, Vector2(case[1], FLOOR), game.arena)
		game.fighters = [body, Fighter.new(1, 1, Vector2(1200, FLOOR), game.arena)]
		var arena := game.arena
		if case[2] >= 0:
			arena.dig(LIES + Vector2(44, 0), 21, Ground.YIELD, 1)
		for tick: int in case[2]:
			game.step(STEP)
		game.controls.seats[0].button(Controls.RIGHT, true)
		game.controls.seats[0].button(Controls.DODGE, true)
		for tick: int in REV + 6:
			game.step(STEP)
			game.controls.end_tick()
		if arena.rollers.size() != 1 or arena.rollers[0].velocity.x <= 0 or arena.rollers[0].digger != 0 or body.hp <= 0:
			_fail("Dashing into a stone that's %s leaves %d hp and one doing %.0f for %d" % [case[0], body.hp,
				arena.rollers[0].velocity.x if arena.rollers else 0.0, arena.rollers[0].digger if arena.rollers else -1])
		elif body.pos.x > arena.rollers[0].pos.x:
			_fail("Dashing into a stone that's %s goes right through it" % case[0])


# Few CPUs have time to think when one comes at them, but it has to be worth trying. They send it at a rival on the other
# side of it whenever they can, and never over themselves.
func _check_cpus() -> void:
	var caught := 0
	var sent := 0
	var hits := 0
	var own := 0
	for key: int in 40:
		var game := _match(key)
		game.controls.seats[1].assign(Controls.CPU)
		var body := Fighter.new(1, 1, Vector2(960, FLOOR), game.arena)
		game.fighters = [Fighter.new(0, 0, Vector2(100, FLOOR), game.arena), body]
		var cpu := Cpu.new(key, 1)
		game.arena.dig(SHOT, 21, Ground.YIELD, 0)
		for tick: int in REV + 75:
			cpu.drive(STEP, game, body, game.controls.seats[1])
			game.step(STEP)
			game.controls.end_tick()
		caught += int(body.ko_how == &"roll")

		game = _match(key)
		game.controls.seats[1].assign(Controls.CPU)
		body = Fighter.new(1, 1, Vector2(900, FLOOR), game.arena)
		var rival := Fighter.new(0, 0, Vector2(480, FLOOR), game.arena)
		game.fighters = [rival, body]
		cpu = Cpu.new(key, 1)
		# They take aim for up to three seconds when a match begins.
		for tick: int in 240:
			cpu.drive(STEP, game, body, game.controls.seats[1])
			game.step(STEP)
			game.controls.end_tick()
			# They'd only stand there.
			rival.velocity = Vector2.ZERO
			if rival.hp <= 0 or body.hp <= 0:
				break
		sent += int(game.arena.stones.is_empty())
		hits += int(rival.ko_how == &"roll")
		own += int(body.ko_how == &"roll")
	if caught < 1 or caught > 20 or hits < 3 or own > 1:
		_fail("Of 40 CPUs a stone runs over %d. %d send one off, over their rival %d times and over themselves %d times" % [caught, sent, hits, own])


# What the copies say is where it goes, on real maps, and only as long as the rock stays as it is.
func _check_foresight() -> void:
	const AHEAD := 0.7
	var tried := 0
	var off := 0
	for key: int in range(1, 40):
		var arena := Arena.new(key, 4, Stage.only(&"stones"))
		for middle: Vector2 in arena.stones.duplicate():
			var trial := arena.try_roll(middle, 1)
			if trial != arena.try_roll(middle, 1):
				_fail("Seed %d: nothing has changed, but it tries again" % key)
			var there := trial.at(Roller.REV + AHEAD)
			var stone := arena.shove(middle, 1, 0)
			for tick: int in roundi((Roller.REV + AHEAD) / STEP):
				arena.advance(STEP)
			tried += 1
			off += int(arena.delta(stone.pos, there).length() > Fighter.HALF_WIDTH * 2)
	if tried < 5 or off > tried * 0.1:
		_fail("%d of %d stones go somewhere else than expected" % [off, tried])

	var arena := _room(Arena.new(7, 2))
	Stage.rock(arena, Vector2(720, 440), Vector2(760, FLOOR), Ground.BEDROCK)
	var before := arena.try_roll(LIES, 1).at(Roller.REV + 1.0)
	arena.ground.fill(Rect2i(90, 44, 5, 26), Ground.AIR)
	var after := arena.try_roll(LIES, 1).at(Roller.REV + 1.0)
	if after.x < before.x + 100:
		_fail("With the wall gone it still turns back at x %.0f, not %.0f" % [before.x, after.x])


# They can be turned off. With no other toys on, most maps have one, clear of where people start.
func _check_maps() -> void:
	var rules := Stage.only(&"stones")
	var found := 0
	for key: int in range(1, 25):
		rules.stones = true
		var arena := Arena.new(key, 4, rules)
		found += arena.stones.size()
		if arena.stones.size() > 1:
			_fail("Seed %d has %d stones" % [key, arena.stones.size()])
		for middle: Vector2 in arena.stones:
			for start: Vector2 in arena.spawns:
				if arena.delta(middle, start).length() < Roller.RADIUS + 40:
					_fail("Seed %d: someone starts next to the stone at %s" % [key, middle])
		rules.stones = false
		if Arena.new(key, 4, rules).stones:
			_fail("Seed %d has a stone with the rule off" % key)
	if found < 12:
		_fail("Only %d stones on 24 maps" % found)


# A stone and its arena hold on to each other. That has to end with the map, and with the match.
func _check_letting_go() -> void:
	for last: bool in [false, true]:
		var game := _match()
		game.fighters = [Fighter.new(0, 0, Vector2(100, FLOOR), game.arena), Fighter.new(1, 1, Vector2(200, FLOOR), game.arena)]
		game.arena.try_roll(LIES, 1)
		game.arena.dig(SHOT, 21, Ground.YIELD, 0)
		game.step(STEP)
		var arena: WeakRef = weakref(game.arena)
		if last:
			game = null
		else:
			game.map += 1
			game._open_map()
		if arena.get_ref():
			_fail("An arena stays around after its %s" % ("match" if last else "map"))


func _cell(arena: Arena, point: Vector2) -> int:
	var cell := arena.ground.cell_at(point)
	return cell.y * arena.ground.columns + cell.x


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
