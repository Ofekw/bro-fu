extends RefCounted

# The light of a sword, in the round: every line that blade.gd draws for somebody's power-ups becomes a beam here. A mesh only
# holds where the middle of the beam is, which way its skin lies from there and how thick it is. What glows, what has the
# colour and what's white inside it are the same mesh three times, each as wide as light.gdshader makes it.

const Blade := preload("res://game/view/blade.gd")
const LIGHT := preload("res://game/view/crew/light.gdshader")

# How long an ordinary beam is.
const REACH := 0.72
const SIDES := 10
# The rings of a round end: how much of the thickness is left there, and how far out they are. The first one closes it. An
# end lies a little flat, because the beam is as long as it is without it.
const ENDS := [Vector2(0.0, 0.55), Vector2(0.5, 0.48), Vector2(0.87, 0.28)]
# How far a corner may stick out, as a share of how thick the beam is.
const SHARPEST := 1.8
# What glows, the colour and the white: how wide they are for a thin beam and for a thick one, as light.gdshader wants it, and
# how much all of them get on top, always and when they're small. An ordinary beam is slimmer than blade.gd says, because a
# fist holds it. A giant one, a ball and a spearhead are as big.
const LAYERS := [
	[Vector3(0.664, 1.29, -0.0407), Vector2(0.057, 0.055), 2.2],
	[Vector3(0.664, 1.29, -0.0407), Vector2(0.0, 0.0237), 0.0],
	[Vector3(0.293, 0.87, -0.0374), Vector2(0.0, 0.0105), 0.0],
]

# What a slash leaves in the air is behind whoever swings it and just in front of the rock. How close to the fist it comes, and
# how many pieces there are to a tick. It has two bands, one inside the other: where they start and end, as a share of how wide
# it is, and how much colour is in them, right behind the light and later on.
const BEHIND := -0.2
const FIST := 0.24
const BETWEEN := 4
const BANDS := [[0.0, 0.42, 0.55, 1.0], [0.42, 1.0, 0.10, 0.45]]
# The golden sword, whoever has it: what glows, the colour and the white. It's much paler than the yellow player's.
const GILT := [Color(1.0, 0.6, 0.08, 0.9), Color("ffe996"), Color.WHITE]
# After this many seconds it has its own colour.
const COOLS := 0.045
# Whoever winds up for a throw has a light that's fatter by up to this much, for what glows, the colour and the white, and longer by
# up to this share.
const CHARGED: Array[float] = [0.055, 0.024, 0.018]
const STRETCHED := 0.3

static var _made := {}
static var _tips := {}


# What can be seen of these power-ups, as one number. Their order matters, because blade.gd shows the newest best. Two swords
# are only the same one twice.
static func key(kit: Array) -> int:
	var all := 0
	for perk: int in kit:
		if perk != Blade.Perk.TWIN:
			all = all * 9 + perk + 1
	return all


# The tip of a sword with these power-ups, from where its light starts.
static func tip(kit: Array) -> Vector3:
	var which := key(kit)
	if not _tips.has(which):
		var most := Vector3.ZERO
		for line: PackedVector3Array in Blade.strokes(kit):
			for point: Vector3 in line:
				if point.x > most.x:
					most = Vector3(point.x, -point.y, 0)
		_tips[which] = most * REACH
	return _tips[which]


# "gap" is how far apart both ends of the hilt are, for a beam at either of them.
static func mesh(kit: Array, gap: float) -> ArrayMesh:
	var which := key(kit)
	if not _made.has(which):
		var lines := Blade.strokes(kit)
		if Blade.Perk.DOUBLE in kit:
			# The lower ones once more, because our hilt is longer than the one in blade.gd. They have to stay the mirror image
			# of the upper ones: turned round instead, two curved ones crossed would be a sign that nobody wants to see.
			lines = lines.slice(0, lines.size() / 2)
			for line: PackedVector3Array in lines.duplicate():
				lines.append(Blade.moved(line, Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(-gap / REACH, 0))))
		_made[which] = _round(lines)
	return _made[which]


# The three of them, from the back to the front.
static func build(ink: Color, kit: Array, gap: float) -> Node3D:
	var made := Node3D.new()
	var inks := _inks(ink)
	for i: int in LAYERS.size():
		var part := MeshInstance3D.new()
		part.material_override = paint(inks[i], LAYERS[i], i)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.add_child(part)
	dress(made, kit, gap)
	return made


static func _inks(ink: Color) -> Array:
	return [Color(ink, 0.85), _deep(ink), Color.WHITE.lerp(ink, 0.06)]


