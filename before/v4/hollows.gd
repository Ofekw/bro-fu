extends RefCounted
## Everything that has been cut out of the canyon while it lies on its back, as shapes with flat sides and sharp corners like
## the rest of it. Every hole starts out as one of those. Where it meets another the two become one, and so they do where only
## a thin bit of rock would be left between them. So the edge of it all stays one clean line, however often somebody cuts there.
##
## The shader can't look through all those sides. It gets a small picture, where every cell knows the two that are nearest.

const Ground = preload("res://game/ground.gd")
const Relief = preload("res://game/relief.gd")

const CELL := float(Ground.CELL)
# Small holes have the first of these shapes, those from 16 pixels up the second, and those from 30 up the third. This is which
# way each side looks and how far it is from the middle, as a share of the radius. Two of them run exactly along the first axis,
# and a hole at the edge of a rock lies with that straight out. Then the sides at that end aren't there, so it's open.
const SHAPES: Array[Array] = [
	[Vector3(0.0, -1.0, 1.006), Vector3(0.788, -0.616, 0.877), Vector3(0.773, 0.635, 0.977), Vector3(0.0, 1.0, 0.995), Vector3(-0.773, 0.635, 0.888), Vector3(-0.802, -0.598, 0.967)],
	[Vector3(0.0, -1.0, 0.994), Vector3(0.806, -0.591, 0.932), Vector3(0.769, 0.64, 0.905), Vector3(0.0, 1.0, 1.019), Vector3(-0.608, 0.794, 1.026), Vector3(-0.999, 0.037, 0.9), Vector3(-0.647, -0.762, 1.01)],
	[Vector3(0.0, -1.0, 0.929), Vector3(0.772, -0.636, 0.998), Vector3(0.991, -0.135, 0.968), Vector3(0.594, 0.804, 0.969), Vector3(0.0, 1.0, 0.985), Vector3(-0.663, 0.748, 0.927), Vector3(-0.934, 0.358, 1.019), Vector3(-0.909, -0.418, 1.026), Vector3(-0.673, -0.74, 0.984)],
]
# Rock that would be thinner than this between two holes or in front of one goes as well, in pixels.
const THIN := 12.0
# An open hole goes on so far past the edge of the rock. That's well past the foot of its cliff.
const MOUTH := 36.0
# A hole lines up with one right beside it if that's among the last few, so that a row of them has straight sides.
const ROW := 8
# Two holes only count as near if they'd have this many square pixels in common once one of them was that much wider. A hole
# that's smaller than the second of these doesn't show.
const TOUCH := 40.0
const CRUMB := 100.0
# A corner of the rock that sticks out less than this goes, and so do one of a hole and a side that's shorter than this.
const BLUNT := 5.5
const BUMP := 2.5
const SHORT := 9.0
# So does what's left standing in the middle of a hole, if there's less of it than this, in square pixels.
const SPECK := 900.0
# How far from a side a cell still has to know of it: into the hole and out of it. All the others are either on its floor or
# nowhere near. Nothing further away than the third of these is looked at, and this is how many cells that is.
const DEEP := 16.0
const NEAR := 9.0
const FURTHEST := 20.0
const REACH := FURTHEST / CELL + 0.5
# A side is written down as which way it looks, times how far it is from the middle of the cell. This comes on top of that, so
# it's never 0, and that for the second one if the two meet in a corner of the rock and not in one of the hole.
const PLUS := 32.0
const SPUR := 48.0
# A cell on the floor has this instead: 54, 0, 54 and 0 as half floats. One that's nowhere near has 0 everywhere.
const FLOOR := 0x52c0 | 0x52c0 << 32

# What a cell is: open or accounted for, rock, or rock that has gone and no hole has said so yet.
enum { CLEAR, SOLID, GONE }


# A hole, or many that have become one: its edge, and that of everything that still stands in it. Whoever follows either of
# those has the rock on the same side.
class Hollow:
	var edge: PackedVector2Array
	var islands: Array[PackedVector2Array] = []
	var box: Rect2


	func _init(points: PackedVector2Array) -> void:
		edge = points


	# The same one in another repeat of the map.
	func moved(by: Vector2) -> Hollow:
		if not by:
			return self
		var way := Transform2D(0.0, by)
		var other := Hollow.new(way * edge)
		for island: PackedVector2Array in islands:
			other.islands.append(way * island)
		other.box = Rect2(box.position + by, box.size)
		return other


	func holds(point: Vector2) -> bool:
		if not Geometry2D.is_point_in_polygon(point, edge):
			return false
		for island: PackedVector2Array in islands:
			if Geometry2D.is_point_in_polygon(point, island):
				return false
		return true


