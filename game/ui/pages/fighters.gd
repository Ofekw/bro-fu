extends RefCounted
## What lies flat over the line-up: who holds each seat, how to take it or give it up, and the page's
## buttons. What concerns one seat is at that seat, and what concerns everyone is at the bottom.
##
## "least" is how many have to fight in the chosen mode.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const Controls = preload("res://game/controls.gd")
const Hud = preload("res://game/hud.gd")
const Icon = preload("res://game/ui/icons.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://game/view/stage.gd")
const Type = preload("res://game/ui/type.gd")

# The button that changes the game, under the title.
const MODE := Rect2(465, 72, 350, 34)
# What a click on a place may hit, from its middle.
const REACH := Rect2(-112, 160, 224, 314)
# From the top of a stone: where each fighter's mark clears their head, and the button on an open
# stone. No mark goes higher than TOP, where the game's button is.
const HEADS: Array[Vector2] = [Vector2(40, -286), Vector2(0, -334), Vector2(0, -328), Vector2(0, -318)]
const TOP := 128.0
const JOIN := Rect2(-84, -104, 168, 50)
# The arrows are on the row of the seats' own buttons, clear of everyone's feet.
const SIDES := 528.0
# The row of a seat's own buttons, how tall they are, how big their words, and how far apart.
const LIP := 494.0
const CHIP := 30.0
const WORDS := 14.0
const GAP := 8.0
# The row ends where the arrows begin.
const EDGES := Vector2(76, 1204)
# The devices someone can join with: how big, and how far one stands from the next.
const DEVICE := 24.0
const BETWEEN := 18.0


# One of a seat's own buttons. What it takes to join is a list of devices, each with its button.
class Chip extends RefCounted:
	var key: Key
	var label: String
	var caps: Array[String]
	var box: Rect2


# How many have to fight in a mode.
static func needed(mode: Series.Mode, gold_for_two: bool) -> int:
	return 3 if mode == Series.Mode.PAY and not gold_for_two else 2


# The open seats that going on fills with computer players: the first ones after the first person's. They
# stand there like everyone else, so they stay where they are while people look around.
static func stand_ins(controls: Controls, least: int) -> Array[int]:
	var found: Array[int] = []
	var people := controls.humans()
	var missing := least - controls.lineup().size()
	# With nobody in, whoever goes on takes a seat first.
	if people.is_empty() and controls.lineup().size() < 2:
		return found
	for offset: int in 4:
		var id := ((people[0] if people else 0) + offset) % 4
		if found.size() < missing and controls.seats[id].source == Controls.EMPTY:
			found.append(id)
	return found


# The seat that whoever joins next takes, or -1 while the chosen one has a person and no other is open.
static func newcomer(controls: Controls) -> int:
	if controls.seats[controls.cursor].source == Controls.CPU:
		return controls.cursor
	for offset: int in 4:
		var id := (controls.cursor + offset) % 4
		if controls.seats[id].source == Controls.EMPTY:
			return id
	return -1


# The buttons of the seat at a place. Every person can leave with their own button. A computer player's seat
# is there to join when it is next, and the chosen seat can get a computer player or lose it.
static func chips(controls: Controls, least: int, slot: int) -> Array[Chip]:
	var made: Array[Chip] = []
	var id: int = controls.card_order()[slot]
	var source := controls.seats[id].source
	var stands_in := id in stand_ins(controls, least)
	if source not in [Controls.CPU, Controls.EMPTY]:
		var own: Array[String] = [Bindings.key_name(KEY_G) if source == Controls.WASD else "B"]
		made.append(_chip(KEY_G, "LEAVE", own))
	elif newcomer(controls) == id and (source == Controls.CPU or stands_in):
		made.append(_chip(KEY_F, "JOIN", _ways(controls)))
	if controls.cursor == id and source == Controls.EMPTY and not stands_in:
		made.append(_chip(KEY_C, "+ CPU", Menu.presses(KEY_C, "RB")))
	# Without this one there have to be enough left, or it would be back at once.
	elif controls.cursor == id and source == Controls.CPU and (controls.humans().is_empty() or controls.lineup().size() > least):
		made.append(_chip(KEY_C, "- CPU", Menu.presses(KEY_C, "RB")))
	var wide := -GAP
	for chip: Chip in made:
		wide += chip.box.size.x + GAP
	var x := clampf(Lineup.PLACES[slot] - wide * 0.5, EDGES.x, EDGES.y - wide)
	for chip: Chip in made:
		chip.box.position.x = x
		x += chip.box.size.x + GAP
	return made


