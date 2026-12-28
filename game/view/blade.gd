## What a beam of light looks like with any power-ups on it: a few lines, each of them wider or narrower on the way. Every
## power-up changes something else about it, so any three can be told from the outline alone, and it's still a sword.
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
# One that drags people along curls back at its tip like a fishhook, so that the point of that looks home: from its middle to the
# beam, how far it turns, in how many steps, how long its point is, and how thick it all is, next to the beam.
const BOW := 0.19
const CURLS := 3.3
const BENDS := 9
const POINT := 0.24
const HOOKED := 0.85
# Where the kink of a bolt of lightning is, how much of the length it goes back, and how far aside. With a beam on either side
# it's further up, beyond those.
const KINK := 0.55
const HIGH_KINK := 0.68
const BACK := 0.03
const JAG := 0.08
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
# One that nobody holds would get lost on pale rock, red ones above all. So it's this much thicker, and all of that is color: this
# much of an ordinary one is white, and that ends this far before a point. By day people find 84 of 100 like this and 71 without. A
# hard dark edge instead helps nobody.
const LOST := 1.45
const CORE := 0.51
const SHORT := 0.3
# While it only falls it hurts nobody, so what would be white has this much of its colour. Without any of that, several beams on one sword
# would run into each other.
const PALE := 0.42
# While its owner fights with the golden one, it's turned down to this much of an ordinary beam, and to this much of its light.
const DIM := 0.5
const DIM_SHINE := 0.4
# How far the light round it reaches, how strong that is, and how wide the soft edges are that keep it all from looking jagged.
const GLOW := 0.32
const SHINE := 0.6
const SOFT := 0.03
# The parts of a hilt, from the back to the front.
const STEEL := [
	[Rect2(-0.4, -0.085, 0.4, 0.17), Color("6a78c8")],
	[Rect2(-0.4, -0.05, 0.4, 0.045), Color("b9c4f4")],
	[Rect2(-0.4, -0.105, 0.07, 0.21), Color("8f9ce0")],
	[Rect2(-0.1, -0.11, 0.11, 0.22), Color("e8ecff")],
]


# The golden sword as metal: in the light, its own tone and in the shade, the dark line round it and how wide that is, and what
# its grip is wrapped in.
const GILDED: Array[Color] = [Color("fff2b0"), Color("ffc93a"), Color("e98a14")]
const OUTLINE := Color("1b0b33")
const RIM := 0.055
const WRAPPED := Color("2f2e3a")
# Its blade is this much broader than a beam, at the hand and where its point begins. The point starts this far before the end of
# a beam and reaches this far beyond, next to half of how thick that is.
const BROADER := Vector2(1.73, 1.45)
const POINTED := Vector2(2.4, 1.2)
# One side of the crown that guards the hand, how thick its grip and its knob are, and how much bigger all that is on a giant one.
const CROWN: Array[Vector2] = [Vector2(-0.083, 0.306), Vector2(0.236, 0.431), Vector2(0.069, 0.285), Vector2(0.208, 0.236), Vector2(0.056, 0.146)]
const HELD := Vector2(0.055, 0.09)
const GRAND := 1.45
# A glint runs from the hand to the point in this many seconds, flashes there for this many, and comes again after this many.
const RUNS := 0.35
const FLASHES := 0.25
const AGAIN := 1.6
# How far the long arms of that star reach, and how far in it goes between them.
const STAR := Vector2(0.2, 0.045)


## The beam of one sword with these power-ups, the oldest first. Whoever has TWIN holds two like this, the one in their left
## hand as a mirror image.
static func strokes(kit: Array) -> Array[PackedVector3Array]:
	var size := Vector2(1, THICK * 0.5)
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


