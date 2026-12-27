extends SceneTree
# How the CPUs find their way: the search on hand-built ground, then real walks on real maps.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Ground = preload("res://game/ground.gd")
const Paths = preload("res://game/paths.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")

const STEP := 1.0 / 60

var _failed := false


# A CPU with nowhere to be but where it's told, and nobody to fight.
class Walker extends Cpu:
	func walk(game: Series, body: Fighter, seat: Controls.Seat, feet: Vector2) -> void:
		_reaction -= STEP
		_jump_time -= STEP
		_alight(body)
		_watch(STEP)
		seat.button(Controls.JUMP, _jump_time > 0)
		seat.button(Controls.DODGE, false)
		seat.button(Controls.DROP, false)
		if _reaction > 0:
			if _shove_left > 0:
				_barge(body, seat)
			elif _leg.is_finite():
				_hold_course(body, seat)
			return
		_think()
		_steer(game, body, seat, _trek(game.arena, body, feet), true, false)


func _initialize() -> void:
	_check_gaps()
	_check_walls()
	_check_ceiling()
	_check_pads()
	_check_waiting()
	_check_ropes()
	_check_pits()
	_check_walks()
	_check_launching()
	_check_breaking_out()
	_check_digging()
	quit(int(_failed))


func _check_gaps() -> void:
	# Two islands, too far apart to jump and too high to climb back up to.
	var board := Ground.new(Vector2.ZERO, 160, 120)
	_block(board, Rect2i(0, 20, 8, 2))
	_block(board, Rect2i(40, 20, 8, 2))
	_block(board, Rect2i(0, 58, 80, 2))
	var paths := Paths.new(board)
	var here := _stand(paths, 2, 20)
	var there := _stand(paths, 44, 20)
	if paths.field(_stand(paths, 6, 20))[here] != 4 * Paths.SIDE:
		_fail("Four steps along the level should cost four steps")
	if paths.field(there)[here] < Paths.NONE:
		_fail("The search crossed a gap no jump can")
	paths.add(Arena.Platform.new(24 * Paths.STEP, 20 * Paths.STEP, 96, Arena.Kind.ROOF))
	if paths.field(there)[here] >= Paths.NONE:
		_fail("A slab halfway should make the gap two easy jumps")
	if paths.rise(paths.columns, 58 * paths.columns) != 3:
		_fail("Up through the top edge is a short climb, not a long drop")


func _check_walls() -> void:
	# Two rooms with dirt between them, sealed by bedrock everywhere else.
	var board := _rooms(Ground.DIRT)
	var paths := Paths.new(board)
	var left := _stand(paths, 8, 18)
	var right := _stand(paths, 30, 18)
	if paths.field(right)[left] < Paths.NONE:
		_fail("The search walked through a wall")
	if paths.field(right, true)[left] >= Paths.NONE:
		_fail("With shots to spare, the way is through the dirt")
	board.dig(Vector2(21, 17) * Paths.STEP, 28)
	paths.update(board.changes[-1])
	if paths.field(right)[left] >= Paths.NONE:
		_fail("One hole should open the way for everyone")
	var again := Paths.new(board)
	if paths.tough != again.tough or paths.height != again.height or paths.holds != again.holds:
		_fail("A map with a new hole should match one drawn up from scratch")

	board = _rooms(Ground.BEDROCK)
	if Paths.new(board).field(right, true)[left] < Paths.NONE:
		_fail("Nobody can dig through bedrock")
	var ends: Array[Vector2] = [Vector2(12, 18) * Paths.STEP, Vector2(26, 18) * Paths.STEP]
	paths = Paths.new(board, [], ends)
	if paths.field(right)[left] >= Paths.NONE:
		_fail("The doors are the only way between the rooms")