static func _chip(key: Key, label: String, caps: Array[String]) -> Chip:
	var made := Chip.new()
	made.key = key
	made.label = label
	made.caps = caps
	var size := Vector2(Type.width(label, WORDS) + Menu.span(caps) + 32.0, CHIP)
	if key == KEY_F:
		size = Vector2(Type.width(label, Menu.PROMPT) + _span(caps) + 40.0, 36.0)
	made.box = Rect2(0, LIP + (CHIP - size.y) * 0.5, size.x, size.y)
	return made


# Whether the team button does anything.
static func mixes(controls: Controls) -> bool:
	return controls.lineup().size() < 4 or controls.humans().size() >= 2


# The page's buttons, by the key that presses each.
static func buttons(controls: Controls, least: int) -> Dictionary:
	var found := {
		KEY_ENTER: Menu.MAIN, KEY_ESCAPE: Menu.BACK, KEY_TAB: MODE, KEY_O: Menu.GEAR, KEY_H: Menu.HELP,
		KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
		KEY_A: Rect2(12, SIDES - 26, 56, 76), KEY_D: Rect2(1212, SIDES - 26, 56, 76),
	}
	if mixes(controls):
		found[KEY_T] = Menu.OTHER
	for slot: int in 4:
		for chip: Chip in chips(controls, least, slot):
			if chip.key != KEY_G:
				found[chip.key] = chip.box
	return found


# Which place is at a point, or -1.
static func pick(point: Vector2) -> int:
	for slot: int in 4:
		if Rect2(REACH.position + Vector2(Lineup.PLACES[slot], 0), REACH.size).has_point(point):
			return slot
	return -1


# Whose button to leave is at a point, or -1.
static func leaver(point: Vector2, controls: Controls, least: int) -> int:
	for slot: int in 4:
		for chip: Chip in chips(controls, least, slot):
			if chip.key == KEY_G and chip.box.has_point(point):
				return controls.card_order()[slot]
	return -1


static func draw(on: Hud, lineup: Lineup) -> void:
	var controls := on.controls
	var least := needed(on.mode, on.gold_for_two)
	var table := buttons(controls, least)
	var over := Menu.find(table, controls.pointer)
	var warm := Menu.warmth(on.time, on.options.still)
	Menu.title(on, "WHO'S FIGHTING?")
	Menu.plate(on, Icon.MODES[on.mode] + " " + Series.MODE_NAMES[on.mode], MODE, 17, false, over == KEY_TAB)
	var tabs := Menu.presses(KEY_TAB, "Y")
	Menu.keys(on, tabs, Vector2(MODE.end.x + 14.0 + Menu.span(tabs) * 0.5, MODE.get_center().y))
	for slot: int in lineup.stones.size():
		if lineup.stones[slot].risen >= 0.6:
			_place(on, lineup, least, slot, over)
	Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
	Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	Menu.plate(on, "NEXT " + Icon.PLAY, Menu.MAIN, 42, not controls.lineup().is_empty(), over == KEY_ENTER, warm)
	Menu.caps(on, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.PROMPT)
	if table.has(KEY_T):
		var mix := _mix(controls)
		Menu.plate(on, mix, Menu.OTHER, 21 if mix.length() < 9 else 18, false, over == KEY_T)
		Menu.caps(on, KEY_T, Icon.UP, Vector2(Menu.OTHER.get_center().x, Menu.CAPS), Menu.PROMPT)
	Menu.common(on, over)
	Menu.back(on, over, "BACK")
	if on.notice:
		Menu.note(on, on.notice, 529)


# What the team button does next.
static func _mix(controls: Controls) -> String:
	var people := controls.humans()
	if controls.lineup().size() < 4:
		return Icon.TEAMS + " 2 VS 2"
	if people.size() == 2:
		return "FACE OFF" if people[0] % 2 == people[1] % 2 else "TEAM UP"
	return "MIX TEAMS"


# Everything about one seat.
static func _place(on: Hud, lineup: Lineup, least: int, slot: int, over: Key) -> void:
	var controls := on.controls
	var id: int = controls.card_order()[slot]
	var at := Vector2(Lineup.PLACES[slot], Canyon.ORIGIN.y - lineup.stones[slot].top().y * Stage.UNIT)
	var near := over == KEY_NONE and pick(controls.pointer) == slot
	if (lineup.filled | lineup.coming) & (1 << id):
		_mark(on, id, (at + HEADS[id]).max(Vector2(0, TOP)), controls.seats[id])
	elif newcomer(controls) == id:
		_join(on, at, near)
	else:
		Type.draw(on, "+", at - Vector2(0, 134), 46, Color(Look.PAPER, 0.95 if near else 0.5), Type.MID)
	for chip: Chip in chips(controls, least, slot):
		_button(on, chip, chip.box.has_point(controls.pointer))


