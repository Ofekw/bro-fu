extends Node3D
## The rock that has been shot loose. Each piece is a model of its own, cut and painted like the rock
## it was part of a moment ago. It shakes, cracks, drops, and takes its holes along. An island that has
## only been cracked is still part of the map, so all there is of it here is its cracks.

const Arena = preload("res://game/arena.gd")
const Boulder = preload("res://game/boulder.gd")
const Cracks = preload("res://game/cracks.gd")
const Ground = preload("res://game/ground.gd")
const Look = preload("res://game/view/look.gd")
const Terrain = preload("res://game/view/terrain.gd")

# How much of the shaking is left for players who want the picture still.
const CALM := 0.3
# Cracks are painted in layers, just in front of the rock: a dark rim this much wider than the crack, the
# colour of whoever shot it loose, and the heat inside, as a share of the width when it comes loose and just
# before it lets go. Then it's all heat until the piece has come this far.
const FRONT := 0.05
const LAYER := 0.02
const RIM := 2.0
const HEAT := Vector2(0.0, 0.5)
const FLASH := 5.0
# In an island they're dark and only this wide, as a share, with a lit edge a little to the side the light
# doesn't come from, in pixels. They open up white-hot, cool to the colour of that edge and then go dark, all
# in this many seconds.
const THIN := 0.6
const EDGE := Vector2(-1.6, 1.6)
const COOL := 0.35

var _models: Dictionary[Boulder, Model] = {}
var _faults: Dictionary[Ground.Island, Fault] = {}


# One piece, with a copy for every time the map repeats on screen.
class Model:
	var mesh := ArrayMesh.new()
	var cracks := ArrayMesh.new()
	var paint: ShaderMaterial
	var copies: Array[MeshInstance3D] = []
	# How many cells it was made from, and which way was down.
	var cells := 0
	var down := 0.0


# The cracks in one island, with copies like that.
class Fault:
	var mesh := ArrayMesh.new()
	var copies: Array[MeshInstance3D] = []
	# How many cells the island had when they were laid, and how hot they were.
	var cells := 0
	var heat := 0.0


# Flat strips along cracks, to make one mesh of.
class Strips:
	var _points := PackedVector3Array()
	var _ways := PackedVector3Array()
	var _colors := PackedColorArray()
	var _order := PackedInt32Array()

	# One crack in one colour. Halves has half of how wide it is at each point, and share is how much of
	# that to paint. It breaks off where the rock has gone.
	func lay(line: Cracks.Line, rock: Ground, halves: PackedFloat32Array, share: float, color: Color, layer: int, aside := Vector2.ZERO) -> void:
		var joined := false
		for i: int in line.points.size():
			var there := rock.cells[line.cells[i]] != Ground.AIR
			if joined and there:
				var last := _points.size()
				_order.append_array([last - 2, last - 1, last + 1, last - 2, last + 1, last])
			joined = there and halves[i] > 0
			for side: float in [-share, share]:
				var at := (line.points[i] + aside + line.sides[i] * halves[i] * side) / Terrain.UNIT
				_points.append(Vector3(at.x, -at.y, FRONT + layer * LAYER))
				_ways.append(Vector3.BACK)
				# Nothing of it takes any light.
				_colors.append(Color(color, 0))

	# One that hasn't been lit up, a layer lower than those that have.
	func score(line: Cracks.Line, rock: Ground, halves: PackedFloat32Array, heat: float) -> void:
		var lit := Look.LILAC if Look.hour.neon else Look.CREAM
		var color := Look.INK.lerp(lit, heat * 2) if heat < 0.5 else lit.lerp(Look.HOT, heat * 2 - 1)
		lay(line, rock, halves, THIN, lit, -1, EDGE)
		lay(line, rock, halves, THIN, color, 0)

	func finish(mesh: ArrayMesh) -> void:
		mesh.clear_surfaces()
		if _order.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _ways
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_INDEX] = _order
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func clear() -> void:
	for model: Model in _models.values():
		_remove(model.copies)
	for fault: Fault in _faults.values():
		_remove(fault.copies)
	_models.clear()
	_faults.clear()


## What the pieces are painted with.
func paints() -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = []
	for model: Model in _models.values():
		all.append(model.paint)
	return all


