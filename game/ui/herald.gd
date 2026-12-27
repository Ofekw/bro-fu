extends "res://game/view/air.gd"
## What nobody may miss: how the map is about to change and who did that, and what somebody has just picked up. The words
## are solid letters that hang in front of the rock and behind everyone who fights, so they can be big and still hide nobody.
##
## The word about the map comes a second before it changes, where there's the least going on. In the sword game that's at the
## bottom edge: it comes up there below the crowd, and makes way for whoever runs in front of it. Its letters light up one after the
## other until then, and it goes with a hint of what the world does now. If the rock is about to turn, the word does that first: it
## turns like a door, tips over or falls onto its back. SWING and ROLL have a curved arrow, at the end the rock goes to. TILT has none,
## because an arrow for "back" always looks like one for "up".

const Badge = preload("res://game/ui/badge.gd")
const Fall = preload("res://game/view/fall.gd")
const Icon = preload("res://game/ui/icons.gd")
const Letters = preload("res://game/ui/letters.gd")
const Marks = preload("res://game/ui/marks.gd")
const Perks = preload("res://game/perks.gd")
const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")
const Solid = preload("res://game/view/props/solid.gd")

const World = Rules.World

# The word about the map, in pixels of the screen: how tall and how wide it is at most, the room it has between the score and
# the arrows along the edges, and the room in the sword game. That's just far enough up for a word that tips over while its letters
# jump. Then how far it stays below the choice of guns.
const TALL := 64.0
const BROAD := 560.0
const ROOM := Rect2(96, 126, 1088, 506)
const EDGE := Rect2(96, 610, 1088, 64)
const BELOW := 14.0
# It looks at this many places, or at this many along the edge. It likes to be this far from everyone who fights, where they are now
# and where they'll be this soon. Then what it costs to hide a whole floor, to hang where there's no rock, because anybody can run
# through it there, and to be half a screen off, if touching somebody costs 2.
const PLACES := Vector2i(5, 8)
const ALONG := Vector2i(9, 1)
const REACH := 140.0
const SOON := 0.3
const HIDES := 1.0
const OPEN := 1.5
const FAR := 0.5
# How far apart the points are that it knows the floors by, along them and from one to the next below it. Then how many points
# it looks at to know how much rock there is.
const GRAIN := Vector2(64, 16)
const PROBES := Vector2i(6, 3)
# At the bottom edge it makes way once this much of somebody is in front of it, or will be this soon, until this much of the warning
# is over. Then how long that takes.
const TOUCHES := 0.1
const AHEAD := 0.15
const LATEST := 0.8
const GLIDES := 0.2
# The gap on either side of the icon. This and everything else about the letters is in hundredths of their height.
const APART := 24.0
# How long it takes to get there from whoever took the prize, or from this far below the bottom edge of the room, and how much too
# big it gets on the way.
const FLIES := 0.25
const RISES := 120.0
const SWELLS := 0.2
# When the first and the last letter light up, as a share of the warning, how much each one jumps then and how fast that dies
# away.
const STARTS := 0.2
const ENDS := 0.95
const JUMPS := 0.3
const CALMS := 12.0
# How many degrees over the word is by the time the rock turns, and what share of that while nothing on the screen may move. Then
# from how far away that's seen: the nearer, the smaller its far end.
const LEANS := {World.SWING: 42.0, World.ROLL: 7.0, World.TILT: 50.0}
const HELD := 0.6
const VIEWS := {World.SWING: 600.0, World.TILT: 150.0}
# In the sword game nothing else says where the rock goes, so the arrow is this much taller than the letters it stands beside.
const POINTS := 1.6
# TILT has nothing but its letters to say it with. So it's this much taller than the others, it leans back a little from the start,
# and its letters are this deep, because the side they stand on comes into view. That changes their shape, so there are this many
# pictures of each. It falls slowly at first and then faster and faster, as the rock does: the more of this, the later.
const TALLER := 1.5
const BEGINS := 0.3
const FALLS := 3.0
const DEEP := 22.0
const PAGES := 8
# How long the word for a change without a warning stays up, and how long any of them does after its change while nothing on the
# screen may move.
const SHOWN := 0.9
const RESTS := 0.4
# How long it takes to go once the map has changed. Where the rock turns, that soon comes nearer than the word hangs.
const LEAVES := 0.2
# What somebody has picked up: how tall its name is, how much taller their stone and its icon are, how wide all of that is at
# most, the room there is for it and how much of that around them it looks at. Then how long it stays, how long the rest takes
# into the icon, how long that takes to its place beside their stone, and how tall it is there.
const SIGN := 32.0
const OWNER := 1.2
const ICON := 1.5
const LONG := 330.0
const SPACE := Rect2(24, 70, 1232, 626)
const AROUND := Vector2(660, 440)
const STAYS := 1.0
# In the sword game it's in one row with the number over their head, from the first moment on, and doesn't need a stone of its own.
# So its name is only this tall, and this is the gap between the two.
const SMALL := 20.0
const CLOSE := 4.0
const FOLDS := 0.12
const LANDS := 0.16
const SLOT := 13.0
# Its icon bursts out of them: how much too big it is at first, and how long it takes to get there. Then when their stone pops
# up beside it, how long that takes, and how much later each letter comes than what's before it.
const BURSTS := 1.3
const COMES := 0.18
const OPENS := 0.06
const POPS := 0.1
const NEXT := 0.012
# How long after a new map has come both people in a duel see what the other one brings along.
const BRINGS := 0.2
# How far in front of the fight all this hangs, and what the rest goes into a little further than that. Then how deep each step
# of a letter is. A letter that turns away only gets a share of its depth, or it would reach into the fighters.
const NEAR := 0.47
const OVER := 0.1
const STEP := 0.06
const FLAT := 0.05
# The dark around a letter, the slope around its face, how far its sides show below it, and where its light comes from.
const RIM := 7.0
const SLOPE := 4.0
const DROP := 10.0
const LIGHT := Vector2(-0.35, 0.94)
# How tall a player's number is on their stone.
const NUMBER := 0.56
# The plate a power-up for the sword is on. Its rim is a piece of its own, because that gets the color of whoever has it now.
# How many corners it has, how wide the dark in it is, how much of its size the sign on that has, and how far in front of each other
# they are.
const RING := "RING"
const CORNERS := 24
const DARK := 86.0
const DRAWN := 0.7
const LAYER := 0.15
# A letter before and after it has lit up. Then the slopes and the sides of all of them, in the light and away from it.
const UNLIT := Color("b7a2ff")
const LIT := Look.PAPER
const SLOPES: Array[Color] = [Color.WHITE, Color(0.78, 0.70, 0.95)]
const SIDES: Array[Color] = [Color(0.80, 0.62, 1.0), Color(0.42, 0.26, 0.86)]
# How many of the same letter there can be at once.
const MOST := 12

