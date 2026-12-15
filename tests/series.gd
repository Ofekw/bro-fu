extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Series = preload("res://game/series.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")

var failures := 0


func _initialize() -> void:
	var game := _duel(Series.Mode.LAST)
	_play_map(game, 0)
	if game.round_winner != 0 or game.scores[0] != 1 or game.fighters[1].hp != 0:
		_fail("The default attack must be able to end a duel and score a survival point")
	_check_sides()
	_rotating_starts()
	_bridge_approach()
	_dash_contacts()
	_front_guard()
	_guard_ties()
	_stacked_guards()
	_buffer_counters()
	_cooling_counter()
	_complete_series()
	_district_streaks()
	_team_trades()
	_synchronized_surges()
	_disc_pressure()
	quit(failures)


func _rotating_starts() -> void:
	var controls := Controls.new()
	var ids := [0, 2, 3]
	var devices := [Controls.WASD, 7, Controls.CPU]
	for i: int in ids.size():
		controls.seats[ids[i]].assign(devices[i])
	var openings := {}
	for key: int in range(108, 111):
		var game := Series.new(controls, key, Series.Mode.LAST)
		var visited := [[], [], []]
		for round_index: int in 3:
			for i: int in ids.size():
				var body := game.fighters[i]
				if body.id != ids[i] or body.side != ids[i] or controls.seats[body.id].source != devices[i]:
					_fail("Rotating starts must not move seats, sides or input bindings")
					return
				var start := game.arena.spawns.find(body.pos)
				if start < 0 or start in visited[i]:
					_fail("P%d must visit each FFA start once in three maps" % (body.id + 1))
					return
				visited[i].append(start)
			if round_index == 2:
				break
			for tick: int in 2400:
				_ticks(game, 1)
				if game.phase == Series.Phase.RESULT:
					break
			var score := game.scores.duplicate()
			_ticks(game, 90)
			if game.map != round_index + 2 or game.scores != score:
				_fail("FFA scores must stay with the same players on the next map")
				return
		openings[visited[0][0]] = true
	if openings.size() != 3:
		_fail("The match seed must vary the opening FFA assignment")


func _bridge_approach() -> void:
	var approaches := {}
	for key: int in range(108, 208):
		var controls := Controls.new()
		for id: int in 3:
			controls.seats[id].assign(id)
		var game := Series.new(controls, key, Series.Mode.LAST)
		var bridge := game.arena.spawns[2]
		var kiosk := game.arena.pickups[0]
		var replay := Arena.new(key, 3)
		if replay.spawns[2] != bridge or replay.pickups[0].pos != kiosk.pos or bridge.distance_to(kiosk.pos) != 80:
			_fail("Bridge approach must be reproducible and 80 px on seed %d" % key)
			return
		if kiosk.pos.x != Arena.WIDTH * 0.5 or kiosk.pos.y != bridge.y:
			_fail("The bridge kiosk must not favor either roof on seed %d" % key)
			return
		approaches[signf(kiosk.pos.x - bridge.x)] = true
		for body: Fighter in game.fighters:
			if body.pos == bridge and (not body.ground or minf(bridge.x - body.ground.left(), body.ground.right() - bridge.x) < 16):
				_fail("The entire bridge fighter needs room to stand on seed %d" % key)
				return
			controls.seats[body.id].button(Controls.RIGHT if body.facing > 0 else Controls.LEFT, true)
		_ticks(game, 68 + 10)
		for body: Fighter in game.fighters:
			if body.power:
				_fail("Unequal early kiosk pickup on seed %d" % key)
				return
		_ticks(game, 1)
		for body: Fighter in game.fighters:
			if body.power != kiosk.power:
				_fail("All three starts must face the same opening form at GO+11, seed %d" % key)
				return
	if not approaches.has(-1.0) or not approaches.has(1.0):
		_fail("The bridge must sometimes approach the kiosk from the right, sometimes from the left")


