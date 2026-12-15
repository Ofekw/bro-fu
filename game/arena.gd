extends RefCounted

const Powers = preload("res://game/powers.gd")

enum Kind { ROOF, LIFT, GLASS }
enum Route { STAIRS, CANYON, SWITCHBACK }

const WIDTH := 1280.0
const TOP := 88.0
const BOTTOM := 696.0
const HEIGHT := BOTTOM - TOP
const FLOOR_Y := 650.0
const RAIL_HEIGHT := 86.0
const RAIL_REACH := 13.0
const GLASS_WARNING := 0.68
const PAD_RECHARGE := 5.0
const OPENING_CHARGE := 1.35
const DRY_CHARGE := 0.85
const PRIZE_PREVIEW := 1.5


static func wrap_point(point: Vector2) -> Vector2:
	return Vector2(wrapf(point.x, 0, WIDTH), wrapf(point.y, TOP, BOTTOM))


static func delta(start: Vector2, end: Vector2) -> Vector2:
	# Use the adjacent image, never the long chord through the arena.
	var d := end - start
	if absf(d.x) > WIDTH * 0.5:
		d.x -= signf(d.x) * WIDTH
	if absf(d.y) > HEIGHT * 0.5:
		d.y -= signf(d.y) * HEIGHT
	return d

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
	# Contact is measured at the fighter's feet: the prize is eight pixels
	# higher above the roof than a standing fighter's center.
	const CONTACT_OFFSET := Vector2(0, -8)

	var pos: Vector2
	var power: int
	var cooldown := OPENING_CHARGE
	var shield := true
	var _stops: Array[Vector2]
	var _shelter: Array[Vector2]
	var _deck: Array[int]
	var _next := 0

	func _init(stops: Array[Vector2], shelter: Array[Vector2], deck: Array[int]) -> void:
		_stops = stops
		_shelter = shelter
		_deck = deck
		pos = stops[0]
		power = deck[0]

	func pull_in() -> void:
		_stops = _shelter
		pos = _stops[_next]

	func take() -> void:
		shield = false
		_next = (_next + 1) % _stops.size()
		pos = _stops[_next]
		power = _deck[_next]
		cooldown = PAD_RECHARGE


signal shattered(panel: Platform)

var platforms: Array[Platform] = []
var rails: Array[Vector2] = []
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
	floor_panel = Platform.new(640, FLOOR_Y, 300, Kind.ROOF)
	platforms.append(floor_panel)
	# The two ends form a single walkable lane across the seam. The shafts
	# beneath both teams are always open, even with all the glass intact.
	_pair(108, FLOOR_Y, 216)
	var y0 := _even(534, 560)
	var y1 := y0 - _even(118, 142)
	var y2 := _even(maxi(276, y1 - 142), y1 - 116)
	var w0 := _even(200, 248)
	var w1 := _even(188, 210)
	var w2 := _even(200, 244)
	route = _rng.randi_range(0, 2) as Route
	var outer := _even(226, 260)
	var inner := _even(366, 392)
	var x0 := inner if route == Route.SWITCHBACK else outer
	var x2 := outer if route == Route.CANYON and count != 3 else inner
	var x1 := _even(122, 162) if route == Route.SWITCHBACK else inner
	if route == Route.STAIRS:
		x1 = _even(x0 + 44, x2 - 44)
	_pair(x0, y0, w0)
	_pair(x1, y1, w1)
	_pair(x2, y2, w2)
	var post := x0 - (w0 >> 1) + 16
	rails = [Vector2(post, y0), Vector2(WIDTH - post, y0)]

	match route:
		Route.STAIRS:
			_glass(x0 + (w0 >> 1) + 36, 536, y0 - _even(0, 18))
			_glass(16, x2 - (w2 >> 1) - 32, y2 + _even(0, 16))
		Route.CANYON:
			if count == 3:
				_glass(16, x2 - (w2 >> 1) - 32, y2)
			else:
				_glass(x2 + (w2 >> 1) + 26, 510, y2)
			_glass(26, x1 - (w1 >> 1) - 38, y1)
		Route.SWITCHBACK:
			_pair(408, y1, _even(134, 186), Kind.GLASS)
			_glass(24, x0 - (w0 >> 1) - 40, y0 - _even(0, 18))
	var middle := Platform.new(640, y1, _even(206, 238), Kind.ROOF)
	var high_y := y1 - _even(120, 142)
	if count == 3:
		# A low center roof would catch a runner on the way to the prize.
		high_y = mini(high_y, y2)
	var high := Platform.new(640, high_y, _even(164, 188), Kind.ROOF)
	platforms.append(middle)
	platforms.append(high)
	var lift_top := y1 + 64
	var lift_bottom := 594
	_lift_height = (lift_bottom - lift_top) * 0.5
	_lift_phase = _rng.randf_range(0.0, TAU)
	# Keep a rising step below Drop's 5 px clearance at 60 Hz.
	_lift_speed = minf(_rng.randf_range(3.1, 4.8), 290.0 / _lift_height)
	lift = Platform.new(640, lift_bottom - _lift_height, _even(116, 164), Kind.LIFT)
	platforms.append(lift)
	advance(0.0)

	if count == 3:
		# Put all three starts on the same radius around the opening prize.
		var low := floor_panel.pos + Vector2(120 if _rng.randi() & 1 else -120, 0)
		var target := middle.pos + Pickup.CONTACT_OFFSET
		var rise := target.y - y2
		var run := roundf(sqrt(low.distance_squared_to(target) - rise * rise))
		_spawn_pair(Vector2(target.x - run, y2))
		spawns.append(low)
	else:
		_spawn_pair(Vector2(x0 + (60 if x0 < 320 else -48), y0))
		if count == 4:
			_spawn_pair(Vector2(x2 + (60 if x2 < 320 else -48), y2))
	# Race between the inner ends of opposite permanent roofs. Only the
	# shield starts in the middle; the grid draws the route back in.
	var lower_first := _rng.randi() & 1
	var upper := Vector2(x2 + (w2 >> 1) - 36, y2)
	var lower := Vector2(x0 + (w0 >> 1) - 36, y0)
	if _rng.randi() & 1:
		upper.x = WIDTH - upper.x
	else:
		lower.x = WIDTH - lower.x
	var stops: Array[Vector2] = [middle.pos, upper, lower]
	var shelter: Array[Vector2] = [middle.pos, high.pos, floor_panel.pos]
	if lower_first:
		stops = [middle.pos, lower, upper]
		shelter = [middle.pos, floor_panel.pos, high.pos]
	pickups.append(Pickup.new(stops, shelter, Powers.for_map(key)))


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


func _pair(x: int, y: float, width: int, kind := Kind.ROOF) -> void:
	platforms.append(Platform.new(x, y, width, kind))
	platforms.append(Platform.new(WIDTH - x, y, width, kind))


func _glass(low: int, high: int, y: int) -> void:
	var length := _even(92, mini(196, high - low))
	_pair(_even(low + (length >> 1), high - (length >> 1)), y, length, Kind.GLASS)


func _spawn_pair(point: Vector2) -> void:
	spawns.append(point)
	spawns.append(Vector2(WIDTH - point.x, point.y))
