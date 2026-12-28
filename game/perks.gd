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

enum Perk { DOUBLE, TWIN, GIANT, SPLIT, HOOK, BOUNCE, PIERCE, BLAST }

const NAMES: Array[String] = ["DOUBLE", "TWIN", "GIANT", "SPLIT", "HOOK", "BOUNCE", "PIERCE", "BLAST"]
const HINTS: Array[String] = [
	"HITS IN FRONT AND BEHIND. SPINS WHEN THROWN.",
	"TWO SWORDS. THROW ONE, KEEP ONE.",
	"HUGE. HITS FROM FAR AWAY, SWINGS SLOWLY.",
	"ONE THROW IS THREE.",
	"HOLD THROW TO FLY TO YOUR SWORD, RIGHT THROUGH PEOPLE.",
	"BOUNCES THREE TIMES, TOWARDS SOMEBODY.",
	"NO WALL STOPS IT BUT BLUE ROCK.",
	"BLOWS UP WHERE IT STICKS. TAP THROW TO SET IT OFF.",
]
## The button that shows what each of them does, as its row in Bindings.ACTIONS: 4 is for slashing and 6 for throwing. Two
## swords speak for themselves.
const BUTTONS: Array[int] = [4, -1, 4, 6, 6, 6, 6, 6]
## How many somebody can carry. One more pushes out the oldest.
const MOST := 3
## The ways a prize can turn the canyon, in the order of their bits in the rules, and what people read about each of them.
const TURNS: Array[Rules.World] = [Rules.World.TILT, Rules.World.ROLL, Rules.World.SWING]
const TURN_NAMES: Array[String] = ["TILT", "ROLL", "SWING"]
const TURN_HINTS: Array[String] = [
	"THE CANYON FALLS ONTO ITS BACK, OR GETS UP AGAIN.",
	"THE CANYON TIPS OVER, OR TIPS BACK.",
	"THE CANYON TURNS TO ITS OTHER SIDE, OR TURNS BACK.",
]

# A double one hits all round. Thrown it spins, so it's as wide as it's long, and it's slower.
const SPIN_EDGE := 3.4
const SPIN_SPEED := 0.8
# How much further a giant one gets, how much bigger it is in the air, and how much slower it is to swing and to fly.
const GIANT_REACH := 1.55
const GIANT_SIZE := 1.7
const GIANT_PACE := 0.55
const GIANT_REST := 1.6
const GIANT_SPEED := 0.85
# How far apart three fly, and how much wider and further all of them slash. The two on the sides are this short.
const SPREAD := 0.16
const FORK_ARC := 1.45
const FORK_REACH := 1.15
const PRONG := 0.6
# How fast a hook pulls whoever it belongs to, at first and at most, and how much faster every second. Rock makes way for them, this
# wide, if they'd get less than this share of the way past it. If they haven't come any closer for this long, it comes to them instead.
const PULLS := Vector2(450.0, 1100.0)
const PULLS_MORE := 3300.0
const TUNNEL := 24.0
const SCRAPES := 0.5
const HELD_UP := 0.1
const BOUNCES := 3
# It gets this much faster with each of them, unless it skips over the ground.
const BOUNCY := 1.12
# How far each of them turns it towards somebody it can see from there, and how far away they may be.
const SEEK := 0.9
const SIGHT := 520.0
# If there's nobody, it goes for its owner from up to this far aside, like a ball off a wall.
const HOMEWARD := 1.4
# A needle is faster, and longer than an ordinary beam. Nothing stops it, so it drops this much sooner, or it would be too
# far away to fetch.
const NEEDLE_SPEED := 1.2
const NEEDLE_REACH := 1.25
const NEEDLE_DROPS := 0.7
# How much bigger a hole it makes on its way through rock, and how far that's ahead of its point. A roof has no holes, so it
# comes out on the other side.
const BORE := 1.6
const AHEAD := 8.0
const ROOF := 28.0
# Once it hasn't met any rock for this far it's through, and one that also bounces turns to somebody it can see from there.
const THROUGH := 40.0
## How long it hums before it blows up, and how far that reaches. One that somebody has lost hums for longer, so that whoever
## knocked it away can get out of there.
const FUSE := 0.35
const FUSE_LOST := 0.8
const BLAST := 80.0
const GIANT_BLAST := 1.3
# The two on the sides of one that splits make a small one each.
const POP := 40.0
const CRATER := 0.65
# How fast that throws whoever it doesn't hurt.
const FLING := 820.0

