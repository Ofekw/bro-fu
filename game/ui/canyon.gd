extends Node3D
## The canyon that the title and the menus stand in: a ledge of banded rock over the cave that
## holds the buttons, mesas and clouds behind it, and dark boulders close to the camera.
##
## x = 0 is the middle of the screen, y = 0 the top of the ledge and z = 0 the line that letters
## and fighters stand on, where a unit covers 32 pixels of the 1280 x 720 screen.

# Something this many units wide broke through the ledge or landed on it, at a point on the screen.
signal crumbled(at: Vector2, wide: float)

const Carve = preload("res://game/ui/carve.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")
const Stage = preload("res://game/view/stage.gd")

const LEDGE := [[0.95, Look.CREAM], [1.5, Look.MAGENTA], [1.35, Look.ORANGE], [0.45, Look.BUTTER], [1.0, Look.TEAL],
	[1.3, Look.MAGENTA], [0.35, Look.PLUM], [1.4, Look.ORANGE], [0.6, Look.BUTTER], [1.0, Look.TEAL]]

# The pixel at the origin, how far the camera stands from it and how high over the ledge.
const ORIGIN := Vector2(640, 474)
const AWAY := 36.797
const EYE := 3.0
# The pixel row of the horizon, and how many pixels a unit covers at a distance of one.
const HORIZON := 378.0
const LENS := AWAY * Stage.UNIT

# The front edge of the ledge, over the cave.
const LIP := 5.7
const GRAVITY := 17.0
# Where there is something to choose, everything behind the ledge steps back: this is what hangs in front of
# far rock, of the clouds and of the sun. Most loose stones sink out of the way. And how long that takes.
const AIR := [Color("c4a8ff", 0.52), Color("d8f4f8", 0.4), Color("ffe09a", 0.66)]
const CALMS := 0.6
# How far the ledge sinks for the controls guide, as if the camera rose, and how long that takes.
const DIP := 2.3
const DIPS := 0.35
# How far from the camera the dark stones in the corners are.
const CLOSE := 16.0
# How many shapes flying chips of rock come in, and how many there are of each.
const SHAPES := 4
const COPIES := 18

const ROCK_CODE := "
shader_type spatial;
render_mode unshaded;
// Rock with its light baked in. The first UV is how much of the shot's light a facet takes.
uniform vec3 glow;
uniform vec3 hot;
uniform float power = 1.0;
uniform vec4 air; // what hangs between it and the camera
void fragment() {
	ALBEDO = mix(mix(COLOR.rgb, UV.y > 0.5 ? hot : glow, clamp(UV.x * power, 0.0, 1.0)), air.rgb, air.a);
}
"
const GLOW_CODE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float power = 1.0;
void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(COLOR.a * power, 0.0, 1.0);
}
"


# One piece of flying rubble.
class Chip extends RefCounted:
	var at: Vector3
	var pace: Vector3
	var axis: Vector3
	var turn: float
	var spin: float
	var size: float
	var age := INF


# Whether the view is as bold as it gets, as it is behind the title, and how far it has stepped back, up to 1.
var bold := true
var calm := 0.0
# Whether the ledge sinks to make room for somebody bigger, and how far it has, up to 1.
var deep := false
var sunk := 0.0
# How much higher than usual the eye is, in units, for a canyon that has fallen onto its back. Whoever stands at z = 0 stays
# where he is on the screen, and the ledge opens up behind him.
var rise := 0.0
var random := RandomNumberGenerator.new()
var rock := ShaderMaterial.new()
# Everything that glows shares this, so a browser only has to build it once.
var shine := shader(GLOW_CODE)
var _clouds: Array[MeshInstance3D] = []
var _chips: Array[Chip] = []
var _piles: Array[MultiMesh] = []
# Far rock and clouds, and the stones that sink.
var _far: Array[ShaderMaterial] = []
var _loose: MeshInstance3D
var _next_chip := 0
var _swing := 0.0
var _calmed := 0.0
var _dipped := 0.0
# The dark stones in the corners, which belong to the picture and not to the ledge.
var _near: MeshInstance3D
# Where the eye is from the middle of the screen, in units.
var _eye := Vector2(0, EYE - (ORIGIN.y - 360.0) / Stage.UNIT)
var _lean := Vector2.ZERO


