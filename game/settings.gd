extends RefCounted

const Rules = preload("res://game/rules.gd")
const Perks = preload("res://game/perks.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Icon = preload("res://game/ui/icons.gd")
const Menu = preload("res://game/ui/menu.gd")

enum Action { NONE, EDIT, APPLY, DISCARD }
enum Page { MATCH, PERKS, ROOFS, SOUND, CONTROLS }
const TABS := ["RULES", "POWER-UPS", "TERRAIN", "SOUND", "CONTROLS"]
# The pages that stay open while a match is paused. The others would change its rules.
const LIVE := [Page.SOUND, Page.CONTROLS]
# Binding cells: three keyboard and mouse slots, then three gamepad slots.
const CELL_X := [363, 491, 619, 757, 885, 1013]
const CELL_W := 121
const COLUMNS := 6
# Letters per cell.
const CELL_LETTERS := 11
const RESET := Menu.OTHER
const BACK := Menu.BACK
const CHANGE := Menu.MAIN
# Where a rule's value starts, and its middle: a click before that takes the choice before, and one
# after it the next. The arrows for that stand at both ends.
const VALUE_X := 538
const NEXT_X := 661
const ARROWS := [557, 765]
# A count is a row of cells, this far apart, and a click on one picks that number.
const STEP := 18.0
# The room for a page's rules, from the top of the first one to the end of the last.
const TOP := 98.0
const TALL := 396.0
# How far the cards that turn the canyon stand apart from the power-ups for the sword above them.
const APART := 12.0
# A test fails as soon as one of them does nothing.
const ROWS := {
	Page.MATCH: [
		&"tilt", &"restless", &"disarms", &"battery", &"to_win", &"handicap", &"revive", &"respawn", &"seconds", &"flow", &"dash_ways",
	],
	Page.ROOFS: [&"wide", &"lifts", &"glass", &"pods", &"doors", &"rockfall", &"light", &"dynamic_camera", &"still"],
	Page.SOUND: [&"music_volume", &"effects_volume", &"rumble"],
}
# The page that says what can come up in a match, and the rule that keeps it.
const POOL := {Page.PERKS: &"perks"}
# Each rule's name, what it does and its sign.
const LABELS := {
	&"tilt": ["TILT WORLD (2.5D)", "", Icon.TILT],
	&"restless": ["RESTLESS CANYON", "THE CANYON TURNS BY ITSELF, ABOUT ONCE A ROUND", Icon.TURN],
	&"disarms": ["FIRST CUT DISARMS", "", Icon.SWORD],
	&"battery": ["SWORD BATTERY", "", Icon.BATTERY],
	&"to_win": ["MATCH LENGTH", "", Icon.TROPHY],
	&"handicap": ["COMEBACK SHIELD", "", Icon.SHIELD],
	&"revive": ["REVIVE", "", Icon.HEART],
	&"respawn": ["RESPAWN TIME", "", Icon.AGAIN],
	&"seconds": ["MAP TIME", "HOW LONG A TIMED MAP LASTS", Icon.CLOCK],
	&"flow": ["DASH FEEL", "GLIDE SLIDES ON AFTER A DASH. CLASSIC STOPS DEAD", Icon.DASH],
	&"dash_ways": ["DASH ANY WAY", "HOLD A DIRECTION TO DASH THAT WAY. OFF: ONLY SIDEWAYS", Icon.WAYS],
	&"wide": ["MAP SIZE", "WIDE HAS ROOM FOR FOUR. COMPACT IS SMALLER", Icon.EXPAND],
	&"lifts": ["LIFTS", "LEDGES THAT CARRY YOU UP AND DOWN", Icon.LIFT],
	&"glass": ["GLASS BRIDGES", "THEY CRACK UNDERFOOT AND GROW BACK", Icon.GLASS],
	&"pods": ["LAUNCH PADS", "JUMP ON THE YELLOW PLATE TO FLY ACROSS THE MAP", Icon.PADS],
	&"doors": ["DOORS", "PRESS DOWN ON A PURPLE DOOR TO GET TO THE OTHER", Icon.DOOR],
	&"rockfall": ["FALLING ROCK", "ROCK THAT'S CUT LOOSE DROPS ON WHOEVER IS BELOW", Icon.FALL],
	&"light": ["TIME OF DAY", "MIX IS MOSTLY DAYLIGHT", Icon.SUN],
	&"dynamic_camera": ["DYNAMIC CAMERA", "FOLLOWS THE FIGHT. OFF: THE PICTURE NEVER MOVES", Icon.CAMERA],
	&"still": ["STILL SCENERY", "NOTHING MOVES BEHIND THE FIGHT. LIFTS STILL DO", Icon.PAUSE],
	&"music_volume": ["MUSIC", Icon.NOTE + " " + Icon.NOTE, Icon.NOTE],
	&"effects_volume": ["EFFECTS", "SWOOSH! CLANG!", Icon.SOUND],
	&"rumble": ["RUMBLE", "CONTROLLERS SHAKE. YOURS SHOWS YOU HOW HARD", Icon.PAD],
}
# What TILT WORLD does, by what it's set to.
const TILT_HINTS := {
	Rules.Tilt.NEVER: "THE CANYON NEVER FALLS ONTO ITS BACK",
	Rules.Tilt.SOMETIMES: "NOW AND THEN THE CANYON FALLS ONTO ITS BACK",
	Rules.Tilt.FALLS: "EVERY ROUND THE CANYON FALLS ONTO ITS BACK",
	Rules.Tilt.ALWAYS: "THE CANYON LIES ON ITS BACK FROM THE START",
}
# What to do in each game that can be played.
const GOALS := {
	Rules.Mode.LAST: "BE THE LAST ONE ALIVE", Rules.Mode.SLAYER: "GET THE MOST KNOCKOUTS",
	Rules.Mode.PAY: "GRAB THE GOLDEN SWORD AND KEEP IT",
}
# One per action, in the order of the bindings.
const ACTION_ICONS := [Icon.BACK, Icon.NEXT, Icon.UP, Icon.DOWN, Icon.SWORD, Icon.DASH, Icon.THROWN]
const PAD_KEYS := {
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
	JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_LEFT_SHOULDER: KEY_Q, JOY_BUTTON_RIGHT_SHOULDER: KEY_TAB,
	JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_START: KEY_ENTER, JOY_BUTTON_X: KEY_R,
	JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_BACK: KEY_ESCAPE, JOY_BUTTON_Y: KEY_SPACE,
}

var draft: Rules
# What was saved last.
var _kept: Rules
var _kept_layouts: Array[Bindings] = []
# Every seat's layout, saved to its own file so a controls edit never rewrites
# the house rules. The controls page shows and edits one seat at a time.
var layouts: Array[Bindings] = []
var seat := 0
var bindings: Bindings:
	get: return layouts[seat]
var page := Page.MATCH
var index := 0
var reset_armed := false
var save_failed := false
# On the controls page: edit mode moves a cell cursor, listening waits for the new input.
var editing := false
var listening := false
var clicked := false
var column := 0
var message := ""
# Opened from pause: only the sound and the opener's controls, since house rules stay fixed mid-series.
var locked := false
# The device that opened the editor. When locked it owns it: nobody else may steer
# it or fill its slots.
var opener_device := Controls.EMPTY
var owner_device := Controls.EMPTY


func _init(current: Rules, current_layouts: Array[Bindings], opener: int, controls_only := false,
		device := Controls.EMPTY) -> void:
	draft = current.duplicate()
	_kept = current.duplicate()
	for layout: Bindings in current_layouts:
		layouts.append(layout.copy() as Bindings)
		_kept_layouts.append(layout.copy() as Bindings)
	seat = opener
	locked = controls_only
	opener_device = device
	owner_device = device if locked else Controls.EMPTY
	if locked:
		page = Page.CONTROLS


# Whether the rules or any player's controls differ from when the editor opened.
func rules_changed() -> bool:
	for key: StringName in Rules.OPTIONS.keys() + Rules.POOLS.keys():
		if draft.get(key) != _kept.get(key):
			return true
	return false


func controls_changed() -> bool:
	for i: int in layouts.size():
		if not layouts[i].matches(_kept_layouts[i]):
			return true
	return false


func changed() -> bool:
	return rules_changed() or controls_changed()


## The pages that can be opened now.
func open_pages() -> Array:
	return Page.values().filter(func(each: Page) -> bool: return not locked or each in LIVE)


## The rules on the open page, in order.
func rows() -> Array:
	return _rows_of(page)


func _rows_of(which: Page) -> Array:
	return ROWS.get(which, [])


# Every rule on the pages that can be opened now.
func _shown() -> Array:
	var list := []
	for each: Page in open_pages():
		if each in POOL:
			list.append(POOL[each])
		list.append_array(_rows_of(each))
	return list


static func seat_rect() -> Rect2:
	# The player picker above the action labels; each half steps one way.
	return Rect2(168, 101, 130, 44)


static func tab_rect(i: int) -> Rect2:
	return Rect2(136 + i * 136, 26, 149, 60)


static func cell_rect(row: int, cell: int) -> Rect2:
	return Rect2(CELL_X[cell], 151 + row * 42, CELL_W, 38)


# The sticks have one wide cell between them, on the gamepad's side.
static func sticks_rect(row: int) -> Rect2:
	return cell_rect(row, Bindings.SLOTS[0]).merge(cell_rect(row, COLUMNS - 1))


# The rows of a short page stand further apart.
func row_rect(i: int) -> Rect2:
	var gap := APART if page == Page.PERKS else 0.0
	var pitch := clampf((TALL - gap) / count(), 30.0, 52.0)
	return Rect2(157, TOP + i * pitch + (gap if card(i) >= 0 else 0.0), 630, pitch - 4.0)


# Which of the cards that turn the canyon a row is for, or -1. They come below the power-ups for the sword.
func card(row: int) -> int:
	return maxi(-1, row - 1 - Perks.NAMES.size()) if page == Page.PERKS else -1


# How many cells a row's value is drawn with, or 0 if it's words.
func cells(row: int) -> int:
	if page in POOL or page == Page.CONTROLS:
		return 0
	var key: StringName = rows()[row]
	return Rules.OPTIONS[key].back() if page == Page.SOUND else 0


# The number of the cell at a point in a row, or 0.
func cell_at(row: int, x: float) -> int:
	var number := floori((x - NEXT_X) / STEP + cells(row) * 0.5) + 1
	return number if number >= 1 and number <= cells(row) else 0


static func side_of(cell: int) -> int:
	return Bindings.Side.DESK if cell < Bindings.SLOTS[0] else Bindings.Side.PAD


static func slot_of(cell: int) -> int:
	return cell if cell < Bindings.SLOTS[0] else cell - Bindings.SLOTS[0]


func count() -> int:
	if page == Page.PERKS:
		return 1 + Perks.NAMES.size() + Perks.TURNS.size()
	if page == Page.CONTROLS:
		# One more row is for the sticks.
		return Bindings.NAMES.size() + 1
	return rows().size()


# Whether this is the row below the buttons, where the sticks are swapped.
func on_sticks(row: int) -> bool:
	return page == Page.CONTROLS and row == count() - 1


func label(row: int) -> String:
	if page == Page.PERKS:
		return Perks.TURN_NAMES[card(row)] if card(row) >= 0 else Perks.NAMES[row - 1] if row else "ALL POWER-UPS"
	if on_sticks(row):
		return "STICKS"
	if page == Page.CONTROLS:
		# These two do more than what they're called.
		var extra := " " + Icon.BOOT if row == 3 else " " + Icon.FIST if row == 4 else ""
		return Bindings.name_of(row).trim_prefix("MOVE ") + extra
	return LABELS[rows()[row]][0]


# The sign in front of a row.
func icon(row: int) -> String:
	if page == Page.PERKS:
		return Icon.world(Perks.TURNS[card(row)]) if card(row) >= 0 else Icon.perk(row - 1) if row else Icon.SWORD
	if on_sticks(row):
		return Icon.PAD
	if page == Page.CONTROLS:
		return ACTION_ICONS[row]
	var key: StringName = rows()[row]
	return Icon.MOON if key == &"light" and draft.light == Rules.Light.NIGHT else LABELS[key][2]


func binding(row: int, cell: int) -> int:
	return bindings.code(side_of(cell), row, slot_of(cell))


func hint() -> String:
	if save_failed and not editing and not listening:
		return "PRESS AGAIN TO DISCARD CHANGES" if reset_armed else "GO BACK TO RETRY SAVING. R / X TWICE TO DISCARD"
	if page == Page.CONTROLS:
		return _controls_hint()
	if reset_armed:
		return "PRESS AGAIN TO RESET THE SOUND" if locked else "PRESS AGAIN TO RESET EVERY RULE"
	if page == Page.PERKS:
		if not index:
			return "WHICH POWER-UPS CAN COME UP"
		return (Perks.TURN_HINTS[card(index)] if card(index) >= 0 else Perks.HINTS[index - 1]).trim_suffix(".")
	var key: StringName = rows()[index]
	match key:
		&"tilt" when draft.mode == Rules.Mode.PAY and draft.tilt in [Rules.Tilt.SOMETIMES, Rules.Tilt.FALLS]:
			return "NOT IN GOLDEN SWORD. THERE THE CANYON STAYS UP"
		&"tilt" when draft.tilt == Rules.Tilt.NEVER and draft.mode != Rules.Mode.PAY and draft.brings(Rules.World.TILT):
			return "ONLY FALLS ONTO ITS BACK WHEN SOMEBODY TAKES TILT"
		&"tilt": return TILT_HINTS[draft.tilt]
		&"disarms": return "LOSE YOUR SWORD, THEN LOSE YOUR HEAD" if draft.disarms else "ONE CUT AND YOU'RE OUT, EVEN WITH A SWORD IN YOUR HAND"
		&"battery" when draft.battery == 1: return "MISS ONCE AND YOUR SWORD GOES OUT FOR A SECOND"
		&"battery" when draft.battery: return "MISS %d TIMES IN A ROW AND YOUR SWORD GOES OUT" % draft.battery
		&"battery": return "SLASH AS OFTEN AS YOU LIKE"
		&"to_win" when draft.mode == Rules.Mode.LAST: return "FIRST TO WIN %d ROUNDS" % draft.to_win
		&"to_win": return "FOR LAST MAN STANDING. THE OTHER GAMES GO BY MAPS"
		&"handicap" when draft.mode != Rules.Mode.LAST: return "ONLY IN LAST MAN STANDING"
		&"handicap" when draft.handicap: return "%d ROUNDS BEHIND? YOUR SHIELD TAKES THE FIRST HIT" % draft.handicap
		&"handicap": return "AHEAD OR BEHIND, EVERYBODY STARTS THE SAME"
		&"revive" when draft.mode != Rules.Mode.LAST: return "ONLY FOR TEAMS IN LAST MAN STANDING"
		&"revive" when draft.revive: return "IN TEAMS: STAND ON YOUR PARTNER TO BRING THEM BACK"
		&"revive": return "IN TEAMS: WHOEVER IS OUT STAYS OUT"
		&"respawn" when draft.mode == Rules.Mode.LAST: return "FOR THE OTHER GAMES. IN LAST MAN STANDING YOU STAY OUT"
		&"respawn": return "HOW LONG YOU'RE OUT" if draft.respawn else "1 SEC FOR TWO PLAYERS, 2 FOR MORE"
		&"seconds" when draft.mode == Rules.Mode.LAST: return "FOR THE OTHER GAMES. LAST MAN STANDING HAS NO CLOCK"
	return LABELS[key][1]


func value(row: int) -> String:
	if page in POOL:
		var mask: int = draft.get(POOL[page])
		if row:
			return "ON" if mask & _bit(row) else "OFF"
		if not mask:
			return "OFF"
		return "ALL" if range(1, count()).all(func(each: int) -> bool: return mask & _bit(each)) else "CUSTOM"
	var key: StringName = rows()[row]
	var v: Variant = draft.get(key)
	match key:
		&"tilt": return ["NEVER", "ALWAYS", "SOMETIMES", "EVERY ROUND"][v]
		&"battery" when v: return "1 MISS" if v == 1 else "%d MISSES" % v
		&"to_win": return ["SHORT", "NORMAL", "LONG"][Rules.OPTIONS[key].find(v)]
		&"handicap": return "%d BEHIND" % v if v else "OFF"
		&"revive": return "%d SEC" % v if v else "OFF"
		&"wide": return "WIDE" if v else "COMPACT"
		&"flow": return "GLIDE" if v else "CLASSIC"
		&"light": return ["MIX", "DAY", "NIGHT"][v]
		&"respawn" when not v: return "AUTO"
		&"music_volume", &"effects_volume", &"rumble" when v: return str(v)
	if v is bool:
		return "ON" if v else "OFF"
	return "%d SEC" % v if v else "OFF"


func feed(event: InputEvent) -> Action:
	if owner_device != Controls.EMPTY and device_of(event) != owner_device:
		return Action.NONE
	if listening:
		return _listen(event)
	var key := KEY_NONE
	if event is InputEventKey and event.pressed and not event.echo:
		key = Bindings.key_of(event)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START:
			editing = false
			return Action.APPLY
		key = PAD_KEYS.get(event.button_index, KEY_NONE)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		return _clear_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position
		if RESET.has_point(point):
			key = KEY_R
		elif BACK.has_point(point):
			key = KEY_ESCAPE
		elif CHANGE.has_point(point):
			key = KEY_ENTER
		else:
			reset_armed = false
			message = ""
			for each: Page in Page.values():
				if tab_rect(each).has_point(point):
					_turn_to(each)
					return Action.EDIT
			if page == Page.CONTROLS and seat_rect().has_point(point):
				_pick_seat(-1 if point.x < seat_rect().get_center().x else 1)
				return Action.EDIT
			if page == Page.CONTROLS:
				return _listen_at(point)
			for i: int in count():
				if row_rect(i).has_point(point):
					index = i
					if cell_at(i, point.x):
						draft.set(rows()[i], cell_at(i, point.x))
					elif point.x >= VALUE_X:
						_adjust(-1 if point.x < NEXT_X else 1)
					return Action.EDIT
	if key != KEY_NONE:
		message = ""
		if key != KEY_R:
			reset_armed = false
	if editing:
		return _edit(key)
	if _navigate(key):
		return Action.EDIT
	match key:
		KEY_ENTER, KEY_KP_ENTER:
			if on_sticks(index):
				_swap(not bindings.swapped)
			elif page == Page.CONTROLS:
				editing = true
			else:
				_adjust(1)
		KEY_ESCAPE: return Action.APPLY
		KEY_R:
			if reset_armed and save_failed:
				return Action.DISCARD
			if reset_armed and page == Page.CONTROLS:
				bindings.reset()
			elif reset_armed:
				# Only what these pages show. The game, who fights whom and how good computer players are belong to others.
				var fresh := Rules.new()
				for row: StringName in _shown():
					draft.set(row, fresh.get(row))
			reset_armed = not reset_armed
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D when page == Page.CONTROLS:
			_pick_seat(1 if key in [KEY_RIGHT, KEY_D] else -1)
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			_adjust(1 if key in [KEY_RIGHT, KEY_D] else -1)
		KEY_SPACE when on_sticks(index):
			_swap(not bindings.swapped)
		KEY_SPACE when page == Page.CONTROLS:
			editing = true
		_: return Action.NONE
	return Action.EDIT


static func device_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device
	return Controls.WASD


func _navigate(key: Key) -> bool:
	# Tabs and rows move the same way in view and edit mode.
	match key:
		KEY_TAB, KEY_E, KEY_Q:
			var open := open_pages()
			_turn_to(open[posmod(open.find(page) + (-1 if key == KEY_Q else 1), open.size())])
		KEY_DOWN, KEY_S, KEY_UP, KEY_W:
			index = posmod(index + (1 if key in [KEY_DOWN, KEY_S] else -1), count())
		_:
			return false
	return true


func _pick_seat(step: int) -> void:
	# Mid-series the editor belongs to the player who opened it.
	if locked:
		message = "ONLY YOUR OWN CONTROLS MID-MATCH"
		return
	seat = posmod(seat + step, layouts.size())


func _turn_to(next: Page) -> void:
	if locked and next not in LIVE:
		return
	page = next
	index = 0
	column = 0
	editing = false


func _edit(key: Key) -> Action:
	if _navigate(key):
		return Action.EDIT
	match key:
		KEY_ENTER, KEY_KP_ENTER when on_sticks(index):
			_swap(not bindings.swapped)
		KEY_R, KEY_BACKSPACE, KEY_DELETE when on_sticks(index):
			_swap(false)
		KEY_ENTER, KEY_KP_ENTER:
			listening = true
		KEY_ESCAPE, KEY_SPACE:
			editing = false
		KEY_R, KEY_BACKSPACE, KEY_DELETE:
			bindings.clear(side_of(column), index, slot_of(column))
			message = "%s SLOT CLEARED" % Bindings.name_of(index)
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			column = posmod(column + (1 if key in [KEY_RIGHT, KEY_D] else -1), COLUMNS)
		_: return Action.NONE
	return Action.EDIT


func _swap(swapped: bool) -> void:
	bindings.swapped = swapped
	message = "RIGHT STICK MOVES, LEFT STICK AIMS THROWS" if swapped else "LEFT STICK MOVES, RIGHT STICK AIMS THROWS"


func _cell_at(point: Vector2) -> Vector2i:
	var last := count() - 1
	if sticks_rect(last).has_point(point):
		return Vector2i(last, Bindings.SLOTS[0])
	for row: int in last:
		for cell: int in COLUMNS:
			if cell_rect(row, cell).has_point(point):
				return Vector2i(row, cell)
	return Vector2i(-1, -1)


func _listen_at(point: Vector2) -> Action:
	var hit := _cell_at(point)
	if hit.x < 0:
		return Action.NONE
	index = hit.x
	column = hit.y
	if on_sticks(index):
		# One click is all it takes, so there's nothing to wait for.
		_stop_listening()
		editing = false
		_swap(not bindings.swapped)
		return Action.EDIT
	editing = true
	listening = true
	clicked = true
	return Action.EDIT


func _clear_at(point: Vector2) -> Action:
	if page != Page.CONTROLS:
		return Action.NONE
	var hit := _cell_at(point)
	if hit.x < 0:
		return Action.NONE
	index = hit.x
	column = hit.y
	reset_armed = false
	if on_sticks(index):
		_swap(false)
		return Action.EDIT
	editing = true
	bindings.clear(side_of(column), index, slot_of(column))
	message = "%s SLOT CLEARED" % Bindings.name_of(index)
	return Action.EDIT


func _listen(event: InputEvent) -> Action:
	# The next fresh press of the cell's kind becomes the binding. Esc and pad
	# Back cancel without touching the slot, so every other button stays bindable.
	var side := side_of(column)
	var press := (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) \
		and event.is_pressed() and not event.is_echo()
	if event is InputEventMouseButton and press and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _cell_at(event.position)
		if hit.x >= 0 and hit != Vector2i(index, column):
			message = ""
			return _listen_at(event.position) # Clicking another slot moves the capture there.
	var cancel := false
	if event is InputEventKey and press:
		cancel = Bindings.key_of(event) == KEY_ESCAPE
	elif event is InputEventJoypadButton and press:
		cancel = event.button_index == JOY_BUTTON_BACK
	elif event is InputEventMouseButton and press:
		# A left click binds only on the slot itself. Off the slots it backs out.
		cancel = side == Bindings.Side.PAD or (event.button_index == MOUSE_BUTTON_LEFT
			and not cell_rect(index, column).has_point(event.position))
	if cancel:
		_stop_listening()
		message = ""
		return Action.EDIT
	var input := Bindings.code_of(event, side)
	if input == Bindings.NONE:
		if not press:
			return Action.NONE
		message = "USE A KEY OR MOUSE BUTTON" if side == Bindings.Side.DESK else "USE A PAD BUTTON OR TRIGGER"
		return Action.EDIT
	if not Bindings.accepts(side, input):
		var refusal := "RESERVED" if input in Bindings.RESERVED[side] else "NOT SUPPORTED"
		message = "%s IS %s" % [Bindings.describe(side, input), refusal]
		return Action.EDIT
	var name := Bindings.describe(side, input)
	var moved := bindings.bind(side, index, slot_of(column), input)
	_stop_listening()
	if moved == Bindings.NONE:
		message = "%s NOW %s" % [name, Bindings.name_of(index)]
	else:
		message = "%s MOVED FROM %s TO %s" % [name, Bindings.name_of(moved), Bindings.name_of(index)]
	# Menu commands stay on their fixed inputs, so say when this one has a second job.
	var role := Controls.menu_role(side, input)
	if not role.is_empty():
		message += " / ALSO %s IN MENUS" % role
	return Action.EDIT


func _stop_listening() -> void:
	# A capture begun with a click hands back to view mode.
	listening = false
	if clicked:
		editing = false
	clicked = false


func _controls_hint() -> String:
	if not message.is_empty():
		return message
	if listening:
		if side_of(column) == Bindings.Side.PAD:
			return "PRESS A GAMEPAD BUTTON FOR %s. BACK OR ESC CANCELS" % Bindings.name_of(index)
		if clicked:
			return "PRESS A KEY FOR %s, OR CLICK THE SAME CELL. ESC CANCELS" % Bindings.name_of(index)
		return "PRESS A KEY OR MOUSE BUTTON FOR %s. ESC CANCELS" % Bindings.name_of(index)
	if editing:
		var press := "PRESS ENTER OR A" if Menu.pads else "PRESS ENTER"
		return press + (" TO SWAP THE STICKS" if on_sticks(index) else ", THEN THE NEW KEY OR BUTTON")
	if reset_armed:
		return "PRESS AGAIN TO RESET THE CONTROLS OF PLAYER %d" % (seat + 1)
	if on_sticks(index):
		return "CLICK THE STICKS OR PRESS ENTER" + (" / A" if Menu.pads else "") + " TO SWAP"
	return "CLICK A CELL OR PRESS ENTER" + (" / A" if Menu.pads else "") + " TO CHANGE A BUTTON"


# A row's switch among all of those on its page.
func _bit(row: int) -> int:
	return int(Rules.CARDS[Perks.TURNS[card(row)]]) if card(row) >= 0 else 1 << (row - 1)


func _adjust(direction: int) -> void:
	if page in POOL:
		var mask: int = draft.get(POOL[page])
		if index:
			mask ^= _bit(index)
		else:
			mask = 0 if value(0) == "ALL" else int(Rules.POOLS[POOL[page]])
		draft.set(POOL[page], mask)
		return
	var key: StringName = rows()[index]
	var choices: Array = Rules.OPTIONS[key]
	var next := choices.find(draft.get(key)) + direction
	# Every choice comes round again but the volume: silent must not turn into loud at one press.
	draft.set(key, choices[clampi(next, 0, choices.size() - 1) if page == Page.SOUND else posmod(next, choices.size())])
