extends RefCounted

const Rules = preload("res://game/rules.gd")
const Powers = preload("res://game/powers.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")

enum Action { NONE, EDIT, APPLY, CANCEL }
enum Page { MATCH, SUPPLY, FORMS, WORLDS, ROOFS, SOUND, CONTROLS }
const TABS := ["MATCH", "PICKUPS", "SUITS", "WORLD", "TERRAIN", "SOUND", "CONTROLS"]
# The pages that stay open while a match is paused. The others would change its rules.
const LIVE := [Page.SOUND, Page.CONTROLS]
# Binding cells: three keyboard and mouse slots, then two gamepad slots.
const CELL_X := [366, 518, 670, 830, 982]
const CELL_W := 148
const COLUMNS := 5
const RESET := Rect2(422, 610, 178, 43)
const CANCEL := Rect2(614, 610, 207, 43)
const SAVE := Rect2(835, 610, 293, 43)
const VALUE_X := 490
const NEXT_X := 551
const ROWS := {
	Page.MATCH: [&"ammo", &"start_form", &"warm_up", &"start_shield", &"flow", &"climb", &"fists", &"boots", &"hop_home", &"respawn", &"seconds"],
	Page.SUPPLY: [&"cache_amount", &"cache_delay", &"special_delay", &"shield", &"first", &"duration", &"heads_up", &"pinata"],
	Page.ROOFS: [&"wide", &"lifts", &"glass", &"pods", &"doors", &"spikes", &"rockfall", &"light", &"dynamic_camera", &"still"],
	Page.SOUND: [&"music_volume", &"effects_volume", &"rumble"],
}
const LABELS := {
	&"ammo": ["STARTING AMMO", "One lit cell per volley. These are shots, not health."],
	&"start_form": ["STARTING SUIT", "All players get the same suit. Random draws a new one each map."],
	&"warm_up": ["WARM UP", "Opening rounds fire one big shot per press. Sprays join halfway."],
	&"start_shield": ["START WITH SHIELD", "Everyone can survive one clean hit. Shields never stack."],
	&"wide": ["ARENA SIZE", "Wide has room for four. Compact is smaller and closer in."],
	&"dynamic_camera": ["DYNAMIC CAMERA", "Follows the fight past the edges. Off: the picture never moves."],
	&"flow": ["DASH FEEL", "Glide carries a little speed. Reverse to brake. Same guard time."],
	&"climb": ["WALL GRIP", "Hold toward any wall to climb. At the foot, press in again."],
	&"fists": ["FISTS", "Out of shots? Tap fire to throw your gun, hold it to punch."],
	&"boots": ["BOOTS", "Press down in the air to land on someone's head."],
	&"hop_home": ["HOP HOME", "Knocked out? Hop your head to your teammate to get back in."],
	&"respawn": ["RESPAWN TIME", "Off: Slayer eliminates, goals use 2s. Last Man never respawns."],
	&"seconds": ["TIMED MAP LENGTH", "For timed Slayer and all three objective modes."],
	&"cache_amount": ["AMMO PER CACHE", "Each blue crate refills up to your starting limit."],
	&"cache_delay": ["CACHE REFILL", "Each crate recharges separately. Full players leave it for others."],
	&"special_delay": ["SPECIAL REFILL", "One prize roams the map. It stops charging during a world effect."],
	&"shield": ["PRIZE SHIELD", "One shield per map, on the first suit or on its own."],
	&"first": ["FIRST SPECIAL", "Mix leads with a suit or a world. Only enabled items appear."],
	&"duration": ["WORLD DURATION", "One rule changes for everyone. The HUD counts down its duration."],
	&"heads_up": ["HEADS UP", "World prizes give a second's warning before they hit and wear off."],
	&"pinata": ["PIÑATA", "The prize hangs up high. Three hits burst it, then someone has to catch it."],
	&"lifts": ["MOVING LEDGES", "Ride the lift between the low ground and the high ledges."],
	&"glass": ["CRACKING GLASS", "These temporary shortcuts crack underfoot, then grow back."],
	&"pods": ["LAUNCH PADS", "Jump on the yellow plate for a high launch. Keep your air jump."],
	&"doors": ["WARP DOORS", "Press Down on a purple door to cross. Walk clear before reusing."],
	&"spikes": ["TIMED SPIKES", "Gold warns of rising spikes. Jump or dash past while they are up."],
	&"rockfall": ["FALLING ROCK", "Rock that's shot loose shakes, then drops on whoever is below."],
	&"still": ["STILL SCENERY", "Freeze everything behind the fight. Ledges you can ride keep moving."],
	&"light": ["TIME OF DAY", "Mix keeps most maps in daylight. Or pin every map to day or night."],
	&"music_volume": ["MUSIC", "How loud the songs play."],
	&"effects_volume": ["EFFECTS", "How loud shots, hits and menus sound."],
	&"rumble": ["RUMBLE", "How hard controllers shake. Yours shakes as you change it."],
}
const SUIT_HINTS := [
	"Pick which suits can appear at the special. Starting suits are separate.",
	"Return a disc to cut your cooldown. The return can hit too.",
	"An expanding pulse covers more space as it travels.",
	"A looping comet erupts in a wide burst.",
	"Blink forward in steps. Gaps between blinks are safe.",
	"Send a zigzag pulse along your line of aim.",
	"Skip a shot off the ground to reach a rival from below.",
	"Circle your fighter once, then fly out along your aim.",
	"Mark the spot. The pulse goes off after a short delay.",
]
const PAD_KEYS := {
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
	JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_LEFT_SHOULDER: KEY_Q, JOY_BUTTON_RIGHT_SHOULDER: KEY_TAB,
	JOY_BUTTON_A: KEY_ENTER, JOY_BUTTON_START: KEY_ENTER, JOY_BUTTON_X: KEY_R,
	JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_BACK: KEY_ESCAPE, JOY_BUTTON_Y: KEY_SPACE,
}

