extends Node3D
## The canyon once it has fallen onto its back: a landscape of big flat facets, where rock is high ground, open air is low
## ground and a hole is a hollow. Every place stays where it was on the screen, and whatever is high up shows higher.
## Cliffs are what stops a sword, so they alone have layers. Hills only show in the light on them.
##
## The facets are those of the rock as if nobody had ever cut into it. Their corners are picked once for a map, along the
## edges of level ground first of all, which takes many ticks, a little at a time. Only a pit that opens later changes those
## around it. What has been cut away is in a small picture for the shader, which follows the line of sight on down into the
## rock from there, until it meets the wall or the floor of the hole. So every hole shows at once.

const Arena = preload("res://game/arena.gd")
const Ground = preload("res://game/ground.gd")
const Look = preload("res://game/view/look.gd")
const Relief = preload("res://game/relief.gd")

const UNIT := 32.0
const CELL := float(Ground.CELL)
# How far around a place to look for which way the cliff goes down.
const WIDE := 20.0
# The heights of cliffs are given to the shader as a share of this.
const TALL := 96.0
# How much nearer to the eye high ground is than low ground, as a share of its height.
const NEARER := 0.15
# Who can have a shadow at once.
const SHADES := 12
# How many rings there are on the water at most, how fast one spreads, in pixels a second, and how long it lasts.
const RINGS := 10
const SPREAD := 42.0
const SETTLES := 0.75

# The corner of a cell is either on level ground or on a cliff, whatever hill they're on. Thin is a strip of level ground
# between two cliffs, and a pit is where people fall in.
enum { GENTLE, STEEP, THIN, PIT }
# What a corner is: any, one at the edge of level ground, or one on the edge or at the bottom of a pit.
enum { ANY, EDGE, BRINK, BOTTOM }
# The picture of what has been cut away knows three things about every cell. The first is how far it is from its middle to the
# edge of the cut, in eighths of a pixel, with less than this for one that's gone.
const RIM := 128
# These are for a cell with no cut anywhere near it, for one that's gone and nobody knows yet how, for one that had to make
# way for something square, and for one right beside that.
const FAR := 255
const BARE_ROCK := 125
const SQUARE := 96
const BESIDE := 160
# The others are how high the cliff is there by now, and how high it was before that. This is what a pixel of those counts.
const FINE := 6.0
# A place in front of the rock goes by the rock behind it, up to so many cells away. Those have none, or it isn't known yet.
const BEHIND := 5.5
const NOWHERE := 254
const UNKNOWN := 255
# Nothing knows how far away a cut is if it's further than this, in cells.
const NEARBY := 2.0
# How many holes to look at in one go.
const HOLES := 4
# So far round a pit the ground is as it really is, in pixels, because its edge can't go through rock that's no longer there.
const REAL := 60.0
# A cliff ends where it's no higher than this.
const LOWEST := 6.0
# From how much a cliff goes up over two cells it counts as steep, squared. A facet is level as long as its normal goes up
# by at least so much, which is about the same.
const LIMIT := 0.16 * 256.0
const FLAT := 0.92
# Where the light comes from for The Wave: right and up the map, so that the sides towards the viewer show their layers.
const LAMP := Vector2(0.68, -0.73)
# The most that two corners of one height are apart along an edge, and the least anywhere, in pixels.
const ALONG := 46.0
const LEAST := 14.0
# The first corners leave gaps of up to twice that, which others fill that are at least this far from both.
const GAP := 29.0
# How far apart they are where there's no edge: on level ground and on wide slopes, each with the room it needs.
const OPEN := Vector2(84.0, 46.0)
const SLOPE := Vector2(50.0, 34.0)
# How far a corner strays from its place, as a share of the room it has.
const STRAY := 0.11
# About how big a box of corners is. There's never more than that between two that have to know of each other.
const BOX := 48.0
# About how big the pieces are that the ground is built in, and how far past its edge each one has to look.
const PIECE := 220.0
const PAST := 112.0
# How many rows of cells to look at in one go.
const BITE := 16
# How far around the cliffs the low ground buckles when they hit it, in pixels.
const BUCKLES := 96.0
const AROUND: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
# How much a hill bends over three cells each way, in pixels, for its top or its foot to need a corner there, and how far
# those are apart.
const BEND := Vector2(9.0, 6.0)
const ROUND := Vector2(40.0, 48.0)
# In The Wave every hill in the open is a dome with so many sides. It has corners at its top, and in rings: where it's
# still so high, as a share of that. A hill that's lower than this, in pixels, isn't one.
const SIDES := 9
const RUNGS: Array[float] = [0.62, 0.3, 0.05]
const MOUND := 12.0
# The pits have so many sides, which lean in down to a floor with this radius, in pixels. No other corner is any nearer to the
# edge than BARE, and there are a few of them this far out, so that the ground round it comes in short pieces.
const CORNERS := 11
const BASE := 30.0
const BARE := 12.0
const APRON := 22.0
# The shader draws a line round them, and this is how far from the edge it still knows how far that is.
const ASIDE := 64.0
# One that opens caves in from its middle, over so many seconds, and there can be so many of those at once. The line round it
# starts out so much wider, in pixels, and takes a little longer to get thin. Until the ground has been built anew, their sides
# go on so many pixels past the edge.
const CAVES := 0.15
const WELLS := 2
const BOLD := 7.0
const THINS := 0.25
const OVER := 5.0
# How near to the edge of one the bank of the river comes, in pixels, and over how many it gets there.
const DAM := 22.0
const SILTS := 14.0
# How many rings there can be where people will land.
const MARKS := 4
# How far off the river still counts, in cells, and how many of them go into one step along it. It would like to stay this
# many away from every hill, and doesn't go up any higher than this, in pixels.
const BANKS := 7
const STRIDE := 2
const CLEAR := 5
const SHORE := 7.0
# How wide it is to either side, in cells: at least, as a rule and at most.
const REACH := Vector3(1.7, 3.1, 4.4)


# A pit that has only just opened. Until the ground has been built anew it's a hole in the ground as it was, with a side and a
# floor of its own.
class Fresh:
	var pit: Relief.Pit
	# How many seconds ago that was, and whether the ground that's being built has it.
	var age := 0.0
	var due := false


# The repeats of the map: first the one in the middle and those around it, then more of them towards the horizon.
const NEAR_LAPS := 9
static var _laps := _order_laps()
# The ways from a cell to those around it, the nearest first.
static var _steps := _order_steps()

## Whether there's a river between the hills.
var river := true
var relief: Relief
## Whether the ground is there to be seen.
var shown := false
var _arena: Arena
var _ink := ShaderMaterial.new()
var _jobs: Array[Callable] = []
# How many cells there are each way, how big that is in pixels, and where it starts.
var _grid := Vector2i.ONE
var _size := Vector2.ONE
var _origin := Vector2.ZERO
var _state := PackedByteArray()
# Which cells are rock, or were before somebody cut them away. Then the picture of what's gone, three bytes for every cell, and
# which of the steps leads from each to the rock it goes by, and how far that really is.
var _whole := PackedByteArray()
var _cuts := PackedByteArray()
var _homes := PackedByteArray()
var _ways := PackedVector2Array()
var _lids: ImageTexture
# How many of the holes are in there by now, and how many of the pits the ground has.
var _holed := 0
var _pitted := 0
# Where the ground is being built anew.
var _mended: Array[Rect2i] = []
# How high the cliff is at every corner of the grid if nothing was ever cut away, without the hills.
var _cliffs := PackedFloat32Array()
# Where a corner could go: which cell, how high the cliff is there, and how far it has to be from the next, with a minus
# where the ground isn't level on either side. First those in a bend.
var _keen := PackedVector4Array()
var _plain := PackedVector4Array()
# Where the tops of the hills in the open are, and how high.
var _peaks := PackedVector3Array()
# The corners, box by box: where, how high the cliff is, and what it is. Half of how near the next cliff is goes on top of
# that for one on low ground.
var _boxes: Array[PackedVector4Array] = []
var _box_count := Vector2i.ONE
var _box := Vector2.ONE
# The pieces, and what those will look like that are being built.
var _pieces: Array[MultiMeshInstance3D] = []
var _piece_count := Vector2i.ONE
var _piece := Vector2.ONE
var _built := {}
var _fresh: Array[Fresh] = []
var _shaft: MultiMeshInstance3D
var _lap := Vector2.INF
# The river: where it may go, the best way so far, how good that is and where it goes on in the next repeat, its bends, and
# how far off it every corner is.
var _lanes: AStarGrid2D
var _way: Array[Vector2i] = []
var _cost := INF
var _flow := Vector2i.ZERO
var _bends := PackedVector3Array()
var _banks := PackedFloat32Array()
# How many of the pits it goes round by now.
var _dammed := 0
# Where the rings on it are, and how old they are.
var _rings := PackedVector3Array()
var _time := 0.0


