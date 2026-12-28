extends RefCounted
## Everything that has been cut out of the canyon while it lies on its back, as shapes with flat sides and sharp corners like
## the rest of it. Every hole starts out as one of those. Where it meets another the two become one, and so they do where only
## a thin bit of rock would be left between them. So the edge of it all stays one clean line, however often somebody cuts there.
##
## The shader can't look through all those sides. It gets a small picture, where every cell knows the few that matter there.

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
const CRUMB := 180.0
# A corner of the rock that sticks out less than this goes, and so do one of a hole and a side that's shorter than this.
const BLUNT := 5.5
const BUMP := 2.5
const SHORT := 9.0
# One of the rock that's sharper than 45 degrees loses its tip. This is the cosine of that.
const SHARP := 0.707
# So does what's left standing in the middle of a hole, if there's less of it than this, in square pixels.
const SPECK := 900.0
# How far a side goes into the hole for every pixel that it goes down. Those that face whoever is watching are walls. Those that
# face away would be hidden behind the rock in front of them, so they're ramps that everybody can see: the more they face away,
# the closer to the second of these. The shader has the same two numbers.
const STEEP := 0.32
const RAMP := 1.6
# On the side towards the viewer a hole goes this much further out than the rock has really gone, because the ramp there would
# leave nothing of the floor. The less a side of it looks that way, the less it does so.
const APRON := 22.0
# That side is one broad ramp. The ones next to it would face the viewer as well, so they're turned away from it: by a right
# angle, by the first of these and by up to the second of them. So the hole gets wider towards the viewer. What's beside the ramp
# is also this much further out than the rock has really gone, as a share of how far that is.
const LEAST := 0.15
const FLARE := 0.3
const WIDER := 0.15
# A hole on its own is turned so that its ramp lies up to so far to the left or right. That and the first two are in radians.
const TILT := 0.35
# Unless it's in a row with others, it isn't straight either: it has two halves that are each turned so far, and they meet up to
# this far from its middle, as a share of the radius.
const BEND := 0.22
const ASTRAY := 0.4
# Whatever goes down more than this for every pixel looks like a wall. A ramp that's shorter than the second of these is one as
# well if it meets a wall in a corner of the rock, or it would stand there like a wedge. And so is one where the rock ended
# anyway this far behind it, because only a ragged bit of it would show. The floor shows there without a ramp.
const LEVEL := 1.0 / 0.75
const BRIEF := 48.0
const CLOSE := 52.0
# A side can matter this far to its left and right, this far up the map from it, and this far down. No further along than the
# fourth of these, either way, and it's written down how far away it is up to these two: into the hole, and out of it.
const BESIDE := 50.0
const BEYOND := 66.0
const BEFORE := 36.0
const SIDEWAYS := 72.0
const DEEP := 66.0
const AWAY := 16.0
# A cell in the rock only has to know of sides that are nearer than this. While it looks for them they count from the second of
# these down, so that they come before all that only show in one of its corners. That's as far away as the third.
const NEAR := 9.0
const FIRST := 100.0
const CORNER := CELL * 0.71
# A side is written down as which way it looks, times how far it is from the middle of the cell. The first of these comes on top
# of that, so it's never 0. For the second one of a pair that meets in a corner of the rock it's so many times as much: of those
# two the lower one counts, and everywhere else it's the higher one. And it's so many times as much for a wall that looks the way
# a ramp does.
const PLUS := 32.0
const SPUR := 8.0
const SHEER := 64.0
# A pair with nothing in it is this: 98, 0, 98 and 0 as half floats, which is deeper than any hole. A cell that's nowhere near
# has 0 everywhere.
const FLOOR := 0x5620 | 0x5620 << 32
# How high a cliff has to have been somewhere for its foot to go along with the rock, in sixths of a pixel.
const FOOT := 18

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


## Which cells are rock, or were before somebody cut them away.
var whole := PackedByteArray()
## The picture for the shader. It's twice as wide as the map, and every cell has two spots in it: one in the left half and one in
## the right. Both are four half floats, for two sides each.
var rims := PackedByteArray()
## Which cells are in a hole.
var dug := PackedByteArray()
var _ground: Ground
var _grid := Vector2i.ONE
var _size := Vector2.ONE
var _state := PackedByteArray()
var _hollows: Array[Hollow] = []
# How many of the holes in the ground are in there by now.
var _holed := 0
# Where the last one has changed any edges.
var _fresh := Rect2()
# Where cells have to find out again which sides matter, once all of them have done that for the first time.
var _stale: Array[Rect2] = []
var _settled := false


