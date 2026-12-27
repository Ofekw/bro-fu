## The power-ups of a sword fight: who carries which, what each of them does to a sword, and the prize on the map.
##
## Each one changes another moment of a throw or a slash, and they all work on whatever numbers and turns the others have left
## it with. So any three go together, and none of them has to know the rest.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Paths = preload("res://game/paths.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")

enum Perk { DOUBLE, TWIN, GIANT, SPLIT, RETURN, BOUNCE, PIERCE, BLAST }

const NAMES: Array[String] = ["DOUBLE", "TWIN", "GIANT", "SPLIT", "RETURN", "BOUNCE", "PIERCE", "BLAST"]
const HINTS: Array[String] = [
	"HITS IN FRONT AND BEHIND. SPINS WHEN THROWN.",
	"TWO SWORDS. THROW ONE, KEEP ONE.",
	"HUGE. HITS FROM FAR AWAY, SWINGS SLOWLY.",
	"ONE THROW IS THREE.",
	"COMES BACK BY ITSELF.",
	"BOUNCES OFF ROCK THREE TIMES.",
	"GOES STRAIGHT THROUGH ROCK.",
	"BLOWS UP WHERE IT STICKS.",
]
## How many somebody can carry. One more pushes out the oldest.
const MOST := 3

# A double one hits all round. Thrown it spins, so it's as wide as it's long, and it's slower.
const SPIN_EDGE := 3.4
const SPIN_SPEED := 0.8
# How much further a giant one gets, how much bigger it is in the air, and how much slower it is to swing and to fly.
const GIANT_REACH := 1.55
const GIANT_SIZE := 1.7
const GIANT_PACE := 0.55
const GIANT_REST := 1.6
const GIANT_SPEED := 0.85
# With a sword in each hand the next slash comes sooner.
const TWIN_REST := 0.65
# How far apart three fly, and how much wider all of them slash.
const SPREAD := 0.2
const FORK_ARC := 1.25
# How long one flies out before it turns round in the air, how long it sticks before it starts for home, and how hard it's
# pulled there.
const OUT := 0.42
const PAUSE := 0.22
const PULL := 5600.0
const BOUNCES := 3
# An extra one only bounces once, or the air would be full of them.
const SPARE_BOUNCES := 1
# How much bigger a hole it makes on its way through rock, and how far that's ahead of its point. A roof has no holes, so it
# comes out on the other side.
const BORE := 1.6
const AHEAD := 8.0
const ROOF := 28.0
## How long it hums before it blows up, and how far that reaches. A giant one gets further.
const FUSE := 0.35
const BLAST := 62.0
const GIANT_BLAST := 1.3
const CRATER := 0.65
# How fast that throws whoever it doesn't hurt.
const FLING := 820.0

# The first prize is there when a round starts. The next one comes this long after somebody has taken it, and there are only
# this many, unless people come back in.
const PRIZES := 2
const NEXT := 5.0
const FIRST := 0.3
## How far above the floor a prize hangs, how close somebody has to come, and how long everybody can see it first.
const HOVER := 24.0
const TAKE := 20.0
const SHOWN := 0.4
# How much sooner than anyone else whoever is behind gets to a prize, in the tenths of a step that paths are measured in.
# A second is about 200 of those. And how close to somebody and how far from everybody it shouldn't come up.
const LEAD := 100.0
const NEAR := 160.0
const FAR := 420.0
# How long before it comes up the search for its place begins, how many steps of everybody's ways it works out in a tick, how
# many places it weighs in one, and how many it tries where no paths lead.
const LOOK := 1.0
const BITE := 400
const CHECKS := 400
const GUESSES := 60


## Something for whoever gets there first.
class Prize:
	extends Arena.Drop

	var perk: Perk
	var age := 0.0

	func _init(point: Vector2, inside: Perk) -> void:
		pos = point
		perk = inside

	func center(down := 1.0) -> Vector2:
		return pos - Vector2(0, HOVER * down)

	func ready() -> bool:
		return age >= SHOWN


# What a sword that has left its owner's hand has been through.
class Trip:
	var bounces := 0
	var homing := false
	# It hasn't blown up yet since it was thrown.
	var loaded := false


