## How people and swords get about while the canyon lies on its back. Nobody runs into anything there: they go up and down
## with the ground. pos and center() are places on the map, and every height is in pixels above the lowest ground.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Relief = preload("res://game/relief.gd")
const Sword = preload("res://game/sword.gd")

## How far above the ground everyone hangs when it has just fallen away under them.
const DROP := 64.0
const HAND := Relief.HAND
const SHOULDER := Relief.SHOULDER
## Feet this far above the ground are over every slash, throw and punch.
const CLEAR := 14.0
## How high above their feet somebody gets hold of their sword. Whoever hops catches one that whirls overhead.
const GRASP := 44.0
## From above everyone is round. This is how far it is from their middle to the outside.
const GIRTH := 11.0
## In the picture they stand up though, bigger than usual, and so is their sword. So a slash gets this many times as far, and what a
## blade can hit of somebody goes on for this far above and below their middle.
const LONGER := 1.25
const TALL := 22.0
## How close to somebody's middle boots have to come down to land on their head, and how far above it that already counts.
const TREAD := 24.0
const CROWN := 8.0
# Whoever hops at somebody comes down on their head if they'd have missed it by no more than this, or this if they don't
# steer, and by this much more for every pixel they jump off from higher up.
const HOMES := 60.0
const HOMES_IDLE := 46.0
const HOMES_HIGH := 0.4
# How hard they can turn in the air for that, and how fast they get.
const PULL := 2200.0
const SWOOP := 437.0
# Later than this before they come down nobody new draws them in, because whoever is below couldn't get away any more. From then
# on it's only the head they'd land on anyway.
const WARNS := 0.22
# How far above somebody's feet they aim, and how close they are when it no longer matters which way they steer.
const HEAD := 26.0
const CLOSE := 12.0

const HOP := 460.0
# Off somebody's head they get higher.
const SPRING := 1.15
# Counted in ticks a fall is this much ahead of what the formula says. The feet get this high in a hop.
const LAG := Fighter.GRAVITY / 120.0
const TOP := (HOP - LAG) * (HOP - LAG) / (2.0 * Fighter.GRAVITY)
# What a slope costs on the way up and gives on the way down.
const UPHILL := 0.9
const DOWNHILL := 0.35
# A sword gets this much faster for every pixel the ground under it is lower than whoever threw it, or slower if it's higher.
const DOWNFALL := 0.004
const SLOWEST := 0.75
const FASTEST := 1.3
# There's little for a sword to stick in there, so it comes down after this much of the time it would fly level for.
const RANGE := 0.55
# How far one that skips over the ground gets each time, as a share of the time before.
const SKIP := 0.65
# A sword never comes to rest over a pit, nor this close to it. It slides on to the edge, and no slower than this.
const LIP := 6.0
const SLIDE := 300.0
# Feet this close to the ground are on it.
const TOUCH := 2.0
## How much of getting up has passed when everyone has lifted off.
const LIFT_OFF := 0.3
# The least the landing leaves between two people: nobody's in reach of anybody else then. And the least that shows between
# them side by side, because whoever is higher up shows further up as well. One above the other it's twice that.
const APART := 96.0
const ABREAST := 96.0
# How far inside the picture a place has to be for somebody who hangs above it to show from head to foot, and for them to
# get going without leaving it at once.
const OVERHEAD := 160.0
const UNDERFOOT := 56.0
const BESIDE := 44.0
## Feet no further than this below the edge of a pit get over it in their stride. Below that they're in it.
const STEP := 14.0
## Coming down faster than this is a landing. It takes a pit, a hop or a cliff.
const HARD := -285.0
## Seconds on one knee at the bottom of a pit after the fall, once they can do anything at all. Only then they get out
## again. Whatever hits them down there doesn't start that all over.
const FOOTING := 0.35
## Whoever presses Jump just as they reach the bottom of a pit springs straight out of it again. It counts from this many
## seconds before that to this many after it.
const EARLY := 0.15
const LATE := 0.1
# The deeper down, the closer they are to one place, so that all of them shows. At the bottom they're this far from it at most,
# and it's as far up the map from the middle, because everything down there shows further down. Two of them lie this far apart.
const BED := Vector2(12.0, 6.0)
const ELBOWS := 20.0
# How fast a throw that takes somebody over a pit wears off there. They stop in the air and drop, for so long at least. This
# close to its edge they slide in.
const HOLD := 9000.0
const CAUGHT := 0.3
const SLIP := 20.0
## A punch throws people further here than in the standing canyon, so that more often there's a pit in their way.
const KNOCK := 700.0
## A blow sends people into a pit if its middle is no further off the way they're thrown than this, in radians.
const STRAY := 1.0
# A punch turns this far towards whoever it can get to, and it gets this far from where they stand when it comes out.
const TURNS := 0.7
const FIST := Fighter.LUNGE_SPEED * Fighter.LUNGE_TIME + Fighter.FIST_REACH + Fighter.FIST_WIDTH + GIRTH
# How far past its edge a jump out of a pit goes up, and how fast a dash takes them up its side.
const OVER := 10.0
const CLIMB := 1400.0


