extends RefCounted

const Boulder = preload("res://game/boulder.gd")
const Canyon = preload("res://game/canyon.gd")
const Charge = preload("res://game/charge.gd")
const Ground = preload("res://game/ground.gd")
const Paths = preload("res://game/paths.gd")
const Powers = preload("res://game/powers.gd")
const Relief = preload("res://game/relief.gd")
const Roller = preload("res://game/roller.gd")
const Rules = preload("res://game/rules.gd")
const Survey = preload("res://game/survey.gd")

# ROCK is never in platforms. It is what a fighter standing on the ground stands on.
enum Kind { ROOF, LIFT, GLASS, ROCK }
enum Route { STAIRS, CANYON, SWITCHBACK }

const SCREEN := Vector2(1280, 720)
## Arena sizes in ground cells.
const COMPACT := Vector2i(96, 54)
const WIDE := Vector2i(142, 80)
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
# How far falling rock has to come before what it runs into makes a crash again.
const CRASH := 48.0
const OPENING_CHARGE := 1.35
const PRIZE_PREVIEW := 1.5
const SPIKE_WARNING := 1.05
const SPIKE_OUT := 0.8
const SPIKE_PERIOD := 4.6
## How long the rock takes to turn a quarter of the way round, and how long to fall onto its back or get up again.
const TURN_TIME := 0.7
const FALL_TIME := 1.1
## When it hits the ground, and when it locks upright again, as shares of that. The rest is dust and settling.
const SLAM := 0.5
const STANDS := 0.9
# How far everybody floats off while it falls, as a share of the way to their place on the ground, and how fast the
# landing throws them there after that.
const AFLOAT := 0.12
const THROW := 14.0
# The turns the canyon makes by itself, with nobody taking a prize for them. Those are for good: it stays that way until the
# round is over. In a flip the rock stays where it is, and everybody on it falls up.
const STIRS: Array[Rules.World] = [Rules.World.SWING, Rules.World.ROLL]
# How long everybody hangs in the air after a flip before they fall the other way, and how long it takes after that until
# they have all of their weight again.
const WEIGHTLESS := 0.25
const GATHER := 0.35
## How long the canyon takes to turn onto its head, in seconds.
const UPEND_TIME := 1.05
# How many seconds into a round it warns of one. The first prize has just rung by then, and most rounds are over in about
# six seconds, so any later and a lot of them would never see a turn.
const FIRST_STIR := Vector2(1.5, 2.5)
# How many seconds after a prize's effect has worn off it warns of one.
const NEXT_STIR := Vector2(4.0, 8.0)
# The same on a map that's played for time.
const FIRST_TIMED_STIR := Vector2(4.0, 7.0)
const NEXT_TIMED_STIR := Vector2(5.0, 8.0)
# How much longer it holds back for whoever has begun on the prize. Four out of five need no more than this to burst it.
const PATIENCE := 2.0
# How many seconds into a round it warns that it's about to fall onto its back, or how soon after the first knockout if
# that comes earlier. They've crossed swords by then, and there are still three or four of them.
const FIRST_FALL := Vector2(2.5, 5.0)
const AFTERSHOCK := 0.3
# In a duel the first one out ends the round, and one in five would be over by then.
const DUEL_FALL := Vector2(1.2, 2.5)
## How big a hole it takes to let a fighter out of the rock.
const WAY_OUT := 26.0
# How long after a round stone gets going its way is worked out for before that, in seconds.
const ROLL_AHEAD := 1.2
# How much clear air a prize needs above the floor before it can hang there.
const HANG_ROOM := 120.0
# What a swing can turn each kind of canyon to: the ones with the least ground in the same places.
const FAR_SIDES: Array[Array] = [
	[Canyon.Shape.CANYON, Canyon.Shape.ARCH, Canyon.Shape.PILLARS],
	[Canyon.Shape.ARCH, Canyon.Shape.PILLARS, Canyon.Shape.ISLANDS, Canyon.Shape.CAVERN],
	[Canyon.Shape.MESA, Canyon.Shape.PILLARS, Canyon.Shape.ISLANDS, Canyon.Shape.CAVERN],
	[Canyon.Shape.MESA, Canyon.Shape.ISLANDS],
	[Canyon.Shape.MESA, Canyon.Shape.CANYON, Canyon.Shape.ARCH],
	[Canyon.Shape.CANYON, Canyon.Shape.ARCH, Canyon.Shape.PILLARS],
]
# Everything fixed to a slice of the rock. The arena's own are always those of the side in play.
const FIXTURES: Array[StringName] = [&"ground", &"heart", &"platforms", &"circuit", &"spawns", &"reserve_spawns", &"caches",
	&"lift", &"lift_reach", &"pods", &"throws", &"landings", &"doors", &"spikes", &"charges", &"stones", &"_paths", &"_crate_shelter"]

var width := WIDTH
var height := HEIGHT
var bottom := BOTTOM
var view := Transform2D.IDENTITY
## How far down the map the view has slid from where it shows all of it, from top to bottom. It only does while the canyon
## lies on its back, because there's no up and down then, and a little the other way when everybody walks on the ceiling.
## Otherwise it's 0 while that stands, and all the while it turns.
var slid := 0.0


func wrap_point(point: Vector2) -> Vector2:
	return Vector2(wrapf(point.x, 0, width), wrapf(point.y, TOP, bottom))


func delta(start: Vector2, end: Vector2) -> Vector2:
	# Use the adjacent image, never the long chord through the arena. The view can be laps along.
	var d := end - start
	if absf(d.x) > width * 0.5:
		d.x -= roundf(d.x / width) * width
	if absf(d.y) > height * 0.5:
		d.y -= roundf(d.y / height) * height
	return d


## The copy of a point nearest the middle of the view. The map goes round, and so does the view:
## once it has crossed an edge, it carries on into the next copy.
func nearest(point: Vector2) -> Vector2:
	var middle := (view.affine_inverse() * (SCREEN * 0.5)).x
	var copy := Vector2(point.x + width * ceilf((middle - point.x) / width - 0.5), point.y)
	# What's just above a canyon that stands isn't at its lower edge.
	if slid:
		copy.y += height * ceilf((TOP + height * 0.5 + slid - point.y) / height - 0.5)
	return copy


## Where that copy shows on the screen.
func on_screen(point: Vector2) -> Vector2:
	return view * nearest(point)


## The part of the screen that shows the map once over.
func frame() -> Rect2:
	var size := Vector2(minf(width * view.x.x, SCREEN.x), height * view.y.y)
	return Rect2(Vector2((SCREEN.x - size.x) * 0.5, (view * Vector2(0, TOP + slid)).y), size)