var draft: Rules
# Every seat's layout, saved to its own file so a controls edit never rewrites
# the house rules. The controls page shows and edits one seat at a time.
var layouts: Array[Bindings] = []
var seat := 0
var bindings: Bindings:
	get: return layouts[seat]
var page := Page.MATCH
var index := 0
var reset_armed := false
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
	for layout: Bindings in current_layouts:
		layouts.append(layout.copy() as Bindings)
	seat = opener
	locked = controls_only
	opener_device = device
	owner_device = device if locked else Controls.EMPTY
	if locked:
		page = Page.CONTROLS


static func seat_rect() -> Rect2:
	# The player picker above the action labels; each half steps one way.
	return Rect2(150, 178, 204, 32)


static func tab_rect(i: int) -> Rect2:
	return Rect2(150 + i * 142, 128, 138, 36)


static func row_rect(i: int) -> Rect2:
	return Rect2(150, 180 + i * 33, 604, 30)


static func cell_rect(row: int, cell: int) -> Rect2:
	return Rect2(CELL_X[cell], 216 + row * 44, CELL_W, 36)


static func side_of(cell: int) -> int:
	return Bindings.Side.DESK if cell < Bindings.SLOTS[0] else Bindings.Side.PAD


static func slot_of(cell: int) -> int:
	return cell if cell < Bindings.SLOTS[0] else cell - Bindings.SLOTS[0]


func count() -> int:
	if page == Page.FORMS:
		return Powers.HEROES.size()
	if page == Page.WORLDS:
		return Rules.WORLD_NAMES.size()
	if page == Page.CONTROLS:
		return Bindings.NAMES.size()
	return ROWS[page].size()


