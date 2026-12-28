# How the whole picture jumps, the way it was falling, when a lot of rock lands or the world locks into place after a turn. It's
# one push that swings back.
extends RefCounted

const Series = preload("res://game/series.gd")

# How far rock can push it, and how far it goes at the very most, in pixels on the screen.
const ROCK := 2.0
const MOST := 3.5
# And the whole canyon, when it lands on its back.
const CANYON := 11.0
# Nobody feels a rock of this many cells. After that every doubling adds as much again, this many times.
const PEBBLE := 40.0
const DOUBLINGS := 3.0
# How fast it settles, and how fast it swings meanwhile. It's all over in about a quarter of a second.
const SETTLE := 14.0
const SWING := 22.0

# How far the picture is from its place, in pixels on the screen.
var shift := Vector2.ZERO
var _push := Vector2.ZERO
var _since := 0.0


## Everything that happens in a match, as the match says it.
func event(bout: Series, kind: StringName, value: int) -> void:
	if not bout.rules.dynamic_camera:
		return
	if kind == &"crash" and value > PEBBLE:
		_hit(Vector2(0, bout.arena.down) * ROCK * minf(log(value / PEBBLE) / log(2.0) / DOUBLINGS, 1.0))
	elif kind == &"turned":
		_hit(Vector2(0, bout.arena.down) * ROCK)


## The canyon has landed on its back, or stands again.
func land(bout: Series) -> void:
	if bout.rules.dynamic_camera:
		_hit(Vector2(0, bout.arena.down) * CANYON, CANYON)


func tick(dt: float) -> void:
	shift = _push * exp(-SETTLE * _since) * cos(SWING * _since)
	_since += dt


## Straight back to where it belongs.
func rest() -> void:
	_push = Vector2.ZERO
	shift = Vector2.ZERO


# Two at once never push it so far that the edge of the picture shows.
func _hit(push: Vector2, most := MOST) -> void:
	_push = (shift + push).limit_length(most)
	_since = 0.0
