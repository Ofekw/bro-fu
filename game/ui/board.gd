extends Node2D
## The score at the top of the screen: who's ahead, who's out and how long is left.
##
## The plate in the middle speaks for the game. It opens to say what's happening and closes on
## the clock again, so no words ever lie over the middle of the fight. Three sides leave no middle,
## so there it stands in front of them. The board draws in while it has nothing to say and fades while
## someone fights behind it. Between maps it comes down, takes the new point and goes back.

const Badge = preload("res://game/ui/badge.gd")
const Consolation = preload("res://game/ui/consolation.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Type = preload("res://game/ui/type.gd")

# The middle of its top edge, and where it goes between maps.
const TOP := Vector2(640, 5)
const CENTER := Vector2(640, 268)
# How big it is at the top while it speaks and while it doesn't, and the widest it may get there, because signs hang right
# beside it. Then the same for the middle.
const SPEAKING := 1.0
const REST := 0.74
const SPREAD := 616.0
const ZOOM := 2.3
const BROAD := 1160.0
const TALL := 38.0
const SEAM := 4.0
const STONE := 13.5
# Room for one badge, for the line between two teammates, and for the points beside them.
const BADGE_STEP := 35.0
const LINK := 15.0
const SLOT := Vector2(17, 16)
const SLOT_STEP := 21.0
const DIGITS := 21.0
# That line beats while they have a Bro-Fu to come, and runs flat after it. One unit is this big.
const BEAT := 21.0
const PULSE := [Vector2(-0.5, -0.11), Vector2(-0.25, -0.11), Vector2(-0.09, -0.5), Vector2(-0.02, -0.5), Vector2(0.11, -0.02),
	Vector2(0.14, -0.11), Vector2(0.5, -0.11), Vector2(0.5, 0.11), Vector2(0.28, 0.11), Vector2(0.14, 0.5), Vector2(0.06, 0.5),
	Vector2(-0.06, 0.02), Vector2(-0.11, 0.11), Vector2(-0.5, 0.11)]
const FLAT := [Vector2(-0.5, -0.09), Vector2(0.5, -0.09), Vector2(0.5, 0.09), Vector2(-0.5, 0.09)]
const POP := 0.34
# How long the board sits in the middle before the new point lands.
const LAND := 0.26
# Space around the words on the middle plate, and the narrowest that plate is drawn.
const PAD := 15.0
const SLIM := 12.0
# How much bigger words are that it shouts. The plate keeps its edge around them and just fits the space that signs leave it.
const SHOUTS := 1.65
# The ring around a world effect's icon, and the room it takes beside other words.
const RING := 15.0
const RING_ROOM := 34.0
# How fast the middle plate opens, and how long one thing on it takes to make way for the next.
const OPEN := 30.0
const SWAP := 0.06
# While the world turns, everyone hangs in the air, some of them right behind it. So it goes up this far, out of the picture,
# within this time, and comes back once the world stands still.
const ABOVE := 64.0
const LEAVES := 0.15
const DECIDER := "MATCH POINT"
# While someone who's out can back one of the others, their plate lists those, and then says whom they back. It asks for attention
# until this long after they've chosen. In the list, half the height of a stone and the step to the next, for two and for three of
# them, and the length and half the width of the tip on the side to push to. Then how far from their own stone's space the heart,
# whoever they back, the plus and the extra shot are, and half the height of that. Until they've chosen, the last two are on a tab
# of this size under their plate.
const STAKES := 1.0
const OFFERS: Array[Vector2] = [Vector2(11.5, 30.0), Vector2(9.5, 24.0)]
const TIP := Vector2(6.5, 5.5)
const BACKS := [4.0, 28.0, 53.0, 71.0]
const EXTRA := 12.0
const TAB := Vector2(58, 28)

var series: Series
var still := false
# 0 at the top of the screen, 1 in the middle.
var focus := 0.0
# 1 while it's out of the picture.
var away := 0.0
# Set while something in the fight is behind the board.
var covering := false
var time := 0.0
var _shown: Array[int] = [0, 0, 0, 0]
var _before: Array[int] = [0, 0, 0, 0]
var _pop: Array[float] = [0.0, 0.0, 0.0, 0.0]
# Who gets which power-up for having lost the round, for as long as the board is in the middle.
var _presents: Array[Vector2i] = []
# This map's points, where it takes maps to win the match.
var _count: Array[int] = [0, 0, 0, 0]
var _blip: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _clear := 1.0
var _size := SPEAKING
var _drawn := []
# What the middle plate is saying, how wide that is and how much longer it stays.
var _words := ""
var _length := 0.0
var _hold := 0.0
# The color the plate takes meanwhile, if it has one.
var _tone := Color.TRANSPARENT
# Whether it shouts them, and how big they are.
var _loud := false
var _big := 1.0
# How plainly the plate shows those words, or the clock or crown it carries the rest of the time.
var _said := 0.0
var _idle := 1.0
var _wide := 0.0
# How plainly it shows a world effect, and the last one there was.
var _ring := 0.0
var _effect := Rules.World.NORMAL
# Which way the rock turns with it, -1 for left.
var _way := 1
# 1 as an effect hits, then back to 0, for the jolt that gives its ring.
var _struck := 0.0
# Set once the running effect is about to wear off.
var _ending := false
# 1 while the sides keep their scores folded away.
var _fold := 0.0
var _sudden := false
# How plainly each player's plate shows their bet, whom it says they back, which is -1 while they choose, and how much longer it
# asks for attention.
var _stake: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _picks: Array[int] = [-1, -1, -1, -1]
var _stays: Array[float] = [0.0, 0.0, 0.0, 0.0]
# Whoever a push to the left, up and to the right goes to, or -1.
var _offer: Array[int] = [-1, -1, -1]


func show_match(game: Series) -> void:
	series = game
	focus = 0.0
	away = 0.0
	_clear = 1.0
	_size = SPEAKING
	_pop.fill(0.0)
	_count.fill(0)
	_blip.fill(0.0)
	_drawn = []
	_hold = 0.0
	_said = 0.0
	_idle = 1.0
	_wide = 0.0
	_loud = false
	_big = 1.0
	_ring = 0.0
	_struck = 0.0
	_fold = 0.0
	_stake.fill(0.0)
	_stays.fill(0.0)
	if series:
		_shown.assign(series.scores)
		_before.assign(series.scores)


func open_map() -> void:
	_before.assign(series.scores)
	_count.fill(0)
	_blip.fill(0.0)
	_sudden = false
	_ending = false
	_stake.fill(0.0)
	_stays.fill(0.0)
	_hold = 0.0
	_wide = maxf(_wide, _room(false))
	var ready := series.queue_opens_at()
	if series.map == 1:
		# Nobody has a point yet, so the match's name can have that room.
		_fold = 1.0
		say(Icon.mode(series.mode, series.rules.swords) + " " + series.rules.mode_name(series.mode), ready)
	elif series.arena.lies:
		say(Rules.world_name(Rules.World.TILT), ready)
	elif series.to_win:
		if series.scores.max() == series.to_win - 1:
			say(DECIDER, ready)
	elif series.map == series.map_limit:
		say("FINAL MAP", ready)


func hear(kind: StringName, value: int) -> void:
	match kind:
		&"go":
			say("GO!", 0.42, Look.GLOW)
		&"warning" when not series.rules.swords:
			say("LAST STAND", 1.0)
		&"omen":
			_ending = not value
		&"world":
			_ending = false
			if value:
				_struck = 1.0
		&"overtime":
			say("NEXT POINT WINS", 1.5)
		&"result":
			if series.timed or _loud:
				_hold = 0.0
			if series.to_win and series.round_winner < 0:
				say("DRAW" if series.timed else "WIPEOUT", series.intermission)


# Opens the middle plate on a few words. With a "tone" it lights up in that color, and the words turn dark. The scores fold away
# for words it shouts.
func say(words: String, hold: float, tone := Color.TRANSPARENT, loud := false) -> void:
	_hold = hold
	_tone = tone
	_loud = loud
	if words != _words:
		_words = words
		_length = Type.width(words, DIGITS)
		_said = 0.0


# The board's own space on screen, for telling whether it hides anything.
func area() -> Rect2:
	var size := Vector2(_span(), _tall() + (0.0 if series.to_win else 12.0)) * _at_top()
	return Rect2(TOP - Vector2(size.x * 0.5, 0), size)


# How tall the middle plate is.
func _tall() -> float:
	return TALL + DIGITS * (_big - 1.0)


# How big it is at the top right now.
func _at_top() -> float:
	return minf(_size, SPREAD / _span())


# Over a paused match it waits at the top, wherever it was. The next tick puts it back.
func step_aside() -> void:
	position = TOP + Vector2(0, TALL * 0.5 * REST)
	scale = Vector2.ONE * REST
	modulate.a = 1.0


func tick(dt: float) -> void:
	time += dt
	_struck = 0.0 if still else maxf(0.0, _struck - dt / POP)
	var result := series.phase == Series.Phase.RESULT and series.clock >= Series.RESULT_GUARD
	var goal := 1.0 if result else 0.0
	focus = goal if still else move_toward(focus, goal, dt / 0.2)
	if result and series.perks:
		_presents.assign(series.perks.presents)
	elif focus == 0.0:
		_presents.clear()
	var turning := float(series.arena.turn != null and focus == 0.0)
	away = turning if still else move_toward(away, turning, dt / LEAVES)
	var landed := not result or series.clock >= Series.RESULT_GUARD + (0.0 if still else LAND)
	var waiting := series.phase == Series.Phase.RESULT and not (result and landed)
	for side: int in series.sides:
		_pop[side] = maxf(0.0, _pop[side] - dt)
		_blip[side] = maxf(0.0, _blip[side] - dt)
		if series.by_map and _count[side] != series.tally[side]:
			_count[side] = series.tally[side]
			_blip[side] = POP
		# A map someone has won waits for the board to reach the middle.
		if _shown[side] != series.scores[side] and not (waiting and series.to_win):
			_shown[side] = series.scores[side]
			_pop[side] = POP
			if series.to_win and _shown[side] == series.to_win - 1:
				say(DECIDER, series.intermission)
	_talk(dt)
	if series.bets:
		for body: Fighter in series.fighters:
			_follow_bet(body.id, dt)
	var tempting: bool = _stays.max() > 0.0
	var betting: bool = _stake.max() > 0.0
	# What it says stays readable over a fighter. The rest of the time the fighter matters more.
	_clear = move_toward(_clear, 1.0 if not covering or focus > 0.0 else 0.6 if _said > 0.0 or tempting else 0.3, dt / 0.15)
	modulate.a = _clear
	# In the fight, it only takes this much room while it has something to say.
	var quiet := series.phase == Series.Phase.PLAY and _hold <= 0.0 and _said == 0.0 and not _hurry() and not betting
	_size = lerpf(_size, REST if quiet else SPEAKING, 1.0 if still else 1.0 - exp(-dt * 10.0))
	var ease_in := smoothstep(0.0, 1.0, focus)
	position = (TOP + Vector2(0, TALL * 0.5 * _at_top() - ABOVE * smoothstep(0.0, 1.0, away))).lerp(CENTER, ease_in)
	scale = Vector2.ONE * lerpf(_at_top(), minf(ZOOM, BROAD / _span()), ease_in)
	var facts := _facts()
	if facts != _drawn:
		_drawn = facts
		queue_redraw()


# Someone's plate shows whom they can back for as long as they can, and then whom they back while that one's up.
func _follow_bet(id: int, dt: float) -> void:
	var live := series.phase == Series.Phase.PLAY
	var asks := live and series.bets.asks(id, series.controls.seats[id])
	var pick := series.bets.pick_of(id) if live else -1
	var shows := asks or pick >= 0
	if asks:
		_offer.assign(series.bets.ways)
	if shows and pick != _picks[id]:
		_picks[id] = pick
		_stake[id] = 0.0
	_stays[id] = STAKES if asks else maxf(0.0, _stays[id] - dt) if live else 0.0
	_stake[id] = float(shows) if still else move_toward(_stake[id], float(shows), dt / (SWAP * 2.0))


# Moves the middle plate towards what it should say.
func _talk(dt: float) -> void:
	if not _sudden and not series.timed and series.phase == Series.Phase.PLAY and series.elapsed >= series.sudden:
		_sudden = true
		if series.rules.swords and series.rules.disarms:
			# Until now a first cut only took a sword. Everyone's marker says that this is over, and this says what that means.
			say("ONE HIT " + Icon.SKULL, 1.8, Color.TRANSPARENT, true)
		else:
			say("SUDDEN DEATH", 1.2)
	_hold -= dt
	# Nothing talks over the last seconds of a map, until they're over.
	var speaking := _hold > 0.0 and (_late() or not (series.timed and _hurry()))
	var world := _world_shown()
	if world:
		_effect = world
		if _coming() or _ending:
			_way = series.arena.way
	_ring = move_toward(_ring, 1.0 if world else 0.0, dt / SWAP)
	# The plate opens before the words come, and they leave before it closes.
	var goal := _room(speaking)
	if speaking or _said == 0.0:
		var step := 1.0 if still else 1.0 - exp(-OPEN * dt)
		_wide = lerpf(_wide, goal, step)
		_big = lerpf(_big, SHOUTS if speaking and _loud else 1.0, step)
		var folds := _loud or (series.map == 1 and series.phase == Series.Phase.READY)
		_fold = lerpf(_fold, 1.0 if speaking and folds else 0.0, step)
	_said = move_toward(_said, 1.0 if speaking and _wide > goal - PAD * 2.0 else 0.0, dt / SWAP)
	_idle = move_toward(_idle, 0.0 if speaking or _said > 0.0 else 1.0, dt / SWAP)


# How wide the middle plate should be. In front of three sides it's away while it has nothing to say.
func _room(speaking: bool) -> float:
	var ring := RING_ROOM if _world_shown() else 0.0
	if speaking:
		return _length * (SHOUTS if _loud else 1.0) + PAD * 2.0 + ring
	if series.timed:
		return 62.0 + ring
	if _clock():
		return 52.0 + ring
	return 52.0 if series.sides.size() != 3 or ring else 0.0


# Everything the picture shows. Cutting its shapes is slow, so it's only drawn again when one of these changes.
func _facts() -> Array:
	var beat := 0.0
	if focus > 0.0 or _pop.max() > 0.0 or _blip.max() > 0.0 or _struck > 0.0:
		beat = time
	elif _hurry() or _fading() or _stays.max() > 0.0 or (series.to_win and _shown.max() == series.to_win - 1):
		beat = snappedf(time, 1.0 / 30.0)
	var facts := [beat, series.phase, series.round_winner, series.map, _clock(), _shown.duplicate(), _count.duplicate(),
		_stake.duplicate(), _picks.duplicate(),
		_world_shown(), _way, _coming(), snappedf(_share(), 0.01),
		_words, snappedf(_wide, 0.1), snappedf(_big, 0.01), snappedf(_said, 0.01), snappedf(_idle, 0.01), snappedf(_ring, 0.01),
		snappedf(_fold, 0.01)]
	for pair: Series.BroFu in series.bros:
		facts.append(pair.spent)
	for body: Fighter in series.fighters:
		facts.append(-2.0 if _undead(body) else -1.0 if body.hp > 0 else -3.0 if body.grave else 2.0 + snappedf(body.head.left, 0.05) if _hopping(body) else snappedf(_back(body), 0.03))
	return facts


func _draw() -> void:
	if not series:
		return
	var sheet := Pen.Sheet.new(self)
	var many := series.sides.size()
	var wide := _side_width()
	var pen := -_span() * 0.5
	for i: int in many:
		if i == _before_core():
			if _wide > SLIM:
				_core(sheet, pen + _wide * 0.5)
			pen += _wide + minf(_wide, SEAM)
		_side(sheet, series.sides[i], pen + wide * 0.5, wide, _before_core() and i >= _before_core())
		pen += wide + SEAM
	if not series.to_win:
		_maps(sheet, Vector2(0, TALL * 0.5 + 8.0))
	sheet.draw(self)


# How many sides stand to the left of the middle plate. Three leave no middle.
func _before_core() -> int:
	return 0 if series.sides.size() == 3 else series.sides.size() / 2


func _span() -> float:
	var many := series.sides.size()
	return many * (_side_width() + SEAM) - SEAM + _wide + minf(_wide, SEAM)


func _crew(side: int) -> Array[int]:
	var crew: Array[int] = []
	for id: int in series.players:
		if series.side_of(id) == side:
			crew.append(id)
	return crew


func _side_width() -> float:
	var badges := BADGE_STEP * (2 if series.pairs else 1)
	var score := SLOT_STEP * series.to_win + (50.0 if series.timed else 0.0)
	return 26.0 + badges + (LINK if series.bros else 0.0) + score * (1.0 - _fold)


# "flip" mirrors the order, so both sides fill towards the crown between them.
func _side(sheet: Pen.Sheet, side: int, x: float, wide: float, flip: bool) -> void:
	var pair := series.pairs
	var tones: Array = Look.TEAM[side] if pair else Look.CREW[side]
	var way := -1.0 if flip else 1.0
	var won := series.phase == Series.Phase.RESULT and series.round_winner == side and focus > 0.0
	var stake := 0.0 if pair else _stake[side]
	if _presents:
		var since := series.clock - Series.RESULT_GUARD - LAND if series.phase == Series.Phase.RESULT and not still else INF
		Consolation.draw(sheet, _presents, _crew(side), Vector2(x, TALL * 0.5), way, since, focus)
	# The frame lets go at the end.
	var lure := minf(stake, _stays[side] * 4.0)
	if stake > 0.0 and _picks[side] < 0:
		var tab := Vector2(x, (TALL + TAB.y) * 0.5 - 2.0)
		sheet.fill(Pen.bar(tab, TAB), [Color(Look.NAVY, stake)])
		sheet.frame(Pen.bar(tab, TAB - Vector2(3, 3)), Color(tones[0], lure), 3.0)
		_extra(sheet, side, tab, 1.0, stake, lure)
	_plate(sheet, Vector2(x, 0), wide, Look.NAVY)
	var close := _words == DECIDER and _shown[side] == series.to_win - 1
	var framed := maxf(focus if won else 0.0, maxf(_said if close else 0.0, lure))
	if framed > 0.0:
		sheet.frame(Pen.bar(Vector2(x, 0), Vector2(wide - 3.0, TALL - 3.0)), Color(tones[0], framed), 3.0)
	var pen := x - way * (wide * 0.5 - 12.0)
	var bros := series.bro(_crew(side)[0])
	if bros:
		var place := Transform2D(0, Vector2(BEAT, BEAT), 0, Vector2(pen + way * (BADGE_STEP + LINK * 0.5), 0))
		sheet.fill(place * PackedVector2Array(FLAT if bros.spent else PULSE), [Color(tones[2], 0.8) if bros.spent else Look.PAPER])
	for id: int in _crew(side):
		var at := Vector2(pen + way * BADGE_STEP * 0.5, 0)
		pen += way * BADGE_STEP
		var body := series.fighters[series.players.find(id)]
		if body.hp > 0 or _undead(body):
			var bounce := 0.12 * absf(sin(series.clock * 9.0)) * focus if won and not still else 0.0
			Badge.put(sheet, id, at, STONE * (1.0 + bounce), 1.0, Icon.HAND if _undead(body) else "")
		elif body.grave:
			Badge.put_buried(sheet, id, at, STONE)
		elif _hopping(body):
			# Down to their head but not out yet. The ring around them is the time it has left.
			sheet.arc(at, STONE + 2.5, 2.6, 1.0, Color(Look.WARNING, 0.3))
			sheet.arc(at, STONE + 2.5, 2.6, body.head.left / Fighter.Head.LIFE, Look.WARNING)
			Badge.put(sheet, id, at, STONE * 0.76)
		else:
			# A bet needs their number more than the cross. The hollow stone already says they're out.
			Badge.put_out(sheet, id, at, STONE, _back(body), stake > 0.5 or _stays[side] > 0.0)
		if bros and id == bros.ids[0]:
			pen += way * LINK
	pen += way * 5.0
	if series.to_win:
		_slots(sheet, side, pen, way, tones, 1.0 - stake)
		if stake > 0.0:
			_bet(sheet, side, pen, way, stake, lure)
		pen += way * SLOT_STEP * series.to_win * (1.0 - _fold)
	if series.timed:
		_points(sheet, side, pen + way * 23.0 * (1.0 - _fold), tones)


# Whether someone is a zombie, or their hand has come out of the ground. As long as they're up, their side isn't beaten.
static func _undead(body: Fighter) -> bool:
	return body.grave.out > 0.0 if body.grave else body.hp > 0 and body.undead


# Whether someone is down to a head that a teammate can still catch.
func _hopping(body: Fighter) -> bool:
	return body.head != null and not body.head.lost and series.teammate(body) != null


# How far a player who is out has come towards their return.
func _back(body: Fighter) -> float:
	if not series.timed or series.phase != Series.Phase.PLAY or body.return_in <= 0.0:
		return 0.0
	# Nobody returns once the map is over, unless it goes on for being level.
	if not series.by_map and series.elapsed + body.return_in > series.rules.seconds:
		return 0.0
	return clampf(1.0 - body.return_in / series.out_for, 0.02, 1.0)


func _slots(sheet: Pen.Sheet, side: int, pen: float, way: float, tones: Array, seen: float) -> void:
	var score := _shown[side]
	var room := 1.0 - _fold
	for i: int in series.to_win:
		var at := Vector2(pen + way * (SLOT_STEP * i + SLOT.x * 0.5) * room, 0)
		if i >= score:
			var last := score == series.to_win - 1 and i == score
			sheet.fill(Pen.bar(at, SLOT), [Color(tones[1], (0.55 + 0.3 * _beat()) * seen) if last else Color(tones[2], 0.5 * room * seen)])
			continue
		var new := i == score - 1 and score > _before[side] and not still
		var share := _pop[side] / POP if new else 0.0
		var stone := Pen.bar(at, SLOT * (1.0 + 1.1 * share * share))
		if share > 0.0:
			sheet.glow(stone, Color(Look.GLOW, share * seen), 14.0 * share)
		sheet.gem(stone, Color((tones[0] as Color).lerp(Color.WHITE, share), seen), Color((tones[1] as Color).lerp(Color.WHITE, share), seen))


# A bet, beside the stone of whoever makes it: first everyone they can back, then a heart, whoever they do back, and the shot that
# earns them if they're right.
func _bet(sheet: Pen.Sheet, id: int, pen: float, way: float, seen: float, lure: float) -> void:
	var tone: Color = Look.CREW[id][0]
	var pick := _picks[id]
	if pick < 0:
		_list(sheet, tone, pen + way * SLOT_STEP * series.to_win * 0.5, seen)
		return
	sheet.type(Icon.HEART, Vector2(pen + way * BACKS[0], -8.0), 16.0, Color(tone, seen), Type.MID)
	Badge.put(sheet, pick, Vector2(pen + way * BACKS[1], 0), STONE, seen)
	_extra(sheet, id, Vector2(pen + way * (BACKS[2] + BACKS[3]) * 0.5, 0), way, seen, lure)


# A plus and the shot that a right guess earns them, around this place.
func _extra(sheet: Pen.Sheet, id: int, at: Vector2, way: float, seen: float, lure: float) -> void:
	var gold: Color = Look.GOLD[1]
	var half := Vector2(way * (BACKS[3] - BACKS[2]) * 0.5, 0)
	sheet.type("+", at - half - Vector2(0, 8), 16.0, Color(gold, seen), Type.MID)
	var pulse := _beat() * lure
	var shot := Badge.shard(id, at + half, EXTRA * (1.0 + 0.15 * pulse))
	sheet.glow(shot, Color(gold, 0.7 * seen), 7.0)
	sheet.fill(shot, [Color(gold.lerp(Look.GOLD[0], pulse), seen)])


# Everyone who can be backed, around this place, each with a tip on the side to push to.
func _list(sheet: Pen.Sheet, tone: Color, middle: float, seen: float) -> void:
	var many := _offer.size() - _offer.count(-1)
	if many == 0:
		return
	var sizes := OFFERS[clampi(many - 2, 0, 1)]
	var at := Vector2(middle - sizes.y * (many - 1) * 0.5, 3.0 if _offer[1] >= 0 else 0.0)
	for i: int in _offer.size():
		if _offer[i] < 0:
			continue
		Badge.put(sheet, _offer[i], at, sizes.x, seen)
		var toward := Vector2.UP if i == 1 else Vector2(i - 1, 0)
		var base := at + toward * (sizes.x + 2.0 + _beat())
		var side := toward.orthogonal() * TIP.y
		sheet.fill(PackedVector2Array([base + toward * TIP.x, base - side, base + side]), [Color(tone, seen)])
		at.x += sizes.y


func _points(sheet: Pen.Sheet, side: int, x: float, tones: Array) -> void:
	var by_map := series.by_map
	var share := 0.0 if still else (_blip if by_map else _pop)[side] / POP
	var tint := (tones[0] as Color).lerp(Color.WHITE, share)
	var tall := DIGITS * (1.18 if share > 0.6 else 1.0)
	sheet.type(str((_count if by_map else _shown)[side]), Vector2(x, -tall * 0.5), tall, Color(tint, 1.0 - _fold), Type.MID)
	var gain := 0 if by_map else series.scores[side] - _before[side]
	if focus > 0.0 and gain > 0:
		sheet.type("+%d" % gain, Vector2(x, TALL * 0.5 + 9.0), 12.0, Color(tint, focus), Type.MID, 1.6, Color(Look.NAVY, focus))


# What the middle counts down. Empty while there's no hurry in LAST MAN STANDING.
func _clock() -> String:
	if _late():
		return Icon.CROWN
	if series.timed:
		return str(maxi(0, ceili(series.rules.seconds - series.elapsed - 0.00001)))
	if series.phase != Series.Phase.PLAY or series.elapsed <= series.countdown:
		return ""
	return Icon.SKULL if series.elapsed >= series.sudden else str(ceili(series.sudden - series.elapsed))


# Whether a map that's level goes on past its time.
func _late() -> bool:
	return series.timed and series.phase == Series.Phase.PLAY and series.elapsed + 0.00001 >= series.rules.seconds


func _hurry() -> bool:
	if series.timed:
		return series.phase == Series.Phase.PLAY and series.rules.seconds - series.elapsed <= 5.0
	return _clock() != ""


func _core(sheet: Pen.Sheet, x: float) -> void:
	var tint := Look.WARNING if _hurry() else Look.NAVY
	# There's no room above it, so it grows downwards.
	var low := (_tall() - TALL) * 0.5
	_plate(sheet, Vector2(x, low), _wide, tint.lerp(Color(_tone, 1.0), _tone.a * _said), _tall())
	if _ring > 0.0:
		_world(sheet, Vector2(x - _wide * 0.5 + RING + 11.0, low))
	var middle := x + RING_ROOM * 0.5 * _ring
	if _said > 0.0:
		var size := DIGITS * _big
		sheet.type(_words, Vector2(middle, low - size * 0.5), size, Color(Look.INK if _tone.a else Look.PAPER, _said), Type.MID)
	if _idle == 0.0:
		return
	var clock := _clock()
	if clock:
		var tall := DIGITS + (2.0 * snappedf(_beat(), 0.25) if _hurry() else 0.0)
		sheet.type(clock, Vector2(middle, low - tall * 0.5), tall, Color(Look.PAPER, _idle), Type.MID)
	elif _ring < 1.0 and series.sides.size() != 3:
		sheet.type(Icon.CROWN, Vector2(x, low - 9.5), 19.0, Color(Look.BUTTER, _idle * (1.0 - _ring)), Type.MID)


# A world effect's icon in its ring. It lights up as the effect hits, and blinks before it wears off.
func _world(sheet: Pen.Sheet, at: Vector2) -> void:
	var tint := Look.PAPER if _hurry() else Look.NEON_PINK
	var seen := _ring
	if _fading() and not still:
		seen *= 0.65 + 0.35 * cos(series.arena.world_left * TAU * 4.0)
	var reach := RING * (1.0 + 0.5 * _struck * _struck)
	sheet.arc(at, reach, 3.0, 1.0, Color(tint, 0.25 * seen))
	sheet.arc(at, reach, 3.0, _share(), Color(tint, seen))
	sheet.type(Icon.world(_effect, _way), at - Vector2(0, 7.5), 15.0, Color(tint if _coming() else Look.PAPER, seen), Type.MID)


# How full that ring is. It fills until the effect hits, then runs out with it.
func _share() -> float:
	return clampf(1.0 - series.coming_in / Series.HEADS_UP if _coming() else series.arena.world_left / series.rules.duration, 0.0, 1.0)


# One that stays until the round is over has nothing to count down, so its ring goes as soon as it has hit. In the sword game that's
# all of them, so there the arrow is enough.
func _world_shown() -> Rules.World:
	if series.rules.swords:
		return Rules.World.NORMAL
	if _coming():
		return series.coming
	return series.arena.world if series.arena.world_left < INF else Rules.World.NORMAL


# Whether a world prize is on its way. One that the end of the map cuts short never hits.
func _coming() -> bool:
	return series.coming != Rules.World.NORMAL and series.phase == Series.Phase.PLAY


func _fading() -> bool:
	return _ending and series.phase == Series.Phase.PLAY


# One bar per map in the match, lit up to this one.
func _maps(sheet: Pen.Sheet, at: Vector2) -> void:
	for i: int in series.map_limit:
		var spot := Pen.bar(at + Vector2((i - (series.map_limit - 1) * 0.5) * 13.0, 0), Vector2(9, 5))
		var tint := Look.PAPER if i == series.map - 1 else Look.BUTTER if i < series.map else Color(Look.NAVY, 0.75)
		sheet.fill(spot, [Color(Look.NAVY, 0.75)], 1.5)
		sheet.fill(spot, [tint])


# The fight shows through a little while the board is at the top.
func _plate(sheet: Pen.Sheet, at: Vector2, wide: float, tint: Color, tall := TALL) -> void:
	sheet.fill(Pen.bar(at, Vector2(wide, tall)), [Color(tint, lerpf(0.86, 1.0, focus))])


# A steady pulse for things that are about to end.
func _beat() -> float:
	return 0.5 if still else 0.5 + 0.5 * sin(time * 8.0)
