extends RefCounted

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")

enum Mode { LAST, SLAYER }
enum Phase { READY, PLAY, RESULT, DONE }
const MOVES := [&"", &"jump", &"flip", &"kick", &"dash", &"land"]
const WARNING := 19.0
const SHRINK := 22.0
const SURGE_PERIOD := 0.61
const BLACKOUT := 33.0
const MAPS := 7
const TO_WIN := 4
const INTERMISSION := 1.48
const RESULT_GUARD := 0.38

signal event(kind: StringName, actor: int, target: int, at: Vector2, value: int)

var controls: Controls
var mode: Mode
var initial_seed: int
var players: Array[int]
var sides: Array[int] = []
var fighters: Array[Fighter] = []
var pulses: Array[Cast.Pulse] = []
var arena: Arena
var scores: Array[int] = [0, 0, 0, 0]
var map_kos: Array[int] = [0, 0, 0, 0]
var map := 1
var phase := Phase.READY
var clock := 0.0
var elapsed := 0.0
var round_winner := -1
var winner := -1
var edge := 0.0
var _next_surge := SHRINK
var _district_repeated := false


func _init(inputs: Controls, key: int, rules: Mode) -> void:
	controls = inputs
	mode = rules
	initial_seed = key
	players = controls.lineup()
	for id: int in players:
		if side_of(id) not in sides:
			sides.append(side_of(id))
	_open_map()


func side_of(id: int) -> int:
	return id % 2 if players.size() == 4 else id


func nearest_rival(actor: Fighter) -> Fighter:
	var nearest: Fighter
	var best := INF
	for other: Fighter in fighters:
		if other.side == actor.side or other.hp <= 0:
			continue
		var gap := Arena.delta(actor.pos, other.pos).length_squared()
		if gap < best:
			nearest = other
			best = gap
	return nearest


func _open_map() -> void:
	var key := posmod(initial_seed + (map - 1) * 104729, 1000000)
	var candidate := Arena.new(key, players.size())
	if _district_repeated and candidate.route == arena.route:
		# Step inward by a full deck to keep the opener. Across all six-digit
		# seeds, the longest run of one district at this stride is 13.
		var stride := Powers.COUNT if key < 500000 else -Powers.COUNT
		for attempt: int in 16:
			key += stride
			candidate = Arena.new(key, players.size())
			if candidate.route != arena.route:
				break
	_district_repeated = arena != null and candidate.route == arena.route
	arena = candidate
	arena.shattered.connect(_glass)
	fighters.clear()
	pulses.clear()
	map_kos.fill(0)
	var rotation := posmod(initial_seed + map - 1, 3) if players.size() == 3 else 0
	for i: int in players.size():
		var id := players[i]
		if controls.seats[id].source == Controls.CPU:
			controls.seats[id].release()
		var start := arena.spawns[(i + rotation) % players.size()]
		fighters.append(Fighter.new(id, side_of(id), start, arena))
	phase = Phase.READY
	round_winner = -1
	clock = 0.0
	elapsed = 0.0
	edge = 0.0
	_next_surge = SHRINK


func _glass(panel: Arena.Platform) -> void:
	event.emit(&"glass", -1, -1, panel.pos, int(panel.width))


func _ready_duration() -> float:
	return 1.12 if map == 1 else 0.74


func queue_opens_at() -> float:
	return _ready_duration() - 0.10


func shot_ready(body: Fighter) -> bool:
	var open := phase == Phase.PLAY or (phase == Phase.READY and clock >= queue_opens_at())
	return open and body.ammo > 0 and body.cooldown <= 0.0


func step(dt: float) -> void:
	clock += dt
	if phase == Phase.RESULT:
		if clock >= INTERMISSION:
			advance_result()
		return
	if phase == Phase.READY:
		for body: Fighter in fighters:
			if body.tracks_aim(controls.seats[body.id]):
				_aim(body, body.center())
		if clock >= queue_opens_at():
			for seat: Controls.Seat in controls.seats:
				seat.queued |= seat.pressed & (Controls.JUMP | Controls.ATTACK | Controls.DODGE | Controls.DROP)
		if clock >= _ready_duration():
			phase = Phase.PLAY
			clock = 0.0
			event.emit(&"go", -1, -1, Vector2.ZERO, arena.map_seed)
		return
	if phase != Phase.PLAY:
		return
	elapsed += dt
	arena.advance(dt)
	for body: Fighter in fighters:
		if body.hp <= 0:
			continue
		var seat := controls.seats[body.id]
		var track_aim := body.tracks_aim(seat)
		seat.pressed |= seat.queued
		seat.queued = 0
		var before := body.center()
		var motion := body.advance(dt, seat, arena)
		if track_aim:
			_aim(body, before)
		if motion != Fighter.Move.NONE:
			event.emit(MOVES[motion], body.id, -1, body.pos, 0)
	_collect()
	for body: Fighter in fighters:
		if body.hp > 0 and body.wants_attack():
			Cast.fire(body, pulses)
			event.emit(&"cast", body.id, -1, body.center(), body.power)
	_resolve_pulses(dt)
	_standoff(dt)
	# Process the entire tick before choosing a winner: the last two can trade.
	_check_survivors()


