extends RefCounted

const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")

enum Kind { ROOF, LIFT, GLASS }
enum Route { STAIRS, CANYON, SWITCHBACK }

const WIDTH := 1280.0
const TOP := 88.0
const BOTTOM := 696.0
const HEIGHT := BOTTOM - TOP
const FLOOR_Y := 650.0
const WIDE_FACTOR := 1.25
const UNDERSIDE := 22.0
const RAIL_HEIGHT := 86.0
const RAIL_REACH := 13.0
const GLASS_WARNING := 0.68
const OPENING_CHARGE := 1.35
const PRIZE_PREVIEW := 1.5


var width := WIDTH
var height := HEIGHT
var bottom := BOTTOM
var floor_y := FLOOR_Y
var view := Transform2D.IDENTITY


func wrap_point(point: Vector2) -> Vector2:
	return Vector2(wrapf(point.x, 0, width), wrapf(point.y, TOP, bottom))


func delta(start: Vector2, end: Vector2) -> Vector2:
	# Use the adjacent image, never the long chord through the arena.
	var d := end - start
	if absf(d.x) > width * 0.5:
		d.x -= signf(d.x) * width
	if absf(d.y) > height * 0.5:
		d.y -= signf(d.y) * height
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

	func surface(down: float) -> float:
		return pos.y if down > 0 else pos.y + (14.0 if kind == Kind.GLASS else UNDERSIDE)

	func land() -> void:
		if kind == Kind.GLASS and timer <= 0.0:
			timer = GLASS_WARNING


class Cache:
	var pos: Vector2
	var cooldown := 0.0
	var last_user := -1

	func _init(point: Vector2) -> void:
		pos = point


class Pickup:
	const CONTACT_OFFSET := Vector2(0, -8)

	var pos: Vector2
	var power := 0
	var world := Rules.World.NORMAL
	var cooldown := OPENING_CHARGE
	var charge_time := OPENING_CHARGE
	var shield := false
	var _stops: Array[Vector2]
	var _shelter: Array[Vector2]
	var _deck: Array[int] = []
	var _effects: Array[int] = []
	var _next := 0
	var _suit := 0
	var _effect := 0
	var _stock: bool
	var _delay: float

	func _init(stops: Array[Vector2], shelter: Array[Vector2], key: int, rules: Rules) -> void:
		_stops = stops
		_shelter = shelter
		_stock = rules.shield
		_delay = rules.special_delay
		pos = stops[0]
		# Keep the world coin, effect and suit independent of each other and
		# of terrain generation. Seed % 4 would always skip the same two suits.
		var items := RandomNumberGenerator.new()
		items.seed = key ^ 0x71BC3
		var coin := items.randf()
		var lead := rules.first == Rules.First.WORLD or (rules.first == Rules.First.MIX and coin < 0.25)
		for id: int in range(1, Rules.WORLD_NAMES.size()):
			if rules.worlds & (1 << (id - 1)):
				_effects.append(id)
		if not _effects.is_empty():
			_effect = items.randi_range(0, _effects.size() - 1)
		if rules.forms:
			items.seed = key ^ 0xE53A6
			var enabled: Array[int] = []
			for id: int in Powers.FAMILIES:
				if rules.forms & (1 << id):
					enabled.append(id)
			var remaining: Array[int] = []
			for card: int in Powers.for_map(key):
				if remaining.is_empty():
					remaining = enabled.duplicate()
				var hero := Powers.family(card) - 1
				var chosen := hero if hero in remaining else remaining[items.randi_range(0, remaining.size() - 1)]
				remaining.erase(chosen)
				_deck.append(card - hero + chosen)
		_deal(lead)

	func _deal(prefer_world: bool) -> void:
		world = Rules.World.NORMAL
		shield = false
		power = 0
		if not _effects.is_empty() and (prefer_world or (_deck.is_empty() and not _stock)):
			world = _effects[_effect] as Rules.World
			_effect = (_effect + 1) % _effects.size()
		else:
			shield = _stock
			_stock = false
			if not _deck.is_empty():
				power = _deck[_suit]
				_suit = (_suit + 1) % _deck.size()

	func pull_in() -> void:
		_stops = _shelter
		pos = _stops[_next]

	func take() -> bool:
		if _effects.is_empty() and _deck.is_empty() and not _stock:
			return false
		_next = (_next + 1) % _stops.size()
		pos = _stops[_next]
		_deal(world == Rules.World.NORMAL)
		charge_time = _delay
		cooldown = _delay
		return true


signal shattered(panel: Platform)

var platforms: Array[Platform] = []
var rails: Array[Vector2] = []
var pickups: Array[Pickup] = []
var caches: Array[Cache] = []
var spawns: Array[Vector2] = []
var floor_panel: Platform
var lift: Platform
var map_seed: int
var rules: Rules
var world := Rules.World.NORMAL
var world_left := 0.0
var down: float:
	get: return -1.0 if world == Rules.World.FLIP else 1.0
