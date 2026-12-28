## Grows a canyon and decides where everything on it goes: starts, prizes, crates, a few slabs in
## the emptiest air, and at most one kind of toy. It can take its time, a bite each tick, so the
## far side of a map and the map after it can grow while people are fighting on this one.
extends RefCounted

const Canyon = preload("res://game/canyon.gd")
const Charge = preload("res://game/charge.gd")
const Ground = preload("res://game/ground.gd")
const Paths = preload("res://game/paths.gd")
const Tipped = preload("res://game/tipped.gd")

## The kinds of toy. A map never has more than one of them, on any of its sides, or there'd be too much to keep an eye on.
enum Piece { LIFT, GLASS, PADS, DOORS, SPIKES, STONE, CHARGES }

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
## How many maps have no toy at all, for a rest, as long as every kind is allowed.
const BARE := 1.0 / 6
## The kinds that few maps have room for, and the ones that few small maps do. They go first in the draw, or they'd hardly
## ever turn up.
const RARE: Array[Piece] = [Piece.GLASS]
const SMALL_RARE: Array[Piece] = [Piece.GLASS, Piece.PADS, Piece.SPIKES, Piece.STONE]
## How much longer one start's way to the middle can be than another's.
const EVEN := 110
## How many pixels nearer another start may be rather than under the lowest roof.
const STOOP := 200.0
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
	## How much a roof takes of the room somebody needs there, from 0 under the open sky to nearly 1.
	var stoop := 0.0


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
## The kinds of toy allowed here, and the one it got, or -1 for none.
var kinds: Array[Piece] = []
var toy := -1
## The toys themselves. The lift's middle, then how far it goes either way.
var lift := Vector3.ZERO
var bridge: Slab
var pads: Array[Vector2] = []
var throws: Array[Vector2] = []
## Where each pad's throw comes down, and after how many seconds.
var landings: Array[Vector3] = []
var doors: Array[Vector2] = []
var spikes: Array[Vector2] = []
var charges: Array[Charge] = []
## The middles of the round stones.
var stones: Array[Vector2] = []
var _spots: Array[Spot] = []
var _taken: Array[Vector2] = []
var _size: Vector2
## How this map's distances compare with a full sheet's.
var _scale := 1.0
## A map for two, where pads may throw low.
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
# The rock to tip onto its side, and which way: 1 for right, -1 for left.
var _upright: Ground
var _way := 0
# The ledges that go along when it's put on its head, as they'll hang there.
var _ledges: Array[Slab] = []
# The share of the places to stand that may be out of reach.
var _spare := 0.04
# How much shorter distances may be. A tipped side has to fit whatever rock it gets, so there every
# failed try loosens the rules and brings another slab. At 0 it makes do with anything.
var _tight := 1.0
# With this many cells of air above it, a place counts as under the open sky.
var _sky := 26
var _extra := 0
# Steps from everywhere to the nearest rock or slab.
var _space := PackedInt32Array()
# The steps in the biggest stretch of open air. The middle of a tipped side can be a sealed cave.
var _open := PackedByteArray()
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