# Every letter that has been cut so far.
static var _meshes: Dictionary[String, ArrayMesh] = {}


# One piece of the word about the map: what it is, how far its middle is from the middle of the word, how much taller it is than
# the letters, its color, and for a letter how long it has been lit, or less than 0 before that.
class Cut extends RefCounted:
	var what := ""
	var at := 0.0
	var tall := 1.0
	var tone := Color.WHITE
	var letter := false
	var lit := -1.0


# What somebody has just picked up.
class Gift extends RefCounted:
	var id := 0
	var icon := ""
	var words := ""
	var tone := Color.WHITE
	var kept := true
	var age := 0.0
	# How wide it is, in hundredths of the height of its name, how much of that their stone takes, and how many pixels a hundredth
	# is.
	var wide := 0.0
	var own := 0.0
	var size := 0.0
	# How many pixels of the row beside their number there are before it, and how many the whole row takes. Then whether they've had
	# it for a while, so there's no need to show where it goes.
	var past := 0.0
	var row := 0.0
	var old := false
	# Where its middle is on the screen, once it has looked for a place, and on which side of their number if it's beside that.
	var at := Vector2.INF
	var side := 1.0

	func box() -> Rect2:
		var half := Vector2(wide, 100.0 * ICON) * size * 0.5
		return Rect2(at - half, half * 2.0) if at.is_finite() else Rect2()


## Where the small icon of what a player has is on the screen, where the number over their head is with all that belongs to it, and
## where the skulls of everyone are who has just been knocked out.
var slot: Callable
var tag: Callable
var skulls: Callable
## The choice of guns under the score, while there is one.
var panel := Rect2()
## What it says about the map right now, or nothing.
var word := ""
var gifts: Array[Gift] = []
# Whether it has already said on this map what people bring along.
var _brought := false
# Whether the picture still shows any of it.
var _hangs := false
var _shapes: Dictionary[String, Part] = {}
# What still has to be cut. That happens one a tick, so nothing stops when a word comes.
var _wanted: Array[String] = []
var _cuts: Array[Cut] = []
var _wide := 0.0
var _tall := TALL
# Where the middle of the word goes, once it has looked for a place. If it's making way: where it was, and since when.
var _place := Vector2.INF
var _was := Vector2.ZERO
var _glides := 0.0
var _effect: int = World.NORMAL
# Which way the rock is about to turn, -1 for left, or 0 if it doesn't. Then the sign that goes with the word, if there is one: an
# arrow if the rock turns.
var _way := 0
var _icon := ""
# Whether the map only changes back, and whether nothing comes of it any more. Who changes it, or -1 if nobody does, and where
# they took the prize.
var _back := false
var _off := false
var _who := -1
var _from := Vector2.ZERO
var _age := 0.0
# How much of the warning was over a moment ago, and how much longer a change without one stays up.
var _told := 0.0
var _waits := 0.0
# How long ago the map changed, or less than 0 before that.
var _gone := -1.0
# How far the piece that's next is from its place, how it's turned and what shape that gives it. Then how much is left of the
# whole word.
var _aside := Vector2.ZERO
var _turn := Basis.IDENTITY
var _grown := Vector2.ONE
var _left := 1.0


func show_match(flat: Overlay) -> void:
	super(flat)
	clear()
	if not _series:
		return
	for effect: int in range(1, World.TILT):
		_want(words_for(effect) + Icon.world(effect) + Icon.world(effect, -1))
	_want("BACK")
	if _series.rules.swords:
		for falls: String in [words_for(World.TILT), words_for(World.TILT, true)]:
			var pens := Letters.layout(falls)
			for i: int in falls.length():
				for page: int in PAGES if falls[i] != " " else 0:
					_need(_fallen(falls[i], pens[i] + _width(falls[i]) * 0.5 - pens[-1] * 0.5, page))
	for id: int in 4:
		_need(_stone_of(id))
	if _series.perks:
		_need(RING)
		for perk: int in Perks.NAMES.size():
			_want(Perks.NAMES[perk])
			_need(_sign_of(perk))
		return
	_want("SHIELD" + Icon.SHIELD)
	for family: int in range(1, Icon.POWERS.size()):
		_want(Powers.HEROES[family] + Icon.POWERS[family])


func clear() -> void:
	word = ""
	_cuts.clear()
	gifts.clear()
	_brought = false


## What it's called, or what it's called when the map changes back. "Tilt back" could mean both.
static func words_for(effect: int, back := false) -> String:
	var words := Rules.world_name(effect).trim_suffix(" WORLD")
	if not back:
		return words
	return words + (" UP" if effect == World.TILT else " BACK")


