extends RefCounted

# What flies off the fallen. Each loses the one thing that everybody knows him by, a bit larger than life, unless that's his arm. It
# bounces in the simulation's pixels, y down, and shrinks away soon after it lands, so nobody mistakes the litter for a fighter.

const Surfaces := preload("res://game/view/crew/surfaces.gd")
const Relief := preload("res://game/relief.gd")

enum Kind { GLASSES, BADGE, TAGS }

const MOST := 96
# What each bro loses, by his number: one thing each, or nobody could tell what any of it is. If it's more, the first of it flies
# highest. The Bro-800 loses nothing but his steel arm, see wreck.gd.
const OWN := [[Kind.GLASSES], [Kind.BADGE], [Kind.TAGS], []]
const LARGER := 1.0
# What of it comes off his head.
const WORN := [Kind.GLASSES]
# By kind: how high it bounces, and how far its middle is from the floor once it lies there.
const BOUNCE := [0.3, 0.4, 0.2]
const REST := [3.2, 5.2, 6.3]
# How many seconds something lasts at most, and how many it lies there.
const LIFE := Vector2(2.2, 3.0)
const STAYS := 1.0
# The dark rim. See scrap.gdshader for the missing alpha.
const EDGE := Color("05054d", 0.0)


class Scrap:
	var kind: Kind
	var at: Vector2
	var depth := 0.0
	# Pixels a second, y down and z toward the camera.
	var go := Vector3.ZERO
	var turn := Quaternion.IDENTITY
	var axis := Vector3.BACK
	var rate := 0.0
	var size := 1.0
	var age := 0.0
	var life := LIFE.y
	var lying := false
	var ledge: Surfaces.Ledge
	# Over the lying canyon, the line of the map that it's above.
	var over := NAN
	# How it's going to lie, and whether it does yet.
	var goal := Quaternion.IDENTITY
	var flat := false


# Cuts things out of coloured paper, in pixels around their middle.
class Cutter:
	var kind := Kind.GLASSES
	var _points := PackedVector3Array()
	var _ways := PackedVector3Array()
	var _inks := PackedColorArray()
	var _marks := PackedVector2Array()
	var _order := PackedInt32Array()

	# One flat face, with its corners anticlockwise as seen from outside.
	func face(corners: Array, ink: Color) -> void:
		var a: Vector3 = corners[0]
		var way := (corners[1] - a as Vector3).cross(corners[2] - a as Vector3).normalized()
		var first := _points.size()
		for corner: Vector3 in corners:
			_points.append(corner / 32.0)
			_ways.append(way)
			_inks.append(ink)
			_marks.append(Vector2(kind, 0))
		for i: int in range(1, corners.size() - 1):
			_order.append_array(PackedInt32Array([first, first + i + 1, first + i]))

	# A flat shape so far in front of the middle, or behind it and seen from there.
	func patch(shape: Array, ink: Color, high: float) -> void:
		var corners := []
		for spot: Vector2 in shape:
			corners.append(Vector3(spot.x, spot.y, high))
		if high < 0.0:
			corners.reverse()
		face(corners, ink)

	# A sheet with two sides and a dark rim.
	func sheet(shape: Array, front: Color, back: Color, rim := 1.1) -> void:
		var wider := grown(shape, rim)
		patch(wider, EDGE, 0.01)
		patch(wider, EDGE, -0.01)
		patch(shape, front, 0.6)
		patch(shape, back, -0.6)

	func strip(a: Vector2, b: Vector2, thick: float, ink: Color, high: float) -> void:
		patch(bar(a, b, thick), ink, high)

	# Something painted on both sides of a sheet.
	func mark(shape: Array, ink: Color, high := 0.9) -> void:
		patch(shape, ink, high)
		patch(shape, ink, -high)

	static func bar(a: Vector2, b: Vector2, thick: float) -> Array:
		var side := (b - a).normalized().orthogonal() * thick * 0.5
		return [a + side, b + side, b - side, a - side]

	static func disc(radius: float, sides: int, at := Vector2.ZERO) -> Array:
		return range(sides).map(func(i: int) -> Vector2: return at + Vector2.from_angle((i + 0.5) * TAU / sides) * radius)

	# The same shape, turned round its middle and put somewhere else.
	static func put(shape: Array, angle: float, at: Vector2) -> Array:
		return shape.map(func(spot: Vector2) -> Vector2: return spot.rotated(angle) + at)

	static func box(wide: float, high: float, at := Vector2.ZERO) -> Array:
		var x := wide * 0.5
		var y := high * 0.5
		return [at + Vector2(-x, -y), at + Vector2(x, -y), at + Vector2(x, y), at + Vector2(-x, y)]

	static func diamond(wide: float, high: float, at := Vector2.ZERO) -> Array:
		return [at + Vector2(0, -high * 0.5), at + Vector2(wide * 0.5, 0), at + Vector2(0, high * 0.5), at + Vector2(-wide * 0.5, 0)]

	# The same shape, larger by so much all round.
	static func grown(shape: Array, by: float) -> Array:
		var wider := []
		for i: int in shape.size():
			var here: Vector2 = shape[i]
			var before: Vector2 = (here - shape[i - 1]).normalized().orthogonal()
			var after: Vector2 = (shape[(i + 1) % shape.size()] - here).normalized().orthogonal()
			wider.append(here + (before + after) * by / (1.0 + before.dot(after)))
		return wider

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _ways
		arrays[Mesh.ARRAY_COLOR] = _inks
		arrays[Mesh.ARRAY_TEX_UV] = _marks
		arrays[Mesh.ARRAY_INDEX] = _order
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made