## Grow the near side itself, tipped onto its side as it is now. It goes the other way if it has to.
func tip(rock: Ground, way: int, ledges: Array[Slab] = []) -> void:
	_ledges = ledges
	_upright = Ground.new(rock.origin, rock.columns, rock.rows)
	_upright.cells = rock.cells.duplicate()
	# A round stone isn't part of the rock, so it doesn't come along.
	var index := _upright.cells.find(Ground.STONE)
	while index >= 0:
		_upright.cells[index] = Ground.AIR
		index = _upright.cells.find(Ground.STONE, index)
	_upright.back = rock.back.duplicate()
	_upright.scars = rock.scars.duplicate()
	_upright.holes = rock.holes.duplicate()
	_way = way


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
		if _way:
			_spare = 0.05 + attempt * 0.04
			# On its head it's the same rock however often it tries.
			_tight = maxf(0, 1 - attempt * 0.15) if absi(_way) == 1 else 0.0
			_extra = attempt
		# A shape that keeps failing gives way to the next one, and its middle can be further from level.
		var retry := attempt / 6
		await _plan(_key + attempt * 1000003, (_kind + retry) % Canyon.SHAPES as Canyon.Shape, 2 + retry * 2 if retry < 2 else _cells.y)
		if fits:
			break
		_way = -_way
	await _furnish()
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
	if _way:
		var tipped := Tipped.new(key, ground, _twin, _upright, _way)
		canyon = tipped
		while tipped.grow():
			await _rest(BITE)
	else:
		canyon = Canyon.new(key, kind, ground, _twin)
	await _rest(BITE)
	await _level()
	_sky = mini(26, roundi(ground.rows * 0.32))
	for flat: Flat in flats:
		flat.indoors = flat.room < _sky
	var heart: Flat
	if not _way:
		heart = _heart(slack)
		if not heart:
			return
		_slide(heart.left + heart.wide / 2 - ground.columns / 2)
	paths = Paths.new(ground, [], [], 1.0, 1.0, true)
	for column: int in range(0, ground.columns, 16):
		paths.update(Rect2i(column, 0, mini(16, ground.columns - column), ground.rows))
		await _rest(330)
	await _measure()
	if _way:
		await _find_open()
		for slab: Slab in _ledges:
			await _put_up(slab)
		# If level rock was no good twice, something hung in the open will be.
		if _extra < 2:
			heart = _central(8 + _extra * 4 if absi(_way) == 1 else ground.columns)
		# None in the middle: tipped over the other way there may be some.
		if not heart and not _extra and absi(_way) == 1:
			return
		if not heart and slabs:
			heart = _on(slabs[0])
		elif not heart:
			heart = await _hang_heart()
	if absi(_way) < 2:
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
	if not await _place_starts(_players) and _tight > 0:
		return
	await _place_crates()
	if not _way:
		_place_prizes()
	await _rest(BITE)
	_plan_tour(heart)
	await _rest(BITE)
	_place_reserves()
	_place_shelter()
	if _tight <= 0:
		_make_do()
	fits = crates.size() == 2 and (_way or prizes.size() == 3) and tour.size() == 6 and shelter.size() == 5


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
			if canyon.core >= 0 and posmod(canyon.core - flat.left, ground.columns) < flat.wide:
				score += 1
			if score > most:
				most = score
				best = flat
		if best:
			break
	return best


# The level rock in the open nearest the middle of a tipped map, if there's any this near. That map
# can't slide, since its square has to stay where the turn leaves it.
func _central(most: int) -> Flat:
	var best: Flat
	var least := INF
	for flat: Flat in flats:
		var height := float(flat.row) / ground.rows
		var off := absi(_nearest_middle(flat) - ground.columns / 2)
		if flat.wide < 8 or off > most or height < 0.12 or height > 0.88 or not _open[_stand(flat)]:
			continue
		var cost := off + absf(height - 0.5) * 12 + (10 if flat.indoors else 0)
		if cost < least:
			least = cost
			best = flat
	if best:
		_cut_out(best)
	return best


# The step a fighter standing in the middle of a flat is on.
func _stand(flat: Flat) -> int:
	return paths.node_at(flat.pos - Vector2(0, 16))


# The column of a flat that's nearest the middle of the map, keeping off its ends.
func _nearest_middle(flat: Flat) -> int:
	return clampi(ground.columns / 2, flat.left + 4, flat.left + flat.wide - 4)


# Keep only the part of a flat around the middle of the map, and leave the rest as flats of their own.
func _cut_out(flat: Flat) -> void:
	var middle := _nearest_middle(flat)
	var end := flat.left + flat.wide
	var half := mini(8, mini(middle - flat.left, end - middle))
	for part: Vector2i in [Vector2i(flat.left, middle - half), Vector2i(middle + half, end)]:
		if part.y - part.x >= LEDGE:
			var rest := Flat.new()
			rest.left = part.x
			rest.wide = part.y - part.x
			rest.row = flat.row
			rest.room = flat.room
			rest.indoors = flat.indoors
			rest.pos = Vector2(ground.origin.x + wrapf((part.x + part.y) * 0.5, 0, ground.columns) * CELL, flat.pos.y)
			flats.append(rest)
	flat.left = middle - half
	flat.wide = half * 2
	flat.pos.x = ground.origin.x + middle * CELL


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


