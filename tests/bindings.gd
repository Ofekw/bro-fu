extends SceneTree

const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Rules = preload("res://game/rules.gd")

const DESK := Bindings.Side.DESK
const PAD := Bindings.Side.PAD
const RT := Bindings.TRIGGER | JOY_AXIS_TRIGGER_RIGHT
const LT := Bindings.TRIGGER | JOY_AXIS_TRIGGER_LEFT

var failures := 0


func _initialize() -> void:
	_check_defaults()
	_check_moves()
	_check_reserved()
	_check_capture()
	_check_round_trip()
	_check_repairs()
	quit(failures)


func _check_defaults() -> void:
	var table := Bindings.new()
	var desk := {
		KEY_A: Controls.LEFT, KEY_D: Controls.RIGHT, KEY_W: Controls.JUMP, KEY_S: Controls.DROP,
		KEY_SPACE: Controls.DODGE, KEY_SHIFT: Controls.DODGE, KEY_G: Controls.DODGE,
		Bindings.MOUSE | MOUSE_BUTTON_LEFT: Controls.ATTACK,
	}
	var pad := {
		JOY_BUTTON_DPAD_LEFT: Controls.LEFT, JOY_BUTTON_DPAD_RIGHT: Controls.RIGHT,
		JOY_BUTTON_A: Controls.JUMP, JOY_BUTTON_DPAD_DOWN: Controls.DROP,
		JOY_BUTTON_X: Controls.ATTACK, RT: Controls.ATTACK, JOY_BUTTON_B: Controls.DODGE,
	}
	for input: int in desk:
		if table.bits(DESK, input) != desk[input]:
			_fail("Default keyboard and mouse must match the original layout: %s" % Bindings.describe(DESK, input))
	for input: int in pad:
		if table.bits(PAD, input) != pad[input]:
			_fail("Default pad must match the original layout: %s" % Bindings.describe(PAD, input))
	if table.bits(DESK, KEY_J) or table.bits(PAD, JOY_BUTTON_Y) or table.bits(PAD, LT):
		_fail("Unbound inputs must not drive any action")
	if Bindings.ACTIONS != [Controls.LEFT, Controls.RIGHT, Controls.JUMP, Controls.DROP, Controls.ATTACK, Controls.DODGE]:
		_fail("Binding rows must use the Controls action bits")


func _check_moves() -> void:
	var table := Bindings.new()
	var moved := table.bind(DESK, 2, 1, KEY_SPACE) # Jump, second slot
	if moved != 5 or table.bits(DESK, KEY_SPACE) != Controls.JUMP or table.code(DESK, 5, 0) != Bindings.NONE:
		_fail("Binding a used key must move it and empty its old slot")
	if table.bits(DESK, KEY_W) != Controls.JUMP or table.bits(DESK, KEY_SHIFT) != Controls.DODGE:
		_fail("A move must not disturb neighboring slots")
	if table.bind(DESK, 2, 0, KEY_SPACE) != Bindings.NONE or table.code(DESK, 2, 1) != Bindings.NONE:
		_fail("Moving a key within its own row must leave one copy and report no other row")
	if table.code(DESK, 2, 0) != KEY_SPACE or table.bits(DESK, KEY_W):
		_fail("The replaced key must stop driving the action")
	table.clear(DESK, 2, 0)
	if table.bits(DESK, KEY_SPACE):
		_fail("A cleared slot must release its input")
	table.bind(PAD, 2, 0, LT)
	table.bind(PAD, 4, 1, JOY_BUTTON_A)
	if table.bits(PAD, LT) != Controls.JUMP or table.bits(PAD, JOY_BUTTON_A) != Controls.ATTACK:
		_fail("Pad buttons and triggers must bind independently of the keyboard")
	if table.bits(PAD, RT) or table.bits(DESK, KEY_A) != Controls.LEFT:
		_fail("A pad rebind must not touch the keyboard table or keep the replaced trigger")
	var twin := table.copy() as Bindings
	twin.bind(DESK, 0, 0, KEY_J)
	if table.bits(DESK, KEY_J) or not twin.bits(DESK, KEY_J) or table.matches(twin):
		_fail("A copy must be independent of its source")
	twin.reset()
	if not twin.matches(Bindings.new()):
		_fail("Reset must restore every default")