func _ready() -> void:
	position = Stage.place(ORIGIN)
	random.seed = 77
	rock.shader = shader(ROCK_CODE)
	for i: int in 2:
		_far.append(ShaderMaterial.new())
		_far[i].shader = rock.shader
	rock.set_shader_parameter(&"glow", Look.GLOW)
	rock.set_shader_parameter(&"hot", Look.HOT)
	_ledge()
	_cave()
	_stones()
	_mesas()
	_sky()
	_boulders()
	_rubble()


# Drifts the clouds and the view. "pull" leans the view towards the pointer, from -1 to 1 each
# way, and "chase" follows something that moves.
func tick(dt: float, pull: Vector2, chase := Vector2.ZERO) -> void:
	_swing += dt
	var drift := Vector2(sin(_swing * 0.31) * 1.25, sin(_swing * 0.23 + 1.0) * 0.4)
	_lean = _lean.lerp(drift + chase + pull * Vector2(0.8, -0.35), 1.0 - exp(-dt * 1.6))
	for cloud: MeshInstance3D in _clouds:
		cloud.position.x += dt * 0.55
	_settle(dt)


# Brings the view to the middle at once, for when nothing should move.
func rest() -> void:
	_lean = Vector2.ZERO
	_settle(INF)


func _settle(dt: float) -> void:
	_calmed = move_toward(_calmed, 0.0 if bold else 1.0, dt / CALMS)
	calm = smoothstep(0.0, 1.0, _calmed)
	for i: int in _far.size():
		_far[i].set_shader_parameter(&"air", Color(AIR[i], AIR[i].a * calm))
	_loose.position.y = -1.3 * calm
	_dipped = move_toward(_dipped, float(deep), dt / DIPS)
	sunk = smoothstep(0.0, 1.0, _dipped)
	position.y = Stage.place(ORIGIN).y - DIP * sunk
	_near.position.y = DIP * sunk + rise * (1.0 - CLOSE / AWAY)


# Points the camera at the scene. The lens shifts instead of the camera turning, so what stands
# at z = 0 stays put while everything nearer or farther slides past it.
func frame(camera: Camera3D) -> void:
	var eye := _eye + _lean + Vector2(0, rise)
	var near := Stage.NEAR / AWAY
	camera.set_frustum(Stage.SCREEN.y / Stage.UNIT * near, -eye * near, Stage.NEAR, Stage.FAR)
	camera.position = Stage.place(Stage.SCREEN * 0.5, AWAY) + Vector3(eye.x, eye.y, 0)


# Where on the screen a point of the scene is, however far the ledge has sunk or the eye has risen.
func on_screen(at: Vector3) -> Vector2:
	var near := LENS / (AWAY - at.z)
	return Vector2(ORIGIN.x + at.x * near, HORIZON - rise * Stage.UNIT + (EYE + rise + DIP * sunk - at.y) * near)


# Throws a chip of rock, between the two sizes and most often near the smaller one.
func toss(at: Vector3, pace: Vector3, largest: float, smallest: float) -> void:
	var stone := _chips[_next_chip]
	_next_chip = (_next_chip + 1) % _chips.size()
	# It lands and bounces short of the lip, so nothing falls past the menu.
	var falls := (pace.y + sqrt(pace.y * pace.y + 2.0 * GRAVITY * at.y)) / GRAVITY
	pace.z = minf(pace.z, (LIP - 0.8 - at.z) / (falls * 1.9))
	stone.age = 0.0
	stone.at = at
	stone.pace = pace
	stone.axis = Vector3(random.randf_range(-1, 1), random.randf_range(-1, 1), random.randf_range(-1, 1)).normalized()
	stone.turn = random.randf() * TAU
	stone.spin = random.randf_range(3.0, 11.0)
	stone.size = lerpf(largest, smallest, sqrt(random.randf()))


# Chips jump out of the ledge along a line, where something breaks through it. "mute" is for what goes on and on,
# or has a sound of its own.
func crumble(at: Vector3, spread: float, many: int, mute := false) -> void:
	if not mute:
		crumbled.emit(on_screen(at), spread)
	for i: int in many:
		toss(at + Vector3(random.randf_range(-spread, spread), 0.1, random.randf_range(-0.4, 0.6)),
			Vector3(random.randf_range(-2.5, 2.5), random.randf_range(3.0, 8.0), random.randf_range(0.0, 2.5)), 0.4, 0.12)