func _init(ground: Ground) -> void:
	_ground = ground
	_grid = Vector2i(ground.columns, ground.rows)
	_size = Vector2(_grid) * CELL
	whole.resize(_grid.x * _grid.y)
	_state.resize(_grid.x * _grid.y)
	rims.resize(_grid.x * _grid.y * 16)
	dug.resize(_grid.x * _grid.y)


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
			# The foot of a cliff is no rock, so nothing goes down from there.
			var front := half.y + (APRON if whole[posmod(y, _grid.y) * _grid.x + posmod(x, _grid.x)] else 0.0)
			_join(_hew(Vector2(x, y) * CELL + half, Vector2.ZERO, PackedVector3Array([Vector3(0, -1, half.y), Vector3(1, 0, half.x), Vector3(0, 1, front), Vector3(-1, 0, half.x)]), 4, -1, 0.0))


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
	var straight := true
	var number := hash(Vector2i(hole.at.round()))
	if not ends:
		axis = _line_up(hole)
		if not axis:
			axis = Vector2.from_angle(((number & 1023) / 512.0 - 1.0) * TILT)
			if number & 2048:
				axis = -axis
			flip = 1.0 if number & 1024 else -1.0
			straight = false
	var across := Vector2(-axis.y, axis.x) * flip
	var heart := Vector2.ZERO
	for off: Vector2 in gone:
		heart += off / gone.size()
	var shape: Array = []
	for one: Vector3 in SHAPES[0 if radius < 16.0 else 1 if radius < 30.0 else 2]:
		if not (ends > 0 and one.x > 0.1 or ends > 1 and one.x < -0.1):
			shape.append(one)
	# Which side is the ramp: the one that faces the viewer most, or one of the two that have to stay straight. A hole that opens
	# towards the viewer has none.
	var ramp := Vector2.ZERO
	var best := 0.5
	for one: Vector3 in shape:
		var way := axis * one.x + across * one.y
		var faces := way.y + float(straight and not one.x and way.y > 0.5)
		if faces > best:
			best = faces
			ramp = way
	var sides := PackedVector3Array()
	var bent := -1
	for one: Vector3 in shape:
		var way := axis * one.x + across * one.y
		var turn := ramp.angle_to(way) if ramp else 0.0
		if one.x and turn:
			var least := PI * 0.5 + LEAST + (number >> (14 if turn > 0.0 else 20) & 63) / 63.0 * FLARE
			if absf(turn) < least:
				way = ramp.rotated(least * signf(turn))
		var far := one.z * radius * (1.0 + WIDER * absf(sin(turn)))
		var most := _furthest(gone, way) if stuck else INF
		far = most if most < far - CELL * 0.5 else far + APRON * maxf(way.y, 0.0)
		if ramp and not turn and not (straight and not one.x):
			bent = sides.size()
		sides.append(Vector3(way.x, way.y, far))
	for i: int in ends:
		var way := -axis if i else axis
		sides.append(Vector3(way.x, way.y, _furthest(gone, way)))
	return _hew(at, heart, sides, sides.size() - ends, bent, radius * ASTRAY * ((number >> 26 & 31) / 15.5 - 1.0))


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
# and so are those that have only a thin bit of rock behind them, right behind the heart of what has gone. One of them can have a
# corner, that far from its middle.
func _hew(at: Vector2, heart: Vector2, sides: PackedVector3Array, shut: int, bent: int, astray: float) -> PackedVector2Array:
	var points := PackedVector2Array([at + Vector2(-600, -600), at + Vector2(600, -600), at + Vector2(600, 600), at + Vector2(-600, 600)])
	for i: int in sides.size():
		var way := Vector2(sides[i].x, sides[i].y)
		var far := sides[i].z
		var from := at + heart - way * heart.dot(way)
		var beside := way.orthogonal() * maxf(sides[i - 1].z, CELL) * 0.5
		var behind := from + way * (far + THIN)
		if i >= shut or not (_is_rock(behind) or _is_rock(behind + beside) or _is_rock(behind - beside)):
			far = _mouth(from, way, beside, far)
		elif i == bent:
			var tip := at + way * far + way.orthogonal() * astray
			for bend: float in [-BEND, BEND]:
				var half := way.rotated(bend)
				points = _trim(points, half, half.dot(tip)) if points else points
			if points:
				continue
			break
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
	if not _settled:
		return
	# A short side goes by the ones next to it as well, so all of it could be different now.
	var rings: Array[PackedVector2Array] = [hollow.edge]
	rings.append_array(islands)
	for i: int in 2:
		var changed := _fresh.grow(1.0)
		for ring: PackedVector2Array in rings:
			var a := ring[-1]
			for b: Vector2 in ring:
				if changed.has_point(a) != changed.has_point(b) and a.distance_squared_to(b) < BRIEF * BRIEF:
					_fresh = _fresh.expand(a).expand(b)
				a = b
	_stale.append(_fresh.grow_individual(BESIDE, BEYOND, BESIDE, BEFORE))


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


