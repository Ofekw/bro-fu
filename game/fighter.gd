extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Powers = preload("res://game/powers.gd")

enum Move { NONE, JUMP, FLIP, KICK, DASH, LAND, LAUNCH, WARP }
enum Hit { NONE, ABSORB, HURT, KO }

const FULL_HP := 1
const HALF_HEIGHT := 16.0
const HALF_WIDTH := 6.0
const SPEED := 324.0
const GRAVITY := 2100.0
const JUMP_SPEED := 830.0
const KICK_REACH := 6.0
const DASH_WINDOW := 0.175
const DASH_COOLDOWN := 0.82
const DASH_SPEED := 900.0
const COAST_TIME := 0.18
const CLIMB_TIME := 0.28
const HANG_TIME := 0.46
const GRIP_TIME := 1.6
const ENTRY_TIME := 0.7
const SHIELD_FLASH := 0.18
const IMPULSE_DECAY := 1550.0
# Rock this low is stepped over at a run, and half as much in the air.
const STEP := 16.0
const LIP := 8.0
# Rock beside this part of the body is a wall to grip and kick. Below it is only a lip.
const CHEST := Vector2(8, 28)
const TOUCH := 0.5

var id: int
var side: int
var stage: Arena
var down := 1.0
var pos: Vector2
var velocity := Vector2.ZERO
var facing := 1.0
var aim := Vector2.RIGHT
var impact := Vector2.ZERO
var ground: Arena.Platform
var air_jump := true
var dash := 0.0
var coast := 0.0
var transfers := 0
var door_locked := false
var gripping := false
var grip_time := 0.0
var recharge := 0.0
var wall := 0.0
var hp := FULL_HP
var return_in := 0.0
var entry := 0.0
var ammo: int
var capacity: int
var shielded := false
var ko_by := -1
var power := 0
var volley := 0
var cooldown := 0.0
var protection := 0.0
var absorbed := 0.0
var precise := false
var perfect_flash := 0.0
var refill_flash := 0.0
var haste := 0.0
var frost := 0.0
# Draw the body this far from its true height, so running over steps looks smooth.
var settle := 0.0
var _perch := Arena.Platform.new(0, 0, 2 * HALF_WIDTH, Arena.Kind.ROCK)
var _shove := 0.0
var _cast_step := Vector2.ZERO
var _attack_buffer := 0.0
var _jumping := false
var _wall_grace := 0.0
var _wall_normal := 0.0
var _kick_lock := 0.0
var _kick_axis := 0.0
var _last_axis := 0.0
var _ledge_grace := 0.0
var _queued_jump := 0.0
var _queued_roof_jump := false


func _init(index: int, team: int, point: Vector2, arena: Arena) -> void:
	id = index
	side = team
	stage = arena
	down = arena.down
	pos = point
	capacity = arena.rules.ammo
	ammo = capacity
	shielded = arena.rules.start_shield
	power = arena.rules.starting_power(arena.map_seed)
	facing = 1.0 if point.x < arena.width * 0.5 else -1.0
	aim = Vector2(facing, 0)
	_find_footing()


func center() -> Vector2:
	return pos - Vector2(0, HALF_HEIGHT * down)


func box(offset := Vector2.ZERO) -> Rect2:
	return Rect2(center() + offset - Vector2(HALF_WIDTH, HALF_HEIGHT), Vector2(HALF_WIDTH, HALF_HEIGHT) * 2)


func _on_rock() -> bool:
	return stage.ground.reach_y(box(), TOUCH * down) != TOUCH * down


# Stand on the roof or rock exactly at the feet, if there is any.
func _find_footing() -> void:
	ground = null
	for p: Arena.Platform in stage.platforms:
		if p.solid and pos.y == p.pos.y and overlaps_x(p):
			ground = p
			pos.y = p.surface(down)
			return
	if _on_rock():
		_perch.pos = pos
		ground = _perch


