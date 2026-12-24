extends RefCounted

const Ground = preload("res://game/ground.gd")
const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")

# ROCK is never in platforms. It is what a fighter standing on the ground stands on.
enum Kind { ROOF, LIFT, GLASS, ROCK }
enum Route { STAIRS, CANYON, SWITCHBACK }

const WIDTH := 1280.0
const TOP := 88.0
const BOTTOM := 696.0
const HEIGHT := BOTTOM - TOP
const FLOOR_Y := 650.0
const WIDE_FACTOR := 2.0
const INNER_SPACING := 1.25
const PAD_INSET := 178
const UNDERSIDE := 22.0
const RAIL_HEIGHT := 86.0
const RAIL_REACH := 13.0
const RAIL_HALF_WIDTH := 8.0
const GLASS_WARNING := 0.68
const OPENING_CHARGE := 1.35
const PRIZE_PREVIEW := 1.5
const SPIKE_WARNING := 1.05
const SPIKE_OUT := 0.8
const SPIKE_PERIOD := 4.6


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
	var shift_x := 0.0
	var width: float
	var depth: float
	var kind: Kind
	var solid := true
	var timer := 0.0

	func _init(x: float, y: float, length: float, type: Kind) -> void:
		home = Vector2(x, y)
		pos = home
		last_y = y
		width = length
		depth = 14.0 if type == Kind.GLASS else 0.0 if type == Kind.ROCK else UNDERSIDE
		kind = type

	func left() -> float:
		return pos.x - width * 0.5

	func right() -> float:
		return pos.x + width * 0.5

	func surface(down: float) -> float:
		return pos.y if down > 0 else pos.y + depth

	func is_block() -> bool:
		return depth > UNDERSIDE

	func ride(point: Vector2) -> void:
		last_y = pos.y
		shift_x = point.x - pos.x
		pos = point

	func land() -> void:
		if kind == Kind.GLASS and timer <= 0.0:
			timer = GLASS_WARNING


class Cache:
	var pos: Vector2
	var cooldown := 0.0
	var visitors: Array[int] = []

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
var blocks: Array[Platform] = []
var rails: Array[Vector2] = []
var pickups: Array[Pickup] = []
var caches: Array[Cache] = []
var spawns: Array[Vector2] = []
var reserve_spawns: Array[Vector2] = []
var circuit: Array[Platform] = []
var floor_panel: Platform
var lift: Platform
var ferries: Array[Platform] = []
var pods: Array[Vector2] = []
var doors: Array[Vector2] = []
var spikes: Array[Vector2] = []
var spikes_in := SPIKE_PERIOD - SPIKE_OUT
var map_seed: int
var rules: Rules
var ground: Ground
var night := false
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
var _express_phase: float