# Takes the tips off splinters of rock round here, back to where they're thick enough to stand.
func _blunt(points: PackedVector2Array, home: Rect2) -> void:
	var i := 0
	var tries := points.size() * 2
	while i < points.size() and tries > 0:
		tries -= 1
		var tip := points[i]
		var last := points[i - 1]
		var next := points[(i + 1) % points.size()]
		var back := (last - tip).normalized()
		var on := (next - tip).normalized()
		var sharp := back.dot(on)
		if sharp < SHARP or back.cross(on) <= 0.0 or not home.has_point(tip):
			i += 1
			continue
		var far := THIN * 0.5 / sqrt(maxf((1.0 - sharp) * 0.5, 0.0001))
		var stays := far < tip.distance_to(last) - 1.0
		var goes_on := far < tip.distance_to(next) - 1.0
		_fresh = _fresh.expand(tip).expand(tip + back * far if stays else last).expand(tip + on * far if goes_on else next)
		if stays:
			points[i] = tip + back * far
			i += 1
			if goes_on:
				points.insert(i, tip + on * far)
				i += 1
			continue
		if goes_on:
			points[i] = tip + on * far
		elif points.size() > 3:
			points.remove_at(i)
		else:
			i += 1
			continue
		i = maxi(i - 1, 0)


# Takes out the corners round here that hardly stick out, the least first, and then the shortest sides.
func _tidy(points: PackedVector2Array, home: Rect2) -> PackedVector2Array:
	_blunt(points, home)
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


## Every cell in this area finds out which sides matter there. To begin with that's done for the whole map, a few rows at a time.
func settle(area: Rect2i) -> void:
	_settled = true
	# Only where there are holes, and just next to them.
	var near := Rect2(area.position * CELL, area.size.min(_grid) * CELL)
	var there: Array[Hollow] = []
	var shifts := PackedVector2Array()
	var covers := Rect2()
	for hollow: Hollow in _hollows:
		var box := hollow.box.grow(NEAR + CELL)
		for shift: Vector2 in _images(box, near):
			var part := Rect2(box.position + shift, box.size).intersection(near)
			if part.has_area():
				covers = covers.merge(part) if there else part
				there.append(hollow)
				shifts.append(shift)
	if not there:
		return
	var from := Vector2i((covers.position / CELL).floor())
	var size := Vector2i((covers.end / CELL).ceil()) - from
	for y: int in size.y:
		var line := posmod(from.y + y, _grid.y) * _grid.x
		for x: int in size.x:
			var cell := line + posmod(from.x + x, _grid.x)
			rims.encode_u64(8 * (line + cell), 0)
			rims.encode_u64(8 * (line + cell + _grid.x), 0)
			dug[cell] = 0
	# How high above the edge of a hole each of them is, with less than 0 for one in it. In two holes at once, the lower one counts.
	var depths := PackedFloat32Array()
	depths.resize(size.x * size.y)
	depths.fill(NEAR)
	for i: int in there.size():
		_sink(there[i], shifts[i], from, size, depths)


## Does that again wherever a new hole has changed something.
func catch_up() -> void:
	while _stale:
		var area: Rect2 = _stale.pop_back()
		var i := 0
		while i < _stale.size():
			if area.intersects(_stale[i]):
				area = area.merge(_stale[i])
				_stale.remove_at(i)
				i = 0
			else:
				i += 1
		var from := Vector2i((area.position / CELL).floor())
		settle(Rect2i(from, Vector2i((area.end / CELL).ceil()) - from))


## Where the rock has gone, the foot of its cliff goes as well. "cuts" has two bytes for every cell: how high it is there now, and
## how high it was before anybody dug.
func sweep(area: Rect2i, cuts: PackedByteArray) -> void:
	var some := false
	for y: int in range(area.position.y, area.end.y):
		var line := posmod(y, _grid.y) * _grid.x
		for x: int in range(area.position.x, area.end.x):
			var cell := line + posmod(x, _grid.x)
			if not dug[cell] and _state[cell] == CLEAR and cuts[2 * cell + 1] >= FOOT and cuts[2 * cell] * 4 < cuts[2 * cell + 1]:
				_state[cell] = GONE
				some = true
	if some:
		mop(area)