func align_gravity() -> void:
	if down == stage.down:
		return
	# Flip about the hitbox, not the feet. No teleport through a passing pulse.
	pos.y += HALF_HEIGHT * (stage.down - down)
	down = stage.down
	pos.x = _clear_posts(pos.x)
	ground = null
	gripping = false
	wall = 0
	_wall_grace = 0
	_ledge_grace = 0
	_jumping = false
	air_jump = true


func estimated_travel(seconds: float, speed_limit: float) -> Vector2:
	# Lead the part of the cast step still moving at contact, not a sustained leap.
	var step := _cast_step.move_toward(Vector2.ZERO, IMPULSE_DECAY * seconds)
	var speed := (velocity + step).limit_length(speed_limit)
	var vertical := minf(seconds, 0.1) if _cast_step.y else seconds
	return Vector2(speed.x * seconds, speed.y * vertical)


func clear_buffered_input() -> void:
	_attack_buffer = 0.0
	_queued_jump = 0.0
	_queued_roof_jump = false


func tracks_aim(seat: Controls.Seat) -> bool:
	# Keep the angle, not a screen coordinate, through a queued shot or dash.
	return bool(seat.pressed & Controls.ATTACK) or (_attack_buffer <= 0 and not (seat.queued & Controls.ATTACK))


func wants_attack() -> bool:
	if ammo > 0 and cooldown <= 0.0 and dash <= 0.0 and _attack_buffer > 0.0:
		_attack_buffer = 0.0
		return true
	return false


func begin_cast() -> void:
	entry = 0.0
	ammo -= 1
	cooldown = Powers.interval(power)
	volley += 1
	if not power:
		return
	# Decay this separately so a counter can't amplify a shield-break shove.
	match Powers.effect(power):
		Powers.Effect.PUSH: _cast_step = -aim * 240.0
		Powers.Effect.PULL: _cast_step = aim * 240.0
		Powers.Effect.LIFT: _cast_step = Vector2.UP * 380.0 * down


func strike(form: int, direction: Vector2, blackout := false, charge_claims: Array[int] = []) -> Hit:
	if hp <= 0:
		return Hit.NONE
	if not blackout and dash > 0.0:
		precise = dash >= DASH_WINDOW - 0.055
		absorbed = 0.22 if precise else 0.16
		if precise:
			recharge = minf(recharge, 0.37)
			perfect_flash = absorbed
			if ammo < capacity and id not in charge_claims:
				charge_claims.append(id)
				refill_flash = absorbed
				ammo += 1
		return Hit.ABSORB
	if entry > 0.0 or protection > 0.0:
		return Hit.NONE
	impact = direction
	if not shielded:
		hp = 0
		return Hit.KO
	shielded = false
	protection = SHIELD_FLASH
	_shove = direction.x * 172.0
	coast = 0.0
	gripping = false
	_cast_step = Vector2.ZERO
	velocity.y = -146.0 * down
	_jumping = false
	ground = null
	if form != 0:
		match Powers.effect(form):
			Powers.Effect.PUSH, Powers.Effect.PULL:
				var force := 570.0 if Powers.effect(form) == Powers.Effect.PUSH else -540.0
				_shove = direction.x * force
				velocity.y += direction.y * force
			Powers.Effect.LIFT: velocity.y = -697.0 * down
			Powers.Effect.FROST: frost = 0.88
	return Hit.HURT


