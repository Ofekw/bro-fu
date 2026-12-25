extends SceneTree

# Fighters, shots and debris against rock laid out by hand, so no map change can move it.

const Controls = preload("res://game/controls.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")
const Arena = Series.Arena
const Cast = Series.Cast
const Debris = preload("res://game/debris.gd")
const Fighter = Series.Fighter
const Ground = Arena.Ground
const STEP := 1.0 / 60.0
const CELL := Ground.CELL

var failures := 0


func _initialize() -> void:
	for down: float in [1.0, -1.0]:
		_check_lips(down)
		_check_slopes(down)
		_check_walls(down)
		_check_low_tunnel(down)
		_check_lost_floor(down)
		_check_never_inside(down)
	_check_roof_meets_rock()
	_check_shot_opens_a_way()
	_check_bursts()
	_check_debris()
	print("Terrain checks finished with %d failure(s)" % failures)
	quit(failures)


func _stage(down := 1.0) -> Arena:
	var rules := Arena.Rules.new()
	rules.wide = false
	var arena := Stage.clear(Arena.new(1, 2, rules))
	if down < 0:
		arena.set_world(Arena.Rules.World.FLIP)
		arena.world_left = INF
	return arena


# Lay rock out as if gravity pointed down, then turn it over when it doesn't.
func _fill(arena: Arena, column: int, row: int, across: int, deep: int, material := Ground.DIRT) -> void:
	arena.ground.fill(Rect2i(column, row if arena.down > 0 else 76 - row - deep, across, deep), material)


func _feet(arena: Arena, column: float, row: float) -> Vector2:
	return arena.ground.corner(0, 0) + Vector2(column, row if arena.down > 0 else 76 - row) * CELL


func _run(body: Fighter, seat: Controls.Seat, arena: Arena, ticks: int) -> void:
	for i: int in ticks:
		arena.advance(STEP)
		body.advance(STEP, seat, arena)
		seat.pressed = 0
		_sound(body, arena)


# What must hold on every tick, whatever the pilot is doing.
func _sound(body: Fighter, arena: Arena) -> bool:
	if arena.ground.hits(body.box()):
		_fail("A fighter is inside the rock at %s" % body.pos)
		return false
	if body.ground and body.ground.kind == Arena.Kind.ROCK and not body._on_rock():
		_fail("A fighter is standing on nothing at %s" % body.pos)
		return false
	return true


func _check_lips(down: float) -> void:
	for lip: int in [1, 2, 3]:
		var arena := _stage(down)
		_fill(arena, 0, 50, 160, 10)
		_fill(arena, 30, 50 - lip, 40, lip)
		var seat := Controls.Seat.new(0)
		var body := Fighter.new(0, 0, _feet(arena, 20, 50), arena)
		if not body.ground:
			_fail("A start on rock must be standing")
		seat.button(Controls.RIGHT, true)
		_run(body, seat, arena, 40)
		var over := body.pos.x > 31 * CELL
		if over != (lip <= 2):
			_fail("A lip of %d cells: over it is %s, at %s" % [lip, over, body.pos])
		if over and (not body.ground or absf(body.pos.y - _feet(arena, 0, 50 - lip).y) > 0.01 or absf(body.velocity.x) < 300):
			_fail("A lip of %d cells should not break a run: %s at %s" % [lip, body.velocity, body.pos])
		if over and absf(body.settle) > 0.5:
			_fail("The drawn height should have caught up by now")


func _check_slopes(down: float) -> void:
	# A staircase of single cells is a ramp: no hop at the top, no flight on the way down.
	var arena := _stage(down)
	_fill(arena, 0, 60, 160, 8)
	for i: int in 12:
		_fill(arena, 40 + i, 60 - i - 1, 36 - i, 1)
		_fill(arena, 76, 60 - i - 1, 12 - i, 1)
	var seat := Controls.Seat.new(0)
	var body := Fighter.new(0, 0, _feet(arena, 30, 60), arena)
	seat.button(Controls.RIGHT, true)
	var peak := 60.0
	for i: int in 120:
		_run(body, seat, arena, 1)
		if not body.ground:
			_fail("A runner left the slope at %s" % body.pos)
			return
		if absf(body.settle) > 14:
			_fail("The drawn body lags %f px behind the slope" % body.settle)
			return
		peak = minf(peak, 60 - (_feet(arena, 0, 60).y - body.pos.y) * down / CELL)
	if peak != 48 or body.pos.x < 90 * CELL:
		_fail("The run should cross the hill: peak %s, ended at %s" % [peak, body.pos])


