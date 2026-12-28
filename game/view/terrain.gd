extends Node3D
## The rock people fight on, in 3D. Its big faces are two sheets that terrain.gdshader cuts to
## shape with a copy of the ground's cells, so a hole shows the moment it's dug. The edges and
## walls are meshes made from the traced outline, block by block, and a blast only remakes the
## blocks it hits.
##
## The fight happens at z = 0 and nothing here stands in front of it. Meshes keep to the map's own
## coordinates, so a whole map can hang under a pivot and turn.

const Arena = preload("res://game/arena.gd")
const Boulder = preload("res://game/boulder.gd")
const Ground = preload("res://game/ground.gd")
const Look = preload("res://game/view/look.gd")
const Outline = preload("res://game/view/outline.gd")

const UNIT := 32.0
# How many squares of ground a block is across, give or take.
const BLOCK := 18.0
# How many blocks are made each tick. It never varies, so a recording always looks the same.
const BUSY := 3
# Rows made past the top and bottom, where the eye sees a little way round the edge of the map.
const PAST := 3
# How far past the sides of the view the depths of the rock still show, in pixels.
const PEEK := 64.0
# How far meshes lean out past the ground they're made from, in pixels.
const LEAN := 16.0
# How far apart the corners of the facets are, in the front and in the backs of the caves.
const FACETS := Vector2(68, 68)
const CAVE_FACETS := Vector2(40, 110)
const SHIFTS: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
]

# How far behind the fight things lie. The edge of the rock starts right at it and slopes back to
# just behind the front sheet, which cuts it off. Walls end just behind the backs of the caves.
const FRONT := -0.36
const TUCK := -0.46
const LIP := -2.25
const CAVE := -2.45
const END := -2.6
const LEDGE_END := -1.8
# Where walls bend, as a share of the way back. Blasted ones change colour at each of these.
const BEND := 0.42
const RINGS: Array[float] = [0.15, 0.29, BEND, 0.69, 1.0]
# Whether a hot line runs along the near side of each of those at night, and along the far one.
const HOT: Array[Vector2] = [Vector2.ZERO, Vector2(1, 0), Vector2.ZERO, Vector2.ZERO, Vector2(0, 1)]
# The tone row of an edge that covers the layers completely. It needs no height, so UV.y says where its hot line is.
const PLAIN := 8
# Whatever is steeper than this isn't somewhere to stand.
const LEVEL := 0.55
# The stretch of the map that shows, in pixels, unless it's turning.
const EVERYWHERE := Vector2(-1000000, 1000000)
# The same for its rows, then the stretch in the middle that's left out.
const WHOLE := Vector4(-1000000, 1000000, 0, 0)
# What it takes from the colours of the lying canyon.
const LYING: Array[StringName] = [&"low", &"top", &"side", &"far", &"lip", &"bands", &"pits", &"sunny", &"shady", &"shade", &"lift", &"hills"]

static var _faces: Dictionary[Vector3, ArrayMesh] = {}

## The stretch of the map that shows, in pixels.
var ends := EVERYWHERE
## What all of its rock is painted with.
var paint := ShaderMaterial.new()
var _arena: Arena
var _ground: Ground
var _ledges: Array[Arena.Platform] = []
var _size := Vector2.ONE
var _down := 1.0
# What the outlines are traced from: the rock, and the rock with the backs of the caves.
var _rock := PackedByteArray()
var _deep := PackedByteArray()
# The same for the shader, four bytes to a cell with the last one spare, and the layers' colours by height.
var _texels := PackedByteArray()
var _shape: ImageTexture
var _layers: Image
var _sheets := MeshInstance3D.new()
# Copies of that a map to either side, for when the canyon falls over and its far edge comes into view.
var _wings: Array[MeshInstance3D] = []
# The end of the rock where it meets the other side of the map, while that turns.
var _cap := MeshInstance3D.new()
# The ledges first, then the blocks.
var _pieces: Array[Piece] = []


# Some of the edges and walls, with a copy for every time the map repeats on screen.
class Piece:
	var mesh := ArrayMesh.new()
	var copies: Array[MeshInstance3D] = []
	# How far it reaches across the map, in pixels, and the first and last repeats it's shown in.
	var from := INF
	var to := -INF
	var first := 0
	var last := -1
	var stale := true
	# The squares a block covers.
	var area := Rect2i()
	var middle := Vector2.ZERO