func _init(key: int, count: int, options := Rules.new()) -> void:
	map_seed = key
	rules = options
	# Rolled apart from the terrain, so pinning the light never moves a ledge.
	_rng.seed = key ^ 0x5C1E7
	night = rules.light == Rules.Light.NIGHT or (rules.light == Rules.Light.MIX and _rng.randf() < 0.3)
	_rng.seed = key
	floor_panel = Platform.new(640, FLOOR_Y, 300, Kind.ROOF)
	platforms.append(floor_panel)
	# The two ends form a single walkable lane across the seam. The shafts
	# beneath both teams are always open, even with all the glass intact.
	if not rules.wide:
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
	var lower_roofs := _pair(x0, y0, w0)
	var supply := _pair(x1, y1, w1)
	var upper_roofs := _pair(x2, y2, w2)
	var post := x0 - (w0 >> 1) + 16
	rails = [Vector2(post, y0), Vector2(WIDTH - post, y0)]

	# Roll the retired outer panes without placing them: changing the seed
	# stream here would also reroll the starts, prize order and night service.
	match route:
		Route.STAIRS:
			_glass(x0 + (w0 >> 1) + 36, 536, y0 - _even(0, 18))
			_glass(16, x2 - (w2 >> 1) - 32, y2 + _even(0, 16), false)
		Route.CANYON:
			if count == 3:
				_glass(16, x2 - (w2 >> 1) - 32, y2)
			else:
				_glass(x2 + (w2 >> 1) + 26, 510, y2)
			_glass(26, x1 - (w1 >> 1) - 38, y1, false)
		Route.SWITCHBACK:
			_pair(408, y1, _even(134, 186), Kind.GLASS)
			_glass(24, x0 - (w0 >> 1) - 40, y0 - _even(0, 18), false)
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
	var bridge := floor_panel
	var scale := INNER_SPACING if rules.wide else 1.0
	if rules.wide:
		# Keep the race to the clock inside the original jump and dash ranges.
		# The former floor becomes a bridge between the two new climbs.
		width = WIDTH * WIDE_FACTOR
		height = HEIGHT * WIDE_FACTOR
		bottom = TOP + height
		floor_y = bottom - (BOTTOM - FLOOR_Y)
		view = Transform2D(0, Vector2.ONE / WIDE_FACTOR, 0, Vector2(0, TOP - TOP / WIDE_FACTOR))
		var offset := Vector2((width - WIDTH * scale) * 0.5, 332)
		for panel: Platform in platforms:
			panel.home = panel.home * Vector2(scale, 1) + offset
			panel.pos = panel.home
			panel.last_y = panel.home.y
			panel.width *= scale
		bridge.width = 468
		for i: int in rails.size():
			rails[i] = rails[i] * Vector2(scale, 1) + offset
		# Reserve the former crown's height and width rolls for the same reason.
		_even(116, 140)
		_even(160, 220)
	else:
		match route:
			Route.STAIRS:
				_block_pair(60, y1 - 76, 56, 154)
			Route.CANYON:
				_block_pair(60, y2 + 64, 56, y0 - y2 - 114)
			Route.SWITCHBACK:
				_block_pair(128, 262, 144, y1 - 298)
	caches = [Cache.new(supply[0].pos), Cache.new(supply[1].pos)]
	reserve_spawns = [bridge.pos, high.pos]

	var low_roof := lower_roofs[0]
	var top_roof := upper_roofs[0]
	if count == 3:
		# Put all three starts on the same radius around the opening prize.
		var reach := 160 if rules.wide else 120
		var low := bridge.pos + Vector2(reach if _rng.randi() & 1 else -reach, 0)
		var target := middle.pos + Pickup.CONTACT_OFFSET
		var rise := target.y - top_roof.pos.y
		var run := roundf(sqrt(low.distance_squared_to(target) - rise * rise))
		_spawn_pair(Vector2(target.x - run, top_roof.pos.y))
		spawns.append(low)
	else:
		_spawn_pair(low_roof.pos + Vector2((60 if x0 < 320 else -48) * scale, 0))
		if count == 4:
			_spawn_pair(top_roof.pos + Vector2((60 if x2 < 320 else -48) * scale, 0))
	# Race between the inner ends of opposite permanent roofs. Only the
	# shield starts in the middle; the grid draws the route back in.
	var lower_first := _rng.randi() & 1
	var upper := Vector2(top_roof.right() - 36 * scale, top_roof.pos.y)
	var lower := Vector2(low_roof.right() - 36 * scale, low_roof.pos.y)
	if _rng.randi() & 1:
		upper.x = width - upper.x
	else:
		lower.x = width - lower.x
	var stops: Array[Vector2] = [middle.pos, upper, lower]
	var shelter: Array[Vector2] = [middle.pos, high.pos, bridge.pos]
	if lower_first:
		stops = [middle.pos, lower, upper]
		shelter = [middle.pos, bridge.pos, high.pos]
	if rules.shield or rules.forms or rules.worlds:
		pickups.append(Pickup.new(stops, shelter, key, rules))
	_services(scale, x1 < 230)
	# Start on the neutral bridge, then visit both flanks in mirrored order.
	var first := (key >> 2) & 1
	var near := lower_roofs if key & 1 else upper_roofs
	var far := upper_roofs if key & 1 else lower_roofs
	if rules.wide:
		far = _outer_blocks(low_roof.pos.y, supply[0].pos.y, top_roof.pos.y, high.pos.y)
	circuit = [high, near[first], far[first], floor_panel, far[1 - first], near[1 - first]]
	ground = Ground.new(Vector2(0, TOP), roundi(width / Ground.CELL), roundi(height / Ground.CELL))
	advance(0.0)