## Where the copy of the map in the middle of the view starts: 0 until the view crosses an edge.
func lap() -> float:
	return floorf((view.affine_inverse() * (SCREEN * 0.5)).x / width) * width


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
	## It has come along, or is about to, because the canyon turns by itself. From then on it's always in the middle.
	var along := false
	## Goes up each time it's put somewhere, even back where it was.
	var moves := 0
	var _stops: Array[Vector2]
	var _shelter: Array[Vector2]
	var _deck: Array[int] = []
	# Every world it can hold, in the order they come round.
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
		var turns: Array[int] = []
		var rest: Array[int] = []
		for id: int in range(1, Rules.WORLD_NAMES.size()):
			if rules.worlds & (1 << (id - 1)):
				(turns if Rules.turns(id) else rest).append(id)
		if turns.is_empty() or rest.is_empty():
			_effects = turns + rest
		# Turning the rock changes the most, so every other world does that.
		for i: int in turns.size() * rest.size():
			_effects.append(turns[i % turns.size()])
			_effects.append(rest[i % rest.size()])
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

	func _put(stop: int) -> void:
		_next = stop
		pos = _stops[stop]
		air = 0
		moves += 1

	## Ring no sooner than this many seconds from now, and fill up again until then.
	func wait(time: float) -> void:
		cooldown = maxf(cooldown, time)
		charge_time = cooldown

	## Go along to the middle of the side that has come round, and stay there. It shows before it rings. The rock never
	## turns again, so it holds nothing more that changes the world. False if that leaves nothing.
	func follow(middle: Vector2) -> bool:
		_stops = [middle]
		_shelter = _stops
		_effects.clear()
		_put(0)
		wait(PRIZE_PREVIEW)
		if world:
			_deal(false)
		return power or shield

	func pull_in() -> void:
		_stops = _shelter
		_put(mini(_next, _stops.size() - 1))

	## A prize the closing edges reach moves to the middle. The stops run outwards from there.
	func close_in(middle: float, safe: float) -> void:
		while _stops.size() > 1 and absf(_stops[-1].x - middle) > safe:
			_stops.pop_back()
		if _next >= _stops.size():
			_put(0)

	func take() -> bool:
		if _effects.is_empty() and _deck.is_empty() and not _stock:
			return false
		_put((_next + 1) % _stops.size())
		_deal(world == Rules.World.NORMAL)
		charge_time = _delay
		cooldown = _delay
		return true

	## The effect it holds, then the one it deals next. NORMAL stands for none.
	func line() -> Array[Rules.World]:
		var next := Rules.World.NORMAL if _effects.is_empty() else _effects[_effect] as Rules.World
		return [world, next]


## One slice through the rock and everything fixed to it. The names are the arena's own.
class Slice:
	var ground: Ground
	var shape: Canyon.Shape
	var heart: Vector2
	var platforms: Array[Platform] = []
	var circuit: Array[Platform] = []
	var spawns: Array[Vector2] = []
	var reserve_spawns: Array[Vector2] = []
	var caches: Array[Cache] = []
	var lift: Platform
	var lift_reach := 0.0
	var pods: Array[Vector2] = []
	var throws: Array[Vector2] = []
	var landings: Array[Vector3] = []
	var doors: Array[Vector2] = []
	var spikes: Array[Vector2] = []
	var charges: Array[Charge] = []
	var stones: Array[Vector2] = []
	## What it costs to get to the middle from each step of its paths.
	var reach: PackedInt32Array
	var _paths: Paths
	var _crate_shelter: Array[Vector2] = []

	func _init(survey: Survey = null, falls := false) -> void:
		if not survey:
			return
		ground = survey.ground
		# Nothing comes loose from rock that never settled.
		if falls:
			ground.settle()
		shape = survey.canyon.shape
		heart = survey.shelter[0]
		for slab: Survey.Slab in survey.slabs:
			platforms.append(Platform.new(slab.pos.x, slab.pos.y, slab.width, Kind.ROOF))
		for flat: Survey.Flat in survey.tour:
			circuit.append(_stop(flat))
		spawns = survey.starts
		reserve_spawns = survey.reserves
		caches = [Cache.new(survey.crates[0]), Cache.new(survey.crates[1])]
		charges = survey.charges
		reach = survey.reach
		_paths = survey.paths
		_crate_shelter = survey.shelter.slice(3)
		stones = survey.stones
		for middle: Vector2 in stones:
			ground.lay_stone(middle)
			_paths.update(ground.around(ground.stone(middle)))

	func _stop(flat: Survey.Flat) -> Platform:
		for slab: Platform in platforms:
			if flat.row < 0 and slab.pos == flat.pos:
				return slab
		return Platform.new(flat.pos.x, flat.pos.y, flat.wide * Ground.CELL, Kind.ROCK)


## A quarter turn on its way. Everyone hangs where they are while the rock goes round them.
class Turn:
	var kind := Rules.World.SWING
	var from: Slice
	var to: Slice
	## What it goes round. A swing's two sides share the column through here, and a roll's share the
	## whole square round it.
	var pivot: Vector2
	## 1 when the face nearest the camera goes off to the right, or the rock tips over that way. -1
	## for the left.
	var way: int
	## How many quarter turns it makes.
	var quarters := 1
	## How long it takes, in seconds, and how much of it is over: from 0 to 1 at a steady rate.
	var length := TURN_TIME
	var progress := 0.0
	## The middle of each fighter as it started, and how far each has to move to be clear of the rock. When it falls onto its
	## back, that's how far the landing throws them.
	var hung: Array[Vector2] = []
	var aside: Array[Vector2] = []
	## The middles of the holes it took to make room for them, all [constant WAY_OUT] in radius.
	var holes: Array[Vector2] = []


signal shattered(panel: Platform)
## What a piece of rock has just done: come [code]loose[/code], begun to [code]fall[/code], run into
## something with a [code]crash[/code], had some of it [code]grind[/code] away there, or gone to
## [code]crumble[/code]s where it was.
signal rockfall(kind: StringName, piece: Boulder)
## Someone has cracked an island or the roof of a cave, and the next hit brings it down.
signal split(island: Ground.Island, digger: int)
## What a round stone has just done: started to [code]rev[/code] up in its place, begun to [code]roll[/code] or been sent
## another way, run into rock with a [code]ram[/code], [code]plough[/code]ed some of it out, come down with a
## [code]slam[/code], or gone to pieces with a [code]smash[/code].
signal rolled(kind: StringName, stone: Roller)
## Another side has finished growing.
signal unfolded(side: Slice)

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
## The explosive charges nobody has lit yet.
var charges: Array[Charge] = []
## The ones that have just been lit, by whom, until someone takes them.
var lit: Dictionary[Charge, int] = {}
var map_seed: int
var rules: Rules
var ground: Ground
## The rock that has come loose and isn't all gone yet.
var boulders: Array[Boulder] = []
## The middles of the round stones that lie about on this side, and the ones somebody has woken up.
var stones: Array[Vector2] = []
var rollers: Array[Roller] = []
## What kind of canyon the map is, whichever side is in play.
var shape: Canyon.Shape
## The last safe place once the lights start going out.
var heart: Vector2
## The ground row each colour band starts on, and which band is the tough one.
var strata: PackedInt32Array
var hard := 0
## The side of the rock that comes round next. It grows while people fight, and it's always there a
## second before anything turns.
var far: Slice
## Whether another side is still growing.
var growing: bool:
	get: return not _surveys.is_empty()
