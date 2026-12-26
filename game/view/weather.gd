extends Node3D
## The weather behind the fight: dust storms and sun showers by day, an aurora, thunder and falling
## stars by night. Every map has its own, and it comes and goes while the map lasts. None of it
## reaches the fight, and the rock people stand on keeps its light.
##
## It stands in the backdrop, so it goes over with the canyon. Its colours are in look.gd.

const Backdrop = preload("res://game/view/backdrop.gd")
const Heavens = preload("res://game/view/heavens.gd")
const Look = preload("res://game/view/look.gd")
const Part = preload("res://game/view/props/part.gd")
const Shape = preload("res://game/view/shape.gd")

# How long it takes to come up or to clear.
const CHANGE := 5.0
# Rain, or dust in the wind, is a tile of slivers this large. Four of them lie round the eye.
const TILE := 156.0
const SLIVERS := 900
# A storm stands across the whole valley behind the first row of mesas, as two walls of dust, the
# further one the taller. A bank of it rolls along the floor and swallows the feet of that row.
# How many heaps make a wall or the bank, and how wide that is before it repeats.
const HEAPS := 8
const WALL := 1280.0
const PUFFS := 10
# How long a bolt lasts, and when it flares up a second time.
const BOLT := 0.36
const AGAIN := 0.13
# A bow shows one band after another, from the outside in.
const BOW := 230.0
const BAND := 7.5

# -1 leaves it to the map. Otherwise the hour's weather of that number, there from the start and for good.
var choice := -1
var sky: Heavens
var canyon: Backdrop
var _random := RandomNumberGenerator.new()
var _kind := &"clear"
# How much of it there is, how much there is going to be, and how long until that changes.
var _share := 0.0
var _wanted := 0.0
var _left := 0.0
var _age := 0.0
# Which way the wind blows, as the backdrop has it.
var _way := 1.0
# Rain, or dust in the wind.
var _slivers := Part.new(_downpour(), 4, Look.paint())
var _wall := Part.new(_billow(), 2 * HEAPS + PUFFS, Look.dust(), true)
var _bow := Part.new(_arch(), 1, Heavens.glimmer(), true)
var _bolts := Part.new(_bolt(), 1, Look.neon(), true)
var _struck := 10.0
var _strike := Transform3D.IDENTITY
var _next := 0.0


func _init() -> void:
	# See-through things further forward are drawn over it.
	_bow.material_override.render_priority = -1
	for part: Part in [_slivers, _wall, _bow, _bolts]:
		part.extra_cull_margin = 1000.0
		add_child(part)


# Picks the weather for a map, once the backdrop is laid out. Unless it may change, it stays fine.
func arrange(key: int, changes := true) -> void:
	_random.seed = key ^ 0x5EA50
	_age = 0.0
	_struck = 10.0
	_next = 1.0
	_way = signf(canyon.wind)
	_pick()
	# Half of them begin in the middle of it.
	_share = 1.0 if choice >= 0 or _random.randf() < 0.5 else 0.0
	_left = _some(3.0, 7.0)
	if not changes:
		_share = 0.0
	if not changes or choice >= 0:
		_left = INF
	_wanted = _share
	for i: int in HEAPS:
		_heap(Vector3((i + _some(-0.2, 0.2)) * WALL / HEAPS, 0, -690), Vector3(_some(110, 145), _some(160, 215), 50), WALL, 0.3)
		_heap(Vector3((i + _some(0.3, 0.7)) * WALL / HEAPS, 0, -615), Vector3(_some(92, 124), _some(84, 128), 44), WALL, 0.45)
	for i: int in PUFFS:
		_heap(Vector3((i + _some(-0.25, 0.25)) * Backdrop.FAR_WIDTH / PUFFS, 0, _some(-476, -440)),
			Vector3(_some(66, 96), _some(20, 36), 26), Backdrop.FAR_WIDTH, 1.0)
	_wall.finish()
	_bow.put(Transform3D(Basis.IDENTITY, Vector3(_some(-150, -110) * (1.0 if _random.randf() < 0.7 else -1.4), Backdrop.FLOOR - 20.0, -610)), Color.WHITE)
	_bow.finish()
	_change()


# One heap of dust on the valley floor. "Loose" is how much of the storm's way it goes.
func _heap(at: Vector3, size: Vector3, width: float, loose: float) -> void:
	_wall.put(Transform3D(Basis(Vector3.UP, _some(-0.3, 0.3)).scaled(size), at + Vector3.UP * (Backdrop.FLOOR - size.y * 0.06)),
		Color.WHITE, Color(width, _some(0.0, TAU), 0, loose))