## One tick of somebody's running, hopping and dashing. Whatever runs out has been counted down already.
static func run(body: Fighter, dt: float, seat: Controls.Seat) -> Fighter.Move:
	var dodge := bool(seat.pressed & Controls.DODGE) and not (seat.pressed & Controls.HOP)
	var floored := body.knee > 0.0 or body.daze > 0.0
	var still := body.firing or body.catching > 0.0 or body.lock > 0.0 or (body.posing and not (dodge and body.recharge <= 0.0))
	if dodge and (floored or still):
		body._queued_dash = 0.12
	if still:
		_stop(body)
		return Fighter.Move.NONE
	var motion := Fighter.Move.NONE
	var steer := Vector2.ZERO if floored else seat.lean()
	var relief := body.stage.relief
	var pit := relief.pit_at(body.center())
	_braces(body, dt, seat, pit)
	if poised(body):
		return _kip(body, seat.lean(), pit)
	body._late = maxf(0.0, body._late - dt)
	if (dodge or body._queued_dash > 0.0) and body.recharge <= 0.0 and not floored and not body.undead:
		_stop(body)
		body.lunge = 0.0
		body.hang = 0.0
		body._queued_dash = 0.0
		body._escaping = false
		body.dash = Fighter.DASH_WINDOW
		body.recharge = Fighter.DASH_COOLDOWN
		_dash_to(body, _dash_way(body, seat, steer))
		motion = Fighter.Move.DASH
	elif body.dash > Fighter.DASH_WINDOW - Fighter.LATE_WAY and steer and seat.source != Controls.CPU \
			and (seat.source >= 0 or seat.pressed & Fighter.WAYS):
		# Nobody presses a direction and Dash in the very same tick.
		var late := _dash_way(body, seat, steer)
		if late.dot(body._pointed) < 0.95:
			_dash_to(body, late)
	if body.dash > 0.0:
		if body._queued_jump > 0.0:
			body._queued_jump = maxf(body._queued_jump, body.dash + dt)
		# Level over a hollow, and up whatever rises in the way.
		body.rising = 0.0
		body.ground = null
		if pit:
			body.height = maxf(body.height, minf(body.height + CLIMB * dt, relief.at(body.center())))
		carry(body, body.velocity * dt)
		stand(body)
		return motion
	if body.hang > 0.0:
		body.hang = maxf(0.0, body.hang - dt)
		if body.hang <= 0.0:
			body.rising = HOP * SPRING
		return motion
	if body.lunge > 0.0:
		body.velocity = body.swing * Fighter.LUNGE_SPEED
	else:
		# Whoever is on the way up out of a pit doesn't have to say where to.
		if pit and not steer and not floored and body.rising > 0.0:
			steer = body.heading
		_pace(body, dt, steer, not seat.sprung)
		var down := body.ground and sunk(body)
		if not floored and ((down and steer) or (body._queued_jump > 0.0 and (body.ground or body._ledge_grace > 0.0))):
			body._queued_jump = 0.0
			body._ledge_grace = 0.0
			body.ground = null
			body.rising = HOP
			if down:
				body.velocity = body.heading * Fighter.SPEED
				body.rising = _lift(body, pit, body.heading, OVER)
			motion = Fighter.Move.JUMP
	if pit:
		_catch(body, dt)
	elif body.daze > 0.0 or body.reel > 0.0:
		_slip(body)
	var travel := (body.velocity + Vector2(body._shove, 0) + body._cast_step) * dt
	if body.ground and not pit and (body.lunge > 0.0 or body.slashing()):
		# A slash or a punch of their own doesn't take anybody into a pit. It takes them along its edge.
		var spot := body.center() + travel
		travel += relief.beside(spot, LIP) - spot
	carry(body, travel)
	if body.ground:
		return motion
	body.rising = maxf(-Sword.FALL_SPEED, body.rising - Fighter.GRAVITY * dt)
	body.height += body.rising * dt
	var hard := body.rising < HARD
	stand(body)
	return Fighter.Move.LAND if body.ground and hard else motion


