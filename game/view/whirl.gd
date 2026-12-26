extends Node3D
## What flies by while the map swings round: lumps of rock that the block sheds, and long streaks of
## colour where the canyon behind it rushes past. The lumps keep behind the fighters, and all of it is gone
## before anyone can move again.

const Arena = preload("res://game/arena.gd")
const Look = preload("res://game/view/look.gd")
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

const STREAKS := 64
# How far from the eye the streaks are. The block is between them and the fight.
const CLOSE := 88.0
const AWAY := 260.0
# Half of what is in view, up or down and to either side, for every unit away.
const TALL := 0.37
const WIDE := 0.66
# How long they get for every unit that the canyon trails behind.
const LONG := 2.6

var _lumps: Array[MultiMesh] = []
var _streaks: MultiMesh


func _init() -> void:
	for kind: int in KINDS:
		_lumps.append(_add(_lump(kind), EACH))
	_streaks = _add(_streak(), STREAKS)
	visible = false


func dress() -> void:
	var inks: Array = Look.hour.streaks
	for i: int in STREAKS:
		_streaks.set_instance_color(i, inks[i % inks.size()])


## Put it all where it is once the block has "swung" that many radians about an upright line through
## "axis", which is "half" that far from its faces. "whip" is how far the canyon has gone, and how far it trails.
func show_turn(turn: Arena.Turn, swung: float, axis: Vector3, half: float, whip: Vector2, eye: Vector3, key: int) -> void:
	visible = true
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
		place.z = minf(place.z, NEAREST)
		var spin := Vector3(random.randf_range(-1, 1), random.randf_range(-1, 1), random.randf_range(-1, 1)).normalized()
		var turned := Basis(spin, random.randf() * TAU + random.randf_range(4.0, 9.0) * since)
		var size := random.randf_range(0.6, 1.15) if i % 4 else random.randf_range(1.6, 2.5)
		# They break off one after another, and shrink away as the block comes to rest.
		var starts := random.randf_range(0.04, 0.3)
		size *= smoothstep(starts, starts + 0.08, turn.progress) * smoothstep(0.96, 0.78, turn.progress)
		_lumps[i % KINDS].set_instance_transform(i / KINDS, Transform3D(turned.scaled(Vector3.ONE * maxf(size, 0.001)), place))
	for i: int in STREAKS:
		var away := random.randf_range(CLOSE, AWAY)
		var lap := away * (WIDE * 2.0 + LONG)
		var along := fposmod(random.randf() * lap + whip.x * away, lap) - lap * 0.5
		# Every fourth is a broad one.
		var tall := random.randf_range(0.004, 0.012) if i % 4 else random.randf_range(0.02, 0.036)
		var size := Vector3(absf(whip.y) * LONG * random.randf_range(0.5, 1.0), tall, 1.0) * away
		var place := eye + Vector3(along, random.randf_range(-TALL, TALL) * away, -away)
		_streaks.set_instance_transform(i, Transform3D(Basis.from_scale(size.maxf(0.001)), place))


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


# Pointed at both ends, one unit long and one tall. No light falls on it.
static func _streak() -> ArrayMesh:
	var shape := Shape.new()
	var ink := Color(1, 1, 1, 0)
	var left := Vector3(-0.5, 0, 0)
	var right := Vector3(0.5, 0, 0)
	var a := Vector3(-0.22, -0.5, 0)
	var b := Vector3(-0.22, 0.5, 0)
	var c := Vector3(0.22, 0.5, 0)
	var d := Vector3(0.22, -0.5, 0)
	shape.tri(left, b, a, ink, Shape.EXACT)
	shape.quad(a, b, c, d, ink, Shape.EXACT)
	shape.tri(d, c, right, ink, Shape.EXACT)
	return shape.mesh()
