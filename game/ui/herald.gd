extends "res://game/view/air.gd"
## What nobody may miss: how the map is about to change and who did that, and what somebody has just picked up. The words
## are solid letters that hang in front of the rock and behind everyone who fights, so they can be big and still hide nobody.
##
## The word about the map comes a second before it changes, where there's the least going on. Its letters light up one after
## the other until then, and it goes with a hint of what the world does now.

const Badge = preload("res://game/ui/badge.gd")
const Blade = preload("res://game/view/blade.gd")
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
# the arrows along the edges, and how far it stays below the choice of guns.
const TALL := 64.0
const BROAD := 560.0
const ROOM := Rect2(96, 126, 1088, 506)
const BELOW := 14.0
# It looks at this many places. It likes to be this far from everyone who fights, where they are now and where they'll be this
# soon. Then what it costs to hide a whole floor, to hang where there's no rock, because anybody can run through it there, and
# to be at the edge, if touching somebody costs 2.
const PLACES := Vector2i(5, 8)
const REACH := 140.0
const SOON := 0.3
const HIDES := 1.0
const OPEN := 1.5
const FAR := 0.5
# How far apart the points are that it knows the floors by, along them and from one to the next below it. Then how many points
# it looks at to know how much rock there is.
const GRAIN := Vector2(64, 16)
const PROBES := Vector2i(6, 3)
# The gap on either side of the icon. This and everything else about the letters is in hundredths of their height.
const APART := 24.0
# How long it takes to get there from whoever took the prize, and how much too big it gets on the way.
const FLIES := 0.25
const SWELLS := 0.2
# When the first and the last letter light up, as a share of the warning, how much each one jumps then and how fast that dies
# away.
const STARTS := 0.2
const ENDS := 0.95
const JUMPS := 0.3
const CALMS := 12.0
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
# How many corners it has, how wide the dark in it is, and how wide the sign on that. Then how far in front of each other the
# colors of a sign are.
const RING := "RING"
const CORNERS := 24
const DARK := 86.0
const DRAWN := 80.0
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


# One piece of the word about the map: what it is, how far its middle is from the middle of the word, its color, and for a letter
# how long it has been lit, or less than 0 before that.
class Cut extends RefCounted:
	var what := ""
	var at := 0.0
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
	# How wide it is, in hundredths of the height of its name, and how many pixels one of those takes.
	var wide := 0.0
	var size := 0.0
	# Where its middle is on the screen, once it has looked for a place.
	var at := Vector2.INF

	func box() -> Rect2:
		var half := Vector2(wide, 100.0 * ICON) * size * 0.5
		return Rect2(at - half, half * 2.0) if at.is_finite() else Rect2()


## Where the small icon of what a player has is on the screen, and where the skulls of everyone are who has just been knocked out.
var slot: Callable
var skulls: Callable
## The choice of guns under the score, while there is one.
var panel := Rect2()
## What it says about the map right now, or nothing.
var word := ""
var gifts: Array[Gift] = []
# Whether the picture still shows any of it.
var _hangs := false
var _shapes: Dictionary[String, Part] = {}
# What still has to be cut. That happens one a tick, so nothing stops when a word comes.
var _wanted: Array[String] = []
var _cuts: Array[Cut] = []
var _wide := 0.0
var _tall := TALL
# Where the middle of the word goes, once it has looked for a place.
var _place := Vector2.INF
var _effect: int = World.NORMAL
# Whether the map only changes back. Who changes it, or -1 if nobody does, and where they took the prize.
var _back := false
var _who := -1
var _from := Vector2.ZERO
var _age := 0.0
# How much longer a change without a warning stays up.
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
	for effect: int in range(1, World.size()):
		_want(words_for(effect) + Icon.world(effect))
	_want("BACK")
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


static func words_for(effect: int) -> String:
	return Rules.world_name(effect).trim_suffix(" WORLD")


func hear(kind: StringName, actor: int, at: Vector2, value: int) -> void:
	match kind:
		&"omen":
			if value:
				_announce(value, actor, at)
			elif Rules.world_name(_arena.world).ends_with(" WORLD"):
				# One that moves the world says so before it moves back: FLIP WORLD ends with FLIP BACK.
				_announce(_arena.world, -1, at, true)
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


