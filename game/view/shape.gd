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
	0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
	10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11,
	6, 2, 10, 8, 6, 7, 9, 8, 1,
]

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	points.append_array([a, b, c])
	normals.append_array([normal, normal, normal])
	colors.append_array([color, color, color])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a, b, c, color)
	tri(a, c, d, color)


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
		for i: int in faces.size():
			# Corners that meet must move together, so the place seeds the shift.
			random.seed = hash(Vector3i((faces[i] * 512.0).round())) + key
			var shift := Vector3(random.randf_range(-1, 1), random.randf_range(-1, 1), random.randf_range(-1, 1))
			faces[i] = (faces[i] + shift * jitter).normalized()
	return faces


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var built := ArrayMesh.new()
	if points:
		built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return built
