extends RefCounted
## Traces the edge of the ground: from square cells to straight lines with rock on their right.
##
## Lines pass halfway between cells, so they keep within half a cell of whatever stops you.
## The stairs the cells leave are straightened and blasts come out round. The ground is traced
## in blocks. Neighbours share a row of cells and their lines meet at points that never depend
## on the rest of the block, so after a blast only the blocks it touched need tracing again.

# In the cells to trace, INSIDE marks what the line goes round. The other bits say what kind of
# cell it is, inside or out, and every step of a line carries the bits of the cells beside it.
const INSIDE := 1
const DUG := 2
const HOLLOW := 4

const HALF := 4.0
# How far a line may stray from the cells, in pixels: along ground to stand on, along slopes and
# sides, which look better in fewer and bigger facets, and round a blast.
const SLACK := 1.6
const STEEP := 4.6
const ROUND := 1.2
# An edge a blast made this close to its rim moves onto it.
const SNAP := 5.0
# Long steps break at the same places on every map, so a blast never moves a far-off facet.
const STRIDE := 48.0
# How far corners may stretch outward, as a share of the distance the sides move.
const MITRE := 1.5

# How lines cross the square between four cells, by which of them are inside: 1 for top left,
# then 2, 4 and 8 clockwise. Pairs of its sides, in and out: 0 top, 1 right, 2 bottom, 3 left.
const TURNS: Array[Array] = [
	[], [0, 3], [1, 0], [1, 3], [2, 1], [0, 1, 2, 3], [2, 0], [2, 3],
	[3, 2], [0, 2], [3, 0, 1, 2], [1, 2], [3, 1], [0, 1], [3, 0], [],
]


## One line. A loop ends on the point it starts from.
class Edge:
	var points := PackedVector2Array()
	## The way out into the air at each point. It's longer than 1 at corners, so that moving every
	## point along it by some distance moves every side by that distance.
	var outward := PackedVector2Array()
	## What kind of cells each step runs between, so there is one fewer than there are points.
	var marks := PackedByteArray()
	## The same for each point by itself. Where two blocks meet they agree about the point, but not
	## about the steps on either side of it.
	var bits := PackedByteArray()


## Trace a block of cells, "wide" of them to a row. "corner" is where the first one's top left
## corner is, and each blast is a centre and a radius. All of it is in pixels, y down.
static func trace(cells: PackedByteArray, wide: int, corner: Vector2, blasts: Array[Vector3] = []) -> Array[Edge]:
	# Every line runs through a grid of points half a cell apart.
	var across := wide * 2 - 1
	var next := PackedInt32Array()
	next.resize(across * (cells.size() / wide * 2 - 1))
	next.fill(-1)
	var entered := PackedByteArray()
	entered.resize(next.size())
	var starts := PackedInt32Array()
	var sides: Array[int] = [1, across + 2, across * 2 + 1, across]
	for row: int in cells.size() / wide - 1:
		var above := row * wide
		var below := above + wide
		var left := (cells[above] & INSIDE) | (cells[below] & INSIDE) << 3
		for column: int in range(1, wide):
			var right := (cells[above + column] & INSIDE) << 1 | (cells[below + column] & INSIDE) << 2
			var turn: Array = TURNS[left | right]
			left = right >> 1 & 1 | (right & 4) << 1
			for i: int in range(0, turn.size(), 2):
				var place := row * 2 * across + (column - 1) * 2
				var from := place + sides[turn[i]]
				var to := place + sides[turn[i + 1]]
				next[from] = to
				entered[to] = 1
				starts.append(from)
	var edges: Array[Edge] = []
	# Lines that cross the block, from where they come in. Whatever is left goes round in loops.
	for loops: bool in [false, true]:
		for start: int in starts:
			if next[start] < 0 or (entered[start] and not loops):
				continue
			var path := PackedInt32Array([start])
			var at := start
			while next[at] >= 0:
				var to := next[at]
				next[at] = -1
				at = to
				path.append(at)
			edges.append(_draw(path, across, cells, wide, corner, blasts))
	return edges