func label(row: int) -> String:
	if page == Page.FORMS:
		return Powers.HEROES[row] if row else "SUIT POOL"
	if page == Page.WORLDS:
		return Rules.WORLD_NAMES[row] if row else "WORLD POOL"
	if page == Page.CONTROLS:
		# These two do more under some house rules.
		var extra := " / DIVE" if row == 3 and draft.boots else " / PUNCH" if row == 4 and draft.fists else ""
		return Bindings.NAMES[row] + extra
	return LABELS[ROWS[page][row]][0]


func binding(row: int, cell: int) -> int:
	return bindings.code(side_of(cell), row, slot_of(cell))


func hint() -> String:
	if page == Page.CONTROLS:
		return _controls_hint()
	if reset_armed:
		return "Press reset again for defaults. Any other command keeps your edits."
	if page == Page.MATCH:
		var key: StringName = ROWS[page][index]
		if key == &"warm_up" and not draft.start_form:
			return "No effect with TEMP. It always fires a single shot."
		if key == &"climb" and not draft.climb:
			return "You can still jump off striped walls."
		if key == &"hop_home" and draft.return_delay(draft.mode):
			return "Only in 2v2 without respawns. Here everyone comes back on their own."
		if key in [&"respawn", &"seconds"] and draft.mode == Rules.Mode.LAST:
			return "No returns or timer in Last Man. Set these for Slayer or objectives."
		if key == &"respawn" and draft.mode >= Rules.Mode.DESK:
			return "Auto gives 2s returns here and turns returns off in Slayer."
		if key == &"seconds" and not draft.return_delay(draft.mode):
			return "Slayer uses this timer only with Respawn Time on."
	if page == Page.FORMS:
		return SUIT_HINTS[index]
	if page == Page.WORLDS:
		return Rules.WORLD_HINTS[index] if index else "Choose which world effects can appear in the single special slot."
	return LABELS[ROWS[page][index]][1]


func value(row: int) -> String:
	if page in [Page.FORMS, Page.WORLDS]:
		var mask := draft.forms if page == Page.FORMS else draft.worlds
		if row:
			return "ON" if mask & (1 << (row - 1)) else "OFF"
		if not mask:
			return "OFF"
		return "ALL" if mask == (1 << (count() - 1)) - 1 else "CUSTOM"
	var key: StringName = ROWS[page][row]
	var v: Variant = draft.get(key)
	match key:
		&"start_form": return "RANDOM" if v == Rules.RANDOM_FORM else Powers.HEROES[v]
		&"wide": return "WIDE" if v else "COMPACT"
		&"flow": return "GLIDE" if v else "CLASSIC"
		&"first": return ["MIX", "SUIT", "WORLD"][v]
		&"light": return ["MIX", "DAY", "NIGHT"][v]
		&"respawn" when not v and draft.mode >= Rules.Mode.DESK: return "2 SEC AUTO"
		&"ammo", &"cache_amount", &"music_volume", &"effects_volume", &"rumble" when v: return str(v)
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
		if editing and event.button_index == JOY_BUTTON_START:
			# A means bind here, so Start keeps its usual meaning of save.
			editing = false
			return Action.APPLY
		key = PAD_KEYS.get(event.button_index, KEY_NONE)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		return _clear_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position
		if RESET.has_point(point):
			key = KEY_R
		elif CANCEL.has_point(point):
			key = KEY_ESCAPE
		elif SAVE.has_point(point):
			key = KEY_ENTER
		else:
			reset_armed = false
			message = ""
			for i: int in TABS.size():
				if tab_rect(i).has_point(point):
					_turn_to(i as Page)
					return Action.EDIT
			if page == Page.CONTROLS and seat_rect().has_point(point):
				_pick_seat(-1 if point.x < seat_rect().get_center().x else 1)
				return Action.EDIT
			if page == Page.CONTROLS:
				return _listen_at(point)
			for i: int in count():
				if row_rect(i).has_point(point):
					index = i
					if point.x >= VALUE_X:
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
		KEY_ENTER, KEY_KP_ENTER: return Action.APPLY
		KEY_ESCAPE: return Action.CANCEL
		KEY_R:
			if reset_armed and page == Page.CONTROLS:
				bindings.reset()
			elif reset_armed and locked:
				var fresh := Rules.new()
				for row: StringName in ROWS[Page.SOUND]:
					draft.set(row, fresh.get(row))
			elif reset_armed:
				var selected := draft.mode
				draft = Rules.new()
				draft.mode = selected
			reset_armed = not reset_armed
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D when page == Page.CONTROLS:
			_pick_seat(1 if key in [KEY_RIGHT, KEY_D] else -1)
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			_adjust(1 if key in [KEY_RIGHT, KEY_D] else -1)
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
			var step := -1 if key == KEY_Q else 1
			var next := posmod(page + step, TABS.size())
			while locked and next not in LIVE:
				next = posmod(next + step, TABS.size())
			_turn_to(next as Page)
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
		KEY_ENTER, KEY_KP_ENTER:
			listening = true
		KEY_ESCAPE, KEY_SPACE:
			editing = false
		KEY_R, KEY_BACKSPACE, KEY_DELETE:
			bindings.clear(side_of(column), index, slot_of(column))
			message = "%s SLOT CLEARED" % Bindings.NAMES[index]
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			column = posmod(column + (1 if key in [KEY_RIGHT, KEY_D] else -1), COLUMNS)
		_: return Action.NONE
	return Action.EDIT


