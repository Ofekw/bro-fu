## The Bro-Fu. Two teammates each put an arm up, the line between them starts to hum, and then it's a beam that
## burns in from both ends. Every pair has one of these.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Head = preload("res://game/head.gd")
const Paths = Arena.Paths

## How long both arms have to stay up. For the last part of it they stand still, and so does the line.
const HUM_TIME := 0.5
const POSE_TIME := 0.3
## How long the beam lasts, and how much of that it takes to burn in from both ends.
const BEAM_TIME := 1.0 / 3
const BURN_TIME := 0.2
## How far it reaches to each side of the line.
const WIDE := 16.0
## The holes it makes in rock. A level beam leaves the floor they stand on alone.
const HOLE := 19.0
const HOLE_STEP := 17.0
## How long someone who's been knocked out lies still before an arm comes up.
const BURIED := 0.4
## How long an arm has to have been up for it to be sad that nobody answered.
const HANGING := 0.6
## How long before the same one calls out again. Their arm still goes up at once.
const CALL_REST := 1.0
## How long a pair waits before it can do it again, in the modes where people come back.
const REST := 20.0

signal event(kind: StringName, actor: int, target: int, at: Vector2, value: int)

## The two of them.
var ids: Array[int]
## Whose arm went up first, or -1 while neither is up.
var caller := -1
## The line between their middles, straight across the picture. The map goes round, so where the picture shows the
## edge of the map, this carries on past it.
var from: Vector2
var to: Vector2
## How close it is to firing, 0 to 1. Anything above 0 means both arms are up.
var hum := 0.0
## Seconds left of the beam, and how much of the way to the middle it has burnt from each end, 0 to 1.
var beam := 0.0
var front := 0.0
## Whether they've had their beam for now.
var spent: bool:
	get: return _rest > 0.0
var _arena: Arena
var _again: float
var _rest := 0.0
var _places: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _raised: Array[bool] = [false, false]
# How much longer each of them has to lie still.
var _buried: Array[float] = [BURIED, BURIED]
var _answered := false
# How much longer each of them stays quiet when their arm goes up.
var _hush: Array[float] = [0.0, 0.0]
# How far it had burnt a tick ago, and everyone it has hit since it fired, one bit each.
var _burnt := 0.0
var _struck := 0


func _init(pair: Array[int], arena: Arena, again: float) -> void:
	ids = pair
	_arena = arena
	_again = again


## The middle of one of them, or of where they'd stand if they're out: by their loose head, or on the floor below where
## they fell. Over an open shaft, that's the nearest floor there is.
func place(id: int) -> Vector2:
	return _places[ids.find(id)]


func mate(id: int) -> int:
	return ids[1 - ids.find(id)]


## Go where the two of them are. The beam itself stays where it was fired.
func follow(fighters: Array[Fighter]) -> void:
	for i: int in 2:
		_places[i] = _middle(i, fighters[ids[i]])
	if beam > 0.0:
		return
	var across := _arena.nearest(_places[1]).x - _arena.nearest(_places[0]).x
	if hum > 0.0:
		# Once it hums, it never swaps to the other way round the map, even if one of them leaves the picture.
		across = to.x - from.x + _arena.delta(to, _places[1]).x - _arena.delta(from, _places[0]).x
	from = _places[0]
	to = Vector2(from.x + across, _places[1].y)


func _middle(i: int, body: Fighter) -> Vector2:
	if body.hp > 0:
		return body.center()
	if body.head:
		return _arena.wrap_point(body.head.pos - Vector2(0, (Fighter.HALF_HEIGHT - Head.HALF.y) * _arena.down))
	body.align_gravity()
	var way := Vector2.ZERO
	var fall := body.room_below(_arena.height)
	if fall >= _arena.height:
		way = _to_ledge(i, body.center())
		fall = body.room_below(2 * Paths.STEP, way)
	return _arena.wrap_point(body.center() + way + Vector2(0, fall * body.down))


# The way from here to just above the nearest floor. The one from a tick ago will do for as long as it's there.
func _to_ledge(i: int, middle: Vector2) -> Vector2:
	var ways := _arena.paths()
	var best := ways.node_at(_places[i])
	if not _is_floor(ways, best):
		best = -1
		var closest := INF
		for node: int in ways.height.size():
			if ways.height[node] or not _is_floor(ways, node):
				continue
			var away := _arena.delta(middle, ways.point(node)).length_squared()
			if away < closest:
				closest = away
				best = node
	if best < 0:
		_buried[i] = BURIED
		return Vector2.ZERO
	return _arena.delta(middle, ways.point(best)) - Vector2(0, _arena.down)


# Whether there's room to stand on a step, and something to stand on there and on both sides of it.
func _is_floor(ways: Paths, node: int) -> bool:
	var column := node % ways.columns
	var row := node - column
	return not (ways.tough[node] or ways.height[node]
		or ways.height[row + posmod(column - 1, ways.columns)] or ways.height[row + posmod(column + 1, ways.columns)])


