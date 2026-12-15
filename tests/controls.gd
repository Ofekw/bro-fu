extends SceneTree

const Controls = preload("res://game/controls.gd")

var failures := 0


func _initialize() -> void:
	_check_four_pads()
	_check_seat_finder()
	_check_keyboard_and_pads()
	_check_twin_sticks()
	_check_swaps()
	_check_reassigned_pad()
	quit(failures)


func _check_four_pads() -> void:
	var inputs := Controls.new()
	for id: int in [3, 9, 0, 5]:
		inputs.feed(_button(id, JOY_BUTTON_X, true), true)
		inputs.feed(_button(id, JOY_BUTTON_X, false), true)
	if inputs.lineup().size() != 4:
		_fail("Four distinct pads must join in press order, even with sparse device IDs")
		return
	inputs.feed(_button(3, JOY_BUTTON_DPAD_LEFT, true), false)
	inputs.feed(_button(9, JOY_BUTTON_A, true), false)
	inputs.feed(_button(0, JOY_BUTTON_X, true), false)
	inputs.feed(_button(5, JOY_BUTTON_B, true), false)
	_expect_masks(inputs, [Controls.LEFT, Controls.JUMP, Controls.ATTACK, Controls.DODGE])
	inputs.end_tick()
	inputs.feed(_button(0, JOY_BUTTON_X, false), false)
	_expect_masks(inputs, [Controls.LEFT, Controls.JUMP, 0, Controls.DODGE])
	for seat: Controls.Seat in inputs.seats:
		if seat.pressed != 0:
			_fail("A held button must not generate new press edges")


func _check_seat_finder() -> void:
	var inputs := Controls.new()
	var cards: Array[int] = []
	inputs.seat_identified.connect(func(id: int) -> void: cards.append(id))
	var pads := [7, 2, 11, 4]
	for device: int in pads:
		inputs.feed(_button(device, JOY_BUTTON_X, true), true)
		inputs.feed(_button(device, JOY_BUTTON_X, false), true)
	var cursor := inputs.cursor
	inputs.feed(_button(11, JOY_BUTTON_A, true), true)
	inputs.feed(_button(7, JOY_BUTTON_X, true), false, true)
	inputs.feed(_button(2, JOY_BUTTON_A, true), false, true)
	if cards != [0, 1, 2, 3, 2, 0, 1] or inputs.cursor != cursor:
		_fail("Join and Find should light each owner's card without moving the selector")
	for i: int in 4:
		var seat := inputs.seats[i]
		if seat.source != pads[i] or seat.held or seat.pressed or seat.label() != "GAMEPAD":
			_fail("Finding a sparse pad must not play a move or display an OS number")
	inputs.feed(_button(4, JOY_BUTTON_X, true), false)
	if cards.size() != 7 or inputs.seats[3].pressed != Controls.ATTACK:
		_fail("A gameplay press must attack, not identify a card")
	inputs = Controls.new()
	cards.clear()
	inputs.seat_identified.connect(func(id: int) -> void: cards.append(id))
	for key: Key in [KEY_F, KEY_K, KEY_C, KEY_F]:
		inputs.feed(_key(key), true)
	if cards != [0, 0] or inputs.seats[1].source != Controls.CPU or inputs.lineup().size() != 2:
		_fail("Keyboard Find must remain separate from CPU setup")


func _check_keyboard_and_pads() -> void:
	var inputs := Controls.new()
	inputs.feed(_button(7, JOY_BUTTON_X, true), true)
	inputs.feed(_button(8, JOY_BUTTON_X, true), true)
	inputs.feed(_button(1, JOY_BUTTON_X, true), true)
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_button(4, JOY_BUTTON_X, true), true)
	if inputs.lineup().size() != 4:
		_fail("One mouse pilot and three pads must fill exactly four slots")
		return
	inputs.feed(_key(KEY_D), false)
	inputs.feed(_key(KEY_W), false)
	inputs.feed(_button(8, JOY_BUTTON_DPAD_LEFT, true), false)
	inputs.feed(_button(8, JOY_BUTTON_B, true), false)
	inputs.feed(_button(7, JOY_BUTTON_X, true), false)
	var stick := InputEventJoypadMotion.new()
	stick.device = 1
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = -0.8
	inputs.feed(stick, false)
	_expect_masks(inputs, [Controls.ATTACK, Controls.LEFT | Controls.DODGE, 0, Controls.RIGHT | Controls.JUMP])
	if inputs.seats[2].move_axis() > -0.5 or inputs.seats[0].move_axis() != 0.0:
		_fail("Stick motion must affect only its owner's movement")
	inputs.feed(_button(8, JOY_BUTTON_B, true), true)
	if inputs.lineup() != [0, 2, 3] or inputs.seats[3].source != Controls.WASD:
		_fail("Leaving must free one slot without moving anyone else")