# Puts flat faces of one colour each together.
class Form:
	static var _order := PackedInt32Array()

	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var marks := PackedVector2Array()
	# What each point shrinks towards when it folds away, for whatever does.
	var hubs := PackedVector2Array()

	# Corners run clockwise seen from outside, each with its height in the layers. "kind" is what
	# terrain.gdshader takes in UV.x, before any glow.
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color, kind: int,
			high_a: float, high_b: float, high_c: float, high_d: float) -> void:
		points.append(a)
		points.append(b)
		points.append(c)
		points.append(d)
		var mark := float(kind)
		if kind >= 0:
			mark += clampf(color.a - 1.0, 0.0, 1.0) * 0.49
		marks.append(Vector2(mark, high_a))
		marks.append(Vector2(mark, high_b))
		marks.append(Vector2(mark, high_c))
		marks.append(Vector2(mark, high_d))
		for i: int in 4:
			normals.append(normal)
			colors.append(color)

	# Say what terrain.gdshader should take everything added since the last time for.
	func tell(hub: Vector2) -> void:
		while hubs.size() < points.size():
			hubs.append(hub)

	# A strip of wall, from its near side to its far one.
	func wall(near: Vector3, far: Vector3, next_far: Vector3, next_near: Vector3, color: Color, kind: int, high: float, next_high: float) -> void:
		quad(near, far, next_far, next_near, (next_near - far).cross(next_far - near).normalized(), color, kind, high, high, next_high, next_high)

	func finish(mesh: ArrayMesh) -> void:
		if points.is_empty():
			return
		var count := points.size() / 4 * 6
		while _order.size() < count:
			for i: int in [0, 1, 2, 0, 2, 3]:
				_order.append(_order.size() / 6 * 4 + i)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = marks
		if hubs:
			tell(Vector2.ZERO)
			arrays[Mesh.ARRAY_TEX_UV2] = hubs
		arrays[Mesh.ARRAY_INDEX] = _order.slice(0, count)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _init() -> void:
	paint.shader = preload("res://game/view/terrain.gdshader")
	for sheet: MeshInstance3D in [_sheets, _cap]:
		sheet.material_override = paint
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
	_cap.visible = false
	for i: int in 2:
		var wing := MeshInstance3D.new()
		wing.material_override = paint
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing.visible = false
		_sheets.add_child(wing)
		_wings.append(wing)


## Show one side of a map, or nothing at all. Call it again when the hour changes. The other side
## of a map has the same layers, so it can take them from "twin".
func show_side(arena: Arena, ground: Ground = null, platforms: Array[Arena.Platform] = [], twin: Variant = null) -> void:
	_arena = arena
	if not arena:
		return
	_size = Vector2(ground.columns, ground.rows) * Ground.CELL
	_down = arena.down
	_ledges = platforms.filter(func(panel: Arena.Platform) -> bool: return panel.kind == Arena.Kind.ROOF)
	if ground != _ground:
		_ground = ground
		_rock.resize(ground.cells.size())
		_deep.resize(ground.cells.size())
		_texels.resize(ground.cells.size() * 4)
		_lay_out()
	for piece: Piece in _pieces:
		piece.stale = true
	_texels.fill(0)
	_copy(Rect2i(0, 0, ground.columns, ground.rows))
	ground.changes.clear()
	_shape = ImageTexture.create_from_image(_picture())
	var strata: Texture2D
	if twin:
		_layers = twin._layers
		strata = twin.paint.get_shader_parameter(&"strata")
	else:
		var starts := PackedInt32Array()
		for row: int in arena.strata:
			starts.append(row * Ground.CELL)
		_layers = Look.strata(starts, arena.hard, int(_size.y), arena.map_seed)
		strata = ImageTexture.create_from_image(_layers)
	_sheets.mesh = _face(_size)
	for i: int in 2:
		_wings[i].mesh = _sheets.mesh
		_wings[i].position.x = (2 * i - 1) * _size.x / UNIT
	_cap.mesh = _end(_size)
	var values := {
		&"cells": _shape, &"strata": strata, &"origin": ground.origin, &"extent": _size,
		&"down": _down, &"crisp": 1.0 - Look.hour.neon, &"shade": Look.hour.shade, &"vein": Look.hour.bed_edge,
		&"grain": Look.hour.grain, &"hot": Look.hour.glare,
		&"shady": Look.hour.sides[0], &"sunny": Look.hour.sides[1],
		&"upright": Vector2(-ground.tipped, (_size.y + ground.tipped * _size.x) * 0.5),
		&"upended": float(ground.upended),
	}
	for key: StringName in values:
		paint.set_shader_parameter(key, values[key])
	var lying := Look.lying()
	for key: StringName in LYING:
		paint.set_shader_parameter("lying_" + key, lying[key])


## Whether this is the side it shows.
func holds(ground: Ground) -> bool:
	return _arena != null and _ground == ground


