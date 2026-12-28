## Where a fighter can go and the cheapest way there, on a grid of 16 px steps.
## The map maker uses it to check a map and place fair starts. CPUs follow it, digging included.
extends RefCounted

const Ground = preload("res://game/ground.gd")

const STEP := 16
const NONE := 1 << 20

## Costs are in tenths of a step of running.
const SIDE := 10
const FALL := 7
const RISE := 13
const WARP := 40
## What a second in the air costs: as much as a second of running. Lining up the jump and getting
## going again after landing take a while too.
const FLIGHT := 202
const BOARDING := 0.3
## Starting the climb again on a wall, once a jump has given out.
const SCRAMBLE := 70
## How far one double jump goes at normal gravity, in tenths of a step. Height eats into width.
const HIGHEST := 155
const FARTHEST := 230

## What each material adds to a step into it. Bedrock can't be entered at all.
const DIG: Array[int] = [0, 60, 130, NONE, NONE]
const FOOT := 1
const WALL := 2
## How many steps all the CPUs' searches together settle in a tick, so a crowd of them can't hold up
## a frame. Counting steps, not time, keeps a match the same on every machine.
const ALLOWANCE := 160
# In ticks: how long an answer outlives a change to the rock, and how long to carry on with a
# search nobody has asked about since.
const _STALE := 30
const _FORGET := 15
const _KEEP := 16
# More than any single step can cost.
const _BUCKETS := 512

var columns: int
var rows: int
## What it costs to break into each step: 0 where a fighter already fits.
var tough := PackedInt32Array()
## Steps down to the nearest footing.
var height := PackedInt32Array()
## What there is to jump from at each step: footing, a wall, both or neither.
var holds := PackedByteArray()
## The step in front of each door and each launch pad, and which one it is.
var doors := {}
var pads := {}
## How many columns on either side are behind a rope.
var shut := 0
var down := 1
var gravity := 1.0
var _ground: Ground
# The steps where a platform holds a fighter up.
var _footing := PackedByteArray()
# Where doors and pads lead from a step, and which ones lead to it: the other step and the cost,
# one pair after another.
var _exits := {}
var _entries := {}
var _searches: Array[Search] = []
var _left := ALLOWANCE
var _clock := 0
# Every step's four neighbours, for each size of map and way of falling.
static var _grids := {}


## Platforms are anything with pos, width and depth. They hold a fighter up but never block one.
## With later set, the rock stays unread until somebody calls update() on every part of it.
func _init(ground: Ground, platforms: Array = [], doorways: Array[Vector2] = [], way_down := 1.0, pull := 1.0, later := false) -> void:
	_ground = ground
	down = int(way_down)
	gravity = pull
	columns = ground.columns / 2
	rows = ground.rows / 2
	tough.resize(columns * rows)
	height.resize(columns * rows)
	height.fill(99)
	holds.resize(columns * rows)
	_footing.resize(columns * rows)
	for panel: Variant in platforms:
		_lay(panel)
	if not later:
		_rescan(0, columns - 1, 0, rows - 1)
	open_doors(doorways)


## A pair of doors that lead to each other, if there is one.
func open_doors(doorways: Array[Vector2]) -> void:
	if doorways.size() != 2:
		return
	var one := node_at(doorways[0] - Vector2(0, STEP * down))
	var two := node_at(doorways[1] - Vector2(0, STEP * down))
	doors = {one: 0, two: 1}
	_link(one, two, WARP)
	_link(two, one, WARP)


## Something new to stand on.
func add(platform: Variant) -> void:
	var row := _lay(platform)
	var from := floori((platform.pos.x - platform.width * 0.5 - _ground.origin.x) / STEP) - 1
	_rescan(from, from + ceili(platform.width / STEP) + 2, row, row)


## A launch pad, where its throw comes down, and after how many seconds.
func add_pad(pad: Vector2, landing: Vector2, seconds: float) -> void:
	var from := node_at(pad - Vector2(0, STEP * down))
	var to := node_at(landing - Vector2(0, STEP * down))
	pads[from] = pads.size()
	if not tough[from] and not tough[to]:
		_link(from, to, mini(roundi((seconds + BOARDING) * FLIGHT), _BUCKETS - 1))


func _link(from: int, to: int, price: int) -> void:
	var out: PackedInt32Array = _exits.get(from, PackedInt32Array())
	out.append_array(PackedInt32Array([to, price]))
	_exits[from] = out
	var back: PackedInt32Array = _entries.get(to, PackedInt32Array())
	back.append_array(PackedInt32Array([from, price]))
	_entries[to] = back


