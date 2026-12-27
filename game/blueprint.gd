## The ledges a turn of the rock is about to bring, and its round stone, for its second of warning and until
## it's done. They start out as clear as glass and have filled up by the time the rock goes. Everyone in the
## fight gets a mark in their colour where they'd come down, so there's time to jump or dash somewhere better.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Ground = preload("res://game/ground.gd")
const Ink = preload("res://game/ink.gd")
const Look = preload("res://game/view/look.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")

# How deep a ledge goes, and how much of what's behind it hides before and after it has filled up.
const DEEP := 10.0
const EMPTY := 0.2
const FULL := 0.6
# These two are in pixels of the screen, so edges are as easy to see on a big map.
const EDGE := 3.5
const RIM := 2.0
# Until the rock goes, a ledge nobody would land on is only this clear.
const REST := 0.5
# A ledge comes in pieces no longer than this, each as clear as it's close to somebody.
const EVERY := 24.0
# How far up or down it can go and still be the one somebody lands on.
const STEPS := 24.0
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
# One lens of the stone's sunglasses.
const LENS: Array[Vector2] = [Vector2(2, -9), Vector2(28, -9), Vector2(22, 7), Vector2(6, 6)]
# What falls into a cradle: how many drops, and how far apart.
const DROPS := 3
const DRIP := 14.0

# The side that's on its way, how well it shows, how much of the warning is over, and how clear the
# ledges are that nobody would land on.
var _side: Arena.Slice
var _shade := 0.0
var _full := 0.0
var _rest := REST
# Where each ledge in each row starts and stops, in cells.
var _ledges: Array[PackedInt32Array] = []
var _row := 0
var _time := 0.0
var _people := PackedVector2Array()
var _landings := PackedVector2Array()


func tick(dt: float, series: Series) -> void:
	_time += dt
	var next := coming(series)
	if not next:
		_shade = maxf(0.0, _shade - dt / FADE)
		return
	if next != _side or not _shade:
		_side = next
		_shade = 0.0
		_rest = REST
		_row = 0
		_ledges.clear()
		_ledges.resize(_side.ground.rows)
	_shade = minf(1.0, _shade + dt / FADE)
	_full = 1.0 if series.arena.turn else clampf(1.0 - _left(series) / Series.HEADS_UP, 0.0, 1.0)
	_rest = minf(1.0, _rest + dt / FADE) if series.arena.turn else REST
	for i: int in ROWS:
		_ledges[_row % _ledges.size()] = _read(_side.ground, _row % _ledges.size())
		_row += 1


# How long it is until the rock turns, there or back, or INF if it isn't going to.
static func _left(series: Series) -> float:
	if Rules.turns(series.coming):
		return series.coming_in
	return series.arena.world_left if Rules.turns(series.arena.world) else INF


## The side of the rock that's on its way, from the warning until the turn is over, or null.
static func coming(series: Series) -> Arena.Slice:
	if series.phase != Series.Phase.PLAY:
		return null
	var turn := series.arena.turn
	# On its back it's still the same side.
	if Rules.World.TILT in [series.coming, series.arena.world] or (turn and turn.kind == Rules.World.TILT):
		return null
	if turn:
		return turn.to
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
		var stands := column < rock.columns and cells[here + column] > 0 and cells[here + column] != Ground.STONE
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
	_landings.clear()
	for i: int in series.fighters.size():
		if series.fighters[i].hp > 0:
			_people.append(series.fighters[i].center())
			_landings.append(landing(_side, series, i))
	for row: int in _ledges.size():
		var ends := _ledges[row]
		for i: int in range(0, ends.size(), 2):
			if ends[i + 1] - ends[i] >= SLIVER or _goes_on(row, ends[i], ends[i + 1]):
				_ledge(canvas, arena, shown, rock.corner(ends[i], row), (ends[i + 1] - ends[i]) * Ground.CELL)
	for panel: Arena.Platform in _side.platforms:
		if panel.solid:
			_ledge(canvas, arena, shown, Vector2(panel.left(), panel.pos.y), panel.width)
	for middle: Vector2 in _side.stones:
		_stone(canvas, arena, shown, middle)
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