# Takes every chip out of the air.
func clear() -> void:
	for i: int in _chips.size():
		if _chips[i].age < INF:
			_chips[i].age = INF
			_piles[i % SHAPES].set_instance_transform(floori(float(i) / SHAPES), Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


# Moves every chip in the air on.
func fly(dt: float) -> void:
	for i: int in _chips.size():
		var flying := _chips[i]
		if flying.age == INF:
			continue
		flying.age += dt
		flying.pace.y -= GRAVITY * dt
		flying.at += flying.pace * dt
		flying.turn += flying.spin * dt
		if flying.at.y < flying.size * 0.6 and flying.pace.y < 0.0:
			flying.at.y = flying.size * 0.6
			flying.pace *= Vector3(0.55, -0.34, 0.55)
			flying.spin *= 0.5
		var size := flying.size * (1.0 - smoothstep(2.6, 3.1, flying.age))
		if flying.age > 3.1:
			flying.age = INF
		_piles[i % SHAPES].set_instance_transform(floori(float(i) / SHAPES),
			Transform3D(Basis(flying.axis, flying.turn).scaled(Vector3.ONE * size), flying.at))


static func shader(code: String) -> Shader:
	var made := Shader.new()
	made.code = code
	return made


# Stands a piece of scenery on "to", in baked rock unless it brings its own material.
func add(mesh: Mesh, at := Vector3.ZERO, material: Material = rock, to: Node3D = self) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(part)
	return part


# The place that shows at a pixel, that far in front of the resting camera.
static func behind(pixel: Vector2, away: float) -> Vector3:
	return Vector3((pixel.x - 640.0) * away / LENS, EYE + (HORIZON - pixel.y) * away / LENS, AWAY - away)


# A soft glow around a flat outline in letter units of a "unit" each, fading to nothing "reach"
# of them away.
static func halo(piece: Letters.Piece, unit: float, reach: float, color: Color) -> ArrayMesh:
	var ring := piece.rings[0]
	var out := piece.miters[0]
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var steps := 5
	for i: int in ring.size():
		var j := (i + 1) % ring.size()
		for s: int in steps:
			var near := float(s) / steps
			var far := float(s + 1) / steps
			var bright := Color(color, color.a * pow(1.0 - near, 2.2))
			var dim := Color(color, color.a * pow(1.0 - far, 2.2))
			var corners: Array[Vector3] = []
			for spot: Vector2 in [ring[i] + out[i] * reach * near, ring[j] + out[j] * reach * near,
					ring[j] + out[j] * reach * far, ring[i] + out[i] * reach * far]:
				corners.append(Vector3(spot.x * unit, (100.0 - spot.y) * unit, 0))
			points.append_array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
			colors.append_array([bright, bright, dim, bright, dim, dim])
	return _sheet(points, colors)


# A line "wide" letter units wide round a flat outline. Turned over, it still faces the camera.
static func edge(piece: Letters.Piece, unit: float, wide: float, color: Color) -> ArrayMesh:
	var made := Shape.new()
	var ring := piece.rings[0]
	var out := piece.miters[0]
	for i: int in ring.size():
		var j := (i + 1) % ring.size()
		var corners: Array[Vector3] = []
		for spot: Vector2 in [ring[i], ring[i] + out[i] * wide, ring[j] + out[j] * wide, ring[j]]:
			corners.append(Vector3(spot.x * unit, (100.0 - spot.y) * unit, 0))
		made.quad(corners[0], corners[1], corners[2], corners[3], color)
	return made.mesh()


# A round glow facing the camera.
static func flare(r: float, color: Color, falls: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var rings := 8
	for s: int in rings:
		var near := float(s) / rings
		var far := float(s + 1) / rings
		var bright := Color(color, color.a * pow(1.0 - near, falls))
		var dim := Color(color, color.a * pow(1.0 - far, falls))
		for i: int in 24:
			var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 24.0) * r
			var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / 24.0) * r
			points.append_array([a * near, b * near, b * far, a * near, b * far, a * far])
			colors.append_array([bright, bright, dim, bright, dim, dim])
	return _sheet(points, colors)


