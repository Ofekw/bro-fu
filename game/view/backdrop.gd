extends Node3D
## The canyon behind the fight, in layers from the near valley to the horizon. A handful of
## shapes are built once and drawn many times over; each map only arranges them afresh.
## Rows repeat for ever, so the camera can travel as far as it likes. A train crosses the
## viaduct, and the wind takes along the clouds, the light on the valley floor and the balloons.
##
## x = 0 is the middle of the arena and y = 0 its waist, which is about eye level.

const Fliers = preload("res://game/view/fliers.gd")
const Look = preload("res://game/view/look.gd")
const Rocks = preload("res://game/view/rocks.gd")
const Shape = preload("res://game/view/shape.gd")

const FLOOR := -60.0
# One arch of the viaduct: how far it reaches, how thick its piers are and how far below
# the deck they begin to curve.
const SPAN := 20.0
const PIER := 2.1
const SPRING := -13.0
# It starts behind the gate, then bends and drops towards us. A level deck would look like
# one more ledge to stand on.
const SPANS := 13
const HEADING := deg_to_rad(70)
const BEND := deg_to_rad(5) / SPAN
const DROP := 0.06
# On its side the canyon shows the viaduct running straight across, so a column of arches stands in
# the open: how high its deck is then and how far back. There it goes on for ever.
const TALL := 28.0
const BACK := -130.0
const ENDLESS := int(MID_WIDTH / SPAN)

# How wide each layer runs before it repeats. Always wider than the screen at that depth.
const NEAR_WIDTH := 400.0
const MID_WIDTH := 560.0
const FAR_WIDTH := 960.0
const SKY_WIDTH := 1600.0
# The rows of mesas beyond the gate, out to the horizon: the depths each lies between, how wide it runs
# before it repeats, how many groups of rocks stand in it and how tall those are.
const ROWS := [
	[Vector2(-580, -480), 1200.0, 7, Vector2(0.85, 1.15)],
	[Vector2(-830, -720), 1600.0, 11, Vector2(0.75, 1.1)],
	[Vector2(-1090, -980), 2100.0, 15, Vector2(0.7, 1.05)],
]
# What a group is made of, from left to right: broad ones, with something slim beside them now and then.
const GROUPS := [
	[&"mesa"], [&"peak", &"mesa"], [&"mesa", &"crag"], [&"broad"], [&"broad", &"peak"], [&"mesa", &"peak"], [&"crag", &"broad"],
]

# How fast the wind goes, and how much of that the light on the valley floor makes.
const WIND := 12.0
const CREEP := 0.35

const CLOUDS := [&"cloud_a", &"cloud_b", &"cloud_c", &"cloud_d"]
# Rocks that look right from any side.
const SPUN := [&"stepped", &"butte", &"table", &"tower", &"peak", &"mesa", &"crag", &"broad", &"spire", &"stump", &"shelf"]
# The pierced mesa in the middle of the view: its outline and its hole, from left to right. It's open
# down to the ground, so the rows behind it show through.
const GATE := [
	Vector2(-49, 0), Vector2(-43, 13), Vector2(-39, 27), Vector2(-36.5, 45), Vector2(-31, 48), Vector2(-29, 65),
	Vector2(-25.5, 79), Vector2(-20, 81.5), Vector2(-17.5, 95), Vector2(-8, 97), Vector2(-6, 104), Vector2(9, 106),
	Vector2(13, 98.5), Vector2(22, 96.5), Vector2(25, 84), Vector2(30, 81), Vector2(33, 65), Vector2(36, 49),
	Vector2(41, 46), Vector2(44, 28), Vector2(48, 13), Vector2(54, 0),
]
const GATE_HOLE := [
	Vector2(-17, 0), Vector2(-17.6, 22), Vector2(-17, 44), Vector2(-15.4, 61), Vector2(-12, 75), Vector2(-6, 85),
	Vector2(1, 89), Vector2(8, 86), Vector2(14, 77), Vector2(17.6, 63), Vector2(19, 45), Vector2(19.6, 22),
	Vector2(20, 0),
]

