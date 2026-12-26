extends RefCounted
## What lies over a match while it's paused: who plays, who called the break, and the ways on from here.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Powers = preload("res://game/powers.gd")
const Seats = preload("res://game/ui/seats.gd")
const Series = preload("res://game/series.gd")
const Settings = preload("res://game/settings.gd")
const Type = preload("res://game/ui/type.gd")

# Where the players' stones stand, by how many there are. Four stand in their teams.
const PLACES := {2: [535.0, 745.0], 3: [430.0, 640.0, 850.0], 4: [290.0, 500.0, 780.0, 990.0]}
# The row of the stones, half a stone's height, and the frame around one, which a click can hit anywhere.
const ROW := 236.0
const HALF := 46.0
const FRAME := Rect2(-74, -60, 148, 158)
# The upper edge of the buttons under them, and how far the arrows stand from the outer ones.
const LIP := 346.0
const ASIDE := 118.0
# How big the word on top is, and where the chosen fighter's suit is explained.
const TITLE := 64.0
const SUIT := 432.0
# The button that ends the match, how big a stone beside a cap is, and the gap between two caps with stones.
const END := Rect2(832, 576, 240, 58)
const MARK := 13.0
const GROUPS := 26.0


# Where each player's stone stands, by seat.
static func places(controls: Controls) -> Dictionary[int, float]:
	var found: Dictionary[int, float] = {}
	var row := controls.card_order().filter(func(id: int) -> bool: return id in controls.lineup())
	for slot: int in row.size():
		found[row[slot]] = PLACES[row.size()][slot]
	return found


# The computer player somebody new takes over from, or -1. The chosen one comes first.
static func newcomer(controls: Controls) -> int:
	for offset: int in 4:
		var id := (controls.cursor + offset) % 4
		if controls.seats[id].source == Controls.CPU:
			return id
	return -1


# The buttons under the stones. Every computer player can be taken over, but only the one who's next says how.
# Whoever still presses a button from the fight must not leave with it.
static func chips(controls: Controls) -> Array[Seats.Chip]:
	var found: Array[Seats.Chip] = []
	var next := newcomer(controls)
	var row := places(controls)
	for id: int in row:
		var at := Vector2(row[id], LIP)
		var source := controls.seats[id].source
		if source == Controls.CPU:
			var caps: Array[Menu.Cap] = []
			if id == next:
				if controls.seat_of(Controls.WASD) < 0:
					caps.append(Menu.Cap.new(Bindings.key_name(KEY_F)))
				caps.append(Menu.Cap.new("A", true))
			found.append(Seats.chip(id, 0, at, KEY_F, "TAKE OVER", Seats.WORD, caps))
		elif controls.leave_guard <= 0.0:
			found.append(Seats.leave(id, 0, at, source))
	return found


# The page's buttons, by the key that presses each.
static func buttons(controls: Controls) -> Dictionary:
	var row := places(controls)
	var first: float = row.values().min()
	var last: float = row.values().max()
	var found := {
		KEY_ENTER: Menu.MAIN, KEY_O: Menu.GEAR, KEY_H: Menu.HELP, KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
		KEY_A: Rect2(first - ASIDE - 28, ROW - 26, 56, 76), KEY_D: Rect2(last + ASIDE - 28, ROW - 26, 56, 76),
	}
	if controls.leave_guard <= 0.0:
		found[KEY_ESCAPE] = END
	return found


# Whose button to leave is at a point, or -1.
static func leaver(point: Vector2, controls: Controls) -> int:
	return _whose(point, controls, KEY_G)


# Which computer player's button to take over is at a point, or -1.
static func robot(point: Vector2, controls: Controls) -> int:
	return _whose(point, controls, KEY_F)


static func _whose(point: Vector2, controls: Controls, key: Key) -> int:
	for button: Seats.Chip in chips(controls):
		if button.key == key and button.box.has_point(point):
			return button.id
	return -1


# Whose stone is at a point, or -1.
static func pick(point: Vector2, controls: Controls) -> int:
	var row := places(controls)
	for id: int in row:
		if Rect2(FRAME.position + Vector2(row[id], ROW), FRAME.size).has_point(point):
			return id
	return -1


# "caller" is the device that called the break, or EMPTY when it's open to everyone, "flash" how long each
# stone still hops, and "since" how long the page has been up.
static func draw(on: CanvasItem, controls: Controls, series: Series, caller: int, flash: Array[float],
		notice: String, time: float, since: float, still: bool) -> void:
	if still:
		since = 9.0
	on.draw_rect(Rect2(0, 0, 1280, 720), Color(Look.INK, 0.7 * smoothstep(0.0, 0.12, since)))
	Type.draw(on, Icon.MODES[series.mode] + " " + Series.MODE_NAMES[series.mode], Vector2(28, 26), 20, Look.PAPER,
			Type.LEFT, 3.0, Look.INK)
	Type.draw(on, Settings.GOALS[series.mode], Vector2(28, 56), 15, Look.PAPER, Type.LEFT, 3.0, Look.INK)
	_title(on, controls, caller)
	var table := buttons(controls)
	var over := Menu.find(table, controls.pointer)
	var row := places(controls)
	var under := pick(controls.pointer, controls)
	var slot := 0
	for id: int in row:
		var t := clampf((since - 0.04 * slot) / 0.18, 0.0, 1.0)
		var grown := sin(t * PI * 0.5) * (1.0 + 0.3 * sin(t * PI))
		if grown > 0.05:
			_player(on, controls, id, row[id], id == under, grown, flash[id], still)
		slot += 1
	_rivals(on, row.values())
	Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
	Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	var warm := Menu.warmth(time, still)
	var waiting := Seats.waiting(controls)
	for button: Seats.Chip in chips(controls):
		Seats.draw(on, button, button.box.has_point(controls.pointer), waiting and button.key == KEY_F and button.caps, warm)
	_suit(on, controls, series)
	Menu.plate(on, Icon.PLAY + " RESUME", Menu.MAIN, 40, true, over == KEY_ENTER, warm)
	_caps(on, controls, KEY_ENTER, "START", caller, Menu.MAIN)
	if table.has(KEY_ESCAPE):
		Menu.plate(on, Icon.EXIT + " END MATCH", END, 20, false, over == KEY_ESCAPE)
		_caps(on, controls, KEY_ESCAPE, "BACK", caller, END)
	Menu.common(on, over, "Y")
	if notice:
		Menu.note(on, notice)


