extends RefCounted
## What lies flat over the line-up: who holds each seat, how to take it or give it up, and the page's
## buttons. What concerns one seat is at that seat, and what concerns everyone is at the bottom. Over each
## head is who controls the fighter, and below their feet what that person can press.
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
const Seats = preload("res://game/ui/seats.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://game/view/stage.gd")
const Type = preload("res://game/ui/type.gd")

# The button that changes the game, under the title.
const MODE := Rect2(465, 72, 350, 34)
# What a click on a place may hit, from its middle.
const REACH := Rect2(-140, 160, 280, 314)
# Where each fighter's mark clears their head, from the top of their stone. None goes higher than TOP, or it
# would touch the game's button.
const HEADS: Array[Vector2] = [Vector2(38, -267), Vector2(0, -312), Vector2(0, -307), Vector2(0, -297)]
const TOP := 136.0
# On that mark, for a computer player and for a person: how big the words are, and half the height of the stone.
# And how far beside it the button is that takes a computer player away.
const WORDS: Array[float] = [18.0, 27.0]
const STONES: Array[float] = [21.0, 26.0]
const BESIDE := 7.0
# The plus on an open place: how far over the stone, and half its size on the next one and on the others.
const PLUS := 122.0
const NEXT_PLUS := 46.0
const OPEN_PLUS := 30.0
# The sign below the place that is next: its upper edge, how tall it is, what its ends keep clear of, and how
# big its words are for joining and for taking over.
const JOIN := 479.0
const JOIN_TALL := 49.0
const ENDS := Vector2(72, 1208)
const CALL := 26.0
const TAKE := 19.0
# On that sign: half the height of the seat's number, how big a gamepad and the buttons are, how far apart
# they stand, and what is left at both ends.
const NUMBER := 20.0
const DEVICE := 28.0
const PRESS := 20.0
const BETWEEN := 12.0
const HEM := 13.0
# The arrows are on the row of the seats' small buttons, clear of everyone's feet.
const SIDES := 528.0
# That row.
const LIP := 490.0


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
static func chips(controls: Controls, least: int) -> Array[Seats.Chip]:
	var made: Array[Seats.Chip] = []
	var row := order(controls, least)
	var extra := stand_ins(controls, least)
	var next := newcomer(controls)
	for slot: int in 4:
		var id := row[slot]
		var source := controls.seats[id].source
		if source not in [Controls.CPU, Controls.EMPTY]:
			made.append(Seats.leave(id, slot, Vector2(Lineup.PLACES[slot], LIP), source))
			continue
		if id != next or id in extra:
			continue
		var at := _over(id, slot, Lineup.LIFTED)
		var label := "+ " + Icon.CPU if source == Controls.EMPTY else "-"
		var chip := Seats.chip(id, slot, at - Vector2(0, Seats.TALL * 0.5), KEY_C, label, Seats.PICTURE, Menu.presses(KEY_C, "RB"))
		if source == Controls.CPU:
			# Without this one there have to be enough left, or it would be back at once.
			if controls.humans() and controls.lineup().size() <= least:
				continue
			var tag := _tag(id, at, source)
			chip.box.position.x = tag.end.x + BESIDE if slot < 2 else tag.position.x - BESIDE - chip.box.size.x
		made.append(chip)
	return made


# The middle of what is over someone's head. "top" is the pixel row they stand on.
static func _over(id: int, slot: int, top: float) -> Vector2:
	return Vector2(Lineup.PLACES[slot] + HEADS[id].x, maxf(TOP, top + HEADS[id].y))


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
		found[KEY_F] = _sign(controls, next, order(controls, least).find(next), takes_over(controls, least))
	for chip: Seats.Chip in chips(controls, least):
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
	for chip: Seats.Chip in chips(controls, least):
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
	var small := chips(controls, least)
	for slot: int in lineup.stones.size():
		if lineup.stones[slot].risen < 0.6:
			continue
		var id: int = lineup.order[slot]
		var top := Canyon.ORIGIN.y - lineup.stones[slot].top().y * Stage.UNIT
		var next := id == newcomer(controls)
		if not (lineup.filled | lineup.coming) & (1 << id):
			var near := (over == KEY_NONE and pick(controls.pointer) == slot) or (next and over == KEY_F)
			_plus(on, Vector2(Lineup.PLACES[slot], top - PLUS), NEXT_PLUS * (0.93 + 0.07 * warm) if next else OPEN_PLUS, near)
		else:
			_mark(on, id, _over(id, slot, top), controls.seats[id].source)
		if next:
			_invite(on, id, table[KEY_F], takes_over(controls, least), over == KEY_F, warm)
	for chip: Seats.Chip in small:
		if lineup.stones.size() > chip.slot and lineup.stones[chip.slot].risen >= 0.6:
			Seats.draw(on, chip, chip.box.has_point(controls.pointer))
	Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
	Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	Menu.plate(on, "NEXT " + Icon.PLAY, Menu.MAIN, 42, not controls.lineup().is_empty(), over == KEY_ENTER, warm)
	Menu.caps(on, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.MAIN_KEY)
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
	var person := _person(source)
	var size := WORDS[int(person)]
	var tag := _tag(id, at, source)
	var ring := Pen.slab(tag.grow_side(SIDE_LEFT, -STONES[int(person)] * Badge.ROOM[id] - 2.0))
	if person:
		Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.PAPER if person else Color(Look.INK, 0.9)])
	Type.draw(on, _plays(source), Vector2(tag.end.x - 12.0 - Type.width(_plays(source), size) * 0.5, at.y - size * 0.5), size, Look.INK if person else Look.PAPER, Type.MID)
	Badge.draw(on, id, Vector2(tag.position.x + STONES[int(person)] * Badge.ROOM[id], at.y), STONES[int(person)], 1.0, "" if person else Icon.CPU)