## Somebody has picked something up. That hangs near them for a moment, with their stone and in their color. Then its icon goes to
## its place beside the stone over their head, or into them if it isn't kept there.
func give(id: int, icon: String, words: String, tone: Color, kept := true) -> void:
	gifts.assign(gifts.filter(func(old: Gift) -> bool: return old.id != id))
	var gift := Gift.new()
	gift.id = id
	gift.icon = icon
	gift.words = words
	gift.tone = tone
	gift.kept = kept
	gift.wide = 100.0 * Badge.ROOM[id] * OWNER + _width(icon) * ICON + Letters.width(words, 100.0) + APART * 2.0
	gift.size = minf(SIGN, LONG * 100.0 / gift.wide) / 100.0
	gifts.append(gift)


## Where the word about the map is on the screen, once it has found a place.
func box() -> Rect2:
	var half := Vector2(_wide, 100.0) * _tall / 200.0
	return Rect2(_place - half, half * 2.0) if word and _place.is_finite() else Rect2()


## Once a tick, when the camera and the markers have found their places.
func tick(dt: float, eye: Vector3) -> void:
	if not _series:
		return
	_eye = eye
	_arena = _series.arena
	if _wanted:
		_shape(_wanted.pop_back())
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
	_who = who
	_from = Fall.moved(_series, &"omen", who, -1, at)
	_age = 0.0
	_waits = 0.0
	_gone = -1.0
	_place = Vector2.INF
	word = words_for(effect) + (" BACK" if back else "")
	_cuts.clear()
	var pen := 0.0
	if who >= 0:
		pen = _add(_stone_of(who), 100.0 * Badge.ROOM[who], pen, Look.CREW[who][0]) + APART
	var icon := Icon.world(effect)
	pen = _add(icon, _width(icon), pen, Look.NEON_PINK) + APART
	var pens := Letters.layout(word)
	for i: int in word.length():
		if word[i] != " ":
			_add(word[i], _width(word[i]), pen + pens[i], UNLIT)
			_cuts[-1].letter = true
	_wide = pen + pens[-1]
	for cut: Cut in _cuts:
		cut.at -= _wide * 0.5
	_tall = minf(TALL, BROAD * 100.0 / _wide)


# Adds a piece to the word and tells where it ends.
func _add(what: String, wide: float, from: float, tone: Color) -> float:
	var cut := Cut.new()
	cut.what = what
	cut.at = from + wide * 0.5
	cut.tone = tone
	_cuts.append(cut)
	return from + wide


# How much of the warning is over.
func _share() -> float:
	if _gone >= 0.0 or _waits > 0.0:
		return 1.0
	var left := _arena.world_left if _back else _series.coming_in
	return clampf(1.0 - left / Series.HEADS_UP, 0.0, 1.0)


# Where something this big is furthest from everyone who fights, and hides as little as it can of what they stand on. What a
# player has picked up stays near them, and the word about the map near the middle.
func _emptiest(half: Vector2, id := -1) -> Vector2:
	var others := _others()
	var room := ROOM
	var near := Rect2(Arena.SCREEN * 0.5, Vector2.ZERO)
	var pull := FAR / (Arena.SCREEN.x * 0.5)
	if id >= 0:
		near = _figure(_body(id))
		room = Rect2((near.get_center() - AROUND * 0.5).clamp(SPACE.position, SPACE.end - AROUND), AROUND)
		near = near.grow_individual(half.x, half.y, half.x, half.y)
		pull = 1.0 / REACH
		others.append(panel)
	elif panel.has_area():
		room = room.grow_side(SIDE_TOP, minf(0.0, room.position.y - panel.end.y - BELOW))
	var floors := _floors(room)
	room = room.grow_individual(-half.x, -half.y, -half.x, -half.y)
	var best := room.get_center()
	var least := INF
	for row: int in PLACES.y:
		for column: int in PLACES.x:
			var at := room.position + room.size * Vector2(column, row) / Vector2(PLACES - Vector2i.ONE)
			var cost := pull * _apart(Rect2(at, Vector2.ZERO), near) + _cost(Rect2(at - half, half * 2.0), others, floors)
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
	cost += OPEN * _open(space)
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
	return Rect2(_middle(body, late) - half, half * 2.0).grow(8.0).grow_side(over, 34.0)


