## A great round stone once somebody has set it rolling. It's faster than anyone can run, takes steps in its stride and
## goes off ledges and round the edge of the map. It drives straight through rock and leaves a tunnel. Only bedrock turns
## it round, and after a while it bursts.
extends "res://game/ball.gd"

const RADIUS := 36.0
# Narrower than it looks, so it doesn't hang in the air past the end of a ledge.
const HALF := Vector2(29, 36)
const WEIGHT := 2100.0
## How fast it gets in the open and inside rock, how fast it starts when it's shot or when someone pushes it, and how
## quickly it gets from one to another on the ground.
const SPEED := 420.0
const GRIND := 300.0
const START := 220.0
const SHOVED := 300.0
const PUSH := 1300.0
## From this speed on it knocks out whoever it runs over.
const DEADLY := 260.0
## How far ahead of itself it cuts, so it doesn't have to every tick.
const BITE := 24.0
## How often it can hit bedrock, and how long it can go on for.
const WALLS := 4
const LASTS := 6.0
## How long it has to be left alone for before the same fighter can send it off again, in seconds. A beam hits it every
## tick, and that's still only one push.
const LULL := 0.06
## How far ahead anyone can tell where it's going, in seconds, and how long the steps are.
const FORESEEN := 0.7
const BEAT := 0.05

## Whoever sent it on its way, or -1.
var digger := -1
## Which way it's going: 1 for the right, -1 for the left.
var way := 1.0
## Where it has run into rock this tick, or INF. If it goes through, only its first touch counts.
var wall := Vector2.INF
## What has to go this tick for it to get through, and how many cells that was.
var cut := Rect2()
var bitten := 0
## Whether it has come down hard this tick.
var thud := false
## How far it went this tick.
var step := Vector2.ZERO
## The fighters it's done with, one bit each, until it goes another way.
var struck := 0
var knocks := 0
var age := 0.0
var _hit := 0.0
var _inside := false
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


## Whether this hit sends it off, or is only more of the last one.
func pushed(by: int) -> bool:
	var more := by == digger and age - _hit < LULL
	_hit = age
	return not more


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
		_ghost._inside = _inside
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
	# Look past what it has cut out already. The copy that runs on ahead doesn't cut anything.
	_inside = _inside and stage.ground.hits(box(Vector2(way * (HALF.x * 2 + BITE), 0)))
	if grounded:
		velocity.x = move_toward(velocity.x, way * (GRIND if _inside else SPEED), PUSH * dt)
	_roll(dt)
	step = stage.delta(from, pos)


# It goes over whatever is low and through the rest, and landing doesn't slow it down either. Bedrock turns it round.
func _move(dt: float) -> void:
	var before := velocity
	var through := _through(velocity.x * dt)
	wall = Vector2.INF
	cut = Rect2()
	if through.is_finite():
		pos += through
		velocity.x = 0
	super(dt)
	thud = before.y * down > HARD and velocity.y * down <= 0
	var front := stage.wrap_point(pos + Vector2(way * RADIUS, 0))
	if through.is_finite():
		cut = box().merge(box(Vector2(way * BITE, 0)))
		if not _inside:
			wall = front
		_inside = true
	elif before.x and velocity.x * before.x <= 0:
		wall = front
		knocks += 1
		way = -way
		before.x = -before.x
		struck = 0
		_inside = false
	velocity.x = before.x


# The way it takes through the rock ahead, up a step if there's bedrock at the bottom of it. INF if there's nothing to cut
# through, or no way to.
func _through(travel: float) -> Vector2:
	var rock := stage.ground
	var made := rock.reach_x(box(), travel)
	if made == travel:
		return Vector2.INF
	var steps := [1, 2] if grounded else []
	for cells: int in steps:
		var lifted := box(Vector2(made, -cells * rock.CELL * down))
		if not rock.hits(lifted) and rock.reach_x(lifted, travel - made) == travel - made:
			return Vector2.INF
	for cells: int in [0] + steps:
		var there := Vector2(travel, -cells * rock.CELL * down)
		if not rock.firm(box(there)):
			return there
	return Vector2.INF