# Settles an area for one hole, or one of its repeats. All of it is seen from the middle of the first cell there.
func _sink(hollow: Hollow, shift: Vector2, from: Vector2i, size: Vector2i, depths: PackedFloat32Array) -> void:
	var start := (Vector2(from) + Vector2(0.5, 0.5)) * CELL - shift
	var low := start - Vector2(BESIDE + CELL, BEFORE + CELL)
	var high := start + Vector2(size) * CELL + Vector2(BESIDE, BEYOND)
	var count := size.x * size.y
	var rings: Array[PackedVector2Array] = [hollow.edge]
	rings.append_array(hollow.islands)
	# A cell is in the hole if there's an odd number of sides to the left of it.
	var inside := PackedByteArray()
	inside.resize(count)
	inside.fill(0)
	for ring: PackedVector2Array in rings:
		var a := ring[-1]
		for b: Vector2 in ring:
			for y: int in range(maxi(ceili((minf(a.y, b.y) - start.y) / CELL), 0), mini(ceili((maxf(a.y, b.y) - start.y) / CELL), size.y)):
				var x := floori((a.x + (start.y + y * CELL - a.y) / (b.y - a.y) * (b.x - a.x) - start.x) / CELL) + 1
				if x < size.x:
					inside[y * size.x + maxi(x, 0)] ^= 1
			a = b
	for y: int in size.y:
		for cell: int in range(y * size.x + 1, (y + 1) * size.x):
			inside[cell] ^= inside[cell - 1]
	# Each gets a list of all the sides that it might belong to. In the hole it goes by how high each of those is there, and
	# everywhere else by how near. One that's not so near can still be the highest where a corner of the cell is in the hole.
	var heads := PackedInt32Array()
	heads.resize(count)
	heads.fill(-1)
	var nexts := PackedInt32Array()
	var whose := PackedInt32Array()
	var highs := PackedFloat32Array()
	# All the sides, the ones before and after them, and how close to those they have to be at a corner of the rock (see _meet).
	var lines := PackedVector4Array()
	var befores := PackedInt32Array()
	var afters := PackedInt32Array()
	var spurs := PackedVector2Array()
	for ring: PackedVector2Array in rings:
		var sides := ring.size()
		var base := lines.size()
		var blank := PackedVector4Array()
		blank.resize(sides)
		blank.fill(Vector4.ZERO)
		lines.append_array(blank)
		befores.resize(base + sides)
		afters.resize(base + sides)
		spurs.resize(base + sides)
		for i: int in sides:
			var a := ring[i]
			var b := ring[(i + 1) % sides]
			if a.x < low.x and b.x < low.x or a.x > high.x and b.x > high.x or a.y < low.y and b.y < low.y or a.y > high.y and b.y > high.y:
				continue
			var here := base + i
			var before := base + posmod(i - 1, sides)
			var after := base + (i + 1) % sides
			if not lines[here].w:
				lines[here] = _side(ring, i, start)
			if not lines[before].w:
				lines[before] = _side(ring, posmod(i - 1, sides), start)
			if not lines[after].w:
				lines[after] = _side(ring, (i + 1) % sides, start)
			var line := lines[here]
			var one := lines[before]
			var other := lines[after]
			var turn := one.x * line.y - one.y * line.x
			var bend := line.x * other.y - line.y * other.x
			var first := _meet(line, one, turn)
			var last := _meet(line, other, bend)
			befores[here] = before
			afters[here] = after
			spurs[here] = Vector2(first.z if turn < 0.0 else 0.0, last.z if bend < 0.0 else 0.0)
			# Where it might be the one that counts: down to the lowest floor there is, or to where its neighbours meet, and
			# between those two. That's a shape with up to six straight sides, and how far in and how far along they are.
			var long := a.distance_to(b)
			var deep := Relief.HIGH / line.w + 6.0
			if (first.x + last.x) * deep > long + first.y + last.y:
				deep = (long + first.y + last.y) / (first.x + last.x)
			var least_along := -first.y - maxf(first.x * NEAR, -first.x * deep)
			var most_along := long + last.y + maxf(last.x * NEAR, -last.x * deep)
			var limits := PackedVector3Array([Vector3(1.0, 0.0, deep), Vector3(-1.0, 0.0, NEAR), Vector3(first.x, 1.0, first.y), Vector3(last.x, -1.0, long + last.y)])
			if least_along < -SIDEWAYS:
				least_along = -SIDEWAYS
				limits.append(Vector3(0.0, 1.0, SIDEWAYS))
			if most_along > long + SIDEWAYS:
				most_along = long + SIDEWAYS
				limits.append(Vector3(0.0, -1.0, long + SIDEWAYS))
			var past := (start - a).dot(Vector2(-line.y, line.x))
			var top := (a.y - start.y + minf(-deep * line.y, NEAR * line.y) + minf(least_along * line.x, most_along * line.x)) / CELL
			var bottom := (a.y - start.y + maxf(-deep * line.y, NEAR * line.y) + maxf(least_along * line.x, most_along * line.x)) / CELL
			# In every row of cells it goes from the furthest right of the left ends to the furthest left of the right ones.
			var lefts := PackedVector2Array()
			var rights := PackedVector2Array()
			for limit: Vector3 in limits:
				var across := (limit.x * line.x - limit.y * line.y) * CELL
				var down := (limit.x * line.y + limit.y * line.x) * CELL
				var rest := limit.x * line.z + limit.y * past + limit.z
				if across > 0.001:
					lefts.append(Vector2(-rest / across, -down / across))
				elif across < -0.001:
					rights.append(Vector2(-rest / across, -down / across))
				elif down > 0.001:
					top = maxf(top, -rest / down)
				elif down < -0.001:
					bottom = minf(bottom, -rest / down)
			for y: int in range(maxi(ceili(top), 0), mini(floori(bottom), size.y - 1) + 1):
				var left := 0.0
				for limit: Vector2 in lefts:
					left = maxf(left, limit.x + limit.y * y)
				var right := size.x - 1.0
				for limit: Vector2 in rights:
					right = minf(right, limit.x + limit.y * y)
				for x: int in range(ceili(left), floori(right) + 1):
					var cell := y * size.x + x
					var off := line.z + (x * line.x + y * line.y) * CELL
					var level := off * line.w
					if inside[cell]:
						# If this is behind it, there's only thin rock in between.
						if off > 0.01:
							continue
					else:
						var along := past + (y * line.x - x * line.y) * CELL
						var span := Vector2(off, minf(along, 0.0) + maxf(along - long, 0.0)).length()
						if span < NEAR:
							level = FIRST - span
						elif off > -CORNER:
							continue
					nexts.append(heads[cell])
					heads[cell] = whose.size()
					whose.append(here)
					highs.append(level)
	var wide := 8 * _grid.x
	for y: int in size.y:
		var row := posmod(from.y + y, _grid.y) * _grid.x
		for x: int in size.x:
			var cell := y * size.x + x
			if heads[cell] < 0 and not inside[cell]:
				continue
			var spot := row + posmod(from.x + x, _grid.x)
			var to := 8 * (row + spot)
			# There's room for four of them. Two that meet in a corner of the rock have to stay together.
			var room := 4
			var singles := 0
			var pairs := 0
			if not inside[cell]:
				var least := FIRST - depths[cell]
				var first := -1
				var i := heads[cell]
				while i >= 0:
					if highs[i] > least:
						least = highs[i]
						first = whose[i]
					i = nexts[i]
				if first < 0:
					continue
				depths[cell] = FIRST - least
				# The one after that matters if the two meet in a corner, or if the rock is so thin that this is behind both.
				var second := first
				var times := 1.0
				least = 0.0
				i = heads[cell]
				while i >= 0:
					var other := whose[i]
					if other != first and highs[i] > least:
						var spur := spurs[first].x if other == befores[first] else spurs[first].y if other == afters[first] else _height(lines[other], x, y) + 0.01
						if spur >= 0.0:
							least = highs[i]
							second = other
							times = SPUR if spur > 0.0 else 1.0
					i = nexts[i]
				_put(to, lines[first], x, y, 1.0)
				_put(to + 4, lines[second], x, y, times)
				rims.encode_u64(to + wide, FLOOR)
				if depths[cell] > CORNER:
					continue
				# One of its corners is in the hole. All the others that are in front of the whole cell count there.
				i = heads[cell]
				while i >= 0:
					if highs[i] > 0.0:
						var line := lines[whose[i]]
						var level := _height(line, x, y)
						highs[i] = level if whose[i] != first and whose[i] != second and level < -CORNER * line.w else -1000.0
					i = nexts[i]
				room = 2
				singles = 2
			while room:
				var most := -999.0
				var best := -1
				var i := heads[cell]
				while i >= 0:
					if highs[i] > most:
						most = highs[i]
						best = i
					i = nexts[i]
				if room == 4:
					if depths[cell] <= most:
						break
					depths[cell] = most
					dug[spot] = 1
					rims.encode_u64(to, FLOOR)
					rims.encode_u64(to + wide, FLOOR)
				if best < 0:
					break
				highs[best] = -1000.0
				var here := whose[best]
				var ends := spurs[here]
				var mate := -1
				if room > 1:
					var gap := INF
					if ends.x > 0.0:
						gap = _height(lines[befores[here]], x, y) - most
						if gap < ends.x:
							mate = befores[here]
						else:
							gap = INF
					if ends.y > 0.0 and _height(lines[afters[here]], x, y) - most < minf(gap, ends.y):
						mate = afters[here]
				if mate < 0:
					_put(to + 4 * singles + (wide - 8 if singles > 1 else 0), lines[here], x, y, 1.0)
					singles += 1
					room -= 1
					continue
				i = heads[cell]
				while i >= 0:
					if whose[i] == mate:
						highs[i] = -1000.0
					i = nexts[i]
				_put(to if pairs else to + wide, lines[here], x, y, 1.0)
				_put(to + 4 if pairs else to + wide + 4, lines[mate], x, y, SPUR)
				pairs += 1
				room -= 2


