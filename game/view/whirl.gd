extends Node3D
## What flies by while the map swings round: lumps of rock that the block sheds, and lines of colour that
## the canyon behind it turns into once it goes past fast enough. The lumps keep behind the fighters, and
## all of it is gone before anyone can move again.

const Arena = preload("res://game/arena.gd")
const Heavens = preload("res://game/view/heavens.gd")
const Look = preload("res://game/view/look.gd")
const Part = preload("res://game/view/props/part.gd")
const Shape = preload("res://game/view/shape.gd")

const KINDS := 3
const EACH := 10
# How far from the middle of a lump its corners stray, and how many layers of rock there are in one.
const JAGGED := 0.5
const LAYERS := 3.4
# How fast they fall, in units a second each second.
const FALL := 34.0
# The nearest they come. The fight is at 0.
const NEAREST := -1.5

# The lines, for every unit that they're away: how far they reach down and up from eye level, and to either
# side before they repeat. The canyon jumps by as much halfway round, so they never seem to.
const REACH := Vector2(-0.52, 0.44)
const LAP := 1.0
# How many colours there are along each line.
const COLUMNS := 16
# How high the mesas are at each of those places, so they can still be made out.
const SKYLINE := [0.05, 0.02, 0.0, 0.07, 0.17, 0.19, 0.08, 0.02, 0.0, 0.03, 0.12, 0.13, 0.04, 0.09, 0.22, 0.17]
# From what share of its speed on the canyon turns into lines, and where there's nothing else left of it.
const BLURS := Vector2(0.22, 0.6)

var _lumps: Array[MultiMesh] = []
var _smears := [_smear(Look.DAY), _smear(Look.NIGHT)]
var _lines := Part.new(_smears[0], 4, Heavens.glimmer(), true)


func _init() -> void:
	for kind: int in KINDS:
		_lumps.append(_add(_lump(kind), EACH))
	# Over all the lights in the canyon and the sky, and under whatever is see-through in the fight.
	_lines.material_override.render_priority = -1
	_lines.extra_cull_margin = 1000.0
	add_child(_lines)
	visible = false


func dress(night: bool) -> void:
	_lines.multimesh.mesh = _smears[int(night)]


## Put it all where it is once the block has "swung" that many radians about an upright line through
## "axis", which is "half" that far from its faces. "past" is how far the canyon has gone.
func show_turn(turn: Arena.Turn, swung: float, axis: Vector3, half: float, past: float, eye: Vector3, key: int) -> void:
	visible = true
	# Just behind the furthest corner of the block that is in view.
	var back := 2.0 * half * maxf(absf(cos(swung)), absf(sin(swung))) + 2.0
	_blur(smoothstep(BLURS.x, BLURS.y, 2.0 * minf(turn.progress, 1.0 - turn.progress)), past, eye, eye.z + back)
	var random := RandomNumberGenerator.new()
	random.seed = key
	var since := turn.progress * Arena.TURN_TIME
	var late := swung - turn.way * PI * 0.25
	for i: int in KINDS * EACH:
		# Where it is halfway round, with the block's corner in the middle: most of them beside the block, the
		# rest before one of its two faces, above or below the fight.
		var beside := i % 5 < 3
		var at := random.randf_range(1.3, 1.6) if beside else random.randf_range(0.3, 1.15)
		var far := half / cos(at - PI * 0.25) + random.randf_range(1.5, 7.0) + random.randf_range(2.0, 12.0) * since
		var high := random.randf_range(-15.0, 9.0) if beside else random.randf_range(-15.0, -8.0) if i % 2 else random.randf_range(6.0, 10.0)
		high += random.randf_range(4.0, 11.0) * since - 0.5 * FALL * since * since
		at = at * (1.0 if random.randf() < 0.5 else -1.0) + late * random.randf_range(0.55, 0.9)
		var place := axis + Vector3(sin(at) * far, high, cos(at) * far)
		place.z = clampf(place.z, 3.0 - back, NEAREST)
		var spin := Vector3(random.randf_range(-1, 1), random.randf_range(-1, 1), random.randf_range(-1, 1)).normalized()
		var turned := Basis(spin, random.randf() * TAU + random.randf_range(4.0, 9.0) * since)
		var size := random.randf_range(0.6, 1.15) if i % 4 else random.randf_range(1.6, 2.5)
		# They break off one after another, and shrink away as the block comes to rest.
		var starts := random.randf_range(0.04, 0.3)
		size *= smoothstep(starts, starts + 0.08, turn.progress) * smoothstep(0.96, 0.78, turn.progress)
		_lumps[i % KINDS].set_instance_transform(i / KINDS, Transform3D(turned.scaled(Vector3.ONE * maxf(size, 0.001)), place))