func advance(dt: float, seat: Controls.Seat, arena: Arena) -> Move:
	# Flip can expire before this tick's input. Count only grace that survives this tick.
	var roof_before_flip := down != stage.down and (ground != null or _ledge_grace > dt)
	align_gravity()
	var motion := Move.NONE
	var axis := seat.move_axis()
	var fresh_steer := signf(axis) != _last_axis or bool(seat.pressed & (Controls.LEFT | Controls.RIGHT))
	_last_axis = signf(axis)
	entry = maxf(0.0, entry - dt)
	cooldown = maxf(0.0, cooldown - dt)
	var shooting := ammo > 0 and bool(seat.pressed & Controls.ATTACK)
	_attack_buffer = 0.12 if shooting else maxf(0.0, _attack_buffer - dt)
	protection = maxf(0.0, protection - dt)
	absorbed = maxf(0.0, absorbed - dt)
	perfect_flash = maxf(0.0, perfect_flash - dt)
	refill_flash = maxf(0.0, refill_flash - dt)
	haste = maxf(0.0, haste - dt)
	frost = maxf(0.0, frost - dt)
	settle = move_toward(settle, 0.0, maxf(120.0, absf(settle) * 30.0) * dt)
	_shove = move_toward(_shove, 0.0, IMPULSE_DECAY * dt)
	_cast_step = _cast_step.move_toward(Vector2.ZERO, IMPULSE_DECAY * dt)
	if dash > 0 and dash <= dt and arena.rules.flow and velocity.x:
		coast = COAST_TIME
	dash = maxf(0.0, dash - dt)
	recharge = maxf(0.0, recharge - dt)
	_kick_lock = maxf(0.0, _kick_lock - dt)
	_wall_grace = maxf(0.0, _wall_grace - dt)
	_ledge_grace = maxf(0.0, _ledge_grace - dt)
	_queued_jump = maxf(0.0, _queued_jump - dt)
	if door_locked and arena.station_at(pos, arena.doors) < 0:
		door_locked = false
	if seat.pressed & Controls.JUMP:
		_queued_jump = 0.12
		_queued_roof_jump = false
	if ground != null:
		_wall_grace = 0.0
		# A lift can carry a pilot along the rock, but never into it.
		pos.x += arena.ground.reach_x(box(), ground.shift_x)
		var ride := ground.surface(down) - pos.y
		var carried := arena.ground.reach_y(box(), ride)
		pos.y = ground.surface(down) if carried == ride else pos.y + carried
		if not axis or not rail_normal(arena):
			grip_time = 0.0
		_ledge_grace = 0.095
		if not ground.solid or carried != ride or (ground == _perch and not _on_rock()):
			ground = null
		elif seat.pressed & Controls.DROP and not ground.is_block():
			var door := arena.station_at(pos, arena.doors)
			if door >= 0 and not door_locked and dash <= 0 and not (seat.pressed & Controls.DODGE):
				var destination := arena.doors[1 - door]
				pos = destination
				_find_footing()
				transfers += 1
				door_locked = true
				return Move.WARP
			if not _on_rock():
				ground = null
				pos.y += arena.ground.reach_y(box(), 5.0 * down)
				velocity.y = 190.0 * down
				_ledge_grace = 0.0
				_queued_roof_jump = false
	wall = rail_normal(arena) if not ground else 0.0
	if wall:
		_wall_grace = 0.085
		_wall_normal = wall
	var kick := _wall_normal if _wall_grace > 0.0 else 0.0
	if _queued_jump > 0.0:
		var reach := KICK_REACH if ground == null or axis != 0 else 0.0
		var nearby := rail_normal(arena, reach)
		if nearby and nearby * axis <= 0:
			kick = nearby
		elif kick * axis > 0:
			kick = 0

	# Ignore pressure held into the wall at takeoff, not a deliberate new input.
	if signf(axis) != _kick_axis or seat.pressed & (Controls.LEFT | Controls.RIGHT):
		_kick_lock = 0.0
	if axis * velocity.x < 0.0 or _kick_lock > 0.0:
		coast = 0.0
	if dash <= 0.0 and _kick_lock <= 0.0:
		if axis != 0.0:
			facing = signf(axis)
			if velocity.x * axis < 0:
				velocity.x = 0
		var accel := 6300.0 if ground else 3650.0
		velocity.x = clampf(velocity.x, -430.0, 430.0)
		var speed := SPEED * (0.54 if frost > 0.0 else 1.32 if haste > 0.0 else 1.0)
		if arena.world == Arena.Rules.World.RUSH:
			speed = minf(430, speed * 1.3)
		if velocity.x * axis > speed:
			accel = 620.0
		var running := move_toward(velocity.x, axis * speed, accel * dt)
		# Forward blends into a run without spending the remaining glide.
		if coast > 0.0:
			coast = maxf(0.0, coast - dt)
			var glide := 470.0 * pow(coast / COAST_TIME, 1.5)
			if glide > absf(running):
				running = signf(velocity.x) * glide
		velocity.x = running
	if seat.pressed & Controls.DODGE and recharge <= 0.0:
		var wall_chord := _queued_jump > 0.0 and kick != 0.0
		if wall_chord:
			facing = kick
			_queued_jump = 0.0
			_wall_grace = 0.0
			_ledge_grace = 0.0
			ground = null
			air_jump = true
			_jumping = true
		elif not ground:
			# After Drop the feet can no longer grip, but the head still hits the post.
			var dash_wall := wall if wall else _post_normal(arena, 0.0, true)
			if dash_wall * facing < 0:
				facing = dash_wall
		var speed := DASH_SPEED if arena.rules.flow else 756.0
		velocity = Vector2(facing * 0.84, -0.52 * down) * speed if wall_chord else Vector2(facing * speed, 0)
		dash = DASH_WINDOW
		coast = 0.0
		gripping = false
		recharge = DASH_COOLDOWN
		_shove = 0.0
		_cast_step = Vector2.ZERO
		motion = Move.DASH
	if dash > 0.0:
		if seat.pressed & Controls.JUMP and _queued_jump > 0.0:
			_queued_jump = maxf(_queued_jump, dash + dt)
			# Judge footing at the press, before the dash carries us past the edge.
			_queued_roof_jump = _ledge_grace > 0.0 or (roof_before_flip and not (seat.pressed & Controls.DROP))
		if shooting:
			_attack_buffer = maxf(_attack_buffer, minf(dash + dt + 0.11, 0.30))
		_move(dt, arena)
		return motion

	if _queued_jump > 0.0:
		if ground == null and kick:
			motion = Move.KICK
			facing = kick
			velocity = Vector2(425.0 * facing, -JUMP_SPEED * down)
			_kick_lock = 0.075
			_kick_axis = signf(axis)
			_wall_grace = 0.0
			air_jump = true
		elif _ledge_grace > 0.0 or _queued_roof_jump:
			if ground and arena.station_at(pos, arena.pods) >= 0:
				motion = Move.LAUNCH
				facing = signf(arena.width * 0.5 - pos.x)
				# Clear the near crown without overshooting through the sky seam.
				var launch := 2090.0 if arena.rules.wide else 1330.0
				velocity = Vector2(402 * facing, -launch * sqrt(arena.gravity) * down)
				_kick_lock = 0.32
				_kick_axis = 0
				coast = 0
			else:
				motion = Move.JUMP
				velocity.y = -JUMP_SPEED * down
		elif air_jump:
			motion = Move.FLIP
			velocity.y = -JUMP_SPEED * down * 0.88
			air_jump = false
		if motion != Move.NONE:
			_jumping = motion != Move.LAUNCH
			ground = null
			_queued_jump = 0.0
			_ledge_grace = 0.0
	if _jumping and velocity.y * down < -340.0 and not (seat.held & Controls.JUMP) and _kick_lock <= 0.0:
		velocity.y = -340.0 * down
	var rail := wall if not ground else rail_normal(arena)
	var can_grip := not ground or (fresh_steer and grip_time == 0)
	gripping = arena.rules.climb and can_grip and rail * axis < 0.0 and grip_time < GRIP_TIME \
		and (gripping or velocity.y * down >= 0) and motion == Move.NONE and protection <= 0 and not _cast_step
	if gripping:
		ground = null
		_ledge_grace = 0.0
		grip_time += dt
		velocity.y = down * (-192.0 if grip_time <= CLIMB_TIME else 0.0 if grip_time <= HANG_TIME else 54.0)
	else:
		velocity.y = down * minf(920.0, velocity.y * down + GRAVITY * arena.gravity * dt)
	if _move(dt, arena):
		return Move.LAND
	return motion