## Show only what lies between left and right, in pixels, for while the map turns. "corner" is the
## end that meets the other side, -1 for the left and 1 for the right. The front and all behind it
## stop this many units "short" of it, where the other side's front starts. Move the rock first.
func cut(left: float, right: float, corner := 0, short := 0.0) -> void:
	ends = Vector2(left, right)
	var limits := Vector4(left, right, left, right)
	if corner < 0:
		limits.z += short * UNIT
		_cap.position.x = left / UNIT + short + 0.03
	elif corner > 0:
		limits.w -= short * UNIT
		_cap.position.x = right / UNIT - short - 0.03
	_cap.visible = corner != 0
	paint.set_shader_parameter(&"ends", limits)
	paint.set_shader_parameter(&"bounds", WHOLE)
	paint.set_shader_parameter(&"fold", Vector3(0, 0, 1))
	paint.set_shader_parameter(&"hub", global_position)


## The same for while the canyon tips over, when no row past the top or bottom shows either. The
## square in the middle belongs to both sides: they share its rock, so one of them is "hollow" there,
## but its ledges are their own, and these are "grown" to this much of their size. If it's "footed",
## the foot of the map above shows as well.
func cut_loose(left: float, right: float, square: Vector2, hollow: bool, grown: float, footed := false) -> void:
	cut(left, right)
	var limits := _rows(footed)
	if hollow:
		limits.z = square.x
		limits.w = square.y
	paint.set_shader_parameter(&"bounds", limits)
	paint.set_shader_parameter(&"fold", Vector3(square.x, square.y, grown))


## Whether it stops right at its foot, and at that of the map above, instead of a few rows further on.
func trim(short: bool) -> void:
	paint.set_shader_parameter(&"bounds", _rows(true) if short else WHOLE)


# From where to where its rows go, in pixels.
func _rows(footed: bool) -> Vector4:
	return Vector4(_ground.origin.y - Ground.CELL * float(footed), _ground.origin.y + _size.y, 0, 0)


## How far this side and the block behind it come out into plain light, with the layers in broad bands.
func light_up(share: float) -> void:
	paint.set_shader_parameter(&"bare", share)


## How far it has turned into what it looks like when the canyon lies on its back.
func lay(share: float) -> void:
	paint.set_shader_parameter(&"lies", share)


## Whether the front goes on for another map to either side.
func spread(wide: bool) -> void:
	for wing: MeshInstance3D in _wings:
		wing.visible = wide


## Back to where it always is, with all of it showing.
func rest() -> void:
	transform = Transform3D.IDENTITY
	cut(EVERYWHERE.x, EVERYWHERE.y)
	light_up(0.0)
	lay(0.0)
	spread(false)


## Model a piece of this rock that has come loose, holes and all, and return what to paint it with.
## It's made and painted like the rest, with a copy of only its own cells to cut its front with, so
## nobody sees it change hands. The mesh keeps to where the piece was in the map, and so do the lines round
## the piece, which go into edges.
func model(piece: Boulder, mesh: ArrayMesh, edges: Array[Outline.Edge]) -> ShaderMaterial:
	var rock := piece.rock
	var area := rock.around(piece.cells).grow(1)
	var cells := PackedByteArray()
	var texels := PackedByteArray()
	texels.resize(rock.cells.size() * 4)
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			var i := posmod(row, rock.rows) * rock.columns + posmod(column, rock.columns)
			if rock.cells[i]:
				cells.append(Outline.INSIDE)
				texels[i * 4] = 255
				texels[i * 4 + 1] = rock.cells[i] * 85
			else:
				cells.append(Outline.DUG if rock.scars[i] or _ground.scars[i] else 0)
	var box := Rect2(_ground.corner(area.position.x, area.position.y), area.size * Ground.CELL)
	var form := Form.new()
	edges.assign(Outline.trace(cells, area.size.x, box.position, _blasts(box.get_center(), box.size, rock.holes)))
	for edge: Outline.Edge in edges:
		_carve(form, edge, END)
	_facets(form, _size, FACETS, false, box)
	mesh.clear_surfaces()
	form.finish(mesh)
	var skin: ShaderMaterial = paint.duplicate()
	skin.set_shader_parameter(&"cells", ImageTexture.create_from_image(
			Image.create_from_data(rock.columns, rock.rows, false, Image.FORMAT_RGBA8, texels)))
	return skin


## The colour of the layers at this point, for rubble to match.
func color_at(point: Vector2) -> Color:
	return Color(_layers.get_pixel(posmod(int(_layer(point)), _layers.get_width()), 0), 1.0)