## A sword that's about to blow up where it has stuck.
class Fuse:
	var sword: Sword
	var at: Vector2
	var left := FUSE
	var reach: float

	func _init(what: Sword, where: Vector2, how_far: float) -> void:
		sword = what
		at = where
		reach = how_far


# How long somebody takes to everywhere.
class Walk:
	extends Paths.Search

	var done := false


## What everyone carries, the oldest first, by player. It lasts until the match is over.
var kits: Dictionary[int, Array] = {}
var prize: Prize
var fuses: Array[Fuse] = []
# The match holds on to this, so this can't hold on to the match.
var _match: WeakRef
var _dice := RandomNumberGenerator.new()
# The ones nobody has, in the order they'll come up.
var _deck: Array[int] = []
var _trips: Dictionary[Sword, Trip] = {}
var _to_come := 0
var _next_in := 0.0
# The search for the next prize's place: whether it has begun, everybody's ways from where they are, the steps of the map that
# haven't been weighed yet, and the best so far.
var _searching := false
var _walks: Dictionary[int, Walk] = {}
var _spots := PackedInt32Array()
var _place: Vector2
var _best := -INF
var _world := Rules.World.NORMAL


func _init(bout: Series = null) -> void:
	if not bout:
		return
	_match = weakref(bout)
	_dice.seed = bout.initial_seed ^ 0x51AB3
	for id: int in bout.players:
		kits[id] = []
	_shuffle(bout.rules.perks)


func _bout() -> Series:
	return _match.get_ref()


func _body(id: int) -> Fighter:
	var bout := _bout()
	return bout.fighters[bout.players.find(id)]


# --- Who carries what ----------------------------------------------------------------------------


## A new map. Everyone has what they had, and the first prize is on its way.
func open() -> void:
	var bout := _bout()
	_trips.clear()
	fuses.clear()
	_put_back()
	_to_come = PRIZES
	_next_in = FIRST
	_world = bout.arena.world
	_searching = false
	for body: Fighter in bout.fighters:
		outfit(body)


## Give somebody a power-up. One they have already counts as new again.
func give(id: int, perk: Perk) -> void:
	var bout := _bout()
	var kit := kits[id]
	kit.erase(perk)
	kit.append(perk)
	var lost := -1
	if kit.size() > MOST:
		# Whatever somebody loses is the next to come up.
		lost = kit.pop_front()
		_deck.push_front(lost)
	var body := _body(id)
	outfit(body)
	bout.event.emit(&"perk", id, -1, body.center(), perk)
	if lost >= 0:
		bout.event.emit(&"unperk", id, -1, body.center(), lost)


## Give somebody's body and swords everything they carry.
func outfit(body: Fighter) -> void:
	var bout := _bout()
	var kit := kits[body.id]
	body.kit = kit
	if not body.sword:
		return
	if Perk.TWIN in kit and not body.other:
		body.other = Sword.new(body.id, bout.arena)
		bout.swords.append(body.other)
	elif Perk.TWIN not in kit and body.other:
		# They keep the one in their hand.
		if body.other.in_hand() and not body.sword.in_hand():
			_swap(body)
		bout.swords.erase(body.other)
		body.other = null
	for sword: Sword in bout.swords:
		if sword.owner == body.id:
			_fit(sword, kit)


# All as factors of an ordinary sword's own values.
func _fit(sword: Sword, kit: Array) -> void:
	var plain := Sword.new(sword.owner, sword.stage)
	for value: StringName in [&"reach", &"arc", &"speed", &"straight", &"length", &"edge", &"hole", &"pace"]:
		sword.set(value, plain.get(value))
	if Perk.DOUBLE in kit:
		sword.arc = TAU
		sword.edge *= SPIN_EDGE
		sword.speed *= SPIN_SPEED
	if Perk.SPLIT in kit:
		sword.arc *= FORK_ARC
	if Perk.GIANT in kit:
		sword.reach *= GIANT_REACH
		sword.length *= GIANT_SIZE
		sword.edge *= GIANT_SIZE
		sword.hole *= GIANT_SIZE
		sword.speed *= GIANT_SPEED
		sword.pace *= GIANT_PACE
	if Perk.PIERCE in kit:
		sword.hole *= BORE


