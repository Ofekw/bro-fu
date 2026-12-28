extends SceneTree

const Controls = preload("res://game/controls.gd")
const Bindings = preload("res://game/bindings.gd")

var failures := 0


func _initialize() -> void:
	_check_four_pads()
	_check_seat_finder()
	_check_keyboard_and_pads()
	_check_twin_sticks()
	_check_swapped_sticks()
	_check_heading()
	_check_swaps()
	_check_reassigned_pad()
	_check_custom_bindings()
	_check_fixed_menus()
	_check_rebind_release()
	_check_shared_pad_actions()
	_check_shared_keys()
	_check_stale_holds()
	_check_menu_carry()
	_check_seat_layouts()
	_check_shuffled_layouts()
	_check_join_layout_carry()
	_check_reconnect_layout()
	_check_guide_follows_presses()
	_check_carry_from_mouse_and_trigger()
	_check_trigger_through_disconnect()
	_check_trigger_through_focus_loss()
	_check_menu_roles()
	_check_touches()
	_check_places()
	_check_bros()
	quit(failures)


# What counts as somebody touching a gamepad: a button, a trigger, or a stick that was at rest. The right stick's first word is
# where it rests, because an unknown gamepad can have a trigger there.
func _check_touches() -> void:
	var inputs := Controls.new()
	for step: Array in [
		[_button(4, JOY_BUTTON_START, true), true], [_button(4, JOY_BUTTON_START, false), false],
		[_trigger(4, JOY_AXIS_LEFT_X, 0.3), false], [_trigger(4, JOY_AXIS_LEFT_X, -0.7), true], [_trigger(4, JOY_AXIS_LEFT_X, -0.9), false],
		[_trigger(4, JOY_AXIS_LEFT_X, 0.1), false], [_trigger(4, JOY_AXIS_LEFT_Y, 0.8), true],
		[_trigger(4, JOY_AXIS_TRIGGER_LEFT, 0.2), false], [_trigger(4, JOY_AXIS_TRIGGER_LEFT, 0.9), true], [_trigger(4, JOY_AXIS_TRIGGER_LEFT, 1.0), false],
		[_trigger(4, JOY_AXIS_RIGHT_X, -1.0), false], [_trigger(4, JOY_AXIS_RIGHT_Y, -1.0), false],
		[_trigger(4, JOY_AXIS_RIGHT_Y, -0.2), false], [_trigger(4, JOY_AXIS_RIGHT_Y, -0.8), true],
		[_key(KEY_F), false],
	]:
		if inputs.touches(step[0]) != step[1]:
			_fail("%s must%s count as a touch" % [step[0].as_text(), "" if step[1] else " not"])
		inputs.feed(step[0], false)


# Somebody new gets an open seat, then a computer player's, and last of all one that's kept for another gamepad.
func _check_places() -> void:
	var inputs := Controls.new()
	for device: int in [8, 3]:
		inputs.connect_pad(device)
	inputs.wake(8)
	if not inputs.gather() or inputs.gather() or inputs.kept_for(0) != 3 or inputs.seats[1].source != 8:
		_fail("Every gamepad must get one seat, the lowest number first, and the computer plays for one nobody touched")
	if inputs.seat_for(3, Controls.SOLO_ORDER) != 0:
		_fail("A gamepad must get the seat that's kept for it")
	var found: Array[int] = []
	for step: Array in [[], [2, Controls.CPU], [3, Controls.WASD], [2, 9], [0, 11]]:
		if step:
			inputs.seats[step[0]].assign(step[1])
		found.append(inputs.seat_for(20, Controls.SOLO_ORDER))
	if found != [2, 3, 2, 0, -1]:
		_fail("Somebody new must go to seats 2, 3, 2, 0 and nowhere, not %s" % [found])


