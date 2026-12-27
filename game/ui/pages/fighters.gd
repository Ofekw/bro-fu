extends RefCounted
## What lies flat over the line-up: who holds each seat, how to take it or give it up, and the page's
## buttons. What concerns one seat is at that seat, and what concerns everyone is at the bottom. Over each
## head is who controls the fighter, and below their feet what that person can press.
##
## Whoever fights stands on the left, side by side, and the place after them says how to join.
## "least" is how many have to fight in the chosen mode.
##
## With swords, everybody who's in can be any of the bros. His name is below their feet, between two arrows.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const Controls = preload("res://game/controls.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Hud = preload("res://game/hud.gd")
const Icon = preload("res://game/ui/icons.gd")
const Letters = preload("res://game/ui/letters.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Roster = preload("res://game/view/crew/roster.gd")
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
# how far beside the mark it is, and with swords, how far both lean away from the next person in the same team.
const CHANGE := 24.0
const CHANGE_KEY := 20.0
const BESIDE := 3.0
const LEANS := 10.0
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
# When it would touch a name beside it, it says that in two lines, this big and with this much air between them.
const TIGHT := 17.0
const LEADING := 3.0
# The name of somebody's bro, below their feet: how much room it takes, how big his rank and the rest of his name are and where
# their upper edges are in it, where the arrows are from its ends and how big one is, and how far apart two things in that row are.
# The sign has the same arrows while there are places to choose from, and this much of its ends is for them.
const BILL := Rect2(-117, 482, 234, 45)
const RANK := 12.0
const BRO := 21.0
const LINES := Vector2(4.5, 19.5)
const TURN := 20.0
const TURNS := Vector2(6, 9)
const ASIDE := 4.0
const GRIP := 31.0
# How long a new name takes to slide in, and from how far away.
const RENAMES := 0.22
const SLIDES := 34.0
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


# The sign below the place that is next: where it is, whether arrows at its ends lead to other places, whose place that is, what to
# press, and what it says in how many lines and how big.
class Invite extends RefCounted:
	var box: Rect2
	var turns: bool
	var id: int
	var ways: Array
	var lines: PackedStringArray
	var size: float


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
		var change := robot(controls, least, id)
		var at := _over(id, x, Lineup.LIFTED if id == newcomer(controls) else Lineup.LOWERED)
		if _person(source):
			var chip := Seats.leave(id, slot, Vector2(x, LIP), source)
			if controls.choices > 1:
				_hang(chip, at, source)
			made.append(chip)
		elif change:
			var label := Icon.LESS if change == "-" else Icon.MORE + " " + _plays(source)
			var chip := Seats.chip(id, slot, Vector2.ZERO, KEY_C, label, CHANGE, Menu.presses(KEY_C, "RB"), CHANGE_KEY)
			if change == "-":
				_hang(chip, at, source)
			else:
				chip.box.position = at - chip.box.size * 0.5
			made.append(chip)
		elif source == KEPT and id != newcomer(controls):
			var nothing: Array[Menu.Cap] = []
			made.append(Seats.chip(id, slot, Vector2(x, LIP), KEY_NONE, Icon.PAD + " ANY BUTTON", Seats.WORD, nothing))
	return made


# How far a mark steps aside for the button next to it, so that both together are over the head, or nearly.
static func _beside(chip: Seats.Chip) -> Vector2:
	var away := 0.0
	if chip.key == KEY_C and Bindings.swords:
		away = LEANS if chip.slot % 2 else -LEANS
	return Vector2((chip.box.size.x + BESIDE) * 0.5 - away, 0)


# Puts a button next to the mark over somebody's head. Both together have their middle at a point.
static func _hang(chip: Seats.Chip, at: Vector2, source: int) -> void:
	chip.box.position = Vector2(_tag(chip.id, at - _beside(chip), source).end.x + BESIDE, at.y - chip.box.size.y * 0.5)


# Which computer player the robot's button takes out, or -1 while it brings another one. Once four are in, it takes them out
# from the right, until only as many are left as it takes. Seats that wait for somebody's gamepad come last. One that somebody
# has chosen goes at once.
static func spare(controls: Controls, least: int) -> int:
	if controls.lineup().size() <= least and controls.humans():
		return -1
	var next := newcomer(controls)
	if next >= 0 and controls.seats[next].source == Controls.CPU:
		return next
	if not controls.thins:
		return -1
	var kept := -1
	var row := order(controls, least)
	row.reverse()
	for id: int in row:
		if controls.seats[id].source == Controls.CPU:
			if controls.kept_for(id) == Controls.EMPTY:
				return id
			kept = id if kept < 0 else kept
	return kept


# What the robot's button does to somebody's place: "+", "-", or nothing. Where a computer player fills in because somebody has
# to, one more or less makes no difference.
static func robot(controls: Controls, least: int, id: int) -> String:
	var next := newcomer(controls)
	if controls.choices > 1:
		var out := spare(controls, least)
		if out >= 0:
			return "-" if id == out else ""
	if id != next or next in stand_ins(controls, least):
		return ""
	if controls.seats[next].source == Controls.EMPTY:
		return "+"
	return "" if controls.humans() and controls.lineup().size() <= least else "-"


# Whether there's a place to choose. One that is left is nothing to choose from.
static func _chooses(controls: Controls) -> bool:
	return controls.humans().size() < 3


# Where the name of each person's bro is, by their seat.
static func _bills(controls: Controls, least: int) -> Dictionary[int, Rect2]:
	var found: Dictionary[int, Rect2] = {}
	if controls.choices < 2:
		return found
	var row := order(controls, least)
	for slot: int in 4:
		if _person(_who(controls, row[slot])):
			found[row[slot]] = Rect2(BILL.position + Vector2(Lineup.across(slot, controls.pairs()), 0), BILL.size)
	return found


# Whose bro a click there changes, and which way: 1 for the next one, -1 for the one before, or 0 for nobody's.
static func turner(point: Vector2, controls: Controls, least: int) -> Vector2i:
	var bills := _bills(controls, least)
	for id: int in bills:
		if bills[id].has_point(point):
			return Vector2i(id, 1 if point.x >= bills[id].get_center().x else -1)
	return Vector2i.ZERO


# The middle of what is over someone's head. "x" is where they stand, and "top" the pixel row they stand on.
static func _over(id: int, x: float, top: float) -> Vector2:
	var grown := Lineup.stature() / Lineup.TALL
	var bro := FighterModel.bro_of(id)
	if Lineup.heads.has(bro):
		return Vector2(x, maxf(TOP, top - Lineup.heads[bro] * grown - CLEAR - STONES[1]))
	return Vector2(x + HEADS[id].x, maxf(TOP, top + HEADS[id].y * grown))


# The middle of the mark at one of the places. It goes along when the stone slides and whoever is on it leaps, and it steps
# aside for a button.
static func _place(lineup: Lineup, slot: int, small: Array[Seats.Chip]) -> Vector2:
	var id: int = lineup.order[slot]
	var stone := lineup.stones[slot]
	var at := _over(id, Canyon.ORIGIN.x + stone.position.x * Stage.UNIT, Canyon.ORIGIN.y - stone.top().y * Stage.UNIT)
	for chip: Seats.Chip in small:
		if chip.id == id and chip.box.position.y < LIP:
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
	if _chooses(controls) and controls.choices < 2:
		found[KEY_A] = Rect2(12, SIDES - 26, 56, 76)
		found[KEY_D] = Rect2(1212, SIDES - 26, 56, 76)
	for chip: Seats.Chip in chips(controls, least):
		if chip.key not in [KEY_G, KEY_NONE]:
			found[chip.key] = chip.box
	if newcomer(controls) >= 0:
		var what := _sign(controls, least)
		if what.turns:
			# They are on the sign, so they come first.
			found[KEY_A] = Rect2(what.box.position, Vector2(GRIP, what.box.size.y))
			found[KEY_D] = Rect2(what.box.end.x - GRIP, what.box.position.y, GRIP, what.box.size.y)
		found[KEY_F] = what.box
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
			_invite(on, _sign(controls, least), over, warm)
	for chip: Seats.Chip in small:
		if lineup.stones.size() > chip.slot and lineup.stones[chip.slot].risen >= 0.6:
			var asks := chip.key == KEY_NONE
			Seats.draw(on, chip, not asks and chip.box.has_point(controls.pointer), asks, warm)
	var bills := _bills(controls, least)
	for id: int in bills:
		var slot := lineup.order.find(id)
		if slot >= 0 and lineup.stones[slot].risen >= 0.6:
			_name(on, lineup, id, bills[id])
	if table.has(KEY_A) and controls.choices < 2:
		Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
		Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	# Only one thing glows at a time: this one waits until everybody who could join has.
	Menu.plate(on, "FIGHT!" if Bindings.swords else "NEXT " + Icon.PLAY, Menu.MAIN, 42, not controls.lineup().is_empty(), over == KEY_ENTER, 0.0 if Seats.waiting(controls) else warm)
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


# The sign below the place that is next. Somebody new either joins or gets the fighter of a computer player. Where what's beside it
# leaves too little room, it says the same in two lines, and then without the gamepad.
static func _sign(controls: Controls, least: int) -> Invite:
	var made := Invite.new()
	made.id = newcomer(controls)
	made.turns = _chooses(controls) and controls.choices > 1
	var x := Lineup.across(order(controls, least).find(made.id), controls.pairs())
	var ends := ENDS if _chooses(controls) and not made.turns else EDGES
	var row: Array[Rect2] = []
	row.assign(_bills(controls, least).values())
	if controls.choices > 1:
		for chip: Seats.Chip in chips(controls, least):
			if chip.box.end.y > JOIN:
				row.append(chip.box)
	for box: Rect2 in row:
		if box.get_center().x < x:
			ends.x = maxf(ends.x, box.end.x + ASIDE)
		else:
			ends.y = minf(ends.y, box.position.x - ASIDE)
	var over := takes_over(controls, least)
	var wide := 0.0
	for tight: int in 3:
		made.ways = _ways(controls, tight == 2)
		made.lines = PackedStringArray(["TAKE", "OVER"] if tight else ["TAKE OVER"]) if over else PackedStringArray(["JOIN"])
		made.size = (TIGHT if tight else TAKE) if over else (TAKE if tight else CALL)
		wide = (GRIP if made.turns else HEM) * 2.0 + Menu.widest(made.lines, made.size) + BETWEEN + NUMBER * Badge.ROOM[made.id] * 2.0
		for part: Variant in made.ways:
			wide += BETWEEN + (Type.width(part, DEVICE) - 5.0 if part is String else Menu.cap_width(part, PRESS))
		if wide <= ends.y - ends.x:
			break
	made.box = Rect2(clampf(x - wide * 0.5, ends.x, maxf(ends.x, ends.y - wide)), JOIN, wide, JOIN_TALL)
	return made


# The sign on the place that is next: what to press, and who you will be. It glows while somebody could. "over" is the button the
# pointer is on.
static func _invite(on: Hud, what: Invite, over: Key, warm: float) -> void:
	var near := over == KEY_F
	var box := what.box
	var ring := Pen.slab(box.grow(4) if near else box, 0.1)
	if Seats.waiting(on.controls):
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * warm), 26)
	Pen.fill(on, ring, [Look.INK], 2.5)
	Pen.fill(on, ring, [Look.CLOUD.lerp(Look.HOT, 0.75) if near else Look.CLOUD])
	var at := Vector2(box.position.x + (GRIP if what.turns else HEM), box.get_center().y)
	if what.turns:
		for way: int in [-1, 1]:
			var lit := over == (KEY_D if way > 0 else KEY_A)
			_turn(on, Vector2((box.end.x if way > 0 else box.position.x) - (TURN - TURNS.x) * way, at.y), way, Look.GLOW if lit else Look.COBALT)
	for part: Variant in what.ways:
		if part is String:
			at.x += Type.draw(on, part, at - Vector2(0, DEVICE * 0.5), DEVICE, Look.INK) - 5.0 + BETWEEN
		else:
			var cap := Menu.cap_width(part, PRESS)
			Menu.cap(on, part, at + Vector2(cap * 0.5, 0), PRESS)
			at.x += cap + BETWEEN
	var wide := Menu.widest(what.lines, what.size)
	var step := what.size + LEADING
	for i: int in what.lines.size():
		var top := at.y - what.size * 0.5 + (i - (what.lines.size() - 1) * 0.5) * step
		Type.draw(on, what.lines[i], Vector2(at.x + wide * 0.5, top), what.size, Look.INK, Type.MID)
	at.x += wide + BETWEEN
	Badge.draw(on, what.id, at + Vector2(NUMBER * Badge.ROOM[what.id], 0), NUMBER)