# Find how much empty air there is round everywhere.
func _measure() -> void:
	_space.resize(paths.tough.size())
	_space.fill(99)
	var edge := PackedInt32Array()
	for node: int in _space.size():
		if paths.tough[node]:
			edge.append(node)
	await _spread(edge)


# Find the biggest stretch of open air.
func _find_open() -> void:
	var tough := paths.tough
	var around := Paths.grid(paths.columns, paths.rows, 1)
	var seen := PackedByteArray()
	seen.resize(tough.size())
	var biggest := PackedInt32Array()
	for from: int in tough.size():
		if seen[from] or tough[from]:
			continue
		seen[from] = 1
		var found := PackedInt32Array([from])
		var i := 0
		while i < found.size():
			if i % 64 == 63:
				await _rest(32)
			for side: int in range(found[i] * 4, found[i] * 4 + 4):
				var next := around[side]
				if not seen[next] and not tough[next]:
					seen[next] = 1
					found.append(next)
			i += 1
		if found.size() > biggest.size():
			biggest = found
	_open.resize(tough.size())
	_open.fill(0)
	for node: int in biggest:
		_open[node] = 1


# A slab for the middle of a tipped map that has no level rock there. Best is somewhere roomy that
# takes one jump to get to, from below or across from a wall. Failing that, anywhere in the open.
func _hang_heart() -> Flat:
	var middle := paths.columns / 2
	var chosen := paths.rows / 2 * paths.columns + middle
	var best := -INF
	for row: int in range(paths.rows / 5, paths.rows * 5 / 6):
		await _rest(24)
		for column: int in range(6, paths.columns - 6):
			var node := row * paths.columns + column
			var score := minf(_space[node], 8) - absf(column - middle) - absf(row - paths.rows * 0.5) * 0.4
			if not _open[node] or score <= best:
				continue
			var up := paths.height[node]
			if _space[node] < 5 or up < 4:
				score -= 40
			elif up > 14 and not _by_wall(node):
				score -= 12
			if score > best:
				best = score
				chosen = node
	await _hang(chosen)
	return _on(slabs[-1])


func _by_wall(node: int) -> bool:
	for step: int in range(5, 11):
		if paths.tough[node - step] or paths.tough[node + step]:
			return true
	return false


# Whether it's one easy jump to here from some slab, and one back.
func _by_slab(here: Vector2) -> bool:
	for slab: Slab in slabs:
		var away := gap(slab.pos, here).abs()
		if away.x < 260 and away.y < 190:
			return true
	return false


# Thin slabs, one at a time, in the emptiest air a double jump can reach. A tipped side gets more
# where it's short of places to stand. If it's short of rock too, they lead on from each other.
func _hang_slabs() -> void:
	var usual := 3 if ground.columns > 110 else 2
	var room := 7
	while slabs.size() < usual or (_way and slabs.size() < 8 and _too_few()):
		var chosen := -1
		var best := 0.0
		for row: int in range(5, paths.rows - 3):
			await _rest(18)
			for node: int in range(row * paths.columns, (row + 1) * paths.columns):
				var up := paths.height[node]
				if _space[node] < room or up < room - 1 or (_way and not _open[node]):
					continue
				var here := paths.point(node)
				if up > 14 and not (_way and _by_slab(here)):
					continue
				# Never across the seam, where a platform would need two halves.
				if absf(here.x - _size.x * 0.5) > _size.x * 0.5 - 8.0 * _steps(_space[node]) - CELL:
					continue
				var score := minf(_space[node], 11) + _rng.randf_range(0, 1.5)
				for slab: Slab in slabs:
					var away := gap(slab.pos, here)
					if absf(away.y) < 64 and absf(away.x) < _size.x * 0.4:
						# Two in a row look like a dashed line. Make them a stair instead.
						score -= 4 - absf(away.y) * 0.05
				if score > best:
					best = score
					chosen = node
		if chosen >= 0:
			await _hang(chosen)
		elif _way and room > 5:
			room -= 1
		else:
			break


