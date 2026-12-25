extends RefCounted
## What lies flat over the line-up: who holds each seat, how to take it or give it up, and the page's
## buttons. What concerns one seat is at that seat, and what concerns everyone is at the bottom.
##
## Whoever fights stands on the left, side by side, and the place after them says how to join.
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
const REACH := Rect2(-120, 160, 240, 314)
# Where each fighter's mark clears their head, from the top of their stone. None goes higher than TOP, or it
# would touch the game's button.
const HEADS: Array[Vector2] = [Vector2(40, -286), Vector2(0, -334), Vector2(0, -328), Vector2(0, -318)]
const TOP := 128.0
# The sign on the place that is next, from the middle of that place, and how big its words are. Taking over
# needs more room on both sides and smaller words.
const JOIN := Rect2(-108, 386, 216, 96)
const CALL := 24.0
const ROOM := 18.0
const TAKE := 18.0
# On that sign: half the height of the seat's number, how big the devices and their buttons are, and how far
# one device stands from the other.
const NUMBER := 19.0
const DEVICE := 28.0
const PRESS := 20.0
const BETWEEN := 16.0
# The arrows are on the row of the seats' small buttons, clear of everyone's feet.
const SIDES := 528.0
# That row, how tall the small buttons are, and how big a word and a picture on one.
const LIP := 490.0
const CHIP := 35.0
const WORD := 17.0
const PICTURE := 22.0


# A seat's small button.
class Chip extends RefCounted:
	var id: int
	var slot: int
	var key: Key
	var label: String
	var size: float
	var caps: Array[String]
	var box: Rect2


# How many have to fight in a mode.
static func needed(mode: Series.Mode, gold_for_two: bool) -> int:
	return 3 if mode == Series.Mode.PAY and not gold_for_two else 2


# The open seats that going on fills with computer players: the last ones, so people can join from the
# left. They stand there like everyone else, so they stay where they are while people look around.
static func stand_ins(controls: Controls, least: int) -> Array[int]:
	var found: Array[int] = []
	var missing := least - controls.lineup().size()
	# With nobody in, whoever goes on takes a seat first.
	if controls.humans().is_empty() and controls.lineup().size() < 2:
		return found
	for id: int in [3, 2, 1, 0]:
		if found.size() < missing and controls.seats[id].source == Controls.EMPTY:
			found.append(id)
	return found


# The seat that whoever joins next takes: the chosen one, unless a person has it. Then it's the next open one,
# or a computer player's. -1 with four people in.
static func newcomer(controls: Controls) -> int:
	if controls.seats[controls.cursor].source == Controls.CPU:
		return controls.cursor
	for source: int in [Controls.EMPTY, Controls.CPU]:
		for offset: int in 4:
			var id := (controls.cursor + offset) % 4
			if controls.seats[id].source == source:
				return id
	return -1


# Whether a computer player stands where the next one joins.
static func takes_over(controls: Controls, least: int) -> bool:
	var next := newcomer(controls)
	return next >= 0 and (controls.seats[next].source == Controls.CPU or next in stand_ins(controls, least))


# The seat at each place, from left to right: people, then computer players, then the open ones. With four in,
# the two teams stand together.
static func order(controls: Controls, least: int) -> Array[int]:
	var row: Array[int] = []
	if controls.lineup().size() == 4:
		row.assign(Controls.TEAM_ORDER)
		return row
	row = controls.humans()
	var extra := stand_ins(controls, least)
	# Backwards, so whoever is added lands on the place their button was at.
	for id: int in [3, 2, 1, 0]:
		if controls.seats[id].source == Controls.CPU or id in extra:
			row.append(id)
	for id: int in 4:
		if id not in row:
			row.append(id)
	return row


