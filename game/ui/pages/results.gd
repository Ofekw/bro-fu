extends RefCounted
## What lies flat over the columns once a match is over: who won, each side's score, and what to do next.

const Badge = preload("res://game/ui/badge.gd")
const Hud = preload("res://game/hud.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Podium = preload("res://game/ui/podium.gd")
const Series = preload("res://game/series.gd")
const Type = preload("res://game/ui/type.gd")

# The buttons, by the key that presses each.
const BUTTONS := {KEY_ENTER: Menu.MAIN, KEY_ESCAPE: Menu.OTHER, KEY_M: Menu.SOUND, KEY_F11: Menu.FULL}
# The middles of the columns in pixels: for two teams, and for two, three and four fighters.
const TEAMS: Array[float] = [440.0, 840.0]
const DUEL: Array[float] = [505.0, 775.0]
const THREE: Array[float] = [390.0, 640.0, 890.0]
const FOUR: Array[float] = [265.0, 515.0, 765.0, 1015.0]
# The scores lie on slabs at the edge of the ledge. This is their row and how tall they are, how big a
# score and the sign beside it, half the height of a stone outside, and the room between all of these.
const ROW := 472.0
const TALL := 70.0
const DIGITS := 54.0
const SIGN := 44.0
const STONE := 21.0
const APART := 10.0
const EDGE := 24.0
const SPLIT := 5.0


# How a match ended, the way the podium wants it. The winner of three or four stands in the middle.
static func sides(game: Series) -> Array[Podium.Party]:
	var list: Array[Podium.Party] = []
	var best := 1
	for id: int in game.players:
		var number := game.side_of(id)
		var side: Podium.Party = null
		for known: Podium.Party in list:
			if known.number == number:
				side = known
		if not side:
			side = Podium.Party.new()
			side.number = number
			side.score = game.scores[number]
			side.won = number == game.winner
			best = maxi(best, side.score)
			list.append(side)
		side.ids.append(id)
	if list.size() > 2:
		for i: int in list.size():
			if list[i].won:
				list.insert(1, list.pop_at(i))
				break
	var places := FOUR if list.size() == 4 else THREE if list.size() == 3 else TEAMS if list[0].ids.size() > 1 else DUEL
	for i: int in list.size():
		var side := list[i]
		side.x = places[i]
		side.team = side.number if side.ids.size() > 1 else -1
		side.share = float(side.score) / best
	return list


# Which button is at a point, as the key that presses it.
static func key_at(point: Vector2) -> Key:
	return Menu.find(BUTTONS, point)


static func draw(on: Hud, podium: Podium) -> void:
	var played := Icon.mode(on.mode, on.options.swords) + " " + on.options.mode_name(on.mode)
	Type.draw(on, played, Vector2(28, 26), 20, Look.PAPER, Type.LEFT, 3.0, Look.INK)
	_scores(on, podium)
	var best := podium.victor()
	if best and podium.called():
		_crest(on, best, podium.crest())
	# Whoever still presses a button from the fight must not leave with it.
	if on.series.clock < Series.RESULT_GUARD:
		return
	var over := key_at(on.controls.pointer)
	Menu.plate(on, Icon.AGAIN + " REMATCH", Menu.MAIN, 36, true, over == KEY_ENTER, Menu.warmth(on.time, on.options.still))
	Menu.caps(on, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.MAIN_KEY)
	Menu.plate(on, Icon.EXIT + " MENU", Menu.OTHER, 24, false, over == KEY_ESCAPE)
	Menu.caps(on, KEY_ESCAPE, "BACK", Vector2(Menu.OTHER.get_center().x, Menu.CAPS), Menu.PROMPT)
	Menu.corner(on, over)


# Where each side's score goes. Two sides have theirs back to back in the middle, and each of three or four has
# its own under its column.
static func slabs(podium: Podium) -> Array[Rect2]:
	var wide := 0.0
	for side: Podium.Party in podium.sides:
		wide = maxf(wide, EDGE * 2.0 + SIGN + APART + Type.width(str(side.score), DIGITS))
	var list: Array[Rect2] = []
	for i: int in podium.sides.size():
		var x := podium.sides[i].x
		if podium.sides.size() == 2:
			x = 640.0 + (i - 0.5) * (wide - TALL * Pen.LEAN + SPLIT)
		list.append(Rect2(x - wide * 0.5, ROW, wide, TALL))
	return list


# The best slab has its side's colour, and in a draw both of them do. As on the board during a match, two
# scores meet in the middle and the players are outside.
static func _scores(on: Hud, podium: Podium) -> void:
	var boxes := slabs(podium)
	for i: int in boxes.size():
		var side := podium.sides[i]
		var lit := podium.sides.all(func(other: Podium.Party) -> bool: return other.score <= side.score)
		var ring := Pen.slab(boxes[i])
		Pen.fill(on, ring, [Look.INK], 3.0)
		if lit:
			Pen.fill(on, ring, [side.tones()[0]])
		var at := boxes[i].get_center()
		var out := 1.0 if i == 1 and boxes.size() == 2 else -1.0
		var digits := Type.width(str(side.score), DIGITS)
		var half := (digits + APART + SIGN) * 0.5
		Type.draw(on, str(podium.tally(side)), at - Vector2(out * (half - digits * 0.5), DIGITS * 0.5), DIGITS,
			Look.INK if lit else Look.PAPER, Type.MID)
		var beside := at + Vector2(out * (half - SIGN * 0.5), 0)
		if side.team < 0:
			Badge.draw(on, side.ids[0], beside, SIGN * 0.5)
			continue
		Type.draw(on, _emblem(side), beside - Vector2(0, SIGN * 0.5), SIGN, Look.INK if lit else side.tones()[0], Type.MID)
		at.x += out * (boxes[i].size.x - TALL * Pen.LEAN) * 0.5
		for k: int in side.ids.size():
			var id := side.ids[k if out > 0.0 else -1 - k]
			var room: float = STONE * Badge.ROOM[id]
			at.x += out * (APART + room)
			Badge.draw(on, id, at, STONE)
			at.x += out * room


# The winner's sign beside the word: their number, or their team's moon or sun.
static func _crest(on: Hud, side: Podium.Party, at: Vector2) -> void:
	if side.team < 0:
		Badge.draw(on, side.ids[0], at, Podium.CREST * 0.5)
		return
	Type.draw(on, _emblem(side), at - Vector2(0, Podium.CREST * 0.5), Podium.CREST, side.tones()[0], Type.MID, 5.0, Look.INK)


static func _emblem(side: Podium.Party) -> String:
	return Icon.MOON if side.team == 0 else Icon.SUN