func _swap(body: Fighter) -> void:
	var sword := body.sword
	body.sword = body.other
	body.other = sword


# --- What the match asks -------------------------------------------------------------------------


## Someone has started to slash. Their sword's [code]reach[/code] and [code]arc[/code] count from here on.
func slash(body: Fighter) -> void:
	if body.has(Perk.GIANT):
		body.sword.rest *= GIANT_REST
	if body.other and body.other.in_hand():
		body.sword.rest *= TWIN_REST


## A sword has just left its owner's hand, and hasn't moved yet.
func throw(sword: Sword) -> void:
	var bout := _bout()
	_set_out(sword)
	if Perk.SPLIT not in kits[sword.owner]:
		return
	for lean: float in [-SPREAD, SPREAD]:
		var extra := Sword.new(sword.owner, bout.arena)
		extra.spare = true
		_fit(extra, kits[sword.owner])
		extra.fly(sword.pos, sword.way.rotated(lean), sword.threw_from)
		bout.swords.append(extra)
		_set_out(extra)


## A sword in the air is about to move.
func fly(sword: Sword, dt: float) -> void:
	if not sword.hot or Perk.RETURN not in kits[sword.owner]:
		return
	var trip := _trip(sword)
	var body := _body(sword.owner)
	if sword.by != sword.owner or body.hp <= 0:
		# Somebody has sent it back, or there's nobody to come back to. So it flies like any other.
		if trip.homing:
			trip.homing = false
			_fit(sword, kits[sword.owner])
		return
	if not trip.homing:
		if sword.age < OUT:
			return
		_turn_home(sword)
	var way := sword.stage.delta(sword.pos, body.center()).normalized()
	sword.velocity = sword.velocity.move_toward(way * sword.speed, PULL * dt)


## A deadly sword has run into something here, and [param normal] is the way out of it, or nothing if it has come down onto
## a canyon that lies on its back. Return true if it flies on.
func rock(sword: Sword, at: Vector2, normal: Vector2) -> bool:
	var kit := kits[sword.owner]
	var trip := _trip(sword)
	var stage := sword.stage
	var hard := stage.ground.at(stage.wrap_point(at - normal * 4.0)) >= Arena.Ground.BEDROCK
	if Perk.PIERCE in kit and normal and not hard and sword.age <= sword.straight:
		var ahead := stage.wrap_point(at + sword.way * AHEAD)
		if stage.dig(ahead, sword.hole, Arena.Ground.MAKE_WAY, sword.by):
			_bout().event.emit(&"dig", sword.by, -1, ahead, roundi(sword.hole))
		elif not stage.ground.hits(Rect2(ahead, Vector2.ZERO).grow(AHEAD)):
			sword.pos = stage.wrap_point(sword.pos + sword.way * ROOF)
		return true
	if Perk.BOUNCE in kit and trip.bounces < (SPARE_BOUNCES if sword.spare else BOUNCES) and not trip.homing:
		trip.bounces += 1
		if normal:
			sword.velocity = sword.velocity.bounce(normal)
			sword.way = sword.velocity.normalized()
			sword.pos = stage.wrap_point(sword.pos + normal * 2.0)
			# The way ahead of it is as long as it was at first.
			sword.go(Sword.State.FLYING)
		else:
			Slopes.skip(sword, trip.bounces)
		_bout().event.emit(&"ricochet", sword.owner, -1, at, trip.bounces)
		return true
	if sword.spare and Perk.RETURN in kit and not trip.homing and _body(sword.owner).hp > 0:
		# An extra one would be gone if it stuck, so it turns round right there.
		_turn_home(sword)
		sword.velocity = stage.delta(sword.pos, _body(sword.owner).center()).normalized() * sword.speed
		return true
	return false


## A sword has stuck in something.
func land(sword: Sword) -> void:
	var trip := _trip(sword)
	if trip.homing:
		# Something was in its way home. It starts again as soon as nothing is.
		trip.homing = false
		_fit(sword, kits[sword.owner])
	if trip.loaded and Perk.BLAST in kits[sword.owner]:
		trip.loaded = false
		# In front of what it's stuck in, or the rock would swallow it all.
		fuses.append(Fuse.new(sword, sword.stage.wrap_point(sword.point() - sword.way * (sword.hole + 6.0)),
			BLAST * (GIANT_BLAST if Perk.GIANT in kits[sword.owner] else 1.0)))
		_bout().event.emit(&"hum", sword.by, -1, fuses[-1].at, roundi(fuses[-1].reach))


