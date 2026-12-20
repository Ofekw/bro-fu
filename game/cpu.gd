extends RefCounted

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const REPLY_TIME := 0.22
const CLOSE_RANGE := 120.0
const FOLLOW_UP_RANGE := 200.0
const SIGHT_TIME := 0.16
const DOUBLE_JUMP_RISE := 265.0

var _rng := RandomNumberGenerator.new()
var _map := 0
var _pilot: Fighter
var _reaction := 0.0
var _jump_time := 0.0
var _line_up := 0.0
var _countering := false
var _backstep := 0.0
var _reach := 0.0
var _loaded := true
var _spotted := Vector2.ZERO
var _refill_for: Arena.Platform
var _foothold: Arena.Platform
var _pay_refill := false


func _init(key: int, id: int) -> void:
	_rng.seed = key * 1337 + id * 17
	_reach = _rng.randf_range(134, 244)


func reset_intent(map: int) -> void:
	_map = map
	_pilot = null
	_loaded = true
	_spotted = Vector2.ZERO
	_line_up = _rng.randf_range(1.85, 3.25)
	_reaction = _rng.randf_range(0.06, 0.28)


func drive(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if _map != game.map:
		reset_intent(game.map)
	if _pilot != body:
		_pilot = body
		_jump_time = 0.0
		_countering = false
		_backstep = 0.0
		_refill_for = null
		_foothold = null
	if body.ammo and not _loaded:
		_line_up = _rng.randf_range(0.2, 0.48)
	_loaded = body.ammo > 0
	_reaction -= dt
	_jump_time -= dt
	_line_up -= dt
	seat.button(Controls.JUMP, _jump_time > 0)
	seat.button(Controls.DODGE, false)
	seat.button(Controls.DROP, false)
	# A committed shot has its own beat, independent of the next decision.
	var release := _backstep != 0.0 and _line_up <= 0.0
	seat.button(Controls.ATTACK, release and _clear_shot(body, seat, game.nearest_rival(body)))
	if release:
		_backstep = 0.0
	if _reaction > 0:
		return
	_reaction = _rng.randf_range(0.085, 0.19)
	var rival := game.nearest_rival(body)
	if rival and not game.carrying(body) and not _backstep and not release:
		_aim_at(game, body, seat, rival)
	if game.mode == Series.Mode.PAY:
		_chase_pay(game, body, seat, rival)
		return
	if game.job:
		_run_job(game, body, seat)
		return
	if not rival:
		return
	var delta := _route(game.arena, body.pos, rival.pos)
	var pad := game.arena.special()
	var prize := pad != null and _seek_prize(game, body, pad)
	var dry := not body.ammo
	var detour := dry or (body.ammo == 1 and body.capacity >= 4 and not prize)
	var ammo := _supply(game, body) if detour else Vector2.INF
	if ammo.is_finite() and prize and pad.power:
		if game.arena.delta(body.pos, pad.pos).length() <= ammo.length() + 120:
			ammo = Vector2.INF
	var seeking := prize or ammo.is_finite()
	var midpoint := game.arena.width * 0.5
	var fleeing := game.edge > 0 and absf(body.pos.x - midpoint) > midpoint - 85 - game.edge
	var travel := delta
	if not ammo.is_finite():
		_foothold = null
	if fleeing:
		travel = Vector2(midpoint - body.pos.x, 0)
	elif _backstep:
		travel = Vector2(_backstep, 0)
		# Suppress incidental hops too: a launch would carry us off the shown line.
		seeking = seeking or _on_pad(body, seat)
	elif _countering:
		travel = Vector2(0, -90 * body.down)
	elif ammo.is_finite():
		travel = _cache_route(game.arena, body, ammo)
	elif prize:
		travel = _route(game.arena, body.pos, pad.pos)
	elif absf(delta.x) < _reach:
		travel.x = -signf(delta.x) * 106 if absf(delta.x) < 88 or body.ammo == 0 else 0.0
	_steer(game, body, seat, travel, seeking, fleeing)


func _route(stage: Arena, start: Vector2, goal: Vector2) -> Vector2:
	var travel := stage.delta(start, goal)
	# The shortest shot can go up through the seam. If the runner can't
	# make that climb in a double jump, drop down the physical route.
	if stage.rules.wide and (goal.y - start.y) * stage.down > 0 and travel.y * stage.down < -DOUBLE_JUMP_RISE / stage.gravity:
		travel.y = goal.y - start.y
	return travel


func _on_pad(body: Fighter, seat: Controls.Seat) -> bool:
	if not body.ground:
		return false
	if body.stage.station_at(body.pos, body.stage.pods) >= 0:
		return true
	# Don't turn a shot already buffered before this tell into a point-blank hit.
	if body.dash <= 0 or not body.tracks_aim(seat):
		return false
	# A buffered jump checks the pad before moving on the first non-dash tick.
	var hz := Engine.physics_ticks_per_second
	var remaining := (ceilf(body.dash * hz) - 1) / hz
	var exit := body.stage.wrap_point(body.pos + body.velocity * remaining)
	return body.stage.station_at(exit, body.stage.pods) >= 0


func _clear_shot(body: Fighter, seat: Controls.Seat, rival: Fighter) -> bool:
	if not rival:
		return false
	var gap := body.stage.delta(body.center(), rival.center())
	var lane := seat.aim * maxf(Cast.MUZZLE, gap.length() - Cast.Pulse.TARGET_RADIUS)
	if Cast.Powers.family(body.power) == Cast.Family.BUZZ:
		# Buzz can hit the supporting roof even on a level shot.
		var trough := PI * (0.5 if seat.aim.x * body.down < 0 else 1.5) / Cast.BUZZ_RATE
		var reach := Cast.MUZZLE + Cast.SPEEDS[Cast.Family.BUZZ] * trough
		if reach < lane.length():
			var low := seat.aim * reach + seat.aim.orthogonal() * sin(trough * Cast.BUZZ_RATE) * Cast.BUZZ_SWING
			if body.stage.shot_cover(body.center(), low, Cast.Pulse.CORE).fraction <= 1:
				return false
	return body.stage.shot_cover(body.center(), lane, Cast.Pulse.CORE).fraction > 1


func _aim_at(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var delta := game.arena.delta(body.pos, rival.pos)
	var distance := delta.length()
	var fire := false
	if _line_up <= 0:
		var committed := _countering
		_countering = false
		if _loaded and body.cooldown <= 0 and rival.dash <= 0 and rival.protection <= 0 and rival.entry <= 0 and distance < _reach + 150:
			# The sight is hidden during cooldown. Show a close shot before firing.
			var step_range := FOLLOW_UP_RANGE if body.volley or body.dash > 0 else CLOSE_RANGE
			if not game.job and distance < step_range:
				_backstep = -106 * (signf(delta.x) if delta.x else body.facing)
				_line_up = REPLY_TIME if distance < CLOSE_RANGE or body.dash > 0 else SIGHT_TIME
				# A pursuer can match the retreat. Make room vertically as well.
				if distance < 88 and (body.ground or body.air_jump) and _jump_time <= 0 and not _on_pad(body, seat):
					_jump_time = REPLY_TIME
					seat.button(Controls.JUMP, true)
			else:
				if committed:
					seat.button(Controls.ATTACK, _clear_shot(body, seat, rival))
					return
				fire = true
	elif not game.job and body.volley == 0 and _line_up > REPLY_TIME and distance < _reach + 240:
		# Break off the opening race to jump a shot and line up a reply.
		if _danger(game, body, true):
			_countering = true
			_line_up = REPLY_TIME
	var flight: float = distance / (Cast.SPEEDS[Cast.Powers.family(body.power)] * Cast.Powers.tempo(body.power))
	if game.arena.world == Arena.Rules.World.SLOW:
		flight *= 2
	var lead := rival.estimated_travel(minf(flight, 0.4), 340) * _rng.randf_range(0.45, 1.03)
	var ray := delta + lead
	if _backstep and body.dash <= 0:
		ray -= _backstep_travel(body, bool(seat.pressed & Controls.JUMP))
	if ray:
		seat.aim = ray.normalized().rotated(_rng.randf_range(-0.11, 0.11))
	if fire:
		seat.button(Controls.ATTACK, _clear_shot(body, seat, rival))


func _backstep_travel(body: Fighter, jumping: bool) -> Vector2:
	var step_x := signf(_backstep) * Fighter.SPEED * _line_up
	if body.ground and not jumping:
		return Vector2(step_x, 0)
	var speed := -Fighter.JUMP_SPEED if jumping else body.velocity.y * body.down
	var fall := (speed + 0.5 * Fighter.GRAVITY * body.stage.gravity * _line_up) * _line_up
	# Count only a fixed roof under the whole retreat, not a passing lift or ledge.
	if speed > 0:
		for roof: Arena.Platform in body.stage.platforms:
			if roof.kind != Arena.Kind.ROOF or not body.overlaps_x(roof) or not body.overlaps_x(roof, step_x):
				continue
			var gap := (roof.surface(body.down) - body.pos.y) * body.down
			if gap < 0:
				gap += body.stage.height
			fall = minf(fall, gap)
	return Vector2(step_x, fall * body.down)


func _chase_pay(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var holder := game.job.carrier
	var stage := game.arena
	var travel := _route(stage, body.center(), game.job.cash)
	var supply := _supply(game, body) if holder and holder != body and not body.ammo else Vector2.INF
	# A cash climb and a cache climb must not inherit each other's landing.
	var refilling := supply.is_finite()
	if (holder and not refilling) or refilling != _pay_refill:
		_foothold = null
	_pay_refill = refilling
	if not holder:
		if stage.world == Arena.Rules.World.HEAVY:
			travel = _climb_step(stage, body, travel)
		# A drop can hover between the normal roof-steering dead zone and
		# the 36 px claim circle. Allow room for 14 px of horizontal error.
		if absf(travel.x) < 48 and absf(travel.y) > 32:
			travel.y = signf(travel.y) * maxf(70, absf(travel.y))
	elif holder == body:
		# Keep running even if the other team is on its way back.
		var away := stage.delta(rival.pos, body.pos) if rival else Vector2.ZERO
		var direction := signf(away.x) if absf(away.x) > 24 else body.facing
		travel = Vector2(direction * 370, -118 * body.down if absf(away.y) < 112 else 0.0)
	elif not body.ammo:
		if _pay_refill:
			travel = _cache_route(stage, body, supply)
	elif holder.side == body.side:
		if rival:
			travel += stage.delta(holder.pos, rival.pos).limit_length(150)
	else:
		travel += holder.estimated_travel(0.25, 340)
	_steer(game, body, seat, travel, true, false)


func _run_job(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var job := game.job
	var relay := game.mode == Series.Mode.RUN
	var arena := game.arena
	var roof := job.stop
	var travel := _route(arena, body.pos, job.target)
	var gap := travel.length()
	var support := false
	for ally: Fighter in game.fighters:
		if ally == body or ally.side != body.side or not ally.hp:
			continue
		var lead := _route(arena, ally.pos, job.target).length()
		support = lead < minf(312, gap) or (is_equal_approx(lead, gap) and ally.id < body.id)
	# One partner runs, the other covers a firing lane or lines up the next stop.
	var offered := arena.special()
	if support and offered and _seek_prize(game, body, offered):
		travel = _route(arena, body.pos, arena.face(offered.pos))
	elif support and (relay or job.remaining < 1.4):
		var next := job.preview
		if relay:
			next.x += 86 * signf(job.target.x - next.x)
		travel = _route(arena, body.pos, next)
	elif relay and job.inside & (1 << body.id):
		travel.x = 85.0 * body.facing
	elif not relay and body.ground == roof:
		travel.x = 0 if absf(travel.x) < job.half_width - 12 else travel.x
		travel.y = 0
	elif roof.shift_x:
		travel.x += roof.shift_x * clampf(gap / 7.0, 0, 25)
	if body.ammo or _refill_for != roof:
		_refill_for = null
	if not body.ammo and job.owner == Series.Objective.CONTESTED and body.ground == roof:
		_refill_for = roof
	if not body.ammo and (_refill_for or support or gap > 140):
		var supply := _supply(game, body)
		if supply.is_finite() and (_refill_for or supply.length() < minf(gap + 40, 265)):
			travel = supply
	if arena.world == Arena.Rules.World.HEAVY:
		travel = _climb_step(arena, body, travel)
	_steer(game, body, seat, travel, true, false)


func _cache_route(stage: Arena, body: Fighter, travel: Vector2) -> Vector2:
	if stage.rules.wide and (_foothold or absf(travel.x) < 150):
		return _climb_step(stage, body, travel, true)
	return travel


func _climb_step(stage: Arena, body: Fighter, travel: Vector2, refill := false) -> Vector2:
	# Finish the intermediate landing before steering back under a high target.
	if body.ground:
		_foothold = null
		var reach := DOUBLE_JUMP_RISE / stage.gravity if refill else 157.0
		var direct_limit := reach if refill else 178.0
		if -travel.y * body.down > direct_limit:
			var best := INF
			for roof: Arena.Platform in stage.platforms:
				var rise := (body.pos.y - roof.surface(body.down)) * body.down
				if roof.kind != Arena.Kind.ROOF or rise < 56 or rise > reach:
					continue
				var cost := stage.delta(body.pos, roof.pos).length() + stage.delta(roof.pos, body.pos + travel).length()
				if cost < best:
					best = cost
					_foothold = roof
	if _foothold:
		if refill:
			# Stay on the cache side of a broad bridge rather than crossing to the other crate.
			var landing := stage.face(_foothold.pos)
			landing.x = clampf(body.pos.x + travel.x, _foothold.left() + 40, _foothold.right() - 40)
			return stage.delta(body.pos, landing)
		return stage.delta(body.pos, _foothold.pos)
	return travel


func _around_blocks(body: Fighter, travel: Vector2) -> Vector2:
	if travel.y > 0 and body.ground and body.ground.is_block():
		# Walk off the end toward the goal rather than trying to drop through.
		var wall := body.ground
		var side := signf(body.pos.x + travel.x - wall.pos.x)
		return Vector2((side if side else body.facing) * wall.width, 0)
	elif travel.y > 0 and not body.ground:
		for wall: Arena.Platform in body.stage.blocks:
			var side := signf(body.pos.x - wall.pos.x)
			if side * travel.x >= 0 or absf(body.pos.x - wall.pos.x) > wall.width * 0.5 + 64:
				continue
			# Keep clear of the grip until the head has passed the bottom edge.
			if body.overlaps_y(wall):
				return Vector2(0, travel.y)
	elif travel.y < 0:
		for wall: Arena.Platform in body.stage.blocks:
			if not body.overlaps_x(wall, travel.x) or absf(body.pos.x - wall.pos.x) > wall.width * 0.5 + 64:
				continue
			var ceiling := (body.pos.y - wall.surface(-body.down)) * body.down
			if ceiling >= 160:
				continue
			if ceiling + travel.y >= 0:
				# Run underneath the prize before jumping into a low ceiling.
				if body.ground and absf(travel.x) > 30:
					return Vector2(travel.x, 0)
				continue
			# Clear the overhang before takeoff, then rise alongside the wall.
			if ceiling >= 0 and body.overlaps_x(wall):
				var side := signf(body.pos.x - wall.pos.x)
				return Vector2((side if side else body.facing) * wall.width, 0)
			if (body.pos.y - wall.surface(body.down)) * body.down > 0:
				# Even a shallow step needs a jump while we hold off steering into the wall.
				return Vector2(0, minf(travel.y, -70.0) if body.ground else travel.y)
	return travel


func _steer(game: Series, body: Fighter, seat: Controls.Seat, travel: Vector2, seeking: bool, fleeing: bool) -> void:
	var stage := game.arena
	var door := stage.station_at(body.pos, stage.doors) if body.ground else -1
	if not fleeing and not body.door_locked and travel.length() > 255:
		var destination := stage.wrap_point(body.pos + travel)
		for i: int in stage.doors.size():
			var approach := _route(stage, body.pos, stage.face(stage.doors[i]))
			var exit := _route(stage, stage.face(stage.doors[1 - i]), destination)
			if approach.length() + exit.length() + 145 < travel.length():
				travel = approach
				if door == i:
					seat.button(Controls.DROP, true)
				break
	travel.y *= body.down
	travel = _around_blocks(body, travel)
	if door >= 0 and absf(travel.x) < 55 and travel.y > (60.0 if seeking else DOUBLE_JUMP_RISE / stage.gravity):
		# Step off before dropping for supplies or a rival too far below to jump back up.
		travel.x = 58 * body.facing
	if not fleeing and body.ground and travel.y < -175:
		for point: Vector2 in stage.pods:
			var approach := stage.face(point) - body.pos
			if approach.y == 0 and absf(approach.x) < 184:
				if absf(approach.x) > 28:
					travel = approach
					seeking = true
				break
	seat.button(Controls.LEFT, travel.x < -14)
	seat.button(Controls.RIGHT, travel.x > 14)
	var blocked := body.ground != null and body.rail_normal(stage) * travel.x < 0
	if body.ground and stage.spikes_in <= 0.44:
		for point: Vector2 in stage.spikes:
			var offset := stage.delta(body.pos, stage.face(point))
			if offset.y == 0 and absf(offset.x) < 106 and (absf(offset.x) < 42 or travel.x * offset.x > 0):
				_jump_time = 0.34
				seat.button(Controls.JUMP, true)
				return
	var dodge := _danger(game, body) and _rng.randf() < 0.42
	if absf(travel.x) > 285 and (fleeing or _rng.randf() < 0.08):
		dodge = true
	if dodge and body.recharge <= 0:
		seat.button(Controls.DODGE, true)
	elif travel.y > 60 and body.ground and door < 0 and (blocked or absf(travel.x) < 150):
		seat.button(Controls.DROP, true)
	elif _jump_time < -0.05 and (body.ground or body.wall != 0 or (body.air_jump and body.velocity.y * body.down > -65)):
		if blocked or travel.y < -45 or body.wall or (not seeking and _rng.randf() < 0.16):
			_jump_time = 0.34 if blocked or travel.y < -82 else _rng.randf_range(0.08, 0.28)
			seat.button(Controls.JUMP, true)


func _supply(game: Series, body: Fighter) -> Vector2:
	var best := INF
	var travel := Vector2.INF
	for crate: Arena.Cache in game.arena.caches:
		if body.id in crate.visitors or (body.ammo and crate.cooldown > 0.6):
			continue
		var offset := _route(game.arena, body.pos, game.arena.face(crate.pos))
		var cost := offset.length() + maxf(0.0, crate.cooldown - 0.5) * 270
		for ally: Fighter in game.fighters:
			if ally != body and ally.side == body.side and ally.hp and not ally.ammo and game.arena.delta(ally.pos, crate.pos).length() < minf(250, offset.length()):
				cost += 340
		if cost < best:
			best = cost
			travel = offset
	return travel


func _seek_prize(game: Series, body: Fighter, pad: Arena.Pickup) -> bool:
	# Read the new beacon on one decision beat, then commit on the next.
	var spotted := _spotted == pad.pos
	_spotted = pad.pos if pad.cooldown <= Arena.PRIZE_PREVIEW else Vector2.ZERO
	if not pad.shield and (not spotted or (body.power and _loaded and not pad.world)):
		return false
	# Hold a firing lane instead of piling onto a teammate who's already closer.
	if game.players.size() == 4:
		var gap := game.arena.delta(body.pos, pad.pos).length()
		for ally: Fighter in game.fighters:
			if ally == body or ally.side != body.side or not ally.hp:
				continue
			if game.arena.delta(ally.pos, pad.pos).length() < minf(258, gap):
				return false
	elif game.players.size() == 3 and pad.shield and _reach > 200:
		return pad.cooldown < 0.3
	return true


func _danger(game: Series, body: Fighter, opening := false) -> bool:
	for p: Cast.Pulse in game.pulses:
		if p.caster.side == body.side or p.age < 0.0 or p.hidden:
			continue
		var gap := game.arena.delta(p.pos, body.center())
		if gap.dot(p.velocity) <= 0 or gap.length() >= (365 if opening else 144):
			continue
		if opening and absf(gap.cross(p.velocity.normalized())) >= 85 + p.radius:
			continue
		if game.arena.shot_cover(p.pos, gap).fraction > 1:
			return true
	return false