# Who plays whom in the sword game. Two people can be the same bro, and the others make way for them. Each step is what somebody
# does on the fighters page, and who everybody is afterwards.
func _check_bros() -> void:
	var inputs := Controls.new()
	inputs.choices = 4
	inputs.usual.assign([2, 0, 1, 3])
	inputs.settle()
	for step: Array in [
		# Whoever comes in is who stands there. Left and right change him, around the ends of the list.
		[_button(5, JOY_BUTTON_A, true), [2, 0, 1, 3]], [_button(5, JOY_BUTTON_DPAD_RIGHT, true), [3, 0, 1, 2]],
		[_button(6, JOY_BUTTON_A, true), [3, 0, 1, 2]], [_button(6, JOY_BUTTON_DPAD_LEFT, true), [3, 3, 1, 2]],
		[_key(KEY_F), [3, 3, 1, 2]], [_key(KEY_D), [3, 3, 2, 0]], [_key(KEY_LEFT), [3, 3, 1, 0]],
		[_key(KEY_RIGHT), [3, 3, 2, 0]], [_key(KEY_A), [3, 3, 1, 0]],
		# A push of the stick is one step, however many values it sends, and the next one counts once it has come back.
		[_trigger(5, JOY_AXIS_LEFT_X, 0.3), [3, 3, 1, 0]], [_trigger(5, JOY_AXIS_LEFT_X, 0.7), [0, 3, 1, 2]],
		[_trigger(5, JOY_AXIS_LEFT_X, 0.9), [0, 3, 1, 2]], [_trigger(5, JOY_AXIS_LEFT_X, 0.4), [0, 3, 1, 2]],
		[_trigger(5, JOY_AXIS_LEFT_X, 0.8), [0, 3, 1, 2]], [_trigger(5, JOY_AXIS_LEFT_X, 0.2), [0, 3, 1, 2]],
		[_trigger(5, JOY_AXIS_LEFT_X, 0.8), [1, 3, 1, 2]], [_trigger(5, JOY_AXIS_LEFT_X, -0.7), [0, 3, 1, 2]],
		# One that's pushed already while they come in changes nobody.
		[_trigger(7, JOY_AXIS_LEFT_X, 0.9), [0, 3, 1, 2]], [_button(7, JOY_BUTTON_A, true), [0, 3, 1, 2]],
		[_trigger(7, JOY_AXIS_LEFT_X, 0.95), [0, 3, 1, 2]], [_trigger(7, JOY_AXIS_LEFT_X, 0.0), [0, 3, 1, 2]],
		[_trigger(7, JOY_AXIS_LEFT_X, 0.9), [0, 3, 1, 3]],
		# Whoever leaves makes way like the others, and is who they chose once they're back.
		[_button(7, JOY_BUTTON_B, true), [0, 3, 1, 2]], [_button(7, JOY_BUTTON_A, true), [0, 3, 1, 3]],
	]:
		var chosen := inputs.cursor
		var cue := inputs.setup_input(step[0], Controls.Page.FIGHTERS)
		if not step[0] is InputEventJoypadMotion:
			var release: InputEvent = step[0].duplicate()
			release.set(&"pressed", false)
			inputs.setup_input(release, Controls.Page.FIGHTERS)
		inputs.settle()
		if inputs.bros != step[1] or (cue == Controls.Cue.CAST and inputs.cursor != chosen):
			_fail("After \"%s\" by device %d the bros must be %s, not %s, and the place somebody chose must stay (%d, now %d)" \
				% [step[0].as_text(), step[0].device, step[1], inputs.bros, chosen, inputs.cursor])
	if inputs.picks() != [0, 3, 1, 3]:
		_fail("All four have chosen by now, but what's remembered is %s" % [inputs.picks()])
	inputs.feed(_button(5, JOY_BUTTON_DPAD_RIGHT, true), false)
	inputs.feed(_button(6, JOY_BUTTON_DPAD_RIGHT, true), false, true)
	inputs.settle()
	if inputs.bros != [0, 3, 1, 3]:
		_fail("In a match, and while it's paused, nobody may become somebody else")
	var whose := {}
	for id: int in 4:
		whose[inputs.seats[id].source] = inputs.bros[id]
	for turn: int in 2:
		inputs.teams(5)
	inputs.settle()
	for id: int in 4:
		if inputs.seats[1].source == 6 or inputs.bros[id] != whose[inputs.seats[id].source]:
			_fail("Mixed teams must leave everybody the bro they are: %s" % [inputs.bros])


func _check_carry_from_mouse_and_trigger() -> void:
	# Movement bound to a mouse button or a trigger and held in a menu carries into play.
	var inputs := Controls.new()
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	inputs.feed(_button(3, JOY_BUTTON_A, false), true)
	var next := _copies(inputs)
	next[0].bind(Bindings.Side.DESK, 0, 1, Bindings.MOUSE | MOUSE_BUTTON_RIGHT)
	next[0].bind(Bindings.Side.DESK, 2, 1, Bindings.MOUSE | MOUSE_BUTTON_MIDDLE)
	next[1].bind(Bindings.Side.PAD, 1, 1, Bindings.TRIGGER | JOY_AXIS_TRIGGER_LEFT)
	inputs.rebind(next)
	inputs.feed(_mouse(MOUSE_BUTTON_RIGHT, true, Vector2(200, 200)), true)
	inputs.feed(_mouse(MOUSE_BUTTON_MIDDLE, true, Vector2(200, 200)), true)
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_LEFT, 0.9), true)
	if inputs.seats[0].held != Controls.LEFT:
		_fail("A mouse button bound to movement must carry from a menu, and only movement")
	if inputs.seats[1].held != Controls.RIGHT:
		_fail("A trigger bound to movement must carry from a menu")
	inputs.feed(_mouse(MOUSE_BUTTON_RIGHT, false, Vector2(200, 200)), false)
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_LEFT, 0.1), false)
	if inputs.seats[0].held or inputs.seats[1].held:
		_fail("Letting go after the menu must stop the carried movement")


