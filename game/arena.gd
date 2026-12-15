extends RefCounted

const Powers = preload("res://game/powers.gd")

enum Kind { ROOF, LIFT, GLASS }
enum Route { STAIRS, CANYON, SWITCHBACK }

const WIDTH := 1280.0
const FLOOR_Y := 674.0
const WALL := 20.0
const CEILING := 123.0
const GLASS_WARNING := 0.68
const PAD_RECHARGE := 6.5

class Platform:
	var home: Vector2
	var pos: Vector2
	var last_y: float
	var width: float
	var kind: Kind
	var solid := true
	var timer := 0.0

	func _init(x: float, y: float, length: float, type: Kind) -> void:
		home = Vector2(x, y)
		pos = home
		last_y = y
		width = length
		kind = type

	func left() -> float:
		return pos.x - width * 0.5

	func right() -> float:
		return pos.x + width * 0.5

	func land() -> void:
		if kind == Kind.GLASS and timer <= 0.0:
			timer = GLASS_WARNING


class Pickup:
	var pos: Vector2
	var power: int
	var cooldown := 0.0

	func _init(point: Vector2, form: int) -> void:
		pos = point
		power = form

	func take() -> void:
		cooldown = PAD_RECHARGE


signal shattered(panel: Platform)

var platforms: Array[Platform] = []
var pickups: Array[Pickup] = []
var spawns: Array[Vector2] = []
var floor_panel: Platform
var lift: Platform
var map_seed: int
var route: Route
var _rng := RandomNumberGenerator.new()
var _lift_phase: float
var _lift_height: float
var _lift_speed: float


func _init(key: int, count: int) -> void:
	map_seed = key
	_rng.seed = key
	floor_panel = Platform.new(640, FLOOR_Y, WIDTH, Kind.ROOF)
	platforms.append(floor_panel)
	# Bound the rise and open gap independently. Each permanent roof can be
	# reached with a single running jump from the previous tier, without the lift.
	var y0 := _even(534, 560)
	var y1 := y0 - _even(118, 142)
	var y2 := _even(maxi(276, y1 - 142), y1 - 116)
	var w0 := _even(200, 248)
	var w1 := _even(188, 210)
	var w2 := _even(200, 244)
	route = _rng.randi_range(0, 2) as Route
	var outer := _even(236, 282)
	var inner := _even(482, 528)
	var x0 := (inner if route == Route.SWITCHBACK else maxi(w0 + 24, outer)) - (w0 >> 1)
	var x2 := (maxi(w2 + 24, outer) if route == Route.CANYON else _even(482, 528)) - (w2 >> 1)
	var x1 := (outer if route == Route.SWITCHBACK else inner) - (w1 >> 1)
	if route == Route.STAIRS:
		x1 = _even(x0 + 68, x2 - 62)
	_pair(x0, y0, w0)
	_pair(x1, y1, w1)
	_pair(x2, y2, w2)

	var bridge_y := maxi(268, y2 - _even(10, 36))
	var low_bridge := false
	match route:
		Route.STAIRS:
			_glass(334, 532, y0 - _even(0, 18))
			_glass(28, x2 - (w2 >> 1) - 40, y2 + _even(0, 16))
		Route.CANYON:
			_glass(328, 532, y2)
			bridge_y = y1 - _even(54, 98)
			low_bridge = count != 3
		Route.SWITCHBACK:
			# A timed vertical shortcut through the otherwise zigzagging climb.
			_pair(428, y1, _even(134, 204), Kind.GLASS)
			_glass(24, x0 - (w0 >> 1) - 40, y0 - _even(0, 26))
	var high_bridge := count == 3 or route == Route.STAIRS
	var lift_top := bridge_y + 86 if high_bridge else 274
	var lift_bottom := 596
	if high_bridge:
		# Draw even for the fixed FFA span to keep every later seeded choice stable.
		var span := _even(164, 190)
		platforms.append(Platform.new(640, bridge_y, 192 if count == 3 else span, Kind.ROOF))
	elif low_bridge:
		var crossing := _even(552, 586)
		platforms.append(Platform.new(640, crossing, _even(158, 198), Kind.ROOF))
		lift_bottom = crossing - 80
	_lift_height = (lift_bottom - lift_top) * 0.5
	_lift_phase = _rng.randf_range(0.0, TAU)
	# Keep a rising step below Drop's 5 px clearance at 60 Hz.
	_lift_speed = minf(_rng.randf_range(2.6, 3.15), 290.0 / _lift_height)
	lift = Platform.new(640, lift_bottom - _lift_height, _even(116, 164), Kind.LIFT)
	platforms.append(lift)
	advance(0.0)

	var deck := Powers.for_map(key)
	_spawn_pair(Vector2(x0 - 40, y0))
	if count == 4:
		_spawn_pair(Vector2(x2 - 40, y2))
	if count == 3:
		var flip := RandomNumberGenerator.new()
		flip.seed = key ^ 0x5bd1e995
		var approach := -80 if flip.randi() & 1 else 80
		spawns.append(Vector2(640 - approach, bridge_y))
		pickups.append(Pickup.new(Vector2(640, bridge_y), deck[0]))
	_pad_pair(Vector2(x0 + 40, y0), deck[0])
	_pad_pair(Vector2(x2 + 40, y2), deck[1])
	var bonus := Vector2(x1, y1) if _rng.randf() < 0.5 else Vector2(520, FLOOR_Y)
	_pad_pair(bonus, deck[2])


func advance(dt: float) -> void:
	_lift_phase += dt * _lift_speed
	lift.last_y = lift.pos.y
	lift.pos.y = lift.home.y + sin(_lift_phase) * _lift_height
	for p: Platform in platforms:
		if p.timer <= 0.0:
			continue
		p.timer -= dt
		if p.timer <= 0.0:
			p.solid = not p.solid
			if not p.solid:
				p.timer = 2.8
				shattered.emit(p)
	for pad: Pickup in pickups:
		if pad.cooldown > 0.0:
			pad.cooldown = maxf(0.0, pad.cooldown - dt)


func _even(low: int, high: int) -> int:
	return 2 * _rng.randi_range((low + 1) >> 1, high >> 1)


func _pair(x: int, y: int, width: int, kind := Kind.ROOF) -> void:
	platforms.append(Platform.new(x, y, width, kind))
	platforms.append(Platform.new(WIDTH - x, y, width, kind))


func _glass(low: int, high: int, y: int) -> void:
	var length := _even(92, mini(196, high - low))
	_pair(_even(low + (length >> 1), high - (length >> 1)), y, length, Kind.GLASS)


func _spawn_pair(point: Vector2) -> void:
	spawns.append(point)
	spawns.append(Vector2(WIDTH - point.x, point.y))


func _pad_pair(point: Vector2, form: int) -> void:
	pickups.append(Pickup.new(point, form))
	pickups.append(Pickup.new(Vector2(WIDTH - point.x, point.y), form))