func _aim(body: Fighter, before: Vector2) -> void:
	var seat := controls.seats[body.id]
	if seat.source == Controls.WASD and controls.pointer.is_finite():
		# On a wrap tick the click was aimed from the image still on screen.
		var ray := controls.click - before if controls.click.is_finite() else controls.pointer - body.center()
		if ray.length_squared() > 1.0:
			seat.aim = ray.normalized()
	if seat.aim:
		body.aim = seat.aim


func _collect() -> void:
	var pad := arena.pickups[0]
	if pad.cooldown > 0.0:
		if not pad.shield and pad.cooldown > Arena.DRY_CHARGE and not fighters.any(func(b: Fighter) -> bool: return b.hp > 0 and b.ammo > 0):
			pad.cooldown = Arena.DRY_CHARGE
		return
	# Compare all seats after movement. A seeded tie is fair to both approaches.
	var closest := INF
	var tied: Array[Fighter] = []
	for body: Fighter in fighters:
		if body.hp == 0 or (body.ammo > 0 and not pad.shield):
			continue
		var gap := body.pos.distance_to(pad.pos + Arena.Pickup.CONTACT_OFFSET)
		if gap > 31:
			continue
		if gap < closest - 0.01:
			closest = gap
			tied.clear()
		if absf(gap - closest) <= 0.01:
			tied.append(body)
	if tied.is_empty():
		return
	var winner := tied[arena.map_seed % tied.size()]
	winner.volley += 1
	winner.power = pad.power
	winner.ammo = 1
	if pad.shield:
		winner.shielded = true
	event.emit(&"pickup", winner.id, -1, winner.center(), winner.power)
	pad.take()


func _resolve_pulses(dt: float) -> void:
	for pulse: Cast.Pulse in pulses:
		pulse.advance(dt, arena)
		var owner := pulse.caster
		if pulse.caught and pulse.primary_volley == owner.volley:
			owner.recharge = maxf(0.0, owner.recharge - 0.24)
			owner.cooldown = maxf(0.0, owner.cooldown - 0.13)
			event.emit(&"catch", owner.id, -1, owner.center(), pulse.power)
		if not pulse.live():
			continue
		for target: Fighter in pulse.contact_order(fighters):
			if pulse.dead:
				break
			var hit := pulse.contact(target)
			if hit != Fighter.Hit.NONE:
				_impact(hit, target, owner, pulse.power)
	for i: int in range(pulses.size() - 1, -1, -1):
		if pulses[i].dead:
			pulses.remove_at(i)


func _impact(hit: Fighter.Hit, target: Fighter, attacker: Fighter, power: int) -> void:
	var source := attacker.id if attacker else -1
	match hit:
		Fighter.Hit.ABSORB:
			event.emit(&"absorb", target.id, source, target.center(), power)
			if target.precise:
				event.emit(&"perfect", target.id, source, target.center(), power)
		Fighter.Hit.HURT:
			event.emit(&"hit", source, target.id, target.center(), power)
		Fighter.Hit.KO:
			if attacker and mode == Mode.SLAYER:
				scores[attacker.side] += 1
				map_kos[attacker.side] += 1
				if players.size() == 4:
					target.ko_by = source
			event.emit(&"ko", source, target.id, target.center(), power)


func _standoff(dt: float) -> void:
	if elapsed >= WARNING and elapsed - dt < WARNING:
		event.emit(&"warning", -1, -1, Vector2.ZERO, 0)
	if elapsed < SHRINK:
		return
	if elapsed - dt < SHRINK:
		arena.pickups[0].pull_in()
	edge = 650.0 * clampf((elapsed - SHRINK) / (BLACKOUT - SHRINK), 0.0, 1.0)
	if elapsed >= _next_surge:
		_next_surge += SURGE_PERIOD
		for body: Fighter in fighters:
			if body.hp > 0 and (body.pos.x <= edge or body.pos.x >= Arena.WIDTH - edge):
				var hit := body.strike(0, Vector2.UP, elapsed >= BLACKOUT)
				_impact(hit, body, null, 0)


func _check_survivors() -> void:
	var survivor := -1
	for body: Fighter in fighters:
		if body.hp > 0:
			if survivor != -1 and body.side != survivor:
				return
			survivor = body.side
	round_winner = survivor
	if mode == Mode.LAST and survivor >= 0:
		scores[survivor] += 1
	phase = Phase.RESULT
	clock = 0.0
	event.emit(&"result", survivor, -1, Vector2.ZERO, map)


func advance_result() -> void:
	if phase != Phase.RESULT or clock < RESULT_GUARD:
		return
	var over: bool = map >= MAPS if mode == Mode.SLAYER else scores.max() >= TO_WIN
	if not over:
		map += 1
		_open_map()
		event.emit(&"map", -1, -1, Vector2.ZERO, arena.map_seed)
		return
	var best := -1
	for side: int in sides:
		if scores[side] > best:
			winner = side
			best = scores[side]
		elif scores[side] == best:
			winner = -1
	phase = Phase.DONE
	clock = 0.0
	event.emit(&"done", winner, -1, Vector2.ZERO, map)
