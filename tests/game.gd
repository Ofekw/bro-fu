extends SceneTree

const Main = preload("res://game/main.gd")
const Series = preload("res://game/series.gd")
const Controls = preload("res://game/controls.gd")

var game: Main
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	_key(KEY_F)
	_key(KEY_K)
	_opening_input()
	_key(KEY_TAB)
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
			if game.paused or game.series != first:
				_fail("A second Start must not pause the next countdown or skip final results")
				quit(1)
				return
		if first.phase == Series.Phase.DONE:
			break
	for tick: int in 30:
		game.tick(1.0 / 60)
	_key(KEY_ENTER)
	if first.phase != Series.Phase.DONE or first == game.series or game.series.map != 1:
		_fail("Enter should start a clean rematch from the final score screen")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	if game.series != null or game.controls.lineup() != [0, 1]:
		_fail("Pause to lobby must keep the joined players")
	_mixed_seats()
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
	_key(KEY_G)
	_key(KEY_D)
	_key(KEY_D)
	_key(KEY_D)
	_key(KEY_F)
	if game.controls.seats[0].source != Controls.WASD or game.controls.seats[3].source != Controls.CPU:
		_fail("A yielding keyboard must not change teams by moving the selection before reclaim")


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