## Keep up with the ground. "seen" is the part of the map on screen, in pixels. True if there was
## time to spare.
func tick(seen: Rect2, pace := BUSY) -> bool:
	if not _arena:
		return true
	if _ground.changes:
		for area: Rect2i in _ground.changes:
			_copy(area)
			area = _tidy(area)
			for piece: Piece in _pieces:
				piece.stale = piece.stale or _uses(piece, area)
		_ground.changes.clear()
		_shape.update(_picture())
	if _arena.down != _down:
		# What was a ceiling is now a floor.
		_down = _arena.down
		paint.set_shader_parameter(&"down", _down)
		for piece: Piece in _pieces:
			piece.stale = true
	var middle := seen.get_center()
	var idle := false
	for i: int in pace:
		idle = not _make_next(middle)
	_sheets.position.x = floorf(middle.x / _size.x) * _size.x / UNIT
	for piece: Piece in _pieces:
		_repeat(piece, seen.grow(PEEK))
	return idle


func _place(at: Vector2, z: float) -> Vector3:
	return Vector3(at.x / UNIT, -at.y / UNIT, z)


# How high in the layers a point of the map is, in pixels from the top. They sag a little.
static func _height(at: Vector2, width: float) -> float:
	var x := at.x / width
	return at.y - Arena.TOP - 3.0 + absf(fposmod(x * 3.0, 1.0) * 2.0 - 1.0) * 4.0 + absf(fposmod(x * 8.0 + 0.3, 1.0) * 2.0 - 1.0) * 2.0


# The same for this side, whose layers stand on end once the canyon has tipped over.
func _layer(at: Vector2) -> float:
	return _height(_ground.level(at), _size.x)


# Chance that's always the same at one place on the map, wherever it repeats, so neighbours agree.
func _roll(at: Vector2) -> int:
	return hash(Vector2i(posmod(roundi(at.x * 4.0), int(_size.x) * 4), roundi(at.y * 4.0)))


# From -1 to 1, by eight of the bits of a roll.
static func _stray(roll: int, bits: int) -> float:
	return (roll >> bits & 255) / 127.5 - 1.0


# Cut the ground into blocks. Each shares a row of cells with the next.
func _lay_out() -> void:
	for piece: Piece in _pieces:
		for copy: MeshInstance3D in piece.copies:
			copy.queue_free()
	_pieces = [Piece.new()]
	var tall := _ground.rows + PAST * 2 + 1
	var across := maxi(roundi(_ground.columns / BLOCK), 1)
	var down := maxi(roundi(tall / BLOCK), 1)
	for j: int in down:
		for i: int in across:
			var piece := Piece.new()
			var from := Vector2i(_ground.columns * i / across, tall * j / down - PAST)
			var to := Vector2i(_ground.columns * (i + 1) / across, tall * (j + 1) / down - PAST)
			piece.area = Rect2i(from, to - from)
			piece.middle = (_ground.corner(from.x, from.y) + _ground.corner(to.x + 1, to.y + 1)) * 0.5
			piece.from = _ground.corner(from.x, 0).x - LEAN
			piece.to = _ground.corner(to.x + 1, 0).x + LEAN
			_pieces.append(piece)


# Take over the cells in this area. Rock that has come loose is a model of its own.
func _copy(area: Rect2i) -> void:
	for row: int in range(area.position.y, area.end.y):
		for i: int in range(row * _ground.columns + area.position.x, row * _ground.columns + area.end.x):
			var loose := _ground.loose[i]
			var cell := 0 if loose else _ground.cells[i]
			if cell:
				_rock[i] = Outline.INSIDE
				_deep[i] = Outline.INSIDE
			else:
				_rock[i] = Outline.DUG if _ground.scars[i] else 0
				_deep[i] = Outline.INSIDE | Outline.HOLLOW if _ground.back[i] and not loose else _rock[i]
			_texels[i * 4] = 255 if cell else 0
			_texels[i * 4 + 1] = cell * 85
			_texels[i * 4 + 2] = 255 if _deep[i] & Outline.HOLLOW else 0


# A blast into a cave can leave scraps of its back hanging in the air. Drop whatever has too little
# around it to hang on to, and say how far that reached.
func _tidy(area: Rect2i) -> Rect2i:
	var wide := _ground.columns
	var near := area.grow(2).intersection(Rect2i(2, 2, wide - 4, _ground.rows - 4))
	for row: int in range(near.position.y, near.end.y):
		for column: int in range(near.position.x, near.end.x):
			var i := row * wide + column
			if not _deep[i] & Outline.HOLLOW:
				continue
			var held := 0
			for from: int in range(i - wide * 2 - 2, i + wide * 2, wide):
				for near_by: int in range(from, from + 5):
					held += _deep[near_by] & Outline.INSIDE
			if held < 10:
				_deep[i] = 0
				_texels[i * 4 + 2] = 0
				area = area.merge(Rect2i(column, row, 1, 1))
	return area