## The turn everyone's waiting for, if there is one. The new side is in play from the start of it.
var turn: Turn
## Which way the rock turns next time: 1 for the right, -1 for the left.
var way := 1
## How high the ground is once the canyon lies on its back. It's all there a second before it falls, and keeps up with
## every hole.
var relief: Relief
## Whether it lies on its back or is falling onto it. Rock is only high ground then.
var lies: bool:
	get: return world == Rules.World.TILT
## How far over onto its back it is, at a steady rate: 0 while it stands and 1 while it lies there.
var tilt: float:
	get:
		if not turn or turn.kind != Rules.World.TILT:
			return float(lies)
		return turn.progress if lies else 1.0 - turn.progress
## How far everybody has gone from the rock they were on to the ground below it, as it shows: 0 to 1. They hardly leave
## their place while it falls, and then its landing throws them up.
var leant: float:
	get:
		if not turn or turn.kind != Rules.World.TILT or not lies:
			return smoothstep(0.1, 0.75, tilt)
		return AFLOAT * smoothstep(0.1, SLAM, tilt) if tilt < SLAM else lerpf(AFLOAT, 1.0, thrown)
## How far the landing has thrown everybody by now: 0 to 1.
var thrown: float:
	get: return 1.0 - exp(-THROW * maxf(0.0, tilt - SLAM) * FALL_TIME)
## How far up the screen something shows for each pixel it's above the lowest ground.
var rise: Vector2:
	get: return view.basis_xform(Vector2(0, -Relief.RISE))
var night := false
var world := Rules.World.NORMAL
## How long that lasts. INF if it stays until the round is over.
var world_left := 0.0
var down: float:
	get: return -1.0 if world == Rules.World.FLIP and not Rules.upends else 1.0
var gravity: float:
	get: return 0.60 if world == Rules.World.FLOAT else 1.38 if world == Rules.World.HEAVY else 1.0
## How long ago up and down last changed places, and how much of their weight everybody has got back since then.
var flipped := INF
var weight: float:
	get: return clampf((flipped - WEIGHTLESS) / GATHER, 0.0, 1.0)
var route: Route
var _rng := RandomNumberGenerator.new()
var _canyon: Canyon
var _players: int
# The kind of toy on the side the map opened on, or -1. It may be all used up by now.
var _toy: int
# Every side that has grown, by the effect that turns to it. The map opens on NORMAL.
var _sides: Dictionary[Rules.World, Slice] = {}
# The ones still growing.
var _surveys: Dictionary[Rules.World, Survey] = {}
# The turning effect someone has set off, until it hits.
var _due := Rules.World.NORMAL
# The one that a prize brings which is about to come up or is there already.
var _prized := Rules.World.NORMAL
# The one the canyon brings by itself next, how long until it says so, and how long it rests after each. No rest means
# that nobody has wound its clock.
var _stir := Rules.World.NORMAL
var _stir_in := INF
var _rest := Vector2.ZERO
var _restless := RandomNumberGenerator.new()
# Whether the pits have to keep away from the starts. If the canyon only falls later and being out lasts, nobody starts there.
var _spares_starts := true
# Tipped over it's still the same rock, so what goes from one side goes from the other as well. These
# are the holes, and the cells of whole pieces, that either of the two has yet to lose, oldest first.
var _owed: Dictionary[Rules.World, Array] = { Rules.World.NORMAL: [], Rules.World.ROLL: [], Rules.World.FLIP: [] }
# Whoever dug the last hole, or -1.
var _digger := -1
# Copies of the round stones that lie about, sent off to either side to see where they'd go, by their middle and which
# way. They're good until the rock changes again.
var _trials: Dictionary[Vector3, Roller] = {}
var _tried := -1
# The side in play. While it is, only what isn't in FIXTURES stays up to date here.
var _near: Slice
# What's left of the side the map opened on while that lies on its back.
var _laid := Slice.new()
var _closed := false
var _paths: Paths
var _crate_shelter: Array[Vector2] = []
var _lift_phase: float
var _lift_speed: float


## Most of the work is growing the canyon. A survey of it that's been worked on already saves that much.
func _init(key: int, count: int, options := Rules.new(), survey: Survey = null) -> void:
	map_seed = key
	rules = options
	# Rolled apart from the terrain, so pinning the light never moves a ledge.
	_rng.seed = key ^ 0x5C1E7
	night = rules.light == Rules.Light.NIGHT or (rules.light == Rules.Light.MIX and _rng.randf() < 0.3)
	_rng.seed = key
	var size := _size(rules)
	width = size.x * Ground.CELL
	height = size.y * Ground.CELL
	bottom = TOP + height
	var zoom := minf(SCREEN.x / width, SCREEN.y / height)
	var spare := SCREEN - Vector2(width, height) * zoom
	view = Transform2D(0, Vector2.ONE * zoom, 0, spare * 0.5 - Vector2(0, TOP * zoom))

	if not survey:
		survey = chart(key, count, rules)
	survey.finish()
	_players = count
	_toy = survey.toy
	_canyon = survey.canyon
	shape = _canyon.shape
	strata = _canyon.strata
	hard = _canyon.hard
	route = shape % Route.size() as Route
	_near = Slice.new(survey, rules.rockfall)
	if rules.swords:
		_near.caches.clear()
	_sides[Rules.World.NORMAL] = _near
	for field: StringName in FIXTURES:
		set(field, _near.get(field))
	# With swords a prize is always a power-up, and Perks looks after those.
	if not rules.swords and (rules.shield or rules.forms or rules.worlds):
		pickups.append(Pickup.new(_hangable(survey.prizes), _hangable(survey.shelter.slice(0, 3)), key, rules))
	_furnish(survey)
	advance(0.0)


## The canyon a map seed grows, before any work on it. It gets one kind of toy at most, out of the
## ones the house rules allow.
static func chart(key: int, count: int, options: Rules) -> Survey:
	var survey := Survey.new(key, shape_for(key), Vector2(0, TOP), _size(options), count)
	for kind: Survey.Piece in Survey.Piece.values():
		if [options.lifts, options.glass, options.pods, options.doors, options.spikes, options.stones, options.charges][kind]:
			survey.kinds.append(kind)
	return survey