func hear(kind: StringName, actor: int, at: Vector2, value: int) -> void:
	match kind:
		&"omen":
			if value:
				_announce(value, actor, at)
			elif Rules.world_name(_arena.world).ends_with(" WORLD"):
				# One that moves the world says so before it moves back: FLIP WORLD ends with FLIP BACK.
				_announce(_arena.world, actor, at, true)
		&"world":
			if value and (not word or _gone >= 0.0):
				_announce(value, actor, at)
				_waits = SHOWN
			elif word:
				_gone = 0.0
		&"pickup":
			# The prize still holds what they're taking. It's cleared right after this.
			var prize := _arena.special()
			if prize and prize.power:
				var family := Powers.family(prize.power)
				give(actor, Icon.POWERS[family], Powers.HEROES[family], Marks.tint_of(family))
			elif prize and prize.shield:
				give(actor, Icon.SHIELD, "SHIELD", Look.PAPER, false)
		&"perk":
			give(actor, _sign_of(value), Perks.NAMES[value], Look.PAPER, false)


## Somebody has picked something up. That hangs near them for a moment, with their stone and in their color, or in the sword game
## beside the stone over their head. Then its icon goes to its place there, or into them if it isn't kept.
func give(id: int, icon: String, words: String, tone: Color, kept := true) -> void:
	gifts.assign(gifts.filter(func(old: Gift) -> bool: return old.id != id))
	_show(id, icon, words, tone, kept)


func _show(id: int, icon: String, words: String, tone: Color, kept: bool) -> Gift:
	var gift := Gift.new()
	gift.id = id
	gift.icon = icon
	gift.words = words
	gift.tone = tone
	gift.kept = kept
	gift.own = 0.0 if _series.perks else 100.0 * Badge.ROOM[id] * OWNER + APART
	gift.wide = gift.own + _width(icon) * ICON + APART + Letters.width(words, 100.0)
	gift.size = (SMALL if _series.perks else minf(SIGN, LONG * 100.0 / gift.wide)) / 100.0
	gift.row = gift.wide * gift.size
	gifts.append(gift)
	return gift


# Before a duel goes on, each of the two sees what the other one carries, in a row beside their number. Whoever has nothing gets
# something in that moment, and that shows anyway. With more people it would be too much to read.
func _bring_along() -> void:
	if _brought or _series.phase != Series.Phase.READY or _series.clock < BRINGS:
		return
	_brought = true
	if not _series.perks or _series.players.size() != 2:
		return
	for id: int in _series.players:
		if gifts.any(func(old: Gift) -> bool: return old.id == id):
			continue
		var row := 0.0
		var signs: Array[Gift] = []
		for perk: int in _series.perks.kits[id]:
			signs.append(_show(id, _sign_of(perk), Perks.NAMES[perk], Look.PAPER, false))
			signs[-1].old = true
			signs[-1].past = row
			row += signs[-1].wide * signs[-1].size + CLOSE * 2.0
		for sign: Gift in signs:
			sign.row = row


## Where the word about the map is on the screen, once it has found a place.
func box() -> Rect2:
	var all := Rect2()
	for piece: Rect2 in _boxes():
		all = all.merge(piece) if all.has_area() else piece
	return all


# The same for each piece of it. All of them stand on the same line.
func _boxes() -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if not word or not _place.is_finite():
		return boxes
	# A word that falls onto its back gets lower on the way.
	var shows := _laid_back(Vector2(0, 100), _over()).y if _effect == World.TILT else 100.0
	for cut: Cut in _cuts:
		var size := Vector2(_width(cut.what), shows) * cut.tall
		boxes.append(Rect2(_place + Vector2(cut.at - size.x * 0.5, 50.0 - size.y) * _tall / 100.0, size * _tall / 100.0))
	return boxes


## Once a tick, when the camera and the markers have found their places.
func tick(dt: float, eye: Vector3) -> void:
	if not _series:
		return
	_eye = eye
	_arena = _series.arena
	if _wanted:
		_shape(_wanted.pop_back())
	_bring_along()
	if not word and not gifts and not _hangs:
		return
	if word:
		_change(dt)
	_hand_over(dt)
	for part: Part in _parts:
		part.finish()
	_hangs = word != "" or not gifts.is_empty()


func _announce(effect: int, who: int, at: Vector2, back := false) -> void:
	_effect = effect
	_back = back
	_off = false
	_who = who
	_way = _heading() if effect in [World.SWING, World.ROLL] else 0
	_icon = "" if effect == World.TILT else Icon.world(effect, _way)
	_from = Fall.moved(_series, &"omen", who, -1, at)
	_age = 0.0
	_told = 0.0
	_waits = 0.0
	_gone = -1.0
	_place = Vector2.INF
	word = words_for(effect, back)
	_cuts.clear()
	var pen := 0.0
	var tall := POINTS if _way and _series.rules.swords else 1.0
	var tone := LIT if _way else Look.NEON_PINK
	if who >= 0:
		pen = _add(_stone_of(who), 100.0 * Badge.ROOM[who], pen, Look.CREW[who][0]) + APART
	# As on a road sign, it's at the end it points to.
	if _icon and _way <= 0:
		pen = _add(_icon, _width(_icon), pen, tone, tall) + APART
	var pens := Letters.layout(word)
	for i: int in word.length():
		if word[i] != " ":
			_add(word[i], _width(word[i]), pen + pens[i], UNLIT)
			_cuts[-1].letter = true
	_wide = pen + pens[-1]
	if _way > 0:
		_wide = _add(_icon, _width(_icon), _wide + APART, tone, tall)
	var middle := _wide * 0.5
	if effect == World.TILT:
		# The pictures of its letters only fit around the middle of the word. So whoever did it stands beside that.
		middle = pen + pens[-1] * 0.5
		_wide = pens[-1] + pen * 2.0
	for cut: Cut in _cuts:
		cut.at -= middle
	_tall = minf(TALL * (TALLER if effect == World.TILT else 1.0), BROAD * 100.0 / _wide)


