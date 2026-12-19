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
	_check_rejected_files()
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
	for nonsense: int in [Bindings.NONE, 0, Bindings.MOUSE, Bindings.MOUSE | 99]:
		if Bindings.accepts(DESK, nonsense):
			_fail("Keyboard code %d must be rejected" % nonsense)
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
	var rules := Rules.new()
	rules.ammo = 3
	rules.bindings.bind(DESK, 2, 0, KEY_UP)
	rules.bindings.bind(DESK, 4, 1, Bindings.MOUSE | MOUSE_BUTTON_RIGHT)
	rules.bindings.bind(PAD, 5, 0, LT)
	rules.bindings.clear(PAD, 4, 1)
	if rules.save_to(path) != OK:
		_fail("Could not save test bindings")
		return
	var loaded := Rules.new()
	if loaded.read_from(path) != OK:
		_fail("Saved bindings must load")
	elif not loaded.bindings.matches(rules.bindings) or loaded.ammo != 3:
		_fail("Bindings and rules must survive a save and load together")
	elif loaded.bindings.bits(PAD, RT) or loaded.bindings.bits(PAD, JOY_BUTTON_B):
		_fail("Cleared and replaced pad inputs must stay unbound after loading")
	var older := ConfigFile.new()
	older.set_value("rules", "ammo", 2)
	older.save(path)
	var upgraded := Rules.new()
	if upgraded.read_from(path) != OK or not upgraded.bindings.matches(Bindings.new()) or upgraded.ammo != 2:
		_fail("A preset from before custom controls must load with default bindings")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check_rejected_files() -> void:
	var path := "user://test-bad-bindings-%d.cfg" % OS.get_process_id()
	var cases := {
		"duplicate key": ["jump_keys", [KEY_D, Bindings.NONE, Bindings.NONE]],
		"reserved key": ["jump_keys", [KEY_ENTER, Bindings.NONE, Bindings.NONE]],
		"reserved button": ["dash_pad", [JOY_BUTTON_START, Bindings.NONE]],
		"wrong slot count": ["jump_pad", [JOY_BUTTON_A]],
		"not a list": ["left_keys", KEY_A],
		"not a code": ["left_keys", ["A", Bindings.NONE, Bindings.NONE]],
	}
	for reason: String in cases:
		var file := ConfigFile.new()
		file.set_value("rules", "ammo", 4)
		file.set_value("controls", cases[reason][0], cases[reason][1])
		file.save(path)
		var rules := Rules.new()
		rules.bindings.bind(DESK, 0, 0, KEY_J)
		var before := rules.bindings.copy() as Bindings
		if rules.read_from(path) != ERR_INVALID_DATA:
			_fail("A preset with a %s must be rejected" % reason)
		elif rules.ammo != 5 or not rules.bindings.matches(before):
			_fail("A rejected %s must leave every setting untouched" % reason)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
