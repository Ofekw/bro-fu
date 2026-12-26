extends "res://lab/stems.gd"
# Two people read the page with the controls and try every move that makes a sound, one on a keyboard and one on a pad.
# What the page says they did is printed as it's heard. It takes --draw=no.

const PAD := 5


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		flags[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	root.unfocusable = true
	print(JSON.stringify({"kind":"open", "frame":Engine.get_process_frames()}))
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.rules = Main.Rules.new()
	root.add_child(game)
	root.add_child(Gate.new())
	_deal_alike(game.get(&"_sound"))
	game.get(&"hud").connect(&"acted", _acted)
	if flags.draw == "no":
		_freeze()
	await create_timer(2.0).timeout
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_tap(key)
		await create_timer(0.5).timeout
	_pad(JOY_BUTTON_A)
	await create_timer(1.0).timeout
	_tap(KEY_H)
	await create_timer(8.0).timeout
	print(JSON.stringify({"kind":"start", "frame":Engine.get_process_frames()}))
	for press: Callable in [
		_tap.bind(KEY_W), _tap.bind(KEY_S), _tap.bind(KEY_SPACE), _tap.bind(KEY_E), _click.bind(Vector2(640, 300)),
		_pad.bind(JOY_BUTTON_A), _pad.bind(JOY_BUTTON_DPAD_DOWN), _pad.bind(JOY_BUTTON_B), _pad.bind(JOY_BUTTON_LEFT_SHOULDER), _pad.bind(JOY_BUTTON_X),
	]:
		print(JSON.stringify({"kind":"press", "frame":Engine.get_process_frames()}))
		press.call()
		await create_timer(4.0).timeout
	_hold_up(true)
	for i: int in 2:
		_tap(KEY_SPACE)
		await create_timer(4.0).timeout
	_hold_up(false)
	print(JSON.stringify({"kind":"close", "frame":Engine.get_process_frames()}))
	game.queue_free()
	await process_frame
	quit()


func _acted(kind: StringName, id: int, at: Vector2, value: int) -> void:
	print(JSON.stringify({"kind":"act", "what":kind, "frame":Engine.get_process_frames(), "id":id, "at":[roundi(at.x), roundi(at.y)], "value":value}))


func _send(event: InputEvent) -> void:
	event.set_meta(&"drive", true)
	root.push_input(event, true)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = PAD
		event.button_index = button
		event.pressed = down
		_send(event)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		_send(event)


func _hold_up(down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_W
	event.pressed = down
	_send(event)