## The rock changed inside this area, in cells.
func update(area: Rect2i) -> void:
	_rescan(floori(area.position.x / 2.0), floori((area.end.x - 1) / 2.0), floori((area.position.y - 1) / 2.0), floori(area.end.y / 2.0))
	for search: Search in _searches:
		search.expires = mini(search.expires, _clock + _STALE)


# Mark where a platform holds a fighter up, and return the row they'd be on.
func _lay(panel: Variant) -> int:
	var feet: float = panel.pos.y if down > 0 else panel.pos.y + panel.depth
	var row := posmod(floori((feet - _ground.origin.y - 24.0) / STEP) if down > 0 else ceili((feet - _ground.origin.y + 8.0) / STEP), rows)
	var half := _ground.columns * 4.0
	for column: int in columns:
		if absf(wrapf(_ground.origin.x + (column + 0.5) * STEP - panel.pos.x, -half, half)) <= panel.width * 0.5 + 4:
			_footing[row * columns + column] = 1
	return row


func _rescan(left: int, right: int, top: int, bottom: int) -> void:
	for column: int in range(left, right + 1):
		_scan(posmod(column, columns), top, bottom)
	for column: int in range(left - 1, right + 2):
		_grade(posmod(column, columns), top - 1, bottom + 1)


## The ropes have come in this far from both sides. Nobody gets past them any more, nor round the outside.
func close(reach: float) -> void:
	var before := shut
	shut = clampi(ceili(reach / STEP), shut, columns / 2 - 1)
	if shut == before:
		return
	_rescan(before, shut - 1, 0, rows - 1)
	_rescan(columns - shut, columns - before - 1, 0, rows - 1)
	if not before:
		# Any of these might lead round the outside.
		_searches.clear()
	for search: Search in _searches:
		search.expires = mini(search.expires, _clock + _STALE)


## The nearest spot that isn't behind a rope.
func inside(spot: Vector2) -> Vector2:
	if shut:
		var least := (shut + 0.5) * STEP
		spot.x = _ground.origin.x + clampf(fposmod(spot.x - _ground.origin.x, columns * STEP), least, columns * STEP - least)
	return spot


func _is_shut(column: int) -> bool:
	return mini(column, columns - 1 - column) < shut


func point(node: int) -> Vector2:
	return _ground.origin + Vector2(node % columns + 0.5, node / columns + 0.5) * STEP


## How many steps apart two are, whichever way round is shorter.
func apart(one: int, two: int) -> int:
	var across := absi(one % columns - two % columns)
	var deep := absi(one / columns - two / columns)
	return maxi(across if shut else mini(across, columns - across), mini(deep, rows - deep))


## How many steps higher the second one is, by the shorter way round.
func rise(from: int, to: int) -> int:
	return wrapi((from / columns - to / columns) * down, -rows / 2, rows - rows / 2)


## The step a fighter's middle is on. Beside a wall or on a half step, that's the nearest open one.
func node_at(middle: Vector2) -> int:
	var at := (inside(middle) - _ground.origin - Vector2(0, 4 * down)) / STEP
	var column := floori(at.x)
	var row := floori(at.y)
	var aside := -1 if at.x - column < 0.5 else 1
	for shift: Vector2i in [Vector2i.ZERO, Vector2i(aside, 0), Vector2i(0, -down), Vector2i(aside, -down), Vector2i(-aside, 0), Vector2i(0, down)]:
		var node := posmod(row + shift.y, rows) * columns + posmod(column + shift.x, columns)
		if not tough[node]:
			return node
	return posmod(row, rows) * columns + posmod(column, columns)


## The steps from here to the nearest one that's open and has a known cost, through as little rock
## as possible. If this step is in bedrock, it starts from the nearest one that isn't. In a pit it
## starts from somewhere there's a foothold, since the open air above would be no help.
func way_out(from: int, known: PackedInt32Array) -> PackedInt32Array:
	var line := PackedInt32Array()
	var came := {from: from}
	var open: Array[int] = [from]
	while not open.is_empty():
		var node: int = open.pop_front()
		if not tough[node] and known[node] < NONE:
			line.append(node)
			while came[node] != node:
				node = came[node]
				line.append(node)
			line.reverse()
			return line
		var stuck := tough[node] >= NONE
		var column := node % columns
		var start := node - column
		for next: int in [start + posmod(column - 1, columns), start + posmod(column + 1, columns),
				posmod(node - columns, tough.size()), posmod(node + columns, tough.size())]:
			if came.has(next) or (tough[next] >= NONE and not stuck):
				continue
			if not tough[node] and (not holds[node] if tough[next] else known[next] < NONE):
				continue
			came[next] = next if stuck else node
			# Open steps are free, so they go first.
			if tough[next]:
				open.push_back(next)
			else:
				open.push_front(next)
	line.append(from)
	return line