var _rows := {}
var _spots := {}
var _random := RandomNumberGenerator.new()
var _train: MultiMesh
var _train_at := 0.0
var _portal := Vector3.ZERO
# How far the viaduct has swung round to run across the view, from 0 to 1.
var _across := 0.0
var _fliers := Fliers.new()
# Which way the wind goes, how much stronger the weather makes it and how far it has gone over this map.
var wind := WIND
var gust := 1.0
var _blown := 0.0


func _ready() -> void:
	add_child(_fliers)
	_library()
	arrange(108)


# Builds every shape once.
func _library() -> void:
	_add(&"stepped", _mesa(3, [Vector2(64, 0), Vector2(53, 16), Vector2(47, 41), Vector2(37, 49), Vector2(33, 78),
		Vector2(24, 85), Vector2(21.5, 108), Vector2(14, 113), Vector2(12.5, 132)], 18, 6.0), 4)
	_add(&"butte", _mesa(8, [Vector2(43, 0), Vector2(34, 12), Vector2(30, 36), Vector2(21, 45), Vector2(18.5, 66),
		Vector2(12, 71), Vector2(10.5, 88)], 16, 5.5), 4)
	_add(&"table", _mesa(21, [Vector2(76, 0), Vector2(63, 12), Vector2(58, 32), Vector2(47, 38), Vector2(44, 50)], 20, 5.5), 4)
	_add(&"tower", _mesa(34, [Vector2(27, 0), Vector2(19, 14), Vector2(16, 42), Vector2(11, 50), Vector2(9.5, 76),
		Vector2(6.5, 80), Vector2(5.5, 94)], 12, 5.5), 4)
	_add(&"peak", _mesa(5, [Vector2(37, 0), Vector2(27, 16), Vector2(23.5, 42), Vector2(16, 52), Vector2(14, 76),
		Vector2(8.5, 82), Vector2(7.5, 100)], 12, 6.5), 34)
	_add(&"mesa", _mesa(12, [Vector2(47, 0), Vector2(37, 12), Vector2(33, 34), Vector2(25, 41), Vector2(22.5, 60),
		Vector2(15, 64), Vector2(13.5, 74)], 12, 6.5), 34)
	_add(&"crag", _mesa(27, [Vector2(21, 0), Vector2(14, 14), Vector2(12, 46), Vector2(8, 54), Vector2(6.5, 84)], 10, 6.5), 34)
	_add(&"broad", _mesa(63, [Vector2(70, 0), Vector2(56, 12), Vector2(51, 38), Vector2(38, 46), Vector2(35, 62),
		Vector2(17, 66), Vector2(15, 82)], 14, 6.5), 34)
	_add(&"spire", _mesa(55, [Vector2(15, 0), Vector2(10.5, 4), Vector2(9, 12.5), Vector2(6, 15), Vector2(5.2, 23),
		Vector2(3.2, 25), Vector2(2.8, 32)], 12, 2.6), 14)
	_add(&"stump", _mesa(89, [Vector2(20, 0), Vector2(15.5, 3), Vector2(14, 8.5), Vector2(10.5, 10), Vector2(9.6, 14.5)], 14, 2.6), 12)
	_add(&"shelf", _mesa(144, [Vector2(32, 0), Vector2(28, 2), Vector2(27, 4.5)], 16, 2.4), 16)
	var gate := Shape.new()
	Rocks.gate(gate, 13, GATE, GATE_HOLE, 16.0, 5.0)
	_add(&"gate", gate.mesh(), 2)
	_add(&"ground", _ground(), 1)
	_add(&"patch", _patch(5), 60)
	_add(&"span", _span(), ENDLESS)
	_add(&"tubes", _tubes(), ENDLESS, Look.neon())
	_add(&"train", _carriage(), 5)
	for i: int in 4:
		_add(CLOUDS[i], _cloud(17 * i + 4, [7, 5, 6, 4][i]), 8, Look.cloud())
	_train = _rows[&"train"]


# Lays the canyon out for a map, in the colours of the hour.
func arrange(key: int) -> void:
	_random.seed = key
	for name: StringName in _rows:
		_spots[name] = []
	# The floor is the same all the way across, so this only keeps it under the camera.
	_put(&"ground", 0, FLOOR, 0, 100.0, Vector3.ONE, Look.hour.floor)
	_horizon()
	_mesas()
	_landmarks()
	_valley()
	_clouds()
	for name: StringName in _rows:
		if name != &"train":
			_fill(_rows[name], _spots[name])
	_train_at = _some(0.0, MID_WIDTH)
	_move_train()
	wind = WIND if _random.randf() < 0.5 else -WIND
	_blow(0.0)
	_fliers.arrange(key)


