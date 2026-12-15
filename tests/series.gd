extends SceneTree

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
	_dash_contacts()
	_buffer_counters()
	_complete_series()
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
		var beat := 22.0
		for tick: int in 2400:
			var tap := game.elapsed + 1.0 / 60 >= beat
			if tap:
				beat += 0.61
			for seat: Controls.Seat in controls.seats:
				seat.button(Controls.DODGE, tap)
			_ticks(game, 1)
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


func _dash_contacts() -> void:
	for offset: int in [-1, 0, 5, 10, 11, 15]:
		var game := _duel(Series.Mode.LAST)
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
	var cooling := _duel(Series.Mode.LAST)
	_ticks(cooling, 68)
	var player := cooling.controls.seats[0]
	player.button(Controls.ATTACK, true)
	_ticks(cooling, 1)
	player.button(Controls.ATTACK, false)
	_ticks(cooling, 1)
	player.button(Controls.DODGE, true)
	player.button(Controls.ATTACK, true)
	_ticks(cooling, 1)
	player.button(Controls.ATTACK, false)
	_ticks(cooling, 18)
	if cooling.pulses.size() != 1:
		_fail("Counter must not bypass a cast already on cooldown")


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


func _duel(mode: Series.Mode) -> Series:
	var controls := Controls.new()
	for key: Key in [KEY_F, KEY_K]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = true
		controls.feed(event, true)
	return Series.new(controls, 57, mode)


func _play_map(game: Series, attacking: int) -> void:
	for tick: int in 2700:
		var runner := 1 - attacking
		var distance := absf(game.fighters[0].pos.x - game.fighters[1].pos.x)
		game.controls.seats[attacking].button(Controls.ATTACK, true)
		game.controls.seats[runner].button(Controls.LEFT if runner == 1 else Controls.RIGHT, distance > 260)
		game.step(1.0 / 60)
		game.controls.end_tick()
		if game.phase == Series.Phase.RESULT:
			game.controls.release_all()
			return
	_fail("Duel did not resolve")


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