func overlaps_x(p: Arena.Platform, offset := 0.0) -> bool:
	var x := pos.x + offset
	if p.is_block():
		return x > p.left() - HALF_WIDTH and x < p.right() + HALF_WIDTH
	return x >= p.left() - HALF_WIDTH and x <= p.right() + HALF_WIDTH


func overlaps_y(block: Arena.Platform) -> bool:
	# Use the same feet coordinate as the landing sweep: center() can round a lip away.
	return (pos.y - block.surface(down)) * down > 0 and (pos.y - block.surface(-down)) * down < 2 * HALF_HEIGHT


func rail_normal(arena: Arena, extra := 0.0) -> float:
	for block: Arena.Platform in arena.blocks:
		if overlaps_y(block) and absf(pos.x - block.pos.x) <= block.width * 0.5 + HALF_WIDTH + extra:
			return signf(pos.x - block.pos.x)
	var post := _post_normal(arena, extra, false)
	return post if post else _rock_normal(arena.ground, extra)


func _rock_normal(rock: Arena.Ground, extra: float) -> float:
	var reach := Vector2(extra + TOUCH, CHEST.y - CHEST.x)
	var top := minf(pos.y - CHEST.x * down, pos.y - CHEST.y * down)
	var left := rock.hits(Rect2(Vector2(pos.x - HALF_WIDTH - reach.x, top), reach))
	var right := rock.hits(Rect2(Vector2(pos.x + HALF_WIDTH, top), reach))
	if left and right:
		# In a narrow shaft, use the wall being pushed against or the one ahead.
		return -_last_axis if _last_axis else -facing
	return 1.0 if left else -1.0 if right else 0.0