func _check_trigger_through_disconnect() -> void:
	var inputs := Controls.new()
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	var next := _copies(inputs)
	next[0].bind(Bindings.Side.PAD, 5, 1, Bindings.TRIGGER | JOY_AXIS_TRIGGER_LEFT)
	inputs.rebind(next)
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_LEFT, 0.9), false)
	inputs.disconnect_pad(3)
	inputs.feed(_button(3, JOY_BUTTON_A, true), false, true) # Back in the same seat
	var seat := inputs.seats[0]
	if seat.source != 3 or seat.held:
		_fail("A trigger held through a disconnect must not come back held")
	inputs.end_tick()
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_LEFT, 0.9), false)
	if not seat.pressed & Controls.DODGE:
		_fail("After a reconnect the trigger must fire on its next squeeze")


func _check_trigger_through_focus_loss() -> void:
	var inputs := Controls.new()
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	var seat := inputs.seats[0]
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	inputs.release_devices()
	inputs.end_tick()
	if seat.held:
		_fail("Losing focus must let go of a held trigger")
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_RIGHT, 0.95), false)
	if seat.pressed:
		_fail("A trigger still squeezed from before the focus loss must not fire again")
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_RIGHT, 0.1), false)
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	if not seat.pressed & Controls.ATTACK:
		_fail("Released and squeezed again, the trigger must fire")


func _check_menu_roles() -> void:
	# Each fixed menu input reports its job, so the editor can warn about it.
	var keys: Array = Controls.MENU_KEYS.keys() + [KEY_F, KEY_O, KEY_H, KEY_C, KEY_T, KEY_TAB, KEY_SPACE, KEY_LEFT, KEY_RIGHT]
	var buttons: Array = Controls.MENU_PAD.keys() + [
		JOY_BUTTON_A, JOY_BUTTON_Y, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
	]
	for key: Key in keys:
		if Controls.menu_role(Bindings.Side.DESK, key).is_empty():
			_fail("Menu key %s needs a role" % OS.get_keycode_string(key))
	for button: JoyButton in buttons:
		if Controls.menu_role(Bindings.Side.PAD, button).is_empty():
			_fail("Menu button %d needs a role" % button)
	if not Controls.menu_role(Bindings.Side.DESK, KEY_J).is_empty():
		_fail("A key with no menu job must not warn")
	# How good the computer players are is only up to people with swords.
	for swords: bool in [true, false]:
		Bindings.swords = swords
		for side: int in 2:
			if Controls.menu_role(side, Controls.SKILL_INPUTS[side]).is_empty() == swords:
				_fail("%s needs a role with swords and none with guns" % Bindings.describe(side, Controls.SKILL_INPUTS[side]))