func _disc_pressure() -> void:
	for toward_wall: bool in [false, true]:
		var game := Series.new(_duel(Series.Mode.LAST).controls, 32, Series.Mode.SLAYER)
		var casts := []
		game.event.connect(func(kind: StringName, _actor: int, _target: int, _at: Vector2, _data: int) -> void:
			if kind == &"cast":
				casts.append(true)
		)
		_ticks(game, 68)
		var seat := game.controls.seats[0]
		seat.button(Controls.RIGHT, true)
		_ticks(game, 15)
		seat.button(Controls.RIGHT, false)
		seat.button(Controls.LEFT, toward_wall)
		seat.button(Controls.ATTACK, true)
		var peak := 0
		for tick: int in 480:
			_ticks(game, 1)
			peak = maxi(peak, game.pulses.size())
		if casts.size() > 18 or peak > 9 or casts.size() < 6:
			_fail("Unbounded or unresponsive disc returns: %d volleys, %d concurrent" % [casts.size(), peak])


func _synchronized_surges() -> void:
	for key: int in [1, 2, 3, 8]:
		var controls := Controls.new()
		for id: int in 3:
			controls.seats[id].assign(id)
			controls.seats[id].button(Controls.LEFT if id != 1 else Controls.RIGHT, true)
		var game := Series.new(controls, key, Series.Mode.LAST)
		# Surge zero is harmless: the grid has not yet reached the walls.
		var beat := Series.SHRINK + Series.SURGE_PERIOD
		for tick: int in 2400:
			var tap := game.elapsed + 1.0 / 60 >= beat
			if tap:
				beat += Series.SURGE_PERIOD
			for seat: Controls.Seat in controls.seats:
				seat.button(Controls.DODGE, tap)
			_ticks(game, 1)
			if game.elapsed < Series.BLACKOUT:
				for player: Fighter in game.fighters:
					if player.hp != Fighter.FULL_HP:
						_fail("Surge fixture lost HP before blackout at %.3fs" % game.elapsed)
						return
			if game.phase == Series.Phase.RESULT:
				break
		if game.phase != Series.Phase.RESULT or game.round_winner != -1 or game.scores.max() != 0:
			_fail("Perfect synchronized surge dodges must still end in a blackout draw, seed %d" % key)


func _complete_series() -> void:
	for rules: Series.Mode in [Series.Mode.LAST, Series.Mode.SLAYER]:
		var game := _duel(rules)
		var seeds := {}
		var maps := 4 if rules == Series.Mode.LAST else 7
		for i: int in maps:
			seeds[game.arena.map_seed] = true
			_play_map(game, 0 if i < 4 else 1)
			if rules == Series.Mode.SLAYER:
				var credit := [1, 0, 0, 0] if i < 4 else [0, 1, 0, 0]
				if game.map_kos != credit:
					_fail("Slayer intermission must show only this map's credited KO")
			_ticks(game, 100)
		if seeds.size() != maps or game.phase != Series.Phase.DONE or game.winner != 0:
			_fail("Wrong end or repeated map in mode %d: %s" % [rules, game.scores])
		if game.scores[0] != 4 or game.scores[1] != maps - 4:
			_fail("Scores must persist across every map, even after a Slayer clinch")
	var tied := _duel(Series.Mode.SLAYER)
	for tick: int in 17000:
		tied.step(1.0 / 60)
		if tied.phase == Series.Phase.DONE:
			break
	if tied.map != 7 or tied.winner != -1 or tied.scores.max() != 0 or tied.phase != Series.Phase.DONE:
		_fail("Seven symmetrical blackouts must be a draw without credited kills")
	if tied.map_kos.max() != 0:
		_fail("No KO credit for surviving the grid")