func _picture() -> Image:
	return Image.create_from_data(_ground.columns, _ground.rows, false, Image.FORMAT_RGBA8, _texels)


# Whether a block is made from any of these cells, wherever the map repeats.
func _uses(piece: Piece, cells: Rect2i) -> bool:
	var window := Rect2i(piece.area.position, piece.area.size + Vector2i.ONE)
	if piece.area.has_area():
		for shift: Vector2i in SHIFTS:
			if window.intersects(Rect2i(cells.position + shift * Vector2i(_ground.columns, _ground.rows), cells.size)):
				return true
	return false


# A block's cells with one more each way than it has squares, from one of the maps of them.
func _window(map: PackedByteArray, area: Rect2i) -> PackedByteArray:
	var cells := PackedByteArray()
	for row: int in range(area.position.y, area.end.y + 1):
		var start := posmod(row, _ground.rows) * _ground.columns
		cells.append_array(map.slice(start + area.position.x, start + mini(area.end.x + 1, _ground.columns)))
		if area.end.x == _ground.columns:
			cells.append(map[start])
	return cells


# Show a piece once for every repeat of the map that brings it into view.
func _repeat(piece: Piece, seen: Rect2) -> void:
	if piece.from > piece.to:
		return
	var first := ceili((seen.position.x - piece.to) / _size.x)
	var last := floori((seen.end.x - piece.from) / _size.x)
	if first == piece.first and last == piece.last:
		return
	piece.first = first
	piece.last = last
	for i: int in maxi(last - first + 1, piece.copies.size()):
		if i == piece.copies.size():
			var copy := MeshInstance3D.new()
			copy.mesh = piece.mesh
			copy.material_override = paint
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(copy)
			piece.copies.append(copy)
		piece.copies[i].visible = first + i <= last
		piece.copies[i].position.x = (first + i) * _size.x / UNIT


# Make the stale piece nearest the middle of the view. False if there is none.
func _make_next(middle: Vector2) -> bool:
	var next: Piece
	var nearest := INF
	for piece: Piece in _pieces:
		if not piece.stale:
			continue
		var away := piece.middle - middle
		away.x = wrapf(away.x, -_size.x * 0.5, _size.x * 0.5)
		var far := away.length_squared() if piece.area.has_area() else 0.0
		if far < nearest:
			nearest = far
			next = piece
	if not next:
		return false
	next.stale = false
	next.mesh.clear_surfaces()
	var form := Form.new()
	if next.area.has_area():
		_make_block(form, next)
	else:
		for panel: Arena.Platform in _ledges:
			_make_ledge(form, panel)
			form.tell(Vector2(panel.pos.x, -panel.pos.y) / UNIT)
			next.from = minf(next.from, panel.pos.x - panel.width * 0.5 - LEAN)
			next.to = maxf(next.to, panel.pos.x + panel.width * 0.5 + LEAN)
	form.finish(next.mesh)
	return true


func _make_block(form: Form, piece: Piece) -> void:
	var corner := _ground.corner(piece.area.position.x, piece.area.position.y)
	var wide := piece.area.size.x + 1
	var blasts := _blasts(piece.middle, Vector2(piece.area.size + Vector2i.ONE) * Ground.CELL, _ground.holes)
	var cells := _window(_rock, piece.area)
	if cells.has(Outline.INSIDE) and cells.count(Outline.INSIDE) < cells.size():
		for edge: Outline.Edge in Outline.trace(cells, wide, corner, blasts):
			_carve(form, edge, END)
	cells = _window(_deep, piece.area)
	if cells.has(Outline.INSIDE | Outline.HOLLOW):
		for edge: Outline.Edge in Outline.trace(cells, wide, corner, blasts):
			_trim_cave(form, edge)


# The blasts that reach a box, each once for every kind of rock it dug, so their edges come out round.
func _blasts(middle: Vector2, size: Vector2, holes: Array[Ground.Hole]) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var half := size * 0.5 + Vector2.ONE * Outline.SNAP
	for hole: Ground.Hole in holes:
		var off := _arena.delta(middle, hole.at)
		if absf(off.x) > half.x + hole.radius or absf(off.y) > half.y + hole.radius:
			continue
		for material: int in [Ground.DIRT, Ground.ROCK]:
			var at := middle + off
			found.append(Vector3(at.x, at.y, hole.radius * hole.shares[material]))
	return found


