extends Node3D
## The title: the game's name in giant letters of banded rock, on a ledge over the cave that
## holds the menu. The hyphen is a shot smashing into the F, and a fighter leaps over it.
##
## x = 0 is the middle of the screen, y = 0 the top of the ledge and z = 0 the front of the
## letters, where a unit covers 32 pixels of the 1280 x 720 screen.

const Carve = preload("res://game/ui/carve.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")
const Stage = preload("res://game/view/stage.gd")

const NAME := "BRO-FU"
# The size of a letter unit, and how much taller the letters stand than the alphabet draws them.
const UNIT := 0.0675
const TALL := UNIT * 100.0
const RISE := 1.24
const LEDGE := [[0.95, Look.CREAM], [1.5, Look.MAGENTA], [1.35, Look.ORANGE], [0.45, Look.BUTTER], [1.0, Look.TEAL],
	[1.3, Look.MAGENTA], [0.35, Look.PLUM], [1.4, Look.ORANGE], [0.6, Look.BUTTER], [1.0, Look.TEAL]]

# The pixel at the origin, how far the camera stands from the letters and how high over the ledge.
const ORIGIN := Vector2(640, 474)
const AWAY := 36.797
const EYE := 3.0
# The pixel row of the horizon, and how many pixels a unit covers at a distance of one.
const HORIZON := 378.0
const LENS := AWAY * Stage.UNIT

# The run along the letters: how high it is, where it starts and ends, and where the leap over
# the shot does. Time nearly stops in mid-air.
const LINE := TALL * RISE - 0.1
const FROM := -27.0
const TO := 27.0
const LEAP := -0.6
const LANDING := 6.3
const ARC := 0.45
const RUN := 26.0
const SLOW := 0.065
const RUNNER := 4.7
# The hit goes off this far before the leap, so its chips have spread by the time it hangs.
const EARLY := 4.6

# The front edge of the ledge, over the menu.
const LIP := 5.7
const GRAVITY := 17.0
const SHAPES := 4
const COPIES := 18

