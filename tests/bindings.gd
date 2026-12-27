extends SceneTree

const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Rules = preload("res://game/rules.gd")
const Drill = preload("res://game/ui/drill.gd")
const GuidePage = preload("res://game/ui/pages/guide.gd")
const Icon = preload("res://game/ui/icons.gd")
const Options = preload("res://game/ui/pages/options.gd")
const Settings = preload("res://game/settings.gd")

const DESK := Bindings.Side.DESK
const PAD := Bindings.Side.PAD
const RT := Bindings.TRIGGER | JOY_AXIS_TRIGGER_RIGHT
const LT := Bindings.TRIGGER | JOY_AXIS_TRIGGER_LEFT
# The guide has its buttons below the stage, or in a row of the sheet over a paused match.
const PLACES := [GuidePage.PRESSED.size.x, GuidePage.KEYED]
# The moves of a fight with guns, by their numbers.
const GUNS := [
	Drill.Move.MOVE, Drill.Move.JUMP, Drill.Move.DROP, Drill.Move.AIM, Drill.Move.SHOOT, Drill.Move.DASH, Drill.Move.BRO,
]

var failures := 0


func _initialize() -> void:
	_check_defaults()
	_check_moves()
	_check_reserved()
	_check_capture()
	_check_round_trip()
	_check_repairs()
	_check_labels()
	_check_guide()
	_check_drop()
	quit(failures)


func _check_labels() -> void:
	# Every input the editor accepts must get a name that the game's letters can draw
	# and that fits a binding cell without being cut.
	var codes := {DESK: [], PAD: []}
	for code: int in range(1, 0x7F) + range(KEY_SPECIAL, KEY_SPECIAL + 0x200):
		codes[DESK].append(code)
	for button: int in range(MOUSE_BUTTON_LEFT, MOUSE_BUTTON_XBUTTON2 + 1):
		codes[DESK].append(Bindings.MOUSE | button)
	codes[PAD].append_array(range(0, JOY_BUTTON_SDL_MAX) + [LT, RT])
	var checked := 0
	for side: int in codes:
		for code: int in codes[side]:
			# Unassigned key codes make the engine log a Unicode warning while it
			# names them. Real presses never carry those, so mute it for the scan.
			Engine.print_error_messages = false
			var accepted := Bindings.accepts(side, code)
			Engine.print_error_messages = true
			if not accepted:
				continue
			checked += 1
			var name := Bindings.describe(side, code)
			if name.is_empty() or not Bindings.drawable(name) or name.length() > Settings.CELL_LETTERS:
				_fail("Input %d reads '%s', which won't draw or fit its cell" % [code, name])
	if checked < 150:
		_fail("Expected to check every accepted input, only found %d" % checked)
	var expected := {
		KEY_BRACKETRIGHT: "]", KEY_SEMICOLON: "SEMI", KEY_QUOTELEFT: "GRAVE", KEY_KEYBOARD: "OSK",
		KEY_MEDIAPREVIOUS: "PREV", KEY_KP_SUBTRACT: "KP -", KEY_A: "A", KEY_1: "1", KEY_SPACE: "SPACE",
	}
	for code: int in expected:
		if Bindings.key_name(code) != expected[code]:
			_fail("Key %d should read '%s', got '%s'" % [code, expected[code], Bindings.key_name(code)])
	if Bindings.fit("ON-SCREEN", 5) != "ON-S." or Bindings.fit("JUMP", 5) != "JUMP":
		_fail("A cut name must end with a mark, and a short one must stay whole")


