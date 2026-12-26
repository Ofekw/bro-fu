## What a beam of light looks like with any power-ups on it: a few lines, each of them wider or narrower on the way. Every
## power-up changes something else about it, so any three can be told from the outline alone, and it's still a sword. The
## fight, the prize on the map and the signs in the interface all draw these.
##
## A line is a list of points, in lengths of an ordinary beam. x is how far along the beam it is from the upper end of the
## hilt, y how far aside, which is down for somebody who faces right, and z half of how thick it is there. The hilt lies from
## -HILT to 0, and what's beyond that comes out of its lower end. An end that's thicker than nothing is round.
extends RefCounted

const Perks = preload("res://game/perks.gd")
const Perk = Perks.Perk

## How thick an ordinary beam is and how long its hilt, next to how long it is.
const THICK := 0.18
const HILT := 0.4
# How much longer and thicker a giant one is, and how long each half of a double one is.
const GIANT := Vector2(1.7, 2.1)
const HALF := 0.8
# One that splits has two more beams that lean this far to either side, this long and this thick next to the one in the middle.
# If that has a kink, they're shorter to keep out of its way.
const LEAN := 0.6
const PRONG := Vector2(0.5, 0.8)
const STUB := 0.36
# How far a curved one has turned at its tip. It leaves the hilt straight and bends back more and more, like a katana.
const BEND := -1.2
const STEPS := 14
# Where the kink of a bolt of lightning begins and ends, and how far aside that is.
const KINK := Vector2(0.58, 0.52)
const JAG := 0.15
# How big the ball at the tip is. A spearhead: how far it begins before the tip, is widest and ends behind it, and how wide.
const BALL := 0.19
const HEAD := Vector3(-0.32, -0.17, 0.2)
const EDGE := 0.17
# The newest of these four is what you see first. Of the older ones there's only this much left, so that it's still a sword.
const HINTS := {Perk.RETURN: 0.55, Perk.BOUNCE: 0.55, Perk.PIERCE: 0.7, Perk.BLAST: 0.75}
# The color round the white of a beam: this wide, and this share of how thick it is more. How far the light round it reaches,
# how strong that is, and how wide the soft edges are that keep it all from looking jagged.
const RIM := Vector2(0.018, 0.3)
const GLOW := 0.2
const SHINE := 0.42
const SOFT := 0.03
# How much thicker the beam on the sign of each power-up is, which is much smaller than a sword.
const BOLD := [1.4, 1.2, 1.1, 1.3, 1.3, 1.25, 1.3, 1.3]
# Geometry2D rounds corners off by a quarter of a unit, so it works on shapes that are this much bigger.
const FINE := 100.0
# The parts of a hilt, from the back to the front, and half of how thick it is.
const GRIP := 0.11
const STEEL := [
	[Rect2(-0.4, -0.085, 0.4, 0.17), Color("6a78c8")],
	[Rect2(-0.4, -0.05, 0.4, 0.045), Color("b9c4f4")],
	[Rect2(-0.4, -0.105, 0.07, 0.21), Color("8f9ce0")],
	[Rect2(-0.1, -0.11, 0.11, 0.22), Color("e8ecff")],
]


## The beam of one sword with these power-ups, the oldest first, as thick as it is or bolder. Whoever has TWIN holds two like
## this, the one in their left hand as a mirror image.
static func strokes(kit: Array, bold := 1.0) -> Array[PackedVector3Array]:
	var size := Vector2(1, THICK * 0.5 * bold)
	if Perk.GIANT in kit:
		size *= GIANT
	if Perk.DOUBLE in kit:
		size.x *= HALF
	var all: Array[PackedVector3Array] = []
	if Perk.SPLIT in kit:
		for lean: float in [-LEAN, LEAN]:
			var tip := Vector2.from_angle(lean) * size.x * (STUB if Perk.BOUNCE in kit else PRONG.x)
			all.append(PackedVector3Array([Vector3(0, 0, size.y * PRONG.y), Vector3(tip.x, tip.y, size.y * PRONG.y)]))
	all.append_array(_beam(kit, size))
	if Perk.DOUBLE in kit:
		for line: PackedVector3Array in all.duplicate():
			# The mirror image, not the same one turned round: two of those crossed would make a pinwheel that nobody wants to
			# see. A curved one is a bow.
			all.append(moved(line, Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(-HILT, 0))))
	return all


