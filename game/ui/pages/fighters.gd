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
const Letters = preload("res://game/ui/letters.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rules = preload("res://game/rules.gd")
const Seats = preload("res://game/ui/seats.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://game/view/stage.gd")
const Type = preload("res://game/ui/type.gd")

# The button that changes the game, under the title.
const MODE := Rect2(428, 72, 424, 36)
# What a click on a place may hit, from its middle.
const REACH := Rect2(-140, 160, 280, 314)
# Where each fighter's mark clears their head, from the top of their stone. None goes higher than TOP, or it
# would touch the game's button.
const HEADS: Array[Vector2] = [Vector2(38, -267), Vector2(0, -312), Vector2(0, -307), Vector2(0, -297)]
const TOP := 136.0
# A bro's mark is over the middle of them, with this much air between it and their hair.
const CLEAR := 4.0
# On that mark, for a computer player and for a person: how big what they play with is, and half the height of
# their stone.
const PLAYS: Array[float] = [20.0, 27.0]
const STONES: Array[float] = [21.0, 26.0]
# The button that brings a computer player to an open place, or takes one away: how big what it says and its keys are,
# and how far beside the mark it is.
const CHANGE := 24.0
const CHANGE_KEY := 20.0
const BESIDE := 3.0
# The plus on an open place: how far over the stone, and half its size on the next one and on the others.
const PLUS := 122.0
const NEXT_PLUS := 46.0
const OPEN_PLUS := 30.0
# The sign below the place that is next: its upper edge, how tall it is, what its ends keep clear of with the arrows
# there and without them, and how big its words are for joining and for taking over.
const JOIN := 482.0
const JOIN_TALL := 50.0
const ENDS := Vector2(84, 1196)
const EDGES := Vector2(20, 1260)
const CALL := 26.0
const TAKE := 20.0
# On that sign: half the height of the seat's number, how big a gamepad and the buttons are, how far apart
# they stand, and what is left at both ends.
const NUMBER := 20.0
const DEVICE := 30.0
const PRESS := 22.0
const BETWEEN := 11.0
const HEM := 12.0
# The arrows are below everyone's feet, and over the switch.
const SIDES := 484.0
# That row.
const LIP := 486.0
# The switch for four: two teams, with the moon and the sun beside it, or everyone for themselves. How big that is
# written, how tall those signs are and how far beside it, where the switch and its halves are, and how long it takes to
# settle once it's there.
const SIDES_SAY: Array[String] = ["2V2", "FREE-FOR-ALL"]
const SIDES_SIZE := 24.0
const CREST := 31.0
const CRESTS := 10.0
const SWITCH := Rect2(822, 570, 434, 70)
const HALVES: Array[Rect2] = [Rect2(828, 575, 186, 60), Rect2(1000, 575, 250, 60)]
const POPS := 0.3
# What flips it is on a tab that hangs from where the halves meet: how far down that goes, the air around what's on it, and
# how big a gamepad's cross, a key and the two arrows are there.
const TAB := 713.0
const TAB_AIR := Vector2(20, 9)
const LEVER := 30.0
const LETTER := 26.0
const SWAPS := 26.0
# While everyone fights alone, the moon and the sun are only this much lighter than the switch they are on.
const DIMMED := 0.55
# The switch for how good the computer players are, on the other side: where it and its three faces are, and how big one is.
# Its dark edge reaches up to here, for whom that is and the name of the one that's on.
const LEVEL := Rect2(20, 570, 250, 70)
const FACES := Rect2(26, 575, 238, 60)
const FACE := 40.0
const NAMED := 544.0
const WHOM := "CPUS"
const NAME := 18.0
const NAME_APART := 11.0
# Their colors when they are on, from cool to hot. None of them is a player's.
const TEMPERS: Array[Color] = [Look.SKY_LOW, Look.ORANGE, Look.GLOW]
# Who plays a fighter that the computer only keeps for a gamepad nobody has touched yet. No device has this number.
const KEPT := -5
# At the very bottom, the gamepads we know about: the middle of that row and how tall it is, how big a gamepad, its player's
# stone and the words are, how far apart they stand, and how strongly one shows before anybody has touched it.
const PADS := 702.0
const PADS_TALL := 25.0
const PAD_SIZE := 21.0
const PAD_STONE := 9.0
const PAD_WORDS := 13.0
const PAD_APART := 15.0
const ASLEEP := 0.5

# How good the computer players are, or -1 where that makes no difference. The interface sets it.
static var level := -1


# How many have to fight in a mode.
static func needed(mode: Series.Mode, gold_for_two: bool) -> int:
	return 3 if mode == Series.Mode.PAY and not gold_for_two else 2


# The open seats that going on fills with computer players: the last ones, so people can join from the
# left. They stand there like everyone else, so they stay where they are while people look around.
static func stand_ins(controls: Controls, least: int) -> Array[int]:
	var found: Array[int] = []
	var missing := least - controls.lineup().size()
	# With nobody in, whoever goes on takes a seat first.
	if controls.deserted():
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
	return controls.seat_for(KEPT, range(4).map(func(offset: int) -> int: return (controls.cursor + offset) % 4))


# Whether a computer player fights here, so that how good they are matters. One that only keeps a seat for a gamepad doesn't
# count.
static func leveled(controls: Controls, least: int) -> bool:
	if not Bindings.swords:
		return false
	return not stand_ins(controls, least).is_empty() \
		or range(4).any(func(id: int) -> bool: return _who(controls, id) == Controls.CPU)


# Where a face is on that switch. Everything leans, so the parts overlap a little.
static func _part(i: float) -> Rect2:
	var lean := FACES.size.y * Pen.LEAN
	var step := (FACES.size.x - lean) / 3.0
	return Rect2(FACES.position.x + i * step, FACES.position.y, step + lean, FACES.size.y)


# The dark behind them, with room for the words on top. It leans like everything else, so it gets wider, too.
static func _back() -> Rect2:
	var rise := LEVEL.position.y - NAMED
	return LEVEL.grow_individual(0, rise, rise * Pen.LEAN, 0)


# Which face is at a point, or -1.
static func level_at(point: Vector2) -> int:
	if not LEVEL.has_point(point):
		return -1
	var step := _part(1).position.x - _part(0).position.x
	return clampi(floori((point.x - _part(0).get_center().x) / step + 0.5), 0, 2)


# Whether a computer player stands where the next one joins.
static func takes_over(controls: Controls, least: int) -> bool:
	var next := newcomer(controls)
	return next >= 0 and (_who(controls, next) == Controls.CPU or next in stand_ins(controls, least))


# Who plays there: a device, the computer, or the computer until somebody touches the gamepad it keeps the seat for.
static func _who(controls: Controls, id: int) -> int:
	return KEPT if controls.kept_for(id) != Controls.EMPTY else controls.seats[id].source


# The seat at each place, from left to right: people and whoever still has to touch their gamepad, then computer players,
# then the open ones. In two against two, the teams stand together.
static func order(controls: Controls, least: int) -> Array[int]:
	var row: Array[int] = []
	if controls.pairs():
		row.assign(Controls.TEAM_ORDER)
		return row
	for id: int in 4:
		if _who(controls, id) not in [Controls.CPU, Controls.EMPTY]:
			row.append(id)
	var extra := stand_ins(controls, least)
	# Backwards, so whoever is added lands on the place their button was at.
	for id: int in [3, 2, 1, 0]:
		if controls.seats[id].source == Controls.CPU and id not in row or id in extra:
			row.append(id)
	for id: int in 4:
		if id not in row:
			row.append(id)
	return row


# The small buttons at the seats: people leave with theirs, and the place that is next gets a computer player or loses
# the one it has. Where a seat is kept for a gamepad, it says what to do with that.
static func chips(controls: Controls, least: int) -> Array[Seats.Chip]:
	var made: Array[Seats.Chip] = []
	var row := order(controls, least)
	for slot: int in 4:
		var id := row[slot]
		var x := Lineup.across(slot, controls.pairs())
		var source := _who(controls, id)
		var change := robot(controls, least) if id == newcomer(controls) else ""
		if _person(source):
			made.append(Seats.leave(id, slot, Vector2(x, LIP), source))
		elif change:
			var label := Icon.LESS if change == "-" else Icon.MORE + " " + _plays(source)
			var chip := Seats.chip(id, slot, Vector2.ZERO, KEY_C, label, CHANGE, Menu.presses(KEY_C, "RB"), CHANGE_KEY)
			var at := _over(id, x, Lineup.LIFTED)
			chip.box.position = at - chip.box.size * 0.5
			if change == "-":
				chip.box.position.x = _tag(id, at - _beside(chip), source).end.x + BESIDE
			made.append(chip)
		elif source == KEPT and id != newcomer(controls):
			var nothing: Array[Menu.Cap] = []
			made.append(Seats.chip(id, slot, Vector2(x, LIP), KEY_NONE, Icon.PAD + " ANY BUTTON", Seats.WORD, nothing))
	return made


# How far a mark steps aside for the button next to it, so that both together are over the head.
static func _beside(chip: Seats.Chip) -> Vector2:
	return Vector2((chip.box.size.x + BESIDE) * 0.5, 0)


# What the robot's button does on the place that is next: "+", "-", or nothing. Where a computer player fills in
# because somebody has to, one more or less makes no difference.
static func robot(controls: Controls, least: int) -> String:
	var next := newcomer(controls)
	if next < 0 or next in stand_ins(controls, least):
		return ""
	if controls.seats[next].source == Controls.EMPTY:
		return "+"
	return "" if controls.humans() and controls.lineup().size() <= least else "-"


# Whether there's a place to choose. One that is left is nothing to choose from.
static func _chooses(controls: Controls) -> bool:
	return controls.humans().size() < 3


# The middle of what is over someone's head. "x" is where they stand, and "top" the pixel row they stand on.
static func _over(id: int, x: float, top: float) -> Vector2:
	var grown := Lineup.stature() / Lineup.TALL
	if Lineup.heads.has(id):
		return Vector2(x, maxf(TOP, top - Lineup.heads[id] * grown - CLEAR - STONES[1]))
	return Vector2(x + HEADS[id].x, maxf(TOP, top + HEADS[id].y * grown))


# The middle of the mark at one of the places. It goes along when the stone slides and whoever is on it leaps, and it steps
# aside for a button.
static func _place(lineup: Lineup, slot: int, small: Array[Seats.Chip]) -> Vector2:
	var id: int = lineup.order[slot]
	var stone := lineup.stones[slot]
	var at := _over(id, Canyon.ORIGIN.x + stone.position.x * Stage.UNIT, Canyon.ORIGIN.y - stone.top().y * Stage.UNIT)
	for chip: Seats.Chip in small:
		if chip.id == id and chip.key == KEY_C:
			at -= _beside(chip)
	var short := lineup.cast.short(id) * Stage.UNIT
	return Vector2(at.x + short.x, maxf(TOP, at.y - short.y))


# The page's buttons, by the key that presses each.
static func buttons(controls: Controls, least: int) -> Dictionary:
	var found := {
		KEY_ENTER: Menu.MAIN, KEY_ESCAPE: Menu.BACK, KEY_TAB: MODE, KEY_O: Menu.GEAR, KEY_H: Menu.HELP,
		KEY_M: Menu.SOUND, KEY_F11: Menu.FULL, KEY_T: SWITCH.expand(Vector2(SWITCH.position.x, TAB)) if controls.lineup().size() == 4 else Menu.OTHER,
	}
	if leveled(controls, least):
		found[KEY_V] = _back().expand(Vector2(LEVEL.position.x, TAB))
	if _chooses(controls):
		found[KEY_A] = Rect2(12, SIDES - 26, 56, 76)
		found[KEY_D] = Rect2(1212, SIDES - 26, 56, 76)
	for chip: Seats.Chip in chips(controls, least):
		if chip.key not in [KEY_G, KEY_NONE]:
			found[chip.key] = chip.box
	var next := newcomer(controls)
	if next >= 0:
		found[KEY_F] = _sign(controls, next, order(controls, least).find(next), takes_over(controls, least))
	return found


# Which place is at a point, or -1.
static func pick(point: Vector2, teams: bool) -> int:
	for slot: int in 4:
		if Rect2(REACH.position + Vector2(Lineup.across(slot, teams), 0), REACH.size).has_point(point):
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
	_game(on, over == KEY_TAB)
	var small := chips(controls, least)
	for slot: int in lineup.stones.size():
		if lineup.stones[slot].risen < 0.6:
			continue
		var id: int = lineup.order[slot]
		var x := Canyon.ORIGIN.x + lineup.stones[slot].position.x * Stage.UNIT
		var top := Canyon.ORIGIN.y - lineup.stones[slot].top().y * Stage.UNIT
		var next := id == newcomer(controls)
		if not (lineup.filled | lineup.coming) & (1 << id):
			var near := (over == KEY_NONE and pick(controls.pointer, controls.pairs()) == slot) or (next and over == KEY_F)
			_plus(on, Vector2(x, top - PLUS), NEXT_PLUS * (0.93 + 0.07 * warm) if next else OPEN_PLUS, near)
		else:
			_mark(on, id, _place(lineup, slot, small), _who(controls, id), lineup.since)
		if next:
			_invite(on, id, table[KEY_F], takes_over(controls, least), over == KEY_F, warm)
	for chip: Seats.Chip in small:
		if lineup.stones.size() > chip.slot and lineup.stones[chip.slot].risen >= 0.6:
			var asks := chip.key == KEY_NONE
			Seats.draw(on, chip, not asks and chip.box.has_point(controls.pointer), asks, warm)
	if table.has(KEY_A):
		Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
		Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	# Only one thing glows at a time: this one waits until everybody who could join has.
	Menu.plate(on, "NEXT " + Icon.PLAY, Menu.MAIN, 42, not controls.lineup().is_empty(), over == KEY_ENTER, 0.0 if Seats.waiting(controls) else warm)
	Menu.caps(on, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.MAIN_KEY)
	_sides(on, lineup, over == KEY_T)
	_levels(on, lineup, over == KEY_V)
	_pads(on)
	Menu.common(on, over)
	Menu.back(on, over, "BACK")
	if on.notice:
		Menu.note(on, on.notice, 529)


# Who fights whom. Fewer than four get a button that makes them two against two. With the fourth comes a switch, a bit too
# big at first, so everyone looks. The light on it slides to what is on. It doesn't glow, because that says what to press
# next.
static func _sides(on: Hud, lineup: Lineup, near: bool) -> void:
	if on.controls.lineup().size() < 4:
		Menu.plate(on, Icon.TEAMS + " 2V2", Menu.OTHER, 30, false, near)
		Menu.caps(on, KEY_T, Icon.UP, Vector2(Menu.OTHER.get_center().x, Menu.CAPS), Menu.PROMPT)
		return
	var grown := 1.0 + 0.16 * pow(maxf(0.0, 1.0 - lineup.full / POPS), 2.0)
	on.draw_set_transform(SWITCH.get_center() * (1.0 - grown), 0.0, Vector2.ONE * grown)
	_tab(on, KEY_T, Icon.UP, (HALVES[0].end.x + HALVES[1].position.x) * 0.5, 1.0 - absf(lineup.choice * 2.0 - 1.0))
	var ring := Pen.slab(SWITCH)
	if near:
		Pen.glow(on, ring, Color(Look.HALO, 0.7), 18)
	Pen.fill(on, ring, [Look.INK], 4.0)
	Pen.fill(on, ring, [Look.COBALT])
	var from := HALVES[0]
	var to := HALVES[1]
	Pen.fill(on, Pen.slab(Rect2(from.position.lerp(to.position, lineup.choice), from.size.lerp(to.size, lineup.choice))), [Look.CLOUD])
	for i: int in 2:
		var lit := Menu.turned(lineup.choice if i else 1.0 - lineup.choice)
		Type.draw(on, SIDES_SAY[i], HALVES[i].get_center() - Vector2(0, SIDES_SIZE * 0.5), SIDES_SIZE, Look.INK if lit else Look.PAPER, Type.MID)
	for team: int in 2:
		var aside := (Type.width(SIDES_SAY[0], SIDES_SIZE) + CREST) * 0.5 + CRESTS
		_crest(on, team, HALVES[0].get_center() + Vector2(aside if team else -aside, 0), lineup.choice)
	on.draw_set_transform(Vector2.ZERO)


# How good the computer players are: three faces from cool to hot, the light on the one that's on, and its name on top. One
# press goes on to the next. It counts for all of them, and that's written there, too.
static func _levels(on: Hud, lineup: Lineup, near: bool) -> void:
	if lineup.level < 0:
		return
	var whole := _about(LEVEL.get_center(), 1.0 + 0.16 * pow(maxf(0.0, 1.0 - lineup.graded / POPS), 2.0))
	on.draw_set_transform_matrix(whole)
	var news := maxf(0.0, 1.0 - lineup.since / POPS)
	_tab(on, KEY_V, "RT", LEVEL.get_center().x, news)
	var back := Pen.slab(_back())
	if near:
		Pen.glow(on, back, Color(Look.HALO, 0.7), 18)
	Pen.fill(on, back, [Look.INK], 4.0)
	Pen.fill(on, Pen.slab(LEVEL), [Look.COBALT])
	Pen.fill(on, Pen.slab(_part(lineup.light)), [Look.CLOUD])
	var word: String = Rules.SKILL_NAMES[lineup.level]
	var whom := Type.width(WHOM, NAME) + NAME_APART
	var row := (NAMED - 4.0 + LEVEL.position.y) * 0.5
	var from := LEVEL.get_center().x + (LEVEL.get_center().y - row) * Pen.LEAN - (whom + Type.width(word, NAME)) * 0.5
	Type.draw(on, WHOM, Vector2(from, row - NAME * 0.5), NAME, Look.PAPER)
	Type.draw(on, word, Vector2(from + whom, row - NAME * 0.5), NAME, TEMPERS[lineup.level])
	for i: int in 3:
		var lit := Menu.turned(1.0 - absf(lineup.light - i))
		var at := _part(i).get_center()
		on.draw_set_transform_matrix(whole * _about(at, 1.0 + 0.25 * news * news if lit else 1.0))
		_face(on, i, at, TEMPERS[i] if lit else Look.CLOUD_SHADE)
	on.draw_set_transform(Vector2.ZERO)


# One of those faces. What is cut out of it stays dark, on the light as well as beside it.
static func _face(on: Hud, which: int, at: Vector2, tint: Color) -> void:
	var icon: String = Icon.SKILLS[which]
	var corner := at - Vector2.ONE * FACE * 0.5
	for piece: Letters.Piece in Letters.glyph(icon).pieces:
		var ring := PackedVector2Array()
		for spot: Vector2 in piece.rings[0]:
			ring.append(corner + spot * FACE / 100.0)
		Pen.fill(on, ring, [Look.INK], 2.5)
	Type.draw(on, icon, corner, FACE, tint)


# Grows what is drawn next around a point.
static func _about(at: Vector2, size: float) -> Transform2D:
	return Transform2D(0.0, Vector2.ONE * size, 0.0, at * (1.0 - size))


# What flips a switch, on a tab of its own, so nobody has to look for it. "heat" is how brightly it's lit, because
# somebody just did.
static func _tab(on: Hud, key: Key, button: String, middle: float, heat: float) -> void:
	var row := Menu.presses(key, button)
	var wide := Type.width(Icon.SWAP, SWAPS)
	var tall := 0.0
	for cap: Menu.Cap in row:
		var room := Menu.cap_width(cap, LEVER if cap.pad else LETTER)
		wide += room + Menu.APART
		tall = maxf(tall, room)
	var top := SWITCH.end.y
	var low := minf(TAB, top + tall + TAB_AIR.y * 2.0)
	Pen.fill(on, Pen.slab(Rect2(middle - wide * 0.5 - TAB_AIR.x, top - 4.0, wide + TAB_AIR.x * 2.0, low - top + 4.0)), [Look.INK])
	var at := Vector2(middle - wide * 0.5, (top + low) * 0.5 + 2.0)
	for cap: Menu.Cap in row:
		var size := LEVER if cap.pad else LETTER
		var half := Menu.cap_width(cap, size) * 0.5
		cap.heat = heat
		Menu.cap(on, cap, at + Vector2(half, 0), size)
		at.x += half * 2.0 + Menu.APART
	Type.draw(on, Icon.SWAP, at - Vector2(0, SWAPS * 0.5), SWAPS, Look.PAPER)


# The sign of a team, the same as behind the team itself. "at" is its middle, and "alone" is how far it has lost its color.
static func _crest(on: Hud, team: int, at: Vector2, alone: float) -> void:
	var glyph := Lineup.crest(team)
	var ring := PackedVector2Array()
	var tints := PackedColorArray()
	var quiet := Look.COBALT.lerp(Look.CLOUD_SHADE, DIMMED)
	for corner: Vector2 in glyph.pieces[0].rings[0]:
		ring.append(at + (corner - Vector2(glyph.width, 100.0) * 0.5) * CREST / 100.0)
		tints.append(Color(Look.TEAM[team][0]).lerp(Look.TEAM[team][1], corner.y / 100.0).lerp(quiet, alone))
	Pen.fill(on, ring, [Look.INK], 3.0)
	Pen.fill(on, ring, tints)


# What will be played, and the keys that change it. This was chosen on the page before, so it stays quiet, like the
# ways out.
static func _game(on: Hud, near: bool) -> void:
	var ring := Pen.slab(MODE)
	Pen.fill(on, ring, [Color(Look.INK, 0.75)])
	if near:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var label := Icon.mode(on.mode, on.options.swords) + " " + on.options.mode_name(on.mode)
	var keys := Menu.presses(KEY_TAB, "Y")
	var room := Menu.span(keys, Menu.PROMPT)
	var at := MODE.get_center() - Vector2((Type.width(label, 17) + 14.0 + room) * 0.5, 0)
	at.x += Type.draw(on, label, at - Vector2(0, 8.5), 17, Look.PAPER) + 14.0
	Menu.keys(on, keys, at + Vector2(room * 0.5, 0), Menu.PROMPT)


# Who fights here, over their head: their number and what they play with, on a light plate, or that a computer does, on
# a smaller dark one. Those of all computer players grow for a moment once somebody has changed how good they are, "since"
# seconds ago, so it's clear who that is for.
static func _mark(on: Hud, id: int, at: Vector2, source: int, since: float) -> void:
	var person := _person(source)
	if source in [Controls.CPU, Controls.EMPTY]:
		on.draw_set_transform_matrix(_about(at, 1.0 + 0.2 * pow(maxf(0.0, 1.0 - since / POPS), 2.0)))
	var size := PLAYS[int(person)]
	var tag := _tag(id, at, source)
	var ring := Pen.slab(tag.grow_side(SIDE_LEFT, -STONES[int(person)] * Badge.ROOM[id] - 2.0))
	if person:
		Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.PAPER if person else Color(Look.INK, 0.9)])
	Type.draw(on, _plays(source), Vector2(tag.end.x - 12.0 - Type.width(_plays(source), size) * 0.5, at.y - size * 0.5), size, Look.INK if person else Look.PAPER, Type.MID)
	Badge.draw(on, id, Vector2(tag.position.x + STONES[int(person)] * Badge.ROOM[id], at.y), STONES[int(person)])
	on.draw_set_transform(Vector2.ZERO)


