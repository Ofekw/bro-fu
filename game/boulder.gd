## A piece of rock that's been shot loose. It shakes for a moment and then comes down. Whatever of it
## runs into something is ground off, until there's nothing left. While it shakes it's still part of
## the ground. After that nothing stands on it, but shots hit it, and it knocks out whoever it comes
## down on.
extends RefCounted

const Cracks = preload("res://game/cracks.gd")
const Ground = preload("res://game/ground.gd")
const CELL := Ground.CELL

## A piece with fewer cells than this crumbles on the spot.
const LEAST := 12
const TOP_SPEED := 920.0
# How far it shakes to either side, from when it comes loose to when it lets go, and how often a second.
const SHAKE := Vector2(1.0, 3.5)
const SHAKES := 15.0

## The piece by itself, on a grid as big as the map's. Its origin moves as it falls.
var rock: Ground
## The cells it still has, by where they were in the map, and how many it had to begin with.
var cells: PackedInt32Array
var whole: int
## Whoever shot it loose, or -1.
var digger: int
## The cracks it had before that, if it's part of an island that had been hit already.
var old: Cracks
## How much longer it shakes, and how long that was to begin with.
var wait: float
var warning: float
## How fast it's going down, how far it went this tick and how far since it came loose. All three are
## below zero when it falls up.
var speed := 0.0
var step := 0.0
var fallen := 0.0
## The cells that were ground off it this tick, and how far it had come since the last time.
var lost: PackedInt32Array
var clear := INF
## Ledges that hung inside it from the start. They don't hold it.
var inside: Array[RefCounted] = []
## A bit for everyone it can't hurt any more.
var struck := 0
## The cells with none of its own right below them, and right above.
var soles: PackedInt32Array
var crowns: PackedInt32Array
## How it breaks up, for whoever draws it. The first to ask does so before it has moved.
var cracks: Cracks:
	get:
		if not cracks:
			# The same ones light up, so everyone can see what the second hit did.
			if old:
				cracks = old.again(rock, cells, _cut())
			if not cracks or not cracks.lines:
				cracks = Cracks.new(rock, cells, _cut())
		return cracks

var falling: bool:
	get: return wait <= 0

var _area: Rect2i
var _level: float
var _travelled := 0.0
# How many rows down from where it started each of its soles meets rock, or up for its crowns, and whether that's
# the piece itself, which goes down along with it. Both stay the same until someone digs or part of it goes.
var _drops: PackedInt32Array
var _own: PackedByteArray
var _known := Vector3i.ZERO


func _init(ground: Ground, piece: PackedInt32Array, by: int) -> void:
	rock = Ground.new(ground.origin, ground.columns, ground.rows)
	rock.tipped = ground.tipped
	rock.upended = ground.upended
	rock.holes = ground.holes.duplicate()
	for index: int in piece:
		rock.cells[index] = ground.cells[index]
	cells = piece
	whole = cells.size()
	digger = by
	var island := ground.island_of(piece[0])
	if island:
		old = island.cracks
	# The bigger it is, the longer it takes to make up its mind.
	warning = clampf(0.36 + whole / 700.0, 0.4, 0.8)
	wait = warning
	_level = rock.origin.y
	look()


## Blast a hole in it and return how many cells went.
func dig(centre: Vector2, radius: float, shares: Array[float]) -> int:
	var gone := rock.dig(centre, radius, shares)
	if gone:
		# Holes are kept like the cells are, by where they'd be if it had never moved.
		rock.holes[-1].at.y -= fallen
		look()
	return gone


## Cut a box out of it.
func carve(area: Rect2) -> void:
	if rock.carve(area):
		look()


## The box round it, wherever it is now. It can reach past the edges of the map.
func box() -> Rect2:
	return Rect2(rock.corner(_area.position.x, _area.position.y), _area.size * CELL)


## How far to draw it to one side while it shakes, in pixels. It shakes harder and harder.
func shiver() -> float:
	if wait <= 0:
		return 0.0
	var age := warning - wait
	return sin(age * TAU * SHAKES) * lerpf(SHAKE.x, SHAKE.y, age / warning)


## Half of how wide a crack is at one of its points by now, in pixels. They run through the piece first,
## and then open up until it lets go.
func gap(line: Cracks.Line, point: int) -> float:
	var age := warning - maxf(0.0, wait)
	return line.open(point, age * Cracks.SPEED) * lerpf(0.6, 1.0, age / warning)


