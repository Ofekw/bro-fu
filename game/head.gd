## A knocked-out fighter's head. Its owner hops it about until a teammate picks it up, which puts them
## back in the fight, or until its time runs out.
extends RefCounted

const Arena = preload("res://game/arena.gd")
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
const FALL_SPEED := 920.0
# Speeds sideways and up: coming off, hopping along, leaping, getting booted and bouncing off a rival.
const POP_SPEED := Vector2(220, 380)
const HOP_SPEED := Vector2(210, 345)
const LEAP_SPEED := Vector2(380, 1000)
const PUNT_SPEED := Vector2(640, 460)
const BOUNCE_SPEED := Vector2(160, 300)
## Holding jump this long makes a leap. Any less is an ordinary jump, higher the longer it's held.
const WINDUP_TIME := 0.45
const JUMP_SPEED := 430.0
# How quickly it can change speed: steering a hop, bending a leap and rolling to a stop.
const STEER := 2400.0
const BEND := 900.0
const ROLL := 1400.0
# After a knock it bounces off anything it hits faster than this, and keeps this much of its speed.
const HARD := 300.0
const SPRING := 0.4
const SKID := 0.6
const TOUCH := 0.5

var stage: Arena
var down := 1.0
## Its middle.
var pos: Vector2
var velocity := Vector2.ZERO
var facing := 1.0
## Seconds left before it's gone for good.
var left := LIFE
## How far a leap is wound up, 0 to 1. It stays wound for as long as jump is held.
var windup := 0.0
## In a fully wound leap. Nobody can boot it then, and it bowls over any rival it hits.
var leaping := false
## Flying or rolling after a knock, until it lands and its owner does something.
var tumbling := false
var grounded := false
## How far it has rolled over. 0 is upright.
var spin := 0.0
# The roof, lift or glass it's sitting on, if it isn't rock.
var _seat: Arena.Platform
# Every rival who has booted it, one bit each.
var _booted := 0


func _init(point: Vector2, way: Vector2, look: float, arena: Arena) -> void:
	stage = arena
	down = arena.down
	pos = point
	facing = look
	_fling(Vector2(way.x * POP_SPEED.x, POP_SPEED.y))


func center() -> Vector2:
	return pos


func box(offset := Vector2.ZERO) -> Rect2:
	return Rect2(pos + offset - HALF, HALF * 2)


## Put it somewhere else, off whatever it was sitting on.
func center_on(point: Vector2) -> void:
	pos = stage.wrap_point(point)
	_let_go()


## Whether it has finished coming off, so that people can touch it.
func loose() -> bool:
	return left <= LIFE - LOOSE


func booted_by(rival: int) -> bool:
	return bool(_booted & (1 << rival))


## Run into by a rival. Each of them gets to boot it once, and never out of a leap. Returns whether they did.
func punt(rival: int, way: float) -> bool:
	if leaping or booted_by(rival):
		return false
	_booted |= 1 << rival
	_fling(Vector2(way * PUNT_SPEED.x, PUNT_SPEED.y))
	return true


## Come off the rival it has just bowled over.
func rebound(way: float) -> void:
	_fling(Vector2(way * BOUNCE_SPEED.x, BOUNCE_SPEED.y))


## One tick, given where the teammate is that a leap should bend towards.
func advance(dt: float, input: Controls.Seat, mate: Vector2) -> Move:
	left -= dt
	if down != stage.down:
		down = stage.down
		_let_go()
	_stay_put()
	var motion := _act(dt, input, mate)
	if not grounded:
		velocity.y = down * minf(FALL_SPEED, velocity.y * down + GRAVITY * stage.gravity * dt)
	_move(dt)
	spin = wrapf(spin + velocity.x * dt / RADIUS, -PI, PI) if tumbling else move_toward(spin, 0.0, 12.0 * dt)
	return motion


# Left and right hop it along. Holding jump keeps it still while a leap winds up.
func _act(dt: float, input: Controls.Seat, mate: Vector2) -> Move:
	var axis := input.move_axis()
	var held := bool((input.held | input.pressed) & Controls.JUMP)
	if axis:
		facing = signf(axis)
	if not grounded:
		if not held:
			windup = 0.0
		if leaping:
			velocity.x = move_toward(velocity.x, _heading(axis, mate), BEND * dt)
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
		velocity.x = _heading(axis, mate)
		return Move.LEAP
	if axis:
		_lift_off(Vector2(axis * HOP_SPEED.x, HOP_SPEED.y))
		return Move.HOP
	velocity.x = move_toward(velocity.x, 0.0, ROLL * dt)
	tumbling = tumbling and velocity.x != 0.0
	return Move.NONE


