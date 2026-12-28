## Grows the rock for one map: a few big masses with caves and tunnels, and open air between.
## Every mass and every hollow is a coarse polygon in cell units, so the canyon keeps crisp facets.
extends RefCounted

const Ground = preload("res://game/ground.gd")

enum Shape { MESA, CANYON, ARCH, PILLARS, ISLANDS, CAVERN }

const SHAPES := 6
## Shapes are drawn on a sheet this big, then fitted to the arena. Anything a fighter has to
## fit through keeps its size.
const SHEET := Vector2(144, 80)
const BASE := 3
const TUNNEL := 8.0
## A chimney is never wider than this.
const SHAFT := 14

var ground: Ground
var shape: Shape
## The row each colour band starts on, from the top. Shared by every mass, like real strata.
var strata := PackedInt32Array()
## The one band that is hard to dig.
var hard := 0
## The column that should come to lie in the middle of the map, or -1 where any will do.
var core := -1
var _cut := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _fit := Vector2.ONE


## Given a twin, this is the same rock cut the other way, so the same bands run through it.
func _init(key: int, kind: Shape, board: Ground, twin: RefCounted = null) -> void:
	ground = board
	shape = kind
	_fit = Vector2(board.columns, board.rows) / SHEET
	_rng.seed = key ^ 0x3E5A
	if twin:
		strata = twin.strata
		hard = twin.hard
		_cut = twin._cut
	else:
		_lay_strata()
	_build()


func _build() -> void:
	match shape:
		Shape.MESA: _mesa()
		Shape.CANYON: _canyon()
		Shape.ARCH: _arch()
		Shape.PILLARS: _pillars()
		Shape.ISLANDS: _islands()
		Shape.CAVERN: _cavern()
	if _rng.randi() & 1:
		_mirror()
	_trim()
	_harden()


# Shapes ---------------------------------------------------------------------------------------

# One great layer cake with a cave through it, a shelf at its foot, a pillar and an island.
func _mesa() -> void:
	var wide := _across(60, 68)
	var top := _down(30, 34)
	var fall := _whole(0, 2)
	var deck := top + roundf(_whole(28, 31) * _fit.y)
	var shelf := _across(13, 18)
	_mass([
		_skyline(0, top, wide, top + fall),
		_wall(wide, top + fall, deck),
		_skyline(wide, deck, wide + shelf, deck + 1),
		_cliff(wide + shelf, deck + 1, wide + shelf - _across(3, 9), ground.rows + 1, 1),
		_cliff(_across(3, 9), ground.rows + 1, 0, top, -1),
	])
	var cave := roundf(_whole(23, 27) * lerpf(1, _fit.x, 0.8))
	var from := roundf(wide * _rng.randf_range(0.16, 0.22))
	_cave(from, from + cave, deck, _whole(13, 14) * lerpf(1, _fit.y, 0.6))
	# Climb out one side of the cave. On the other, round rooms lead to the shelf behind a wall
	# thin enough to blast.
	_tunnel([Vector2(-6, deck - _whole(5, 8)), Vector2(2, deck - _whole(5, 7)), Vector2(from + 4, deck)])
	var last := wide - 6
	var first := from + cave + 9
	if last - first >= 15:
		_room(first, deck, 6.5)
		_room(last, deck, 6.5)
		if _rng.randi() & 1:
			_tunnel([Vector2(first, deck), Vector2(last, deck)])
		else:
			_tunnel([Vector2(from + cave - 3, deck), Vector2(first, deck)])
	else:
		_room(maxf(first, last - 1), deck, 6.5)
	_tunnel([Vector2(last, deck), Vector2(wide + 3, deck)])
	_shaft(from + cave * _rng.randf_range(0.35, 0.7), top - 2, deck - 8)
	var open := ground.columns - wide - shelf
	_pillar(wide + shelf + open * _rng.randf_range(0.42, 0.5), _down(50, 56), _across(16, 19))
	_island(wide + shelf + open * _rng.randf_range(0.5, 0.64), _down(16, 21), _across(28, 35), _down(14, 17))


