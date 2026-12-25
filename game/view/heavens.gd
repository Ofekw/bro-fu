extends Node3D
## Whatever is too far away to move: the colour of the sky, the sun and the stars. It rides
## on the camera.

const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")

const DISTANCE := 900.0
const CODE := "
shader_type spatial;
render_mode unshaded;
uniform vec3 stops[4] : source_color;
uniform vec3 down = vec3(0.0, 1.0, 0.5); // towards the horizon, across the screen, and how low that is
void fragment() {
	vec2 off = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float t = clamp((down.z + dot(off, down.xy)) * 1.9, 0.0, 1.0) * 3.0;
	ALBEDO = mix(mix(stops[0], stops[1], clamp(t, 0.0, 1.0)),
		mix(stops[2], stops[3], clamp(t - 2.0, 0.0, 1.0)), clamp(t - 1.0, 0.0, 1.0));
}
"

var _air := ShaderMaterial.new()
var _sun := MeshInstance3D.new()
var _stars := MeshInstance3D.new()


func _ready() -> void:
	_air.shader = Shader.new()
	_air.shader.code = CODE
	var dome := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(4800, 4800)
	dome.mesh = pane
	dome.material_override = _air
	dome.position.z = -DISTANCE - 290.0
	add_child(dome)
	_sun.scale = Vector3.ONE * 182
	_stars.mesh = _constellation()
	_stars.position.z = -DISTANCE - 200.0
	for part: MeshInstance3D in [_sun, _stars]:
		part.material_override = Look.paint()
		add_child(part)


# Paints the sky for the hour in Look.
func paint() -> void:
	_air.set_shader_parameter(&"stops", PackedColorArray(Look.hour.sky))
	_sun.position = Look.hour.sun_at
	_sun.mesh = _ball()
	_stars.visible = Look.hour.neon > 0.0


## Go over with the canyon, by an angle that is 0 while that is level.
func tip(tilt: float) -> void:
	rotation.z = tilt
	# The glow at the horizon would stand right behind the fight, so most of it sinks out of sight.
	_air.set_shader_parameter(&"down", Vector3(sin(tilt), cos(tilt), 0.5 - 0.2 * absf(sin(tilt))))


# The sun's colour runs smoothly across each facet, with a step at every crease.
static func _ball() -> ArrayMesh:
	var shape := Shape.new()
	var faces := Shape.sphere(1, 0.2, 5)
	for i: int in range(0, faces.size(), 3):
		var middle := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		for c: int in 3:
			var at := middle.lerp(faces[i + c], 0.45)
			shape.points.append(faces[i + c])
			shape.normals.append(middle.normalized())
			shape.colors.append(Color(Look.along(Look.hour.sun, 0.5 + (at.x + at.y * 0.7) * 0.41), 0.0))
			shape.bands.append(Shape.PLAIN)
	return shape.mesh()


# Four-pointed stars, mostly small.
static func _constellation() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var shape := Shape.new()
	for i: int in 80:
		var big := i < 10
		var at := Vector3(random.randf_range(-820, 820), 450.0 * sqrt(random.randf()) - 20.0, 0)
		var size := random.randf_range(9, 14) if big else random.randf_range(1.8, 3.8)
		var tint := Color([Color("cbb6ff"), Color("e8a4f4"), Color("8cc8ff")][random.randi() % 3], 0.0)
		for arm: int in 4:
			var way := Vector3.UP.rotated(Vector3.BACK, arm * PI * 0.5)
			var side := Vector3(way.y, -way.x, 0) * size * 0.17
			shape.tri(at - side, at + way * size, at + side, tint)
			shape.tri(at, at - side, at + side, tint)
	return shape.mesh()