## The cost of reaching the goal from every step, NONE where there's no way. Turned round, it's
## the cost of reaching every step from the goal.
func field(goal: int, dig := false, outward := false) -> PackedInt32Array:
	var search := Search.new(self, goal, dig, outward)
	search.advance(NONE)
	return search.cost


## The way to a goal for someone on a step, shared by everyone heading there. With some slack, a
## search for a step close to the goal will do. Until the search gets as far as them, this gives
## the best older answer instead, or null without one. Needs work() every tick.
func ask(from: int, goal: int, dig := false, slack := 0) -> Search:
	var chosen: Search
	var spare: Search
	var least := apart(from, goal) / 2 if slack else 0
	for search: Search in _searches:
		if search.dig != dig:
			continue
		var off := apart(search.goal, goal)
		var known := search.knows(from)
		# Always see a search through, or enough holes in a row would leave everyone without.
		if off <= slack and (search.expires > _clock or search.wanted >= 0):
			if known:
				search.asked = _clock
				return search
			chosen = search
		elif known and off <= least:
			spare = search
			least = off
	if not chosen:
		chosen = Search.new(self, goal, dig)
		_searches.append(chosen)
	chosen.asked = _clock
	if _search(chosen, from):
		return chosen
	chosen.wanted = from
	if spare:
		spare.asked = _clock
	return spare


## Once a tick: carry on with every search somebody's waiting for, then start a new allowance.
func work() -> void:
	for search: Search in _searches:
		if search.wanted >= 0 and (search.asked < _clock - _FORGET or _search(search, search.wanted)):
			search.wanted = -1
	while _searches.size() > _KEEP:
		_searches.erase(_searches.reduce(func(one: Search, two: Search) -> Search: return two if two.asked < one.asked else one))
	_left = ALLOWANCE
	_clock += 1


# Carry on until the search gets to a step or the allowance runs out. Returns whether it got there.
func _search(search: Search, node: int) -> bool:
	while _left > 0 and not search.knows(node):
		var bite := mini(_left, 32)
		search.advance(bite)
		_left -= bite
	return search.knows(node)


# Which of these steps in a column a fighter fits in, and how far each is above its footing.
func _scan(column: int, top: int, bottom: int) -> void:
	var cells := _ground.cells
	var across := _ground.columns
	var deep := _ground.rows
	var before := 0
	var closed := _is_shut(column)
	# A fighter on a step reaches half a step past it at each end.
	for row: int in range(top - 1, bottom + 1):
		var one := posmod(row * 2 + 1, deep) * across + column * 2
		var two := posmod(row * 2 + 2, deep) * across + column * 2
		var hardest := maxi(maxi(cells[one], cells[one + 1]), maxi(cells[two], cells[two + 1]))
		if row >= top:
			tough[posmod(row, rows) * columns + column] = NONE if closed else DIG[maxi(before, hardest)]
		before = hardest
	# Work up from the lowest, and on past the highest for as long as it makes a difference.
	var row := bottom if down > 0 else top
	var node := posmod(row + down, rows) * columns + column
	var above := -1 if tough[node] else height[node]
	var left := bottom - top + 1
	while true:
		node = posmod(row, rows) * columns + column
		above = 0 if tough[node] or _footing[node] else mini(99, above + 1)
		if left <= 0 and height[node] == above:
			return
		height[node] = above
		if tough[node]:
			above = -1
		row -= down
		left -= 1


# What there is to jump from at each step. Rock counts, since a way through it leaves a tunnel.
func _grade(column: int, top: int, bottom: int) -> void:
	var left := posmod(column - 1, columns)
	var right := posmod(column + 1, columns)
	# There's no clinging to a rope.
	if _is_shut(left):
		left = column
	if _is_shut(right):
		right = column
	for row: int in range(maxi(top, bottom - rows + 1), bottom + 1):
		var line := posmod(row, rows) * columns
		var node := line + column
		if tough[node]:
			holds[node] = FOOT | WALL
		else:
			holds[node] = (0 if height[node] else FOOT) | (WALL if tough[line + left] or tough[line + right] else 0)


