## How a piece of rock breaks up before it comes down: cracks that start where it was shot, branch, and
## run to its far ends. They're only there to be seen. The same piece always cracks the same way.
extends RefCounted

const Ground = preload("res://game/ground.gd")
const CELL := Ground.CELL

# Cracks turn at the knots of a net over the piece. This is how many cells apart those are, how many
# cells a piece needs before they're one further, and how far off its spot a knot can be, as a share.
const MESH := 2
const LARGE := 300
const STRAY := 0.38
# How many knots a crack keeps clear of the others.
const APART := 1
# How fast they spread, in pixels a second, and how much of the end is pointed.
const SPEED := 2400.0
const TIP := 30.0
# They run on past their last knot for up to this far, to where the piece ends.
const BURST := 24.0
# Half of how wide they are where they start, in a small piece and in a large one.
const GIRTH := Vector2(4.4, 7.4)
const BRANCH := 0.68
const AROUND: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1),
]


## One crack, point by point, from where it starts to its tip.
class Line:
	## Where it runs, in pixels, with the piece where it hung before it fell.
	var points := PackedVector2Array()
	## Which way its sides lie at each point, half of how wide it is there, and how far it has spread by then.
	var sides := PackedVector2Array()
	var girth := PackedFloat32Array()
	var reach := PackedFloat32Array()
	## The cell each point is in. Both ends lie just outside the rock, so they have the cell next to them.
	var cells := PackedInt32Array()

	## Half of how wide it is at a point once it has spread this far. It's 0 where it hasn't come yet.
	func open(i: int, spread: float) -> float:
		return girth[i] * clampf((spread - reach[i]) / TIP, 0.0, 1.0)


var lines: Array[Line] = []
## The part of the map they're in, in pixels.
var box: Rect2


## The ones in an island that's been hit. They stay as they are for as long as it hangs there.
static func of(rock: Ground, island: Ground.Island) -> RefCounted:
	if not island.cracks:
		island.cracks = new(rock, island.cells, island.hole)
	return island.cracks


## For these cells of the rock, starting from a hole in it.
func _init(rock: Ground = null, piece := PackedInt32Array(), hole := Vector2.ZERO) -> void:
	if piece.is_empty():
		return
	var area := rock.around(piece)
	box = Rect2(rock.corner(area.position.x, area.position.y), Vector2(area.size) * CELL)
	var mesh := MESH if piece.size() < LARGE else MESH + 1
	var wide := ceili(float(area.size.x) / mesh)
	var tall := ceili(float(area.size.y) / mesh)
	var full := PackedByteArray()
	full.resize(wide * tall)
	for index: int in piece:
		var across := posmod(index % rock.columns - area.position.x, rock.columns) / mesh
		full[posmod(index / rock.columns - area.position.y, rock.rows) / mesh * wide + across] += 1
	var random := RandomNumberGenerator.new()
	random.seed = hash([piece[0], piece.size()])
	var from := _beside(hole, rock)
	# Only knots with enough rock round them count. The first is the one nearest to the hole.
	var knots := PackedVector2Array()
	var root := -1
	for knot: int in full.size():
		var middle := box.position + (Vector2(knot % wide, knot / wide) + Vector2(0.5, 0.5)) * mesh * CELL
		var off := Vector2(random.randf_range(-STRAY, STRAY), random.randf_range(-STRAY, STRAY)) * mesh * CELL
		full[knot] = int(full[knot] * 4 >= mesh * mesh * 3)
		# If there's no rock on that side of it, there is on the other.
		knots.append(middle + (off if rock.at(middle + off) else -off))
		if full[knot] and (root < 0 or knots[knot].distance_squared_to(from) < knots[root].distance_squared_to(from)):
			root = knot
	if root < 0:
		return
	# The shortest way from there to every other knot, taking turns where there are several.
	var steps := PackedInt32Array()
	var before := PackedInt32Array()
	steps.resize(full.size())
	steps.fill(-1)
	before.resize(full.size())
	steps[root] = 0
	var found := PackedInt32Array([root])
	var next := 0
	while next < found.size():
		var knot := found[next]
		next += 1
		for way: Vector2i in AROUND:
			var x := knot % wide + way.x
			var y := knot / wide + way.y
			if x < 0 or x >= wide or y < 0 or y >= tall or not full[y * wide + x]:
				continue
			var there := y * wide + x
			if steps[there] < 0:
				steps[there] = steps[knot] + 1
				before[there] = knot
				found.append(there)
			elif steps[there] == steps[knot] + 1 and random.randf() < 0.4:
				before[there] = knot
	# From the farthest one in, a crack for whatever isn't near one yet. It runs back until it meets one.
	var near := PackedByteArray()
	near.resize(full.size())
	var used := PackedByteArray()
	used.resize(full.size())
	var girth := _girth(piece)
	var longest := maxi(1, steps[found[-1]])
	for i: int in range(found.size() - 1, -1, -1):
		var tip := found[i]
		if near[tip]:
			continue
		var line := Line.new()
		var knot := tip
		while true:
			line.points.append(knots[knot])
			line.reach.append(steps[knot] * mesh * CELL)
			line.girth.append(girth * (1.0 - 0.6 * steps[knot] / longest) * (BRANCH if lines else 1.0))
			if used[knot]:
				break
			used[knot] = 1
			for y: int in range(maxi(0, knot / wide - APART), mini(tall, knot / wide + APART + 1)):
				for x: int in range(maxi(0, knot % wide - APART), mini(wide, knot % wide + APART + 1)):
					near[y * wide + x] = 1
			if knot == root:
				# The first one opens at the rim of the hole.
				line.points.append(_edge(rock, knots[root], from, 4 * mesh * CELL))
				line.reach.append(0.0)
				line.girth.append(girth)
				break
			knot = before[knot]
		if line.points.size() < 2:
			continue
		var end := _edge(rock, line.points[0], line.points[0] * 2 - line.points[1], BURST)
		line.reach.insert(0, line.reach[0] + end.distance_to(line.points[0]))
		line.points.insert(0, end)
		line.girth.insert(0, 0.0)
		_finish(line, rock)
		lines.append(line)