func _check_walls(down: float) -> void:
	var arena := _stage(down)
	_fill(arena, 0, 60, 160, 8)
	_fill(arena, 40, 20, 10, 40)
	var seat := Controls.Seat.new(0)
	var body := Fighter.new(0, 0, _feet(arena, 36, 60), arena)
	seat.button(Controls.RIGHT, true)
	_run(body, seat, arena, 20)
	if body.pos.x != 40 * CELL - Fighter.HALF_WIDTH or not body.ground:
		_fail("Running into a wall should stop flush against it, got %s" % body.pos)
	seat.button(Controls.JUMP, true)
	_run(body, seat, arena, 1)
	seat.button(Controls.JUMP, false)
	var gripped := 0
	for i: int in 60:
		_run(body, seat, arena, 1)
		gripped += int(body.gripping)
	if gripped < 20:
		_fail("Holding toward a rock wall in the air should grip it, gripped %d ticks" % gripped)
	seat.button(Controls.JUMP, true)
	_run(body, seat, arena, 1)
	if body.velocity.x >= -300 or body.velocity.y * down >= 0:
		_fail("Jump beside a rock wall should kick off it, got %s" % body.velocity)


func _check_low_tunnel(down: float) -> void:
	# A tunnel exactly as tall as a fighter can be run, dashed and jumped in.
	for action: int in [0, Controls.DODGE, Controls.JUMP]:
		var arena := _stage(down)
		_fill(arena, 0, 50, 160, 10)
		_fill(arena, 30, 36, 40, 10)
		var seat := Controls.Seat.new(0)
		var body := Fighter.new(0, 0, _feet(arena, 26, 50), arena)
		seat.button(Controls.RIGHT, true)
		_run(body, seat, arena, 14)
		if action:
			seat.button(action, true)
		_run(body, seat, arena, 60)
		if body.pos.x < 72 * CELL or not body.ground:
			_fail("Action %d got stuck in a low tunnel at %s" % [action, body.pos])


func _check_lost_floor(down: float) -> void:
	var arena := _stage(down)
	_fill(arena, 0, 50, 160, 3)
	_fill(arena, 0, 64, 160, 6)
	var seat := Controls.Seat.new(0)
	var body := Fighter.new(0, 0, _feet(arena, 40, 50), arena)
	seat.button(Controls.DROP, true)
	_run(body, seat, arena, 10)
	if not body.ground or body.pos != _feet(arena, 40, 50):
		_fail("Drop must not pass through rock, got %s" % body.pos)
	arena.ground.dig(body.pos, 28)
	_run(body, seat, arena, 1)
	if body.ground:
		_fail("Shooting the floor away should drop whoever is on it")
	_run(body, seat, arena, 40)
	if not body.ground or body.pos.y != _feet(arena, 40, 64).y:
		_fail("The fall should end on the rock below, got %s" % body.pos)