func _init() -> void:
	_ink.shader = load("res://game/view/upland.gdshader")
	_pieces.append(_make_piece())
	_shaft = _make_piece()


## Forget the last map. This one comes up as soon as it's known how high everything is.
func show_map(arena: Arena) -> void:
	_arena = arena
	relief = null
	shown = false
	_jobs.clear()
	_built.clear()
	_fresh.clear()
	_line()


## Once a tick from when the canyon may fall. "left" is how many ticks there are until it all has to be there.
func work(left := 0) -> void:
	if not relief:
		if not _arena or not _arena.relief or not _arena.relief.done:
			return
		_start()
	if shown and relief.changes:
		_dig()
	if shown and _jobs.is_empty() and relief.pits.size() > _pitted:
		_mend()
	for i: int in (ceili(float(_jobs.size()) / left) if left else 1):
		if _jobs:
			(_jobs.pop_front() as Callable).call()


func finish() -> void:
	for one: Fresh in _fresh:
		one.age = THINS
	work()
	while _jobs:
		work()


## A pit has opened, and it shows at once.
func cave(pit: Relief.Pit) -> void:
	if _fresh.size() == WELLS:
		return
	var one := Fresh.new()
	one.pit = pit
	_fresh.append(one)
	_line()


## Once a tick: it gets wider until it's all there.
func sag(dt: float) -> void:
	if _fresh:
		for one: Fresh in _fresh:
			one.age += dt
		_open()


## Puts the map and its repeats where they show. Everybody in "under" has a shadow: where, how wide and how dark. "highs" is
## how high the ground is that each of them stands on.
func place(view: Transform2D, under: PackedVector4Array, highs: PackedFloat32Array) -> void:
	var middle := view.affine_inverse() * Vector2(640, 360)
	var lap := ((middle - _origin) / _size).floor()
	if lap != _lap:
		_lap = lap
		for piece: MultiMeshInstance3D in _pieces + [_shaft]:
			for i: int in _laps.size():
				var at := _origin + (lap + Vector2(_laps[i])) * _size
				piece.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE / UNIT), Vector3(at.x, -at.y, 0) / UNIT))
	var all := PackedVector4Array()
	for one: Vector4 in under:
		all.append(Vector4(one.x - _origin.x, one.y - _origin.y, one.z, one.w))
	all.resize(SHADES)
	highs.resize(SHADES)
	_ink.set_shader_parameter(&"shades", all)
	_ink.set_shader_parameter(&"soles", highs)


## Rings on the ground: where, how wide and how much of each shows. One that's down in a pit is less than 0 wide. "fills" is how
## high the ground is there, how full the ring is, how much of the wedges round it shows and how brightly it's lit. "a" of their
## colours is half as wide as the line.
func mark(rings: PackedVector4Array, fills: PackedVector4Array, colors: Array[Color]) -> void:
	var all := PackedVector4Array()
	for ring: Vector4 in rings:
		all.append(Vector4(ring.x - _origin.x, ring.y - _origin.y, ring.z, ring.w))
	all.resize(MARKS)
	var inks := Look._layers(colors)
	inks.resize(MARKS)
	fills.resize(MARKS)
	_ink.set_shader_parameter(&"marks", all)
	_ink.set_shader_parameter(&"fills", fills)
	_ink.set_shader_parameter(&"inks", inks)


func lift(rise: float) -> void:
	_ink.set_shader_parameter(&"rise", rise)


## While the canyon falls or gets up: how far high ground shows up the screen and towards the eye for every pixel of
## height, how much of the hills has come up, and which line of the map the ground reaches by now. "far" is whether it
## can be seen all the way to the horizon. "crumbs" is how much of the low ground has dropped away since the rock went up
## and left it behind.
func lean(rise: float, nearer: float, swell: float, line: float, far: bool, crumbs: float) -> void:
	lift(rise)
	_ink.set_shader_parameter(&"nearer", nearer)
	_ink.set_shader_parameter(&"swell", swell)
	_ink.set_shader_parameter(&"reach", _origin.y + _lap.y * _size.y - line)
	_ink.set_shader_parameter(&"crumbs", crumbs)
	for piece: MultiMeshInstance3D in _pieces + [_shaft]:
		piece.multimesh.visible_instance_count = _laps.size() if far else NEAR_LAPS


## The rock has hit the ground so many seconds ago. Everything low buckles around it, and a jolt goes up the map. It has come
## as far as this line.
func jolt(line: float, since: float) -> void:
	_ink.set_shader_parameter(&"jolt", _origin.y + _lap.y * _size.y - line)
	_ink.set_shader_parameter(&"since", since)


## Whether there's water at a place on the map.
func is_wet(at: Vector2) -> bool:
	if not _bends:
		return false
	var size := _grid / STRIDE
	var spot := Vector2i(((at - _origin) / CELL / STRIDE).round())
	return _banks[posmod(spot.y, size.y) * size.x + posmod(spot.x, size.x)] < 0.95 and relief.cliff(at) < 10.0 and relief.at(at) < 20.0


## Somebody steps into the water.
func splash(at: Vector2) -> void:
	_rings.append(Vector3(at.x - _origin.x, at.y - _origin.y, 0.0))
	if _rings.size() > RINGS:
		_rings.remove_at(0)


## Once a tick, unless the scenery is still.
func flow(dt: float) -> void:
	# This is how long it takes until all the ripples are where they were.
	_time = fmod(_time + dt, 600.0)
	_ink.set_shader_parameter(&"time", _time)
	var rings := PackedVector4Array()
	var left := PackedVector3Array()
	for ring: Vector3 in _rings:
		ring.z += dt
		if ring.z < SETTLES:
			left.append(ring)
			rings.append(Vector4(ring.x, ring.y, 5.0 + SPREAD * ring.z, 1.0 - ring.z / SETTLES))
	_rings = left
	rings.resize(RINGS)
	_ink.set_shader_parameter(&"rings", rings)


## In the colours of the hour.
func dress() -> void:
	var colors := Look.lying()
	for name: StringName in colors:
		_ink.set_shader_parameter(name, colors[name])