static func _draw(path: PackedInt32Array, across: int, cells: PackedByteArray, wide: int, corner: Vector2, blasts: Array[Vector3]) -> Edge:
	var points := PackedVector2Array()
	var marks := PackedByteArray()
	var ends: Array[Vector2] = []
	for i: int in path.size():
		var x := path[i] % across
		var y := path[i] / across
		# The two cells this point lies between, side by side or one above the other.
		var first := (y >> 1) * wide + (x >> 1)
		var second := first + (1 if x & 1 else wide)
		var point := corner + Vector2(x + 1, y + 1) * HALF
		var out := Vector2.RIGHT if x & 1 else Vector2.DOWN
		if cells[second] & INSIDE:
			out = -out
		var mark := (cells[first] | cells[second]) & ~INSIDE
		if mark & DUG:
			for blast: Vector3 in blasts:
				var gap := point - Vector2(blast.x, blast.y)
				var length := gap.length()
				if length > 1.0 and absf(length - blast.z) < SNAP:
					point -= gap * (1.0 - blast.z / length)
					out = -gap / length
					break
		points.append(point)
		marks.append(mark)
		if i == 0 or i == path.size() - 1:
			ends.append(out)
	var edge := Edge.new()
	edge.points.append(points[0])
	edge.bits.append(marks[0])
	# Straighten each stretch between two changes of kind by itself, so the change keeps its corner.
	var from := 0
	for i: int in range(1, points.size()):
		var mark := marks[i - 1] | marks[i]
		if i + 1 < points.size() and marks[i] | marks[i + 1] == mark:
			continue
		var kept: Array[int] = []
		_straighten(points, from, i, mark & DUG, kept)
		for at: int in kept:
			_step(edge, points[at], mark, marks[at])
		from = i
	_aim(edge, ends)
	return edge


# Which points to keep so that no other strays too far from the line.
static func _straighten(points: PackedVector2Array, from: int, to: int, dug: int, kept: Array[int]) -> void:
	var start := points[from]
	var way := points[to] - start
	var length := way.length()
	var worst := ROUND if dug else SLACK
	if not dug and length > 0.01:
		worst = lerpf(SLACK, STEEP, minf(absf(way.y) / length * 2.5, 1.0))
	var corner := -1
	for i: int in range(from + 1, to):
		var gap := points[i] - start
		var off := absf(way.cross(gap)) / length if length > 0.01 else gap.length()
		if off > worst:
			worst = off
			corner = i
	if corner < 0:
		kept.append(to)
		return
	_straighten(points, from, corner, dug, kept)
	_straighten(points, corner, to, dug, kept)


static func _step(edge: Edge, to: Vector2, mark: int, bits: int) -> void:
	var from := edge.points[-1]
	var way := to - from
	var axis := 0 if absf(way.x) >= absf(way.y) else 1
	if absf(way[axis]) > STRIDE * 1.4:
		var side := signf(way[axis])
		var at := (floorf(from[axis] * side / STRIDE) + 1.0) * STRIDE * side
		while (to[axis] - at) * side > STRIDE * 0.2:
			if (at - from[axis]) * side > STRIDE * 0.2:
				edge.points.append(from + way * (at - from[axis]) / way[axis])
				edge.marks.append(mark)
				edge.bits.append(mark)
			at += STRIDE * side
	edge.points.append(to)
	edge.marks.append(mark)
	edge.bits.append(bits)


static func _aim(edge: Edge, ends: Array[Vector2]) -> void:
	var points := edge.points
	var last := points.size() - 1
	var loop := points[0].is_equal_approx(points[last])
	for i: int in points.size():
		if not loop and (i == 0 or i == last):
			edge.outward.append(ends[0 if i == 0 else 1])
			continue
		var before := points[i] - points[i - 1 if i else last - 1]
		var after := points[i + 1 if i < last else 1] - points[i]
		var both := before.orthogonal().normalized() + after.orthogonal().normalized()
		if both.length_squared() < 0.1:
			# The line turns back on itself. Point out past the tip of a spike, or back out of a crack.
			var tip := (before.normalized() - after.normalized()).normalized()
			edge.outward.append(tip * (MITRE if before.cross(after) > 0.0 else -MITRE))
			continue
		edge.outward.append((both * 2.0 / both.length_squared()).limit_length(MITRE))
