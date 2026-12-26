extends Node3D
## Whatever is too far away to move: the colour of the sky, the sun, the stars and an aurora. It
## rides on the camera. The stars twinkle, and now and then one falls.

const Look = preload("res://game/view/look.gd")
const Part = preload("res://game/view/props/part.gd")
const Shape = preload("res://game/view/shape.gd")

const DISTANCE := 900.0
# How far off the sky itself is, and the size of the sun.
const DOME := DISTANCE + 290.0
const SUN := 182.0
# The sky and the sun share a shader, because a browser needs up to half a second to build one. The
# sun's corners bring their own colour and have an alpha of 0.
const CODE := "
shader_type spatial;
render_mode unshaded;
uniform vec3 stops[4] : source_color;
uniform vec3 down = vec3(0.0, 1.0, 0.5); // towards the horizon, across the screen, and how low that is
uniform vec4 veil; // what hangs in front of the sun
uniform vec3 disc; // where the sun stands on the sky, and how large it is there
uniform vec4 halo; // what the sky turns to around it, and how much
uniform float foot; // how much of the sun's foot is lost in the glow of the horizon
varying vec2 at; // counted from the middle of the sun, with its rim at 1
varying vec3 there; // where that is in the world
#include \"res://game/view/light.gdshaderinc\"
#include \"res://game/view/row.gdshaderinc\"
void vertex() {
	at = mix(VERTEX.xy, (VERTEX.xy - disc.xy) / disc.z, COLOR.a);
	if (COLOR.a < 0.5) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * row_trail(MODEL_MATRIX, VERTEX, CAMERA_POSITION_WORLD);
	}
	there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 off = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float t = clamp((down.z + dot(off, down.xy)) * 1.9, 0.0, 1.0) * 3.0;
	vec3 sky = mix(mix(stops[0], stops[1], clamp(t, 0.0, 1.0)),
		mix(stops[2], stops[3], clamp(t - 2.0, 0.0, 1.0)), clamp(t - 1.0, 0.0, 1.0));
	sky = mix(sky, halo.rgb, halo.a * (1.0 - veil.a) * exp(min(1.0 - length(at), 0.0) * 2.4));
	vec3 sun = mix(COLOR.rgb, sky, foot * (1.0 - smoothstep(-0.7, 0.15, at.y)));
	ALBEDO = look_dim(mix(mix(sun, veil.rgb, veil.a), sky, COLOR.a), look_gloom(there, CAMERA_POSITION_WORLD));
}
"
# The aurora hangs down in so many strips. Each fades over these heights, from its hem to its top.
const STRIPS := 150
const ROWS := [0.0, 0.04, 0.16, 0.3, 0.46, 0.64, 0.82, 1.0]
const STARS := 80
# Every so many seconds a star falls. A shower of meteors is many of them, each in a time of its own.
const FALLS := 7.0
const METEORS := 26

var _air := ShaderMaterial.new()
var _sun := MeshInstance3D.new()
var _stars := MultiMeshInstance3D.new()
var _curtain := Part.new(_ribbon(), 1, glimmer(), true)
var _falling := Part.new(_streak(), METEORS, glimmer(), true)
var _age := 0.0
# How much of a shower of meteors there is, and from which side they all come.
var _meteors := 0.0
var _side := 1.0


func _ready() -> void:
	# A shader needs its code before its material goes on anything, or that is drawn black.
	_air.shader = Shader.new()
	_air.shader.code = CODE
	var pane := Shape.new()
	pane.quad(Vector3(-2400, -2400, 0), Vector3(-2400, 2400, 0), Vector3(2400, 2400, 0), Vector3(2400, -2400, 0), Color.WHITE)
	var dome := MeshInstance3D.new()
	dome.mesh = pane.mesh()
	dome.material_override = _air
	dome.position.z = -DOME
	add_child(dome)
	_sun.scale = Vector3.ONE * SUN
	_sun.material_override = _air
	add_child(_sun)
	_stars.multimesh = _constellation()
	_stars.position.z = -DISTANCE - 200.0
	_stars.material_override = glimmer()
	add_child(_stars)
	_falling.position.z = -DISTANCE - 199.0
	add_child(_falling)
	# Behind the sun and the stars.
	_curtain.position.z = -DISTANCE - 270.0
	_curtain.put(Transform3D.IDENTITY, Color.WHITE)
	_curtain.finish()
	add_child(_curtain)


