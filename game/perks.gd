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
	"COMES BACK BY ITSELF. THROW AGAIN TO CALL IT.",
	"BOUNCES THREE TIMES, TOWARDS SOMEBODY.",
	"NOTHING STOPS IT BUT BLUE ROCK.",
	"BLOWS UP WHERE IT STICKS. THROW AGAIN TO SET IT OFF.",
]
## The button that shows what each of them does, as its row in Bindings.ACTIONS: 4 is for slashing and 6 for throwing. Two
## swords speak for themselves.
const BUTTONS: Array[int] = [4, -1, 4, 6, 6, 6, 6, 6]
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
const TWIN_REST := 0.85
# How far apart three fly, and how much wider all of them slash.
const SPREAD := 0.2
const FORK_ARC := 1.25
# How long one flies out before it turns round in the air, how long it sticks before it starts for home, how hard it's
# pulled there, and how much faster than on its way out it gets.
const OUT := 0.36
const PAUSE := 0.16
const PULL := 6500.0
const HOME := 1.15
# One that somebody has knocked out of their hand lies there for this long before it comes back. Whoever runs for it is faster.
const LOST_PAUSE := 1.7
const BOUNCES := 3
# An extra one only bounces once, or the air would be full of them.
const SPARE_BOUNCES := 1
# It gets this much faster with each of them, unless it skips over the ground.
const BOUNCY := 1.12
# How far each of them turns it towards somebody it can see from there, and how far away they may be.
const SEEK := 0.9
const SIGHT := 520.0
# If there's nobody, it comes back to its owner from up to this far aside, like a ball off a wall.
const HOMEWARD := 1.4
# A needle is faster, and longer than an ordinary beam.
const NEEDLE_SPEED := 1.2
const NEEDLE_REACH := 1.25
# How much bigger a hole it makes on its way through rock, and how far that's ahead of its point. A roof has no holes, so it
# comes out on the other side.
const BORE := 1.6
const AHEAD := 8.0
const ROOF := 28.0
## How long it hums before it blows up, and how far that reaches. A giant one gets further.
const FUSE := 0.35
const BLAST := 72.0
const GIANT_BLAST := 1.3
const CRATER := 0.65
# How fast that throws whoever it doesn't hurt.
const FLING := 820.0

# The first prize comes up right after GO, once all the free ones are out. The next one comes this long after somebody has
# taken it, and there are only this many, unless people come back in.
const PRIZES := 2
const NEXT := 5.0
const FIRST := 1.0
# From the second round on, some get one for free while everybody waits for GO. How long after the map has opened each of them
# does: with the wooden blocks that count down, see game/sound.gd.
const GIFTS: Array[float] = [0.15, 0.36, 0.51, 0.69]
## How far above the floor a prize hangs, how close somebody has to come, and how long everybody can see it first.
const HOVER := 24.0
const TAKE := 20.0
const SHOWN := 0.4
# How much sooner than anyone else whoever is behind gets to a prize, in the tenths of a step that paths are measured in.
# A second is about 200 of those. And how close to somebody and how far from everybody it shouldn't come up.
const LEAD := 100.0
# How much more that is for every power-up that somebody else has more than they do.
const SHARE := 100.0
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
	# Nobody has thrown it: it was knocked out of their hand.
	var lost := true
	# Where rock was last in its way.
	var met := Vector2.INF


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
# Who gets one for free this round, and how many of them have theirs already.
var _gifts: Array[int] = []
var _given := 0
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
	_gifts.clear()
	_given = 0
	if bout.map > 1:
		_gifts = _poorest()
	_world = bout.arena.world
	_searching = false
	for body: Fighter in bout.fighters:
		outfit(body)


## Whether somebody's sword will be back in a moment without them doing anything.
func brings_back(body: Fighter) -> bool:
	return body.has(Perk.RETURN) and _trips.has(body.sword) and not _trips[body.sword].lost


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
		sword.speed *= NEEDLE_SPEED
		sword.reach *= NEEDLE_REACH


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
	sword.velocity = sword.velocity.move_toward(way * sword.speed * HOME, PULL * dt)