# The edge of the rock along one line and the wall behind it. Everything about a corner comes from
# that corner alone, so steps and blocks that share it always meet.
func _carve(form: Form, edge: Outline.Edge, end: float, ledge := false) -> void:
	var hour := Look.hour
	var front := PackedVector3Array()
	var tuck := PackedVector3Array()
	var bend := PackedVector3Array()
	var rear := PackedVector3Array()
	var high := PackedFloat32Array()
	var low := PackedFloat32Array()
	var rolls := PackedInt64Array()
	for i: int in edge.points.size():
		var at := edge.points[i]
		var out := edge.outward[i]
		var up := clampf(-out.y * _down, -1.0, 1.0)
		var roll := _roll(at)
		# The slope in from the edge is as wide as it takes to cover where the front sheet is cut.
		# Walls lean out into the air as they go back, or nobody straight in front would see them.
		var wide := 7.4 + 1.6 * maxf(up, 0.0)
		var lean := 12.5
		var stray := 0.0
		if not edge.bits[i] & Outline.DUG:
			wide = 8.8 + 2.6 * maxf(up, 0.0) + _stray(roll, 0) * 1.2
			lean = 5.0 + 4.0 * maxf(up, 0.0) + maxf(-up, 0.0) + _stray(roll, 8) * 2.0
			stray = _stray(roll, 16) * 2.0
		var inset := at - out * wide * 1.25
		front.append(_place(at, 0.0))
		tuck.append(_place(inset, TUCK))
		bend.append(_place(at + out * (lean * BEND + stray), end * BEND))
		rear.append(_place(at + out * lean, end))
		high.append(_layer(at))
		low.append(_layer(inset))
		rolls.append(roll)
	for i: int in edge.marks.size():
		var j := i + 1
		var way := edge.points[j] - edge.points[i]
		var out := way.orthogonal().normalized()
		var up := -out.y * _down
		var roll := rolls[i]
		var tone := roll & 7
		var dug := edge.marks[i] & Outline.DUG
		var bed: bool = not ledge and _ground.at(edge.points[i] + way * 0.5 - out * 5.0) == Ground.BEDROCK
		var rim := Color.TRANSPARENT
		if bed:
			form.tell(Vector2.ZERO)
			rim = hour.bed_edge if up > LEVEL else hour.bed[roll >> 3 & 3]
		elif dug:
			rim = hour.scar[1 if up > LEVEL else 0]
		elif up > LEVEL:
			rim = hour.crust
		elif out.x > 0.5:
			rim = hour.flank
		var slope := Vector3(out.x, -out.y, 0.7).normalized()
		if rim.a > 1.0:
			form.quad(tuck[i], front[i], front[j], tuck[j], slope, rim, PLAIN, 0.0, 1.0, 1.0, 0.0)
		else:
			form.quad(tuck[i], front[i], front[j], tuck[j], slope, rim, tone, low[i], high[i], high[j], low[j])
		if dug and not bed:
			var near := front[i]
			var next_near := front[j]
			for ring: int in RINGS.size():
				var far := _along(front[i], bend[i], rear[i], RINGS[ring])
				var next_far := _along(front[j], bend[j], rear[j], RINGS[ring])
				form.quad(near, far, next_far, next_near, (next_near - far).cross(next_far - near).normalized(), hour.rings[ring],
						PLAIN, HOT[ring].x, HOT[ring].y, HOT[ring].y, HOT[ring].x)
				near = far
				next_near = next_far
			continue
		var fore := Color.TRANSPARENT
		var aft: Color = hour.recede
		var flat := smoothstep(0.35, 0.7, up)
		if bed:
			fore = hour.bed_edge.lerp(hour.bed[3], 0.4) if up > LEVEL else hour.bed[roll >> 5 & 3]
			aft = hour.bed[3 if up > LEVEL else roll >> 7 & 3]
		elif flat > 0.0:
			fore = hour.top[0].lerp(hour.top[1], _stray(roll, 24) * 0.5 + 0.5)
			fore.a *= flat
			aft = hour.top[2]
			aft.a *= flat
		elif up < -0.5:
			fore = Color(hour.under, hour.under.a * 0.6)
			aft = hour.under
		form.wall(front[i], bend[i], bend[j], front[j], fore, tone, high[i], high[j])
		form.wall(bend[i], rear[i], rear[j], bend[j], aft, roll >> 11 & 7, high[i], high[j])
		if bed:
			# Its blue goes away while the block turns, and the bands run all the way down.
			form.tell(Vector2.ONE)


# A point this share of the way back along a wall.
func _along(front: Vector3, bend: Vector3, rear: Vector3, share: float) -> Vector3:
	return front.lerp(bend, share / BEND) if share <= BEND else bend.lerp(rear, (share - BEND) / (1.0 - BEND))