func tick(dt: float, quiet := false) -> void:
	if quiet:
		# With the scenery held still, it's always clear.
		if _share:
			_share = 0.0
			_wanted = 0.0
			_change()
		return
	_age += dt
	_left -= dt
	if _left < 0.0:
		if _wanted:
			_wanted = 0.0
			_left = CHANGE + _some(5.0, 9.0)
		else:
			_pick()
			_wanted = 1.0
			_left = CHANGE + _some(10.0, 16.0)
	if _share != _wanted:
		_share = move_toward(_share, _wanted, dt / CHANGE)
		_change()
	_move(dt)


func _pick() -> void:
	var kinds: Array = Look.hour.weathers.keys()
	_kind = kinds[choice % kinds.size() if choice >= 0 else _random.randi() % kinds.size()]


# Brings as much of it as there is now.
func _change() -> void:
	var to: Dictionary = Look.hour.weathers[_kind]
	var share := smoothstep(0.0, 1.0, _share)
	Look.weather(to, share)
	sky.weather(to, share)
	canyon.gust = lerpf(1.0, to.get("wind", 1.0), share)
	_slivers.visible = share > 0.0 and to.has("fall")
	# It comes from afar, where it's too thin to see.
	_slivers.position.z = -70.0 * (1.0 - share)
	_wall.visible = share > 0.0 and to.has("wall")
	if _wall.visible:
		_wall.position.y = lerpf(-225.0, 0.0, share)
		_paint(_wall, {&"cloud": to.wall[0], &"cloud_mid": to.wall[1], &"cloud_shade": to.wall[2]})
	_bow.visible = share > 0.0 and to.has("bow")
	_paint(_bow, {&"shown": smoothstep(0.45, 1.0, share)})
	_bolts.visible = share > 0.0 and to.has("bolt")
	_move(0.0)


func _move(dt: float) -> void:
	if _slivers.visible:
		_pour(Look.hour.weathers[_kind].fall)
	if _wall.visible:
		_paint(_wall, {&"drift": _way * _age * 34.0})
	if _bolts.visible or _struck < BOLT:
		_thunder(dt)


# Lays the four tiles round the eye, turned the way everything flies.
func _pour(fall: Array) -> void:
	var way := Vector2(fall[0].x * _way, fall[0].y)
	var turned := Basis(Vector3.BACK, way.angle())
	var size := Vector2(TILE * fall[1], TILE)
	# The sky rides on the camera.
	var eye := to_local(sky.global_position) * turned
	var low := Vector2(eye.x, eye.y) - size * 0.5
	low -= (low - Vector2(way.length() * _age, 0)).posmodv(size)
	for i: int in 4:
		var at := low + size * Vector2(i & 1, i >> 1)
		_slivers.put(Transform3D(turned.scaled_local(Vector3(fall[1], 1, 1)), turned * Vector3(at.x, at.y, 0)), Color(fall[2], 0.0))
	_slivers.finish()


# A bolt every few seconds, somewhere in the view, that lights up the clouds round it.
func _thunder(dt: float) -> void:
	_struck += dt
	_next -= dt
	if _next < 0.0 and _share > 0.6:
		_next = _some(4.0, 7.0)
		_struck = 0.0
		var tall := _some(150, 175)
		_strike = Transform3D(Basis(Vector3.BACK, _some(-0.12, 0.12)).scaled(Vector3(tall * (1.0 if _random.randf() < 0.5 else -1.0), tall, 1)),
			Vector3(_some(-230, 230), 112, -455))
	var heat := 0.0
	if _struck < BOLT:
		heat = 1.0 - _struck / AGAIN if _struck < AGAIN else 0.85 * (1.0 - (_struck - AGAIN) / (BOLT - AGAIN))
	if heat > 0.0:
		_bolts.put(_strike, Color(Look.hour.weathers[_kind].get("bolt", Color.WHITE), heat))
	_bolts.finish()
	var place := global_transform * _strike.origin
	Look.cloud().set_shader_parameter(&"flash", Vector4(place.x, place.y, place.z, heat))


func _some(low: float, high: float) -> float:
	return _random.randf_range(low, high)


static func _paint(part: Part, values: Dictionary) -> void:
	for name: StringName in values:
		part.material_override.set_shader_parameter(name, values[name])


