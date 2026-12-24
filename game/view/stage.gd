extends Node3D
## The 3D view of a match. It reads the simulation and never changes it.
##
## The simulation counts pixels with y down. Here a unit is 32 of them, so a fighter's
## hitbox is 1 tall, and y is up. The fight happens at z = 0, the camera sits at +z and
## scenery recedes towards -z.

const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Series = preload("res://game/series.gd")
const Shape = preload("res://game/view/shape.gd")

const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
const FOV := 40.0
const NEAR := 0.5
const FAR := 1200.0
const SKY_CODE := "
shader_type spatial;
render_mode unshaded;
uniform vec3 stops[4] : source_color;
void fragment() {
	float t = clamp(SCREEN_UV.y * 1.25, 0.0, 1.0) * 3.0;
	ALBEDO = mix(mix(stops[0], stops[1], clamp(t, 0.0, 1.0)),
		mix(stops[2], stops[3], clamp(t - 2.0, 0.0, 1.0)), clamp(t - 1.0, 0.0, 1.0));
}
"
const PAINT_CODE := "
shader_type spatial;
render_mode unshaded;
void fragment() {
	ALBEDO = COLOR.rgb;
}
"

# -1 follows the map, 0 forces day and 1 forces night.
var night_choice := -1
var night := false
var series: Series
var camera := Camera3D.new()
# Main adds this one, so it draws over the stage and under the interface.
var overlay := Overlay.new()
# Shown only while there is no match, for the title and menus to stand things in. The camera
# then frames the 1280 x 720 screen, so place(pixel) at z = 0 lands on that pixel.
var foyer := Node3D.new()
var _sky := ShaderMaterial.new()
var _sun := MeshInstance3D.new()
var _paint := ShaderMaterial.new()


# Where a simulation point is in 3D.
static func place(point: Vector2, z := 0.0) -> Vector3:
	return Vector3(point.x / UNIT, -point.y / UNIT, z)


func _ready() -> void:
	_sky.shader = Shader.new()
	_sky.shader.code = SKY_CODE
	_paint.shader = Shader.new()
	_paint.shader.code = PAINT_CODE
	camera.near = NEAR
	camera.far = FAR
	add_child(camera)
	var dome := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(4, 4) * FAR
	dome.mesh = pane
	dome.material_override = _sky
	dome.position.z = 1.0 - FAR
	camera.add_child(dome)
	_sun.material_override = _paint
	_sun.position = Vector3(62, 118, -900)
	_sun.scale = Vector3.ONE * 190
	camera.add_child(_sun)
	add_child(foyer)


func show_match(game: Series) -> void:
	if series and series.event.is_connected(_event):
		series.event.disconnect(_event)
	series = game
	if series:
		series.event.connect(_event)
	overlay.show_match(series)
	foyer.visible = series == null
	_dress()
	_aim()


func tick(dt: float, quiet := false) -> void:
	overlay.tick(dt, quiet)
	_aim()


func _event(kind: StringName, _actor: int, _target: int, _at: Vector2, _value: int) -> void:
	if kind == &"map":
		_dress()


func _dress() -> void:
	night = series.arena.night if series else false
	if night_choice >= 0:
		night = night_choice == 1
	_sky.set_shader_parameter(&"stops", PackedColorArray(Look.NIGHT_SKY) if night
		else PackedColorArray([Look.SKY, Look.SKY, Look.SKY.lerp(Look.SKY_LOW, 0.5), Look.SKY_LOW]))
	var shape := Shape.new()
	var faces := Shape.sphere(1, 0.16, 5)
	for i: int in range(0, faces.size(), 3):
		var middle := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		var warmth := 0.5 + (middle.x + middle.y * 0.62) * 0.46
		shape.tri(faces[i], faces[i + 1], faces[i + 2], Look.along(Look.NIGHT_SUN if night else Look.SUN, warmth))
	_sun.mesh = shape.mesh()


# Put the fight exactly where arena.view says, so aiming and the interface still line up.
func _aim() -> void:
	var view := series.arena.view if series else Transform2D.IDENTITY
	var zoom := view.x.x
	var reach := SCREEN.y / (2.0 * UNIT * zoom * tan(deg_to_rad(FOV) * 0.5))
	camera.fov = FOV
	camera.position = place(view.affine_inverse() * (SCREEN * 0.5), reach)