# The first prize comes up right after GO, once all the free ones are out. The next one comes this long after somebody has
# taken it, and there are only this many, unless people come back in.
const PRIZES := 2
const NEXT := 5.0
const FIRST := 1.0
# Whoever has lost a round gets one for free while everybody waits for the next GO. How long after the map has opened each of them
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
# How far it keeps from the round stones, the launch pads and whatever else stands about, so that neither hides the other.
const APART := 64.0
# Where in the picture one may come up, in screen pixels, so that neither an edge nor the score hides any of it.
const IN_SIGHT := Rect2(48, 72, 1184, 600)
# How long before it comes up the search for its place begins, how many steps of everybody's ways it works out in a tick, how
# many places it weighs in one, and how many it tries where no paths lead.
const LOOK := 1.0
const BITE := 400
const CHECKS := 400
const GUESSES := 60
# How many prizes are for a sword before the first one that turns the canyon, and how many between two of those.
const FIRST_TURN := Vector2i(2, 3)
const NEXT_TURN := Vector2i(2, 4)
# How long after the map has opened that one comes up if it's the first prize there: once people have found their feet, so that
# they see it coming.
const FIRST_CARD := 2.5
# How long the canyon has to have been as it is before one of those comes up, so that people get to fight there, and how much
# time there has to be left then. One that nobody has taken goes away again once there's less than the last of these.
const STEADY := 7.0
const WORTH_IT := 10.0
const TOO_LATE := 5.0


## Something for whoever gets there first: a power-up for their sword, or a turn of the canyon for everybody.
class Prize:
	extends Arena.Drop

	var perk: Perk
	## What it turns the canyon to, or back from. Then the power-up doesn't count. NORMAL if it's for a sword.
	var world: Rules.World
	var age := 0.0

	func _init(point: Vector2, inside: Perk, turning := Rules.World.NORMAL) -> void:
		pos = point
		perk = inside
		world = turning

	func center(down := 1.0) -> Vector2:
		return pos - Vector2(0, HOVER * down)

	func ready() -> bool:
		return age >= SHOWN


# What a sword that has left its owner's hand has been through.
class Trip:
	var bounces := 0
	# It hasn't blown up yet since it was thrown.
	var loaded := false
	# Nobody has thrown it: it was knocked out of their hand.
	var lost := true
	# The beams on its sides have flown off.
	var split := false
	# Where rock was last in its way, and whether it has gone through some since it last turned.
	var met := Vector2.INF
	var dug := false


## A sword that's about to blow up, where it has stuck.
class Fuse:
	var sword: Sword
	var at: Vector2
	var left := FUSE
	var whole := FUSE
	var reach: float

	func _init(what: Sword, where: Vector2, how_far: float) -> void:
		sword = what
		at = where
		reach = how_far


# Somebody on the way to their sword: how fast they are by now, how close to it they've got, and how long ago that was.
class Ride:
	var body: Fighter
	var pace := PULLS.x
	var near := INF
	var stuck := 0.0

	func _init(who: Fighter) -> void:
		body = who


# How long somebody takes to everywhere.
class Walk:
	extends Paths.Search

	var done := false


## What everyone carries, the oldest first, by player. It lasts until the match is over.
var kits: Dictionary[int, Array] = {}
var prize: Prize
## Who gets which one for the next round because they've lost this one, as player and power-up, until they have it.
var presents: Array[Vector2i] = []
var fuses: Array[Fuse] = []
var _rides: Array[Ride] = []
# The match holds on to this, so this can't hold on to the match.
var _match: WeakRef
var _dice := RandomNumberGenerator.new()
# The ones nobody has, in the order they'll come up.
var _deck: Array[int] = []
var _trips: Dictionary[Sword, Trip] = {}
var _to_come := 0
# How many of those have theirs already.
var _given := 0
var _next_in := 0.0
# The search for the next prize's place: whether it has begun, everybody's ways from where they are, the steps of the map that
# haven't been weighed yet, what stands about there, and the best so far.
var _searching := false
var _walks: Dictionary[int, Walk] = {}
var _spots := PackedInt32Array()
var _toys: Array[Vector2] = []
var _place: Vector2
var _best := -INF
var _world := Rules.World.NORMAL
# How long the canyon has been like that.
var _steady := STEADY
# What the next prize turns it to, how many have to be for a sword before one may, and whether that will be TILT or a quarter
# turn: they take turns. This has dice of its own, so it changes nothing about the others.
var _turning := Rules.World.NORMAL
var _swords_first := 0
var _tilts := true
var _whims := RandomNumberGenerator.new()