# Up to speed the way they're steering. Slopes slow them down or carry them along, and in the air a head draws them in.
static func _pace(body: Fighter, dt: float, steer: Vector2, turns := true) -> void:
	if steer and turns:
		body.heading = steer.normalized()
		if absf(steer.x) > 0.2:
			body.facing = signf(steer.x)
	if body.prey >= 0:
		body.coast = 0.0
		body.velocity = body.velocity.move_toward(body.swoop.limit_length(SWOOP), PULL * dt)
		return
	if steer.dot(body.velocity) < 0.0:
		body.velocity = Vector2.ZERO
		body.coast = 0.0
	var grade := body.stage.relief.slope(body.center()).dot(body.heading) if body.ground else 0.0
	var speed := Fighter.SPEED * (0.54 if body.frost > 0.0 else 1.32 if body.haste > 0.0 else 1.0) \
			* (Fighter.SHAMBLE if body.undead else Fighter.LADEN if body.laden else body._sword_pace()) \
			* (1.0 / (1.0 + UPHILL * grade) if grade > 0.0 else 1.0 - DOWNHILL * grade)
	body.velocity = body.velocity.limit_length(430.0)
	var accel := 6300.0 if body.ground else 3650.0
	if steer and grade <= 0.0 and body.velocity.dot(steer) > speed:
		accel = 620.0
	body.velocity = body.velocity.move_toward(steer * speed, accel * dt)
	if body.coast > 0.0:
		body.coast = maxf(0.0, body.coast - dt)
		var glide := 470.0 * pow(body.coast / Fighter.COAST_TIME, 1.5)
		if glide > body.velocity.dot(body.dash_way):
			body.velocity = body.dash_way * glide


# A pit catches whoever is thrown over it, wherever they'd have come down. Only what the walls throw back in gets across.
static func _catch(body: Fighter, dt: float) -> void:
	if body.flung:
		return
	if (body.reel > 0.0 or body.daze > 0.0) and not body.ground:
		body.daze = maxf(body.daze, CAUGHT if body._cast_step else 0.0)
	body._cast_step = body._cast_step.move_toward(Vector2.ZERO, HOLD * dt)
	body._shove = move_toward(body._shove, 0.0, HOLD * dt)


## The way a punch goes: at whoever it can get, if they're roughly where it's aimed. Right up close it gets them anyway.
static func punch(body: Fighter, others: Array[Fighter]) -> Vector2:
	var best := body.aim
	var least := TURNS
	for rival: Fighter in others:
		if rival.hp <= 0 or rival.side == body.side or rival.aloft() or sunk(rival) or _safe_for(rival) > 0.0:
			continue
		var gap := body.stage.delta(body.center(), rival.center())
		gap += rival.velocity * clampf((gap.length() - Fighter.FIST_REACH) / Fighter.LUNGE_SPEED, 0.0, Fighter.LUNGE_TIME)
		var turn := absf(body.aim.angle_to(gap)) if gap.length() > Sword.CLOSE else 0.0
		if gap and turn < least and gap.length() < FIST \
				and body.stage.shot_cover(body.center(), gap, 0.0, false, false, body.hand_level()).fraction > 1:
			least = turn
			best = gap.normalized()
	return best