var gravity: float:
	get: return 0.60 if world == Rules.World.FLOAT else 1.38 if world == Rules.World.HEAVY else 1.0
var route: Route
var _rng := RandomNumberGenerator.new()
var _lift_phase: float
var _lift_height: float
var _lift_speed: float


func _init(key: int, count: int, options := Rules.new()) -> void:
	map_seed = key
	rules = options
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
	var scale := WIDE_FACTOR if rules.wide else 1.0
	var rise_by := HEIGHT * (scale - 1.0)
	if rules.wide:
		# Spread the lanes horizontally, but spend the extra height on a
		# new route rather than making existing jumps too high to clear.
		width *= scale
		height += rise_by
		bottom += rise_by
		floor_y += rise_by
		view = Transform2D(0, Vector2.ONE / scale, 0, Vector2(0, TOP - TOP / scale))
		for panel: Platform in platforms:
			panel.home = Vector2(panel.home.x * scale, panel.home.y + rise_by)
			panel.pos = panel.home
			panel.last_y = panel.home.y
			panel.width *= scale
		# Keep even the farthest staggered low roof in single-jump reach.
		floor_panel.width = 468
		for i: int in rails.size():
			rails[i] = Vector2(rails[i].x * scale, rails[i].y + rise_by)
		var crown := roundi((x2 - 94 if x2 > 320 else x2 + 94) * scale)
		_pair(crown, y2 + rise_by - _even(116, 140), _even(160, 220))
	advance(0.0)
	caches = [Cache.new(Vector2(x1 * scale, y1 + rise_by)), Cache.new(Vector2(width - x1 * scale, y1 + rise_by))]

	if count == 3:
		# Put all three starts on the same radius around the opening prize.
		var reach := 160 if rules.wide else 120
		var low := floor_panel.pos + Vector2(reach if _rng.randi() & 1 else -reach, 0)
		var target := middle.pos + Pickup.CONTACT_OFFSET
		var rise := target.y - (y2 + rise_by)
		var run := roundf(sqrt(low.distance_squared_to(target) - rise * rise))
		_spawn_pair(Vector2(target.x - run, y2 + rise_by))
		spawns.append(low)
	else:
		_spawn_pair(Vector2((x0 + (60 if x0 < 320 else -48)) * scale, y0 + rise_by))
		if count == 4:
			_spawn_pair(Vector2((x2 + (60 if x2 < 320 else -48)) * scale, y2 + rise_by))
	# Race between the inner ends of opposite permanent roofs. Only the
	# shield starts in the middle; the grid draws the route back in.
	var lower_first := _rng.randi() & 1
	var upper := Vector2((x2 + (w2 >> 1) - 36) * scale, y2 + rise_by)
	var lower := Vector2((x0 + (w0 >> 1) - 36) * scale, y0 + rise_by)
	if _rng.randi() & 1:
		upper.x = width - upper.x
	else:
		lower.x = width - lower.x
	var stops: Array[Vector2] = [middle.pos, upper, lower]
	var shelter: Array[Vector2] = [middle.pos, high.pos, floor_panel.pos]
	if lower_first:
		stops = [middle.pos, lower, upper]
		shelter = [middle.pos, floor_panel.pos, high.pos]
	if rules.shield or rules.forms or rules.worlds:
		pickups.append(Pickup.new(stops, shelter, key, rules))


func pull_in() -> void:
	for prize: Pickup in pickups:
		prize.pull_in()
	for i: int in caches.size():
		caches[i].pos = floor_panel.pos + Vector2((2 * i - 1) * 120, 0)
		caches[i].last_user = -1


func special() -> Pickup:
	return pickups[0] if world == Rules.World.NORMAL and not pickups.is_empty() else null


func face(point: Vector2) -> Vector2:
	return point + Vector2(0, UNDERSIDE) if down < 0 else point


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
	for crate: Cache in caches:
		crate.cooldown = maxf(0.0, crate.cooldown - dt)
	if world != Rules.World.NORMAL:
		world_left = maxf(0.0, world_left - dt)
		if world_left <= 0.00001:
			world = Rules.World.NORMAL
		return
	for pad: Pickup in pickups:
		pad.cooldown = maxf(0.0, pad.cooldown - dt)


func _even(low: int, high: int) -> int:
	return 2 * _rng.randi_range((low + 1) >> 1, high >> 1)


func _pair(x: int, y: float, length: int, kind := Kind.ROOF) -> void:
	platforms.append(Platform.new(x, y, length, kind))
	platforms.append(Platform.new(width - x, y, length, kind))


func _glass(low: int, high: int, y: int) -> void:
	var length := _even(92, mini(196, high - low))
	_pair(_even(low + (length >> 1), high - (length >> 1)), y, length, Kind.GLASS)


func _spawn_pair(point: Vector2) -> void:
	spawns.append(point)
	spawns.append(Vector2(width - point.x, point.y))