func _middle(body: Fighter, late := 0.0) -> Vector2:
	return _arena.on_screen(body.center() + Fall.shift(body) + body.velocity * late)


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
		# Nothing comes of it any more.
		_effect = World.NORMAL
		_gone = 0.0
	elif _waits > 0.0:
		_waits -= dt
		if _waits <= 0.0:
			_gone = 0.0
	if _gone >= (RESTS if still else LEAVES):
		word = ""
		_cuts.clear()
		return
	var share := _share()
	var letters := _cuts.filter(func(cut: Cut) -> bool: return cut.letter)
	for k: int in letters.size():
		var cut: Cut = letters[k]
		if cut.lit >= 0.0:
			cut.lit += dt
		elif share >= lerpf(STARTS, ENDS, float(k) / maxi(1, letters.size() - 1)):
			cut.lit = 0.0
	if not _place.is_finite() or (panel.has_area() and panel.intersects(box())):
		_place = Vector2.INF
		_place = _emptiest(Vector2(_wide, 100.0) * _tall / 200.0)
	var flown := 1.0 if still else minf(1.0, _age / FLIES)
	var eased := 1.0 - pow(1.0 - flown, 3.0)
	var middle := _place
	if _who >= 0:
		middle = _arena.on_screen(_from).lerp(middle, eased)
	var size := _tall / 100.0 * eased * (1.0 + SWELLS * sin(PI * flown))
	for i: int in _cuts.size():
		var cut := _cuts[i]
		var at := middle + Vector2(cut.at * size, 0)
		_pose(i, at)
		var lit := cut.lit >= 0.0
		var jump := JUMPS * exp(-CALMS * cut.lit) if lit and not still else 0.0
		at = middle.lerp(at, _left) + _aside - Vector2(0, 30.0 * jump)
		_hang(cut.what, at, _grown * size * _left * (1.0 + jump), _turn, LIT if lit else cut.tone)


# How a piece of the word at this point has moved since the map changed: a hint of what the world does now.
func _pose(i: int, at: Vector2) -> void:
	_aside = Vector2.ZERO
	_turn = Basis.IDENTITY
	_grown = Vector2.ONE
	_left = 1.0
	if _gone < 0.0 or _flat.still:
		return
	var share := _gone / LEAVES
	var way := _arena.turn.way if _arena.turn else _arena.way
	_left = 1.0 - smoothstep(0.5, 1.0, share)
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
			_turn = Basis(Vector3.UP, PI * 0.5 * share * way)
		World.ROLL:
			var from := at - Arena.SCREEN * 0.5
			var over := PI * 0.2 * share * way
			_aside = from.rotated(over) - from
			_turn = Basis(Vector3.BACK, -over)
			_left = 1.0 - share
		World.TILT:
			_turn = Basis(Vector3.RIGHT, -PI * 0.5 * share)


# What somebody has picked up: its icon bursts out of them and flies to the nearest place where nobody is, and their stone and its
# name pop up beside it there. In the end all of it goes into the icon, and that flies to its place.
func _hand_over(dt: float) -> void:
	var still := _flat.still
	for gift: Gift in gifts.duplicate():
		gift.age += dt
		var over := gift.age - STAYS
		if over >= (0.0 if still else FOLDS + LANDS) or not _fights(gift.id):
			gifts.erase(gift)
			continue
		if not gift.at.is_finite():
			gift.at = _emptiest(Vector2(gift.wide, 100.0 * ICON) * gift.size * 0.5, gift.id)
		var color: Color = Look.CREW[gift.id][0]
		var holder := _middle(_body(gift.id))
		var come := 1.0 if still else 1.0 - pow(1.0 - minf(1.0, gift.age / COMES), 3.0)
		var folded := smoothstep(0.0, FOLDS, over)
		var gone := pow(clampf((over - FOLDS) / LANDS, 0.0, 1.0), 2.0)
		# From left to right: their stone, the icon, the name.
		var left := gift.at - Vector2(gift.wide * 0.5 * gift.size, 0)
		var own: float = 100.0 * Badge.ROOM[gift.id] * OWNER
		var wide := _width(gift.icon) * ICON
		var middle := left + Vector2((own + APART + wide * 0.5) * gift.size, 0)
		var pens := Letters.layout(gift.words)
		for i: int in range(-1, gift.words.length()):
			var what := gift.words[i] if i >= 0 else _stone_of(gift.id)
			var popped := 1.0 if still else clampf((gift.age - OPENS - (i + 1) * NEXT) / POPS, 0.0, 1.0)
			if what == " " or not popped or folded == 1.0:
				continue
			var from: float = own + wide + APART * 2.0 + pens[i] + _width(what) * 0.5 if i >= 0 else own * 0.5
			var at := left + Vector2(from * gift.size, 0)
			var grown := smoothstep(0.0, 1.0, popped) * (1.0 + 0.5 * sin(PI * popped)) * (1.0 - folded) * (1.0 if i >= 0 else OWNER)
			_hang(what, at.lerp(middle, folded), Vector2.ONE * gift.size * grown, Basis.IDENTITY, color)
		var icon := holder.lerp(middle, come)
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


