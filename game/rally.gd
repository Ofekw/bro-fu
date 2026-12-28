## A shot someone dashed straight at, on its way back. It hangs in front of them for a beat, then goes after whoever
## sent it, who can dash at it in turn. Every return is faster than the last, until somebody flinches.
extends "res://game/cast.gd".Pulse

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
# How long it hangs, and how much longer each time it comes back, so there's a moment to brace for a faster one.
const BEAT := 0.15
const BEAT_MORE := 0.03
# From close by it hangs longer, so whoever it goes after always has this long until it's there.
const NOTICE := 0.35
# How fast the first return is, and how much faster every one after it. An ordinary shot flies at 838.
const PACE := 400.0
const PACE_MORE := 1.3
const PACE_MOST := 1400.0
# How sharply it turns after them, in radians a second, and how long before it burns out.
const STEER := 4.5
const LIFE := 2.4
const SIZE := 12.0
# How far in front of whoever caught it it hangs.
const AHEAD := 22.0

## How many times it has been sent back, this one included.
var count: int
## Who it's going back to. Null if there's nobody left.
var target: Fighter
# Still turning after them. Once it has gone past, it flies straight on.
var _homing := true


func _init(catcher: Fighter, sender: Fighter, returns: int) -> void:
	var gap := catcher.stage.delta(catcher.center(), sender.center()).length() if sender else INF
	super(catcher, _in_hand(catcher), catcher.dash_way, beat(returns, gap), 0)
	radius = SIZE
	count = returns
	target = sender


static func beat(returns: int, gap: float) -> float:
	var flight := maxf(0.0, gap - AHEAD - SIZE - TARGET_RADIUS) / pace(returns)
	return minf(maxf(BEAT + BEAT_MORE * (returns - 1), NOTICE - flight), NOTICE)


static func pace(returns: int) -> float:
	return minf(PACE * pow(PACE_MORE, returns - 1), PACE_MOST)


# Where their dash was going, but never inside rock.
static func _in_hand(catcher: Fighter) -> Vector2:
	var out := catcher.dash_way * AHEAD
	return catcher.center() + out * minf(1.0, catcher.stage.shot_cover(catcher.center(), out, CORE).fraction)


## From how far away a dash straight at it still catches it.
func reach() -> float:
	var speed := pace(count) * (0.5 if caster.stage.world == Arena.Rules.World.SLOW else 1.0)
	return (speed + Fighter.DASH_SPEED) * Fighter.DASH_WINDOW


## Whether whoever it's after can catch it with a dash from here.
func in_reach() -> bool:
	if age < 0.0 or not chases():
		return false
	var gap := caster.stage.delta(pos, target.center())
	return gap.length() <= reach() and caster.stage.shot_cover(pos, gap).fraction > 1


## Whether it's still after someone.
func chases() -> bool:
	return _homing and target and target.hp > 0


func advance(dt: float, arena: Arena) -> void:
	last = pos
	if age < 0.0:
		# In real time whatever the world is like, so it leaves just as they can move again.
		age += dt
		pos = arena.wrap_point(caster.center() + _offset)
		last = pos
		if age >= 0.0:
			var way := arena.delta(pos, target.center()).normalized() if target else _direction
			velocity = way * pace(count)
			# It's no new shot, so it doesn't start out of a gun like one.
			age = BLINK_TIME
		return
	if arena.world == Arena.Rules.World.SLOW:
		dt *= 0.5
	age += dt
	if age >= LIFE:
		dead = true
		return
	_steer(dt, arena)
	pos = arena.wrap_point(pos + velocity * dt)
	var travel := arena.delta(last, pos)
	var wall := _cover(arena, last, travel, CORE, true)
	if wall.fraction <= 1:
		pos = arena.wrap_point(last + travel * wall.fraction)
		_hit_wall(arena, wall)


func _steer(dt: float, arena: Arena) -> void:
	if not _homing or not target:
		return
	var way := arena.delta(pos, target.center())
	_homing = target.hp > 0 and velocity.dot(way) > 0.0
	if _homing:
		velocity = velocity.rotated(clampf(velocity.angle_to(way), -STEER * dt, STEER * dt))


func missed() -> bool:
	return age >= LIFE and not made_contact()


# Nothing gets in the way of a rally.
func whacks_prize(_middle: Vector2, _size: float) -> bool:
	return false


## Whether it has just met this shot from the other side. It knocks them all out of its way, even while it hangs.
func swats(shot: Cast.Pulse) -> bool:
	if dead or shot.burst or not shot.live() or shot.caster.side == caster.side:
		return false
	var stage := caster.stage
	var gap := stage.delta(last, shot.last)
	var drift := stage.delta(shot.last, shot.pos) - stage.delta(last, pos)
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, gap, gap + drift).length() <= radius + shot.radius
