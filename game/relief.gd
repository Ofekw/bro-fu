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
## How far it is from the middle of a pit to its edge, and how deep it is below the lowest place on that.
const PIT := 44.0
const DEEP := 40.0
# There's a pit for every so many columns. They're this far apart, and this far from any rock.
const _SHARE := 40
const _APART := 200.0
const _FOOT := 52.0
# The last two fight it out in the middle, so there's one with its edge this close to that if there's room. It takes this
# share of the way out from there at most.
const _CENTRAL := 110.0
const _INWARD := 0.3
# With so many cells of rock gone from a square of this many each way, whoever cut them away gets a pit right there.
const _WORN := 14
const _SQUARE := 9
# How many places are looked at for them, up to three times over.
const _SPOTS := 160
# How far a hill in the open can reach over the edge of a pit. It's low out there.
const _OVERLAP := 20.0
# How far from there it can be, and how many of the last cuts to look through.
const _BESIDE := 96
const _CUTS := 60
# How far people run in their first second. None of it is within this much of the line that takes them there, straight ahead
# of where they start or at somebody else, and none is this close to them on any other side.
const _SPRINT := 415.0
const _ASIDE := 70.0
const _AROUND := 110.0
# The most there are at a time, and how far from the others a new one is.
const _MOST := 5
const _NEXT := 110.0
# Those that weren't cut by anyone are this far inside the picture.
const _INSIDE := 70.0

static var _plain := PackedInt32Array(range(256))


## A round hole in the ground. Swords and blows go over it, but whoever gets there on foot falls in.
class Pit:
	var at: Vector2
	var radius: float
	## How high its floor is. That's below 0 wherever it isn't on high ground.
	var bottom := -DEEP

	func _init(middle: Vector2, size: float) -> void:
		at = middle
		radius = size


var ground: Ground
## How high each corner of the grid is, row by row like the cells. Each goes with the cell it's the top left corner of.
var heights := PackedFloat32Array()
## How much of that is hill. Digging never changes it. The rest is HIGH times the share of rock round there.
var hills := PackedFloat32Array()
## The areas, in cells, where corners have changed or a pit has opened.
var changes: Array[Rect2i] = []
## The pits. Heights and everything that goes by them know nothing of these: only [method under] does.
var pits: Array[Pit] = []
## Whether every corner has been worked out.
var done: bool:
	get: return _next >= ground.rows
var _next := 0
var _sunk := false
var _starts: Array[Vector2] = []
var _dice := RandomNumberGenerator.new()
# How far in from the edge of the rock every block is, in blocks. Open air is at 0.
var _depths := PackedInt32Array()
# How much hill there is in every cell, in whole pixels. The corners even that out.
var _lumps := PackedByteArray()


## The pits keep away from the places where people start on it.
func _init(rock: Ground, key := 0, starts: Array[Vector2] = []) -> void:
	ground = rock
	_starts = starts
	heights.resize(rock.cells.size())
	hills.resize(rock.cells.size())
	_dice.seed = key


## Work out some more of it: first where the hills are and then how high every corner is, a few rows at a time.
func work() -> void:
	if done:
		return
	if not _depths:
		_go_in()
	elif not _sunk:
		_sink_pits()
		_sunk = true
	elif not _lumps:
		_raise_hills()
	else:
		var area := Rect2i(0, _next, ground.columns, mini(_BITE, ground.rows - _next))
		var sums := _add_up(_lumps, _plain, area)
		for i: int in sums.size():
			hills[_next * ground.columns + i] = sums[i] / float(_WIDE * _WIDE)
		_measure(area)
		_next += _BITE
		if done:
			for pit: Pit in pits:
				_plumb(pit)


func finish() -> void:
	while not done:
		work()


## Some rock in this area of cells has gone.
func update(area: Rect2i) -> void:
	_measure(Rect2i(area.position - Vector2i.ONE * (_REACH - 1), area.size + Vector2i.ONE * (_WIDE - 1)))


## How high the ground is at a place.
func at(point: Vector2) -> float:
	return _between(heights, point)


## How high it is there for whoever stands on it: the same, or the floor of a pit.
func under(point: Vector2) -> float:
	var pit := pit_at(point)
	return pit.bottom if pit else at(point)


## The pit at a place, or within this much of its edge, or null.
func pit_at(point: Vector2, room := 0.0) -> Pit:
	for pit: Pit in pits:
		if off(pit, point).length() < pit.radius + room:
			return pit
	return null


## Which way and how far a place is from the middle of a pit, whichever way round the map is shorter.
func off(pit: Pit, point: Vector2) -> Vector2:
	return _gap(pit.at, point)


func _gap(from: Vector2, to: Vector2) -> Vector2:
	var size := Vector2(ground.columns, ground.rows) * Ground.CELL
	return (to - from + size * 0.5).posmodv(size) - size * 0.5


## The nearest place to this one that's at least so far from the edge of a pit.
func beside(point: Vector2, room := 0.0) -> Vector2:
	var pit := pit_at(point, room)
	if not pit:
		return point
	var way := off(pit, point)
	return point - way + (way.normalized() if way else Vector2.DOWN) * (pit.radius + room + 1.0)


## A blast has torn the ground open here. Returns the pit that leaves, or null if there's no room for one.
func tear(point: Vector2) -> Pit:
	if pits.size() >= _MOST or not _has_room(point, _FOOT, _NEXT):
		return null
	var pit := Pit.new(point, PIT)
	pits.append(pit)
	_plumb(pit)
	var reach := Vector2.ONE * (PIT + 2 * Ground.CELL)
	var from := Vector2i(((point - ground.origin - reach) / Ground.CELL).floor())
	_mark(Rect2i(from, Vector2i((reach * 2.0 / Ground.CELL).ceil())))
	return pit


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