# In hundredths of its height. Stones and signs have two letters.
static func _width(what: String) -> float:
	return 100.0 if what.length() > 1 else Letters.glyph(what).width


# A letter, an icon, a player's stone or the sign of a power-up for the sword.
static func _mesh(what: String) -> ArrayMesh:
	if what not in _meshes:
		var solid := Solid.new()
		if what == RING:
			_carve(solid, _disc(), 100.0)
		elif what.begins_with("P") and what.length() > 1:
			_carve_stone(solid, int(what[1]) - 1)
		elif what.length() > 1:
			_carve_sign(solid, int(what[1]) as Perks.Perk)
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
	var number := Letters.glyph(str(id + 1))
	for piece: Letters.Piece in number.pieces:
		var corners := PackedVector3Array()
		for ring: int in piece.rings.size():
			for corner: Vector3 in _moved(piece, ring, number.width, 0.0, 2.2):
				corners.append(Vector3(corner.x * NUMBER, corner.y * NUMBER - 50.0 * Badge.MIDDLE[id], corner.z))
		_fill(solid, corners, piece.faces, Look.INK)


static func _disc() -> Letters.Piece:
	var rim := PackedVector2Array()
	for k: int in CORNERS:
		rim.append(Vector2(50, 50) + Vector2.from_angle(TAU * k / CORNERS) * 50.0)
	var disc := Letters.piece(rim)
	for k: int in range(2, CORNERS):
		disc.faces.append_array(PackedInt32Array([0, k - 1, k]))
	return disc


# The same sign it had on its plate, without the rim.
static func _carve_sign(solid: Solid, perk: Perks.Perk) -> void:
	var disc := _disc()
	var layer := 2.0 + LAYER
	_fill(solid, _moved(disc, 0, 100.0, DARK * 0.5 - 50.0, layer), disc.faces, Look.INK)
	var drawn := Blade.sign_of(perk, Look.PAPER).surface_get_arrays(0)
	var points: PackedVector2Array = drawn[Mesh.ARRAY_VERTEX]
	var tones: PackedColorArray = drawn[Mesh.ARRAY_COLOR]
	var corners: PackedInt32Array = drawn[Mesh.ARRAY_INDEX]
	var last := Color.TRANSPARENT
	for i: int in range(0, corners.size(), 3):
		var flat := PackedVector3Array()
		for k: int in 3:
			# What glows around it is see-through, which nothing here can be.
			if tones[corners[i + k]].a > 0.9:
				flat.append(Vector3(points[corners[i + k]].x, -points[corners[i + k]].y, 0) * DRAWN)
		if flat.size() < 3:
			continue
		var tone := tones[corners[i]]
		if tone != last:
			layer += LAYER
			last = tone
		for k: int in 3:
			flat[k].z = layer
		_fill(solid, flat, PackedInt32Array([0, 1, 2]), tone)


# Something solid with a flat face, a slope all around that, sides that show below it, and dark around everything. Its tint
# hardly shows on the dark.
static func _carve(solid: Solid, piece: Letters.Piece, wide: float) -> void:
	var board := PackedVector3Array()
	var face := PackedVector3Array()
	for ring: int in piece.rings.size():
		var dark := _moved(piece, ring, wide, RIM, 1.0)
		var edge := _moved(piece, ring, wide, 0.0, 2.0)
		var inner := _moved(piece, ring, wide, -SLOPE, 2.0)
		for k: int in edge.size():
			var next := (k + 1) % edge.size()
			var along := edge[next] - edge[k]
			var lit := 0.5 + 0.5 * Vector2(-along.y, along.x).normalized().dot(LIGHT)
			_side(solid, dark[k], dark[next], 1.0, Look.INK)
			_side(solid, edge[k], edge[next], 0.9, SIDES[1].lerp(SIDES[0], lit))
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


# The side of an edge, which goes back and down.
static func _side(solid: Solid, a: Vector3, b: Vector3, deep: float, tone: Color) -> void:
	var back := Vector3(0, -DROP, -deep)
	solid.quad(a, a + back, b + back, b, tone)


static func _fill(solid: Solid, corners: PackedVector3Array, faces: PackedInt32Array, tone: Color) -> void:
	for i: int in range(0, faces.size(), 3):
		var a := corners[faces[i]]
		var b := corners[faces[i + 1]]
		var c := corners[faces[i + 2]]
		if (c - a).cross(b - a).z > 0.0:
			solid.tri(a, b, c, tone)
		else:
			solid.tri(a, c, b, tone)