static func _size(options: Rules) -> Vector2i:
	return WIDE if options.wide else COMPACT


## The kind of canyon a map seed grows. A rare seed that can't fit everything on it moves on to
## the next kind.
static func shape_for(key: int) -> Canyon.Shape:
	var dice := RandomNumberGenerator.new()
	dice.seed = key ^ 0x9A11
	return dice.randi_range(0, Canyon.SHAPES - 1) as Canyon.Shape


# With Piñata on, a prize needs room to swing above its spot. The first spot always stays, and so do all the others
# with enough room. If there are none, the roomiest one does, and it hangs lower there.
func _hangable(stops: Array[Vector2]) -> Array[Vector2]:
	if not rules.pinata or stops.size() < 2:
		return stops
	var rooms: Array[float] = []
	for stop: Vector2 in stops:
		rooms.append(-ground.reach_y(Rect2(stop - Vector2(18, 2), Vector2(36, 1)), -HANG_ROOM))
	var most: float = rooms.slice(1).max()
	var roomy: Array[Vector2] = [stops[0]]
	for i: int in range(1, stops.size()):
		if rooms[i] == most:
			roomy.append(stops[i])
	return roomy


# Set up the toy, if it's one of the kinds that only the side the map opens on has.
func _furnish(survey: Survey) -> void:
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
	_signpost()


# Show the paths where the doors and launch pads lead. Neither works upside down.
func _signpost() -> void:
	if down < 0:
		return
	_paths.open_doors(doors)
	for i: int in landings.size():
		# The weaker gravity is, the longer the same arc takes.
		_paths.add_pad(pods[i], Vector2(landings[i].x, landings[i].y), landings[i].z / sqrt(gravity))


# Grow the side an effect turns to, a bite at a time or all that's left of it.
func _explore(effect: Rules.World, all := false) -> void:
	if not _surveys.has(effect):
		_surveys[effect] = _plan(effect)
		# The same toy as on the side the map opened on, or none.
		if _toy in [Survey.Piece.STONE, Survey.Piece.CHARGES]:
			_surveys[effect].kinds.append(_toy)
	var survey := _surveys[effect]
	if all:
		survey.finish()
	else:
		survey.work()
	if not survey.done:
		return
	_surveys.erase(effect)
	var side := Slice.new(survey, rules.rockfall)
	if rules.swords:
		side.caches.clear()
	_sides[effect] = side
	if _closed:
		_tuck_in(side, 1.0)
	unfolded.emit(side)


# A swing turns to another slice through the same rock, so that has the same layers, and its middle
# is about level with the first one's. A roll tips the first one over, just as it is now.
func _plan(effect: Rules.World) -> Survey:
	var first := _sides[Rules.World.NORMAL]
	var home: Variant = self if first == _near else first
	var rock: Ground = home.ground
	var size := Vector2i(rock.columns, rock.rows)
	var dice := RandomNumberGenerator.new()
	if effect == Rules.World.ROLL:
		dice.seed = map_seed ^ 0x3B0F
		var survey := Survey.new(dice.randi(), shape, rock.origin, size, _players, _canyon)
		survey.tip(rock, 1 if dice.randf() < 0.5 else -1)
		# It starts out with every hole there's been so far.
		_owed[effect].clear()
		return survey
	if effect == Rules.World.FLIP:
		dice.seed = map_seed ^ 0x5D1F
		var survey := Survey.new(dice.randi(), shape, rock.origin, size, _players, _canyon)
		survey.tip(rock, 2, _on_its_head(home.platforms))
		_owed[effect].clear()
		return survey
	dice.seed = map_seed ^ 0x2D0F
	var choices := FAR_SIDES[shape]
	var other := choices[dice.randi_range(0, choices.size() - 1)] as Canyon.Shape
	var row := roundi((home.heart.y - rock.origin.y) / Ground.CELL)
	return Survey.new(dice.randi(), other, rock.origin, size, _players, _canyon, row)


# These ledges as they'll hang once the canyon stands on its head.
func _on_its_head(ledges: Array[Platform]) -> Array[Survey.Slab]:
	var turned: Array[Survey.Slab] = []
	for panel: Platform in ledges:
		if panel.kind == Kind.ROOF:
			var at := Vector2(width - panel.pos.x, TOP * 2.0 + height - Ground.CELL - panel.pos.y - UNDERSIDE)
			turned.append(Survey.Slab.new(wrap_point(at).snapped(Vector2(Ground.CELL, Ground.CELL)), panel.width))
	return turned


## The side of the rock an effect turns to, finished on the spot if it's still growing. It's the one
## that comes round next from here on. NORMAL turns to the side the map opened on. TILT needs no other
## side, only how high everything will be.
func other_side(effect := Rules.World.SWING) -> Slice:
	if effect == Rules.World.TILT:
		_due = effect
		_level()
		relief.finish()
		return _laid
	if not _sides.has(effect):
		_explore(effect, true)
	while _carry(effect):
		pass
	_due = effect
	far = _sides[effect]
	return far


# Start working out how high everything will be.
func _level() -> void:
	if not relief:
		var first := _sides[Rules.World.NORMAL]
		var starts: Array[Vector2] = []
		if _spares_starts:
			for spawn: Vector2 in first.spawns:
				starts.append(spawn - Vector2(0, 16))
		relief = Relief.new(first.ground, map_seed, starts)


## Every side that has grown, apart from the one in play.
func others() -> Array[Slice]:
	var sides: Array[Slice] = []
	for side: Slice in _sides.values():
		if side != _near:
			sides.append(side)
	return sides


## Blast a hole in the rock, falling or not, and return how many cells went. Whatever that cuts off
## is the digger's doing.
func dig(centre: Vector2, radius: float, shares: Array[float] = Ground.YIELD, digger := -1) -> int:
	if shares == Ground.YIELD:
		for charge: Charge in charges.duplicate():
			if delta(centre, charge.pos).length() <= radius + Charge.SIZE:
				set_off(charge, digger)
		_kick(centre, radius, digger)
	var gone := _blast(self, centre, radius, shares)
	if gone:
		_digger = digger
		_owe(ground.holes[-1])
	for piece: Boulder in boulders:
		# Until it falls, its cells are the ground's as well.
		gone += piece.dig(centre, radius, shares) * int(piece.falling)
	return gone


## Light a charge. If that was nobody's doing it doesn't go off, but it's gone all the same.
func set_off(charge: Charge, digger: int) -> void:
	charges.erase(charge)
	if digger >= 0:
		lit[charge] = digger