## Swings the viaduct round as the canyon goes over: 0 is its place in the level canyon and 1 is
## across the view. "Middle" is how far along the rows the view looks.
func swing(share: float, middle: float) -> void:
	if share == _across:
		return
	# The train comes into view as the canyon lands. It can jump there while everything flies past.
	if share > 0.5 and _across <= 0.5:
		_train_at = middle - _portal.x - 40.0
	_across = share
	# On end the clouds stand right behind the fight, and nobody should get lost in them.
	_thin(share * 0.55)
	_bridge()
	for name: StringName in [&"span", &"tubes"]:
		_fill(_rows[name], _spots[name])
	_move_train()


# How much of the clouds is lost in the air.
func _thin(share: float) -> void:
	for ink: ShaderMaterial in [Look.cloud(), Look.dust()]:
		ink.set_shader_parameter(&"thin", share)


func tick(dt: float, quiet := false) -> void:
	# Birds that hang still in the air would only look broken.
	_fliers.birds.visible = not quiet
	if quiet:
		return
	_train_at += dt * 11.0
	_move_train()
	_blow(_blown + wind * gust * dt)
	_fliers.tick(dt, _blown)


func _blow(to: float) -> void:
	_blown = to
	for ink: ShaderMaterial in [Look.cloud(), Look.far_rock()]:
		ink.set_shader_parameter(&"drift", _blown)


# Each group has a gap beside it, so every row shows between the rocks of the one in front.
func _horizon() -> void:
	for row: Array in ROWS:
		var depths: Vector2 = row[0]
		var sizes: Vector2 = row[3]
		for i: int in row[2]:
			var x: float = (i - row[2] * 0.5 + _some(0.0, 0.4)) * row[1] / row[2]
			for kind: StringName in GROUPS[_random.randi() % GROUPS.size()]:
				# Some squat, some tall, so no two of them look alike.
				var wide := _some(0.8, 1.35)
				_put(kind, x, FLOOR, _some(depths.x, depths.y), row[1], Vector3(wide, _some(sizes.x, sizes.y), wide))
				x += 46.0 * wide


# One group stands tall on the left, the rest leave the sun free.
func _mesas() -> void:
	_put(&"stepped", _some(-185, -160), FLOOR, -300, FAR_WIDTH, Vector3(1, _some(0.96, 1.08), 1))
	_put(&"tower", _some(-112, -98), FLOOR, -285, FAR_WIDTH, Vector3(1.15, _some(0.98, 1.1), 1.15))
	_put(&"table", _some(-250, -225), FLOOR, -250, FAR_WIDTH)
	_put(&"tower", _some(140, 162), FLOOR, -365, FAR_WIDTH, Vector3(1.0, _some(0.94, 1.04), 1.0))
	_put(&"butte", _some(205, 232), FLOOR, -300, FAR_WIDTH, Vector3(1.1, _some(0.9, 1.0), 1.1))
	_put(&"stepped", _some(400, 440), FLOOR, -350, FAR_WIDTH, Vector3(1, _some(0.8, 0.95), 1))
	_put(&"tower", _some(500, 530), FLOOR, -300, FAR_WIDTH)


# The gate, and the viaduct that runs from it to a mesa well past the edge.
func _landmarks() -> void:
	var middle := _some(-8, 2)
	_put(&"gate", middle, FLOOR, -230, MID_WIDTH)
	_portal = Vector3(middle + 30, -14, -290)
	_across = 0.0
	_thin(0.0)
	_bridge()
	var end := _line(SPAN * SPANS).origin
	_put(&"butte", end.x + 16, FLOOR, end.z - 4, MID_WIDTH, Vector3(0.9, 0.8, 0.9))


func _bridge() -> void:
	for name: StringName in [&"span", &"tubes"]:
		_spots[name] = []
	for i: int in ENDLESS if _across else SPANS:
		var at := _line(SPAN * (i + 0.5))
		# The rest of it comes up out of the ground.
		if i >= SPANS:
			at.origin.y = lerpf(FLOOR, at.origin.y, _across)
		_spots[&"span"].append([at, Color(MID_WIDTH, at.origin.y, 1, 0), Look.hour.viaduct])
		if Look.hour.neon > 0.0:
			_spots[&"tubes"].append([at, Color(MID_WIDTH, 0, 0, 0), Color.WHITE])


