extends Node3D
## The rock that has been shot loose. Each piece is a model of its own, cut and painted like the rock
## it was part of a moment ago. It shakes, cracks, drops, and takes its holes along. An island that has
## only been cracked is still part of the map, so all there is of it here is its cracks.

const Arena = preload("res://game/arena.gd")
const Boulder = preload("res://game/boulder.gd")
const Cracks = preload("res://game/cracks.gd")
const Ground = preload("res://game/ground.gd")
const Look = preload("res://game/view/look.gd")
const Outline = preload("res://game/view/outline.gd")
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
# All round the piece runs a line in the same colour, from this far inside its edge to this far outside, and a dark
# rim adds this much to either side.
const TRIM := Vector2(1.5, 2.5)
const DARK := 2.0
# In an island they're dark and only this wide, as a share. They open up white-hot, and cool down and go dark in
# this many seconds.
const THIN := 0.4
const COOL := 0.35
# Where a piece is going to land there's a strip along the floor, this far to either side of it, with a bright
# edge and a dark rim that add this much. It fills up from the middle, and it's full when the rock gets to where
# their heads would be. It keeps to where someone fits, and breaks where the floor jumps by more than STEP.
const STRIP := 5.0
const BRIM := 2.5
const SHADE := 5.0
const HEADROOM := 32.0
const STEP := 16.0
# All these lines swell by this much, about this often a second and faster and faster. At every beat an arrowhead
# leaves the piece for that strip, and it gets there at the next one. The last beat is when the piece lets go.
const SWELL := 0.35
const BEAT := 5.0
const RUSH := 0.4
# Half of how wide an arrowhead is, half of how thick, and there's one for about so much of the strip. They go in
# front of the ring round a lit bundle, which is where people look away from the rock.
const HEAD := Vector2(15.0, 3.0)
const EACH := 90.0
const OVER := 16
# Until it's full there are stripes in it, this wide, this far apart and leaning over by this much. They move out
# from the middle, this fast.
const STRIPE := Vector3(6.0, 14.0, 7.0)
const MARCH := 42.0

var _models: Dictionary[Boulder, Model] = {}
var _faults: Dictionary[Ground.Island, Fault] = {}


# One piece, with a copy for every time the map repeats on screen.
class Model:
	var mesh := ArrayMesh.new()
	var cracks := ArrayMesh.new()
	var paint: ShaderMaterial
	var copies: Array[MeshInstance3D] = []
	# The lines round it.
	var edges: Array[Outline.Edge] = []
	# How many cells it was made from, and which way was down.
	var cells := 0
	var down := 0.0
	# The strip on the floor, where it's going to land.
	var strip := ArrayMesh.new()
	var strips: Array[MeshInstance3D] = []


# The cracks in one island, with copies like that.
class Fault:
	var mesh := ArrayMesh.new()
	var copies: Array[MeshInstance3D] = []
	# How many cells the island had when they were laid, and how hot they were.
	var cells := 0
	var heat := 0.0