func _check_guide() -> void:
	# What comes first for each move, as long as nobody has changed anything.
	_shown_first({
		DESK: ["A D", "W", "S", "mouse", "mouse", "cluster plus SPACE", "mouse"],
		PAD: ["stick", "A", Icon.DOWN, "stick", "RT", "stick plus B", "LT"],
	}, GUNS)
	# With swords a punch is a slash without one, and on a gamepad a drop takes two at once.
	Bindings.swords = true
	var fencing := Drill.new().stops()
	_shown_first({
		DESK: ["mouse", "mouse", "mouse", "W", "cluster plus SPACE", "S", "A D"],
		PAD: ["B", "Y", "B", "A", "stick plus X", "stick plus A", "stick"],
	}, fencing)
	# Whichever stick moves is the one to push.
	var layout := Bindings.new()
	for swapped: bool in [false, true]:
		layout.swapped = swapped
		for move: int in [Drill.Move.MOVE, Drill.Move.DROP, Drill.Move.DASH, Drill.Move.AIM]:
			var wanted := "R" if swapped != (move == Drill.Move.AIM) else "L"
			for row: Array in GuidePage.ways(layout, PAD, move, true):
				for cap: GuidePage.Menu.Cap in row:
					if cap.art == &"stick" and cap.label != wanted:
						_fail("Move %d needs stick %s when swapped is %s, not %s" % [move, wanted, swapped, cap.label])
	Bindings.swords = false
	var level: PackedStringArray = _guide_cells(Bindings.new(), GuidePage.KEYED, false)[DESK][Drill.Move.DASH]
	if level[0] != "SPACE":
		_fail("If a dash only goes sideways, the guide should just show 'SPACE', not %s" % [level])
	# The longest names still fit.
	var crowded := Bindings.new()
	crowded.bind(DESK, 0, 0, KEY_MEDIARECORD)
	crowded.bind(DESK, 1, 0, KEY_KP_ENTER)
	crowded.bind(DESK, 2, 0, KEY_SCROLLLOCK)
	crowded.bind(DESK, 2, 1, KEY_BACKTAB)
	crowded.bind(DESK, 5, 0, KEY_NUMLOCK)
	crowded.bind(PAD, 0, 0, JOY_BUTTON_LEFT_SHOULDER)
	crowded.bind(PAD, 1, 0, JOY_BUTTON_RIGHT_SHOULDER)
	crowded.bind(PAD, 2, 0, JOY_BUTTON_TOUCHPAD)
	for wide: float in PLACES:
		_guide_cells(crowded, wide)
		Bindings.swords = true
		_guide_cells(crowded, wide, true, fencing)
		Bindings.swords = false
	# MOVE always shows a key for each side, so a second left key can't blur the pair.
	var extra := Bindings.new()
	extra.bind(DESK, 0, 1, KEY_SCROLLLOCK)
	var pairs: PackedStringArray = _guide_cells(extra, GuidePage.KEYED)[DESK][Drill.Move.MOVE]
	if pairs != PackedStringArray(["A D"]):
		_fail("Keyboard move should read 'A D', not %s" % [pairs])


func _shown_first(first: Dictionary, moves: Array) -> void:
	for wide: float in PLACES:
		var cells := _guide_cells(Bindings.new(), wide, true, moves)
		for side: int in first:
			for i: int in moves.size():
				if cells[side][i][0] != first[side][i]:
					_fail("On %.0f pixels the guide should show '%s' for move %d, not %s" % [wide, first[side][i], moves[i], cells[side][i]])


# What the guide shows for each of these moves on both sides of a layout, in a box this wide. It has to fit in there. Sticks
# and mice go by their names.
func _guide_cells(layout: Bindings, wide: float, any_way := true, moves: Array = GUNS) -> Dictionary[int, Array]:
	var cells: Dictionary[int, Array] = {DESK: [], PAD: []}
	for move: int in moves:
		var both: Array[Array] = [GuidePage.ways(layout, DESK, move, any_way), GuidePage.ways(layout, PAD, move, any_way)]
		var space := GuidePage.room(wide)
		var size := GuidePage.fit(both, wide)
		var takes := GuidePage.takes(both[DESK], size) + GuidePage.takes(both[PAD], size)
		if takes > space:
			_fail("The buttons for move %d take %.0f pixels, but there is room for %.0f" % [move, takes, space])
		for side: int in cells:
			var cell := PackedStringArray()
			for row: Array in both[side]:
				cell.append(" ".join(row.map(func(key: GuidePage.Menu.Cap) -> String: return String(key.art) if key.art else key.label)))
			cells[side].append(cell)
	return cells