func _init(bout: Series = null) -> void:
	if not bout:
		return
	_match = weakref(bout)
	_dice.seed = bout.initial_seed ^ 0x51AB3
	_whims.seed = bout.initial_seed ^ 0x7C09D
	_swords_first = _whims.randi_range(FIRST_TURN.x, FIRST_TURN.y)
	_tilts = bout.rules.only_turns() or _whims.randf() < 0.5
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
	_rides.clear()
	_put_back()
	_to_come = PRIZES
	_given = 0
	_world = bout.arena.world
	_steady = STEADY
	_plan_next(FIRST)
	if _turning:
		_next_in = FIRST_CARD
	for body: Fighter in bout.fighters:
		outfit(body)


## This side has won the round, or nobody has if it's -1, and the match goes on. Everybody else gets a power-up for the next one, until
## they carry all they can. A round is over so soon that there's hardly time to race for them.
func console(won: int) -> void:
	presents.clear()
	if not _match:
		return
	for body: Fighter in _bout().fighters:
		if body.side != won and kits[body.id].size() < MOST and _lacks(body):
			presents.append(Vector2i(body.id, _deal(body)))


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
static func _fit(sword: Sword, kit: Array) -> void:
	var fresh := Sword.new(sword.owner, sword.stage)
	if Perk.DOUBLE in kit:
		fresh.arc = TAU
		fresh.edge *= SPIN_EDGE
		fresh.speed *= SPIN_SPEED
	if Perk.SPLIT in kit:
		fresh.arc *= FORK_ARC
		fresh.reach *= FORK_REACH
	if Perk.GIANT in kit:
		fresh.reach *= GIANT_REACH
		fresh.length *= GIANT_SIZE
		fresh.edge *= GIANT_SIZE
		fresh.hole *= GIANT_SIZE
		fresh.speed *= GIANT_SPEED
		fresh.pace *= GIANT_PACE
	if Perk.PIERCE in kit:
		fresh.hole *= BORE
		fresh.speed *= NEEDLE_SPEED
		fresh.straight *= NEEDLE_DROPS
		fresh.reach *= NEEDLE_REACH
	for value: StringName in [&"reach", &"arc", &"speed", &"straight", &"length", &"edge", &"hole", &"pace"]:
		sword.set(value, fresh.get(value))


func _swap(body: Fighter) -> void:
	var sword := body.sword
	body.sword = body.other
	body.other = sword


# --- What the match asks -------------------------------------------------------------------------


## Someone has started to slash. Their sword's [code]reach[/code] and [code]arc[/code] count from here on.
func slash(body: Fighter) -> void:
	if body.has(Perk.GIANT) and not body.sword.dark:
		body.sword.rest *= GIANT_REST


## A sword has just left its owner's hand, and hasn't moved yet.
func throw(sword: Sword) -> void:
	var bout := _bout()
	_set_out(sword)
	var kit := kits[sword.owner]
	if Perk.SPLIT not in kit:
		return
	_trip(sword).split = true
	# A double one has them at both ends.
	for lean: float in [-SPREAD, SPREAD] + ([PI - SPREAD, PI + SPREAD] if Perk.DOUBLE in kit else []):
		# These are only light. They cut, and that's all, or the air would be full of things that bounce, turn round and blow up.
		var extra := Sword.new(sword.owner, bout.arena)
		extra.spare = true
		_fit(extra, [Perk.GIANT] if Perk.GIANT in kit else [])
		extra.speed = sword.speed
		extra.length *= PRONG
		extra.hole *= PRONG
		extra.fly_beside(sword, lean)
		bout.swords.append(extra)


