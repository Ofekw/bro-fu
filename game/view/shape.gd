extends RefCounted
## Builds flat-shaded low-poly meshes one face at a time. Every face keeps its own
## corners, normal and colour, which is what makes the facets. Corners run clockwise
## seen from outside.

const PHI := 1.618034
const ICO := [
	Vector3(-1, PHI, 0), Vector3(1, PHI, 0), Vector3(-1, -PHI, 0), Vector3(1, -PHI, 0),
	Vector3(0, -1, PHI), Vector3(0, 1, PHI), Vector3(0, -1, -PHI), Vector3(0, 1, -PHI),
	Vector3(PHI, 0, -1), Vector3(PHI, 0, 1), Vector3(-PHI, 0, -1), Vector3(-PHI, 0, 1),
]
const ICO_FACES := [
	0, 5, 11, 0, 1, 5, 0, 7, 1, 0, 10, 7, 0, 11, 10, 1, 9, 5, 5, 4, 11, 11, 2, 10,
	10, 6, 7, 7, 8, 1, 3, 4, 9, 3, 2, 4, 3, 6, 2, 3, 8, 6, 3, 9, 8, 4, 5, 9, 2, 11, 4,
	6, 10, 2, 8, 7, 6, 9, 1, 8,
]
# Where a corner sits in the bands of rock.gdshader: the tone row, then the height. Plain
# faces take the corner's colour as the hour tints it, and exact ones take it as it is.
const PLAIN := Vector2(-1, 0)
const EXACT := Vector2(-2, 0)
# The row for the steps of the valley floor. They count off a colour from Look's "terraces" at every corner instead,
# and halfway between two of them is a blend.
const STEP := -3.0

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var bands := PackedVector2Array()


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, kind := PLAIN) -> void:
	_face(a, b, c, (c - a).cross(b - a).normalized(), color, kind, kind, kind)


# Both halves share one normal, so the quad stays a single facet even when it is not flat.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, kind := PLAIN) -> void:
	var normal := (d - b).cross(c - a).normalized()
	_face(a, b, c, normal, color, kind, kind, kind)
	_face(a, c, d, normal, color, kind, kind, kind)


# A three-cornered facet of banded rock.
func chip(a: Vector3, b: Vector3, c: Vector3, row: int, heights: Vector3) -> void:
	_face(a, b, c, (c - a).cross(b - a).normalized(), Color.WHITE,
		Vector2(row, heights.x), Vector2(row, heights.y), Vector2(row, heights.z))


# A flat glowing line through the points for neon.gdshader, facing +z.
func ribbon(path: Array, width: float, color: Color) -> void:
	for i: int in path.size() - 1:
		var from: Vector3 = path[i]
		var to: Vector3 = path[i + 1]
		var before: Vector3 = path[maxi(i - 1, 0)]
		var after: Vector3 = path[mini(i + 2, path.size() - 1)]
		var start := _across(to - before) * width
		var end := _across(after - from) * width
		_face(from - start, from + start, to + end, Vector3.BACK, color, Vector2(-1, 0), Vector2(1, 0), Vector2(1, 0))
		_face(from - start, to + end, to - end, Vector3.BACK, color, Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 0))


static func _across(way: Vector3) -> Vector3:
	return Vector3(-way.y, way.x, 0).normalized()


# A facet of banded rock. The heights say where in the layer cake each corner is.
func wall(a: Vector3, b: Vector3, c: Vector3, d: Vector3, row: int, heights: Vector4) -> void:
	var normal := (d - b).cross(c - a).normalized()
	var at_a := Vector2(row, heights.x)
	var at_c := Vector2(row, heights.z)
	_face(a, b, c, normal, Color.WHITE, at_a, Vector2(row, heights.y), at_c)
	_face(a, c, d, normal, Color.WHITE, at_a, at_c, Vector2(row, heights.w))


# A piece of the valley floor, a little darker than its colours.
func step(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, tone: float, inks: Vector3) -> void:
	_face(a, b, c, normal, Color(tone, tone, tone), Vector2(STEP, inks.x), Vector2(STEP, inks.y), Vector2(STEP, inks.z))


# A box from one corner to the opposite one, with each side painted by the light alone.
func box(low: Vector3, high: Vector3, color: Color, kind := PLAIN) -> void:
	var a := Vector3(low.x, low.y, high.z)
	var b := Vector3(low.x, high.y, high.z)
	var c := Vector3(high.x, high.y, high.z)
	var d := Vector3(high.x, low.y, high.z)
	var back := Vector3(0, 0, low.z - high.z)
	quad(a, b, c, d, color, kind)
	quad(d + back, c + back, b + back, a + back, color, kind)
	quad(b, b + back, c + back, c, color, kind)
	quad(a + back, a, d, d + back, color, kind)
	quad(a + back, b + back, b, a, color, kind)
	quad(d, c, c + back, d + back, color, kind)


func _face(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color, at_a: Vector2, at_b: Vector2, at_c: Vector2) -> void:
	points.append(a)
	points.append(b)
	points.append(c)
	for corner: int in 3:
		normals.append(normal)
		colors.append(color)
	bands.append(at_a)
	bands.append(at_b)
	bands.append(at_c)


# The triangles of a ball of radius 1. Each round splits every face in four, and jitter
# slides the corners about so the facets come out in different sizes.
static func sphere(rounds: int, jitter := 0.0, key := 1) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for i: int in ICO_FACES:
		faces.append((ICO[i] as Vector3).normalized())
	for round: int in rounds:
		var finer := PackedVector3Array()
		for i: int in range(0, faces.size(), 3):
			var a := faces[i]
			var b := faces[i + 1]
			var c := faces[i + 2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			finer.append_array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
		faces = finer
	if jitter > 0.0:
		var random := RandomNumberGenerator.new()
		var moved := {}
		for i: int in faces.size():
			# Corners that meet must move together, so the place seeds the shift.
			var place := Vector3i((faces[i] * 512.0).round())
			if place not in moved:
				random.seed = hash(place) + key
				var shift := Vector3(random.randf_range(-1, 1), random.randf_range(-1, 1), random.randf_range(-1, 1))
				moved[place] = (faces[i] + shift * jitter).normalized()
			faces[i] = moved[place]
	return faces


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = bands
	var built := ArrayMesh.new()
	if points:
		built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return built