# A tile of slivers that fly along +X, each 2 long and pointed at the back. They hang at any depth
# between the fight and the canyon, more of them near, and are about as thick on screen everywhere.
static func _downpour() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var shape := Shape.new()
	for i: int in SLIVERS:
		var at := Vector3(random.randf() * TILE, random.randf() * TILE, -8.0 - 52.0 * pow(random.randf(), 1.5))
		var thick := Vector3(0, (31.0 - at.z) * random.randf_range(0.0009, 0.0014), 0)
		var end := at + Vector3(random.randf_range(1.5, 2.4), 0, 0)
		shape.tri(at, end + thick, end - thick, Color.WHITE)
	return shape.mesh()


# A heap of dust, 2 units wide and about 1 tall: a few big domes with smaller ones on their shoulders.
# It's the one thing out here without facets, because hard edges would make it a heap of rocks.
static func _billow() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var lumps: Array[Vector4] = []
	# Each ring of lumps: how many, how far out, how large, and how far forward.
	for ring: Array in [[1, 0.0, 0.62, -0.3], [3, 0.44, 0.42, -0.1], [5, 0.72, 0.26, 0.0], [6, 0.8, 0.17, 0.14], [4, 0.42, 0.3, 0.42]]:
		for i: int in ring[0]:
			var angle: float = PI * (i + 0.5 + random.randf_range(-0.28, 0.28)) / ring[0]
			lumps.append(Vector4(cos(angle) * ring[1], sin(angle) * ring[1] * 0.8, ring[3], ring[2] * random.randf_range(0.8, 1.2)))
	var shape := Shape.new()
	for lump: Vector4 in lumps:
		var middle := Vector3(lump.x, lump.y, lump.z)
		var time := random.randf()
		var faces := Shape.sphere(1, 0.12, shape.points.size())
		for f: int in range(0, faces.size(), 3):
			# Nobody gets to see its back, nor what's under the ground or deep inside another lump.
			var face := (faces[f] + faces[f + 1] + faces[f + 2]) / 3.0
			if face.z < -0.35 or middle.y + face.y * lump.w < -0.1 or _inside(middle + face * lump.w, lumps, lump):
				continue
			shape.tri(faces[f] * lump.w + middle, faces[f + 1] * lump.w + middle, faces[f + 2] * lump.w + middle, Color.WHITE)
			for corner: int in 3:
				var at := shape.points.size() - 3 + corner
				shape.normals[at] = faces[f + corner]
				shape.colors[at] = Color(clampf(shape.points[at].y / 0.95, 0, 1), time, lump.w)
	return shape.mesh()


# Whether a point lies deep inside one of the other lumps, deep enough to stay there while they boil.
static func _inside(at: Vector3, lumps: Array[Vector4], own: Vector4) -> bool:
	for lump: Vector4 in lumps:
		if lump != own and at.distance_to(Vector3(lump.x, lump.y, lump.z)) < lump.w * 0.7:
			return true
	return false


static func _arch() -> ArrayMesh:
	var shape := Shape.new()
	const PARTS := 36
	for i: int in PARTS:
		var from := Vector3(-cos(PI * i / PARTS), sin(PI * i / PARTS), 0)
		var to := Vector3(-cos(PI * (i + 1) / PARTS), sin(PI * (i + 1) / PARTS), 0)
		for band: int in Look.BOW.size():
			var out := BOW - band * BAND
			shape.quad(from * (out - BAND), from * out, to * out, to * (out - BAND), Look.BOW[band])
	return shape.mesh()


# From the clouds to the ground, 1 tall, with two arms that go nowhere.
static func _bolt() -> ArrayMesh:
	var shape := Shape.new()
	var trunk := [Vector3(0, 0, 0), Vector3(0.05, -0.12, 0), Vector3(-0.03, -0.2, 0), Vector3(0.06, -0.36, 0), Vector3(0.0, -0.45, 0),
		Vector3(0.1, -0.62, 0), Vector3(0.05, -0.7, 0), Vector3(0.13, -0.86, 0), Vector3(0.1, -1.05, 0)]
	shape.ribbon(trunk, 0.034, Color.WHITE)
	shape.ribbon([trunk[2], Vector3(-0.12, -0.3, 0), Vector3(-0.1, -0.37, 0), Vector3(-0.2, -0.5, 0)], 0.02, Color(1, 1, 1, 0.8))
	shape.ribbon([trunk[4], Vector3(-0.07, -0.56, 0), Vector3(-0.05, -0.62, 0), Vector3(-0.13, -0.74, 0)], 0.018, Color(1, 1, 1, 0.7))
	return shape.mesh()