## What a sword that's out of its owner's hand looks like, as a kit for Blade: once it has been thrown, one that splits is only
## what's left in the middle.
func looks(sword: Sword) -> Array:
	var kit := kits[sword.owner]
	if sword.spare:
		return [Perk.GIANT] if Perk.GIANT in kit else []
	if _trips.has(sword) and _trips[sword].split:
		return kit.filter(func(perk: int) -> bool: return perk != Perk.SPLIT)
	return kit


## A sword in the air is about to move.
func fly(sword: Sword, _dt: float) -> void:
	if not sword.hot or sword.spare:
		return
	if sword.called:
		if Perk.PIERCE in kits[sword.owner]:
			_tunnel(sword, sword.pos, sword.velocity.normalized(), sword.hole)
		return
	var trip := _trip(sword)
	if trip.dug and sword.stage.delta(trip.met, sword.pos).length() > THROUGH:
		trip.dug = false
		_hunt(sword)


## A deadly sword has run into something here, and [param normal] is the way out of it, or nothing if it has come down onto
## a canyon that lies on its back. Return true if it flies on.
func rock(sword: Sword, at: Vector2, normal: Vector2) -> bool:
	if sword.spare:
		return false
	var kit := kits[sword.owner]
	var trip := _trip(sword)
	var stage := sword.stage
	# If it's still where it was when it last met something, there's no way through.
	var stopped := sword.pos.distance_to(trip.met) < 1.0
	trip.met = sword.pos
	if Perk.PIERCE in kit and normal and not stopped and not _is_bedrock(stage, at, sword.way) \
			and sword.age <= (sword.airtime if stage.rules.arc else sword.straight):
		var ahead := stage.wrap_point(at + sword.way * AHEAD)
		if stage.dig(ahead, sword.hole, Arena.Ground.MAKE_WAY, sword.by):
			_bout().event.emit(&"dig", sword.by, -1, ahead, roundi(sword.hole))
		elif not stage.ground.hits(Rect2(ahead, Vector2.ZERO).grow(AHEAD)):
			sword.pos = stage.wrap_point(sword.pos + sword.way * ROOF)
		# The rock doesn't slow it down, or it would come down in front of whoever is behind that.
		sword.pos = stage.wrap_point(sword.pos + sword.left)
		trip.dug = true
		return true
	if _bounces(sword):
		_ricochet(sword, at, normal)
		return true
	return false


## A sword in the air has knocked another one out of somebody's hand. Return true if it flies on instead of dropping there.
func rebound(sword: Sword, rival: Fighter) -> bool:
	if sword.spare:
		return false
	if Perk.PIERCE in kits[sword.owner]:
		_hunt(sword)
		return true
	if _bounces(sword):
		var normal := sword.stage.delta(rival.center(), sword.pos).normalized()
		_ricochet(sword, sword.pos, normal if normal.dot(sword.velocity) < 0.0 else -sword.velocity.normalized())
		return true
	return false


## A sword has stuck in something.
func land(sword: Sword) -> void:
	if sword.owner >= 0:
		_arrive(sword)
	if sword.golden:
		# It's anyone's from here on, so nobody's power-ups stay on it. Its point stays where it is.
		var size := sword.length
		_trips.erase(sword)
		_fit(sword, [])
		sword.pos = sword.stage.wrap_point(sword.pos + sword.way * (size - sword.length) * 0.5)


func _arrive(sword: Sword) -> void:
	var trip := _trip(sword)
	if Perk.BLAST not in kits[sword.owner]:
		return
	# In front of what it's stuck in, or the rock would swallow it all.
	var at := sword.stage.wrap_point(sword.point() - sword.way * (sword.hole + 6.0))
	if sword.spare:
		# At once, because three rings would be two too many.
		_blow_up(Fuse.new(sword, at, POP))
	elif trip.loaded:
		_light(sword, at, FUSE_LOST if trip.lost else FUSE)


## This sword of somebody's has just been knocked out of their hand, instead of them.
func disarm(body: Fighter, sword: Sword, _by: Fighter) -> void:
	# Careful whom you disarm: one that blows up still does. The golden one is nobody's by now.
	if sword.golden or not body.has(Perk.BLAST):
		return
	_set_out(sword)
	_trip(sword).lost = true


