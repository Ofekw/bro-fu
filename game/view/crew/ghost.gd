extends RefCounted

# The shape of the light round somebody undead: a square for the glow, and the wisps over it. ghost.gdshader moves both.

const WISPS := 8

static var _mesh: ArrayMesh


static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var at := PackedVector3Array()
	var when := PackedVector2Array()
	_sheet(at, when, [Vector3(-1, -1, 0), Vector3(-1, 1, 0), Vector3(1, 1, 0), Vector3(1, -1, 0)], Vector2(-1, 0))
	for i: int in WISPS:
		# Never two beside each other at one time, and none right in the middle, where the body hides it.
		var side := lerpf(0.22, 0.60, (i / 2) / (WISPS / 2 - 1.0)) * (1.0 if i % 2 else -1.0)
		_sheet(at, when, [Vector3(0, -0.7, 0), Vector3(-0.42, 0, 0), Vector3(0, 1.3, 0), Vector3(0.42, 0, 0)], Vector2(fposmod(i * 0.382, 1.0), side))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = when
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# The shader moves every point, so give culling all it can reach.
	_mesh.custom_aabb = AABB(Vector3(-2.5, -2.0, -1.5), Vector3(5.0, 5.0, 3.0))
	return _mesh


static func _sheet(at: PackedVector3Array, when: PackedVector2Array, corners: Array[Vector3], turn: Vector2) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		at.append(corners[i])
		when.append(turn)