## Move it down or up, and grind off whatever has run into the ground, once about half of a cell is
## in there. Returns how far the piece has come in all.
func move(by: float, ground: Ground) -> float:
	lost.clear()
	step = by
	fallen += by
	rock.origin.y = _level + fallen
	_travelled += absf(by)
	var edge := soles if by > 0 else crowns
	var behind := -ground.columns if by > 0 else ground.columns
	var all := ground.cells.size()
	var at := roundi((fallen - by) / CELL)
	var to := roundi(fallen / CELL)
	while at != to:
		at += signi(to - at)
		for i: int in edge.size():
			while rock.cells[edge[i]] and ground.cells[posmod(edge[i] + at * ground.columns, all)]:
				_lose(edge[i])
				edge[i] = posmod(edge[i] + behind, all)
	return _travelled


## The same for a ledge, which has moved by this much itself.
func rub(ledge: Rect2, by: float) -> void:
	var face := ledge.position.y if step > 0 else ledge.end.y
	var now := (face - rock.origin.y) / CELL - 0.5
	var then := (face - by - rock.origin.y + step) / CELL - 0.5
	var first := ceili((ledge.position.x - rock.origin.x) / CELL - 0.5)
	var last := floori((ledge.end.x - rock.origin.x) / CELL - 0.5)
	for row: int in range(floori(now) + 1, floori(then) + 1) if step > 0 else range(ceili(then), ceili(now)):
		for column: int in range(first, last + 1):
			var index := posmod(row, rock.rows) * rock.columns + posmod(column, rock.columns)
			if rock.cells[index]:
				_lose(index)


## Where it comes down, for each of its columns from the left: how high the floor is there, and how far the
## rock over it falls in all. Both are INF where it doesn't land. Down is 1, or -1 if it falls up. Ledges are
## the ones in its way.
func landing(ground: Ground, ledges: Array[Rect2], down: float) -> PackedVector2Array:
	var spots := PackedVector2Array()
	spots.resize(_area.size.x)
	spots.fill(Vector2.INF)
	var lap := Vector2(ground.columns, ground.rows) * CELL
	var edge := soles if down > 0 else crowns
	_look_down(edge, ground, int(down))
	for i: int in edge.size():
		var column := posmod(edge[i] % ground.columns - _area.position.x, ground.columns)
		var row := posmod(edge[i] / ground.columns - _area.position.y, ground.rows)
		var face := _level + (_area.position.y + row + int(down > 0)) * CELL
		var middle := rock.origin.x + (_area.position.x + column + 0.5) * CELL
		var fall := float(_drops[i] * CELL)
		var lands := not _own[i]
		for ledge: Rect2 in ledges:
			if fposmod(middle - ledge.position.x, lap.x) > ledge.size.x:
				continue
			var top := ledge.position.y if down > 0 else ledge.end.y
			var gap := fallen * down - CELL * 0.5
			gap += fposmod((top - face) * down - gap, lap.y)
			if gap < fall:
				fall = gap
				lands = true
		if lands:
			spots[column] = Vector2(face + fall * down, fall)
	return spots


## Take stock of what's left of it.
func look() -> void:
	var left := PackedInt32Array()
	var all := rock.cells.size()
	soles.clear()
	crowns.clear()
	for index: int in cells:
		if not rock.cells[index]:
			continue
		left.append(index)
		if not rock.cells[(index + rock.columns) % all]:
			soles.append(index)
		if not rock.cells[posmod(index - rock.columns, all)]:
			crowns.append(index)
	cells = left
	_area = rock.around(cells)


func _look_down(edge: PackedInt32Array, ground: Ground, down: int) -> void:
	var now := Vector3i(ground.edits, cells.size(), down)
	if _known == now:
		return
	_known = now
	_drops.clear()
	_own.clear()
	var all := ground.cells.size()
	var way := down * ground.columns
	var sunk := roundi(fallen / CELL)
	for index: int in edge:
		var at := posmod(index + way, all)
		var rows := sunk * down
		while not rock.cells[at]:
			var there := posmod(at + sunk * ground.columns, all)
			# Rock that's loose as well will be gone by then. A round stone won't.
			if ground.cells[there] and (not ground.loose[there] or ground.cells[there] == Ground.STONE):
				break
			at = posmod(at + way, all)
			rows += 1
		_drops.append(rows)
		_own.append(int(rock.cells[at] != Ground.AIR))


# The hole that cut it loose, which is the last one that touches it.
func _cut() -> Vector2:
	for i: int in range(rock.holes.size() - 1, -1, -1):
		var hole := rock.holes[i]
		if rock.hits(Rect2(hole.at, Vector2.ZERO).grow(hole.radius + CELL * 0.5)):
			return hole.at
	return box().get_center()


func _lose(index: int) -> void:
	rock.cells[index] = Ground.AIR
	lost.append(index)
