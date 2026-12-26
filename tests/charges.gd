extends SceneTree

# Explosive charges in the rock: where maps put them, what lights one, and what its blast does to whom.

const Arena = preload("res://game/arena.gd")
const Blast = preload("res://game/blast.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Foresight = preload("res://game/foresight.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")
const Charge = Arena.Charge
const Ground = Arena.Ground

const STEP := 1.0 / 60
const FLOOR := Stage.FLOOR
const NORMAL := Rules.World.NORMAL
const SWING := Rules.World.SWING
const ROLL := Rules.World.ROLL
# The wall in the test room starts here. Its charge is on this side of it, 44 px above the floor.
const WALL := 640.0
const SPOT := Vector2(634, 604)
# The tick on which one goes off if it was lit before the first.
const BANG := 45

var failures := 0


func _initialize() -> void:
	_check_maps()
	_check_lighting()
	_check_stopping()
	_check_blast()
	_check_fling()
	_check_chain()
	_check_turns()
	_check_foresight()
	_check_fleeing()
	_check_using()
	print("Charge checks finished with %d failure(s)" % failures)
	quit(failures)


# Without the rule there are none. With it, the rest of the map stays exactly the same.
func _check_maps() -> void:
	for wide: bool in [true, false]:
		var total := 0
		var none := 0
		for key: int in 10:
			var plain := Rules.new()
			plain.charges = false
			plain.wide = wide
			var charged := Rules.new()
			charged.wide = wide
			charged.charges = true
			var before := Arena.new(key, 4, plain)
			var arena := Arena.new(key, 4, charged)
			for effect: Rules.World in [NORMAL, SWING, ROLL]:
				var old := before.other_side(effect)
				var side := arena.other_side(effect)
				if old.charges:
					_fail("Seed %d has charges without the rule" % key)
				for field: StringName in [&"spawns", &"pods", &"doors", &"spikes"]:
					if old.get(field) != side.get(field):
						_fail("Seed %d: with charges, the %s of side %d are different" % [key, field, effect])
				if old.ground.cells != side.ground.cells:
					_fail("Seed %d: with charges, the rock of side %d is different" % [key, effect])
				total += side.charges.size()
				none += int(side.charges.is_empty())
				for charge: Charge in side.charges:
					if side.ground.cells[charge.cell] not in [Ground.DIRT, Ground.ROCK]:
						_fail("Seed %d: the charge at %s has nothing to blow up" % [key, charge.pos])
					if side.ground.hits(Rect2(charge.pos, Vector2.ZERO).grow(Charge.CLEAR - 0.5)):
						_fail("Seed %d: the charge at %s is inside the rock" % [key, charge.pos])
					for start: Vector2 in side.spawns:
						if arena.delta(start - Vector2(0, Fighter.HALF_HEIGHT), charge.pos).length() < Blast.REACH + Cast.Pulse.TARGET_RADIUS:
							_fail("Seed %d: someone starts right beside the charge at %s" % [key, charge.pos])
		print("%s: %d charges on 30 sides, none on %d of them" % ["Wide" if wide else "Compact", total, none])
		if total < 30 or none > 9:
			_fail("There are too few charges")


# A floor, and a wall to shoot at with a charge on its left face.
func _room(arena: Arena, material := Ground.DIRT, thick := 96.0) -> void:
	Stage.clear(arena)
	# Nothing here is on the back of anything.
	arena._sides.erase(ROLL)
	Stage.rock(arena, Vector2(0, FLOOR), Vector2(1280, FLOOR + 24))
	Stage.rock(arena, Vector2(WALL, 440), Vector2(WALL + thick, FLOOR), material)
	arena.ground.settle()
	_stick(arena, SPOT.y)


func _stick(arena: Arena, height: float) -> void:
	var cell := arena.ground.cell_at(Vector2(WALL + 4, height))
	arena.charges.append(Charge.new(arena.ground, cell.x, cell.y, Vector2i.LEFT))


# Everyone stands at the far end of that room.
func _match(seats := 2, material := Ground.DIRT, thick := 96.0) -> Series:
	var controls := Controls.new()
	for seat: int in seats:
		controls.seats[seat].assign(seat)
	var game := Series.new(controls, 91, Series.Mode.SLAYER)
	_room(game.arena, material, thick)
	game.bros.clear()
	game.fighters.clear()
	for seat: int in seats:
		game.fighters.append(Fighter.new(seat, game.side_of(seat), Vector2(60 + seat * 40, FLOOR), game.arena))
	game.phase = Series.Phase.PLAY
	return game


func _step(game: Series, ticks := 1) -> void:
	for tick: int in ticks:
		game.step(STEP)
		game.controls.end_tick()


# Everything that happens from here on: what, who did it, whom to and how. The fire is drawn round the blast behind it.
func _listen(game: Series) -> Array[Array]:
	var heard: Array[Array] = []
	game.event.connect(func(kind: StringName, actor: int, target: int, _point: Vector2, _value: int) -> void:
		if kind in [&"fuse", &"blast"] and game.cause is not Blast:
			_fail("Nobody can tell which blast that %s was" % kind)
		heard.append([kind, actor, target, game.how]))
	return heard


# Who did all the things of one kind.
func _by(heard: Array[Array], kind: StringName) -> Array:
	return heard.filter(func(told: Array) -> bool: return told[0] == kind).map(func(told: Array) -> int: return told[1])


func _shoot(game: Series, from: Vector2, way := Vector2.RIGHT) -> void:
	game.pulses.append(Cast.Pulse.new(game.fighters[1], from, way))


# Cut the wall off right above the floor.
func _undercut(game: Series) -> void:
	for step: int in 13:
		game.arena.dig(Vector2(WALL + 8 * step, FLOOR - 8), 9, Ground.YIELD, 1)


# Shoot down something hanging from the ceiling right above it.
func _drop_rock(game: Series) -> void:
	Stage.rock(game.arena, Vector2(WALL - 40, 88), Vector2(WALL, 96))
	Stage.rock(game.arena, Vector2(WALL - 40, 96), Vector2(WALL, 400), Ground.DIRT)
	game.arena.ground.settle()
	game.arena.dig(Vector2(WALL - 20, 300), 26, Ground.YIELD, 1)


func _check_lighting() -> void:
	for case: Array in [
		# What happens, who that makes the one who lit it, and whether it's still there afterwards.
		["a shot into it", func(game: Series) -> void: _shoot(game, Vector2(500, SPOT.y)), [1], false],
		["a shot into the wall right below it", func(game: Series) -> void: _shoot(game, Vector2(500, SPOT.y + 28)), [1], false],
		["a shot into the wall well above it", func(game: Series) -> void: _shoot(game, Vector2(500, SPOT.y - 80)), [], true],
		["a shot into the back of the wall", func(game: Series) -> void: _shoot(game, Vector2(800, SPOT.y), Vector2.LEFT), [], true],
		["a big hole behind it", func(game: Series) -> void: game.arena.dig(SPOT + Vector2(50, 0), 40, Ground.YIELD, 1), [1], false],
		["a hole that's nobody's", func(game: Series) -> void: game.arena.dig(SPOT + Vector2(20, 0), 20), [], false],
		["rock making way for someone", func(game: Series) -> void: game.arena.dig(SPOT + Vector2(20, 0), 20, Ground.MAKE_WAY, 1), [], false],
		["the wall coming loose", _undercut, [1], false],
		["rock falling on it", _drop_rock, [1], false],
	]:
		var game := _match()
		var heard := _listen(game)
		case[1].call(game)
		_step(game, 150)
		if _by(heard, &"fuse") != case[2] or _by(heard, &"blast") != case[2]:
			_fail("After %s, it was lit by %s and went off for %s" % [case[0], _by(heard, &"fuse"), _by(heard, &"blast")])
		if game.arena.charges.is_empty() == case[3]:
			_fail("After %s, %d charges are left" % [case[0], game.arena.charges.size()])


# A shot into a charge is used up there. The rock behind it holds until that goes off, and then there's a big hole.
func _check_stopping() -> void:
	for phase: int in 6:
		var game := _match()
		var rock := game.arena.ground
		var before := rock.cells.duplicate()
		_shoot(game, Vector2(500 + phase * 3, SPOT.y))
		var burning := 0
		var dug := 0
		for tick: int in 120:
			_step(game)
			burning += int(game.pulses.any(func(pulse: Cast.Pulse) -> bool: return pulse is Blast))
			if rock.cells != before and not dug:
				dug = burning
		if dug != BANG + 1 or burning != 57:
			_fail("The rock went %d ticks after it was lit, and all was over after %d" % [dug, burning])
		if rock.hits(Rect2(SPOT + Vector2(40, -2), Vector2(4, 4))) or not rock.hits(Rect2(SPOT + Vector2(56, -2), Vector2(4, 4))):
			_fail("The hole it leaves is the wrong size")


# Everyone it reaches is hit, but it only counts for getting a rival.
func _check_blast() -> void:
	const NEAR := Vector2(-50, 28)
	for case: Array in [
		# Who's there and where, who lit it, whether that's a knockout, how many points it brings, and what's special.
		["a rival", NEAR, 1, true, 1, &""],
		["a rival at the edge", Vector2(-75, 28), 1, true, 1, &""],
		["a rival just outside", Vector2(-86, 28), 1, false, 0, &""],
		["whoever lit it", NEAR, 0, true, 0, &""],
		["a teammate", NEAR, 2, true, 0, &""],
		["a rival with a shield", NEAR, 1, false, 0, &"shield"],
		["a rival in the middle of a dash", NEAR, 1, false, 0, &"dash"],
		["a rival after the round", NEAR, 1, false, 0, &"late"],
		["a rival behind a thin wall", Vector2(48, 28), 1, true, 1, &"dirt"],
		["a rival behind bedrock", Vector2(48, 28), 1, false, 0, &"bedrock"],
	]:
		var thin: bool = case[5] in [&"dirt", &"bedrock"]
		var game := _match(4, Ground.BEDROCK if case[5] == &"bedrock" else Ground.DIRT, 32.0 if thin else 96.0)
		var heard := _listen(game)
		var body := game.fighters[0]
		body.center_on(SPOT + case[1])
		body.shielded = case[5] == &"shield"
		game.arena.set_off(game.arena.charges[0], case[2])
		for tick: int in 80:
			if case[5] == &"dash" and tick == BANG - 1:
				body.dash = 0.1
			if case[5] == &"late" and tick == BANG - 10:
				game.phase = Series.Phase.RESULT
				game.clock = 0.0
			_step(game)
		if (body.hp <= 0) != case[3] or body.shielded:
			_fail("When it goes off, %s is left with %d hp" % [case[0], body.hp])
		var told := heard.filter(func(entry: Array) -> bool: return entry[0] == &"ko")
		if told != ([[&"ko", case[2] if case[4] else -1, 0, &"blast"]] if case[3] else []):
			_fail("When it goes off, what's heard about %s is %s" % [case[0], told])
		if game.scores[game.side_of(case[2])] != case[4] or game.scores[1 - game.side_of(case[2])]:
			_fail("When it goes off, %s brings the score to %s" % [case[0], game.scores])


# Everyone around the ring flies away from it, whoever lit it. That hurts nobody and brings nothing.
func _check_fling() -> void:
	for case: Array in [
		# Who's there and where, who lit it, how far they get at least, and what's special. Nothing means they stay.
		["a rival right outside", Vector2(-86, 28), 1, 250, &""],
		["a rival further out", Vector2(-160, 28), 1, 120, &""],
		["whoever lit it", Vector2(-86, 28), 0, 250, &""],
		["a teammate", Vector2(-86, 28), 2, 250, &""],
		["a rival a long way off", Vector2(-215, 28), 1, 0, &""],
		["a rival in the middle of a dash", Vector2(-86, 28), 1, 0, &"dash"],
		["a rival whose shield broke", Vector2(-50, 28), 1, 250, &"shield"],
		["a rival in there after the round", Vector2(-50, 28), 1, 250, &"late"],
		["a rival in there behind bedrock", Vector2(48, 28), 1, 0, &"bedrock"],
	]:
		var stone: bool = case[4] == &"bedrock"
		var game := _match(4, Ground.BEDROCK if stone else Ground.DIRT, 32.0 if stone else 96.0)
		var heard := _listen(game)
		var body := game.fighters[0]
		body.center_on(SPOT + case[1])
		body.shielded = case[4] == &"shield"
		game.arena.set_off(game.arena.charges[0], case[2])
		if case[4] == &"late":
			_step(game, BANG - 10)
			game.phase = Series.Phase.RESULT
			game.clock = 0.0
			_step(game, 9)
		else:
			_step(game, BANG - 1)
		var from := body.pos
		if case[4] == &"dash":
			body.dash = 0.1
			body.dash_way = Vector2.LEFT
		var far := 0.0
		var high := 0.0
		for tick: int in 60:
			_step(game)
			if body.ground and tick > 2:
				break
			far = from.x - body.pos.x
			high = maxf(high, from.y - body.pos.y)
		var told := heard.filter(func(entry: Array) -> bool: return entry[0] == &"fling" and entry[2] == 0)
		if told.size() != int(case[3] > 0) or (told and told[0][1] != case[2]):
			_fail("When it goes off, what's heard about %s flying is %s" % [case[0], told])
		if body.hp <= 0 or game.scores.any(func(score: int) -> bool: return score != 0):
			_fail("When it goes off, %s is left with %d hp, and the score is %s" % [case[0], body.hp, game.scores])
		if case[3] and (far < case[3] or high < 20):
			_fail("When it goes off, %s only gets %.0f px away and %.0f px up" % [case[0], far, high])
	# Right below it in the air, away from it and up cancel out. They fly off sideways then.
	var game := _match()
	var body := game.fighters[0]
	body.pos = Vector2(300, 300)
	body.find_footing()
	body.fling(Vector2(0, 900))
	_step(game, 10)
	if not absf(body.pos.x - 300) > 80:
		_fail("In the air right below it, someone flies from (300, 300) to %s" % body.pos)


# One lights the next if it reaches that far, and all of it is down to whoever lit the first.
func _check_chain() -> void:
	for case: Array in [[80.0, [1, 1]], [96.0, [1]]]:
		var game := _match()
		var heard := _listen(game)
		_stick(game.arena, SPOT.y - case[0])
		game.arena.set_off(game.arena.charges[0], 1)
		_step(game, 150)
		if _by(heard, &"fuse") != case[1] or _by(heard, &"blast") != case[1]:
			_fail("With another one %d px away, these were lit: %s, and these went off: %s" % [case[0], _by(heard, &"fuse"), _by(heard, &"blast")])


# Every side of the rock has its own. One that's burning goes out as it starts to turn.
func _check_turns() -> void:
	var rules := Rules.new()
	rules.charges = true
	var turned := 0
	for key: int in range(100, 106):
		for effect: Rules.World in [SWING, ROLL]:
			var controls := Controls.new()
			for seat: int in 2:
				controls.seats[seat].assign(seat)
			var game := Series.new(controls, key, Series.Mode.SLAYER, rules)
			var arena := game.arena
			if not arena.charges:
				continue
			turned += 1
			game.phase = Series.Phase.PLAY
			var heard := _listen(game)
			var here := arena.charges.slice(1)
			var there := arena.other_side(effect).charges.duplicate()
			arena.set_off(arena.charges[0], 1)
			_step(game, 10)
			game._change_world(effect, game.fighters[0])
			_step(game, 200)
			if arena.turn or arena.world != effect or arena.charges != there:
				_fail("Seed %d: side %d hasn't got its own charges" % [key, effect])
			if _by(heard, &"fuse") != [1] or _by(heard, &"blast"):
				_fail("Seed %d: one went on burning while the rock turned" % key)
			arena.set_world(NORMAL)
			if arena.charges != here:
				_fail("Seed %d: back again, %d charges are left of %d" % [key, arena.charges.size(), here.size()])
	if turned < 6:
		_fail("Only %d turns had a charge to put out" % turned)


# CPUs look ahead to stay out of a blast. That's worth nothing if a fighter doesn't move the way it says.
func _check_foresight() -> void:
	for case: Array in [
		# What they do, where they start, what they hold and press for it, and which way they point.
		["run", Vector2(300, FLOOR), Controls.RIGHT, 0, Vector2.ZERO],
		["fly from a blast", Vector2(300, FLOOR), 0, 0, Vector2.ZERO],
		["fly from a blast into a wall", Vector2(520, FLOOR), 0, 0, Vector2.ZERO],
		["run up a wall", Vector2(560, FLOOR), Controls.RIGHT, 0, Vector2.ZERO],
		["run off a wall", Vector2(660, 440), Controls.LEFT, 0, Vector2.ZERO],
		["fall", Vector2(300, 300), 0, 0, Vector2.ZERO],
		["jump", Vector2(300, FLOOR), Controls.RIGHT | Controls.JUMP, Controls.JUMP, Vector2.ZERO],
		["dash", Vector2(300, FLOOR), Controls.RIGHT, Controls.DODGE, Vector2.RIGHT],
		["dash into a wall", Vector2(560, FLOOR), Controls.RIGHT, Controls.DODGE, Vector2.RIGHT],
		["dash up", Vector2(300, FLOOR), 0, Controls.DODGE, Vector2.UP],
		["dive", Vector2(300, 300), 0, Controls.DROP, Vector2.ZERO],
	]:
		var game := _match()
		var body := game.fighters[1]
		var seat := game.controls.seats[1]
		seat.assign(Controls.CPU)
		body.pos = case[1]
		body.find_footing()
		_step(game, 2)
		seat.held = case[2]
		seat.pressed = case[3]
		seat.bearing = case[4]
		if case[0].begins_with("fly"):
			body.fling(Vector2(800, 0))
		var ahead := Foresight.new(body, seat, 0.9)
		var worst := 0.0
		for tick: int in 54:
			_step(game)
			worst = maxf(worst, game.arena.delta(ahead.at((tick + 1) * STEP), body.center()).length())
		print("They %s, and the look ahead is up to %.0f px off" % [case[0], worst])
		if worst > 20:
			_fail("When they %s, the look ahead is %.0f px off" % [case[0], worst])


# CPUs see one burning and get out of its ring. Standing still in there is a certain knockout, so most have to get
# away, but it has to be worth trying. Nobody blows themselves up.
func _check_fleeing() -> void:
	var cases: Array[Array] = [
		# Where it starts, how fast it's falling, and where its rival is. Who lit the charge and how long ago. How many
		# of 40 may be knocked out. It stays put to shoot at a rival it can see. If there's a wall in between, its way
		# there leads past the charge.
		["beside a rival's charge", Vector2(600, FLOOR), 0, 490, 0, 0.0, 6, 26],
		["on its way past one", Vector2(440, FLOOR), 0, 900, 0, 0.0, 0, 10],
		["beside its own", Vector2(600, FLOOR), 0, 490, 1, 0.0, 0, 1],
		["on its way past its own", Vector2(480, FLOOR), 0, 900, 1, 0.5, 0, 1],
		["falling past its own", Vector2(610, 520), 500, 490, 1, 0.3, 0, 1],
		["high above its own", Vector2(620, 400), 0, 900, 1, 0.2, 0, 1],
	]
	for case: Array in cases:
		var hits := 0
		for key: int in 40:
			var game := _match(2, Ground.BEDROCK)
			var seat := game.controls.seats[1]
			seat.assign(Controls.CPU)
			game.fighters[0].pos.x = case[3]
			game.fighters[1].pos = case[1]
			game.fighters[1].find_footing()
			game.fighters[1].velocity.y = case[2]
			game.arena.set_off(game.arena.charges[0], case[4])
			_step(game)
			game.pulses.back().age = case[5]
			var cpu := Cpu.new(key, 1)
			for tick: int in 90:
				cpu.drive(STEP, game, game.fighters[1], seat)
				_step(game)
			hits += int(game.fighters[1].ko_how == &"blast")
		print("Blown up %s: %d of 40" % [case[0], hits])
		if hits < case[6] or hits > case[7]:
			_fail("%d of 40 CPUs are blown up %s, not %d to %d" % [hits, case[0], case[6], case[7]])


# They light one, too, when they can't see the rival who's beside it, but never with a teammate in there.
func _check_using() -> void:
	const PERCH := Vector2(300, 584)
	for case: Array in [["beside a rival", 2, 34, 40], ["beside a rival and a teammate", 4, 0, 0]]:
		var lit := 0
		var hits := 0
		for key: int in 40:
			var game := _match(case[1], Ground.BEDROCK)
			var seat := game.controls.seats[1]
			seat.assign(Controls.CPU)
			# From up there it sees the charge, but not who's behind the block. The charge is high enough up for no
			# shot at them to come near it.
			Stage.rock(game.arena, Vector2(280, PERCH.y), Vector2(320, FLOOR))
			Stage.rock(game.arena, Vector2(560, PERCH.y), Vector2(576, FLOOR))
			game.arena.ground.settle()
			game.arena.charges.clear()
			_stick(game.arena, SPOT.y - 32)
			game.fighters[0].pos.x = 600
			if case[1] == 4:
				# The other rival is a long way off, behind the wall.
				game.fighters[2].pos.x = 1000
				game.fighters[3].pos.x = 590
			var body := game.fighters[1]
			var cpu := Cpu.new(key, 1)
			for tick: int in 300:
				body.pos = PERCH
				body.velocity = Vector2.ZERO
				cpu.drive(STEP, game, body, seat)
				_step(game)
				if game.fighters[0].hp <= 0:
					break
			lit += int(game.arena.charges.is_empty())
			hits += int(game.fighters[0].ko_how == &"blast")
		print("CPUs lit a charge %s: %d of 40, and it got the rival: %d" % [case[0], lit, hits])
		if lit < case[2] or lit > case[3] or hits < lit * 0.9:
			_fail("%d of 40 CPUs light a charge %s and %d get their rival, not %d to %d" % [lit, case[0], hits, case[2], case[3]])


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
