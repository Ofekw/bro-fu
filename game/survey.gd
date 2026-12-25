## Grows a canyon and decides where everything on it goes: starts, prizes, crates, a few slabs in
## the emptiest air, and one or two big set pieces. It can take its time, a bite each tick, so the
## far side of a map can grow while people are fighting on this one.
extends RefCounted

const Canyon = preload("res://game/canyon.gd")
const Ground = preload("res://game/ground.gd")
const Paths = preload("res://game/paths.gd")

enum Piece { LIFT, GLASS, PADS, DOORS, SPIKES }

const CELL := Ground.CELL
## Room to stand and swing, in cells, and the shortest level run worth using.
const HEADROOM := 7
const LEDGE := 7
const SLAB_DEPTH := 22.0
## The size these distances suit. A smaller map brings them in.
const FULL := 144.0
## A start this many tenths of a step from the prize gets there just as it's ready.
const RACE := 300.0
const APART := 220.0
const LIFT_WIDTH := 96.0
## How much to do in one bite, counted in steps of a route search.
const BITE := 400
## Up and sideways speeds a launch pad can throw at, gentlest first.
const THROWS: Array[Vector2] = [Vector2(250, 1040), Vector2(402, 1040), Vector2(250, 1240), Vector2(402, 1240), Vector2(250, 1430), Vector2(402, 1430)]
# The low ceiling of a small map needs a flatter throw.
const LOW_THROWS: Array[Vector2] = [Vector2(300, 900), Vector2(402, 900), Vector2(250, 980), Vector2(402, 980)]


## A level place to stand, on rock or on a slab.
class Flat:
	var left: int
	var wide: int
	var row: int
	var room: int
	var pos: Vector2
	var indoors := false


## One place something can stand.
class Spot:
	var pos: Vector2
	var node: int
	var cost: int
	var indoors := false


class Slab:
	var pos: Vector2
	var width: float
	var depth := SLAB_DEPTH

	func _init(point: Vector2, length: float) -> void:
		pos = point
		width = length


signal _go_on

var ground: Ground
var canyon: Canyon
var paths: Paths
## What it costs to get from each step to the middle. From some ledges that means dropping off.
var reach: PackedInt32Array
var fits := false
var done := false
var slabs: Array[Slab] = []
var starts: Array[Vector2] = []
var reserves: Array[Vector2] = []
## Where the prize goes. The first is the middle of the map.
var prizes: Array[Vector2] = []
var crates: Array[Vector2] = []
## Where the prize and the crates go once the edges close in: three for it, then one for each.
var shelter: Array[Vector2] = []
## Places an objective can move between, in order.
var tour: Array[Flat] = []
var flats: Array[Flat] = []
## Set pieces. The lift's middle, then how far it goes either way.
var lift := Vector3.ZERO
var bridge: Slab
var pads: Array[Vector2] = []
var throws: Array[Vector2] = []
## Where each pad's throw comes down, and after how many seconds.
var landings: Array[Vector3] = []
var doors: Array[Vector2] = []
var spikes: Array[Vector2] = []
var _spots: Array[Spot] = []
var _taken: Array[Vector2] = []
var _size: Vector2
## How this map's distances compare with a full sheet's.
var _scale := 1.0
## A map for two: doors come last, and pads may throw low.
var _small := false
var _rng := RandomNumberGenerator.new()
var _key: int
var _kind: Canyon.Shape
var _origin: Vector2
var _cells: Vector2i
var _players: int
# The other side of the same rock, and the row its middle is on.
var _twin: Canyon
var _row: int
var _begun := false
var _hurry := false
var _effort := 0


## For the far side of a canyon, say which one it's the far side of and which row the middle is on.
func _init(key: int, kind: Canyon.Shape, origin: Vector2, size: Vector2i, players: int, twin: Canyon = null, row := -1) -> void:
	_key = key
	_kind = kind
	_origin = origin
	_cells = size
	_players = players
	_twin = twin
	_row = row
	_size = Vector2(size) * CELL
	_scale = minf(1, size.x / FULL)
	_small = _scale < 0.8