# How much room that takes.
static func _tag(id: int, at: Vector2, source: int) -> Rect2:
	var person := _person(source)
	var size := PLAYS[int(person)]
	var stone: float = STONES[int(person)] * Badge.ROOM[id] + 2.0
	var plate := Type.width(_plays(source), size) + 44.0
	return Rect2(at.x - plate * 0.5 + 12.0 - stone, at.y - size * 0.5 - 6.0, stone + plate, size + 12.0)


static func _person(source: int) -> bool:
	return source not in [Controls.CPU, Controls.EMPTY, KEPT]


static func _plays(source: int) -> String:
	if source in [Controls.CPU, Controls.EMPTY]:
		var face: String = Icon.CPU if level < 0 else Icon.SKILLS[level]
		return face + " CPU"
	return Icon.KEYS if source == Controls.WASD else Icon.PAD


# The gamepads we know about, each with the stone of its player. Nobody has touched the pale ones. A browser hides a gamepad
# until somebody presses a button on it, so this says what to do about one that's missing.
static func _pads(on: Hud) -> void:
	var controls := on.controls
	var words := "MISSING ONE? PRESS ANY BUTTON ON IT" if controls.pads else "GAMEPAD? PRESS ANY BUTTON ON IT"
	if controls.pads.size() >= 4:
		words = ""
	var wide := Type.width(words, PAD_WORDS) if words else -PAD_APART
	var pad := Type.width(Icon.PAD, PAD_SIZE)
	for device: int in controls.pads:
		var id := _player(controls, device)
		wide += pad + PAD_APART + (Badge.ROOM[id] * PAD_STONE * 2.0 + 2.0 if id >= 0 else 0.0)
	var at := Vector2(640.0 - wide * 0.5, PADS)
	Pen.fill(on, Pen.slab(Rect2(at.x - 16.0, PADS - PADS_TALL * 0.5, wide + 32.0, PADS_TALL)), [Color(Look.INK, 0.75)])
	for device: int in controls.pads:
		var id := _player(controls, device)
		var seen := 1.0 if controls.seat_of(device) >= 0 or controls.is_awake(device) else ASLEEP
		var tint: Color = Look.CREW[id][0] if id >= 0 else Look.PAPER
		at.x += Type.draw(on, Icon.PAD, at - Vector2(0, PAD_SIZE * 0.5), PAD_SIZE, Color(tint, seen))
		if id >= 0:
			var room: float = Badge.ROOM[id] * PAD_STONE
			Badge.draw(on, id, at + Vector2(room + 2.0, 0), PAD_STONE, seen)
			at.x += room * 2.0 + 2.0
		at.x += PAD_APART
	if words:
		Type.draw(on, words, at - Vector2(0, PAD_WORDS * 0.5), PAD_WORDS, Look.PAPER)