# Two unequal mesas, a natural bridge between them and an island over the far gap.
func _canyon() -> void:
	var one := _across(50, 57)
	var gap := _across(24, 29)
	var two := _across(34, 40)
	var high := _down(23, 27)
	var low := _down(48, 52)
	_mass([
		_skyline(0, high + _whole(0, 3), one, high),
		_wall(one, high, ground.rows + 1),
		_cliff(-_across(0, 5), ground.rows + 1, 0, high + 1, -1),
	])
	var far := one + gap
	_mass([
		_skyline(far, low, far + two, low + _whole(0, 3)),
		_cliff(far + two, low + 2, far + two + _across(0, 6), ground.rows + 1, 1),
		_wall(far, ground.rows + 1, low),
	])
	# The bridge leaves the low mesa a step or two below its top and breaks off short of the high one, right across from where
	# a cave opens in the tall wall. It's what everybody fights over: air below it, the wall beside it and a way down between
	# the two. Once the canyon has rolled over, that's a doorway at the foot of the bridge.
	var span := low + _whole(1, 2)
	var tip := one + roundf(8 * lerpf(1, _fit.x, 0.6))
	core = roundi((tip + far) * 0.5)
	_mass([
		PackedVector2Array([Vector2(tip, span), Vector2(far + 3, span)]),
		PackedVector2Array([Vector2(far + 3, span + 11), Vector2(far - gap * 0.22, span + 6),
			Vector2(lerpf(tip, far, 0.3), span + 5), Vector2(tip + 1, span + 3)]),
	])
	var cave := roundf(_whole(21, 25) * lerpf(1, _fit.x, 0.8))
	var from := roundf(one * _rng.randf_range(0.34, 0.4))
	_cave(from, from + cave, span + 1, _whole(12, 14) * lerpf(1, _fit.y, 0.6))
	_tunnel([Vector2(from + cave - 4, span + 1), Vector2(one + 1, span + 1)])
	_shaft(from + cave * _rng.randf_range(0.3, 0.7), high - 2, span - 7)
	# A round hole through the back of the high mesa, walled off from the cave.
	var side := span + roundf(_whole(8, 12) * _fit.y)
	_tunnel([Vector2(-8, side), Vector2(8, side)])
	_room(10 * lerpf(1, _fit.x, 0.5) + 2, side, 6.5)
	_tunnel([Vector2(12, side), Vector2(from + 5, span + 1)])
	# A round room in the low mesa whose roof has fallen in, so there's always a second way out.
	var under := _down(65, 68)
	var den := far + two * 0.5
	_room(den, under, 7)
	_paint([Vector2(den - 5.5, low - 3), Vector2(den + 5.5, low - 3), Vector2(den + 4.5, under - 7), Vector2(den - 4.5, under - 7)], Ground.AIR)
	if _rng.randi() & 1:
		_tunnel([Vector2(far - 8, under), Vector2(den, under)])
	else:
		_tunnel([Vector2(den, under), Vector2(far + two + 10, under - _whole(0, 3))])
	var rest := ground.columns - far - two
	_island(far + two + rest * _rng.randf_range(0.42, 0.58), _down(20, 25), _across(18, 22), _down(12, 14))


# A natural arch big enough to fight under, a hole in each leg, and islands to either side.
func _arch() -> void:
	var wide := _across(68, 76)
	var top := _down(22, 26)
	var leg := _across(15, 18)
	var roof := roundf(_whole(10, 12) * lerpf(1, _fit.y, 0.6))
	var deck := _down(63, 67)
	_mass([
		_skyline(0, top + _whole(2, 3), wide * 0.42, top),
		_skyline(wide * 0.42, top, wide, top + _whole(1, 4)),
		_wall(wide, top + 3, ground.rows + 1),
		_cliff(-_across(2, 7), ground.rows + 1, 0, top + 3, -1),
	])
	var crown := top + roof
	var haunch := crown + roundf(6 * _fit.y)
	_paint([
		Vector2(leg, deck), Vector2(leg, haunch), Vector2(wide * 0.34, crown + 1), Vector2(wide * 0.6, crown),
		Vector2(wide - leg, haunch), Vector2(wide - leg, deck),
	], Ground.AIR)
	# Ways in at the foot of both legs, and a round window higher up one of them.
	_tunnel([Vector2(-10, deck - _whole(0, 2)), Vector2(leg + 4, deck)])
	_tunnel([Vector2(wide - leg - 4, deck), Vector2(wide + 10, deck - _whole(0, 2))])
	var upper := roundf(lerpf(crown, deck, 0.42))
	if _rng.randi() & 1:
		_room(leg * 0.5, upper, 6)
		_tunnel([Vector2(leg * 0.5, upper), Vector2(-5, upper)])
	else:
		_room(wide - leg * 0.5, upper, 6)
		_tunnel([Vector2(wide - leg * 0.5, upper), Vector2(wide - leg - 5, upper)])
	var open := ground.columns - wide
	var low := _down(56, 61)
	var shelf := _across(22, 28)
	var middle := wide + open * _rng.randf_range(0.46, 0.54)
	_mass([
		_skyline(middle - shelf * 0.5, low, middle + shelf * 0.5, low + _whole(0, 2)),
		_cliff(middle + shelf * 0.5, low, middle + shelf * 0.5 - 3, ground.rows + 1, 1),
		_cliff(middle - shelf * 0.5 + 3, ground.rows + 1, middle - shelf * 0.5, low, -1),
	])
	_island(wide + open * _rng.randf_range(0.28, 0.36), _down(36, 40), _across(17, 21), _down(11, 13))
	_island(wide + open * _rng.randf_range(0.64, 0.76), _down(16, 21), _across(22, 27), _down(12, 15))


