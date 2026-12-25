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
# The middles of the columns in pixels: for two teams, for two fighters and for three.
const TEAMS: Array[float] = [440.0, 840.0]
const DUEL: Array[float] = [505.0, 775.0]
const THREE: Array[float] = [390.0, 640.0, 890.0]
# The scores are on the edge of the ledge. This is their row and how tall their plates are, how big the
# digits on them, half the height of a fighter's stone and the room after one.
const PLATES := 478.0
const PLATE := 46.0
const DIGITS := 32.0
const STONE := 20.0
const APART := 9.0


# How a match ended, the way the podium wants it. The winner of three stands in the middle.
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
	if list.size() == 3:
		for i: int in 3:
			if list[i].won:
				list.insert(1, list.pop_at(i))
				break
	var places := THREE if list.size() == 3 else TEAMS if list[0].ids.size() > 1 else DUEL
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
	var played: String = Icon.MODES[on.mode] + " " + Series.MODE_NAMES[on.mode]
	Type.draw(on, played, Vector2(28, 26), 20, Look.PAPER, Type.LEFT, 3.0, Look.INK)
	for side: Podium.Party in podium.sides:
		_score(on, side, podium.tally(side))
	var best := podium.victor()
	if best and podium.called():
		_crest(on, best, podium.crest())
	# Whoever still presses a button from the fight must not leave with it.
	if on.series.clock < Series.RESULT_GUARD:
		return
	var over := key_at(on.controls.pointer)
	Menu.plate(on, Icon.AGAIN + " REMATCH", Menu.MAIN, 36, true, over == KEY_ENTER, Menu.warmth(on.time, on.options.still))
	Menu.caps(on, KEY_ENTER, "START", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.PROMPT)
	Menu.plate(on, Icon.EXIT + " MENU", Menu.OTHER, 24, false, over == KEY_ESCAPE)
	Menu.caps(on, KEY_ESCAPE, "BACK", Vector2(Menu.OTHER.get_center().x, Menu.CAPS), Menu.PROMPT)
	Menu.corner(on, over)


# A side's fighters and what they scored, under their column. The winner's plate has their colour.
static func _score(on: Hud, side: Podium.Party, points: int) -> void:
	var unit: String = Icon.MODES[on.mode]
	var wide := Type.width("%s %d" % [unit, side.score], DIGITS)
	for id: int in side.ids:
		wide += STONE * Badge.ROOM[id] * 2.0 + APART
	var box := Rect2(side.x - wide * 0.5 - 20.0, PLATES, wide + 40.0, PLATE)
	var ring := Pen.slab(box)
	Pen.fill(on, ring, [Look.INK], 3.0)
	if side.won:
		Pen.fill(on, ring, [side.tones()[0]])
	var at := Vector2(side.x - wide * 0.5, box.get_center().y)
	for id: int in side.ids:
		var half: float = STONE * Badge.ROOM[id]
		Badge.draw(on, id, at + Vector2(half, 0), STONE)
		at.x += half * 2.0 + APART
	Type.draw(on, "%s %d" % [unit, points], at - Vector2(0, DIGITS * 0.5), DIGITS, Look.INK if side.won else Look.PAPER)


# The winner's sign beside the word: their number, or their team's moon or sun.
static func _crest(on: Hud, side: Podium.Party, at: Vector2) -> void:
	if side.team < 0:
		Badge.draw(on, side.ids[0], at, Podium.CREST * 0.5)
		return
	var icon := Icon.MOON if side.team == 0 else Icon.SUN
	Type.draw(on, icon, at - Vector2(0, Podium.CREST * 0.5), Podium.CREST, side.tones()[0], Type.MID, 5.0, Look.INK)
