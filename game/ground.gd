## The rock everyone fights on, in and through: square cells on a grid that wraps both ways.
## Shots dig holes in it. The 3D view reads cells, redraws the areas listed in changes,
## then clears that list. A new map always brings a new Ground.
extends RefCounted

const CELL := 8

## Cell values. Anything above AIR is solid.
const AIR := 0
const DIRT := 1
const ROCK := 2
const BEDROCK := 3

## The share of a blast's radius each material gives up.
const YIELD: Array[float] = [0.0, 1.0, 0.55, 0.0]
## The same when rock has to make way for somebody.
const MAKE_WAY: Array[float] = [0.0, 1.0, 1.0, 0.0]

## A round blast: how far it reached, and the share of that each material gave up.
class Hole:
	var at: Vector2
	var radius: float
	var shares: Array[float]

	func _init(centre: Vector2, reach: float, gives: Array[float]) -> void:
		at = centre
		radius = reach
		shares = gives

## Resting against a face isn't overlapping it, whatever 32-bit rounding says.
const SKIN := 0.01

var origin: Vector2
var columns: int
var rows: int
var cells := PackedByteArray()
## 1 where a cave still has rock behind it. A blast goes clean through and shows the sky.
var back := PackedByteArray()
## 1 where a blast took rock away.
var scars := PackedByteArray()
var changes: Array[Rect2i] = []
## Every hole ever dug in it, in order. The cells only know which of them went.
var holes: Array[Hole] = []
## Goes up with every edit, so anyone resting on the rock knows when to look again.
var edits := 0
## Which way the canyon has been tipped onto its side: 1 for right, -1 for left, 0 while it's level.
var tipped := 0
## How far in from either side the square in the middle starts. It's as wide as the map is tall.
var wing: int:
	get: return (columns - rows) / 2


func _init(corner_at: Vector2, across: int, deep: int) -> void:
	origin = corner_at
	columns = across
	rows = deep
	cells.resize(across * deep)
	back.resize(across * deep)
	scars.resize(across * deep)


func value(column: int, row: int) -> int:
	return cells[posmod(row, rows) * columns + posmod(column, columns)]


func at(point: Vector2) -> int:
	var cell := cell_at(point)
	return value(cell.x, cell.y)


## The cell a point is in, counting on past the edges.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - origin) / CELL).floor())


## How far down the layers a cell is, in rows. They stand on end in a canyon that's been tipped.
func layer(column: int, row: int) -> int:
	if not tipped:
		return row
	return posmod(rows - 1 - column + wing if tipped > 0 else column - wing, rows)


## Where a point was while the canyon was level, counting on past the edges instead of wrapping.
func level(point: Vector2) -> Vector2:
	if not tipped:
		return point
	var middle := origin + Vector2(columns, rows) * CELL * 0.5
	var off := point - middle
	return middle + Vector2(off.y, -off.x) * tipped


## The top left corner of a cell, in pixels.
func corner(column: int, row: int) -> Vector2:
	return origin + Vector2(column, row) * CELL


func fill(area: Rect2i, material: int) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			cells[posmod(row, rows) * columns + posmod(column, columns)] = material
	_mark(area)