# Lines all over the view behind the fight, that far from the eye. "share" is how much of the canyon is only
# lines by now. The same ones pass once more half as fast again, upside down and fainter.
func _blur(share: float, past: float, eye: Vector3, away: float) -> void:
	# A copy that doesn't twinkle shows at 0.8 of its strength.
	_lines.material_override.set_shader_parameter(&"shown", share * 1.25)
	if share > 0.0:
		for layer: int in 2:
			var along := wrapf(past * (1.0 + 0.5 * layer), -LAP, LAP)
			for side: int in [0, -1 if along > 0.0 else 1]:
				_lines.put(Transform3D(Basis.from_scale(Vector3(1, -1 if layer else 1, 1) * away), eye + Vector3(along + 2.0 * LAP * side, 0, -1) * away),
						Color(1, 1, 1, 0.35 if layer else 1.0))
	_lines.finish()


func _add(mesh: Mesh, most: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = most
	for i: int in most:
		many.set_instance_color(i, Color.WHITE)
		# None of it stands in a row that repeats, and all of it is well above the mist.
		many.set_instance_custom_data(i, Color(0, 100, 0, 0))
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.material_override = Look.far_rock()
	drawn.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	return many


# A few big facets, cut across the same layers as the far mesas.
static func _lump(key: int) -> ArrayMesh:
	var shape := Shape.new()
	var random := RandomNumberGenerator.new()
	random.seed = key + 1
	var lift := random.randf() * Look.LAYERS
	var faces := Shape.sphere(0, JAGGED, key + 5)
	var size := Vector3(1.0, 0.8, 0.9)
	for i: int in range(0, faces.size(), 3):
		var a := faces[i] * size
		var b := faces[i + 1] * size
		var c := faces[i + 2] * size
		shape.chip(a, b, c, random.randi() % Look.TONES, Vector3(a.y, b.y, c.y) * LAYERS + Vector3.ONE * lift)
	return shape.mesh()


# What an hour's canyon looks like smeared out sideways: lines of uneven height with hard edges and soft ends, in
# the colours of the sky, the sun, the clouds, the mesas and the valley floor. It repeats from side to side.
static func _smear(hour: Dictionary) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var corners := PackedInt32Array()
	var sun: Vector2 = Vector2(hour.sun_at.x, hour.sun_at.y) / -hour.sun_at.z
	var size: float = Heavens.SUN / -hour.sun_at.z
	var high := REACH.y
	while high > REACH.x:
		var thin := random.randf() < 0.72
		var tall := random.randf_range(0.003, 0.009) if thin else random.randf_range(0.011, 0.024)
		var middle := high - tall * 0.5
		var sky: Color = Look.along(hour.sky, 0.835 - 2.61 * middle + random.randf_range(-0.14, 0.14))
		var cloud: Color = [hour.cloud, hour.cloud_mid, sky, sky][random.randi() % 4]
		var inks: Array = hour.smears[0 if middle > random.randf_range(-0.2, -0.08) else 1]
		var rock: Color = inks[random.randi() % inks.size()]
		var other: Color = inks[random.randi() % inks.size()]
		# A few of the thin ones are the brightest things out there.
		if thin and random.randf() < 0.16:
			other = hour.smears[2][random.randi() % hour.smears[2].size()]
		var waves := random.randi_range(1, 3)
		var start := random.randf()
		var up := (middle - sun.y) / size
		for i: int in COLUMNS + 1:
			var x := (2.0 * i / COLUMNS - 1.0) * LAP
			var wave := smoothstep(-0.3, 0.6, sin((float(waves * i) / COLUMNS + start) * TAU))
			var ink := sky.lerp(cloud, wave)
			if absf(up) < 1.0:
				var wide := size * sqrt(1.0 - up * up)
				var off := (x - sun.x) / size
				ink = ink.lerp(Look.along(hour.sun, 0.5 + (off + up * 0.7) * 0.3), smoothstep(wide * 1.5 + 0.08, wide * 0.6, absf(x - sun.x)))
			ink = ink.lerp(rock.lerp(other, wave), smoothstep(-0.03, 0.03, SKYLINE[i % COLUMNS] - middle))
			for edge: float in [high, high - tall]:
				points.append(Vector3(x, edge, 0))
				colors.append(Color(ink, 1.0))
			if i:
				var last := points.size() - 1
				corners.append_array([last - 3, last - 1, last - 2, last - 1, last, last - 2])
		high -= tall
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