# Flat strips of colour, to make one mesh of.
class Strips:
	var _points := PackedVector3Array()
	var _ways := PackedVector3Array()
	var _colors := PackedColorArray()
	var _order := PackedInt32Array()

	# One crack in one colour. Halves has half of how wide it is at each point, and share is how much of
	# that to paint. It breaks off where the rock has gone.
	func lay(line: Cracks.Line, rock: Ground, halves: PackedFloat32Array, share: float, color: Color, layer: int) -> void:
		var joined := false
		for i: int in line.points.size():
			var there := rock.cells[line.cells[i]] != Ground.AIR
			if joined and there:
				var last := _points.size()
				_order.append_array([last - 2, last - 1, last + 1, last - 2, last + 1, last])
			joined = there and halves[i] > 0
			for side: float in [-share, share]:
				var at := (line.points[i] + line.sides[i] * halves[i] * side) / Terrain.UNIT
				_points.append(Vector3(at.x, -at.y, FRONT + layer * LAYER))
				_ways.append(Vector3.BACK)
				# Nothing of it takes any light.
				_colors.append(Color(color, 0))

	# One that hasn't been lit up, a layer lower than those that have.
	func score(line: Cracks.Line, rock: Ground, halves: PackedFloat32Array, heat: float) -> void:
		var lit := Look.LILAC if Look.hour.neon else Look.CREAM
		var color := Look.INK.lerp(lit, heat * 2) if heat < 0.5 else lit.lerp(Look.HOT, heat * 2 - 1)
		lay(line, rock, halves, THIN, color, 0)

	# A band along a line that runs to the right, pointed at both ends.
	func band(line: PackedVector2Array, half: float, past: float, color: Color, layer: int) -> void:
		for i: int in line.size():
			var end := i == 0 or i == line.size() - 1
			for side: float in [-half, half]:
				var at := line[i] + Vector2(0, side * (0.4 if end else 1.0))
				if end:
					at.x += past if i else -past
				_points.append(Vector3(at.x, -at.y, 0) / Terrain.UNIT + Vector3(0, 0, FRONT + layer * LAYER))
				_ways.append(Vector3.BACK)
				_colors.append(Color(color, 0))
			if i:
				var last := _points.size()
				_order.append_array([last - 4, last - 2, last - 1, last - 4, last - 1, last - 3])

	# A band along the edge of a piece, from this far inside it to this far outside.
	func trim(edge: Outline.Edge, inside: float, outside: float, color: Color, layer: int) -> void:
		for i: int in edge.points.size():
			for off: float in [outside, -inside]:
				var at := (edge.points[i] + edge.outward[i] * off) / Terrain.UNIT
				_points.append(Vector3(at.x, -at.y, FRONT + layer * LAYER))
				_ways.append(Vector3.BACK)
				_colors.append(Color(color, 0))
			if i:
				var last := _points.size()
				_order.append_array([last - 4, last - 2, last - 1, last - 4, last - 1, last - 3])

	# How high a line like that is here. Its points are the middles of columns, and one at each end.
	static func height(line: PackedVector2Array, x: float) -> float:
		var i := clampi(floori((x - line[1].x) / Ground.CELL) + 2, 1, line.size() - 1)
		return lerpf(line[i - 1].y, line[i].y, inverse_lerp(line[i - 1].x, line[i].x, x))

	# A slanted stripe across a line like that, no further to the left or right than this.
	func stripe(line: PackedVector2Array, from: float, to: float, low: float, high: float, half: float, color: Color) -> void:
		if to <= low or from >= high:
			return
		var lean := STRIPE.z * 0.5 * (1.0 if from + to > line[0].x + line[-1].x else -1.0)
		for spot: Vector2 in [Vector2(from + lean, -half), Vector2(to + lean, -half), Vector2(to - lean, half), Vector2(from - lean, half)]:
			var x := clampf(spot.x, low, high)
			_points.append(Vector3(x, -height(line, x) - spot.y, 0) / Terrain.UNIT + Vector3(0, 0, FRONT + 3 * LAYER))
			_ways.append(Vector3.BACK)
			_colors.append(Color(color, 0))
		var last := _points.size()
		_order.append_array([last - 4, last - 3, last - 2, last - 4, last - 2, last - 1])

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
		_remove(model.strips)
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
			_remove(_models[piece].strips)
			_models.erase(piece)
	for island: Ground.Island in _faults.keys():
		if arena.turn or not island.cracked or island not in arena.ground.islands:
			_remove(_faults[island].copies)
			_faults.erase(island)
	for piece: Boulder in arena.boulders:
		if piece not in _models:
			_models[piece] = Model.new()
		var model := _models[piece]
		_warn(model, piece, arena, seen, still)
		if model.cells != piece.cells.size() or model.down != arena.down:
			model.cells = piece.cells.size()
			model.down = arena.down
			model.paint = rock.model(piece, model.mesh, model.edges)
			for copy: MeshInstance3D in model.copies:
				copy.material_override = model.paint
		_crack(model, piece, still)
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


# Show where a piece is going to land, in the colour of whoever shot it loose.
func _warn(model: Model, piece: Boulder, arena: Arena, seen: Rect2, still: bool) -> void:
	var spots := arena.landing(piece)
	var age := piece.warning - maxf(0.0, piece.wait) + _time(maxf(0.0, piece.fallen * arena.down), arena)
	var beats := _beats(piece, age)
	var beat := _swell(beats, still)
	var strips := Strips.new()
	var area := Rect2()
	var left := piece.box().position.x
	var line := PackedVector2Array()
	var soles := PackedFloat32Array()
	var soonest := INF
	for i: int in spots.size() + 1:
		var spot := spots[i] if i < spots.size() else Vector2.INF
		var counts := spot.y >= HEADROOM and spot.y < INF and spot.y - piece.fallen * arena.down > 4
		var at := Vector2(left + (i + 0.5) * Ground.CELL, spot.x)
		if line and (not counts or absf(at.y - line[-1].y) > STEP):
			var head := _time(maxf(0.0, soonest - HEADROOM), arena)
			var box := _lay(strips, line, piece.digger, age / (piece.warning + head), beat, 0.0 if still else age * MARCH)
			area = area.merge(box) if area else box
			if piece.wait > 0 and not still:
				_send(strips, soles, line, fposmod(beats, 1.0), piece.digger, arena.down)
				area = area.merge(piece.box())
			line.clear()
			soles.clear()
			soonest = INF
		if counts:
			line.append(at)
			soles.append(at.y - spot.y * arena.down)
			soonest = minf(soonest, spot.y)
	strips.finish(model.strip)
	if area:
		_repeat(model.strips, _instance.bind(model.strip, Look.paint()), area, Vector2.ZERO, arena, seen)
	else:
		for copy: MeshInstance3D in model.strips:
			copy.visible = false