# A place that far along the viaduct, turned the way it runs there.
func _line(along: float) -> Transform3D:
	var heading := HEADING - BEND * along
	var at := _portal + Vector3((sin(HEADING) - sin(heading)) / BEND, -DROP * along, (cos(heading) - cos(HEADING)) / BEND)
	at = at.lerp(Vector3(_portal.x + along, TALL, BACK), _across)
	heading *= 1.0 - _across
	return Transform3D(Vector3(cos(heading), DROP * (_across - 1.0), sin(heading)), Vector3.UP,
		Vector3(-sin(heading), 0, cos(heading)), at)


# Streaks of light and shade, pools, shelves and spires.
func _valley() -> void:
	for i: int in 34:
		_put(&"patch", _some(-0.5, 0.5) * MID_WIDTH, FLOOR + 0.25 + i * 0.012, _some(-460, -105), MID_WIDTH,
			Vector3(_some(26, 82), 1, _some(5, 15)), Look.hour.streaks[_random.randi() % Look.hour.streaks.size()], CREEP)
	for i: int in 6:
		var at := Vector2((i - 3 + _some(0.1, 0.9)) * MID_WIDTH / 6.0, _some(-260, -118))
		var wide := _some(20, 40)
		_put(&"patch", at.x, FLOOR + 0.72, at.y, MID_WIDTH, Vector3(wide * 1.12, 1, wide * 0.31), Look.hour.shore)
		_put(&"patch", at.x, FLOOR + 0.8, at.y, MID_WIDTH, Vector3(wide, 1, wide * 0.25), Color(Look.hour.pool, 0.35))
	for i: int in 9:
		_put(&"shelf", (i - 4.5 + _some(-0.4, 0.4)) * MID_WIDTH / 9.0, FLOOR, _some(-300, -120), MID_WIDTH,
			Vector3(_some(0.6, 1.5), _some(0.6, 1.5), _some(0.4, 0.8)))
		_put(&"spire", (i - 4.5 + _some(-0.4, 0.4)) * MID_WIDTH / 9.0, FLOOR, _some(-280, -130), MID_WIDTH,
			Vector3.ONE * _some(0.7, 1.15))
	for i: int in 6:
		_put(&"stump", (i - 3 + _some(-0.4, 0.4)) * MID_WIDTH / 6.0, FLOOR, _some(-300, -140), MID_WIDTH,
			Vector3.ONE * _some(0.8, 1.6))
	_put(&"spire", _some(26, 40), FLOOR, -104, NEAR_WIDTH, Vector3.ONE * 1.25)
	_put(&"spire", _some(-88, -70), FLOOR, -98, NEAR_WIDTH, Vector3.ONE * 1.35)


# A bank over the tall mesas, one across the edge of the sun and strays between them.
func _clouds() -> void:
	_put(&"cloud_a", _some(-235, -200), 122, -520, SKY_WIDTH, Vector3(105, 82, 60))
	_put(&"cloud_b", _some(-118, -98), 98, -500, SKY_WIDTH, Vector3(62, 44, 40))
	_put(&"cloud_c", _some(8, 30), 66, -540, SKY_WIDTH, Vector3(52, 28, 34))
	_put(&"cloud_d", _some(-150, -120), 60, -640, SKY_WIDTH, Vector3(44, 22, 30))
	_put(&"cloud_a", _some(260, 285), 146, -500, SKY_WIDTH, Vector3(74, 46, 40))
	_put(&"cloud_d", _some(205, 225), 112, -560, SKY_WIDTH, Vector3(52, 30, 30))
	_put(&"cloud_b", _some(180, 215), 34, -680, SKY_WIDTH, Vector3(84, 30, 40))
	for i: int in 7:
		_put(CLOUDS[i % 4], _some(360, 1240), _some(40, 165), _some(-700, -500), SKY_WIDTH,
			Vector3(_some(50, 100), _some(24, 60), 40))


