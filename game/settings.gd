extends RefCounted

const Rules = preload("res://game/rules.gd")
const Powers = preload("res://game/powers.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Icon = preload("res://game/ui/icons.gd")
const Menu = preload("res://game/ui/menu.gd")

enum Action { NONE, EDIT, APPLY, CANCEL }
enum Page { MATCH, MOVES, SUPPLY, FORMS, WORLDS, ROOFS, SOUND, CONTROLS }
const TABS := ["MATCH", "MOVES", "PICKUPS", "SUITS", "TWISTS", "TERRAIN", "SOUND", "CONTROLS"]
# The pages that stay open while a match is paused. The others would change its rules.
const LIVE := [Page.SOUND, Page.CONTROLS]
# Binding cells: three keyboard and mouse slots, then two gamepad slots.
const CELL_X := [363, 514, 666, 824, 976]
const CELL_W := 144
const COLUMNS := 5
# Letters per cell.
const CELL_LETTERS := 11
const RESET := Menu.OTHER
const CANCEL := Menu.BACK
const SAVE := Menu.MAIN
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
const ROWS := {
	Page.MATCH: [&"ammo", &"start_form", &"warm_up", &"start_shield", &"respawn", &"seconds", &"photo_finish", &"bets"],
	Page.MOVES: [&"flow", &"dash_ways", &"climb", &"fists", &"boots", &"hop_home", &"bro_fu", &"rally", &"zombies", &"poison", &"throw_gold"],
	Page.SUPPLY: [&"cache_amount", &"cache_delay", &"special_delay", &"shield", &"first", &"duration", &"heads_up", &"pinata"],
	Page.ROOFS: [&"wide", &"lifts", &"glass", &"pods", &"doors", &"spikes", &"rockfall", &"charges", &"stones", &"light", &"dynamic_camera", &"still"],
	Page.SOUND: [&"music_volume", &"effects_volume", &"rumble"],
}
# Each rule's name, what it does and its sign.
const LABELS := {
	&"ammo": ["STARTING AMMO", "SHOTS YOU START WITH, AND THE MOST YOU CAN CARRY", Icon.BOLT],
	&"start_form": ["STARTING SUIT", "EVERYONE GETS THE SAME ONE. RANDOM PICKS A NEW ONE FOR EACH MAP", Icon.MASK],
	&"warm_up": ["WARM UP", "THE FIRST ROUNDS ARE EASY: ONE BIG SHOT PER PRESS", Icon.FLAME],
	&"start_shield": ["STARTING SHIELD", "EVERYONE SURVIVES THE FIRST HIT", Icon.SHIELD],
	&"respawn": ["RESPAWN TIME", "HOW LONG YOU'RE OUT. OFF: UNTIL THE NEXT MAP", Icon.AGAIN],
	&"seconds": ["MAP TIME", "HOW LONG A TIMED MAP LASTS", Icon.CLOCK],
	&"photo_finish": ["PHOTO FINISH", "TWO MAPS WIN. THE LAST 5 SECONDS COUNT DOUBLE, AND A DRAW GOES ON", Icon.FINISH],
	&"bets": ["BACK A WINNER", "WITHOUT TEAMS: ONCE YOU'RE OUT, BACK A FIGHTER. IF THEY WIN, YOU GET AN EXTRA SHOT", Icon.HEART],
	&"flow": ["DASH FEEL", "GLIDE SLIDES ON A LITTLE AFTER A DASH. CLASSIC STOPS DEAD", Icon.DASH],
	&"dash_ways": ["DASH ANY WAY", "HOLD A DIRECTION TO DASH THAT WAY. OFF: ONLY SIDEWAYS", Icon.WAYS],
	&"climb": ["WALL GRIP", "HOLD TOWARD A WALL TO CLIMB IT", Icon.GRIP],
	&"fists": ["FISTS", "OUT OF SHOTS? TAP FIRE TO THROW YOUR GUN, HOLD IT TO PUNCH", Icon.FIST],
	&"boots": ["BOOTS", "PRESS DOWN IN THE AIR TO LAND ON SOMEONE'S HEAD", Icon.BOOT],
	&"hop_home": ["HOP HOME", "KNOCKED OUT? HOP YOUR HEAD TO YOUR TEAMMATE TO GET BACK IN", Icon.HOP],
	&"bro_fu": ["THE BRO-FU", "TWO AGAINST TWO: BOTH ARMS UP, AND A BEAM JOINS YOU AND YOUR TEAMMATE", Icon.BRO],
	&"rally": ["RETURN TO SENDER", "DASH STRAIGHT AT A SHOT TO SEND IT BACK", Icon.RETURN],
	&"zombies": ["NIGHT OF THE LIVING BROS", "ON NIGHT MAPS YOU CLIMB BACK OUT ONCE, AS A ZOMBIE. BITE SOMEONE TO TAKE THEIR PLACE", Icon.HAND],
	&"poison": ["PICK THE POISON", "WHOEVER IS OUT FIRST CHOOSES EVERYONE'S NEXT GUN", Icon.POISON],
	&"throw_gold": ["THROW THE GOLD", "IN GOLD RUSH, FIRE THROWS IT TO A TEAMMATE OR AT A RIVAL'S HEAD", Icon.GOLD],
	&"cache_amount": ["SHOTS PER CRATE", "HOW MANY SHOTS ONE BLUE CRATE GIVES", Icon.CRATE],
	&"cache_delay": ["CRATE REFILL", "HOW LONG AN EMPTY CRATE TAKES TO FILL UP", Icon.AGAIN],
	&"special_delay": ["PRIZE REFILL", "HOW LONG THE NEXT PRIZE TAKES TO COME", Icon.PINATA],
	&"shield": ["PRIZE SHIELD", "ONE SHIELD PER MAP, ON THE FIRST SUIT OR ON ITS OWN", Icon.SHIELD],
	&"first": ["FIRST PRIZE", "WHAT THE FIRST PRIZE ON EVERY MAP IS", Icon.TROPHY],
	&"duration": ["TWIST TIME", "HOW LONG A TWIST LASTS", Icon.CLOCK],
	&"heads_up": ["HEADS UP", "A SECOND'S WARNING BEFORE A TWIST STARTS OR ENDS", Icon.ALERT],
	&"pinata": ["PIÑATA", "THE PRIZE HANGS UP HIGH. THREE HITS BURST IT, THEN CATCH IT", Icon.PINATA],
	&"wide": ["MAP SIZE", "WIDE HAS ROOM FOR FOUR. COMPACT IS SMALLER AND CLOSER IN", Icon.EXPAND],
	&"lifts": ["LIFTS", "LEDGES THAT CARRY YOU UP AND DOWN", Icon.LIFT],
	&"glass": ["GLASS BRIDGES", "THEY CRACK UNDERFOOT AND GROW BACK", Icon.GLASS],
	&"pods": ["LAUNCH PADS", "JUMP ON THE YELLOW PLATE TO FLY ACROSS THE MAP", Icon.PADS],
	&"doors": ["DOORS", "PRESS DOWN ON A PURPLE DOOR TO COME OUT OF THE OTHER", Icon.DOOR],
	&"spikes": ["SPIKES", "GOLD LIGHTS WARN YOU A SECOND BEFORE THEY RISE", Icon.SPIKES],
	&"rockfall": ["FALLING ROCK", "ROCK THAT'S SHOT LOOSE DROPS ON WHOEVER IS BELOW", Icon.FALL],
	&"charges": ["DYNAMITE", "SHOOT THE STICKS AND THE BANG SENDS EVERYONE FLYING", Icon.DYNAMITE],
	&"stones": ["BRO-ULDERS", "SHOOT THE BIG STONE HEAD AND IT RUNS PEOPLE OVER", Icon.BOULDER],
	&"light": ["TIME OF DAY", "MIX IS MOSTLY DAYLIGHT", Icon.SUN],
	&"dynamic_camera": ["DYNAMIC CAMERA", "FOLLOWS THE FIGHT. OFF: THE PICTURE NEVER MOVES", Icon.CAMERA],
	&"still": ["STILL SCENERY", "NOTHING MOVES BEHIND THE FIGHT. LIFTS STILL DO", Icon.PAUSE],
	&"music_volume": ["MUSIC", Icon.NOTE + " " + Icon.NOTE, Icon.NOTE],
	&"effects_volume": ["EFFECTS", "PEW! PEW!", Icon.SOUND],
	&"rumble": ["RUMBLE", "CONTROLLERS SHAKE. YOURS SHOWS YOU HOW HARD", Icon.PAD],
}
# What to do in each game, in the order of Rules.Mode.
const GOALS := [
	"BE THE LAST ONE ALIVE", "GET THE MOST KNOCKOUTS", "STAND ON THE GLOWING ROCK",
	"RUN THROUGH THE LIT GATE", "GRAB THE GOLD AND KEEP IT",
]
# The same for those that are different with swords.
const SWORD_GOALS := {Rules.Mode.PAY: "GRAB THE GOLDEN SWORD AND KEEP IT"}
const SUIT_HINTS := [
	"WHICH SUITS CAN BE THE PRIZE. THE STARTING SUIT IS SET UNDER MATCH",
	"A SAW THAT COMES BACK. CATCH IT TO SHOOT AGAIN SOONER",
	"A WAVE THAT GROWS AS IT FLIES",
	"A LOOPING COMET THAT BURSTS WIDE",
	"JUMPS AHEAD IN STEPS. THE GAPS ARE SAFE",
	"ZIGZAGS ALONG YOUR AIM",
	"BOUNCES OFF THE GROUND",
	"CIRCLES YOU ONCE, THEN FLIES WHERE YOU AIM",
	"A BOMB THAT GOES OFF A MOMENT LATER",
]
# What each twist does. One without a line here falls back on the rules' own words.
const TWIST_HINTS := {
	Rules.World.NORMAL: "WHICH TWISTS CAN BE THE PRIZE. ONE CHANGES THE RULES FOR EVERYONE",
	Rules.World.FLOAT: "JUMP HIGH, FALL SLOWLY", Rules.World.HEAVY: "EVERYONE FALLS FAST",
	Rules.World.FLIP: "EVERYONE FALLS UP", Rules.World.RUSH: "EVERYONE RUNS FASTER",
	Rules.World.SLOW: "SHOTS FLY AT HALF SPEED", Rules.World.SWING: "THE WHOLE CANYON TURNS",
}
# One per action, in the order of the bindings.
const ACTION_ICONS := [Icon.BACK, Icon.NEXT, Icon.UP, Icon.DOWN, Icon.BOLT, Icon.DASH, Icon.ARM]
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


# Whether there's anything to save.
func changed() -> bool:
	for key: StringName in Rules.OPTIONS.keys() + [&"forms", &"worlds"]:
		if draft.get(key) != _kept.get(key):
			return true
	for i: int in layouts.size():
		if not layouts[i].matches(_kept_layouts[i]):
			return true
	return false


static func seat_rect() -> Rect2:
	# The player picker above the action labels; each half steps one way.
	return Rect2(168, 101, 130, 44)


static func tab_rect(i: int) -> Rect2:
	return Rect2(136 + i * 122, 26, 135, 60)


static func cell_rect(row: int, cell: int) -> Rect2:
	return Rect2(CELL_X[cell], 151 + row * 44, CELL_W, 40)


# The rows of a short page stand further apart.
func row_rect(i: int) -> Rect2:
	var pitch := clampf(TALL / count(), 33.0, 52.0)
	return Rect2(157, TOP + i * pitch, 630, pitch - 4.0)


# How many cells a row's value is drawn with, or 0 if it's words.
func cells(row: int) -> int:
	if page in [Page.FORMS, Page.WORLDS, Page.CONTROLS]:
		return 0
	var key: StringName = ROWS[page][row]
	return Rules.OPTIONS[key].back() if page == Page.SOUND or key in [&"ammo", &"cache_amount"] else 0


# The number of the cell at a point in a row, or 0.
func cell_at(row: int, x: float) -> int:
	var number := floori((x - NEXT_X) / STEP + cells(row) * 0.5) + 1
	return number if number >= 1 and number <= cells(row) else 0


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
		# The Bro-Fu's button is the last one, and there's nothing for it to do while the rule is off.
		return Bindings.NAMES.size() - int(not draft.bro_fu)
	return ROWS[page].size()


func label(row: int) -> String:
	if page == Page.FORMS:
		return Powers.HEROES[row] if row else "ALL SUITS"
	if page == Page.WORLDS:
		return Rules.WORLD_NAMES[row] if row else "ALL TWISTS"
	if page == Page.CONTROLS:
		# These two do more under some house rules.
		var extra := " " + Icon.BOOT if row == 3 and draft.boots else " " + Icon.FIST if row == 4 and draft.fists else ""
		return Bindings.NAMES[row].trim_prefix("MOVE ") + extra
	return LABELS[ROWS[page][row]][0]


# The sign in front of a row.
func icon(row: int) -> String:
	if page == Page.FORMS:
		return Icon.POWERS[row] if row else Icon.prize(draft.pinata)
	if page == Page.WORLDS:
		return Icon.world(row) if row else Icon.prize(draft.pinata)
	if page == Page.CONTROLS:
		return ACTION_ICONS[row]
	var key: StringName = ROWS[page][row]
	if key == &"special_delay":
		return Icon.prize(draft.pinata)
	return Icon.MOON if key == &"light" and draft.light == Rules.Light.NIGHT else LABELS[key][2]


func binding(row: int, cell: int) -> int:
	return bindings.code(side_of(cell), row, slot_of(cell))


func hint() -> String:
	if page == Page.CONTROLS:
		return _controls_hint()
	if reset_armed:
		return "PRESS AGAIN TO RESET THE SOUND" if locked else "PRESS AGAIN TO RESET EVERY RULE"
	if page in [Page.MATCH, Page.MOVES]:
		var key: StringName = ROWS[page][index]
		if key == &"warm_up" and not draft.start_form:
			return "NO DIFFERENCE WITHOUT A SUIT: YOU ONLY EVER FIRE ONE SHOT"
		if key == &"climb" and not draft.climb:
			return "OFF: YOU CAN STILL JUMP OFF STRIPED WALLS"
		if key == &"hop_home" and draft.return_delay(draft.mode):
			return "NOT NEEDED IN THIS GAME: EVERYONE COMES BACK ON THEIR OWN"
		if key == &"respawn" and draft.mode == Rules.Mode.LAST:
			return "FOR THE OTHER GAMES. IN LAST MAN STANDING YOU STAY OUT"
		if key == &"seconds" and draft.mode == Rules.Mode.LAST:
			return "FOR THE OTHER GAMES. LAST MAN STANDING HAS NO CLOCK"
		if key == &"respawn" and not draft.respawn and draft.return_delay(draft.mode):
			return "1 SEC FOR TWO PLAYERS, 2 FOR MORE" + ("" if draft.swords else ". IN SLAYER YOU STAY OUT")
		if key == &"seconds" and not draft.return_delay(draft.mode):
			return "SLAYER ONLY HAS A CLOCK WHEN RESPAWNS ARE ON"
		if key == &"photo_finish" and draft.mode < Rules.Mode.DESK:
			return "FOR HOT ROCK, GATE RUN AND GOLD RUSH. THIS GAME ENDS AS ALWAYS"
		if key == &"bets" and draft.return_delay(draft.mode):
			return "NOT IN THIS GAME: EVERYONE COMES BACK ON THEIR OWN"
	if page == Page.FORMS:
		return SUIT_HINTS[index]
	if page == Page.WORLDS:
		return twist_hint(index)
	return LABELS[ROWS[page][index]][1]


## What to do in a game.
static func goal(kind: Rules.Mode, swords: bool) -> String:
	return SWORD_GOALS[kind] if swords and kind in SWORD_GOALS else GOALS[kind]


static func twist_hint(i: int) -> String:
	return TWIST_HINTS.get(i, Rules.WORLD_HINTS[i].trim_suffix("."))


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
		&"start_form": return "RANDOM" if v == Rules.RANDOM_FORM else Powers.HEROES[v] if v else "NO SUIT"
		&"wide": return "WIDE" if v else "COMPACT"
		&"flow": return "GLIDE" if v else "CLASSIC"
		&"first": return ["MIX", "SUIT", "TWIST"][v]
		&"light": return ["MIX", "DAY", "NIGHT"][v]
		&"respawn" when not v and draft.return_delay(draft.mode): return "AUTO"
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
					if cell_at(i, point.x):
						draft.set(ROWS[page][i], cell_at(i, point.x))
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
				# The game, who fights whom and how good computer players are belong to other pages, and swords to the address.
				var fresh := Rules.new()
				for row: StringName in [&"mode", &"solo", &"skill", &"swords", &"disarms"]:
					fresh.set(row, draft.get(row))
				draft = fresh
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
			return "PRESS A GAMEPAD BUTTON FOR %s. BACK OR ESC CANCELS" % Bindings.NAMES[index]
		if clicked:
			return "PRESS A KEY FOR %s, OR CLICK THE SAME CELL. ESC CANCELS" % Bindings.NAMES[index]
		return "PRESS A KEY OR MOUSE BUTTON FOR %s. ESC CANCELS" % Bindings.NAMES[index]
	if editing:
		return "PRESS ENTER%s, THEN THE NEW KEY OR BUTTON" % (" OR A" if Menu.pads else "")
	if reset_armed:
		return "PRESS AGAIN TO RESET THE CONTROLS OF PLAYER %d" % (seat + 1)
	return "TO CHANGE A BUTTON, CLICK ITS CELL OR PRESS SPACE" + (" OR Y" if Menu.pads else "")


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