func _check_ceiling() -> void:
	var paths := Paths.new(_rooms(Ground.BEDROCK), [], [], -1.0)
	var here := paths.node_at(Vector2(6.5, 1) * Paths.STEP)
	var there := paths.node_at(Vector2(12.5, 1) * Paths.STEP)
	if paths.field(there)[here] != 6 * Paths.SIDE:
		_fail("With gravity flipped, the ceiling is the floor")
	if paths.holds[_stand(paths, 10, 18)] & Paths.FOOT:
		_fail("With gravity flipped, the floor holds nobody")


func _check_pads() -> void:
	# A shelf far too high to jump to, and a pad that throws people onto it.
	var board := Ground.new(Vector2.ZERO, 160, 120)
	_block(board, Rect2i(0, 58, 80, 2))
	_block(board, Rect2i(30, 20, 8, 2))
	var paths := Paths.new(board)
	var floor_step := _stand(paths, 10, 58)
	var shelf := _stand(paths, 34, 20)
	if paths.field(shelf)[floor_step] < Paths.NONE:
		_fail("Nobody can jump that high")
	paths.add_pad(Vector2(20.5, 58) * Paths.STEP, Vector2(32.5, 20) * Paths.STEP, 1.1)
	var cost := 10 * Paths.SIDE + roundi((1.1 + Paths.BOARDING) * Paths.FLIGHT) + 2 * Paths.SIDE
	if paths.field(shelf)[floor_step] != cost or paths.field(floor_step, false, true)[shelf] != cost:
		_fail("The way up should be a run to the pad, the flight and a few steps along the shelf")
	paths = Paths.new(board)
	paths.add_pad(Vector2(34.5, 20) * Paths.STEP, Vector2(60.5, 58) * Paths.STEP, 0.1)
	if paths.field(_stand(paths, 60, 58))[shelf] != roundi((0.1 + Paths.BOARDING) * Paths.FLIGHT) or paths.field(shelf)[_stand(paths, 60, 58)] < Paths.NONE:
		_fail("A pad only throws people one way")


# Answers take a few ticks, so CPUs make do with the last one after the rock changes.
func _check_waiting() -> void:
	var board := _rooms(Ground.DIRT)
	var paths := Paths.new(board)
	var left := _stand(paths, 3, 18)
	var right := _stand(paths, 38, 18)
	if paths.ask(left, right, true):
		_fail("One tick isn't long enough to search a whole room")
	var ticks := 0
	while not paths.ask(left, right, true) and ticks < 60:
		paths.work()
		ticks += 1
	var through := paths.ask(left, right, true)
	if not through or through.cost[left] != paths.field(right, true)[left]:
		_fail("A search done a bit at a time should come out the same as one done in one go")
	board.dig(Vector2(21, 17) * Paths.STEP, 28)
	paths.update(board.changes[-1])
	for tick: int in 60:
		var search := paths.ask(left, right, true)
		if not search:
			_fail("A new hole left the CPU without an answer")
			return
		paths.work()
	if paths.ask(left, right, true).cost[left] != paths.field(right, true)[left]:
		_fail("CPUs should find a new hole within a second")


# With ropes on both sides nobody gets round the outside, whatever they dig there.
func _check_ropes() -> void:
	var board := Ground.new(Vector2.ZERO, 160, 120)
	_block(board, Rect2i(0, 58, 80, 2))
	_block(board, Rect2i(1, 50, 2, 8), Ground.DIRT)
	var paths := Paths.new(board)
	var left := _stand(paths, 9, 58)
	var right := _stand(paths, 70, 58)
	if paths.field(right, true)[left] >= 61 * Paths.SIDE:
		_fail("Round the outside should be the shorter way")
	paths.ask(left, right, true)
	paths.close(1.0)
	board.dig(Vector2(2, 57) * Paths.STEP, 40)
	paths.update(board.changes[-1])
	var search: Paths.Search
	for tick: int in 40:
		search = paths.ask(left, right, true)
		paths.work()
	if not search or search.cost[left] != 61 * Paths.SIDE or paths.apart(left, right) != 61:
		_fail("With a rope on either side the only way is right across the map")
	paths.close(7.5 * Paths.STEP)
	for spot: Array in [[2.5, 8], [7.9, 8], [8.5, 8], [76.0, 71], [71.5, 71]]:
		var node := paths.node_at(Vector2(spot[0], 57.5) * Paths.STEP)
		if node % paths.columns != spot[1] or paths.tough[node]:
			_fail("The nearest step to column %.1f that isn't behind a rope is in column %d" % [spot[0], node % paths.columns])
	if paths.field(right)[left] != 61 * Paths.SIDE or paths.holds[_stand(paths, 8, 56)] & Paths.WALL:
		_fail("A rope is no wall to hold on to, and doesn't get in the way of anybody inside")