# Adds a piece to the word, this wide if it's as tall as the letters, and tells where it ends.
func _add(what: String, wide: float, from: float, tone: Color, tall := 1.0) -> float:
	var cut := Cut.new()
	cut.what = what
	cut.at = from + wide * tall * 0.5
	cut.tall = tall
	cut.tone = tone
	_cuts.append(cut)
	return from + wide * tall


# Which way the rock turns, or is about to.
func _heading() -> int:
	return _arena.turn.way if _arena.turn else _arena.way


# How much of the warning is over. It stops there if nothing comes of it.
func _share() -> float:
	if _off:
		return _told
	if _gone >= 0.0 or _waits > 0.0:
		return 1.0
	var left := _arena.world_left if _back else _series.coming_in
	return clampf(1.0 - left / Series.HEADS_UP, 0.0, 1.0)


# Where something this big is furthest from everyone who fights, and hides as little as it can of what they stand on. What a
# player has picked up stays near them, and the word about the map near the middle, or near where it is if it's making way.
func _emptiest(half: Vector2, id := -1) -> Vector2:
	var others := _others()
	var room := ROOM
	var near := Rect2(Arena.SCREEN * 0.5, Vector2.ZERO)
	var pull := FAR / (Arena.SCREEN.x * 0.5)
	var edge := id < 0 and _series.rules.swords
	var places := ALONG if edge else PLACES
	if id >= 0:
		near = _figure(_body(id))
		room = Rect2((near.get_center() - AROUND * 0.5).clamp(SPACE.position, SPACE.end - AROUND), AROUND)
		near = near.grow_individual(half.x, half.y, half.x, half.y)
		pull = 1.0 / REACH
		others.append(panel)
	elif edge:
		# There's hardly anything to hide down there. So all it has to mind is who's there. Every word stands at the same height.
		room = EDGE.grow_side(SIDE_TOP, half.y * 2.0 - EDGE.size.y)
		near = Rect2(_place if _place.is_finite() else Vector2(_crowd(), room.get_center().y), Vector2.ZERO)
	elif panel.has_area():
		room = room.grow_side(SIDE_TOP, minf(0.0, room.position.y - panel.end.y - BELOW))
	var floors := PackedVector2Array() if edge else _floors(room)
	room = room.grow_individual(-half.x, -half.y, -half.x, -half.y)
	var best := room.get_center()
	var least := INF
	for row: int in places.y:
		for column: int in places.x:
			var at := room.position + room.size * Vector2(column, row) / Vector2((places - Vector2i.ONE).max(Vector2i.ONE))
			var space := Rect2(at - half, half * 2.0)
			var cost := pull * _apart(Rect2(at, Vector2.ZERO), near) + _cost(space, others, floors)
			if not edge:
				cost += OPEN * _open(space)
			if cost < least:
				least = cost
				best = at
	return best


# How bad it would be to hang here.
func _cost(space: Rect2, others: Array[Rect2], floors: PackedVector2Array) -> float:
	var cost := 0.0
	for other: Rect2 in others:
		if other.has_area():
			cost += pow(maxf(0.0, 1.0 - _apart(space, other) / REACH), 2.0) + space.intersection(other).get_area() / other.get_area()
	for spot: Vector2 in floors:
		if space.has_point(spot):
			cost += HIDES * GRAIN.x / space.size.x
	return cost


# How much of this is open, so that anybody can run or fly through it. While the canyon lies on its back, that's all of it.
func _open(space: Rect2) -> float:
	if _arena.lies:
		return 0.0
	var under := _arena.view.affine_inverse()
	var open := 0
	for row: int in PROBES.y:
		for column: int in PROBES.x:
			var at := space.position + space.size * (Vector2(column, row) + Vector2(0.5, 0.5)) / Vector2(PROBES)
			open += int(_arena.ground.at(under * at) == Arena.Ground.AIR)
	return float(open) / (PROBES.x * PROBES.y)


static func _apart(one: Rect2, other: Rect2) -> float:
	return ((one.get_center() - other.get_center()).abs() - (one.size + other.size) * 0.5).max(Vector2.ZERO).length()


# What nothing here should hang behind: everyone with their marker, every shot, every sword out of its hand and every stone that
# rolls, now and soon. Then the skulls of whoever was just knocked out, and what else hangs here.
func _others() -> Array[Rect2]:
	var zoom := _arena.view.get_scale().y
	var all: Array[Rect2] = []
	for late: float in [0.0, SOON]:
		for body: Fighter in _series.fighters:
			if body.hp > 0:
				all.append(_figure(body, late))
		for shot: Series.Cast.Pulse in _series.pulses:
			all.append(Rect2(_arena.on_screen(shot.pos + shot.velocity * late), Vector2.ZERO).grow(20.0 * zoom))
		for sword: Series.Sword in _series.swords:
			if not sword.in_hand():
				all.append(Rect2(_arena.on_screen(sword.pos + sword.velocity * late), Vector2.ZERO).grow(20.0 * zoom))
		for stone: Arena.Roller in _arena.rollers:
			all.append(Rect2(_arena.on_screen(stone.at(late)), Vector2.ZERO).grow(Arena.Roller.RADIUS * zoom))
	for skull: Rect2 in skulls.call():
		all.append(skull)
	for gift: Gift in gifts:
		all.append(gift.box())
	all.append(box())
	return all


# Where somebody and their marker show on the screen, this much later.
func _figure(body: Fighter, late := 0.0) -> Rect2:
	var half := Vector2(16, 24) * _arena.view.get_scale().y
	var over := SIDE_TOP if _arena.down > 0.0 else SIDE_BOTTOM
	# The bros of the sword game are taller, and so is what's over them.
	return Rect2(_middle(body, late) - half, half * 2.0).grow(8.0).grow_side(over, 50.0 if _series.rules.swords else 34.0)