## One tick, given which of the two hold the button and how far in the walls have come.
func advance(dt: float, fighters: Array[Fighter], held: Array[bool], edge: float) -> void:
	_rest = maxf(0.0, _rest - dt)
	follow(fighters)
	if beam > 0.0:
		_burn(dt, fighters)
		return
	var up: Array[bool] = [false, false]
	for i: int in 2:
		var body := fighters[ids[i]]
		_buried[i] = BURIED if body.hp > 0 else maxf(0.0, _buried[i] - dt)
		_hush[i] = maxf(0.0, _hush[i] - dt)
		up[i] = held[i] and not spent and (body.free_arm() if body.hp > 0 else _can_dig_out(i, edge))
	for i: int in 2:
		if _raised[i] and not (up[i] and fighters[ids[i]].arm > 0.0):
			_drop_arm(i, fighters[ids[i]], held[i])
	for i: int in 2:
		var body := fighters[ids[i]]
		if up[i] and not _raised[i]:
			_raised[i] = true
			body.calm()
			_answered = _raised[1 - i]
			caller = ids[1 - i] if _answered else ids[i]
			if _answered:
				event.emit(&"answer", ids[i], ids[1 - i], _places[i], 0)
			elif _hush[i] <= 0.0:
				_hush[i] = CALL_REST
				event.emit(&"offer", ids[i], ids[1 - i], _places[i], 0)
		if _raised[i]:
			body.arm += dt
	if _raised[0] and _raised[1]:
		hum = minf(1.0, hum + dt / HUM_TIME)
	for id: int in ids:
		fighters[id].posing = hum > 0.9999 - POSE_TIME / HUM_TIME
	if hum > 0.9999:
		_fire(fighters)


# Whether an arm could come up out of the floor there, or out of a loose head.
func _can_dig_out(i: int, edge: float) -> bool:
	if _buried[i] > 0.0 or (edge > 0.0 and absf(_places[i].x - _arena.width * 0.5) >= _arena.width * 0.5 - edge):
		return false
	var half := Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT)
	return not _arena.ground.hits(Rect2(_places[i] - half, half * 2))


# One arm goes down. If it was never answered, everyone hears about it.
func _drop_arm(i: int, body: Fighter, held: bool) -> void:
	var waited := body.arm
	_raised[i] = false
	body.lower_arm()
	if hum > 0.0:
		hum = 0.0
		event.emit(&"waver", ids[i], ids[1 - i], _places[i], 0)
	elif not held and not _answered and waited >= HANGING:
		event.emit(&"snub", ids[i], ids[1 - i], _places[i], 0)
	caller = ids[1 - i] if _raised[1 - i] else -1


func _fire(fighters: Array[Fighter]) -> void:
	hum = 0.0
	beam = BEAM_TIME
	_burnt = 0.0
	_struck = 0
	_rest = _again
	for id: int in ids:
		fighters[id].posing = false
		fighters[id].firing = true
	event.emit(&"beam", caller, mate(caller), _arena.wrap_point((from + to) * 0.5), roundi(from.distance_to(to)))


func _burn(dt: float, fighters: Array[Fighter]) -> void:
	beam -= dt
	if beam < dt * 0.5:
		lower(fighters)
		return
	_burnt = front
	front = minf(1.0, front + dt / BURN_TIME)
	for id: int in ids:
		if fighters[id].firing:
			fighters[id].arm += dt


## Both arms down and the light out, without a word.
func lower(fighters: Array[Fighter]) -> void:
	for i: int in 2:
		_raised[i] = false
		fighters[ids[i]].lower_arm()
	caller = -1
	hum = 0.0
	beam = 0.0
	front = 0.0


## The middles of the holes it has burnt this tick, first at one end, then at the other, and so on.
func holes() -> Array[Vector2]:
	var points: Array[Vector2] = []
	var stretch := (front - _burnt) * from.distance_to(to) * 0.5
	for i: int in clampi(ceili(stretch / HOLE_STEP), 0, 2):
		var share := lerpf(_burnt, front, (i + 0.5) / clampi(ceili(stretch / HOLE_STEP), 1, 2)) * 0.5
		points.append(_arena.wrap_point(from.lerp(to, share)))
		points.append(_arena.wrap_point(to.lerp(from, share)))
	return points


## The end the fire has come from if it has just got to someone here, as an index into ids. Otherwise -1.
func reaches(rival: int, middle: Vector2) -> int:
	var half := (to - from) * 0.5
	var long := half.length()
	if _struck & (1 << rival) or long < 1.0:
		return -1
	var way := half / long
	var gap := _arena.delta((from + to) * 0.5, middle)
	var along := gap.dot(way)
	var body := Fighter.HALF_WIDTH * absf(way.y) + Fighter.HALF_HEIGHT * absf(way.x)
	if absf(along) > long or absf(along) < long * (1.0 - front) or absf(gap.cross(way)) >= body + WIDE:
		return -1
	return 0 if along < 0.0 else 1


## Which way the fire goes from one of its ends.
func way_from(end: int) -> Vector2:
	return (to - from).normalized() * (1.0 if end == 0 else -1.0)


func strike(rival: int) -> void:
	_struck |= 1 << rival