# A bright top with a thin body you can see through, so it looks like ground and not like a shot.
func _ledge(canvas: Ink, arena: Arena, shown: Rect2, start: Vector2, length: float) -> void:
	var near := PackedVector2Array()
	for spot: Vector2 in _people:
		var away := absf(arena.delta(spot, start).y)
		if away < GONE:
			near.append(Vector2(spot.x, away))
	var landed := PackedVector2Array()
	for spot: Vector2 in _landings:
		if spot.is_finite() and absf(arena.delta(spot, start).y) <= STEPS:
			landed.append(Vector2(spot.x, 0))
	if not near and not landed:
		return
	var pieces := ceili(length / EVERY)
	var step := length / pieces
	var shades := PackedFloat32Array()
	for i: int in pieces + 1:
		var x := start.x + i * step
		shades.append(_shade * maxf(_rest * _nearness(near, x, arena.width), _nearness(landed, x, arena.width)))
	var pixel := shown.size.x / 1280.0
	var solid := lerpf(EMPTY, FULL, _full)
	var slant := minf(DEEP * 0.6, length * 0.2)
	for lap: float in _laps(arena, shown, start.x, start.x + length):
		for i: int in pieces:
			var left := start + Vector2(lap + i * step, 0)
			var right := left + Vector2(step, 0)
			if maxf(shades[i], shades[i + 1]) < 0.02 or right.x < shown.position.x or left.x > shown.end.x:
				continue
			var low_left := left + Vector2(0.0 if i else slant, DEEP)
			var low_right := right + Vector2(0.0 if i < pieces - 1 else -slant, DEEP)
			var rim := Vector2(0, RIM * pixel)
			var edge := Vector2(0, EDGE * pixel)
			_band(canvas, left, right, low_left, low_right, Look.PAPER, solid * shades[i], solid * shades[i + 1])
			_band(canvas, low_left, low_right, low_left + rim, low_right + rim, Look.INK, shades[i] * 0.8, shades[i + 1] * 0.8)
			_band(canvas, left - rim, right - rim, left + edge + rim * 0.5, right + edge + rim * 0.5, Look.INK, shades[i] * 0.8, shades[i + 1] * 0.8)
			_band(canvas, left, right, left + edge, right + edge, Look.PAPER, shades[i], shades[i + 1])
			# Both ends are closed, so it's one thing with a shape.
			for end: int in 2:
				if i == (pieces - 1) * end:
					canvas.draw_line([left, right][end], [low_left, low_right][end], Color(Look.INK, shades[i + end] * 0.8), RIM * pixel)


# The same for a round stone, with its sunglasses on.
func _stone(canvas: Ink, arena: Arena, shown: Rect2, middle: Vector2) -> void:
	var shade := _shade * _rest
	var pixel := shown.size.x / 1280.0
	var reach := Arena.Roller.RADIUS
	for lap: float in _laps(arena, shown, middle.x - reach, middle.x + reach):
		var at := middle + Vector2(lap, 0)
		canvas.draw_circle(at, reach, Color(Look.PAPER, lerpf(EMPTY, FULL, _full) * shade))
		canvas.draw_arc(at, reach, 0, TAU, 32, Color(Look.INK, shade * 0.8), (EDGE + RIM * 2) * pixel)
		canvas.draw_arc(at, reach, 0, TAU, 32, Color(Look.PAPER, shade), EDGE * pixel)
		for side: float in [-1.0, 1.0]:
			var lens := PackedVector2Array()
			for corner: Vector2 in LENS:
				lens.append(at + Vector2(corner.x * side, corner.y * arena.down))
			canvas.draw_colored_polygon(lens, Color(Look.INK, shade * 0.8))


# One stretch of it between these corners, which fades from its left end to its right.
func _band(canvas: Ink, left: Vector2, right: Vector2, low_left: Vector2, low_right: Vector2, tint: Color, from: float, to: float) -> void:
	var a := Color(tint, from)
	var b := Color(tint, to)
	canvas.draw_primitive([left, right, low_right, low_left], [a, b, b, a], [])


# 1 close to one of these, 0 far from all of them. Each is a place along the map and how far up or down.
func _nearness(near: PackedVector2Array, x: float, wide: float) -> float:
	var closest := GONE
	for spot: Vector2 in near:
		closest = minf(closest, Vector2(wrapf(x - spot.x, -wide * 0.5, wide * 0.5), spot.y).length())
	return 1.0 - smoothstep(CLEAR, GONE, closest)


## The middle of a fighter once the rock has turned to this side, if they stay as they are. INF is in the middle of
## it, where it makes way for them.
static func middle(side: Arena.Slice, series: Series, index: int) -> Vector2:
	var turn := series.arena.turn
	if turn:
		return turn.hung[index] + turn.aside[index]
	var box := series.fighters[index].box()
	return box.get_center() + Arena.clearing(side.ground, box)


## How far they fall from there, and INF if nothing ever stops them.
static func drop(side: Arena.Slice, arena: Arena, from: Vector2) -> float:
	var half := Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT)
	var fall := side.ground.reach_y(Rect2(from - half, half * 2), arena.height)
	for panel: Arena.Platform in side.platforms:
		if panel.solid and absf(arena.delta(from, panel.pos).x) < panel.width * 0.5 + half.x:
			fall = minf(fall, fposmod(panel.pos.y - from.y - half.y, arena.height))
	return fall if fall < arena.height else INF


## Where a fighter's feet would touch down, and INF if nothing would stop them.
static func landing(side: Arena.Slice, series: Series, index: int) -> Vector2:
	var from := middle(side, series, index)
	var fall := drop(side, series.arena, from) if from.is_finite() else INF
	if not is_finite(fall):
		return Vector2.INF
	return Vector2(from.x, wrapf(from.y + Fighter.HALF_HEIGHT + fall, Arena.TOP, series.arena.bottom))


func _mark(canvas: Ink, series: Series, shown: Rect2, index: int, still: bool) -> void:
	var arena := series.arena
	var body := series.fighters[index]
	var tint := Color(Ink.PAINT[body.id], _shade)
	var rim := Color(Look.INK, 0.75 * _shade)
	var from := middle(_side, series, index)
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
	var fall := drop(_side, arena, from)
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
