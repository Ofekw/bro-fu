extends RefCounted
## Draws flat shapes on any canvas with the same one-pixel fade as the letters.
##
## Everything leans like the game's own hyphen, so a lit button reads as a shot in flight.

const Letters = preload("res://game/ui/letters.gd")
const Type = preload("res://game/ui/type.gd")

# How far a shape leans per unit of height.
const LEAN := 0.24


# A solid shape. "colors" holds one color for all of it, or one for each corner.
static func fill(on: CanvasItem, ring: PackedVector2Array, colors: PackedColorArray, grow := 0.0) -> void:
	var fade := 0.5 / maxf(Type.pixels(on), 0.01)
	var count := ring.size()
	var out := Letters.miters(ring)
	var points := PackedVector2Array()
	var tints := PackedColorArray()
	for i: int in count:
		var tint := colors[i % colors.size()]
		points.append(ring[i] + out[i] * (grow - fade))
		points.append(ring[i] + out[i] * (grow + fade))
		tints.append(tint)
		tints.append(Color(tint, 0))
	var faces := PackedInt32Array()
	for corner: int in Geometry2D.triangulate_polygon(ring):
		faces.append(corner * 2)
	for i: int in count:
		var a := i * 2
		var b := (i + 1) % count * 2
		faces.append_array([a, a + 1, b, b, a + 1, b + 1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), faces, points, tints)


# A cut stone: one flat facet per side, lit from the upper left.
static func gem(on: CanvasItem, ring: PackedVector2Array, light: Color, dark: Color, grow := 0.0) -> void:
	var fade := 0.5 / maxf(Type.pixels(on), 0.01)
	var out := Letters.miters(ring)
	var count := ring.size()
	var middle := Vector2.ZERO
	for corner: Vector2 in ring:
		middle += corner / count
	var points := PackedVector2Array()
	var tints := PackedColorArray()
	var faces := PackedInt32Array()
	for i: int in count:
		var next := (i + 1) % count
		var side := (ring[next] - ring[i]).orthogonal().normalized()
		var tint := dark.lerp(light, clampf(0.5 + side.dot(Vector2(-0.42, -0.72)), 0.0, 1.0))
		var first := points.size()
		points.append_array([middle, ring[i] + out[i] * (grow - fade), ring[next] + out[next] * (grow - fade),
			ring[i] + out[i] * (grow + fade), ring[next] + out[next] * (grow + fade)])
		tints.append_array([tint, tint, tint, Color(tint, 0), Color(tint, 0)])
		faces.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2, first + 2, first + 3, first + 4])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), faces, points, tints)


# Part of a ring, clockwise from the top. "share" is how much of the circle it covers.
static func arc(on: CanvasItem, at: Vector2, reach: float, wide: float, share: float, color: Color) -> void:
	if share <= 0.0:
		return
	var fade := 0.5 / maxf(Type.pixels(on), 0.01)
	var steps := maxi(2, ceili(share * 24.0))
	var points := PackedVector2Array()
	var tints := PackedColorArray()
	var faces := PackedInt32Array()
	for i: int in steps + 1:
		var spoke := Vector2.UP.rotated(TAU * share * i / steps)
		for k: int in 4:
			points.append(at + spoke * (reach + [fade, -fade, fade - wide, -fade - wide][k]))
			tints.append(Color(color, color.a if k == 1 or k == 2 else 0.0))
		if i:
			var b := i * 4
			for k: int in 3:
				faces.append_array([b + k - 4, b + k - 3, b + k, b + k, b + k - 3, b + k + 1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), faces, points, tints)


# An outline "wide" thick, lying inside the shape.
static func frame(on: CanvasItem, ring: PackedVector2Array, color: Color, wide: float) -> void:
	var fade := 0.5 / maxf(Type.pixels(on), 0.01)
	_bands(on, ring, [fade, -fade, fade - wide, -fade - wide], [Color(color, 0), color, color, Color(color, 0)])


# Light spilling "reach" out of a shape.
static func glow(on: CanvasItem, ring: PackedVector2Array, color: Color, reach: float) -> void:
	var steps := []
	var tints := []
	for i: int in 6:
		steps.append(reach * i / 5.0)
		tints.append(Color(color, color.a * pow(1.0 - i / 5.0, 2.0)))
	_bands(on, ring, steps, tints)


static func _bands(on: CanvasItem, ring: PackedVector2Array, steps: Array, tints: Array) -> void:
	var out := Letters.miters(ring)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	var many := steps.size()
	for i: int in ring.size():
		for k: int in many:
			points.append(ring[i] + out[i] * float(steps[k]))
			colors.append(tints[k])
			if k:
				var a := i * many + k
				var b := (i + 1) % ring.size() * many + k
				faces.append_array([a - 1, a, b - 1, b - 1, a, b])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), faces, points, colors)


# A leaning slab filling "box".
static func slab(box: Rect2, lean := LEAN) -> PackedVector2Array:
	var skew := box.size.y * lean
	return PackedVector2Array([box.position + Vector2(skew, 0), box.position + Vector2(box.size.x, 0),
		box.end - Vector2(skew, 0), box.position + Vector2(0, box.size.y)])


# An upright box with its corners cut off.
static func chip(box: Rect2, cut: float) -> PackedVector2Array:
	var a := box.position
	var b := box.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])