func _district_streaks() -> void:
	# These original schedules had seven Uptowns and five consecutive Cuts.
	var schedules := [
		[17, 104746, 209475, 314204, 418933, 523662, 628391],
		[1, 104730, 209459, 314188, 418917, 523646, 628375],
	]
	for schedule: Array in schedules:
		var game := _duel(Series.Mode.SLAYER, schedule[0])
		var routes: Array[Arena.Route] = []
		var changed: Array[int] = []
		for key: int in schedule:
			var arena := game.arena
			if routes.size() >= 2 and routes[-2] == arena.route and routes[-1] == arena.route:
				_fail("Seed %d repeats a district three times at map %d" % [schedule[0], game.map])
				break
			routes.append(arena.route)
			if arena.map_seed != key:
				changed.append(game.map)
				var replay := Arena.new(arena.map_seed, 2)
				if arena.route != replay.route or arena.spawns != replay.spawns:
					_fail("A replacement must replay from its own seed")
				if arena.pickups[0].power != Arena.new(key, 2).pickups[0].power:
					_fail("A replacement must keep the original opening power")
			_play_map(game, 0)
			_ticks(game, 90)
		if changed != ([3, 6] if schedule[0] == 17 else [3]):
			_fail("Only third consecutive districts should change, seed %d changed %s" % [schedule[0], changed])


func _team_trades() -> void:
	for mode: Series.Mode in [Series.Mode.SLAYER, Series.Mode.LAST]:
		var game := _duel(mode)
		for i: int in [2, 3]:
			game.controls.seats[i].assign(i)
		game = Series.new(game.controls, 18, mode)
		_ticks(game, 68)
		for i: int in Fighter.FULL_HP:
			for body: Fighter in game.fighters:
				var enemy := game.fighters[body.id ^ 1]
				game.pulses.append(Cast.Pulse.new(enemy, body.center(), Vector2(enemy.facing, 0)))
			_ticks(game, 22)
		var expected := 2 if mode == Series.Mode.SLAYER else 0
		if game.phase != Series.Phase.RESULT or game.round_winner != -1 or game.scores != [expected, expected, 0, 0]:
			_fail("A full team trade must credit all four KOs in Slayer but no survival point")
		if mode == Series.Mode.SLAYER and game.map_kos != [2, 2, 0, 0]:
			_fail("Double team wipes must credit each side's KOs in the intermission")
		for body: Fighter in game.fighters:
			var scorer := (body.id ^ 1) if mode == Series.Mode.SLAYER else -1
			if body.ko_by != scorer:
				_fail("Each 2v2 Slayer victim must name the rival who scored, even in a trade")
		_ticks(game, 90)
		for body: Fighter in game.fighters:
			if body.ko_by != -1:
				_fail("The next map must open without KO labels")


func _dash_contacts() -> void:
	for offset: int in [-1, 0, 3, 4, 5, 10, 11, 15]:
		var game := _duel(Series.Mode.LAST)
		var cues := []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind in [&"absorb", &"perfect"]:
				cues.append(kind)
		)
		_ticks(game, 68)
		var runner := game.fighters[0]
		if offset >= 0:
			game.controls.seats[0].button(Controls.DODGE, true)
			_ticks(game, offset)
		var incoming := Cast.Pulse.new(game.fighters[1], runner.center(), Vector2.RIGHT)
		game.pulses.append(incoming)
		_ticks(game, 1)
		var protected := offset >= 0 and offset < 11
		if not incoming.dead or (runner.hp == Fighter.FULL_HP) != protected:
			_fail("Wrong contact result at dash offset %d" % offset)
		if protected and (runner.absorbed <= 0 or runner.velocity.y != 0 or runner.velocity.x < 700):
			_fail("An absorbed hit must not knock back the runner")
		var precise := protected and offset <= 3
		if cues.has(&"absorb") != protected or cues.has(&"perfect") != precise:
			_fail("Wrong contact tell at dash +%d" % offset)
		if protected and (runner.recharge <= 0.37) != precise:
			_fail("Only a precisely timed absorb should refund recovery")
		if offset == 3:
			var flash := runner.perfect_flash
			game.pulses.append(Cast.Pulse.new(game.fighters[1], runner.center(), Vector2.RIGHT))
			_ticks(game, 1)
			if cues != [&"absorb", &"perfect", &"absorb"] or not is_equal_approx(runner.recharge, 0.37 - 1.0 / 60):
				_fail("An ordinary follow-up must not repeat the perfect reward or sound")
			if runner.perfect_flash >= flash or runner.perfect_flash < 0.19:
				_fail("An ordinary follow-up must neither restart nor erase the gold flash")
			_ticks(game, 13)
			if runner.perfect_flash > 0.0:
				_fail("Gold feedback must expire after the brief perfect window")


