extends RefCounted

const Canyon = preload("res://game/canyon.gd")
const Ground = preload("res://game/ground.gd")
const Paths = preload("res://game/paths.gd")
const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")
const Survey = preload("res://game/survey.gd")

# ROCK is never in platforms. It is what a fighter standing on the ground stands on.
enum Kind { ROOF, LIFT, GLASS, ROCK }
enum Route { STAIRS, CANYON, SWITCHBACK }

const SCREEN := Vector2(1280, 720)
## Arena sizes in ground cells.
const COMPACT := Vector2i(96, 54)
const WIDE := Vector2i(144, 80)
# The 2D backdrop and signs are still laid out on this.
const WIDTH := 1280.0
const TOP := 88.0
const BOTTOM := 696.0
const HEIGHT := BOTTOM - TOP
const WIDE_FACTOR := 2.0
const UNDERSIDE := 22.0
## Crates and prizes take up a square this big.
const CRATE := 24.0
const GLASS_WARNING := 0.68
const OPENING_CHARGE := 1.35
const PRIZE_PREVIEW := 1.5
const SPIKE_WARNING := 1.05
const SPIKE_OUT := 0.8
const SPIKE_PERIOD := 4.6

## How much of the top of the screen the HUD keeps to itself. In 3D it lies over the map instead.
static var strip := 0.0

var width := WIDTH
var height := HEIGHT
var bottom := BOTTOM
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


## Where a point shows on the screen, using the copy nearest the middle of the view.
func on_screen(point: Vector2) -> Vector2:
	var middle := (view.affine_inverse() * (SCREEN * 0.5)).x
	return view * Vector2(middle + wrapf(point.x - middle, -width * 0.5, width * 0.5), point.y)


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

	func ride(point: Vector2) -> void:
		last_y = pos.y
		shift_x = point.x - pos.x
		pos = point

	func land() -> void:
		if kind == Kind.GLASS and timer <= 0.0:
			timer = GLASS_WARNING


## Something that stands on the map, and falls when the rock under it goes.
class Drop:
	var pos: Vector2
	var air := 0.0


class Cache:
	extends Drop

	var cooldown := 0.0
	var visitors: Array[int] = []

	func _init(point: Vector2) -> void:
		pos = point


class Pickup:
	extends Drop

	const CONTACT_OFFSET := Vector2(0, -8)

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
		air = 0

	## A prize the closing edges reach moves to the middle. The stops run outwards from there.
	func close_in(middle: float, safe: float) -> void:
		while _stops.size() > 1 and absf(_stops[-1].x - middle) > safe:
			_stops.pop_back()
		if _next >= _stops.size():
			_next = 0
			pos = _stops[0]
			air = 0

	func take() -> bool:
		if _effects.is_empty() and _deck.is_empty() and not _stock:
			return false
		_next = (_next + 1) % _stops.size()
		pos = _stops[_next]
		air = 0
		_deal(world == Rules.World.NORMAL)
		charge_time = _delay
		cooldown = _delay
		return true


signal shattered(panel: Platform)

var platforms: Array[Platform] = []
var pickups: Array[Pickup] = []
var caches: Array[Cache] = []
var spawns: Array[Vector2] = []
var reserve_spawns: Array[Vector2] = []
## The six places an objective moves between. On rock, a stand-in as wide as the level ground.
var circuit: Array[Platform] = []
var lift: Platform
## How far the lift goes either way from its middle.
var lift_reach := 0.0
var pods: Array[Vector2] = []
## How each pad throws, sideways then up, and where that comes down after how many seconds.
var throws: Array[Vector2] = []
var landings: Array[Vector3] = []
var doors: Array[Vector2] = []
var spikes: Array[Vector2] = []
var spikes_in := SPIKE_PERIOD - SPIKE_OUT
var map_seed: int
var rules: Rules
var ground: Ground
var shape: Canyon.Shape
## The last safe place once the lights start going out.
var heart: Vector2
## The ground row each colour band starts on, and which band is the tough one.
var strata: PackedInt32Array
var hard := 0
var night := false
var world := Rules.World.NORMAL
var world_left := 0.0
var down: float:
	get: return -1.0 if world == Rules.World.FLIP else 1.0
var gravity: float:
	get: return 0.60 if world == Rules.World.FLOAT else 1.38 if world == Rules.World.HEAVY else 1.0
var route: Route
var _rng := RandomNumberGenerator.new()
var _paths: Paths
var _crate_shelter: Array[Vector2] = []
var _lift_phase: float
var _lift_speed: float