# Where the back of a cave ends and the sky starts.
func _trim_cave(form: Form, edge: Outline.Edge) -> void:
	var lip: Color = Look.hour.lip
	for i: int in edge.marks.size():
		if not edge.marks[i] & Outline.HOLLOW:
			continue
		var a := edge.points[i]
		var b := edge.points[i + 1]
		var out := (b - a).orthogonal().normalized()
		var tone := _roll(a) & 7
		# The sheet is cut along the cells, which the line only roughly follows.
		var near := _place(a + edge.outward[i] * 3.0, LIP)
		var next_near := _place(b + edge.outward[i + 1] * 3.0, LIP)
		form.quad(_place(a - edge.outward[i] * 8.0, CAVE - 0.1), near, next_near, _place(b - edge.outward[i + 1] * 8.0, CAVE - 0.1),
				Vector3(out.x, -out.y, 0.7).normalized(), lip, tone, 0.0, 0.0, 0.0, 0.0)
		form.wall(near, _place(a + edge.outward[i] * 7.0, LIP - 0.75), _place(b + edge.outward[i + 1] * 7.0, LIP - 0.75), next_near, lip, tone, 0.0, 0.0)


# A thin slab of the same rock, level on the side people stand on and ragged on the other.
func _make_ledge(form: Form, panel: Arena.Platform) -> void:
	var left := panel.pos.x - panel.width * 0.5
	var stops := maxi(2, roundi(panel.width / 44.0))
	var tops := PackedVector2Array()
	var keel := PackedVector2Array()
	for i: int in stops + 1:
		var share := float(i) / stops
		var roll := _roll(Vector2(left + i, panel.pos.y))
		var side := 0.0 if i == 0 or i == stops else 1.0
		tops.append(Vector2(left + panel.width * share + _stray(roll, 0) * 5.0 * side, 0.0))
		keel.append(Vector2(lerpf(left + 15.0, left + panel.width - 15.0, share) + _stray(roll, 8) * 7.0 * side, panel.depth - (_stray(roll, 16) + 1.0) * 2.0))
	var shoulder := 7.0
	var around := tops.duplicate()
	around.append(Vector2(left + panel.width, shoulder))
	for i: int in range(stops, -1, -1):
		around.append(keel[i])
	around.append(Vector2(left, shoulder))
	around.append(tops[0])
	var edge := Outline.Edge.new()
	edge.points = _stand(around, panel)
	if _down < 0:
		edge.points.reverse()
	edge.marks.resize(edge.points.size() - 1)
	edge.marks.fill(0)
	edge.bits.resize(edge.points.size())
	edge.bits.fill(0)
	Outline._aim(edge, [])
	_carve(form, edge, LEDGE_END, true)
	# The front, in two facets between one stop and the next, a little inside the line.
	var inner := edge.points.duplicate()
	for i: int in inner.size():
		inner[i] -= edge.outward[i] * 3.6
	if _down < 0:
		inner.reverse()
	var count := inner.size() - 1
	for i: int in stops:
		var a := i
		var b := i + 1
		var c := count - 2 - i
		var d := c + 1
		if i & 1:
			_facet(form, inner[a], inner[b], inner[c])
			_facet(form, inner[a], inner[c], inner[d])
		else:
			_facet(form, inner[a], inner[b], inner[d])
			_facet(form, inner[b], inner[c], inner[d])
	_facet(form, inner[0], inner[count - 2], inner[count - 1])
	_facet(form, inner[stops], inner[stops + 1], inner[stops + 2])


# From how far below the side people stand on to where that is on the map.
func _stand(points: PackedVector2Array, panel: Arena.Platform) -> PackedVector2Array:
	for i: int in points.size():
		points[i].y = panel.pos.y + (points[i].y if _down > 0 else panel.depth - points[i].y)
	return points


# One facet of the front of a ledge, tipped a little its own way.
func _facet(form: Form, a: Vector2, b: Vector2, c: Vector2) -> void:
	if (b - a).cross(c - a) < 0.0:
		var swapped := b
		b = c
		c = swapped
	var roll := _roll((a + b + c) / 3.0)
	var normal := Vector3(_stray(roll, 8) * 0.4, _stray(roll, 16) * 0.4, 1.0).normalized()
	var corner := _place(c, FRONT)
	var high := _layer(c)
	form.quad(_place(a, FRONT), _place(b, FRONT), corner, corner, normal, Color.TRANSPARENT, roll & 7, _layer(a), _layer(b), high, high)


