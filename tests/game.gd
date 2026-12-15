extends SceneTree

const Main = preload("res://game/main.gd")
const Series = preload("res://game/series.gd")
const Controls = preload("res://game/controls.gd")

var game: Main
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _fresh_game() -> void:
	if game:
		game.free()
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)


func _ticks(count: int) -> void:
	for i: int in count:
		game.tick(1.0 / 60)


func _run() -> void:
	_fresh_game()
	_key(KEY_F)
	_key(KEY_K)
	_opening_input()
	_opening_chord()
	_key(KEY_TAB)
	game.next_seed = 424242
	_key(KEY_ENTER)
	if game.series == null or game.series.mode != Series.Mode.SLAYER:
		_fail("Keyboard lobby must launch selected mode")
		quit(1)
		return
	var first := game.series
	for frame: int in 17000:
		game.tick(1.0 / 60)
		if first.phase == Series.Phase.RESULT and first.clock >= 0.47:
			_key(KEY_ENTER)
			_pad(4, JOY_BUTTON_START)
			if first.phase == Series.Phase.READY:
				_ticks(12)
				_pad(4, JOY_BUTTON_START)
			if game.paused or game.series != first:
				_fail("A second Start must not pause the next countdown or skip final results")
				_key(KEY_ENTER)
		if first.phase == Series.Phase.DONE:
			_pad(4, JOY_BUTTON_BACK)
			if game.series != first:
				_fail("Simultaneous Back must not dismiss the final results")
			break
	_ticks(30)
	_key(KEY_ENTER)
	if first.phase != Series.Phase.DONE or first == game.series or game.series.map != 1:
		_fail("Enter should start a clean rematch from the final score screen")
	_key(KEY_ESCAPE)
	_pad(4, JOY_BUTTON_BACK)
	if not game.paused or not game.series:
		_fail("Two players pausing together must not exit the match")
	_ticks(24)
	_key(KEY_ESCAPE)
	if game.series != null or game.controls.lineup() != [0, 1]:
		_fail("Pause to lobby must keep the joined players")
	_mixed_seats()
	_queued_handoff()
	_pause_guard()
	_fresh_cpus()
	quit(failures)


func _opening_input() -> void:
	for code: Key in [KEY_W, KEY_G, KEY_F]:
		for lead: int in [1, 3, 6, 18]:
			_press(KEY_D, true)
			_key(KEY_ENTER)
			var actions := []
			game.series.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
				if kind in [&"jump", &"dash", &"cast"]:
					actions.append(kind)
			)
			for frame: int in 69:
				if frame == 67 - lead:
					_key(code)
				game.tick(1.0 / 60)
			if (actions.size() == 1) != (lead <= 6):
				_fail("GO buffer for %s with %d frames lead: %s" % [OS.get_keycode_string(code), lead, actions])
			var player := game.series.fighters[0]
			if player.pos.x <= game.series.arena.spawns[0].x:
				_fail("Direction held before Enter must carry into play")
			_key(KEY_ESCAPE)
			_key(KEY_ENTER)
			if game.controls.seats[0].move_axis() < 0.9:
				_fail("Held direction was lost on resume")
			_press(KEY_D, false)
			_key(KEY_ESCAPE)
			_ticks(24)
			_key(KEY_ESCAPE)


func _opening_chord() -> void:
	for first: Key in [KEY_F, KEY_G]:
		game.next_seed = 108
		_key(KEY_ENTER)
		var events := []
		game.series.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind in [&"dash", &"cast"]:
				events.append(kind)
		)
		for frame: int in range(1, 92):
			if frame == 65:
				_key(first)
			if frame == 66:
				_key(KEY_F if first == KEY_G else KEY_G)
			game.tick(1.0 / 60)
		if events != [&"dash", &"cast"]:
			_fail("Adjacent GO inputs must dash then counter once, got %s" % [events])
		_key(KEY_ESCAPE)
		_ticks(24)
		_key(KEY_ESCAPE)


