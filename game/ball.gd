## Something round that's loose on the map. It flies, bounces off whatever it hits hard, rolls to a stop
## and rides along on lifts.
extends RefCounted

const Arena = preload("res://game/arena.gd")

const FALL_SPEED := 920.0
# After a knock it bounces off anything it hits faster than this, and keeps this much of its speed.
const HARD := 300.0
const SPRING := 0.4
const SKID := 0.6
const ROLL := 1400.0
const TOUCH := 0.5

var stage: Arena
var down := 1.0
## Its middle.
var pos: Vector2
var velocity := Vector2.ZERO
## Flying or rolling after a knock.
var tumbling := false
var grounded := false
## How far it has rolled over. 0 is upright.
var spin := 0.0
# How far it reaches from its middle, and how hard it's pulled down.
var _half: Vector2
var _weight: float
# The roof, lift or glass it's sitting on, if it isn't rock.
var _seat: Arena.Platform


func _init(point: Vector2, half: Vector2, weight: float, arena: Arena) -> void:
	stage = arena
	down = arena.down
	pos = point
	_half = half
	_weight = weight


func center() -> Vector2:
	return pos


func box(offset := Vector2.ZERO) -> Rect2:
	return Rect2(pos + offset - _half, _half * 2)


## Put it somewhere else, off whatever it was sitting on.
func center_on(point: Vector2) -> void:
	pos = stage.wrap_point(point)
	_let_go()


# Into the air, to the same height whatever the gravity.
func _lift_off(speed: Vector2) -> void:
	velocity = Vector2(speed.x, -speed.y * sqrt(stage.gravity) * down)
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
	if down != stage.down:
		down = stage.down
		_let_go()
	if not grounded:
		return
	var rock := stage.ground
	if not _seat:
		grounded = rock.reach_y(box(), TOUCH * down) != TOUCH * down
		return
	pos.x += rock.reach_x(box(), _seat.shift_x)
	var lift := wrapf(_seat.surface(down) - pos.y - _half.y * down, -stage.height * 0.5, stage.height * 0.5)
	var carried := rock.reach_y(box(), lift)
	pos.y += carried
	if not _seat.solid or carried != lift or not _over(_seat):
		_let_go()


# One tick of falling, bouncing and rolling.
func _roll(dt: float) -> void:
	if not grounded:
		velocity.y = down * minf(FALL_SPEED, velocity.y * down + _weight * stage.gravity * dt)
	_move(dt)
	spin = wrapf(spin + velocity.x * dt / _half.y, -PI, PI) if tumbling else move_toward(spin, 0.0, 12.0 * dt)


func _over(p: Arena.Platform) -> bool:
	return pos.x >= p.left() - _half.x and pos.x <= p.right() + _half.x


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
	var base := pos.y + _half.y * down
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
	pos = stage.wrap_point(Vector2(pos.x, next - _half.y * down))
	if not landed:
		return
	var speed := velocity.y * down
	if tumbling and speed > HARD:
		velocity = Vector2(velocity.x * SKID, -speed * SPRING * down)
		_seat = null
		return
	velocity.y = 0.0
	grounded = true