func _check_guide_follows_presses() -> void:
	var inputs := Controls.new()
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	inputs.cursor = 3
	var fresh := Controls.new()
	fresh.cursor = 2
	if fresh.guide_seat() != 2:
		_fail("Before anyone presses, the guide must show the selected card")
	inputs.feed(_key(KEY_W), false)
	if inputs.guide_seat() != 0:
		_fail("A key press must show the keyboard player's layout")
	inputs.feed(_button(3, JOY_BUTTON_X, true), false)
	if inputs.guide_seat() != 1:
		_fail("A pad press must show that pad's player")
	inputs.feed(_key(KEY_W, false), false)
	var stick := InputEventJoypadMotion.new()
	stick.device = 3
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.9
	inputs.feed(_key(KEY_D), false)
	inputs.feed(stick, false)
	var wander := InputEventMouseMotion.new()
	wander.position = Vector2(400, 300)
	inputs.feed(wander, false)
	inputs.feed(_key(KEY_D, false), false)
	inputs.feed(_button(7, JOY_BUTTON_Y, true), false)
	if inputs.guide_seat() != 0:
		_fail("Releases, stick motion, the mouse moving and unseated pads must not flip the guide")
	inputs.feed(_trigger(3, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	if inputs.guide_seat() != 1:
		_fail("Squeezing a trigger counts as a press")
	inputs.feed(_button(3, JOY_BUTTON_B, true), true) # P2 leaves
	if inputs.guide_seat() != inputs.cursor:
		_fail("Once that player leaves, the guide must go back to the selected card")


func _copies(inputs: Controls) -> Array[Bindings]:
	var result: Array[Bindings] = []
	for layout: Bindings in inputs.layouts():
		result.append(layout.copy() as Bindings)
	return result


func _check_seat_layouts() -> void:
	# Each seat reads its own layout, whatever device pilots it.
	var inputs := Controls.new()
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_button(2, JOY_BUTTON_A, true), true)
	inputs.feed(_button(2, JOY_BUTTON_A, false), true)
	inputs.feed(_button(7, JOY_BUTTON_A, true), true)
	inputs.feed(_button(7, JOY_BUTTON_A, false), true)
	if inputs.lineup() != [0, 1, 2]:
		_fail("Keyboard and two pads must take P1 to P3")
		return
	var next := _copies(inputs)
	next[1].bind(Bindings.Side.PAD, 2, 0, JOY_BUTTON_Y) # P2 jumps on Y
	next[1].bind(Bindings.Side.DESK, 2, 0, KEY_J) # and would jump on J at the keyboard
	inputs.rebind(next)
	inputs.feed(_button(2, JOY_BUTTON_Y, true), false)
	inputs.feed(_button(7, JOY_BUTTON_Y, true), false)
	inputs.feed(_button(7, JOY_BUTTON_A, true), false)
	inputs.feed(_key(KEY_J), false)
	inputs.feed(_key(KEY_W), false)
	_expect_masks(inputs, [Controls.JUMP, Controls.JUMP, Controls.JUMP, 0])
	inputs.end_tick()
	inputs.feed(_button(2, JOY_BUTTON_A, true), false)
	if inputs.seats[1].pressed:
		_fail("P2's old jump button must be free once P2 moves Jump to Y")
	if inputs.seats[0].held & Controls.JUMP == 0 or inputs.layout_of(Controls.WASD) != inputs.seats[0].layout:
		_fail("The keyboard in P1 must keep P1's layout while P2 rebinds")


func _check_shuffled_layouts() -> void:
	# With four in, the teams come back mixed after everyone for themselves. Every layout moves with its player.
	var inputs := Controls.new()
	var moves := [0]
	inputs.layouts_moved.connect(func() -> void: moves[0] += 1)
	inputs.feed(_key(KEY_F), true)
	for pad: int in [1, 2, 3]:
		inputs.feed(_button(pad, JOY_BUTTON_A, true), true)
		inputs.feed(_button(pad, JOY_BUTTON_A, false), true)
	for turn: int in 2:
		inputs.teams(Controls.WASD)
	if moves[0]:
		_fail("Shuffling identical layouts has nothing to save")
	var next := _copies(inputs)
	for i: int in next.size():
		next[i].bind(Bindings.Side.PAD, 2, 0, [JOY_BUTTON_Y, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_MISC1][i])
	inputs.rebind(next)
	var owned := {}
	for device: int in [Controls.WASD, 1, 2, 3]:
		owned[device] = inputs.layout_of(device)
	var before := [inputs.seat_of(1), inputs.seat_of(2), inputs.seat_of(3)]
	for alone: bool in [true, false]:
		inputs.teams(Controls.WASD)
		if inputs.solo != alone or ([inputs.seat_of(1), inputs.seat_of(2), inputs.seat_of(3)] == before) != alone:
			_fail("Everyone must keep their seat when they fight alone, and move when the teams come back")
	for device: int in owned:
		if inputs.layout_of(device) != owned[device]:
			_fail("A shuffled player must keep their own layout in the new seat")
	if moves[0] < 1:
		_fail("Moving different layouts between seats must ask for a save")
	inputs.feed(_button(2, JOY_BUTTON_X, true), false)
	for turn: int in 2:
		inputs.teams(Controls.WASD)
	if inputs.guide_seat() != inputs.seat_of(2):
		_fail("The guide must follow the last player into their new seat")


func _check_join_layout_carry() -> void:
	# An unseated pad has no layout, so its held inputs wait for the seat it joins.
	var inputs := Controls.new()
	var next := _copies(inputs)
	next[0].bind(Bindings.Side.PAD, 1, 0, JOY_BUTTON_RIGHT_STICK) # P1 moves right on R3
	next[0].bind(Bindings.Side.PAD, 2, 0, JOY_BUTTON_LEFT_STICK) # and jumps on L3
	inputs.rebind(next)
	inputs.feed(_button(4, JOY_BUTTON_RIGHT_STICK, true), true)
	inputs.feed(_button(4, JOY_BUTTON_LEFT_STICK, true), true)
	inputs.feed(_button(4, JOY_BUTTON_A, true), true)
	var seat := inputs.seats[0]
	if seat.source != 4 or seat.held != Controls.RIGHT:
		_fail("Joining must carry movement held under the new seat's layout, and only movement")
	inputs.feed(_button(4, JOY_BUTTON_LEFT_STICK, false), false)
	inputs.feed(_button(4, JOY_BUTTON_LEFT_STICK, true), false)
	if not seat.pressed & Controls.JUMP:
		_fail("A non-movement input held through the join must press afresh")


func _check_reconnect_layout() -> void:
	# A dropped pad hands its fighter to the CPU. Coming back, with the same id or a
	# new one, the player finds their layout waiting in the seat.
	var inputs := Controls.new()
	inputs.feed(_button(5, JOY_BUTTON_A, true), true)
	inputs.feed(_button(6, JOY_BUTTON_A, true), true)
	var next := _copies(inputs)
	next[0].bind(Bindings.Side.PAD, 2, 0, JOY_BUTTON_Y)
	inputs.rebind(next)
	var mine := inputs.seats[0].layout
	inputs.disconnect_pad(5)
	inputs.feed(_button(5, JOY_BUTTON_A, true), false, true)
	if inputs.layout_of(5) != mine:
		_fail("A pad returning with its old id must get its layout back")
	inputs.disconnect_pad(5)
	inputs.feed(_button(9, JOY_BUTTON_A, true), false, true)
	if inputs.seat_of(9) != 0 or inputs.layout_of(9) != mine:
		_fail("A pad back under a new id must take the selected CPU seat and its layout")
	inputs.end_tick()
	inputs.feed(_button(9, JOY_BUTTON_Y, true), false)
	if inputs.seats[0].pressed != Controls.JUMP:
		_fail("The returning player's custom jump must work at once")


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


# Somebody can have their sticks the other way round. In menus the left one goes on doing what it always did.
func _check_swapped_sticks() -> void:
	Bindings.swords = true
	var inputs := Controls.new()
	inputs.seats[1].layout.swapped = true
	var push := func(device: int, axis: JoyAxis, value: float, lobby := false) -> void:
		var motion := InputEventJoypadMotion.new()
		motion.device = device
		motion.axis = axis
		motion.axis_value = value
		inputs.feed(motion, lobby)
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	# They come in with the right stick already pushed.
	push.call(4, JOY_AXIS_RIGHT_X, 0.9, true)
	inputs.feed(_button(4, JOY_BUTTON_A, true), true)
	var usual := inputs.seats[0]
	var other := inputs.seats[1]
	if usual.source != 3 or other.source != 4 or other.move_axis() < 0.9:
		_fail("Whoever joins with their moving stick pushed must run at once, not %.2f" % other.move_axis())
	inputs.end_tick()
	push.call(4, JOY_AXIS_LEFT_Y, -0.9)
	push.call(3, JOY_AXIS_LEFT_X, -0.9)
	push.call(3, JOY_AXIS_RIGHT_Y, 0.9)
	inputs.sample_sticks()
	if usual.move_axis() > -0.9 or usual.aim != Vector2.LEFT or usual.pointed != Vector2.DOWN:
		_fail("Nobody else's sticks may be swapped along: %.2f, %s, %s" % [usual.move_axis(), usual.aim, usual.pointed])
	if other.move_axis() < 0.9 or other.aim != Vector2.RIGHT or other.pointed != Vector2.UP:
		_fail("Swapped, the right stick must move and slash and the left one aim a throw: %.2f, %s, %s" % [other.move_axis(), other.aim, other.pointed])
	# Without the aiming stick they aim where they go, and Jump drops them while they point down.
	push.call(4, JOY_AXIS_LEFT_Y, 0.0)
	push.call(4, JOY_AXIS_RIGHT_X, 0.0)
	push.call(4, JOY_AXIS_RIGHT_Y, 0.95)
	inputs.feed(_button(4, JOY_BUTTON_A, true), false)
	inputs.sample_sticks()
	if other.aim != Vector2.DOWN or not other.pressed & Controls.DROP:
		_fail("Down on the stick that moves them must aim there and let them drop with Jump")
	inputs.end_tick()
	# Swapping them in mid-push takes hold at once.
	var next: Array[Bindings] = []
	for seat: Controls.Seat in inputs.seats:
		next.append(seat.layout.copy())
	next[0].swapped = true
	next[1].swapped = false
	inputs.rebind(next)
	inputs.sample_sticks()
	if usual.move_axis() or usual.aim != Vector2.DOWN or usual.pointed != Vector2.LEFT:
		_fail("Sticks swapped in mid-push must do their new jobs right away: %.2f, %s, %s" % [usual.move_axis(), usual.aim, usual.pointed])
	if other.move_axis() or other.heading() or other.pointed != Vector2.DOWN:
		_fail("Swapped back, the right stick must only aim again")
	Bindings.swords = false


# Where they're pointing for a dash. The keyboard's jump key is also its up, a pad's jump button isn't.
func _check_heading() -> void:
	var inputs := Controls.new()
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	inputs.feed(_button(3, JOY_BUTTON_A, false), true)
	var desk := inputs.seats[0]
	var pad := inputs.seats[1]
	for press: Array in [
		[[], Vector2.ZERO], [[KEY_W], Vector2.UP], [[KEY_S], Vector2.DOWN], [[KEY_A, KEY_D], Vector2.ZERO],
		[[KEY_D, KEY_W], Vector2(1, -1)], [[KEY_A, KEY_S], Vector2(-1, 1)], [[KEY_A, KEY_W, KEY_S], Vector2.LEFT],
	]:
		for code: Key in press[0]:
			inputs.feed(_key(code), false)
		if not desk.heading().is_equal_approx(press[1].normalized()):
			_fail("Keys %s must point %s, not %s" % [press[0], press[1], desk.heading()])
		for code: Key in press[0]:
			inputs.feed(_key(code, false), false)
	for press: Array in [
		[[JOY_BUTTON_A], Vector2.ZERO], [[JOY_BUTTON_DPAD_UP], Vector2.UP], [[JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT], Vector2(-1, -1)],
		[[JOY_BUTTON_DPAD_DOWN], Vector2.DOWN],
	]:
		for code: JoyButton in press[0]:
			inputs.feed(_button(3, code, true), false)
		if not pad.heading().is_equal_approx(press[1].normalized()):
			_fail("Buttons %s must point %s, not %s" % [press[0], press[1], pad.heading()])
		for code: JoyButton in press[0]:
			inputs.feed(_button(3, code, false), false)
	# A stick that's nearly level or nearly upright is exactly that, and one that has hardly moved points nowhere.
	for push: Array in [
		[Vector2(0.3, -0.3), Vector2.ZERO], [Vector2(0.9, -0.2), Vector2.RIGHT], [Vector2(-0.2, -0.9), Vector2.UP],
		[Vector2(0.6, 0.6), Vector2(1, 1)], [Vector2(-0.8, -0.5), Vector2(-0.8, -0.5)],
	]:
		for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			inputs.feed(_trigger(3, axis, push[0][axis]), false)
		if not pad.heading().is_equal_approx(push[1].normalized()):
			_fail("A stick at %s must point %s, not %s" % [push[0], push[1], pad.heading()])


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


func _check_custom_bindings() -> void:
	var inputs := Controls.new()
	for table: Bindings in inputs.layouts():
		table.bind(Bindings.Side.DESK, 2, 0, KEY_SPACE) # Space jumps, leaving Shift and G on dash
		table.bind(Bindings.Side.DESK, 4, 0, KEY_J) # J replaces the left mouse button
		table.bind(Bindings.Side.DESK, 0, 1, Bindings.MOUSE | MOUSE_BUTTON_RIGHT)
		table.bind(Bindings.Side.PAD, 2, 0, JOY_BUTTON_RIGHT_SHOULDER)
		table.bind(Bindings.Side.PAD, 5, 1, Bindings.TRIGGER | JOY_AXIS_TRIGGER_LEFT)
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_button(6, JOY_BUTTON_X, true), true)
	inputs.feed(_button(6, JOY_BUTTON_X, false), true)
	if inputs.lineup() != [0, 1]:
		_fail("Menu joins must not depend on gameplay bindings")
		return
	inputs.feed(_key(KEY_SPACE), false)
	inputs.feed(_key(KEY_W), false)
	inputs.feed(_button(6, JOY_BUTTON_RIGHT_SHOULDER, true), false)
	inputs.feed(_button(6, JOY_BUTTON_A, true), false)
	_expect_masks(inputs, [Controls.JUMP, Controls.JUMP])
	inputs.end_tick()
	inputs.pointer = Vector2(300, 200)
	inputs.feed(_mouse(MOUSE_BUTTON_LEFT, true, Vector2(640, 360)), false)
	if inputs.seats[0].pressed or inputs.click.is_finite():
		_fail("An unbound mouse button must neither shoot nor fix the shot angle")
	inputs.feed(_mouse(MOUSE_BUTTON_LEFT, false, Vector2(640, 360)), false)
	inputs.feed(_key(KEY_J), false)
	if inputs.seats[0].pressed != Controls.ATTACK or inputs.click.is_finite():
		_fail("A shooting key must fire and keep aiming at the pointer")
	inputs.feed(_mouse(MOUSE_BUTTON_RIGHT, true, Vector2(10, 10)), false)
	if inputs.seats[0].move_axis() != -1:
		_fail("A mouse button can be bound to movement")
	inputs.feed(_mouse(MOUSE_BUTTON_RIGHT, false, Vector2(10, 10)), false)
	var trigger := InputEventJoypadMotion.new()
	trigger.device = 6
	trigger.axis = JOY_AXIS_TRIGGER_LEFT
	trigger.axis_value = 0.9
	inputs.feed(trigger, false)
	if not inputs.seats[1].pressed & Controls.DODGE or not inputs.seats[1].held & Controls.DODGE:
		_fail("A bound left trigger must press and hold its action")
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	inputs.end_tick()
	inputs.feed(trigger, false)
	if inputs.seats[1].pressed != Controls.ATTACK:
		_fail("Rebinding the left trigger must leave the default right trigger shooting")
	trigger.axis = JOY_AXIS_TRIGGER_LEFT
	trigger.axis_value = 0.1
	inputs.feed(trigger, false)
	if inputs.seats[1].held & Controls.DODGE:
		_fail("Letting go of a bound trigger must release its action")