# Whether a tipped side has too few places well apart for all its starts and crates, or too few
# ledges for a tour. Every failed try asks for more.
func _too_few() -> bool:
	var ledges := slabs.size()
	var places: Array[Vector2] = []
	for slab: Slab in slabs:
		places.append(slab.pos)
	for flat: Flat in flats:
		if not _open[_stand(flat)]:
			continue
		ledges += int(flat.wide >= 8)
		for column: int in _along(flat):
			var place := ground.corner(posmod(flat.left + column, ground.columns), flat.row)
			if places.all(func(other: Vector2) -> bool: return gap(other, place).length() > 100):
				places.append(place)
	return ledges < 5 or places.size() < _players + 2 + _extra


# Hang a slab here, as wide as there's room for.
func _hang(node: int) -> void:
	var steps := _steps(_space[node])
	await _put_up(Slab.new((paths.point(node) + Vector2(0, 16)).snapped(Vector2(CELL, CELL)), 16.0 * steps))


func _put_up(slab: Slab) -> void:
	slabs.append(slab)
	paths.add(slab)
	var steps := roundi(slab.width / 16.0)
	var edge := PackedInt32Array()
	for step: int in range(-steps / 2, steps / 2 + 1):
		edge.append(paths.node_at(slab.pos + Vector2(step * 16, -16)))
	await _spread(edge)


# How many steps wide a slab with this much space round it is.
func _steps(space: int) -> int:
	return clampi(roundi(space * 0.9), 6, 9)


# A slab as level ground.
func _on(slab: Slab) -> Flat:
	var flat := Flat.new()
	flat.pos = slab.pos
	flat.wide = roundi(slab.width / CELL)
	flat.room = 40
	flat.row = -1
	return flat


# Work outward from an edge, wherever that's nearer than anything so far.
func _spread(edge: PackedInt32Array) -> void:
	for node: int in edge:
		_space[node] = 0
	var steps := 0
	while not edge.is_empty():
		steps += 1
		var further := PackedInt32Array()
		for node: int in edge:
			var column := node % paths.columns
			var line := node - column
			for beside: int in [line + (column - 1 if column else paths.columns - 1), line + (column + 1 if column < paths.columns - 1 else 0),
					posmod(node - paths.columns, _space.size()), posmod(node + paths.columns, _space.size())]:
				if _space[beside] > steps:
					_space[beside] = steps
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
# be is a trap. Marks the few places nobody can get to, so nothing's put there. A tipped side doesn't
# last long, and anyone can shoot their way out. So there a few traps will do, and a sealed cave is
# only a waste of room.
func _connected(way: PackedInt32Array, out: PackedInt32Array) -> bool:
	var stands := 0
	var sealed := 0
	var traps := 0
	for node: int in way.size():
		if paths.tough[node] or paths.height[node]:
			continue
		stands += 1
		if out[node] >= Paths.NONE:
			way[node] = Paths.NONE
			sealed += 1
		elif way[node] >= Paths.NONE:
			traps += 1
	if _way:
		return _tight <= 0 or (traps < stands * _spare and sealed < stands * _spare * 6)
	return not traps and sealed < stands * _spare


# Every place worth putting something, leaving out ledges a CPU can't find its way to. A few need
# a jump through the seam that only a person would think of.
func _gather(way: PackedInt32Array, middle: int) -> void:
	var known := PackedInt32Array([middle])
	var found: Array[Flat] = []
	for flat: Flat in flats:
		if await _finds(_stand(flat), known):
			found.append(flat)
	flats = found
	for flat: Flat in flats:
		for column: int in _along(flat):
			_add_spot(ground.corner(posmod(flat.left + column, ground.columns), flat.row), flat.indoors, way)
	for slab: Slab in slabs:
		for side: float in [-1, 1]:
			_add_spot(slab.pos + Vector2(side * (slab.width * 0.5 - 24), 0), false, way)