func _outer_blocks(low_y: float, mid_y: float, high_y: float, center_y: float) -> Array[Platform]:
	# Service switches must never reroll a permanent landing.
	_rng.seed = map_seed ^ 0xB10C
	floor_panel = Platform.new(width * 0.5, floor_y, 500, Kind.ROOF)
	platforms.append(floor_panel)
	_pair(224, floor_y, 448)
	_pair(_even(816, 868), floor_y - _even(100, 110), _even(288, 332))
	var step_x := _even(450, 468)
	var step_y := floor_y - _even(142, 152)
	if route == Route.SWITCHBACK:
		step_y = mini(step_y, high_y + 488)
	_pair(step_x + (60 if route == Route.STAIRS else 0), step_y, 328)

	# Straddle the launch lane. The crown overhangs it, but only glass
	# catches a straight drop from its outer lip to the pad below.
	var lip := _even(184, 186)
	var tiers: Array[float] = [low_y, mid_y, high_y]
	var ledge_tier := 0
	if route == Route.CANYON:
		ledge_tier = 2
	elif route == Route.SWITCHBACK:
		ledge_tier = 1
	var length := _even(126, 140)
	var ledge := _pair(lip - length * 0.5, tiers[ledge_tier], length)
	rails.append(Vector2(ledge[0].right() - 10, tiers[ledge_tier]))
	rails.append(Vector2(ledge[1].left() + 10, tiers[ledge_tier]))
	var run := 458 if route == Route.SWITCHBACK else 346 if route == Route.CANYON else 320
	var crossover := _even(530, 542) + (96 if route == Route.STAIRS else 0)
	if route == Route.STAIRS and spawns.size() == 3:
		# Only extend the inner edge for the more central three-way starts.
		crossover += 32
		run += 64
	var transfer := _pair(crossover, high_y - 106, run)
	if rules.glass:
		# Start level with the post cap so Low Gravity can't carry a runner
		# over it. The post sits near the lip for the faster High Gravity fall.
		var glass_y := tiers[ledge_tier] - RAIL_HEIGHT
		_pair(PAD_INSET * INNER_SPACING, glass_y, 100, Kind.GLASS)
	# Service shafts divide the launch lane from the caches. Leave the entire
	# pad trajectory clear and a cross-under above the lower stairs.
	match route:
		Route.STAIRS:
			_block_pair(492, minf(low_y - 10, high_y + 244), 156, 142)
			_pair(326, step_y - 106, 104)
			_pair(360, high_y, 140)
			_pair(1044, high_y - 220, 218)
		Route.CANYON:
			_block_pair(470, 870, 112, 162)
			_pair(350, mid_y - 18, 130)
			# Clear a full jump from either roof and keep the tops one double jump away.
			_block_pair(1110, minf(high_y, center_y) - 264, 142, 72)
		Route.SWITCHBACK:
			_block_pair(454, minf(low_y - 6, high_y + 244), 76, 146)
			_pair(352, high_y, 124)
			_block_pair(1072, high_y - 250, 118, 180)
			_pair(474, high_y - 218, 184)
	_pair(_even(302, 314), maxf(high_y - 364, _even(256, 282)), _even(268, 294))
	return transfer


func _block_pair(x: int, y: float, length: int, depth: float) -> void:
	for panel: Platform in _pair(x, y, length):
		panel.depth = depth
		blocks.append(panel)


func _services(scale: float, inward: bool) -> void:
	# Add optional routes only after laying out the permanent roofs and starts.
	var schedule := _rng.randi_range(0, 3)
	var single := int(rules.pods) + int(rules.doors) + int(rules.spikes) == 1
	for i: int in 2:
		var direction := 1 if i == 0 else -1
		var edge := width * i
		if rules.pods and (schedule != 0 or single):
			pods.append(Vector2(edge + PAD_INSET * scale * direction, floor_y))
		if rules.doors and (schedule != 1 or single):
			doors.append(caches[i].pos + Vector2((74 if inward else -74) * scale * direction, 0))
		if rules.spikes and (schedule != 2 or single):
			spikes.append(Vector2(edge + 67 * scale * direction, floor_y))
	if not rules.glass:
		for i: int in range(platforms.size() - 1, -1, -1):
			if platforms[i].kind == Kind.GLASS:
				platforms.remove_at(i)
	if not rules.lifts:
		platforms.erase(lift)
		lift = null
	elif schedule != 2:
		_express_phase = _rng.randf_range(0, TAU)
		for i: int in [-1, 1]:
			var p := Platform.new(width * 0.5 + i * 346 * width / WIDTH, TOP + 100, 132 * scale, Kind.LIFT)
			platforms.append(p)
			ferries.append(p)


func pull_in() -> void:
	spikes.clear()
	for prize: Pickup in pickups:
		prize.pull_in()
	for i: int in caches.size():
		caches[i].pos = floor_panel.pos + Vector2((2 * i - 1) * 120, 0)
		caches[i].visitors.clear()


func special() -> Pickup:
	return pickups[0] if world == Rules.World.NORMAL and not pickups.is_empty() else null


func face(point: Vector2, direction: float = down) -> Vector2:
	return point + Vector2(0, UNDERSIDE) if direction < 0 else point


class ShotHit:
	var fraction := INF
	var normal_y := 0.0
	var carry_y := 0.0

	# Intersect the two intervals during which the core overlaps each axis.
	func sweep(offset: Vector2, half: Vector2, travel: Vector2, lift_y := 0.0) -> void:
		var bounds := half + travel.abs() * 0.5
		if absf(offset.x) > bounds.x or absf(offset.y) > bounds.y:
			return
		var center := offset + travel * 0.5
		var enter := -INF
		var leave := INF
		var face_y := 0.0
		for axis: int in 2:
			if travel[axis] == 0:
				if absf(center[axis]) >= half[axis]:
					return
				continue
			var side := signf(travel[axis])
			var near := (center[axis] - half[axis] * side) / travel[axis]
			if near > enter:
				enter = near
				face_y = -side if axis == 1 else 0.0
			leave = minf(leave, (center[axis] + half[axis] * side) / travel[axis])
		if enter > leave or leave <= 0 or enter > 1 or maxf(enter, 0) >= fraction:
			return
		fraction = maxf(0, enter)
		normal_y = face_y if enter >= 0 else 0.0
		carry_y = lift_y * (1.0 - fraction)