# Everyone's small button: people leave with theirs, and the chosen seat gets a computer player or loses it.
static func chips(controls: Controls, least: int) -> Array[Chip]:
	var made: Array[Chip] = []
	var row := order(controls, least)
	var extra := stand_ins(controls, least)
	var next := newcomer(controls)
	for slot: int in 4:
		var id := row[slot]
		var source := controls.seats[id].source
		if source not in [Controls.CPU, Controls.EMPTY]:
			var own: Array[String] = [Bindings.key_name(KEY_G) if source == Controls.WASD else "B"]
			made.append(_chip(id, slot, KEY_G, "LEAVE", WORD, own))
		elif id != next or id in extra:
			continue
		elif source == Controls.EMPTY:
			made.append(_chip(id, slot, KEY_C, "+ " + Icon.CPU, PICTURE, Menu.presses(KEY_C, "RB")))
		# Without this one there have to be enough left, or it would be back at once.
		elif controls.humans().is_empty() or controls.lineup().size() > least:
			made.append(_chip(id, slot, KEY_C, "- " + Icon.CPU, PICTURE, Menu.presses(KEY_C, "RB")))
	return made


static func _chip(id: int, slot: int, key: Key, label: String, size: float, caps: Array[String]) -> Chip:
	var made := Chip.new()
	made.id = id
	made.slot = slot
	made.key = key
	made.label = label
	made.size = size
	made.caps = caps
	var wide := Type.width(label, size) + Menu.span(caps, Menu.PROMPT) + 34.0
	made.box = Rect2(Lineup.PLACES[slot] - wide * 0.5, LIP, wide, CHIP)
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
	var next := newcomer(controls)
	if next >= 0:
		var box := JOIN.grow_individual(ROOM, 0, ROOM, 0) if takes_over(controls, least) else JOIN
		box.position.x += Lineup.PLACES[order(controls, least).find(next)]
		found[KEY_F] = box
	for chip: Chip in chips(controls, least):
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
	for chip: Chip in chips(controls, least):
		if chip.key == KEY_G and chip.box.has_point(point):
			return chip.id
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
	Menu.keys(on, tabs, Vector2(MODE.end.x + 14.0 + Menu.span(tabs, Menu.PROMPT) * 0.5, MODE.get_center().y), Menu.PROMPT)
	for slot: int in lineup.stones.size():
		if lineup.stones[slot].risen < 0.6:
			continue
		var id: int = lineup.order[slot]
		if (lineup.filled | lineup.coming) & (1 << id):
			var top := Vector2(Lineup.PLACES[slot], Canyon.ORIGIN.y - lineup.stones[slot].top().y * Stage.UNIT)
			_mark(on, id, (top + HEADS[id]).max(Vector2(0, TOP)), controls.seats[id].source)
		if id == newcomer(controls):
			_invite(on, id, table[KEY_F], takes_over(controls, least), over == KEY_F, warm)
		elif over == KEY_NONE and pick(controls.pointer) == slot and controls.seats[id].source == Controls.EMPTY:
			Type.draw(on, "+", Vector2(Lineup.PLACES[slot], 296), 56, Look.PAPER, Type.MID)
	for chip: Chip in chips(controls, least):
		if lineup.stones.size() > chip.slot and lineup.stones[chip.slot].risen >= 0.6:
			_button(on, chip, chip.box.has_point(controls.pointer))
	Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
	Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	Menu.plate(on, "NEXT " + Icon.PLAY, Menu.MAIN, 42, not controls.lineup().is_empty(), over == KEY_ENTER, warm)
	Menu.caps(on, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.PROMPT)
	if table.has(KEY_T):
		Menu.plate(on, Icon.TEAMS + " " + _mix(controls), Menu.OTHER, 18, false, over == KEY_T)
		Menu.caps(on, KEY_T, Icon.UP, Vector2(Menu.OTHER.get_center().x, Menu.CAPS), Menu.PROMPT)
	Menu.common(on, over)
	Menu.back(on, over, "BACK")
	if on.notice:
		Menu.note(on, on.notice, 529)


# What the team button does next.
static func _mix(controls: Controls) -> String:
	var people := controls.humans()
	if controls.lineup().size() < 4:
		return "TEAM UP"
	if people.size() == 2:
		return "SPLIT UP" if people[0] % 2 == people[1] % 2 else "TEAM UP"
	return "MIX TEAMS"