## Which cells are rock, or were before somebody cut them away.
var whole := PackedByteArray()
## The picture for the shader, with four half floats for every cell: two for each of the two sides.
var rims := PackedByteArray()
var _ground: Ground
var _grid := Vector2i.ONE
var _size := Vector2.ONE
var _state := PackedByteArray()
var _hollows: Array[Hollow] = []
# How many of the holes in the ground are in there by now.
var _holed := 0
# Where the last one has changed any edges.
var _fresh := Rect2()


func _init(ground: Ground) -> void:
	_ground = ground
	_grid = Vector2i(ground.columns, ground.rows)
	_size = Vector2(_grid) * CELL
	whole.resize(_grid.x * _grid.y)
	_state.resize(_grid.x * _grid.y)
	rims.resize(_grid.x * _grid.y * 8)


## What's rock in these rows of cells, and what has gone. That comes first, for all of them.
func fill(area: Rect2i) -> void:
	for i: int in range(area.position.y * _grid.x, area.end.y * _grid.x):
		var holds := Relief._HOLDS[_ground.cells[i]]
		whole[i] = holds | _ground.scars[i]
		_state[i] = SOLID if holds else GONE if _ground.scars[i] else CLEAR


## Some of the rock in this area of cells has gone.
func note(area: Rect2i) -> void:
	for y: int in range(area.position.y, area.end.y):
		var line := posmod(y, _grid.y) * _grid.x
		for x: int in range(area.position.x, area.end.x):
			var cell := line + posmod(x, _grid.x)
			if _state[cell] == SOLID and not Relief._HOLDS[_ground.cells[cell]]:
				_state[cell] = GONE


## The next few holes, in the order in which they were dug.
func cut_next(most: int) -> void:
	for i: int in mini(most, _ground.holes.size() - _holed):
		_join(_shape(_ground.holes[_holed]))
		_holed += 1


## Rock that has gone without a hole had to make way for something, and leaves one with straight sides. That comes last.
func mop(area: Rect2i) -> void:
	cut_next(_ground.holes.size())
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var size := Vector2i.ZERO
			while size.x < _grid.x and _has_gone(x + size.x, y, 1):
				size.x += 1
			if not size.x:
				continue
			while size.y < _grid.y and _has_gone(x, y + size.y, size.x):
				for i: int in size.x:
					_state[posmod(y + size.y, _grid.y) * _grid.x + posmod(x + i, _grid.x)] = CLEAR
				size.y += 1
			var half := Vector2(size) * CELL * 0.5
			_join(_hew(Vector2(x, y) * CELL + half, Vector2.ZERO, PackedVector3Array([Vector3(0, -1, half.y), Vector3(1, 0, half.x), Vector3(0, 1, half.y), Vector3(-1, 0, half.x)]), 4))


# Whether so many cells in a row have gone and no hole has said so.
func _has_gone(x: int, y: int, count: int) -> bool:
	var line := posmod(y, _grid.y) * _grid.x
	for i: int in count:
		if _state[line + posmod(x + i, _grid.x)] != GONE:
			return false
	return true


