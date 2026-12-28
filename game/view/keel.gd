extends Node3D
## The rough undersides of the canyon. It ends right at the edges of the view, so nobody gets to see them until it turns onto its
## head. Then mesas hang from its foot, heads down, and from the foot that comes in from above as well.

const Ground = preload("res://game/ground.gd")
const Look = preload("res://game/view/look.gd")
const Shape = preload("res://game/view/shape.gd")

const UNIT := 32.0
# The sizes below are in pixels, for a map with this many rows, and go with the map.
const ROWS := 80.0
# How far all this reaches into the foot, so that no gap shows between them.
const INSIDE := 4.0
# There's a row of mesas in front, and a darker one behind it that closes the gaps.
# "room" is how much of the edge each mesa has, "long" how far it hangs down and "broad" how much of its room it takes to either side.
# "least" is how much rock there is in between, and "stray" how uneven all of it is.
# "flat" is how long its flat stretches are, and "step" how long the steps between them.
# "back" is how far behind the fight the front of it is, in units.
# "layers" are where each layer starts, and how far it leans back for every pixel from there. Look has their "inks".
const MADE: Array[Dictionary] = [
	{
		"room": 190.0, "long": Vector2(70, 130), "broad": Vector2(0.42, 0.7), "least": 30.0, "stray": 7.0,
		"flat": Vector2(30, 78), "step": Vector2(6, 20), "back": Vector2(0.6, 0.85), "inks": &"keel",
		"layers": [Vector2(0, 0.004), Vector2(15, 0.012), Vector2(40, -0.02), Vector2(47, 0.012), Vector2(82, 0.0), Vector2(90, 0.012)],
	},
	{
		"room": 240.0, "long": Vector2(110, 175), "broad": Vector2(0.4, 0.62), "least": 84.0, "stray": 10.0,
		"flat": Vector2(40, 90), "step": Vector2(8, 24), "back": Vector2(1.8, 2.1), "inks": &"keel_behind",
		"layers": [Vector2(0, 0.004), Vector2(30, 0.012), Vector2(66, -0.02), Vector2(74, 0.012), Vector2(120, 0.012)],
	},
]
# How much further out the longest ones stand.
const STANDS := 0.2
# How many pieces of wall it makes in a tick, so that nobody feels it.
const PACE := 9


## A flat piece of wall, from one corner of the outline to the next. "way" is 1 if it hangs down from its edge and -1 if it stands
## on it.
class Wall:
	var made: Dictionary
	var a: Vector3
	var b: Vector3
	var edge: float
	var way: int


var _ground: Ground
var _wide := 1.0
var _owed: Array[Wall] = []
var _shape: Shape
var _random := RandomNumberGenerator.new()
# The map in the middle of the view and one to either side.
var _copies: Array[MeshInstance3D] = []


func _init() -> void:
	visible = false
	for i: int in 3:
		var copy := MeshInstance3D.new()
		copy.material_override = Look.paint()
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(copy)
		_copies.append(copy)


## Forget them, because the light has changed.
func clear() -> void:
	_ground = null


## Hang them under this ground, with the middle of the view here, in pixels. Call it for a while before anyone can see them,
## because it makes only a few pieces at a time, or all "at once".
func hang(ground: Ground, middle: float, at_once := false) -> void:
	if ground != _ground:
		_ground = ground
		_wide = ground.columns * Ground.CELL
		_shape = Shape.new()
		_plan()
		for copy: MeshInstance3D in _copies:
			copy.mesh = null
	if _owed:
		for i: int in _owed.size() if at_once else mini(PACE, _owed.size()):
			_make(_owed.pop_back())
		if not _owed:
			var mesh := _shape.mesh()
			for copy: MeshInstance3D in _copies:
				copy.mesh = mesh
	for i: int in 3:
		_copies[i].position.x = (floorf(middle / _wide) + i - 1.0) * _wide / UNIT