# Whatever hits a round stone, or goes off right beside it, sends it rolling the other way.
func _kick(centre: Vector2, radius: float, digger: int) -> void:
	for stone: Roller in rollers:
		var off := delta(centre, stone.pos)
		if off.length() <= radius + Roller.RADIUS and stone.pushed(digger):
			send(stone, signf(off.x) if absf(off.x) > 1 else stone.way, digger)
	for middle: Vector2 in stones.duplicate():
		var off := delta(centre, middle)
		if off.length() <= radius + Roller.RADIUS:
			shove(middle, signf(off.x) if absf(off.x) > 1 else float(way), digger)


## The middles of the round stones that are in their places, whether they've started to spin or not.
func lying() -> Array[Vector2]:
	var middles := stones.duplicate()
	for stone: Roller in rollers:
		if stone.lies:
			middles.append(stone.pos)
	return middles


## Wake up a round stone in its place, or turn it round if it's awake. It goes this way once it has spun on the spot.
func shove(middle: Vector2, towards: float, by: int) -> Roller:
	for stone: Roller in rollers:
		if stone.lies and stone.pos == middle:
			send(stone, towards, by)
			return stone
	stones.erase(middle)
	var stone := _woken(middle, towards, by)
	rollers.append(stone)
	rolled.emit(&"rev", stone)
	return stone


## Send a round stone that somebody has woken up this way.
func send(stone: Roller, towards: float, by: int) -> void:
	var back := towards != stone.way
	if stone.rev and not back and by == stone.digger:
		return
	_send(stone, towards, by)
	if back:
		rolled.emit(&"rev", stone)
	elif not stone.rev:
		rolled.emit(&"roll", stone)


func _woken(middle: Vector2, towards: float, by: int) -> Roller:
	var stone := Roller.new(middle, self)
	stone.lies = true
	stone.grounded = true
	stone.rev = Roller.REV
	_send(stone, towards, by)
	return stone


# One that's still in its place leaves that empty when it goes, so it mustn't run into itself when it looks ahead.
func _send(stone: Roller, towards: float, by: int) -> void:
	var there := ground.stone(stone.pos) if stone.lies else PackedInt32Array()
	for index: int in there:
		ground.cells[index] = Ground.AIR
	stone.send(towards, by)
	if stone.lies:
		stone.at(stone.rev + ROLL_AHEAD)
	for index: int in there:
		ground.cells[index] = Ground.STONE


# From here on a round stone isn't part of the ground any more.
func _lift(stone: Roller) -> void:
	if stone.lies:
		stone.lies = false
		_take(self, ground.stone(stone.pos))


## A copy of a round stone in its place, sent off this way. Ask it where the stone would be by when, up to a second after
## it gets going.
func try_roll(middle: Vector2, towards: float) -> Roller:
	if _tried != ground.edits:
		_trials.clear()
		_tried = ground.edits
	var key := Vector3(middle.x, middle.y, towards)
	if not _trials.has(key):
		_trials[key] = _woken(middle, towards, -1)
	return _trials[key]


## Nobody plays here any more. The stones hold on to the arena as much as it does to them, so neither would ever go.
func close() -> void:
	rollers.clear()
	_trials.clear()


# A charge whose rock made way for somebody, or went on another side, goes without a bang.
func _let_fall(side: Variant) -> void:
	for charge: Charge in side.charges.duplicate():
		if not side.ground.cells[charge.cell]:
			side.charges.erase(charge)


# The other side of the same rock has to lose this too.
func _owe(change: Variant) -> void:
	if ground.tipped or ground.upended:
		_owed[Rules.World.NORMAL].append(change)
	elif ground == _sides[Rules.World.NORMAL].ground:
		_owed[Rules.World.ROLL].append(change)
		_owed[Rules.World.FLIP].append(change)


func _blast(side: Variant, centre: Vector2, radius: float, shares: Array[float]) -> int:
	var rock: Ground = side.ground
	var gone := rock.dig(centre, radius, shares)
	if gone:
		var from := rock.cell_at(centre - Vector2.ONE * radius)
		_resurvey(side, Rect2i(from, rock.cell_at(centre + Vector2.ONE * radius) - from + Vector2i.ONE))
	_let_fall(side)
	return gone


func _take(side: Variant, piece: PackedInt32Array) -> void:
	var rock: Ground = side.ground
	if rock.take(piece):
		_resurvey(side, rock.around(piece))
	_let_fall(side)


# Some rock in this area of a side has gone. Work out its paths and heights again.
func _resurvey(side: Variant, area: Rect2i) -> void:
	if side._paths:
		side._paths.update(area)
	if relief and relief.ground == side.ground:
		relief.update(area)


# Take the oldest thing a side has yet to lose out of it. Returns whether there was one.
func _carry(effect: Rules.World) -> bool:
	if not _sides.has(effect) or not _owed.has(effect) or _owed[effect].is_empty():
		return false
	var change: Variant = _owed[effect].pop_front()
	var side := _sides[effect]
	var quarter := side.ground.tipped if side.ground.tipped else 2 if side.ground.upended or ground.upended \
			else -_sides[Rules.World.ROLL].ground.tipped
	if change is PackedInt32Array:
		_take(side, side.ground.tip_cells(change, quarter))
		return true
	for there: Ground.Hole in side.ground.tipped_over(change, quarter):
		_blast(side, there.at, there.radius, there.shares)
	return true


## The ways around the map under the gravity it has now.
func paths() -> Paths:
	if not _paths or _paths.down != int(down) or _paths.gravity != gravity:
		var fixed := platforms.filter(func(panel: Platform) -> bool: return panel.kind == Kind.ROOF)
		_paths = Paths.new(ground, fixed, [], down, gravity)
		_signpost()
	return _paths


## Make room for somebody the rock has turned onto, dig them a way out if they need one, and return
## how far to move them.
func let_out(box: Rect2) -> Vector2:
	var ways := paths()
	var middle := box.get_center()
	var aside := clearing(ground, box)
	if not aside.is_finite():
		for stone: Vector2 in stones.duplicate():
			var off := delta(middle, stone).abs() - box.size * 0.5
			if maxf(off.x, off.y) < Roller.RADIUS:
				stones.erase(stone)
				_take(self, ground.stone(stone))
				rolled.emit(&"smash", Roller.new(stone, self))
				aside = clearing(ground, box)
	var fits := aside.is_finite()
	var line := ways.way_out(ways.node_at(middle + aside if fits else middle), _near.reach)
	if not fits:
		aside = delta(middle, ways.point(line[0]))
	for node: int in line:
		if ways.tough[node]:
			dig(ways.point(node), WAY_OUT, Ground.MAKE_WAY)
			if turn:
				turn.holes.append(ways.point(node))
	return aside


