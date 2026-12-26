extends RefCounted
## While two bros charge up and fire, everything round the line between them that doesn't burn goes dark, so nothing there
## outshines them. This says where and how dark, and light.gdshaderinc works out the rest.

const BroFu = preload("res://game/bro_fu.gd")
const Series = preload("res://game/series.gd")

# Pixels to a unit in 3D.
const UNIT := 32.0
# It's as dark as it gets once they have come this far with charging up. This is how long it takes to get light again.
const DARK := 0.7
const DAWN := 0.4
# The map repeats, so a line can show in two places at once. There's hardly ever a third.
const COPIES := 2

# Both ends of each line in 3D, two copies for each pair, and how dark it has got round it, from 0 to 1.
var _lines := Projection()
var _dark := Vector4.ZERO


## Once a tick, with the part of the map that's on screen.
func tick(bout: Series, seen: Rect2, dt: float) -> void:
	if _dark:
		for i: int in 4:
			_dark[i] = maxf(0.0, _dark[i] - dt / DAWN)
		_show()
	for i: int in bout.bros.size():
		var pair := bout.bros[i]
		var dark := 1.0 if pair.beam > 0.0 else smoothstep(0.0, DARK, pair.hum)
		if dark <= 0.0:
			continue
		var next := i * COPIES
		var box := Rect2(pair.from, Vector2.ZERO).expand(pair.to).grow(BroFu.WIDE)
		for x: int in [0, -1, 1]:
			for y: int in [0, -1, 1]:
				var shift := Vector2(x * bout.arena.width, y * bout.arena.height)
				if next < (i + 1) * COPIES and seen.intersects(Rect2(box.position + shift, box.size)):
					var from := pair.from + shift
					var to := pair.to + shift
					_lines[next] = Vector4(from.x, -from.y, to.x, -to.y) / UNIT
					_dark[next] = maxf(_dark[next], dark)
					next += 1
		_show()


## How dark it is where it's darkest, from 0 to 1.
func most() -> float:
	return _dark[_dark.max_axis_index()]


func rest() -> void:
	_dark = Vector4.ZERO
	_show()


func _show() -> void:
	RenderingServer.global_shader_parameter_set(&"look_lines", _lines)
	RenderingServer.global_shader_parameter_set(&"look_dark", _dark)