func _move_train() -> void:
	for i: int in _train.instance_count:
		var along := fposmod(_train_at - i * 7.4, MID_WIDTH)
		var place := _line(along)
		place.origin.y += 0.8
		# Past the last arch it is inside the mesa.
		if along > SPAN * (SPANS + 0.6) and _across < 0.5:
			place.basis = Basis.from_scale(Vector3.ONE * 0.001)
		_train.set_instance_transform(i, place)
		_train.set_instance_custom_data(i, Color(MID_WIDTH, 0, 0, 0))
		_train.set_instance_color(i, Look.hour.train[0 if i == 0 else 1 + i % 2])


func _some(low: float, high: float) -> float:
	return _random.randf_range(low, high)


# "Loose" is how much of the wind's way it goes along.
func _put(name: StringName, x: float, y: float, z: float, width: float, size := Vector3.ONE, tint := Color.WHITE, loose := 0.0) -> void:
	var turn := 0.0
	if name in SPUN:
		turn = _random.randf() * TAU
	elif name in CLOUDS:
		turn = _some(-0.4, 0.4) + (PI if _random.randf() < 0.5 else 0.0)
		# The far ones look slower still.
		loose = remap(z, -700, -500, 0.7, 1.0)
	_spots[name].append([Transform3D(Basis(Vector3.UP, turn).scaled(size), Vector3(x, y, z)), Color(width, y, size.y, loose), tint])


# From front to back, so whatever a near rock hides isn't painted first.
func _fill(many: MultiMesh, spots: Array) -> void:
	assert(spots.size() <= many.instance_count)
	many.visible_instance_count = spots.size()
	spots.sort_custom(func(one: Array, other: Array) -> bool: return one[0].origin.z > other[0].origin.z)
	for i: int in spots.size():
		many.set_instance_transform(i, spots[i][0])
		many.set_instance_custom_data(i, spots[i][1])
		many.set_instance_color(i, spots[i][2])


# One mesh drawn up to that many times.
func _add(name: StringName, mesh: Mesh, most: int, material: Material = Look.far_rock()) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	# Without instance colours this renderer turns the corners' own colours black.
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = most
	var row := MultiMeshInstance3D.new()
	row.multimesh = many
	row.material_override = material
	# The shader moves copies along the row, so the engine can't know what is in view.
	row.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(row)
	_rows[name] = many


static func _mesa(key: int, rings: Array, sides: int, grain: float) -> ArrayMesh:
	var shape := Shape.new()
	Rocks.mesa(shape, key, rings, sides, grain)
	return shape.mesh()