func _start() -> void:
	relief = _arena.relief
	relief.changes.clear()
	var ground := relief.ground
	_grid = Vector2i(ground.columns, ground.rows)
	_size = Vector2(_grid) * CELL
	_origin = ground.origin
	_state.resize(_grid.x * _grid.y)
	_cliffs.resize(_grid.x * _grid.y)
	_whole.resize(_grid.x * _grid.y)
	_cuts.resize(_grid.x * _grid.y * 3)
	_homes.resize(_grid.x * _grid.y)
	_homes.fill(UNKNOWN)
	_ways.resize(_grid.x * _grid.y)
	_lids = null
	_holed = 0
	_pitted = relief.pits.size()
	_mended.clear()
	_keen.clear()
	_plain.clear()
	_box_count = Vector2i((_size / BOX).round())
	_box = _size / Vector2(_box_count)
	_boxes.clear()
	_boxes.resize(_box_count.x * _box_count.y)
	_piece_count = Vector2i((_size / PIECE).round())
	_piece = _size / Vector2(_piece_count)
	_lap = Vector2.INF
	_ink.set_shader_parameter(&"extent", _size)
	_ink.set_shader_parameter(&"nearer", NEARER)
	lift(Relief.RISE)
	var pieces := _piece_count.x * _piece_count.y
	while _pieces.size() < pieces:
		_pieces.append(_make_piece())
	for i: int in _pieces.size():
		_pieces[i].visible = i < pieces
	for todo: Callable in [_fill, _split, _level, _keep, _square, _sort, _narrow, _seek]:
		if todo == _square:
			for i: int in ceili(ground.holes.size() / float(HOLES)):
				_jobs.append(_cut_next)
		elif todo == _seek:
			_jobs.append(_sink.bind(Rect2(-_size, _size * 3.0)))
			if Look.hills == 2:
				_peaks.clear()
				for row: int in range(0, _grid.y, BITE):
					_jobs.append(_find_peaks.bind(row, mini(row + BITE, _grid.y)))
				_jobs.append(_dome.bind(Rect2(-_size, _size * 3.0)))
		for row: int in range(0, _grid.y, BITE):
			_jobs.append(todo.bind(Rect2i(0, row, _grid.x, mini(BITE, _grid.y - row))))
	for i: int in 2:
		_jobs.append(func() -> void: _pick(_keen, i, 2, ALONG))
	for i: int in 4:
		_jobs.append(func() -> void: _pick(_plain, i, 4, ALONG))
	_jobs.append(func() -> void: _pick(_keen, 0, 1, GAP))
	for i: int in 2:
		_jobs.append(func() -> void: _pick(_plain, i, 2, GAP))
	var whole := Rect2(Vector2.ZERO, _size)
	_jobs.append(_spread.bind(whole, OPEN, GENTLE))
	_jobs.append(_spread.bind(whole, SLOPE, STEEP))
	for i: int in 3:
		_jobs.append(_measure.bind(i, 3))
	for i: int in pieces:
		_jobs.append(_build.bind(i))
	_way = []
	_bends.clear()
	_rings.clear()
	if river:
		# If there's no way across the map, there may be one down it.
		for down: bool in [false, true]:
			_jobs.append(_plan_river.bind(down))
			for i: int in 8:
				_jobs.append(_try_river.bind(i, 8))
		_jobs.append(_bend_river)
		for i: int in 4:
			_jobs.append(_fill_river.bind(i, 4))
	_jobs.append(_dam)
	_jobs.append(_show_river)
	_jobs.append(_show)


# Which cells are rock or were once, and which of them are gone.
func _fill(area: Rect2i) -> void:
	var cells := relief.ground.cells
	var scars := relief.ground.scars
	for i: int in range(area.position.y * _grid.x, area.end.y * _grid.x):
		var holds := Relief._HOLDS[cells[i]]
		_whole[i] = holds | scars[i]
		_cuts[3 * i] = BARE_ROCK if scars[i] and not holds else FAR


# How high the cliffs really are in an area of cells. It may reach over the seams, like all the areas here.
func _level(area: Rect2i) -> void:
	var heights := relief.heights
	var hills := relief.hills
	for row: int in range(area.position.y, area.end.y):
		var line := posmod(row, _grid.y) * _grid.x
		var below := posmod(row + 1, _grid.y) * _grid.x
		for column: int in range(area.position.x, area.end.x):
			var here := line + posmod(column, _grid.x)
			var across := below + posmod(column + 1, _grid.x)
			_cuts[3 * here + 1] = roundi((heights[here] - hills[here] + heights[across] - hills[across]) * 0.5 * FINE)


