extends Node3D
## The 3D view of a match. It reads the simulation and never changes it.
##
## The simulation counts pixels with y down. Here a unit is 32 of them, so a fighter's
## hitbox is 1 tall, and y is up. The fight happens at z = 0, the camera sits at +z and
## scenery recedes towards -z.

const Actors = preload("res://game/view/actors.gd")
const Backdrop = preload("res://game/view/backdrop.gd")
const Calm = preload("res://game/view/calm.gd")
const Fighter = preload("res://game/fighter.gd")
const Gore = preload("res://game/view/crew/gore.gd")
const Heavens = preload("res://game/view/heavens.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Series = preload("res://game/series.gd")

const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
const FOV := 40.0
const NEAR := 0.5
const FAR := 1200.0
# How far the eye strays from the middle of the view, as a share of its distance: always a
# little above, and to either side with the action.
const RAISE := 0.044
const SWAY := Vector2(0.095, 0.022)
# How far behind the fighters the flat picture hangs.
const BEHIND := 2.0

# -1 follows the map, 0 forces day and 1 forces night.
var night_choice := -1
var night := false
# Whether knockouts are in 3D. Decide before this enters the tree.
var blood_3d := false
var series: Series
var camera := Camera3D.new()
var sky := Heavens.new()
var backdrop := Backdrop.new()
var calm := Calm.new(1)
var actors := Actors.new()
var gore: Gore
# What is still flat. It is painted on a picture of its own that hangs just behind the fighters.
var overlay := Overlay.new()
# Shown only while there is no match, for the title and menus to stand things in. The camera
# then frames the 1280 x 720 screen, so place(pixel) at z = 0 lands on that pixel, and looks
# straight ahead, so the interface can move it with an ordinary transform.
var foyer := Node3D.new()
var _canvas := SubViewport.new()
var _pane := _build(preload("res://game/view/flat.gdshader"), 2)
var _frame := _build(preload("res://game/view/frame.gdshader"), 3)
var _lean := Vector2.ZERO
var _time := 0.0


# Where a simulation point is in 3D.
static func place(point: Vector2, z := 0.0) -> Vector3:
	return Vector3(point.x / UNIT, -point.y / UNIT, z)


func _ready() -> void:
	add_child(camera)
	# Models are drawn at the screen's own resolution, with smoothed edges.
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_viewport().msaa_3d = Viewport.MSAA_4X
	camera.add_child(sky)
	add_child(backdrop)
	add_child(calm)
	add_child(actors)
	if blood_3d:
		gore = Gore.new()
		add_child(gore)
		overlay.debris = Overlay.Dry.new()
	add_child(foyer)
	_canvas.size = SCREEN
	_canvas.transparent_bg = true
	_canvas.disable_3d = true
	_canvas.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_canvas.add_child(overlay)
	add_child(_canvas)
	var sheet := QuadMesh.new()
	# A little larger than the view, so no edge ever shows.
	sheet.size = Vector2(SCREEN.x / SCREEN.y, 1.0) * 1.02
	_pane.mesh = sheet
	_pane.material_override.set_shader_parameter(&"art", _canvas.get_texture())
	_frame.mesh = _border()
	_frame.custom_aabb = AABB(Vector3.ONE * -FAR, Vector3.ONE * FAR * 2.0)


# Something see-through that rides on the camera, drawn in the given order.
func _build(shader: Shader, order: int) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.render_priority = order
	made.material_override = ink
	camera.add_child(made)
	return made


# The four sides of the screen round the map: top and bottom in red, the others black. The shader
# puts the corners where they belong.
func _border() -> ArrayMesh:
	var points := PackedVector3Array()
	var lines := PackedVector2Array()
	var colors := PackedColorArray()
	for side: Array in [[0, 0, 3, 1, Color.RED], [0, 2, 3, 3, Color.RED], [0, 1, 1, 2, Color.BLACK], [2, 1, 3, 2, Color.BLACK]]:
		for corner: Vector2 in [Vector2(side[0], side[1]), Vector2(side[2], side[1]), Vector2(side[2], side[3]),
				Vector2(side[0], side[1]), Vector2(side[2], side[3]), Vector2(side[0], side[3])]:
			points.append(Vector3(corner.x, -corner.y, 0))
			lines.append(corner)
			colors.append(side[4])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = lines
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func show_match(game: Series) -> void:
	if series and series.event.is_connected(_event):
		series.event.disconnect(_event)
	series = game
	if series:
		series.event.connect(_event)
	overlay.show_match(series)
	actors.show_match(overlay)
	if gore:
		gore.show_match(series)
	foyer.visible = series == null
	_dress()
	_aim()
	_line_up()


func tick(dt: float, quiet := false) -> void:
	overlay.tick(dt, quiet)
	calm.tick(overlay)
	actors.tick(overlay, dt)
	if gore:
		gore.tick(dt, quiet)
	backdrop.tick(dt, quiet)
	_time += dt
	_lean = Vector2.ZERO if quiet else _lean.lerp(_leaning(), 1.0 - exp(-dt * 1.4))
	_aim()
	_line_up()
	overlay.lead(actors.muzzle.bind(camera.position))


# Once the camera has moved: gives everyone in the fight a lane of their own.
func _line_up() -> void:
	actors.line_up(camera.position)
	if gore:
		gore.line_up(camera.position)


func _event(kind: StringName, _actor: int, _target: int, _at: Vector2, _value: int) -> void:
	if kind == &"map":
		_dress()


# Paints and arranges everything for the map.
func _dress() -> void:
	night = series.arena.night if series else false
	if night_choice >= 0:
		night = night_choice == 1
	Look.apply(Look.NIGHT if night else Look.DAY)
	sky.paint()
	overlay.dress(night)
	actors.dress(night)
	if gore:
		gore.dress(night)
	for part: StringName in [&"strip", &"veil", &"line"]:
		_frame.material_override.set_shader_parameter(part, Look.hour[part])
	var middle := Vector2(series.arena.width, series.arena.TOP + series.arena.bottom) * 0.5 if series else SCREEN * 0.5
	backdrop.position = place(middle)
	backdrop.arrange(series.arena.map_seed if series else 108)


# Where the action pulls the eye, from -1 to 1 each way, with a slow drift of its own.
func _leaning() -> Vector2:
	var pull := Vector2.ZERO
	if series:
		var count := 0
		for body: Fighter in series.fighters:
			if body.hp > 0:
				count += 1
				pull += (series.arena.view * body.center() - SCREEN * 0.5) / (SCREEN * 0.5)
		pull = (pull / maxi(1, count)).clamp(-Vector2.ONE, Vector2.ONE)
	var drift := Vector2(sin(_time * 0.21) + sin(_time * 0.34 + 1.3), sin(_time * 0.17 + 2.0)) * 0.5
	return Vector2(pull.x, -pull.y) * 0.7 + drift * 0.35


# Put the fight exactly where arena.view says, so aiming and the interface still line up.
# The eye stands off to one side of the view and the lens shifts back by as much, which
# leaves the fight where it is while everything nearer or farther slides past it.
func _aim() -> void:
	var view := series.arena.view if series else Transform2D.IDENTITY
	var slope := tan(deg_to_rad(FOV) * 0.5)
	var reach := SCREEN.y / (2.0 * UNIT * view.x.x * slope)
	var eye := Vector2(_lean.x * SWAY.x, RAISE + _lean.y * SWAY.y) if series else Vector2.ZERO
	camera.set_frustum(2.0 * NEAR * slope, -eye * NEAR, NEAR, FAR)
	camera.position = place(view.affine_inverse() * (SCREEN * 0.5), reach) + Vector3(eye.x, eye.y, 0) * reach
	var away := reach + BEHIND
	_pane.position = Vector3(-eye.x, -eye.y, -1.0) * away
	_pane.scale = Vector3.ONE * 2.0 * slope * away
	var map := Rect2(Vector2.ZERO, SCREEN)
	if series:
		var arena := series.arena
		map = view * Rect2(0, arena.TOP, arena.width, arena.height)
		# The scores lie over the map. The few pixels it leaves above and below show the scenery.
		map = Rect2(map.position.x, 0, map.size.x, SCREEN.y)
	_frame.material_override.set_shader_parameter(&"map", Vector4(map.position.x / SCREEN.x, map.position.y / SCREEN.y, map.end.x / SCREEN.x, map.end.y / SCREEN.y))