# Each is drawn by the instance with its number.
var all: Array[Scrap] = []

var _swarm: MultiMesh
var _dice: RandomNumberGenerator
var _spill := 0
var _down := 1.0


func _init(swarm: MultiMesh, dice: RandomNumberGenerator) -> void:
	_swarm = swarm
	_dice = dice
	for i: int in swarm.instance_count:
		# These multiply the mesh's own colours, and they start out black.
		swarm.set_instance_color(i, Color.WHITE)


func clear() -> void:
	all.clear()
	_spill = 0
	_swarm.visible_instance_count = 0


# Every kind in one mesh. See scrap.gdshader, which shows one of them.
static func mesh() -> ArrayMesh:
	var cut := Cutter.new()
	_chosen(cut)
	_officer(cut)
	_major(cut)
	return cut.mesh()


# The Chosen Bro's narrow glasses, broken in the middle. Black glass alone would be a black blot at this size, so it has a wire
# rim here and shines.
static func _chosen(cut: Cutter) -> void:
	var wire := Color("c3d0ee")
	cut.kind = Kind.GLASSES
	cut.sheet(Cutter.bar(Vector2(8.6, 1.2), Vector2(12.6, -1.0), 1.2), wire, wire)
	cut.sheet(Cutter.bar(Vector2(3.0, 1.6), Vector2(-0.6, 2.8), 1.2), wire, wire)
	for half: Array in [[-0.08, Vector2(5.6, 0.7)], [0.45, Vector2(-5.2, -0.9)]]:
		var lens := [Vector2(-3.3, 0.3), Vector2(-2.5, -1.7), Vector2(2.4, -1.7), Vector2(3.4, 0.1), Vector2(2.8, 1.7), Vector2(-2.8, 1.7)]
		cut.sheet(Cutter.put(Cutter.grown(lens, 0.8), half[0], half[1]), wire, wire)
		cut.mark(Cutter.put(lens, half[0], half[1]), Color("15172c"))
		cut.mark(Cutter.put([Vector2(-1.7, -1.7), Vector2(-0.1, -1.7), Vector2(1.5, 1.7), Vector2(-0.1, 1.7)], half[0], half[1]), Color("f4f8ff"), 1.2)


# Officer Brotocol's badge.
static func _officer(cut: Cutter) -> void:
	cut.kind = Kind.BADGE
	var shield := [Vector2(0, 6.4), Vector2(-5.4, 4.4), Vector2(-4.9, -1.8), Vector2(0, -6.6), Vector2(4.9, -1.8), Vector2(5.4, 4.4)]
	cut.sheet(shield, Color("e8a42a"), Color("e8a42a"))
	cut.mark(Cutter.grown(shield, -1.3), Color("ffe27c"))
	for i: int in 5:
		var way := PI / 2 + i * TAU / 5
		var point := [Vector2.ZERO, Vector2.from_angle(way - PI / 5) * 1.4, Vector2.from_angle(way) * 3.5, Vector2.from_angle(way + PI / 5) * 1.4]
		cut.mark(Cutter.put(point, 0, Vector2(0, 0.4)), Color("8a4a12"), 1.2)