# And how high they are for the facets.
func _keep(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		var line := posmod(row, _grid.y) * _grid.x
		var below := posmod(row + 1, _grid.y) * _grid.x
		for column: int in range(area.position.x, area.end.x):
			var here := line + posmod(column, _grid.x)
			_cuts[3 * here + 2] = roundi((_cliffs[here] + _cliffs[below + posmod(column + 1, _grid.x)]) * 0.5 * FINE)


func _cut_next() -> void:
	for i: int in mini(HOLES, relief.ground.holes.size() - _holed):
		_cut(relief.ground.holes[_holed])
		_holed += 1


# Every cell round a hole gets to know how far its edge is. One in front of the rock goes by the rock behind it, so a bite out
# of the edge of a rock is open all the way down.
func _cut(hole: Ground.Hole) -> void:
	var cells := relief.ground.cells
	var radius := hole.radius / CELL
	var tough := radius * hole.shares[Ground.ROCK]
	# From here on every cell is where its middle is.
	var at := (hole.at - _origin) / CELL - Vector2.ONE * 0.5
	var reach := Vector2.ONE * (radius + BEHIND)
	var from := Vector2i((at - reach).ceil())
	var to := Vector2i((at + reach).floor())
	for y: int in range(from.y, to.y + 1):
		var row := posmod(y, _grid.y)
		for x: int in range(from.x, to.x + 1):
			var column := posmod(x, _grid.x)
			var cell := row * _grid.x + column
			var off := Vector2(x, y) - at
			var step := _homes[cell]
			if step == UNKNOWN:
				# Out in the open there's no use in looking for any rock.
				var ahead := Vector2i((Vector2(x, y) - off.limit_length(3.0)).round())
				if not (_whole[cell] or _cliffs[cell] > 0.0 or _cliffs[posmod(ahead.y, _grid.y) * _grid.x + posmod(ahead.x, _grid.x)] > 0.0):
					continue
				step = _find_home(column, row)
			if step == NOWHERE:
				continue
			var home := cell
			if step:
				var way := _steps[step]
				off += _ways[cell]
				home = posmod(row + way.y, _grid.y) * _grid.x + posmod(column + way.x, _grid.x)
			var away := off.length()
			if away > radius + NEARBY:
				continue
			var past := 0.0
			if Relief._HOLDS[cells[home]]:
				# Rock that can't be cut stops right where it is.
				var share := hole.shares[cells[home]]
				past = maxf((away - radius * share) * CELL, 0.5) if share else maxf((away - radius) * CELL, CELL * 0.5)
			elif away > radius:
				continue
			else:
				# Hard rock gives up less, and it was that if there's still some right behind it.
				var next := Vector2i((at + off * (1.0 + 1.0 / maxf(away, 0.1))).round())
				var hard := away <= tough and cells[posmod(next.y, _grid.y) * _grid.x + posmod(next.x, _grid.x)] == Ground.ROCK
				past = minf((away - (tough if hard else radius)) * CELL, -0.5)
			_cuts[3 * cell] = mini(_cuts[3 * cell], clampi(roundi(past * 8.0) + RIM, 0, FAR))


# Rock that has gone without a hole had to make way for something, and its edge runs right along the cells.
func _square(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var cell := row * _grid.x + column
			if _cuts[3 * cell] != BARE_ROCK:
				continue
			_cuts[3 * cell] = SQUARE
			for way: Vector2i in _steps:
				var across := posmod(column + way.x, _grid.x)
				var down := posmod(row + way.y, _grid.y)
				var near := down * _grid.x + across
				if _whole[near]:
					if Relief._HOLDS[relief.ground.cells[near]] and maxi(absi(way.x), absi(way.y)) == 1:
						_cuts[3 * near] = mini(_cuts[3 * near], BESIDE)
					continue
				var step := _homes[near]
				if step == UNKNOWN:
					step = _find_home(across, down)
				if step != NOWHERE and _steps[step] == -way:
					_cuts[3 * near] = mini(_cuts[3 * near], SQUARE)


# Which of the steps leads from a cell to the rock it goes by. That's itself, or the nearest if it's in front of the rock. What's
# about as near counts for how far that is, so it goes straight ahead even where the edge of the rock runs at an angle.
func _find_home(column: int, row: int) -> int:
	var cell := row * _grid.x + column
	var step := NOWHERE
	if _whole[cell]:
		step = 0
	else:
		var least := INF
		var sum := Vector2.ZERO
		var all := 0.0
		for i: int in range(1, _steps.size()):
			var way := _steps[i]
			var span := way.length()
			if span >= least + 1.0:
				break
			if _whole[posmod(row + way.y, _grid.y) * _grid.x + posmod(column + way.x, _grid.x)]:
				if step == NOWHERE:
					step = i
					least = span
				var share := least + 1.0 - span
				sum += way * share
				all += share
		if all:
			_ways[cell] = sum / all
	_homes[cell] = step
	return step


# Some rock has gone, and it shows at once. Whatever isn't scarred has fallen out of the rock as a whole, so nothing right
# beside it had to make way.
func _dig() -> void:
	var ground := relief.ground
	for area: Rect2i in relief.changes:
		_level(area.grow(1))
		for row: int in range(area.position.y, area.end.y):
			for column: int in range(area.position.x, area.end.x):
				var cell := row * _grid.x + column
				if _whole[cell] and not Relief._HOLDS[ground.cells[cell]] and _cuts[3 * cell] >= RIM:
					_cuts[3 * cell] = BARE_ROCK if ground.scars[cell] else SQUARE
	while _holed < ground.holes.size():
		_cut_next()
	for area: Rect2i in relief.changes:
		_square(area)
	relief.changes.clear()
	_print()


func _print() -> void:
	var image := Image.create_from_data(_grid.x, _grid.y, false, Image.FORMAT_RGB8, _cuts)
	if _lids:
		_lids.update(image)
	else:
		_lids = ImageTexture.create_from_image(image)
		_ink.set_shader_parameter(&"cuts", _lids)


# A pit has opened, so the ground round it has to be built anew.
func _mend() -> void:
	for pit: Relief.Pit in relief.pits.slice(_pitted):
		var half := Vector2.ONE * (pit.radius + REAL + CELL)
		var from := Vector2i(((pit.at - _origin - half) / CELL).floor())
		var area := Rect2i(from, Vector2i((half * 2.0 / CELL).ceil()) + Vector2i.ONE)
		_clear(area)
		_jobs.append(_redo.bind(area))
		_mended.append(area.grow(1))
	_pitted = relief.pits.size()
	for one: Fresh in _fresh:
		one.due = true
	_jobs.append(_rebuild)


# Take the corners out of an area of cells.
func _clear(area: Rect2i) -> void:
	var where := Rect2(Vector2(area.position) * CELL, Vector2(area.size) * CELL)
	for y: int in range(floori(where.position.y / _box.y), ceili(where.end.y / _box.y)):
		for x: int in range(floori(where.position.x / _box.x), ceili(where.end.x / _box.x)):
			var shift := Vector2(floorf(float(x) / _box_count.x), floorf(float(y) / _box_count.y)) * _size
			var index := posmod(y, _box_count.y) * _box_count.x + posmod(x, _box_count.x)
			var kept := PackedVector4Array()
			for point: Vector4 in _boxes[index]:
				if not where.has_point(Vector2(point.x, point.y) + shift):
					kept.append(point)
			_boxes[index] = kept


# Find new ones for it.
func _redo(area: Rect2i) -> void:
	var where := Rect2(Vector2(area.position) * CELL, Vector2(area.size) * CELL)
	_keen.clear()
	_plain.clear()
	_split(area.grow(1))
	_sort(area)
	_narrow(area.grow(1))
	_sink(where)
	if Look.hills == 2:
		_dome(where)
	_seek(area)
	for room: float in [ALONG, GAP]:
		_pick(_keen, 0, 1, room)
		_pick(_plain, 0, 1, room)
	_spread(where, OPEN, GENTLE)
	_spread(where, SLOPE, STEEP)
	var near := where.grow(PAST * 0.6)
	for y: int in range(floori(near.position.y / _piece.y), ceili(near.end.y / _piece.y)):
		for x: int in range(floori(near.position.x / _piece.x), ceili(near.end.x / _piece.x)):
			_built[posmod(y, _piece_count.y) * _piece_count.x + posmod(x, _piece_count.x)] = []


func _rebuild() -> void:
	for index: int in _built:
		_jobs.append(_build.bind(index))
	if relief.pits.size() > _dammed:
		_jobs.append(_dam)
		_jobs.append(_show_river)
	_jobs.append(_show)


# How high the cliffs in an area would be if nobody had ever cut into them.
func _split(area: Rect2i) -> void:
	var sums := relief._add_up(_whole, Relief._plain, area)
	var index := 0
	for row: int in range(area.position.y, area.end.y):
		var line := posmod(row, _grid.y) * _grid.x
		for column: int in range(area.position.x, area.end.x):
			_cliffs[line + posmod(column, _grid.x)] = sums[index] * Relief.HIGH / (Relief._WIDE * Relief._WIDE)
			index += 1
	for pit: Relief.Pit in relief.pits:
		var at := (pit.at - _origin) / CELL
		var reach := (pit.radius + REAL) / CELL
		for y: int in range(ceili(at.y - reach), floori(at.y + reach) + 1):
			if posmod(y - area.position.y, _grid.y) >= area.size.y:
				continue
			var line := posmod(y, _grid.y) * _grid.x
			for x: int in range(ceili(at.x - reach), floori(at.x + reach) + 1):
				if posmod(x - area.position.x, _grid.x) < area.size.x and at.distance_to(Vector2(x, y)) < reach:
					var corner := line + posmod(x, _grid.x)
					_cliffs[corner] = minf(_cliffs[corner], 2.0 * (relief.heights[corner] - relief.hills[corner]))


# Which corners of an area are on a cliff.
func _sort(area: Rect2i) -> void:
	var heights := _cliffs
	for row: int in range(area.position.y, area.end.y):
		var line := posmod(row, _grid.y) * _grid.x
		var above := posmod(row - 1, _grid.y) * _grid.x
		var below := posmod(row + 1, _grid.y) * _grid.x
		var left := heights[line + posmod(area.position.x - 1, _grid.x)]
		var here := heights[line + posmod(area.position.x, _grid.x)]
		for column: int in range(area.position.x, area.end.x):
			var at := posmod(column, _grid.x)
			var right := heights[line + posmod(column + 1, _grid.x)]
			var over := right - left
			var down := heights[below + at] - heights[above + at]
			_state[line + at] = STEEP if over * over + down * down > LIMIT else GENTLE
			left = here
			here = right


# Which of the gentle ones are only a strip between two cliffs.
func _narrow(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		var line := posmod(row, _grid.y) * _grid.x
		var above := posmod(row - 1, _grid.y) * _grid.x
		var below := posmod(row + 1, _grid.y) * _grid.x
		for column: int in range(area.position.x, area.end.x):
			var at := posmod(column, _grid.x)
			if _state[line + at] == STEEP:
				continue
			var left := _state[line + posmod(column - 1, _grid.x)] == STEEP
			var thin := left and _state[line + posmod(column + 1, _grid.x)] == STEEP
			thin = thin or _state[above + at] == STEEP and _state[below + at] == STEEP
			_state[line + at] = THIN if thin else GENTLE


# The corners of the pits that reach into an area: a ring along the edge and another round the floor, straight below it. They
# come first, and no others go in between.
func _sink(area: Rect2) -> void:
	for pit: Relief.Pit in relief.pits:
		var at := area.get_center() + (pit.at - _origin - area.get_center() + _size * 0.5).posmodv(_size) - _size * 0.5
		if not area.grow(pit.radius + ALONG).has_point(at):
			continue
		var dice := hash(Vector2i(pit.at))
		var lean := (dice & 0xff) / 255.0
		_put(area, at, pit.bottom - _even(relief.hills, at), BOTTOM, 6.0)
		for side: int in CORNERS:
			var way := Vector2.from_angle(TAU * (side + lean) / CORNERS)
			# It's torn, not drilled.
			var spot := at + way * (pit.radius - 1.5 + (dice >> side * 2 & 3))
			_put(area, spot, _even(_cliffs, spot), BRINK, 12.0)
			spot = at + way * BASE
			_put(area, spot, pit.bottom - _even(relief.hills, spot), BOTTOM, 8.0)
		for side: int in 7:
			var spot := at + Vector2.from_angle(TAU * (side + lean) / 7.0) * (pit.radius + APRON)
			if _even(_cliffs, spot) < 1.0:
				_put(area, spot, 0.0, ANY, 20.0)
		var middle := Vector2i((at / CELL).round())
		var wide := ceili((pit.radius + BARE) / CELL)
		for y: int in range(middle.y - wide, middle.y + wide + 1):
			for x: int in range(middle.x - wide, middle.x + wide + 1):
				if (Vector2(x, y) * CELL).distance_to(at) < pit.radius + BARE:
					_state[posmod(y, _grid.y) * _grid.x + posmod(x, _grid.x)] = PIT


func _put(area: Rect2, at: Vector2, height: float, kind: int, room: float) -> void:
	if kind < BRINK and relief.pit_at(_origin + at, BARE):
		return
	if area.has_point(at):
		at = at.posmodv(_size)
		if _free(at, height, room, minf(room, 9.0)):
			_add(at, height, kind)


# The tops of the hills in the open, in some rows of the grid.
func _find_peaks(from: int, to: int) -> void:
	var hills := relief.hills
	for at: int in range(from * _grid.x, to * _grid.x):
		var here := hills[at]
		if here < MOUND or _cliffs[at] > 1.0:
			continue
		var column := at % _grid.x
		var row := at / _grid.x
		var highest := true
		for i: int in 81:
			var next := posmod(row + i / 9 - 4, _grid.y) * _grid.x + posmod(column + i % 9 - 4, _grid.x)
			if hills[next] > here or hills[next] == here and next < at:
				highest = false
				break
		if highest:
			_peaks.append(Vector3(column * CELL, row * CELL, here))


# The corners of those hills that are in an area.
func _dome(area: Rect2) -> void:
	for peak: Vector3 in _peaks:
		var at := area.get_center() + (Vector2(peak.x, peak.y) - area.get_center() + _size * 0.5).posmodv(_size) - _size * 0.5
		if not area.grow(PIECE).has_point(at):
			continue
		_put(area, at, 0.0, ANY, 20.0)
		var lean := (hash(Vector2i(int(peak.x), int(peak.y))) & 0xff) / 255.0
		for side: int in SIDES * RUNGS.size():
			var rung := side % RUNGS.size()
			var way := Vector2.from_angle(TAU * (side / RUNGS.size() + lean + 0.5 * rung) / SIDES)
			var end := 12.0
			while end < PIECE and _even(relief.hills, at + way * end) > peak.z * RUNGS[rung]:
				end += 4.0
			if _is_clear(at + way * end):
				_put(area, at + way * end, 0.0, ANY, 20.0)


# Whether there's only open ground around a place.
func _is_clear(at: Vector2) -> bool:
	var cell := Vector2i((at / CELL).round())
	for step: Vector2i in AROUND:
		var next := posmod(cell.y + step.y * 3, _grid.y) * _grid.x + posmod(cell.x + step.x * 3, _grid.x)
		if _state[next] != GENTLE or _cliffs[next] > 1.0:
			return false
	return true


# Where corners could go: along the edges of level ground, along ridges, and round the tops and feet of hills.
func _seek(area: Rect2i) -> void:
	var heights := _cliffs
	var hills := relief.hills
	for row: int in range(area.position.y, area.end.y):
		var line := posmod(row, _grid.y) * _grid.x
		var above := posmod(row - 1, _grid.y) * _grid.x
		var below := posmod(row + 1, _grid.y) * _grid.x
		for column: int in range(area.position.x, area.end.x):
			var at := posmod(column, _grid.x)
			var state := _state[line + at]
			if state == PIT:
				continue
			if state == GENTLE:
				# Hills are wide enough for every other one to do.
				if (row | at) & 1:
					continue
				var both := 2.0 * hills[line + at]
				var sides := hills[line + posmod(column - 3, _grid.x)] + hills[line + posmod(column + 3, _grid.x)]
				var ends := hills[posmod(row - 3, _grid.y) * _grid.x + at] + hills[posmod(row + 3, _grid.y) * _grid.x + at]
				if both - minf(sides, ends) > BEND.x:
					_plain.append(Vector4(column, row, heights[line + at], ROUND.x))
				elif maxf(sides, ends) - both > BEND.y:
					_plain.append(Vector4(column, row, heights[line + at], ROUND.y))
				continue
			var here := heights[line + at]
			var left := line + posmod(column - 1, _grid.x)
			var right := line + posmod(column + 1, _grid.x)
			if state == THIN:
				# It's either the top of something narrow or a step halfway up.
				var top := heights[left] <= here and heights[right] <= here or heights[above + at] <= here and heights[below + at] <= here
				_keen.append(Vector4(column, row, here, ALONG * (0.7 if top else -0.7)))
				continue
			if _state[left] == STEEP and _state[right] == STEEP and _state[above + at] == STEEP and _state[below + at] == STEEP:
				# There's cliff all round. It may still have a crease.
				if absf(heights[left] + heights[right] - 2.0 * here) >= 5.0 or absf(heights[above + at] + heights[below + at] - 2.0 * here) >= 5.0:
					_plain.append(Vector4(column, row, here, ALONG * -0.7))
				continue
			var steep := 0
			var level := 0
			var sum := 0.0
			var to := Vector2i.ZERO
			for step: Vector2i in AROUND:
				var next := posmod(row + step.y, _grid.y) * _grid.x + posmod(column + step.x, _grid.x)
				if _state[next] == STEEP:
					steep += 1
				elif _state[next] == PIT:
					continue
				elif absf(heights[next] - here) < 10.0:
					level += 1
					sum += heights[next]
					to += step
			if not level:
				continue
			to = to.sign()
			# Small pieces of level ground, and low steps, need corners closer together.
			var room := ALONG
			for i: int in range(2, 5):
				if _state[posmod(row + to.y * i, _grid.y) * _grid.x + posmod(column + to.x * i, _grid.x)] == STEEP:
					room = i * CELL * 0.8
					break
			for i: int in range(1, 5):
				if _state[posmod(row - to.y * i, _grid.y) * _grid.x + posmod(column - to.x * i, _grid.x)] != STEEP:
					room = minf(room, (i - 1) * CELL * 1.4)
					break
			var spot := Vector4(column, row, sum / level, maxf(room, LEAST))
			if steep <= 3 or steep >= 7:
				_keen.append(spot)
			else:
				_plain.append(spot)


# Go through a share of a list, in no order that anyone could see, and take whatever has enough room, which is this
# much at most.
func _pick(list: PackedVector4Array, part: int, parts: int, most: float) -> void:
	var count := list.size()
	for i: int in range(count * part / parts, count * (part + 1) / parts):
		var one := list[i * 104729 % count]
		var dice := hash(Vector2i(posmod(int(one.x), _grid.x), posmod(int(one.y), _grid.y)))
		var room := minf(absf(one.w), most)
		var at := Vector2(one.x, one.y) * CELL + _stray(dice) * room * STRAY
		at = at.posmodv(_size)
		if _free(at, one.z, room, LEAST):
			_add(at, one.z, EDGE if one.w > 0.0 else ANY)


# How high it is at a place on the map, going by one height for every corner of the grid.
func _even(heights: PackedFloat32Array, at: Vector2) -> float:
	var spot := at / CELL
	var low := Vector2i(spot.floor())
	var part := spot - Vector2(low)
	var left := posmod(low.x, _grid.x)
	var right := posmod(low.x + 1, _grid.x)
	var top := posmod(low.y, _grid.y) * _grid.x
	var bottom := posmod(low.y + 1, _grid.y) * _grid.x
	return lerpf(lerpf(heights[top + left], heights[top + right], part.x), lerpf(heights[bottom + left], heights[bottom + right], part.x), part.y)


# Corners where there's no edge, wherever there's room: "gap" is how far apart they are and how much room each one needs.
func _spread(area: Rect2, gap: Vector2, state: int) -> void:
	var count := Vector2i(roundi(_size.x / gap.x), roundi(_size.y / gap.x / 1.732) * 2)
	var step := _size / Vector2(count)
	for row: int in range(floori(area.position.y / step.y) - 1, ceili(area.end.y / step.y) + 1):
		for column: int in range(floori(area.position.x / step.x) - 1, ceili(area.end.x / step.x) + 1):
			var dice := hash(Vector3i(posmod(column, count.x), posmod(row, count.y), state))
			var at := (Vector2(column + 0.5 * (row & 1), row) + _stray(dice) * 0.3) * step
			if not area.has_point(at):
				continue
			at = at.posmodv(_size)
			var cell := Vector2i((at / CELL).round())
			var here := _state[posmod(cell.y, _grid.y) * _grid.x + posmod(cell.x, _grid.x)]
			if here == PIT or (here == STEEP) != (state == STEEP):
				continue
			var height := _even(_cliffs, at)
			if _free(at, height, gap.y, gap.y):
				_add(at, height, ANY)


# Two numbers between -1 and 1 out of one.
static func _stray(dice: int) -> Vector2:
	return Vector2(dice & 0xff, dice >> 8 & 0xff) / 127.5 - Vector2.ONE


# Whether there's no other corner too near: "room" is for those about as high, "least" for all.
func _free(at: Vector2, height: float, room: float, least: float) -> bool:
	var column := int(at.x / _box.x)
	var row := int(at.y / _box.y)
	for y: int in range(row - 1, row + 2):
		for x: int in range(column - 1, column + 2):
			var shift := Vector2(floorf(float(x) / _box_count.x), floorf(float(y) / _box_count.y)) * _size - at
			for point: Vector4 in _boxes[posmod(y, _box_count.y) * _box_count.x + posmod(x, _box_count.x)]:
				var need := room if absf(point.z - height) < 6.0 else least
				if (Vector2(point.x, point.y) + shift).length_squared() < need * need:
					return false
	return true


# How near every corner on low ground is to the foot of a cliff: a share of the boxes at a time.
func _measure(part: int, parts: int) -> void:
	for index: int in range(_boxes.size() * part / parts, _boxes.size() * (part + 1) / parts):
		var box := _boxes[index]
		for i: int in box.size():
			var one := box[i]
			if roundi(one.w) != ANY or one.z >= LOWEST:
				continue
			var least := BUCKLES * BUCKLES
			var row := index / _box_count.x
			var column := index % _box_count.x
			for y: int in range(row - 2, row + 3):
				for x: int in range(column - 2, column + 3):
					var shift := Vector2(floorf(float(x) / _box_count.x), floorf(float(y) / _box_count.y)) * _size - Vector2(one.x, one.y)
					for point: Vector4 in _boxes[posmod(y, _box_count.y) * _box_count.x + posmod(x, _box_count.x)]:
						if point.z < LOWEST and roundi(point.w) == EDGE:
							least = minf(least, (Vector2(point.x, point.y) + shift).length_squared())
			one.w = ANY + 0.49 * (1.0 - sqrt(least) / BUCKLES)
			box[i] = one
		_boxes[index] = box


func _add(at: Vector2, height: float, kind: int) -> void:
	var index := mini(int(at.y / _box.y), _box_count.y - 1) * _box_count.x + mini(int(at.x / _box.x), _box_count.x - 1)
	var box := _boxes[index]
	box.append(Vector4(at.x, at.y, height, kind))
	_boxes[index] = box


# Join the corners up. Every piece looks at some of its neighbours' as well, so they all fit together.
func _build(index: int) -> void:
	var area := Rect2(Vector2(index % _piece_count.x, index / _piece_count.x) * _piece, _piece)
	var near := area.grow(PAST)
	var spots := PackedVector2Array()
	var more := PackedVector2Array()
	var hills := PackedFloat32Array()
	var nearby := PackedFloat32Array()
	for y: int in range(floori(near.position.y / _box.y), ceili(near.end.y / _box.y)):
		for x: int in range(floori(near.position.x / _box.x), ceili(near.end.x / _box.x)):
			var shift := Vector2(floorf(float(x) / _box_count.x), floorf(float(y) / _box_count.y)) * _size
			for point: Vector4 in _boxes[posmod(y, _box_count.y) * _box_count.x + posmod(x, _box_count.x)]:
				spots.append(Vector2(point.x, point.y) + shift)
				var what := roundi(point.w)
				more.append(Vector2(point.z, what))
				hills.append(_even(relief.hills, Vector2(point.x, point.y)))
				nearby.append(0.49 if what == EDGE and point.z < LOWEST else maxf(point.w - what, 0.0))
	var order := Geometry2D.triangulate_delaunay(spots)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tones := PackedVector2Array()
	var edges := PackedVector2Array()
	var kinds := PackedColorArray()
	for i: int in range(0, order.size(), 3):
		var a := order[i]
		var b := order[i + 1]
		var c := order[i + 2]
		var middle := (spots[a] + spots[b] + spots[c]) / 3.0
		if not area.has_point(middle):
			continue
		var first := Vector3(spots[a].x, spots[a].y, more[a].x + hills[a])
		var second := Vector3(spots[b].x, spots[b].y, more[b].x + hills[b])
		var third := Vector3(spots[c].x, spots[c].y, more[c].x + hills[c])
		var normal := _upward(first, second, third)
		var tone := (hash(Vector2i(middle.round())) & 0xff) / 255.0
		var most := maxf(more[a].y, maxf(more[b].y, more[c].y))
		var pit: Relief.Pit = null
		if most >= BRINK:
			pit = relief.pit_at(_origin + spots[a if more[a].y == most else b if more[b].y == most else c], 4.0)
		if pit and most == BOTTOM:
			_dip(pit, [first, second, third], 0.0, points, normals, tones, edges, kinds)
			continue
		var cliff := _upward(first - Vector3(0, 0, hills[a]), second - Vector3(0, 0, hills[b]), third - Vector3(0, 0, hills[c]))
		# Only a cliff that goes all the way up to level ground has an edge to show.
		var highest := a
		for corner: int in [b, c]:
			if more[corner].x > more[highest].x or more[corner].x == more[highest].x and more[corner].y > more[highest].y:
				highest = corner
		var side := cliff.z < FLAT
		# Level ground has no edge, and gives its place down the map instead.
		var edge := Vector2(float(side), middle.y if not side else more[highest].x if roundi(more[highest].y) == EDGE else -1.0)
		var way := _downhill(middle, cliff)
		var kind := Color(smoothstep(0.3, 0.42, way.y), smoothstep(0.42, 0.54, -way.y), (more[a].x + more[b].x + more[c].x) / (3.0 * TALL))
		if Look.hills == 2:
			# The Wave wants to know how much a facet is turned to the light instead, and how high its hill is.
			var turned := way if side else Vector2(normal.x, normal.y) / maxf(Vector2(normal.x, normal.y).length(), 0.06)
			kind.r = 0.5 + 0.5 * turned.dot(LAMP)
			# Halfway between its corners, so that all the facets of one ring have the same.
			kind.g = (minf(hills[a], minf(hills[b], hills[c])) + maxf(hills[a], maxf(hills[b], hills[c]))) / (2.0 * TALL)
		# Up the map is north.
		normal.y = -normal.y
		points.append_array([first, second, third])
		normals.append_array([normal, normal, normal])
		for corner: int in [a, b, c]:
			tones.append(Vector2(tone, more[corner].x))
			edges.append(Vector2(edge.x + nearby[corner], edge.y))
			if pit:
				# How far it is to the edge of the pit.
				var past := relief.off(pit, _origin + spots[corner]).length() - pit.radius
				kind.a = 0.0 if more[corner].y == BRINK else clampf(past / ASIDE, 0.0, 1.0)
			kinds.append(kind)
	_built[index] = _pack(points, normals, tones, edges, kinds)


static func _pack(points: PackedVector3Array, normals: PackedVector3Array, tones: PackedVector2Array, edges: PackedVector2Array, kinds: PackedColorArray) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = tones
	arrays[Mesh.ARRAY_TEX_UV2] = edges
	arrays[Mesh.ARRAY_COLOR] = kinds
	return arrays


# A facet inside a pit. Every corner knows where in it that is and how far down, from 0 or "above" to 1, and a piece of its
# side how much it's turned to the light. The ground is whole until the hills come up.
func _dip(pit: Relief.Pit, corners: Array[Vector3], above: float, points: PackedVector3Array, normals: PackedVector3Array, tones: PackedVector2Array, edges: PackedVector2Array, kinds: PackedColorArray) -> void:
	var middle := (corners[0] + corners[1] + corners[2]) / 3.0
	var tone := (hash(Vector2i(roundi(middle.x), roundi(middle.y))) & 0xff) / 255.0
	var normal := _upward(corners[0], corners[1], corners[2])
	normal.y = -normal.y
	var halfway := (pit.radius + BASE) * 0.5
	var gaps: Array[Vector2] = []
	var light := 0.5
	for corner: Vector3 in corners:
		gaps.append(relief.off(pit, _origin + Vector2(corner.x, corner.y)))
		if gaps[-1].length() > halfway:
			light = 0.5 - 0.5 * relief.off(pit, _origin + Vector2(middle.x, middle.y)).normalized().dot(LAMP)
	for i: int in 3:
		points.append(corners[i])
		normals.append(normal)
		tones.append(Vector2(tone, _even(_cliffs, Vector2(corners[i].x, corners[i].y))))
		edges.append(Vector2(8.0 if above else 4.0, 1.0 if gaps[i].length() < halfway else above))
		kinds.append(Color(0.5 + gaps[i].x / 128.0, 0.5 + gaps[i].y / 128.0, light))


# The sides and floors of the pits that have only just opened. They're the same as when the ground has been built anew, except
# that the sides go on past the edge. The shader cuts them off there.
func _line() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tones := PackedVector2Array()
	var edges := PackedVector2Array()
	var kinds := PackedColorArray()
	for one: Fresh in _fresh:
		var at := one.pit.at - _origin
		var dice := hash(Vector2i(one.pit.at))
		var lean := (dice & 0xff) / 255.0
		var above := -OVER / (one.pit.radius - BASE)
		var upper: Array[Vector3] = []
		var lower: Array[Vector3] = []
		for side: int in CORNERS + 1:
			var way := Vector2.from_angle(TAU * (side % CORNERS + lean) / CORNERS)
			var edge := one.pit.radius - 1.5 + (dice >> side % CORNERS * 2 & 3)
			var high := _even(relief.heights, at + way * edge)
			var spot := at + way * (edge + OVER)
			upper.append(Vector3(spot.x, spot.y, high + (high - one.pit.bottom) * OVER / (edge - BASE)))
			spot = at + way * BASE
			lower.append(Vector3(spot.x, spot.y, one.pit.bottom))
		for side: int in CORNERS:
			_dip(one.pit, [upper[side], upper[side + 1], lower[side]], above, points, normals, tones, edges, kinds)
			_dip(one.pit, [upper[side + 1], lower[side + 1], lower[side]], above, points, normals, tones, edges, kinds)
			_dip(one.pit, [lower[side], lower[side + 1], Vector3(at.x, at.y, one.pit.bottom)], above, points, normals, tones, edges, kinds)
	_open()
	_shaft.visible = not _fresh.is_empty()
	if _fresh:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _pack(points, normals, tones, edges, kinds))
		_shaft.multimesh.mesh = mesh


# How wide the holes above those are by now, and the line round them.
func _open() -> void:
	var wells := PackedVector4Array()
	for one: Fresh in _fresh:
		var left := maxf(0.0, 1.0 - one.age / CAVES)
		wells.append(Vector4(one.pit.at.x - _origin.x, one.pit.at.y - _origin.y, one.pit.radius * (1.0 - left * left),
				BOLD * maxf(0.0, 1.0 - one.age / THINS)))
	wells.resize(WELLS)
	_ink.set_shader_parameter(&"wells", wells)


# Which way a facet looks, if that's up rather than down.
static func _upward(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var normal := (b - a).cross(c - a).normalized()
	return -normal if normal.z < 0.0 else normal


# Which way the cliff goes down around a place. That goes by more of it than the one facet, so a side doesn't change its
# mind halfway along.
func _downhill(at: Vector2, normal: Vector3) -> Vector2:
	var way := Vector2(_even(_cliffs, at + Vector2.LEFT * WIDE) - _even(_cliffs, at + Vector2.RIGHT * WIDE), _even(_cliffs, at + Vector2.UP * WIDE) - _even(_cliffs, at + Vector2.DOWN * WIDE))
	return (way / (2.0 * WIDE) + Vector2(normal.x, normal.y) * 0.35).normalized()


# Everything that has been built comes up at the same moment, but not before a pit has caved in all the way.
func _show() -> void:
	if _fresh.any(func(one: Fresh) -> bool: return one.due and one.age < THINS):
		_jobs.append(_show)
		return
	if _fresh:
		_fresh = _fresh.filter(func(one: Fresh) -> bool: return not one.due)
		_line()
	for index: int in _built:
		var arrays: Array = _built[index]
		var mesh := ArrayMesh.new()
		if arrays[Mesh.ARRAY_VERTEX]:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_pieces[index].multimesh.mesh = mesh
	_built.clear()
	for area: Rect2i in _mended:
		_keep(area)
	_mended.clear()
	if not shown:
		shown = true
		_dig()
	else:
		_print()


# A number for every corner of a grid, as a picture for the shader.
static func _paint(grid: PackedFloat32Array, size: Vector2i) -> Image:
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, grid.to_byte_array())
	image.convert(Image.FORMAT_RH)
	return image


func _make_piece() -> MultiMeshInstance3D:
	var laps := MultiMesh.new()
	laps.transform_format = MultiMesh.TRANSFORM_3D
	laps.use_colors = true
	laps.use_custom_data = true
	laps.instance_count = _laps.size()
	laps.visible_instance_count = NEAR_LAPS
	for i: int in _laps.size():
		laps.set_instance_color(i, Color.WHITE)
		laps.set_instance_custom_data(i, Color(-_laps[i].y, 0, 0, 0))
	var piece := MultiMeshInstance3D.new()
	piece.multimesh = laps
	piece.material_override = _ink
	piece.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(piece)
	return piece


static func _order_laps() -> Array[Vector2i]:
	var near: Array[Vector2i] = []
	var far: Array[Vector2i] = []
	for y: int in range(-4, 2):
		for x: int in range(-2, 3):
			(near if absi(x) < 2 and y > -2 else far).append(Vector2i(x, y))
	near.append_array(far)
	return near


static func _order_steps() -> Array[Vector2i]:
	var steps: Array[Vector2i] = []
	var most := int(BEHIND)
	for y: int in range(-most, most + 1):
		for x: int in range(-most, most + 1):
			if Vector2(x, y).length() < BEHIND:
				steps.append(Vector2i(x, y))
	steps.sort_custom(func(one: Vector2i, other: Vector2i) -> bool: return one.length_squared() < other.length_squared())
	return steps


# Where a river could go: over low ground, away from the hills if there's room, and never straight for long. It runs across
# the map, or down it if there was no way across.
func _plan_river(down: bool) -> void:
	_lanes = null
	if _way:
		return
	_flow = Vector2i(0, _grid.y) if down else Vector2i(_grid.x, 0)
	_cost = INF
	var rough := FastNoiseLite.new()
	rough.seed = _arena.map_seed
	rough.frequency = 0.06
	_lanes = AStarGrid2D.new()
	_lanes.region = Rect2i(Vector2i.ZERO, _grid / STRIDE)
	_lanes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_lanes.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_lanes.update()
	var heights := relief.heights
	for row: int in range(0, _grid.y, STRIDE):
		var line := row * _grid.x
		var above := posmod(row - CLEAR, _grid.y) * _grid.x
		var below := posmod(row + CLEAR, _grid.y) * _grid.x
		for column: int in range(0, _grid.x, STRIDE):
			var here := heights[line + column]
			var spot := Vector2i(column, row) / STRIDE
			if here > SHORE:
				_lanes.set_point_solid(spot)
				continue
			var near := maxf(maxf(heights[line + posmod(column - CLEAR, _grid.x)], heights[line + posmod(column + CLEAR, _grid.x)]), maxf(heights[above + column], heights[below + column]))
			var bend := 0.5 + 0.5 * rough.get_noise_2dv(spot)
			_lanes.set_point_weight_scale(spot, 1.0 + here * 3.0 + minf(near, 24.0) * 1.2 + 9.0 * bend * bend)
	for pit: Relief.Pit in relief.pits:
		for spot: Vector3i in _around(pit, DAM + REACH.x * CELL):
			_lanes.set_point_solid(Vector2i(spot.x, spot.y))


# It has to come out of the map in the same place where it comes in on the other side. Try a share of those.
func _try_river(part: int, parts: int) -> void:
	if not _lanes:
		return
	var size := _lanes.region.size
	var down := _flow.y > 0
	var count := size.x if down else size.y
	for i: int in range(count * part / parts, count * (part + 1) / parts):
		var from := Vector2i(i, 0) if down else Vector2i(0, i)
		var to := Vector2i(i, size.y - 1) if down else Vector2i(size.x - 1, i)
		if _lanes.is_point_solid(from) or _lanes.is_point_solid(to):
			continue
		var way := _lanes.get_id_path(from, to)
		var price := 0.0
		for spot: Vector2i in way:
			price += _lanes.get_point_weight_scale(spot)
		if way and price < _cost:
			_way = way
			_cost = price


# It goes in straight pieces, like everything else here, and is wider in one place than in another.
func _bend_river() -> void:
	_lanes = null
	if not _way:
		return
	var line := PackedVector2Array(_way)
	var count := line.size()
	var lap := Vector2(_flow / STRIDE)
	for turn: int in 2:
		var smooth := PackedVector2Array()
		for i: int in count:
			var sum := Vector2.ZERO
			for j: int in range(-3, 4):
				sum += line[posmod(i + j, count)] + lap * floorf(float(i + j) / count)
			smooth.append(sum / 7.0)
		line = smooth
	var wide := FastNoiseLite.new()
	wide.seed = _arena.map_seed
	wide.frequency = 0.03
	var pieces := maxi(roundi(count / 4.5), 3)
	var spots := PackedVector2Array()
	for i: int in pieces:
		spots.append(_down_from(line[i * count / pieces] * STRIDE))
	# A straight piece may cut across the foot of a hill, so it bends round that.
	for i: int in range(pieces - 1, -1, -1):
		var next := spots[i + 1] if i + 1 < pieces else spots[0] + Vector2(_flow)
		var middle := (spots[i] + next) * 0.5
		var pit := relief.pit_at(_origin + middle * CELL, DAM + REACH.x * CELL)
		if _even(relief.heights, middle * CELL) > SHORE:
			spots.insert(i + 1, _down_from(middle))
		elif pit:
			var off := relief.off(pit, _origin + middle * CELL)
			spots.insert(i + 1, middle + off.normalized() * (pit.radius + DAM + REACH.y * CELL - off.length()) / CELL)
	for i: int in spots.size():
		var at := spots[i]
		# Between two hills it gets narrow.
		var room := CELL
		for side: int in 8:
			var way := Vector2.from_angle(TAU * side / 8)
			var free := 1.0
			while free < room and _even(relief.heights, (at + way * free) * CELL) < SHORE:
				free += 0.5
			room = minf(room, free)
		for pit: Relief.Pit in relief.pits:
			room = minf(room, (relief.off(pit, _origin + at * CELL).length() - pit.radius - DAM) / CELL)
		_bends.append(Vector3(at.x, at.y, clampf(minf(REACH.y + 1.3 * wide.get_noise_1d(i * 40.0), room - 0.5), REACH.x, REACH.z)))


# The nearest low ground, in cells.
func _down_from(at: Vector2) -> Vector2:
	for i: int in 12:
		if _even(relief.heights, at * CELL) < 3.0:
			break
		var up := relief.slope(_origin + at * CELL)
		if not up:
			break
		at -= up.normalized() * 0.75
	return at


# How far each corner is from the middle of a share of it, where 1 is the bank. Every other one will do.
func _fill_river(part: int, parts: int) -> void:
	var size := _grid / STRIDE
	if part == 0:
		_banks.resize(size.x * size.y)
		_banks.fill(9.0)
	var count := _bends.size()
	for i: int in range(count * part / parts, count * (part + 1) / parts):
		var a := _bends[i]
		var b := _bends[(i + 1) % count]
		if i == count - 1:
			b += Vector3(_flow.x, _flow.y, 0)
		var from := Vector2(a.x, a.y)
		var to := Vector2(b.x, b.y)
		var length := maxf(from.distance_to(to), 0.01)
		var near := Rect2(from, Vector2.ZERO).expand(to).grow(BANKS)
		for row: int in range(floori(near.position.y / STRIDE), ceili(near.end.y / STRIDE) + 1):
			for column: int in range(floori(near.position.x / STRIDE), ceili(near.end.x / STRIDE) + 1):
				var spot := Vector2(column, row) * STRIDE
				var middle := Geometry2D.get_closest_point_to_segment(spot, from, to)
				var index := posmod(row, size.y) * size.x + posmod(column, size.x)
				_banks[index] = minf(_banks[index], middle.distance_to(spot) / lerpf(a.z, b.z, from.distance_to(middle) / length))


# A pit has dry ground all round it, even one that opens in the middle of the river.
func _dam() -> void:
	_dammed = relief.pits.size()
	if not _bends:
		return
	for pit: Relief.Pit in relief.pits:
		for spot: Vector3i in _around(pit, DAM + SILTS):
			var index := spot.y * (_grid.x / STRIDE) + spot.x
			_banks[index] = maxf(_banks[index], 1.0 + (DAM - spot.z) / SILTS)


# The places where the river could be that are this near to a pit, and how far each one is from its edge, in pixels.
func _around(pit: Relief.Pit, room: float) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var size := _grid / STRIDE
	var middle := (pit.at - _origin) / (CELL * STRIDE)
	var reach := (pit.radius + room) / (CELL * STRIDE)
	for y: int in range(ceili(middle.y - reach), floori(middle.y + reach) + 1):
		for x: int in range(ceili(middle.x - reach), floori(middle.x + reach) + 1):
			var away := middle.distance_to(Vector2(x, y))
			if away < reach:
				found.append(Vector3i(posmod(x, size.x), posmod(y, size.y), roundi(away * CELL * STRIDE - pit.radius)))
	return found


func _show_river() -> void:
	var size := _grid / STRIDE if river and _bends else Vector2i.ONE
	var far := _banks if river and _bends else PackedFloat32Array([9.0])
	_ink.set_shader_parameter(&"banks", ImageTexture.create_from_image(_paint(far, size)))
	_ink.set_shader_parameter(&"stream", Vector2(_flow.sign()))
