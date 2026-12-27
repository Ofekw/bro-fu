extends RefCounted

# One player's gameplay bindings: a keyboard and mouse half and a gamepad half.
# Each seat keeps its own, used by whichever device pilots it.
# Menu commands keep fixed keys, so a rebind can never strand anyone in the lobby.

const Letters = preload("res://game/ui/letters.gd")

enum Side { DESK, PAD }

# The Controls action bits in table order: LEFT, RIGHT, JUMP, DROP, ATTACK, DODGE, BRO.
# They must match the constants in game/controls.gd; tests/bindings.gd checks them.
const ACTIONS := [1, 2, 4, 32, 8, 16, 64]
const NAMES := ["MOVE LEFT", "MOVE RIGHT", "JUMP", "DROP", "SHOOT", "DASH", "BRO-FU"]
const IDS := ["left", "right", "jump", "drop", "shoot", "dash", "bro"]
const SLOTS := [3, 3]
const NONE := -1
# Mouse buttons and triggers share a code space with keys and pad buttons.
const MOUSE := 1 << 24
const TRIGGER := 1 << 8
const PULL := 0.60
const DEFAULTS := [
	[
		[KEY_A], [KEY_D], [KEY_W], [KEY_S], [MOUSE | MOUSE_BUTTON_LEFT], [KEY_SPACE, KEY_SHIFT, KEY_G],
		[MOUSE | MOUSE_BUTTON_RIGHT, KEY_E],
	],
	[
		[JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_DPAD_RIGHT], [JOY_BUTTON_A], [JOY_BUTTON_DPAD_DOWN],
		[JOY_BUTTON_X, TRIGGER | JOY_AXIS_TRIGGER_RIGHT], [JOY_BUTTON_B],
		[JOY_BUTTON_LEFT_SHOULDER, TRIGGER | JOY_AXIS_TRIGGER_LEFT],
	],
]
# What a pad does in a sword fight. Down is for aiming there, so it doesn't drop by itself.
const SWORD_PAD := [
	[JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_DPAD_RIGHT], [JOY_BUTTON_A], [],
	[JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER], [JOY_BUTTON_X],
	[JOY_BUTTON_Y, TRIGGER | JOY_AXIS_TRIGGER_LEFT, TRIGGER | JOY_AXIS_TRIGGER_RIGHT],
]
const SWORD_NAMES := {"shoot": "SLASH", "bro": "THROW"}
# Pause, start, fullscreen and sound answer these everywhere, even mid-match.
const RESERVED := [
	[KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F11, KEY_M],
	[JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE],
]
const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "L CLICK", MOUSE_BUTTON_RIGHT: "R CLICK", MOUSE_BUTTON_MIDDLE: "M CLICK",
	MOUSE_BUTTON_WHEEL_UP: "WHEEL UP", MOUSE_BUTTON_WHEEL_DOWN: "WHEEL DOWN",
	MOUSE_BUTTON_WHEEL_LEFT: "WHEEL L", MOUSE_BUTTON_WHEEL_RIGHT: "WHEEL R",
	MOUSE_BUTTON_XBUTTON1: "MOUSE 4", MOUSE_BUTTON_XBUTTON2: "MOUSE 5",
}
# Names that are long, or whose mark the pixel font can't draw.
const SHORT_KEYS := {
	KEY_QUOTEDBL: "QUOTE", KEY_DOLLAR: "DOLLAR", KEY_PERCENT: "PCT", KEY_AMPERSAND: "AMP",
	KEY_ASTERISK: "STAR", KEY_SEMICOLON: "SEMI", KEY_AT: "AT", KEY_BACKSLASH: "BSLASH",
	KEY_ASCIICIRCUM: "CARET", KEY_UNDERSCORE: "UNDER", KEY_QUOTELEFT: "GRAVE",
	KEY_BRACELEFT: "L BRACE", KEY_BRACERIGHT: "R BRACE", KEY_ASCIITILDE: "TILDE", KEY_SPACE: "SPACE",
	KEY_BACKTAB: "BACKTAB", KEY_BACKSPACE: "BKSP", KEY_PAGEUP: "PG UP", KEY_PAGEDOWN: "PG DN",
	KEY_META: "WIN", KEY_CAPSLOCK: "CAPS", KEY_NUMLOCK: "NUM LK", KEY_SCROLLLOCK: "SCR LK",
	KEY_FORWARD: "FWD", KEY_REFRESH: "REFRESH", KEY_VOLUMEDOWN: "VOL-", KEY_VOLUMEMUTE: "MUTE",
	KEY_VOLUMEUP: "VOL+", KEY_MEDIAPLAY: "PLAY", KEY_MEDIASTOP: "STOP", KEY_MEDIAPREVIOUS: "PREV",
	KEY_MEDIANEXT: "NEXT", KEY_MEDIARECORD: "REC", KEY_HOMEPAGE: "WEB", KEY_FAVORITES: "FAVS",
	KEY_STANDBY: "SLEEP", KEY_OPENURL: "URL", KEY_LAUNCHMAIL: "MAIL", KEY_LAUNCHMEDIA: "MEDIA",
	KEY_LAUNCH0: "APP 0", KEY_LAUNCH1: "APP 1", KEY_LAUNCH2: "APP 2", KEY_LAUNCH3: "APP 3",
	KEY_LAUNCH4: "APP 4", KEY_LAUNCH5: "APP 5", KEY_LAUNCH6: "APP 6", KEY_LAUNCH7: "APP 7",
	KEY_LAUNCH8: "APP 8", KEY_LAUNCH9: "APP 9", KEY_LAUNCHA: "APP A", KEY_LAUNCHB: "APP B",
	KEY_LAUNCHC: "APP C", KEY_LAUNCHD: "APP D", KEY_LAUNCHE: "APP E", KEY_LAUNCHF: "APP F",
	KEY_KEYBOARD: "OSK", KEY_JIS_EISU: "EISU", KEY_JIS_KANA: "KANA", KEY_KP_MULTIPLY: "KP STAR",
	KEY_KP_DIVIDE: "KP /", KEY_KP_SUBTRACT: "KP -", KEY_KP_ADD: "KP +", KEY_KP_PERIOD: "KP .",
	KEY_KP_ENTER: "KP ENTER",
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

# Saved as user://controls.cfg, apart from the house rules, one section per seat.
const VERSION := 2
const SECTIONS := ["p1", "p2", "p3", "p4"]
const STICKS := "sticks_swapped"

## Whether everyone fights with swords. That has buttons and a file of its own.
static var swords := false

# table[side][row] holds SLOTS[side] codes, NONE for an empty slot.
var table: Array = []
## Whether the right stick moves and the left one aims.
var swapped := false
# Entries the last read had to drop or replace.
var repairs := 0
var _lookup: Array[Dictionary] = [{}, {}]


func _init() -> void:
	reset()


func reset() -> void:
	swapped = false
	table = []
	for side: int in SLOTS.size():
		var rows := []
		for row: int in ACTIONS.size():
			var slots := []
			slots.resize(SLOTS[side])
			slots.fill(NONE)
			var preset: Array = defaults(side)[row]
			for i: int in preset.size():
				slots[i] = preset[i]
			rows.append(slots)
		table.append(rows)
	_index()


func copy() -> RefCounted:
	var twin: RefCounted = get_script().new()
	twin.table = table.duplicate(true)
	twin.swapped = swapped
	twin._index()
	return twin


func matches(other: RefCounted) -> bool:
	return table == other.table and swapped == other.swapped


func missing() -> String:
	# The first action this layout leaves without any way to do it, or "". The left
	# stick moves and drops on a pad, so only the pad's other actions need a button. The
	# Bro-Fu is a house rule, and nobody has to use it.
	for side: int in SLOTS.size():
		for row: int in ACTIONS.size():
			if (IDS[row] == "bro" and not swords) or (side == Side.PAD and ACTIONS[row] in [1, 2, 32]):
				continue
			if table[side][row].all(func(input: int) -> bool: return input == NONE):
				return "NO %s FOR %s" % ["KEY" if side == Side.DESK else "PAD BUTTON", name_of(row)]
	return ""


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


## Takes over somebody's keys and mouse buttons from another layout, unless that leaves something without any.
func take_keys(other: RefCounted) -> void:
	var mine: Array = table[Side.DESK]
	table[Side.DESK] = other.table[Side.DESK].duplicate(true)
	if not missing().is_empty():
		table[Side.DESK] = mine
	_index()


func write(file: ConfigFile, section: String) -> void:
	for side: int in SLOTS.size():
		for row: int in IDS.size():
			file.set_value(section, _entry(side, row), table[side][row])
	file.set_value(section, STICKS, swapped)


func read(file: ConfigFile, section: String) -> void:
	# Keep whatever is sound. A bad entry falls back on its own and counts as a repair:
	# a broken row takes its defaults, a stray, reserved or repeated input is dropped,
	# and a short row is padded. A missing section is a player who never rebound.
	repairs = 0
	if not file.has_section(section):
		reset()
		return
	var sticks: Variant = file.get_value(section, STICKS, false)
	swapped = sticks is bool and sticks
	repairs += int(not sticks is bool)
	var loaded := []
	for side: int in SLOTS.size():
		var seen := {}
		var rows := []
		var broken: Array[int] = []
		for row: int in IDS.size():
			var slots := []
			slots.resize(SLOTS[side])
			slots.fill(NONE)
			var saved: Variant = file.get_value(section, _entry(side, row)) if file.has_section_key(section, _entry(side, row)) else null
			if not saved is Array:
				# A file from before The Bro-Fu has no row for it, and nothing is wrong with that.
				if IDS[row] != "bro" or file.has_section_key(section, _entry(side, row)):
					repairs += 1
				broken.append(row)
			else:
				var dropped := false
				for i: int in saved.size():
					var input: Variant = saved[i]
					if input is int and input == NONE:
						continue
					if i >= SLOTS[side] or not input is int or seen.has(input) or not accepts(side, input):
						repairs += 1
						dropped = true
						continue
					slots[i] = input
					seen[input] = true
				# Repairs that leave nothing behind count as a broken row. A row the
				# player cleared on purpose has nothing to drop and stays empty.
				if dropped and slots.all(func(input: int) -> bool: return input == NONE):
					broken.append(row)
			rows.append(slots)
		# Broken rows take their defaults last, minus any input the file already uses.
		for row: int in broken:
			var slot := 0
			for input: int in defaults(side)[row]:
				if not seen.has(input):
					rows[row][slot] = input
					seen[input] = true
					slot += 1
		loaded.append(rows)
	table = loaded
	_index()


static func defaults(side: int) -> Array:
	return SWORD_PAD if swords and side == Side.PAD else DEFAULTS[side]


static func name_of(row: int) -> String:
	return SWORD_NAMES.get(IDS[row], NAMES[row]) if swords else NAMES[row]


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
	return key_name(input)


static func key_name(code: int) -> String:
	# Prefer the printed key (A on AZERTY, not Q). Web and headless do not
	# support the layout query, so use the stored physical key there.
	var label := 0
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		label = DisplayServer.keyboard_get_label_from_physical(code as Key)
	var name := _key_word(label) if label else ""
	if name.is_empty() or not drawable(name):
		name = _key_word(code)
	return name if drawable(name) else "KEY"


static func _key_word(code: int) -> String:
	if SHORT_KEYS.has(code):
		return SHORT_KEYS[code]
	if code > 32 and code < 127 and drawable(char(code).to_upper()):
		return char(code).to_upper()
	return OS.get_keycode_string(code).to_upper()


static func drawable(name: String) -> bool:
	# The game's letters are capitals, digits and a few marks; anything else draws blank.
	for letter: String in name:
		if letter != " " and not Letters.CUTS.has(letter):
			return false
	return true


static func fit(name: String, width: int) -> String:
	# Cut a long name with a visible mark instead of silently.
	return name if name.length() <= width else name.left(width - 1) + "."


func _index() -> void:
	_lookup = [{}, {}]
	for side: int in SLOTS.size():
		for row: int in ACTIONS.size():
			for input: int in table[side][row]:
				if input != NONE:
					_lookup[side][input] = ACTIONS[row]