# The sideways speed that brings a leap down on the teammate, unless its owner is steering away from them.
func _heading(axis: float, mate: Vector2) -> float:
	var gap := stage.delta(pos, mate) if mate.is_finite() else Vector2.INF
	if not gap.is_finite() or axis * gap.x < 0.0:
		return axis * LEAP_SPEED.x
	var pull := GRAVITY * stage.gravity
	var rise := -velocity.y * down
	# When it comes down to their height, or gets to the top if they're higher than that.
	var time := (rise + sqrt(maxf(0.0, rise * rise + 2.0 * pull * gap.y * down))) / pull
	return clampf(gap.x / maxf(time, 0.05), -LEAP_SPEED.x, LEAP_SPEED.x)


# Into the air, to the same height whatever the gravity.
func _lift_off(speed: Vector2) -> void:
	velocity = Vector2(speed.x, -speed.y * sqrt(stage.gravity) * down)
	windup = 0.0
	leaping = false
	tumbling = false
	_let_go()


func _fling(speed: Vector2) -> void:
	_lift_off(speed)
	tumbling = true


func _let_go() -> void:
	grounded = false
	_seat = null


# Go along with a lift, and notice when there's nothing underneath any more.
func _stay_put() -> void:
	if not grounded:
		return
	var rock := stage.ground
	if not _seat:
		grounded = rock.reach_y(box(), TOUCH * down) != TOUCH * down
		return
	pos.x += rock.reach_x(box(), _seat.shift_x)
	var lift := wrapf(_seat.surface(down) - pos.y - HALF.y * down, -stage.height * 0.5, stage.height * 0.5)
	var carried := rock.reach_y(box(), lift)
	pos.y += carried
	if not _seat.solid or carried != lift or not _over(_seat):
		_let_go()


func _over(p: Arena.Platform) -> bool:
	return pos.x >= p.left() - HALF.x and pos.x <= p.right() + HALF.x


func _move(dt: float) -> void:
	var rock := stage.ground
	var travel := velocity.x * dt
	var made := rock.reach_x(box(), travel)
	if made != travel and grounded:
		# Roll over anything low.
		for cells: int in [1, 2]:
			var lifted := box(Vector2(made, -cells * rock.CELL * down))
			if not rock.hits(lifted) and rock.reach_x(lifted, travel - made) == travel - made:
				pos.y -= cells * rock.CELL * down
				made = travel
				_seat = null
				break
	pos.x += made
	if made != travel:
		velocity.x *= -SPRING if absf(velocity.x) > HARD else 0.0
	if grounded:
		pos = stage.wrap_point(pos)
		return
	var base := pos.y + HALF.y * down
	var next := base + velocity.y * dt
	if velocity.y * down < 0.0:
		var rise := next - base
		var headroom := rock.reach_y(box(), rise)
		if headroom != rise:
			next = base + headroom
			velocity.y = 0.0
	var landed := false
	for p: Arena.Platform in stage.platforms:
		if not p.solid or not _over(p):
			continue
		var surface := p.surface(down)
		# Already below where it was a tick ago, so the next one down is a whole map further.
		if (base - surface - p.last_y + p.pos.y) * down > 0.0:
			surface += stage.height * down
		if (next - surface) * down >= 0.0:
			next = surface
			_seat = p
			landed = true
	var fall := next - base
	if fall * down >= 0.0:
		# Look just past the move, so skimming along the rock counts as landing on it.
		var room := rock.reach_y(box(), fall + TOUCH * down)
		if absf(room) <= absf(fall):
			next = base + room
			_seat = null
			landed = true
	pos = stage.wrap_point(Vector2(pos.x, next - HALF.y * down))
	if not landed:
		return
	var speed := velocity.y * down
	if tumbling and speed > HARD:
		velocity = Vector2(velocity.x * SKID, -speed * SPRING * down)
		_seat = null
		return
	velocity.y = 0.0
	grounded = true
	leaping = false