# With swords a gamepad has no button for Drop. Its first field says what does it all the same, until somebody fills it.
func _check_drop() -> void:
	Bindings.swords = true
	var layout := Bindings.new()
	var drop := Bindings.ACTIONS.find(Controls.DROP)
	var jump := Bindings.ACTIONS.find(Controls.JUMP)
	_shows_drop(layout, "L A", "as long as nobody has changed anything")
	layout.bind(PAD, jump, 0, RT)
	_shows_drop(layout, "L RT", "once RT jumps")
	layout.swapped = true
	_shows_drop(layout, "R RT", "once the sticks are swapped")
	layout.bind(PAD, drop, 0, JOY_BUTTON_RIGHT_STICK)
	_shows_drop(layout, "", "once Drop has a button of its own")
	layout.clear(PAD, drop, 0)
	_shows_drop(layout, "R RT", "once that button is gone again")
	for slot: int in Bindings.SLOTS[PAD]:
		layout.clear(PAD, jump, slot)
	_shows_drop(layout, "", "while no button jumps")
	Bindings.swords = false


func _shows_drop(layout: Bindings, wanted: String, when: String) -> void:
	for row: int in Bindings.ACTIONS.size():
		for cell: int in Settings.COLUMNS:
			var names := PackedStringArray()
			for cap: GuidePage.Menu.Cap in Options.down_and_jump(layout, row, cell):
				if cap.label:
					names.append(cap.label)
			var here := wanted if Bindings.ACTIONS[row] == Controls.DROP and cell == Bindings.SLOTS[DESK] else ""
			if " ".join(names) != here:
				_fail("Field %d of %s should show '%s' %s, not '%s'" % [cell, Bindings.name_of(row), here, when, " ".join(names)])


func _check_defaults() -> void:
	var table := Bindings.new()
	var desk := {
		KEY_A: Controls.LEFT, KEY_D: Controls.RIGHT, KEY_W: Controls.JUMP, KEY_S: Controls.DROP,
		KEY_SPACE: Controls.DODGE, KEY_SHIFT: Controls.DODGE, KEY_G: Controls.DODGE,
		Bindings.MOUSE | MOUSE_BUTTON_LEFT: Controls.ATTACK,
		Bindings.MOUSE | MOUSE_BUTTON_RIGHT: Controls.BRO, KEY_E: Controls.BRO,
	}
	var pad := {
		JOY_BUTTON_DPAD_LEFT: Controls.LEFT, JOY_BUTTON_DPAD_RIGHT: Controls.RIGHT,
		JOY_BUTTON_A: Controls.JUMP, JOY_BUTTON_DPAD_DOWN: Controls.DROP,
		JOY_BUTTON_X: Controls.ATTACK, RT: Controls.ATTACK, JOY_BUTTON_B: Controls.DODGE,
		JOY_BUTTON_LEFT_SHOULDER: Controls.BRO, LT: Controls.BRO,
	}
	for input: int in desk:
		if table.bits(DESK, input) != desk[input]:
			_fail("Default keyboard and mouse must match the original layout: %s" % Bindings.describe(DESK, input))
	for input: int in pad:
		if table.bits(PAD, input) != pad[input]:
			_fail("Default pad must match the original layout: %s" % Bindings.describe(PAD, input))
	if table.bits(DESK, KEY_J) or table.bits(PAD, JOY_BUTTON_Y) or table.bits(PAD, JOY_BUTTON_RIGHT_SHOULDER):
		_fail("Unbound inputs must not drive any action")
	if Bindings.ACTIONS != [Controls.LEFT, Controls.RIGHT, Controls.JUMP, Controls.DROP, Controls.ATTACK, Controls.DODGE, Controls.BRO]:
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
	var usual := Bindings.new()
	usual.swapped = true
	var other := usual.copy() as Bindings
	if not other.swapped or not other.matches(usual) or other.matches(Bindings.new()):
		_fail("A copy must have its sticks the same way round, and that must count as a change")
	other.reset()
	if other.swapped or not usual.swapped:
		_fail("A reset must put the sticks back, but only its own")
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
	if Bindings.describe(PAD, RT) != "RT" or Bindings.describe(DESK, Bindings.MOUSE | MOUSE_BUTTON_LEFT) != "L CLICK":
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


