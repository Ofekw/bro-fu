## The ledges a turn of the rock is about to bring, for its second of warning and until it's done. They
## start out as broken lines, and by the time the rock goes the gaps have closed. Everyone in the fight
## gets a mark in their colour where they'd come down, so there's time to jump or dash somewhere better.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Ground = preload("res://game/ground.gd")
const Ink = preload("res://game/ink.gd")
const Look = preload("res://game/view/look.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")

# Lines come in pieces this far apart. They start out this long.
const EVERY := 24.0
const DASH := 12.0
# These two are in pixels of the screen, so lines are as easy to see on a big map.
const THICK := 4.5
const RIM := 2.0
# How much air a ledge needs above it, and how long it has to be, in cells. A fighter is 4 cells tall.
const ROOM := 4
const SHORTEST := 2
# Anything shorter than this is only worth a line as part of a longer slope.
const SLIVER := 4
# How many rows are read each tick. It goes round and round, because people dig in the meantime.
const ROWS := 8
const FADE := 0.12
# Ledges show best this close to somebody in the fight, and not at all this far from everyone. That's
# about as far as anyone gets in a second.
const CLEAR := 120.0
const GONE := 280.0
# What falls into a cradle: how many drops, and how far apart.
const DROPS := 3
const DRIP := 14.0

# The side that's on its way, how well it shows, and how far the gaps in its lines have closed.
var _side: Arena.Slice
var _shade := 0.0
var _closed := 0.0
# Where each ledge in each row starts and stops, in cells.
var _ledges: Array[PackedInt32Array] = []
var _row := 0
var _time := 0.0
var _people := PackedVector2Array()


func tick(dt: float, series: Series) -> void:
	_time += dt
	var next := _coming(series)
	if not next:
		_shade = maxf(0.0, _shade - dt / FADE)
		return
	if next != _side or not _shade:
		_side = next
		_shade = 0.0
		_row = 0
		_ledges.clear()
		_ledges.resize(_side.ground.rows)
	_shade = minf(1.0, _shade + dt / FADE)
	_closed = 1.0 if series.arena.turn else 1.0 - _left(series) / Series.HEADS_UP
	for i: int in ROWS:
		_ledges[_row % _ledges.size()] = _read(_side.ground, _row % _ledges.size())
		_row += 1


# How long it is until the rock turns, there or back, or INF if it isn't going to.
func _left(series: Series) -> float:
	if Rules.turns(series.coming):
		return series.coming_in
	return series.arena.world_left if Rules.turns(series.arena.world) else INF


func _coming(series: Series) -> Arena.Slice:
	if series.phase != Series.Phase.PLAY:
		return null
	if series.arena.turn:
		return series.arena.turn.to
	var left := _left(series)
	return series.arena.far if left > 0 and left <= Series.HEADS_UP else null


