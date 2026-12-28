extends Node3D
## Everyone who is going to fight, in the canyon: a low stone for each of four, the flat shape of
## who could join on an open one, and a carved "VS" between those who will fight. In a 2v2 there is only a big one
## between the two teams, and the moon and the sun rise behind them, with their names.

const Bindings = preload("res://game/bindings.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const Cast = preload("res://game/ui/cast.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Icon = preload("res://game/ui/icons.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Stage = preload("res://game/view/stage.gd")
const Physique = preload("res://game/view/crew/physique.gd")
const Act = Cast.Act

# In pixels: the middles of the four places, which are all as wide. Two teams stand further apart from each other than
# the partners do. And how tall a fighter is.
const PLACES: Array[float] = [199.0, 493.0, 787.0, 1081.0]
const CAMPS: Array[float] = [185.0, 432.0, 848.0, 1097.0]
const TALL := 215.0
# How high over the chosen stone a head may reach, so that the mark of who plays them still fits between their hair and the
# game's button.
const HEADROOM := 267.0
# In units: a stone, how deep its foot is, and how much deeper it stands until it is chosen.
const STONE := Vector2(6.2, 2.6)
const DEEP := 1.55
const SUNK := 0.68
# The pixel rows that the top of the chosen stone and those of the others are at.
const LIFTED := Canyon.ORIGIN.y - (STONE.y * Plinth.GROWN - DEEP) * Stage.UNIT
const LOWERED := Canyon.ORIGIN.y - (STONE.y - DEEP - SUNK) * Stage.UNIT
# Each "VS": its middle in pixels and its height in units. The last stands between two teams.
const SIGNS := [[346.0, 2.06], [640.0, 2.06], [934.0, 2.06], [640.0, 2.3]]
# The moon and the sun: the pixels they are at, how many pixels tall, and how many units back.
const TEAMS := [Vector2(322, 150), Vector2(958, 150)]
const SIDES := ["MOON", "SUN"]
const EMBLEM := 300.0
const BEHIND := 4.0
# The team's name on each: the pixels its middle is at, how many pixels tall, and how many units it
# stands out, which has to be more than the rock behind it bulges.
const NAMES := [Vector2(276, 60), Vector2(1004, 60)]
const NAME := 48.0
const PROUD := 1.3
# What the words are carved from, from the top down in shares of their height, and how wide the dark edge round
# them is in hundredths of it. The names need more of it, because behind them are a cloud and the orange sun.
const STRATA := [[0.26, Look.CREAM], [0.26, Look.BUTTER], [0.28, Look.ORANGE], [0.5, Look.MAGENTA]]
const CHALK := [[0.62, Look.CLOUD], [0.5, Look.CREAM]]
const RIM := 5.0
const BOLD_RIM := 11.0
# How long the first waits for whatever stood here before, and each after it for its neighbour.
const WAIT := 0.2
const APART := 0.05
# How long someone who joins celebrates, how long a computer player waits so that they land first,
# and how long a shape takes to appear.
const CHEER := 1.1
const LATER := 0.35
const POP := 0.16
# How many units a second a stone slides to another place, and how long the light on the switch takes to cross it.
const GLIDE := 6.5
const FLIPS := 0.12
# How big each "VS" is when there are three of them, and how long they take to change.
const CALM := 0.78
const CALMS := 0.2
const EVERYONE := 15
# How many seconds of standing around it takes to know how high somebody's head gets, and in what steps to go through them. For
# most, that's their whole round: some look at their arms first and only raise their head later.
const ROUND := 7
const GLANCE := 0.1
# The shape on an open place is flat, so nobody takes it for a fighter who is there.
const OPEN := Color("c4a8ff")

static var _sun: Letters.Glyph
# How high the head of each bro reaches, hair and all, for one who is TALL. Nothing hangs in front of a face.
static var heads: Dictionary[int, float] = {}


# Something that rises out of the ledge and sinks back into it.
class Riser extends RefCounted:
	var node := Node3D.new()
	var stands: Vector3
	var deep := 1.0
	var takes := 0.3
	var up := false
	var share := 0.0
	var _held := 0.0

	# Whether it has just set off.
	func tick(dt: float, still: bool) -> bool:
		var before := share
		if up and share == 0.0 and not still:
			_held += dt
			if _held < WAIT:
				return false
		_held = 0.0
		share = (1.0 if up else 0.0) if still else move_toward(share, 1.0 if up else 0.0, dt / takes)
		node.visible = share > 0.0
		node.position = stands - Vector3(0, deep * ease(1.0 - share, 2.0), 0)
		return share != before and (before == 0.0 or before == 1.0)


# The interface sets these before every refresh: canyon and cast once, then whether the page is up,
# the seat at each place, a bit for each seat taken, one for each that a computer player will take
# when the page goes on, the chosen seat or -1, and whether the four who are in fight two against two.
var canyon: Canyon
var cast: Cast
var up := false
var order: Array[int] = [0, 1, 2, 3]
var filled := 0
var coming := 0
var cursor := 0
var pairs := false
# For the switch: how long four have been in, and where its light is, from two teams (0) to everyone for themselves (1).
var full := 0.0
var choice := 0.0
# For the other switch: how good the computer players are, or -1 while there are none, how long it has been there, where its
# light is, and how long ago somebody changed it.
var level := -1
var graded := 0.0
var light := 0.0
var since := INF
var _level := -1
# How long ago each of the four became somebody else, and which way along the list that was: 1 or -1.
var changed: Array[float] = [INF, INF, INF, INF]
var ways: Array[int] = [1, 1, 1, 1]
var _were: Array[int] = [-1, -1, -1, -1]
var stones: Array[Plinth] = []
var _blanks: Array[FighterModel] = []
# Whoever is standing around to be measured.
var _sitter: FighterModel
var _seen: Array[float] = [0.0, 0.0, 0.0, 0.0]
# How much each shape is the one of whoever joins next.
var _next: Array[float] = [-1.0, -1.0, -1.0, -1.0]
# The place each shape was last in, and the one it was last posed in for when nothing moves.
var _stood: Array[int] = [-1, -1, -1, -1]
var _posed: Array[int] = [-1, -1, -1, -1]
var _glad: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _held: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _landed := 0
var _known := 0
var _signs: Array[Riser] = []
var _emblems: Array[Riser] = []
var _loud := 1.0
var _clock := 0.0
var _was_up := false


# What has to be made, in steps small enough for one tick each.
func chores() -> Array[Callable]:
	var list: Array[Callable] = []
	heads.clear()
	for i: int in 4:
		list.append_array([_stone.bind(i), _blank.bind(i), _versus.bind(i)])
	if Bindings.swords:
		for bro: int in Roster.LIST.size():
			for second: int in ROUND:
				list.append(_watch.bind(bro, second))
	list.append_array([_emblem.bind(0), _emblem.bind(1), _name.bind(0), _name.bind(1)])
	return list


# The middle of a place in pixels.
static func across(slot: int, teams: bool) -> float:
	return CAMPS[slot] if teams else PLACES[slot]


# Where the chosen seat stands, from left to right. The middle if there is none.
func place() -> float:
	var slot := order.find(cursor)
	return 1.5 if slot < 0 else float(slot)


# Whether someone has seen this one come out.
func seen(id: int) -> bool:
	return _held[id] >= LATER


# Someone asked which one is theirs.
func cheer(id: int) -> void:
	_glad[id] = CHEER
	var slot := order.find(id)
	if slot >= 0 and slot < stones.size():
		stones[slot].knock(16.0)


func tick(dt: float, still: bool) -> void:
	if _emblems.size() < 2:
		return
	var at_once := still or up != _was_up
	if up != _was_up:
		_was_up = up
		_clock = 0.0
		_known = filled
		_landed = 0
	_clock += dt
	_flip(dt, at_once)
	_change(dt, at_once)
	for slot: int in 4:
		var stone := stones[slot]
		if still or _clock >= (WAIT if up else 0.0) + slot * APART:
			stone.up = up
		stone.chosen = up and order[slot] == cursor
		var x := (across(slot, pairs) - Canyon.ORIGIN.x) / Stage.UNIT
		stone.position.x = x if at_once else move_toward(stone.position.x, x, dt * GLIDE)
		stone.tick(dt, still)
	var gaps := _gaps() if up else 0
	if gaps:
		var loud := CALM if gaps == 7 else 1.0
		_loud = loud if at_once else move_toward(_loud, loud, dt / CALMS)
	for i: int in 4:
		_signs[i].up = (gaps & (1 << i)) != 0
		_signs[i].node.scale = Vector3.ONE * _loud
		if _signs[i].tick(dt, still) and not still:
			canyon.crumble(Vector3(_signs[i].stands.x, 0, 1.0), 1.0, 3)
	for team: int in 2:
		_emblems[team].up = up and pairs
		_emblems[team].tick(dt, still)
		if not still:
			_emblems[team].node.position.y += sin(_clock * 1.2 + team * 2.0) * 0.12
	if up:
		_stand(dt, still)
	_known = filled
	_shapes(dt, still)


# A switch comes with the fourth who is in, and one with the first computer player. Its light is where it belongs from the
# start. Later it slides.
func _flip(dt: float, at_once: bool) -> void:
	full = 0.0 if filled != EVERYONE else INF if at_once else full + dt
	var side := 0.0 if pairs else 1.0
	choice = side if at_once or full <= dt else move_toward(choice, side, dt / FLIPS)
	graded = 0.0 if level < 0 else INF if at_once else graded + dt
	var fresh := at_once or graded <= dt
	since = INF if fresh else 0.0 if level != _level else since + dt
	light = float(level) if fresh else move_toward(light, level, dt / FLIPS)
	_level = level


# Who has just become somebody else. He lands in a bit of dust.
func _change(dt: float, at_once: bool) -> void:
	for slot: int in 4:
		var id: int = order[slot]
		var bro := FighterModel.bro_of(id)
		changed[id] = INF if at_once else 0.0 if bro != _were[id] else changed[id] + dt
		ways[id] = ways[id] if bro == _were[id] else -1 if posmod(bro - _were[id], Roster.LIST.size()) == Roster.LIST.size() - 1 else 1
		_were[id] = bro
		if changed[id] == 0.0 and _landed & (1 << id):
			canyon.crumble(Vector3(stones[slot].position.x, stones[slot].top().y, 0.2), 2.0, 5)


# Everyone who is going to fight stands on their stone. Who has just joined celebrates once they land.
func _stand(dt: float, still: bool) -> void:
	for slot: int in 4:
		var id: int = order[slot]
		var bit := 1 << id
		if not (filled | coming) & bit:
			_landed &= ~bit
			_glad[id] = 0.0
			_held[id] = 0.0
			continue
		if filled & bit and not _known & bit:
			_glad[id] = CHEER
		_held[id] = LATER if still else _held[id] + dt
		if not filled & bit and not seen(id):
			continue
		var stone := stones[slot]
		var glad := _glad[id] > 0.0 and _landed & bit != 0 and not still
		cast.ask(id, 1000 + slot, stone.top(), stature(), Act.WIN if glad else Act.IDLE, _side(slot, still))
		if not still and not cast.there(id):
			_landed &= ~bit
		elif not _landed & bit:
			_landed |= bit
			if not still:
				stone.knock(-9.0)
				canyon.crumble(Vector3(stone.position.x, stone.top().y, 0.2), 2.0, 5)
		else:
			_glad[id] = maxf(0.0, _glad[id] - dt)


# Fighters look at whoever they are up against. One with somebody on each side looks at both in turn, and two of those
# next to each other look at each other first.
func _side(slot: int, still: bool) -> float:
	var left := false
	var right := false
	for other: int in 4:
		if other != slot and (filled | coming) & (1 << int(order[other])):
			left = left or other < slot
			right = right or other > slot
	if pairs or left == right:
		if left and not pairs and not still:
			return 1.0 if fposmod(_clock + (slot - 1) * 2.0, 4.0) < 2.0 else -1.0
		return 1.0 if slot < 2 else -1.0
	return 1.0 if right else -1.0


# Which signs stand, as a bit each: one between any two neighbours who will fight, or the one for two teams.
func _gaps() -> int:
	if pairs:
		return 8
	var gaps := 0
	for slot: int in 3:
		var both := 1 << order[slot] | 1 << order[slot + 1]
		if (filled | coming) & both == both:
			gaps |= 1 << slot
	return gaps


# The shape on an open stone stays until whoever joined has landed there.
func _shapes(dt: float, still: bool) -> void:
	for slot: int in 4:
		var id: int = order[slot]
		var bit := 1 << id
		var open := not (filled | coming) & bit
		var stone := stones[slot]
		var blank := _blanks[id]
		if blank.bro != FighterModel.bro_of(id):
			blank.visible = false
			blank.queue_free()
			blank = _shape(id)
			_blanks[id] = blank
			_next[id] = -1.0
			_posed[id] = -1
		if _stood[id] != slot:
			_stood[id] = slot
			_seen[id] = 0.0
		var wanted := up and stone.risen >= 1.0 and (open or (not _landed & bit and filled != EVERYONE))
		if still or not (wanted or open):
			_seen[id] = 1.0 if wanted else 0.0
		else:
			_seen[id] = move_toward(_seen[id], 1.0 if wanted else 0.0, dt / POP)
		blank.visible = _seen[id] > 0.0
		if not blank.visible:
			continue
		var next := 1.0 if id == cursor else 0.0
		if _next[id] != next:
			_next[id] = next if still or _next[id] < 0.0 else move_toward(_next[id], next, dt / POP)
			var tone := OPEN.lerp(invites(id), _next[id])
			blank.paint(&"cutout", Vector4(tone.r, tone.g, tone.b, 1.0))
		blank.position = stone.top()
		blank.scale = Vector3.ONE * stature() / Cast.PIXELS * ease(_seen[id], 0.5)
		blank.aim = Vector2(1.0 if slot < 2 else -1.0, 0)
		if not still:
			_posed[id] = -1
			blank.perform(Act.IDLE, dt * 0.6, Vector2.ZERO)
		elif _posed[id] != slot:
			_posed[id] = slot
			for i: int in 14:
				blank.perform(Act.IDLE, 0.05, Vector2.ZERO)


# The colour of the shape of whoever joins next.
static func invites(id: int) -> Color:
	return Color(Look.CREW[id][0]).lerp(Look.PAPER, 0.3)


# How tall everybody stands: a bit less when one of them would reach too high.
static func stature() -> float:
	var highest := HEADROOM
	for head: float in heads.values():
		highest = maxf(highest, head)
	return TALL * HEADROOM / highest


func _stone(i: int) -> void:
	var stone := Plinth.new()
	add_child(stone)
	stone.position.x = (PLACES[i] - Canyon.ORIGIN.x) / Stage.UNIT
	stone.build(canyon, "", STONE, SUNK, 340 + i)
	stone.foot = -DEEP
	stones.append(stone)


func _blank(i: int) -> void:
	_blanks.append(_shape(i))


# The shape of whoever stands on an open place for now.
func _shape(id: int) -> FighterModel:
	var shape: FighterModel = FighterModel.build(id)
	shape.visible = false
	add_child(shape)
	return shape


# One more second of a bro standing around, to see how high his head gets.
func _watch(bro: int, second: int) -> void:
	if second == 0:
		_sitter = FighterModel.build(0, bro)
		_sitter.visible = false
		add_child(_sitter)
		heads[bro] = 0.0
		for step: int in 14:
			_sitter.perform(Act.IDLE, 0.05, Vector2.ZERO)
	for step: int in roundi(1.0 / GLANCE):
		_sitter.perform(Act.IDLE, GLANCE, Vector2.ZERO)
		heads[bro] = maxf(heads[bro], _crown(_sitter) * TALL / Cast.PIXELS * Stage.UNIT)
	if second == ROUND - 1:
		_sitter.queue_free()
		_sitter = null


# How high the head of somebody reaches right now, in their own units. What swings from it doesn't count: the ends of a headband
# may well wave behind a mark.
static func _crown(who: FighterModel) -> float:
	var boxes: Array = who._parts[0].mesh.get_meta(&"boxes")
	var owners := who.figure.pieces()
	for trail: Physique.Trail in who.figure.trails:
		for link: int in trail.spots.size() - 1:
			owners[trail.first + link] = Physique.LOOSE
	var high := 0.0
	for bone: int in mini(boxes.size(), owners.size()):
		var box: AABB = boxes[bone]
		if owners[bone] == Physique.SKULL and box.has_volume():
			for corner: int in 8:
				high = maxf(high, who.spot(bone, box.get_endpoint(corner)).y)
	return high


func _versus(i: int) -> void:
	var tall: float = SIGNS[i][1]
	var middle: float = SIGNS[i][0]
	var riser := Riser.new()
	_word("VS", tall, Vector3.ZERO, STRATA, 360 + i * 2, riser.node)
	riser.stands = Vector3((middle - Canyon.ORIGIN.x) / Stage.UNIT, -0.1, 0.9)
	riser.deep = tall + 0.6
	riser.node.visible = false
	add_child(riser.node)
	_signs.append(riser)


# A word carved from the rock. "at" is the middle of its foot, and "key" makes it one of a kind.
func _word(word: String, tall: float, at: Vector3, layers: Array, key: int, to: Node3D, rim := RIM) -> void:
	var unit := tall / 100.0
	var pens := Letters.layout(word, 4.0)
	for k: int in word.length():
		var glyph := Letters.glyph(word[k])
		var cut := Carve.new(key + k)
		cut.layers = layers.map(func(layer: Array) -> Array: return [layer[0] * tall, layer[1]])
		cut.top = tall
		cut.sway = 0.08
		cut.letter(glyph, Vector3.ZERO, tall, tall * 0.42, 3.6, 8.0)
		var corner := at + Vector3((pens[k] - pens[-1] * 0.5) * unit, 0, 0)
		canyon.add(cut.mesh(), corner, canyon.rock, to)
		canyon.add(Canyon.edge(glyph.pieces[0], unit, rim, Look.INK), corner - Vector3(0, 0, 0.1), canyon.rock, to)


# The name stands out from the moon or the sun, and moves along with it.
func _name(team: int) -> void:
	var size := Stage.UNIT * Canyon.AWAY / (Canyon.AWAY + BEHIND - PROUD)
	var spot := Canyon.behind(NAMES[team], Canyon.AWAY + BEHIND - PROUD) - _emblems[team].stands
	var tall := NAME / size
	_word(SIDES[team], tall, spot - Vector3(0, tall * 0.5, 0), CHALK, 390 + team * 5, _emblems[team].node, BOLD_RIM)


func _emblem(team: int) -> void:
	var away := Canyon.AWAY + BEHIND
	var tall := EMBLEM / Stage.UNIT * away / Canyon.AWAY
	var unit := tall / 100.0
	var glyph := crest(team)
	var tones: Array = Look.TEAM[team]
	var bright: Color = tones[0]
	var deep: Color = tones[1]
	var cut := Carve.new(380 + team)
	cut.bleached = false
	cut.layers = [[0.3 * tall, bright], [0.25 * tall, bright.lerp(deep, 0.5)], [0.5 * tall, deep]]
	cut.top = tall * 0.5
	var corner := Vector3(-glyph.width * 0.5 * unit, -tall * 0.5, 0)
	cut.letter(glyph, corner, tall, 1.4, 3.0, 8.0)
	var riser := Riser.new()
	canyon.add(cut.mesh(), Vector3.ZERO, canyon.rock, riser.node)
	canyon.add(Canyon.edge(glyph.pieces[0], unit, 3.0, Look.INK), corner - Vector3(0, 0, 0.1), canyon.rock, riser.node)
	riser.stands = Canyon.behind(TEAMS[team], away)
	riser.deep = riser.stands.y + tall * 0.5 + 0.5
	riser.takes = 0.5
	riser.node.visible = false
	add_child(riser.node)
	_emblems.append(riser)


# What stands behind a team: the moon or the sun. The icon's rays are too fine to carve, so the sun is one chunky star.
static func crest(team: int) -> Letters.Glyph:
	if team == 0:
		return Letters.glyph(Icon.MOON)
	if not _sun:
		var ring := PackedVector2Array()
		for i: int in 20:
			ring.append(Vector2(50, 50) + Vector2.UP.rotated(TAU * i / 20.0) * (34.0 if i % 2 else 50.0))
		_sun = Letters.Glyph.new()
		_sun.pieces.append(Letters.piece(ring))
		_sun.width = 100.0
	return _sun
