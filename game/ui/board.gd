extends Node2D
## The score at the top of the screen: who's ahead, who's out and how long is left.
##
## Between maps it comes to the middle, takes the new point and goes back, so a round
## result needs no words.

const Badge = preload("res://game/ui/badge.gd")
const Fighter = preload("res://game/fighter.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Type = preload("res://game/ui/type.gd")

const HOME := Vector2(640, 34)
const CENTER := Vector2(640, 268)
# How big it is at the top, and in the middle.
const SMALL := 1.22
const ZOOM := 2.3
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
# How long a new world effect shows its name beside its icon.
const NAMED := 1.5

var series: Series
var still := false
# 0 at the top of the screen, 1 in the middle.
var focus := 0.0
# Set while something in the fight is behind the board.
var covering := false
var time := 0.0
var _shown: Array[int] = [0, 0, 0, 0]
var _before: Array[int] = [0, 0, 0, 0]
var _pop: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _clear := 1.0
var _drawn := []


func show_match(game: Series) -> void:
	series = game
	focus = 0.0
	_clear = 1.0
	_pop.fill(0.0)
	_drawn = []
	if series:
		_shown.assign(series.scores)
		_before.assign(series.scores)


func open_map() -> void:
	_before.assign(series.scores)


# The board's own space on screen, for telling whether it hides anything.
func area() -> Rect2:
	var wide := _span()
	return Rect2(HOME - Vector2(wide * 0.5, TALL * 0.5) * SMALL, Vector2(wide, TALL + (44.0 if series.arena.world else 8.0)) * SMALL)


func tick(dt: float) -> void:
	time += dt
	var result := series.phase == Series.Phase.RESULT and series.clock >= Series.RESULT_GUARD
	var goal := 1.0 if result else 0.0
	focus = goal if still else move_toward(focus, goal, dt / 0.2)
	var landed := not result or series.clock >= Series.RESULT_GUARD + (0.0 if still else LAND)
	var waiting := series.phase == Series.Phase.RESULT and not (result and landed)
	for side: int in series.sides:
		_pop[side] = maxf(0.0, _pop[side] - dt)
		# A map's last point waits for the board to reach the middle.
		if _shown[side] != series.scores[side] and not (waiting and series.mode == Series.Mode.LAST):
			_shown[side] = series.scores[side]
			_pop[side] = POP
	_clear = move_toward(_clear, 0.3 if covering and focus == 0.0 else 1.0, dt / 0.15)
	modulate.a = _clear
	var ease_in := smoothstep(0.0, 1.0, focus)
	position = HOME.lerp(CENTER, ease_in)
	scale = Vector2.ONE * lerpf(SMALL, ZOOM, ease_in)
	var facts := _facts()
	if facts != _drawn:
		_drawn = facts
		queue_redraw()


# Everything the picture shows. Cutting its shapes is slow, so it's only drawn again when one of these changes.
func _facts() -> Array:
	var beat := 0.0
	if focus > 0.0 or _pop.max() > 0.0:
		beat = time
	elif _hurry() or (series.mode == Series.Mode.LAST and _shown.max() == Series.TO_WIN - 1):
		beat = snappedf(time, 1.0 / 30.0)
	var facts := [beat, series.phase, series.round_winner, series.map, _clock(), _shown.duplicate(),
		series.arena.world, snappedf(series.arena.world_left / series.rules.duration, 0.01), _named()]
	for body: Fighter in series.fighters:
		facts.append(-1.0 if body.hp > 0 else snappedf(_back(body), 0.03))
	return facts


func _draw() -> void:
	if not series:
		return
	var sheet := Pen.Sheet.new(self)
	var many := series.sides.size()
	var wide := _side_width()
	var core := _core_width()
	for i: int in many:
		var x := (i - 1) * (wide + SEAM) if many == 3 else (i * 2 - 1) * (core + SEAM + wide) * 0.5
		_side(sheet, series.sides[i], x, wide, many == 2 and i == 1)
	var below := TALL * 0.5 + SEAM
	if many == 3 and (_clock() or series.timed):
		_core(sheet, Vector2(0, TALL + SEAM), core)
		below += TALL + SEAM
	elif many != 3:
		_core(sheet, Vector2.ZERO, core)
	if series.mode != Series.Mode.LAST:
		_maps(sheet, Vector2(0, below + 4))
		below += 12
	if series.arena.world and focus < 0.5:
		_world(sheet, Vector2(0, below + 20))
	sheet.draw(self)


func _span() -> float:
	var many := series.sides.size()
	return many * _side_width() + (SEAM * 2 if many == 3 else _core_width() + SEAM * 2)


func _crew(side: int) -> Array[int]:
	var crew: Array[int] = []
	for id: int in series.players:
		if series.side_of(id) == side:
			crew.append(id)
	return crew


func _side_width() -> float:
	var badges := BADGE_STEP * (2 if series.players.size() == 4 else 1)
	return 26.0 + badges + (SLOT_STEP * Series.TO_WIN if series.mode == Series.Mode.LAST else 50.0)


func _core_width() -> float:
	return 62.0 if series.timed else 52.0


# "flip" mirrors the order, so both sides fill towards the crown between them.
func _side(sheet: Pen.Sheet, side: int, x: float, wide: float, flip: bool) -> void:
	var pair := series.players.size() == 4
	var tones: Array = Look.TEAM[side] if pair else Look.CREW[side]
	var way := -1.0 if flip else 1.0
	var won := series.phase == Series.Phase.RESULT and series.round_winner == side and focus > 0.0
	_plate(sheet, Vector2(x, 0), wide, Look.NAVY)
	if won:
		sheet.frame(Pen.bar(Vector2(x, 0), Vector2(wide - 3.0, TALL - 3.0)), Color(tones[0], focus), 3.0)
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
	if series.mode == Series.Mode.LAST:
		_slots(sheet, side, pen, way, tones)
	else:
		_points(sheet, side, pen + way * 23.0, tones)


# How far a player who is out has come towards their return.
func _back(body: Fighter) -> float:
	if not series.timed or series.phase != Series.Phase.PLAY or body.return_in <= 0.0:
		return 0.0
	# Nobody returns once the map is over.
	if series.elapsed + body.return_in > series.rules.seconds:
		return 0.0
	return clampf(1.0 - body.return_in / series.rules.return_delay(series.mode), 0.02, 1.0)


func _slots(sheet: Pen.Sheet, side: int, pen: float, way: float, tones: Array) -> void:
	var score := _shown[side]
	for i: int in Series.TO_WIN:
		var at := Vector2(pen + way * (SLOT_STEP * i + SLOT.x * 0.5), 0)
		if i >= score:
			var last := score == Series.TO_WIN - 1 and i == score
			sheet.fill(Pen.bar(at, SLOT), [Color(tones[1], 0.55 + 0.3 * _beat()) if last else Color(tones[2], 0.5)])
			continue
		var new := i == score - 1 and score > _before[side] and not still
		var share := _pop[side] / POP if new else 0.0
		var stone := Pen.bar(at, SLOT * (1.0 + 1.1 * share * share))
		if share > 0.0:
			sheet.glow(stone, Color(Look.GLOW, share), 14.0 * share)
		sheet.gem(stone, (tones[0] as Color).lerp(Color.WHITE, share), (tones[1] as Color).lerp(Color.WHITE, share))


func _points(sheet: Pen.Sheet, side: int, x: float, tones: Array) -> void:
	var share := _pop[side] / POP if not still else 0.0
	var tint := (tones[0] as Color).lerp(Color.WHITE, share)
	var tall := DIGITS * (1.18 if share > 0.6 else 1.0)
	sheet.type(str(_shown[side]), Vector2(x, -tall * 0.5), tall, tint, Type.MID)
	var gain := series.scores[side] - _before[side]
	if focus > 0.0 and gain > 0:
		sheet.type("+%d" % gain, Vector2(x, TALL * 0.5 + 9.0), 12.0, Color(tint, focus), Type.MID, 1.6, Color(Look.NAVY, focus))


# What the middle counts down. Empty while there's no hurry in LAST MAN STANDING.
func _clock() -> String:
	if series.timed:
		return str(maxi(0, ceili(series.rules.seconds - series.elapsed - 0.00001)))
	if series.phase != Series.Phase.PLAY or series.elapsed <= Series.WARNING:
		return ""
	return Icon.SKULL if series.elapsed >= Series.BLACKOUT else str(ceili(Series.BLACKOUT - series.elapsed))


func _hurry() -> bool:
	if series.timed:
		return series.phase == Series.Phase.PLAY and series.rules.seconds - series.elapsed <= 5.0
	return _clock() != ""


func _core(sheet: Pen.Sheet, at: Vector2, wide: float) -> void:
	var words := _clock()
	_plate(sheet, at, wide, Look.WARNING if _hurry() else Look.NAVY)
	if words:
		var tall := DIGITS + (2.0 * _beat() if _hurry() else 0.0)
		sheet.type(words, at - Vector2(0, tall * 0.5), tall, Look.PAPER, Type.MID)
	else:
		sheet.type(Icon.CROWN, at - Vector2(0, 9.5), 19.0, Look.BUTTER, Type.MID)


# One bar per map in the match, lit up to this one.
func _maps(sheet: Pen.Sheet, at: Vector2) -> void:
	for i: int in series.map_limit:
		var spot := Pen.bar(at + Vector2((i - (series.map_limit - 1) * 0.5) * 13.0, 0), Vector2(9, 5))
		var tint := Look.PAPER if i == series.map - 1 else Look.BUTTER if i < series.map else Color(Look.NAVY, 0.75)
		sheet.fill(spot, [Color(Look.NAVY, 0.75)], 1.5)
		sheet.fill(spot, [tint])


# How far the name of a new world effect is open.
func _named() -> float:
	if not series.arena.world:
		return 0.0
	var age := series.rules.duration - series.arena.world_left
	if still:
		return 1.0 if age < NAMED else 0.0
	return snappedf(smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(NAMED - 0.22, NAMED, age)), 0.01)