func _middle(body: Fighter, late := 0.0) -> Vector2:
	return _arena.on_screen(body.center() + Fall.shift(body) + body.velocity * late)


# Where the middle of everyone who fights is, from the left edge of the screen.
func _crowd() -> float:
	var sum := 0.0
	var many := 0
	for body: Fighter in _series.fighters:
		if body.hp > 0:
			sum += _middle(body).x
			many += 1
	return sum / maxi(1, many)


# Points along everything there is to stand on, in this part of the screen. While the canyon lies on its back, that's anywhere.
func _floors(room: Rect2) -> PackedVector2Array:
	var under := _arena.view.affine_inverse()
	var floors := PackedVector2Array()
	if _arena.lies:
		return floors
	for column: int in int(room.size.x / GRAIN.x):
		var was := -1
		for row: int in int(room.size.y / GRAIN.y):
			var at := room.position + Vector2(column + 0.5, row) * GRAIN
			var solid := int(_arena.ground.at(under * at) > 0)
			if was >= 0 and solid - was == int(_arena.down):
				floors.append(at)
			was = solid
	for slab: Arena.Platform in _arena.platforms:
		for i: int in ceili(slab.width / GRAIN.x):
			floors.append(_arena.on_screen(Vector2(slab.left() + (i + 0.5) * GRAIN.x, slab.pos.y)))
	return floors


func _change(dt: float) -> void:
	var still := _flat.still
	_age += dt
	if _gone >= 0.0:
		_gone += dt
	elif _series.phase != Series.Phase.PLAY:
		_off = true
		_gone = 0.0
	elif _waits > 0.0:
		_waits -= dt
		if _waits <= 0.0:
			_gone = 0.0
	if _gone >= (RESTS if still else LEAVES):
		word = ""
		_cuts.clear()
		return
	_told = _share()
	var letters := _cuts.filter(func(cut: Cut) -> bool: return cut.letter)
	for k: int in letters.size():
		# The light goes the way the rock does.
		var cut: Cut = letters[k if _way >= 0 else letters.size() - 1 - k]
		if cut.lit >= 0.0:
			cut.lit += dt
		elif _told >= lerpf(STARTS, ENDS, float(k) / maxi(1, letters.size() - 1)):
			cut.lit = 0.0
	_glides += dt
	var half := Vector2(_wide, 100.0) * _tall / 200.0
	if not _place.is_finite() or (panel.has_area() and panel.intersects(box())):
		_place = Vector2.INF
		_place = _emptiest(half)
		_was = _place
	elif _series.rules.swords and _glides >= GLIDES and _gone < 0.0 and _told < LATEST and _in_front():
		_was = _place
		_place = _emptiest(half)
		_glides = 0.0
	var flown := 1.0 if still else minf(1.0, _age / FLIES)
	var eased := 1.0 - pow(1.0 - flown, 3.0)
	var middle := _was.lerp(_place, 1.0 if still else 1.0 - pow(maxf(0.0, 1.0 - _glides / GLIDES), 3.0))
	var size := _tall / 100.0
	if _who < 0 and _series.rules.swords:
		middle.y += RISES * (1.0 - eased)
	else:
		size *= eased * (1.0 + SWELLS * sin(PI * flown))
		if _who >= 0:
			middle = _arena.on_screen(_from).lerp(middle, eased)
	var over := _over()
	for i: int in _cuts.size():
		var cut := _cuts[i]
		var what := cut.what
		var form := _leant(cut, over)
		if cut.letter and _effect == World.TILT:
			what = _fallen(what, cut.at, _page(over))
		var at := middle + form.origin * Vector2(size, -size)
		_pose(i, at)
		_turn *= Basis(Vector3(form.x.x, form.x.y, 0), Vector3(form.y.x, form.y.y, 0), Vector3.BACK)
		if what == Icon.world(World.ROLL, _way) and not still:
			# The arrow goes round as the rock will, until its tip is on the side that goes down, and gets bigger on the way.
			var short := 1.0 - smoothstep(0.0, 1.0, _told)
			_turn *= Basis(Vector3.BACK, PI / 3.0 * _way * short) * (1.0 - 0.2 * short)
		# When a letter jumps, its foot stays where it is. In a fall, nothing goes up.
		var lit := cut.lit >= 0.0
		var jump := JUMPS * exp(-CALMS * cut.lit) if lit and not still and _effect != World.TILT else 0.0
		at = middle.lerp(at, _left) + _aside - Vector2(0, 50.0 * size * jump)
		_hang(what, at, _grown * size * _left * (1.0 + jump), _turn, LIT if lit else cut.tone)


# Whether anybody is in front of the word, or about to be.
func _in_front() -> bool:
	var zoom := _arena.view.get_scale().y
	var boxes := _boxes()
	for body: Fighter in _series.fighters:
		if body.hp <= 0:
			continue
		for late: float in [0.0, AHEAD]:
			var them := Rect2(_middle(body, late) - Vector2(16, 46) * zoom, Vector2(32, 62) * zoom)
			var touches := 0.0
			for piece: Rect2 in boxes:
				touches += piece.intersection(them).get_area()
			if touches > TOUCHES * them.get_area():
				return true
	return false


# How far over the word is, the way the rock is about to turn. Then it goes along with that. What the rock does in a roll is up to
# _pose.
func _over() -> float:
	var most: float = LEANS.get(_effect, 0.0)
	var rises := _back and _effect == World.TILT
	if _flat.still:
		return 0.0 if rises else deg_to_rad(most * HELD)
	if rises:
		# It's on its back already, and gets up.
		return deg_to_rad(most * (1.0 - smoothstep(0.0, 1.0, _told)))
	var fallen := lerpf(BEGINS, 1.0, (cosh(FALLS * _told) - 1.0) / (cosh(FALLS) - 1.0))
	var over := most * (fallen if _effect == World.TILT else smoothstep(0.0, 1.0, _told))
	if _gone > 0.0 and not _off and _effect in [World.SWING, World.TILT]:
		over = lerpf(over, 90.0, _gone / LEAVES)
	return deg_to_rad(over)