## A whole map in one go.
static func chart(key: int, kind: Canyon.Shape, origin: Vector2, size: Vector2i, players: int) -> RefCounted:
	var survey: RefCounted = new(key, kind, origin, size, players)
	survey.finish()
	return survey


## Carry on for one bite. There's nothing to use until it's done.
func work() -> void:
	if _begun:
		_go_on.emit()
	else:
		_begun = true
		_search()


## Do whatever's left in one go.
func finish() -> void:
	_hurry = true
	if not done:
		work()


# The first canyon on this seed that everything fits on. A few seeds need another try.
func _search() -> void:
	for attempt: int in 60:
		# A shape that keeps failing gives way to the next one, and its middle can be further from level.
		var retry := attempt / 6
		await _plan(_key + attempt * 1000003, (_kind + retry) % Canyon.SHAPES as Canyon.Shape, 2 + retry * 2 if retry < 2 else _cells.y)
		if fits:
			break
	done = true


# Everything slow passes through here. Once there's been a bite of it, wait for the next call to
# work(). Where it stops never changes what it finds.
func _rest(effort: int) -> void:
	_effort += effort
	if _effort < BITE or _hurry:
		return
	_effort = 0
	await _go_on


func _plan(key: int, kind: Canyon.Shape, slack: int) -> void:
	_start_over()
	_rng.seed = key ^ 0x517E5
	ground = Ground.new(_origin, _cells.x, _cells.y)
	canyon = Canyon.new(key, kind, ground, _twin)
	await _rest(BITE)
	await _level()
	for flat: Flat in flats:
		flat.indoors = flat.room < mini(26, roundi(ground.rows * 0.32))
	var heart := _heart(slack)
	if not heart:
		return
	_slide(heart.left + heart.wide / 2 - ground.columns / 2)
	paths = Paths.new(ground, [], [], 1.0, 1.0, true)
	for column: int in range(0, ground.columns, 16):
		paths.update(Rect2i(column, 0, mini(16, ground.columns - column), ground.rows))
		await _rest(330)
	await _hang_slabs()
	var middle := paths.node_at(heart.pos - Vector2(0, 16))
	var way: PackedInt32Array = await _field(middle)
	var out: PackedInt32Array = await _field(middle, true)
	reach = way.duplicate()
	if not _connected(way, out):
		return
	await _gather(way, middle)
	prizes = [heart.pos]
	_taken = [heart.pos]
	if not await _place_starts(_players):
		return
	await _place_crates()
	_place_prizes()
	await _rest(BITE)
	_plan_tour(heart)
	await _rest(BITE)
	_place_reserves()
	_place_shelter()
	fits = crates.size() == 2 and prizes.size() == 3 and tour.size() == 6 and shelter.size() == 5


func _start_over() -> void:
	flats = []
	slabs = []
	starts = []
	reserves = []
	prizes = []
	crates = []
	shelter = []
	tour = []
	_spots = []
	_taken = []


# Find every level run of rock with headroom above it.
func _level() -> void:
	var cells := ground.cells
	var across := ground.columns
	var deep := ground.rows
	# How much air there is from each cell up, starting with what's below the seam.
	var air := PackedInt32Array()
	air.resize(across * deep)
	for column: int in across:
		await _rest(deep / 16)
		var above := 0
		var under := column + (deep - 1) * across
		while under >= 0 and not cells[under] and above < 40:
			above += 1
			under -= across
		for index: int in range(column, across * deep, across):
			above = 0 if cells[index] else mini(40, above + 1)
			air[index] = above
	for row: int in deep:
		await _rest(across / 16)
		var line := row * across
		var over := posmod(row - 1, deep) * across
		var from := -1
		# Start after a break, so a flat that crosses the seam stays in one piece.
		for column: int in across:
			if not cells[line + column] or air[over + column] < HEADROOM:
				from = column + 1
				break
		if from < 0:
			continue
		var start := -1
		var room := 40
		for i: int in across + 1:
			var column := (from + i) % across
			if i < across and cells[line + column] and air[over + column] >= HEADROOM:
				if start < 0:
					start = from + i
					room = 40
				room = mini(room, air[over + column])
			elif start >= 0:
				var wide := from + i - start
				if wide >= LEDGE:
					var flat := Flat.new()
					flat.left = start % across
					flat.wide = wide
					flat.row = row
					flat.room = room
					flat.pos = ground.origin + Vector2(wrapf(flat.left + wide * 0.5, 0, across), row) * CELL
					flats.append(flat)
				start = -1


