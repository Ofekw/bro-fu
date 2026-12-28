extends "res://game/ui/spread.gd".Row
## A fighter's name tag, over their head for the whole match.
##
## The stone says who: their color, their outline and their number. While their sword is gone there's a fist beside it, and the
## stone of whoever has just knocked it away points at theirs. Whoever has the golden sword wears a crown on it. In sudden death
## everybody has a small white skull there: one hit is the end. All that's left of whoever is out is a big skull with their number
## on it, and the stone of whoever did it points at that.

const Badge = preload("res://game/ui/badge.gd")
const Icon = preload("res://game/ui/icons.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rays = preload("res://game/view/crew/rays.gd")
const Type = preload("res://game/ui/type.gd")

enum Holds { NOTHING, FISTS, SWORD, DOOM }

# All in screen pixels at full size. Half the stone's height, then the dark edge around it and
# the light rim inside that.
const STONE := 7.5
const EDGE := 3.2
const RIM := 1.5
const TALL := (STONE + EDGE) * 2.0
# How much of the stone is flat.
const FACE := 0.78
# Air between the stone and what's beside it, and the dark edge around a beak.
const GAP := 3.4
const LINE := 2.2
# How big the stone still is once the marker has drawn in to it, how tall its number is as a share of half the stone,
# and how tall on that small one.
const SNUG := 0.84
const NUMBER := 1.2
const LOUD := 1.45
# The fist of somebody whose sword is gone.
const FIST := 18.0
# The skull beside everybody in sudden death. It's white and next to their stone, so nobody takes them for out.
const DOOM := 18.0
# The golden sword, for whoever has it. It's as tall as a skull, because everyone is after them.
const SWORD := 24.0
# Or a crown on their stone instead: how tall, and how deep it sits on that.
const REGAL := 22.0
const SITS := 3.0
# The skull of somebody who's out is so big that nobody can miss it from the couch, with their number on its forehead: how
# tall that is, and how far below the top. On its left is the stone of whoever did it, this much bigger than usual, so it
# reads like a sentence. How far each of them is from the middle, and half the room they take together.
const LONE := 42.0
const BROW := Vector2(11.0, 3.0)
const LARGE := 1.5
const APART := Vector2(-25.0, 17.0)
const PAIR := Vector2(44.0, 24.0)
# The bar that runs out under the skull of somebody who gets up again: how big it is, the air over it, and how thick its dark edge.
const WAIT := Vector2(44.0, 8.0)
const UNDER := 4.0
const EDGED := 3.0
# The dark edge around the signs that have to stand out on their own.
const BOLD := 2.6
# The stone of whoever did something to them has a beak that points at theirs, or at their skull: how long it is, the air in
# front of it, and how long that stone takes to go.
const BEAK := 5.0
const AIR := 5.0
const LEAVES := 0.1
# The beak of a small stone: half as wide as this at the middle of the stone and as this at its tip, and the least and the
# most it sticks out on the way to its fighter.
const ROOT := 9.5
const TIP := 0.8
const POINTS := Vector2(8.0, 20.0)
const FLASH := 0.22

# Cut once and kept, because every tag is drawn again each tick.
static var _stones: Dictionary[Vector2i, ArrayMesh] = {}
static var _rings: Dictionary[int, ArrayMesh] = {}
static var _beaks: Dictionary[int, ArrayMesh] = {}
static var _golden: ArrayMesh
static var _glint: ArrayMesh

var id := 0
var zoom := 1.0
# How much bigger the stone is, for when they need to find themselves.
var grow := 1.0
var holds := Holds.NOTHING
# Whether their sword is out of their hand. Nothing may hide that.
var exposed := false
# Who has just knocked it out of there, and how much longer that's news. Their stone is on the left of this one and points at it,
# so it reads the same way as beside a skull.
var thief := -1
var taken := 0.0
# Who knocked them out, or -1, and how much longer their skull stays.
var by := -1
var told := 0.0
# Nothing is left of the marker but a big skull, and whoever did it.
var lone := false
# How much of the time is left until they get up again, from 1 to 0. Nothing for whoever is out for good.
var wait := 0.0
# The light rim goes out while their dash comes back.
var rim := true
# How solid everything beside the stone is.
var seen := 1.0
# How far it has drawn in to just its stone, from 0 to 1, and half the room it takes on screen before and after that.
# What says something about them stays, only smaller.
var tight := 0.0
var full := Vector2.ZERO
var snug := Vector2.ZERO
# Where its fighter is on screen, and how far it is from the middle of the stone to there or to a face on the way. The small
# stone has a beak that points there.
var owner := Vector2.ZERO
var near := 0.0
var flash := 0.0
# How much too big the newest thing beside the stone still is.
var bump := 0.0
# How far the stone is from its place in the tag, and that place, from the middle of the tag.
var _shift := 0.0
var _start := INF
# From the middle of the stone to what's beside it.
var _kit := 0.0
# How far a crown sticks out over the stone. That belongs to the tag, so nothing else gets in its way.
var _crest := 0.0
var _still := false
var _time := 0.0


func _init(player := 0) -> void:
	id = player


func tick(dt: float, still := false) -> void:
	_still = still
	_time = 0.0 if still else _time + dt
	flash = 0.0 if still else maxf(0.0, flash - dt)
	bump = 0.0 if still else bump * exp(-dt * 14.0)
	told = maxf(0.0, told - dt)
	taken = maxf(0.0, taken - dt)
	_shift *= exp(-dt * 25.0)


# Works out how much room it takes. The stone stays where it was when what's beside it changes, then slides until the whole tag
# is back over the middle.
func measure(dt := INF) -> void:
	if lone:
		var room := PAIR if by >= 0 else Vector2(Type.width(Icon.SKULL, LONE), LONE) * 0.5 + Vector2.ONE * BOLD
		if wait > 0.0:
			room = Vector2(maxf(room.x, WAIT.x * 0.5 + EDGED), room.y + _lift())
		half = room * (1.0 + bump) * zoom
		full = half
		snug = half
		return
	var left := (STONE * 1.2 + EDGE) * grow
	if taken > 0.0:
		left = _robber() + STONE * 1.2 + EDGE
	_kit = STONE * Badge.ROOM[id] * grow + GAP
	var wide := _width()
	var right := _kit + wide + EDGE if wide > 0.0 else left
	var tall := TALL * grow
	var crest := REGAL - SITS + BOLD if holds == Holds.SWORD and Rays.crowned() else 0.0
	_crest = crest if _still else lerpf(_crest, crest, 1.0 - exp(-dt * 25.0))
	var size := zoom / lerpf(1.0, SNUG, tight)
	full = Vector2(left + right, tall + _crest) * 0.5 * size
	snug = (full if _stays() else Vector2(left, (tall + _crest) * 0.5) * size) * SNUG
	right = lerpf(right, left, _shut())
	half = Vector2(left + right, tall + _crest) * 0.5 * zoom
	var start := (left - right) * 0.5
	_shift = 0.0 if _still or is_inf(_start) else _shift + _start - start
	_start = start


# How much room there is for what's beside the stone.
func _width() -> float:
	match holds:
		Holds.FISTS:
			return Type.width(Icon.FIST, FIST)
		Holds.SWORD:
			return 0.0 if Rays.crowned() else SWORD
		Holds.DOOM:
			return Type.width(Icon.SKULL, DOOM)
	return 0.0


# Whether it says something about them that nobody should miss.
func lasts() -> bool:
	return holds in [Holds.SWORD, Holds.DOOM] or (exposed and holds == Holds.FISTS)


# Whether what's beside the stone is too important to go when the tag draws in.
func _stays() -> bool:
	return lasts() or taken > 0.0


# How much of everything beside the stone is gone because the tag has drawn in.
func _shut() -> float:
	return 0.0 if _stays() else tight


# How far from this stone the one is of whoever knocked their sword away, from middle to middle.
func _robber() -> float:
	return STONE * Badge.ROOM[id] * grow + AIR + BEAK + STONE * Badge.ROOM[thief]


# How far everything moves up for the bar.
func _lift() -> float:
	return (UNDER + WAIT.y + EDGED) * 0.5 if wait > 0.0 else 0.0


# Where it is on screen.
func box() -> Rect2:
	return Rect2(at - half, half * 2.0)


# Where the stone is on screen.
func stone() -> Vector2:
	return at + Vector2(_start + _shift, _crest * 0.5) * zoom


# "strength" fades all of it, stone included.
func draw(on: CanvasItem, strength := 1.0) -> void:
	if lone:
		_draw_skull(on, strength * seen)
		return
	var light := Color(1, 1, 1, strength * seen * (1.0 - _shut()))
	var ink := Color(Look.INK, light.a)
	var side := _width() * 0.5
	var middle := Vector2(_kit + side, 0)
	on.draw_set_transform(stone(), 0.0, Vector2(zoom, zoom))
	match holds:
		Holds.FISTS:
			on.draw_set_transform(stone() + middle * zoom, 0.0, Vector2.ONE * zoom * (1.0 + bump))
			Type.draw(on, Icon.FIST, Vector2(-side, -FIST * 0.5), FIST, Color(Look.CREW[id][0], light.a), Type.LEFT, BOLD, ink)
		Holds.SWORD when Rays.crowned():
			Type.draw(on, Icon.CROWN, Vector2(0, SITS - (STONE + EDGE) * grow - REGAL), REGAL, Color(Look.GOLD[1], light.a), Type.MID, BOLD, ink)
		Holds.SWORD:
			middle.y = 1.2 * sin(_time * 5.0)
			on.draw_mesh(_blade(), null, Transform2D(0, middle), light)
			var glint := pow(maxf(0.0, sin(_time * 3.4)), 6.0)
			on.draw_mesh(_star(), null, Transform2D(0, Vector2(glint, glint), 0, middle + Vector2(5.0, -5.5)), light)
		Holds.DOOM:
			on.draw_set_transform(stone() + middle * zoom, 0.0, Vector2.ONE * zoom * (1.0 + bump))
			Type.draw(on, Icon.SKULL, Vector2(-side, -DOOM * 0.5), DOOM, Color(Look.PAPER, light.a), Type.LEFT, BOLD, ink)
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
	on.draw_mesh(_stone(id, rim, points), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
	if flash > 0.0:
		var share := flash / FLASH
		on.draw_mesh(_ring(id), null, Transform2D(0, Vector2.ONE * (1.6 - 0.6 * share), 0, Vector2.ZERO), Color(Look.HOT, share * strength))
	_draw_number(on, id, STONE * lerpf(NUMBER, LOUD, tight), Color(Look.INK, strength))
	if taken > 0.0:
		on.draw_set_transform(stone() - Vector2(_robber() * zoom, 0), 0.0, Vector2.ONE * zoom * minf(1.0, taken / LEAVES))
		on.draw_mesh(_beaked(thief), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
		_draw_number(on, thief, STONE * NUMBER, Color(Look.INK, strength))
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_skull(on: CanvasItem, strength: float) -> void:
	var size := zoom * (1.0 + bump)
	var dark := Color(Look.INK, strength)
	var middle := at - Vector2(0, _lift() * size)
	if by >= 0:
		on.draw_set_transform(middle + Vector2(APART.x * size, 0), 0.0, Vector2.ONE * size * LARGE)
		middle.x += APART.y * size
		on.draw_mesh(_beaked(by), null, Transform2D.IDENTITY, Color(1, 1, 1, strength))
		_draw_number(on, by, STONE * NUMBER, dark)
	on.draw_set_transform(middle, 0.0, Vector2.ONE * size)
	Type.draw(on, Icon.SKULL, Vector2(0, -LONE * 0.5), LONE, Color(Look.CREW[id][0], strength), Type.MID, BOLD, dark)
	Type.draw(on, str(id + 1), Vector2(0, BROW.y - LONE * 0.5), BROW.x, dark, Type.MID)
	if wait > 0.0:
		var bar := Rect2(-WAIT.x * 0.5, LONE * 0.5 + UNDER, WAIT.x, WAIT.y)
		on.draw_rect(bar.grow(EDGED), dark)
		on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * wait, bar.size.y)), Color(Look.CREW[id][0], strength))
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _draw_number(on: CanvasItem, player: int, tall: float, ink: Color) -> void:
	Type.draw(on, str(player + 1), Vector2(0, STONE * Badge.MIDDLE[player] - tall * 0.5), tall, ink, Type.MID)