# The effect in a ring that runs out with it. Its name slides out from behind, then back.
func _world(sheet: Pen.Sheet, at: Vector2) -> void:
	var words: String = Rules.WORLD_NAMES[series.arena.world]
	var open := _named()
	var wide := Type.width(words, 20.0) + 8.0
	at.x -= wide * 0.5 * open
	if open > 0.0:
		sheet.type(words, Vector2(at.x + 17.5 + 8.0 - 16.0 * (1.0 - open), at.y - 10.0), 20.0, Color(Look.PAPER, open), Type.LEFT, 3.0, Color(Look.NAVY, open))
	sheet.fill(Badge.ring(1, at, 17.5), [Color(Look.NAVY, 0.88)])
	sheet.arc(at, 17.0, 3.2, clampf(series.arena.world_left / series.rules.duration, 0.0, 1.0), Look.NEON_PINK)
	sheet.type(Icon.world(series.arena.world), at - Vector2(0, 8.0), 16.0, Look.PAPER, Type.MID)


func _plate(sheet: Pen.Sheet, at: Vector2, wide: float, tint: Color) -> void:
	sheet.fill(Pen.bar(at, Vector2(wide, TALL)), [Color(tint, 0.86)])


# A steady pulse for things that are about to end.
func _beat() -> float:
	return 0.5 if still else 0.5 + 0.5 * sin(time * 8.0)
