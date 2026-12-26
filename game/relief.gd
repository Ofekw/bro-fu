## How high the ground is once the canyon has fallen onto its back. Rock is high ground then and open air is low, with a
## cliff between the two that anyone can run up. Big rocks go on rising towards their middle, and out in the open there are
## a few low hills. The 3D view reads heights, redraws the areas listed in changes, then clears that list.
extends RefCounted

const Ground = preload("res://game/ground.gd")

## How much higher it is where there's rock all round than where there's none, in pixels. That's a cliff.
const HIGH := 40.0
## How far up the picture something shows for each pixel it's above the lowest ground.
const RISE := 0.75
## How far above their feet people hold things and throw them from.
const HAND := 16.0
## Rock stops a blow or a throw once it's this much higher than whoever makes it.
const SHOULDER := 24.0
# A corner counts what's in the cells up to this many away. That makes a cliff of every edge, twice as wide as this.
const _REACH := 3
const _WIDE := _REACH * 2
# Which materials count, in the order of their values. Round stones are gone by then.
const _HOLDS: PackedInt32Array = [0, 1, 1, 1, 0]
# How many rows of corners to work out in one go.
const _BITE := 8
# Hills are so wide that blocks of this many cells each way will do. A rock goes on rising for this many of them, by this
# many pixels each.
const _BLOCK := 2
const _LAYERS := 7
const _GENTLE := 8.5
# There's a hill in the open for every so many columns, if there's room. None is higher than this.
const _HILL := 42.0
const _SPREAD := 32
const _TRIES := 80

static var _plain := PackedInt32Array(range(256))

var ground: Ground
## How high each corner of the grid is, row by row like the cells. Each goes with the cell it's the top left corner of.
var heights := PackedFloat32Array()
## How much of that is hill. Digging never changes it. The rest is HIGH times the share of rock round there.
var hills := PackedFloat32Array()
## The areas, in cells, where corners have changed.
var changes: Array[Rect2i] = []
## Whether every corner has been worked out.
var done: bool:
	get: return _next >= ground.rows
var _next := 0
var _dice := RandomNumberGenerator.new()
# How far in from the edge of the rock every block is, in blocks. Open air is at 0.
var _depths := PackedInt32Array()
# How much hill there is in every cell, in whole pixels. The corners even that out.
var _lumps := PackedByteArray()


func _init(rock: Ground, key := 0) -> void:
	ground = rock
	heights.resize(rock.cells.size())
	hills.resize(rock.cells.size())
	_dice.seed = key


## Work out some more of it: first where the hills are and then how high every corner is, a few rows at a time.
func work() -> void:
	if done:
		return
	if not _depths:
		_go_in()
	elif not _lumps:
		_raise_hills()
	else:
		var area := Rect2i(0, _next, ground.columns, mini(_BITE, ground.rows - _next))
		var sums := _add_up(_lumps, _plain, area)
		for i: int in sums.size():
			hills[_next * ground.columns + i] = sums[i] / float(_WIDE * _WIDE)
		_measure(area)
		_next += _BITE


func finish() -> void:
	while not done:
		work()


## Some rock in this area of cells has gone.
func update(area: Rect2i) -> void:
	_measure(Rect2i(area.position - Vector2i.ONE * (_REACH - 1), area.size + Vector2i.ONE * (_WIDE - 1)))


## How high the ground is at a place.
func at(point: Vector2) -> float:
	return _between(heights, point)


## How much of that is hill.
func hill(point: Vector2) -> float:
	return _between(hills, point)


## How much of it isn't: HIGH up on a rock and nothing out in the open. Whatever goes level only stops at that.
func cliff(point: Vector2) -> float:
	return _between(heights, point) - _between(hills, point)


func _between(grid: PackedFloat32Array, point: Vector2) -> float:
	var spot := (point - ground.origin) / Ground.CELL
	var low := spot.floor()
	var part := spot - low
	var near := _corners(grid, Vector2i(low))
	return lerpf(lerpf(near[0], near[1], part.x), lerpf(near[2], near[3], part.x), part.y)


## How steeply it goes up there: how many pixels for each pixel to the right, and for each one down the map.
func slope(point: Vector2) -> Vector2:
	return _steep(heights, point)


## Which way it goes down the cliff there, or nothing where there isn't one.
func way_out(point: Vector2) -> Vector2:
	return (_steep(hills, point) - _steep(heights, point)).normalized()


func _steep(grid: PackedFloat32Array, point: Vector2) -> Vector2:
	var spot := (point - ground.origin) / Ground.CELL
	var low := spot.floor()
	var part := spot - low
	var near := _corners(grid, Vector2i(low))
	return Vector2(lerpf(near[1] - near[0], near[3] - near[2], part.y), lerpf(near[2] - near[0], near[3] - near[1], part.x)) / Ground.CELL


# How high the four corners of a cell are: top left, top right, bottom left, bottom right.
func _corners(grid: PackedFloat32Array, cell: Vector2i) -> PackedFloat32Array:
	var left := posmod(cell.x, ground.columns)
	var right := posmod(cell.x + 1, ground.columns)
	var top := posmod(cell.y, ground.rows) * ground.columns
	var bottom := posmod(cell.y + 1, ground.rows) * ground.columns
	return PackedFloat32Array([grid[top + left], grid[top + right], grid[bottom + left], grid[bottom + right]])