# The floor of a wide cavern, too far down to jump out of the hole in its roof.
func _check_pits() -> void:
	var board := Ground.new(Vector2.ZERO, 160, 120)
	_block(board, Rect2i(0, 58, 80, 2))
	_block(board, Rect2i(0, 26, 80, 2), Ground.DIRT)
	_block(board, Rect2i(0, 28, 2, 30), Ground.DIRT)
	board.dig(Vector2(40, 27) * Paths.STEP, 40)
	var paths := Paths.new(board)
	var known := paths.field(_stand(paths, 20, 26))
	for column: int in [6, 40, 70]:
		var here := _stand(paths, column, 58)
		if known[here] < Paths.NONE:
			_fail("Nobody can jump out of a hole that high")
		var line := paths.way_out(here, known)
		if known[line[-1]] >= Paths.NONE:
			_fail("There's a way out through the dirt from column %d" % column)
			continue
		var dug := 0
		for i: int in range(1, line.size()):
			dug += int(paths.tough[line[i]] > 0)
			if paths.tough[line[i]] and not paths.tough[line[i - 1]] and not paths.holds[line[i - 1]]:
				_fail("From column %d, the way out starts to dig from the middle of the air" % column)
		if not dug:
			_fail("From column %d, the way out goes up through a hole no jump reaches" % column)


# Every stop on the tour of a few maps, there one after another on foot. Some on their far side,
# some on their side.
func _check_walks() -> void:
	var walked := 0
	var lost: Array[String] = []
	for key: int in 12:
		var game := _match(key, key % 2 == 0)
		var arena := game.arena
		if key % 3:
			arena.set_world(Arena.Rules.World.SWING if key % 3 == 2 else Arena.Rules.World.ROLL)
			arena.turn = null
			arena.world_left = INF
		var body := Fighter.new(0, 0, arena.spawns[0], arena)
		body.ammo = 0
		game.fighters.assign([body])
		var walker := Walker.new(key, 0)
		var seat := Controls.Seat.new()
		for stop: Arena.Platform in arena.circuit:
			var paths := arena.paths()
			var cost := paths.field(paths.node_at(stop.pos - Vector2(0, 16)))[paths.node_at(body.center())]
			if cost >= Paths.NONE:
				_fail("Seed %d: no way from %s to %s" % [key, body.pos, stop.pos])
				return
			var left := maxf(4.0 * cost * Paths.STEP / Paths.SIDE / Fighter.SPEED + 3, 6)
			while left > 0:
				walker.walk(game, body, seat, stop.pos)
				arena.advance(STEP)
				body.advance(STEP, seat, arena)
				seat.pressed = 0
				left -= STEP
				var gap := arena.delta(body.pos, stop.pos)
				if absf(gap.x) < 24 and absf(gap.y) < 20:
					break
			walked += 1
			if left <= 0:
				lost.append("seed %d at %s heading for %s" % [key, body.pos.round(), stop.pos])
	print("Walks: %d of %d arrived" % [walked - lost.size(), walked])
	if lost.size() > 1:
		_fail("CPUs lost their way: %s" % ", ".join(lost))