func gap(from: Vector2, to: Vector2) -> Vector2:
	return Vector2(wrapf(to.x - from.x, -_size.x * 0.5, _size.x * 0.5), wrapf(to.y - from.y, -_size.y * 0.5, _size.y * 0.5))


# The best place for the first prize: open to the sky, roomy and around the middle height.
# Failing that, anywhere with a high roof. The two sides of a canyon meet there, so the far side's
# has to be level with the near side's, give or take this many rows.
func _heart(slack: int) -> Flat:
	var best: Flat
	var most := -INF
	var wanted := 0.5 if _row < 0 else float(_row) / ground.rows
	for roofed: bool in [false, true]:
		for flat: Flat in flats:
			var height := float(flat.row) / ground.rows
			if flat.indoors != roofed or flat.room < 11 or flat.wide < 8 or height < 0.2 or height > 0.86:
				continue
			if _row >= 0 and absi(flat.row - _row) > slack:
				continue
			var score := minf(flat.wide, 16) * 0.05 - absf(height - wanted) * 2.0 + _rng.randf_range(0, 0.35)
			if score > most:
				most = score
				best = flat
		if best:
			break
	return best


# Slide the whole map sideways. It wraps, so nothing changes but where the seam falls.
func _slide(by: int) -> void:
	by = posmod(by, ground.columns)
	if not by:
		return
	ground.cells = _slid(ground.cells, by)
	ground.back = _slid(ground.back, by)
	for flat: Flat in flats:
		flat.left = posmod(flat.left - by, ground.columns)
		flat.pos.x = ground.origin.x + wrapf(flat.pos.x - ground.origin.x - by * CELL, 0, _size.x)


func _slid(grid: PackedByteArray, by: int) -> PackedByteArray:
	var moved := PackedByteArray()
	for line: int in range(0, grid.size(), ground.columns):
		moved.append_array(grid.slice(line + by, line + ground.columns))
		moved.append_array(grid.slice(line, line + by))
	return moved


# Thin slabs, one at a time, in the emptiest air a double jump can reach.
func _hang_slabs() -> void:
	var most := 3 if ground.columns > 110 else 2
	# Steps from every node to the nearest rock or slab.
	var space := PackedInt32Array()
	space.resize(paths.tough.size())
	space.fill(99)
	var edge := PackedInt32Array()
	for node: int in space.size():
		if paths.tough[node]:
			edge.append(node)
	await _spread(space, edge)
	for i: int in most:
		var chosen := -1
		var best := 0.0
		for row: int in range(5, paths.rows - 3):
			await _rest(18)
			for node: int in range(row * paths.columns, (row + 1) * paths.columns):
				var up := paths.height[node]
				if space[node] < 7 or up > 14 or up < 6:
					continue
				var here := paths.point(node)
				# Never across the seam, where a platform would need two halves.
				if absf(here.x - _size.x * 0.5) > _size.x * 0.5 - 8.0 * _steps(space[node]) - CELL:
					continue
				var score := minf(space[node], 11) + _rng.randf_range(0, 1.5)
				for slab: Slab in slabs:
					var away := gap(slab.pos, here)
					if absf(away.y) < 64 and absf(away.x) < _size.x * 0.4:
						# Two in a row look like a dashed line. Make them a stair instead.
						score -= 4 - absf(away.y) * 0.05
				if score > best:
					best = score
					chosen = node
		if chosen < 0:
			break
		var steps := _steps(space[chosen])
		var slab := Slab.new((paths.point(chosen) + Vector2(0, 16)).snapped(Vector2(CELL, CELL)), 16.0 * steps)
		slabs.append(slab)
		paths.add(slab)
		edge.clear()
		for step: int in range(-steps / 2, steps / 2 + 1):
			edge.append(paths.node_at(slab.pos + Vector2(step * 16, -16)))
		await _spread(space, edge)