# The columns along a flat worth putting something on.
func _along(flat: Flat) -> Array[int]:
	if flat.wide >= 24:
		return [5, flat.wide / 2, flat.wide - 5]
	return [3, flat.wide - 3] if flat.wide >= 13 else [flat.wide / 2]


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
	if spot.cost >= Paths.NONE:
		return
	var room := 0
	while room < _sky and not ground.at(point - Vector2(0, (room + 0.5) * CELL)):
		room += 1
	spot.stoop = 1.0 - room / float(_sky)
	_spots.append(spot)


func _clear_of(point: Vector2, distance: float) -> bool:
	for other: Vector2 in _taken:
		if gap(point, other).length() < distance:
			return false
	return true


# Starts level with each other in the race to the prize, far apart, out of sight and rather not under a low roof. A tipped side
# has no prize to race for.
func _place_starts(players: int) -> bool:
	var race := 0.0 if _way else 1.0
	var nearest := 130 * _scale
	# The scores lie over the top of the map, so nobody starts up there.
	var top := _origin.y
	var clear := top + _size.y * 0.08 + 32
	var pool := _spots.filter(func(spot: Spot) -> bool: return (_way or (spot.cost >= nearest and spot.cost <= 900)) and (spot.pos.y > clear or spot.pos.y <= top))
	pool.sort_custom(func(a: Spot, b: Spot) -> bool: return a.cost < b.cost)
	var chosen: Array[Spot] = []
	var best := -INF
	for first: int in pool.size():
		await _rest(130 if _way else 70)
		var near: Spot = pool[first]
		var picked: Array[Spot] = [near]
		var apart := INF
		var last := near.cost
		while picked.size() < players:
			var next: Spot
			var most := -INF
			for i: int in range(first + 1, pool.size()):
				var spot: Spot = pool[i]
				if spot.cost > near.cost + EVEN and not _way:
					break
				var closest := INF
				for other: Spot in picked:
					closest = minf(closest, gap(spot.pos, other.pos).length())
				var worth := minf(closest, 380) - (spot.cost - near.cost) * 0.7 * race - STOOP * spot.stoop
				if worth > most and closest > (90 * minf(1, _tight * 2) if _way else 90.0):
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
		var score := minf(apart, 380) - (last - near.cost) * 0.8 * race - absf((near.cost + last) * 0.5 - RACE * _scale) * 0.2 * race
		for spot: Spot in picked:
			score -= STOOP * spot.stoop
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
	if least < APART * _scale * (0.7 * _tight if _way else 1.0):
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
	var nearest := (50 * _tight if _way else 150.0) * _scale
	var spread := _size.x * (0.15 * _tight if _way else 0.25)
	var clear := 56 * minf(1, _tight * 2) if _way else 56.0
	var one: Spot
	var two: Spot
	var best := -INF
	for i: int in _spots.size():
		await _rest(i)
		var a := _spots[i]
		if a.cost < nearest or not _clear_of(a.pos, clear):
			continue
		for j: int in i:
			var b := _spots[j]
			if b.cost < nearest or not _clear_of(b.pos, clear):
				continue
			var apart := gap(a.pos, b.pos)
			var score := minf(apart.length(), _size.x * 0.45) - absi(a.cost - b.cost) * 0.5 - (a.cost + b.cost) * 0.1 \
				+ (70 if a.indoors else 0) + (70 if b.indoors else 0) + _rng.randf_range(0, 60)
			if _way:
				score -= 150 * (int(_split(a.pos)) + int(_split(b.pos)))
			if absf(apart.x) > spread and score > best:
				best = score
				one = a
				two = b
	if one:
		crates = [one.pos, two.pos]
		_taken.append_array(crates)


# Whether whatever stands here shows partly at the top of the screen and partly at the bottom. A
# canyon grown level seldom has a ledge there.
func _split(point: Vector2) -> bool:
	return point.y > _origin.y and point.y < _origin.y + 40