# Who fights here, over their head: a person's number and what they play with on a light plate, or a robot on a
# smaller dark one.
static func _mark(on: Hud, id: int, at: Vector2, source: int) -> void:
	var person := source not in [Controls.CPU, Controls.EMPTY]
	var words := "CPU"
	if person:
		words = Icon.KEYS if source == Controls.WASD else Icon.PAD
	var size := 27.0 if person else 18.0
	var box := Vector2(Type.width(words, size) + 44.0, size + 12.0)
	var left := at.x - box.x * 0.5 - 12.0
	var ring := Pen.slab(Rect2(left + 24, at.y - box.y * 0.5, box.x, box.y))
	if person:
		Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.PAPER if person else Color(Look.INK, 0.9)])
	Type.draw(on, words, Vector2(left + box.x * 0.5 + 34, at.y - size * 0.5), size, Look.INK if person else Look.PAPER, Type.MID)
	Badge.draw(on, id, Vector2(left + 22, at.y), 26.0 if person else 21.0, 1.0, "" if person else Icon.CPU)


# The sign on the place that is next: the number to join as or the computer player to take over from, and what
# to press. It glows while somebody could.
static func _invite(on: Hud, id: int, box: Rect2, robot: bool, near: bool, warm: float) -> void:
	if near:
		box = box.grow(4)
	var ring := Pen.slab(box, 0.1)
	if _waiting(on.controls):
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * warm), 26)
	Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.CLOUD.lerp(Look.HOT, 0.75) if near else Look.CLOUD])
	var middle := box.get_center()
	var half: float = NUMBER * (Badge.ROOM[id] + 0.18)
	var words := "TAKE OVER " + Icon.CPU if robot else "JOIN AS"
	var size := TAKE if robot else CALL
	var at := Vector2(middle.x - Type.width(words, size) * 0.5 - half - 4.5, middle.y - 20)
	at.x += Type.draw(on, words, at - Vector2(0, size * 0.5), size, Look.INK) + 9.0 + half
	Badge.draw(on, id, at, NUMBER)
	var ways := _ways(on.controls)
	var wide := -BETWEEN
	for device: String in ways:
		wide += Type.width(device, DEVICE) + 7.0 + Menu.cap_width(ways[device], PRESS) + BETWEEN
	at = middle + Vector2(-wide * 0.5, 23)
	for device: String in ways:
		at.x += Type.draw(on, device, at - Vector2(0, DEVICE * 0.5), DEVICE, Look.INK) + 7.0
		var cap := Menu.cap_width(ways[device], PRESS)
		Menu.cap(on, ways[device], at + Vector2(cap * 0.5, 0), PRESS)
		at.x += cap + BETWEEN


# Whether someone could join right now.
static func _waiting(controls: Controls) -> bool:
	return controls.seat_of(Controls.WASD) < 0 or Input.get_connected_joypads().any(func(pad: int) -> bool: return controls.seat_of(pad) < 0)


# The devices nobody plays with yet, and the button that joins with each. A browser doesn't report a gamepad
# until someone presses a button on it, so that one is always here.
static func _ways(controls: Controls) -> Dictionary[String, String]:
	var ways: Dictionary[String, String] = {}
	if controls.seat_of(Controls.WASD) < 0:
		ways[Icon.KEYS] = Bindings.key_name(KEY_F)
	ways[Icon.PAD] = "A"
	return ways


static func _button(on: Hud, chip: Chip, near: bool) -> void:
	var ring := Pen.slab(chip.box)
	Pen.fill(on, ring, [Color(Look.INK, 0.92)])
	if near:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var middle := chip.box.get_center().y
	Type.draw(on, chip.label, Vector2(chip.box.position.x + 12.0, middle - chip.size * 0.5), chip.size, Look.PAPER)
	Menu.keys(on, chip.caps, Vector2(chip.box.end.x - 12.0 - Menu.span(chip.caps, Menu.PROMPT) * 0.5, middle), Menu.PROMPT)
