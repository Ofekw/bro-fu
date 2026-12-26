## A great round stone once somebody has set it rolling. It's faster than anyone can run, takes steps in its stride, goes
## off ledges and round the edge of the map, and takes a bite out of whatever it can't get over. That turns it round, and
## after a few of those it bursts.
extends "res://game/ball.gd"

const RADIUS := 28.0
# Narrower than it looks, so it doesn't hang in the air past the end of a ledge.
const HALF := Vector2(22, 28)
const WEIGHT := 2100.0
## How fast it gets, how fast it starts, and how quickly it gets from one to the other on the ground.
const SPEED := 420.0
const START := 220.0
const PUSH := 1300.0
## From this speed on it knocks out whoever it runs over.
const DEADLY := 260.0
## How big a hole it leaves in a wall, how many walls it takes, and how long it can go on for.
const BITE := 26.0
const WALLS := 4
const LASTS := 6.0
## How far ahead anyone can tell where it's going, in seconds, and how long the steps are.
const FORESEEN := 0.7
const BEAT := 0.05

## Whoever sent it on its way, or -1.
var digger := -1
## Which way it's going: 1 for the right, -1 for the left.
var way := 1.0
## Where it has run into a wall this tick, or INF, and how much of that went.
var wall := Vector2.INF
var bitten := 0
## Whether it has come down hard this tick.
var thud := false
## How far it went this tick.
var step := Vector2.ZERO
## The fighters it's done with, one bit each, until it goes another way.
var struck := 0
var knocks := 0
var age := 0.0
# A copy that runs on ahead, how old this one was when it set off, and where it has been after every beat since.
var _ghost: Variant
var _since := 0.0
var _track := PackedVector2Array()


func _init(point: Vector2, arena: Arena) -> void:
	super(point, HALF, WEIGHT, arena)
	tumbling = true


## Off it goes, or back again.
func send(towards: float, by: int, start := START) -> void:
	way = towards
	digger = by
	struck = 0
	velocity.x = way * maxf(start, absf(velocity.x))


func deadly() -> bool:
	return velocity.length() >= DEADLY


## Whether there's nothing left in it.
func spent() -> bool:
	return knocks >= WALLS or age >= LASTS


## Where it'll be this many seconds from now if nobody sends it another way.
func at(time: float) -> Vector2:
	if not _ghost or stage.delta(pos, _foreseen(0.0)).length() > 12:
		_ghost = get_script().new(pos, stage)
		_ghost.velocity = velocity
		_ghost.way = way
		_ghost.grounded = grounded
		_since = age
		_track = [pos]
	return _foreseen(time)


func _foreseen(time: float) -> Vector2:
	var beats := (age - _since + time) / BEAT
	while _track.size() < beats + 2:
		for tick: int in 3:
			_ghost.advance(BEAT / 3)
		_track.append(_ghost.pos)
	return _track[int(beats)] + stage.delta(_track[int(beats)], _track[int(beats) + 1]) * fmod(beats, 1.0)


func advance(dt: float) -> void:
	var from := pos
	age += dt
	_stay_put()
	if grounded:
		velocity.x = move_toward(velocity.x, way * SPEED, PUSH * dt)
	_roll(dt)
	step = stage.delta(from, pos)


# Nothing slows it down. What it can't get over only turns it round.
func _move(dt: float) -> void:
	var before := velocity
	wall = Vector2.INF
	super(dt)
	thud = before.y * down > HARD and velocity.y * down <= 0
	if not before.x or velocity.x * before.x > 0:
		velocity.x = before.x
		return
	wall = stage.wrap_point(pos + Vector2(way * RADIUS, 0))
	knocks += 1
	way = -way
	velocity.x = -before.x
	struck = 0