## A deadly sword has run into something here, and [param normal] is the way out of it, or nothing if it has come down onto
## a canyon that lies on its back. Return true if it flies on.
func rock(sword: Sword, at: Vector2, normal: Vector2) -> bool:
	var kit := kits[sword.owner]
	var trip := _trip(sword)
	var stage := sword.stage
	# If it's still where it was when it last met something, there's no way through.
	var stopped := sword.pos.distance_to(trip.met) < 1.0
	trip.met = sword.pos
	if Perk.PIERCE in kit and normal and not stopped and not _is_bedrock(stage, at, sword.way) and sword.age <= sword.straight:
		var ahead := stage.wrap_point(at + sword.way * AHEAD)
		if stage.dig(ahead, sword.hole, Arena.Ground.MAKE_WAY, sword.by):
			_bout().event.emit(&"dig", sword.by, -1, ahead, roundi(sword.hole))
		elif not stage.ground.hits(Rect2(ahead, Vector2.ZERO).grow(AHEAD)):
			sword.pos = stage.wrap_point(sword.pos + sword.way * ROOF)
		return true
	if _bounces(sword):
		_ricochet(sword, at, normal)
		return true
	if sword.spare and _comes_back(sword) and not trip.homing:
		# An extra one would be gone if it stuck, so it turns round right there.
		_turn_home(sword, true)
		return true
	return false


## A sword in the air has knocked another one out of somebody's hand. Return true if it flies on instead of dropping there.
func rebound(sword: Sword, rival: Fighter) -> bool:
	if Perk.PIERCE in kits[sword.owner]:
		return true
	if _bounces(sword):
		var normal := sword.stage.delta(rival.center(), sword.pos).normalized()
		_ricochet(sword, sword.pos, normal if normal.dot(sword.velocity) < 0.0 else -sword.velocity.normalized())
		return true
	if _comes_back(sword):
		if not _trip(sword).homing:
			_turn_home(sword, true)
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
		fuses.append(Fuse.new(sword, sword.stage.wrap_point(sword.point() - sword.way * (sword.hole + 6.0)), _reach_of_blast(sword)))
		_bout().event.emit(&"hum", sword.by, -1, fuses[-1].at, roundi(fuses[-1].reach))


## A sword has knocked somebody out, with a slash or in the air.
func cut(_sword: Sword, _rival: Fighter) -> void:
	pass


## This sword of somebody's has just been knocked out of their hand, instead of them.
func disarm(body: Fighter, sword: Sword, _by: Fighter) -> void:
	# Careful whom you disarm: what one of these does when it's thrown, it does now as well.
	if not body.has(Perk.BLAST) and not body.has(Perk.BOUNCE):
		return
	_set_out(sword)
	_trip(sword).lost = true
	if body.has(Perk.BOUNCE):
		var way := sword.velocity.normalized()
		if sword.stage.lies:
			# Past whoever did it. Otherwise it flies up and over them.
			way = way.rotated(1.0 if body.id % 2 else -1.0)
		sword.fly(sword.pos, way)


## Which of two swords that meet goes right through the other one, or null if they stop each other.
func stronger(one: Sword, other: Sword) -> Sword:
	var first := Perk.PIERCE in kits[one.owner]
	if first == (Perk.PIERCE in kits[other.owner]):
		return null
	return one if first else other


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
func whistle(body: Fighter) -> bool:
	var did := false
	for sword: Sword in _bout().swords.duplicate():
		if sword.owner != body.id or sword.by != body.id or not sword.hot:
			continue
		var trip := _trip(sword)
		if body.has(Perk.BLAST) and trip.loaded:
			# Right where it is.
			trip.loaded = false
			_blow_up(Fuse.new(sword, sword.pos, _reach_of_blast(sword)))
			did = true
			if not body.has(Perk.RETURN):
				sword.drop()
		if body.has(Perk.RETURN) and not trip.homing and not trip.lost:
			_turn_home(sword, true)
			did = true
	return did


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
	_trips[sword].lost = false


# Whether the first rock ahead of here is the kind that never breaks.
static func _is_bedrock(stage: Arena, at: Vector2, way: Vector2) -> bool:
	for step: int in range(1, 9):
		var found := stage.ground.at(stage.wrap_point(at + way * step * 2.0))
		if found:
			return found >= Arena.Ground.BEDROCK
	return false


# Whether it bounces off whatever it hits next.
func _bounces(sword: Sword) -> bool:
	var trip := _trip(sword)
	return Perk.BOUNCE in kits[sword.owner] and trip.bounces < (SPARE_BOUNCES if sword.spare else BOUNCES) and not trip.homing


func _ricochet(sword: Sword, at: Vector2, normal: Vector2) -> void:
	var trip := _trip(sword)
	trip.bounces += 1
	if normal:
		sword.velocity = sword.velocity.bounce(normal)
		sword.pos = sword.stage.wrap_point(sword.pos + normal * 2.0)
		# The way ahead of it is as long as it was at first.
		sword.go(Sword.State.FLYING)
		sword.speed *= BOUNCY
	else:
		Slopes.skip(sword, trip.bounces)
	sword.steer(_seek(sword, normal != Vector2.ZERO))
	_bout().event.emit(&"ricochet", sword.owner, -1, at, trip.bounces)