# Paints the sky for the hour in Look. Every key has a night of its own.
func paint(key := 108) -> void:
	_sun.position = Look.hour.sun_at
	_sun.mesh = _ball()
	_place_halo()
	_air.set_shader_parameter(&"halo", Look.hour.halo)
	_air.set_shader_parameter(&"foot", Look.hour.sun_foot)
	_stars.visible = Look.hour.neon > 0.0
	_falling.visible = _stars.visible
	_age = key % 1000
	_side = 1.0 if key % 2 else -1.0
	weather({}, 0.0)


# Lets so much of a weather come over the sky.
func weather(to: Dictionary, share: float) -> void:
	_air.set_shader_parameter(&"stops", PackedColorArray(Look.blend("sky", to, share)))
	var veil: Color = to.get("sun_veil", Color.TRANSPARENT)
	_air.set_shader_parameter(&"veil", Color(veil, veil.a * share))
	_stars.material_override.set_shader_parameter(&"shown", lerpf(1.0, to.get("stars", 1.0), share))
	_curtain.visible = share > 0.0 and to.has("curtain")
	if _curtain.visible:
		_curtain.material_override.set_shader_parameter(&"shown", share)
		_curtain.material_override.set_shader_parameter(&"low", to.curtain[0])
		_curtain.material_override.set_shader_parameter(&"high", to.curtain[1])
	_meteors = to.get("meteors", 0.0) * share
	tick(0.0)


func tick(dt: float) -> void:
	if not _stars.visible:
		return
	_age += dt
	_stars.material_override.set_shader_parameter(&"time", _age)
	_curtain.material_override.set_shader_parameter(&"time", _age)
	for i: int in 1 + floori(_meteors * (METEORS - 1)):
		var every := FALLS if i == 0 else 2.2 + 0.09 * i
		var since := _age / every + i * 0.37
		var spent := fmod(since, 1.0) * every
		var lasts := 0.8 + 0.03 * i
		if spent < lasts:
			_fall(spent / lasts, sin(floorf(since) * 5.1 + i * 2.3), sin(floorf(since) * 3.7 + i * 1.3))
	_falling.finish()


# A falling star, from 0 to 1 of the way it goes. They all come from one point high above the canyon,
# and the further from it they are, the longer they get.
func _fall(share: float, across: float, up: float) -> void:
	var from := Vector3(across * 640.0, 210.0 + up * 80.0, 0)
	var way := from - Vector3(_side * 620.0, 640.0, 0)
	var size := minf(way.length() / 700.0, 1.35)
	way = way.normalized()
	var fades := smoothstep(0.0, 0.2, share) * smoothstep(1.0, 0.55, share)
	_falling.put(Transform3D(Basis(way, way.cross(Vector3.FORWARD), Vector3.BACK).scaled_local(Vector3(120.0 * minf(share * 3.0, 1.0), 1.8, 1) * size),
		from + way * (share - 0.35) * 330.0 * size), Color(1, 1, 1, fades), Color(0, 0, 0, 0))


## Go over with the canyon, by an angle that is 0 while that is level.
func tip(tilt: float) -> void:
	rotation.z = tilt
	# The glow at the horizon would stand right behind the fight, so most of it sinks out of sight.
	_air.set_shader_parameter(&"down", Vector3(sin(tilt), cos(tilt), 0.5 - 0.2 * absf(sin(tilt))))


## The eye looks down by this much, so all of it goes up.
func rise(angle: float) -> void:
	rotation.x = angle
	_air.set_shader_parameter(&"down", Vector3(0, 1, 0.5 + tan(minf(angle, 1.2)) / 0.728))