# The name of somebody's bro, between two arrows. What comes before the last word is small and in their color, so the word people
# call him by can be big. A new name comes in from the side he was on.
static func _name(on: Hud, lineup: Lineup, id: int, box: Rect2) -> void:
	var controls := on.controls
	var whole: String = Roster.LIST[FighterModel.bro_of(id)].name.to_upper()
	var cut := whole.rfind(" ")
	var tint: Color = Look.CREW[id][0]
	var since := lineup.changed[id]
	var fresh := maxf(0.0, 1.0 - since / RENAMES)
	Pen.fill(on, Pen.slab(box), [Color(Look.INK, 0.92).lerp(tint, 0.7 * fresh)], 1.5 * fresh)
	var middle := box.get_center()
	var nudge := 0.0 if on.options.still or controls.seats[id].picked else 2.5 - 2.5 * cos(on.time * 5.0)
	for way: int in [-1, 1]:
		var near := box.has_point(controls.pointer) and (controls.pointer.x >= middle.x) == (way > 0)
		var at := Vector2(middle.x + (box.size.x * 0.5 - TURN) * way + (nudge + 5.0 * fresh * float(lineup.ways[id] == way)) * way, middle.y)
		_turn(on, at, way, Look.HOT if near or (fresh and lineup.ways[id] == way) else tint)
	var shown := Color(1, 1, 1, 1.0 - fresh)
	var room := box.size.x - (TURN + TURNS.x * 2.0) * 2.0
	for i: int in 2:
		var line := whole.substr(cut + 1) if i else whole.left(maxi(cut, 0))
		var size := BRO if i else RANK
		size *= minf(1.0, room / maxf(1.0, Type.width(line, size)))
		var top: float = box.position.y + LINES[i] + ((BRO if i else RANK) - size) * 0.5
		var x := middle.x + (middle.y - top - size * 0.5) * Pen.LEAN + SLIDES * fresh * fresh * lineup.ways[id]
		Type.draw(on, line, Vector2(x, top), size, (Look.PAPER if i else tint.lerp(Look.PAPER, 0.25)) * shown, Type.MID)


# One of the two arrows beside something that left and right change.
static func _turn(on: Hud, at: Vector2, way: int, tint: Color) -> void:
	var back := Vector2(-TURNS.x * way, TURNS.y)
	Pen.fill(on, PackedVector2Array([at + Vector2(TURNS.x * way, 0), at + back, at + Vector2(back.x, -back.y)]), [tint])


# What joins, from left to right: the key while nobody plays with the keyboard, and a gamepad's button. A browser doesn't report a
# gamepad until someone presses a button on it, so that one is always here. Where there's too little room, only its button is.
static func _ways(controls: Controls, tight := false) -> Array:
	var ways: Array = [Menu.Cap.new("A", true)]
	if not tight:
		ways.push_front(Icon.PAD)
	if controls.seat_of(Controls.WASD) < 0:
		ways.push_front(Menu.Cap.new(Bindings.key_name(KEY_F)))
	return ways
