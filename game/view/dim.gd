extends MultiMeshInstance3D
## Dims the canyon, but nobody in the fight and nothing that flies about, while everybody looks at the cut that decides a round.

const Arena = preload("res://game/arena.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")

# How far in front of the play plane it lies: between the rock and the blood in the air. On the canyon's back both are nearer.
const FRONT := 0.06
const LIES := 0.5
# The patch is only even in the middle, so it's this many times as big as the picture.
const OVER := 12.0

var _ink := ShaderMaterial.new()


func _init(order: int) -> void:
	# It's the patch that lies behind everyone, only bigger, so there's no shader to build for it.
	_ink.shader = preload("res://game/view/calm.gdshader")
	_ink.render_priority = order
	material_override = _ink
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = 1
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)


func tick(flat: Overlay) -> void:
	var much := flat.series.closeness() if flat.series else 0.0
	multimesh.visible_instance_count = int(much > 0.0)
	if much <= 0.0:
		return
	_ink.set_shader_parameter(&"behind", -LIES if flat.arena.lies else -FRONT)
	var seen := flat.arena.view.affine_inverse() * Rect2(Vector2.ZERO, Arena.SCREEN)
	var middle := seen.get_center() / 32.0
	var tint: Color = Look.hour.dim
	multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * seen.size.x / 32.0 * OVER * 0.5), Vector3(middle.x, -middle.y, 0)))
	multimesh.set_instance_color(0, Color(tint, tint.a * much))