## Whips past with everything else in the view: so far, for every unit that something is away. No other stars
## come after these, so for a moment the sky has none.
func whip(past: float) -> void:
	_sun.position.x = Look.hour.sun_at.x - past * _sun.position.z
	_place_halo()
	for lights: Part in [_falling, _curtain]:
		lights.position.x = -past * lights.position.z
	_stars.position.x = -past * _stars.position.z


func _place_halo() -> void:
	_air.set_shader_parameter(&"disc", Vector3(_sun.position.x, _sun.position.y, SUN) * DOME / -_sun.position.z)


## For something see-through in the sky. Whatever is see-through further forward goes over it.
static func glimmer() -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://game/view/glimmer.gdshader")
	ink.render_priority = -2
	return ink


# The sun's colour runs smoothly across each facet, with a step at every crease.
static func _ball() -> ArrayMesh:
	var shape := Shape.new()
	var faces := Shape.sphere(1, 0.2, 5)
	var facets: Vector2 = Look.hour.sun_facets
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for i: int in range(0, faces.size(), 3):
		var middle := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		var stray := random.randf_range(-1, 1) * facets.y
		for c: int in 3:
			var at := middle.lerp(faces[i + c], facets.x)
			shape.points.append(faces[i + c])
			shape.normals.append(middle.normalized())
			shape.colors.append(Color(Look.along(Look.hour.sun, 0.5 + (at.x + at.y * 0.7) * 0.41 + stray), 0.0))
			shape.bands.append(Shape.PLAIN)
	return shape.mesh()


# A star's trail, 1 long. It flies along +X and its head is at 0. Never white, or it would pass for a shot.
static func _streak() -> ArrayMesh:
	var shape := Shape.new()
	var head := Color("b48cff")
	var end := Color("7a3cf0", 0.0)
	shape.tri(Vector3(-1, 0, 0), Vector3(-0.05, 1, 0), Vector3(-0.05, -1, 0), head)
	shape.colors[shape.colors.size() - 3] = end
	shape.quad(Vector3(-0.05, 1, 0), Vector3(-0.012, 0.75, 0), Vector3(-0.012, -0.75, 0), Vector3(-0.05, -1, 0), head)
	shape.tri(Vector3(-0.012, 0.75, 0), Vector3.ZERO, Vector3(-0.012, -0.75, 0), head)
	return shape.mesh()


# The aurora's strips side by side. Its shader says where they are.
static func _ribbon() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var places := PackedVector2Array()
	var strips := PackedVector2Array()
	for i: int in STRIPS:
		for row: int in ROWS.size() - 1:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				points.append(Vector3.ZERO)
				places.append(Vector2(float(i + corner.x) / STRIPS, ROWS[row + corner.y]))
				strips.append(Vector2((i + 0.5) / STRIPS, 0))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_TEX_UV2] = strips
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# Four-pointed stars, mostly small.
static func _constellation() -> MultiMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var shape := Shape.new()
	for arm: int in 4:
		var way := Vector3.UP.rotated(Vector3.BACK, arm * PI * 0.5)
		var side := Vector3(way.y, -way.x, 0) * 0.17
		shape.tri(-side, way, side, Color.WHITE)
		shape.tri(Vector3.ZERO, -side, side, Color.WHITE)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = shape.mesh()
	many.instance_count = STARS
	for i: int in STARS:
		var big := i < 10
		var at := Vector3(random.randf_range(-820, 820), 450.0 * sqrt(random.randf()) - 20.0, 0)
		var size := random.randf_range(9, 14) if big else random.randf_range(1.8, 3.8)
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
		many.set_instance_color(i, [Color("cbb6ff"), Color("e8a4f4"), Color("8cc8ff")][random.randi() % 3])
		many.set_instance_custom_data(i, Color(random.randf_range(1.2, 3.4), random.randf() * TAU, 0, 0))
	many.custom_aabb = AABB(Vector3(-1000, -200, -10), Vector3(2000, 800, 20))
	return many
