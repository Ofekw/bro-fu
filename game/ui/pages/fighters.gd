extends RefCounted
## What lies flat over the line-up: who holds each seat, how to take it or give it up, and the page's
## buttons. What concerns one seat is at that seat, and what concerns everyone is at the bottom.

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


# One of a seat's own buttons.
class Chip extends RefCounted:
	var key: Key
	var label: String
	var caps: Array[String]
	var box: Rect2


# The buttons of the seat at a place. Every player can leave with their own button. The others
# work on the chosen seat.
static func chips(controls: Controls, slot: int) -> Array[Chip]:
	var made: Array[Chip] = []
	var id: int = controls.card_order()[slot]
	var source := controls.seats[id].source
	if source not in [Controls.CPU, Controls.EMPTY]:
		var own: Array[String] = [Bindings.key_name(KEY_G) if source == Controls.WASD else "B"]
		made.append(_chip(KEY_G, "LEAVE", own))
	elif controls.cursor == id:
		if source == Controls.CPU:
			var takes: Array[String] = ["A"]
			if controls.seat_of(Controls.WASD) < 0:
				takes.push_front(Bindings.key_name(KEY_F))
			made.append(_chip(KEY_F, "TAKE", takes))
		made.append(_chip(KEY_C, "- CPU" if source == Controls.CPU else "+ CPU", Menu.presses(KEY_C, "RB")))
	var wide := -GAP
	for chip: Chip in made:
		wide += chip.box.size.x + GAP
	var x := Lineup.PLACES[slot] - wide * 0.5
	for chip: Chip in made:
		chip.box.position.x = x
		x += chip.box.size.x + GAP
	return made


static func _chip(key: Key, label: String, caps: Array[String]) -> Chip:
	var made := Chip.new()
	made.key = key
	made.label = label
	made.caps = caps
	made.box = Rect2(0, LIP, Type.width(label, WORDS) + Menu.span(caps) + 32.0, CHIP)
	return made


# Whether the team button does anything.
static func mixes(controls: Controls) -> bool:
	return controls.lineup().size() < 4 or controls.humans().size() >= 2


# The page's buttons, by the key that presses each.
static func buttons(controls: Controls) -> Dictionary:
	var found := {
		KEY_ENTER: Menu.MAIN, KEY_ESCAPE: Menu.BACK, KEY_TAB: MODE, KEY_O: Menu.GEAR, KEY_H: Menu.HELP,
		KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
		KEY_A: Rect2(12, SIDES - 26, 56, 76), KEY_D: Rect2(1212, SIDES - 26, 56, 76),
	}
	if mixes(controls):
		found[KEY_T] = Menu.OTHER
	for chip: Chip in chips(controls, controls.card_order().find(controls.cursor)):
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
static func leaver(point: Vector2, controls: Controls) -> int:
	for slot: int in 4:
		for chip: Chip in chips(controls, slot):
			if chip.key == KEY_G and chip.box.has_point(point):
				return controls.card_order()[slot]
	return -1


# The seats that going on will fill with computer players, so the page can show them beforehand.
static func stand_ins(controls: Controls, mode: Series.Mode, gold_for_two: bool) -> Array[int]:
	var found: Array[int] = []
	var taken := controls.lineup().size()
	if taken < 2:
		if controls.humans().is_empty():
			return found
		for offset: int in 4:
			var i := (controls.cursor + offset) % 4
			if controls.seats[i].source == Controls.EMPTY:
				found.append(i)
				break
	if mode == Series.Mode.PAY and not gold_for_two and taken + found.size() == 2:
		for i: int in 4:
			if controls.seats[i].source == Controls.EMPTY and i not in found:
				found.append(i)
				break
	return found


