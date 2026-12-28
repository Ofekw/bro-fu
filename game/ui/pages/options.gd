extends RefCounted
## What lies flat over the settings: a tab for every page, the rules on the open one, and the table
## of keys and buttons.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Card = preload("res://game/view/card.gd")
const Controls = preload("res://game/controls.gd")
const GuidePage = preload("res://game/ui/pages/guide.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Settings = preload("res://game/settings.gd")
const Type = preload("res://game/ui/type.gd")

# One for each of Settings.Page.
const SIGNS := [Icon.CROWN, Icon.FIST, Icon.CRATE, Icon.MASK, Icon.BALLOON, Icon.LAND, Icon.SOUND, Icon.KEYS, Icon.SWORD]
const BUTTONS := {
	KEY_ENTER: Settings.SAVE, KEY_R: Settings.RESET, KEY_ESCAPE: Settings.CANCEL,
	KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
}
# The panel under the tabs, which reaches further on the controls page. A shelf along its top carries them all.
const LEFT := 138.0
const SHELF := 6.0
const WIDE := 674.0
const WIDER := 1012.0
# Where a row's sign is centred and where its name starts.
const SIGN := 188.0
const NAME := 216.0
# How big the dark disc behind a power-up's sign is in its row, and how tall the sign on it.
const DISC := 32.0
const PERK := 24.0
# How big the letters on the gamepad's buttons are in the table, and on two that are pressed together.
const CAP := 13.0
const BOTH := 15.0
# The fighter beside the panel says what the chosen rule does. Its bubble grows upwards from here. A sword needs that room, and so
# does a dash up a wall, so with swords it grows downwards from below their feet, with longer lines to stay clear of the buttons.
const SPEAKER := Vector2(1046, 236)
const BELOW := 498.0
const WORDS := 17.0
const LINE := 336.0
const LONGER := 400.0


# "staged" is whether they stand in the canyon, where a fighter acts out the chosen rule and says what
# it does. Otherwise they lie over a match, or over the flat view.
static func draw(on: CanvasItem, settings: Settings, pointer: Vector2, notice: String, time: float, staged: bool) -> void:
	if not staged:
		on.draw_rect(Rect2(0, 0, 1280, 720), Color(Look.INK, 0.62))
	var table := settings.page == Settings.Page.CONTROLS
	var last := settings.count() - 1
	var end := Settings.cell_rect(last, 0).end.y + 16 if table else settings.row_rect(last).end.y + 12
	var top := Settings.tab_rect(0).end.y
	var panel := Rect2(LEFT, top, WIDER if table else WIDE, end - top)
	var shelf := maxf(Settings.tab_rect(settings.pages().size() - 1).end.x - 14, panel.end.x)
	Pen.fill(on, [panel.position, Vector2(shelf, top), Vector2(shelf, top + SHELF), Vector2(panel.end.x, top + SHELF),
		panel.end - Vector2(0, 16), panel.end - Vector2(16, 0), Vector2(LEFT + 16, end), Vector2(LEFT, end - 16)], [Color(Look.INK, 0.94)])
	_tabs(on, settings, pointer)
	if table:
		_table(on, settings, pointer, time)
	else:
		for i: int in settings.count():
			_rule(on, settings, i, pointer)
	if staged and not table:
		# Below their feet there's only room for one of the two.
		if not notice or not settings.draft.swords:
			_say(on, settings.hint(), settings.draft.swords)
		if notice:
			Menu.note(on, notice)
	elif notice:
		Menu.note(on, notice, end + 14)
	else:
		var loud := settings.reset_armed or settings.listening or not settings.message.is_empty()
		# Over a match, the few plain rows speak for themselves.
		var line := settings.hint() if table or loud or not settings.locked else ""
		if line:
			var size := _fit(line, 18, 1000)
			Type.draw(on, line, Vector2(panel.get_center().x, end + 24), size, Look.BUTTER if loud else Look.PAPER, Type.MID, 3.5, Look.INK)
	var over := Menu.find(BUTTONS, pointer)
	# Until the next key is in, nothing here can be pressed.
	if not settings.listening:
		var editing := settings.editing
		var change := "SWAP" if settings.on_sticks(settings.index) else "CHANGE"
		Menu.plate(on, change if editing else Icon.CHECK + " SAVE", Settings.SAVE, 42, editing or settings.changed(), over == KEY_ENTER, Menu.warmth(time, settings.draft.still))
		Menu.caps(on, KEY_ENTER, "A", Vector2(Settings.SAVE.get_center().x, Menu.CAPS), Menu.MAIN_KEY)
		var reset := "CLEAR" if editing else "SURE?" if settings.reset_armed else Icon.AGAIN + " RESET"
		Menu.plate(on, reset, Settings.RESET, 21, false, over == KEY_R)
		Menu.caps(on, KEY_R, "X", Vector2(Settings.RESET.get_center().x, Menu.CAPS), Menu.PROMPT)
	Menu.corner(on, over)
	Menu.back(on, over, "B", true)


static func _tabs(on: CanvasItem, settings: Settings, pointer: Vector2) -> void:
	var shown := settings.open_pages()
	var tabs := settings.pages()
	for page: Settings.Page in shown:
		var box := Settings.tab_rect(tabs.find(page))
		var ring := Pen.slab(box)
		var open: bool = page == settings.page
		var over := box.has_point(pointer)
		Pen.fill(on, ring, [Color(Look.INK, 0.94) if open else Look.COBALT])
		if over and not open:
			Pen.frame(on, ring, Look.HOT, 2.0)
		var tint := Look.CLOUD if open else Look.HOT if over else Look.LILAC
		# The tab leans, and so do its sign and its name.
		Type.draw(on, SIGNS[page], box.get_center() + Vector2(3, -23), 24, tint, Type.MID)
		Type.draw(on, settings.title(page), box.get_center() + Vector2(-3, 9), 14, tint, Type.MID)
	# What turns the pages, at both ends of the tabs.
	_turn(on, KEY_Q, "LB", Settings.tab_rect(tabs.find(shown[0])).position.x - 19)
	_turn(on, KEY_E, "RB", Settings.tab_rect(tabs.find(shown[-1])).end.x + 23)


static func _turn(on: CanvasItem, key: Key, button: String, x: float) -> void:
	var labels := Menu.presses(key, button)
	for i: int in labels.size():
		Menu.cap(on, labels[i], Vector2(x, 57 + (i - (labels.size() - 1) * 0.5) * 29), Menu.HINT)


# A rule: its sign, its name and what it's set to.
static func _rule(on: CanvasItem, settings: Settings, i: int, pointer: Vector2) -> void:
	var row := settings.row_rect(i)
	var middle := row.get_center().y
	var chosen := i == settings.index
	var over := row.has_point(pointer)
	var size := clampf(row.size.y * 0.52, 17, 20)
	var ring := Pen.slab(row)
	if chosen:
		Pen.fill(on, ring, [Look.CLOUD])
	elif over:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var tint := Look.LILAC
	if settings.page == Settings.Page.FORMS and i:
		tint = Look.POWER[i]
	var card := settings.card(i)
	if card == 0:
		# These aren't for a sword. They turn the canyon, for everybody.
		on.draw_rect(Rect2(row.position.x + 16, row.position.y - (Settings.APART + 4.0) * 0.5 - 1.0, row.size.x - 32, 2), Color(Look.LILAC, 0.5))
	if card >= 0:
		# With its arrow it's as big as the discs above.
		Card.paint(on, Perks.TURNS[card], Vector2(SIGN, middle), minf(Card.HALF, row.size.y * 0.43), 0.0)
	elif settings.page == Settings.Page.PERKS and i:
		# As it hangs in a match.
		var disc := minf(DISC, row.size.y - 2.0)
		var sign := PERK * disc / DISC
		on.draw_circle(Vector2(SIGN, middle), disc * 0.5 + 2.0, Look.PAPER, true, -1.0, true)
		on.draw_circle(Vector2(SIGN, middle), disc * 0.5, Look.INK, true, -1.0, true)
		Type.draw(on, settings.icon(i), Vector2(SIGN, middle - sign * 0.5), sign, Look.PAPER, Type.MID)
	else:
		Type.draw(on, settings.icon(i), Vector2(SIGN, middle - size * 0.5 - 2), size + 4, Look.INK if chosen else tint, Type.MID)
	var small := _fit(settings.label(i), size, Settings.ARROWS[0] - NAME - 18)
	Type.draw(on, settings.label(i), Vector2(NAME, middle - small * 0.5), small, Look.INK if chosen else Look.PAPER)
	_value(on, settings, i, Vector2(Settings.NEXT_X, middle), size, chosen, pointer if over else -Vector2.ONE)
	if chosen:
		for side: int in 2:
			var near := over and not settings.cell_at(i, pointer.x) and pointer.x >= Settings.VALUE_X and (pointer.x >= Settings.NEXT_X) == (side == 1)
			var tall := 30.0 if near else 26.0
			Type.draw(on, "<>"[side], Vector2(Settings.ARROWS[side], middle - tall * 0.5), tall, Look.HOT if near else Look.MAGENTA, Type.MID)


static func _value(on: CanvasItem, settings: Settings, i: int, at: Vector2, size: float, chosen: bool, pointer: Vector2) -> void:
	var said := settings.value(i)
	var count := settings.cells(i)
	if count:
		var under := settings.cell_at(i, pointer.x)
		var dim := Color(Look.INK, 0.2) if chosen else Color(Look.LILAC, 0.25)
		for cell: int in count:
			var left := at.x + (cell - count * 0.5) * Settings.STEP + 3
			var body := Look.HOT if cell + 1 == under else dim if cell >= said.to_int() else Look.INK if chosen else Look.CLOUD
			Pen.fill(on, Pen.slab(Rect2(left, at.y - 9, Settings.STEP - 6, 18)), [body])
		return
	var pool := settings.page in Settings.POOL
	var held: Variant = null if pool else settings.draft.get(settings.rows()[i])
	var half := clampf(size * 0.75, 13, 15)
	if said == "CUSTOM":
		Menu.mark(on, "-", Look.GOLD[1], Look.INK, at, half)
	elif pool or said in ["ON", "OFF"] and held is bool:
		Menu.tick(on, said != "OFF", at, half)
	else:
		if said == "OFF":
			Type.draw(on, said, at - Vector2(0, size * 0.5), size, Color(Look.INK, 0.6) if chosen else Look.LILAC, Type.MID)
			return
		match settings.rows()[i]:
			&"start_form" when held and held != Rules.RANDOM_FORM: said = Icon.POWERS[held] + " " + said
			&"light" when held: said = (Icon.SUN if held == Rules.Light.DAY else Icon.MOON) + " " + said
			&"first" when held: said = (Icon.MASK if held == Rules.First.SUIT else Icon.BALLOON) + " " + said
		size = _fit(said, size, 178)
		Type.draw(on, said, at - Vector2(0, size * 0.5), size, Look.INK if chosen else Look.PAPER, Type.MID)


# The keys and buttons of one player. The arrows beside the number turn to the others.
static func _table(on: CanvasItem, settings: Settings, pointer: Vector2, time: float) -> void:
	var picker := Settings.seat_rect()
	var middle := picker.get_center()
	Badge.draw(on, settings.seat, middle, 17.0)
	if not settings.locked:
		for side: int in 2:
			var near := picker.has_point(pointer) and (pointer.x >= middle.x) == (side == 1)
			var tall := 24.0 if near else 20.0
			Type.draw(on, "<>"[side], Vector2(middle.x + side * 90 - 45, middle.y - tall * 0.5), tall, Look.HOT if near else Look.CLOUD, Type.MID)
	for part: Array in [[Icon.KEYS, 0, 2], [Icon.PAD, 3, 5]]:
		var x := (Settings.cell_rect(0, part[1]).position.x + Settings.cell_rect(0, part[2]).end.x) * 0.5
		Type.draw(on, part[0], Vector2(x, middle.y - 14), 28, Look.LILAC, Type.MID)
	for row: int in settings.count():
		var y := Settings.cell_rect(row, 0).get_center().y
		var chosen := row == settings.index
		if chosen:
			Pen.fill(on, Pen.slab(Rect2(157, y - 18, 194, 36)), [Look.CLOUD])
		Type.draw(on, settings.icon(row), Vector2(SIGN, y - 11), 22, Look.INK if chosen else Look.LILAC, Type.MID)
		Type.draw(on, settings.label(row), Vector2(NAME, y - 9), 18, Look.INK if chosen else Look.PAPER)
		if settings.on_sticks(row):
			_sticks(on, settings, row, pointer)
			continue
		for cell: int in Settings.COLUMNS:
			_slot(on, settings, row, cell, pointer, time)


# What the two sticks do. They stay where they are on a gamepad, so it's the words that change places. A slash goes where they
# steer, so all there is to aim with the other one is a throw.
static func _sticks(on: CanvasItem, settings: Settings, row: int, pointer: Vector2) -> void:
	var box := Settings.sticks_rect(row)
	var ring := Pen.chip(box, 9)
	var active := settings.editing and row == settings.index
	if active:
		Pen.glow(on, ring, Color(Look.GLOW, 0.5), 12)
	Pen.fill(on, ring, [Look.COBALT])
	if active or box.has_point(pointer):
		Pen.frame(on, ring, Look.CLOUD if active else Look.HOT, 2.0)
	var middle := box.get_center()
	for right: bool in [false, true]:
		var moves: bool = settings.bindings.swapped == right
		var stick := Menu.Cap.new("R" if right else "L", true)
		stick.art = &"stick"
		if moves:
			stick.ways = [Vector2.LEFT, Vector2.RIGHT]
		var at := Vector2(middle.x + box.size.x * (0.25 if right else -0.25), middle.y)
		_does(on, stick, "MOVES" if moves else "AIMS", at, Look.PAPER, "" if moves else Icon.THROWN)
	Type.draw(on, Icon.SWAP, middle - Vector2(0, 11), 22, Look.GOLD[1], Type.MID)
	# With a mouse there's nothing to choose.
	var mouse := Menu.Cap.new("")
	mouse.art = &"mouse"
	_does(on, mouse, "AIMS", Settings.cell_rect(row, 0).merge(Settings.cell_rect(row, Bindings.SLOTS[0] - 1)).get_center(), Look.LILAC)


# A stick or a mouse and what it does, and maybe a sign for what it does that to. "at" is the middle of it all.
static func _does(on: CanvasItem, cap: Menu.Cap, word: String, at: Vector2, tint: Color, sign := "") -> void:
	var wide := Menu.cap_width(cap, 19) + 8.0
	var ends := wide + Type.width(word, 17) + (8.0 if sign else 0.0)
	var x := at.x - (ends + Type.width(sign, 24)) * 0.5
	Menu.cap(on, cap, Vector2(x + (wide - 8.0) * 0.5, at.y), 19)
	Type.draw(on, word, Vector2(x + wide, at.y - 8.5), 17, tint)
	if sign:
		Type.draw(on, sign, Vector2(x + ends, at.y - 12), 24, tint)


static func _slot(on: CanvasItem, settings: Settings, row: int, cell: int, pointer: Vector2, time: float) -> void:
	var box := Settings.cell_rect(row, cell)
	var ring := Pen.chip(box, 9)
	var input := settings.binding(row, cell)
	var active := settings.editing and row == settings.index and cell == settings.column
	var body := Look.COBALT if input != Bindings.NONE else Look.COBALT.lerp(Look.INK, 0.6)
	if active:
		body = Look.GLOW if settings.listening and int(time * 4) % 2 else Look.CLOUD
		Pen.glow(on, ring, Color(Look.GLOW, 0.5), 12)
	Pen.fill(on, ring, [body])
	if box.has_point(pointer) and not active:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var side := Settings.side_of(cell)
	if side == Bindings.Side.PAD and GuidePage.ARROWS.has(input) and not (active and settings.listening):
		# One arm of the cross says more than its name.
		Menu.cap(on, Menu.Cap.new(GuidePage.ARROWS[input], true), box.get_center(), CAP)
		return
	var both := down_and_jump(settings.bindings, row, cell)
	if both and not active:
		# A little higher, because the stick's arrow hangs below it.
		var small := minf(BOTH, BOTH * (box.size.x - 16) / Menu.span(both, BOTH))
		Menu.keys(on, both, box.get_center() - Vector2(0, small * 0.2), small)
		return
	var line := "" if input == Bindings.NONE else Bindings.fit(Bindings.describe(side, input), Settings.CELL_LETTERS)
	if active and settings.listening:
		line = "PRESS..."
	elif not line and (active or box.has_point(pointer)):
		line = "+"
	if line:
		var size := _fit(line, 17, Settings.CELL_W - 18)
		Type.draw(on, line, box.get_center() - Vector2(0, size * 0.5), size, Look.INK if active else Look.PAPER, Type.MID)


# What drops them on a gamepad as long as no button of its own does: down, together with whichever button jumps right now.
static func down_and_jump(layout: Bindings, row: int, cell: int) -> Array[Menu.Cap]:
	var both: Array[Menu.Cap] = []
	if Bindings.swords and Bindings.ACTIONS[row] == Controls.DROP and cell == Bindings.SLOTS[0] \
			and layout.code(Bindings.Side.PAD, row, 0) == Bindings.NONE:
		both = GuidePage.ways(layout, Bindings.Side.PAD, GuidePage.Move.DROP)[-1]
	# Down by itself only aims.
	if both.size() == 1:
		both.clear()
	return both


static func _say(on: CanvasItem, line: String, below: bool) -> void:
	var lines := Menu.wrap(line, WORDS, LONGER if below else LINE)
	var size := Vector2(Menu.widest(lines, WORDS) + 44, lines.size() * (WORDS + 8) + 18)
	var x := SPEAKER.x
	var edge := BELOW if below else SPEAKER.y
	var away := -1.0 if below else 1.0
	var tip := PackedVector2Array([Vector2(x - 16 * away, edge - 3 * away), Vector2(x + 16 * away, edge - 3 * away), Vector2(x + 6, edge + 20 * away)])
	Menu.speech(on, lines, Rect2(x - size.x * 0.5, edge - (0.0 if below else size.y), size.x, size.y), tip, WORDS)


# The size at which a line fits, up to the one it should have.
static func _fit(line: String, size: float, wide: float) -> float:
	return minf(size, size * wide / Type.width(line, size))