func _init(key: int, count: int, options := Rules.new()) -> void:
	map_seed = key
	rules = options
	# Rolled apart from the terrain, so pinning the light never moves a ledge.
	_rng.seed = key ^ 0x5C1E7
	night = rules.light == Rules.Light.NIGHT or (rules.light == Rules.Light.MIX and _rng.randf() < 0.3)
	_rng.seed = key
	var size := WIDE if rules.wide else COMPACT
	width = size.x * Ground.CELL
	height = size.y * Ground.CELL
	bottom = TOP + height
	var zoom := minf(SCREEN.x / width, (SCREEN.y - strip) / height)
	var spare := Vector2(SCREEN.x, SCREEN.y - strip) - Vector2(width, height) * zoom
	view = Transform2D(0, Vector2.ONE * zoom, 0, spare * 0.5 + Vector2(0, strip - TOP * zoom))

	var survey: Survey = Survey.chart(key, shape_for(key), Vector2(0, TOP), size, count)
	ground = survey.ground
	shape = survey.shape
	strata = survey.strata
	hard = survey.hard
	route = shape % Route.size() as Route
	for slab: Survey.Slab in survey.slabs:
		platforms.append(Platform.new(slab.pos.x, slab.pos.y, slab.width, Kind.ROOF))
	for flat: Survey.Flat in survey.tour:
		circuit.append(_slab_under(flat.pos) if flat.row < 0 else Platform.new(flat.pos.x, flat.pos.y, flat.wide * Ground.CELL, Kind.ROCK))
	spawns = survey.starts
	reserve_spawns = survey.reserves
	caches = [Cache.new(survey.crates[0]), Cache.new(survey.crates[1])]
	heart = survey.shelter[0]
	_crate_shelter = survey.shelter.slice(3)
	if rules.shield or rules.forms or rules.worlds:
		pickups.append(Pickup.new(survey.prizes, survey.shelter.slice(0, 3), key, rules))
	_furnish(survey)
	advance(0.0)


## The kind of canyon a map seed grows. A rare seed that can't fit everything on it moves on to
## the next kind.
static func shape_for(key: int) -> Canyon.Shape:
	var dice := RandomNumberGenerator.new()
	dice.seed = key ^ 0x9A11
	return dice.randi_range(0, Canyon.SHAPES - 1) as Canyon.Shape


# One or two big moving parts, from the kinds the house rules allow.
func _furnish(survey: Survey) -> void:
	var kinds: Array[Survey.Piece] = []
	for kind: Survey.Piece in Survey.Piece.values():
		if [rules.lifts, rules.glass, rules.pods, rules.doors, rules.spikes][kind]:
			kinds.append(kind)
	survey.furnish(kinds, 2 if rules.wide else 1)
	if survey.lift:
		lift = Platform.new(survey.lift.x, survey.lift.y, Survey.LIFT_WIDTH, Kind.LIFT)
		platforms.append(lift)
		lift_reach = survey.lift.z
		_lift_phase = _rng.randf_range(0.0, TAU)
		# Keep a rising step below Drop's 5 px clearance at 60 Hz.
		_lift_speed = minf(_rng.randf_range(3.1, 4.8), 290.0 / lift_reach)
	if survey.bridge:
		platforms.append(Platform.new(survey.bridge.pos.x, survey.bridge.pos.y, survey.bridge.width, Kind.GLASS))
	pods = survey.pads
	throws = survey.throws
	landings = survey.landings
	doors = survey.doors
	spikes = survey.spikes


## Blast a hole in the rock and return how many cells went.
func dig(centre: Vector2, radius: float) -> int:
	var gone := ground.dig(centre, radius)
	if gone and _paths:
		var from := ground.cell_at(centre - Vector2.ONE * radius)
		_paths.update(Rect2i(from, ground.cell_at(centre + Vector2.ONE * radius) - from + Vector2i.ONE))
	return gone


## The ways around the map under the gravity it has now. Built when somebody first asks.
func paths() -> Paths:
	if not _paths or _paths.down != int(down) or _paths.gravity != gravity:
		var fixed := platforms.filter(func(panel: Platform) -> bool: return panel.kind == Kind.ROOF)
		var doorways: Array[Vector2] = []
		if down > 0:
			doorways = doors
		_paths = Paths.new(ground, fixed, doorways, down, gravity)
		if down > 0:
			for i: int in landings.size():
				# The weaker gravity is, the longer the same arc takes.
				_paths.add_pad(pods[i], Vector2(landings[i].x, landings[i].y), landings[i].z / sqrt(gravity))
	return _paths