func _post_normal(arena: Arena, extra: float, full_body: bool) -> float:
	for post: Vector2 in arena.rails:
		var height := (arena.face(post).y - pos.y) * down
		if height >= Arena.RAIL_HEIGHT or (height <= -2 * HALF_HEIGHT if full_body else height < 0):
			continue
		var gap := pos.x - post.x
		if absf(gap) <= Arena.RAIL_REACH + extra:
			return signf(gap)
	return 0.0


func _clear_posts(next_x: float) -> float:
	for post: Vector2 in stage.rails:
		var height := (stage.face(post).y - pos.y) * down
		if height <= -2 * HALF_HEIGHT or height >= Arena.RAIL_HEIGHT:
			continue
		# Keep the approach side on a dash. A vertical entry exactly on the
		# centerline slides toward the outside, mirrored across the arena.
		var side := signf(pos.x - post.x)
		if not side:
			side = -1 if post.x < stage.width * 0.5 else 1
		var face := post.x + side * Arena.RAIL_REACH
		if (next_x - face) * side < 0:
			next_x = face
			if velocity.x * side < 0:
				velocity.x = 0
				coast = 0.0
	return next_x


func _move(dt: float, arena: Arena) -> bool:
	var next_x := pos.x + (velocity.x + _shove + _cast_step.x) * dt
	for block: Arena.Platform in arena.blocks:
		if not overlaps_y(block):
			continue
		var side := signf(pos.x - block.pos.x)
		var face := block.pos.x + side * (block.width * 0.5 + HALF_WIDTH)
		if (next_x - face) * side < 0.0 and (next_x - pos.x) * side < 0.0:
			next_x = face
			velocity.x = 0
			coast = 0.0
	pos.x = wrapf(pos.x + _walk(arena.ground, _clear_posts(next_x) - pos.x), 0, arena.width)
	var vertical := velocity.y + _cast_step.y
	if ground != null:
		if vertical * down >= 0 and ((ground != _perch and overlaps_x(ground)) or _follow(arena)):
			velocity.y = 0
			return false
		ground = null
	var next_y := pos.y + vertical * dt
	if vertical * down < 0:
		for block: Arena.Platform in arena.blocks:
			if not overlaps_x(block):
				continue
			var limit := block.surface(-down) + 2 * HALF_HEIGHT * down
			if (pos.y - limit) * down >= 0 and (next_y - limit) * down <= 0:
				next_y = limit
				velocity.y = 0
				_cast_step.y = 0
		var rise := next_y - pos.y
		var headroom := arena.ground.reach_y(box(), rise)
		if headroom != rise and not _round_corner(arena.ground, rise):
			next_y = pos.y + headroom
			velocity.y = 0
			_cast_step.y = 0
	# Sweep feet against both ends of the lift's motion, not just its new height.
	for p: Arena.Platform in arena.platforms:
		if not p.solid or not overlaps_x(p):
			continue
		var surface := p.surface(down)
		var previous := surface + (p.last_y - p.pos.y)
		# Sweep to the next copy of the face, not across the gap between images.
		if (pos.y - previous) * down > 0:
			surface += arena.height * down
		if (next_y - surface) * down >= 0:
			ground = p
			next_y = surface
	var fall := next_y - pos.y
	if fall * down >= 0:
		# Look just past the move, so skimming along the rock counts as landing on it.
		var room := arena.ground.reach_y(box(), fall + TOUCH * down)
		if absf(room) <= absf(fall):
			ground = _perch
			next_y = pos.y + room
	pos.y = wrapf(next_y - HALF_HEIGHT * down, Arena.TOP, arena.bottom) + HALF_HEIGHT * down
	# Entering through the cap or one-way base must not leave the pilot inside cover.
	pos.x = _clear_posts(pos.x)
	if ground == null:
		return false
	_perch.pos = pos
	var landed := velocity.y * down > 285.0
	velocity.y = 0
	_cast_step.y = 0
	air_jump = true
	gripping = false
	ground.land()
	return landed