# See how far in every block of rock is, a layer at a time from the outside. Holes don't count.
func _go_in() -> void:
	var columns := ground.columns
	var across := columns / _BLOCK
	var all := across * (ground.rows / _BLOCK)
	var whole := PackedByteArray()
	whole.resize(ground.cells.size())
	for i: int in whole.size():
		whole[i] = _HOLDS[ground.cells[i]] | ground.scars[i]
	_depths.resize(all)
	var within := PackedInt32Array()
	for block: int in all:
		var cell := (block / across * columns + block % across) * _BLOCK
		if whole[cell] and whole[cell + 1] and whole[cell + columns] and whole[cell + columns + 1]:
			_depths[block] = _LAYERS + 1
			within.append(block)
	for depth: int in range(1, _LAYERS + 1):
		var further := PackedInt32Array()
		for block: int in within:
			var column := block % across
			var row := block - column
			var left := posmod(column - 1, across)
			var right := (column + 1) % across
			var above := posmod(row - across, all)
			var below := (row + across) % all
			var least := mini(mini(_depths[row + left], _depths[row + right]), mini(_depths[above + column], _depths[below + column]))
			# Past the corners as well, but only every other time. That keeps the layers round.
			if depth % 2 == 0:
				least = mini(least, mini(mini(_depths[above + left], _depths[above + right]), mini(_depths[below + left], _depths[below + right])))
			if least < depth:
				_depths[block] = depth
			else:
				further.append(block)
		within = further


# How high the hills are: up the rocks, and here and there in the open.
func _raise_hills() -> void:
	_lumps.resize(ground.cells.size())
	var size := Vector2i(ground.columns, ground.rows) / _BLOCK
	for block: int in _depths.size():
		if _depths[block] > 1:
			_lift(Vector2i(block % size.x, block / size.x), (_depths[block] - 1) * _GENTLE)
	var wanted := ground.columns / _SPREAD
	for i: int in _TRIES:
		var middle := Vector2i(_dice.randi_range(0, size.x - 1), _dice.randi_range(0, size.y - 1))
		var long := _dice.randf_range(5.5, 9)
		var reach := Vector2(long, long * _dice.randf_range(0.6, 1))
		var lean := _dice.randf_range(0, PI)
		if not wanted or not _is_open(middle, reach * 0.7, lean):
			continue
		wanted -= 1
		for y: int in range(-9, 10):
			for x: int in range(-9, 10):
				var away := (Vector2(x, y).rotated(-lean) / reach).length()
				_lift(middle + Vector2i(x, y), minf(reach.y * _GENTLE * 0.85, _HILL) * maxf(1.0 - away, 0.0))


# Whether there's neither rock nor a hill in the middle of this oval and round its edge.
func _is_open(middle: Vector2i, reach: Vector2, lean: float) -> bool:
	for side: int in 9:
		var spot := middle + Vector2i((Vector2.from_angle(side * TAU / 8) * reach * float(side < 8)).rotated(lean).round())
		var row := posmod(spot.y, ground.rows / _BLOCK)
		var column := posmod(spot.x, ground.columns / _BLOCK)
		if _depths[row * (ground.columns / _BLOCK) + column] or _lumps[(row * ground.columns + column) * _BLOCK]:
			return false
	return true


# Make a block at least this high.
func _lift(block: Vector2i, high: float) -> void:
	var cell := (posmod(block.y, ground.rows / _BLOCK) * ground.columns + posmod(block.x, ground.columns / _BLOCK)) * _BLOCK
	if high < _lumps[cell]:
		return
	for i: int in [cell, cell + 1, cell + ground.columns, cell + ground.columns + 1]:
		_lumps[i] = roundi(high)


func _measure(area: Rect2i) -> void:
	var columns := ground.columns
	area.size = area.size.min(Vector2i(columns, ground.rows))
	var rock := _add_up(ground.cells, _HOLDS, area)
	var index := 0
	for row: int in area.size.y:
		var line := posmod(area.position.y + row, ground.rows) * columns
		for along: int in area.size.x:
			var corner := line + posmod(area.position.x + along, columns)
			heights[corner] = hills[corner] + rock[index] * HIGH / (_WIDE * _WIDE)
			index += 1
	_mark(area)


# Add up what the cells round every corner in an area are worth, first along the rows and then down the columns.
func _add_up(cells: PackedByteArray, worth: PackedInt32Array, area: Rect2i) -> PackedInt32Array:
	var size := area.size
	var columns := ground.columns
	var sums := PackedInt32Array()
	sums.resize(size.x * (size.y + _WIDE))
	var index := 0
	for row: int in size.y + _WIDE:
		var line := posmod(area.position.y - _REACH + row, ground.rows) * columns
		var sum := 0
		for along: int in _WIDE:
			sum += worth[cells[line + posmod(area.position.x - _REACH + along, columns)]]
		for along: int in size.x:
			sums[index] = sum
			index += 1
			sum += worth[cells[line + posmod(area.position.x + _REACH + along, columns)]] \
					- worth[cells[line + posmod(area.position.x - _REACH + along, columns)]]
	for along: int in size.x:
		var sum := 0
		for row: int in _WIDE:
			sum += sums[row * size.x + along]
		index = along
		for row: int in size.y:
			var top := sums[index]
			sums[index] = sum
			sum += sums[index + _WIDE * size.x] - top
			index += size.x
	sums.resize(size.x * size.y)
	return sums


# Cut the area at the seams, so every part of it stays inside the grid.
func _mark(area: Rect2i) -> void:
	var across := Vector2i(ground.columns, ground.rows)
	var start := Vector2i(posmod(area.position.x, across.x), posmod(area.position.y, across.y))
	for shift: Vector2i in [Vector2i.ZERO, Vector2i(across.x, 0), Vector2i(0, across.y), across]:
		var part := Rect2i(start - shift, area.size).intersection(Rect2i(Vector2i.ZERO, across))
		if part.has_area():
			changes.append(part)