# Major Broblem's two tags on their chain.
static func _major(cut: Cutter) -> void:
	cut.kind = Kind.TAGS
	var plate := [Vector2(-2.5, -2.6), Vector2(-1.3, -3.9), Vector2(1.3, -3.9), Vector2(2.5, -2.6), Vector2(2.5, 2.6), Vector2(1.3, 3.9), Vector2(-1.3, 3.9), Vector2(-2.5, 2.6)]
	var chain := [Vector2(-1.6, -0.6), Vector2(-3.7, 3.2), Vector2(-3.2, 6.4), Vector2(0, 8.0), Vector2(3.2, 6.4), Vector2(3.7, 3.2), Vector2(1.6, -0.6)]
	for i: int in chain.size() - 1:
		cut.sheet(Cutter.bar(chain[i], chain[i + 1], 1.1), Color("c4ccda"), Color("c4ccda"))
	for side: float in [-1.0, 1.0]:
		var spot := Vector2(3.0 * side, -3.4)
		cut.sheet(Cutter.put(plate, 0.3 * side, spot), Color("f2f5f8"), Color("f2f5f8"))
		for row: float in [0.9, -0.9]:
			cut.mark(Cutter.put(Cutter.box(3.2, 0.9, Vector2(0, row)), 0.3 * side, spot), Color("7c86a0"))


# --- Spilling out ---------------------------------------------------------------------------------


# What a bro had on him goes up like a fountain and comes down on both sides of him, each thing at its own distance. "crown"
# is where his head is. "drift" is how fast all of it goes to the side, and "over" which line of the map he stands on if the canyon lies on its back.
func shed(bro: int, crown: Vector2, heart: Vector2, drift: float, down: float, over := NAN) -> void:
	var lean := 0.0
	for kind: Kind in OWN[bro]:
		var one := _add(kind, crown if kind in WORN else heart)
		one.go = Vector3(drift + 62.0 * lean, -down * (460.0 - 34.0 * absf(lean)), 0) * _dice.randf_range(0.94, 1.06)
		# It turns in the picture for the most part, or one would only see its edge.
		one.axis = Vector3(_dice.randf_range(-0.3, 0.3), _dice.randf_range(-0.3, 0.3), 1).normalized()
		one.rate = _dice.randf_range(5, 9) * (-down if one.go.x > 0.0 else down)
		one.turn = Quaternion(Vector3.BACK, _dice.randf_range(-0.6, 0.6)) * _upright(down)
		one.size = LARGER
		one.over = over
		# The next one goes to the other side, and farther.
		lean = -lean if lean > 0.0 else 1.0 - lean


func _add(kind: Kind, at: Vector2) -> Scrap:
	var one := Scrap.new()
	one.kind = kind
	one.at = at
	_dice.randf() # PROOF
	_dice.randf() # PROOF
	one.life = _dice.randf_range(LIFE.x, LIFE.y)
	var slot := all.size()
	if slot < MOST:
		all.append(one)
		_swarm.visible_instance_count = slot + 1
	else:
		# Full, so something has to go.
		slot = _spill
		_spill = (_spill + 1) % MOST
		all[slot] = one
	_mark(slot)
	return one


# --- Every tick ---------------------------------------------------------------------------------


func tick(dt: float, surfaces: Surfaces) -> void:
	if _down != surfaces.down:
		_down = surfaces.down
		for one: Scrap in all:
			if one.lying:
				_let_go(one)
	for i: int in range(all.size() - 1, -1, -1):
		var one := all[i]
		one.age += dt
		if one.age >= one.life:
			_remove(i)
			continue
		var moved := true
		if one.lying:
			moved = _lie(one, dt)
		else:
			_fly(one, dt, surfaces)
		if moved or one.life - one.age < 0.5:
			_write(i)


# The last one takes its place, so that the live ones stay together at the front.
func _remove(i: int) -> void:
	var last: Scrap = all.pop_back()
	if i < all.size():
		all[i] = last
		_mark(i)
		_write(i)
	_swarm.visible_instance_count = all.size()


func _mark(i: int) -> void:
	_swarm.set_instance_custom_data(i, Color(all[i].kind, 0, 0, 0))
	_swarm.set_instance_color(i, Color.WHITE)


func _write(i: int) -> void:
	var one := all[i]
	var axes := Basis(one.turn) * (one.size * minf(1.0, 0.4 + one.age * 6.0) * minf(1.0, (one.life - one.age) * 2.0))
	_swarm.set_instance_transform(i, Transform3D(axes, Vector3(one.at.x, one.at.y, one.depth)))