# How much of a ramp a side is that looks this far down the map.
static func _slant(down: float) -> float:
	return clampf(down * 2.0 - 0.6, 0.0, 1.0)


# The line that a side is on: which way it looks, how far behind it a point is, and how much it goes down for every pixel.
static func _line(a: Vector2, b: Vector2, from: Vector2) -> Vector4:
	var way := (b - a).normalized()
	var turned := Vector2(way.y, -way.x)
	return Vector4(turned.x, turned.y, (from - a).dot(turned), 1.0 / lerpf(STEEP, RAMP, _slant(turned.y)))


# The same for one side of a ring. A short ramp that meets a wall in a corner of the rock is a wall too, where any sides next to
# it that are ramps as well belong to it. So is one near the far edge of the rock.
func _side(ring: PackedVector2Array, which: int, from: Vector2) -> Vector4:
	var sides := ring.size()
	var line := _line(ring[which], ring[(which + 1) % sides], from)
	if line.w > LEVEL:
		return line
	if not _is_rock((ring[which] + ring[(which + 1) % sides]) * 0.5 - Vector2(line.x, line.y) * CLOSE):
		line.w = 1.0 / STEEP
		return line
	var long := ring[which].distance_to(ring[(which + 1) % sides])
	var steep := false
	for step: int in [-1, 1]:
		var last := line
		var i := which
		while long < BRIEF:
			i = posmod(i + step, sides)
			var next := _line(ring[i], ring[(i + 1) % sides], from)
			if next.w > LEVEL:
				steep = steep or (last.x * next.y - last.y * next.x) * step < 0.0
				break
			long += ring[i].distance_to(ring[(i + 1) % sides])
			last = next
	if steep and long < BRIEF:
		line.w = 1.0 / STEEP
	return line


