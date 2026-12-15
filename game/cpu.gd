extends RefCounted

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")

var _rng := RandomNumberGenerator.new()
var _map := 0
var _reaction := 0.0
var _jump_time := 0.0
var _line_up := 0.0
var _reach := 0.0
var _loaded := true
var _spotted := Vector2.ZERO


func _init(key: int, id: int) -> void:
	_rng.seed = key * 1337 + id * 17
	_reach = _rng.randf_range(134, 244)


func reset_intent(map: int) -> void:
	_map = map
	_jump_time = 0.0
	_loaded = true
	_spotted = Vector2.ZERO
	_line_up = _rng.randf_range(1.85, 3.25)
	_reaction = _rng.randf_range(0.06, 0.28)


func drive(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if _map != game.map:
		reset_intent(game.map)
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
	if not rival:
		return
	var delta := Arena.delta(body.pos, rival.pos)
	var flight: float = delta.length() / (Cast.SPEEDS[Cast.Powers.family(body.power)] * Cast.Powers.tempo(body.power))
	var lead := rival.velocity.limit_length(340) * minf(flight, 0.4) * _rng.randf_range(0.45, 1.03)
	var ray := delta + lead
	if ray:
		seat.aim = ray.normalized().rotated(_rng.randf_range(-0.11, 0.11))
	if _loaded and body.cooldown <= 0 and _line_up <= 0 and rival.dash <= 0 and rival.protection <= 0 and delta.length() < _reach + 150:
		seat.button(Controls.ATTACK, true)
	var pad := game.arena.pickups[0]
	var seeking := _seek_prize(game, body, pad)
	var fleeing := game.edge > 0 and absf(body.pos.x - 640) > 555 - game.edge
	var travel := delta
	if fleeing:
		travel = Vector2(640 - body.pos.x, 0)
	elif seeking:
		travel = Arena.delta(body.pos, pad.pos)
	elif absf(delta.x) < _reach:
		travel.x = -signf(delta.x) * 106 if absf(delta.x) < 88 or body.ammo == 0 else 0.0
	seat.button(Controls.LEFT, travel.x < -14)
	seat.button(Controls.RIGHT, travel.x > 14)
	var blocked := body.ground != null and body.rail_normal(game.arena) * travel.x < 0
	var dodge := _danger(game, body) and _rng.randf() < 0.42
	if absf(travel.x) > 285 and (fleeing or _rng.randf() < 0.08):
		dodge = true
	if dodge and body.recharge <= 0:
		seat.button(Controls.DODGE, true)
	elif travel.y > 60 and body.ground and (blocked or absf(travel.x) < 150):
		seat.button(Controls.DROP, true)
	elif _jump_time < -0.05 and (body.ground or body.wall != 0 or (body.air_jump and body.velocity.y > -65)):
		if blocked or travel.y < -45 or body.wall or (not seeking and _rng.randf() < 0.16):
			_jump_time = 0.34 if blocked or travel.y < -82 else _rng.randf_range(0.08, 0.28)
			seat.button(Controls.JUMP, true)


func _seek_prize(game: Series, body: Fighter, pad: Arena.Pickup) -> bool:
	# Read the new beacon on one decision beat, then commit on the next.
	var spotted := _spotted == pad.pos
	_spotted = pad.pos if pad.cooldown <= Arena.PRIZE_PREVIEW else Vector2.ZERO
	if not pad.shield and (_loaded or not spotted):
		return false
	# Hold a firing lane instead of piling onto a teammate who's already closer.
	if game.players.size() == 4:
		var gap := body.pos.distance_to(pad.pos)
		for ally: Fighter in game.fighters:
			if ally == body or ally.side != body.side or not ally.hp:
				continue
			if (pad.shield or not ally.ammo) and ally.pos.distance_to(pad.pos) < minf(258, gap):
				return false
	elif game.players.size() == 3 and pad.shield and _reach > 200:
		return pad.cooldown < 0.3
	return true


func _danger(game: Series, body: Fighter) -> bool:
	for p: Cast.Pulse in game.pulses:
		if p.caster.side == body.side or p.age < 0.0:
			continue
		var gap := Arena.delta(p.pos, body.center())
		if gap.length() < 144 and gap.dot(p.velocity) > 0:
			return true
	return false
