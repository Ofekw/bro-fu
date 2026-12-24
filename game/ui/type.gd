extends RefCounted
## Draws the alphabet flat on any canvas, sized by cap height.
##
## The Compatibility renderer can't smooth the edges of 2D shapes, so every letter
## carries its own one-pixel fade.

const Letters = preload("res://game/ui/letters.gd")
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const MID := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const KEEP := 400

static var _meshes: Dictionary[String, ArrayMesh] = {}
# The last full batch. Letters already queued for this frame must outlive a clear-out.
static var _older: Dictionary[String, ArrayMesh] = {}


# "at" is the top of the capitals. "edge" adds a border that many pixels wide. Returns the width.
static func draw(on: CanvasItem, text: String, at: Vector2, size: float, color: Color,
		align := LEFT, edge := 0.0, edge_color := Color.BLACK) -> float:
	var track := spacing(size)
	var span := Letters.width(text, size, track)
	if align == MID:
		at.x -= span * 0.5
	elif align == RIGHT:
		at.x -= span
	var fade := 1.0 / maxf(pixels(on), 0.01)
	if edge > 0.0:
		on.draw_mesh(mesh(text, size, fade, edge, track), null, Transform2D(0, at), edge_color)
	# Heavy strokes close up when they get small, so small letters are cut a little thinner.
	var trim := minf(size - 26.0, 0.0) * 0.035
	on.draw_mesh(mesh(text, size, fade, trim, track), null, Transform2D(0, at), color)
	return span


# Small letters need more air between them.
static func spacing(size: float) -> float:
	return Letters.TRACK + clampf((34.0 - size) * 0.55, 0.0, 11.0)


static func width(text: String, size: float) -> float:
	return Letters.width(text, size, spacing(size))


# Screen pixels per canvas unit, so the fade is one pixel at any window size. It moves in
# small steps, or something growing on screen would cut new letters every frame.
static func pixels(on: CanvasItem) -> float:
	var scale := on.get_viewport_transform().get_scale().x * on.get_global_transform().get_scale().x
	return pow(2.0, snappedf(log(maxf(scale, 0.01)) / log(2.0), 0.25))


static func mesh(text: String, size: float, fade: float, grow := 0.0, track := Letters.TRACK) -> ArrayMesh:
	var key := "%s|%.2f|%.3f|%.2f|%.1f" % [text, size, fade, grow, track]
	if _meshes.has(key):
		return _meshes[key]
	if _meshes.size() >= KEEP:
		_older = _meshes
		_meshes = {}
	var made: ArrayMesh = _older.get(key)
	if not made:
		made = _build(text, size / 100.0, fade, grow, track)
	_meshes[key] = made
	return made


static func _build(text: String, unit: float, fade: float, grow: float, track: float) -> ArrayMesh:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	var pens := Letters.layout(text, track)
	for i: int in text.length():
		var pen := Vector2(pens[i] * unit, 0)
		for piece: Letters.Piece in Letters.glyph(text[i]).pieces:
			# Every corner becomes two: solid just inside the edge and clear just outside it.
			var base := points.size()
			for ring: int in piece.rings.size():
				for corner: int in piece.rings[ring].size():
					var at := pen + piece.rings[ring][corner] * unit
					var out := piece.miters[ring][corner]
					points.append(at + out * (grow - fade * 0.5))
					points.append(at + out * (grow + fade * 0.5))
					colors.append(Color.WHITE)
					colors.append(Color(1, 1, 1, 0))
			for corner: int in piece.faces:
				faces.append(base + corner * 2)
			for ring: PackedVector2Array in piece.rings:
				var count := ring.size()
				for corner: int in count:
					var a := base + corner * 2
					var b := base + (corner + 1) % count * 2
					faces.append_array([a, a + 1, b, b, a + 1, b + 1])
				base += count * 2
	var made := ArrayMesh.new()
	if points:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = faces
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