# A player's number and what they play with, over their head: a person's on a light plate, a computer
# player's on a smaller dark one.
static func _mark(on: Hud, id: int, at: Vector2, seat: Controls.Seat) -> void:
	var person := seat.source not in [Controls.CPU, Controls.EMPTY]
	var device := Icon.CPU + " CPU"
	if person:
		device = Icon.KEYS if seat.source == Controls.WASD else Icon.PAD + (" " + str(seat.pad_number) if seat.pad_number else "")
	var size := 23.0 if person else 18.0
	var box := Vector2(Type.width(device, size) + 40.0, size + 12.0)
	var left := at.x - box.x * 0.5 - 12.0
	var ring := Pen.slab(Rect2(left + 24, at.y - box.y * 0.5, box.x, box.y))
	if person:
		Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.PAPER if person else Color(Look.INK, 0.9)])
	Type.draw(on, device, Vector2(left + box.x * 0.5 + 32, at.y - size * 0.5), size, Look.INK if person else Look.PAPER, Type.MID)
	Badge.draw(on, id, Vector2(left + 22, at.y), 23.0 if person else 19.0)


# The open seat that is next, and what to press for it.
static func _join(on: Hud, at: Vector2, near: bool) -> void:
	var ways := _ways(on.controls)
	Menu.plate(on, "+ JOIN", Rect2(at + JOIN.position, JOIN.size), 25, _waiting(on.controls), near, Menu.warmth(on.time, on.options.still))
	var wide := _span(ways)
	Pen.fill(on, Pen.slab(Rect2(at.x - wide * 0.5 - 16, at.y - 48, wide + 32, 36)), [Color(Look.INK, 0.9)])
	_devices(on, ways, at - Vector2(wide * 0.5, 30), Look.PAPER)


# Whether someone could join right now.
static func _waiting(controls: Controls) -> bool:
	return controls.seat_of(Controls.WASD) < 0 or Input.get_connected_joypads().any(func(pad: int) -> bool: return controls.seat_of(pad) < 0)


# The devices nobody plays with yet, each followed by the button that joins. A browser doesn't report a
# gamepad until someone presses a button on it, so that one is always here.
static func _ways(controls: Controls) -> Array[String]:
	var ways: Array[String] = [Icon.PAD, "A"]
	if controls.seat_of(Controls.WASD) < 0:
		ways = [Icon.KEYS, Bindings.key_name(KEY_F), Icon.PAD, "A"]
	return ways


# How wide those are in a row.
static func _span(ways: Array[String]) -> float:
	var wide := -BETWEEN
	for i: int in range(0, ways.size(), 2):
		var one: Array[String] = [ways[i + 1]]
		wide += Type.width(ways[i], DEVICE) + 7.0 + Menu.span(one, Menu.PROMPT) + BETWEEN
	return wide


# "at" is the left end of the row.
static func _devices(on: Hud, ways: Array[String], at: Vector2, tint: Color) -> void:
	for i: int in range(0, ways.size(), 2):
		var one: Array[String] = [ways[i + 1]]
		var wide := Menu.span(one, Menu.PROMPT)
		Type.draw(on, ways[i], at - Vector2(0, DEVICE * 0.5), DEVICE, tint, Type.LEFT)
		at.x += Type.width(ways[i], DEVICE) + 7.0 + wide
		Menu.keys(on, one, at - Vector2(wide * 0.5, 0), Menu.PROMPT)
		at.x += BETWEEN


static func _button(on: Hud, chip: Chip, near: bool) -> void:
	var joins := chip.key == KEY_F
	var lit := joins and _waiting(on.controls)
	var ring := Pen.slab(chip.box)
	if lit:
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * Menu.warmth(on.time, on.options.still)), 16)
	Pen.fill(on, ring, [Look.CLOUD if lit else Color(Look.INK, 0.92)])
	if near:
		Pen.frame(on, ring, Look.GLOW if lit else Look.HOT, 2.0)
	var tint := Look.INK if lit else Look.PAPER
	var size := Menu.PROMPT if joins else WORDS
	var inset := 14.0 if joins else 11.0
	var middle := chip.box.get_center().y
	Type.draw(on, chip.label, Vector2(chip.box.position.x + inset, middle - size * 0.5), size, tint, Type.LEFT)
	if joins:
		_devices(on, chip.caps, Vector2(chip.box.end.x - inset - _span(chip.caps), middle), tint)
	else:
		Menu.keys(on, chip.caps, Vector2(chip.box.end.x - inset - Menu.span(chip.caps) * 0.5, middle))