# Move sideways through the rock, stepping onto anything low enough. Returns the distance made.
func _walk(rock: Arena.Ground, travel: float) -> float:
	var made := 0.0
	var climb := STEP if ground else LIP
	while true:
		made += rock.reach_x(box(Vector2(made, 0)), travel - made)
		if absf(travel - made) < 0.001:
			return made
		var rise := _low_lip(rock, made, signf(travel), climb)
		if not rise:
			velocity.x = 0
			coast = 0.0
			return made
		pos.y -= rise * down
		settle += rise * down
		if ground:
			ground = _perch
	return made


# How far to step up to clear the rock just ahead, or 0 if it's a wall.
func _low_lip(rock: Arena.Ground, made: float, way: float, climb: float) -> float:
	if not ground and velocity.y * down < 0:
		return 0.0
	var feet := (pos.y - rock.origin.y) * down
	var rise := feet - floorf((feet - rock.SKIN) / rock.CELL) * rock.CELL
	while rise <= climb:
		var lifted := box(Vector2(made, -rise * down))
		if rock.hits(lifted):
			return 0.0
		if rock.reach_x(lifted, way) == way:
			return rise
		rise += rock.CELL
	return 0.0


# Stay on the ground down a slope or a small step.
func _follow(arena: Arena) -> bool:
	var drop := arena.ground.reach_y(box(), STEP * down)
	var footing := _perch if absf(drop) < STEP else null
	if ground == _perch:
		for p: Arena.Platform in arena.platforms:
			var gap := (p.surface(down) - pos.y) * down
			if p.solid and overlaps_x(p) and gap >= 0 and gap <= absf(drop):
				drop = gap * down
				footing = p
	if not footing:
		return false
	ground = footing
	pos.y += drop
	settle -= drop
	_perch.pos = pos
	ground.land()
	return true


# Slip past a corner the head only just catches, rather than losing the jump to it.
func _round_corner(rock: Arena.Ground, rise: float) -> bool:
	for nudge: float in [2.0, 4.0, 6.0]:
		for way: float in [facing, -facing]:
			var shift := nudge * way
			if shift * _last_axis >= 0 and rock.reach_x(box(), shift) == shift and rock.reach_y(box(Vector2(shift, 0)), rise) == rise:
				pos.x = wrapf(pos.x + shift, 0, stage.width)
				return true
	return false
