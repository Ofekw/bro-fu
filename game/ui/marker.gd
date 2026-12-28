extends "res://game/ui/spread.gd".Row
## A fighter's name tag, over their head for the whole match.
##
## The stone says who: their color, their outline and their number. Beside it is their kit: the
## gun when it isn't the one everyone has, then a sliver for each shot, a red cross or a fist for
## none, the gold, or a skull once they're out. The stone of whoever did that points at the skull, and what
## did it from far away stands between them. In sudden death everybody has a small white skull there: one hit is the end.

const Badge = preload("res://game/ui/badge.gd")
const Icon = preload("res://game/ui/icons.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Type = preload("res://game/ui/type.gd")

enum Holds { NOTHING, SHOTS, FISTS, GOLD, SKULL, JAWS, SWORD, DOOM }

# All in screen pixels at full size. Half the stone's height, then the dark edge around it and
# the light rim inside that.
const STONE := 7.5
const EDGE := 3.2
const RIM := 1.5
const TALL := (STONE + EDGE) * 2.0
# How much of the stone is flat. Of a hollow one only a line is left: how far it reaches past the stone, and how thick it is.
const FACE := 0.78
const SWELL := 2.2
const SHELL := 2.7
# Air between the stone and its kit, and the dark edge around everything in the kit.
const GAP := 3.4
const LINE := 2.2
# Half the height of a shot, the way from one to the next, and the most a full gun spreads out.
const SHOT := 5.6
const STEP := 8.6
const MOST := 72.0
# How big the stone still is once the marker has drawn in to it, how tall its number is as a share of half the stone,
# and how tall on that small one.
const SNUG := 0.84
const NUMBER := 1.2
const LOUD := 1.45
# How much lighter the shots are than their fighter, so they still count in front of one.
const LIT := 0.4
# How far the row jumps back as a shot leaves it.
const KICK := 2.5
# The icon of a gun, the dark plate it lies on, and the air between that and the shots.
const ICON := 13.0
const PLATE := 16.0
const SPLIT := 3.0
const EMPTY := Vector2(17, 9)
# A fist, the empty gun beside it for as long as they have one to throw, and the air between them.
const FIST := 15.0
const SPARE := 14.0
# The fist of somebody whose sword is gone. It's bigger, because it says that the next cut kills them.
const EXPOSED := 18.0
# The skull beside everybody in sudden death. It's white and next to their stone, so nobody takes them for out.
const DOOM := 18.0
const BESIDE := 4.0
const GOLD := 13.0
# The golden sword, for whoever has it. It's as tall as a skull, because everyone is after them.
const SWORD := 24.0
# Or a crown on their stone instead: how tall, and how deep it sits on that.
const REGAL := 22.0
const SITS := 3.0
const SKULL := 22.0
# With swords there's only this one, so big that nobody can miss it from the couch, with their number on its forehead: how
# tall that is, and how far below the top. On its left is the stone of whoever did it, this much bigger than usual, so it
# reads like a sentence. How far each of them is from the middle, and half the room they take together.
const LONE := 42.0
const BROW := Vector2(11.0, 3.0)
const LARGE := 1.5
const APART := Vector2(-25.0, 17.0)
const PAIR := Vector2(44.0, 24.0)
# A mouth full of teeth, and the dark edge around the signs that have to stand out on their own.
const JAWS := Vector2(26, 20)
const BOLD := 2.6
# The cross on the skull of someone who can't come back: how tall it is, where its middle is from the skull's, and how far
# it sticks out, dark edge and all.
const CROSS := 13.0
const CORNER := Vector2(9, 7)
const OVER := 8.0
# What knocked them out, beside the skull, and how much bigger the gold is there than in somebody's hands.
const CAUSE := 19.0
const NUGGET := 1.25
# The stone of whoever knocked them out has a beak that points at the skull: how long it is, the air in front of it,
# and how long that stone takes to go.
const BEAK := 5.0
const AIR := 5.0
const LEAVES := 0.1
# The beak of a small stone: half as wide as this at the middle of the stone and as this at its tip, and the least and the
# most it sticks out on the way to its fighter.
const ROOT := 9.5
const TIP := 0.8
const POINTS := Vector2(8.0, 20.0)
# A bar of gold, one unit high: all of it, then its front, its top and its end.
const BAR := [Vector2(-0.85, 0.5), Vector2(-0.68, -0.12), Vector2(-0.38, -0.5), Vector2(0.5, -0.5), Vector2(0.85, 0.08), Vector2(0.45, 0.5)]
const FACES := [
	[Vector2(-0.85, 0.5), Vector2(-0.68, -0.12), Vector2(0.28, -0.12), Vector2(0.45, 0.5)],
	[Vector2(-0.68, -0.12), Vector2(-0.38, -0.5), Vector2(0.5, -0.5), Vector2(0.28, -0.12)],
	[Vector2(0.28, -0.12), Vector2(0.5, -0.5), Vector2(0.85, 0.08), Vector2(0.45, 0.5)],
]
const SPENT := 0.16
const LOADED := 0.30
const FLASH := 0.22

# Cut once and kept, because every tag is drawn again each tick.
static var _stones: Dictionary[Vector2i, ArrayMesh] = {}
static var _rows: Dictionary[Vector3i, ArrayMesh] = {}
static var _slivers: Dictionary[int, ArrayMesh] = {}
static var _rings: Dictionary[int, ArrayMesh] = {}
static var _beaks: Dictionary[int, ArrayMesh] = {}
static var _mouths: Dictionary[int, ArrayMesh] = {}
static var _dark: ArrayMesh
static var _none: ArrayMesh
static var _gold: ArrayMesh
static var _golden: ArrayMesh
static var _glint: ArrayMesh

var id := 0
var zoom := 1.0
# How much bigger the stone and the icon of the gun are, for when they need to find themselves.
var grow := 1.0
var holds := Holds.SHOTS
var ammo := 0
var capacity := 1
# Whether someone down to their fists still has the empty gun.
var gun_left := false
# Whether their sword is out of their hand, so the next cut kills them. Nothing may hide that.
var exposed := false
# Who has just knocked it out of there, and how much longer that's news. Their stone is on the left of this one and points at it,
# so it reads the same way as beside a skull.
var thief := -1
var taken := 0.0
# The icon of their gun, when it's worth showing. The last one stays while its place closes.
var power := "":
	set(value):
		power = value
		if value:
			_icon = value
# Who knocked them out, if anyone did, and how much longer that shows.
var by := -1
var told := 0.0
# The icon of what they did it with, if nobody could see that from where it happened.
var cause := ""
# Their head hops on. Its skull only stays for as long as it says who did that.
var hops := false
# Nothing is left of the marker but a big skull, and whoever did it.
var lone := false
# Nobody can bring that head home any more, so its skull stays and has a cross on it.
var ended := false
# They don't breathe: back as a zombie, or about to be. Their stone is just an outline.
var hollow := false
# The light rim goes out while their dash comes back.
var rim := true
# How solid the kit is.
var seen := 1.0
# How far it has drawn in to just its stone, from 0 to 1, and half the room it takes on screen before and after that.
# While it says who knocked them out or what they have become, all of it stays, only smaller.
var tight := 0.0
var full := Vector2.ZERO
var snug := Vector2.ZERO
# Where its fighter is on screen, and how far it is from the middle of the stone to there or to a face on the way. The small
# stone has a beak that points there.
var owner := Vector2.ZERO
var near := 0.0
var spent := 0.0
var loaded := 0.0
# Shots before the last refill, so the new ones can pop.
var kept := 0
var flash := 0.0
# How much too big the newest thing in the kit still is.
var bump := 0.0
# How far the shots have moved over for the gun's icon.
var opened := 0.0
# How far the stone is from its place in the tag, and that place, from the middle of the tag.
var _shift := 0.0
var _start := INF
# From the middle of the stone to the start of the shots.
var _kit := 0.0
# How far a crown sticks out over the stone. That belongs to the tag, so nothing else gets in its way.
var _crest := 0.0
var _still := false
var _time := 0.0
var _icon := ""


func _init(player := 0) -> void:
	id = player


func take(shots: int) -> void:
	if not _still and shots < ammo:
		spent = SPENT
	elif not _still and shots > ammo:
		kept = ammo
		loaded = LOADED
	ammo = shots


func tick(dt: float, still := false) -> void:
	_still = still
	_time = 0.0 if still else _time + dt
	spent = 0.0 if still else maxf(0.0, spent - dt)
	loaded = 0.0 if still else maxf(0.0, loaded - dt)
	flash = 0.0 if still else maxf(0.0, flash - dt)
	bump = 0.0 if still else bump * exp(-dt * 14.0)
	told = maxf(0.0, told - dt)
	taken = maxf(0.0, taken - dt)
	_shift *= exp(-dt * 25.0)


# Works out how much room it takes. The stone and the shots that are left stay where they were
# when the kit changes, then slide until the whole tag is back over the middle.
func measure(dt := INF) -> void:
	if lone:
		var room := PAIR if by >= 0 else Vector2(Type.width(Icon.SKULL, LONE), LONE) * 0.5 + Vector2.ONE * BOLD
		half = room * (1.0 + bump) * zoom
		full = half
		snug = half
		return
	opened = lerpf(opened, float(power != ""), 1.0 if _still else 1.0 - exp(-dt * 25.0))
	var left := (STONE * 1.2 + EDGE) * grow
	if taken > 0.0:
		left = _robber() + STONE * 1.2 + EDGE
	_kit = STONE * Badge.ROOM[id] * grow + GAP + (PLATE * grow + SPLIT) * opened
	var wide := _width()
	var right := _kit + wide + EDGE if wide > 0.0 or power != "" else left
	if tells():
		right = _culprit() + STONE * 1.2 + EDGE
	var tall := maxf(TALL * grow, SKULL + EDGE if holds == Holds.SKULL or holds == Holds.JAWS else 0.0)
	var crest := REGAL - SITS + BOLD if holds == Holds.SWORD and Rays.crowned() else 0.0
	_crest = crest if _still else lerpf(_crest, crest, 1.0 - exp(-dt * 25.0))
	var size := zoom / lerpf(1.0, SNUG, tight)
	full = Vector2(left + right, tall + _crest) * 0.5 * size
	snug = (full if _stays() else Vector2(left, (TALL * grow + _crest) * 0.5) * size) * SNUG
	var shut := _shut()
	right = lerpf(right, left, shut)
	half = Vector2(left + right, lerpf(tall, TALL * grow, shut) + _crest) * 0.5 * zoom
	var start := (left - right) * 0.5
	_shift = 0.0 if _still or is_inf(_start) else _shift + _start - start
	_start = start


# How much room the kit takes after the icon of the gun.
func _width() -> float:
	match holds:
		Holds.SHOTS:
			return _slot(id, capacity, ammo - 1) + SHOT * Badge.ROOM[id] * 0.5 if ammo else EMPTY.x
		Holds.FISTS:
			return Type.width(Icon.FIST, _fist()) + (BESIDE + Type.width(Icon.GUN, SPARE) if gun_left else 0.0)
		Holds.GOLD:
			return GOLD * 1.7
		Holds.SWORD:
			return 0.0 if Rays.crowned() else SWORD
		Holds.JAWS:
			return JAWS.x
		Holds.DOOM:
			return Type.width(Icon.SKULL, DOOM)
		Holds.SKULL:
			return Type.width(Icon.SKULL, SKULL) + (OVER if ended else 0.0) + (BESIDE + _cause() if cause and tells() else 0.0)
	return 0.0


func _fist() -> float:
	return EXPOSED if exposed else FIST


# A bite is the same open mouth that hangs beside a zombie, in the color of whoever bit them, and the gold is the bar itself.
func _cause() -> float:
	return JAWS.x if cause == Icon.JAWS else GOLD * 1.7 * NUGGET if cause == Icon.GOLD else Type.width(cause, CAUSE)


# Whether it says who knocked them out, and how far that stone is from theirs, from middle to middle.
func tells() -> bool:
	return by >= 0 and told > 0.0


# Whether it says what somebody has become: a zombie, a head that nobody can bring home, somebody the next cut kills, or the
# one with the golden sword, who everybody is after.
func lasts() -> bool:
	return ended or holds == Holds.JAWS or holds == Holds.DOOM or holds == Holds.SWORD or (exposed and holds == Holds.FISTS)


# Whether what's beside the stone is too important to go when the tag draws in.
func _stays() -> bool:
	return tells() or lasts() or taken > 0.0


# How much of everything beside the stone is gone because the tag has drawn in.
func _shut() -> float:
	return 0.0 if _stays() else tight


# How far from this stone the one is of whoever knocked their sword away, from middle to middle.
func _robber() -> float:
	return STONE * Badge.ROOM[id] * grow + AIR + BEAK + STONE * Badge.ROOM[thief]


func _culprit() -> float:
	return _kit + _width() + AIR + BEAK + STONE * Badge.ROOM[by]


# Where it is on screen, and the part that may fade.
func box() -> Rect2:
	return Rect2(at - half, half * 2.0)


func kit() -> Rect2:
	var from := (_start + STONE * grow) * zoom
	return Rect2(at.x + from, at.y - half.y, half.x - from, half.y * 2.0)


# Where the stone is on screen, and where the icon of their gun lies.
func stone() -> Vector2:
	return at + Vector2(_start + _shift, _crest * 0.5) * zoom


func gun() -> Vector2:
	return stone() + Vector2((STONE * Badge.ROOM[id] + PLATE * 0.5) * grow + GAP, 0) * zoom


# Where one of their shots lies.
func shot(place: int) -> Vector2:
	return stone() + Vector2(_kit + _slot(id, capacity, place), 0) * zoom


# "strength" fades all of it, stone included.
func draw(on: CanvasItem, strength := 1.0) -> void:
	if lone:
		var size := zoom * (1.0 + bump)
		var dark := Color(Look.INK, strength * seen)
		var middle := at
		if by >= 0:
			var tall := STONE * NUMBER
			middle.x += APART.y * size
			on.draw_set_transform(at + Vector2(APART.x * size, 0), 0.0, Vector2.ONE * size * LARGE)
			on.draw_mesh(_beaked(by, 1.0), null, Transform2D.IDENTITY, Color(1, 1, 1, strength * seen))
			Type.draw(on, str(by + 1), Vector2(0, STONE * Badge.MIDDLE[by] - tall * 0.5), tall, dark, Type.MID)
		on.draw_set_transform(middle, 0.0, Vector2.ONE * size)
		Type.draw(on, Icon.SKULL, Vector2(0, -LONE * 0.5), LONE, Color(Look.CREW[id][0], strength * seen), Type.MID, BOLD, dark)
		Type.draw(on, str(id + 1), Vector2(0, BROW.y - LONE * 0.5), BROW.x, dark, Type.MID)
		on.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var open := 1.0 - _shut()
	var light := Color(1, 1, 1, strength * seen * open)
	# Who did it can be read until the very end. Then it shrinks away and leaves the stone of a head that's still in it.
	var leaves := minf(1.0, told / LEAVES) if hops else 1.0
	if holds == Holds.SKULL and not hops:
		# Nothing about someone who's out has to stay in front.
		strength = light.a
	var tint := Color(Look.CREW[id][0], light.a)
	on.draw_set_transform(stone(), 0.0, Vector2(zoom, zoom))
	var side := _width() * 0.5
	var middle := Vector2(_kit + side, 0)
	var ink := Color(Look.INK, light.a)
	match holds:
		Holds.SHOTS:
			_shots(on, middle, light)
		Holds.FISTS:
			var fist := _fist()
			on.draw_set_transform(stone() + middle * zoom, 0.0, Vector2.ONE * zoom * (1.0 + bump))
			Type.draw(on, Icon.FIST, Vector2(-side, -fist * 0.5), fist, tint, Type.LEFT, BOLD if exposed else LINE, ink)
			if gun_left:
				Type.draw(on, Icon.GUN, Vector2(side, -SPARE * 0.5), SPARE, Color(Look.WARNING, light.a), Type.RIGHT, LINE, ink)
		Holds.SWORD when Rays.crowned():
			Type.draw(on, Icon.CROWN, Vector2(0, SITS - (STONE + EDGE) * grow - REGAL), REGAL, Color(Look.GOLD[1], light.a), Type.MID, BOLD, ink)
		Holds.GOLD, Holds.SWORD:
			middle.y = 1.2 * sin(_time * 5.0)
			on.draw_mesh(_bar() if holds == Holds.GOLD else _blade(), null, Transform2D(0, middle), light)
			var glint := pow(maxf(0.0, sin(_time * 3.4)), 6.0)
			on.draw_mesh(_star(), null, Transform2D(0, Vector2(glint, glint), 0, middle + Vector2(5.0, -5.5)), light)
		Holds.JAWS:
			on.draw_mesh(_mouth(id), null, Transform2D(0, Vector2.ONE * (1.0 + bump), 0, middle), light)
		Holds.DOOM:
			on.draw_set_transform(stone() + middle * zoom, 0.0, Vector2.ONE * zoom * (1.0 + bump))
			Type.draw(on, Icon.SKULL, Vector2(-side, -DOOM * 0.5), DOOM, Color(Look.PAPER, light.a), Type.LEFT, BOLD, ink)
		Holds.SKULL:
			on.draw_set_transform(stone() + middle * zoom, 0.0, Vector2.ONE * zoom * (1.0 + bump) * (1.0 if ended else leaves))
			Type.draw(on, Icon.SKULL, Vector2(-side, -SKULL * 0.5), SKULL, Color(Look.PAPER, light.a) if ended else tint, Type.LEFT,
				BOLD if ended else LINE, ink)
			if ended:
				var corner := Vector2(Type.width(Icon.SKULL, SKULL) * 0.5 - side, -CROSS * 0.5) + CORNER
				Type.draw(on, Icon.CROSS, corner, CROSS, tint, Type.MID, BOLD, ink)
			if tells() and cause == Icon.JAWS:
				on.draw_mesh(_mouth(by), null, Transform2D(0, Vector2(side - JAWS.x * 0.5, 0)), light)
			elif tells() and cause == Icon.GOLD:
				on.draw_mesh(_bar(), null, Transform2D(0, Vector2.ONE * NUGGET, 0, Vector2(side - _cause() * 0.5, 0)), light)
			elif tells() and cause:
				Type.draw(on, cause, Vector2(side, -CAUSE * 0.5), CAUSE, Color(Look.CREW[by][0], light.a), Type.RIGHT, LINE, ink)
	if opened > 0.2:
		on.draw_set_transform(gun(), 0.0, Vector2.ONE * zoom * grow * opened * (1.0 + bump))
		on.draw_mesh(_plate(), null, Transform2D.IDENTITY, light)
		Type.draw(on, _icon, Vector2(0, -ICON * 0.5), ICON, tint, Type.MID)
	var points := tight > 0.0
	if points:
		# Between the dark edge of the stone and the stone itself, so the two are one shape.
		var way := (owner - stone()).angle()
		var least := STONE * 1.2 + POINTS.x
		var long := Vector2(tight * clampf((near / (zoom * grow) - LINE) / least, 1.0, (STONE * 1.2 + POINTS.y) / least), 1.0) * zoom * grow
		on.draw_set_transform(stone(), way, long)
		on.draw_mesh(_beak(id, true), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
		on.draw_set_transform(stone(), 0.0, Vector2.ONE * zoom * grow)
		on.draw_mesh(_edge(id), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
		on.draw_set_transform(stone(), way, long)
		on.draw_mesh(_beak(id, false), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
	on.draw_set_transform(stone(), 0.0, Vector2.ONE * zoom * grow)
	on.draw_mesh(_stone(id, rim, hollow, points), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
	if flash > 0.0:
		var share := flash / FLASH
		on.draw_mesh(_ring(id), null, Transform2D(0, Vector2.ONE * (1.6 - 0.6 * share), 0, Vector2.ZERO), Color(Look.HOT, share * strength))
	var tall := STONE * lerpf(NUMBER, LOUD, tight)
	var number := Look.PAPER if hollow else Look.INK
	Type.draw(on, str(id + 1), Vector2(0, STONE * Badge.MIDDLE[id] - tall * 0.5), tall, Color(number, strength), Type.MID)
	if tells():
		_draw_other(on, by, _culprit(), -1.0, leaves, strength)
	if taken > 0.0:
		_draw_other(on, thief, -_robber(), 1.0, minf(1.0, taken / LEAVES), strength)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


# The stone of somebody else this far to the right of this one, with a beak to that side, this much of its size.
func _draw_other(on: CanvasItem, who: int, away: float, side: float, size: float, strength: float) -> void:
	var tall := STONE * NUMBER
	on.draw_set_transform(stone() + Vector2(away * zoom, 0), 0.0, Vector2.ONE * zoom * size)
	on.draw_mesh(_beaked(who, side), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
	Type.draw(on, str(who + 1), Vector2(0, STONE * Badge.MIDDLE[who] - tall * 0.5), tall, Color(Look.INK, strength), Type.MID)


func _shots(on: CanvasItem, middle: Vector2, light: Color) -> void:
	if ammo:
		on.draw_mesh(_row(id, capacity, ammo), null, Transform2D(0, Vector2(_kit - KICK * spent / SPENT, 0)), light)
	else:
		var size := 1.0 + 0.35 * spent / SPENT + 0.06 * sin(_time * 11.0)
		on.draw_mesh(_nothing(), null, Transform2D(0, Vector2(size, size), 0, middle), light)
	if loaded > 0.0:
		var share := loaded / LOADED
		for shot: int in range(kept, ammo):
			var spot := Transform2D(0, Vector2.ONE * (1.0 + 0.7 * share * share), 0, Vector2(_kit + _slot(id, capacity, shot), 0))
			on.draw_mesh(_sliver(id), null, spot, Color(Look.HOT, light.a * share))


# From the start of the shots to the middle of one of them.
static func _slot(player: int, most: int, shot: int) -> float:
	return SHOT * Badge.ROOM[player] * 0.5 + minf(STEP, MOST / most) * shot


# "bare" leaves out the dark edge.
static func _stone(player: int, lit: bool, empty := false, bare := false) -> ArrayMesh:
	var key := Vector2i(player, (2 if empty else int(lit)) + 3 * int(bare))
	if not _stones.has(key):
		var ring := Badge.ring(player, Vector2.ZERO, STONE)
		var sheet := Pen.Sheet.new()
		if not bare:
			sheet.fill(ring, [Look.INK], EDGE)
		elif empty:
			sheet.fill(ring, [Look.INK], RIM)
		if empty:
			sheet.frame(Badge.ring(player, Vector2.ZERO, STONE + SWELL), Look.CREW[player][0], SHELL)
		else:
			if lit:
				sheet.fill(ring, [Look.PAPER], RIM)
			sheet.gem(ring, Look.CREW[player][0], Look.CREW[player][1])
			sheet.fill(Transform2D(0, Vector2(FACE, FACE), 0, Vector2.ZERO) * ring, [Look.CREW[player][0]])
		_stones[key] = sheet.bake()
	return _stones[key]


# Lips in a player's color, wide open, and teeth that bite.
static func _mouth(player: int) -> ArrayMesh:
	if not _mouths.has(player):
		var half := JAWS * 0.5
		var lips := Transform2D(0, half, 0, Vector2.ZERO) * PackedVector2Array([Vector2(-1, -0.45), Vector2(-0.6, -1), Vector2(0.6, -1),
			Vector2(1, -0.45), Vector2(1, 0.45), Vector2(0.6, 1), Vector2(-0.6, 1), Vector2(-1, 0.45)])
		var sheet := Pen.Sheet.new()
		sheet.fill(lips, [Look.INK], BOLD)
		sheet.fill(lips, [Look.CREW[player][0]])
		var inside := Vector2(0.8, 0.72)
		sheet.fill(Transform2D(0, inside, 0, Vector2.ZERO) * lips, [Look.INK])
		var gums := half.y * inside.y
		for tooth: int in 5:
			# Three from above, and two from below between them.
			var down := 1.0 if tooth % 2 == 0 else -1.0
			var root := Vector2((tooth - 2) * 3.2, -gums * down)
			sheet.fill(PackedVector2Array([root - Vector2(3.1, 0), root + Vector2(0, (7.0 if down > 0.0 else 6.0) * down), root + Vector2(3.1, 0)]), [Look.PAPER])
		_mouths[player] = sheet.bake()
	return _mouths[player]


static func _ring(player: int) -> ArrayMesh:
	if not _rings.has(player):
		var sheet := Pen.Sheet.new()
		sheet.frame(Badge.ring(player, Vector2.ZERO, STONE + EDGE), Color.WHITE, 2.4)
		_rings[player] = sheet.bake()
	return _rings[player]


# The dark edge of a stone, and the beak it has in a scrum: that one's own dark edge, or what's inside.
static func _edge(player: int) -> ArrayMesh:
	var key := Vector2i(player, 6)
	if not _stones.has(key):
		var sheet := Pen.Sheet.new()
		sheet.fill(Badge.ring(player, Vector2.ZERO, STONE), [Look.INK], EDGE)
		_stones[key] = sheet.bake()
	return _stones[key]


static func _beak(player: int, dark: bool) -> ArrayMesh:
	var key := Vector2i(player, 7 + int(dark))
	if not _stones.has(key):
		var sheet := Pen.Sheet.new()
		var tip := STONE * 1.2 + POINTS.x
		var beak := PackedVector2Array([Vector2(tip, -TIP), Vector2(tip, TIP), Vector2(0, ROOT), Vector2(0, -ROOT)])
		sheet.fill(beak, [Look.INK if dark else Look.CREW[player][0]], LINE if dark else 0.0)
		_stones[key] = sheet.bake()
	return _stones[key]


# A player's stone with a beak on its left, or on its right if "side" is 1.
static func _beaked(player: int, side := -1.0) -> ArrayMesh:
	var key := player if side < 0.0 else player + Look.CREW.size()
	if not _beaks.has(key):
		var ring := Badge.ring(player, Vector2.ZERO, STONE)
		var root := side * STONE * 0.5
		# Clockwise, as the stones are.
		var beak := PackedVector2Array([Vector2(side * (STONE * Badge.ROOM[player] + BEAK), 0), Vector2(root, side * BEAK), Vector2(root, -side * BEAK)])
		var sheet := Pen.Sheet.new()
		sheet.fill(beak, [Look.INK], LINE)
		sheet.fill(ring, [Look.INK], EDGE)
		sheet.fill(beak, [Look.CREW[player][0]])
		sheet.gem(ring, Look.CREW[player][0], Look.CREW[player][1])
		sheet.fill(Transform2D(0, Vector2(FACE, FACE), 0, Vector2.ZERO) * ring, [Look.CREW[player][0]])
		_beaks[key] = sheet.bake()
	return _beaks[key]


static func _sliver(player: int) -> ArrayMesh:
	if not _slivers.has(player):
		var sheet := Pen.Sheet.new()
		sheet.fill(Badge.shard(player, Vector2.ZERO, SHOT), [Color.WHITE])
		_slivers[player] = sheet.bake()
	return _slivers[player]


# The shots left in a gun that holds "most", starting from the left.
static func _row(player: int, most: int, shots: int) -> ArrayMesh:
	var key := Vector3i(player, most, shots)
	if not _rows.has(key):
		var sheet := Pen.Sheet.new()
		var tint := (Look.CREW[player][0] as Color).lerp(Look.PAPER, LIT)
		for edge: float in [LINE, 0.0]:
			for shot: int in shots:
				sheet.fill(Badge.shard(player, Vector2(_slot(player, most, shot), 0), SHOT), [Look.INK if edge else tint], edge)
		_rows[key] = sheet.bake()
	return _rows[key]


static func _plate() -> ArrayMesh:
	if not _dark:
		var sheet := Pen.Sheet.new()
		sheet.fill(Pen.chip(Rect2(-PLATE * 0.5, -PLATE * 0.5, PLATE, PLATE), 3.0), [Look.INK])
		_dark = sheet.bake()
	return _dark


static func _nothing() -> ArrayMesh:
	if not _none:
		var sheet := Pen.Sheet.new()
		sheet.fill(Pen.bar(Vector2.ZERO, EMPTY), [Look.INK], LINE)
		sheet.fill(Pen.bar(Vector2.ZERO, EMPTY), [Look.WARNING])
		for lean: float in [PI * 0.25, -PI * 0.25]:
			sheet.fill(Transform2D(lean, Vector2.ZERO) * Pen.chip(Rect2(-3.9, -1.0, 7.8, 2.0), 0.2), [Look.PAPER])
		_none = sheet.bake()
	return _none


static func _bar() -> ArrayMesh:
	if not _gold:
		var sheet := Pen.Sheet.new()
		put_gold(sheet, GOLD, 2.4)
		_gold = sheet.bake()
	return _gold


static func _blade() -> ArrayMesh:
	if not _golden:
		var sheet := Pen.Sheet.new()
		put_blade(sheet, SWORD, 2.4)
		_golden = sheet.bake()
	return _golden


static func _star() -> ArrayMesh:
	if not _glint:
		var ring := PackedVector2Array()
		for i: int in 8:
			ring.append(Vector2.UP.rotated(i * PI * 0.25) * (1.6 if i % 2 else 7.0))
		var sheet := Pen.Sheet.new()
		sheet.fill(ring, [Look.HOT])
		_glint = sheet.bake()
	return _glint


# The golden sword this high around the middle of a sheet: its hilt, its beam and the white inside that.
static func put_blade(sheet: Pen.Sheet, tall: float, edge := 0.0) -> void:
	var cut := Letters.glyph(Icon.SWORD)
	var size := Transform2D(0, Vector2.ONE * tall * 0.01, 0, Vector2.ONE * tall * -0.5)
	if edge:
		for piece: Letters.Piece in cut.pieces:
			sheet.fill(size * piece.rings[0], [Look.INK], edge)
	for i: int in cut.pieces.size():
		sheet.fill(size * cut.pieces[i].rings[0], [Look.GOLD[2 - i]])
	sheet.line(size * PackedVector2Array([Vector2(46, 54), Vector2(91, 9)]), [tall * 0.08], Look.GOLD[0])


# A bar of gold this high around the middle of a sheet.
static func put_gold(sheet: Pen.Sheet, tall: float, edge := 0.0) -> void:
	var size := Transform2D(0, Vector2(tall, tall), 0, Vector2.ZERO)
	if edge:
		sheet.fill(size * PackedVector2Array(BAR), [Look.INK], edge)
	for i: int in 3:
		sheet.fill(size * PackedVector2Array(FACES[i]), [Look.GOLD[[1, 0, 2][i]]])