## Once a tick, after the rock they come out of. "seen" is the part of the map on screen, in pixels.
func tick(arena: Arena, rock: Terrain, seen: Rect2, still: bool) -> void:
	seen = seen.grow(Terrain.PEEK)
	for piece: Boulder in _models.keys():
		if piece not in arena.boulders:
			_remove(_models[piece].copies)
			_models.erase(piece)
	for island: Ground.Island in _faults.keys():
		if arena.turn or not island.cracked or island not in arena.ground.islands:
			_remove(_faults[island].copies)
			_faults.erase(island)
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
		_crack(model.cracks, piece)
		var sway := piece.shiver() * (CALM if still else 1.0)
		# The shader finds its place in the map by how far it has moved sideways, and shaking doesn't count.
		model.paint.set_shader_parameter(&"hub", Vector3(sway / Terrain.UNIT, 0, 0))
		_repeat(model.copies, _build.bind(model), piece.box(), Vector2(sway, piece.fallen), arena, seen)
	if arena.turn:
		return
	for island: Ground.Island in arena.ground.islands:
		if island.cracked:
			if island not in _faults:
				_faults[island] = Fault.new()
			var fault := _faults[island]
			var cracks: Cracks = Cracks.of(arena.ground, island)
			if fault.heat > 0 or fault.cells != island.cells.size():
				_score(fault, cracks, island, arena.ground)
			_repeat(fault.copies, _instance.bind(fault.mesh, Look.paint()), cracks.box, Vector2.ZERO, arena, seen)


# The cracks in a piece that has come loose. If there were any before, those light up.
func _crack(mesh: ArrayMesh, piece: Boulder) -> void:
	var strips := Strips.new()
	var tint: Color = Look.CREW[piece.digger][0] if piece.digger >= 0 else Look.PAPER
	var heat := lerpf(HEAT.x, HEAT.y, (1.0 - maxf(0.0, piece.wait) / piece.warning) ** 2)
	if piece.falling and absf(piece.fallen) < FLASH:
		heat = 1.0
	for line: Cracks.Line in piece.cracks.lines:
		if piece.old:
			strips.score(line, piece.rock, line.girth, 0.0)
		var halves := PackedFloat32Array()
		var rims := PackedFloat32Array()
		for i: int in line.points.size():
			halves.append(piece.gap(line, i))
			rims.append(halves[i] + RIM if halves[i] else 0.0)
		strips.lay(line, piece.rock, rims, 1.0, Look.INK, 0)
		strips.lay(line, piece.rock, halves, 1.0, tint, 1)
		strips.lay(line, piece.rock, halves, heat, Look.HOT, 2)
	strips.finish(mesh)


# The cracks in an island that's still up. Once they've cooled they stay as they are.
func _score(fault: Fault, cracks: Cracks, island: Ground.Island, rock: Ground) -> void:
	fault.heat = clampf(1.0 - island.since / COOL, 0.0, 1.0)
	fault.cells = island.cells.size()
	var strips := Strips.new()
	for line: Cracks.Line in cracks.lines:
		var halves := PackedFloat32Array()
		for i: int in line.points.size():
			halves.append(line.open(i, island.since * Cracks.SPEED if fault.heat > 0 else INF))
		strips.score(line, rock, halves, fault.heat)
	strips.finish(fault.mesh)


# Show something on every lap of the map that brings it into view, both ways round. Box is where it is by
# now, moved is how far that is from where it was made, and build gives another copy.
func _repeat(copies: Array[MeshInstance3D], build: Callable, box: Rect2, moved: Vector2, arena: Arena, seen: Rect2) -> void:
	var lap := Vector2(arena.width, arena.height)
	box = box.grow(Terrain.LEAN)
	var first := ((seen.position - box.end) / lap).ceil()
	var last := ((seen.end - box.position) / lap).floor()
	var shown := 0
	for j: int in range(int(first.y), int(last.y) + 1):
		for i: int in range(int(first.x), int(last.x) + 1):
			if shown == copies.size():
				copies.append(build.call())
				add_child(copies[shown])
			copies[shown].visible = true
			copies[shown].position = Vector3(i * lap.x + moved.x, -moved.y - j * lap.y, 0) / Terrain.UNIT
			shown += 1
	for i: int in range(shown, copies.size()):
		copies[i].visible = false


func _build(model: Model) -> MeshInstance3D:
	var copy := _instance(model.mesh, model.paint)
	copy.add_child(_instance(model.cracks, Look.paint()))
	return copy


func _instance(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var copy := MeshInstance3D.new()
	copy.mesh = mesh
	copy.material_override = paint
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return copy


func _remove(copies: Array[MeshInstance3D]) -> void:
	for copy: MeshInstance3D in copies:
		copy.queue_free()