func _check_twin_sticks() -> void:
	var inputs := Controls.new()
	var motion := InputEventJoypadMotion.new()
	motion.device = 11
	motion.axis = JOY_AXIS_RIGHT_Y
	motion.axis_value = -0.8
	inputs.feed(motion, true)
	inputs.feed(_button(11, JOY_BUTTON_A, true), true)
	inputs.feed(_button(2, JOY_BUTTON_A, true), true)
	inputs.sample_sticks()
	var pilot := inputs.seats[0]
	motion.axis_value = 0.11
	inputs.feed(motion, false)
	inputs.sample_sticks()
	if pilot.aim != Vector2.UP or pilot.move_axis() != 0 or inputs.seats[1].aim:
		_fail("A neutral stick must keep only its owner's previous heading")
	motion.axis = JOY_AXIS_TRIGGER_RIGHT
	var presses := []
	for value: float in [0.2, 0.84, 0.55, 0.97, 0.36, 0.72, 0.14, 0.91]:
		motion.axis_value = value
		inputs.feed(motion, false)
		if pilot.pressed & Controls.ATTACK:
			presses.append(value)
		inputs.end_tick()
	if presses != [0.84, 0.91]:
		_fail("Jitter must never create a second trigger squeeze")
	inputs.disconnect_pad(11)
	inputs.feed(_button(11, JOY_BUTTON_X, true), false, true)
	inputs.sample_sticks()
	if pilot.aim or pilot.pressed:
		_fail("Disconnected right stick and trigger state must not follow a reused ID")
	motion.axis_value = 0.91
	inputs.feed(motion, false, true)
	motion.axis_value = 1.0
	inputs.feed(motion, false)
	if pilot.pressed & Controls.ATTACK:
		_fail("A squeeze begun in pause cannot fire on resume")
	inputs.release_devices()
	motion.axis_value = 0.8
	inputs.feed(motion, false)
	if pilot.pressed & Controls.ATTACK:
		_fail("Focus loss must not turn a held trigger into a new squeeze")


func _check_swaps() -> void:
	var inputs := Controls.new()
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_key(KEY_C), true)
	inputs.feed(_button(2, JOY_BUTTON_RIGHT_SHOULDER, true), true)
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	if inputs.lineup() != [0, 1, 2, 3] or inputs.seats[1].source != Controls.CPU:
		_fail("A single player can fill seats with CPU from either layout")
	if inputs.seats[3].source != 3:
		_fail("Pad A should join as a human")
	inputs.disconnect_pad(3)
	if inputs.seats[3].source != Controls.CPU or inputs.lineup().size() != 4:
		_fail("Disconnect must not remove a seat")
	inputs.feed(_key(KEY_A), false, true)
	inputs.feed(_button(3, JOY_BUTTON_X, true), false, true)
	if inputs.seats[3].source != 3:
		_fail("Returning pad must reclaim its previous CPU seat even if selection moved")
	inputs.disconnect_pad(3)
	inputs.feed(_button(10, JOY_BUTTON_X, true), false, true)
	if inputs.seats[3].source != 10:
		_fail("Unbound controls can claim the disconnected seat in pause")
	inputs.feed(_button(8, JOY_BUTTON_DPAD_RIGHT, true), false, true)
	inputs.feed(_button(8, JOY_BUTTON_A, true), false, true)
	if inputs.seats[0].source != Controls.WASD:
		_fail("Another device must never evict an active player")
	inputs.feed(_key(KEY_G), false, true)
	inputs.feed(_button(8, JOY_BUTTON_X, true), false, true)
	if inputs.seats[0].source != 8 or inputs.seats[3].source != 10:
		_fail("Turning a person into a CPU and back must preserve neighbors")


func _check_reassigned_pad() -> void:
	var inputs := Controls.new()
	inputs.feed(_button(7, JOY_BUTTON_A, true), true)
	inputs.feed(_key(KEY_C), true)
	inputs.disconnect_pad(7)
	inputs.feed(_key(KEY_D), true)
	inputs.feed(_button(7, JOY_BUTTON_A, true), true)
	inputs.disconnect_pad(7)
	inputs.feed(_button(7, JOY_BUTTON_X, true), false, true)
	if inputs.seats[0].source != Controls.CPU or inputs.seats[1].source != 7:
		_fail("A pad that switched seats in the lobby must reclaim only its latest fighter")
	inputs.seats[0].button(Controls.RIGHT, true)
	inputs.feed(_button(7, JOY_BUTTON_DPAD_LEFT, true), false)
	inputs.clear_actions()
	if inputs.seats[0].move_axis() != 0 or inputs.seats[1].move_axis() != -1:
		_fail("Only human-held movement may carry into a rematch")


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _button(device: int, code: JoyButton, down: bool) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = code
	event.pressed = down
	return event


func _expect_masks(inputs: Controls, expected: Array) -> void:
	for i: int in expected.size():
		if inputs.seats[i].held != expected[i]:
			_fail("Cross-talk or missing command on P%d" % (i + 1))


func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