## The ones that run through a piece that has come out of this rock, but spreading from another hole,
## with one more to join them to it.
func again(rock: Ground, piece: PackedInt32Array, hole: Vector2) -> RefCounted:
	var fresh := new()
	var area := rock.around(piece)
	fresh.box = Rect2(rock.corner(area.position.x, area.position.y), Vector2(area.size) * CELL)
	var from: Vector2 = fresh._beside(hole, rock)
	# Where the nearest of them is, and half of how wide it is there.
	var near := Vector2.INF
	var girth := 0.0
	for line: Line in lines:
		var copy := Line.new()
		copy.sides = line.sides
		copy.girth = line.girth
		copy.cells = line.cells
		var through := false
		for i: int in line.points.size():
			copy.points.append(fresh._beside(line.points[i], rock))
			copy.reach.append(copy.points[i].distance_to(from))
			if not i or not rock.cells[line.cells[i]] or not rock.cells[line.cells[i - 1]]:
				continue
			through = true
			for end: int in [i - 1, i]:
				if copy.reach[end] < near.distance_to(from) and rock.at(copy.points[end]):
					near = copy.points[end]
					girth = copy.girth[end]
		if through:
			fresh.lines.append(copy)
	if near.is_finite():
		fresh._join(near, girth, from, piece, rock)
	return fresh


# A crack from the edge of a hole to a point on another one, if there's rock between them.
func _join(near: Vector2, girth: float, from: Vector2, piece: PackedInt32Array, rock: Ground) -> void:
	var rim := _edge(rock, near, from, near.distance_to(from))
	if near.distance_to(rim) < CELL:
		return
	var random := RandomNumberGenerator.new()
	random.seed = hash([piece[0], piece.size()])
	var line := Line.new()
	var parts := maxi(2, roundi(near.distance_to(rim) / (MESH * CELL)))
	for i: int in parts + 1:
		var point := near.lerp(rim, float(i) / parts)
		var off := near.direction_to(rim).orthogonal() * random.randf_range(-STRAY, STRAY) * MESH * CELL
		if i % parts and rock.at(point + off):
			point += off
		line.points.append(point)
		line.reach.append(point.distance_to(from))
		line.girth.append(lerpf(girth, _girth(piece), float(i) / parts))
	_finish(line, rock)
	lines.insert(0, line)


# Half of how wide they are where they start.
func _girth(piece: PackedInt32Array) -> float:
	return lerpf(GIRTH.x, GIRTH.y, minf(1.0, piece.size() / 400.0))


# Where a point is on the lap of the map that they're on.
func _beside(point: Vector2, rock: Ground) -> Vector2:
	var lap := Vector2(rock.columns, rock.rows) * CELL
	return point - ((point - box.get_center()) / lap).round() * lap


# Where the rock ends on the way from one point to another, no further than this.
func _edge(rock: Ground, from: Vector2, to: Vector2, limit: float) -> Vector2:
	var step := from.direction_to(to) * CELL * 0.5
	var at := from
	while step and rock.at(at) and from.distance_to(at) < limit:
		at += step
	return at


# Turn it round, so it starts where it should, and work out the rest.
func _finish(line: Line, rock: Ground) -> void:
	line.points.reverse()
	line.reach.reverse()
	line.girth.reverse()
	var last := line.points.size() - 1
	for i: int in last + 1:
		var cell := rock.cell_at(line.points[clampi(i, 1, last - 1)])
		line.cells.append(posmod(cell.y, rock.rows) * rock.columns + posmod(cell.x, rock.columns))
		var into := line.points[maxi(0, i - 1)].direction_to(line.points[maxi(1, i)])
		var out := line.points[mini(last - 1, i)].direction_to(line.points[mini(last, i + 1)])
		var side := (into + out).normalized().orthogonal()
		# Sharp corners stick out a little further.
		line.sides.append(side * minf(1.5, 1.0 / maxf(0.1, absf(side.dot(into.orthogonal())))))