# The front of the rock and the backs of its caves, wide enough for any view of a map this size.
# The shader gives them their shape, so each size and hour needs only one.
static func _face(size: Vector2) -> ArrayMesh:
	var key := Vector3(size.x, size.y, Look.hour.neon)
	if key not in _faces:
		var form := Form.new()
		_facets(form, size, FACETS, false)
		_facets(form, size, CAVE_FACETS, true)
		_faces[key] = ArrayMesh.new()
		form.finish(_faces[key])
	return _faces[key]


# The end of the rock, from its front to its back and facing both ways. Like the sheets, it gets its
# shape from the shader.
static func _end(size: Vector2) -> ArrayMesh:
	var key := Vector3(0, size.y, Look.hour.neon)
	if key not in _faces:
		var form := Form.new()
		var past := (PAST - 0.5) * Ground.CELL
		var down := roundi(size.y / 68.0)
		var rows := PackedFloat32Array([-past])
		for j: int in range(1, down):
			rows.append(size.y * j / down + _stray(hash(j), 0) * 9.0)
		rows.append(size.y + past)
		for j: int in down:
			var roll := hash(Vector2i(j, down))
			var color := Color(Look.hour.bed[roll & 3], 0.0)
			var kind := -31 - (roll >> 4 & 7)
			var top := Vector3(0, -(rows[j] + Arena.TOP) / UNIT, 0)
			var foot := Vector3(0, -(rows[j + 1] + Arena.TOP) / UNIT, 0)
			var back := Vector3(0, 0, END)
			var high := _height(Vector2(0, rows[j] + Arena.TOP), size.x)
			var low := _height(Vector2(0, rows[j + 1] + Arena.TOP), size.x)
			form.quad(top, top + back, foot + back, foot, Vector3.RIGHT, color, kind, high, high, low, low)
			form.quad(top + back, top, foot, foot + back, Vector3.LEFT, color, kind, high, high, low, low)
		_faces[key] = ArrayMesh.new()
		form.finish(_faces[key])
	return _faces[key]


# A sheet of facets across the map and past both sides of it, about this far from corner to corner.
# With a part of the map to cover, only the same facets there.
static func _facets(form: Form, size: Vector2, pitch: Vector2, cave: bool, part := Rect2()) -> void:
	var across := roundi(size.x / pitch.x)
	var down := roundi(size.y / pitch.y)
	pitch = size / Vector2(across, down)
	# The edges stop this far past the top and bottom too.
	var past := (PAST - 0.5) * Ground.CELL
	# The first and last of the lines the corners are on, give or take what they stray.
	var first := Vector2i(floori(across * -0.7), -1)
	var last := Vector2i(ceili(across * 1.7), down + 1)
	if part:
		part.position.y -= Arena.TOP
		first = Vector2i((part.position / pitch - Vector2(0.25, 0.25)).floor()).max(first)
		last = Vector2i((part.end / pitch + Vector2(0.25, 0.25)).ceil()).min(last)
	var wide := last.x - first.x + 1
	var points := PackedVector3Array()
	# Light sees far deeper dents than there are.
	var dents := PackedVector3Array()
	var high := PackedFloat32Array()
	for j: int in range(first.y, last.y + 1):
		for i: int in range(first.x, last.x + 1):
			var roll := hash(Vector3i(posmod(i, across), j, int(cave)))
			var at := (Vector2(i, j) + Vector2(_stray(roll, 0), _stray(roll, 8)) * 0.24) * pitch
			at.y = clampf(at.y, -past, size.y + past) + Arena.TOP
			var flat := Vector3(at.x / UNIT, -at.y / UNIT, 0)
			points.append(flat + Vector3(0, 0, (CAVE if cave else FRONT) + _stray(roll, 16) * 0.05))
			dents.append(flat + Vector3(0, 0, _stray(roll, 24) * (0.9 if cave else 0.55)))
			high.append(_height(at, size.x) + _stray(roll, 4) * 3.0)
	for j: int in range(first.y, last.y):
		for i: int in range(first.x, last.x):
			var a := (j - first.y) * wide + i - first.x
			var b := a + 1
			var c := b + wide
			var d := a + wide
			var roll := hash(Vector3i(posmod(i, across), j + 1, 2 + int(cave)))
			for three: Array in ([[a, b, c], [a, c, d]] if roll & 1 else [[a, b, d], [b, c, d]]):
				roll >>= 8
				var normal := (dents[three[2]] - dents[three[0]]).cross(dents[three[1]] - dents[three[0]]).normalized()
				var color: Color = Look.hour.cave[roll % Look.hour.cave.size()] if cave else Color(Look.hour.bed[roll & 3], 0.0)
				form.quad(points[three[0]], points[three[1]], points[three[2]], points[three[2]], normal, color,
						-20 if cave else -1 - (roll >> 4 & 7), high[three[0]], high[three[1]], high[three[2]], high[three[2]])