## The outline of a line in one piece, this much of how thick it is. Its ends are round, or else [param blunt].
static func outline(line: PackedVector3Array, share := 1.0, blunt := false) -> PackedVector2Array:
	var edges := _edges(line, share)
	var rim := edges[0]
	var other := edges[1]
	var last := line.size() - 1
	for end: int in [last, 0]:
		if not line[end].z:
			other.remove_at(end)
	if not blunt:
		_round_off(rim, line[last], line[last - 1], share)
	other.reverse()
	rim.append_array(other)
	if not blunt:
		_round_off(rim, line[0], line[1], share)
	return rim


## A whole sword with these power-ups that nobody holds, in this color, hilt and all, as a flat mesh in which an ordinary beam is
## 1 long. One that isn't [param hot] is pale instead of white inside, because it hurts nobody. A [param dim] one is only a thin beam.
static func flat(kit: Array, tint: Color, hot := true, dim := false) -> ArrayMesh:
	return _mesh(strokes(kit), true, tint, hot, dim)


## One of the two on the sides of a sword that splits, flying on its own. It's only light and nobody can pick it up, so it has no
## hilt.
static func beam(kit: Array, tint: Color) -> ArrayMesh:
	var line := PackedVector3Array()
	for point: Vector3 in strokes(kit)[0]:
		line.append(point * Vector3(Perks.PRONG, 1, PRONG_THICK))
	return _mesh([line], false, tint, true)


## The golden sword with these power-ups, as solid metal: every beam is a broad blade with a ridge, which leaves one side of it in the
## light, and a crown guards the hand. Its hilt reaches from -[param gap] to 0. The light comes from where y is less, or from the
## other side if it isn't [param up].
static func metal(kit: Array, up := true, gap := HILT) -> Paint:
	var size := GRAND if Perk.GIANT in kit else 1.0
	var lines := strokes(kit)
	var blades: Array[PackedVector3Array] = []
	for line: PackedVector3Array in lines.slice(0, lines.size() / 2) if Perk.DOUBLE in kit else lines:
		blades.append(_forged(line, Perk.BLAST in kit))
	var crown := PackedVector2Array()
	for i: int in CROWN.size() * 2:
		crown.append((CROWN[i] if i < CROWN.size() else CROWN[CROWN.size() - 1 - i] * Vector2(1, -1)) * size)
	var grip := PackedVector2Array()
	for corner: Vector2 in [Vector2(-gap, -1), Vector2(0, -1), Vector2(0, 1), Vector2(-gap, 1)]:
		grip.append(corner * Vector2(1, HELD.x * size))
	var ends: Array[PackedVector2Array] = [crown]
	if Perk.DOUBLE in kit:
		var other := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(-gap, 0))
		ends.append(other * crown)
		for blade: PackedVector3Array in blades.duplicate():
			blades.append(moved(blade, other))
	else:
		var knob := PackedVector2Array()
		for i: int in 8:
			knob.append(Vector2(-gap - 0.02, 0) + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * HELD.y * size)
		ends.append(knob)
	var paint := Paint.new()
	# All the dark lines first, so that none of them cuts into what lies beside it.
	for blade: PackedVector3Array in blades:
		paint.edge(outline(blade, 1.0, true), RIM, OUTLINE, OUTLINE)
	for shape: PackedVector2Array in [grip] + ends:
		paint.edge(shape, RIM, OUTLINE, OUTLINE)
	var light := Vector2(-0.3, -1 if up else 1)
	for blade: PackedVector3Array in blades:
		var edges := _edges(blade)
		for i: int in blade.size() - 1:
			var from := _flat(blade[i])
			var to := _flat(blade[i + 1])
			var lit := (to - from).normalized().orthogonal().dot(light)
			for side: int in 2:
				var faces := lit if side else -lit
				paint.quad([from, to, edges[side][i + 1], edges[side][i]], GILDED[0 if faces > 0.35 else 2 if faces < -0.35 else 1])
	paint.fill(grip, WRAPPED)
	for shape: PackedVector2Array in ends:
		paint.fill(shape, GILDED[1])
	return paint


