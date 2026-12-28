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
# Room for one badge, and for the points beside it.
const BADGE_STEP := 35.0
const SLOT := Vector2(17, 16)
const SLOT_STEP := 21.0
const DIGITS := 21.0
const POP := 0.34
# How long the board sits in the middle before the new point lands.
const LAND := 0.26
# Space around the words on the middle plate, and the narrowest that plate is drawn.
const PAD := 15.0
const SLIM := 12.0
# How much bigger words are that it shouts. The plate keeps its edge around them and just fits the space that signs leave it.
const SHOUTS := 1.65
# How fast the middle plate opens, and how long one thing on it takes to make way for the next.
const OPEN := 30.0
const SWAP := 0.06
# While the world turns, everyone hangs in the air, some of them right behind it. So it goes up this far, out of the picture,
# within this time, and comes back once the world stands still.
const ABOVE := 64.0
const LEAVES := 0.15
const DECIDER := "MATCH POINT"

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
# 1 while the sides keep their scores folded away.
var _fold := 0.0
var _sudden := false
var _final := false


func show_match(game: Series) -> void:
	series = game
	focus = 0.0
	away = 0.0
	_clear = 1.0
	_size = SPEAKING
	_pop.fill(0.0)
	_drawn = []
	_hold = 0.0
	_said = 0.0
	_idle = 1.0
	_wide = 0.0
	_loud = false
	_big = 1.0
	_fold = 0.0
	if series:
		_shown.assign(series.scores)
		_before.assign(series.scores)


func open_map() -> void:
	_before.assign(series.scores)
	_sudden = false
	_final = false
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


func hear(kind: StringName, _value: int) -> void:
	match kind:
		&"go":
			say("GO!", 0.42, Look.GLOW)
		&"result":
			if series.timed or _loud:
				_hold = 0.0
			if series.to_win and series.round_winner < 0:
				say("WIPEOUT", series.intermission)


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
		# A map someone has won waits for the board to reach the middle.
		if _shown[side] != series.scores[side] and not (waiting and series.to_win):
			_shown[side] = series.scores[side]
			_pop[side] = POP
			if series.to_win and _shown[side] == series.to_win - 1:
				say(DECIDER, series.intermission)
	_talk(dt)
	# What it says stays readable over a fighter. The rest of the time the fighter matters more.
	_clear = move_toward(_clear, 1.0 if not covering or focus > 0.0 else 0.6 if _said > 0.0 else 0.3, dt / 0.15)
	modulate.a = _clear
	# In the fight, it only takes this much room while it has something to say.
	var quiet := series.phase == Series.Phase.PLAY and _hold <= 0.0 and _said == 0.0 and not _hurry()
	_size = lerpf(_size, REST if quiet else SPEAKING, 1.0 if still else 1.0 - exp(-dt * 10.0))
	var ease_in := smoothstep(0.0, 1.0, focus)
	position = (TOP + Vector2(0, TALL * 0.5 * _at_top() - ABOVE * smoothstep(0.0, 1.0, away))).lerp(CENTER, ease_in)
	scale = Vector2.ONE * lerpf(_at_top(), minf(ZOOM, BROAD / _span()), ease_in)
	var facts := _facts()
	if facts != _drawn:
		_drawn = facts
		queue_redraw()


# Moves the middle plate towards what it should say.
func _talk(dt: float) -> void:
	if not _final and series.rules.gets_up and series.pairs and not series.timed and series.phase == Series.Phase.PLAY \
			and series.elapsed >= series.countdown:
		# From here on nobody gets up again.
		_final = true
		say("LAST LIFE", 1.2)
	if not _sudden and not series.timed and series.phase == Series.Phase.PLAY and series.elapsed >= series.sudden:
		_sudden = true
		if series.rules.disarms:
			# Until now a first cut only took a sword. Everyone's marker says that this is over, and this says what that means.
			say("ONE HIT " + Icon.SKULL, 1.8, Color.TRANSPARENT, true)
		else:
			say("SUDDEN DEATH", 1.2)
	_hold -= dt
	# Nothing talks over the last seconds of a map, until they're over.
	var speaking := _hold > 0.0 and not (series.timed and _hurry())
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
	if speaking:
		return _length * (SHOUTS if _loud else 1.0) + PAD * 2.0
	if series.timed:
		return 62.0
	return 52.0 if _clock() or series.sides.size() != 3 else 0.0


# Everything the picture shows. Cutting its shapes is slow, so it's only drawn again when one of these changes.
func _facts() -> Array:
	var beat := 0.0
	if focus > 0.0 or _pop.max() > 0.0:
		beat = time
	elif _hurry() or (series.to_win and _shown.max() == series.to_win - 1):
		beat = snappedf(time, 1.0 / 30.0)
	var facts := [beat, series.phase, series.round_winner, series.map, _clock(), _shown.duplicate(), _words,
		snappedf(_wide, 0.1), snappedf(_big, 0.01), snappedf(_said, 0.01), snappedf(_idle, 0.01), snappedf(_fold, 0.01)]
	for body: Fighter in series.fighters:
		facts.append(-1.0 if body.hp > 0 else snappedf(_back(body), 0.03))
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
	var score := SLOT_STEP * series.to_win if series.to_win else 50.0
	return 26.0 + badges + score * (1.0 - _fold)


