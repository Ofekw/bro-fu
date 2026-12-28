## The prize, hung up in the middle of a target. Each hit sets it swinging and breaks its outermost ring. The last
## one pops what's inside straight up, and from the top it floats down on a parachute, for whoever gets to it first.
extends "res://game/ball.gd"

const BANDS := 3
## How big its body is while it hangs, and how much further each ring around that reaches.
const RADIUS := 17.0
const RING := 5.0
## How far above the floor its middle hangs. A level shot from the ground goes underneath.
const HANG := 72.0
const ROPE := 60.0
## Once it's loose: how close someone has to get to catch it, how soon anyone can, and how long it waits.
const CATCH := 24.0
const SLIP := 0.2
const LIFE := 6.0
# How fast it pops up, and off to the side the last hit was going. Then how fast it floats down.
const POP := Vector2(110, 500)
const FLOAT := 150.0
const WEIGHT := 1000.0
# How hard it's pulled back to the middle, how quickly the swinging dies down and how fast a hit starts it.
const PULL := 900.0
const DRAG := 1.7
const KICK := 4.2

## What's inside.
var prize: Arena.Pickup
## The point it hangs from, and how far below that its middle is.
var hook: Vector2
var length: float
## How far it has swung, in radians. 0 is straight down, and to the right is positive.
var angle := 0.0
## How many more hits it takes. Each has a ring.
var bands: int
## 0 to 1 as it fills up. Nothing can hit it before it's full.
var size := 0.0
## It has burst, and the prize is there for whoever catches it.
var loose := false
## Everyone who's part way through running into it, so one dash is only ever one hit.
var bumped := 0
var _turn := 0.0
var _age := 0.0
var _spot: int
var _rock: Arena.Ground


func _init(inside: Arena.Pickup, arena: Arena, hits := BANDS) -> void:
	super(inside.pos - Vector2(0, RADIUS + 1), Vector2(8, 12), WEIGHT, arena)
	prize = inside
	bands = hits
	_spot = inside.moves
	_rock = arena.ground
	# Under a low roof it hangs lower, on a shorter rope.
	pos.y += arena.ground.reach_y(_space(pos), RADIUS + 1 - HANG)
	length = -arena.ground.reach_y(_space(pos), -ROPE)
	hook = arena.wrap_point(pos - Vector2(0, length))
	pos = arena.wrap_point(pos)


## Whether it's up there and full, ready to be hit.
func hanging() -> bool:
	return not loose and prize.cooldown <= 0.0


## Whether its place on the map has changed since it went up.
func moved() -> bool:
	return prize.moves != _spot


## How far from its middle a hit still counts: as far as its outermost ring.
func reach() -> float:
	return RADIUS + RING * bands


## Whether it's on its way down, hanging from its parachute.
func floating() -> bool:
	return loose and not grounded and velocity.y * down >= 0.0


func catchable() -> bool:
	return loose and _age >= SLIP and (grounded or floating())


## Whether nobody has caught it for so long that it should be hung up again. It can't wait for the rock to turn round it.
func lost() -> bool:
	return loose and (_age >= LIFE or stage.ground != _rock)


## Where it'll be in a moment, if nothing gets in its way.
func soon(time: float) -> Vector2:
	if loose:
		var pull := WEIGHT * stage.gravity
		var rise := maxf(0.0, -velocity.y * down)
		var up := minf(time, rise / pull)
		var drop := 0.0 if grounded else FLOAT * (time - up) - (rise - 0.5 * pull * up) * up
		return stage.wrap_point(pos + Vector2(velocity.x * time, drop * down))
	var there := angle + _turn * time
	return stage.wrap_point(hook + Vector2(sin(there), cos(there)) * length)


func advance(dt: float) -> void:
	if not loose:
		size = 1.0 - clampf(prize.cooldown / prize.charge_time, 0.0, 1.0)
		_sway(dt)
		return
	_age += dt
	_stay_put()
	if grounded:
		velocity.x = move_toward(velocity.x, 0.0, ROLL * dt)
		tumbling = tumbling and velocity.x != 0.0
	_roll(dt)
	if floating():
		velocity.y = minf(FLOAT, velocity.y * down) * down


## Something going this way has run into it.
func whack(way: Vector2) -> void:
	bands -= 1
	if bands > 0:
		var push := way.x * cos(angle) - way.y * sin(angle)
		# Even a hit from straight below gets it going.
		_turn = KICK * (push if absf(push) > 0.5 else 0.5 if push >= 0.0 else -0.5)
		return
	loose = true
	_fling(Vector2(way.x * POP.x, POP.y))


func _sway(dt: float) -> void:
	if length <= 0.0:
		return
	_turn -= (PULL / length * sin(angle) + DRAG * _turn) * dt
	var next := angle + _turn * dt
	var there := hook + Vector2(sin(next), cos(next)) * length
	if stage.ground.hits(_space(there)):
		_turn *= -0.5
		return
	angle = next
	pos = stage.wrap_point(there)


func _space(middle: Vector2) -> Rect2:
	return Rect2(middle - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2)