## Whether there's a way to a place from the middle of the map that needs no digging.
func in_reach(point: Vector2) -> bool:
	var ways := paths()
	var goal := ways.node_at(point)
	if ways.tough[goal]:
		return false
	var middle := ways.node_at(heart - Vector2(0, Paths.STEP))
	var search := Paths.Search.new(ways, goal, false)
	while not search.knows(middle):
		search.advance(64)
	return search.cost[middle] < Paths.NONE


## The smallest nudge that gets a box clear of the rock, or INF if a nudge won't do it.
static func clearing(rock: Ground, box: Rect2) -> Vector2:
	if not rock.hits(box):
		return Vector2.ZERO
	var best := Vector2.INF
	for down_by: int in range(-24, 25, 4):
		for along: int in range(-24, 25, 4):
			var nudge := Vector2(along, down_by)
			if nudge.length() < best.length() and not rock.hits(Rect2(box.position + nudge, box.size)):
				best = nudge
	return best


func pull_in() -> void:
	_closed = true
	for prize: Pickup in pickups:
		prize.pull_in()
	_tuck_in(self, down)
	for side: Slice in others():
		_tuck_in(side, 1.0)


# Clear one side's spikes and bring its crates in, now that the edges are on their way.
func _tuck_in(side: Variant, facing: float) -> void:
	side.spikes.clear()
	for i: int in side.caches.size():
		var crate: Cache = side.caches[i]
		crate.pos = side._crate_shelter[i] - Vector2(0, 0.0 if facing > 0 else UNDERSIDE + CRATE)
		crate.air = 0
		crate.visitors.clear()


func close_in(edge: float) -> void:
	for prize: Pickup in pickups:
		prize.close_in(width * 0.5, width * 0.5 - edge - CRATE)


## The prize that's up, or about to be. Other worlds have none, unless it came along.
func special() -> Pickup:
	return pickups[0] if not pickups.is_empty() and (not world or pickups[0].along) else null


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

	# The same for what a sweep through rock came to.
	func meet(rock: Vector3, fall := 0.0) -> void:
		if rock.x < fraction:
			fraction = rock.x
			normal_y = rock.z
			carry_y = fall * (1.0 - fraction)


# Use the image nearest the sweep midpoint, including across a corner seam. While it lies on its back only cliffs are in the
# way, and only those higher than this level, or than a shoulder is at the start.
func shot_cover(start: Vector2, travel: Vector2, radius := 0.0, moving := false, fixed_only := false, level := -INF) -> ShotHit:
	var best := ShotHit.new()
	if lies:
		best.meet(Vector3(_cliff_ahead(start, travel, level), 0, 0))
		return best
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
	best.meet(ground.sweep(start, travel, Vector2.ONE * radius))
	if not fixed_only:
		for piece: Boulder in boulders:
			if piece.falling:
				var shift := Vector2(0, piece.step if moving else 0.0)
				best.meet(piece.rock.sweep(start + shift, travel - shift, Vector2.ONE * radius), shift.y)
		for stone: Roller in rollers:
			var shift := stone.step if moving else Vector2.ZERO
			# A square just inside the circle.
			best.sweep(delta(middle, stone.pos - shift * 0.5), Vector2.ONE * (Roller.RADIUS - 4 + radius), travel - shift, shift.y)
	return best


func _cliff_ahead(start: Vector2, travel: Vector2, level: float) -> float:
	if level == -INF:
		level = relief.cliff(start) + Relief.SHOULDER
	var steps := maxi(1, ceili(travel.length() / 4.0))
	for i: int in range(1, steps + 1):
		if relief.cliff(start + travel * (float(i) / steps)) > level:
			return float(i) / steps
	return INF


func station_at(feet: Vector2, stations: Array[Vector2]) -> int:
	for i: int in stations.size():
		var offset := delta(mount(stations[i]), feet)
		if absf(offset.x) <= 28 and absf(offset.y) < 1:
			return i
	return -1


func set_world(effect: Rules.World, for_good := false) -> void:
	var before := down
	_trials.clear()
	if world == Rules.World.FLIP or effect == Rules.World.FLIP:
		spikes_in = maxf(spikes_in, SPIKE_WARNING + 0.1)
	if Rules.turns(effect):
		if world != effect:
			_turn_to(effect, effect)
	elif Rules.turns(world):
		_turn_to(Rules.World.NORMAL, world)
	_due = Rules.World.NORMAL
	_prized = Rules.World.NORMAL
	world = effect
	world_left = INF if for_good else rules.duration if effect else 0.0
	# Its clock stands still for as long as an effect lasts, whoever brought that.
	_wind(Vector2.ZERO if effect else _rest)
	for pad: Pickup in pickups.duplicate():
		if pad.along and not pad.follow(heart):
			pickups.erase(pad)
	if down != before:
		flipped = 0.0
		# A crate's box stays put, then falls the new way.
		for crate: Cache in caches:
			crate.pos = wrap_point(crate.pos + Vector2(0, (UNDERSIDE + CRATE) * down))
			crate.air = 0


# Start turning the rock, with another side of it in play from here on. Next time it turns back.
func _turn_to(side: Rules.World, kind: Rules.World) -> void:
	for piece: Boulder in boulders:
		_crumble(piece)
	boulders.clear()
	for stone: Roller in rollers:
		_lift(stone)
		rolled.emit(&"smash", stone)
	rollers.clear()
	lit.clear()
	_digger = -1
	turn = Turn.new()
	turn.kind = kind
	turn.from = _near
	turn.to = _sides[side] if side == Rules.World.NORMAL and kind == Rules.World.TILT else other_side(side)
	if side == Rules.World.TILT:
		_lie_down()
	for field: StringName in FIXTURES:
		_near.set(field, get(field))
		set(field, turn.to.get(field))
	_near = turn.to
	for crate: Cache in turn.from.caches:
		crate.visitors.clear()
	# Nobody could have seen them coming.
	spikes_in = maxf(spikes_in, SPIKE_WARNING + 0.1)
	turn.pivot = Vector2(width * 0.5, heart.y)
	if kind == Rules.World.TILT:
		# It's still the same side, so the one that comes round next is too.
		turn.length = FALL_TIME
		_let_fall(self)
		return
	far = turn.from
	if kind == Rules.World.ROLL:
		turn.pivot.y = TOP + height * 0.5
		# It can only tip over the way that side grew, and back.
		way = ground.tipped if ground.tipped else -far.ground.tipped
	elif kind == Rules.World.FLIP:
		# Round here its base rock comes to lie right where it was. The map repeats, so half a turn about its edge ends the same way
		# as one about its middle, and the camera is on one of the two.
		var seen := (SCREEN.x * 0.5 - view.origin.x) / view.x.x
		turn.pivot = Vector2(fposmod(snappedf(seen, width * 0.5), width), TOP + (height - Ground.CELL) * 0.5)
		turn.quarters = 2
		turn.length = UPEND_TIME
	turn.way = way
	way = -way