## The way a blow throws somebody it sends off this fast. If there's a pit roughly there and it's not too far, they go into it.
static func thrown(body: Fighter, way: Vector2, speed: float) -> Vector2:
	var far := speed * speed / (2.0 * Fighter.IMPULSE_DECAY)
	for pit: Relief.Pit in body.stage.relief.pits:
		var gap := -body.stage.relief.off(pit, body.center())
		var turn := gap.angle_to(way)
		if absf(turn) < STRAY and gap.length() < pit.radius + far:
			var wide := asin(minf(1.0, (pit.radius - GIRTH) / gap.length()))
			return gap.normalized().rotated(clampf(turn, -wide, wide))
	return way


# Whoever is thrown right past the edge of a pit goes in as well. Where they stand or lie still, it does nothing.
static func _slip(body: Fighter) -> void:
	var push := body._cast_step + Vector2(body._shove, 0)
	var pit := body.stage.relief.pit_at(body.center(), SLIP) if push and not body.flung else null
	if pit:
		body._shove = 0.0
		body._cast_step = -body.stage.relief.off(pit, body.center()).normalized() * maxf(push.length(), SLIDE)


# How fast somebody down in a pit has to go up to get this far over its edge on that side.
static func _lift(body: Fighter, pit: Relief.Pit, way: Vector2, over: float) -> float:
	var relief := body.stage.relief
	var edge := maxf(relief.at(body.center()), relief.at(pit.at + way * (pit.radius + GIRTH)))
	return LAG + sqrt(2.0 * Fighter.GRAVITY * (edge + over - body.height))


# Whoever is over a pit has one try at pressing Jump just as they come down in it. Hammering it only spends that too early.
static func _braces(body: Fighter, dt: float, seat: Controls.Seat, pit: Relief.Pit) -> void:
	if not pit:
		body.braced = INF
	elif body.braced == INF and body.jumps(seat):
		body.braced = 0.0
	elif not body.ground:
		body.braced += dt


## Whether it's time to press Jump for whoever comes down in a pit: right now that springs them straight out of it.
static func ripe(body: Fighter) -> bool:
	return body.braced == INF and (body._late > 0.0 or plunges(body) <= EARLY)


## Whether they're down in a pit and spring straight out of it in this very tick.
static func poised(body: Fighter) -> bool:
	return body._late > 0.0 and body.braced <= EARLY


# Out of a pit the way they're steering and as high over its edge as in a hop, whatever has sent them in.
static func _kip(body: Fighter, steer: Vector2, pit: Relief.Pit) -> Fighter.Move:
	_stop(body)
	body.daze = 0.0
	body.reel = 0.0
	body.knee = 0.0
	body.braced = INF
	body._late = 0.0
	# That press was for this. It isn't for another hop on top of it.
	body._queued_jump = 0.0
	body._ledge_grace = 0.0
	body.ground = null
	if steer:
		body.heading = steer.normalized()
		if absf(steer.x) > 0.2:
			body.facing = signf(steer.x)
	body.velocity = body.heading * Fighter.SPEED
	body.rising = _lift(body, pit, body.heading, TOP)
	return Fighter.Move.KIP


## A wall throws them up and back in, this way. That gets them out of a pit as well.
static func bounce(body: Fighter, way: float) -> void:
	body.rising = maxf(body.rising, Fighter.BOUNCE_LIFT)
	if sunk(body):
		body.heading = Vector2(way, 0)
		body.velocity = body.heading * Fighter.SPEED
		body.rising = maxf(body.rising, _lift(body, body.stage.relief.pit_at(body.center()), body.heading, OVER))
		body.knee = 0.0


## Look for a head to come down on. Somebody they're hopping at draws them in, and the more so the higher up they jump off.
## Whoever is hopping as well isn't there to land on, and a dash or a quick turn gets anybody away.
static func stalk(body: Fighter, steer: Vector2, others: Array[Fighter]) -> void:
	var last := body.prey
	body.prey = -1
	if body.ground or not body.sword or body.flung or body.tow or maxf(maxf(body.dash, body.lunge), maxf(body.hang, maxf(body.daze, body.reel))) > 0.0:
		return
	var least := 1.0
	for rival: Fighter in others:
		if rival.hp <= 0 or rival.side == body.side:
			continue
		var low := body.stage.relief.under(rival.center())
		var time := _onto(body, body.rising, rival)
		if time < 0.0:
			continue
		var gap := body.stage.delta(body.center(), rival.center()) + rival.velocity * time
		var far := gap.length()
		if far > CLOSE and gap.dot(steer) < 0.4 * far * steer.length():
			continue
		# How far they'd miss by if they did the best they can without letting go of the stick.
		var way := steer * maxf(Fighter.SPEED, body.velocity.length()) * time
		var miss := gap.distance_to(Geometry2D.get_closest_point_to_segment(gap, Vector2.ZERO, way))
		var most := minf((HOMES if steer else HOMES_IDLE) + HOMES_HIGH * above(body, low), 20.0 + 0.5 * PULL * time * time)
		miss /= minf(most, TREAD) if time < WARNS and rival.id != last else most
		# They don't change their mind for a few pixels.
		if rival.id == last:
			miss *= 0.7
		if miss < least:
			least = miss
			body.prey = rival.id
			body.swoop = gap / time