## Turn whatever rock is in an area to bedrock, so no shot can take it away.
func temper(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var index := posmod(row, rows) * columns + posmod(column, columns)
			if cells[index]:
				cells[index] = BEDROCK
	_mark(area)


## Blast a round hole and return how many cells went. Harder rock gives up a smaller hole.
func dig(centre: Vector2, radius: float, shares: Array[float] = YIELD) -> int:
	var middle := (centre - origin) / CELL
	var reach := radius / CELL
	var low := Vector2i((middle - Vector2(reach, reach)).floor())
	var high := Vector2i((middle + Vector2(reach, reach)).floor())
	var gone := 0
	for row: int in range(low.y, high.y + 1):
		for column: int in range(low.x, high.x + 1):
			var index := posmod(row, rows) * columns + posmod(column, columns)
			var give := reach * shares[cells[index]]
			if give <= 0 or middle.distance_squared_to(Vector2(column + 0.5, row + 0.5)) > give * give:
				continue
			cells[index] = AIR
			back[index] = 0
			scars[index] = 1
			gone += 1
	if gone:
		_mark(Rect2i(low, high - low + Vector2i.ONE))
		holes.append(Hole.new(centre, radius, shares))
	return gone


## Where a hole comes out once the rock has tipped over, 1 for right or -1 for left. That's nowhere
## unless it's in the square in the middle, and twice when it goes across the top or bottom edge.
func tipped_over(hole: Hole, quarter: int) -> Array[Hole]:
	var tall := rows * CELL
	var middle := origin + Vector2(columns, rows) * CELL * 0.5
	var found: Array[Hole] = []
	for lap: int in [-1, 0, 1]:
		var off := hole.at - middle + Vector2(0, lap * tall)
		if maxf(absf(off.x), absf(off.y)) < tall * 0.5 + hole.radius:
			found.append(Hole.new(middle + Vector2(-off.y, off.x) * quarter, hole.radius, hole.shares))
	return found


## Whether any rock overlaps the box.
func hits(box: Rect2) -> bool:
	var low := (box.position - origin + Vector2(SKIN, SKIN)) / CELL
	var high := (box.end - origin - Vector2(SKIN, SKIN)) / CELL
	return _solid(floori(low.x), floori(high.x), floori(low.y), floori(high.y))


## How much of a sideways move the box can make before it meets rock.
func reach_x(box: Rect2, travel: float) -> float:
	var low := floori((box.position.y - origin.y + SKIN) / CELL)
	var high := floori((box.end.y - origin.y - SKIN) / CELL)
	if travel > 0:
		var lead := box.end.x - origin.x
		var column := ceili((lead - SKIN) / CELL)
		while column * CELL < lead + travel:
			if _solid(column, column, low, high):
				return maxf(0, column * CELL - lead)
			column += 1
	elif travel < 0:
		var lead := box.position.x - origin.x
		var column := floori((lead + SKIN) / CELL)
		while column * CELL > lead + travel:
			if _solid(column - 1, column - 1, low, high):
				return minf(0, column * CELL - lead)
			column -= 1
	return travel


## The same for a move up or down.
func reach_y(box: Rect2, travel: float) -> float:
	var low := floori((box.position.x - origin.x + SKIN) / CELL)
	var high := floori((box.end.x - origin.x - SKIN) / CELL)
	if travel > 0:
		var lead := box.end.y - origin.y
		var row := ceili((lead - SKIN) / CELL)
		while row * CELL < lead + travel:
			if _solid(low, high, row, row):
				return maxf(0, row * CELL - lead)
			row += 1
	elif travel < 0:
		var lead := box.position.y - origin.y
		var row := floori((lead + SKIN) / CELL)
		while row * CELL > lead + travel:
			if _solid(low, high, row - 1, row - 1):
				return minf(0, row * CELL - lead)
			row -= 1
	return travel


## Move a box in a straight line until it meets rock. Returns the share of the trip made as x,
## INF for a clear run, and the face it met as y and z. Both are 0 if it started inside rock.
func sweep(start: Vector2, travel: Vector2, half: Vector2) -> Vector3:
	if hits(Rect2(start - half, half * 2)):
		return Vector3.ZERO
	var from := start - origin
	var way := travel.sign()
	var lead := from + half * way
	# The next cell faces the leading edges will cross.
	var face_x := ceili((lead.x - SKIN) / CELL) if way.x > 0 else floori((lead.x + SKIN) / CELL)
	var face_y := ceili((lead.y - SKIN) / CELL) if way.y > 0 else floori((lead.y + SKIN) / CELL)
	# A trailing or idle edge only touches. A leading edge counts the cell it is about to enter,
	# so a perfect diagonal can't slip between two crossings.
	var low := half - Vector2(SKIN if way.x >= 0 else -SKIN, SKIN if way.y >= 0 else -SKIN)
	var high := half - Vector2(SKIN if way.x <= 0 else -SKIN, SKIN if way.y <= 0 else -SKIN)
	while true:
		var time_x := (face_x * CELL - lead.x) / travel.x if way.x else INF
		var time_y := (face_y * CELL - lead.y) / travel.y if way.y else INF
		if minf(time_x, time_y) > 1:
			break
		if time_x <= time_y:
			var column := face_x if way.x > 0 else face_x - 1
			var y := from.y + travel.y * time_x
			if _solid(column, column, floori((y - low.y) / CELL), floori((y + high.y) / CELL)):
				return Vector3(maxf(0, time_x), -way.x, 0)
			face_x += int(way.x)
		else:
			var row := face_y if way.y > 0 else face_y - 1
			var x := from.x + travel.x * time_y
			if _solid(floori((x - low.x) / CELL), floori((x + high.x) / CELL), row, row):
				return Vector3(maxf(0, time_y), 0, -way.y)
			face_y += int(way.y)
	return Vector3(INF, 0, 0)


## Whether a speck has air all along a move, give or take the tip of a corner. Far quicker than a sweep.
func open(start: Vector2, travel: Vector2) -> bool:
	var at := (start - origin) / CELL
	var step := travel / CELL
	var looks := maxi(1, ceili(maxf(absf(step.x), absf(step.y))))
	for i: int in looks:
		at += step / looks
		if cells[posmod(floori(at.y), rows) * columns + posmod(floori(at.x), columns)]:
			return false
	return true


func _solid(left: int, right: int, top: int, base: int) -> bool:
	# A line with no thickness can run right along the edge between two cells. It skims past rock on one
	# side and meets rock on both.
	if left > right:
		return _solid(right, right, top, base) and _solid(left, left, top, base)
	if top > base:
		return _solid(left, right, base, base) and _solid(left, right, top, top)
	for row: int in range(top, base + 1):
		var line := posmod(row, rows) * columns
		for column: int in range(left, right + 1):
			if cells[line + posmod(column, columns)]:
				return true
	return false


## List an edited area, cut at the seams so every part stays inside the grid.
func _mark(area: Rect2i) -> void:
	edits += 1
	var size := Vector2i(mini(area.size.x, columns), mini(area.size.y, rows))
	var start := Vector2i(posmod(area.position.x, columns), posmod(area.position.y, rows))
	var grid := Rect2i(0, 0, columns, rows)
	for shift: Vector2i in [Vector2i.ZERO, Vector2i(columns, 0), Vector2i(0, rows), Vector2i(columns, rows)]:
		var part := Rect2i(start - shift, size).intersection(grid)
		if part.has_area():
			changes.append(part)