## The same line somewhere else, turned and made bigger.
static func moved(line: PackedVector3Array, place: Transform2D) -> PackedVector3Array:
	# Less than nothing in a mirror image.
	var size := absf(place.get_scale().y)
	var there := PackedVector3Array()
	for point: Vector3 in line:
		var spot := place * Vector2(point.x, point.y)
		there.append(Vector3(spot.x, spot.y, point.z * size))
	return there


## The outline of a line in one piece, this much of how thick it is and that much more.
static func outline(line: PackedVector3Array, share := 1.0, more := 0.0) -> PackedVector2Array:
	var rim := PackedVector2Array()
	var other := PackedVector2Array()
	var last := line.size() - 1
	for i: int in line.size():
		var spot := _flat(line[i])
		var side := (_flat(line[mini(i + 1, last)]) - _flat(line[maxi(i - 1, 0)])).normalized().orthogonal() * (line[i].z * share + more)
		rim.append(spot - side)
		if side:
			other.append(spot + side)
	_round_off(rim, line[last], line[last - 1], share, more)
	other.reverse()
	rim.append_array(other)
	_round_off(rim, line[0], line[1], share, more)
	return rim


## A whole sword with these power-ups in this color, hilt and all, as a flat mesh in which an ordinary beam is 1 long. One that
## isn't [param hot] has no white in it, because it hurts nobody.
static func flat(kit: Array, tint: Color, hot := true) -> ArrayMesh:
	return _mesh(strokes(kit), [Transform2D.IDENTITY], tint, hot)


## A power-up as a sign: the sword it makes of an ordinary one, in this color and in a circle that's 1 wide.
static func sign_of(perk: Perk, tint: Color) -> ArrayMesh:
	var places: Array[Transform2D] = [Transform2D.IDENTITY]
	if perk == Perk.TWIN:
		places = [Transform2D(0.42, Vector2(-0.1, -0.16)), Transform2D(-0.42, Vector2(1, -1), 0, Vector2(-0.1, 0.16))]
	var all: Array[PackedVector3Array] = []
	var ends := PackedVector3Array()
	for place: Transform2D in places:
		var butt := place * Vector2(-HILT, 0)
		ends.append(Vector3(butt.x, butt.y, GRIP))
		for line: PackedVector3Array in strokes([perk], BOLD[perk]):
			all.append(moved(line, place))
			ends.append_array(all[-1])
	var box := Rect2(_flat(ends[0]), Vector2.ZERO)
	for point: Vector3 in ends:
		box = box.merge(Rect2(_flat(point), Vector2.ZERO).grow(point.z))
	var far := 0.0
	for point: Vector3 in ends:
		far = maxf(far, _flat(point).distance_to(box.get_center()) + point.z)
	# It leans up to the right, like a sword in a hand.
	var fit := Transform2D(-PI * 0.25, Vector2.ZERO).scaled(Vector2.ONE * 0.5 / far) * Transform2D(0, -box.get_center())
	for i: int in all.size():
		all[i] = moved(all[i], fit)
	for i: int in places.size():
		places[i] = fit * places[i]
	return _mesh(all, places, tint, true)