# The shape of a hole. One that breaks through the edge of the rock goes straight in there and is open at that end, one right
# beside another lines up with that, and the rest are turned at random. Hard rock gives up less, so the sides there are nearer.
func _shape(hole: Ground.Hole) -> PackedVector2Array:
	var at := hole.at - _ground.origin
	var radius := hole.radius
	var reach := radius + THIN
	# What has gone of the rock round here, and where it was open anyway.
	var gone := PackedVector2Array()
	var open := PackedVector2Array()
	var stuck := false
	var inside := Vector2.ZERO
	var outside := Vector2.ZERO
	var spread := Vector2.ZERO
	var rock := 0
	for y: int in range(ceili((at.y - reach) / CELL - 0.5), floori((at.y + reach) / CELL + 0.5)):
		var line := posmod(y, _grid.y) * _grid.x
		for x: int in range(ceili((at.x - reach) / CELL - 0.5), floori((at.x + reach) / CELL + 0.5)):
			var off := Vector2(x + 0.5, y + 0.5) * CELL - at
			var span := off.length()
			if span > reach:
				continue
			var cell := line + posmod(x, _grid.x)
			if not whole[cell]:
				outside += off
				open.append(off)
				continue
			inside += off
			spread += Vector2(off.x * off.x - off.y * off.y, 2.0 * off.x * off.y)
			rock += 1
			if span > radius:
				continue
			if Relief._HOLDS[_ground.cells[cell]]:
				stuck = true
			else:
				gone.append(off)
				_state[cell] = CLEAR
	if not gone:
		return gone
	var axis := Vector2.ZERO
	var flip := 1.0
	var ends := 0
	if open.size() > 1:
		inside /= rock
		axis = outside / open.size() - inside
		if axis.length() < radius * 0.4:
			# There's as much open ground on both sides, so it goes right through, at right angles to the way the rock runs.
			spread -= rock * Vector2(inside.x * inside.x - inside.y * inside.y, 2.0 * inside.x * inside.y)
			axis = Vector2.from_angle((spread.angle() + PI) * 0.5)
		axis = axis.normalized()
		var front := 0
		var back := 0
		for off: Vector2 in open:
			var along := (off - inside).dot(axis)
			front += int(along > radius * 0.35)
			back += int(along < radius * -0.35)
		ends = int(front > 1) + int(back > 1)
		if back > 1 and front < 2:
			axis = -axis
	if not ends:
		axis = _line_up(hole)
		if not axis:
			var number := hash(Vector2i(hole.at.round()))
			axis = Vector2.from_angle((number & 1023) / 1024.0 * TAU)
			flip = 1.0 if number & 1024 else -1.0
	var across := Vector2(-axis.y, axis.x) * flip
	var heart := Vector2.ZERO
	for off: Vector2 in gone:
		heart += off / gone.size()
	var sides := PackedVector3Array()
	for one: Vector3 in SHAPES[0 if radius < 16.0 else 1 if radius < 30.0 else 2]:
		if ends > 0 and one.x > 0.1 or ends > 1 and one.x < -0.1:
			continue
		var way := axis * one.x + across * one.y
		sides.append(Vector3(way.x, way.y, minf(one.z * radius, _furthest(gone, way)) if stuck else one.z * radius))
	for i: int in ends:
		var way := -axis if i else axis
		sides.append(Vector3(way.x, way.y, _furthest(gone, way)))
	return _hew(at, heart, sides, sides.size() - ends)


# Which way it is to one of the last holes, if that's right beside this one and about as big, or nothing.
func _line_up(hole: Ground.Hole) -> Vector2:
	for i: int in range(_holed - 1, maxi(_holed - ROW, 0) - 1, -1):
		var other := _ground.holes[i]
		var way := hole.at - other.at
		way -= (way / _size).round() * _size
		if way.length() > 1.0 and way.length() < hole.radius * 1.3 and absf(other.radius - hole.radius) < hole.radius * 0.35:
			return way.normalized()
	return Vector2.ZERO


# How far it is that way to the end of the cells that have gone.
func _furthest(gone: PackedVector2Array, way: Vector2) -> float:
	var most := -INF
	for off: Vector2 in gone:
		most = maxf(most, off.dot(way))
	return most + CELL * 0.5


# A shape with these sides round a point: which way each of them looks, and how far away it is. All but the first few are open,
# and so are those that have only a thin bit of rock behind them, right behind the heart of what has gone.
func _hew(at: Vector2, heart: Vector2, sides: PackedVector3Array, shut: int) -> PackedVector2Array:
	var points := PackedVector2Array([at + Vector2(-600, -600), at + Vector2(600, -600), at + Vector2(600, 600), at + Vector2(-600, 600)])
	for i: int in sides.size():
		var way := Vector2(sides[i].x, sides[i].y)
		var far := sides[i].z
		var from := at + heart - way * heart.dot(way)
		var beside := way.orthogonal() * maxf(sides[i - 1].z, CELL) * 0.5
		var behind := from + way * (far + THIN)
		if i >= shut or not (_is_rock(behind) or _is_rock(behind + beside) or _is_rock(behind - beside)):
			far = _mouth(from, way, beside, far)
		points = _trim(points, way, way.dot(at) + far)
		if not points:
			break
	return points


# How far out an open end goes that starts there: well past the foot of the cliff, but only halfway to the next rock.
func _mouth(from: Vector2, way: Vector2, beside: Vector2, start: float) -> float:
	var edge := start
	var next := INF
	for i: int in 3:
		var last := start
		var step := start
		while step < last + 2.0 * MOUTH:
			step += CELL * 0.5
			if _is_rock(from + beside * (i - 1) + way * step):
				if step > start + THIN:
					next = minf(next, step)
					break
				last = step
		edge = maxf(edge, last)
	return minf(edge + MOUTH, maxf((edge + next) * 0.5, start))