func _fly(one: Scrap, dt: float, surfaces: Surfaces) -> void:
	var down := surfaces.down
	var rest: float = REST[one.kind] * one.size
	one.go.y += surfaces.pull * dt
	one.turn = (Quaternion(one.axis, one.rate * dt) * one.turn).normalized()
	if is_finite(one.over):
		if _sink(one, dt, surfaces):
			_bounce(one, null, dt)
		return
	one.go.z -= (one.depth * 20.0 + one.go.z * 4.0) * dt
	one.depth += one.go.z * dt
	one.at = surfaces.arena.wrap_point(surfaces.move(one.at, Vector2(one.go.x, one.go.y) * dt, rest, 2.0))
	if surfaces.wall:
		one.go.x *= -0.4
	if surfaces.bumped:
		one.go.y *= -0.3
	if surfaces.landed:
		_bounce(one, surfaces.ledge, dt)


# Over the lying canyon it comes down onto the line of the map where he stood. True if it does now.
func _sink(one: Scrap, dt: float, surfaces: Surfaces) -> bool:
	var next := one.at + Vector2(one.go.x, one.go.y) * dt
	var ground := surfaces.floor_at(Vector2(one.at.x, one.over))
	var high := surfaces.floor_at(Vector2(next.x, one.over))
	var rest: float = REST[one.kind] * one.size
	if high > ground + 5.0 and next.y > one.over - Relief.RISE * high - rest + 6.0:
		# That's the side of a cliff.
		one.go.x *= -0.4
		next.x = one.at.x
		high = ground
	var bed := one.over - Relief.RISE * high - rest
	one.at = surfaces.arena.wrap_point(next)
	one.over += one.at.y - next.y
	one.depth = 0.15 * maxf(high, (one.over - one.at.y) / Relief.RISE) + 16.0
	if one.go.y < 0.0 or next.y < bed:
		return false
	one.at.y += bed - next.y
	return true


func _bounce(one: Scrap, ledge: Surfaces.Ledge, dt: float) -> void:
	var ride := ledge.shift / dt if ledge else 0.0
	var again: float = (one.go.y * _down - ride) * BOUNCE[one.kind]
	if again > 60.0:
		one.go.y = -_down * (again - ride)
		one.go.x *= 0.7
		one.rate *= 0.75
	else:
		_settle(one, ledge)


func _settle(one: Scrap, ledge: Surfaces.Ledge) -> void:
	one.lying = true
	one.life = minf(one.life, one.age + STAYS)
	one.flat = false
	one.ledge = ledge
	one.go = Vector3.ZERO
	# The right way up, and its front to you.
	var tilt := Quaternion(Vector3.BACK, _dice.randf_range(-0.25, 0.25)) * Quaternion(Vector3.RIGHT, -0.7 * _down)
	one.goal = (tilt * _upright(_down)).normalized()


# With its front to you, and on its head on a ceiling.
func _upright(down: float) -> Quaternion:
	return Quaternion(Vector3.BACK, 0.0 if down > 0.0 else PI)


# True if it moved.
func _lie(one: Scrap, dt: float) -> bool:
	var moved := not one.flat
	var ledge := one.ledge
	if ledge:
		if not ledge.panel.solid:
			_let_go(one)
			return true
		if ledge.shift or ledge.slide:
			moved = true
			var rest: float = REST[one.kind] * one.size
			one.at = Vector2(one.at.x + ledge.slide, (ledge.face - rest) * _down)
	if not one.flat:
		one.turn = one.turn.slerp(one.goal, 1.0 - exp(-14.0 * dt)).normalized()
		if not is_finite(one.over):
			one.depth *= exp(-6.0 * dt)
		one.flat = absf(one.turn.dot(one.goal)) > 0.9999 and (is_finite(one.over) or absf(one.depth) < 0.5)
	return moved


func _let_go(one: Scrap) -> void:
	one.lying = false
	one.ledge = null
	one.go = Vector3(_dice.randf_range(-40, 40), 0, 0)


# The map has turned to its other side. What's inside rock now goes, and the rest falls.
func uproot(surfaces: Surfaces) -> void:
	for one: Scrap in all:
		if surfaces.buried(one.at):
			one.life = minf(one.life, one.age + 0.3)
		elif one.lying:
			_let_go(one)


# The rock was shot away here, so whatever lay on it falls.
func undermine(at: Vector2, radius: float, surfaces: Surfaces) -> void:
	for one: Scrap in all:
		if not one.lying or one.ledge or surfaces.arena.delta(at, one.at).length() > radius + 12.0:
			continue
		var rest: float = REST[one.kind] * one.size
		if not surfaces.arena.ground.at(one.at + Vector2(0, (rest + 3.0) * _down)):
			_let_go(one)