# Beams and hilts as one mesh, from the back to the front: what glows, the color, the white inside it, and the hilts.
static func _mesh(lines: Array[PackedVector3Array], hilts: Array[Transform2D], tint: Color, hot: bool) -> ArrayMesh:
	var size := absf(hilts[0].get_scale().y)
	var paint := Paint.new()
	var bodies: Array[PackedVector2Array] = []
	for line: PackedVector3Array in lines:
		bodies.append(_filled(line))
		paint.edge(bodies[-1], GLOW * size, Color(tint, SHINE), Color(tint, 0.0))
	var cores: Array[PackedVector2Array] = []
	for i: int in lines.size() if hot else 0:
		var widest := 0.0
		for point: Vector3 in lines[i]:
			widest = maxf(widest, point.z)
		cores.append_array(_resized(Geometry2D.offset_polygon(_scaled(bodies[i], FINE), FINE * (-RIM.x * size - RIM.y * widest),
			Geometry2D.JOIN_MITER), size))
	# All the edges first, so that shapes which lie over each other become one.
	for body: PackedVector2Array in bodies:
		paint.edge(body, SOFT * size, tint, Color(tint, SHINE))
	for body: PackedVector2Array in bodies:
		paint.fill(body, tint)
	for core: PackedVector2Array in cores:
		paint.edge(core, SOFT * size, Color.WHITE, tint)
	for core: PackedVector2Array in cores:
		paint.fill(core, Color.WHITE)
	for place: Transform2D in hilts:
		for part: Array in STEEL:
			paint.fill(place * PackedVector2Array([part[0].position, Vector2(part[0].end.x, part[0].position.y), part[0].end,
				Vector2(part[0].position.x, part[0].end.y)]), part[1])
	return paint.done()


# Everything that's inside a line.
static func _filled(line: PackedVector3Array) -> PackedVector2Array:
	var path := PackedVector2Array()
	for point: Vector3 in line:
		if not is_equal_approx(point.z, line[0].z):
			return outline(line)
		path.append(_flat(point))
	return _resized(Geometry2D.offset_polyline(_scaled(path, FINE), line[0].z * FINE, Geometry2D.JOIN_MITER, Geometry2D.END_ROUND), line[0].z / THICK)[0]


static func _scaled(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	return Transform2D.IDENTITY.scaled(Vector2.ONE * by) * shape


# What Geometry2D has made, as big as it was, without the points that are too close together to be seen.
static func _resized(shapes: Array[PackedVector2Array], size: float) -> Array[PackedVector2Array]:
	var all: Array[PackedVector2Array] = []
	for shape: PackedVector2Array in shapes:
		var fewer := PackedVector2Array()
		for point: Vector2 in _scaled(shape, 1.0 / FINE):
			if fewer.is_empty() or fewer[-1].distance_to(point) > SOFT * 0.4 * size:
				fewer.append(point)
		all.append(fewer)
	return all

static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y)


static func _round_off(rim: PackedVector2Array, end: Vector3, before: Vector3, share: float, more: float) -> void:
	if not end.z:
		return
	var from := (_flat(end) - _flat(before)).angle() + PI * 0.5
	for i: int in range(1, 6):
		rim.append(_flat(end) + Vector2.from_angle(from - PI * i / 6.0) * (end.z * share + more))


# How much there is to see of a power-up: all of the newest one, a hint of the others, and nothing of one that isn't there.
static func _share(kit: Array, perk: Perk) -> float:
	for i: int in range(kit.size() - 1, -1, -1):
		if kit[i] == perk:
			return 1.0
		if kit[i] in HINTS:
			return HINTS[perk] if perk in kit else 0.0
	return 0.0