# How deep a pit goes. It's cut out of whatever is round it, so none on high ground is a shaft down to the lowest.
func _plumb(pit: Pit) -> void:
	var lowest := INF
	for i: int in 16:
		lowest = minf(lowest, at(pit.at + Vector2.from_angle(i * TAU / 16) * pit.radius))
	pit.bottom = lowest - DEEP


# Where the pits are. What people have cut away comes back to them, so those places are first, the most worn before all
# others. The rest lie about in the open.
func _sink_pits() -> void:
	var wanted := roundi(ground.columns / float(_SHARE))
	var cuts: Array[Vector2] = []
	var worn: Array[int] = []
	for i: int in range(maxi(0, ground.holes.size() - _CUTS), ground.holes.size()):
		var many := _worn_at(ground.holes[i].at)
		if many >= _WORN:
			cuts.append(ground.holes[i].at)
			worn.append(many)
	while cuts and pits.size() < wanted:
		var most := worn.find(worn.max())
		_sink_near(cuts[most])
		cuts.remove_at(most)
		worn.remove_at(most)
	# With dice of its own, so that the hills are where they'd be without any pits.
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(_dice.seed)
	var size := Vector2(ground.columns, ground.rows) * Ground.CELL
	var middle := ground.origin + size * 0.5
	for i: int in _SPOTS * 3:
		# Out in the open and well out of everyone's way at first. Then right below a cliff will do. If that isn't enough for
		# half of them, so will a place that's only half as far away from everyone.
		var stage := i / _SPOTS
		if pits.size() >= (wanted if stage < 2 else wanted / 2):
			return
		var way := (Vector2(dice.randf(), dice.randf()) - Vector2.ONE * 0.5) * (size - Vector2.ONE * 2 * _INSIDE)
		if i % _SPOTS < _SPOTS / 2 and not pit_at(middle, _CENTRAL):
			way *= _INWARD
		if _has_room(middle + way, _FOOT + (0.0 if stage else 16.0), _APART) and not _is_ahead(middle + way, 1.0 if stage < 2 else 0.5):
			pits.append(Pit.new(middle + way, PIT))


# Whether anyone would run into a pit here in so much of their first second, straight ahead from where they start or at one of
# the others. They all look towards the middle of the map then.
func _is_ahead(point: Vector2, share: float) -> bool:
	var middle := ground.origin.x + ground.columns * Ground.CELL * 0.5
	var far := _SPRINT * share
	for start: Vector2 in _starts:
		var away := _gap(start, point)
		if away.length() < _AROUND or _is_along(away, Vector2(far if start.x < middle else -far, 0)):
			return true
		for other: Vector2 in _starts:
			if other != start and _is_along(away, _gap(start, other).limit_length(far)):
				return true
	return false


func _is_along(away: Vector2, line: Vector2) -> bool:
	return away.distance_to(Geometry2D.get_closest_point_to_segment(away, Vector2.ZERO, line)) < _ASIDE


# How many cells of rock people have cut away round a place.
func _worn_at(point: Vector2) -> int:
	var from := Vector2i(((point - ground.origin) / Ground.CELL).floor()) - Vector2i.ONE * (_SQUARE / 2)
	var many := 0
	for y: int in _SQUARE:
		var line := posmod(from.y + y, ground.rows) * ground.columns
		for x: int in _SQUARE:
			many += ground.scars[line + posmod(from.x + x, ground.columns)]
	return many


# Put a pit as near to this place as there's room for one. Rock that's been cut is at the edge mostly, so that's in front.
func _sink_near(point: Vector2) -> void:
	for far: int in range(0, _BESIDE + 1, 16):
		for i: int in 12 if far else 1:
			var spot := point + Vector2.from_angle(i * TAU / 12) * far
			if _has_room(spot, _FOOT, _APART):
				pits.append(Pit.new(spot, PIT))
				return


# Whether there's no rock within this much of a place, and no pit whose middle is within that much.
func _has_room(point: Vector2, foot: float, apart: float) -> bool:
	for pit: Pit in pits:
		if off(pit, point).length() < apart:
			return false
	var spot := (point - ground.origin) / Ground.CELL
	for i: int in 25:
		var reach := foot * (1.0 if i > 8 else 0.5 if i else 0.0) / Ground.CELL
		var cell := Vector2i((spot + Vector2.from_angle(i * TAU / (16 if i > 8 else 8)) * reach).floor())
		if _HOLDS[ground.cells[posmod(cell.y, ground.rows) * ground.columns + posmod(cell.x, ground.columns)]]:
			return false
	# Hardly anything gets this far, and a crumb of rock can still be anywhere between those.
	var far := foot / Ground.CELL
	for y: int in range(floori(spot.y - far), ceili(spot.y + far)):
		var line := posmod(y, ground.rows) * ground.columns
		for x: int in range(floori(spot.x - far), ceili(spot.x + far)):
			if _HOLDS[ground.cells[line + posmod(x, ground.columns)]] and spot.distance_to(Vector2(x + 0.5, y + 0.5)) < far:
				return false
	return true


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
		if not wanted or not _is_open(middle, reach * 0.7, lean) or _is_dug(middle, reach, lean):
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


# Whether there's a pit in this oval.
func _is_dug(middle: Vector2i, reach: Vector2, lean: float) -> bool:
	var side := float(_BLOCK * Ground.CELL)
	for pit: Pit in pits:
		var way := off(pit, ground.origin + (Vector2(middle) + Vector2.ONE * 0.5) * side) / side
		if (way.rotated(-lean) / (reach + Vector2.ONE * (pit.radius - _OVERLAP) / side)).length() < 1.0:
			return true
	return false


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