# Two more places for the prize to move to: somewhere high and somewhere deep, if possible, with room for a piñata.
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
			if ground.reach_y(Rect2(spot.pos - Vector2(18, 2), Vector2(36, 1)), -120) > -120:
				score -= 1000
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
		if slab.pos != heart.pos:
			pool.append(_on(slab))
	while tour.size() < 6 and not pool.is_empty():
		var chosen: Flat
		var best := -INF
		for flat: Flat in pool:
			var trip := minf(gap(flat.pos, tour[-1].pos).length(), 420)
			var fresh := INF
			for other: Flat in tour:
				fresh = minf(fresh, gap(flat.pos, other.pos).length())
			var score := trip + minf(fresh, 260) * 1.2 + _rng.randf_range(0, 90)
			if _way and _split(flat.pos):
				score -= 200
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
		if closest > 72 * _tight and found.size() < 5:
			found.append(spot.pos)
	if found.size() == 5:
		shelter = [found[0], found[2], found[4], found[1], found[3]]


# However little there is to stand on, find somewhere for everything, even if it has to share.
func _make_do() -> void:
	var places: Array[Vector2] = [prizes[0]]
	for spot: Spot in _spots:
		places.append(spot.pos)
	for i: int in 6:
		var place := places[i % places.size()]
		if starts.size() < _players:
			starts.append(place)
		if crates.size() < 2:
			crates.append(place)
		if shelter.size() < 5:
			shelter.append(place)
		if tour.size() < 6:
			tour.append(tour[i % tour.size()])


# Give the map its toy. Nothing placed so far shifts for it.
func _furnish() -> void:
	var state := _rng.state
	for kind: Piece in _draw_lots():
		await _rest(BITE)
		# The ones that didn't fit don't change where this one goes.
		_rng.state = state
		if await _place(kind):
			toy = kind
			break
	# Harden the rock each fixture stands on, so no shot can leave it hanging in the air.
	for point: Vector2 in pads + doors:
		_set_sill(point, 10)
	for point: Vector2 in spikes:
		_set_sill(point, 8)
	ground.changes.clear()


# The kinds to try, in order, until one fits. They're drawn apart from everything else. A kind that isn't allowed is still
# in the draw, so turning one off never swaps the toy of a map that had another.
func _draw_lots() -> Array[Piece]:
	var dice := RandomNumberGenerator.new()
	dice.seed = _key ^ 0x70F1
	# The fewer kinds are allowed, the fewer maps go without. A single one is there wherever it fits.
	if dice.randf() < BARE * (kinds.size() - 1) / (Piece.size() - 1):
		return []
	var turns: Dictionary[Piece, float] = {}
	for kind: Piece in Piece.values():
		turns[kind] = dice.randf() + float(kind not in (SMALL_RARE if _small else RARE))
	var order: Array[Piece] = kinds.duplicate()
	order.sort_custom(func(one: Piece, two: Piece) -> bool: return turns[one] < turns[two])
	return order


func _place(kind: Piece) -> bool:
	match kind:
		Piece.LIFT: return _place_lift()
		Piece.GLASS: return _place_bridge()
		Piece.PADS: return await _place_pad()
		Piece.DOORS: return _place_doors()
		Piece.SPIKES: return _place_spikes()
		Piece.STONE: return await _place_stone()
		Piece.CHARGES: return await _place_charges()
	return false