## A sword has knocked somebody out, with a slash or in the air.
func cut(_sword: Sword, _rival: Fighter) -> void:
	pass


## This sword of somebody's has just been knocked out of their hand, instead of them.
func disarm(_body_: Fighter, _sword: Sword, _by: Fighter) -> void:
	pass


## Someone has their sword back.
func fetch(_body_: Fighter, sword: Sword) -> void:
	_trips.erase(sword)
	_fit(sword, kits[sword.owner])


func dash(_body_: Fighter) -> void:
	pass


func jump(_body_: Fighter) -> void:
	pass


## Someone has jumped on a rival's head.
func stomp(_body_: Fighter, _rival: Fighter) -> void:
	pass


func punch(_body_: Fighter, _rival: Fighter) -> void:
	pass


## Someone has pressed Throw while their sword is away. Return true if that did something.
func whistle(_body_: Fighter) -> bool:
	return false


## A sword, a fist or a pair of boots is about to get somebody. [param _how] is slash, sword, blast, punch or stomp. Return
## true if it doesn't count.
func struck(_body_: Fighter, _by: Fighter, _how: StringName) -> bool:
	return false


# --- Once a tick ---------------------------------------------------------------------------------


## Everything that goes on by itself, after everyone's swords have moved.
func step(dt: float) -> void:
	if not _match:
		return
	_burn_down(dt)
	_come_home()
	_tidy()
	if _bout().phase == Series.Phase.PLAY:
		_offer(dt)


## The same while everybody waits for the round to start.
func wait(dt: float) -> void:
	if _match:
		_offer(dt)


func _trip(sword: Sword) -> Trip:
	return _trips.get_or_add(sword, Trip.new())


func _set_out(sword: Sword) -> void:
	_trips[sword] = Trip.new()
	_trips[sword].loaded = true


func _turn_home(sword: Sword) -> void:
	_trip(sword).homing = true
	# Nothing pulls it down on its way.
	sword.straight = INF
	_bout().event.emit(&"recall", sword.owner, -1, sword.pos, 0)


# A sword that's stuck starts for its owner as soon as nothing is in the way. Extra ones that get there are gone.
func _come_home() -> void:
	var bout := _bout()
	for sword: Sword in bout.swords.duplicate():
		if sword.in_hand() or Perk.RETURN not in kits[sword.owner]:
			continue
		var body := _body(sword.owner)
		if sword.spare:
			if _trip(sword).homing and sword.distance(body.gap) <= Sword.FETCH:
				bout.swords.erase(sword)
			continue
		if sword.state != Sword.State.STUCK or sword.age < PAUSE or body.hp <= 0 or body.daze > 0.0 or _hums(sword):
			continue
		var from := sword.stage.wrap_point(sword.pos - sword.way * sword.length * 0.5)
		var gap := sword.stage.delta(from, body.center())
		if Perk.PIERCE not in kits[sword.owner] and sword.stage.shot_cover(from, gap, 3.0).fraction <= 1:
			continue
		sword.fly(from, gap.normalized())
		_turn_home(sword)


func _hums(sword: Sword) -> bool:
	return fuses.any(func(fuse: Fuse) -> bool: return fuse.sword == sword)


func _burn_down(dt: float) -> void:
	for fuse: Fuse in fuses.duplicate():
		fuse.left -= dt
		if fuse.left <= 0.0:
			fuses.erase(fuse)
			_blow_up(fuse)