static func draw(on: Hud, lineup: Lineup) -> void:
	var controls := on.controls
	var table := buttons(controls)
	var over := Menu.find(table, controls.pointer)
	var warm := Menu.warmth(on.time, on.options.still)
	Menu.title(on, "WHO'S FIGHTING?")
	Menu.plate(on, Icon.MODES[on.mode] + " " + Series.MODE_NAMES[on.mode], MODE, 17, false, over == KEY_TAB)
	var tabs := Menu.presses(KEY_TAB, "Y")
	Menu.keys(on, tabs, Vector2(MODE.end.x + 14.0 + Menu.span(tabs) * 0.5, MODE.get_center().y))
	for slot: int in lineup.stones.size():
		if lineup.stones[slot].risen >= 0.6:
			_place(on, lineup, slot, over)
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
static func _place(on: Hud, lineup: Lineup, slot: int, over: Key) -> void:
	var controls := on.controls
	var id: int = controls.card_order()[slot]
	var seat := controls.seats[id]
	var open := seat.source == Controls.EMPTY
	var at := Vector2(Lineup.PLACES[slot], Canyon.ORIGIN.y - lineup.stones[slot].top().y * Stage.UNIT)
	var near := over == KEY_NONE and pick(controls.pointer) == slot
	var head := (at + HEADS[id]).max(Vector2(0, TOP))
	if not open:
		_mark(on, id, head, _device(seat))
	elif lineup.coming & (1 << id):
		_mark(on, id, head, Icon.CPU + " CPU", 0.8)
	if open and controls.cursor == id:
		_join(on, at, near)
	elif open:
		Type.draw(on, "+", at - Vector2(0, 134), 46, Color(Look.PAPER, 0.95 if near else 0.5), Type.MID)
	for chip: Chip in chips(controls, slot):
		_button(on, chip, chip.box.has_point(controls.pointer))


# What someone plays with.
static func _device(seat: Controls.Seat) -> String:
	match seat.source:
		Controls.WASD: return Icon.KEYS
		Controls.CPU: return Icon.CPU + " CPU"
	return Icon.PAD + (" " + str(seat.pad_number) if seat.pad_number else "")


# A player's number and what they play with, over their head.
static func _mark(on: Hud, id: int, at: Vector2, device: String, seen := 1.0) -> void:
	var wide := Type.width(device, 19) + 40.0
	var left := at.x - wide * 0.5 - 12.0
	Pen.fill(on, Pen.slab(Rect2(left + 24, at.y - 15, wide, 30)), [Color(Look.INK, 0.9 * seen)])
	Type.draw(on, device, Vector2(left + wide * 0.5 + 32, at.y - 9.5), 19, Color(Look.PAPER, seen), Type.MID)
	Badge.draw(on, id, Vector2(left + 22, at.y), 20, seen)


# The open seat that is next, and what to press for it.
static func _join(on: Hud, at: Vector2, near: bool) -> void:
	var controls := on.controls
	var free := controls.seat_of(Controls.WASD) < 0
	var waiting := free or Input.get_connected_joypads().any(func(pad: int) -> bool: return controls.seat_of(pad) < 0)
	Menu.plate(on, "+ JOIN", Rect2(at + JOIN.position, JOIN.size), 25, waiting, near, Menu.warmth(on.time, on.options.still))
	# A browser doesn't report a gamepad until someone presses a button on it, so its button is always here.
	var icons: Array[String] = [Icon.PAD]
	var labels: Array[String] = ["A"]
	if free:
		icons.push_front(Icon.KEYS)
		labels.push_front(Bindings.key_name(KEY_F))
	var wides: Array[float] = []
	var wide := -18.0
	for i: int in icons.size():
		var one: Array[String] = [labels[i]]
		wides.append(Type.width(icons[i], 24) + 7.0 + Menu.span(one, Menu.PROMPT))
		wide += wides[i] + 18.0
	var row := at.y - 30.0
	Pen.fill(on, Pen.slab(Rect2(at.x - wide * 0.5 - 16, row - 18, wide + 32, 36)), [Color(Look.INK, 0.9)])
	var x := at.x - wide * 0.5
	for i: int in icons.size():
		var one: Array[String] = [labels[i]]
		Type.draw(on, icons[i], Vector2(x, row - 12), 24, Look.PAPER, Type.LEFT)
		Menu.keys(on, one, Vector2(x + wides[i] - Menu.span(one, Menu.PROMPT) * 0.5, row), Menu.PROMPT)
		x += wides[i] + 18.0


static func _button(on: Hud, chip: Chip, near: bool) -> void:
	var ring := Pen.slab(chip.box)
	Pen.fill(on, ring, [Color(Look.INK, 0.92)])
	if near:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var middle := chip.box.get_center().y
	Type.draw(on, chip.label, Vector2(chip.box.position.x + 11, middle - WORDS * 0.5), WORDS, Look.PAPER, Type.LEFT)
	Menu.keys(on, chip.caps, Vector2(chip.box.end.x - 11 - Menu.span(chip.caps) * 0.5, middle))