func _front_guard() -> void:
	for front: int in [1, 3]:
		for direction: int in [-1, 1]:
			for scenario: Array in [[0, true], [5, true], [6, true], [1, true], [2, true], [2, false]]:
				var power: int = scenario[0]
				var guard: bool = scenario[1]
				var inputs := Controls.new()
				for i: int in 4:
					inputs.seats[i].assign(i)
				var game := Series.new(inputs, 108, Series.Mode.SLAYER)
				_ticks(game, 68)
				var back := 4 - front
				var lane := Vector2(640, Arena.FLOOR_Y)
				var heading := Vector2(direction, 0)
				game.fighters[front] = Fighter.new(front, 1, lane + heading * 31, game.arena)
				game.fighters[back] = Fighter.new(back, 1, lane + heading * 34, game.arena)
				var source := game.fighters[0]
				source.power = power
				game.pulses.append(Cast.Pulse.new(source, lane - Vector2(0, 16), heading))
				if guard:
					inputs.seats[front].button(Controls.DODGE, true)
				_ticks(game, 1)
				if not guard:
					if game.fighters[front].hp != 3 or game.fighters[back].hp != 3:
						_fail("An unguarded Hype wave must still hit both players")
				elif game.fighters[front].absorbed <= 0 or game.fighters[back].hp != Fighter.FULL_HP:
					_fail("P%d should guard P%d from power %d, direction %d" % [front + 1, back + 1, power, direction])


func _guard_ties() -> void:
	for guard: int in [1, 3]:
		for direction: int in [-1, 1]:
			for behind: float in [0.0, 0.00006, 0.01]:
				var inputs := Controls.new()
				for id: int in 4:
					inputs.seats[id].assign(id)
				var game := Series.new(inputs, 108, Series.Mode.SLAYER)
				_ticks(game, 68)
				var ally := 4 - guard
				var lane := Vector2(640, Arena.FLOOR_Y)
				var heading := Vector2(direction, 0)
				var target := lane + heading * 34
				# After one dash step the guard is level, one float step behind, or clearly behind.
				var start := target + heading * (12.6 + behind)
				game.fighters[guard] = Fighter.new(guard, 1, start, game.arena)
				game.fighters[ally] = Fighter.new(ally, 1, target, game.arena)
				inputs.seats[guard].button(Controls.DODGE, true)
				game.pulses.append(Cast.Pulse.new(game.fighters[0], lane - Vector2(0, 16), heading))
				_ticks(game, 1)
				var saved := behind < 0.01
				if (game.fighters[guard].absorbed > 0) != saved or (game.fighters[ally].hp == Fighter.FULL_HP) != saved:
					_fail("Guard tie depends on seat or steals a nearer hit: P%d, heading %d, gap %.5f" % [guard + 1, direction, behind])


func _stacked_guards() -> void:
	for early_id: int in [0, 2]:
		for gap: float in [0.0, 2.0]:
			var inputs := Controls.new()
			for id: int in 4:
				inputs.seats[id].assign(id)
			var game := Series.new(inputs, 108, Series.Mode.SLAYER)
			_ticks(game, 68)
			var early := game.fighters[early_id]
			inputs.seats[early.id].button(Controls.DODGE, true)
			_ticks(game, 4)
			var fresh := Fighter.new(2 - early.id, early.side, early.pos - Vector2(gap, 0), game.arena)
			game.fighters[fresh.id] = fresh
			inputs.seats[fresh.id].button(Controls.DODGE, true)
			game.pulses.append(Cast.Pulse.new(game.fighters[1], early.center() + Vector2(40, 0), Vector2.LEFT))
			_ticks(game, 1)
			if gap == 0:
				if early.absorbed > 0 or not fresh.precise or fresh.recharge > 0.37:
					_fail("Only the fresh P%d guard should earn the tied perfect" % (fresh.id + 1))
			elif early.absorbed <= 0 or early.precise or fresh.absorbed > 0:
				_fail("A fresh guard behind P%d must not steal the front absorb" % (early.id + 1))