# "bare" leaves out the dark edge.
static func _stone(player: int, lit: bool, bare := false) -> ArrayMesh:
	var key := Vector2i(player, int(lit) + 2 * int(bare))
	if not _stones.has(key):
		var ring := Badge.ring(player, Vector2.ZERO, STONE)
		var sheet := Pen.Sheet.new()
		if not bare:
			sheet.fill(ring, [Look.INK], EDGE)
		if lit:
			sheet.fill(ring, [Look.PAPER], RIM)
		_put_face(sheet, player, ring)
		_stones[key] = sheet.bake()
	return _stones[key]


static func _put_face(sheet: Pen.Sheet, player: int, ring: PackedVector2Array) -> void:
	sheet.gem(ring, Look.CREW[player][0], Look.CREW[player][1])
	sheet.fill(Transform2D(0, Vector2(FACE, FACE), 0, Vector2.ZERO) * ring, [Look.CREW[player][0]])


static func _ring(player: int) -> ArrayMesh:
	if not _rings.has(player):
		var sheet := Pen.Sheet.new()
		sheet.frame(Badge.ring(player, Vector2.ZERO, STONE + EDGE), Color.WHITE, 2.4)
		_rings[player] = sheet.bake()
	return _rings[player]


# The dark edge of a stone, and the beak it has in a scrum: that one's own dark edge, or what's inside.
static func _edge(player: int) -> ArrayMesh:
	var key := Vector2i(player, 4)
	if not _stones.has(key):
		var sheet := Pen.Sheet.new()
		sheet.fill(Badge.ring(player, Vector2.ZERO, STONE), [Look.INK], EDGE)
		_stones[key] = sheet.bake()
	return _stones[key]