func _mixed_seats() -> void:
	_key(KEY_L)
	_pad(4, JOY_BUTTON_X)
	_key(KEY_C)
	_pad(4, JOY_BUTTON_RIGHT_SHOULDER)
	game.next_seed = 391
	_pad(4, JOY_BUTTON_START)
	var match_now := game.series
	var player := match_now.fighters[1]
	var observed := {}
	match_now.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
		if actor >= 2:
			observed[kind] = true
	)
	for tick: int in 650:
		game.tick(1.0 / 60)
		if match_now.scores.max() > 0:
			break
	if not observed.has(&"cast") or not observed.has(&"pickup") or not observed.has(&"hit"):
		_fail("CPU players must navigate, transform and compete using the actual moves")
	var hp := player.hp
	var score := match_now.scores.duplicate()
	Input.joy_connection_changed.emit(4, false)
	if not game.paused or game.controls.seats[1].source != Controls.CPU:
		_fail("Disconnect must pause the game and preserve the occupied slot")
	_key(KEY_ENTER)
	game.tick(1.0 / 60)
	if game.controls.seats[0].source != Controls.WASD or game.controls.lineup().size() != 4:
		_fail("One keyboard and three CPUs must remain a full match")
	_key(KEY_ESCAPE)
	_pad(9, JOY_BUTTON_X)
	_pad(9, JOY_BUTTON_START)
	if game.paused or game.controls.seats[1].source != 9 or player != game.series.fighters[1]:
		_fail("New pad must take over the same fighter from CPU on resume")
	if player.hp != hp or match_now.scores != score or player.side != 1:
		_fail("CPU handoff must not reset a life, side or score")
	_key(KEY_ESCAPE)
	_ticks(24)
	_key(KEY_G)
	if game.controls.seats[0].source != Controls.CPU:
		_fail("A deliberate pause yield must give the fighter to CPU")
	_key(KEY_D)
	_key(KEY_D)
	_key(KEY_D)
	_key(KEY_F)
	if game.controls.seats[0].source != Controls.WASD or game.controls.seats[3].source != Controls.CPU:
		_fail("A yielding keyboard must not change teams by moving the selection before reclaim")


func _queued_handoff() -> void:
	_key(KEY_ESCAPE)
	game.next_seed = 108
	_key(KEY_ENTER)
	_ticks(68)
	var casts := []
	game.series.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
		if actor == 0 and kind == &"cast":
			casts.append(true)
	)
	_key(KEY_G)
	_key(KEY_F)
	game.tick(1.0 / 60)
	_key(KEY_ESCAPE)
	_ticks(24)
	_key(KEY_G)
	_pad(8, JOY_BUTTON_X)
	_key(KEY_ENTER)
	_ticks(30)
	if game.controls.seats[0].source != 8 or not casts.is_empty():
		_fail("An incoming pilot must not inherit their predecessor's dash counter")


func _pause_guard() -> void:
	for seed_key: int in [108, 109]:
		_fresh_game()
		game.next_seed = seed_key
		_key(KEY_F)
		_key(KEY_K)
		_key(KEY_C)
		_pad(0, JOY_BUTTON_A)
		_key(KEY_TAB)
		_key(KEY_ENTER)
		_press(KEY_D, true)
		for frame: int in 2600:
			game.tick(1.0 / 60)
			if game.series.map == 2 and game.series.phase == Series.Phase.PLAY:
				break
		if game.series.map != 2 or game.controls.seats[0].move_axis() != 1:
			_fail("Human direction must survive the natural map change")
		_press(KEY_D, false)
		for cause: String in ["esc", "start", "disconnect"]:
			match cause:
				"esc": _key(KEY_ESCAPE)
				"start": _pad(0, JOY_BUTTON_START)
				"disconnect": Input.joy_connection_changed.emit(0, false)
			_press(KEY_G, true)
			for frame: int in 16:
				if frame in [0, 1, 5, 10, 15]:
					_key(KEY_L)
					_pad(0, JOY_BUTTON_B)
				if frame == 15:
					_pad(0, JOY_BUTTON_BACK)
				game.tick(1.0 / 60)
			_ticks(8)
			_press(KEY_G, false)
			var slots := game.controls.seats
			var fourth := Controls.CPU if cause == "disconnect" else 0
			if not game.paused or not game.series or slots[0].source != Controls.WASD or slots[1].source != Controls.ARROWS or slots[3].source != fourth:
				_fail("Early Dodge/Back lost a fighter or exited during " + cause)
				return
			_key(KEY_L)
			if slots[1].source != Controls.CPU:
				_fail("A fresh post-guard Dodge should yield P2")
			_key(KEY_K)
			if cause == "disconnect":
				_pad(0, JOY_BUTTON_X)
			_key(KEY_ENTER)
			if game.paused or slots[1].source != Controls.ARROWS or slots[3].source != 0:
				_fail("Deliberate handoff and reclaim must preserve P2 and P4")
			_ticks(12)


func _fresh_cpus() -> void:
	for seed_key: int in [108, 109]:
		_fresh_game()
		game.next_seed = seed_key
		for id: int in 4:
			_key(KEY_C)
		_key(KEY_TAB)
		_key(KEY_ENTER)
		var bout := game.series
		for frame: int in 18000:
			game.tick(1.0 / 60)
			if bout.phase == Series.Phase.DONE:
				break
			if bout.phase == Series.Phase.PLAY and bout.elapsed < 0.055:
				for body in bout.fighters:
					if game.controls.seats[body.id].held or body.pos != bout.arena.spawns[body.id] or not bout.pulses.is_empty():
						_fail("Seed %d map %d: CPU must react anew, not replay old commands" % [seed_key, bout.map])
						return
		if bout.phase != Series.Phase.DONE or bout.map != 7:
			_fail("CPU series failed to complete")


func _pad(device: int, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = button
		event.pressed = pressed
		root.push_input(event, true)


func _key(code: Key) -> void:
	_press(code, true)
	_press(code, false)


func _press(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event, true)


func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