func _check_fixed_menus() -> void:
	var inputs := Controls.new()
	for table: Bindings in inputs.layouts():
		table.bind(Bindings.Side.DESK, 2, 0, KEY_A) # A jumps
		table.bind(Bindings.Side.DESK, 0, 0, KEY_J) # J moves left
		table.bind(Bindings.Side.DESK, 2, 1, KEY_F) # F jumps too
		table.clear(Bindings.Side.DESK, 5, 2) # G no longer dashes
		table.bind(Bindings.Side.PAD, 2, 0, JOY_BUTTON_B) # B jumps
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_button(3, JOY_BUTTON_A, true), true)
	if inputs.lineup() != [0, 1] or inputs.seats[0].held:
		_fail("F and pad A must still join, and a menu press must not hold a gameplay action")
		return
	var cursor := inputs.cursor
	inputs.feed(_key(KEY_A), true)
	if inputs.cursor == cursor:
		_fail("A must still move the lobby selector after it is bound to Jump")
	inputs.feed(_key(KEY_A, false), true)
	inputs.feed(_key(KEY_J), true)
	if inputs.seats[0].held != Controls.LEFT:
		_fail("A bound movement key held in the lobby must carry into the match")
	inputs.feed(_key(KEY_J, false), true)
	inputs.feed(_button(3, JOY_BUTTON_B, true), true)
	if inputs.seats[1].source != Controls.EMPTY:
		_fail("Pad B must still leave the lobby after it is bound to Jump")
	inputs.feed(_key(KEY_G), true)
	if inputs.seats[0].source != Controls.EMPTY:
		_fail("G must still leave the lobby after it stops dashing")
	if inputs.feed(_key(KEY_O), false, true) != Controls.Cue.SETTINGS:
		_fail("O must open the controls editor from pause")
	if inputs.feed(_button(3, JOY_BUTTON_LEFT_SHOULDER, true), false, true) != Controls.Cue.SETTINGS:
		_fail("Pad LB must open the controls editor from pause")
	for table: Bindings in inputs.layouts():
		table.bind(Bindings.Side.DESK, 3, 0, KEY_O)
	if inputs.feed(_key(KEY_O), false) == Controls.Cue.SETTINGS:
		_fail("O bound to a move must not open settings mid-match")