# It gets every rival of whoever threw it who's near enough, with no rock in between. Everybody else only flies.
func _blow_up(fuse: Fuse) -> void:
	var bout := _bout()
	var stage := bout.arena
	var sword := fuse.sword
	bout.event.emit(&"boom", sword.by, -1, fuse.at, roundi(fuse.reach))
	for body: Fighter in bout.fighters:
		if body.hp <= 0 or body.gap(fuse.at) > fuse.reach:
			continue
		var gap := stage.delta(fuse.at, body.center())
		var way := gap.normalized() if gap else Vector2(0, -stage.down)
		if body.side == bout.side_of(sword.by):
			body.fling(way * FLING)
		elif bout.phase == Series.Phase.PLAY and stage.shot_cover(fuse.at, gap).fraction > 1:
			bout.cut(sword, body, &"blast", way)
	var hole := fuse.reach * CRATER
	if stage.dig(fuse.at, hole, Arena.Ground.YIELD, sword.by):
		bout.event.emit(&"dig", sword.by, -1, fuse.at, roundi(hole))


func _tidy() -> void:
	var bout := _bout()
	for sword: Sword in _trips.keys():
		if sword not in bout.swords:
			_trips.erase(sword)
	for body: Fighter in bout.fighters:
		# It's always the one in their hand that they use.
		if body.other and body.other.in_hand() and not body.sword.in_hand():
			_swap(body)


# --- The prize -----------------------------------------------------------------------------------


func _shuffle(pool: int) -> void:
	for perk: int in NAMES.size():
		if pool & (1 << perk):
			_deck.insert(_dice.randi_range(0, _deck.size()), perk)


# Nobody has taken it, so it's the next to come up again.
func _put_back() -> void:
	if prize:
		_deck.push_front(prize.perk)
	prize = null


func _offer(dt: float) -> void:
	var bout := _bout()
	if not bout.rules.perks or bout.arena.turn:
		return
	if not bout.timed and bout.fighters.any(func(body: Fighter) -> bool: return body.hp <= 0):
		# Whoever is out must not miss anything.
		_put_back()
		return
	if _world != bout.arena.world:
		# There's other ground here now. On its back it's still the same.
		var stays := Rules.World.TILT in [_world, bout.arena.world] and Rules.World.NORMAL in [_world, bout.arena.world]
		_world = bout.arena.world
		if not stays:
			if prize:
				_to_come += 1
				_next_in = FIRST
			_put_back()
			_searching = false
	if prize:
		_hold_out(dt)
		return
	if _to_come <= 0:
		return
	_next_in -= dt
	if _next_in > LOOK:
		return
	if not _searching:
		_look_for_place()
	if not _scout() or _next_in > 0.0:
		return
	_searching = false
	prize = Prize.new(_place, _deal(_neediest()))
	if not bout.timed:
		_to_come -= 1
	bout.event.emit(&"prize", -1, -1, prize.center(bout.arena.down), prize.perk)


func _hold_out(dt: float) -> void:
	var bout := _bout()
	var stage := bout.arena
	prize.age += dt
	if stage.world != Rules.World.TILT:
		stage.settle(prize, dt)
	if bout.edge > 0 and (prize.pos.x <= bout.edge + HOVER or prize.pos.x >= stage.width - bout.edge - HOVER):
		_put_back()
		return
	var taker := _taker()
	if not taker or bout.phase != Series.Phase.PLAY:
		return
	var perk := prize.perk
	prize = null
	_next_in = NEXT
	give(taker.id, perk)


# Whoever is closest. A seeded order keeps a tie fair. Nobody can be knocked into it.
func _taker() -> Fighter:
	var bout := _bout()
	var nearest: Fighter
	var best := INF
	var middle := prize.center(bout.arena.down)
	for i: int in bout.fighters.size():
		var body := bout.fighters[(i + bout.arena.map_seed) % bout.fighters.size()]
		var gap := body.gap(middle)
		if prize.ready() and body.hp > 0 and body.daze <= 0.0 and gap < best and (gap <= TAKE or body.grabs(middle)):
			nearest = body
			best = gap
	return nearest


# The next one that whoever is behind doesn't have yet. Each is there only once until all of them are out.
func _deal(needy: Fighter) -> Perk:
	if _deck.is_empty():
		_shuffle(_bout().rules.perks)
	var chosen := _deck[0]
	for perk: int in _deck:
		if not needy or perk not in kits[needy.id]:
			chosen = perk
			break
	_deck.erase(chosen)
	return chosen as Perk