# Every stretch of base rock gets some below it and above it. One may go on past the seam.
func _plan() -> void:
	var last := _ground.rows - 1
	var based: Array[bool] = []
	for column: int in _ground.columns:
		based.append(_ground.value(column, last) == Ground.BEDROCK)
	_owed.clear()
	_random.seed = hash(based)
	for made: Dictionary in MADE:
		for column: int in based.size():
			if not based[column] or based[column - 1] and not (column == 0 and not based.has(false)):
				continue
			var count := 1
			while count < based.size() and based[(column + count) % based.size()]:
				count += 1
			for way: int in [1, -1]:
				var from := _ground.corner(column, last + 1 if way > 0 else -1)
				var spots := _outline(made, from.x, from.x + count * Ground.CELL)
				for i: int in spots.size() - 1:
					var wall := Wall.new()
					wall.made = made
					wall.a = spots[i]
					wall.b = spots[i + 1]
					wall.edge = from.y - INSIDE * way
					wall.way = way
					_owed.append(wall)


# The corners along the end of the rock: how far along each one is, how far down, and how far back its front is.
func _outline(made: Dictionary, from: float, to: float) -> PackedVector3Array:
	var size := _ground.rows / ROWS
	var count := maxi(roundi((to - from) / size / made.room), 1)
	var room := (to - from) / count
	# Where each mesa hangs, how long it is and how broad.
	var mesas: Array[Vector3] = []
	for i: int in count:
		mesas.append(Vector3(from + (i + _random.randf_range(0.25, 0.75)) * room, _some(made.long), _some(made.broad) * room))
	var spots := PackedVector3Array([Vector3(from + 2.0, 8.0, 2.2)])
	var x := from + _random.randf_range(5.0, 12.0)
	while x < to - 12.0:
		var flat := minf(_some(made.flat) * size, to - 8.0 - x)
		var middle := x + flat * 0.5
		var down := 0.0
		for mesa: Vector3 in mesas:
			down = maxf(down, mesa.y * (1.0 - pow(minf(absf(middle - mesa.x) / mesa.z, 1.0), 1.6)))
		# There's less of it towards either end.
		down *= lerpf(0.45, 1.0, smoothstep(0.0, 60.0 * size, minf(middle - from, to - middle)))
		down = maxf(down, made.least) + _random.randf_range(-made.stray, made.stray)
		var back := _some(made.back) - STANDS * minf(down / made.long.y, 1.0)
		var slant := _random.randf_range(-4.0, 4.0)
		spots.append(Vector3(x, down - slant - _random.randf_range(0.0, 5.0), back + _random.randf_range(0.04, 0.16)))
		if flat > 34.0 * size:
			spots.append(Vector3(x + flat * _random.randf_range(0.3, 0.7), down, back - _random.randf_range(0.0, 0.12)))
		spots.append(Vector3(x + flat, down + slant - _random.randf_range(0.0, 5.0), back + _random.randf_range(0.04, 0.16)))
		x += flat + _some(made.step) * size
	spots.append(Vector3(to - 2.0, 8.0, 2.2))
	return spots


func _some(span: Vector2) -> float:
	return _random.randf_range(span.x, span.y)


# The layers run straight across and are cut off wherever the rock ends.
func _make(wall: Wall) -> void:
	var size := _ground.rows / ROWS
	var whole := PackedVector3Array([Vector3(wall.a.x, 0, wall.a.z), Vector3(wall.b.x, 0, wall.b.z), wall.b, wall.a])
	var behind := 0.0
	var layers: Array = wall.made.layers
	for n: int in layers.size():
		var from: float = layers[n].x
		var to: float = layers[n + 1].x if n + 1 < layers.size() else INF
		var piece := Geometry3D.clip_polygon(whole, Plane(Vector3.DOWN, -from))
		if to < INF:
			piece = Geometry3D.clip_polygon(piece, Plane(Vector3.UP, to))
		for k: int in piece.size():
			var at := piece[k]
			var y := wall.edge + wall.way * at.y * size
			piece[k] = Vector3(at.x / UNIT, -y / UNIT, -at.z - behind - (at.y - from) * layers[n].y)
		var ink: Color = Look.hour[wall.made.inks][n] * _random.randf_range(0.95, 1.05)
		ink.a = 1.0
		for k: int in range(1, piece.size() - 1):
			_shape.tri(piece[0], piece[k if wall.way > 0 else k + 1], piece[k + 1 if wall.way > 0 else k], ink)
		if to < INF:
			behind += (to - from) * layers[n].y