# The shape a piece of the word has when that is this far over, and where its middle is from the middle of the word. Up is up, and
# everything is in hundredths of its height.
func _leant(cut: Cut, over: float) -> Transform2D:
	if cut.letter and _effect == World.TILT:
		# Its pictures already look that way. Between two of them it only gets flatter.
		var flat := _laid_back(Vector2(0, 100), over).y / _laid_back(Vector2(0, 100), _over_on(_page(over))).y
		return Transform2D(Vector2.RIGHT, Vector2(0, flat), Vector2(cut.at, 50.0 * (flat - 1.0)))
	var wide := _width(cut.what)
	var side := Vector2(wide * cut.tall * 0.5, 0)
	var top := Vector2(0, 100.0 * cut.tall)
	var foot := _shown(cut, Vector2.ZERO, over)
	var up := _shown(cut, top, over) - foot
	return Transform2D((_shown(cut, top * 0.5 + side, over) - _shown(cut, top * 0.5 - side, over)) / wide, up / 100.0, foot + up * 0.5)


# Where a point of a piece shows then, if it's this far from the middle of its foot. When SWING turns, the end with the arrow gets
# further away, and the arrow has to stay as big as it is.
func _shown(cut: Cut, spot: Vector2, over: float) -> Vector2:
	var foot := Vector2(cut.at, -50)
	if _effect != World.SWING or cut.what != _icon:
		return _seen(foot + spot, over)
	var near := foot - Vector2(_width(cut.what) * cut.tall * 0.5 * _way, 0)
	return foot + spot + Vector2(_seen(near, over).x - near.x, 0)


# Where a point of the word shows then. For a swing it turns like a door, with the end first that the rock goes to. For a roll it
# tips over that way. For a fall it leans back, and its foot stays where it is.
func _seen(spot: Vector2, over: float) -> Vector2:
	var view: float = VIEWS.get(_effect, 1.0)
	match _effect:
		World.SWING:
			return Vector2(spot.x * cos(over), spot.y) * view / (view + spot.x * sin(over) * _way)
		World.ROLL:
			return spot.rotated(-over * _way)
		World.TILT:
			return _laid_back(spot + Vector2(0, 50), over) - Vector2(0, 50)
	return spot


# Where a point this far above the foot of a word shows once that has fallen back this far, if it's this deep behind its face.
static func _laid_back(spot: Vector2, over: float, deep := 0.0) -> Vector2:
	var view: float = VIEWS[World.TILT]
	var away := spot.y * sin(over) + deep * cos(over)
	return Vector2(spot.x, spot.y * cos(over) - deep * sin(over)) * view / (view + away)


# Which picture of a letter that falls comes nearest to that, and how far over it is on one of them.
static func _page(over: float) -> int:
	return clampi(roundi((over / deg_to_rad(LEANS[World.TILT]) - BEGINS) / (1.0 - BEGINS) * (PAGES - 1)), 0, PAGES - 1)


static func _over_on(page: int) -> float:
	return deg_to_rad(LEANS[World.TILT]) * lerpf(BEGINS, 1.0, page / (PAGES - 1.0))


# How a piece of the word at this point has moved since the map changed: a hint of what the world does now.
func _pose(i: int, at: Vector2) -> void:
	_aside = Vector2.ZERO
	_turn = Basis.IDENTITY
	_grown = Vector2.ONE
	_left = 1.0
	if _gone < 0.0 or _flat.still:
		return
	var share := _gone / LEAVES
	var way := _heading()
	_left = 1.0 - smoothstep(0.5, 1.0, share)
	if _off:
		return
	match _effect:
		World.FLOAT:
			# Every letter drifts its own way.
			_aside = Vector2(24.0 * sin(i * 2.4 + 1.0), -60.0) * share * share
		World.HEAVY:
			_aside.y = 40.0 * share * share
			_grown = Vector2(1.0 + 0.3 * share, 1.0 - 0.5 * share)
		World.FLIP:
			_turn = Basis(Vector3.BACK, PI * smoothstep(0.0, 0.8, share))
		World.RUSH:
			_aside.x = 260.0 * share * share
		World.SLOW:
			_aside.y = 20.0 * share * share
			_grown = Vector2(1.0 - 0.15 * share, 1.0 + 0.5 * share)
		World.SWING:
			_aside.x = 200.0 * share * share * way
		World.ROLL:
			var from := at - Arena.SCREEN * 0.5
			var over := PI * 0.2 * share * way
			_aside = from.rotated(over) - from
			_turn = Basis(Vector3.BACK, -over)
			_left = 1.0 - share
		World.TILT:
			# Nothing of it shows any more once it's flat on its back.
			if not _back:
				_left = 1.0


