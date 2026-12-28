extends Node2D
## The score at the top of the screen: who's ahead, who's out and how long is left.
##
## The plate in the middle speaks for the game. It opens to say what's happening and closes again on
## the clock or on how many maps it takes to win, so no words ever lie over the middle of the fight.
## Three sides leave no middle, so there it stands in front of them. The board draws in while it has
## nothing to say and fades while someone fights behind it. Before the ropes close in, a line under it
## burns down. Between maps it opens into a row for each side, takes the new point and closes again. It
## does that right where it is, unless it would cover whoever has won or whoever has only just gone
## down. Whoever is so far behind that they get a shield has it at the end of their row.

const Badge = preload("res://game/ui/badge.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Type = preload("res://game/ui/type.gd")

# The middle of its top edge.
const TOP := Vector2(640, 5)
# How far its rows stay from the edges of the picture. When they have to make way, they try one spot after
# another this far apart, and rather go this many pixels than cover somebody.
const EDGE := Vector2(16, 12)
const STRIDE := 40.0
const COVERS := 3000.0
# How big it is at the top while it speaks and while it doesn't, and the widest it may get there, because
# signs hang right beside it. Then how big the rows are at most, how tall all of them are together, and how
# far they may reach to one side.
const SPEAKING := 1.0
const REST := 0.9
const SPREAD := 616.0
const ZOOM := 2.3
const HIGH := 300.0
const BROAD := 620.0
const TALL := 38.0
const SEAM := 4.0
# How big a badge and a score are. They're this far apart in size so that nobody reads the two numbers as one.
const STONE := 12.0
const TALLY := 27.0
# From one row to the next. Then the room for one badge, for a score of one digit or up to three, and for the
# bar of whoever leads a timed game, with the number behind it that says what a map has brought. How big that
# number is, and how long the bar takes to grow by it.
const ROW := 42.0
const BADGE_STEP := 31.0
const SCORE: Array[float] = [26.0, 50.0]
const LONGEST := 160.0
const GAIN := 43.0
const GAINED := 17.0
const GROWS := 0.3
const SLOT := Vector2(17, 16)
# How much further to the right its top is than its bottom.
const SLANT := SLOT.y * Pen.LEAN
const SLOT_STEP := 21.0
const DIGITS := 21.0
const POP := 0.34
# How long the rows are up before the new point lands.
const LAND := 0.26
# How wide the tab is that has the shield of whoever is far behind, how long after that point a new one
# comes, and how long that takes.
const GUARD := 42.0
const GUARDS := 0.12
const GUARDED := 0.3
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
const NOBODY := "WIPEOUT"
const COMEBACK := Icon.SHIELD + " COMEBACK SHIELD"
# What the last three seconds before sudden death count down to, and that where a first cut only takes a sword until then.
const ROPES := "ROPES IN "
const ONE_HIT := "ONE HIT IN "
# How much bigger each of those numbers comes in.
const TICKS := 0.35
# The line under the board burns for the last seconds before that, from both ends: how many, how high its groove is, and the line.
const BURNS := Series.WATCH
const GROOVE := 8.0
const WICK := 4.0

var series: Series
var still := false
# What it has to leave in sight between maps, as a function that gives the parts of the screen: see marks.gd.
var spotlight: Callable
# 0 at the top of the screen, 1 opened into rows. The other is the same with a soft start and end.
var focus := 0.0
var _out := 0.0
# The middle of those rows, chosen anew for every map.
var _spot := TOP
# 1 while it's out of the picture.
var away := 0.0
# Set while something in the fight is behind the board.
var covering := false
var time := 0.0
var _shown: Array[int] = [0, 0, 0, 0]
var _before: Array[int] = [0, 0, 0, 0]
var _pop: Array[float] = [0.0, 0.0, 0.0, 0.0]
# How far each side's shield has come out, who has started this map with one, and who has been told what it's called.
var _guard: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _had: Array[bool] = [false, false, false, false]
var _told: Array[bool] = [false, false, false, false]
var _clear := 1.0
var _size := SPEAKING
var _drawn := []
# What the middle plate is saying, how wide that is and how much longer it stays.
var _words := ""
var _length := 0.0
var _hold := 0.0
# The color the plate takes meanwhile, if it has one.
var _tone := Color.TRANSPARENT
# Whether it shouts them, and how big they are. And whether they end in a number that counts down.
var _loud := false
var _big := 1.0
var _counts := false
# How plainly the plate shows those words, or the clock or goal it carries the rest of the time.
var _said := 0.0
var _idle := 1.0
var _wide := 0.0
# 1 while the sides keep their scores folded away.
var _fold := 0.0
# How plainly the line under the board shows.
var _lit := 0.0
var _sudden := false


func show_match(game: Series) -> void:
	series = game
	focus = 0.0
	_out = 0.0
	away = 0.0
	_clear = 1.0
	_size = SPEAKING
	_pop.fill(0.0)
	_guard.fill(0.0)
	_had.fill(false)
	_told.fill(false)
	_drawn = []
	_hold = 0.0
	_said = 0.0
	_idle = 1.0
	_wide = 0.0
	_loud = false
	_big = 1.0
	_fold = 0.0
	_lit = 0.0
	_counts = false
	if series:
		_shown.assign(series.scores)
		_before.assign(series.scores)


func open_map() -> void:
	# What a shield is called goes on into the map in which they have it.
	var comeback := _hold > 0.0 and _words == COMEBACK
	var tone := _tone
	_before.assign(series.scores)
	for side: int in series.sides:
		_had[side] = _keeper(side) >= 0
	_sudden = false
	_hold = 0.0
	_wide = maxf(_wide, _room(false))
	var ready := series.queue_opens_at()
	if series.map == 1:
		# Nobody has a point yet, so what the match is about can have that room.
		_fold = 1.0
		say(Icon.mode(series.mode) + " " + ("FIRST TO %d" % series.to_win if series.to_win
				else series.rules.mode_name(series.mode)), ready)
	elif series.arena.lies:
		say(Rules.world_name(Rules.World.TILT), ready)
	elif series.to_win:
		if series.scores.max() == series.to_win - 1:
			say(DECIDER, ready)
		elif comeback:
			say(COMEBACK, ready, tone)
	elif series.map == series.map_limit:
		say("FINAL MAP", ready)


func hear(kind: StringName, _value: int) -> void:
	match kind:
		&"go":
			say("GO!", 0.42, Look.GLOW)
		&"result":
			if _loud:
				_hold = 0.0
			if series.timed or series.round_winner < 0:
				say(_heading(), series.intermission)


# Opens the middle plate on a few words. With a "tone" it lights up in that color, and the words turn dark. The scores fold away
# for words it shouts.
func say(words: String, hold: float, tone := Color.TRANSPARENT, loud := false) -> void:
	_hold = hold
	_tone = tone
	_loud = loud
	_counts = false
	if words != _words:
		_words = words
		_length = Type.width(words, DIGITS)
		_said = 0.0


# The board's own space on screen, for telling whether it hides anything.
func area() -> Rect2:
	var size := Vector2(_span(), maxf(_tall(), TALL + (12.0 if _lit > 0.0 else 0.0))) * _at_top()
	return Rect2(TOP - Vector2(size.x * 0.5, 0), size)


# How tall the middle plate is.
func _tall() -> float:
	return TALL + DIGITS * (_big - 1.0)


# How big it is at the top right now.
func _at_top() -> float:
	return minf(_size, SPREAD / _span())


# How big it is as rows.
func _in_rows() -> float:
	return minf(minf(ZOOM, HIGH / (ROW * series.sides.size())), BROAD / (_row_width() * 0.5))


# Where the rows go: right to the top, where the board already is, or to the nearest spot where they cover nobody that matters now.
func _settle() -> Vector2:
	# All there will be around the middle of the rows: what it says above them, and the shields behind them.
	var to := Vector2(_row_width(), ROW * series.sides.size()) * 0.5
	var from := -to
	if series.sides.any(func(side: int) -> bool: return _keeper(side) >= 0):
		to.x += SEAM + GUARD
	var above := _heading()
	if above:
		var half := Type.width(above, DIGITS) * 0.5 + PAD
		from = Vector2(minf(from.x, -half), from.y - ROW)
		to.x = maxf(to.x, half)
	var all := Rect2(from * _in_rows(), (to - from) * _in_rows())
	var room := Rect2(EDGE - all.position, Series.Arena.SCREEN - EDGE * 2.0 - all.size)
	var home := Vector2(TOP.x, room.position.y)
	var best := home
	var least := INF
	var matter: Array[Rect2] = []
	if spotlight.is_valid():
		matter.assign(spotlight.call())
	var steps := Vector2i((room.size / STRIDE).ceil())
	for y: int in steps.y + 1:
		for x: int in range(-steps.x, steps.x + 1):
			var spot := (home + Vector2(x, y) * STRIDE).clamp(room.position, room.end)
			var cost := spot.distance_to(home)
			for space: Rect2 in matter:
				if cost >= least:
					break
				cost += COVERS * space.intersection(Rect2(spot + all.position, all.size)).get_area() / space.get_area()
			if cost < least:
				least = cost
				best = spot
	return best


# Over a paused match it waits at the top, wherever it was. The next tick puts it back.
func step_aside() -> void:
	if _out > 0.0:
		_out = 0.0
		_drawn = []
		queue_redraw()
	var size := minf(REST, SPREAD / _span())
	position = TOP + Vector2(0, TALL * 0.5 * size)
	scale = Vector2.ONE * size
	modulate.a = 1.0


func tick(dt: float) -> void:
	time += dt
	var result := series.phase == Series.Phase.RESULT and series.clock >= Series.RESULT_GUARD
	if result and focus == 0.0:
		_spot = _settle()
	var goal := 1.0 if result else 0.0
	focus = goal if still else move_toward(focus, goal, dt / 0.2)
	_out = smoothstep(0.0, 1.0, focus)
	var turning := float(series.arena.turn != null and focus == 0.0)
	away = turning if still else move_toward(away, turning, dt / LEAVES)
	var landed := not result or series.clock >= Series.RESULT_GUARD + (0.0 if still else LAND)
	var waiting := series.phase == Series.Phase.RESULT and not (result and landed)
	for side: int in series.sides:
		_pop[side] = maxf(0.0, _pop[side] - dt)
		# A map someone has won waits until the rows are there.
		if _shown[side] != series.scores[side] and not (waiting and series.to_win):
			_shown[side] = series.scores[side]
			_pop[side] = POP
			if series.to_win and _shown[side] == series.to_win - 1:
				say(DECIDER, series.intermission)
	_shield(dt, result, landed and series.clock >= Series.RESULT_GUARD + (0.0 if still else LAND + GUARDS))
	_talk(dt)
	# What it says stays readable over a fighter. The rest of the time the fighter matters more.
	_clear = move_toward(_clear, 1.0 if not covering or focus > 0.0 else 0.6 if _said > 0.0 else 0.3, dt / 0.15)
	modulate.a = _clear
	# In the fight, it only takes this much room while it has something to say.
	var quiet := series.phase == Series.Phase.PLAY and _hold <= 0.0 and _said == 0.0 and not _hurry()
	_size = lerpf(_size, REST if quiet else SPEAKING, 1.0 if still else 1.0 - exp(-dt * 10.0))
	position = (TOP + Vector2(0, TALL * 0.5 * _at_top() - ABOVE * smoothstep(0.0, 1.0, away))).lerp(_spot, _out)
	scale = Vector2.ONE * lerpf(_at_top(), _in_rows(), _out)
	var facts := _facts()
	if facts != _drawn:
		_drawn = facts
		queue_redraw()


# Whoever starts the next map with a shield because they're so far behind, or -1.
func _keeper(side: int) -> int:
	if series.to_win and series.scores.max() < series.to_win:
		for id: int in _crew(side):
			if series.gets_shield(id):
				return id
	return -1


# What has to stand above the rows once this map is over. If there are two things, the shield can wait: it's there next time too.
func _heading() -> String:
	if series.timed:
		return "MAP %d OF %d" % [series.map, series.map_limit]
	if series.round_winner < 0:
		return NOBODY
	if series.scores[series.round_winner] == series.to_win - 1:
		return DECIDER
	return COMEBACK if series.sides.any(func(side: int) -> bool: return _keeper(side) >= 0 and not _told[side]) else ""


# Whoever had a shield in this map and still needs one has it at the end of their row from the start. For anybody
# else it comes after the point that has put them this far behind, and the first time it says what it's called.
func _shield(dt: float, open: bool, landed: bool) -> void:
	var news: Array[int] = []
	for side: int in series.sides:
		if open and (landed or _had[side]) and _keeper(side) >= 0:
			_guard[side] = 1.0 if still or _had[side] else move_toward(_guard[side], 1.0, dt / GUARDED)
			if not _told[side]:
				news.append(side)
		elif _out == 0.0:
			_guard[side] = 0.0
	if news and _heading() == COMEBACK:
		say(COMEBACK, series.intermission, _tones(news[0])[0] if news.size() == 1 else Color.TRANSPARENT)
		for side: int in news:
			_told[side] = true


# Moves the middle plate towards what it should say.
func _talk(dt: float) -> void:
	if not _sudden and not series.timed and series.phase == Series.Phase.PLAY and series.elapsed >= series.sudden:
		_sudden = true
		if series.rules.disarms:
			# Until now a first cut only took a sword. Everyone's marker says that this is over, and this says what that means.
			say("ONE HIT " + Icon.SKULL, 1.8, Color.TRANSPARENT, true)
	_hold -= dt
	var counting := _hurry() and not series.timed
	if counting:
		var words := (ONE_HIT if series.rules.disarms else ROPES) + _clock()
		if not _counts:
			say(words, 0.0)
			_counts = true
		_words = words
	_lit = move_toward(_lit, float(_left() > 0.0), 1.0 if still else dt / 0.2)
	# Nothing talks over the last seconds of a map, until they're over.
	var speaking := counting or (_hold > 0.0 and not (series.timed and _hurry()))
	# The plate opens before the words come, and they leave before it closes.
	var goal := _room(speaking)
	if speaking or _said == 0.0:
		var step := 1.0 if still else 1.0 - exp(-OPEN * dt)
		_wide = lerpf(_wide, goal, step)
		_big = lerpf(_big, SHOUTS if speaking and _loud else 1.0, step)
		var folds := _loud or _counts or (series.map == 1 and series.phase == Series.Phase.READY)
		_fold = lerpf(_fold, 1.0 if speaking and folds else 0.0, step)
	_said = move_toward(_said, 1.0 if speaking and _wide > goal - PAD * 2.0 else 0.0, dt / SWAP)
	_idle = move_toward(_idle, 0.0 if speaking or _said > 0.0 else 1.0, dt / SWAP)


# How wide the middle plate should be. While it has nothing to say it's away over the rows, and in front of three sides.
func _room(speaking: bool) -> float:
	if speaking:
		return _length * (SHOUTS if _loud else 1.0) + PAD * 2.0
	if focus > 0.0 and series.phase == Series.Phase.RESULT:
		return 0.0
	return _load() + PAD * 2.0


# Everything the picture shows. Cutting its shapes is slow, so it's only drawn again when one of these changes.
func _facts() -> Array:
	var beat := 0.0
	if focus > 0.0 or _pop.max() > 0.0:
		beat = time
	elif _hurry():
		beat = snappedf(time, 1.0 / 30.0)
	var facts := [beat, series.phase, series.round_winner, series.map, _clock(), _shown.duplicate(), _words, _out,
		snappedf(_wide, 0.1), snappedf(_big, 0.01), snappedf(_said, 0.01), snappedf(_idle, 0.01), snappedf(_fold, 0.01),
		snappedf(_lit, 0.01), snappedf(_left(), 0.01)]
	for body: Fighter in series.fighters:
		facts.append(-1.0 if body.hp > 0 else snappedf(_back(body), 0.03))
	return facts


# At the top the plates stand side by side. As rows they lie under each other, so everybody sees whose is the longest, and
# what the middle plate says stands above them.
func _draw() -> void:
	if not series:
		return
	var sheet := Pen.Sheet.new(self)
	var many := series.sides.size()
	var narrow := _side_width()
	var wide := lerpf(narrow, _row_width(), _out)
	var pen := -_span() * 0.5
	for i: int in many:
		if i == _before_core():
			if _wide > SLIM:
				_core(sheet, Vector2(pen + _wide * 0.5, 0).lerp(Vector2(0, -ROW * (many + 1) * 0.5), _out))
			pen += _wide + minf(_wide, SEAM)
		_side(sheet, series.sides[i], Vector2(pen + narrow * 0.5, 0).lerp(Vector2(0, ROW * (i - (many - 1) * 0.5)), _out), wide)
		pen += narrow + SEAM
	if _lit > 0.0:
		_line(sheet)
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


func _tones(side: int) -> Array:
	return Look.TEAM[side] if series.pairs else Look.CREW[side]


# What the middle carries while it has nothing to say: how many maps it takes to win, or how long this one still lasts.
func _sign() -> String:
	return (Icon.CLOCK if series.timed else Icon.mode(series.mode)) + " "


# How wide that is, with room for any time a clock may show.
func _load() -> float:
	return Type.width(_sign() + ("88" if series.timed else str(series.to_win)), DIGITS)


func _side_width() -> float:
	return 24.0 + BADGE_STEP * (2 if series.pairs else 1) + SCORE[0 if series.to_win else 1] * (1.0 - _fold)


# How wide a row is: with a slot for every map it takes to win, or a bar for what they've scored so far.
func _row_width() -> float:
	return _side_width() + 6.0 + (SLOT_STEP * series.to_win if series.to_win else LONGEST)


# The plate of one side, with its middle here: who they are and how much they have.
func _side(sheet: Pen.Sheet, side: int, at: Vector2, wide: float) -> void:
	var tones := _tones(side)
	var won := series.phase == Series.Phase.RESULT and series.round_winner == side
	_plate(sheet, at, wide, Look.NAVY)
	# In the fight there's a frame round whoever needs only one more. Between maps it's round whoever has won this one.
	var framed := _out if won else 0.0
	if series.to_win and _shown[side] == series.to_win - 1:
		framed = maxf(framed, 1.0 - _out)
	if framed > 0.0:
		sheet.frame(Pen.bar(at, Vector2(wide - 3.0, TALL - 3.0)), Color(tones[0], framed), 3.0)
	var pen := at + Vector2(12.0 - wide * 0.5, 0)
	for id: int in _crew(side):
		var spot := pen + Vector2(BADGE_STEP * 0.5, 0)
		pen.x += BADGE_STEP
		var body := series.fighters[series.players.find(id)]
		# As a row it's about who has how much, not about who is still up.
		if body.hp > 0 or _out > 0.5:
			var bounce := 0.12 * absf(sin(series.clock * 9.0)) * _out if won and not still else 0.0
			Badge.put(sheet, id, spot, STONE * (1.0 + bounce))
		else:
			Badge.put_out(sheet, id, spot, STONE, _back(body))
	var room := SCORE[0 if series.to_win else 1] * (1.0 - _fold)
	_score(sheet, side, pen + Vector2(room * 0.5, 0), tones)
	pen.x += room + 6.0
	if _out == 0.0:
		return
	if series.to_win:
		_slots(sheet, side, pen, tones)
	else:
		_bar(sheet, side, pen, tones)
	if _guard[side] > 0.0:
		_tab(sheet, _keeper(side), at + Vector2(wide * 0.5, 0), _guard[side])


# The shield somebody is going to start with, behind the end of their row. It's in the color it will have around them.
func _tab(sheet: Pen.Sheet, id: int, end: Vector2, share: float) -> void:
	var wide := GUARD * smoothstep(0.0, 0.4, share) * _out
	if id < 0 or wide < SLIM:
		return
	var at := end + Vector2(SEAM + wide * 0.5, 0)
	var heat := 1.0 - smoothstep(0.3, 1.0, share)
	var tint: Color = Look.CREW[id][0]
	if heat > 0.0:
		sheet.glow(Pen.bar(at, Vector2(wide, TALL)), Color(Look.GLOW, heat * _out), 14.0 * heat)
	_plate(sheet, at, wide, Look.NAVY)
	var tall := TALLY * (1.0 + 0.6 * heat)
	sheet.type(Icon.SHIELD, at - Vector2(0, tall * 0.5), tall, Color(tint.lerp(Color.WHITE, heat), _out), Type.MID)


func _score(sheet: Pen.Sheet, side: int, at: Vector2, tones: Array) -> void:
	var share := 0.0 if still else _pop[side] / POP
	var words := str(_shown[side])
	# Two digits where there's room for one may lie a little over its edges.
	var tall := TALLY * minf(1.0, (SCORE[0 if series.to_win else 1] + 5.0) / Type.width(words, TALLY)) * (1.18 if share > 0.6 else 1.0)
	sheet.type(words, at - Vector2(0, tall * 0.5), tall, Color(Look.PAPER.lerp(tones[0], share), 1.0 - _fold), Type.MID)


# How far a player who is out has come towards their return in a game with a clock. In the others it's their partner who brings them
# back, and that shows where they lie.
func _back(body: Fighter) -> float:
	# Nobody returns once the map is over.
	if not series.timed or series.phase != Series.Phase.PLAY or series.elapsed + body.return_in > series.rules.seconds:
		return 0.0
	return clampf(1.0 - body.return_in / series.out_for, 0.02, 1.0)


# One stone for every map they've won, in a slot for each that it takes. They come out from behind the number.
func _slots(sheet: Pen.Sheet, side: int, pen: Vector2, tones: Array) -> void:
	var score := _shown[side]
	for i: int in series.to_win:
		var at := pen + Vector2((SLOT_STEP * i + SLOT.x * 0.5) * _out, 0)
		if i >= score:
			var last := score == series.to_win - 1
			sheet.fill(Pen.bar(at, SLOT), [Color(tones[1], (0.55 + 0.3 * _beat()) * _out) if last else Color(Look.COBALT, 0.6 * _out)])
			continue
		var share := _pop[side] / POP if i == score - 1 and score > _before[side] and not still else 0.0
		var stone := Pen.bar(at, SLOT * (1.0 + 1.1 * share * share))
		if share > 0.0:
			sheet.glow(stone, Color(Look.GLOW, share), 14.0 * share)
		var light := (tones[0] as Color).lerp(Color.WHITE, share)
		var dark := (tones[1] as Color).lerp(Color.WHITE, share)
		sheet.gem(stone, Color(light, _out), Color(dark, _out))


# A timed game takes no certain number, so their bar only shows how much they have beside whoever leads. What this map has brought
# is a brighter piece that grows out of its end, with its number behind it.
func _bar(sheet: Pen.Sheet, side: int, pen: Vector2, tones: Array) -> void:
	var since := series.clock - Series.RESULT_GUARD - LAND if series.phase == Series.Phase.RESULT and not still else INF
	var heat := 1.0 - clampf(since / GROWS - 0.5, 0.0, 1.0)
	var long := (LONGEST - GAIN - SLANT) * _out
	var had := long * _before[side] / maxi(1, series.scores.max())
	var has := lerpf(had, long * series.scores[side] / maxi(1, series.scores.max()), ease(clampf(since / GROWS, 0.0, 1.0), 0.4))
	if had > 0.5:
		sheet.gem(_piece(pen, 0.0, had), Color(tones[0], _out), Color(tones[1], _out), 0.0, maxf(0.0, had + SLANT - SLOT.x))
	var from := had + minf(had, 2.5)
	if has - from > 0.5:
		var piece := _piece(pen, from, has)
		if heat > 0.0:
			sheet.glow(piece, Color(Look.GLOW, heat * _out), 14.0 * heat)
		var tint: Color = tones[0]
		sheet.gem(piece, Color(tint.lerp(Color.WHITE, maxf(0.6, heat)), _out), Color(tint.lerp(Color.WHITE, maxf(0.25, heat)), _out),
			0.0, maxf(0.0, has - from + SLANT - SLOT.x))
	if since > 0.0 and series.scores[side] > _before[side]:
		var behind := pen + Vector2(has + SLANT + 5.0, -GAINED * 0.5)
		sheet.type("+%d" % (series.scores[side] - _before[side]), behind, GAINED, Color(Look.PAPER, _out))


# From here to there at every height, so a third of the bar really is one.
func _piece(pen: Vector2, from: float, to: float) -> PackedVector2Array:
	return Pen.slab(Rect2(pen + Vector2(from, -SLOT.y * 0.5), Vector2(to - from + SLANT, SLOT.y)))


# What the middle counts down. In LAST MAN STANDING that's only the last seconds before the ropes close in.
func _clock() -> String:
	if series.timed:
		return str(maxi(0, ceili(series.rules.seconds - series.elapsed - 0.00001)))
	if series.phase != Series.Phase.PLAY or series.elapsed <= series.countdown or series.elapsed >= series.sudden:
		return ""
	return str(ceili(series.sudden - series.elapsed))


# How much of the line under the board is left. It's there once the time until sudden death is no longer than it
# burns, and the first one who goes out sees to that. So it never has to jump.
func _left() -> float:
	var left := series.sudden - series.elapsed
	return clampf(left / BURNS, 0.0, 1.0) if not series.timed and series.phase == Series.Phase.PLAY and left <= BURNS else 0.0


func _hurry() -> bool:
	if series.timed:
		return series.phase == Series.Phase.PLAY and series.rules.seconds - series.elapsed <= 5.0
	return _clock() != ""


func _core(sheet: Pen.Sheet, at: Vector2) -> void:
	var tint := Look.WARNING if _hurry() else Look.NAVY
	# There's no room above it, so it grows downwards.
	at.y += (_tall() - TALL) * 0.5
	_plate(sheet, at, _wide, tint.lerp(Color(_tone, 1.0), _tone.a * _said), _tall())
	if _said > 0.0:
		var ink := Color(Look.INK if _tone.a else Look.PAPER, _said)
		if _counts:
			var leap := TICKS * smoothstep(0.75, 1.0, fposmod(series.sudden - series.elapsed, 1.0)) if _hurry() and not still else 0.0
			_count(sheet, _words.left(-1), _words.right(1), at, _length, DIGITS * (1.0 + leap), ink)
		else:
			var size := DIGITS * _big
			sheet.type(_words, at - Vector2(0, size * 0.5), size, ink, Type.MID)
	# What it carries goes before it closes.
	var seen := _idle * smoothstep(30.0, 56.0, _wide)
	if seen == 0.0:
		return
	# It isn't white, because white numbers are scores.
	var tall := DIGITS + (2.0 * snappedf(_beat(), 0.25) if _hurry() and series.timed else 0.0)
	_count(sheet, _sign(), _clock() if series.timed else str(series.to_win), at, _load(), tall,
		Color(Look.PAPER if _hurry() else Look.BUTTER, seen))


# Words with a number behind them, as wide as this together. The words stay where they are, whatever the number does.
func _count(sheet: Pen.Sheet, words: String, number: String, at: Vector2, wide: float, tall: float, ink: Color) -> void:
	var left := at.x - wide * 0.5
	var middle := (left + Type.width(words, DIGITS) + at.x + wide * 0.5) * 0.5
	sheet.type(words, Vector2(left, at.y - DIGITS * 0.5), DIGITS, ink)
	sheet.type(number, Vector2(middle, at.y - tall * 0.5), tall, ink, Type.MID)


# The time until the ropes close in, right under the plates.
func _line(sheet: Pen.Sheet) -> void:
	var low := (TALL + GROOVE) * 0.5 - 1.0
	var at := Vector2(-low * Pen.LEAN, low)
	var wide := _span() - (TALL - GROOVE) * Pen.LEAN
	sheet.fill(Pen.bar(at, Vector2(wide, GROOVE)), [Color(Look.NAVY, 0.86 * _lit)])
	var left := (wide - SEAM) * _left()
	if left > WICK * Pen.LEAN:
		sheet.fill(Pen.bar(at, Vector2(left, WICK)), [Color(Look.PAPER if _counts else Look.BUTTER, _lit)])


# The fight shows through a little while the board is at the top.
func _plate(sheet: Pen.Sheet, at: Vector2, wide: float, tint: Color, tall := TALL) -> void:
	sheet.fill(Pen.bar(at, Vector2(wide, tall)), [Color(tint, lerpf(0.86, 1.0, focus))])


# A steady pulse for things that are about to end.
func _beat() -> float:
	return 0.5 if still else 0.5 + 0.5 * sin(time * 8.0)