# How much room that takes.
static func _tag(id: int, at: Vector2, source: int) -> Rect2:
	var person := _person(source)
	var size := WORDS[int(person)]
	var stone: float = STONES[int(person)] * Badge.ROOM[id] + 2.0
	var plate := Type.width(_plays(source), size) + 44.0
	return Rect2(at.x - plate * 0.5 + 12.0 - stone, at.y - size * 0.5 - 6.0, stone + plate, size + 12.0)


static func _person(source: int) -> bool:
	return source not in [Controls.CPU, Controls.EMPTY]


static func _plays(source: int) -> String:
	return "CPU" if not _person(source) else Icon.KEYS if source == Controls.WASD else Icon.PAD


# An open place: somebody can stand here.
static func _plus(on: Hud, at: Vector2, half: float, near: bool) -> void:
	if near:
		half *= 1.12
	var thin := half * 0.3
	var ring := PackedVector2Array()
	for quarter: int in 4:
		for spot: Vector2 in [Vector2(-thin, -thin), Vector2(-thin, -half), Vector2(thin, -half)]:
			ring.append(at + spot.rotated(quarter * PI * 0.5))
	Pen.fill(on, ring, [Look.INK], half * 0.09)
	Pen.fill(on, ring, [Look.HOT if near else Look.PAPER])


# The box of the sign below the place that is next.
static func _sign(controls: Controls, id: int, slot: int, robot: bool) -> Rect2:
	var wide: float = HEM * 2.0 + NUMBER * Badge.ROOM[id] * 2.0 + 10.0 + Type.width(_call(robot), TAKE if robot else CALL)
	for part: Variant in _ways(controls):
		wide += BETWEEN + (Type.width(part, DEVICE) - 5.0 if part is String else Menu.cap_width(part, PRESS))
	return Rect2(clampf(Lineup.PLACES[slot] - wide * 0.5, ENDS.x, ENDS.y - wide), JOIN, wide, JOIN_TALL)


static func _call(robot: bool) -> String:
	return "TAKE OVER" if robot else "JOIN"


# The sign on the place that is next: who you will be, and what to press. It glows while somebody could.
static func _invite(on: Hud, id: int, box: Rect2, robot: bool, near: bool, warm: float) -> void:
	var ring := Pen.slab(box.grow(4) if near else box, 0.1)
	if Seats.waiting(on.controls):
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * warm), 26)
	Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.CLOUD.lerp(Look.HOT, 0.75) if near else Look.CLOUD])
	var half: float = NUMBER * Badge.ROOM[id]
	var at := Vector2(box.position.x + HEM + half, box.get_center().y)
	Badge.draw(on, id, at, NUMBER)
	var size := TAKE if robot else CALL
	at.x += half + 10.0
	at.x += Type.draw(on, _call(robot), at - Vector2(0, size * 0.5), size, Look.INK)
	for part: Variant in _ways(on.controls):
		at.x += BETWEEN
		if part is String:
			at.x += Type.draw(on, part, at - Vector2(0, DEVICE * 0.5), DEVICE, Look.INK) - 5.0
		else:
			var cap := Menu.cap_width(part, PRESS)
			Menu.cap(on, part, at + Vector2(cap * 0.5, 0), PRESS)
			at.x += cap


# What joins, from left to right: the key while nobody plays with the keyboard, and a gamepad's button. A
# browser doesn't report a gamepad until someone presses a button on it, so that one is always here.
static func _ways(controls: Controls) -> Array:
	var ways := [Icon.PAD, Menu.Cap.new("A", true)]
	if controls.seat_of(Controls.WASD) < 0:
		ways.push_front(Menu.Cap.new(Bindings.key_name(KEY_F)))
	return ways
