extends Node3D
## The 3D view of a match. It reads the simulation and never changes it.
##
## The simulation counts pixels with y down. Here a unit is 32 of them, so a fighter's
## hitbox is 1 tall, and y is up. The fight happens at z = 0, the camera sits at +z and
## scenery recedes towards -z.

const Actors = preload("res://game/view/actors.gd")
const Backdrop = preload("res://game/view/backdrop.gd")
const Beacons = preload("res://game/view/beacons.gd")
const Blows = preload("res://game/view/blows.gd")
const Beds = preload("res://game/view/beds.gd")
const Bubbles = preload("res://game/view/bubbles.gd")
const Calm = preload("res://game/view/calm.gd")
const Dim = preload("res://game/view/dim.gd")
const Fighter = preload("res://game/fighter.gd")
const Gore = preload("res://game/view/crew/gore.gd")
const Heat = preload("res://game/view/heat.gd")
const Heavens = preload("res://game/view/heavens.gd")
const Jolt = preload("res://game/view/jolt.gd")
const Lamps = preload("res://game/view/lamps.gd")
const Lean = preload("res://game/view/lean.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Series = preload("res://game/series.gd")
const Traces = preload("res://game/view/traces.gd")
const Verdict = preload("res://game/view/verdict.gd")
const Weather = preload("res://game/view/weather.gd")
const World = preload("res://game/view/world.gd")

const UNIT := 32.0
const SCREEN := Vector2(1280, 720)
const FOV := 40.0
const NEAR := 0.5
const FAR := 1200.0
# How far the eye strays from the middle of the view, as a share of its distance: always a
# little above, and to either side with the action.
const RAISE := 0.044
const SWAY := Vector2(0.095, 0.022)
# How much more of the map to have ready on every side while the picture leans, as a share of its width.
const WIDER := 0.15
# How far in front of the fight the flat picture hangs, which keeps it clear of the rock. Fighters
# stand in front of both.
const BEFORE := 0.45
# While the canyon lies on its side, going left or right takes the eye down to the valley floor or up
# into the sky. This is how fast it drifts back, as a share of the way in a second.
const DRIFT := 1.2
# From this far up over the canyon on its back, a quarter turn being right above it, the ground hides all behind it.
const GONE := 1.15

# -1 follows the map, 0 forces day and 1 forces night.
var night_choice := -1
var night := false
var series: Series
var camera := Camera3D.new()
var sky := Heavens.new()
var backdrop := Backdrop.new()
var weather := Weather.new()
# Holds the backdrop, and tips it over with the rock.
var land := Node3D.new()
# Holds that, and takes it up out of sight as the eye climbs over the canyon.
var brow := Node3D.new()
var calm := Calm.new(1)
var dim := Dim.new(1)
var world := World.new()
# What burns lights up the rock.
var lamps := Lamps.new()
# Splinters, which are over in a moment.
var traces := Traces.new()
var blows := Blows.new()
var verdict := Verdict.new()
var beacons := Beacons.new()
var actors := Actors.new()
var beds := Beds.new()
var bubbles := Bubbles.new()
var gore := Gore.new()
var heat := Heat.new()
# What is still flat. It is painted on a picture of its own that hangs between the rock and the fighters.
var overlay := Overlay.new()
# Shown only while there is no match, for the title and menus to stand things in. The camera
# then frames the 1280 x 720 screen, so place(pixel) at z = 0 lands on that pixel, and looks
# straight ahead, so the interface can move it with an ordinary transform.
var foyer := Node3D.new()
var jolt := Jolt.new()
var _canvas := SubViewport.new()
var _pane := _build(preload("res://game/view/flat.gdshader"), 2)
var _lean := Vector2.ZERO
var _climb := 0.0
# Whether the picture leaned a tick ago.
var _leans := false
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
	add_child(brow)
	brow.add_child(land)
	land.add_child(backdrop)
	weather.sky = sky
	weather.canyon = backdrop
	backdrop.add_child(weather)
	add_child(calm)
	add_child(dim)
	add_child(world)
	add_child(traces)
	add_child(blows)
	add_child(verdict)
	add_child(beacons)
	add_child(actors)
	actors.met.connect(blows.meet)
	add_child(beds)
	add_child(bubbles)
	gore.rock = world.side
	add_child(gore)
	add_child(heat)
	add_child(foyer)
	_canvas.size = SCREEN
	_canvas.transparent_bg = true
	_canvas.disable_3d = true
	_canvas.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	overlay.soil = world.color_at
	_canvas.add_child(overlay)
	add_child(_canvas)
	var sheet := QuadMesh.new()
	# A little larger than the view, so no edge ever shows.
	sheet.size = Vector2(SCREEN.x / SCREEN.y, 1.0) * 1.02
	_pane.mesh = sheet
	_pane.material_override.set_shader_parameter(&"art", _canvas.get_texture())
	_warm_up()


# A shader is built when something first uses it, and a browser can need half a second for each.
# Drawing a speck of everything while the game loads keeps those stops out of the fights.
func _warm_up() -> void:
	var specks := Node3D.new()
	specks.position.z = -2.0
	camera.add_child(specks)
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * 0.0001
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.use_colors = true
	row.use_custom_data = true
	row.mesh = dot
	row.instance_count = 1
	# Loose rock only turns up during a match. Its cracks and the strips below it are plain meshes in this.
	var loose := MeshInstance3D.new()
	loose.material_override = Look.paint()
	specks.add_child(loose)
	# And the arrows that say which way the world is about to turn are the only thing on the pane drawn this way.
	var arrow := Node2D.new()
	arrow.draw.connect(func() -> void: arrow.draw_primitive([Vector2.ZERO, Vector2.RIGHT * 0.01, Vector2.DOWN * 0.01], [Color(1, 1, 1, 0.01)], []))
	_canvas.add_child(arrow)
	var done := {}
	for thing: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var ink := thing.material_override as ShaderMaterial
		var many := thing is MultiMeshInstance3D
		if not ink or done.has([ink.shader, many]):
			continue
		done[[ink.shader, many]] = true
		var speck: GeometryInstance3D = MultiMeshInstance3D.new() if many else MeshInstance3D.new()
		speck.set(&"multimesh" if many else &"mesh", row if many else dot)
		speck.material_override = ink
		speck.extra_cull_margin = 1000.0
		specks.add_child(speck)
	RenderingServer.frame_post_draw.connect(specks.queue_free, CONNECT_ONE_SHOT)
	RenderingServer.frame_post_draw.connect(arrow.queue_free, CONNECT_ONE_SHOT)


# Something see-through that rides on the camera, drawn in the given order.
func _build(shader: Shader, order: int) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.render_priority = order
	made.material_override = ink
	camera.add_child(made)
	return made


func show_match(game: Series) -> void:
	if series and series.event.is_connected(_event):
		series.event.disconnect(_event)
	series = game
	if series:
		series.event.connect(_event)
	Lean.tick(null, 0.0, true)
	overlay.show_match(series)
	lamps.show_match(series)
	traces.show_match(overlay)
	blows.show_match(overlay)
	verdict.show_match(overlay)
	beacons.show_match(overlay)
	actors.show_match(overlay)
	beds.show_match(overlay)
	bubbles.show_match(overlay)
	gore.show_match(series)
	foyer.visible = series == null
	_dress()
	_aim()
	_line_up()
	heat.tick(overlay, camera.position)


func tick(dt: float, quiet := false) -> void:
	overlay.tick(dt, quiet)
	actors.tick(overlay, dt)
	gore.tick(dt, quiet)
	if land.visible:
		backdrop.tick(dt, quiet)
		weather.tick(dt, quiet)
	if not quiet:
		sky.tick(dt)
	_time += dt
	_lean = Vector2.ZERO if quiet else _lean.lerp(_leaning(), 1.0 - exp(-dt * 1.4))
	Lean.tick(series, dt, quiet)
	if quiet:
		jolt.rest()
	else:
		jolt.tick(dt)
	_aim()
	_line_up(dt)
	heat.tick(overlay, camera.position)
	lamps.tick(overlay, dt, world.paints())


# Once the camera has moved: turns the rock, and gives everyone in the fight a lane of their own.
func _line_up(dt := 0.0) -> void:
	world.tick(overlay, dt, _seen(), camera.position)
	if world.lands:
		jolt.land(series)
	_look_down(world.climb)
	_lay_land(dt)
	traces.tick(dt, camera.position)
	blows.tick(dt, camera.position)
	beds.tick(dt, camera.position)
	bubbles.tick(dt, camera.position)
	verdict.tick(dt, camera.position)
	beacons.tick(dt, camera.position)
	calm.tick(overlay, world.hush, world.close)
	dim.tick(overlay)
	actors.line_up(camera.position)
	gore.line_up(camera.position)


# Everything far behind the fight goes over with the rock, about the middle of the view. In a Swing it
# slants instead, so each layer slides past by as much as it's far away.
func _lay_land(dt: float) -> void:
	# Level and at rest, as it nearly always is.
	if not world.tilt and not world.whip and land.basis == Basis.IDENTITY and absf(land.position.y) < 0.01:
		return
	var middle := place(Vector2(_seen().get_center().x, _middle().y))
	var over := land.transform.affine_inverse() * middle
	over.y = lerpf(middle.y, over.y, exp(-dt * DRIFT))
	land.basis = Basis(Vector3.RIGHT, Vector3.UP, Vector3(-world.whip.x, 0, 1)) * Basis(Vector3.BACK, world.tilt)
	land.position = middle - land.basis * over
	# On its head it's level again, give or take a rounding error.
	backdrop.swing(snappedf(absf(sin(world.tilt)), 0.0001), over.x - backdrop.position.x, world.passes)
	_tip_sky()
	sky.whip(world.whip.x)
	RenderingServer.global_shader_parameter_set(&"look_whip", world.whip.y)


# The sky rides on the camera. If that tips over because the picture leans, the sky has to go the other way.
func _tip_sky() -> void:
	sky.tip(world.tilt + Lean.turn.get_euler().z)


# The canyon falls onto its back, and the eye climbs over its lower edge to look down at it. So everything behind
# it goes up and out of sight, about that edge.
func _look_down(angle: float) -> void:
	if angle == _climb:
		return
	_climb = angle
	brow.transform = Transform3D.IDENTITY
	if angle:
		var edge := Transform3D(Basis.IDENTITY, place(Vector2(0, series.arena.TOP + series.arena.height)))
		brow.transform = edge * Transform3D(Basis(Vector3.RIGHT, angle), Vector3.ZERO) * edge.affine_inverse()
	sky.rise(angle)
	land.visible = angle < GONE
	sky.visible = land.visible


# The middle of the map, or of the screen when there is none.
func _middle() -> Vector2:
	return Vector2(series.arena.width, series.arena.TOP + series.arena.bottom) * 0.5 if series else SCREEN * 0.5


func _event(kind: StringName, _actor: int, _target: int, at: Vector2, value: int) -> void:
	if kind == &"map":
		_dress()
	world.event(kind, at)
	# When the canyon falls onto its back it has landed long before that's over.
	if kind != &"turned" or not world.falls:
		jolt.event(series, kind, value)


# Paints and arranges everything for the map.
func _dress() -> void:
	night = series.arena.night if series else false
	if night_choice >= 0:
		night = night_choice == 1
	Look.apply(Look.NIGHT if night else Look.DAY)
	world.show_map(series.arena if series else null)
	var key := series.arena.map_seed if series else 108
	sky.paint(key)
	overlay.dress(night)
	world.dress(night)
	actors.dress(night)
	gore.dress(night)
	beacons.dress(night)
	land.transform = Transform3D.IDENTITY
	sky.tip(0.0)
	sky.whip(0.0)
	RenderingServer.global_shader_parameter_set(&"look_whip", 0.0)
	_look_down(0.0)
	backdrop.position = place(_middle())
	backdrop.arrange(key)
	# It's always fine behind the menus.
	weather.arrange(key, series != null)
	jolt.rest()


# Where the action pulls the eye, from -1 to 1 each way, with a slow drift of its own.
func _leaning() -> Vector2:
	var pull := Vector2.ZERO
	if series:
		var count := 0
		for body: Fighter in series.fighters:
			if body.hp > 0:
				count += 1
				pull += (series.arena.on_screen(body.center()) - SCREEN * 0.5) / (SCREEN * 0.5)
		pull = (pull / maxi(1, count)).clamp(-Vector2.ONE, Vector2.ONE)
	var drift := Vector2(sin(_time * 0.21) + sin(_time * 0.34 + 1.3), sin(_time * 0.17 + 2.0)) * 0.5
	return Vector2(pull.x, -pull.y) * 0.7 + drift * 0.35


# The part of the map on screen, in pixels.
func _seen() -> Rect2:
	var seen := series.arena.view.affine_inverse() * Rect2(Vector2.ZERO, SCREEN) if series else Rect2()
	# What leans away from us gets smaller, and more of it shows.
	return seen if Lean.turn == Basis.IDENTITY else seen.grow(seen.size.x * WIDER)


# Put the fight exactly where arena.view says, so aiming and the interface still line up.
# The eye stands off to one side of the view and the lens shifts back by as much, which
# leaves the fight where it is while everything nearer or farther slides past it.
func _aim() -> void:
	var view := series.arena.view if series else Transform2D.IDENTITY
	var slope := tan(deg_to_rad(FOV) * 0.5)
	var reach := SCREEN.y / (2.0 * UNIT * view.x.x * slope)
	var eye := Vector2(_lean.x * SWAY.x, RAISE + _lean.y * SWAY.y) if series else Vector2.ZERO
	camera.set_frustum(2.0 * NEAR * slope, -eye * NEAR, NEAR, FAR)
	# If the canyon leans, it's really the camera that goes round the middle of the picture, the other way.
	var round_it := Lean.turn.inverse()
	camera.transform = Transform3D(round_it, place(view.affine_inverse() * (SCREEN * 0.5)) + round_it * Vector3(eye.x, eye.y, 1) * reach)
	Lean.look(Vector3(eye.x, eye.y, 1) * reach, UNIT * view.x.x)
	if Lean.turn != Basis.IDENTITY or _leans:
		_leans = Lean.turn != Basis.IDENTITY
		_pane.material_override.set_shader_parameter(&"lean", Lean.undone())
		_tip_sky()
	# A jolt moves the fight on the screen and the canyon behind it less. The mouse still aims as if it hadn't.
	camera.h_offset = -jolt.shift.x / (UNIT * view.x.x)
	camera.v_offset = jolt.shift.y / (UNIT * view.x.x)
	var away := reach - BEFORE
	_pane.position = Vector3(-eye.x, -eye.y, -1.0) * away
	_pane.scale = Vector3.ONE * 2.0 * slope * away