func _buffer_counters() -> void:
	for offset: int in [0, 1, 2, 3, 4, 10]:
		var game := _duel(Series.Mode.LAST)
		_ticks(game, 68)
		var casts := []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"cast":
				casts.append(true)
		)
		var seat := game.controls.seats[0]
		seat.button(Controls.DODGE, true)
		_ticks(game, offset)
		seat.button(Controls.ATTACK, true)
		_ticks(game, 1)
		seat.button(Controls.ATTACK, false)
		_ticks(game, 10 - offset)
		if not casts.is_empty():
			_fail("Counter fired inside the dash")
		_ticks(game, 1)
		if casts.size() != 1:
			_fail("Lost tap at dash +%d frames" % offset)
		_ticks(game, 45)
		if casts.size() > 1:
			_fail("A single tap must never repeat")


func _cooling_counter() -> void:
	for delay: int in [12, 14]:
		var game := Series.new(_duel(Series.Mode.LAST).controls, 108, Series.Mode.SLAYER)
		var cashback := game.arena.pickups[4]
		game.fighters[0] = Fighter.new(0, 0, cashback.pos, game.arena)
		var casts := []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"cast":
				casts.append(true)
		)
		var seat := game.controls.seats[0]
		_ticks(game, 68)
		seat.button(Controls.ATTACK, true)
		_ticks(game, 1)
		seat.button(Controls.ATTACK, false)
		_ticks(game, delay - 1)
		seat.button(Controls.ATTACK, true)
		seat.button(Controls.DODGE, true)
		_ticks(game, 1)
		seat.button(Controls.ATTACK, false)
		seat.button(Controls.DODGE, false)
		_ticks(game, 16)
		if casts.size() != 1:
			_fail("Counter must not bypass a cast already on cooldown")
		_ticks(game, 1)
		var expected := 2 if delay == 14 else 1
		if casts.size() != expected:
			_fail("Cashback tap with %.3fs remaining at exit: %d casts" % [0.51 - (delay + 11) / 60.0, casts.size()])
		_ticks(game, 150)
		if casts.size() != expected:
			_fail("A queued counter repeated or fired after expiry")


func _ticks(game: Series, frames: int) -> void:
	for tick: int in frames:
		game.step(1.0 / 60)
		game.controls.end_tick()


func _check_sides() -> void:
	for count: int in [3, 4]:
		var controls := Controls.new()
		var join := InputEventKey.new()
		join.physical_keycode = KEY_C
		join.pressed = true
		for i: int in count:
			controls.feed(join, true)
		var game := Series.new(controls, 84, Series.Mode.LAST)
		var actors := game.fighters
		for i: int in count:
			for j: int in range(i + 1, count):
				var pulse := Cast.Pulse.new(actors[i], actors[j].center(), Vector2.RIGHT)
				var blocked := pulse.contact(actors[j]) == Fighter.Hit.NONE
				if blocked != (count == 4 and j - i == 2):
					_fail("Three-way FFA has no allies; only P1+P3 and P2+P4 share immunity in 2v2")
				actors[j].advance(0.4, controls.seats[j], game.arena)
		if count == 4:
			for i: int in [0, 2]:
				var left := game.arena.spawns[i]
				var right := game.arena.spawns[i + 1]
				if left.x + right.x != 1280 or left.y != right.y:
					_fail("Team starts must mirror one another")


func _duel(mode: Series.Mode, key := 57) -> Series:
	var controls := Controls.new()
	for code: Key in [KEY_F, KEY_K]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = true
		controls.feed(event, true)
	return Series.new(controls, key, mode)


func _play_map(game: Series, attacking: int) -> void:
	for tick: int in 2700:
		var runner := 1 - attacking
		var distance := absf(game.fighters[0].pos.x - game.fighters[1].pos.x)
		game.controls.seats[attacking].button(Controls.ATTACK, true)
		game.controls.seats[runner].button(Controls.LEFT if runner == 1 else Controls.RIGHT, distance > 260)
		game.step(1.0 / 60)
		game.controls.end_tick()
		if game.phase == Series.Phase.RESULT:
			game.controls.release_devices()
			return
	_fail("Duel did not resolve")


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