func _layouts() -> Array[Bindings]:
	var result: Array[Bindings] = []
	for i: int in Bindings.SECTIONS.size():
		result.append(Bindings.new())
	return result


func _check_round_trip() -> void:
	var path := "user://test-bindings-%d.cfg" % OS.get_process_id()
	var saved := _layouts()
	saved[0].bind(DESK, 2, 0, KEY_UP)
	saved[1].bind(DESK, 4, 1, Bindings.MOUSE | MOUSE_BUTTON_RIGHT)
	saved[2].bind(PAD, 5, 0, LT)
	saved[2].swapped = true
	saved[3].clear(PAD, 4, 1)
	if Controls.save_layouts(path, saved) != OK:
		_fail("Could not save test bindings")
		return
	var loaded := Controls.load_layouts(path)
	if loaded.size() != 4:
		_fail("Saved layouts must load for all four players")
	else:
		for i: int in 4:
			if not loaded[i].matches(saved[i]) or loaded[i].repairs:
				_fail("P%d's layout must survive a save and load untouched" % (i + 1))
		if loaded[3].bits(PAD, RT) or not loaded[0].bits(PAD, RT):
			_fail("A cleared slot belongs to its own player only")
		if not loaded[2].swapped or loaded[0].swapped:
			_fail("Swapped sticks belong to their own player only")
	var rules := Rules.new()
	rules.save_to(path)
	var preset := ConfigFile.new()
	preset.load(path)
	if preset.has_section("controls") or preset.has_section("p1"):
		_fail("House rules must be saved without any controls")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check_repairs() -> void:
	# Each damaged entry falls back on its own: [entry, saved value, row, side, expected slots, repairs].
	var none := Bindings.NONE
	var cases := {
		"a key used twice keeps its first use": ["jump_keys", [KEY_D, KEY_UP, none], 2, DESK, [none, KEY_UP, none], 1],
		"a row emptied by repairs takes its defaults": ["jump_keys", [KEY_D, none, none], 2, DESK, [KEY_W, none, none], 1],
		"a row cleared on purpose stays empty": ["jump_keys", [none, none, none], 2, DESK, [none, none, none], 0],
		"a reserved key is dropped": ["jump_keys", [KEY_ENTER, KEY_UP, none], 2, DESK, [none, KEY_UP, none], 1],
		"junk key codes are dropped": ["jump_keys", [1, 0x263A, KEY_SPECIAL | 999], 2, DESK, [KEY_W, none, none], 3],
		"a short row is padded": ["jump_pad", [JOY_BUTTON_A], 2, PAD, [JOY_BUTTON_A, none, none], 0],
		"a long row loses its extras": ["shoot_pad", [JOY_BUTTON_X, RT, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER], 4, PAD, [JOY_BUTTON_X, RT, JOY_BUTTON_Y], 1],
		"empty extras are harmless": ["shoot_pad", [JOY_BUTTON_X, RT, none, none], 4, PAD, [JOY_BUTTON_X, RT, none], 0],
		"a broken row takes its defaults": ["left_keys", KEY_A, 0, DESK, [KEY_A, none, none], 1],
		"a missing row takes its defaults": ["left_keys", null, 0, DESK, [KEY_A, none, none], 1],
		"a stray value is dropped": ["left_keys", ["A", KEY_J, none], 0, DESK, [none, KEY_J, none], 1],
		"a file is from before The Bro-Fu": ["bro_keys", null, 6, DESK, [Bindings.MOUSE | MOUSE_BUTTON_RIGHT, KEY_E, none], 0],
		"The Bro-Fu's row is broken": ["bro_pad", 3, 6, PAD, [JOY_BUTTON_LEFT_SHOULDER, LT, none], 1],
		"a file is from before the sticks could be swapped": [Bindings.STICKS, null, 0, PAD, [JOY_BUTTON_DPAD_LEFT, none, none], 0],
		"it makes no sense which stick moves": [Bindings.STICKS, 3, 0, PAD, [JOY_BUTTON_DPAD_LEFT, none, none], 1],
	}
	var path := "user://test-repair-bindings-%d.cfg" % OS.get_process_id()
	for reason: String in cases:
		var entry: Array = cases[reason]
		var loaded := _tampered(path, {entry[0]: entry[1]})
		if loaded.is_empty():
			_fail("A file where %s must still load" % reason)
			continue
		var p2 := loaded[1]
		var side: int = entry[3]
		var slots := []
		for slot: int in Bindings.SLOTS[side]:
			slots.append(p2.code(side, entry[2], slot))
		if slots != entry[4] or p2.repairs != entry[5]:
			_fail("Expected %s: got %s with %d repairs" % [reason, slots, p2.repairs])
		if p2.swapped:
			_fail("The left stick must move unless the file clearly says otherwise when %s" % reason)
		if p2.code(DESK, 1, 0) != KEY_D or p2.code(PAD, 5, 0) != JOY_BUTTON_B:
			_fail("Repairing one entry must keep the rest of the file when %s" % reason)
		if loaded[0].repairs or loaded[0].code(DESK, 2, 0) != KEY_UP:
			_fail("Repairing P2 must leave P1's layout alone when %s" % reason)
	var gaps := Bindings.new()
	if not gaps.missing().is_empty():
		_fail("Default controls leave nothing unbound")
	gaps.clear(PAD, 0, 0)
	if not gaps.missing().is_empty():
		_fail("The left stick still moves, so an empty pad move row is fine")
	for slot: int in 2:
		gaps.clear(DESK, 6, slot)
		gaps.clear(PAD, 6, slot)
	if not gaps.missing().is_empty():
		_fail("Nobody has to have a button for The Bro-Fu")
	gaps.clear(DESK, 0, 0)
	if gaps.missing() != "NO KEY FOR MOVE LEFT":
		_fail("An empty keyboard row must be reported, got '%s'" % gaps.missing())
	var crowded := _tampered(path, {"jump_keys": [KEY_SPACE, none, none], "dash_keys": "oops"})
	if crowded.is_empty() or [crowded[1].code(DESK, 5, 0), crowded[1].code(DESK, 5, 1), crowded[1].code(DESK, 5, 2)] != [KEY_SHIFT, KEY_G, none]:
		_fail("A broken row's defaults must skip inputs the file already uses")
	var partial := ConfigFile.new()
	partial.set_value("controls", "version", Bindings.VERSION)
	partial.set_value("p3", "jump_keys", [KEY_UP, none, none])
	partial.save(path)
	var sparse := Controls.load_layouts(path)
	if sparse.size() != 4 or not sparse[0].matches(Bindings.new()) or sparse[0].repairs or sparse[2].code(DESK, 2, 0) != KEY_UP:
		_fail("A player missing from the file must quietly keep the defaults")
	var garbage := FileAccess.open(path, FileAccess.WRITE)
	garbage.store_string("[[[ not a config")
	garbage.close()
	if not Controls.load_layouts(path).is_empty():
		_fail("An unreadable controls file must be refused")
	for version: Variant in [1, Bindings.VERSION + 1, "2", null]:
		var other := ConfigFile.new()
		if version != null:
			other.set_value("controls", "version", version)
		other.set_value("p1", "jump_keys", [KEY_UP, none, none])
		other.save(path)
		if not Controls.load_layouts(path).is_empty():
			_fail("A controls file with version %s must be refused" % [version])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _tampered(path: String, changes: Dictionary) -> Array[Bindings]:
	# P1 gets a custom jump; the changes land in P2's section.
	var layouts := _layouts()
	layouts[0].bind(DESK, 2, 0, KEY_UP)
	Controls.save_layouts(path, layouts)
	var file := ConfigFile.new()
	file.load(path)
	for entry: String in changes:
		if changes[entry] == null:
			file.erase_section_key("p2", entry)
		else:
			file.set_value("p2", entry, changes[entry])
	file.save(path)
	return Controls.load_layouts(path)


func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