func pull_in() -> void:
	spikes.clear()
	for prize: Pickup in pickups:
		prize.pull_in()
	for i: int in caches.size():
		caches[i].pos = _crate_shelter[i] - Vector2(0, 0.0 if down > 0 else UNDERSIDE + CRATE)
		caches[i].air = 0
		caches[i].visitors.clear()


func close_in(edge: float) -> void:
	for prize: Pickup in pickups:
		prize.close_in(width * 0.5, width * 0.5 - edge - CRATE)


func special() -> Pickup:
	return pickups[0] if world == Rules.World.NORMAL and not pickups.is_empty() else null


## The side of a thin roof that's up.
func face(point: Vector2, direction: float = down) -> Vector2:
	return point + Vector2(0, UNDERSIDE) if direction < 0 else point


## Where something fixed to the map is. On a slab it swaps sides with gravity, on rock it can't.
func mount(point: Vector2) -> Vector2:
	return face(point) if down < 0 and _slab_under(point) else point


## Where a fighter comes in at a spawn point. Upside down over rock, that's clear of the floor
## and on the way to the ceiling.
func entry(point: Vector2) -> Vector2:
	return point - Vector2(0, 33) if down < 0 and not _slab_under(point) else face(point)


func _slab_under(point: Vector2) -> Platform:
	for panel: Platform in platforms:
		if panel.kind != Kind.LIFT and absf(panel.pos.y - point.y) < 1 and absf(delta(panel.pos, point).x) <= panel.width * 0.5:
			return panel
	return null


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


func station_at(feet: Vector2, stations: Array[Vector2]) -> int:
	for i: int in stations.size():
		var offset := delta(mount(stations[i]), feet)
		if absf(offset.x) <= 28 and absf(offset.y) < 1:
			return i
	return -1


func set_world(effect: Rules.World) -> void:
	var before := down
	if world == Rules.World.FLIP or effect == Rules.World.FLIP:
		spikes_in = maxf(spikes_in, SPIKE_WARNING + 0.1)
	world = effect
	world_left = rules.duration if effect else 0.0
	if down != before:
		# A crate's box stays put, then falls the new way.
		for crate: Cache in caches:
			crate.pos = wrap_point(crate.pos + Vector2(0, (UNDERSIDE + CRATE) * down))
			crate.air = 0


func advance(dt: float) -> void:
	if _paths:
		_paths.work()
	if spikes:
		spikes_in -= dt
		if spikes_in <= -SPIKE_OUT:
			spikes_in += SPIKE_PERIOD
	if lift:
		_lift_phase += dt * _lift_speed
		lift.ride(lift.home + Vector2(0, sin(_lift_phase) * lift_reach))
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
		_settle(crate, dt)
	if world != Rules.World.NORMAL:
		world_left = maxf(0.0, world_left - dt)
		if world_left <= 0.00001:
			set_world(Rules.World.NORMAL)
		return
	for pad: Pickup in pickups:
		pad.cooldown = maxf(0.0, pad.cooldown - dt)
		_settle(pad, dt)


# Let a crate or a prize fall until something catches it.
func _settle(item: Drop, dt: float) -> void:
	if not dt:
		return
	item.air += dt
	var feet := face(item.pos)
	var fall := minf(item.air * 2100 * gravity, 700) * dt * down
	var box := Rect2(feet - Vector2(CRATE * 0.5, CRATE if down > 0 else 0.0), Vector2(CRATE, CRATE))
	var free := ground.reach_y(box, fall)
	var caught := free != fall
	var speed := 0.0
	for panel: Platform in platforms:
		var away := delta(feet, Vector2(panel.pos.x, panel.surface(down)))
		if panel.solid and absf(away.x) < (panel.width + CRATE) * 0.5 and away.y * down > -8 and away.y * down <= absf(free):
			free = away.y
			caught = true
			speed = (panel.pos.y - panel.last_y) * down / dt
	if caught:
		# Keep a sinking lift's speed, or whatever's riding it would hop all the way down.
		item.air = maxf(0, speed / (2100 * gravity))
	elif item.air > 0.9:
		# Down a pit there's nothing to land on, so edge back towards the middle of the map.
		box.position.y += free
		item.pos.x += ground.reach_x(box, clampf(width * 0.5 - item.pos.x, -60 * dt, 60 * dt))
	item.pos = wrap_point(item.pos + Vector2(0, free))
