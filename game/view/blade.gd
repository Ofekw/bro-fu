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
# One that splits has a beam more on either side. They start this far aside, lean this much, and are this long and this thick
# next to the one in the middle.
const ASIDE := 0.14
const LEAN := 0.2
const PRONG := Vector2(0.44, 0.67)
const PRONG_THICK := 0.85
# How far a curved one has turned at its tip. It leaves the hilt straight and bends back more and more, like a katana, and
# from here on it gets thinner, down to this at the tip.
const BEND := -1.2
const STEPS := 14
const THINS := 0.55
const TIP := 0.4
# Where the kink of a bolt of lightning is, how much of the length it goes back, and how far aside. With a beam on either side
# it's further up, beyond those.
const KINK := 0.55
const HIGH_KINK := 0.68
const BACK := 0.03
const JAG := 0.08
# When it's both curved and kinked, there's only this much to see of the curve or of the kink, whichever is older.
const HINT := 0.55
const KINK_HINT := 0.9
# A piercing one is a needle: how long it is, and how thick at its root and right before its point.
const NEEDLE := 1.3
const ROOT := 1.25
const FINE := 0.34
# One that blows up ends earlier, and beyond a gap a pointed charge of light hangs in front of it: this long, half this wide
# and widest after this share of its length. It's slimmer on a needle. Nothing round, or it would be a wand or worse.
const CUT := 0.62
const GAP := 0.055
const CHARGE := Vector2(0.46, 0.165)
const WIDEST := 0.38
const SLIM := 0.8
# How much of a beam is white, and how far before a point that ends. How far the light round it reaches, how strong that is,
# and how wide the soft edges are that keep it all from looking jagged.
const CORE := 0.5
const SHORT := 0.3
const GLOW := 0.2
const SHINE := 0.42
const SOFT := 0.03
# One that nobody holds would get lost on pale rock, red ones above all. So it has just as much white in it but far more color
# round that: it's this much thicker, and this is how much of it is white then, how far its light reaches and how strong that is.
# By day people find 84 of 100 like this and 71 without. A hard dark edge instead helps nobody.
const LOST := 1.45
const LOST_CORE := 0.35
const LOST_GLOW := 0.32
const LOST_SHINE := 0.6
# How much thicker the beam on the sign of each power-up is, which is much smaller than a sword.
const BOLD := [1.4, 1.2, 1.1, 1.2, 1.2, 1.25, 1.35, 1.3]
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
	var all := _beam(kit, size)
	if Perk.SPLIT in kit:
		for side: float in [-1.0, 1.0]:
			var root := Vector2(0, side * ASIDE * lerpf(1.0, size.y / (THICK * 0.5), 0.5))
			var tip := root + Vector2.from_angle(side * LEAN) * size.x * PRONG.x
			all.push_front(PackedVector3Array([Vector3(root.x, root.y, size.y * PRONG.y), Vector3(tip.x, tip.y, size.y * PRONG.y)]))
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


## The outline of a line in one piece, this much of how thick it is.
static func outline(line: PackedVector3Array, share := 1.0) -> PackedVector2Array:
	var rim := PackedVector2Array()
	var other := PackedVector2Array()
	var last := line.size() - 1
	for i: int in line.size():
		var spot := _flat(line[i])
		var before := (spot - _flat(line[maxi(i - 1, 0)])).normalized()
		var after := (_flat(line[mini(i + 1, last)]) - spot).normalized()
		var way := (before + after).normalized()
		# A corner sticks out further, so that it's as thick on both sides of it.
		var side := way.orthogonal() * line[i].z * share / maxf(0.5, way.dot(after if after else before))
		rim.append(spot - side)
		if side:
			other.append(spot + side)
	_round_off(rim, line[last], line[last - 1], share)
	other.reverse()
	rim.append_array(other)
	_round_off(rim, line[0], line[1], share)
	return rim


## A whole sword with these power-ups that nobody holds, in this color, hilt and all, as a flat mesh in which an ordinary beam is
## 1 long. One that isn't [param hot] has no white in it, because it hurts nobody.
static func flat(kit: Array, tint: Color, hot := true) -> ArrayMesh:
	return _mesh(strokes(kit), [Transform2D.IDENTITY], tint, hot, true)


## One of the two on the sides of a sword that splits, flying on its own. It's only light and nobody can pick it up, so it has no
## hilt.
static func beam(kit: Array, tint: Color) -> ArrayMesh:
	var line := PackedVector3Array()
	for point: Vector3 in strokes(kit)[0]:
		line.append(point * Vector3(Perks.PRONG, 1, PRONG_THICK))
	return _mesh([line], [], tint, true, true)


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
	return _mesh(all, places, tint, true, false)