# A great round stone on a ledge, as close to the middle as there's room for one.
func _place_stone() -> bool:
	if _way:
		return false
	var dice := RandomNumberGenerator.new()
	dice.seed = _key ^ 0x51DE
	var cells := _filled()
	var across := Ground.STONE_ROWS.max() as int
	var tall := Ground.STONE_ROWS.size()
	# How far its middle stays from everything people have to get at. Nobody starts right beside it.
	var half := across * CELL * 0.5
	var busy: Dictionary[Vector2, float] = {}
	for flat: Flat in tour:
		busy[flat.pos] = half + 24
	for point: Vector2 in prizes + shelter + crates + reserves:
		busy[point] = half + 32
	for point: Vector2 in starts:
		busy[point] = half + 52
	# The best place on each ledge, and how good it is.
	var places: Array[Vector3] = []
	for flat: Flat in flats:
		# Whoever comes past has to get over it.
		if flat.wide < across + 2 or flat.room < tall + HEADROOM:
			continue
		await _rest(BITE / 2)
		var best := Vector3(0, 0, -INF)
		for left: int in range(flat.left + 1, flat.left + flat.wide - across):
			var middle := ground.corner(posmod(left + across / 2, ground.columns), flat.row) + Vector2(CELL * 0.5, -tall * CELL * 0.5)
			if busy.keys().any(func(point: Vector2) -> bool: return gap(point, middle).length() < busy[point]) \
					or not _all_air(cells, Rect2i(left - 1, flat.row - tall - 1, across + 2, tall + 1)):
				continue
			# Near an end it's one push away from going over.
			var brink := mini(left - flat.left, flat.left + flat.wide - across - left)
			var score := dice.randf_range(0, 40) - gap(prizes[0], middle).length() * 0.12 - brink
			if score > best.z:
				best = Vector3(middle.x, middle.y, score)
		if is_finite(best.z):
			places.append(best)
	places.sort_custom(func(one: Vector3, two: Vector3) -> bool: return one.z > two.z)
	for place: Vector3 in places.slice(0, 4):
		# The ways to the middle and back lead over it, and that mustn't cost anyone the race to the prize or cut anything
		# off.
		var middle := Vector2(place.x, place.y)
		var there := ground.stone(middle)
		for index: int in there:
			ground.cells[index] = Ground.STONE
		paths.update(ground.around(there))
		var way: PackedInt32Array = await _ways_past()
		for index: int in there:
			ground.cells[index] = Ground.AIR
		if way:
			reach = way
			stones = [middle]
			return true
		paths.update(ground.around(there))
	return false


# What it costs to get to the middle from everywhere, or nothing if that isn't about as much for everyone any more, or if
# there's a place that can't be got to from the middle and back.
func _ways_past() -> PackedInt32Array:
	var middle := paths.node_at(prizes[0] - Vector2(0, 16))
	var way: PackedInt32Array = await _field(middle)
	var races := starts.map(func(point: Vector2) -> int: return way[paths.node_at(point - Vector2(0, 16))])
	if races.max() - races.min() > EVEN:
		return PackedInt32Array()
	var places := starts + reserves + crates + prizes + shelter
	for flat: Flat in tour:
		places.append(flat.pos)
	for point: Vector2 in places:
		var node := paths.node_at(point - Vector2(0, 16))
		# In one go: a CPU looks for the whole way there too.
		if way[node] >= Paths.NONE or not await _finds(node, [middle]):
			return PackedInt32Array()
	return way


func _all_air(cells: PackedByteArray, area: Rect2i) -> bool:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			if cells[posmod(row, ground.rows) * ground.columns + posmod(column, ground.columns)]:
				return false
	return true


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


# One long pane over the deepest gap between two level ledges, never over a chimney or between two walls people climb.
func _place_bridge() -> bool:
	var cells := _filled()
	var best := 0.0
	for a: Flat in flats:
		for b: Flat in flats:
			if a == b or absi(a.row - b.row) > 2:
				continue
			var from := (a.left + a.wide) % ground.columns
			var length := posmod(b.left - from, ground.columns)
			if length <= Canyon.SHAFT or length > 26 or from + length > ground.columns:
				continue
			var row := maxi(a.row, b.row)
			var clear := not (_sheer(cells, from - 2, row) and _sheer(cells, from + length + 1, row))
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


# Whether there's nothing but rock under a ledge for as far as somebody can jump up.
func _sheer(cells: PackedByteArray, column: int, row: int) -> bool:
	for step: int in range(row + 1, row + 13):
		if not cells[posmod(step, ground.rows) * ground.columns + posmod(column, ground.columns)]:
			return false
	return true