# How many steps wide a slab with this much space round it is.
func _steps(space: int) -> int:
	return clampi(roundi(space * 0.9), 6, 9)


# Work outward from an edge, wherever that's nearer than anything so far.
func _spread(space: PackedInt32Array, edge: PackedInt32Array) -> void:
	for node: int in edge:
		space[node] = 0
	var steps := 0
	while not edge.is_empty():
		steps += 1
		var further := PackedInt32Array()
		for node: int in edge:
			var column := node % paths.columns
			var line := node - column
			for beside: int in [line + (column - 1 if column else paths.columns - 1), line + (column + 1 if column < paths.columns - 1 else 0),
					posmod(node - paths.columns, space.size()), posmod(node + paths.columns, space.size())]:
				if space[beside] > steps:
					space[beside] = steps
					further.append(beside)
		edge = further
		await _rest(further.size() / 2)


# Like the one in Paths, but it can wait.
func _field(goal: int, outward := false) -> PackedInt32Array:
	var search := Paths.Search.new(paths, goal, false, outward)
	while not search.advance(BITE):
		await _rest(BITE)
	await _rest(BITE / 2)
	return search.cost


# Whether nearly everywhere there is to stand can be reached from the middle, and nowhere that can
# be is a trap. Marks the few places nobody can get to, so nothing's put there.
func _connected(way: PackedInt32Array, out: PackedInt32Array) -> bool:
	var stands := 0
	var lost := 0
	for node: int in way.size():
		if paths.tough[node] or paths.height[node]:
			continue
		stands += 1
		if out[node] >= Paths.NONE:
			way[node] = Paths.NONE
			lost += 1
		elif way[node] >= Paths.NONE:
			return false
	return lost < stands * 0.04


# Every place worth putting something, leaving out ledges a CPU can't find its way to. A few need
# a jump through the seam that only a person would think of.
func _gather(way: PackedInt32Array, middle: int) -> void:
	var known := PackedInt32Array([middle])
	var found: Array[Flat] = []
	for flat: Flat in flats:
		if await _finds(paths.node_at(flat.pos - Vector2(0, 16)), known):
			found.append(flat)
	flats = found
	for flat: Flat in flats:
		var across: Array[int] = [flat.wide / 2]
		if flat.wide >= 24:
			across = [5, flat.wide / 2, flat.wide - 5]
		elif flat.wide >= 13:
			across = [3, flat.wide - 3]
		for column: int in across:
			_add_spot(ground.corner(posmod(flat.left + column, ground.columns), flat.row), flat.indoors, way)
	for slab: Slab in slabs:
		for side: float in [-1, 1]:
			_add_spot(slab.pos + Vector2(side * (slab.width * 0.5 - 24), 0), false, way)


# Whether there's a way to a ledge from any that we know can be reached. If so, it's one of them.
func _finds(node: int, known: PackedInt32Array) -> bool:
	var search := Paths.Search.new(paths, node, false)
	var over := false
	while not over:
		over = search.advance(48)
		await _rest(60)
		for other: int in known:
			if search.cost[other] < Paths.NONE:
				known.append(node)
				return true
	return false


func _add_spot(point: Vector2, indoors: bool, way: PackedInt32Array) -> void:
	var spot := Spot.new()
	spot.pos = point
	spot.indoors = indoors
	spot.node = paths.node_at(point - Vector2(0, 16))
	spot.cost = way[spot.node]
	if spot.cost < Paths.NONE:
		_spots.append(spot)


func _clear_of(point: Vector2, distance: float) -> bool:
	for other: Vector2 in _taken:
		if gap(point, other).length() < distance:
			return false
	return true