# What somebody has picked up: its icon bursts out of them and flies to the nearest place where nobody is, and their stone and its
# name pop up beside it there. In the end all of it goes into the icon, and that flies to its place.
func _hand_over(dt: float) -> void:
	var still := _flat.still
	for gift: Gift in gifts.duplicate():
		gift.age += dt
		var over := gift.age - STAYS
		if over >= (0.0 if still or gift.old else FOLDS + LANDS) or not _fights(gift.id):
			gifts.erase(gift)
			continue
		if _series.perks:
			# It only changes sides where the screen ends.
			var beside: Rect2 = tag.call(gift.id)
			var room := gift.row + CLOSE
			var fits := beside.end.x + room < Arena.SCREEN.x if gift.side > 0.0 else beside.position.x > room
			if not fits:
				gift.side = -gift.side
			gift.at = Vector2((beside.end.x if gift.side > 0.0 else beside.position.x) \
					+ gift.side * (gift.past + CLOSE + gift.wide * gift.size * 0.5), beside.get_center().y)
		elif not gift.at.is_finite():
			gift.at = _emptiest(Vector2(gift.wide, 100.0 * ICON) * gift.size * 0.5, gift.id)
		var color: Color = Look.CREW[gift.id][0]
		var holder := _middle(_body(gift.id))
		var come := 1.0 if still else 1.0 - pow(1.0 - minf(1.0, gift.age / COMES), 3.0)
		var folded := smoothstep(0.0, FOLDS, over) if gift.own or over < 0.0 else 1.0
		var gone := pow(clampf((over - FOLDS) / LANDS, 0.0, 1.0), 2.0)
		# From left to right: their stone, the icon, the name. On the left of their number the name comes first, so the icon is always
		# right beside that.
		var left := gift.at - Vector2(gift.wide * 0.5 * gift.size, 0)
		var wide := _width(gift.icon) * ICON
		var says := gift.own + wide + APART if gift.side > 0.0 else 0.0
		var middle := left + Vector2((gift.own if gift.side > 0.0 else gift.wide - wide) + wide * 0.5, 0) * gift.size
		var pens := Letters.layout(gift.words)
		for i: int in range(-1 if gift.own else 0, gift.words.length()):
			var what := gift.words[i] if i >= 0 else _stone_of(gift.id)
			var popped := 1.0 if still else clampf((gift.age - OPENS - (i + 1) * NEXT) / POPS, 0.0, 1.0)
			if what == " " or not popped or folded == 1.0:
				continue
			var from: float = says + pens[i] + _width(what) * 0.5 if i >= 0 else (gift.own - APART) * 0.5
			var at := left + Vector2(from * gift.size, 0)
			var grown := smoothstep(0.0, 1.0, popped) * (1.0 + 0.5 * sin(PI * popped)) * (1.0 - folded) * (1.0 if i >= 0 else OWNER)
			_hang(what, at.lerp(middle, folded), Vector2.ONE * gift.size * grown, Basis.IDENTITY, color)
		var icon := holder.lerp(middle, come) if gift.own else middle
		var home: Vector2 = slot.call(gift.id) if gift.kept else holder
		var tall := gift.size * ICON * lerpf(BURSTS, 1.0, come) * (1.0 + SWELLS * sin(PI * folded))
		var form := Vector2.ONE * lerpf(tall, SLOT / 100.0, gone)
		var near := NEAR + OVER * folded
		if gift.icon.length() > 1:
			_hang(RING, icon.lerp(home, gone), form, Basis.IDENTITY, color, near)
		_hang(gift.icon, icon.lerp(home, gone), form, Basis.IDENTITY, gift.tone, near)


func _fights(id: int) -> bool:
	# Before GO there are free ones.
	return _series.phase in [Series.Phase.READY, Series.Phase.PLAY] and _body(id).hp > 0


func _body(id: int) -> Fighter:
	return _series.fighters[_series.players.find(id)]


# Hangs a piece with its middle at a point on the screen. "size" is how many pixels a hundredth of its height takes there.
func _hang(what: String, at: Vector2, size: Vector2, turn: Basis, tone: Color, near := NEAR) -> void:
	size *= _shrink(near) / _arena.view.get_scale().y
	var x := turn.x * size.x
	var y := turn.y * size.y
	x.z *= FLAT
	y.z *= FLAT
	var form := Basis(Vector3.BACK, _arena.view.get_rotation()) * Basis(x, y, Vector3(0, 0, STEP * UNIT))
	_shape(what).put(Transform3D(form, _spot(_arena.view.affine_inverse() * at, near)), Color(tone, 0.0))


func _want(words: String) -> void:
	for letter: String in words:
		if letter != " ":
			_need(letter)


func _need(what: String) -> void:
	if what not in _shapes and what not in _wanted:
		_wanted.append(what)


func _shape(what: String) -> Part:
	if what not in _shapes:
		_shapes[what] = _part(_mesh(what), MOST)
	return _shapes[what]


static func _stone_of(id: int) -> String:
	return "P%d" % (id + 1)


static func _sign_of(perk: int) -> String:
	return "S%d" % perk


# One picture of a letter in a word that falls onto its back. Its top goes towards the middle of the word, so it matters how far
# from there it is.
static func _fallen(letter: String, at: float, page: int) -> String:
	return "%s/%d/%d" % [letter, page, roundi(at)]


# In hundredths of its height. Stones and signs have two letters.
static func _width(what: String) -> float:
	return 100.0 if what.length() > 1 else Letters.glyph(what).width


# A letter, one that falls, an icon, a player's stone or the sign of a power-up for the sword.
static func _mesh(what: String) -> ArrayMesh:
	if what not in _meshes:
		var solid := Solid.new()
		if what == RING:
			_carve(solid, _disc(), 100.0)
		elif "/" in what:
			_carve_fallen(solid, what.get_slice("/", 0), float(what.get_slice("/", 2)), _over_on(int(what.get_slice("/", 1))))
		elif what.begins_with("P") and what.length() > 1:
			_carve_stone(solid, int(what[1]) - 1)
		elif what.length() > 1:
			_carve_sign(solid, int(what[1]))
		else:
			var glyph := Letters.glyph(what)
			for piece: Letters.Piece in glyph.pieces:
				_carve(solid, piece, glyph.width)
		_meshes[what] = solid.model()
	return _meshes[what]


static func _carve_stone(solid: Solid, id: int) -> void:
	var stone := Letters.piece(Badge.ring(id, Vector2(50, 50), 50.0))
	for k: int in range(2, stone.rings[0].size()):
		stone.faces.append_array(PackedInt32Array([0, k - 1, k]))
	_carve(solid, stone, 100.0)
	_inlay(solid, str(id + 1), NUMBER, -50.0 * Badge.MIDDLE[id], 2.2, Look.INK)