# On its back the canyon is only rock. Everything that's fixed to it waits until it stands again.
func _lie_down() -> void:
	for field: StringName in [&"ground", &"heart", &"circuit", &"spawns", &"reserve_spawns", &"_paths"]:
		_laid.set(field, get(field))
	_laid.shape = _near.shape
	_laid.reach = _near.reach


## Open the map on its back and leave it there.
func start_lying() -> void:
	set_world(Rules.World.TILT, true)
	turn = null


## Once a tick, even while nothing moves: the searches, and any side that'll be needed soon.
func work() -> void:
	if _paths:
		_paths.work()
	for side: Rules.World in _owed:
		# Two a tick keep up with any amount of shooting.
		if _carry(side):
			_carry(side)
	var soon := _upcoming()
	for effect: Rules.World in soon:
		if effect == Rules.World.TILT:
			_level()
			if relief.done:
				continue
			relief.work()
			break
		if not _sides.has(effect):
			_explore(effect)
			break
	# In a turned world, what comes round next is the way back.
	if not Rules.turns(world) and not turn and not soon.is_empty() and _sides.has(soon[0]):
		far = _sides[soon[0]]


# The effects on their way that turn the rock, soonest first.
func _upcoming() -> Array[Rules.World]:
	var line: Array[Rules.World] = [_due, _prized, _stir]
	if not pickups.is_empty():
		line.append_array(pickups[0].line())
	var soon: Array[Rules.World] = []
	for effect: Rules.World in line:
		if Rules.turns(effect) and effect not in soon:
			soon.append(effect)
	return soon


## Start the clock the canyon turns by, with nobody doing anything for it. On some maps the first thing it does is "fall"
## onto its back. Its dice are its own, so everything else on the map stays where it is.
func wind(timed: bool, fall := false) -> void:
	_restless.seed = map_seed ^ 0x4D8B7
	_rest = NEXT_TIMED_STIR if timed else NEXT_STIR
	_spares_starts = timed
	if fall:
		var wait := DUEL_FALL if _players == 2 else FIRST_FALL
		_stir = Rules.World.TILT
		_stir_in = _restless.randf_range(wait.x, wait.y)
	else:
		_wind(FIRST_TIMED_STIR if timed else FIRST_STIR)


# Pick the next turn and when it comes. If the prize will need one of the other sides anyway it's that one, because
# growing two of them takes longer than many a round.
func _wind(wait: Vector2) -> void:
	_stir = Rules.World.NORMAL
	_stir_in = INF
	if not (rules.restless or rules.flip) or not wait:
		return
	var turns := _quarter_turns()
	var wanted := _upcoming().filter(func(effect: Rules.World) -> bool: return effect in turns)
	if wanted:
		turns = wanted.slice(0, 1)
	if turns:
		_stir_in = _restless.randf_range(wait.x, wait.y)
		_stir = turns[_restless.randi_range(0, turns.size() - 1)]


# The ones that the rules allow.
func _quarter_turns() -> Array:
	if rules.flip:
		return [Rules.World.FLIP]
	var off := Rules.ALL_WORLDS & ~rules.worlds
	return STIRS.filter(func(effect: Rules.World) -> bool: return not off & (1 << (effect - 1)))


## The turn the canyon is about to make by itself, or NORMAL while there's none. It waits for the other side to grow, and
## a while for whoever has begun on the prize. If this is a map it falls over on, the first one out sets that off. The prize
## comes along to the other side.
func stirs(begun: bool, someone_out := false) -> Rules.World:
	if someone_out and _stir == Rules.World.TILT:
		_stir_in = minf(_stir_in, AFTERSHOCK)
	if _prized or _stir_in > (-PATIENCE if begun else 0.0) or _surveys.has(_stir):
		return Rules.World.NORMAL
	_stir_in = INF
	if not Rules.turns(_stir):
		return _stir
	var side := other_side(_stir)
	if _stir != Rules.World.TILT:
		way = side.ground.tipped if _stir == Rules.World.ROLL else _restless.randi_range(0, 1) * 2 - 1
	for pad: Pickup in pickups:
		# A second's warning, and then as long as it always shows before it rings.
		pad.wait(1.0 + PRIZE_PREVIEW)
		# There are none while the canyon lies on its back.
		pad.along = _sides.has(_stir)
	return _stir


## A prize is on its way that turns the rock to this, or back from it, so from now on that side grows. Until the prize is gone
## nothing turns by itself. NORMAL if it's gone without anybody taking it.
func expect(effect: Rules.World) -> void:
	_prized = effect


## Whether the rock could turn to this right now, or back from it.
func primed(effect: Rules.World) -> bool:
	if effect == world:
		return true
	return relief != null and relief.done if effect == Rules.World.TILT else _sides.has(effect)


## The quarter turn for a prize to bring: the one that's ready first because its side has grown already or is about to, or else
## any. NORMAL if the rules don't allow one.
func handy_turn(dice: RandomNumberGenerator) -> Rules.World:
	var turns := _quarter_turns().filter(rules.brings)
	for effect: Rules.World in [_stir] + _sides.keys() + _surveys.keys():
		if effect in turns:
			return effect
	return turns[dice.randi_range(0, turns.size() - 1)] if turns else Rules.World.NORMAL


## Somebody has turned the rock, so on this map it doesn't do that by itself any more.
func settle_down() -> void:
	_stir = Rules.World.NORMAL
	_stir_in = INF
	_rest = Vector2.ZERO


## Let whatever has come loose shake, then come down until there's nothing left of it.
func bring_down(dt: float) -> void:
	# What's cut off while it lies there comes down once it stands.
	if lies:
		return
	var cracked := ground.count_hits(dt)
	var loose := ground.cut_loose()
	_shake_charges()
	_topple()
	for cells: PackedInt32Array in loose:
		var piece := Boulder.new(ground, cells, _digger)
		boulders.append(piece)
		if cells.size() >= Boulder.LEAST:
			rockfall.emit(&"loose", piece)
	for island: Ground.Island in cracked:
		if island.cells:
			split.emit(island, _digger)
	var left: Array[Boulder] = []
	for piece: Boulder in boulders:
		if piece.cells.size() < Boulder.LEAST:
			_crumble(piece)
			continue
		if piece.wait > 0:
			piece.wait -= dt
			if piece.falling:
				_let_go(piece)
				rockfall.emit(&"fall", piece)
		if not piece.falling or _drop(piece, dt):
			left.append(piece)
	boulders = left
	_roll_on(dt)