# The beam in the middle, this long and half this thick, with whatever is at its tip.
static func _beam(kit: Array, size: Vector2) -> Array[PackedVector3Array]:
	var ball := _share(kit, Perk.BLAST)
	var head := _share(kit, Perk.PIERCE)
	# What's at the tip grows less than the beam does, or a giant one would be nothing else.
	var swell := sqrt(size.y / (THICK * 0.5))
	# The beam itself ends where that begins. With both, the ball is the last thing before the point.
	var long := size.x
	if head:
		long += HEAD.x * swell * (1.0 if head == 1.0 else 0.4)
	elif ball:
		long -= BALL * 0.4 * swell
	var spine: Array[Transform2D] = [Transform2D.IDENTITY]
	for i: int in STEPS:
		var turn := BEND * _share(kit, Perk.RETURN) * pow((i + 0.5) / STEPS, 1.4)
		spine.append(Transform2D(turn, spine[-1].origin + Vector2.from_angle(turn) * long / STEPS))
	var line := PackedVector3Array()
	var jag := JAG * size.x * _share(kit, Perk.BOUNCE)
	var last := roundi(STEPS * KINK.x) if jag else STEPS
	for i: int in range(0, last + 1):
		line.append(_beside(spine, i * (KINK.x if jag else 1.0) / last, jag * i / last, size.y))
	if jag:
		for i: int in range(last, -1, -1):
			line.append(_beside(spine, 1.0 - i * (1.0 - KINK.y) / last, -jag * i / last, size.y))
	if Perk.RETURN not in kit:
		# It's straight between the corners.
		line = PackedVector3Array([line[0], line[last], line[last + 1], line[-1]] if jag else [line[0], line[-1]])
	var all: Array[PackedVector3Array] = [line]
	var tip := spine[-1]
	if ball:
		var round_one := PackedVector3Array()
		for i: int in 13:
			var turn := PI * i / 12.0
			var spot := tip * Vector2(-cos(turn) * BALL * swell * ball, 0)
			round_one.append(Vector3(spot.x, spot.y, sin(turn) * BALL * swell * ball if i % 12 else 0.0))
		all.append(round_one)
	if head:
		var point := PackedVector3Array()
		for corner: Vector2 in [Vector2(0, size.y), Vector2((HEAD.y - HEAD.x) * swell * head, EDGE * swell * head), Vector2((HEAD.z - HEAD.x) * swell * head, 0)]:
			var spot := tip * Vector2(corner.x, 0)
			point.append(Vector3(spot.x, spot.y, corner.y))
		all.append(point)
	return all


# A spot this far along a line of steps and this far aside.
static func _beside(spine: Array[Transform2D], along: float, aside: float, half: float) -> Vector3:
	var step := clampf(along, 0.0, 1.0) * (spine.size() - 1)
	var before := spine[floori(step)]
	var after := spine[ceili(step)]
	var spot := before.origin.lerp(after.origin, step - floorf(step)) + after.y * aside
	return Vector3(spot.x, spot.y, half)


# Triangles in many colors that become one mesh.
class Paint:
	var _points := PackedVector2Array()
	var _colors := PackedColorArray()
	var _corners := PackedInt32Array()


	func fill(shape: PackedVector2Array, tint: Color) -> void:
		for corner: int in Geometry2D.triangulate_polygon(shape):
			_corners.append(_points.size() + corner)
		for point: Vector2 in shape:
			_points.append(point)
			_colors.append(tint)


	# A band round the outside of a shape, from one color at its edge to another this far from it.
	func edge(shape: PackedVector2Array, width: float, near: Color, far: Color) -> void:
		var all := shape.size()
		var first := _points.size()
		var area := 0.0
		for i: int in all:
			area += shape[i].cross(shape[(i + 1) % all])
		for i: int in all:
			var after := (shape[(i + 1) % all] - shape[i]).normalized().orthogonal() * signf(area)
			var before := (shape[i] - shape[i - 1]).normalized().orthogonal() * signf(area)
			var out := (before + after).normalized()
			_points.append(shape[i])
			_colors.append(near)
			# A corner sticks out further, so the band is as wide on both sides of it.
			_points.append(shape[i] + out * width / maxf(0.6, out.dot(after)))
			_colors.append(far)
			var here := first + i * 2
			var next := first + (i + 1) % all * 2
			_corners.append_array([here, here + 1, next, next, here + 1, next + 1])


	func done() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_INDEX] = _corners
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