func _check_rebind_release() -> void:
	var inputs := Controls.new()
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_key(KEY_D), false)
	inputs.feed(_button(8, JOY_BUTTON_DPAD_LEFT, true), true)
	var next := _copies(inputs)
	next[0].bind(Bindings.Side.DESK, 1, 0, KEY_L)
	inputs.rebind(next)
	inputs.feed(_key(KEY_D, false), false)
	inputs.feed(_button(8, JOY_BUTTON_A, true), true) # The pad joins as P2, still holding Left
	if inputs.seats[0].held:
		_fail("Saving new bindings must drop holds whose release would never arrive")
	if inputs.seats[1].held != Controls.LEFT:
		_fail("Rebinding P1 must not drop movement another pad is holding")
	inputs.feed(_key(KEY_L), false)
	if inputs.seats[0].held != Controls.RIGHT:
		_fail("The new binding must work right after saving")
	inputs.rebind(_copies(inputs))
	if inputs.seats[0].held != Controls.RIGHT:
		_fail("Saving unchanged bindings must keep held movement")
	next = _copies(inputs)
	next[1].bind(Bindings.Side.PAD, 0, 0, JOY_BUTTON_Y)
	inputs.rebind(next)
	inputs.feed(_button(8, JOY_BUTTON_DPAD_LEFT, false), false)
	if inputs.seats[1].held or inputs.seats[0].held != Controls.RIGHT:
		_fail("Rebinding P2 must drop only P2's holds")