# Starts level with each other in the race to the prize, far apart and out of sight.
func _place_starts(players: int) -> bool:
	var nearest := 130 * _scale
	# The scores lie over the top of the map, so nobody starts up there.
	var top := _origin.y
	var clear := top + _size.y * 0.08 + 32
	var pool := _spots.filter(func(spot: Spot) -> bool: return spot.cost >= nearest and spot.cost <= 900 and (spot.pos.y > clear or spot.pos.y <= top))
	pool.sort_custom(func(a: Spot, b: Spot) -> bool: return a.cost < b.cost)
	var chosen: Array[Spot] = []
	var best := -INF
	for first: int in pool.size():
		await _rest(70)
		var near: Spot = pool[first]
		var picked: Array[Spot] = [near]
		var apart := INF
		var last := near.cost
		while picked.size() < players:
			var next: Spot
			var most := 0.0
			for i: int in range(first + 1, pool.size()):
				var spot: Spot = pool[i]
				if spot.cost > near.cost + 110:
					break
				var closest := INF
				for other: Spot in picked:
					closest = minf(closest, gap(spot.pos, other.pos).length())
				var worth := minf(closest, 380) - (spot.cost - near.cost) * 0.7
				if worth > most and closest > 90:
					most = worth
					next = spot
			if not next:
				break
			for other: Spot in picked:
				apart = minf(apart, gap(next.pos, other.pos).length())
			last = maxi(last, next.cost)
			picked.append(next)
		if picked.size() < players:
			continue
		var score := minf(apart, 380) - (last - near.cost) * 0.8 - absf((near.cost + last) * 0.5 - RACE * _scale) * 0.2
		if score > best - 90:
			score -= 45 * _sightlines(picked)
		if score > best:
			best = score
			chosen = picked
	if chosen.is_empty():
		return false
	var least := INF
	for i: int in chosen.size():
		for j: int in i:
			least = minf(least, gap(chosen[i].pos, chosen[j].pos).length())
	if least < APART * _scale:
		return false
	_shuffle(chosen)
	if players == 4:
		# Partners start nearer each other than to either rival.
		var friend := 1
		for i: int in [2, 3]:
			if gap(chosen[0].pos, chosen[i].pos).length() < gap(chosen[0].pos, chosen[friend].pos).length():
				friend = i
		var partner := chosen[friend]
		chosen[friend] = chosen[2]
		chosen[2] = partner
	for spot: Spot in chosen:
		starts.append(spot.pos)
		_taken.append(spot.pos)
	return true


func _sightlines(picked: Array[Spot]) -> int:
	var seen := 0
	for i: int in picked.size():
		for j: int in i:
			if ground.sweep(picked[i].pos - Vector2(0, 16), gap(picked[i].pos, picked[j].pos), Vector2(3, 3)).x > 1:
				seen += 1
	return seen


# Two crates, far apart and equally far from the prize, in caves where there are any.
func _place_crates() -> void:
	var one: Spot
	var two: Spot
	var best := -INF
	for i: int in _spots.size():
		await _rest(i)
		var a := _spots[i]
		if a.cost < 150 * _scale or not _clear_of(a.pos, 56):
			continue
		for j: int in i:
			var b := _spots[j]
			if b.cost < 150 * _scale or not _clear_of(b.pos, 56):
				continue
			var apart := gap(a.pos, b.pos)
			var score := minf(apart.length(), _size.x * 0.45) - absi(a.cost - b.cost) * 0.5 - (a.cost + b.cost) * 0.1 \
				+ (70 if a.indoors else 0) + (70 if b.indoors else 0) + _rng.randf_range(0, 60)
			if absf(apart.x) > _size.x * 0.25 and score > best:
				best = score
				one = a
				two = b
	if one:
		crates = [one.pos, two.pos]
		_taken.append_array(crates)


# Two more places for the prize to move to: somewhere high and somewhere deep, if possible.
func _place_prizes() -> void:
	for wanted: bool in [_rng.randi() & 1 == 1, false]:
		var chosen: Spot
		var best := -INF
		for spot: Spot in _spots:
			if not _clear_of(spot.pos, 64):
				continue
			var closest := INF
			for other: Vector2 in prizes:
				closest = minf(closest, gap(spot.pos, other).length())
			var score := minf(closest, 320) - spot.cost * 0.12 + (60 if spot.indoors == wanted else 0) + _rng.randf_range(0, 80)
			if closest > 170 * _scale and score > best:
				best = score
				chosen = spot
		if chosen:
			prizes.append(chosen.pos)
			_taken.append(chosen.pos)


