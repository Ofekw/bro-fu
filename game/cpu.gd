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
var _seek_time := 0.0
var _reach := 0.0


func _init(key: int, id: int) -> void:
	_rng.seed = key * 1337 + id * 17
	_reach = _rng.randf_range(155, 305)


func reset_intent(map: int) -> void:
	_map = map
	_jump_time = 0.0
	_seek_time = 0.0
	_reaction = _rng.randf_range(0.06, 0.28)


func drive(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if _map != game.map:
		reset_intent(game.map)
	_reaction -= dt
	_jump_time -= dt
	_seek_time -= dt
	seat.button(Controls.JUMP, _jump_time > 0)
	seat.button(Controls.DODGE, false)
	seat.button(Controls.DROP, false)
	if _reaction > 0:
		return
	_reaction = _rng.randf_range(0.085, 0.19)
	var rival := Cast.Pulse.nearest(body, body.center(), game.fighters)
	if not rival:
		return
	var delta := rival.pos - body.pos
	var goal := rival.pos
	var prize := _prize(game, body)
	var fleeing := body.pos.x < game.edge + 105 or body.pos.x > Arena.WIDTH - game.edge - 105
	if fleeing:
		goal = Vector2(640, body.pos.y)
	elif prize:
		goal = prize.pos
	elif absf(delta.x) < _reach and absf(delta.y) < 90:
		if body.facing == signf(delta.x):
			goal.x = body.pos.x
		if absf(delta.x) < 68 and _rng.randf() < 0.52:
			goal.x = body.pos.x - signf(delta.x) * 106
	if body.pos.y - goal.y > 245:
		goal = _step_up(game, body.pos, goal)
	var travel := goal - body.pos
	seat.button(Controls.LEFT, travel.x < -14)
	seat.button(Controls.RIGHT, travel.x > 14)
	seat.button(Controls.ATTACK, delta.length() < 620 and _rng.randf() < 0.81)
	var dodge := fleeing or (_danger(game, body) and _rng.randf() < 0.61)
	if absf(travel.x) > 360 and _rng.randf() < 0.10:
		dodge = true
	if dodge and body.recharge <= 0:
		seat.button(Controls.DODGE, true)
	elif travel.y > 96 and body.ground and body.ground != game.arena.floor_panel:
		seat.button(Controls.DROP, true)
	elif _jump_time < -0.05 and (body.ground or body.wall != 0 or (body.air_jump and body.velocity.y > -65)):
		if travel.y < -45 or (not prize and _rng.randf() < 0.116):
			_jump_time = 0.34 if travel.y < -82 else _rng.randf_range(0.08, 0.28)
			seat.button(Controls.JUMP, true)


func _prize(game: Series, body: Fighter) -> Arena.Pickup:
	if body.power != 0 and _seek_time > 0:
		return null
	var best: Arena.Pickup
	var distance := 435.0 if body.power == 0 else 106.0
	for pad: Arena.Pickup in game.arena.pickups:
		var gap := body.pos.distance_to(pad.pos)
		if gap < distance and pad.cooldown <= 0 and pad.power != body.power:
			distance = gap
			best = pad
	if best and distance < 58:
		_seek_time = _rng.randf_range(2.7, 5.0)
	return best


func _step_up(game: Series, origin: Vector2, goal: Vector2) -> Vector2:
	var best := goal
	var cost := INF
	for p: Arena.Platform in game.arena.platforms:
		var rise := origin.y - p.pos.y
		var point := Vector2(clampf(goal.x, p.left() + 18, p.right() - 18), p.pos.y)
		var gap := absf(point.x - origin.x)
		if p.solid and rise > 56 and rise <= 155 and gap < 220:
			var estimate := gap + point.distance_to(goal)
			if estimate < cost:
				cost = estimate
				best = point
	return best


func _danger(game: Series, body: Fighter) -> bool:
	for p: Cast.Pulse in game.pulses:
		if p.caster.side == body.side or p.age < 0.0:
			continue
		var gap := body.center() - p.pos
		if gap.length() < 144 and gap.dot(p.velocity) > 0:
			return true
	return false