## Which of two swords that meet goes right through the other one, or null if they stop each other.
func stronger(one: Sword, other: Sword) -> Sword:
	var first := Perk.PIERCE in kits[one.owner]
	if first == (Perk.PIERCE in kits[other.owner]):
		return null
	return one if first else other


## Someone has their sword back. If it was about to blow up, it doesn't any more.
func fetch(_body_: Fighter, sword: Sword) -> void:
	_trips.erase(sword)
	_put_out(sword)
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


## Someone has pressed Throw while their sword is away, and let go of it again. Return true if that did something.
func whistle(body: Fighter) -> bool:
	var bout := _bout()
	var did := false
	for sword: Sword in bout.swords.duplicate():
		if not body.has(Perk.BLAST) or sword.owner != body.id or sword.by != body.id or sword.spare or not sword.hot:
			continue
		var trip := _trip(sword)
		if trip.loaded or hums(sword):
			# Right where it is.
			trip.loaded = false
			_put_out(sword)
			_blow_up(Fuse.new(sword, sword.pos, _reach_of_blast(sword)))
			sword.drop()
			did = true
	if did or not body.has(Perk.HOOK):
		return did
	# Whoever would rather stay where they are can have it come to them.
	for sword: Sword in [body.sword, body.other]:
		if sword and sword.thrown and not sword.called and not (sword.hot and sword.by != body.id):
			bout.recall(sword)
			did = true
	return did


## Whether this sword takes whoever calls it to where it is, instead of coming to them.
func pulls(body: Fighter, sword: Sword) -> bool:
	if not body.has(Perk.HOOK):
		return false
	if not body.tow:
		body.hitch(sword)
		_rides.append(Ride.new(body))
		_bout().event.emit(&"hook", body.id, -1, body.center(), 0)
	return true


## Somebody has called the sword they've thrown, and it's about to set out for them. Whatever it was up to is over.
func called(sword: Sword) -> void:
	_put_out(sword)
	_fit(sword, kits[sword.owner])


## A sword, a fist or a pair of boots is about to get somebody. [param how] is slash, sword, blast, punch or stomp. Return
## true if it doesn't count.
func struck(_body_: Fighter, _by: Fighter, _how: StringName, _sword: Sword = null) -> bool:
	return false


# --- Once a tick ---------------------------------------------------------------------------------


## Everything that goes on by itself, after everyone's swords have moved.
func step(dt: float) -> void:
	if not _match:
		return
	_burn_down(dt)
	_pull_along(dt)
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
	return Perk.BOUNCE in kits[sword.owner] and _trip(sword).bounces < BOUNCES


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
	_fly_on(sword, _seek(sword, normal != Vector2.ZERO))
	_bout().event.emit(&"ricochet", sword.owner, -1, at, trip.bounces)


# One that goes through things can't bounce off them. Behind them it turns to somebody it can see from there instead.
func _hunt(sword: Sword) -> void:
	if not _bounces(sword):
		return
	var next := _seek(sword, false)
	if not next:
		return
	var trip := _trip(sword)
	trip.bounces += 1
	sword.go(Sword.State.FLYING)
	sword.speed *= BOUNCY
	_fly_on(sword, next)
	_bout().event.emit(&"ricochet", sword.owner, -1, sword.pos, trip.bounces)


# Off to the end of this gap, or just on the way it goes if there isn't any. In an arc it flies like a ball and keeps its pace.
func _fly_on(sword: Sword, gap: Vector2) -> void:
	if not sword.stage.rules.arc:
		sword.steer(gap.normalized() if gap else sword.velocity.normalized())
	elif gap and not sword.stage.lies:
		sword.head_for(gap, sword.velocity.length())
	else:
		sword.way = gap.normalized() if gap else sword.velocity.normalized()
		sword.velocity = sword.way * sword.velocity.length()