# Whose gamepad that is, or whose it will be. -1 is nobody.
static func _player(controls: Controls, device: int) -> int:
	return maxi(controls.seat_of(device), controls.awaits(device))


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
static func _sign(controls: Controls, id: int, slot: int, over: bool) -> Rect2:
	var wide: float = HEM * 2.0 + Type.width(_call(over), TAKE if over else CALL) + BETWEEN + NUMBER * Badge.ROOM[id] * 2.0
	for part: Variant in _ways(controls):
		wide += BETWEEN + (Type.width(part, DEVICE) - 5.0 if part is String else Menu.cap_width(part, PRESS))
	var ends := ENDS if _chooses(controls) else EDGES
	return Rect2(clampf(Lineup.across(slot, controls.pairs()) - wide * 0.5, ends.x, ends.y - wide), JOIN, wide, JOIN_TALL)


# Somebody new either joins or gets the fighter of a computer player.
static func _call(over: bool) -> String:
	return "TAKE OVER" if over else "JOIN"


# The sign on the place that is next: what to press, and who you will be. It glows while somebody could.
static func _invite(on: Hud, id: int, box: Rect2, over: bool, near: bool, warm: float) -> void:
	var ring := Pen.slab(box.grow(4) if near else box, 0.1)
	if Seats.waiting(on.controls):
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * warm), 26)
	Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.CLOUD.lerp(Look.HOT, 0.75) if near else Look.CLOUD])
	var at := Vector2(box.position.x + HEM, box.get_center().y)
	for part: Variant in _ways(on.controls):
		if part is String:
			at.x += Type.draw(on, part, at - Vector2(0, DEVICE * 0.5), DEVICE, Look.INK) - 5.0 + BETWEEN
		else:
			var cap := Menu.cap_width(part, PRESS)
			Menu.cap(on, part, at + Vector2(cap * 0.5, 0), PRESS)
			at.x += cap + BETWEEN
	var size := TAKE if over else CALL
	at.x += Type.draw(on, _call(over), at - Vector2(0, size * 0.5), size, Look.INK) + BETWEEN
	Badge.draw(on, id, at + Vector2(NUMBER * Badge.ROOM[id], 0), NUMBER)


# What joins, from left to right: the key while nobody plays with the keyboard, and a gamepad's button. A
# browser doesn't report a gamepad until someone presses a button on it, so that one is always here.
static func _ways(controls: Controls) -> Array:
	var ways := [Icon.PAD, Menu.Cap.new("A", true)]
	if controls.seat_of(Controls.WASD) < 0:
		ways.push_front(Menu.Cap.new(Bindings.key_name(KEY_F)))
	return ways