## Whether a hop right now, or springing out of the pit they're in, would come down on somebody's head, if they went on like
## that and it was drawn in by no more than this share of what's possible.
static func gets(body: Fighter, rival: Fighter, share: float) -> bool:
	var gap := body.stage.delta(body.center(), rival.center())
	var pit := body.stage.relief.pit_at(body.center()) if sunk(body) else null
	var time := _onto(body, _lift(body, pit, gap.normalized(), TOP) if pit else HOP, rival)
	if time < 0.0:
		return false
	gap += rival.velocity * time
	return gap.length() - Fighter.SPEED * time < share * (HOMES + HOMES_HIGH * maxf(0.0, body.height - rival.height))


## Seconds until somebody who's in the air comes down on their head, or -1 if they don't.
static func lands_in(body: Fighter, rival: Fighter) -> float:
	return _onto(body, body.rising, rival)


# Seconds until boots come down on somebody's head at this speed, or -1 if that's too high up for them or nobody can hit
# them there by then.
static func _onto(body: Fighter, rising: float, rival: Fighter) -> float:
	var low := body.stage.relief.under(rival.center())
	var time := _falls(rising, body.height - low - HEAD)
	if time <= 0.0 or Fighter.GRAVITY * time - rising < Fighter.HOP_TREAD \
			or maxf(rival.entry, rival.protection) > time or (not rival.ground and _until(rival, low) > time):
		return -1.0
	return time


# Seconds until a fist does anything to them again.
static func _safe_for(body: Fighter) -> float:
	return maxf(body.entry, maxf(body.protection, body._steady))


# Seconds until their feet come down to this height, or -1 if they never get up there.
static func _until(body: Fighter, high: float) -> float:
	return _falls(body.rising, body.height - high)


# Seconds until somebody who goes up at this speed is this far down, or -1 if they never get up there.
static func _falls(rising: float, far: float) -> float:
	var pace := rising - LAG
	var root := pace * pace + 2.0 * Fighter.GRAVITY * far
	return (pace + sqrt(root)) / Fighter.GRAVITY if root >= 0.0 else -1.0


## How much higher than this they jumped off, however far down they are by now. Jumping off a head counts as high up.
static func above(body: Fighter, low: float) -> float:
	var pace := body.rising - LAG
	return maxf(0.0, body.height + pace * pace / (2.0 * Fighter.GRAVITY) - low - TOP)


## Where they come down if nobody gets in the way, or INF while they're on their feet, dashing or knocked down. Over a pit it's
## there even for whoever is knocked down, because that shows them when to press Jump.
static func touchdown(body: Fighter) -> Vector2:
	if body.ground or body.tow or maxf(body.dash, body.hang) > 0.0:
		return Vector2.INF
	if body.daze > 0.0:
		return body.center() if body.stage.relief.pit_at(body.center()) else Vector2.INF
	var spot := body.center()
	for i: int in 3:
		spot = body.center() + body.velocity * maxf(0.0, _until(body, body.stage.relief.under(spot)))
	return body.stage.wrap_point(spot)


## Seconds until whoever is falling into a pit is at its bottom, or INF if nothing like that is about to happen.
static func plunges(body: Fighter) -> float:
	if body.ground or maxf(body.dash, body.hang) > 0.0 or not body.stage.relief.pit_at(body.center()):
		return INF
	return maxf(0.0, _until(body, body.stage.relief.under(body.center())))