func _is_rock(point: Vector2) -> bool:
	return whole[posmod(floori(point.y / CELL), _grid.y) * _grid.x + posmod(floori(point.x / CELL), _grid.x)] > 0


# What's left of a shape on this side of a line.
static func _trim(points: PackedVector2Array, way: Vector2, far: float) -> PackedVector2Array:
	var kept := PackedVector2Array()
	var last := points[-1]
	var over := way.dot(last) - far
	for point: Vector2 in points:
		var past := way.dot(point) - far
		if (past > 0.0) != (over > 0.0):
			kept.append(last.lerp(point, over / (over - past)))
		if past <= 0.0:
			kept.append(point)
		last = point
		over = past
	return kept


# Puts a new shape in with the others.
func _join(points: PackedVector2Array) -> void:
	if points.size() < 3 or _area(points) < CRUMB:
		return
	var thick := Geometry2D.offset_polygon(points, THIN, Geometry2D.JOIN_MITER)
	if not thick:
		return
	var reach := _box(thick[0])
	var near: Array[Hollow] = []
	var which := PackedInt32Array()
	for i: int in _hollows.size():
		for shift: Vector2 in _images(_hollows[i].box, reach):
			near.append(_hollows[i].moved(shift))
			which.append(i)
	# It gets wide enough to take in all the thin rock between it and those.
	var all := points.duplicate()
	for other: Hollow in near:
		for part: PackedVector2Array in _common(thick[0], other):
			if _area(part) > TOUCH:
				all.append_array(part)
	if all.size() > points.size():
		points = Geometry2D.convex_hull(all)
		points.remove_at(points.size() - 1)
	var hollow := Hollow.new(points)
	hollow.box = _box(points)
	_fresh = hollow.box
	var last := -1
	for i: int in range(near.size() - 1, -1, -1):
		# One that's nearly as big as the map could be here twice.
		if which[i] == last or not _fresh.intersects(near[i].box):
			continue
		var both := _unite(hollow, near[i])
		if both:
			hollow = both
			last = which[i]
			_hollows.remove_at(last)
	var home := _fresh.grow(THIN)
	hollow.edge = _tidy(hollow.edge, home)
	hollow.box = _box(hollow.edge)
	var islands: Array[PackedVector2Array] = []
	for island: PackedVector2Array in hollow.islands:
		var box := _box(island)
		if home.intersects(box):
			island = _tidy(island, home)
			var around := 0.0
			for i: int in island.size():
				around += island[i - 1].distance_to(island[i])
			var area := _area(island)
			if area < SPECK or 2.0 * area < THIN * around:
				_fresh = _fresh.merge(box)
				continue
		islands.append(island)
	hollow.islands = islands
	_hollows.append(hollow)
	_settle(_fresh.grow(FURTHEST))


# How far a box has to go, by whole maps, to touch another one.
func _images(box: Rect2, near: Rect2) -> PackedVector2Array:
	var from := ((near.position - box.end) / _size).ceil()
	var to := ((near.end - box.position) / _size).floor()
	var found := PackedVector2Array()
	for y: int in range(int(from.y), int(to.y) + 1):
		for x: int in range(int(from.x), int(to.x) + 1):
			found.append(Vector2(x, y) * _size)
	return found


# What a shape and a hole have in common.
func _common(shape: PackedVector2Array, hollow: Hollow) -> Array[PackedVector2Array]:
	var parts := Geometry2D.intersect_polygons(shape, hollow.edge)
	for island: PackedVector2Array in hollow.islands:
		var rest: Array[PackedVector2Array] = []
		for part: PackedVector2Array in parts:
			for one: PackedVector2Array in Geometry2D.clip_polygons(part, island):
				if not Geometry2D.is_polygon_clockwise(one):
					rest.append(one)
		parts = rest
	return parts


