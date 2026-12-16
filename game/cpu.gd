extends RefCounted

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")

var _rng := RandomNumberGenerator.new()
var _map := 0
var _pilot: Fighter
var _reaction := 0.0
var _jump_time := 0.0
var _line_up := 0.0
var _reach := 0.0
var _loaded := true
var _spotted := Vector2.ZERO
var _refill_for: Arena.Platform
var _foothold: Arena.Platform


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
	seat.button(Controls.ATTACK, false)
	if _reaction > 0:
		return
	_reaction = _rng.randf_range(0.085, 0.19)
	var rival := game.nearest_rival(body)
	if rival and not game.carrying(body):
		_aim_at(game, body, seat, rival)
	if game.mode == Series.Mode.PAY:
		_chase_pay(game, body, seat, rival)
		return
	if game.job:
		_run_job(game, body, seat)
		return
	if not rival:
		return
	var delta := game.arena.delta(body.pos, rival.pos)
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
	if fleeing:
		travel = Vector2(midpoint - body.pos.x, 0)
	elif ammo.is_finite():
		travel = ammo
	elif prize:
		travel = game.arena.delta(body.pos, pad.pos)
	elif absf(delta.x) < _reach:
		travel.x = -signf(delta.x) * 106 if absf(delta.x) < 88 or body.ammo == 0 else 0.0
	_steer(game, body, seat, travel, seeking, fleeing)


func _aim_at(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var delta := game.arena.delta(body.pos, rival.pos)
	var flight: float = delta.length() / (Cast.SPEEDS[Cast.Powers.family(body.power)] * Cast.Powers.tempo(body.power))
	if game.arena.world == Arena.Rules.World.SLOW:
		flight *= 2
	var lead := rival.estimated_travel(minf(flight, 0.4), 340) * _rng.randf_range(0.45, 1.03)
	var ray := delta + lead
	if ray:
		seat.aim = ray.normalized().rotated(_rng.randf_range(-0.11, 0.11))
	if _loaded and body.cooldown <= 0 and _line_up <= 0 and rival.dash <= 0 and rival.protection <= 0 and rival.entry <= 0 and delta.length() < _reach + 150:
		seat.button(Controls.ATTACK, true)


func _chase_pay(game: Series, body: Fighter, seat: Controls.Seat, rival: Fighter) -> void:
	var holder := game.job.carrier
	var stage := game.arena
	var travel := stage.delta(body.center(), game.job.cash)
	if holder:
		_foothold = null
	if not holder:
		if stage.world == Arena.Rules.World.HEAVY:
			travel = _heavy_step(stage, body, travel)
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
		var supply := _supply(game, body)
		if supply.is_finite():
			travel = supply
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
	var travel := arena.delta(body.pos, job.target)
	var gap := travel.length()
	var support := false
	for ally: Fighter in game.fighters:
		if ally == body or ally.side != body.side or not ally.hp:
			continue
		var lead := arena.delta(ally.pos, job.target).length()
		support = lead < minf(312, gap) or (is_equal_approx(lead, gap) and ally.id < body.id)
	# One partner runs, the other covers a firing lane or lines up the next stop.
	var offered := arena.special()
	if support and offered and _seek_prize(game, body, offered):
		travel = arena.delta(body.pos, arena.face(offered.pos))
	elif support and (relay or job.remaining < 1.4):
		var next := job.preview
		if relay:
			next.x += 86 * signf(job.target.x - next.x)
		travel = arena.delta(body.pos, next)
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
		travel = _heavy_step(arena, body, travel)
	_steer(game, body, seat, travel, true, false)


func _heavy_step(stage: Arena, body: Fighter, travel: Vector2) -> Vector2:
	# Two full jumps in heavy gravity still don't clear two tiers. Finish
	# the intermediate landing before steering away to the final gate.
	if body.ground:
		_foothold = null
		if travel.y < -178:
			var best := INF
			for roof: Arena.Platform in stage.platforms:
				var rise := body.pos.y - roof.pos.y
				if roof.kind != Arena.Kind.ROOF or rise < 56 or rise > 157:
					continue
				var cost := stage.delta(body.pos, roof.pos).length() + stage.delta(roof.pos, body.pos + travel).length()
				if cost < best:
					best = cost
					_foothold = roof
	if _foothold:
		return stage.delta(body.pos, _foothold.pos)
	return travel


func _steer(game: Series, body: Fighter, seat: Controls.Seat, travel: Vector2, seeking: bool, fleeing: bool) -> void:
	var stage := game.arena
	var door := stage.station_at(body.pos, stage.doors) if body.ground else -1
	if not fleeing and not body.door_locked and travel.length() > 255:
		var destination := stage.wrap_point(body.pos + travel)
		for i: int in stage.doors.size():
			var approach := stage.delta(body.pos, stage.face(stage.doors[i]))
			var exit := stage.delta(stage.face(stage.doors[1 - i]), destination)
			if approach.length() + exit.length() + 145 < travel.length():
				travel = approach
				if door == i:
					seat.button(Controls.DROP, true)
				break
	travel.y *= body.down
	if seeking and door >= 0 and travel.y > 60 and absf(travel.x) < 55:
		# Step off the door before using Down to drop a floor.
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
		var offset := game.arena.delta(body.pos, game.arena.face(crate.pos))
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


func _danger(game: Series, body: Fighter) -> bool:
	for p: Cast.Pulse in game.pulses:
		if p.caster.side == body.side or p.age < 0.0:
			continue
		var gap := game.arena.delta(p.pos, body.center())
		if gap.length() < 144 and gap.dot(p.velocity) > 0:
			return true
	return false