# A roof no jump reaches, and a launch pad on the way to it.
func _check_launching() -> void:
	for key: int in 6:
		var game := _match(key, true)
		var arena := Stage.room(game.arena)
		var roof := Vector2(316, Stage.FLOOR - 336)
		arena.platforms.append(Arena.Platform.new(roof.x, roof.y, 160, Arena.Kind.ROOF))
		arena.pods.append(Vector2(160, Stage.FLOOR))
		arena.throws.append(Vector2(200, 1250))
		arena.landings.append(Vector3(roof.x, roof.y, 0.78))
		var body := Fighter.new(0, 0, Vector2(30 if key % 2 else 225, Stage.FLOOR), arena)
		game.fighters.assign([body])
		var walker := Walker.new(key, 0)
		var seat := Controls.Seat.new()
		var arrived := false
		for tick: int in 180:
			walker.walk(game, body, seat, roof)
			arena.advance(STEP)
			body.advance(STEP, seat, arena)
			seat.pressed = 0
			arrived = body.ground != null and body.pos.distance_to(roof) < 40
			if arrived:
				break
		if not arrived:
			_fail("Seed %d: a CPU didn't take the pad up to the roof, it's at %s" % [key, body.pos.round()])
			return


# A CPU held still, as if by something the search can't see, has to try something else.
func _check_breaking_out() -> void:
	var game := _match(3, true)
	var arena := Stage.room(game.arena)
	var body := Fighter.new(0, 0, Vector2(520, Stage.FLOOR), arena)
	game.fighters.assign([body])
	var walker := Walker.new(3, 0)
	var seat := Controls.Seat.new()
	var jumped := -1.0
	for tick: int in 180:
		walker.walk(game, body, seat, Vector2(760, Stage.FLOOR))
		if seat.pressed & Controls.JUMP:
			jumped = tick * STEP
			break
		seat.pressed = 0
	if jumped < Cpu.PATIENCE - STEP or jumped > Cpu.PATIENCE + 0.2:
		_fail("A stuck CPU should break out after %.1f s, not %.2f" % [Cpu.PATIENCE, jumped])


# Two sealed rooms, a rival in each, and only dirt between them.
func _check_digging() -> void:
	var opened := 0
	for key: int in 4:
		var game := _match(key, true)
		var arena := Stage.clear(game.arena)
		Stage.rock(arena, Vector2(0, 648), Vector2(1280, 696))
		Stage.rock(arena, Vector2(0, 88), Vector2(32, 648))
		Stage.rock(arena, Vector2(624, 88), Vector2(656, 648), Ground.DIRT)
		arena.heart = Vector2(320, 648)
		game.phase = Series.Phase.PLAY
		game.fighters.assign([Fighter.new(0, 0, Vector2(400, 648), arena), Fighter.new(1, 1, Vector2(900, 648), arena)])
		var cpu := Cpu.new(key, 0)
		for tick: int in 600:
			cpu.drive(STEP, game, game.fighters[0], game.controls.seats[0])
			game.step(STEP)
			game.controls.end_tick()
			if game.fighters[0].pos.x > 656 or game.fighters[1].hp == 0:
				opened += 1
				break
	print("Digging: %d of 4 got through" % opened)
	if opened < 4:
		_fail("A CPU never dug its way through to its rival")


func _match(key: int, wide: bool) -> Series:
	var controls := Controls.new()
	for id: int in 2:
		controls.seats[id].assign(Controls.CPU)
	var rules := Arena.Rules.new()
	rules.wide = wide
	return Series.new(controls, key, Series.Mode.LAST, rules)


# A sealed room either side of a wall two steps thick, 40 by 20 steps in all.
func _rooms(between: int) -> Ground:
	var board := Ground.new(Vector2.ZERO, 80, 40)
	_block(board, Rect2i(0, 18, 40, 2))
	_block(board, Rect2i(0, 0, 2, 20))
	_block(board, Rect2i(20, 0, 2, 18), between)
	return board


# Fill a box measured in steps.
func _block(board: Ground, area: Rect2i, material := Ground.BEDROCK) -> void:
	board.fill(Rect2i(area.position * 2, area.size * 2), material)


# The step a fighter standing on this row is on.
func _stand(paths: Paths, column: int, floor_row: int) -> int:
	return paths.node_at(Vector2(column + 0.5, floor_row - 1) * Paths.STEP)


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