# Two of them as one. That's nothing if they don't touch, if one is in the middle of what still stands in the other, or if
# together they'd go all the way round the map.
func _unite(one: Hollow, other: Hollow) -> Hollow:
	var both: Hollow = null
	var left: Array[PackedVector2Array] = []
	for part: PackedVector2Array in Geometry2D.merge_polygons(one.edge, other.edge):
		if Geometry2D.is_polygon_clockwise(part):
			left.append(part)
		elif both:
			return null
		else:
			both = Hollow.new(part)
	if not both:
		return null
	both.box = _box(both.edge)
	if both.box.size.x > _size.x - 2.0 * CELL or both.box.size.y > _size.y - 2.0 * CELL:
		return null
	var stands: Array[PackedVector2Array] = []
	for island: PackedVector2Array in one.islands:
		stands.append_array(Geometry2D.clip_polygons(island, other.edge))
		for stone: PackedVector2Array in other.islands:
			stands.append_array(Geometry2D.intersect_polygons(island, stone))
	for island: PackedVector2Array in other.islands:
		stands.append_array(Geometry2D.clip_polygons(island, one.edge))
	for part: PackedVector2Array in stands:
		if Geometry2D.is_polygon_clockwise(part):
			return null
		part.reverse()
		left.append(part)
	both.islands = left
	return both


# Takes out the corners round here that hardly stick out, the least first, and then the shortest sides.
func _tidy(points: PackedVector2Array, home: Rect2) -> PackedVector2Array:
	var near := PackedInt32Array()
	for i: int in points.size():
		if home.has_point(points[i]):
			near.append(i)
	while points.size() > 4:
		var count := points.size()
		var least := 1.0
		var worst := -1
		for i: int in near:
			var on := points[(i + 1) % count] - points[i - 1]
			var off := (points[i] - points[i - 1]).cross(on) / maxf(on.length(), 0.001)
			off = off / BUMP if off > 0.0 else off / -BLUNT
			if off < least:
				least = off
				worst = i
		if worst >= 0:
			_fresh = _fresh.expand(points[worst - 1]).expand(points[worst]).expand(points[(worst + 1) % count])
			_drop(points, near, worst)
			continue
		least = SHORT
		for i: int in near:
			var long := points[i].distance_to(points[(i + 1) % count])
			if long < least:
				least = long
				worst = i
		if worst < 0:
			break
		var next := (worst + 1) % count
		var before := points[worst - 1]
		var after := points[(next + 1) % count]
		var middle := (points[worst] + points[next]) * 0.5
		_fresh = _fresh.expand(points[worst]).expand(points[next])
		# Its two neighbours go on until they meet, if that's right there. If not, they both end in the middle.
		var meet: Variant = Geometry2D.line_intersects_line(before, points[worst] - before, after, points[next] - after)
		if meet is Vector2 and middle.distance_to(meet) < SHORT * 1.2 and (meet - points[worst]).dot(points[worst] - before) > 0.0 and (meet - points[next]).dot(points[next] - after) > 0.0:
			points[worst] = meet
			_fresh = _fresh.expand(meet)
		else:
			points[worst] = middle
			_fresh = _fresh.expand(before).expand(after)
		_drop(points, near, next)
	return points


# Takes a corner out, and out of the list of those that are near.
func _drop(points: PackedVector2Array, near: PackedInt32Array, which: int) -> void:
	points.remove_at(which)
	for i: int in range(near.size() - 1, -1, -1):
		if near[i] == which:
			near.remove_at(i)
		elif near[i] > which:
			near[i] -= 1


# Every cell in an area of the map finds out which two sides are the nearest to its middle.
func _settle(where: Rect2) -> void:
	var from := Vector2i((where.position / CELL).floor())
	var size := (Vector2i((where.end / CELL).ceil()) - from).min(_grid)
	for y: int in size.y:
		var line := posmod(from.y + y, _grid.y) * _grid.x
		for x: int in size.x:
			rims.encode_u64(8 * (line + posmod(from.x + x, _grid.x)), 0)
	# How far each of them is from the edge, with less than 0 for one in a hole. In two holes at once, the deeper one counts.
	var depths := PackedFloat32Array()
	depths.resize(size.x * size.y)
	depths.fill(NEAR)
	var near := Rect2(Vector2(from) * CELL, Vector2(size) * CELL).grow(FURTHEST)
	for hollow: Hollow in _hollows:
		for shift: Vector2 in _images(hollow.box, near):
			_sink(hollow, shift, from, size, depths)


