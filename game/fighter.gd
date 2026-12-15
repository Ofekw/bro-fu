extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Powers = preload("res://game/powers.gd")

enum Move { NONE, JUMP, FLIP, KICK, DASH, LAND }
enum Hit { NONE, ABSORB, HURT, KO }

const FULL_HP := 5
const SPEED := 324.0
const GRAVITY := 2100.0
const JUMP_SPEED := 830.0
const KICK_REACH := 6.0
const DASH_WINDOW := 0.175
const DASH_COOLDOWN := 0.82
const DASH_SPEED := 756.0

var id: int
var side: int
var pos: Vector2
var velocity := Vector2.ZERO
var facing := 1.0
var ground: Arena.Platform
var air_jump := true
var dash := 0.0
var recharge := 0.0
var wall := 0.0
var hp := FULL_HP
var ko_by := -1
var power := 0
var volley := 0
var cooldown := 0.0
var protection := 0.0
var absorbed := 0.0
var precise := false
var perfect_flash := 0.0
var haste := 0.0
var frost := 0.0
var _shove := 0.0
var _attack_buffer := 0.0
var _jumping := false
var _wall_grace := 0.0
var _kick_lock := 0.0
var _kick_axis := 0.0
var _ledge_grace := 0.0
var _queued_jump := 0.0


func _init(index: int, team: int, point: Vector2, arena: Arena) -> void:
	id = index
	side = team
	pos = point
	facing = 1.0 if point.x < Arena.WIDTH * 0.5 else -1.0
	for p: Arena.Platform in arena.platforms:
		if p.solid and pos.y == p.pos.y and _overlaps(p):
			ground = p
			break


func center() -> Vector2:
	return pos - Vector2(0, 16)


func clear_buffered_input() -> void:
	_attack_buffer = 0.0
	_queued_jump = 0.0


func wants_attack(seat: Controls.Seat) -> bool:
	if cooldown <= 0.0 and dash <= 0.0 and (_attack_buffer > 0.0 or seat.held & Controls.ATTACK):
		_attack_buffer = 0.0
		return true
	return false


func strike(attacker_x: float, form: int, damage: int, direction: float, blackout := false) -> Hit:
	if hp <= 0:
		return Hit.NONE
	if not blackout and dash > 0.0:
		precise = dash >= DASH_WINDOW - 0.055
		absorbed = 0.22 if precise else 0.16
		if precise:
			recharge = minf(recharge, 0.37)
			perfect_flash = absorbed
		return Hit.ABSORB
	if not blackout and protection > 0.0:
		return Hit.NONE
	hp = maxi(0, hp - damage)
	protection = 0.34
	_shove = direction * 172.0
	velocity.y = -146.0
	_jumping = false
	ground = null
	if form != 0:
		var away := signf(pos.x - attacker_x)
		if away == 0.0:
			away = direction if direction != 0.0 else -facing
		match Powers.effect(form):
			Powers.Effect.PUSH: _shove = away * 570.0
			Powers.Effect.PULL: _shove = -away * 540.0
			Powers.Effect.LIFT: velocity.y = -697.0
			Powers.Effect.FROST: frost = 0.88
	return Hit.KO if hp == 0 else Hit.HURT