# The arrowheads on their way down to one stretch of that strip, side by side. They grow out of the underside, and a
# stretch narrower than one goes without.
func _send(strips: Strips, soles: PackedFloat32Array, floors: PackedVector2Array, way: float, digger: int, down: float) -> void:
	var tint: Color = Look.CREW[digger][0] if digger >= 0 else Look.PAPER
	var arm := Vector2(HEAD.x, HEAD.x * 0.8 * down) * minf(1.0, way * 4)
	var wide := floors.size() * Ground.CELL
	var all := maxi(1, roundi(wide / EACH)) if wide >= HEAD.x * 2 else 0
	for n: int in all:
		var i := floori((n + 0.5) * floors.size() / all)
		var tip := Vector2(floors[i].x, lerpf(soles[i] + arm.y, floors[i].y, way * way))
		var line := PackedVector2Array([tip - arm, tip, tip + Vector2(arm.x, -arm.y)])
		strips.band(line, HEAD.y + DARK, DARK, Look.INK, OVER)
		strips.band(line, HEAD.y, 0.0, tint, OVER + 1)


# How many beats there have been at this age. They get faster until the piece lets go, and then they keep that up.
func _beats(piece: Boulder, age: float) -> float:
	var ripe := age / piece.warning
	return maxf(1.0, roundf(piece.warning * BEAT)) * (lerpf(ripe, ripe * ripe, RUSH) if ripe < 1 else ripe + (ripe - 1) * RUSH)


# How wide the lines that swell are, as a share.
func _swell(beats: float, still: bool) -> float:
	return 1.0 if still else 1.0 + SWELL * cos(beats * TAU)


# How long rock takes to fall this far.
func _time(way: float, arena: Arena) -> float:
	var pull := 2100 * arena.gravity
	var top := Boulder.TOP_SPEED
	var gather := top * top / pull * 0.5
	return sqrt(2.0 * way / pull) if way < gather else top / pull + (way - gather) / top


# One stretch of that strip, over the middles of some columns. Ripe is how much of the time is over until the
# rock comes down on someone's head there. Returns the box round it.
func _lay(strips: Strips, middles: PackedVector2Array, digger: int, ripe: float, beat: float, gone: float) -> Rect2:
	var line := PackedVector2Array()
	for i: int in middles.size():
		var near := middles.slice(maxi(0, i - 1), i + 2)
		var high := 0.0
		for spot: Vector2 in near:
			high += spot.y / near.size()
		line.append(Vector2(middles[i].x, high))
	line.insert(0, line[0] - Vector2(Ground.CELL * 0.5, 0))
	line.append(line[-1] + Vector2(Ground.CELL * 0.5, 0))
	var tint: Color = Look.CREW[digger][0] if digger >= 0 else Look.PAPER
	strips.band(line, STRIP + SHADE, SHADE, Look.INK, 0)
	strips.band(line, STRIP + BRIM * beat, BRIM * beat, tint, 1)
	strips.band(line, STRIP, 0.0, Look.INK, 2)
	var middle := (line[0].x + line[-1].x) * 0.5
	var reach := (line[-1].x - middle) * minf(1.0, ripe)
	var full := PackedVector2Array()
	for spot: Vector2 in line:
		var x := clampf(spot.x, middle - reach, middle + reach)
		if not full or x > full[-1].x:
			full.append(Vector2(x, Strips.height(line, x)))
	strips.band(full, STRIP, 0.0, tint, 3)
	for n: int in ceili((line[-1].x - middle) / STRIPE.y) + 1:
		var out := fposmod(gone, STRIPE.y) + (n - 0.5) * STRIPE.y
		strips.stripe(line, middle + out, middle + out + STRIPE.x, middle + reach, line[-1].x, STRIP, tint)
		strips.stripe(line, middle - out - STRIPE.x, middle - out, line[0].x, middle - reach, STRIP, tint)
	var box := Rect2(line[0], Vector2.ZERO)
	for point: Vector2 in line:
		box = box.expand(point)
	return box.grow(STRIP + SHADE)


# The line round a piece that has come loose, and its cracks. If there were any before, those light up.
func _crack(model: Model, piece: Boulder, still: bool) -> void:
	var strips := Strips.new()
	var tint: Color = Look.CREW[piece.digger][0] if piece.digger >= 0 else Look.PAPER
	var trim := TRIM * _swell(_beats(piece, piece.warning - maxf(0.0, piece.wait)), still)
	for edge: Outline.Edge in model.edges:
		strips.trim(edge, trim.x + DARK, trim.y + DARK, Look.INK, 0)
		strips.trim(edge, trim.x, trim.y, tint, 1)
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
	strips.finish(model.cracks)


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