# Does that for one hole, or one of its repeats.
func _sink(hollow: Hollow, shift: Vector2, from: Vector2i, size: Vector2i, depths: PackedFloat32Array) -> void:
	var start := Vector2(from) * CELL - shift
	var low := start - Vector2.ONE * FURTHEST
	var high := start + Vector2(size) * CELL + Vector2.ONE * FURTHEST
	# The nearest side of every cell, how far away that is, and how far the line is that it's on.
	var whose := PackedInt32Array()
	whose.resize(size.x * size.y)
	whose.fill(-1)
	var least := PackedFloat32Array()
	least.resize(size.x * size.y)
	least.fill(FURTHEST)
	var lines := PackedFloat32Array()
	lines.resize(size.x * size.y)
	# All the sides that are near, with four corners each: the one before it, its own two, and the one after.
	var sides := PackedVector2Array()
	for i: int in hollow.islands.size() + 1:
		var edge := hollow.islands[i - 1] if i else hollow.edge
		var a := edge[-1]
		for k: int in edge.size():
			var b := edge[k]
			if a.x < low.x and b.x < low.x or a.x > high.x and b.x > high.x or a.y < low.y and b.y < low.y or a.y > high.y and b.y > high.y:
				a = b
				continue
			var long := a.distance_to(b)
			var way := (b - a) / maxf(long, 0.001)
			var first := Vector2i(((a.min(b) - start) / CELL - Vector2.ONE * REACH).ceil()).max(Vector2i.ZERO)
			var last := Vector2i(((a.max(b) - start) / CELL + Vector2.ONE * REACH).floor()).min(size)
			for y: int in range(first.y, last.y):
				var down := start.y + (y + 0.5) * CELL - a.y
				var cell := y * size.x + first.x
				for x: int in range(first.x, last.x):
					var across := start.x + (x + 0.5) * CELL - a.x
					var off := across * way.y - down * way.x
					var span := absf(off)
					if span < least[cell] + 0.01:
						var past := across * way.x + down * way.y
						if past < 0.0:
							span = sqrt(off * off + past * past)
						elif past > long:
							span = sqrt(off * off + (past - long) * (past - long))
						# At a corner both sides are as far away as each other, and the one that looks this way counts.
						if span < least[cell] - 0.01 or span < least[cell] + 0.01 and absf(off) > absf(lines[cell]):
							least[cell] = span
							lines[cell] = off
							whose[cell] = sides.size()
					cell += 1
			sides.append_array(PackedVector2Array([edge[k - 2], a, b, edge[(k + 1) % edge.size()]]))
			a = b
	for y: int in size.y:
		var line := posmod(from.y + y, _grid.y) * _grid.x
		var inside := false
		for x: int in size.x:
			var cell := y * size.x + x
			var at := 8 * (line + posmod(from.x + x, _grid.x))
			var middle := start + Vector2(x + 0.5, y + 0.5) * CELL
			var side := whose[cell]
			if side < 0:
				# With no side anywhere near, a cell is wherever the one beside it is.
				if x == 0:
					inside = hollow.holds(middle)
				if inside:
					depths[cell] = -DEEP
					rims.encode_u64(at, FLOOR)
				continue
			var a := sides[side + 1]
			var b := sides[side + 2]
			var way := (b - a).normalized()
			# The other side is the one before it or the one after.
			var other: Vector2
			var turn: float
			var second: float
			if _span(middle, sides[side], a) < _span(middle, b, sides[side + 3]):
				other = (a - sides[side]).normalized()
				turn = other.cross(way)
				second = (middle - a).cross(other)
			else:
				other = (sides[side + 3] - b).normalized()
				turn = way.cross(other)
				second = (middle - b).cross(other)
			var deep := minf(lines[cell], second) if turn < 0.0 else maxf(lines[cell], second)
			inside = deep < 0.0
			if deep >= depths[cell]:
				continue
			depths[cell] = deep
			if deep <= -DEEP:
				rims.encode_u64(at, FLOOR)
				continue
			var far := PLUS - clampf(lines[cell], -DEEP, DEEP)
			rims.encode_half(at, way.y * far)
			rims.encode_half(at + 2, -way.x * far)
			far = PLUS - clampf(second, -DEEP, DEEP) + (SPUR if turn < 0.0 else 0.0)
			rims.encode_half(at + 4, other.y * far)
			rims.encode_half(at + 6, -other.x * far)


static func _span(point: Vector2, a: Vector2, b: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b))


static func _box(points: PackedVector2Array) -> Rect2:
	var low := points[0]
	var high := low
	for point: Vector2 in points:
		low = low.min(point)
		high = high.max(point)
	return Rect2(low, high - low)


static func _area(points: PackedVector2Array) -> float:
	var sum := 0.0
	for i: int in points.size():
		sum += points[i - 1].cross(points[i])
	return absf(sum) * 0.5
