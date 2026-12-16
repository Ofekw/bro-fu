extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Mode = Arena.Rules.Mode
const CHANGE := 5.0
const PAY_PERIOD := 0.5
const CONTESTED := -2
const GATE_WIDTH := 88.0
const GATE_HEIGHT := 74.0

var mode: Mode
var carrier: Fighter
var cash := Vector2.ZERO
var inside := 0
var points: Array[int] = [0, 0, 0, 0]
var bank: Array[float] = [0.0, 0.0, 0.0, 0.0]
var owner := -1
var remaining := CHANGE
var stop: Arena.Platform:
	get: return _stops[_index]
var upcoming: Arena.Platform:
	get: return _stops[(_index + 1) % _stops.size()]
var half_width: float:
	get: return minf(94, stop.width * 0.5 - 6)
var _stops: Array[Arena.Platform]
var _index := 0
var _arena: Arena
var _down := 1.0


func _init(arena: Arena, scoring: Mode) -> void:
	_arena = arena
	mode = scoring
	_stops = arena.circuit.duplicate()
	cash = stop.pos - Vector2(0, 24)
	if mode != Mode.DESK:
		return
	if arena.lift:
		_stops[3] = arena.lift
	if arena.ferries:
		for i: int in [2, 4]:
			_stops[i] = arena.ferries[0 if _stops[i].pos.x < arena.width * 0.5 else 1]


func advance(dt: float, fighters: Array[Fighter]) -> Array[Fighter]:
	if mode == Mode.RUN:
		return _race(fighters)
	if mode == Mode.PAY:
		return _payday(dt, fighters)
	return _hold(dt, fighters)


func _earn(worker: Fighter, dt: float, earners: Array[Fighter]) -> void:
	bank[worker.side] += dt
	if bank[worker.side] + 0.00001 >= PAY_PERIOD:
		bank[worker.side] -= PAY_PERIOD
		earners.append(worker)


func _hold(dt: float, fighters: Array[Fighter]) -> Array[Fighter]:
	var earners: Array[Fighter] = []
	owner = -1
	var worker: Fighter
	for body: Fighter in fighters:
		if not body.hp or body.entry > 0 or body.ground != stop or absf(body.pos.x - stop.pos.x) > half_width:
			continue
		if worker and worker.side != body.side:
			owner = CONTESTED
			break
		worker = body
		owner = body.side
	if owner >= 0:
		_earn(worker, dt, earners)
	remaining -= dt
	if remaining <= 0.00001:
		_index = (_index + 1) % _stops.size()
		remaining = CHANGE
		owner = -1
	return earners


func _payday(dt: float, fighters: Array[Fighter]) -> Array[Fighter]:
	var earners: Array[Fighter] = []
	if carrier:
		cash = _arena.wrap_point(carrier.center())
		if carrier.hp:
			_earn(carrier, dt, earners)
		else:
			carrier = null
		return earners
	var closest := INF
	for body: Fighter in fighters:
		if not body.hp or body.entry > 0:
			continue
		var distance := _arena.delta(body.center(), cash).length()
		if distance > 36:
			continue
		if distance < closest - 0.01:
			closest = distance
			carrier = body
		elif absf(distance - closest) <= 0.01:
			# Nobody gets paid for a dead heat. Win a little room first.
			carrier = null
	return earners


func _occupants(fighters: Array[Fighter]) -> int:
	var mask := 0
	for body: Fighter in fighters:
		var offset := _arena.delta(_arena.face(stop.pos), body.center())
		var y := -offset.y * _arena.down
		if body.hp and absf(offset.x) <= GATE_WIDTH * 0.5 and y >= 0 and y <= GATE_HEIGHT:
			mask |= 1 << body.id
	return mask


func _race(fighters: Array[Fighter]) -> Array[Fighter]:
	var previous := inside
	inside = _occupants(fighters)
	var earners: Array[Fighter] = []
	if _down != _arena.down:
		_down = _arena.down
		return earners
	var fresh := inside & ~previous
	var stamped := 0
	for body: Fighter in fighters:
		if fresh & (1 << body.id) and body.entry <= 0 and not (stamped & (1 << body.side)):
			stamped |= 1 << body.side
			earners.append(body)
	if stamped:
		_index = (_index + 1) % _stops.size()
		# A gate opening around a waiting player is not a crossing.
		inside = _occupants(fighters)
	return earners