# A row of capped stacks with nothing but air between their feet. The thick ones are hollow, and two neighbours face each other
# with straight walls.
func _pillars() -> void:
	var count := 4 if ground.columns > 110 else 3
	var tops: Array[float] = [_down(23, 27), _down(46, 50), _down(32, 37), _down(53, 57)]
	if count == 3:
		tops = [_down(24, 28), _down(50, 54), _down(36, 41)]
	var pitch := float(ground.columns) / count
	var pair := _whole(0, count - 2)
	for i: int in count:
		var middle := roundf(pitch * (i + 0.5) + _rng.randf_range(-2, 2))
		var cap := _across(20, 23) if i % 2 else _across(28, 32)
		var sheer := int(i == pair) - int(i == pair + 1)
		if sheer and count == 3:
			# Its cap only juts out on one side, and on a small map somebody still has to start up there.
			cap /= 0.85
		_pillar(middle, tops[i], cap, sheer)
		var way := 1 if _rng.randi() & 1 else -1
		if sheer:
			# Whatever opens to one side only leaves the straight wall alone.
			way = sheer if i == 0 else -sheer
		if i % 2 == 0:
			# A round room straight through the upper half, and a nook lower down.
			var deck := tops[i] + roundf(_whole(20, 22) * lerpf(1, _fit.y, 0.7))
			_room(middle, deck, 6.5)
			_tunnel([Vector2(middle, deck), Vector2(middle + way * cap, deck)])
			if i == 0:
				_tunnel([Vector2(middle, deck), Vector2(middle - way * cap, deck - 2)])
			if ground.rows - deck > 24:
				_nook(middle, deck + _whole(16, 18), cap, -way)
		elif ground.rows - tops[i] > 28:
			_nook(middle, tops[i] + _whole(17, 19), cap, way)


# Everything floats. The middle island is thick enough to live inside, and one end of it has broken off in a straight wall.
func _islands() -> void:
	var wide := _across(48, 55)
	var top := _down(34, 38)
	var middle := ground.columns * 0.5
	var deep := _down(32, 36)
	var way := 1 if _rng.randi() & 1 else -1
	_island(middle, top, wide, deep)
	var end := roundf(middle - way * wide * 0.5)
	_paint([Vector2(middle, top + 1), Vector2(end, top + 1), Vector2(end, top + roundf(deep * 0.8)),
		Vector2(lerpf(middle, end, 0.55), top + deep * 0.96), Vector2(middle, top + deep * 0.9)], Ground.DIRT)
	var deck := top + roundf(_whole(19, 21) * lerpf(1, _fit.y, 0.7))
	var cave := roundf(_whole(18, 22) * lerpf(1, _fit.x, 0.6))
	_cave(middle - cave * 0.5, middle + cave * 0.5, deck, 11 * lerpf(1, _fit.y, 0.5))
	_tunnel([Vector2(middle, deck), Vector2(middle + way * wide * 0.6, deck - _whole(1, 3))])
	_shaft(middle - way * cave * _rng.randf_range(0.15, 0.3), top - 2, deck - 7)
	var gap := ground.columns * 0.5
	_island(middle - gap * _rng.randf_range(0.66, 0.74), _down(55, 60), _across(26, 32), _down(15, 18))
	_island(middle + gap * _rng.randf_range(0.7, 0.8), _down(44, 49), _across(24, 29), _down(15, 18))
	_island(middle - gap * _rng.randf_range(0.74, 0.86), _down(23, 28), _across(20, 26), _down(12, 14))
	_island(middle + gap * _rng.randf_range(0.36, 0.5), _down(13, 17), _across(24, 30), _down(11, 13))


