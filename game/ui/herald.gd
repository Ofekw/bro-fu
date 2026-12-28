extends "res://game/view/air.gd"
## What nobody may miss: which way the canyon is about to turn and who did that, and what somebody has just picked up. Those are
## solid signs that hang in front of the rock and behind everyone who fights, so they hide nobody.
##
## Before a turn the canyon itself leans over the way it's about to go, see view/lean.gd. An arrow says the same at the bottom edge,
## where there's the least going on, next to the number of whoever has taken the card for it. Nobody has to read anything. It comes up
## there below the crowd, makes way for whoever runs in front of it and moves the way the canyon will. If the canyon is about to fall
## onto its back, the arrow goes away from the viewer, and before it gets up again it comes towards them.

const Badge = preload("res://game/ui/badge.gd")
const Fall = preload("res://game/view/fall.gd")
const Icon = preload("res://game/ui/icons.gd")
const Lean = preload("res://game/view/lean.gd")
const Letters = preload("res://game/ui/letters.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Solid = preload("res://game/view/props/solid.gd")

const World = Rules.World

# How tall the number of whoever did it is, in pixels of the screen, and how much taller the arrow.
const TALL := 64.0
const TALLER := {World.SWING: 1.3, World.ROLL: 1.3, World.TILT: 1.5}
# The room there is for that along the bottom edge, and how many places in there it looks at. It likes to be this far from everyone who
# fights, where they are now and where they'll be this soon, and it costs this much to be half a screen off, if touching somebody
# costs 2.
const EDGE := Rect2(96, 596, 1088, 92)
const ALONG := 9
const REACH := 140.0
const SOON := 0.3
const FAR := 0.5
# It makes way once this much of somebody is in front of it, or will be this soon, until this much of the warning is over. Then how
# long that takes.
const TOUCHES := 0.1
const AHEAD := 0.15
const LATEST := 0.8
const GLIDES := 0.2
# The gap between the two. This and everything else about the signs is in hundredths of their height.
const APART := 24.0
# How long it takes to get there from whoever took the card, or from this far below, and how much too big it gets on the way.
const FLIES := 0.25
const RISES := 120.0
const SWELLS := 0.2
# How many pixels the arrow moves the way it points by the time the rock turns, half of them past its place. For a roll it goes round
# by this many degrees instead, until its tip is on the side that goes down.
const MOVES := 14.0
const ROUND := 60.0
# How long it takes to go once the canyon turns, and how long it stays up then while nothing on the screen may move.
const LEAVES := 0.2
const RESTS := 0.4
# What somebody has picked up is in one row with the number over their head, from the first moment on. How tall its name is, how much
# taller the icon, and the gap between the two. Then how long it stays, how long the rest takes into the icon, how long that takes
# into them, and how small it gets there.
const SMALL := 20.0
const ICON := 1.5
const CLOSE := 4.0
const STAYS := 1.0
const FOLDS := 0.12
const LANDS := 0.16
const SLOT := 13.0
# Its icon bursts out of them: how much too big it is at first, and how long it takes to get there. Then when the letters begin to pop
# up beside it, how long that takes, and how much later each one comes than the one before it.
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
# The slopes and the sides of all of them, in the light and away from it.
const SLOPES: Array[Color] = [Color.WHITE, Color(0.78, 0.70, 0.95)]
const SIDES: Array[Color] = [Color(0.80, 0.62, 1.0), Color(0.42, 0.26, 0.86)]
# How many of the same letter there can be at once.
const MOST := 12

# Every letter that has been cut so far.
static var _meshes: Dictionary[String, ArrayMesh] = {}


# What somebody has just picked up.
class Gift extends RefCounted:
	var id := 0
	var icon := ""
	var words := ""
	var age := 0.0
	# How wide it is, in hundredths of the height of its name.
	var wide := 0.0
	# How many pixels of the row beside their number there are before it, and how many the whole row takes. Then whether they've had
	# it for a while, so there's no need to show where it goes.
	var past := 0.0
	var row := 0.0
	var old := false
	# Where its middle is on the screen, and on which side of their number.
	var at := Vector2.INF
	var side := 1.0

	func box() -> Rect2:
		var half := Vector2(wide, 100.0 * ICON) * SMALL * 0.005
		return Rect2(at - half, half * 2.0) if at.is_finite() else Rect2()


## Where the number over somebody's head is on the screen, with all that belongs to it, and where the skulls are of everyone who has just
## been knocked out.
var tag: Callable
var skulls: Callable
## The arrow for the next turn, or nothing.
var arrow := ""
var gifts: Array[Gift] = []
# Whether it has already said on this map what people bring along.
var _brought := false
# Whether the picture still shows any of it.
var _hangs := false
var _shapes: Dictionary[String, Part] = {}
# What still has to be cut. That happens one a tick, so nothing stops when a sign comes.
var _wanted: Array[String] = []
# Where the middle of the sign for a turn goes, once it has looked for a place. If it's making way: where it was, and since when.
var _place := Vector2.INF
var _was := Vector2.ZERO
var _glides := 0.0
var _effect: int = World.NORMAL
# Which way the rock is about to turn, -1 for left, or 0 if it goes over backwards or gets up.
var _way := 0
# Whether it only turns back. Who does that, or -1 if nobody does, and where they took the card.
var _back := false
var _who := -1
var _from := Vector2.ZERO
var _age := 0.0
# How much of the warning was over a moment ago, and how long ago the rock began to turn, or less than 0 before that.
var _told := 0.0
var _gone := -1.0


func show_match(flat: Overlay) -> void:
	super(flat)
	clear()
	if not _series:
		return
	for effect: int in TALLER:
		for way: int in [-1, 1]:
			_need(_arrow_for(effect, way, way < 0))
	for id: int in 4:
		_need(_stone_of(id))
	if _series.perks:
		_need(RING)
		for perk: int in Perks.NAMES.size():
			for letter: String in Perks.NAMES[perk]:
				if letter != " ":
					_need(letter)
			_need(_sign_of(perk))


func clear() -> void:
	arrow = ""
	gifts.clear()
	_brought = false


# Which arrow there is for a turn that way, or for the way back.
static func _arrow_for(effect: int, way: int, back: bool) -> String:
	if effect == World.TILT:
		return Icon.TOWARDS if back else Icon.AWAY
	return Icon.world(effect, way)


func hear(kind: StringName, actor: int, at: Vector2, value: int) -> void:
	match kind:
		&"omen":
			_announce(value if value else _arena.world, actor, at, not value)
		&"world" when arrow:
			_gone = 0.0
		&"perk" when _brought and _compares():
			_show(actor, _sign_of(value), Perks.NAMES[value])
			_line_up(actor)
		&"perk":
			gifts.assign(gifts.filter(func(old: Gift) -> bool: return old.id != actor))
			_show(actor, _sign_of(value), Perks.NAMES[value])


func _show(id: int, icon: String, words: String) -> Gift:
	var gift := Gift.new()
	gift.id = id
	gift.icon = icon
	gift.words = words
	gift.wide = _width(icon) * ICON + APART + Letters.width(words, 100.0)
	gift.row = gift.wide * SMALL / 100.0
	gifts.append(gift)
	return gift


# Before a duel goes on, each of the two sees what the other one carries, in a row beside their number. With more people it would be
# too much to read.
func _bring_along() -> void:
	if _brought or _series.phase != Series.Phase.READY or _series.clock < BRINGS:
		return
	_brought = true
	if _compares():
		for id: int in _series.players:
			_line_up(id)


func _compares() -> bool:
	return _series.perks and _series.players.size() == 2 and _series.phase == Series.Phase.READY


# Everything they carry, the oldest first. What they've only just got has a sign already, and that goes to the end of the row.
func _line_up(id: int) -> void:
	var row := 0.0
	var signs: Array[Gift] = []
	for perk: int in _series.perks.kits[id]:
		var i := gifts.find_custom(func(gift: Gift) -> bool: return gift.id == id and gift.words == Perks.NAMES[perk])
		var sign := gifts[i] if i >= 0 else _show(id, _sign_of(perk), Perks.NAMES[perk])
		sign.old = sign.old or i < 0
		sign.past = row
		signs.append(sign)
		row += sign.wide * SMALL / 100.0 + CLOSE * 2.0
	for sign: Gift in signs:
		sign.row = row


## Where the sign for a turn is on the screen, once it has found a place.
func box() -> Rect2:
	var all := Rect2()
	for piece: Rect2 in _boxes():
		all = all.merge(piece) if all.has_area() else piece
	return all


# The same for the number and the arrow. As on a road sign, the arrow is at the end it points to.
func _boxes() -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if not arrow or not _place.is_finite():
		return boxes
	for piece: Array in _pieces():
		boxes.append(Rect2(_place + Vector2(piece[1], 0) - piece[2] * 0.5, piece[2]))
	return boxes


# What the sign is made of: each piece, how far its middle is from the middle of the sign, and how big it is, in pixels.
func _pieces() -> Array[Array]:
	var tall: float = TALLER.get(_effect, 1.3)
	var point := Vector2(_width(arrow), 100.0) * tall * TALL / 100.0
	if _who < 0:
		return [[arrow, 0.0, point]]
	var stone := Vector2(100.0 * Badge.ROOM[_who], 100.0) * TALL / 100.0
	var side := -1.0 if _way < 0 else 1.0
	var gap := APART * TALL / 100.0
	return [[_stone_of(_who), -side * (point.x + gap) * 0.5, stone], [arrow, side * (stone.x + gap) * 0.5, point]]


## Once a tick, when the camera and the markers have found their places.
func tick(dt: float, eye: Vector3) -> void:
	if not _series:
		return
	_eye = eye
	_arena = _series.arena
	if _wanted:
		_shape(_wanted.pop_back())
	_bring_along()
	if not arrow and not gifts and not _hangs:
		return
	if arrow:
		_point(dt)
	_hand_over(dt)
	for part: Part in _parts:
		part.finish()
	_hangs = arrow != "" or not gifts.is_empty()


func _announce(effect: int, who: int, at: Vector2, back: bool) -> void:
	if not effect:
		return
	_effect = effect
	_back = back
	_who = who
	_way = _arena.way if effect in [World.SWING, World.ROLL] else 0
	_from = Fall.moved(_series, &"omen", who, -1, at)
	_age = 0.0
	_told = 0.0
	_gone = -1.0
	_place = Vector2.INF
	arrow = _arrow_for(effect, _way, back)


# Where something this wide is furthest from everyone who fights: near the middle of them, or near where it is if it's making way.
func _emptiest(half: Vector2) -> Vector2:
	var others := _others()
	var near := _place.x if _place.is_finite() else _crowd()
	var best := EDGE.get_center()
	var least := INF
	for i: int in ALONG:
		var at := Vector2(lerpf(EDGE.position.x + half.x, EDGE.end.x - half.x, i / (ALONG - 1.0)), EDGE.get_center().y)
		var space := Rect2(at - half, half * 2.0)
		var cost := FAR * absf(at.x - near) / (Arena.SCREEN.x * 0.5)
		for other: Rect2 in others:
			if other.has_area():
				cost += pow(maxf(0.0, 1.0 - _apart(space, other) / REACH), 2.0) + space.intersection(other).get_area() / other.get_area()
		if cost < least:
			least = cost
			best = at
	return best


static func _apart(one: Rect2, other: Rect2) -> float:
	return ((one.get_center() - other.get_center()).abs() - (one.size + other.size) * 0.5).max(Vector2.ZERO).length()


# What it shouldn't hang behind: everyone with their marker and every sword out of its hand, now and soon, and the skulls of whoever
# was just knocked out.
func _others() -> Array[Rect2]:
	var zoom := _arena.view.get_scale().y
	var all: Array[Rect2] = []
	for late: float in [0.0, SOON]:
		for body: Fighter in _series.fighters:
			if body.hp > 0:
				all.append(_figure(body, late))
		for sword: Series.Sword in _series.swords:
			if not sword.in_hand():
				all.append(Rect2(_shown(sword.pos + sword.velocity * late), Vector2.ZERO).grow(20.0 * zoom))
	for skull: Rect2 in skulls.call():
		all.append(skull)
	return all


# Where somebody and their marker show on the screen, this much later.
func _figure(body: Fighter, late := 0.0) -> Rect2:
	var half := Vector2(16, 24) * _arena.view.get_scale().y
	return Rect2(_middle(body, late) - half, half * 2.0).grow(8.0).grow_side(SIDE_TOP if _arena.down > 0.0 else SIDE_BOTTOM, 50.0)


func _middle(body: Fighter, late := 0.0) -> Vector2:
	return _shown(body.center() + Fall.shift(body) + body.velocity * late)


# Where a point of the map is on the screen, which may lean.
func _shown(point: Vector2) -> Vector2:
	return Lean.spot(_arena.on_screen(point))


# Where the middle of everyone who fights is, from the left edge of the screen.
func _crowd() -> float:
	var sum := 0.0
	var many := 0
	for body: Fighter in _series.fighters:
		if body.hp > 0:
			sum += _middle(body).x
			many += 1
	return sum / maxi(1, many)


func _point(dt: float) -> void:
	var still := _flat.still
	_age += dt
	if _gone >= 0.0:
		_gone += dt
	elif _series.phase != Series.Phase.PLAY:
		_gone = 0.0
	if _gone >= (RESTS if still else LEAVES):
		arrow = ""
		return
	if _gone < 0.0:
		_told = clampf(1.0 - (_arena.world_left if _back else _series.coming_in) / Series.HEADS_UP, 0.0, 1.0)
	_glides += dt
	var pieces := _pieces()
	var wide := 0.0
	for piece: Array in pieces:
		wide = maxf(wide, 2.0 * absf(piece[1]) + piece[2].x)
	var half := Vector2(wide, pieces[-1][2].y) * 0.5
	if not _place.is_finite():
		_place = _emptiest(half)
		_was = _place
	elif _glides >= GLIDES and _gone < 0.0 and _told < LATEST and _in_front():
		_was = _place
		_place = _emptiest(half)
		_glides = 0.0
	var flown := 1.0 if still else minf(1.0, _age / FLIES)
	var eased := 1.0 - pow(1.0 - flown, 3.0)
	var middle := _was.lerp(_place, 1.0 if still else 1.0 - pow(maxf(0.0, 1.0 - _glides / GLIDES), 3.0))
	var size := 1.0
	if _who < 0:
		middle.y += RISES * (1.0 - eased)
	else:
		size = eased * (1.0 + SWELLS * sin(PI * flown))
		middle = _shown(_from).lerp(middle, eased)
	# It goes the way it points, and as the rock turns it goes on like that and is gone.
	var leaves := 0.0 if still else maxf(0.0, _gone) / LEAVES
	size *= 1.0 - smoothstep(0.3, 1.0, leaves)
	var moved := 0.0 if still else smoothstep(0.0, 1.0, _told) + 3.0 * leaves
	for piece: Array in pieces:
		var turn := Basis.IDENTITY
		var at := middle + Vector2(piece[1], 0) * size
		if piece[0] == arrow:
			if _effect == World.ROLL:
				turn = Basis(Vector3.BACK, deg_to_rad(ROUND) * _way * (0.0 if still else 1.0 - moved))
			elif _effect in TALLER:
				at += MOVES * (0.0 if still else moved - 0.5) * size * (Vector2(_way, 0) if _way else Vector2(0, 1.0 if _back else -1.0))
		var tone: Color = Look.PAPER if piece[0] == arrow else Look.CREW[_who][0]
		_hang(piece[0], at, Vector2.ONE * piece[2].y / 100.0 * size, turn, tone)


# Whether anybody is in front of it, or about to be.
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


# What somebody has picked up: its icon bursts out beside their number, and its name pops up next to that. In the end all of it goes into
# the icon, and that flies into them.
func _hand_over(dt: float) -> void:
	var still := _flat.still
	var size := SMALL / 100.0
	for gift: Gift in gifts.duplicate():
		gift.age += dt
		var over := gift.age - STAYS
		if over >= (0.0 if still or gift.old else FOLDS + LANDS) or not _fights(gift.id):
			gifts.erase(gift)
			continue
		# It only changes sides where the screen ends.
		var beside: Rect2 = tag.call(gift.id)
		var room := gift.row + CLOSE
		if beside.end.x + room >= Arena.SCREEN.x if gift.side > 0.0 else beside.position.x <= room:
			gift.side = -gift.side
		gift.at = Vector2((beside.end.x if gift.side > 0.0 else beside.position.x) + gift.side * (gift.past + CLOSE + gift.wide * size * 0.5),
				beside.get_center().y)
		var color: Color = Look.CREW[gift.id][0]
		var come := 1.0 if still else 1.0 - pow(1.0 - minf(1.0, gift.age / COMES), 3.0)
		var folded := smoothstep(0.0, FOLDS, over)
		var gone := pow(clampf((over - FOLDS) / LANDS, 0.0, 1.0), 2.0)
		# The icon is always right beside their number, so on the left of that the name comes first.
		var left := gift.at - Vector2(gift.wide * 0.5 * size, 0)
		var wide := _width(gift.icon) * ICON
		var says := wide + APART if gift.side > 0.0 else 0.0
		var icon := left + Vector2(wide * 0.5 if gift.side > 0.0 else gift.wide - wide * 0.5, 0) * size
		var pens := Letters.layout(gift.words)
		for i: int in gift.words.length():
			var popped := 1.0 if still else clampf((gift.age - OPENS - (i + 1) * NEXT) / POPS, 0.0, 1.0)
			if gift.words[i] == " " or not popped or folded == 1.0:
				continue
			var at := left + Vector2(says + pens[i] + _width(gift.words[i]) * 0.5, 0) * size
			var grown := smoothstep(0.0, 1.0, popped) * (1.0 + 0.5 * sin(PI * popped)) * (1.0 - folded)
			_hang(gift.words[i], at.lerp(icon, folded), Vector2.ONE * size * grown, Basis.IDENTITY, color)
		var tall := size * ICON * lerpf(BURSTS, 1.0, come) * (1.0 + SWELLS * sin(PI * folded))
		var form := Vector2.ONE * lerpf(tall, SLOT / 100.0, gone)
		var near := NEAR + OVER * folded
		var spot := icon.lerp(_middle(_body(gift.id)), gone)
		_hang(RING, spot, form, Basis.IDENTITY, color, near)
		_hang(gift.icon, spot, form, Basis.IDENTITY, Look.PAPER, near)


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
	_shape(what).put(Transform3D(form, _spot(_arena.view.affine_inverse() * Lean.under(at), near)), Color(tone, 0.0))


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


# A letter, an arrow, a player's stone or the sign of a power-up for the sword.
static func _mesh(what: String) -> ArrayMesh:
	if what not in _meshes:
		var solid := Solid.new()
		if what == RING:
			_carve(solid, _disc(), 100.0)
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


# The side of an edge. It goes down from the two ends of that, and back.
static func _side(solid: Solid, a: Vector3, b: Vector3, deep: float, tone: Color) -> void:
	var down := Vector3(0, -DROP, -deep)
	solid.quad(a, a + down, b + down, b, tone)


static func _fill(solid: Solid, corners: PackedVector3Array, faces: PackedInt32Array, tone: Color) -> void:
	for i: int in range(0, faces.size(), 3):
		var a := corners[faces[i]]
		var b := corners[faces[i + 1]]
		var c := corners[faces[i + 2]]
		if (c - a).cross(b - a).z > 0.0:
			solid.tri(a, b, c, tone)
		else:
			solid.tri(a, c, b, tone)