static func _stop(body: Fighter) -> void:
	body.velocity = Vector2.ZERO
	body._shove = 0.0
	body._cast_step = Vector2.ZERO
	body.coast = 0.0


static func _dash_way(body: Fighter, seat: Controls.Seat, steer: Vector2) -> Vector2:
	var way: Vector2 = seat.bearing if seat.source == Controls.CPU and seat.bearing else steer.normalized() if steer else body.heading
	# Straight at the ball, unless they're pointing somewhere else.
	return body.lure if body.lure and (not steer or body.lure.dot(way) > Fighter.HEAD_ON) else way


static func _dash_to(body: Fighter, way: Vector2) -> void:
	body._pointed = way
	body.dash_way = way
	body.heading = way
	if absf(way.x) > 0.2:
		body.facing = signf(way.x)
	body.velocity = way * (Fighter.DASH_SPEED if body.stage.rules.flow else 756.0)


## Move them over the ground by this much. Their feet follow it, and in the air they only stay above it. At the edge of a
## pit it ends, and whoever is down in one doesn't get past its sides.
static func carry(body: Fighter, travel: Vector2) -> void:
	var relief := body.stage.relief
	var pit := relief.pit_at(body.center())
	body.center_on(body.center() + travel)
	if pit and sunk(body):
		var spot := body.center()
		var share := clampf((relief.at(spot) - body.height - STEP) / (Relief.DEEP - STEP), 0.0, 1.0)
		var room := (Vector2.ONE * pit.radius).lerp(BED, share)
		var off := relief.off(pit, spot) + Vector2(0, BED.y * share)
		body.center_on(spot - off + (off / room).limit_length() * room)
	var under := relief.under(body.center())
	if body.ground and under < body.height - STEP:
		body.ground = null
	if body.ground:
		body.height = under
		body._ledge_grace = 0.095
		body._perch.pos = body.pos
	else:
		body.height = maxf(body.height, under)


## Whoever is at the bottom of a pit makes room for anybody else who is.
static func budge(body: Fighter, fighters: Array[Fighter]) -> void:
	if not body.ground or not sunk(body):
		return
	for other: Fighter in fighters:
		var gap := body.stage.delta(other.center(), body.center())
		if other != body and other.hp > 0 and other.ground and sunk(other) and gap.length() < ELBOWS:
			carry(body, Vector2(signf(gap.x) if gap.x else signf(body.id - other.id), 0.0))


## Whether they're down in a pit. All they can do there is get out, and whoever is up at its edge gets at them.
static func sunk(body: Fighter) -> bool:
	return body.height < body.stage.relief.at(body.center()) - STEP


## Whether a sword in the air is too high for them.
static func overhead(sword: Sword, body: Fighter) -> bool:
	return sword.over > GRASP + body.height - body.stage.relief.at(body.center())


## Put their feet on the ground once they've come down to it.
static func stand(body: Fighter) -> void:
	var under := body.stage.relief.under(body.center())
	if body.height > under + (0.0 if body.rising > 0.0 else TOUCH):
		body.ground = null
		return
	var hard := body.rising < HARD
	body.height = under
	body.rising = 0.0
	body.air_jump = true
	body._ledge_grace = 0.095
	body._perch.pos = body.pos
	body.ground = body._perch
	if sunk(body):
		body.knee = maxf(body.daze, body.reel) + (FOOTING if hard else 0.0)
		body._late = LATE if hard else 0.0


## The canyon falls over or gets up, so they let go of the ground. When it falls it drops away under them.
static func let_go(body: Fighter) -> void:
	_stop(body)
	body.prey = -1
	body.landing = Vector2.INF
	body.rising = 0.0
	body.ground = null
	body.wall = 0.0
	body.braced = INF
	body._late = 0.0
	body.heading = Vector2(body.facing, 0)
	if body.stage.lies:
		hang(body)


## As high above the ground under them as it has dropped away.
static func hang(body: Fighter) -> void:
	body.height = body.stage.relief.at(body.center()) + DROP