# A pad that throws a fighter somewhere worth going.
func _place_pad() -> bool:
	var best := 60.0
	for spot: Spot in _spots:
		if spot.indoors or not _clear_of(spot.pos, 52 if _small else 60):
			continue
		await _rest(100)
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
	return not pads.is_empty()


# Where a fighter thrown from here comes down and after how many seconds, or INF if it hits its head
# or leaves the sky.
func _flight(feet: Vector2, speed: Vector2) -> Vector3:
	var middle := feet - Vector2(0, 17)
	var half := Vector2(7, 16)
	for i: int in 60:
		# Two ticks of a fighter's own fall.
		var travel := Vector2(speed.x, minf(speed.y + 52.5, 920)) / 30.0
		var hit := ground.sweep(middle, travel, half)
		if travel.y > 0:
			for slab: Slab in slabs:
				var drop := slab.pos.y - middle.y - 16
				if drop >= 0 and drop <= travel.y and absf(gap(middle, slab.pos).x) < slab.width * 0.5:
					return Vector3(middle.x, slab.pos.y, i / 30.0)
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
	return not spikes.is_empty()


# A few charges on walls and under roofs that can be shot away, where people come past.
func _place_charges() -> bool:
	var dice := RandomNumberGenerator.new()
	dice.seed = _key ^ 0xB1A57
	var cells := _filled()
	var found: Array[Charge] = []
	var scores: Dictionary[Charge, float] = {}
	for row: int in range(ground.rows / 8, ground.rows - 4):
		await _rest(60)
		# Every other cell is close enough.
		for column: int in range(row % 2, ground.columns, 2):
			if not cells[row * ground.columns + column]:
				continue
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				if cells[(row + way.y) * ground.columns + posmod(column + way.x, ground.columns)]:
					continue
				if not _has_face(cells, Vector2i(column, row), way) or not _passed_by(column, row):
					continue
				var charge := Charge.new(ground, column, row, way)
				if _in_the_way(charge.pos):
					continue
				found.append(charge)
				scores[charge] = dice.randf_range(0, 30) + (10 if way.y == 0 else 0)
	found.sort_custom(func(one: Charge, two: Charge) -> bool: return scores[one] > scores[two])
	for charge: Charge in found:
		if charges.size() == (2 if _small else 3):
			break
		if charges.all(func(other: Charge) -> bool: return gap(charge.pos, other.pos).length() > APART * _scale):
			charges.append(charge)
	return not charges.is_empty()


# Whether there's a place to stand right there or not far below. Small maps have less room to choose from.
func _passed_by(column: int, row: int) -> bool:
	var below := 16 if _small else 12
	for flat: Flat in flats:
		if posmod(flat.row - row, ground.rows) <= below and posmod(column - flat.left + 3, ground.columns) <= flat.wide + 6:
			return true
	return false


# Whether the rock has a level enough face there, with some soft rock behind it and some air in front.
func _has_face(cells: PackedByteArray, at: Vector2i, way: Vector2i) -> bool:
	var along := Vector2i(way.y, way.x)
	for across: int in range(-2, 3):
		var slack := absi(across) / 2
		for out: int in range(-2 if _small else -3, 6):
			if out > -slack and out < 1 + slack:
				continue
			var spot := at + along * across + way * out
			var index := posmod(spot.y, ground.rows) * ground.columns + posmod(spot.x, ground.columns)
			if out > 0 and cells[index] or out <= 0 and ground.cells[index] not in [Ground.DIRT, Ground.ROCK]:
				return false
	return true


# Nobody should start a map inside a blast, and nothing should hide a charge.
func _in_the_way(point: Vector2) -> bool:
	for start: Vector2 in starts:
		if gap(point, start - Vector2(0, 16)).length() < (92 if _small else 120):
			return true
	var room := 42 if _small else 56
	for flat: Flat in tour:
		if gap(point, flat.pos).length() < room:
			return true
	return not _clear_of(point, room)


func _shuffle(list: Array) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var held: Variant = list[i]
		list[i] = list[j]
		list[j] = held