# Makes a light or what a slash leaves in the air golden, or gives it back this colour.
static func gild(light: Node3D, golden: bool, ink: Color) -> void:
	var inks: Array = GILT if golden else _inks(ink)
	if light is MeshInstance3D:
		((light as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"ink", inks[1])
	for i: int in light.get_child_count():
		((light.get_child(i) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"ink", inks[i])


# How far somebody has wound up for a throw, 0 to 1.
static func charge(light: Node3D, share: float) -> void:
	for i: int in LAYERS.size():
		var more: Vector2 = LAYERS[i][1]
		more.x += CHARGED[i] * share
		((light.get_child(i) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"more", more)


# A deeper shade of the player's colour, because pale green gets lost against the sky.
static func _deep(ink: Color) -> Color:
	return Color.from_hsv(ink.h, minf(1.0, ink.s * 1.25), ink.v * 0.94)


# What a slash leaves in the air. sweep() draws it.
static func wake(ink: Color) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = ImmediateMesh.new()
	made.material_override = paint(_deep(ink), [Vector3.ZERO, Vector2.ZERO, 0.0], -1)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visible = false
	return made


# A crescent for every end of a light, along the way it has come in the last "long" seconds: as wide as the light is long where
# it is now, and a point where it began. Each of its samples has how old it is, where the fist was, the angle of the light and
# how far out it went from the fist.
static func sweep(into: ImmediateMesh, arcs: Array[Array], long: float) -> void:
	into.clear_surfaces()
	into.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	into.surface_set_normal(Vector3.BACK)
	for arc: Array in arcs:
		var steps := (arc.size() - 1) * BETWEEN
		var fist := Vector3.ZERO
		var way := Vector3.ZERO
		var edge := Vector2.ZERO
		for i: int in steps + 1:
			var at := float(i) / BETWEEN
			var before: Array = arc[floori(at)]
			var after: Array = arc[ceili(at)]
			var part := at - floorf(at)
			var old := lerpf(before[0], after[0], part)
			var angle := lerpf(before[2], after[2], part)
			var here: Vector3 = (before[1] as Vector3).lerp(after[1], part) * Vector3(1, 1, 0) + Vector3(0, 0, BEHIND)
			var there := Vector3(cos(angle), sin(angle), 0)
			# From how far out to how far in.
			var span := Vector2(lerpf(before[3], after[3], part), 0)
			span.y = lerpf(span.x, minf(FIST, span.x), 0.92 * clampf(1.0 - old / long, 0.0, 1.0) * minf(1.0, 2.5 * i / maxi(1, steps)))
			if i > 0:
				var turned := way.cross(there).z > 0.0
				for band: Array in BANDS:
					var tint := lerpf(band[2], band[3], minf(1.0, old / COOLS))
					into.surface_set_color(Color(tint, tint, tint))
					var a := fist + way * lerpf(edge.x, edge.y, band[0])
					var b := fist + way * lerpf(edge.x, edge.y, band[1])
					var c := here + there * lerpf(span.x, span.y, band[0])
					var d := here + there * lerpf(span.x, span.y, band[1])
					# The shader only draws the far side of things.
					for corner: Vector3 in ([a, c, b, b, c, d] if turned else [a, b, c, c, b, d]):
						into.surface_add_vertex(corner)
			fist = here
			way = there
			edge = span
	into.surface_end()


static func paint(ink: Color, layer: Array, order: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LIGHT
	material.render_priority = order
	material.set_shader_parameter(&"ink", ink)
	material.set_shader_parameter(&"wide", layer[0])
	material.set_shader_parameter(&"more", layer[1])
	material.set_shader_parameter(&"fades", layer[2])
	return material


# Gives a light that build() has made the shape of other power-ups.
static func dress(light: Node3D, kit: Array, gap: float) -> void:
	for part: Node in light.get_children():
		(part as MeshInstance3D).mesh = mesh(kit, gap)


static func _round(lines: Array[PackedVector3Array]) -> ArrayMesh:
	var middles := PackedVector3Array()
	var ways := PackedVector3Array()
	var skins := PackedFloat32Array()
	var corners := PackedInt32Array()
	var box := AABB()
	for line: PackedVector3Array in lines:
		var first := middles.size()
		var last := line.size() - 1
		for i: int in range(-ENDS.size(), line.size() + ENDS.size()):
			var at := clampi(i, 0, last)
			# blade.gd counts down the screen, and here up is up.
			var spot := Vector3(line[at].x, -line[at].y, 0) * REACH
			var into := _way(line, maxi(at - 1, 0))
			var on := _way(line, mini(at, last - 1))
			var along := (into + on).normalized()
			var side := Vector3(-along.y, along.x, 0)
			var mitre := minf(SHARPEST, 1.0 / maxf(0.1, side.dot(Vector3(-on.y, on.x, 0))))
			var wide := 1.0
			var out := 0.0
			if i < 0:
				wide = ENDS[i + ENDS.size()].x
				out = -ENDS[i + ENDS.size()].y
			elif i > last:
				wide = ENDS[last + ENDS.size() - i].x
				out = ENDS[last + ENDS.size() - i].y
			for k: int in SIDES:
				var turn := TAU * k / SIDES
				var way := (side * mitre * cos(turn) + Vector3.BACK * sin(turn)) * wide + along * out
				middles.append(spot)
				ways.append(way.normalized())
				skins.append_array([way.x, way.y, way.z, line[at].z * REACH])
			box = box.merge(AABB(spot, Vector3.ZERO).grow(line[at].z * REACH + 0.12))
		for ring: int in (middles.size() - first) / SIDES - 1:
			for k: int in SIDES:
				var a := first + ring * SIDES + k
				var b := first + ring * SIDES + (k + 1) % SIDES
				corners.append_array([a, a + SIDES, b, b, a + SIDES, b + SIDES])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = middles
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_CUSTOM0] = skins
	arrays[Mesh.ARRAY_INDEX] = corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	made.custom_aabb = box
	return made


# Which way a line goes from this point to the next.
static func _way(line: PackedVector3Array, i: int) -> Vector3:
	var step := line[i + 1] - line[i]
	return Vector3(step.x, -step.y, 0).normalized()
