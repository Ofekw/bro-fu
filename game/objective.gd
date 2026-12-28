extends RefCounted
## The golden sword: where it is, who has it and what that earns them.

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Sword = preload("res://game/sword.gd")
const PAY_PERIOD := 0.5
const CLAIM_RADIUS := 36.0
## How long it stands somewhere before it turns up at the next stop.
const LEFT := 9.0

## How whoever has it got it: picked up, or out of the air from a teammate or a rival.
enum Take { FOUND, CAUGHT, SNATCHED }

var sword: Sword
var carrier: Fighter
## Where it is, in somebody's hand or anywhere else.
var cash := Vector2.ZERO
var take := Take.FOUND
var points: Array[int] = [0, 0, 0, 0]
var bank: Array[float] = [0.0, 0.0, 0.0, 0.0]
var stop: Arena.Platform:
	get: return _stops[_index]
var _stops: Array[Arena.Platform]
# The same tour on each of the rock's other sides.
var _tours: Dictionary[Arena.Slice, Array] = {}
var _index := 0
var _arena: Arena


func _init(arena: Arena) -> void:
	_arena = arena
	_stops = arena.circuit.duplicate()
	sword = Sword.new(-1, arena)
	sword.golden = true
	_plant()
	for side: Arena.Slice in arena.others():
		_unfold(side)
	arena.unfolded.connect(_unfold)


func _unfold(side: Arena.Slice) -> void:
	_tours[side] = side.circuit.duplicate()


## The rock has turned. The tour goes on where it was, round the other side.
func turn() -> void:
	_tours[_arena.turn.from] = _stops
	_stops = _tours[_arena.turn.to]


## Nothing counts any more, but it still flies where it was going.
func drift() -> void:
	cash = _arena.wrap_point(carrier.center()) if carrier else sword.pos


## Whether somebody who comes back here would already have it.
func covers(body: Fighter) -> bool:
	return not carrier and _arena.delta(body.center(), cash).length() <= CLAIM_RADIUS


func _plant() -> void:
	sword.plant(_arena.mount(stop.pos) if stop.kind != Arena.Kind.LIFT else _arena.face(stop.pos))
	cash = sword.pos


## Whoever has it in their hand earns something for every bit of time. Returns everybody who has just got a point.
func advance(dt: float, fighters: Array[Fighter]) -> Array[Fighter]:
	var earners: Array[Fighter] = []
	carrier = null
	for body: Fighter in fighters:
		if body.hp > 0 and body.sword == sword and sword.in_hand():
			carrier = body
	if carrier:
		cash = _arena.wrap_point(carrier.center())
		bank[carrier.side] += dt
		if bank[carrier.side] + 0.00001 >= PAY_PERIOD:
			bank[carrier.side] -= PAY_PERIOD
			earners.append(carrier)
		return earners
	if sword.state == Sword.State.STUCK and sword.away > LEFT:
		_index = (_index + 1) % _stops.size()
		_plant()
	cash = sword.pos
	return earners
