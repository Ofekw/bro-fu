extends RefCounted
## The camera that follows the fight round the map's left and right edges. It never zooms and never
## moves up or down, because the map's full height always shows.

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")

# In screen pixels: how far the fight can drift before the camera follows, how near the sides of the
# picture people get before it hurries, and how near before it goes flat out.
const REST := 160.0
const MARGIN := 180.0
const EDGE := 50.0
# In seconds: how far ahead it looks, how long it takes to believe that someone has turned round, and
# how long it takes to get going and to stop.
const LEAD := 0.30
const NOTICE := 0.25
const EASE := 0.24
# How much of the way it goes in a second, strolling and hurrying, and its top speed in screen pixels
# a second.
const STROLL := 0.8
const HURRY := 4.0
const TOP_SPEED := 660.0
# Someone a pixel too close to the side is as bad as this many pixels of sliding.
const SQUEEZE := 3.0

# These count on as it goes round and round, so nothing behind the fight ever jumps.
var _focus: float
var _goal: float
var _speed := 0.0
var _zoom: float
# How far in front of each fighter it's looking.
var _ahead: Array[float] = []
# The middle of the map it's heading for, while the rock is about to tip over.
var _pivot := INF


func _init(arena: Arena, fighters: Array[Fighter]) -> void:
	_zoom = (Arena.SCREEN.y - Arena.strip) / arena.height
	_ahead.resize(fighters.size())
	_ahead.fill(0.0)
	# Open as close to the middle of the map as shows everyone.
	_goal = arena.width * 0.5
	var layout := _layout(arena.width, fighters)
	_goal += signf(layout.x) * _overshoot(layout, REST)
	_focus = _goal
	_show(arena)


## The rock tips over about the middle of the map, so the camera has to be there by then. "Tips_in" is
## how long that leaves it.
func advance(dt: float, arena: Arena, fighters: Array[Fighter], tips_in := INF) -> void:
	for i: int in fighters.size():
		var body := fighters[i]
		var speed := body.velocity.x if body.hp > 0 else body.head.velocity.x if body.head else 0.0
		var lead := clampf(speed, -Fighter.SPEED, Fighter.SPEED) * LEAD
		_ahead[i] = lerpf(_ahead[i], lead, 1.0 - exp(-dt / NOTICE))
	if tips_in < INF:
		_centre(dt, arena.width, tips_in)
		_show(arena)
		return
	_pivot = INF
	var layout := _layout(arena.width, fighters)
	var hurry := minf(1.0, _overshoot(layout, INF) * _zoom / (MARGIN - EDGE))
	var left := _overshoot(layout, REST)
	_goal += signf(layout.x) * minf(left * lerpf(STROLL, HURRY, hurry), TOP_SPEED / _zoom) * dt

	# A spring that never overshoots takes the corners off.
	var stiff := 2.0 / EASE
	var x := stiff * dt
	var fade := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := _focus - _goal
	var push := (_speed + stiff * off) * dt
	_speed = (_speed - stiff * push) * fade
	_focus = _goal + (off + push) * fade
	_show(arena)


# Glide to the nearest middle of the map and come to rest on it just in time.
func _centre(dt: float, width: float, left: float) -> void:
	if _pivot == INF:
		_pivot = (roundf(_focus / width - 0.5) + 0.5) * width
	if left <= dt:
		_focus = _pivot
		_speed = 0.0
	else:
		var push := (6.0 * (_pivot - _focus) / left - 4.0 * _speed) / left
		_focus += (_speed + push * dt * 0.5) * dt
		_speed += push * dt
	_goal = _focus


# The ring can be laid out flat by cutting it wherever nobody is. This picks the cut that takes the
# least sliding to show everyone and leaves the most empty map at the sides. Gives how far away the
# middle of that is, and how far off the middle still shows everyone comfortably.
func _layout(width: float, fighters: Array[Fighter]) -> Vector2:
	var spots: Array[float] = []
	for i: int in fighters.size():
		var body := fighters[i]
		# A loose head is still in the fight, and so is whoever is about to come up out of the ground.
		var raised := body.grave != null and body.grave.seen()
		if body.hp > 0 or body.head or body.arm > 0.0 or raised:
			var spot := body.head.pos if body.head else body.grave.pos if raised else body.pos
			spots.append(fposmod(spot.x + _ahead[i], width))
	spots.sort()
	var reach := minf(Arena.SCREEN.x / _zoom, width) * 0.5
	var best := INF
	var chosen := Vector2.ZERO
	for i: int in spots.size():
		var gap := spots[i] - spots[i - 1] if i else spots[0] - spots[-1] + width
		var spread := (width - gap) * 0.5
		var layout := Vector2(wrapf(spots[i] + spread - _goal, -width * 0.5, width * 0.5), reach - spread - MARGIN / _zoom)
		var squeezed := maxf(0.0, spread + EDGE / _zoom - reach)
		var cost := _overshoot(layout, INF) + squeezed * SQUEEZE - gap
		if cost < best:
			best = cost
			chosen = layout
	return chosen


# How much too far away a layout is, if being off its middle by this many screen pixels is fine.
func _overshoot(layout: Vector2, rest: float) -> float:
	return maxf(0.0, absf(layout.x) - clampf(layout.y, 0.0, rest / _zoom))


func _show(arena: Arena) -> void:
	var window := Arena.SCREEN - Vector2(0, Arena.strip)
	var middle := Vector2(_focus, Arena.TOP + arena.height * 0.5)
	arena.view = Transform2D(0, Vector2.ONE * _zoom, 0, Vector2(0, Arena.strip) + window * 0.5 - middle * _zoom)