func _check_shared_pad_actions() -> void:
	var inputs := Controls.new()
	inputs.feed(_button(4, JOY_BUTTON_A, true), true)
	inputs.feed(_button(4, JOY_BUTTON_A, false), true)
	var seat := inputs.seats[0]
	inputs.feed(_button(4, JOY_BUTTON_X, true), false)
	inputs.end_tick()
	inputs.feed(_trigger(4, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	if not seat.pressed & Controls.ATTACK:
		_fail("Squeezing RT while X holds Shoot must still fire")
	inputs.feed(_trigger(4, JOY_AXIS_TRIGGER_RIGHT, 0.1), false)
	if not seat.held & Controls.ATTACK:
		_fail("Letting go of RT must keep Shoot held while X is down")
	inputs.feed(_button(4, JOY_BUTTON_X, false), false)
	if seat.held:
		_fail("Shoot must release once X and RT are both up")
	inputs.feed(_trigger(4, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	inputs.end_tick()
	inputs.feed(_button(4, JOY_BUTTON_X, true), false)
	if not seat.pressed & Controls.ATTACK:
		_fail("Tapping X while RT holds Shoot must still fire")
	inputs.feed(_button(4, JOY_BUTTON_X, false), false)
	if not seat.held & Controls.ATTACK:
		_fail("Letting go of X must keep Shoot held while RT is squeezed")
	inputs.feed(_trigger(4, JOY_AXIS_TRIGGER_RIGHT, 0.1), false)
	if seat.held:
		_fail("Shoot must release once RT and X are both up")


func _check_shared_keys() -> void:
	var inputs := Controls.new()
	for table: Bindings in inputs.layouts():
		table.bind(Bindings.Side.DESK, 0, 1, KEY_LEFT)
		table.bind(Bindings.Side.DESK, 2, 1, KEY_UP)
	inputs.feed(_key(KEY_F), true)
	var seat := inputs.seats[0]
	inputs.feed(_key(KEY_A), false)
	inputs.feed(_key(KEY_LEFT), false)
	inputs.feed(_key(KEY_A, false), false)
	if seat.move_axis() != -1:
		_fail("Letting go of A must keep moving left while Left is held")
	inputs.feed(_key(KEY_LEFT, false), false)
	if seat.move_axis() != 0:
		_fail("Movement must stop once A and Left are both up")
	inputs.feed(_key(KEY_W), false)
	inputs.end_tick()
	inputs.feed(_key(KEY_UP), false)
	if seat.pressed != Controls.JUMP:
		_fail("A second jump key must press Jump even while the first holds it")
	inputs.feed(_key(KEY_W, false), false)
	if seat.held != Controls.JUMP:
		_fail("Letting go of W must not cut a jump that Up still holds")
	inputs.feed(_key(KEY_UP, false), false)
	inputs.end_tick()
	inputs.feed(_key(KEY_W), false)
	inputs.end_tick()
	inputs.feed(_key(KEY_W), false)
	if seat.pressed:
		_fail("A key pressed twice without a release must press only once")
	inputs.clear_actions()
	inputs.feed(_key(KEY_D), false)
	if seat.held != Controls.RIGHT:
		_fail("A jump held through a rematch must not come back as held")


func _check_stale_holds() -> void:
	var inputs := Controls.new()
	inputs.feed(_button(6, JOY_BUTTON_A, true), true)
	inputs.feed(_button(6, JOY_BUTTON_A, false), true)
	var seat := inputs.seats[0]
	inputs.feed(_button(6, JOY_BUTTON_DPAD_LEFT, true), false)
	inputs.feed(_trigger(6, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	inputs.disconnect_pad(6)
	inputs.feed(_button(6, JOY_BUTTON_X, true), false, true)
	if seat.source != 6 or seat.held:
		_fail("A pad that drops with inputs held must rejoin with nothing held")
	inputs.feed(_button(6, JOY_BUTTON_DPAD_LEFT, false), false)
	inputs.feed(_button(6, JOY_BUTTON_B, true), false)
	if seat.held != Controls.DODGE:
		_fail("Inputs held before a disconnect must not come back after a rejoin")
	inputs.feed(_button(6, JOY_BUTTON_B, false), false)
	inputs.end_tick()
	inputs.feed(_trigger(6, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	inputs.feed(_button(6, JOY_BUTTON_X, true), false)
	inputs.release_devices()
	if seat.held:
		_fail("Focus loss must drop every held input")
	inputs.end_tick()
	inputs.feed(_trigger(6, JOY_AXIS_TRIGGER_RIGHT, 0.95), false)
	if seat.pressed or seat.held:
		_fail("A trigger still latched after focus loss must not fire again")
	inputs.feed(_button(6, JOY_BUTTON_A, true), false)
	if seat.held != Controls.JUMP:
		_fail("Inputs dropped by focus loss must not come back as held")
	inputs.feed(_button(6, JOY_BUTTON_X, false), false)
	inputs.feed(_trigger(6, JOY_AXIS_TRIGGER_RIGHT, 0.1), false)
	inputs.end_tick()
	inputs.feed(_trigger(6, JOY_AXIS_TRIGGER_RIGHT, 0.9), false)
	if seat.pressed != Controls.ATTACK:
		_fail("A fresh squeeze after focus loss must fire")


func _check_menu_carry() -> void:
	var inputs := Controls.new()
	inputs.feed(_key(KEY_W), true)
	inputs.feed(_key(KEY_F), true)
	inputs.feed(_key(KEY_D), false)
	if inputs.seats[0].held != Controls.RIGHT:
		_fail("A jump key pressed in the lobby must not hold Jump in the match")
	inputs.feed(_trigger(5, JOY_AXIS_TRIGGER_RIGHT, 0.9), true)
	inputs.feed(_button(5, JOY_BUTTON_DPAD_LEFT, true), true)
	inputs.feed(_button(5, JOY_BUTTON_A, true), true)
	var seat := inputs.seats[1]
	if seat.source != 5 or seat.held != Controls.LEFT:
		_fail("A direction held in the lobby must carry into the match")
	inputs.end_tick()
	inputs.feed(_button(5, JOY_BUTTON_DPAD_RIGHT, true), false)
	if seat.held != Controls.LEFT | Controls.RIGHT or seat.pressed != Controls.RIGHT:
		_fail("A trigger squeezed in the lobby must not hold Shoot in the match")


func _trigger(device: int, axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	return event


func _mouse(button: MouseButton, down: bool, at: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = at
	return event


func _key(code: Key, down := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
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
