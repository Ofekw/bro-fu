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
## A great round stone that only lies there until somebody shoots it. Then it rolls.
const STONE := 4

## How many cells it has in each of its rows, from the top.
const STONE_ROWS: Array[int] = [3, 5, 7, 9, 9, 9, 9, 9, 9]

## How many hits bring an island down. The one before the last leaves it cracked.
const HITS := 2
# An island this big stays up whatever happens to it.
const _HUGE := 800
# A hole counts as a hit when it takes at least this many cells out of an island. For this long after
# that, in seconds, no other does, because shots that leave together are one hit.
const _BITE := 6
const _PAUSE := 0.25
# How big a part of the rock counts as once it turns out to hold on to bedrock, and how many hits
# something takes that never comes down.
const _HELD := 1 << 30

## The share of a blast's radius each material gives up.
const YIELD: Array[float] = [0.0, 1.0, 0.55, 0.0, 0.0]
## The same when rock has to make way for somebody.
const MAKE_WAY: Array[float] = [0.0, 1.0, 1.0, 0.0, 0.0]

## A round blast: how far it reached, and the share of that each material gave up.
class Hole:
	var at: Vector2
	var radius: float
	var shares: Array[float]

	func _init(centre: Vector2, reach: float, gives: Array[float]) -> void:
		at = centre
		radius = reach
		shares = gives


## A mass of rock that hung in the air before anything was dug: an island in the sky, or the roof of a
## cave with a gap at either end.
class Island:
	## How many more hits it takes to bring it down. With 1 left it's cracked.
	var hits: int
	## Where it was hit last, and how many seconds ago.
	var hole: Vector2
	var since := INF
	## Whether the next hit brings it down. Then this is what's still up of it, and how the cracks run,
	## if anyone has drawn them.
	var cracked: bool:
		get: return hits == 1 and not cells.is_empty()
	var cells: PackedInt32Array
	var cracks: RefCounted

	func _init(size: int) -> void:
		hits = HITS if size < _HUGE else _HELD


# Rock that hangs together, followed until it's all there or turns out to hold on to bedrock.
class Part:
	var island: int
	var size := 0
	# Where each stretch of it along a row starts and stops.
	var stretches := PackedInt32Array()

	func _init(home: int) -> void:
		island = home

	func cells() -> PackedInt32Array:
		var all := PackedInt32Array()
		for i: int in range(0, stretches.size(), 2):
			all.append_array(PackedInt32Array(range(stretches[i], stretches[i + 1])))
		return all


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
## 1 where rock has come loose. It's still solid, but it's about to fall.
var loose := PackedByteArray()
var changes: Array[Rect2i] = []
## Every hole ever dug in it, in order. The cells only know which of them went.
var holes: Array[Hole] = []
## Goes up with every edit, so anyone resting on the rock knows when to look again.
var edits := 0
## Which way the canyon has been tipped onto its side: 1 for right, -1 for left, 0 while it's level.
var tipped := 0
## Whether it stands on its head.
var upended := false
## How far in from either side the square in the middle starts. It's as wide as the map is tall.
var wing: int:
	get: return (columns - rows) / 2
## Every mass of rock that hung in the air before anything was dug, once the map has settled.
var islands: Array[Island] = []
# Which island each cell belongs to, counting from 1, and 0 for the rest of the rock. It's empty until
# the map has settled.
var _homes := PackedByteArray()
# Where islands have been hit since anyone last counted.
var _struck: Dictionary[int, Vector2] = {}
# The rock right beside what has gone since anyone last asked what's loose.
var _stumps := PackedInt32Array()


func _init(corner_at: Vector2, across: int, deep: int) -> void:
	origin = corner_at
	columns = across
	rows = deep
	cells.resize(across * deep)
	back.resize(across * deep)
	scars.resize(across * deep)
	loose.resize(across * deep)


## The map is made, and nobody has seen it yet. From here on, whatever gets cut off comes loose.
## Until then everything stays where it is.
func settle() -> void:
	changes.clear()
	_name_islands()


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
	if upended:
		return posmod(-2 - row, rows)
	if not tipped:
		return row
	return posmod(rows - 1 - column + wing if tipped > 0 else column - wing, rows)


