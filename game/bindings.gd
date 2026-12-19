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

# Saved as user://controls.cfg, apart from the house rules.
const VERSION := 1

# table[side][row] holds SLOTS[side] codes, NONE for an empty slot.
var table: Array = []
# Entries the last read_from had to drop or replace.
var repairs := 0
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


func save_to(path: String) -> Error:
	var file := ConfigFile.new()
	file.set_value("controls", "version", VERSION)
	for side: int in SLOTS.size():
		for row: int in IDS.size():
			file.set_value("layout", _entry(side, row), table[side][row])
	return file.save(path)


func read_from(path: String) -> Error:
	# Keep whatever is sound. A bad entry falls back on its own and counts as a repair:
	# a broken row takes its defaults, a stray, reserved or repeated input is dropped,
	# and a short row is padded. Only an unreadable file or version is refused.
	var file := ConfigFile.new()
	var result := file.load(path)
	if result != OK:
		return result
	var version: Variant = file.get_value("controls", "version", VERSION)
	if not version is int or version != VERSION:
		return ERR_FILE_UNRECOGNIZED
	repairs = 0
	var loaded := []
	for side: int in SLOTS.size():
		var seen := {}
		var rows := []
		var broken: Array[int] = []
		for row: int in IDS.size():
			var slots := []
			slots.resize(SLOTS[side])
			slots.fill(NONE)
			var saved: Variant = file.get_value("layout", _entry(side, row)) if file.has_section_key("layout", _entry(side, row)) else null
			if not saved is Array:
				repairs += 1
				broken.append(row)
			else:
				for i: int in saved.size():
					var input: Variant = saved[i]
					if input is int and input == NONE:
						continue
					if i >= SLOTS[side] or not input is int or seen.has(input) or not accepts(side, input):
						repairs += 1
						continue
					slots[i] = input
					seen[input] = true
			rows.append(slots)
		# Broken rows take their defaults last, minus any input the file already uses.
		for row: int in broken:
			var slot := 0
			for input: int in DEFAULTS[side][row]:
				if not seen.has(input):
					rows[row][slot] = input
					seen[input] = true
					slot += 1
		loaded.append(rows)
	table = loaded
	_index()
	return OK


static func _entry(side: int, row: int) -> String:
	return IDS[row] + ("_keys" if side == Side.DESK else "_pad")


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
	# Real keys survive a trip through their name. Control codes, stray characters,
	# lowercase twins and unassigned special codes do not.
	if input <= 0 or input >= KEY_SPECIAL << 1 or (input >= KEY_SPECIAL and input & 0xFFFF >= 0x200):
		return false
	return OS.find_keycode_from_string(OS.get_keycode_string(input)) == input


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