# Solid ground to the horizon, hollowed into rooms, with one pit that drops out of the world.
func _cavern() -> void:
	var top := _down(30, 34)
	var columns := float(ground.columns)
	_mass([
		_skyline(0, top + 3, columns * 0.3, top),
		_skyline(columns * 0.3, top, columns * 0.7, top + 5),
		_skyline(columns * 0.7, top + 5, columns, top + 3),
		PackedVector2Array([Vector2(columns, ground.rows + 1), Vector2(0, ground.rows + 1)]),
	])
	var upper := top + roundf(_whole(19, 21) * lerpf(1, _fit.y, 0.6))
	var lower := ground.rows - BASE - _whole(4, 6)
	var pit := roundf(columns * _rng.randf_range(0.46, 0.54))
	var half := _across(17, 21) * 0.5
	_paint([Vector2(pit - half, top - 4), Vector2(pit + half, top - 4), Vector2(pit + half, ground.rows + 1), Vector2(pit - half, ground.rows + 1)], Ground.AIR)
	var tall := 12 * lerpf(1, _fit.y, 0.5)
	_cave(columns * 0.1, columns * 0.1 + _across(25, 30), upper, tall)
	_cave(columns * 0.7, columns * 0.7 + _across(22, 27), upper + 2, tall)
	_tunnel([Vector2(columns * 0.2, upper), Vector2(pit, upper + 2)])
	_tunnel([Vector2(columns * 0.8, upper + 2), Vector2(columns + columns * 0.13, upper)])
	if ground.rows > 70:
		_tunnel([Vector2(pit - 4, lower), Vector2(columns * 0.2, lower), Vector2(columns * 0.09, upper + 9), Vector2(columns * 0.14, upper)])
		_tunnel([Vector2(pit + 4, lower - 2), Vector2(columns * 0.72, lower)])
		_room(columns * 0.28, lower, 7)
		_room(columns * 0.72, lower, 7)
		_shaft(columns * 0.73, upper, lower - 8)
	else:
		_tunnel([Vector2(pit, upper + 2), Vector2(columns * 0.75, upper + 2)])
	_shaft(columns * _rng.randf_range(0.14, 0.24), top - 3, upper - 6)
	_shaft(columns * _rng.randf_range(0.77, 0.84), top - 3, upper - 4)
	_island(columns * _rng.randf_range(0.3, 0.4), _down(12, 15), _across(25, 31), _down(11, 13))


# Pieces ---------------------------------------------------------------------------------------

func _mass(edges: Array) -> void:
	var outline := PackedVector2Array()
	for edge: PackedVector2Array in edges:
		outline.append_array(edge)
	_paint(outline, Ground.DIRT)


