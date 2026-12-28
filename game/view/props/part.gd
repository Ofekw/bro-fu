extends MultiMeshInstance3D
## One shape shared by every prop that uses it, so all its copies go out in a single draw.
## Each tick, put down every copy and then call finish.

var _most: int
var _used := 0


# Custom is for a shader that needs four numbers of its own for every copy.
func _init(shape: ArrayMesh, most: int, ink: Material, custom := false) -> void:
	_most = most
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = custom
	multimesh.mesh = shape
	multimesh.instance_count = most
	multimesh.visible_instance_count = 0
	# The copies move every tick. Given a box, the engine doesn't measure them again each time.
	multimesh.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
	material_override = ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# The tint multiplies the colours of the shape. With an alpha of 0 it glows.
func put(place: Transform3D, tint: Color, custom := Color(0, 0, 0, 0)) -> void:
	if _used < _most:
		multimesh.set_instance_transform(_used, place)
		multimesh.set_instance_color(_used, tint)
		if multimesh.use_custom_data:
			multimesh.set_instance_custom_data(_used, custom)
		_used += 1


func finish() -> void:
	multimesh.visible_instance_count = _used
	_used = 0
