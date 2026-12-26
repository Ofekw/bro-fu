## How high the ground is once the canyon has fallen onto its back. Rock is high ground then and open air is low, with a
## slope between the two that anyone can run up. The 3D view reads heights, redraws the areas listed in changes, then clears
## that list.
extends RefCounted

const Ground = preload("res://game/ground.gd")

## How high it is where there's rock all round, in pixels. The lowest ground is at 0.
const HIGH := 48.0
## How far up the picture something shows for each pixel it's above the lowest ground.
const RISE := 0.75
# A corner is as high as the share of rock in the cells up to this many away. That makes a slope of every edge, twice as
# wide as this. As long as that's no less than HIGH, nothing is so steep that it could hide what's behind it.
const _REACH := 3
const _WIDE := _REACH * 2
# Which materials count, in the order of their values. Round stones are gone by then.
const _HOLDS: Array[int] = [0, 1, 1, 1, 0]
# How many rows of corners to work out in one go.
const _BITE := 8

var ground: Ground
## How high each corner of the grid is, row by row like the cells. Each goes with the cell it's the top left corner of.
var heights := PackedFloat32Array()
## The areas, in cells, where corners have changed.
var changes: Array[Rect2i] = []
## Whether every corner has been worked out.
var done: bool:
	get: return _next >= ground.rows
var _next := 0


func _init(rock: Ground) -> void:
	ground = rock
	heights.resize(rock.cells.size())


## Work out some more of it. It takes a tick for each eight rows.
func work() -> void:
	if not done:
		_measure(Rect2i(0, _next, ground.columns, mini(_BITE, ground.rows - _next)))
		_next += _BITE


func finish() -> void:
	while not done:
		work()


## Some rock in this area of cells has gone.
func update(area: Rect2i) -> void:
	_measure(Rect2i(area.position - Vector2i.ONE * (_REACH - 1), area.size + Vector2i.ONE * (_WIDE - 1)))


## How high the ground is at a place.
func at(point: Vector2) -> float:
	var spot := (point - ground.origin) / Ground.CELL
	var low := spot.floor()
	var part := spot - low
	var near := _corners(Vector2i(low))
	return lerpf(lerpf(near[0], near[1], part.x), lerpf(near[2], near[3], part.x), part.y)


## How steeply it goes up there: how many pixels for each pixel to the right, and for each one down the map.
func slope(point: Vector2) -> Vector2:
	var spot := (point - ground.origin) / Ground.CELL
	var low := spot.floor()
	var part := spot - low
	var near := _corners(Vector2i(low))
	return Vector2(lerpf(near[1] - near[0], near[3] - near[2], part.y), lerpf(near[2] - near[0], near[3] - near[1], part.x)) / Ground.CELL


# How high the four corners of a cell are: top left, top right, bottom left, bottom right.
func _corners(cell: Vector2i) -> PackedFloat32Array:
	var left := posmod(cell.x, ground.columns)
	var right := posmod(cell.x + 1, ground.columns)
	var top := posmod(cell.y, ground.rows) * ground.columns
	var bottom := posmod(cell.y + 1, ground.rows) * ground.columns
	return PackedFloat32Array([heights[top + left], heights[top + right], heights[bottom + left], heights[bottom + right]])


# Count the rock round every corner in an area, first along the rows and then down the columns.
func _measure(area: Rect2i) -> void:
	var cells := ground.cells
	var columns := ground.columns
	var size := Vector2i(mini(area.size.x, columns), mini(area.size.y, ground.rows))
	var sums := PackedInt32Array()
	sums.resize(size.x * (size.y + _WIDE))
	var index := 0
	for row: int in size.y + _WIDE:
		var line := posmod(area.position.y - _REACH + row, ground.rows) * columns
		var count := 0
		for along: int in _WIDE:
			count += _HOLDS[cells[line + posmod(area.position.x - _REACH + along, columns)]]
		for along: int in size.x:
			sums[index] = count
			index += 1
			count += _HOLDS[cells[line + posmod(area.position.x + _REACH + along, columns)]] \
					- _HOLDS[cells[line + posmod(area.position.x - _REACH + along, columns)]]
	for along: int in size.x:
		var column := posmod(area.position.x + along, columns)
		var count := 0
		for row: int in _WIDE:
			count += sums[row * size.x + along]
		for row: int in size.y:
			heights[posmod(area.position.y + row, ground.rows) * columns + column] = count * HIGH / (_WIDE * _WIDE)
			count += sums[(row + _WIDE) * size.x + along] - sums[row * size.x + along]
	_mark(Rect2i(area.position, size))


# Cut the area at the seams, so every part of it stays inside the grid.
func _mark(area: Rect2i) -> void:
	var across := Vector2i(ground.columns, ground.rows)
	var start := Vector2i(posmod(area.position.x, across.x), posmod(area.position.y, across.y))
	for shift: Vector2i in [Vector2i.ZERO, Vector2i(across.x, 0), Vector2i(0, across.y), across]:
		var part := Rect2i(start - shift, area.size).intersection(Rect2i(Vector2i.ZERO, across))
		if part.has_area():
			changes.append(part)