# A run of ground in broad flats. Steps are one cell, low enough to run over.
func _skyline(left: float, start: float, right: float, end: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	var y := roundi(start)
	var steps := absi(roundi(end) - y)
	var way := signi(roundi(end) - y)
	line.append(Vector2(left, y))
	for i: int in steps:
		var x := lerpf(left, right, (i + _rng.randf_range(0.75, 1.25)) / (steps + 1))
		line.append(Vector2(x, y))
		y += way
		line.append(Vector2(x, y))
	line.append(Vector2(right, y))
	return line


# A cliff face between two points. Soft bands are cut back a cell, hard ones stand proud.
func _cliff(from_x: float, from_y: float, to_x: float, to_y: float, out: int) -> PackedVector2Array:
	var face := PackedVector2Array()
	var low := minf(from_y, to_y)
	var high := maxf(from_y, to_y)
	for band: int in strata.size():
		var head := maxf(low, strata[band])
		var foot := minf(high, strata[band + 1] if band + 1 < strata.size() else ground.rows + 2)
		if foot <= head:
			continue
		for y: float in [head, foot]:
			var x := lerpf(from_x, to_x, inverse_lerp(from_y, to_y, y))
			face.append(Vector2(x - out * _cut[band], y))
	if from_y > to_y:
		face.reverse()
	return face


# As straight as a plumb line: a wall to hold on to and jump off, and a level floor once the canyon lies on its side.
func _wall(x: float, from: float, to: float) -> PackedVector2Array:
	return [Vector2(x, from), Vector2(x, to)]


# A floating rock: a flat deck, a short wall, then a tapering keel that leans.
func _island(middle: float, top: float, wide: float, deep: float) -> void:
	var half := wide * 0.5
	var lean := _rng.randf_range(-0.22, 0.22) * wide
	var lip := _whole(2, 3)
	_mass([
		_skyline(middle - half, top + _whole(0, 1), middle + half, top + _whole(0, 1)),
		PackedVector2Array([
			Vector2(middle + half, top + lip + 1), Vector2(middle + half * 0.86, top + deep * 0.42),
			Vector2(middle + half * 0.52 + lean * 0.4, top + deep * 0.74), Vector2(middle + lean + 1.5, top + deep),
			Vector2(middle + lean - 1.5, top + deep), Vector2(middle - half * 0.56 + lean * 0.4, top + deep * 0.68),
			Vector2(middle - half * 0.88, top + deep * 0.4), Vector2(middle - half, top + lip + 1),
		]),
	])


# A capped stack: a broad flat top on a narrow neck that widens to its foot. On a sheer side (1 = right, -1 = left) the neck
# goes straight up to the top and straight down.
func _pillar(middle: float, top: float, cap: float, sheer := 0) -> void:
	var half := cap * 0.5
	var neck := half * _rng.randf_range(0.66, 0.74)
	var foot := half * _rng.randf_range(0.95, 1.2)
	var bottom := ground.rows + 1.0
	var right: Array = [PackedVector2Array([Vector2(middle + half, top), Vector2(middle + half, top + 3)]),
		_cliff(middle + neck, top + 6, middle + foot, bottom, 1)]
	var left: Array = [_cliff(middle - foot, bottom, middle - neck, top + 6, -1),
		PackedVector2Array([Vector2(middle - half, top + 3), Vector2(middle - half, top)])]
	if sheer > 0:
		right = [_wall(roundf(middle + neck), top, bottom)]
	elif sheer < 0:
		left = [_wall(roundf(middle - neck), bottom, top)]
	_mass(right + left)


# A cave with a level floor, sloping walls and a faceted roof.
func _cave(left: float, right: float, deck: float, tall: float) -> void:
	var wide := right - left
	var roof: PackedVector2Array = [Vector2(left, deck), Vector2(left - 1, deck - tall * 0.42)]
	for point: Vector2 in [Vector2(0.14, 0.82), Vector2(0.4, 1.0), Vector2(0.72, 0.92), Vector2(0.92, 0.7)]:
		roof.append(Vector2(left + wide * point.x, deck - tall * (point.y + _rng.randf_range(-0.05, 0.05))))
	roof.append(Vector2(right + 1, deck - tall * 0.34))
	roof.append(Vector2(right, deck))
	_paint(roof, Ground.AIR, true)


# A dead end cut into one side of a stack: cover from every direction but one.
func _nook(middle: float, deck: float, cap: float, way: int) -> void:
	_cave(middle - 6, middle + 6, deck, 9)
	_tunnel([Vector2(middle, deck), Vector2(middle + way * cap, deck)])


# A round hole clean through to the sky behind, flat underfoot.
func _room(middle: float, deck: float, radius: float) -> void:
	var ring := PackedVector2Array()
	for i: int in 10:
		var spoke := Vector2.from_angle(TAU * (i + 0.5) / 10) * radius
		ring.append(Vector2(middle + spoke.x, minf(deck, deck - radius + 1.5 + spoke.y)))
	_paint(ring, Ground.AIR)


# A passage along a line of floor points.
func _tunnel(floors: PackedVector2Array) -> void:
	for i: int in floors.size() - 1:
		var from := floors[i]
		var to := floors[i + 1]
		if to.x < from.x:
			from = floors[i + 1]
			to = floors[i]
		_paint([from + Vector2(-1, 0), from + Vector2(-2, -TUNNEL * 0.6), from + Vector2(1, -TUNNEL), to + Vector2(-1, -TUNNEL),
			to + Vector2(2, -TUNNEL * 0.6), to + Vector2(1, 0)], Ground.AIR, true)


# A chimney from the open air down into a cave, straight enough to jump up from wall to wall and wide enough to fight in.
func _shaft(middle: float, top: float, base: float) -> void:
	var half := _rng.randf_range(SHAFT - 2, SHAFT) * 0.5 * lerpf(1, _fit.x, 0.5)
	_paint([Vector2(middle - half, top), Vector2(middle + half, top), Vector2(middle + half, base), Vector2(middle - half, base)], Ground.AIR)


# Paper ----------------------------------------------------------------------------------------

func _lay_strata() -> void:
	var row := _whole(2, 4)
	strata.append(0)
	_cut.append(0)
	while row < ground.rows:
		strata.append(row)
		_cut.append(1 if _rng.randf() < 0.45 and not _cut[-1] else 0)
		row += _whole(3, 5)
	hard = strata.size() * 2 / 3 + _rng.randi_range(-1, 1)
	_cut[hard] = 0


# Shapes meet at odd angles. Drop the single cells that leaves sticking out, and fill the pinholes.
# Either one has something unlike it beside it, so only the ends of each run along a row matter.
func _trim() -> void:
	var cells := ground.cells
	var columns := ground.columns
	for turn: int in 2:
		var before := cells.duplicate()
		for row: int in ground.rows:
			var line := row * columns
			var over := maxi(row - 1, 0) * columns
			var under := mini(row + 1, ground.rows - 1) * columns
			var run := before.slice(line, line + columns)
			var start := 0
			while start >= 0:
				for side: int in 2:
					var column := posmod(start - side, columns)
					var beside := run[posmod(column - 1, columns)] + run[(column + 1) % columns] + before[over + column] + before[under + column]
					if run[column]:
						if beside < 2:
							cells[line + column] = Ground.AIR
					elif beside > 2:
						cells[line + column] = Ground.DIRT
				start = run.find(Ground.AIR if run[start] else Ground.DIRT, start)
	ground.cells = cells


# Everything resting on the bottom edge stands on bedrock. The world wraps, so that same rock
# hangs into view along the top: a gap up there is a pit down here.
func _harden() -> void:
	var cells := ground.cells
	var columns := ground.columns
	var rows := ground.rows
	var tough := strata[hard]
	var soft := strata[hard + 1] if hard + 1 < strata.size() else rows
	for row: int in range(tough, soft):
		for column: int in columns:
			if cells[row * columns + column]:
				cells[row * columns + column] = Ground.ROCK
	for column: int in columns:
		if not cells[(rows - 1) * columns + column]:
			continue
		for row: int in BASE:
			if cells[(rows - 1 - row) * columns + column]:
				cells[(rows - 1 - row) * columns + column] = Ground.BEDROCK
		for row: int in BASE - 1:
			cells[row * columns + column] = Ground.BEDROCK
	ground.cells = cells


func _mirror() -> void:
	ground.cells = _flipped(ground.cells)
	ground.back = _flipped(ground.back)
	if core >= 0:
		core = ground.columns - 1 - core


func _flipped(cells: PackedByteArray) -> PackedByteArray:
	var result := PackedByteArray()
	for row: int in ground.rows:
		var line := cells.slice(row * ground.columns, (row + 1) * ground.columns)
		line.reverse()
		result.append_array(line)
	return result


# Fill every cell whose centre is inside the outline. Walled air keeps rock behind it.
func _paint(outline: PackedVector2Array, material: int, walled := false) -> void:
	var cells := ground.cells
	var back := ground.back
	var columns := ground.columns
	var top := INF
	var base := -INF
	for point: Vector2 in outline:
		top = minf(top, point.y)
		base = maxf(base, point.y)
	var count := outline.size()
	for row: int in range(maxi(0, floori(top)), mini(ground.rows, ceili(base))):
		var y := row + 0.5
		var crossings := PackedFloat32Array()
		var before := outline[count - 1]
		for point: Vector2 in outline:
			if (before.y <= y) != (point.y <= y):
				crossings.append(lerpf(before.x, point.x, (y - before.y) / (point.y - before.y)))
			before = point
		crossings.sort()
		var line := row * columns
		for i: int in range(0, crossings.size() - 1, 2):
			for column: int in range(ceili(crossings[i] - 0.5), ceili(crossings[i + 1] - 0.5)):
				var index := line + posmod(column, columns)
				if cells[index]:
					back[index] = int(walled)
				cells[index] = material
	ground.cells = cells
	ground.back = back


func _whole(low: int, high: int) -> int:
	return _rng.randi_range(low, high)


# Sheet sizes, fitted to this arena.
func _across(low: float, high: float) -> float:
	return roundf(_rng.randf_range(low, high) * _fit.x)


func _down(low: float, high: float) -> float:
	return roundf(_rng.randf_range(low, high) * _fit.y)