# Which way it goes from here: on, or a little to the side if there's somebody it can see. If not, it may come back.
func _seek(sword: Sword, may_return: bool) -> Vector2:
	var bout := _bout()
	var way := sword.velocity.normalized()
	var best := way
	var least := SEEK
	for body: Fighter in bout.fighters:
		if body.hp <= 0 or body.side == bout.side_of(sword.by) or sword.has_cut(body.id):
			continue
		var gap := sword.stage.delta(sword.pos, body.center())
		var off := absf(way.angle_to(gap))
		if off < least and gap.length() < SIGHT and sword.stage.shot_cover(sword.pos, gap, 3.0).fraction > 1:
			least = off
			best = gap.normalized()
	if best == way and may_return and sword.by == sword.owner and not sword.spare and _body(sword.owner).hp > 0:
		var gap := sword.stage.delta(sword.pos, _body(sword.owner).center())
		if absf(way.angle_to(gap)) < HOMEWARD and gap.length() < SIGHT and sword.stage.shot_cover(sword.pos, gap, 3.0).fraction > 1:
			best = gap.normalized()
	return best


# Whether it has somebody to come back to. One that somebody has sent back belongs to them until it sticks.
func _comes_back(sword: Sword) -> bool:
	return Perk.RETURN in kits[sword.owner] and sword.by == sword.owner and _body(sword.owner).hp > 0


func _turn_home(sword: Sword, at_once := false) -> void:
	_trip(sword).homing = true
	# Nothing pulls it down on its way.
	sword.straight = INF
	if at_once:
		sword.velocity = sword.stage.delta(sword.pos, _body(sword.owner).center()).normalized() * sword.speed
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
		if sword.state != Sword.State.STUCK or sword.age < (LOST_PAUSE if _trip(sword).lost else PAUSE) or body.hp <= 0 or body.daze > 0.0 or _hums(sword):
			continue
		var from := sword.stage.wrap_point(sword.pos - sword.way * sword.length * 0.5)
		var gap := sword.stage.delta(from, body.center())
		if Perk.PIERCE not in kits[sword.owner] and sword.stage.shot_cover(from, gap, 3.0).fraction <= 1:
			continue
		sword.fly(from, gap.normalized())
		_turn_home(sword)


func _reach_of_blast(sword: Sword) -> float:
	return BLAST * (GIANT_BLAST if Perk.GIANT in kits[sword.owner] else 1.0)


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
	if _given < _gifts.size() and (bout.phase != Series.Phase.READY or bout.clock >= GIFTS[_given]):
		var lucky := _gifts[_given]
		_given += 1
		give(lucky, _deal(_body(lucky)))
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


# Everybody who has nothing. If everybody has something, one of those who have the fewest, and of those who have won least.
func _poorest() -> Array[int]:
	var bout := _bout()
	var poor: Array[int] = []
	var least := [0, 0]
	for body: Fighter in bout.fighters:
		var rank := [kits[body.id].size(), 0 if not kits[body.id] else bout.scores[body.side]]
		if not poor or rank < least:
			poor.clear()
			least = rank
		if rank == least:
			poor.append(body.id)
	if not least[0]:
		return poor
	if least[0] >= MOST or poor.size() == bout.fighters.size():
		return []
	return [poor[_dice.randi_range(0, poor.size() - 1)]]


# Whoever carries least, and of those whoever has won least, so that nobody goes a whole match with an ordinary sword. Someone
# with a full kit has nothing to gain, so they only count if everybody's is. Nobody if two are level.
func _neediest() -> Fighter:
	var bout := _bout()
	var least: Fighter
	var level := false
	var hungry := bout.fighters.any(func(body: Fighter) -> bool: return body.hp > 0 and kits[body.id].size() < MOST)
	for body: Fighter in bout.fighters:
		if body.hp <= 0 or (hungry and kits[body.id].size() >= MOST):
			continue
		var gap := 0 if not least else kits[body.id].size() - kits[least.id].size()
		if least and not gap:
			gap = bout.scores[body.side] - bout.scores[least.side]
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


# How much sooner they should get to it than anybody else.
func _lead_of(needy: Fighter) -> float:
	var most := 0
	for body: Fighter in _bout().fighters:
		if body.hp > 0:
			most = maxi(most, kits[body.id].size())
	return LEAD + SHARE * (most - kits[needy.id].size())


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
	var off := absf(others[0] - mine - _lead_of(needy)) if needy else others[mini(1, others.size() - 1)] - others[0]
	# Any of the good ones will do, so it isn't always the same.
	var worth := -off - maxf(0.0, NEAR - closest) * 2.0 - maxf(0.0, closest - FAR) - _dice.randf() * 60.0
	if closest < Paths.NONE and worth > _best:
		_best = worth
		_place = place