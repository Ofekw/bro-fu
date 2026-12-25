extends Node3D
## The rock that has been shot loose. Each piece is a model of its own, cut and painted like the rock
## it was part of a moment ago. It shakes, drops, and takes its holes along.

const Arena = preload("res://game/arena.gd")
const Boulder = preload("res://game/boulder.gd")
const Terrain = preload("res://game/view/terrain.gd")

# How much of the shaking is left for players who want the picture still.
const CALM := 0.3

var _models: Dictionary[Boulder, Model] = {}


# One piece, with a copy for every time the map repeats on screen.
class Model:
	var mesh := ArrayMesh.new()
	var paint: ShaderMaterial
	var copies: Array[MeshInstance3D] = []
	# How many cells it was made from, and which way was down.
	var cells := 0
	var down := 0.0


func clear() -> void:
	for piece: Boulder in _models.keys():
		_drop(piece)


## What the pieces are painted with.
func paints() -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = []
	for model: Model in _models.values():
		all.append(model.paint)
	return all


## Once a tick, after the rock they come out of. "seen" is the part of the map on screen, in pixels.
func tick(arena: Arena, rock: Terrain, seen: Rect2, still: bool) -> void:
	for piece: Boulder in _models.keys():
		if piece not in arena.boulders:
			_drop(piece)
	for piece: Boulder in arena.boulders:
		if piece not in _models:
			_models[piece] = Model.new()
		var model := _models[piece]
		if model.cells != piece.cells.size() or model.down != arena.down:
			model.cells = piece.cells.size()
			model.down = arena.down
			model.paint = rock.model(piece, model.mesh)
			for copy: MeshInstance3D in model.copies:
				copy.material_override = model.paint
		_place(model, piece, arena, seen.grow(Terrain.PEEK), piece.shiver() * (CALM if still else 1.0))


# Show it on every lap of the map that brings it into view, both ways round.
func _place(model: Model, piece: Boulder, arena: Arena, seen: Rect2, sway: float) -> void:
	# The shader finds its place in the map by how far it has moved sideways, and shaking doesn't count.
	model.paint.set_shader_parameter(&"hub", Vector3(sway / Terrain.UNIT, 0, 0))
	var lap := Vector2(arena.width, arena.height)
	var box := piece.box().grow(Terrain.LEAN)
	var first := ((seen.position - box.end) / lap).ceil()
	var last := ((seen.end - box.position) / lap).floor()
	var shown := 0
	for j: int in range(int(first.y), int(last.y) + 1):
		for i: int in range(int(first.x), int(last.x) + 1):
			if shown == model.copies.size():
				var copy := MeshInstance3D.new()
				copy.mesh = model.mesh
				copy.material_override = model.paint
				copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(copy)
				model.copies.append(copy)
			model.copies[shown].visible = true
			model.copies[shown].position = Vector3(i * lap.x + sway, -piece.fallen - j * lap.y, 0) / Terrain.UNIT
			shown += 1
	for i: int in range(shown, model.copies.size()):
		model.copies[i].visible = false


func _drop(piece: Boulder) -> void:
	for copy: MeshInstance3D in _models[piece].copies:
		copy.queue_free()
	_models.erase(piece)
