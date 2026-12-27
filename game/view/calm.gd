extends MultiMeshInstance3D
## Lays a soft patch over the scenery behind everyone and everything that can hit them, in
## whatever colour sets them off best. When someone is knocked out theirs grows as it fades. The
## patches lie on the play plane but sort behind it, so nothing in the fight is ever washed out.

const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")

# How far it reaches round a fighter, a shot and a knockout, in pixels.
const FIGHTER := 104.0
const SHOT := 76.0
const KNOCKOUT := 190.0
# How long it stays after a knockout.
const LINGER := 0.36
const MOST := 256
# How deep behind the play plane they lie, and how deep while a block turns there. That's in front of its walls.
const BEHIND := 8.0
const CLOSE := 0.5

var _ink := ShaderMaterial.new()
var _count := 0
var _share := 1.0
# When each fighter was last standing.
var _alive: Dictionary[int, float] = {}


func _init(order: int) -> void:
	_ink.shader = preload("res://game/view/calm.gdshader")
	_ink.render_priority = order
	material_override = _ink
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)


# "share" fades every patch, and "close" lays them over the rock right behind the fight instead of the canyon.
func tick(flat: Overlay, share := 1.0, close := false) -> void:
	_count = 0
	_share = share
	_ink.set_shader_parameter(&"behind", CLOSE if close else BEHIND)
	if flat.series:
		for body: Fighter in flat.series.fighters:
			if body.hp > 0:
				_alive[body.id] = flat.time
			var left: float = 1.0 - (flat.time - _alive.get(body.id, -INF)) / LINGER
			if left > 0:
				var tint: Color = Look.hour.hush_black if FighterModel.is_dark(body.id) else Look.hour.hush[body.id]
				_lay(flat, body.center(), lerpf(KNOCKOUT, FIGHTER, left), Color(tint, tint.a * left))
		for shot: Cast.Pulse in flat.series.pulses:
			if not shot.hidden:
				_lay(flat, shot.pos, SHOT, Look.hour.hush[shot.caster.id])
	multimesh.visible_instance_count = _count


func _lay(flat: Overlay, point: Vector2, reach: float, tint: Color) -> void:
	for at: Vector2 in flat._images(point, reach):
		if _count < MOST:
			var place := Transform3D(Basis.from_scale(Vector3.ONE * reach / 32.0), Vector3(at.x, -at.y, 0) / 32.0)
			multimesh.set_instance_transform(_count, place)
			multimesh.set_instance_color(_count, Color(tint, tint.a * _share))
			_count += 1