# How far it is to somebody it can see from here, if they're only a little to the side of its way. If there's nobody, it may come
# back to its owner. ZERO if it goes on as it is.
func _seek(sword: Sword, may_return: bool) -> Vector2:
	var bout := _bout()
	var way := sword.velocity.normalized()
	var best := Vector2.ZERO
	var least := SEEK
	for body: Fighter in bout.fighters:
		if body.hp <= 0 or body.side == bout.side_of(sword.by) or sword.has_cut(body.id):
			continue
		var gap := sword.stage.delta(sword.pos, body.center())
		var off := absf(way.angle_to(gap))
		if off < least and gap.length() < SIGHT and sword.stage.shot_cover(sword.pos, gap, 3.0).fraction > 1:
			least = off
			best = gap
	if not best and may_return and sword.by == sword.owner and _body(sword.owner).hp > 0:
		var gap := sword.stage.delta(sword.pos, _body(sword.owner).center())
		if absf(way.angle_to(gap)) < HOMEWARD and gap.length() < SIGHT and sword.stage.shot_cover(sword.pos, gap, 3.0).fraction > 1:
			best = gap
	return best


## The canyon has begun to turn, and nobody holds on to anything.
func uproot() -> void:
	for ride: Ride in _rides:
		_bout().event.emit(&"unhook", ride.body.id, -1, ride.body.center(), 0)
	_rides.clear()


# Whoever flies to their hook goes straight through whatever is in between, except for blue rock.
func _pull_along(dt: float) -> void:
	var bout := _bout()
	for ride: Ride in _rides.duplicate():
		var body := ride.body
		var sword := body.tow
		if sword and (sword not in bout.swords or not sword.thrown or sword.called or (sword.hot and sword.by != body.id)):
			# It's gone, or somebody has sent it back or knocked it away.
			body.cast_off()
		if not body.tow:
			_rides.erase(ride)
			bout.event.emit(&"unhook", body.id, -1, body.center(), int(body.sword.in_hand()))
			continue
		var gap := bout.arena.delta(body.center(), sword.hilt())
		var way := gap.normalized()
		ride.pace = minf(PULLS.y, ride.pace + PULLS_MORE * dt)
		var travel := gap.limit_length(ride.pace * dt)
		if body.haul(travel) < travel.length() * SCRAPES:
			_tunnel(sword, body.center() + way * AHEAD, way, TUNNEL)
			body.haul(travel)
		body.velocity = way * ride.pace
		body.heading = way
		if absf(way.x) > 0.2:
			body.facing = signf(way.x)
		# One that's still in the air may be faster than they are.
		var left := bout.arena.delta(body.center(), sword.hilt()).length()
		if left < ride.near - 1.0 or left < Sword.PALM or sword.hot:
			ride.near = left
			ride.stuck = 0.0
			continue
		ride.stuck += dt
		if ride.stuck > HELD_UP:
			body.velocity = Vector2.ZERO
			body.cast_off()
			bout.recall(sword)


# Rock makes way for whatever comes along here.
func _tunnel(sword: Sword, at: Vector2, way: Vector2, wide: float) -> void:
	var ahead := sword.stage.wrap_point(at + way * AHEAD)
	if sword.stage.dig(ahead, wide, Arena.Ground.MAKE_WAY, sword.owner):
		_bout().event.emit(&"dig", sword.owner, -1, ahead, roundi(wide))


func _reach_of_blast(sword: Sword) -> float:
	return BLAST * (GIANT_BLAST if Perk.GIANT in kits[sword.owner] else 1.0)


# From now on it hums, and this soon it blows up.
func _light(sword: Sword, at: Vector2, left := FUSE) -> void:
	_trip(sword).loaded = false
	var fuse := Fuse.new(sword, at, _reach_of_blast(sword))
	fuse.left = left
	fuse.whole = left
	fuses.append(fuse)
	_bout().event.emit(&"hum", sword.by, -1, at, roundi(fuse.reach))


func _put_out(sword: Sword) -> void:
	fuses.assign(fuses.filter(func(fuse: Fuse) -> bool: return fuse.sword != sword))


## Whether it's about to blow up.
func hums(sword: Sword) -> bool:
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
	if stage.lies:
		_open_pit(fuse)


