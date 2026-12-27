# How the whole picture jumps when something heavy goes off: away from a bang, the way it was falling when a lot of
# rock lands, the world locks into place after a turn or another second begins that pays double, and up when the
# fists of two bros meet. It goes along a little with a round stone that shoots off or runs into something. It's one
# push that swings back.
extends RefCounted

const BroFu = preload("res://game/bro_fu.gd")
const Series = preload("res://game/series.gd")

# How far a bang pushes it, and how far rock can, in pixels on the screen.
const BANG := 3.5
const ROCK := 2.0
const STONE := 1.2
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
# How long it is until two fists meet, or less than 0.
var _bump := -1.0


## Everything that happens in a match, as the match says it.
func event(bout: Series, kind: StringName, at: Vector2, value: int) -> void:
	if not bout.rules.dynamic_camera:
		return
	if kind in [&"blast", &"smash"]:
		_hit((bout.arena.SCREEN * 0.5 - bout.arena.on_screen(at)).normalized() * BANG)
	elif kind == &"roll":
		_hit(Vector2(bout.roller.way, 0) * STONE)
	elif kind == &"ram":
		_hit(Vector2(signf(bout.arena.delta(bout.roller.pos, bout.roller.wall).x), 0) * STONE)
	elif kind == &"slam":
		_hit(Vector2(0, bout.arena.down) * STONE)
	elif kind == &"crash" and value > PEBBLE:
		_hit(Vector2(0, bout.arena.down) * ROCK * minf(log(value / PEBBLE) / log(2.0) / DOUBLINGS, 1.0))
	elif kind in [&"turned", &"double"]:
		_hit(Vector2(0, bout.arena.down) * ROCK)
	elif kind == &"beam":
		_bump = BroFu.BURN_TIME
	elif kind == &"world" and bout.arena.turn:
		# When the rock turns, a beam goes out before its fists have met.
		_bump = -1.0


## The canyon has landed on its back, or stands again.
func land(bout: Series) -> void:
	if bout.rules.dynamic_camera:
		_hit(Vector2(0, bout.arena.down) * CANYON, CANYON)


func tick(dt: float) -> void:
	if _bump >= 0.0:
		if _bump < dt * 0.5:
			_hit(Vector2.UP * BANG)
		_bump -= dt
	shift = _push * exp(-SETTLE * _since) * cos(SWING * _since)
	_since += dt


## Straight back to where it belongs.
func rest() -> void:
	_push = Vector2.ZERO
	shift = Vector2.ZERO
	_bump = -1.0


# Two at once push no harder than one bang, so the edge of the picture never shows.
func _hit(push: Vector2, most := BANG) -> void:
	_push = (shift + push).limit_length(most)
	_since = 0.0