# Where two sides that share a corner are equally high. That's how far along the first one from there, for every pixel into the
# rock, then how much further a cell may be to touch that line with one of its own corners, and how much higher it may be.
static func _meet(one: Vector4, other: Vector4, turn: float) -> Vector3:
	var wide := maxf(other.w * absf(turn), 0.02)
	var slack := CELL * 0.71 * Vector2(one.x * one.w - other.x * other.w, one.y * one.w - other.y * other.w).length() + 0.01
	var bend := one.w - other.w * (one.x * other.x + one.y * other.y)
	return Vector3((bend if turn > 0.0 else -bend) / wide, slack / wide, slack)


# How high the middle of a cell is on that line, seen from the edge.
static func _height(line: Vector4, x: int, y: int) -> float:
	var off := line.z + (x * line.x + y * line.y) * CELL
	return off * line.w if off < 0.0 else off


# Writes a side down for the shader.
func _put(at: int, line: Vector4, x: int, y: int, times: float) -> void:
	var far := (PLUS - clampf(line.z + (x * line.x + y * line.y) * CELL, -DEEP, AWAY)) * times
	if line.w > 3.0 and line.y > 0.4:
		far *= SHEER
	rims.encode_half(at, line.x * far)
	rims.encode_half(at + 2, line.y * far)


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