# Beams and hilts as one mesh, from the back to the front: what glows, the color, the white inside it, and the hilts.
static func _mesh(lines: Array[PackedVector3Array], hilts: Array[Transform2D], tint: Color, hot: bool, lost: bool) -> ArrayMesh:
	var size := absf(hilts[0].get_scale().y) if hilts else 1.0
	var thick := LOST if lost else 1.0
	var white := LOST_CORE if lost else CORE
	var glow := LOST_GLOW if lost else GLOW
	var shine := LOST_SHINE if lost else SHINE
	var paint := Paint.new()
	var bodies: Array[PackedVector2Array] = []
	var cores: Array[PackedVector2Array] = []
	for line: PackedVector3Array in lines:
		bodies.append(outline(line, thick))
		paint.edge(bodies[-1], glow * size, Color(tint, shine), Color(tint, 0.0))
		if hot:
			var inner := line.duplicate()
			if not inner[-1].z:
				inner[-1] = inner[-1].lerp(inner[-2], SHORT) * Vector3(1, 1, 0)
			cores.append(outline(inner, white * thick))
	# All the edges first, so that shapes which lie over each other become one.
	for body: PackedVector2Array in bodies:
		paint.edge(body, SOFT * size, tint, Color(tint, shine))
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


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y)


static func _round_off(rim: PackedVector2Array, end: Vector3, before: Vector3, share: float) -> void:
	if not end.z:
		return
	var from := (_flat(end) - _flat(before)).angle() + PI * 0.5
	for i: int in range(1, 9):
		rim.append(_flat(end) + Vector2.from_angle(from - PI * i / 9.0) * end.z * share)


# The beam in the middle, this long and half this thick, and the charge at its tip if there is one.
static func _beam(kit: Array, size: Vector2) -> Array[PackedVector3Array]:
	var needle := Perk.PIERCE in kit
	var long := size.x * (NEEDLE if needle else 1.0)
	# Its middle, bent or not, in steps.
	var bend := BEND * (HINT if kit.rfind(Perk.BOUNCE) > kit.find(Perk.RETURN) else 1.0) if Perk.RETURN in kit else 0.0
	var spine: Array[Transform2D] = [Transform2D.IDENTITY]
	for i: int in STEPS:
		var turn := bend * pow((i + 0.5) / STEPS, 1.4)
		spine.append(Transform2D(turn, spine[-1].origin + Vector2.from_angle(turn) * long / STEPS))
	# Where along it something changes: its direction or how thick it is.
	var stops: Array[float] = [0.0, 1.0]
	if needle:
		stops.append(0.9)
	if bend:
		for i: int in range(1, STEPS):
			stops.append(float(i) / STEPS)
	var end := 1.0
	if Perk.BLAST in kit:
		end = CUT
		stops.append(end)
		stops = stops.filter(func(along: float) -> bool: return along <= end)
	stops.sort()
	var jag := JAG * size.x * (KINK_HINT if kit.rfind(Perk.RETURN) > kit.find(Perk.BOUNCE) else 1.0) if Perk.BOUNCE in kit else 0.0
	var kink := (HIGH_KINK if Perk.SPLIT in kit else KINK) * size.x / long
	if end < 1.0:
		kink = minf(kink, end * 0.62)
	var line := PackedVector3Array()
	for along: float in stops:
		if not jag or along < kink:
			line.append(_spot(spine, along, jag * along / (kink + BACK), size.y * _width(along, needle, bend != 0.0)))
	if jag:
		line.append(_spot(spine, kink + BACK, jag, size.y * _width(kink, needle, bend != 0.0)))
		line.append(_spot(spine, kink - BACK, -jag, size.y * _width(kink, needle, bend != 0.0)))
		for along: float in stops:
			if along >= kink:
				line.append(_spot(spine, along, jag * (along - 1.0) / (1.0 - kink + BACK), size.y * _width(along, needle, bend != 0.0)))
	var all: Array[PackedVector3Array] = [line]
	if end < 1.0:
		# It grows less than the beam does, or a giant one would be nothing else.
		var swell := sqrt(size.y / (THICK * 0.5))
		var way := (_flat(line[-1]) - _flat(line[-2])).normalized()
		var near := _flat(line[-1]) + way * (line[-1].z + GAP * swell)
		var charge := PackedVector3Array()
		for corner: Vector2 in [Vector2.ZERO, Vector2(WIDEST, CHARGE.y * (SLIM if needle else 1.0)), Vector2(1, 0)]:
			var spot := near + way * corner.x * CHARGE.x * swell
			charge.append(Vector3(spot.x, spot.y, corner.y * swell))
		all.append(charge)
	return all


# How thick it is after this share of its length, next to an ordinary one.
static func _width(along: float, needle: bool, curved: bool) -> float:
	if not needle:
		return remap(maxf(along, THINS), THINS, 1.0, 1.0, TIP) if curved else 1.0
	return remap(along, 0.0, 0.9, ROOT, FINE) if along <= 0.9 else remap(along, 0.9, 1.0, FINE, 0.0)

# A spot this far along a line of steps and this far aside.
static func _spot(spine: Array[Transform2D], along: float, aside: float, half: float) -> Vector3:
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
			# A corner sticks out further, so the band is as wide on both sides of it. A point would throw a long ray.
			var lean := out.dot(after)
			_points.append(shape[i])
			_colors.append(near)
			_points.append(shape[i] + out * width / (lean if lean > 0.6 else 1.0))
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