# Six stops for an objective, each a real trip from the last. A map short of level ground gets
# a second visit to some of them.
func _plan_tour(heart: Flat) -> void:
	tour = [heart]
	var pool: Array[Flat] = []
	for flat: Flat in flats:
		if flat.wide >= 8 and flat != heart:
			pool.append(flat)
	for slab: Slab in slabs:
		var flat := Flat.new()
		flat.pos = slab.pos
		flat.wide = roundi(slab.width / CELL)
		flat.room = 40
		flat.row = -1
		pool.append(flat)
	while tour.size() < 6 and not pool.is_empty():
		var chosen: Flat
		var best := -INF
		for flat: Flat in pool:
			var trip := minf(gap(flat.pos, tour[-1].pos).length(), 420)
			var fresh := INF
			for other: Flat in tour:
				fresh = minf(fresh, gap(flat.pos, other.pos).length())
			var score := trip + minf(fresh, 260) * 1.2 + _rng.randf_range(0, 90)
			if score > best:
				best = score
				chosen = flat
		tour.append(chosen)
		pool.erase(chosen)
	var distinct := tour.size()
	if distinct >= 4:
		for i: int in 6 - distinct:
			tour.append(tour[1 + i])


func _place_reserves() -> void:
	for i: int in 2:
		var chosen: Spot
		var best := 0.0
		for spot: Spot in _spots:
			var closest := INF
			for other: Vector2 in _taken + reserves:
				closest = minf(closest, gap(spot.pos, other).length())
			if closest > best:
				best = closest
				chosen = spot
		reserves.append(chosen.pos if chosen else prizes[0])


# Five places near the middle, for when the edges close in.
func _place_shelter() -> void:
	var near := _spots.duplicate()
	near.sort_custom(func(a: Spot, b: Spot) -> bool: return absf(a.pos.x - _size.x * 0.5) < absf(b.pos.x - _size.x * 0.5))
	var found: Array[Vector2] = [prizes[0]]
	for spot: Spot in near:
		var closest := INF
		for other: Vector2 in found:
			closest = minf(closest, gap(spot.pos, other).length())
		if closest > 72 and found.size() < 5:
			found.append(spot.pos)
	if found.size() == 5:
		shelter = [found[0], found[2], found[4], found[1], found[3]]


## Add a few big moving parts of the kinds allowed. Nothing placed so far shifts for them.
func furnish(kinds: Array[Piece], count: int) -> void:
	var order := kinds.duplicate()
	_shuffle(order)
	# Few maps have a gap for a glass bridge, so take it when there is one. Doors fit almost
	# anywhere, so on a small map they wait until nothing else does.
	order.sort_custom(func(one: Piece, two: Piece) -> bool: return _turn_for(one) < _turn_for(two))
	for kind: Piece in order:
		if count <= 0:
			return
		var placed := false
		match kind:
			Piece.LIFT: placed = _place_lift()
			Piece.GLASS: placed = _place_bridge()
			Piece.PADS: placed = _place_pad()
			Piece.DOORS: placed = _place_doors()
			Piece.SPIKES: placed = _place_spikes()
		count -= int(placed)
	# Harden the rock each fixture stands on, so no shot can leave it hanging in the air.
	for point: Vector2 in pads + doors:
		_set_sill(point, 10)
	for point: Vector2 in spikes:
		_set_sill(point, 8)
	ground.changes.clear()


func _turn_for(kind: Piece) -> int:
	return 0 if kind == Piece.GLASS else 2 if kind == Piece.DOORS and _small else 1


func _set_sill(point: Vector2, wide: int) -> void:
	var cell := Vector2i(((point - ground.origin) / CELL).round())
	var sill := Rect2i(cell.x - wide / 2, cell.y, wide, 2)
	ground.temper(sill)
	paths.update(sill)


