extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Gold = preload("res://game/gold.gd")
const Sword = preload("res://game/sword.gd")
const Mode = Arena.Rules.Mode
const CHANGE := 5.0
const PAY_PERIOD := 0.5
const CLAIM_RADIUS := 36.0
## How long someone has to have the gold before they can throw it.
const GRIP := 0.2
const CONTESTED := -2
const GATE_WIDTH := 88.0
const GATE_HEIGHT := 74.0
## How long the golden sword stands somewhere before it turns up at the next stop.
const LEFT := 9.0

## How whoever has the gold got it: picked up, or out of the air from a teammate or a rival.
enum Take { FOUND, CAUGHT, SNATCHED }

class Desk:
	var offset: float
	var half_width: float

	func _init(roof: Arena.Platform, spawns: Array[Vector2], arena: Arena) -> void:
		var right := minf(94, roof.width * 0.5 - 6)
		var left := -right
		if roof.kind != Arena.Kind.LIFT:
			# A start can be at the very center. Keep the larger free stretch
			# instead of shrinking both sides to zero.
			for start: Vector2 in spawns:
				if start.y != roof.pos.y:
					continue
				var x := arena.delta(roof.pos, start).x
				if x > 0 or (x == 0 and roof.pos.x > arena.width * 0.5):
					right = minf(right, x - 20)
				else:
					left = maxf(left, x + 20)
		offset = (left + right) * 0.5
		half_width = (right - left) * 0.5


var mode: Mode
var carrier: Fighter
var cash := Vector2.ZERO
## With Throw the Gold on: the gold while nobody has it. Without, it stays wherever it was dropped.
var gold: Gold
## In a sword fight: the golden sword, wherever it is.
var sword: Sword
## How long the carrier has had it, and how they got it.
var held := 0.0
var take := Take.FOUND
var inside := 0
var points: Array[int] = [0, 0, 0, 0]
var bank: Array[float] = [0.0, 0.0, 0.0, 0.0]
var owner := -1
var remaining := CHANGE
var stop: Arena.Platform:
	get: return _stops[_index]
var upcoming: Arena.Platform:
	get: return _stops[(_index + 1) % _stops.size()]
var target: Vector2:
	get: return cash if mode == Mode.PAY else _marker(stop)
var preview: Vector2:
	get: return _marker(upcoming)
var up: float:
	get: return stands(stop)
var half_width: float:
	get:
		if mode == Mode.DESK:
			return _desks[stop].half_width
		return CLAIM_RADIUS if mode == Mode.PAY else GATE_WIDTH * 0.5
var _desks: Dictionary[Arena.Platform, Desk] = {}
var _stops: Array[Arena.Platform]
# The same tour on each of the rock's other sides.
var _tours: Dictionary[Arena.Slice, Array] = {}
var _index := 0
var _arena: Arena
var _ground: Arena.Ground
var _down := 1.0


func _init(arena: Arena, scoring: Mode) -> void:
	_arena = arena
	_ground = arena.ground
	mode = scoring
	_stops = _learn(arena)
	arena.ground.changes.clear()
	_put_back()
	if mode == Mode.PAY and arena.rules.swords:
		sword = Sword.new(-1, arena)
		sword.golden = true
		_plant()
	for side: Arena.Slice in arena.others():
		_unfold(side)
	arena.unfolded.connect(_unfold)


func _unfold(side: Arena.Slice) -> void:
	_tours[side] = _learn(side)


# Get to know the stops on one side of the rock. The arena can stand in for the side in play.
func _learn(side: Variant) -> Array[Arena.Platform]:
	var stops: Array[Arena.Platform] = side.circuit.duplicate()
	if mode == Mode.DESK:
		if side.lift:
			stops[3] = side.lift
		for roof: Arena.Platform in stops:
			_desks[roof] = Desk.new(roof, side.spawns, _arena)
	if mode == Mode.PAY:
		return stops
	for roof: Arena.Platform in stops:
		if roof.kind == Arena.Kind.ROCK:
			_temper(side, roof)
	return stops


# Nobody can dig the job out from under the others.
func _temper(side: Variant, roof: Arena.Platform) -> void:
	var cell := Arena.Ground.CELL
	var reach := _desks[roof].half_width if mode == Mode.DESK else GATE_WIDTH * 0.5
	var left := roof.pos.x - reach + (_desks[roof].offset if mode == Mode.DESK else 0.0)
	var from: Vector2i = side.ground.cell_at(Vector2(left, roof.pos.y + cell * 0.5))
	var area := Rect2i(from, Vector2i(ceili((reach * 2 + fposmod(left, cell)) / cell), 2))
	side.ground.temper(area)
	if side._paths:
		side._paths.update(area)


## The rock has turned. The job carries on where it was in the tour, round the other side.
func turn() -> void:
	_tours[_arena.turn.from] = _stops
	_stops = _tours[_arena.turn.to]
	if mode != Mode.PAY or carrier or sword:
		return
	if not _arena.in_reach(cash) or (gold and (gold.home or _arena.ground.hits(gold.box()))):
		_put_back()
	elif gold:
		gold.center_on(cash)