# Use the image nearest the sweep midpoint, including across a corner seam.
func shot_cover(start: Vector2, travel: Vector2, radius := 0.0, moving := false, fixed_only := false) -> ShotHit:
	var best := _panel_cover(start, travel, radius, moving, fixed_only)
	_sweep_posts(best, start, travel, radius, down)
	return best


func forecast_clear(start: Vector2, travel: Vector2, radius: float, before_flip: Vector2) -> bool:
	var hit := _panel_cover(start, travel, radius, false, true)
	if before_flip:
		_sweep_posts(hit, start, before_flip, radius, down)
	if before_flip != travel:
		_sweep_posts(hit, start + before_flip, travel - before_flip, radius, 1.0)
	return hit.fraction > 1


func _panel_cover(start: Vector2, travel: Vector2, radius: float, moving: bool, fixed_only: bool) -> ShotHit:
	var best := ShotHit.new()
	var middle := start + travel * 0.5
	for panel: Platform in platforms:
		if not panel.solid or panel.kind == Kind.GLASS or (fixed_only and panel.kind == Kind.LIFT):
			continue
		var shift := Vector2.ZERO
		if moving and panel.kind == Kind.LIFT:
			shift = Vector2(panel.shift_x, panel.pos.y - panel.last_y)
		var center := panel.pos + Vector2(0, panel.depth * 0.5) - shift * 0.5
		var half := Vector2(panel.width, panel.depth) * 0.5 + Vector2.ONE * radius
		best.sweep(delta(middle, center), half, travel - shift, shift.y)
	var rock := ground.sweep(start, travel, Vector2.ONE * radius)
	if rock.x < best.fraction:
		best.fraction = rock.x
		best.normal_y = rock.z
		best.carry_y = 0.0
	return best


func _sweep_posts(best: ShotHit, start: Vector2, travel: Vector2, radius: float, direction: float) -> void:
	var middle := start + travel * 0.5
	var post_half := Vector2(RAIL_HALF_WIDTH, RAIL_HEIGHT * 0.5) + Vector2.ONE * radius
	for post: Vector2 in rails:
		var center := face(post, direction) - Vector2(0, direction * RAIL_HEIGHT * 0.5)
		best.sweep(delta(middle, center), post_half, travel)


func station_at(feet: Vector2, stations: Array[Vector2]) -> int:
	for i: int in stations.size():
		var offset := feet - face(stations[i])
		if absf(offset.x) <= 28 and absf(offset.y) < 1:
			return i
	return -1


func set_world(effect: Rules.World) -> void:
	if world == Rules.World.FLIP or effect == Rules.World.FLIP:
		spikes_in = maxf(spikes_in, SPIKE_WARNING + 0.1)
	world = effect
	world_left = rules.duration if effect else 0.0


func advance(dt: float) -> void:
	if spikes:
		spikes_in -= dt
		if spikes_in <= -SPIKE_OUT:
			spikes_in += SPIKE_PERIOD
	if lift:
		_lift_phase += dt * _lift_speed
		lift.ride(lift.home + Vector2(0, sin(_lift_phase) * _lift_height))
		_express_phase += dt * 1.19
		for p: Platform in ferries:
			var across := signf(p.home.x - width * 0.5) * width * 0.146
			p.ride(p.home + Vector2(sin(_express_phase) * across, cos(_express_phase) * 16))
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
			set_world(Rules.World.NORMAL)
		return
	for pad: Pickup in pickups:
		pad.cooldown = maxf(0.0, pad.cooldown - dt)


func _even(low: int, high: int) -> int:
	return 2 * _rng.randi_range((low + 1) >> 1, high >> 1)


func _pair(x: float, y: float, length: int, kind := Kind.ROOF) -> Array[Platform]:
	var left := Platform.new(x, y, length, kind)
	var right := Platform.new(width - x, y, length, kind)
	platforms.append(left)
	platforms.append(right)
	return [left, right]


func _glass(low: int, high: int, y: int, place := true) -> void:
	var length := _even(92, mini(196, high - low))
	var x := _even(low + (length >> 1), high - (length >> 1))
	if place:
		_pair(x, y, length, Kind.GLASS)


func _spawn_pair(point: Vector2) -> void:
	spawns.append(point)
	spawns.append(Vector2(width - point.x, point.y))