# The solid cells with every slab stamped in, a cell of margin round each.
func _filled() -> PackedByteArray:
	var cells := ground.cells.duplicate()
	for slab: Slab in slabs:
		var left := floori((slab.pos.x - slab.width * 0.5 - ground.origin.x) / CELL) - 1
		var top := floori((slab.pos.y - ground.origin.y) / CELL) - 1
		for row: int in range(top, top + 5):
			for column: int in range(left, left + roundi(slab.width / CELL) + 2):
				cells[posmod(row, ground.rows) * ground.columns + posmod(column, ground.columns)] = Ground.BEDROCK
	return cells


# A lift up the tallest clear drop, close enough to the rock to step off along the way.
func _place_lift() -> bool:
	var cells := _filled()
	var lane := roundi(LIFT_WIDTH / CELL) + 2
	var best := 0.0
	for left: int in range(0, ground.columns - lane, 2):
		# Never up through the glass bridge.
		if bridge and absf(bridge.pos.x - (left + lane * 0.5) * CELL) < (bridge.width + lane * CELL) * 0.5:
			continue
		var open := PackedInt32Array()
		var row := 5
		while row < ground.rows - 2:
			var line := row * ground.columns
			var clear := true
			for column: int in range(left, left + lane):
				if cells[line + column]:
					clear = false
					break
			if clear:
				open.append(row)
			if (not clear or row == ground.rows - 3) and not open.is_empty():
				var top := open[0] + (6 if open[0] > 5 else 3)
				var low := mini(open[-1] - 4, top + 46)
				var travel := low - top
				if travel >= 20 * _scale:
					var beside := 0
					for step: int in range(top, low):
						for reach: int in [1, 2, 3, 4]:
							var here := step * ground.columns
							if cells[here + posmod(left - reach, ground.columns)] or cells[here + (left + lane - 1 + reach) % ground.columns]:
								beside += 1
								break
					var score := travel + minf(beside, travel * 0.7) * 1.6 + _rng.randf_range(0, 6)
					if beside >= 8 and score > best:
						best = score
						var middle := ground.origin + Vector2(left + lane * 0.5, (top + low) * 0.5) * CELL
						lift = Vector3(middle.x, middle.y, travel * CELL * 0.5)
				open.clear()
			row += 1
	return best > 0


# One long pane over the deepest gap between two level ledges.
func _place_bridge() -> bool:
	var cells := _filled()
	var best := 0.0
	for a: Flat in flats:
		for b: Flat in flats:
			if a == b or absi(a.row - b.row) > 2:
				continue
			var from := (a.left + a.wide) % ground.columns
			var length := posmod(b.left - from, ground.columns)
			if length < 11 or length > 26 or from + length > ground.columns:
				continue
			var row := maxi(a.row, b.row)
			var clear := true
			var deep := 0
			for column: int in range(from, from + length):
				for step: int in range(row - HEADROOM, row + 1):
					clear = clear and not cells[posmod(step, ground.rows) * ground.columns + column]
				var drop := 1
				while drop < 24 and not cells[posmod(row + drop, ground.rows) * ground.columns + column]:
					drop += 1
				deep += drop
			var score := length + float(deep) / length + _rng.randf_range(0, 8)
			if clear and deep > length * 9 and score > best:
				best = score
				var middle := Vector2(from + length * 0.5, row) * CELL
				bridge = Slab.new(ground.origin + middle, length * CELL)
				bridge.depth = 14
	return best > 0