## Where a point was while the canyon was level, counting on past the edges instead of wrapping.
func level(point: Vector2) -> Vector2:
	if upended:
		return origin * 2.0 + Vector2(columns, rows - 1) * CELL - point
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
	islands.clear()
	_homes.clear()
	_struck.clear()
	_stumps.clear()
	_mark(area)


## Turn whatever rock is in an area to bedrock, so no shot can take it away.
func temper(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var index := posmod(row, rows) * columns + posmod(column, columns)
			if cells[index]:
				cells[index] = BEDROCK
				var island := island_of(index)
				if island:
					island.hits = _HELD
	_mark(area)


## The cells a round stone takes up, by where its middle is.
func stone(middle: Vector2) -> PackedInt32Array:
	var found := PackedInt32Array()
	var cell := cell_at(middle)
	for i: int in STONE_ROWS.size():
		var line := posmod(cell.y + i - STONE_ROWS.size() / 2, rows) * columns
		for along: int in STONE_ROWS[i]:
			found.append(line + posmod(cell.x + along - STONE_ROWS[i] / 2, columns))
	return found


## Lay one there, once the map has settled. It counts as loose, so it's solid but no part of the rock it lies on.
func lay_stone(middle: Vector2) -> void:
	var there := stone(middle)
	for index: int in there:
		cells[index] = STONE
		loose[index] = 1
	_mark(around(there))


## Blast a round hole and return how many cells went. Harder rock gives up a smaller hole.
func dig(centre: Vector2, radius: float, shares: Array[float] = YIELD) -> int:
	var middle := (centre - origin) / CELL
	var reach := radius / CELL
	var low := Vector2i((middle - Vector2(reach, reach)).floor())
	var high := Vector2i((middle + Vector2(reach, reach)).floor())
	var gone := PackedInt32Array()
	for row: int in range(low.y, high.y + 1):
		for column: int in range(low.x, high.x + 1):
			var index := posmod(row, rows) * columns + posmod(column, columns)
			var give := reach * shares[cells[index]]
			if give > 0 and middle.distance_squared_to(Vector2(column + 0.5, row + 0.5)) <= give * give:
				gone.append(index)
	if gone:
		_open(gone, Rect2i(low, high - low + Vector2i.ONE), centre if shares == YIELD else Vector2.INF)
		holes.append(Hole.new(centre, radius, shares))
	return gone.size()


## Cut everything out of a box that isn't bedrock or a round stone, however hard it is. Returns the cells that went.
func carve(box: Rect2) -> PackedInt32Array:
	var gone := PackedInt32Array()
	var area := _covered(box)
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var index := posmod(row, rows) * columns + posmod(column, columns)
			if cells[index] == DIRT or cells[index] == ROCK:
				gone.append(index)
	if gone:
		_open(gone, area, box.get_center())
	return gone


## Whether there's anything in a box that can't be cut out.
func firm(box: Rect2) -> bool:
	var area := _covered(box)
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			if cells[posmod(row, rows) * columns + posmod(column, columns)] >= BEDROCK:
				return true
	return false


## Count the hits islands have taken since the last time anyone asked, which is once a tick. Returns
## the ones that have cracked, and the next hit brings those down.
func count_hits(dt: float) -> Array[Island]:
	var cracked: Array[Island] = []
	for island: Island in islands:
		island.since += dt
	for home: int in _struck:
		var island := islands[home - 1]
		if island.since < _PAUSE:
			continue
		island.since = 0.0
		island.hole = _struck[home]
		island.hits -= 1
		if island.hits == 1:
			cracked.append(island)
	_struck.clear()
	return cracked


## The island a cell is part of, or was before it went, if it was part of any.
func island_of(index: int) -> Island:
	return islands[_homes[index] - 1] if _homes and _homes[index] else null


## The island a point is in, unless it's coming down already.
func island_at(point: Vector2) -> Island:
	var cell := cell_at(point)
	var index := posmod(cell.y, rows) * columns + posmod(cell.x, columns)
	return island_of(index) if cells[index] and not loose[index] else null


## The pieces that shots have cut off since the last time anyone asked, as lists of cells. They stay
## up until someone takes them. Rock that holds on to bedrock never comes loose. The biggest part of
## an island, which didn't hold on to anything to begin with, only does with the last hit.
func cut_loose() -> Array[PackedInt32Array]:
	var pieces: Array[PackedInt32Array] = []
	if _stumps.is_empty():
		return pieces
	var parts: Array[Part] = []
	var owners: Dictionary[int, Part] = {}
	for stump: int in _stumps:
		if not cells[stump] or loose[stump]:
			continue
		var start := _starts(stump)
		if not owners.has(start):
			parts.append(_follow(start, owners))
	_stumps.clear()
	var stays: Dictionary[int, Part] = {}
	for part: Part in parts:
		var biggest: Part = stays.get(part.island)
		if part.island and islands[part.island - 1].hits > 0 and (not biggest or part.size > biggest.size):
			stays[part.island] = part
	for home: int in stays:
		if islands[home - 1].hits == 1:
			islands[home - 1].cells = stays[home].cells()
	for part: Part in parts:
		if part.size == _HELD or part == stays.get(part.island):
			continue
		var piece := part.cells()
		for index: int in piece:
			loose[index] = 1
		_mark(around(piece))
		pieces.append(piece)
	return pieces


## Take a loose piece out, or what's left of it. Bedrock stays. Returns how many cells went.
func take(piece: PackedInt32Array) -> int:
	var gone := PackedInt32Array()
	for index: int in piece:
		if cells[index] and cells[index] != BEDROCK:
			cells[index] = AIR
			back[index] = 0
			loose[index] = 0
			gone.append(index)
	if gone:
		_bare(gone)
		_mark(around(gone))
	return gone.size()


## The smallest box round some cells, counting on past the edges if they go across one.
func around(piece: PackedInt32Array) -> Rect2i:
	var across := PackedByteArray()
	var along := PackedByteArray()
	across.resize(columns)
	along.resize(rows)
	for index: int in piece:
		across[index % columns] = 1
		along[index / columns] = 1
	var wide := _span(across)
	var tall := _span(along)
	return Rect2i(wide.x, tall.x, wide.y, tall.y)


## Where cells come out once the rock has tipped over, 1 for right or -1 for left. That's nowhere
## for the ones outside the square in the middle.
func tip_cells(piece: PackedInt32Array, quarter: int) -> PackedInt32Array:
	var there := PackedInt32Array()
	if absi(quarter) == 2:
		for index: int in piece:
			there.append(posmod(-2 - index / columns, rows) * columns + columns - 1 - index % columns)
		return there
	for index: int in piece:
		var across := index % columns - wing
		var deep := index / columns
		if across < 0 or across >= rows:
			continue
		var row := across if quarter > 0 else rows - 1 - across
		there.append(row * columns + wing + (rows - 1 - deep if quarter > 0 else deep))
	return there


## Where a hole comes out once the rock has tipped over, 1 for right or -1 for left. That's nowhere
## unless it's in the square in the middle, and twice when it goes across the top or bottom edge.
func tipped_over(hole: Hole, quarter: int) -> Array[Hole]:
	var tall := rows * CELL
	var middle := origin + Vector2(columns, rows) * CELL * 0.5
	var found: Array[Hole] = []
	if absi(quarter) == 2:
		var turned := Vector2(columns, rows - 1) * CELL - (hole.at - origin)
		found.append(Hole.new(origin + Vector2(fposmod(turned.x, columns * CELL), fposmod(turned.y, tall)), hole.radius, hole.shares))
		return found
	for lap: int in [-1, 0, 1]:
		var off := hole.at - middle + Vector2(0, lap * tall)
		if maxf(absf(off.x), absf(off.y)) < tall * 0.5 + hole.radius:
			found.append(Hole.new(middle + Vector2(-off.y, off.x) * quarter, hole.radius, hole.shares))
	return found


# The cells a box overlaps.
func _covered(box: Rect2) -> Rect2i:
	var low := Vector2i(((box.position - origin + Vector2(SKIN, SKIN)) / CELL).floor())
	var high := Vector2i(((box.end - origin - Vector2(SKIN, SKIN)) / CELL).floor())
	return Rect2i(low, high - low + Vector2i.ONE)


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


func _name_islands() -> void:
	islands.clear()
	_homes.resize(cells.size())
	_homes.fill(0)
	var owners: Dictionary[int, Part] = {}
	for row: int in rows:
		var index := row * columns
		var edge := index + columns
		while index < edge:
			if not cells[index]:
				index += 1
				continue
			if not owners.has(index):
				var part := _follow(index, owners)
				if part.size < _HELD:
					if islands.size() < 255:
						islands.append(Island.new(part.size))
					for cell: int in part.cells():
						_homes[cell] = islands.size()
			index = _stops(index)


# Follow the rock that hangs together with the stretch that starts here, one stretch at a time. It
# looks down first, because that's where the bedrock is.
func _follow(from: int, owners: Dictionary[int, Part]) -> Part:
	var part := Part.new(_homes[from])
	var ahead := PackedInt32Array([from])
	owners[from] = part
	while ahead:
		var start := ahead[-1]
		ahead.resize(ahead.size() - 1)
		var stop := _stops(start)
		if cells.slice(start, stop).has(BEDROCK):
			part.size = _HELD
			break
		part.size += stop - start
		part.stretches.append(start)
		part.stretches.append(stop)
		for next: int in _beside(start, stop):
			if not owners.has(next):
				owners[next] = part
				ahead.append(next)
			elif owners[next] != part:
				# Only rock that's held is left before all of it has been seen.
				part.size = _HELD
				return part
	return part


# Where the stretches that touch this one start: round the back, above and below.
func _beside(start: int, stop: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var line := start - start % columns
	if start == line and cells[line + columns - 1]:
		found.append(_starts(line + columns - 1))
	if stop == line + columns and cells[line]:
		found.append(line)
	for way: int in [-columns, columns]:
		var index := posmod(start + way, cells.size())
		var last := index + stop - start
		while index < last:
			if cells[index]:
				# A round stone only lies there.
				if cells[index] != STONE:
					found.append(_starts(index))
				index = _stops(index)
			index += 1
	return found


# The first cell of the stretch of rock this one is in, and the one just past its last.
func _starts(index: int) -> int:
	return maxi(index - index % columns, cells.rfind(AIR, index) + 1)


func _stops(index: int) -> int:
	var edge := index - index % columns + columns
	var air := cells.find(AIR, index)
	return edge if air < 0 else mini(air, edge)


# Where the marked part of a ring starts and how long it is, without the longest gap in it.
func _span(ring: PackedByteArray) -> Vector2i:
	var size := ring.size()
	var start := 0
	var longest := 0
	var gap := 0
	for i: int in size * 2:
		gap = 0 if ring[i % size] else gap + 1
		if gap > longest and gap < size:
			longest = gap
			start = (i + 1) % size
	return Vector2i(start, size - longest)


# Dig these cells out. With a place for the hit, that counts as one for every island that lost enough of itself.
func _open(gone: PackedInt32Array, area: Rect2i, hit: Vector2) -> void:
	# What has come loose from an island isn't part of it any more.
	var bites: Dictionary[int, int] = {}
	for index: int in gone:
		if _homes and _homes[index] and not loose[index]:
			bites[_homes[index]] = bites.get(_homes[index], 0) + 1
		cells[index] = AIR
		back[index] = 0
		scars[index] = 1
		loose[index] = 0
	_bare(gone)
	_mark(area)
	for home: int in bites:
		# What's still up gets worked out along with what has come loose.
		islands[home - 1].cells.clear()
		if bites[home] >= _BITE and hit.is_finite():
			_struck[home] = hit


# Rock beside cells that have just gone may have lost its hold.
func _bare(gone: PackedInt32Array) -> void:
	if _homes.is_empty():
		return
	var whole := cells.size()
	for index: int in gone:
		var line := index - index % columns
		for next: int in [posmod(index - columns, whole), (index + columns) % whole, line + posmod(index - line - 1, columns), line + (index - line + 1) % columns]:
			if cells[next]:
				_stumps.append(next)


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