# A round stone goes over as soon as there's too little under it to lie on, towards the side where that's missing, and
# when rock comes down on it.
func _topple() -> void:
	for middle: Vector2 in stones.duplicate():
		var body := Rect2(middle, Vector2.ZERO).grow(Roller.RADIUS + 2)
		for piece: Boulder in boulders:
			if piece.falling and piece.rock.hits(body):
				var off := delta(piece.box().get_center(), middle).x
				shove(middle, signf(off) if absf(off) > 1 else float(way), piece.digger)
				break
	if down < 0:
		return
	for middle: Vector2 in stones.duplicate():
		var held := _footing(middle)
		if held[0] + held[1] + held[2] < 2:
			var towards := signf(held[0] - held[2])
			shove(middle, towards if towards else float(way), _digger)


# Whether each of the three cells below the middle of a round stone holds it up.
func _footing(middle: Vector2) -> Array[int]:
	var cell := ground.cell_at(middle)
	var line := posmod(cell.y + Ground.STONE_ROWS.size() / 2 + 1, ground.rows) * ground.columns
	var held: Array[int] = []
	for along: int in [-1, 0, 1]:
		var index := line + posmod(cell.x + along, ground.columns)
		held.append(int(ground.cells[index] and not ground.loose[index]))
	return held


# Let the round stones roll. Neither rock nor glass stops them, and dynamite goes off when they come by. One that's still
# in its place leaves it when it's done spinning, or when there's nothing left under it.
func _roll_on(dt: float) -> void:
	for stone: Roller in rollers.duplicate():
		if stone.lies and (stone.rev <= dt or 1 not in _footing(stone.pos)):
			_lift(stone)
		stone.advance(dt)
		if stone.away:
			rolled.emit(&"roll", stone)
		for panel: Platform in platforms:
			if panel.solid and panel.kind == Kind.GLASS and absf(delta(panel.pos, stone.pos).x) < panel.width * 0.5 + Roller.RADIUS \
					and absf(delta(panel.pos, stone.pos).y) <= Roller.RADIUS + 1:
				_shatter(panel)
		for charge: Charge in charges.duplicate():
			if delta(stone.pos, charge.pos).length() <= Roller.RADIUS + Roller.BITE:
				set_off(charge, stone.digger)
		stone.bitten = _plough(stone)
		if stone.wall.is_finite():
			rolled.emit(&"ram", stone)
		elif stone.thud:
			rolled.emit(&"slam", stone)
		if stone.bitten:
			rolled.emit(&"plough", stone)
		if stone.spent():
			_lift(stone)
			rollers.erase(stone)
			rolled.emit(&"smash", stone)


# Clear a round stone's way through the rock, falling or not, and return how many cells of the ground went. Whatever that
# cuts off is down to whoever sent it.
func _plough(stone: Roller) -> int:
	var gone := ground.carve(stone.cut) if stone.cut.has_area() else PackedInt32Array()
	if gone:
		_digger = stone.digger
		_owe(gone)
		_resurvey(self, ground.around(gone))
		_let_fall(self)
	for piece: Boulder in boulders:
		piece.carve(stone.cut if stone.cut.has_area() else stone.box())
	return gone.size()


# A charge is lit when the rock it's on comes loose, and when some comes down on it.
func _shake_charges() -> void:
	for charge: Charge in charges.duplicate():
		if ground.loose[charge.cell]:
			set_off(charge, _digger)
			continue
		for piece: Boulder in boulders:
			if piece.falling and piece.rock.hits(charge.box()):
				set_off(charge, piece.digger)
				break


# From here on it isn't part of the ground any more.
func _let_go(piece: Boulder) -> void:
	_take(self, piece.cells)
	_owe(piece.cells)
	piece.inside.assign(platforms.filter(func(panel: Platform) -> bool:
		return piece.rock.hits(Rect2(panel.left(), panel.pos.y, panel.width, panel.depth))))


func _crumble(piece: Boulder) -> void:
	if piece.cells.is_empty():
		return
	if not piece.falling:
		_let_go(piece)
	rockfall.emit(&"crumble", piece)


# It falls just like a fighter does, so whoever was standing on it comes down with it. Returns
# whether there's anything left of it.
func _drop(piece: Boulder, dt: float) -> bool:
	piece.speed = clampf(piece.speed + 2100 * gravity * down * dt, -Boulder.TOP_SPEED, Boulder.TOP_SPEED)
	if piece.move(piece.speed * dt, ground) > height:
		# There's nothing under it, and it can't go round and round for ever.
		_crumble(piece)
		return false
	for panel: Platform in platforms:
		if not panel.solid or panel in piece.inside:
			continue
		var slab := Rect2(panel.left(), panel.pos.y, panel.width, panel.depth)
		if panel.kind != Kind.GLASS:
			piece.rub(slab, panel.pos.y - panel.last_y)
		elif piece.rock.hits(slab):
			_shatter(panel)
	piece.clear += absf(piece.step)
	if piece.lost:
		# Part of it may have clipped a ledge on the way, and then the rest comes down for good.
		if piece.clear > CRASH:
			rockfall.emit(&"crash", piece)
		piece.clear = 0
		rockfall.emit(&"grind", piece)
		piece.look()
	return not piece.cells.is_empty()


## Where a loose piece is about to land, the way it says itself. Ledges and the lift stop it, but glass doesn't.
func landing(piece: Boulder) -> PackedVector2Array:
	var ledges: Array[Rect2] = []
	for panel: Platform in platforms:
		var slab := Rect2(panel.left(), panel.pos.y, panel.width, panel.depth)
		if panel.solid and panel.kind != Kind.GLASS and panel not in piece.inside and (piece.falling or not piece.rock.hits(slab)):
			ledges.append(slab)
	return piece.landing(ground, ledges, down)


func _shatter(pane: Platform) -> void:
	pane.solid = false
	pane.timer = 2.8
	shattered.emit(pane)


func advance(dt: float) -> void:
	work()
	flipped += dt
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
			if p.solid:
				_shatter(p)
			else:
				p.solid = true
	bring_down(dt)
	for crate: Cache in caches:
		crate.cooldown = maxf(0.0, crate.cooldown - dt)
		settle(crate, dt)
	for side: Slice in others():
		for crate: Cache in side.caches:
			crate.cooldown = maxf(0.0, crate.cooldown - dt)
	if world != Rules.World.NORMAL:
		world_left = maxf(0.0, world_left - dt)
		if world_left <= 0.00001:
			set_world(Rules.World.NORMAL)
			return
	_stir_in -= dt
	var pad := special()
	if pad:
		pad.cooldown = maxf(0.0, pad.cooldown - dt)
		settle(pad, dt)


## Let a crate or a prize fall until something catches it.
func settle(item: Drop, dt: float) -> void:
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
