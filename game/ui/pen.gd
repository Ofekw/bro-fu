extends RefCounted
## Flat shapes for any canvas, with the same one-pixel fade as the letters.
##
## Everything leans like the game's own hyphen, so a lit button reads as a shot in flight.
## Use the plain functions to draw one shape. A Sheet collects many into one draw call, and
## baking it saves cutting the same shapes again every frame.

const Letters = preload("res://game/ui/letters.gd")
const Type = preload("res://game/ui/type.gd")

# How far a shape leans per unit of height.
const LEAN := 0.24


# Shapes back to front, then the words that lie on top of them all.
class Sheet extends RefCounted:
	var _points := PackedVector2Array()
	var _tints := PackedColorArray()
	var _faces := PackedInt32Array()
	var _words: Array[Array] = []
	# Half the width of the soft edge. Without a canvas to measure, it suits any window size.
	var _fade := 0.35

	func _init(on: CanvasItem = null) -> void:
		if on:
			_fade = 0.5 / maxf(Type.pixels(on), 0.01)

	func draw(on: CanvasItem) -> void:
		if _faces:
			RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _faces, _points, _tints)
		for words: Array in _words:
			Type.draw.callv([on] + words)

	# The shapes alone, to draw with draw_mesh. White ones take whatever tint they're drawn with.
	func bake() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_COLOR] = _tints
		arrays[Mesh.ARRAY_INDEX] = _faces
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return made

	# Takes what Type.draw takes after the canvas.
	func type(text: String, at: Vector2, size: float, color: Color, align := Type.LEFT, edge := 0.0, edge_color := Color.BLACK) -> void:
		_words.append([text, at, size, color, align, edge, edge_color])

	# A solid shape. "colors" holds one color for all of it, or one for each corner.
	func fill(ring: PackedVector2Array, colors: PackedColorArray, grow := 0.0) -> void:
		var base := _points.size()
		var count := ring.size()
		var out := Letters.miters(ring)
		for i: int in count:
			var tint := colors[i % colors.size()]
			_points.append(ring[i] + out[i] * (grow - _fade))
			_points.append(ring[i] + out[i] * (grow + _fade))
			_tints.append(tint)
			_tints.append(Color(tint, 0))
		for corner: int in Geometry2D.triangulate_polygon(ring):
			_faces.append(base + corner * 2)
		for i: int in count:
			var a := base + i * 2
			var b := base + (i + 1) % count * 2
			_faces.append_array([a, a + 1, b, b, a + 1, b + 1])

	# A cut stone: one flat facet per side, lit from the upper left. They meet in its middle, or along a ridge that long.
	func gem(ring: PackedVector2Array, light: Color, dark: Color, grow := 0.0, ridge := 0.0) -> void:
		var out := Letters.miters(ring)
		var count := ring.size()
		var middle := Vector2.ZERO
		for corner: Vector2 in ring:
			middle += corner / count
		for i: int in count:
			var next := (i + 1) % count
			var side := (ring[next] - ring[i]).orthogonal().normalized()
			var tint := dark.lerp(light, clampf(0.5 + side.dot(Vector2(-0.42, -0.72)), 0.0, 1.0))
			var a := _points.size()
			_points.append_array([middle + Vector2(signf(ring[i].x - middle.x) * ridge * 0.5, 0),
				ring[i] + out[i] * (grow - _fade), ring[next] + out[next] * (grow - _fade),
				ring[i] + out[i] * (grow + _fade), ring[next] + out[next] * (grow + _fade),
				middle + Vector2(signf(ring[next].x - middle.x) * ridge * 0.5, 0)])
			_tints.append_array([tint, tint, tint, Color(tint, 0), Color(tint, 0), tint])
			_faces.append_array([a, a + 1, a + 2, a, a + 2, a + 5, a + 1, a + 3, a + 2, a + 2, a + 3, a + 4])

	# Part of a ring, clockwise from the top. "share" is how much of the circle it covers, and "from" how far
	# round it starts.
	func arc(at: Vector2, reach: float, wide: float, share: float, color: Color, from := 0.0) -> void:
		if share <= 0.0:
			return
		var steps := maxi(2, ceili(share * 24.0))
		for i: int in steps + 1:
			var spoke := Vector2.UP.rotated(TAU * (from + share * i / steps))
			var b := _points.size()
			for k: int in 4:
				_points.append(at + spoke * (reach + [_fade, -_fade, _fade - wide, -_fade - wide][k]))
				_tints.append(Color(color, color.a if k == 1 or k == 2 else 0.0))
			if i:
				for k: int in 3:
					_faces.append_array([b + k - 4, b + k - 3, b + k, b + k, b + k - 3, b + k + 1])

	# A line through these points. "wide" holds one width for all of it, or one for each point.
	func line(points: PackedVector2Array, wide: PackedFloat32Array, color: Color) -> void:
		var last := points.size() - 1
		for i: int in points.size():
			var aside := (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized().orthogonal()
			var half := wide[i % wide.size()] * 0.5
			var b := _points.size()
			for k: int in 4:
				_points.append(points[i] + aside * [half + _fade, half - _fade, _fade - half, -_fade - half][k])
				_tints.append(Color(color, color.a if k == 1 or k == 2 else 0.0))
			if i:
				for k: int in 3:
					_faces.append_array([b + k - 4, b + k - 3, b + k, b + k, b + k - 3, b + k + 1])

	# An outline "wide" thick, lying inside the shape. "shown" may hold how much of it shows at each corner.
	func frame(ring: PackedVector2Array, color: Color, wide: float, shown := PackedFloat32Array()) -> void:
		_bands(ring, [_fade, -_fade, _fade - wide, -_fade - wide], [Color(color, 0), color, color, Color(color, 0)], shown)

	# Light spilling "reach" out of a shape.
	func glow(ring: PackedVector2Array, color: Color, reach: float) -> void:
		var steps := []
		var tints := []
		for i: int in 6:
			steps.append(reach * i / 5.0)
			tints.append(Color(color, color.a * pow(1.0 - i / 5.0, 2.0)))
		_bands(ring, steps, tints)

	func _bands(ring: PackedVector2Array, steps: Array, tints: Array, shown := PackedFloat32Array()) -> void:
		var base := _points.size()
		var out := Letters.miters(ring)
		var many := steps.size()
		for i: int in ring.size():
			for k: int in many:
				_points.append(ring[i] + out[i] * float(steps[k]))
				var tint: Color = tints[k]
				if shown:
					tint.a *= shown[i]
				_tints.append(tint)
				if k:
					var a := base + i * many + k
					var b := base + (i + 1) % ring.size() * many + k
					_faces.append_array([a - 1, a, b - 1, b - 1, a, b])


static func fill(on: CanvasItem, ring: PackedVector2Array, colors: PackedColorArray, grow := 0.0) -> void:
	var sheet := Sheet.new(on)
	sheet.fill(ring, colors, grow)
	sheet.draw(on)


static func frame(on: CanvasItem, ring: PackedVector2Array, color: Color, wide: float) -> void:
	var sheet := Sheet.new(on)
	sheet.frame(ring, color, wide)
	sheet.draw(on)


static func glow(on: CanvasItem, ring: PackedVector2Array, color: Color, reach: float) -> void:
	var sheet := Sheet.new(on)
	sheet.glow(ring, color, reach)
	sheet.draw(on)


# A leaning slab filling "box".
static func slab(box: Rect2, lean := LEAN) -> PackedVector2Array:
	var skew := box.size.y * lean
	return PackedVector2Array([box.position + Vector2(skew, 0), box.position + Vector2(box.size.x, 0),
		box.end - Vector2(skew, 0), box.position + Vector2(0, box.size.y)])


# A slab of this size with its middle on a point.
static func bar(at: Vector2, size: Vector2) -> PackedVector2Array:
	return slab(Rect2(at - size * 0.5, size))


# An upright box with its corners cut off.
static func chip(box: Rect2, cut: float) -> PackedVector2Array:
	var a := box.position
	var b := box.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])


# An upright box with round ends, at least as wide as high. A square one becomes a disc.
static func pill(box: Rect2) -> PackedVector2Array:
	var reach := box.size.y * 0.5
	var arm := Vector2(box.size.x * 0.5 - reach, 0)
	var ring := PackedVector2Array()
	for i: int in 20:
		ring.append(box.get_center() + (arm if i < 10 else -arm) + Vector2.UP.rotated(PI * (i + 0.5) / 10.0) * reach)
	return ring


static func disc(at: Vector2, reach: float) -> PackedVector2Array:
	return pill(Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0))


# Something that blows up.
static func star(at: Vector2, reach: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in 18:
		ring.append(at + Vector2.UP.rotated(PI * i / 9.0) * reach * (0.6 if i % 2 else 1.0))
	return ring