func _read(rock: Ground, row: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var cells := rock.cells
	var here := row * rock.columns
	var air: Array[int] = []
	for i: int in ROOM:
		air.append(posmod(row - 1 - i, rock.rows) * rock.columns)
	var start := -1
	for column: int in rock.columns + 1:
		var stands := column < rock.columns and cells[here + column] > 0
		if stands:
			for above: int in air:
				if cells[above + column]:
					stands = false
					break
		if stands and start < 0:
			start = column
		elif not stands and start >= 0:
			if column - start >= SHORTEST:
				found.append(start)
				found.append(column)
			start = -1
	return found


func paint(canvas: Ink, series: Series, shown: Rect2, still: bool) -> void:
	if not _shade:
		return
	var arena := series.arena
	var rock := _side.ground
	_people.clear()
	for body: Fighter in series.fighters:
		if body.hp > 0:
			_people.append(body.center())
	for row: int in _ledges.size():
		var ends := _ledges[row]
		for i: int in range(0, ends.size(), 2):
			if ends[i + 1] - ends[i] >= SLIVER or _goes_on(row, ends[i], ends[i + 1]):
				_line(canvas, arena, shown, rock.corner(ends[i], row), (ends[i + 1] - ends[i]) * Ground.CELL)
	for panel: Arena.Platform in _side.platforms:
		if panel.solid:
			_line(canvas, arena, shown, Vector2(panel.left(), panel.pos.y), panel.width)
	for i: int in series.fighters.size():
		if series.fighters[i].hp > 0:
			_mark(canvas, series, shown, i, still)


# Whether a ledge carries on past either end, a step or two up or down at most.
func _goes_on(row: int, start: int, end: int) -> bool:
	var columns := _side.ground.columns
	for step: int in range(-2, 3):
		var ends := _ledges[posmod(row + step, _ledges.size())]
		for i: int in range(0, ends.size(), 2):
			if ends[i] == end % columns or ends[i + 1] % columns == start:
				return true
	return false


# How far along the endless map to draw something that's between these two, for every copy that shows.
func _laps(arena: Arena, shown: Rect2, left: float, right: float) -> Array[float]:
	var laps: Array[float] = []
	var lap := ceilf((shown.position.x - right) / arena.width) * arena.width
	while left + lap < shown.end.x:
		laps.append(lap)
		lap += arena.width
	return laps


func _line(canvas: Ink, arena: Arena, shown: Rect2, start: Vector2, length: float) -> void:
	var near := PackedVector2Array()
	for spot: Vector2 in _people:
		var away := absf(arena.delta(spot, start).y)
		if away < GONE:
			near.append(Vector2(spot.x, away))
	if not near:
		return
	var end := start.x + length
	var half := lerpf(DASH, EVERY, _closed) * 0.5
	var pixel := shown.size.x / 1280.0
	for lap: float in _laps(arena, shown, start.x, end):
		var pieces: Array[Rect2] = []
		var shades := PackedFloat32Array()
		var middle := floorf(start.x / EVERY) * EVERY + EVERY * 0.5
		while middle - half < end:
			var left := maxf(start.x, middle - half)
			var right := minf(end, middle + half)
			var shade := _shade * _nearness(near, middle, arena.width) if right > left else 0.0
			if shade > 0.02 and lap + right > shown.position.x and lap + left < shown.end.x:
				pieces.append(Rect2(lap + left, start.y - pixel, right - left, THICK * pixel))
				shades.append(shade)
			middle += EVERY
		# All the rims go first, so whole lines have none in between.
		for i: int in pieces.size():
			canvas.draw_rect(pieces[i].grow(RIM * pixel), Color(Look.INK, 0.8 * shades[i]))
		for i: int in pieces.size():
			canvas.draw_rect(pieces[i], Color(Look.PAPER, shades[i]))


# 1 close to somebody, 0 far from everyone. Each of them is a place along the map and how far up or down.
func _nearness(near: PackedVector2Array, x: float, wide: float) -> float:
	var closest := GONE
	for spot: Vector2 in near:
		closest = minf(closest, Vector2(wrapf(x - spot.x, -wide * 0.5, wide * 0.5), spot.y).length())
	return 1.0 - smoothstep(CLEAR, GONE, closest)


## The middle of a fighter once the rock has turned, if they stay as they are. INF is in the middle of
## it, where it makes way for them.
func middle(series: Series, index: int) -> Vector2:
	var turn := series.arena.turn
	if turn:
		return turn.hung[index] + turn.aside[index]
	var box := series.fighters[index].box()
	return box.get_center() + Arena.clearing(_side.ground, box)


## How far they fall from there, and INF if nothing ever stops them.
func drop(arena: Arena, from: Vector2) -> float:
	var half := Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT)
	var fall := _side.ground.reach_y(Rect2(from - half, half * 2), arena.height)
	for panel: Arena.Platform in _side.platforms:
		if panel.solid and absf(arena.delta(from, panel.pos).x) < panel.width * 0.5 + half.x:
			fall = minf(fall, fposmod(panel.pos.y - from.y - half.y, arena.height))
	return fall if fall < arena.height else INF


func _mark(canvas: Ink, series: Series, shown: Rect2, index: int, still: bool) -> void:
	var arena := series.arena
	var body := series.fighters[index]
	var tint := Color(Ink.PAINT[body.id], _shade)
	var rim := Color(Look.INK, 0.75 * _shade)
	var from := middle(series, index)
	if not from.is_finite():
		# It opens up round them.
		var centre := body.center()
		for lap: float in _laps(arena, shown, centre.x - 30, centre.x + 30):
			for i: int in 12:
				var way := Vector2.from_angle(TAU * i / 12.0)
				var at := centre + Vector2(lap, 0) + way * Arena.WAY_OUT
				canvas.draw_line(at - way.orthogonal() * 5.5, at + way.orthogonal() * 5.5, rim, 6)
				canvas.draw_line(at - way.orthogonal() * 4, at + way.orthogonal() * 4, tint, 3)
		return
	var fall := drop(arena, from)
	var feet := from.y + Fighter.HALF_HEIGHT
	# A few drops fall into the cradle they'd land in. Without a floor they trail off below the feet.
	var lands := is_finite(fall)
	var floor_y := wrapf(feet + fall, Arena.TOP, arena.bottom) if lands else 0.0
	var fresh := 0.0 if still else fmod(_time * 80, DRIP)
	for lap: float in _laps(arena, shown, from.x - 24, from.x + 24):
		var x := from.x + lap
		for i: int in DROPS + 1:
			var far := i * DRIP + (DRIP - fresh if lands else fresh)
			if lands and far + 14 > fall:
				break
			var y := floor_y - 12 - far if lands else feet + 6 + far
			var faint := clampf(1.0 - far / (DROPS * DRIP), 0.0, 1.0) * clampf(far / 6.0, 0.0, 1.0)
			canvas.draw_rect(Rect2(x - 4, y - 2, 8, 11), Color(rim, rim.a * faint))
			canvas.draw_rect(Rect2(x - 2, y, 4, 7), Color(tint, tint.a * faint))
		if lands:
			var parts: Array[Rect2] = [
				Rect2(x - 20, floor_y - 3, 40, 6), Rect2(x - 20, floor_y - 12, 5, 10), Rect2(x + 15, floor_y - 12, 5, 10),
			]
			for part: Rect2 in parts:
				canvas.draw_rect(part.grow(2), Color(Look.INK, _shade))
			for part: Rect2 in parts:
				canvas.draw_rect(part, tint)
