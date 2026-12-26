extends Node3D
## The floor standing up over somebody who crawls along under it, for the menus. Beside a fighter it's as big as it is
## in a match, and it looks the same.

const Actors = preload("res://game/view/actors.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/blow_models.gd")
const Part = preload("res://game/view/props/part.gd")
const Shots = preload("res://game/view/shots.gd")
const Stage = preload("res://game/view/stage.gd")

# In pixels of a match: how far apart the eyes are from the middle, how high up, and how far they lean to where it looks.
const EYES := Vector2(6.5, 10)
const LEANS := 2.5
# How much nearer than the heap its eyes are.
const NEAR := 0.4

var _mound: Part
var _eyes: Part


func build() -> void:
	var paint := Look.blow()
	paint.set_shader_parameter(&"depth", Shots.DEPTH)
	_mound = Part.new(Models.mound(), 1, paint, true)
	_eyes = Part.new(Models.eye(), 2, paint, true)
	add_child(_mound)
	add_child(_eyes)


# Somebody is under the floor here, beside fighters of this scale, and will leap this way, y down. It has been standing
# up for this many seconds.
func bulge(id: int, spot: Vector3, bulk: float, way: Vector2, since: float) -> void:
	if not _mound or since < 0.0:
		return
	# It lies nearly flat, as everything of a blow does, and the shader counts on that.
	var size := Vector3(1, 1, Shots.DEPTH) * bulk / Actors.SIZE / Stage.UNIT
	var grown := 1.0 - exp(-14.0 * since)
	var shake := 0.08 * sin(since * 55.0)
	var form := Basis.from_scale(Vector3(1.0 - 0.5 * shake, grown + shake, 1) * size)
	_mound.put(Transform3D(form, spot), Look.CREW[id][0], Color(Look.CREW[id][1], 1))
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * EYES.x + way.x * LEANS, EYES.y * (grown + shake) - way.y * LEANS, 0) * size
		var turned := Basis(Vector3.BACK, -way.angle()).scaled(size * grown)
		_eyes.put(Transform3D(turned, spot + eye + Vector3(0, 0, NEAR)), Look.PAPER, Color(Look.PAPER, 1))


# Once a tick, when everybody is where they belong. Whoever hasn't been put anywhere is gone.
func finish() -> void:
	if _mound:
		_mound.finish()
		_eyes.finish()