func advance(dt: float, seat: Controls.Seat, arena: Arena) -> Move:
	var motion := Move.NONE
	var axis := seat.move_axis()
	cooldown = maxf(0.0, cooldown - dt)
	_attack_buffer = 0.12 if seat.pressed & Controls.ATTACK else maxf(0.0, _attack_buffer - dt)
	protection = maxf(0.0, protection - dt)
	absorbed = maxf(0.0, absorbed - dt)
	perfect_flash = maxf(0.0, perfect_flash - dt)
	haste = maxf(0.0, haste - dt)
	frost = maxf(0.0, frost - dt)
	_shove = move_toward(_shove, 0.0, 1550.0 * dt)
	dash = maxf(0.0, dash - dt)
	recharge = maxf(0.0, recharge - dt)
	_kick_lock = maxf(0.0, _kick_lock - dt)
	_wall_grace = maxf(0.0, _wall_grace - dt)
	_ledge_grace = maxf(0.0, _ledge_grace - dt)
	_queued_jump = maxf(0.0, _queued_jump - dt)
	if seat.pressed & Controls.JUMP:
		_queued_jump = 0.12
	if ground != null:
		_wall_grace = 0.0
		pos.y = ground.pos.y
		_ledge_grace = 0.095
		if not ground.solid:
			ground = null
		elif seat.pressed & Controls.DROP and ground != arena.floor_panel:
			ground = null
			pos.y += 5.0
			velocity.y = 190.0
			_ledge_grace = 0.0
	wall = 0.0
	if ground == null and (pos.x <= Arena.WALL or pos.x >= Arena.WIDTH - Arena.WALL):
		wall = 1.0 if pos.x <= Arena.WALL else -1.0
		_wall_grace = 0.085
	# On the floor only a chord aimed into the rail gets the extra reach.
	var can_kick := _wall_grace > 0.0
	if _queued_jump > 0.0:
		var reach := KICK_REACH if ground == null or axis != 0 else 0.0
		can_kick = can_kick or (axis <= 0 and pos.x <= Arena.WALL + reach) \
			or (axis >= 0 and pos.x >= Arena.WIDTH - Arena.WALL - reach)

	# Ignore pressure held into the wall at takeoff, not a deliberate new input.
	if signf(axis) != _kick_axis or seat.pressed & (Controls.LEFT | Controls.RIGHT):
		_kick_lock = 0.0
	if dash <= 0.0 and _kick_lock <= 0.0:
		if axis != 0.0:
			facing = signf(axis)
			if velocity.x * axis < 0:
				velocity.x = 0
		var accel := 6300.0 if ground else 3650.0
		velocity.x = clampf(velocity.x, -430.0, 430.0)
		if velocity.x * axis > SPEED:
			accel = 620.0
		var speed := SPEED * (0.54 if frost > 0.0 else 1.32 if haste > 0.0 else 1.0)
		velocity.x = move_toward(velocity.x, axis * speed, accel * dt)
	if seat.pressed & Controls.DODGE and recharge <= 0.0:
		var wall_chord := _queued_jump > 0.0 and can_kick
		if wall_chord:
			facing = 1.0 if pos.x < Arena.WIDTH * 0.5 else -1.0
			_queued_jump = 0.0
			_wall_grace = 0.0
			_ledge_grace = 0.0
			ground = null
			air_jump = true
			_jumping = true
		elif wall * facing < 0:
			facing = wall
		velocity = Vector2(facing * 0.84, -0.52) * DASH_SPEED if wall_chord else Vector2(facing * DASH_SPEED, 0)
		dash = DASH_WINDOW
		recharge = DASH_COOLDOWN
		_shove = 0.0
		motion = Move.DASH
	if dash > 0.0:
		if seat.pressed & Controls.JUMP and _queued_jump > 0.0:
			_queued_jump = maxf(_queued_jump, dash + dt)
		if seat.pressed & Controls.ATTACK:
			_attack_buffer = maxf(_attack_buffer, minf(dash + dt + 0.11, 0.30))
		_move(dt, arena)
		return motion

	if _queued_jump > 0.0:
		if ground == null and can_kick:
			motion = Move.KICK
			facing = 1.0 if pos.x < Arena.WIDTH * 0.5 else -1.0
			velocity = Vector2(425.0 * facing, -JUMP_SPEED)
			_kick_lock = 0.075
			_kick_axis = signf(axis)
			_wall_grace = 0.0
			air_jump = true
		elif _ledge_grace > 0.0:
			motion = Move.JUMP
			velocity.y = -JUMP_SPEED
		elif air_jump:
			motion = Move.FLIP
			velocity.y = -JUMP_SPEED * 0.88
			air_jump = false
		if motion != Move.NONE:
			_jumping = true
			ground = null
			_queued_jump = 0.0
			_ledge_grace = 0.0
	if _jumping and velocity.y < -340.0 and not (seat.held & Controls.JUMP) and _kick_lock <= 0.0:
		velocity.y = -340.0
	velocity.y = minf(920.0, velocity.y + GRAVITY * dt)
	if wall * axis < 0.0 and velocity.y > 0:
		velocity.y = minf(velocity.y, 118.0)
	if _move(dt, arena):
		return Move.LAND
	return motion


func _overlaps(p: Arena.Platform) -> bool:
	return pos.x >= p.left() - 6 and pos.x <= p.right() + 6


func _move(dt: float, arena: Arena) -> bool:
	pos.x = clampf(pos.x + (velocity.x + _shove) * dt, Arena.WALL, Arena.WIDTH - Arena.WALL)
	if ground != null:
		if _overlaps(ground):
			velocity.y = 0
			return false
		ground = null
	var next_y := pos.y + velocity.y * dt
	if next_y <= Arena.CEILING:
		pos.y = Arena.CEILING
		velocity.y = 0.0
		return false
	# Sweep feet against both ends of the lift's motion, not just its new height.
	for p: Arena.Platform in arena.platforms:
		if p.solid and _overlaps(p) and pos.y <= p.last_y and next_y >= p.pos.y:
			ground = p
			next_y = p.pos.y
	pos.y = next_y
	if ground == null:
		return false
	var landed := velocity.y > 285.0
	velocity.y = 0
	air_jump = true
	ground.land()
	return landed