const ROCK_CODE := "
shader_type spatial;
render_mode unshaded;
// Rock with its light baked in. The first UV is how much of the shot's light a facet takes.
uniform vec3 glow;
uniform vec3 hot;
uniform float power = 1.0;
void fragment() {
	ALBEDO = mix(COLOR.rgb, UV.y > 0.5 ? hot : glow, clamp(UV.x * power, 0.0, 1.0));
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


var _random := RandomNumberGenerator.new()
var _rock := ShaderMaterial.new()
var _halo := ShaderMaterial.new()
var _spark := ShaderMaterial.new()
var _clouds: Array[MeshInstance3D] = []
# The letter that takes the shot, where it stands and where it is hit.
var _struck: MeshInstance3D
var _stands: Vector3
var _hit: Vector3
var _chips: Array[Chip] = []
var _piles: Array[MultiMesh] = []
var _next_chip := 0
var _runner: FighterModel
var _at := FROM
var _landed := 0.0
# How fast time runs, how brightly the last hit still burns and when the next one comes.
var _tempo := 1.0
var _flash := 0.0
var _until := 0.3
var _clock := 0.0
var _swing := 0.0
# Where the eye is from the middle of the screen, in units.
var _eye := Vector2(0, EYE - (ORIGIN.y - 360.0) / Stage.UNIT)
var _lean := Vector2.ZERO
var _posed := false


func _ready() -> void:
	position = Stage.place(ORIGIN)
	_random.seed = 77
	_rock.shader = _shader(ROCK_CODE)
	_rock.set_shader_parameter(&"glow", Look.GLOW)
	_rock.set_shader_parameter(&"hot", Look.HOT)
	_halo.shader = _shader(GLOW_CODE)
	_spark.shader = _halo.shader
	_ledge()
	_cave()
	_name()
	_stones()
	_mesas()
	_sky()
	_boulders()
	_rubble()
	_runner = FighterModel.build(0, 0)
	_runner.scale = Vector3.ONE * RUNNER
	_runner.position = Vector3(FROM, LINE, -0.5)
	_runner.aim = Vector2.RIGHT
	add_child(_runner)


# Moves the scene on. "pull" leans the view towards the pointer, from -1 to 1 each way.
func tick(dt: float, still: bool, pull: Vector2) -> void:
	if still:
		if not _posed:
			_pose()
		return
	_posed = false
	_swing += dt
	var drift := Vector2(sin(_swing * 0.31) * 1.25, sin(_swing * 0.23 + 1.0) * 0.4)
	var chase := Vector2(clampf(_at / 9.0, -1, 1) * 0.55, 0)
	_lean = _lean.lerp(drift + chase + pull * Vector2(0.8, -0.35), 1.0 - exp(-dt * 1.6))
	for cloud: MeshInstance3D in _clouds:
		cloud.position.x += dt * 0.55
	_advance(dt)


# Points the camera at the scene. The lens shifts instead of the camera turning, so the letters
# stay put while everything nearer or farther slides past them.
func frame(camera: Camera3D) -> void:
	var eye := _eye + _lean
	var near := Stage.NEAR / AWAY
	camera.set_frustum(Stage.SCREEN.y / Stage.UNIT * near, -eye * near, Stage.NEAR, Stage.FAR)
	camera.position = Stage.place(Stage.SCREEN * 0.5, AWAY) + Vector3(eye.x, eye.y, 0)


# Stands everything at its best moment, for when nothing should move.
func _pose() -> void:
	_posed = true
	_lean = Vector2.ZERO
	_at = LEAP - 9.0
	while _at < lerpf(LEAP, LANDING, 0.5):
		_advance(1.0 / 60.0)


func _advance(dt: float) -> void:
	var aloft := smoothstep(LEAP - 0.9, LEAP + 1.0, _at) * (1.0 - smoothstep(LANDING - 1.7, LANDING - 0.1, _at))
	_tempo = lerpf(1.0, SLOW, aloft)
	_clock += dt * maxf(_tempo, 0.3)
	_until -= dt * _tempo
	if _until <= 0.0:
		_until = _random.randf_range(0.75, 1.0)
		_strike(9, 0.7)
	_run(dt)
	_fly(dt * maxf(_tempo, 0.1))
	_burn(dt)


func _run(dt: float) -> void:
	var before := _at
	_at += RUN * _tempo * dt
	if _at > TO:
		_at = FROM
		_runner.position.x = FROM
		return
	if before < LEAP - EARLY and _at >= LEAP - EARLY:
		_until = 0.9
		_strike(30, 1.6)
	var slow := dt * maxf(_tempo, 0.34)
	var share := inverse_lerp(LEAP, LANDING, _at)
	var act := FighterModel.Act.RUN
	var pace := Vector2(RUN / RUNNER, 0)
	_landed = maxf(0.0, _landed - dt)
	if share > 0.0 and share < 1.0:
		act = FighterModel.Act.LEAP
		pace = Vector2(8, lerpf(-16, -9, share))
		_landed = 0.12
	elif _landed > 0.0:
		act = FighterModel.Act.LAND
	_runner.pace = pace
	_runner.perform(act, slow, pace * slow)
	_runner.position = Vector3(_at, LINE + ARC * 4.0 * clampf(share * (1.0 - share), 0, 1), -0.5)


# The shot lands harder for a moment and throws chips off the letter.
func _strike(many: int, force: float) -> void:
	_flash = maxf(_flash, force)
	for i: int in many:
		var chip := _chips[_next_chip]
		_next_chip = (_next_chip + 1) % _chips.size()
		var way := Vector3(_random.randf_range(-0.55, 1.0), _random.randf_range(-0.6, 1.2), _random.randf_range(-0.1, 0.9)).normalized()
		chip.at = _hit + Vector3(0.3, _random.randf_range(-0.9, 0.9), _random.randf_range(-0.2, 0.7))
		chip.pace = way * _random.randf_range(3.0, 13.0) * lerpf(0.8, 1.15, minf(force, 1.0))
		# It lands and bounces short of the lip, so nothing falls past the menu.
		var falls := (chip.pace.y + sqrt(chip.pace.y * chip.pace.y + 2.0 * GRAVITY * chip.at.y)) / GRAVITY
		chip.pace.z = minf(chip.pace.z, (LIP - 0.8 - chip.at.z) / (falls * 1.9))
		chip.axis = Vector3(_random.randf_range(-1, 1), _random.randf_range(-1, 1), _random.randf_range(-1, 1)).normalized()
		chip.turn = _random.randf() * TAU
		chip.spin = _random.randf_range(3.0, 11.0)
		chip.size = lerpf(0.46, 0.14, sqrt(_random.randf()))
		chip.age = 0.0


func _fly(dt: float) -> void:
	for i: int in _chips.size():
		var chip := _chips[i]
		if chip.age == INF:
			continue
		chip.age += dt
		chip.pace.y -= GRAVITY * dt
		chip.at += chip.pace * dt
		chip.turn += chip.spin * dt
		if chip.at.y < chip.size * 0.6 and chip.pace.y < 0.0:
			chip.at.y = chip.size * 0.6
			chip.pace *= Vector3(0.55, -0.34, 0.55)
			chip.spin *= 0.5
		var size := chip.size * (1.0 - smoothstep(2.6, 3.1, chip.age))
		if chip.age > 3.1:
			chip.age = INF
		_piles[i % SHAPES].set_instance_transform(floori(float(i) / SHAPES),
			Transform3D(Basis(chip.axis, chip.turn).scaled(Vector3.ONE * size), chip.at))


# Flickers the shot and the light it throws on the letters.
func _burn(dt: float) -> void:
	_flash *= exp(-dt * 4.5 * maxf(_tempo, 0.12))
	var flicker := sin(_clock * 31.0) * 0.5 + sin(_clock * 47.0 + 1.0) * 0.5
	_rock.set_shader_parameter(&"power", 0.88 + flicker * 0.07 + _flash * 0.4)
	_halo.set_shader_parameter(&"power", 0.92 + flicker * 0.1 + _flash * 0.3)
	_spark.set_shader_parameter(&"power", 0.8 + flicker * 0.16 + _flash * 0.6)
	_struck.position = _stands + Vector3(sin(_clock * 83.0), cos(_clock * 71.0) * 0.4, 0) * _flash * 0.035


static func _shader(code: String) -> Shader:
	var made := Shader.new()
	made.code = code
	return made


func _add(mesh: Mesh, at := Vector3.ZERO, material: Material = _rock) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


# The place that shows at a pixel, that far in front of the resting camera.
static func _behind(pixel: Vector2, away: float) -> Vector3:
	return Vector3((pixel.x - 640.0) * away / LENS, EYE + (HORIZON - pixel.y) * away / LENS, AWAY - away)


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
			line.append(Vector3(x + _random.randf_range(-1.2, 1.2), _random.randf_range(-0.16, 0.1), rows[row] + _random.randf_range(-0.7, 0.7))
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
	_add(shape.mesh())
	# Its front is layered rock in full sun, with the cave cut into it.
	var cave := Letters.piece(PackedVector2Array([Vector2(-101, 94), Vector2(-111, 62), Vector2(-105, 34), Vector2(-89, 19),
		Vector2(-62, 13), Vector2(-30, 10), Vector2(8, 12), Vector2(44, 9.5), Vector2(74, 13.5), Vector2(96, 21), Vector2(108, 39), Vector2(109, 64), Vector2(99, 94)]))
	var rock := Carve.new(31)
	rock.layers = LEDGE
	rock.bleached = false
	rock.grain = 0.66
	rock.sway = 0.24
	rock.warp = _wander
	rock.top = 0.3
	rock.pierced(Rect2(-190, 0, 380, 98), [[cave, Vector2.ZERO]], Vector3(0, -10, LIP), 10.0, 5.0, 2.4, 9.0, 12.0)
	_add(rock.mesh())


func _sand(far: float) -> Color:
	return Look.CREAM.lerp(Look.ORANGE, _random.randf_range(0.0, 0.22)).lerp(Look.HAZE.lerp(Look.CREAM, 0.2), far * 0.7)


# The back of the cave: broad dark facets.
func _cave() -> void:
	var dark := Shape.new()
	var points := []
	for row: int in 6:
		var line := PackedVector3Array()
		for i: int in 13:
			line.append(Vector3((i - 6) * 2.1 + _random.randf_range(-0.7, 0.7), -0.4 - row * 2.0 - (_random.randf_range(0, 1.2) if row else 0.0), 1.6 + _random.randf_range(-0.9, 0.9)))
		points.append(line)
	for row: int in 5:
		for i: int in 12:
			for t: int in 2:
				var tone := Look.INK.lerp(Look.NAVY, _random.randf_range(0.25, 1.0)).lerp(Look.PLUM, _random.randf_range(0.0, 0.3) if row < 1 else 0.0)
				if t:
					dark.tri(points[row][i], points[row + 1][i + 1], points[row + 1][i], tone)
				else:
					dark.tri(points[row][i], points[row][i + 1], points[row + 1][i + 1], tone)
	_add(dark.mesh())


func _name() -> void:
	var pens := Letters.layout(NAME, 5.0)
	# Room between the F and the U, so both read.
	pens[5] += 9.0
	pens[6] += 9.0
	var left := -pens[-1] * UNIT * 0.5
	var dash := Vector3(left + pens[3] * UNIT, -0.1 + TALL * (RISE - 1.0) * 0.5, 1.2)
	_hit = dash + Vector3(46 * UNIT, TALL * 0.5, 0.2)
	for i: int in NAME.length():
		if NAME[i] == "-":
			continue
		var at := Vector3(left + pens[i] * UNIT, -0.1, 0)
		var rock := Carve.new(20 + i)
		rock.top = TALL
		rock.grain = 0.8
		rock.sway = 0.2
		rock.live = true
		var flash := (_hit - at) / Vector3(1, RISE, 1)
		rock.lamps = [[flash, 4.4, Look.GLOW], [flash, 1.7, Look.HOT]]
		var glyph := Letters.glyph(NAME[i])
		if NAME[i] == "F":
			glyph = _bitten(glyph, Vector2(flash.x / UNIT - 1.0, 100 - flash.y / UNIT), 15.0)
		rock.letter(glyph, Vector3.ZERO, TALL, 3.0, 3.6, 10.0)
		var part := _add(rock.mesh(), at)
		part.scale.y = RISE
		part.rotation.y = [0.05, -0.03, 0.04, 0.0, -0.02, -0.06][i]
		if NAME[i] == "F":
			_struck = part
			_stands = at
	_shot(dash)


# A letter with a ragged bite taken out of its edge.
func _bitten(glyph: Letters.Glyph, at: Vector2, r: float) -> Letters.Glyph:
	var bite := PackedVector2Array()
	for i: int in 13:
		bite.append(at + Vector2.from_angle(TAU * i / 13.0) * r * (1.25 if i % 2 else 0.72) * _random.randf_range(0.88, 1.12))
	var out := Letters.Glyph.new()
	for ring: PackedVector2Array in Geometry2D.clip_polygons(glyph.pieces[0].rings[0], bite):
		# Outlines run clockwise on screen, which Godot, with y up, calls the other way.
		if Geometry2D.is_polygon_clockwise(ring):
			ring.reverse()
		out.pieces.append(Letters.piece(ring))
	return out


# The hyphen: a bar of energy crossing from one word to the other.
func _shot(at: Vector3) -> void:
	var piece := Letters.glyph("-").pieces[0]
	_ring_of_light(piece, at - Vector3(0, 0, 1.9), 40, Color(Look.HALO, 0.8))
	_ring_of_light(piece, at, 15, Color(Look.GLOW, 0.95))
	var rock := Carve.new(5)
	rock.bleached = false
	rock.sun = Vector3(0, 0.1, 1).normalized()
	rock.shade = [Look.GLOW, Look.HALO]
	rock.dye = func(_p: Vector3) -> Color: return Look.HOT
	rock.letter(Letters.glyph("-"), Vector3.ZERO, TALL, 1.2, 4.0, 0.0)
	_add(rock.mesh(), at)
	_flare(_hit, 1.9, Color(Look.GLOW, 0.7), 2.0)
	_flare(_hit, 0.9, Look.HOT, 1.2)


static func _sheet(points: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return built


# A soft glow around a flat outline, fading to nothing "reach" letter units away.
func _ring_of_light(piece: Letters.Piece, at: Vector3, reach: float, color: Color) -> void:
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
				corners.append(Vector3(spot.x * UNIT, TALL - spot.y * UNIT, 0))
			points.append_array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
			colors.append_array([bright, bright, dim, bright, dim, dim])
	_add(_sheet(points, colors), at, _halo)


# A round glow facing the camera.
func _flare(at: Vector3, r: float, color: Color, falls: float) -> void:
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
	_add(_sheet(points, colors), at, _spark)


func _stones() -> void:
	var rock := Carve.new(90)
	rock.bleached = false
	rock.grain = 0.5
	for i: int in 60:
		var r := rock.random.randf_range(0.12, 0.6)
		rock.top = rock.random.randf_range(0, 4)
		rock.stone(Vector3(rock.random.randf_range(-19, 19), r * 0.3, rock.random.randf_range(0.6, 5.0)), Vector3(r * 1.25, r, r), 0, 0.3)
	_add(rock.mesh())


# Mesas pale towards pink in the light and lilac in the shade as they recede. Each is where it
# stands, how wide and tall it is, how far it fades and its seed.
func _mesas() -> void:
	for spec: Array in [[-30, -34, 7.5, 12.4, 0.4, 4], [-44, -52, 10, 19.0, 0.5, 5], [-15, -62, 6, 11.0, 0.6, 6],
			[31, -36, 7, 12.8, 0.42, 7], [46, -56, 10, 19.0, 0.52, 8], [17, -74, 6, 10.0, 0.64, 9],
			[2, -90, 8, 10.0, 0.7, 10], [-66, -76, 12, 19.0, 0.62, 11], [70, -80, 12, 17.0, 0.64, 12]]:
		var rock := Carve.new(spec[5])
		rock.top = spec[3]
		rock.grain = 1.7
		rock.sway = 0.5
		rock.fade = spec[4]
		rock.haze = Look.HAZE
		rock.shade = [Look.PLUM.lerp(Look.LILAC, clampf(spec[4] * 2.2, 0, 1)), Look.VIOLET.lerp(Look.LILAC, clampf(spec[4] * 1.8, 0, 1))]
		rock.mesa(Vector3(spec[0], -0.4, spec[1]), spec[2], spec[3], 4, 9)
		_add(rock.mesh())


# Clouds: the pixel each is at, how many pixels wide it is, its seed and how far away it is.
func _sky() -> void:
	for spec: Array in [[Vector2(220, 212), 507, 3, 240.0], [Vector2(40, 308), 280, 9, 230.0], [Vector2(1133, 252), 373, 5, 240.0],
			[Vector2(1073, 108), 200, 12, 230.0], [Vector2(427, 86), 173, 14, 230.0]]:
		_clouds.append(_cloud(spec[0], spec[1], spec[2], spec[3]))


func _cloud(pixel: Vector2, across: float, key: int, away: float) -> MeshInstance3D:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var wide := across * away / LENS
	var shape := Shape.new()
	var light := Vector3(-0.5, 0.75, 0.42).normalized()
	var puffs := 6
	for puff: int in puffs:
		var t := (puff + 0.5) / puffs
		var r := wide * (0.07 + 0.15 * pow(sin(t * PI), 0.8)) * random.randf_range(0.8, 1.25)
		var middle := Vector3((t - 0.5) * wide * 0.92, 0, random.randf_range(-1, 1) * r * 0.3)
		var faces := Carve.ball(1, 0.12, random.randi() % 999)
		for i: int in range(0, faces.size(), 3):
			var corners := PackedVector3Array()
			for k: int in 3:
				var corner := faces[i + k] * Vector3(1.3, 1.0, 0.7) * r
				corner.y = maxf(corner.y, -r * 0.12)
				corners.append(middle + corner)
			var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
			shape.tri(corners[0], corners[1], corners[2], Look.CLOUD_SHADE.lerp(Look.CLOUD, smoothstep(0.12, 0.62, normal.dot(light))))
	return _add(shape.mesh(), _behind(pixel, away))


# Dark stones close to the camera frame the corners: the pixel, the radius in pixels and the seed.
func _boulders() -> void:
	var shape := Shape.new()
	var away := 16.0
	for spec: Array in [[Vector2(-27, 40), 153, 2], [Vector2(1307, 27), 150, 4], [Vector2(-40, 673), 200, 3], [Vector2(1327, 687), 207, 6]]:
		var middle := _behind(spec[0], away)
		var r: float = spec[1] * away / LENS
		var faces := Carve.ball(1, 0.34, spec[2])
		for i: int in range(0, faces.size(), 3):
			var normal := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).normalized()
			var tone := Look.INK.lerp(Look.COBALT, clampf(normal.dot(Vector3(0.0, 0.62, 0.78)) * 0.8, 0, 1))
			tone = tone.lerp(Look.VIOLET, pow(1.0 - absf(normal.z), 2.0) * 0.55)
			shape.tri(middle + faces[i] * r, middle + faces[i + 1] * r, middle + faces[i + 2] * r, tone)
	_add(shape.mesh())


# A few shapes of stone, each drawn many times over. They turn in the scene's own light.
func _rubble() -> void:
	for i: int in SHAPES:
		var rock := Carve.new(43 + i)
		rock.raw = true
		rock.bleached = false
		rock.grain = 0.9
		rock.top = i * 1.7
		rock.stone(Vector3.ZERO, Vector3(1.2, 1, 1), 0, 0.32)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		# Without instance colours this renderer turns the corners' own colours black.
		many.use_colors = true
		many.mesh = rock.mesh()
		many.instance_count = COPIES
		for copy: int in COPIES:
			many.set_instance_transform(copy, Transform3D(Basis.from_scale(Vector3.ZERO), _hit))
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