func _cell_at(point: Vector2) -> Vector2i:
	for row: int in count():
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
	editing = true
	reset_armed = false
	bindings.clear(side_of(column), index, slot_of(column))
	message = "%s SLOT CLEARED" % Bindings.NAMES[index]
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
		message = "%s NOW %s" % [name, Bindings.NAMES[index]]
	else:
		message = "%s MOVED FROM %s TO %s" % [name, Bindings.NAMES[moved], Bindings.NAMES[index]]
	# Menu commands stay on their fixed inputs, so say when this one has a second job.
	var role := Controls.menu_role(side, input)
	if not role.is_empty():
		message += " / ALSO %s IN MENUS" % role
	return Action.EDIT


func _stop_listening() -> void:
	# A capture begun with a click hands back to view mode, where one click saves.
	listening = false
	if clicked:
		editing = false
	clicked = false


func _controls_hint() -> String:
	if not message.is_empty():
		return message
	if listening:
		if side_of(column) == Bindings.Side.PAD:
			return "Press a pad button or trigger for %s. Back or Esc cancels." % Bindings.NAMES[index]
		if clicked:
			return "Press a key or click this slot for %s. Click off the slots or Esc cancels." % Bindings.NAMES[index]
		return "Press a key or mouse button for %s. Esc cancels." % Bindings.NAMES[index]
	if editing:
		return "A/Enter bind   X/R/Del/Bksp clear   B/Y/Esc/Space done   Start save"
	if reset_armed:
		return "Press reset again for P%d default controls. Others keep theirs." % (seat + 1)
	if locked:
		return "Space/Y or click a slot to edit. Right-click clears a slot."
	return "Left/Right picks a player. Space/Y or click a slot to edit."


func _adjust(direction: int) -> void:
	if page in [Page.FORMS, Page.WORLDS]:
		var mask := draft.forms if page == Page.FORMS else draft.worlds
		var all := (1 << (count() - 1)) - 1
		if index:
			mask ^= 1 << (index - 1)
		else:
			mask = 0 if mask == all else all
		if page == Page.FORMS:
			draft.forms = mask
		else:
			draft.worlds = mask
		return
	var key: StringName = ROWS[page][index]
	var choices: Array = Rules.OPTIONS[key]
	var next := choices.find(draft.get(key)) + direction
	# Every choice comes round again but the volume: silent must not turn into loud at one press.
	draft.set(key, choices[clampi(next, 0, choices.size() - 1) if page == Page.SOUND else posmod(next, choices.size())])