func _check_reserved() -> void:
	for key: Key in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F11, KEY_M]:
		if Bindings.accepts(DESK, key):
			_fail("%s must stay reserved for menus" % Bindings.describe(DESK, key))
	for button: JoyButton in [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]:
		if Bindings.accepts(PAD, button):
			_fail("Pad %s must stay reserved for menus" % Bindings.describe(PAD, button))
	for key: int in [KEY_J, KEY_UP, KEY_SHIFT, KEY_TAB, KEY_F, Bindings.MOUSE | MOUSE_BUTTON_RIGHT]:
		if not Bindings.accepts(DESK, key):
			_fail("%s should be bindable" % Bindings.describe(DESK, key))
	for button: int in [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_STICK, LT, RT]:
		if not Bindings.accepts(PAD, button):
			_fail("Pad %s should be bindable" % Bindings.describe(PAD, button))
	for nonsense: int in [Bindings.NONE, 0, 1, 9, 31, 97, 127, 0x263A, KEY_SPECIAL | 999, Bindings.MOUSE, Bindings.MOUSE | 99]:
		if Bindings.accepts(DESK, nonsense):
			_fail("Keyboard code %d must be rejected" % nonsense)
	for key: int in [KEY_SPACE, KEY_ASCIITILDE, KEY_BRACKETRIGHT, KEY_F1, KEY_KP_1, KEY_SECTION]:
		if not Bindings.accepts(DESK, key):
			_fail("%s is a real key and should be bindable" % Bindings.describe(DESK, key))
	for nonsense: int in [Bindings.NONE, 99, Bindings.TRIGGER | JOY_AXIS_LEFT_X]:
		if Bindings.accepts(PAD, nonsense):
			_fail("Pad code %d must be rejected" % nonsense)
	if Bindings.describe(PAD, RT) != "RT" or Bindings.describe(DESK, Bindings.MOUSE | MOUSE_BUTTON_LEFT) != "MOUSE L":
		_fail("Triggers and mouse buttons need readable names")
	if Bindings.describe(DESK, KEY_SPACE) != "SPACE" or Bindings.describe(PAD, Bindings.NONE) != "--":
		_fail("Keys and empty slots need readable names")


func _check_capture() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_Q
	key.physical_keycode = KEY_A
	key.pressed = true
	if Bindings.code_of(key, DESK) != KEY_A or Bindings.code_of(key, PAD) != Bindings.NONE:
		_fail("Key capture must use the physical position and only fill keyboard slots")
	key.echo = true
	if Bindings.code_of(key, DESK) != Bindings.NONE:
		_fail("Key repeat must not count as a fresh press")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_XBUTTON1
	mouse.pressed = true
	if Bindings.code_of(mouse, DESK) != Bindings.MOUSE | MOUSE_BUTTON_XBUTTON1:
		_fail("A mouse press must be capturable")
	mouse.pressed = false
	if Bindings.code_of(mouse, DESK) != Bindings.NONE:
		_fail("A mouse release must not bind")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_Y
	button.pressed = true
	if Bindings.code_of(button, PAD) != JOY_BUTTON_Y or Bindings.code_of(button, DESK) != Bindings.NONE:
		_fail("Pad buttons must only fill pad slots")
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_TRIGGER_LEFT
	motion.axis_value = 0.4
	if Bindings.code_of(motion, PAD) != Bindings.NONE:
		_fail("A light trigger touch must not bind")
	motion.axis_value = 0.9
	if Bindings.code_of(motion, PAD) != LT:
		_fail("A full trigger pull must bind")
	motion.axis = JOY_AXIS_LEFT_Y
	if Bindings.code_of(motion, PAD) != Bindings.NONE:
		_fail("Sticks must never be captured as buttons")