## How far the landing throws everybody from where they were when it began to fall. They all come down where the picture
## shows them whole and nobody can reach them, so each of them finds themselves again at once.
static func scatter(bodies: Array[Fighter]) -> Array[Vector2]:
	var stage := bodies[0].stage
	var from: Array[Vector2] = []
	for body: Fighter in bodies:
		from.append(stage.nearest(body.center()))
	var to: Array[Vector2] = from.duplicate()
	# All of them in one corner need the most goes.
	for again: int in 24:
		var before: Array[Vector2] = to.duplicate()
		for i: int in bodies.size():
			for j: int in i:
				if bodies[i].hp > 0 and bodies[j].hp > 0:
					var push := _part(stage, to[j], to[i])
					to[i] += push
					to[j] -= push
		for i: int in bodies.size():
			if bodies[i].hp > 0:
				to[i] = stage.relief.beside(to[i] + into_sight(stage, to[i]), GIRTH)
		if to == before:
			break
	var ways: Array[Vector2] = []
	for i: int in bodies.size():
		ways.append(to[i] - from[i])
	return ways


# How far the second of two people who are too close has to go. The first goes just as far the other way.
static func _part(stage: Arena, one: Vector2, other: Vector2) -> Vector2:
	var way := stage.delta(one, other)
	if way.length() < APART:
		return (way.normalized() if way else Vector2.RIGHT) * (APART - way.length()) * 0.5
	way.y -= Relief.RISE * (stage.relief.at(other) - stage.relief.at(one))
	# They show about twice as tall as wide.
	way.y *= 0.5
	if way.length() < ABREAST:
		return Vector2((sqrt(ABREAST * ABREAST - way.y * way.y) - absf(way.x)) * (0.5 if way.x >= 0.0 else -0.5), 0)
	return Vector2.ZERO


## How far it is from this place in the picture to the next one where whoever hangs above it shows from head to foot. From
## the top of the picture that's down the map, onto the rock they stood on.
static func into_sight(stage: Arena, place: Vector2) -> Vector2:
	var frame := stage.view.affine_inverse() * stage.frame()
	var spot := Vector2(clampf(place.x, frame.position.x + BESIDE, frame.end.x - BESIDE), place.y)
	for i: int in int(stage.height / 8.0):
		var feet := spot.y - Relief.RISE * stage.relief.at(spot)
		if feet < frame.position.y + OVERHEAD:
			spot.y += 8.0
		elif feet > frame.end.y - UNDERFOOT:
			spot.y -= 8.0
		else:
			break
	return spot - place


## Lift them off while it gets up. share is how much of that this tick is.
static func lift(body: Fighter, share: float) -> void:
	var under := body.stage.relief.at(body.center())
	body.height = minf(under + DROP, maxf(body.height, under) + DROP * share / LIFT_OFF)


## Which way somebody is as it looks on the screen. That's how swords fly, so it's how to aim as well. They go straight over
## a pit, and still hit whoever is in it.
static func towards(body: Fighter, rival: Fighter) -> Vector2:
	var gap := body.stage.delta(body.center(), rival.center())
	if body.stage.lies:
		gap.y -= Relief.RISE * (maxf(rival.height, body.stage.relief.at(rival.center())) - body.height)
	return gap


## Whether a sword would get to somebody if they threw it from here, or a cliff would stop it.
static func clear(body: Fighter, rival: Fighter) -> bool:
	var stage := body.stage
	var sight := towards(body, rival)
	var spot := body.center()
	for i: int in int(sight.length() / 20.0):
		spot = along(stage, spot, sight.normalized() * 20.0)
		if stage.relief.cliff(spot) > body.hand_level():
			return false
	return true


## Where a blow this way runs into a slope that's higher than they stand, or INF.
static func face(body: Fighter, travel: Vector2) -> Vector2:
	var relief := body.stage.relief
	var own := relief.cliff(body.center()) + 8.0
	var steps := ceili(travel.length() / 4.0)
	for i: int in range(1, steps + 1):
		var spot := body.center() + travel * (float(i) / steps)
		if relief.cliff(spot) > own:
			# A little further in, where there's rock to dig.
			return body.stage.wrap_point(spot + travel.normalized() * 10.0)
	return Vector2.INF


## Whether they've just come down on somebody's head.
static func tramples(body: Fighter, rival: Fighter) -> bool:
	var over := body.height - rival.height - 2.0 * Fighter.HALF_HEIGHT
	var closer := (rival.rising - body.rising) / 60.0
	return body.stage.delta(body.center(), rival.center()).length() <= TREAD \
		and over <= CROWN and closer > 0.0 and over + closer >= -Fighter.SINKS


