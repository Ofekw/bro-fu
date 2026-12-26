## Where someone lies who was knocked out on a night map. After a moment a hand comes up out of the ground, showing
## everyone which way they'll leap, and then they burst out as a zombie.
extends RefCounted

const Controls = preload("res://game/controls.gd")

# What it has just started doing.
enum Move { NONE, HAND, LEAP }

## How long they lie still before the hand comes up.
const STILL := 1.0
## How long the hand has to be up before they can leap, and how long until they leap by themselves.
const READY := 0.35
const WAIT := 1.0
const LEAP_SPEED := 980.0
## How much of a leap goes up at the very least, where 1 is straight up.
const FLATTEST := 0.26
# If the floor under the hand moves further than this in a tick, it has to come up again.
const SHIFT := 24.0

## The middle of their body if they stood on the floor there.
var pos: Vector2
## Which way they'll leap.
var aim: Vector2
## How long the hand has been up, or 0 while there's nothing to see yet.
var out := 0.0
var _facing: float
var _still := STILL
var _called := false


func _init(at: Vector2, way: Vector2, facing: float) -> void:
	pos = at
	aim = way
	_facing = facing


## One tick, given which way is down and where the floor is now. INF means there's none left.
func advance(dt: float, seat: Controls.Seat, down: float, spot: Vector2) -> Move:
	if not spot.is_finite() or (out > 0.0 and spot.distance_to(pos) > SHIFT):
		sink()
	if spot.is_finite():
		pos = spot
	aim = raised(seat.aim if seat.aim else aim, down, _facing)
	if _still > 0.00001:
		_still -= dt
		return Move.NONE
	var first := out <= 0.0
	out += dt
	_called = _called or bool(seat.pressed & (Controls.JUMP | Controls.ATTACK))
	if first:
		return Move.HAND
	return Move.LEAP if out >= WAIT or (_called and out >= READY) else Move.NONE


## The ground they lie in has moved, so the hand goes back in and comes up again.
func sink() -> void:
	out = 0.0
	_still = maxf(_still, READY)


## The closest thing to this direction that gets anyone out of the ground.
static func raised(way: Vector2, down: float, facing: float) -> Vector2:
	if -way.y * down >= FLATTEST:
		return way
	var side := signf(way.x) if absf(way.x) > 0.1 else facing
	return Vector2(side * sqrt(1.0 - FLATTEST * FLATTEST), -FLATTEST * down)