# Whoever has won least, and of those whoever carries least. Someone with a full kit has nothing to gain, so they only count if
# everybody's is. Nobody if two are level.
func _neediest() -> Fighter:
	var bout := _bout()
	var least: Fighter
	var level := false
	var hungry := bout.fighters.any(func(body: Fighter) -> bool: return body.hp > 0 and kits[body.id].size() < MOST)
	for body: Fighter in bout.fighters:
		if body.hp <= 0 or (hungry and kits[body.id].size() >= MOST):
			continue
		var gap := 0 if not least else bout.scores[body.side] - bout.scores[least.side]
		if least and not gap:
			gap = kits[body.id].size() - kits[least.id].size()
		if not least or gap < 0:
			least = body
			level = false
		elif not gap:
			level = true
	return null if level else least


func _look_for_place() -> void:
	var stage := _bout().arena
	_searching = true
	_spots = PackedInt32Array()
	_walks.clear()
	_best = -INF
	_place = stage.heart
	if stage.world == Rules.World.TILT:
		return
	var ways := stage.paths()
	for body: Fighter in _bout().fighters:
		if body.hp > 0:
			_walks[body.id] = Walk.new(ways, ways.node_at(body.center()), false, true)
	_spots.resize(ways.tough.size())
	for node: int in _spots.size():
		_spots[node] = node


# Work out some more of how long everybody takes to each place on the map, and then which of those is best. Returns whether
# that's all of it.
func _scout() -> bool:
	var bout := _bout()
	var stage := bout.arena
	var needy := _neediest()
	if stage.world == Rules.World.TILT:
		# There's nothing in anybody's way, so any place will do and the straight line counts.
		for i: int in GUESSES:
			var place := Vector2(_dice.randf() * stage.width, Arena.TOP + _dice.randf() * stage.height)
			var costs: Dictionary[int, float] = {}
			for body: Fighter in bout.fighters:
				if body.hp > 0:
					costs[body.id] = stage.delta(place, body.center()).length() / Paths.STEP * Paths.SIDE
			_weigh(place, costs, needy)
		return true
	for id: int in _walks:
		if not _walks[id].done:
			_walks[id].done = _walks[id].advance(BITE)
			return false
	var ways := stage.paths()
	for i: int in mini(CHECKS, _spots.size()):
		var node := _spots[-1]
		_spots.resize(_spots.size() - 1)
		if not _open_floor(ways, node):
			continue
		var costs: Dictionary[int, float] = {}
		for id: int in _walks:
			costs[id] = _walks[id].cost[node]
		_weigh(ways.point(node) + Vector2(0, Paths.STEP * 0.5 * stage.down), costs, needy)
	return _spots.is_empty()


# Whether there's level ground at a step and on both sides of it, with room over it for a prize to hang.
static func _open_floor(ways: Paths, node: int) -> bool:
	var column := node % ways.columns
	var row := node - column
	for aside: int in [-1, 0, 1]:
		var step := row + posmod(column + aside, ways.columns)
		if ways.tough[step] or ways.height[step] or ways.tough[posmod(step - ways.down * ways.columns, ways.tough.size())]:
			return false
	return true


# The best place is where whoever is behind gets there just a little before anyone else. If nobody is behind, everyone
# should be there at about the same time.
func _weigh(place: Vector2, costs: Dictionary[int, float], needy: Fighter) -> void:
	var bout := _bout()
	if bout.edge > 0 and absf(place.x - bout.arena.width * 0.5) > bout.arena.width * 0.5 - bout.edge - 60.0:
		return
	var mine := INF
	var others: Array[float] = []
	for id: int in costs:
		if needy and id == needy.id:
			mine = costs[id]
		else:
			others.append(costs[id])
	others.sort()
	if others.is_empty():
		return
	var closest := minf(mine, others[0])
	var off := absf(others[0] - mine - LEAD) if needy else others[mini(1, others.size() - 1)] - others[0]
	# Any of the good ones will do, so it isn't always the same.
	var worth := -off - maxf(0.0, NEAR - closest) * 2.0 - maxf(0.0, closest - FAR) - _dice.randf() * 60.0
	if closest < Paths.NONE and worth > _best:
		_best = worth
		_place = place