static func _sheet(points: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return built


# The edge of the ledge wanders, most at the top.
func _wander(at: Vector3) -> Vector3:
	var near := clampf(1.0 + at.y / 2.2, 0.0, 1.0)
	at.y += (sin(at.x * 0.8 + 0.4) * 0.12 + sin(at.x * 2.1) * 0.08) * near
	at.z += sin(at.x * 0.55 + 2.0) * 0.45 + sin(at.x * 1.7) * 0.15
	return at


func _ledge() -> void:
	# The flat top, in large tiles that pale with distance.
	var shape := Shape.new()
	var rows := [LIP, 3.4, 0.0, -5.0, -12.0, -22.0, -38.0, -60.0, -100.0]
	var grid := []
	for row: int in rows.size():
		var line := PackedVector3Array()
		var span := 26.0 + row * 12.0
		var many := 14 if row else 56
		for i: int in many + 1:
			var x := (float(i) / many - 0.5) * 2 * span
			line.append(Vector3(x + random.randf_range(-1.2, 1.2), random.randf_range(-0.16, 0.1), rows[row] + random.randf_range(-0.7, 0.7))
				if row else _wander(Vector3(x, 0, rows[0])))
		grid.append(line)
	for row: int in rows.size() - 1:
		var far := float(row) / rows.size()
		for i: int in 14:
			var a: Vector3 = grid[row + 1][i]
			var b: Vector3 = grid[row + 1][i + 1]
			var steps := 1 if row else 4
			for k: int in steps:
				shape.tri(grid[row][i * steps + k], a, grid[row][i * steps + k + 1], _sand(far))
			shape.tri(grid[row][(i + 1) * steps], a, b, _sand(far))
	add(shape.mesh())
	# Its front is layered rock in full sun, with the cave cut into it.
	var cave := Letters.piece(PackedVector2Array([Vector2(-101, 94), Vector2(-111, 62), Vector2(-105, 34), Vector2(-89, 19),
		Vector2(-62, 13), Vector2(-30, 10), Vector2(8, 12), Vector2(44, 9.5), Vector2(74, 13.5), Vector2(96, 21), Vector2(108, 39), Vector2(109, 64), Vector2(99, 94)]))
	var wall := Carve.new(31)
	wall.layers = LEDGE
	wall.bleached = false
	wall.grain = 0.66
	wall.sway = 0.24
	wall.warp = _wander
	wall.top = 0.3
	wall.pierced(Rect2(-190, 0, 380, 98), [[cave, Vector2.ZERO]], Vector3(0, -10, LIP), 10.0, 5.0, 2.4, 9.0, 12.0)
	add(wall.mesh())


func _sand(far: float) -> Color:
	return Look.CREAM.lerp(Look.ORANGE, random.randf_range(0.0, 0.22)).lerp(Look.HAZE.lerp(Look.CREAM, 0.2), far * 0.7)


# The back of the cave: broad dark facets.
func _cave() -> void:
	var dark := Shape.new()
	var points := []
	for row: int in 6:
		var line := PackedVector3Array()
		for i: int in 13:
			line.append(Vector3((i - 6) * 2.1 + random.randf_range(-0.7, 0.7), -0.4 - row * 2.0 - (random.randf_range(0, 1.2) if row else 0.0), 1.6 + random.randf_range(-0.9, 0.9)))
		points.append(line)
	for row: int in 5:
		for i: int in 12:
			for t: int in 2:
				var tone := Look.INK.lerp(Look.NAVY, random.randf_range(0.25, 1.0)).lerp(Look.PLUM, random.randf_range(0.0, 0.3) if row < 1 else 0.0)
				if t:
					dark.tri(points[row][i], points[row + 1][i + 1], points[row + 1][i], tone)
				else:
					dark.tri(points[row][i], points[row][i + 1], points[row + 1][i + 1], tone)
	add(dark.mesh())


func _stones() -> void:
	for many: int in [18, 42]:
		var loose := Carve.new(90 + many)
		loose.bleached = false
		loose.grain = 0.5
		for i: int in many:
			var r := loose.random.randf_range(0.12, 0.6)
			loose.top = loose.random.randf_range(0, 4)
			loose.stone(Vector3(loose.random.randf_range(-19, 19), r * 0.3, loose.random.randf_range(0.6, 5.0)), Vector3(r * 1.25, r, r), 0, 0.3)
		_loose = add(loose.mesh())


# Mesas pale towards pink in the light and lilac in the shade as they recede. Each is where it
# stands, how wide and tall it is, how far it fades and its seed. The three small ones in the middle show
# between a page's blocks, or they would seem to grow out of them.
func _mesas() -> void:
	for spec: Array in [[-30, -34, 7.5, 12.4, 0.4, 4], [-44, -52, 10, 19.0, 0.5, 5], [-8.3, -62, 6, 11.0, 0.6, 6],
			[31, -36, 7, 12.8, 0.42, 7], [46, -56, 10, 19.0, 0.52, 8], [32.7, -74, 6, 10.0, 0.64, 9],
			[9.6, -90, 8, 10.0, 0.7, 10], [-66, -76, 12, 19.0, 0.62, 11], [70, -80, 12, 17.0, 0.64, 12]]:
		var tower := Carve.new(spec[5])
		tower.top = spec[3]
		tower.grain = 1.7
		tower.sway = 0.5
		tower.fade = spec[4]
		tower.haze = Look.HAZE
		tower.shade = [Look.PLUM.lerp(Look.LILAC, clampf(spec[4] * 2.2, 0, 1)), Look.VIOLET.lerp(Look.LILAC, clampf(spec[4] * 1.8, 0, 1))]
		tower.mesa(Vector3(spec[0], -0.4, spec[1]), spec[2], spec[3], 4, 9)
		add(tower.mesh(), Vector3.ZERO, _far[0])


# Clouds: the pixel each is at, how many pixels wide it is, its seed and how far away it is.
func _sky() -> void:
	for spec: Array in [[Vector2(220, 212), 507, 3, 240.0], [Vector2(40, 308), 280, 9, 230.0], [Vector2(1133, 252), 373, 5, 240.0],
			[Vector2(1073, 108), 200, 12, 230.0], [Vector2(427, 86), 173, 14, 230.0]]:
		_clouds.append(_cloud(spec[0], spec[1], spec[2], spec[3]))


func _cloud(pixel: Vector2, across: float, key: int, away: float) -> MeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = key
	var wide := across * away / LENS
	var shape := Shape.new()
	var light := Vector3(-0.5, 0.75, 0.42).normalized()
	var puffs := 6
	for puff: int in puffs:
		var t := (puff + 0.5) / puffs
		var r := wide * (0.07 + 0.15 * pow(sin(t * PI), 0.8)) * dice.randf_range(0.8, 1.25)
		var middle := Vector3((t - 0.5) * wide * 0.92, 0, dice.randf_range(-1, 1) * r * 0.3)
		var faces := Carve.ball(1, 0.12, dice.randi() % 999)
		for i: int in range(0, faces.size(), 3):
			var corners := PackedVector3Array()
			for k: int in 3:
				var corner := faces[i + k] * Vector3(1.3, 1.0, 0.7) * r
				corner.y = maxf(corner.y, -r * 0.12)
				corners.append(middle + corner)
			var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
			shape.tri(corners[0], corners[1], corners[2], Look.CLOUD_SHADE.lerp(Look.CLOUD, smoothstep(0.12, 0.62, normal.dot(light))))
	return add(shape.mesh(), behind(pixel, away), _far[1])


# Dark stones close to the camera frame the corners: the pixel, the radius in pixels and the seed.
func _boulders() -> void:
	var shape := Shape.new()
	for spec: Array in [[Vector2(-27, 40), 153, 2], [Vector2(1307, 27), 150, 4], [Vector2(-40, 673), 200, 3], [Vector2(1327, 687), 207, 6]]:
		var middle := behind(spec[0], CLOSE)
		var r: float = spec[1] * CLOSE / LENS
		var faces := Carve.ball(1, 0.34, spec[2])
		for i: int in range(0, faces.size(), 3):
			var normal := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).normalized()
			var tone := Look.INK.lerp(Look.COBALT, clampf(normal.dot(Vector3(0.0, 0.62, 0.78)) * 0.8, 0, 1))
			tone = tone.lerp(Look.VIOLET, pow(1.0 - absf(normal.z), 2.0) * 0.55)
			shape.tri(middle + faces[i] * r, middle + faces[i + 1] * r, middle + faces[i + 2] * r, tone)
	_near = add(shape.mesh())


# A few shapes of stone, each drawn many times over. They turn in the scene's own light.
func _rubble() -> void:
	for i: int in SHAPES:
		var stone := Carve.new(43 + i)
		stone.raw = true
		stone.bleached = false
		stone.grain = 0.9
		stone.top = i * 1.7
		stone.stone(Vector3.ZERO, Vector3(1.2, 1, 1), 0, 0.32)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		# Without instance colours this renderer turns the corners' own colours black.
		many.use_colors = true
		many.mesh = stone.mesh()
		many.instance_count = COPIES
		for copy: int in COPIES:
			many.set_instance_transform(copy, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			many.set_instance_color(copy, Color.WHITE)
			_chips.append(Chip.new())
		var pile := MultiMeshInstance3D.new()
		pile.multimesh = many
		pile.material_override = Look.paint()
		pile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The engine sizes this box before the stones move.
		pile.custom_aabb = AABB(Vector3(-30, -30, -30), Vector3.ONE * 60)
		add_child(pile)
		_piles.append(many)