# Whoever called the break stands beside the word, because only they can end it.
static func _title(on: CanvasItem, controls: Controls, caller: int) -> void:
	var x := 640.0 if caller == Controls.EMPTY else 684.0
	Type.draw(on, "PAUSED", Vector2(x, 70), TITLE, Look.PAPER, Type.MID, 6.0, Look.INK)
	if caller == Controls.EMPTY:
		return
	var at := Vector2(x - Type.width("PAUSED", TITLE) * 0.5 - 56, 70 + TITLE * 0.5)
	var id := controls.seat_of(caller)
	if id >= 0:
		Badge.draw(on, id, at, 32)
	else:
		Type.draw(on, _device(caller), at - Vector2(0, 26), 52, Look.PAPER, Type.MID, 4.0, Look.INK)


static func _player(on: CanvasItem, controls: Controls, id: int, x: float, near: bool, grown: float, flash: float,
		still: bool) -> void:
	var ring := Pen.chip(Rect2(FRAME.position + Vector2(x, ROW), FRAME.size), 16.0)
	if controls.cursor == id:
		Pen.fill(on, ring, [Color(Look.INK, 0.55)])
		Pen.frame(on, ring, Look.HOT if flash > 0.0 else Look.PAPER, 3.0)
	elif near or flash > 0.0:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var hop := 0.0 if still else absf(sin(flash / 0.75 * TAU)) * 40.0 * flash
	Badge.draw(on, id, Vector2(x, ROW - hop), HALF * grown)
	var source := controls.seats[id].source
	Type.draw(on, Icon.CPU if source == Controls.CPU else _device(source), Vector2(x, ROW + 58), 28, Look.PAPER,
			Type.MID, 3.0, Look.INK)


# Who fights whom: with four it's one team against the other, and otherwise everyone for themselves.
static func _rivals(on: CanvasItem, row: Array) -> void:
	for i: int in range(1, row.size()):
		if row.size() < 4 or i == 2:
			var size := 40.0 if row.size() == 4 else 26.0
			Type.draw(on, "VS", Vector2((row[i - 1] + row[i]) * 0.5, ROW - size * 0.5), size, Look.PAPER, Type.MID, 4.0, Look.INK)


static func _device(source: int) -> String:
	return Icon.KEYS if source == Controls.WASD else Icon.PAD


# What the chosen fighter wears, and what it does.
static func _suit(on: CanvasItem, controls: Controls, series: Series) -> void:
	var body := series.fighters[series.players.find(controls.cursor)]
	var family := Powers.family(body.power)
	var label: String = Icon.GUN + " NO SUIT"
	var line := "ONE STRAIGHT SHOT PER PRESS"
	if family:
		label = Icon.POWERS[family] + " " + Powers.HEROES[family]
		line = Settings.SUIT_HINTS[family]
	Badge.draw(on, body.id, Vector2(632 - Type.width(label, 24) * 0.5, SUIT + 12), 17)
	Type.draw(on, label, Vector2(662, SUIT), 24, Look.POWER[family] if family else Look.PAPER, Type.MID, 3.5, Look.INK)
	Type.draw(on, line, Vector2(640, SUIT + 38), 16, Look.PAPER, Type.MID, 3.0, Look.INK)


# What presses a button here. In front of what ends the break stand the stones of everyone who can press it: only
# whoever called it, or all who play once it's open.
static func _caps(on: CanvasItem, controls: Controls, key: Key, button: String, caller: int, box: Rect2) -> void:
	var row: Array[Menu.Cap] = []
	if caller < 0:
		row.append_array(Menu.presses(key, ""))
	if caller >= 0 or (caller == Controls.EMPTY and Menu.pads):
		row.append(Menu.Cap.new(button, true))
	var stones: Array[Array] = []
	var wide := -GROUPS
	for cap: Menu.Cap in row:
		var whose := places(controls).keys().filter(func(id: int) -> bool:
			var source := controls.seats[id].source
			return key == KEY_ENTER and (source >= 0 if cap.pad else source == Controls.WASD) and caller in [source, Controls.EMPTY])
		stones.append(whose)
		wide += _room(whose) + Menu.cap_width(cap, Menu.PROMPT) + GROUPS
	var at := Vector2(box.get_center().x - wide * 0.5, Menu.CAPS)
	for i: int in row.size():
		for k: int in stones[i].size():
			Badge.draw(on, stones[i][k], at + Vector2(MARK + k * 32.0, 0), MARK)
		at.x += _room(stones[i])
		var cap := Menu.cap_width(row[i], Menu.PROMPT)
		Menu.cap(on, row[i], at + Vector2(cap * 0.5, 0), Menu.PROMPT)
		at.x += cap + GROUPS


static func _room(stones: Array) -> float:
	return stones.size() * 32.0 + (4.0 if stones else 0.0)
