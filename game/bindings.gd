extends RefCounted

# Gameplay bindings for the keyboard and mouse pilot and for every gamepad.
# Menu commands keep fixed keys, so a rebind can never strand anyone in the lobby.

enum Side { DESK, PAD }

# The Controls action bits in table order: LEFT, RIGHT, JUMP, DROP, ATTACK, DODGE.
const ACTIONS := [1, 2, 4, 32, 8, 16]
const NAMES := ["MOVE LEFT", "MOVE RIGHT", "JUMP", "DROP", "SHOOT", "DASH"]
const IDS := ["left", "right", "jump", "drop", "shoot", "dash"]
const SLOTS := [3, 2]
const NONE := -1
# Mouse buttons and triggers share a code space with keys and pad buttons.
const MOUSE := 1 << 24
const TRIGGER := 1 << 8
const PULL := 0.60
const DEFAULTS := [
	[[KEY_A], [KEY_D], [KEY_W], [KEY_S], [MOUSE | MOUSE_BUTTON_LEFT], [KEY_SPACE, KEY_SHIFT, KEY_G]],
	[
		[JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_DPAD_RIGHT], [JOY_BUTTON_A], [JOY_BUTTON_DPAD_DOWN],
		[JOY_BUTTON_X, TRIGGER | JOY_AXIS_TRIGGER_RIGHT], [JOY_BUTTON_B],
	],
]
# Pause, start, fullscreen and sound answer these everywhere, even mid-match.
const RESERVED := [
	[KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F11, KEY_M],
	[JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE],
]
const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "MOUSE L", MOUSE_BUTTON_RIGHT: "MOUSE R", MOUSE_BUTTON_MIDDLE: "MOUSE MID",
	MOUSE_BUTTON_WHEEL_UP: "WHEEL UP", MOUSE_BUTTON_WHEEL_DOWN: "WHEEL DOWN",
	MOUSE_BUTTON_WHEEL_LEFT: "WHEEL L", MOUSE_BUTTON_WHEEL_RIGHT: "WHEEL R",
	MOUSE_BUTTON_XBUTTON1: "MOUSE 4", MOUSE_BUTTON_XBUTTON2: "MOUSE 5",
}
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "BACK", JOY_BUTTON_GUIDE: "GUIDE", JOY_BUTTON_START: "START",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "DPAD UP", JOY_BUTTON_DPAD_DOWN: "DPAD DOWN",
	JOY_BUTTON_DPAD_LEFT: "DPAD LEFT", JOY_BUTTON_DPAD_RIGHT: "DPAD RIGHT",
	JOY_BUTTON_MISC1: "SHARE", JOY_BUTTON_PADDLE1: "PADDLE 1", JOY_BUTTON_PADDLE2: "PADDLE 2",
	JOY_BUTTON_PADDLE3: "PADDLE 3", JOY_BUTTON_PADDLE4: "PADDLE 4", JOY_BUTTON_TOUCHPAD: "TOUCHPAD",
}

# table[side][row] holds SLOTS[side] codes, NONE for an empty slot.
var table: Array = []
var _lookup: Array[Dictionary] = [{}, {}]


func _init() -> void:
	reset()


func reset() -> void:
	table = []
	for side: int in SLOTS.size():
		var rows := []
		for row: int in ACTIONS.size():
			var slots := []
			slots.resize(SLOTS[side])
			slots.fill(NONE)
			var preset: Array = DEFAULTS[side][row]
			for i: int in preset.size():
				slots[i] = preset[i]
			rows.append(slots)
		table.append(rows)
	_index()


func copy() -> RefCounted:
	var twin: RefCounted = get_script().new()
	twin.table = table.duplicate(true)
	twin._index()
	return twin


func matches(other: RefCounted) -> bool:
	return table == other.table


func code(side: int, row: int, slot: int) -> int:
	return table[side][row][slot]


func bits(side: int, input: int) -> int:
	return _lookup[side].get(input, 0)


func bind(side: int, row: int, slot: int, input: int) -> int:
	# One input drives one action. Returns the row it left, or NONE.
	var moved := NONE
	for r: int in ACTIONS.size():
		var slots: Array = table[side][r]
		for s: int in slots.size():
			if slots[s] == input and not (r == row and s == slot):
				slots[s] = NONE
				if r != row:
					moved = r
	table[side][row][slot] = input
	_index()
	return moved


func clear(side: int, row: int, slot: int) -> void:
	table[side][row][slot] = NONE
	_index()


func write(file: ConfigFile) -> void:
	for row: int in IDS.size():
		file.set_value("controls", IDS[row] + "_keys", table[Side.DESK][row])
		file.set_value("controls", IDS[row] + "_pad", table[Side.PAD][row])


func read(file: ConfigFile) -> Error:
	# Older presets have no controls section and keep the defaults.
	var loaded := []
	for side: int in SLOTS.size():
		var seen := {}
		var rows := []
		for row: int in IDS.size():
			var name: String = IDS[row] + ("_keys" if side == Side.DESK else "_pad")
			var slots: Variant = file.get_value("controls", name, table[side][row])
			if not slots is Array or slots.size() != SLOTS[side]:
				return ERR_INVALID_DATA
			for input: Variant in slots:
				if not input is int:
					return ERR_INVALID_DATA
				if input == NONE:
					continue
				if seen.has(input) or not accepts(side, input):
					return ERR_INVALID_DATA
				seen[input] = true
			rows.append(slots.duplicate())
		loaded.append(rows)
	table = loaded
	_index()
	return OK


static func accepts(side: int, input: int) -> bool:
	if input in RESERVED[side]:
		return false
	if side == Side.PAD:
		if input & TRIGGER:
			return input in [TRIGGER | JOY_AXIS_TRIGGER_LEFT, TRIGGER | JOY_AXIS_TRIGGER_RIGHT]
		return input >= 0 and input < JOY_BUTTON_SDL_MAX
	if input & MOUSE:
		var button := input & ~MOUSE
		return button >= MOUSE_BUTTON_LEFT and button <= MOUSE_BUTTON_XBUTTON2
	return input > 0 and input < MOUSE and not OS.get_keycode_string(input).is_empty()


static func key_of(event: InputEventKey) -> int:
	return event.physical_keycode if event.physical_keycode else event.keycode


static func code_of(event: InputEvent, side: int) -> int:
	# The binding a fresh press would make on this side, reserved or not.
	if side == Side.DESK:
		if event is InputEventKey and event.pressed and not event.echo:
			return key_of(event)
		if event is InputEventMouseButton and event.pressed:
			return MOUSE | event.button_index
	elif event is InputEventJoypadButton and event.pressed:
		return event.button_index
	elif event is InputEventJoypadMotion and event.axis_value >= PULL:
		if event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			return TRIGGER | event.axis
	return NONE


static func describe(side: int, input: int) -> String:
	if input == NONE:
		return "--"
	if side == Side.PAD:
		if input & TRIGGER:
			return "LT" if (input & ~TRIGGER) == JOY_AXIS_TRIGGER_LEFT else "RT"
		return PAD_NAMES.get(input, "BUTTON %d" % input)
	if input & MOUSE:
		return MOUSE_NAMES.get(input & ~MOUSE, "MOUSE %d" % (input & ~MOUSE))
	return OS.get_keycode_string(input).to_upper()


func _index() -> void:
	_lookup = [{}, {}]
	for side: int in SLOTS.size():
		for row: int in ACTIONS.size():
			for input: int in table[side][row]:
				if input != NONE:
					_lookup[side][input] = ACTIONS[row]