# A flat blot on the valley floor, about 2 units across, in the instance's colour.
static func _patch(key: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var shape := Shape.new()
	var rim := PackedVector3Array()
	for i: int in 13:
		var angle := TAU * (i + random.randf_range(-0.3, 0.3)) / 13
		rim.append(Vector3(cos(angle), 0, sin(angle)) * random.randf_range(0.72, 1.12))
	for i: int in 13:
		shape.tri(Vector3.ZERO, rim[i], rim[(i + 1) % 13], Color.WHITE, Shape.EXACT)
	return shape.mesh()


# The valley floor, in strips so the haze can build up with distance. It starts close by, because on
# its side it shows from much nearer than when it lies far below.
static func _ground() -> ArrayMesh:
	var shape := Shape.new()
	var depths := [-20.0, -60.0, -100.0, -140.0, -190.0, -250.0, -330.0, -430.0, -560.0, -740.0, -1000.0, -1180.0]
	for i: int in depths.size() - 1:
		shape.quad(Vector3(-2600, 0, depths[i]), Vector3(-2600, 0, depths[i + 1]),
			Vector3(2600, 0, depths[i + 1]), Vector3(2600, 0, depths[i]), Color.WHITE, Shape.EXACT)
	return shape.mesh()


# Points round the opening of a span, from pier to pier.
static func _curve(grow := 0.0) -> Array[Vector3]:
	var curve: Array[Vector3] = []
	for i: int in 9:
		var angle := PI - PI * i / 8.0
		curve.append(Vector3(cos(angle) * (SPAN * 0.5 - PIER + grow), SPRING + sin(angle) * (9.6 + grow), 0))
	return curve


# One arch of the viaduct with half a pier on either side, a touch too long so the bend
# leaves no gaps. The deck is at y = 0 and the piers run on into the ground.
static func _span() -> ArrayMesh:
	var shape := Shape.new()
	var stone := Color("b688f2")
	var half := SPAN * 0.5 + 0.2
	var deep := Vector3(0, 0, 2.4)
	var curve := _curve()
	for i: int in 8:
		var a := curve[i]
		var b := curve[i + 1]
		var up := Vector3(0, -a.y, 0)
		var over := Vector3(0, -b.y, 0)
		shape.quad(a + deep, a + up + deep, b + over + deep, b + deep, stone)
		shape.quad(b - deep, b + over - deep, a + up - deep, a - deep, stone)
		shape.quad(a - deep, a + deep, b + deep, b - deep, Color("f3a4b4"))
	for side: float in [-half, half - PIER - 0.2]:
		shape.box(Vector3(side, -60, -deep.z), Vector3(side + PIER + 0.2, 0, deep.z), stone)
	shape.box(Vector3(-half, 0, -2.9), Vector3(half, 0.8, 2.9), stone)
	shape.box(Vector3(-half - 0.8, -2.4, -3.3), Vector3(1.0 - half, 2.2, 3.3), stone)
	return shape.mesh()


# The faint neon that outlines an arch at night. Never the deck, or it's a ledge again.
static func _tubes() -> ArrayMesh:
	var shape := Shape.new()
	var path: Array[Vector3] = [Vector3(PIER - SPAN * 0.5, -30, 0)]
	path.append_array(_curve(0.2))
	path.append(Vector3(SPAN * 0.5 - PIER, -30, 0))
	for i: int in path.size():
		path[i].z = 3.0
	shape.ribbon(path, 0.7, Color(Look.NEON_VIOLET, 0.4))
	return shape.mesh()


# White where the instance's own colour should show.
static func _carriage() -> ArrayMesh:
	var shape := Shape.new()
	shape.box(Vector3(-3.4, 0.7, -1.2), Vector3(3.4, 3.4, 1.2), Color.WHITE, Shape.EXACT)
	shape.box(Vector3(-3.5, 3.4, -1.3), Vector3(3.5, 3.8, 1.3), Color("fff0d8"), Shape.EXACT)
	for i: int in 5:
		var x := -2.6 + i * 1.3
		shape.quad(Vector3(x - 0.38, 1.9, 1.25), Vector3(x - 0.38, 2.9, 1.25), Vector3(x + 0.38, 2.9, 1.25),
			Vector3(x + 0.38, 1.9, 1.25), Color(1.6, 1.5, 1.1, 0.1), Shape.EXACT)
	return shape.mesh()


# Heaped lumps on a flat bottom, 2 units wide and about 1 tall. Red holds the height of a
# corner. Green runs through one half along the crooked line of a neon seam at night, and
# blue lets only a stretch of it burn.
static func _cloud(key: int, lumps: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = key
	var shape := Shape.new()
	for i: int in lumps:
		var along := 2.0 * i / (lumps - 1) - 1.0
		var size := lerpf(0.52, 0.2, pow(absf(along - random.randf_range(-0.12, 0.12)), 1.2)) * random.randf_range(0.85, 1.15)
		var faces := Shape.sphere(1, 0.24, key + i * 7)
		for f: int in range(0, faces.size(), 3):
			var corners: Array[Vector3] = []
			for c: int in 3:
				var at := faces[f + c] * Vector3(size * 1.12, size, size * 0.9) + Vector3(along * 0.78, size * 0.62, 0)
				at.y = maxf(at.y, 0.02 * sin(at.x * 23.0))
				corners.append(at)
			if (corners[2] - corners[0]).cross(corners[1] - corners[0]).length_squared() > 1e-8:
				shape.tri(corners[0], corners[1], corners[2], Color.WHITE)
	var lit := random.randf_range(-0.45, 0.45)
	for i: int in shape.points.size():
		var at := shape.points[i]
		var line := 0.3 + at.x * 0.12 + sin(at.x * 11.0 + key) * 0.07
		shape.colors[i] = Color(clampf(at.y / 0.9, 0, 1), clampf(0.5 + (at.y - line) * 1.6, 0, 1), clampf(1.5 - absf(at.x - lit) * 3.0, 0, 1))
	return shape.mesh()