static func _beak(player: int, dark: bool) -> ArrayMesh:
	var key := Vector2i(player, 5 + int(dark))
	if not _stones.has(key):
		var sheet := Pen.Sheet.new()
		var tip := STONE * 1.2 + POINTS.x
		var beak := PackedVector2Array([Vector2(tip, -TIP), Vector2(tip, TIP), Vector2(0, ROOT), Vector2(0, -ROOT)])
		sheet.fill(beak, [Look.INK if dark else Look.CREW[player][0]], LINE if dark else 0.0)
		_stones[key] = sheet.bake()
	return _stones[key]


# A player's stone with a beak on its right.
static func _beaked(player: int) -> ArrayMesh:
	if not _beaks.has(player):
		var ring := Badge.ring(player, Vector2.ZERO, STONE)
		var root := STONE * 0.5
		# Clockwise, as the stones are.
		var beak := PackedVector2Array([Vector2(STONE * Badge.ROOM[player] + BEAK, 0), Vector2(root, BEAK), Vector2(root, -BEAK)])
		var sheet := Pen.Sheet.new()
		sheet.fill(beak, [Look.INK], LINE)
		sheet.fill(ring, [Look.INK], EDGE)
		sheet.fill(beak, [Look.CREW[player][0]])
		_put_face(sheet, player, ring)
		_beaks[player] = sheet.bake()
	return _beaks[player]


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