# While the canyon lies on its back it leaves a pit in the low ground. What was stuck there comes loose.
func _open_pit(fuse: Fuse) -> void:
	var bout := _bout()
	var relief := bout.arena.relief
	var pit := relief.tear(fuse.at)
	if not pit:
		return
	bout.event.emit(&"pit", fuse.sword.by, -1, pit.at, roundi(pit.radius))
	for sword: Sword in bout.swords:
		if sword.state == Sword.State.STUCK and relief.off(pit, sword.pos).length() < pit.radius + Slopes.LIP:
			sword.drop()


func _tidy() -> void:
	var bout := _bout()
	# One that's only light doesn't fall down once it has hit something, and nobody has a hand for it when it comes back.
	bout.swords.assign(bout.swords.filter(func(sword: Sword) -> bool: return not sword.spare or (sword.hot and not _is_back(sword))))
	for sword: Sword in _trips.keys():
		if sword not in bout.swords:
			_trips.erase(sword)
	for body: Fighter in bout.fighters:
		# It's always the one in their hand that they use.
		if body.other and body.other.in_hand() and not body.sword.in_hand():
			_swap(body)


func _is_back(sword: Sword) -> bool:
	return sword.called and _body(sword.owner).gap(sword.pos) < Sword.FETCH


# --- The prize -----------------------------------------------------------------------------------


func _shuffle(pool: int) -> void:
	for perk: int in NAMES.size():
		if pool & (1 << perk):
			_deck.insert(_dice.randi_range(0, _deck.size()), perk)


# Nobody has taken it, so it's the next to come up again.
func _put_back() -> void:
	if prize and prize.world:
		_swords_first = 0
	elif prize:
		_deck.push_front(prize.perk)
	prize = null
	_searching = false
	_bout().arena.expect(Rules.World.NORMAL)


# When the next one comes up, and whether it's for a sword or for the canyon. That's settled this early because the canyon's
# other side has to grow first. How it lies on its back is worked out in no time, so that waits until just before it comes up:
# then there are pits wherever people have dug by then.
func _plan_next(pause: float) -> void:
	_next_in = pause
	_searching = false
	_turning = _next_turn()
	_bout().arena.expect(Rules.World.NORMAL if _turning == Rules.World.TILT else _turning)


# What the next one turns the canyon to, or NORMAL if it's for a sword. Once the canyon has turned, it only goes back. In Golden
# Sword it doesn't fall over.
func _next_turn() -> Rules.World:
	var bout := _bout()
	var stage := bout.arena
	var pause := maxf(0.0, _next_in)
	if not bout.rules.only_turns() and (_to_come <= 0 or _swords_first > 0 or _steady + pause < STEADY):
		return Rules.World.NORMAL
	if bout.coming or _time_left() - pause < WORTH_IT:
		return Rules.World.NORMAL
	if Rules.turns(stage.world):
		return stage.world if bout.rules.brings(stage.world) else Rules.World.NORMAL
	var quarter := stage.handy_turn(_whims)
	var falls: bool = bout.rules.brings(Rules.World.TILT) and bout.mode != Series.Mode.PAY
	return Rules.World.TILT if falls and (_tilts or not quarter) else quarter


# How long until the round is over, or until sudden death.
func _time_left() -> float:
	var bout := _bout()
	return (bout.rules.seconds if bout.timed else bout.walls_from) - bout.elapsed


func _offer(dt: float) -> void:
	var bout := _bout()
	var stage := bout.arena
	var only_turns: bool = bout.rules.only_turns()
	if not (bout.rules.perks or only_turns) or stage.turn:
		return
	if presents and (bout.phase != Series.Phase.READY or bout.clock >= GIFTS[_given]):
		var present: Vector2i = presents.pop_front()
		_given += 1
		give(present.x, present.y as Perk)
	if not prize and not bout.timed and not bout.rules.outs and bout.fighters.any(func(body: Fighter) -> bool: return body.hp <= 0):
		# Whoever is out must not miss anything new. What's up already stays, or many a prize would only flash.
		_put_back()
		return
	_steady += dt
	if _world != stage.world:
		# There's other ground here now. If it has only fallen over, that's still the same.
		var same := _world == Rules.World.NORMAL and stage.lies
		_world = stage.world
		_steady = 0.0
		if prize and same:
			prize.pos += _off_pits(prize.center()) - prize.center()
		else:
			if prize:
				_to_come += 1
				_next_in = FIRST
			_put_back()
			_plan_next(_next_in)
	if prize:
		_hold_out(dt)
		return
	if _turning and (bout.coming or _time_left() < WORTH_IT):
		# The canyon is about to turn by itself, or its other side took too long to grow.
		_plan_next(_next_in)
	if not _turning and (only_turns or _to_come <= 0):
		return
	_next_in -= dt
	if _next_in > LOOK:
		return
	stage.expect(_turning)
	if not stage.primed(_turning):
		return
	if not _searching:
		_look_for_place()
	if not _scout() or _next_in > 0.0:
		return
	_searching = false
	var what: int
	if _turning:
		prize = Prize.new(_place, Perk.DOUBLE, _turning)
		what = -_turning
		_swords_first = _whims.randi_range(NEXT_TURN.x, NEXT_TURN.y)
	else:
		prize = Prize.new(_place, _deal(_neediest()))
		what = prize.perk
		_swords_first = maxi(0, _swords_first - 1)
	if not bout.timed:
		_to_come -= 1
	bout.event.emit(&"prize", -1, -1, prize.center(stage.down), what)