# Random pilots in random rock that keeps being dug away. Nobody may ever end up inside it.
func _check_never_inside(down: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 41 if down > 0 else 42
	var stood := 0
	var moved := 0.0
	for trial: int in 60:
		var arena := _stage(down)
		for i: int in 70:
			_fill(arena, dice.randi_range(0, 159), dice.randi_range(0, 75), dice.randi_range(2, 22), dice.randi_range(1, 9), dice.randi_range(1, 3))
		for i: int in 6:
			arena.platforms.append(Arena.Platform.new(dice.randi_range(0, 1280), Arena.TOP + dice.randi_range(0, 600), 160, Arena.Kind.ROOF))
		var spot := _feet(arena, 80, 38)
		arena.ground.dig(spot, 90)
		arena.ground.fill(Rect2i(Vector2i((spot - arena.ground.origin) / CELL) - Vector2i(3, 4), Vector2i(6, 8)), 0)
		var seat := Controls.Seat.new(0)
		var body := Fighter.new(0, 0, spot, arena)
		for tick: int in 400:
			for action: int in [Controls.LEFT, Controls.RIGHT, Controls.JUMP, Controls.DODGE, Controls.DROP]:
				if dice.randf() < (0.04 if action in [Controls.LEFT, Controls.RIGHT] else 0.08):
					seat.button(action, not seat.held & action)
			if dice.randf() < 0.05:
				arena.ground.dig(body.center() + Vector2.from_angle(dice.randf_range(0, TAU)) * 40, 28)
			var before := body.pos
			arena.advance(STEP)
			body.advance(STEP, seat, arena)
			seat.pressed = 0
			moved += arena.delta(before, body.pos).length()
			stood += int(body.ground != null)
			if not _sound(body, arena):
				_fail("Trial %d, tick %d, from %s" % [trial, tick, before])
				return
	if stood < 4000 or moved < 40000:
		_fail("The pilots stood for %d ticks and moved %d px, too little to prove anything" % [stood, moved])


func _check_roof_meets_rock() -> void:
	# Walking between a roof and rock at the same height never drops or lifts anyone.
	var arena := _stage()
	_fill(arena, 0, 50, 60, 6)
	var roof := Arena.Platform.new(560, _feet(arena, 0, 50).y, 160, Arena.Kind.ROOF)
	arena.platforms.append(roof)
	var seat := Controls.Seat.new(0)
	var body := Fighter.new(0, 0, _feet(arena, 50, 50), arena)
	for way: int in [Controls.RIGHT, Controls.LEFT]:
		seat.button(way, true)
		for i: int in 34:
			_run(body, seat, arena, 1)
			if not body.ground or body.pos.y != roof.pos.y:
				_fail("The seam between a roof and rock moved a runner to %s" % body.pos)
				return
		if (way == Controls.RIGHT) != (body.ground == roof):
			_fail("Expected the runner to change footing, now at %s" % body.pos)
		seat.button(way, false)
	# Drop from a roof lying on rock goes nowhere, and from its open end it works.
	body = Fighter.new(0, 0, Vector2(482, roof.pos.y), arena)
	seat.button(Controls.DROP, true)
	_run(body, seat, arena, 2)
	if body.pos.y != roof.pos.y:
		_fail("Drop pushed a fighter into the rock under a roof")
	body = Fighter.new(0, 0, Vector2(600, roof.pos.y), arena)
	seat.button(Controls.DROP, false)
	seat.button(Controls.DROP, true)
	_run(body, seat, arena, 2)
	if body.pos.y <= roof.pos.y:
		_fail("Drop should still pass through the open end of a roof")


func _match(arena: Arena, at: Array[Vector2]) -> Series:
	var controls := Controls.new()
	controls.seats[0].assign(0)
	controls.seats[1].assign(1)
	var game := Series.new(controls, 1, Series.Mode.LAST, arena.rules)
	game.arena = arena
	for i: int in 2:
		game.fighters[i] = Fighter.new(i, i, at[i], arena)
	game.phase = Series.Phase.PLAY
	return game


func _fire(game: Series, id: int, heading: Vector2, ticks: int) -> void:
	game.fighters[id].aim = heading
	Cast.fire(game.fighters[id], game.pulses)
	for i: int in ticks:
		game._resolve_pulses(STEP)


func _check_shot_opens_a_way() -> void:
	for action: int in [0, Controls.DODGE]:
		for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
			var arena := _stage()
			_fill(arena, 0, 50, 160, 10)
			_fill(arena, 78, 20, 4, 30)
			var start := _feet(arena, 80 - 14 * heading.x, 50)
			var game := _match(arena, [start, _feet(arena, 5, 50)] as Array[Vector2])
			var holes: Array[Vector2] = []
			game.event.connect(func(kind: StringName, actor: int, _target: int, at: Vector2, value: int) -> void:
				if kind == &"dig" and actor == 0 and value == 28:
					holes.append(at))
			_fire(game, 0, heading, 40)
			if holes.size() != 1:
				_fail("One shot at a wall should dig exactly one hole, got %s" % [holes])
				return
			var seat := Controls.Seat.new(0)
			seat.button(Controls.RIGHT if heading.x > 0 else Controls.LEFT, true)
			_run(game.fighters[0], seat, arena, 8)
			if action:
				seat.button(action, true)
			_run(game.fighters[0], seat, arena, 40)
			if (game.fighters[0].pos.x - 80 * CELL) * heading.x < 5 * CELL:
				_fail("One shot should open a way through a wall 4 cells thick, stopped at %s" % game.fighters[0].pos)
	# Firing along the floor leaves it alone, and bedrock shrugs off everything.
	var flat := _stage()
	_fill(flat, 0, 50, 160, 10)
	_fill(flat, 90, 20, 6, 30, Ground.BEDROCK)
	var before := flat.ground.cells.duplicate()
	var bout := _match(flat, [_feet(flat, 80, 50), _feet(flat, 5, 50)] as Array[Vector2])
	_fire(bout, 0, Vector2.LEFT, 70)
	if flat.ground.cells != before:
		_fail("A level shot should not chew the floor it flies over")
	flat.ground.changes.clear()
	bout.fighters[0].cooldown = 0
	bout.event.connect(func(kind: StringName, _actor: int, _target: int, at: Vector2, _value: int) -> void:
		if kind == &"dig" and at.x > 88 * CELL:
			for row: int in range(20, 50):
				if flat.ground.value(90, row) != Ground.BEDROCK:
					_fail("A shot broke bedrock at row %d" % row))
	_fire(bout, 0, Vector2.RIGHT, 40)
	# Point blank, the shot starts inside the wall and still digs it.
	var close := _stage()
	_fill(close, 0, 50, 160, 10)
	_fill(close, 80, 20, 4, 30)
	var near := _match(close, [Vector2(80 * CELL - Fighter.HALF_WIDTH, _feet(close, 0, 50).y), _feet(close, 5, 50)] as Array[Vector2])
	_fire(near, 0, Vector2.RIGHT, 2)
	if close.ground.value(80, 47) != Ground.AIR:
		_fail("A shot fired against the wall should still dig it")


func _check_bursts() -> void:
	# A comet and a late fee go off in open air and take the rock around them, once.
	for family: int in [Cast.Family.COMET, Cast.Family.LAG]:
		var arena := _stage()
		_fill(arena, 0, 50, 160, 10)
		_fill(arena, 0, 24, 160, 6)
		var game := _match(arena, [_feet(arena, 40, 50), _feet(arena, 150, 50)] as Array[Vector2])
		var digs: Array[int] = []
		game.event.connect(func(kind: StringName, _actor: int, _target: int, _at: Vector2, value: int) -> void:
			if kind == &"dig":
				digs.append(value))
		# The FAN pattern would add two more shots. HEAVY adds none.
		game.fighters[0].power = family
		_fire(game, 0, Vector2(1, -0.16).normalized(), 90)
		if digs.size() != 1 or digs[0] < 50:
			_fail("Family %d should open one big hole, got %s" % [family, digs])


func _check_debris() -> void:
	var arena := _stage()
	_fill(arena, 0, 50, 160, 10)
	var debris := Debris.new()
	debris.reset(3)
	debris.burst(_feet(arena, 80, 46), 0, Vector2.RIGHT)
	for i: int in 90:
		debris.advance(STEP, arena, false)
		for bit: Debris.Bit in debris.bits:
			if bit.kind != Debris.Kind.SPARK and arena.ground.at(bit.pos):
				_fail("A %s fell into the rock at %s" % [Debris.Kind.keys()[bit.kind], bit.pos])
				return
	var stains := debris.splashes.size()
	if stains < 40:
		_fail("Oil should stain the rock it lands on, got %d stains" % stains)
	arena.ground.dig(_feet(arena, 84, 50), 60)
	debris.advance(STEP, arena, false)
	var left := debris.splashes.filter(func(mark: Debris.Splash) -> bool: return mark.panel.solid).size()
	if left >= stains:
		_fail("A stain must go when the rock under it does")
	debris.reset(3)
	debris.rubble(Vector2.ZERO, 28, func(at: Vector2) -> Color:
		return Color.WHITE if absf(at.y) < 3 else Color.RED if at.y < 0 else Color.BLUE, 1)
	var colors := debris.bits.map(func(bit: Debris.Bit) -> Color: return bit.tint)
	if colors.has(Color.WHITE) or not colors.has(Color.RED) or not colors.has(Color.BLUE):
		_fail("Rubble should come in the colours of the layers it broke off, and never glow like the seam between them")


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