static func perch(body: Fighter, at: Vector2, high: float) -> void:
	body.center_on(at)
	body.height = high + 2.0 * Fighter.HALF_HEIGHT
	body.rising = 0.0
	body.ground = null


## One tick of a sword that's out of its owner's hand. Returns where it has run into a cliff or come down, or INF.
static func sail(sword: Sword, dt: float) -> Vector2:
	if sword.state != Sword.State.FLYING:
		return Vector2.INF
	var stage := sword.stage
	var arcs: bool = sword.hot and stage.rules.arc
	var sinks: bool = arcs or not sword.hot or sword.age > sword.straight * RANGE
	if arcs:
		sword.over += (sword.rising - 0.5 * Sword.WEIGHT * dt) * dt
		sword.rising -= Sword.WEIGHT * dt
	elif sinks:
		sword.rising -= Sword.WEIGHT * dt
		sword.over += sword.rising * dt
	else:
		sword.rising = 0.0
		sword.over = move_toward(sword.over, HAND, 240.0 * dt)
	var travel := sword.velocity * dt
	if sword.hot:
		sword.way = sword.velocity.normalized()
		travel *= haste(stage, sword.pos, sword.threw_from)
		var lead := sword.way * sword.length * 0.5
		# At first it's all in front of whoever throws it, however close the cliff is.
		var from := sword.pos if sword._fresh else stage.wrap_point(sword.pos + lead)
		var sweep := travel + lead if sword._fresh else travel
		sword._fresh = false
		var cliff := stage.shot_cover(from, sweep, 2.0, false, true, sword.level)
		if cliff.fraction <= 1.0:
			var at := from + sweep * cliff.fraction
			var out := stage.relief.way_out(at)
			sword.normal = out if out.dot(sword.way) < 0.0 else -sword.way
			sword.pos = stage.wrap_point(at - lead)
			return stage.wrap_point(at)
	elif sword.whirl != 0.0 and sword.rising > 0.0:
		sword.way = sword.way.rotated(sword.whirl * Sword.WHIRL * dt)
	else:
		sword.way = Vector2.from_angle(rotate_toward(sword.way.angle(), PI * 0.5, Sword.TUMBLE * dt))
	sword.pos = along(stage, sword.pos, travel)
	if sinks and sword.over <= 0.0:
		sword.over = 0.0
		var pit := stage.relief.pit_at(sword.pos, LIP)
		if pit:
			# It slides on over the pit until it's past the edge.
			var off := stage.relief.off(pit, sword.pos)
			sword.rising = 0.0
			if sword.velocity.length() < SLIDE:
				sword.velocity = (off.normalized() if off else Vector2.DOWN) * SLIDE
			return Vector2.INF
		# The way out of the ground is up, and that's none of the ways on the map.
		sword.normal = Vector2.ZERO
		return sword.point()
	return Vector2.INF


## How much faster a sword is over the ground here than on the flat, if whoever threw it stood this high up.
static func haste(stage: Arena, at: Vector2, threw_from: float) -> float:
	return clampf(1.0 + DOWNFALL * (threw_from - stage.relief.at(at)), SLOWEST, FASTEST)


## A sword that has come down goes on over the ground like a stone over water, for the nth time.
static func skip(sword: Sword, times: int) -> void:
	sword.go(Sword.State.FLYING)
	if sword.stage.rules.arc:
		sword.over = 0.1
		sword.rising = Sword.WEIGHT * sword.airtime * 0.5 * pow(SKIP, times)
		return
	sword.age = sword.straight * RANGE * (1.0 - pow(SKIP, times))


## Where something gets to that goes this far on the screen and stays as high above the ground as it was.
static func along(stage: Arena, from: Vector2, travel: Vector2) -> Vector2:
	var relief := stage.relief
	var line := from.y - Relief.RISE * relief.at(from) + travel.y
	var to := from + travel
	for i: int in 3:
		to.y -= (to.y - Relief.RISE * relief.at(to) - line) / maxf(0.35, 1.0 - Relief.RISE * relief.slope(to).y)
	return stage.wrap_point(to)