func _hold_out(dt: float) -> void:
	var bout := _bout()
	var stage := bout.arena
	prize.age += dt
	if stage.world != Rules.World.TILT:
		stage.settle(prize, dt)
	if bout.edge > 0 and (prize.pos.x <= bout.edge + HOVER or prize.pos.x >= stage.width - bout.edge - HOVER):
		_put_back()
		return
	if prize.world and _time_left() < TOO_LATE:
		# Nobody would get to fight on the other side any more, so one for a sword comes instead.
		_put_back()
		_to_come += 1
		_plan_next(LOOK)
		return
	var taker := _taker()
	if not taker or bout.phase != Series.Phase.PLAY:
		return
	var found := prize
	prize = null
	if found.world:
		if found.world != stage.world:
			_tilts = found.world != Rules.World.TILT
		_steady = 0.0
		bout.turn_over(taker, found.world)
	else:
		give(taker.id, found.perk)
		if bout.rules.share and bout.pairs:
			give((taker.id + 2) % 4, found.perk)
	_plan_next(bout.rules.gap)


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
	var new := func(perk: int) -> bool: return not needy or perk not in kits[needy.id]
	if _deck.is_empty() or (_lacks(needy) and not _deck.any(new)):
		_shuffle(_bout().rules.perks)
	return _deck.pop_at(maxi(0, _deck.find_custom(new))) as Perk


# Whether there's any power-up that they don't have yet.
func _lacks(body: Fighter) -> bool:
	var pool: int = _bout().rules.perks & Rules.SWORD_PERKS
	return range(NAMES.size()).any(func(perk: int) -> bool: return pool & (1 << perk) and (not body or perk not in kits[body.id]))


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
		_toys = []
		return
	_toys = stage.stones + stage.pods + stage.doors
	for charge: Arena.Charge in stage.charges:
		_toys.append(charge.pos)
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
	# A turn is for everybody.
	var needy: Fighter = null if _turning else _neediest()
	if stage.world == Rules.World.TILT:
		# There's nothing in anybody's way, so any place will do and the straight line counts.
		for i: int in GUESSES:
			var place := _off_pits(Vector2(_dice.randf() * stage.width, Arena.TOP + _dice.randf() * stage.height))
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


# The nearest place to this one where a prize doesn't hang over a pit.
func _off_pits(point: Vector2) -> Vector2:
	var stage := _bout().arena
	return stage.wrap_point(stage.relief.beside(point, HOVER))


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
	if closest < Paths.NONE and worth > _best and _stands_clear(place) and _in_sight(place):
		_best = worth
		_place = place


func _in_sight(place: Vector2) -> bool:
	var stage := _bout().arena
	var middle := place - Vector2(0, HOVER * stage.down)
	var lift := stage.rise * stage.relief.at(middle) if stage.lies else Vector2.ZERO
	return IN_SIGHT.has_point(stage.on_screen(middle) + lift)


func _stands_clear(place: Vector2) -> bool:
	var stage := _bout().arena
	var middle := place - Vector2(0, HOVER * stage.down)
	return _toys.all(func(toy: Vector2) -> bool: return stage.delta(toy, middle).length() >= APART)