## Where the glint on a golden one with these power-ups is after this many seconds, and how big, which is 0 while there's none.
static func gleam(kit: Array, since: float) -> Vector3:
	var at := fmod(since, AGAIN)
	if at > RUNS + FLASHES:
		return Vector3.ZERO
	var line := _forged(strokes(kit)[2 if Perk.SPLIT in kit else 0], Perk.BLAST in kit)
	var left := 0.0
	for i: int in range(1, line.size()):
		left += _flat(line[i]).distance_to(_flat(line[i - 1]))
	left *= minf(1.0, at / RUNS)
	for i: int in range(1, line.size()):
		var step := _flat(line[i]).distance_to(_flat(line[i - 1]))
		if left <= step or i == line.size() - 1:
			var spot := _flat(line[i - 1]).lerp(_flat(line[i]), minf(1.0, left / step))
			var flash := (at - RUNS) / FLASHES
			return Vector3(spot.x, spot.y, 0.75 if flash < 0.0 else 1.6 * sin(PI * lerpf(0.25, 1.0, flash)))
		left -= step
	return Vector3.ZERO


## The glint itself, a star round its middle.
static func star() -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in 8:
		made.append(Vector2.from_angle(TAU * i / 8.0) * (STAR.y if i % 2 else STAR.x))
	return made


# A beam as a blade: broader, and with a point instead of a round end. If something hangs in front of it, it's no longer for that.
# And that itself stays as it is.
static func _forged(line: PackedVector3Array, charged: bool) -> PackedVector3Array:
	if not line[0].z:
		return line
	var long := 0.0
	for i: int in range(1, line.size()):
		long += _flat(line[i]).distance_to(_flat(line[i - 1]))
	var made := PackedVector3Array()
	var along := 0.0
	for i: int in line.size():
		along += _flat(line[i]).distance_to(_flat(line[maxi(i - 1, 0)]))
		made.append(line[i] * Vector3(1, 1, lerpf(BROADER.x, BROADER.y, along / long)))
	var end := line[-1]
	if end.z:
		var step := _flat(end) - _flat(line[-2])
		var way := step.normalized()
		var root := _flat(end) - way * minf(POINTED.x * end.z, step.length() * 0.6)
		var tip := _flat(end) + way * (0.0 if charged else POINTED.y * end.z)
		made[-1] = Vector3(root.x, root.y, made[-1].z)
		made.append(Vector3(tip.x, tip.y, 0))
	return made


# Beams and maybe a hilt as one mesh, from the back to the front: what glows, the color, the white or pale line inside it, and the hilt.
static func _mesh(lines: Array[PackedVector3Array], hilt: bool, tint: Color, hot: bool, dim := false) -> ArrayMesh:
	var paint := Paint.new()
	var bodies: Array[PackedVector2Array] = []
	var cores: Array[PackedVector2Array] = []
	for line: PackedVector3Array in lines:
		bodies.append(outline(line, DIM if dim else LOST))
		paint.edge(bodies[-1], GLOW * (DIM if dim else 1.0), Color(tint, SHINE * (DIM_SHINE if dim else 1.0)), Color(tint, 0.0))
		if not dim:
			var inner := line.duplicate()
			if not inner[-1].z:
				inner[-1] = inner[-1].lerp(inner[-2], SHORT) * Vector3(1, 1, 0)
			cores.append(outline(inner, CORE))
	# All the edges first, so that shapes which lie over each other become one.
	for body: PackedVector2Array in bodies:
		paint.edge(body, SOFT, tint, Color(tint, SHINE))
	for body: PackedVector2Array in bodies:
		paint.fill(body, tint)
	var heart := Color.WHITE if hot else Color.WHITE.lerp(tint, PALE)
	for core: PackedVector2Array in cores:
		paint.edge(core, SOFT, heart, tint)
	for core: PackedVector2Array in cores:
		paint.fill(core, heart)
	for part: Array in STEEL if hilt else []:
		var box: Rect2 = part[0]
		paint.fill([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)], part[1])
	return paint.done()


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y)