# Hang the gold up at its stop.
func _put_back() -> void:
	cash = stop.pos - Vector2(0, 24)
	if mode == Mode.PAY and _arena.rules.throw_gold:
		gold = Gold.new(cash, _arena)


## The carrier throws it the way they're aiming.
func hurl() -> void:
	gold = Gold.new(_arena.wrap_point(carrier.center()), _arena)
	gold.hurl(carrier)
	cash = gold.pos
	carrier = null


## Nothing counts any more, but the gold still goes where it was going.
func drift(dt: float) -> void:
	if carrier:
		cash = _arena.wrap_point(carrier.center())
	elif sword:
		cash = sword.pos
	elif gold:
		gold.advance(dt)
		cash = gold.pos


## Which way is up from a stop: 1, or -1 for hanging. Rock doesn't change sides with gravity.
func stands(roof: Arena.Platform) -> float:
	return 1.0 if roof.kind == Arena.Kind.ROCK else _arena.down


func _marker(roof: Arena.Platform) -> Vector2:
	var at := _arena.mount(roof.pos) if roof.kind != Arena.Kind.LIFT else _arena.face(roof.pos)
	if mode == Mode.DESK:
		at.x += _desks[roof].offset
	return at


func advance(dt: float, fighters: Array[Fighter]) -> Array[Fighter]:
	if mode == Mode.RUN:
		return _race(fighters)
	if mode == Mode.PAY:
		return _payday(dt, fighters)
	return _hold(dt, fighters)


func covers(body: Fighter) -> bool:
	if mode == Mode.RUN:
		return _inside(body, half_width)
	if mode == Mode.PAY:
		return not carrier and _arena.delta(body.center(), cash).length() <= CLAIM_RADIUS
	if stop.kind == Arena.Kind.ROCK:
		# Upside down, nobody can stand on it. Being in the way is enough.
		if _arena.down < 0:
			return _inside(body, half_width)
		if not body.ground or absf(_arena.delta(target, body.pos).y) > 12:
			return false
	elif body.ground != stop:
		return false
	var gap := absf(_arena.delta(target, body.pos).x)
	return gap < half_width or is_equal_approx(gap, half_width)


# In the space above the job, whichever way that is.
func _inside(body: Fighter, reach: float) -> bool:
	var offset := _arena.delta(target, body.center())
	var y := -offset.y * up
	return absf(offset.x) <= reach and y >= 0 and y <= GATE_HEIGHT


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
		if not body.hp or body.entry > 0 or not covers(body):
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
	if sword:
		return _reign(dt, fighters)
	var earners: Array[Fighter] = []
	if carrier:
		cash = _arena.wrap_point(carrier.center())
		held += dt
		if carrier.hp:
			_earn(carrier, dt, earners)
		else:
			if _arena.rules.throw_gold:
				gold = Gold.new(cash, _arena)
				gold.pop(signf(carrier.impact.x))
			carrier = null
		return earners
	if gold:
		gold.advance(dt)
		if gold.lost():
			_put_back()
		cash = gold.pos
	var closest := INF
	for body: Fighter in fighters:
		if not body.hp or body.entry > 0 or (gold and not gold.catchable(body)):
			continue
		var distance := _arena.delta(body.center(), cash).length()
		if distance > CLAIM_RADIUS and not body.grabs(cash):
			continue
		if distance < closest - 0.01:
			closest = distance
			carrier = body
		elif absf(distance - closest) <= 0.01:
			# Nobody gets paid for a dead heat. Win a little room first.
			carrier = null
	if carrier:
		held = 0.0
		take = Take.FOUND
		if gold and gold.hot:
			take = Take.CAUGHT if gold.thrower.side == carrier.side else Take.SNATCHED
		gold = null
	return earners


func _plant() -> void:
	sword.plant(_marker(stop))
	cash = sword.pos


# In a sword fight it's whoever has the golden one in their hand.
func _reign(dt: float, fighters: Array[Fighter]) -> Array[Fighter]:
	var earners: Array[Fighter] = []
	var before := carrier
	carrier = null
	for body: Fighter in fighters:
		if body.hp > 0 and body.sword == sword and sword.in_hand():
			carrier = body
	if carrier:
		cash = _arena.wrap_point(carrier.center())
		held = held + dt if carrier == before else 0.0
		_earn(carrier, dt, earners)
		return earners
	if sword.state == Sword.State.STUCK and sword.away > LEFT:
		_index = (_index + 1) % _stops.size()
		_plant()
	cash = sword.pos
	return earners


func _occupants(fighters: Array[Fighter]) -> int:
	var mask := 0
	for body: Fighter in fighters:
		if body.hp and covers(body):
			mask |= 1 << body.id
	return mask


func _race(fighters: Array[Fighter]) -> Array[Fighter]:
	var previous := inside
	inside = _occupants(fighters)
	var earners: Array[Fighter] = []
	if _down != _arena.down or _ground != _arena.ground:
		_down = _arena.down
		_ground = _arena.ground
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
