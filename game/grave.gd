## Where someone lies who was knocked out on a night map. In a moment the ground bulges over them, and they crawl along
## under it to where they want to come up. There a hand comes out, showing everyone which way they'll leap, and then they
## burst out as a zombie.
extends RefCounted

const Controls = preload("res://game/controls.gd")

# What it has just started doing.
enum Move { NONE, BURROW, HAND, LEAP }

## How long they lie still before the ground bulges, and before the hand comes up.
const BURIED := 0.3
const STILL := 1.0
## How long the ground has to bulge before a press brings the hand up early, so the others see it coming.
const BULGE := 0.2
## How fast they crawl along in between.
const CRAWL := 260.0
## How long the hand has to be up before they can leap, and how long until they leap by themselves.
const READY := 0.35
const WAIT := 1.0
const LEAP_SPEED := 980.0
## How much of a leap goes up at the very least, where 1 is straight up.
const FLATTEST := 0.26
# If the floor over them moves further than this in a tick, they have to start again.
const SHIFT := 24.0

## The middle of their body if they stood on the floor there.
var pos: Vector2
## Which way they'll leap.
var aim: Vector2
## How long the ground has been bulging over them, or 0 while there's nothing to see yet.
var dug := 0.0
## How long the hand has been up, or 0 before that.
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
	if not spot.is_finite() or (seen() and spot.distance_to(pos) > SHIFT):
		sink()
	if spot.is_finite():
		pos = spot
	_turn(seat, down)
	var calls := bool(seat.pressed & (Controls.JUMP | Controls.ATTACK))
	if _still > 0.00001:
		_still -= dt
		if not spot.is_finite() or _still > STILL - BURIED:
			return Move.NONE
		var begins := dug <= 0.0
		# A press before that was still meant for the fight.
		if calls and dug >= BULGE - 0.00001:
			_called = true
			_still = 0.0
		dug += dt
		return Move.BURROW if begins else Move.NONE
	var first := out <= 0.0
	dug += dt
	out += dt
	_called = _called or calls
	if first:
		return Move.HAND
	return Move.LEAP if out >= WAIT or (_called and out >= READY) else Move.NONE


# The right stick or the mouse points the leap, and without either it goes the way they steer. On the keyboard up alone
# doesn't count, because that's also the key to leap.
func _turn(seat: Controls.Seat, down: float) -> void:
	var way := seat.heading()
	if seat.aim:
		aim = seat.aim
	elif seen() and way and (way.x or seat.source != Controls.WASD):
		aim = Vector2(way.x, way.y * down)
	aim = raised(aim, down, _facing)


## Whether there's anything to see of them.
func seen() -> bool:
	return dug > 0.0 or out > 0.0


## How far along they are: 0 when the ground begins to bulge, 1 when they can leap, and more after that.
func ripe() -> float:
	var left := READY - out if out > 0.0 else maxf(_still, 0.0) + READY
	return maxf(0.0, 1.0 - left / (STILL - BURIED + READY))


## The ground they lie in has moved, so they have to come up again.
func sink() -> void:
	dug = 0.0
	out = 0.0
	_still = maxf(_still, READY)


## The closest thing to this direction that gets anyone out of the ground.
static func raised(way: Vector2, down: float, facing: float) -> Vector2:
	if -way.y * down >= FLATTEST:
		return way
	var side := signf(way.x) if absf(way.x) > 0.1 else facing
	return Vector2(side * sqrt(1.0 - FLATTEST * FLATTEST), -FLATTEST * down)