# A letter whose word has fallen back this far, if this is how far its middle is from the middle of that.
static func _carve_fallen(solid: Solid, letter: String, at: float, over: float) -> void:
	var glyph := Letters.glyph(letter)
	for piece: Letters.Piece in glyph.pieces:
		var face := _seen_back(piece, glyph.width, at, over, -SLOPE, 0.0)
		var rear := _seen_back(piece, glyph.width, at, over, 0.0, DEEP)
		_carve(solid, _seen_back(piece, glyph.width, at, over, 0.0, 0.0), 0.0, face, rear)


# A piece of such a letter the way it shows then, moved out by this much, this deep behind its face.
static func _seen_back(piece: Letters.Piece, wide: float, at: float, over: float, by: float, deep: float) -> Letters.Piece:
	var seen := Letters.Piece.new()
	for ring: int in piece.rings.size():
		var corners := PackedVector2Array()
		for corner: Vector3 in _moved(piece, ring, wide, by, 0.0):
			var spot := _laid_back(Vector2(at + corner.x, 50.0 + corner.y), over, deep)
			corners.append(Vector2(spot.x - at, 100.0 - spot.y))
		seen.rings.append(corners)
		seen.miters.append(Letters.miters(corners))
	seen.faces = piece.faces
	return seen


static func _disc() -> Letters.Piece:
	var rim := PackedVector2Array()
	for k: int in CORNERS:
		rim.append(Vector2(50, 50) + Vector2.from_angle(TAU * k / CORNERS) * 50.0)
	var disc := Letters.piece(rim)
	for k: int in range(2, CORNERS):
		disc.faces.append_array(PackedInt32Array([0, k - 1, k]))
	return disc


# The same sign it had on its plate, without the rim.
static func _carve_sign(solid: Solid, perk: int) -> void:
	var disc := _disc()
	_fill(solid, _moved(disc, 0, 100.0, DARK * 0.5 - 50.0, 2.0 + LAYER), disc.faces, Look.INK)
	_inlay(solid, Icon.perk(perk), DRAWN, 0.0, 2.0 + LAYER * 2.0, Look.PAPER)


# A letter flat on top of something, this much of its size, this far up and this far in front.
static func _inlay(solid: Solid, letter: String, size: float, up: float, z: float, tone: Color) -> void:
	var glyph := Letters.glyph(letter)
	for piece: Letters.Piece in glyph.pieces:
		var corners := PackedVector3Array()
		for ring: int in piece.rings.size():
			for corner: Vector3 in _moved(piece, ring, glyph.width, 0.0, z):
				corners.append(Vector3(corner.x * size, corner.y * size + up, z))
		_fill(solid, corners, piece.faces, tone)


# Something solid with a flat face, a slope all around that, sides that show below it, and dark around everything. Its tint
# hardly shows on the dark. Something that doesn't stand up brings its own face, and what its rear looks like.
static func _carve(solid: Solid, piece: Letters.Piece, wide: float, top: Letters.Piece = null, rear: Letters.Piece = null) -> void:
	var board := PackedVector3Array()
	var face := PackedVector3Array()
	for ring: int in piece.rings.size():
		var dark := _moved(piece, ring, wide, RIM, 1.0)
		var edge := _moved(piece, ring, wide, 0.0, 2.0)
		var inner := _moved(top, ring, wide, 0.0, 2.0) if top else _moved(piece, ring, wide, -SLOPE, 2.0)
		# How far its sides go from each corner.
		var sides := PackedVector3Array()
		for k: int in edge.size():
			sides.append(Vector3(0, -DROP, 0))
		if rear:
			sides = _moved(rear, ring, wide, 0.0, 2.0)
			for k: int in edge.size():
				sides[k] -= edge[k]
		for k: int in edge.size():
			var next := (k + 1) % edge.size()
			var along := edge[next] - edge[k]
			var lit := 0.5 + 0.5 * Vector2(-along.y, along.x).normalized().dot(LIGHT)
			_side(solid, dark[k], dark[next], sides[k], sides[next], 1.0, Look.INK)
			_side(solid, edge[k], edge[next], sides[k], sides[next], 0.9, SIDES[1].lerp(SIDES[0], lit))
			solid.quad(edge[k], edge[next], inner[next], inner[k], SLOPES[1].lerp(SLOPES[0], lit))
		board.append_array(dark)
		face.append_array(inner)
	_fill(solid, board, piece.faces, Look.INK)
	_fill(solid, face, piece.faces, Color.WHITE)


# One outline of a piece around the middle of its letter, moved out by this much, at this depth. Here up is up.
static func _moved(piece: Letters.Piece, ring: int, wide: float, by: float, z: float) -> PackedVector3Array:
	var moved := PackedVector3Array()
	for k: int in piece.rings[ring].size():
		var corner := piece.rings[ring][k] + piece.miters[ring][k] * by
		moved.append(Vector3(corner.x - wide * 0.5, 50.0 - corner.y, z))
	return moved


# The side of an edge. It goes this far from the two ends of that, and back.
static func _side(solid: Solid, a: Vector3, b: Vector3, from_a: Vector3, from_b: Vector3, deep: float, tone: Color) -> void:
	var back := Vector3(0, 0, -deep)
	solid.quad(a, a + from_a + back, b + from_b + back, b, tone)


static func _fill(solid: Solid, corners: PackedVector3Array, faces: PackedInt32Array, tone: Color) -> void:
	for i: int in range(0, faces.size(), 3):
		var a := corners[faces[i]]
		var b := corners[faces[i + 1]]
		var c := corners[faces[i + 2]]
		if (c - a).cross(b - a).z > 0.0:
			solid.tri(a, b, c, tone)
		else:
			solid.tri(a, c, b, tone)