## Left, right, the step a fighter falls from and the one it rises from, for every step in turn.
static func grid(across: int, deep: int, fell: int) -> PackedInt32Array:
	var key := Vector3i(across, deep, fell)
	if key not in _grids:
		var around := PackedInt32Array()
		for node: int in across * deep:
			var column := node % across
			var line := node - column
			around.append(line + posmod(column - 1, across))
			around.append(line + posmod(column + 1, across))
			around.append(posmod(line / across + fell, deep) * across + column)
			around.append(posmod(line / across - fell, deep) * across + column)
		_grids[key] = around
	return _grids[key]


## Works outward from a goal, a few steps at a time if need be. One jump only goes so high and so
## far, so a way across a chasm has to come down somewhere.
class Search:
	var cost := PackedInt32Array()
	## The next step along the way, from every step that has one.
	var way := PackedInt32Array()
	var goal: int
	var dig: bool
	## When it was last asked about, when it stops being true, and a step somebody's waiting on.
	var asked := 0
	var expires := 1 << 62
	var wanted := -1
	# What the jump through each step has left to do.
	var _up := PackedInt32Array()
	var _over := PackedInt32Array()
	# Steps to settle by what they cost, and the ones at the cost we're up to.
	var _queue: Array[PackedInt32Array] = []
	var _open := PackedInt32Array()
	var _left := 0
	var _due := 0
	var _waiting := 1
	# These are the map's own arrays. Holding on to the map itself would keep both alive for ever.
	var _tough: PackedInt32Array
	var _holds: PackedByteArray
	var _around: PackedInt32Array
	var _links: Dictionary
	var _highest: int
	var _farthest: int
	var _hardest: int

	func _init(paths: RefCounted, target: int, digs: bool, outward := false) -> void:
		goal = target
		dig = digs
		_tough = paths.tough
		_holds = paths.holds
		_around = paths.grid(paths.columns, paths.rows, paths.down if outward else -paths.down)
		_links = paths._exits if outward else paths._entries
		_highest = roundi(HIGHEST / paths.gravity)
		_farthest = roundi(FARTHEST / paths.gravity)
		_hardest = NONE - 1 if digs else 0
		cost.resize(_tough.size())
		cost.fill(NONE)
		way.resize(cost.size())
		_up.resize(cost.size())
		_over.resize(cost.size())
		cost[goal] = 0
		way[goal] = goal
		_queue.resize(_BUCKETS)
		_queue[0].append(goal)

	## Whether the way from this step is settled, even if that's no way at all.
	func knows(node: int) -> bool:
		return cost[node] <= _due

	## Settle up to this many steps. Returns whether the search is complete.
	func advance(limit: int) -> bool:
		# This runs thousands of times a second. Locals are far quicker than members or calls.
		var tough := _tough
		var holds := _holds
		var around := _around
		var hardest := _hardest
		while _waiting:
			if not _left:
				# No step is free, so nothing more can turn up at the cost we're up to.
				_open = _queue[_due % _BUCKETS]
				_left = _open.size()
				if not _left:
					_due += 1
					continue
				_queue[_due % _BUCKETS] = PackedInt32Array()
			if limit <= 0:
				return false
			_left -= 1
			_waiting -= 1
			var node := _open[_left]
			if cost[node] != _due:
				continue
			limit -= 1
			var enter := _due + tough[node]
			var up := _up[node]
			var over := _over[node]
			for side: int in 4:
				var next := around[node * 4 + side]
				var total := enter + (SIDE if side < 2 else FALL if side == 2 else RISE)
				if total >= cost[next] or tough[next] > hardest:
					continue
				var climb := up if side < 2 else maxi(0, up - 10) if side == 2 else up + 10
				var cross := over + 10 if side < 2 else maxi(0, over - 3) if side == 2 else over
				if climb > _highest or cross + climb * 0.45 > _farthest:
					total += SCRAMBLE
					if not holds[next] & WALL or total >= cost[next]:
						continue
					climb = 0
					cross = 0
				elif holds[next] & FOOT:
					climb = 0
					cross = 0
				_offer(next, node, total, climb, cross)
			if _links.has(node):
				var links: PackedInt32Array = _links[node]
				for i: int in range(0, links.size(), 2):
					var next := links[i]
					var total := enter + links[i + 1]
					if total < cost[next] and tough[next] <= hardest:
						_offer(next, node, total, 0, 0)
		_due = NONE
		return true

	func _offer(node: int, onto: int, total: int, up: int, over: int) -> void:
		cost[node] = total
		way[node] = onto
		_up[node] = up
		_over[node] = over
		_queue[total % _BUCKETS].append(node)
		_waiting += 1