# "flip" mirrors the order, so both sides fill towards the crown between them.
func _side(sheet: Pen.Sheet, side: int, x: float, wide: float, flip: bool) -> void:
	var tones: Array = Look.TEAM[side] if series.pairs else Look.CREW[side]
	var way := -1.0 if flip else 1.0
	var won := series.phase == Series.Phase.RESULT and series.round_winner == side and focus > 0.0
	if _presents:
		var since := series.clock - Series.RESULT_GUARD - LAND if series.phase == Series.Phase.RESULT and not still else INF
		Consolation.draw(sheet, _presents, _crew(side), Vector2(x, TALL * 0.5), way, since, focus)
	_plate(sheet, Vector2(x, 0), wide, Look.NAVY)
	var close := _words == DECIDER and _shown[side] == series.to_win - 1
	var framed := maxf(focus if won else 0.0, _said if close else 0.0)
	if framed > 0.0:
		sheet.frame(Pen.bar(Vector2(x, 0), Vector2(wide - 3.0, TALL - 3.0)), Color(tones[0], framed), 3.0)
	var pen := x - way * (wide * 0.5 - 12.0)
	for id: int in _crew(side):
		var at := Vector2(pen + way * BADGE_STEP * 0.5, 0)
		pen += way * BADGE_STEP
		var body := series.fighters[series.players.find(id)]
		if body.hp > 0:
			var bounce := 0.12 * absf(sin(series.clock * 9.0)) * focus if won and not still else 0.0
			Badge.put(sheet, id, at, STONE * (1.0 + bounce))
		else:
			Badge.put_out(sheet, id, at, STONE, _back(body))
	pen += way * 5.0
	if series.to_win:
		_slots(sheet, side, pen, way, tones)
	else:
		_points(sheet, side, pen + way * 23.0 * (1.0 - _fold), tones)


# How far a player who is out has come towards their return.
func _back(body: Fighter) -> float:
	if series.phase != Series.Phase.PLAY or body.return_in <= 0.0:
		return 0.0
	# Nobody returns once the map is over.
	if series.timed and series.elapsed + body.return_in > series.rules.seconds:
		return 0.0
	return clampf(1.0 - body.return_in / (series.out_for if series.timed else series.rules.gets_up), 0.02, 1.0)


func _slots(sheet: Pen.Sheet, side: int, pen: float, way: float, tones: Array) -> void:
	var score := _shown[side]
	var room := 1.0 - _fold
	for i: int in series.to_win:
		var at := Vector2(pen + way * (SLOT_STEP * i + SLOT.x * 0.5) * room, 0)
		if i >= score:
			var last := score == series.to_win - 1 and i == score
			sheet.fill(Pen.bar(at, SLOT), [Color(tones[1], 0.55 + 0.3 * _beat()) if last else Color(tones[2], 0.5 * room)])
			continue
		var new := i == score - 1 and score > _before[side] and not still
		var share := _pop[side] / POP if new else 0.0
		var stone := Pen.bar(at, SLOT * (1.0 + 1.1 * share * share))
		if share > 0.0:
			sheet.glow(stone, Color(Look.GLOW, share), 14.0 * share)
		sheet.gem(stone, (tones[0] as Color).lerp(Color.WHITE, share), (tones[1] as Color).lerp(Color.WHITE, share))


func _points(sheet: Pen.Sheet, side: int, x: float, tones: Array) -> void:
	var share := 0.0 if still else _pop[side] / POP
	var tint := (tones[0] as Color).lerp(Color.WHITE, share)
	var tall := DIGITS * (1.18 if share > 0.6 else 1.0)
	sheet.type(str(_shown[side]), Vector2(x, -tall * 0.5), tall, Color(tint, 1.0 - _fold), Type.MID)
	var gain := series.scores[side] - _before[side]
	if focus > 0.0 and gain > 0:
		sheet.type("+%d" % gain, Vector2(x, TALL * 0.5 + 9.0), 12.0, Color(tint, focus), Type.MID, 1.6, Color(Look.NAVY, focus))


# What the middle counts down. Empty while there's no hurry in LAST MAN STANDING.
func _clock() -> String:
	if series.timed:
		return str(maxi(0, ceili(series.rules.seconds - series.elapsed - 0.00001)))
	if series.phase != Series.Phase.PLAY or series.elapsed <= series.countdown:
		return ""
	return Icon.SKULL if series.elapsed >= series.sudden else str(ceili(series.sudden - series.elapsed))


func _hurry() -> bool:
	if series.timed:
		return series.phase == Series.Phase.PLAY and series.rules.seconds - series.elapsed <= 5.0
	return _clock() != ""


func _core(sheet: Pen.Sheet, x: float) -> void:
	var tint := Look.WARNING if _hurry() else Look.NAVY
	# There's no room above it, so it grows downwards.
	var low := (_tall() - TALL) * 0.5
	_plate(sheet, Vector2(x, low), _wide, tint.lerp(Color(_tone, 1.0), _tone.a * _said), _tall())
	if _said > 0.0:
		var size := DIGITS * _big
		sheet.type(_words, Vector2(x, low - size * 0.5), size, Color(Look.INK if _tone.a else Look.PAPER, _said), Type.MID)
	if _idle == 0.0:
		return
	var clock := _clock()
	if clock:
		var tall := DIGITS + (2.0 * snappedf(_beat(), 0.25) if _hurry() else 0.0)
		sheet.type(clock, Vector2(x, low - tall * 0.5), tall, Color(Look.PAPER, _idle), Type.MID)
	elif series.sides.size() != 3:
		sheet.type(Icon.CROWN, Vector2(x, low - 9.5), 19.0, Color(Look.BUTTER, _idle), Type.MID)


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
