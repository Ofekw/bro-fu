## A knocked-out fighter's head. Its owner hops it about until a teammate picks it up, which puts them
## back in the fight, or until its time runs out. A lost one can't be picked up. It gets in rivals' way instead.
extends "res://game/ball.gd"

const Controls = preload("res://game/controls.gd")

# What it has just started doing.
enum Move { NONE, COIL, HOP, LEAP }

## How long it lasts, and how much of that goes by before anyone can touch it.
const LIFE := 6.0
const LOOSE := 0.8
## A ball this big to everyone it meets. To the rock it's no wider than a body, so it fits wherever they do.
const RADIUS := 12.0
const HALF := Vector2(6, 12)
const GRAVITY := 2100.0
# Speeds sideways and up: coming off, hopping along, leaping, getting booted and bouncing off a rival.
const POP_SPEED := Vector2(220, 380)
const HOP_SPEED := Vector2(210, 345)
const LEAP_SPEED := Vector2(380, 1000)
const PUNT_SPEED := Vector2(640, 460)
const BOUNCE_SPEED := Vector2(160, 300)
# How far a blast throws it up for as far as it throws it away.
const LOFT := 0.6
## Holding jump this long makes a leap. Any less is an ordinary jump, higher the longer it's held.
const WINDUP_TIME := 0.45
const JUMP_SPEED := 430.0
# How quickly it can change speed: steering a hop and bending a leap.
const STEER := 2400.0
const BEND := 900.0

var facing := 1.0
## Seconds left before it's gone for good.
var left := LIFE
## How far a leap is wound up, 0 to 1. It stays wound for as long as jump is held.
var windup := 0.0
## In a fully wound leap. Nobody can boot it then, and it bowls over any rival it hits.
var leaping := false
## Nobody can bring it home: its owner is out for good. It lasts as long as the round.
var lost := false
# Every rival who has booted it, one bit each.
var _booted := 0


func _init(point: Vector2, way: Vector2, look: float, arena: Arena) -> void:
	super(point, HALF, GRAVITY, arena)
	facing = look
	_fling(Vector2(way.x * POP_SPEED.x, POP_SPEED.y))


## Whether it has finished coming off, so that people can touch it.
func loose() -> bool:
	return left <= LIFE - LOOSE


func booted_by(rival: int) -> bool:
	return bool(_booted & (1 << rival))


## Whether a rival can boot it, which they never can out of a leap. Each of them gets to do it once, or with a lost one
## whenever it has come to rest from the last time.
func bootable(rival: int) -> bool:
	return not leaping and not (tumbling if lost else booted_by(rival))


## Run into by a rival. Returns whether they booted it.
func punt(rival: int, way: float) -> bool:
	if not bootable(rival):
		return false
	_booted |= 1 << rival
	_fling(Vector2(way * PUNT_SPEED.x, PUNT_SPEED.y))
	return true


## Come off the rival it has just bowled over.
func rebound(way: float) -> void:
	_fling(Vector2(way * BOUNCE_SPEED.x, BOUNCE_SPEED.y))


## Blown away by a blast, at this speed. Everyone can still boot it as often as before.
func fling(push: Vector2) -> void:
	if push:
		_fling(Vector2(push.x, LOFT * absf(push.x) - minf(0.0, push.y * down)))


## One tick, given where whoever a leap should bend towards is.
func advance(dt: float, input: Controls.Seat, goal: Vector2) -> Move:
	left = maxf(left - dt, LIFE * 0.5) if lost else left - dt
	_stay_put()
	var motion := _act(dt, input, goal)
	_roll(dt)
	leaping = leaping and not grounded
	return motion


# Left and right hop it along. Holding jump keeps it still while a leap winds up.
func _act(dt: float, input: Controls.Seat, goal: Vector2) -> Move:
	var axis := input.move_axis()
	var held := bool((input.held | input.pressed) & Controls.JUMP)
	if axis:
		facing = signf(axis)
	if not grounded:
		if not held:
			windup = 0.0
		if leaping:
			velocity.x = move_toward(velocity.x, _heading(axis, goal), BEND * dt)
		elif not tumbling:
			velocity.x = move_toward(velocity.x, axis * HOP_SPEED.x, STEER * dt)
		return Move.NONE
	if held:
		var fresh := windup <= 0.0
		windup = minf(1.0, windup + dt / WINDUP_TIME)
		velocity.x = move_toward(velocity.x, 0.0, ROLL * dt)
		tumbling = false
		return Move.COIL if fresh else Move.NONE
	if windup > 0.0:
		var full := windup >= 1.0
		_lift_off(Vector2(axis * HOP_SPEED.x, lerpf(JUMP_SPEED, LEAP_SPEED.y, windup)))
		if not full:
			return Move.HOP
		leaping = true
		velocity.x = _heading(axis, goal)
		return Move.LEAP
	if axis:
		_lift_off(Vector2(axis * HOP_SPEED.x, HOP_SPEED.y))
		return Move.HOP
	velocity.x = move_toward(velocity.x, 0.0, ROLL * dt)
	tumbling = tumbling and velocity.x != 0.0
	return Move.NONE


# The sideways speed that brings a leap down on whoever it's for, unless its owner is steering away from them.
func _heading(axis: float, goal: Vector2) -> float:
	var gap := stage.delta(pos, goal) if goal.is_finite() else Vector2.INF
	if not gap.is_finite() or axis * gap.x < 0.0:
		return axis * LEAP_SPEED.x
	return clampf(gap.x / maxf(flight(gap.y, -velocity.y * down), 0.05), -LEAP_SPEED.x, LEAP_SPEED.x)


## How many seconds a leap that rises this fast takes to come down to this far below it, or to get to the top
## if that's higher than it goes.
func flight(drop: float, rise: float) -> float:
	var pull := GRAVITY * stage.gravity
	return (rise + sqrt(maxf(0.0, rise * rise + 2.0 * pull * drop * down))) / pull


func _lift_off(speed: Vector2) -> void:
	super(speed)
	windup = 0.0
	leaping = false