# A pad that throws a fighter somewhere worth going.
func _place_pad() -> bool:
	var best := 60.0
	for spot: Spot in _spots:
		if spot.indoors or not _clear_of(spot.pos, 52 if _small else 60):
			continue
		for throw: Vector2 in LOW_THROWS + THROWS if _small else THROWS:
			for way: float in [-1.0, 1.0]:
				var land := _flight(spot.pos, Vector2(throw.x * way, -throw.y))
				if not land.is_finite():
					continue
				var far := gap(spot.pos, Vector2(land.x, land.y))
				var score := -far.y + absf(far.x) * 0.6 + _rng.randf_range(0, 80)
				if far.length() < 170 or score < best:
					continue
				# It has to work from either edge of the pad too.
				var sure := true
				for side: float in [-24.0, 24.0]:
					var other := _flight(spot.pos + Vector2(side, 0), Vector2(throw.x * way, -throw.y))
					sure = sure and other.is_finite() and absf(other.y - land.y) < 40
				if sure:
					best = score
					pads = [spot.pos]
					throws = [Vector2(throw.x * way, throw.y)]
					# Like a fighter, it wraps up and down by the middle of the body.
					landings = [Vector3(wrapf(land.x, 0, _size.x), wrapf(land.y - 16, ground.origin.y, ground.origin.y + _size.y) + 16, land.z)]
	_taken.append_array(pads)
	return not pads.is_empty()


# Where a fighter thrown from here comes down and after how many seconds, or INF if it hits its head,
# leaves the sky or meets glass.
func _flight(feet: Vector2, speed: Vector2) -> Vector3:
	var middle := feet - Vector2(0, 17)
	var half := Vector2(7, 16)
	var ledges := slabs.duplicate()
	if bridge:
		ledges.append(bridge)
	for i: int in 60:
		# Two ticks of a fighter's own fall.
		var travel := Vector2(speed.x, minf(speed.y + 52.5, 920)) / 30.0
		var hit := ground.sweep(middle, travel, half)
		if travel.y > 0:
			for slab: Slab in ledges:
				var drop := slab.pos.y - middle.y - 16
				if drop >= 0 and drop <= travel.y and absf(gap(middle, slab.pos).x) < slab.width * 0.5:
					# Glass won't hold, so it's no place to aim for.
					return Vector3.INF if slab == bridge else Vector3(middle.x, slab.pos.y, i / 30.0)
		if hit.x <= 1:
			middle += travel * hit.x
			return Vector3(middle.x, middle.y + 16, i / 30.0) if hit.z < 0 else Vector3.INF
		middle += travel
		if middle.y < ground.origin.y + 20:
			return Vector3.INF
		speed.y = minf(speed.y + 70, 920)
	return Vector3.INF


# Two doors as many steps apart as the map allows, one of them out of sight if possible.
func _place_doors() -> bool:
	var first: Spot
	var most := 0.0
	for spot: Spot in _spots:
		var score := spot.cost + (150 if spot.indoors else 0) + _rng.randf_range(0, 120)
		if score > most and _clear_of(spot.pos, 52):
			most = score
			first = spot
	if not first:
		return false
	var way := paths.field(first.node, false)
	var other: Spot
	most = 300.0
	for spot: Spot in _spots:
		var score := way[spot.node] + _rng.randf_range(0, 80)
		if way[spot.node] < Paths.NONE and score > most and _clear_of(spot.pos, 52) and gap(first.pos, spot.pos).length() > _size.y * 0.4:
			most = score
			other = spot
	if not other:
		return false
	doors = [first.pos, other.pos]
	_taken.append_array(doors)
	return true


# A bed of spikes where the way through is narrow.
func _place_spikes() -> bool:
	var best := 0.0
	for flat: Flat in flats:
		if flat.wide < 13 or flat in tour:
			continue
		var beds := 2 if flat.wide >= 24 else 1
		for left: int in range(flat.left + 3, flat.left + flat.wide - 2 - beds * 8, 3):
			var middle := ground.corner(posmod(left + beds * 4, ground.columns), flat.row)
			var score := (40.0 if flat.indoors else 0.0) + beds * 12 + _rng.randf_range(0, 30)
			if score > best and _clear_of(middle, 40 + beds * 32):
				best = score
				spikes.clear()
				for bed: int in beds:
					spikes.append(Vector2(wrapf(middle.x + 64 * bed - 32 * (beds - 1), 0, _size.x), middle.y))
	_taken.append_array(spikes)
	return not spikes.is_empty()


func _shuffle(list: Array) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var held: Variant = list[i]
		list[i] = list[j]
		list[j] = held