func _check_round_trip() -> void:
	var path := "user://test-bindings-%d.cfg" % OS.get_process_id()
	var table := Bindings.new()
	table.bind(DESK, 2, 0, KEY_UP)
	table.bind(DESK, 4, 1, Bindings.MOUSE | MOUSE_BUTTON_RIGHT)
	table.bind(PAD, 5, 0, LT)
	table.clear(PAD, 4, 1)
	if table.save_to(path) != OK:
		_fail("Could not save test bindings")
		return
	var loaded := Bindings.new()
	if loaded.read_from(path) != OK or loaded.repairs:
		_fail("Saved bindings must load without repairs")
	elif not loaded.matches(table):
		_fail("Bindings must survive a save and load")
	elif loaded.bits(PAD, RT) or loaded.bits(PAD, JOY_BUTTON_B):
		_fail("Cleared and replaced pad inputs must stay unbound after loading")
	var rules := Rules.new()
	rules.save_to(path)
	var preset := ConfigFile.new()
	preset.load(path)
	if preset.has_section("controls") or preset.has_section("layout"):
		_fail("House rules must be saved without any controls")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check_repairs() -> void:
	# Each damaged entry falls back on its own: [entry, saved value, row, side, expected slots, repairs].
	var none := Bindings.NONE
	var cases := {
		"a key used twice keeps its first use": ["jump_keys", [KEY_D, none, none], 2, DESK, [none, none, none], 1],
		"a reserved key is dropped": ["jump_keys", [KEY_ENTER, KEY_UP, none], 2, DESK, [none, KEY_UP, none], 1],
		"junk key codes are dropped": ["jump_keys", [1, 0x263A, KEY_SPECIAL | 999], 2, DESK, [none, none, none], 3],
		"a short row is padded": ["jump_pad", [JOY_BUTTON_A], 2, PAD, [JOY_BUTTON_A, none], 0],
		"a long row loses its extras": ["shoot_pad", [JOY_BUTTON_X, RT, JOY_BUTTON_Y], 4, PAD, [JOY_BUTTON_X, RT], 1],
		"empty extras are harmless": ["shoot_pad", [JOY_BUTTON_X, RT, none], 4, PAD, [JOY_BUTTON_X, RT], 0],
		"a broken row takes its defaults": ["left_keys", KEY_A, 0, DESK, [KEY_A, none, none], 1],
		"a missing row takes its defaults": ["left_keys", null, 0, DESK, [KEY_A, none, none], 1],
		"a stray value is dropped": ["left_keys", ["A", none, none], 0, DESK, [none, none, none], 1],
	}
	var path := "user://test-repair-bindings-%d.cfg" % OS.get_process_id()
	for reason: String in cases:
		var entry: Array = cases[reason]
		var loaded := _tampered(path, {entry[0]: entry[1]})
		if loaded == null:
			_fail("A file where %s must still load" % reason)
			continue
		var side: int = entry[3]
		var slots := []
		for slot: int in Bindings.SLOTS[side]:
			slots.append(loaded.code(side, entry[2], slot))
		if slots != entry[4] or loaded.repairs != entry[5]:
			_fail("Expected %s: got %s with %d repairs" % [reason, slots, loaded.repairs])
		if loaded.code(DESK, 1, 0) != KEY_D or loaded.code(PAD, 5, 0) != JOY_BUTTON_B:
			_fail("Repairing one entry must keep the rest of the file when %s" % reason)
	var crowded := _tampered(path, {"jump_keys": [KEY_SPACE, none, none], "dash_keys": "oops"})
	if not crowded or [crowded.code(DESK, 5, 0), crowded.code(DESK, 5, 1), crowded.code(DESK, 5, 2)] != [KEY_SHIFT, KEY_G, none]:
		_fail("A broken row's defaults must skip inputs the file already uses")
	var garbage := FileAccess.open(path, FileAccess.WRITE)
	garbage.store_string("[[[ not a config")
	garbage.close()
	var kept := Bindings.new()
	kept.bind(DESK, 0, 0, KEY_J)
	var before := kept.copy() as Bindings
	if kept.read_from(path) == OK or not kept.matches(before):
		_fail("An unreadable controls file must be refused and change nothing")
	var newer := ConfigFile.new()
	newer.set_value("controls", "version", Bindings.VERSION + 1)
	newer.save(path)
	if kept.read_from(path) != ERR_FILE_UNRECOGNIZED or not kept.matches(before):
		_fail("A controls file from a newer version must be refused and change nothing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _tampered(path: String, changes: Dictionary) -> Bindings:
	Bindings.new().save_to(path)
	var file := ConfigFile.new()
	file.load(path)
	for entry: String in changes:
		if changes[entry] == null:
			file.erase_section_key("layout", entry)
		else:
			file.set_value("layout", entry, changes[entry])
	file.save(path)
	var loaded := Bindings.new()
	return loaded if loaded.read_from(path) == OK else null


func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