# Both edges of a line, this much of how thick it is from its middle: the one with more y for one that goes to the right, then
# the other.
static func _edges(line: PackedVector3Array, share := 1.0) -> Array[PackedVector2Array]:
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
		other.append(spot + side)
	return [rim, other]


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
	var hooked := Perk.HOOK in kit
	var charged := Perk.BLAST in kit
	# Where along it something changes: its direction or how thick it is.
	var stops: Array[float] = [0.0, 1.0]
	if needle:
		stops.append(0.9)
	var end := CUT if charged else 1.0
	if hooked:
		# As long as any other, hook and all. A charge hangs on that, like bait.
		end = 1.0 - BOW * size.x / long
	if end < 1.0:
		stops.append(end)
		stops = stops.filter(func(along: float) -> bool: return along <= end)
	stops.sort()
	var jag := JAG * size.x if Perk.BOUNCE in kit else 0.0
	var kink := (HIGH_KINK if Perk.SPLIT in kit else KINK) * size.x / long
	if end < 1.0:
		kink = minf(kink, end * (0.62 if charged and not hooked else 0.7))
	var line := PackedVector3Array()
	for along: float in stops:
		if not jag or along < kink:
			line.append(Vector3(along * long, jag * along / (kink + BACK), size.y * _width(along, needle)))
	if jag:
		line.append(Vector3((kink + BACK) * long, jag, size.y * _width(kink, needle)))
		line.append(Vector3((kink - BACK) * long, -jag, size.y * _width(kink, needle)))
		for along: float in stops:
			if along >= kink:
				line.append(Vector3(along * long, jag * (along - 1.0) / (1.0 - kink + BACK), size.y * _width(along, needle)))
	if hooked:
		var from := _flat(line[-1])
		var on := (from - _flat(line[-2])).normalized() * BOW * size.x
		var up := on.orthogonal()
		var thick := line[-1].z * HOOKED
		for i: int in range(1, BENDS + 1):
			var turned := (PI if charged else CURLS) * i / BENDS
			var spot := from + up + on * sin(turned) - up * cos(turned)
			line.append(Vector3(spot.x, spot.y, thick))
		if not charged:
			var last := _flat(line[-1])
			var tip := last + (last - _flat(line[-2])).normalized() * POINT * size.x
			line.append(Vector3(tip.x, tip.y, 0))
	var all: Array[PackedVector3Array] = [line]
	if charged:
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
static func _width(along: float, needle: bool) -> float:
	if not needle:
		return 1.0
	return remap(along, 0.0, 0.9, ROOT, FINE) if along <= 0.9 else remap(along, 0.9, 1.0, FINE, 0.0)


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


	# From the middle out to there, this wide to either side and in this color where it begins, and gone at its end.
	func ray(tip: Vector2, side: Vector2, tint: Color) -> void:
		_corners.append_array([_points.size(), _points.size() + 1, _points.size() + 2])
		_points.append_array([side, tip, -side])
		_colors.append_array([tint, Color(tint, 0.0), tint])


	func quad(shape: Array[Vector2], tint: Color) -> void:
		for corner: int in [0, 1, 2, 0, 2, 3]:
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


	# The same as something that stands in the world, this big and with y up.
	func solid(size: float) -> ArrayMesh:
		var spots := PackedVector3Array()
		var ways := PackedVector3Array()
		var tints := PackedColorArray()
		for i: int in _points.size():
			spots.append(Vector3(_points[i].x, -_points[i].y, 0) * size)
			ways.append(Vector3.BACK)
			tints.append(_colors[i])
		var corners := _corners.duplicate()
		for i: int in range(0, corners.size(), 3):
			var from := _points[corners[i]]
			if (_points[corners[i + 1]] - from).cross(_points[corners[i + 2]] - from) > 0.0:
				var last := corners[i + 1]
				corners[i + 1] = corners[i + 2]
				corners[i + 2] = last
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_NORMAL] = ways
		arrays[Mesh.ARRAY_COLOR] = tints
		arrays[Mesh.ARRAY_INDEX] = corners
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
