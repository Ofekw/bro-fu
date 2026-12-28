extends Node3D
## A block of banded rock with a sign on its front, one for each thing a page offers. It rises out
## of the ledge, its sign lights up while the thing is on, and the chosen one comes all the way up
## for a fighter to stand on. Without a sign it is a stone to stand on.
##
## Its origin is the middle of its foot, and a unit covers 32 pixels.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Shape = preload("res://game/view/shape.gd")
const Stage = preload("res://game/view/stage.gd")

# The layers from the top down, as shares of the height.
const BANDS := [[0.16, Look.MAGENTA], [0.13, Look.ORANGE], [0.2, Look.BUTTER], [0.1, Look.TEAL],
	[0.18, Look.MAGENTA], [0.14, Look.ORANGE], [0.2, Look.BUTTER]]
# Shares of the width: what the top corners lose, how far the sign reaches from its middle and how
# tall its icon is. A wide stone loses no more than this many hundredths of its height.
const CORNER := 0.18
const CHIPPED := 30.0
const PLATE := 0.4
const ICON := 0.52
# How far the sign stands out. Loose facets of the rock reach almost as far.
const PROUD := 0.3
const FOOT := -0.1
# How long it takes to rise, and how much bigger the chosen one is.
const RISE := 0.3
const GROWN := 1.08
# Where the middle of the sign is, as a share of the height.
const SIGN := 0.6

var on := false
var chosen := false
var up := false
# How far it sinks while it is off, and how deep its foot is.
var drop := 0.0
var foot := FOOT
# How far out of the ledge it is, from 0 to 1.
var risen := 0.0
# How far the chosen one has come up. It overshoots a little and settles.
var lift := 0.0
var _canyon: Canyon
var _wide := 1.0
var _tall := 1.0
var _sunk := 0.0
var _pace := 0.0
var _warm := 0.0
var _sign := ShaderMaterial.new()
var _shine := ShaderMaterial.new()
var _lit := Node3D.new()


# "sunk" is how much of it stays in the ledge until it is chosen. The canyon has to be ready.
func build(canyon: Canyon, icon: String, size: Vector2, sunk: float, key: int) -> void:
	_canyon = canyon
	_wide = size.x
	_tall = size.y
	_sunk = sunk
	visible = false
	var w := _wide / _tall * 100.0
	var cut := minf(w * CORNER, CHIPPED)
	var outline := Letters.piece(PackedVector2Array([Vector2(0, cut), Vector2(cut, 0), Vector2(w - cut, 0),
		Vector2(w, cut), Vector2(w, 100), Vector2(0, 100)]))
	var layers := BANDS.map(func(band: Array) -> Array: return [band[0] * _tall, band[1]])
	canyon.add(hew(outline, size, layers, key), Vector3.ZERO, canyon.rock, self)
	var corner := Vector3(-_wide * 0.5, 0, 0)
	_shine.shader = canyon.shine
	add_child(_lit)
	canyon.add(Canyon.edge(outline, _tall / 100.0, 2.2, Look.HOT), corner + Vector3(0, 0, 0.02), canyon.rock, _lit)
	canyon.add(Canyon.halo(outline, _tall / 100.0, 16, Look.GLOW), corner + Vector3(0, 0, -0.3), _shine, _lit)
	if not icon:
		return
	_sign.shader = canyon.rock.shader
	_sign.set_shader_parameter(&"hot", Look.HOT.lerp(Look.GLOW, 0.08))
	_sign.set_shader_parameter(&"glow", Look.PLUM.lerp(Look.GLOW, 0.5))
	canyon.add(_slab(icon), Vector3(0, _tall * SIGN, 0), _sign, self)
	canyon.add(Canyon.flare(_tall, Color(Look.GLOW, 0.5), 1.8), Vector3(0, _tall * SIGN, -2), _shine, _lit)


# Cuts a block of banded rock with this outline, which is in hundredths of its height. It stands on
# the middle of its foot, and its layers are in units from the top down.
static func hew(outline: Letters.Piece, size: Vector2, layers: Array, key: int, bleached := true) -> ArrayMesh:
	var block := Letters.Glyph.new()
	block.pieces.append(outline)
	var rock := Carve.new(key)
	rock.layers = layers
	rock.top = size.y
	rock.sway = 0.08
	rock.bleached = bleached
	rock.letter(block, Vector3(-size.x * 0.5, 0, 0), size.y, 3.0, 3.4, 5.0)
	return rock.mesh()


# Pushes it down, or up with a number above 0. It springs back.
func knock(pace: float) -> void:
	_pace = pace


# Where a fighter stands on it.
func top() -> Vector3:
	return Vector3(position.x, position.y + _tall * scale.y, -0.6)


# The upper right corner of its sign on the screen.
func corner() -> Vector2:
	var reach := _wide * PLATE * 0.9
	var spot := Vector2(position.x, position.y) + Vector2(reach, _tall * SIGN + reach) * scale.x
	return Canyon.ORIGIN + Vector2(spot.x, -spot.y) * Stage.UNIT


func tick(dt: float, still: bool) -> void:
	var goal := 1.0 if chosen else 0.0
	var before := risen
	var warm := 1.0 if on else 0.0
	if still:
		risen = 1.0 if up else 0.0
		lift = goal
		_pace = 0.0
		_warm = warm
	else:
		var switched := drop > 0.0 and _warm != warm and (_warm == 0.0 or _warm == 1.0)
		risen = move_toward(risen, 1.0 if up else 0.0, dt / RISE)
		_pace += ((goal - lift) * 260.0 - _pace * 22.0) * dt
		lift += _pace * dt
		_warm = move_toward(_warm, warm, dt * 6.0)
		if (risen != before and (before == 0.0 or before == 1.0)) or (switched and risen == 1.0):
			_canyon.crumble(Vector3(position.x, 0, 0.3), _wide * 0.5, 4)
	visible = risen > 0.0
	scale = Vector3.ONE * lerpf(1.0, GROWN, lift)
	position.y = foot - _sunk * (1.0 - lift) - drop * (1.0 - _warm) - (_tall + 0.6) * ease(1.0 - risen, 2.0)
	_lit.visible = lift > 0.4
	_shine.set_shader_parameter(&"power", clampf(lift, 0.0, 1.0))
	_sign.set_shader_parameter(&"power", _warm)


# The sign. The shader lights the plate in one colour and the icon in another, by the corners' UV.
func _slab(icon: String) -> ArrayMesh:
	var made := Shape.new()
	var r := _wide * PLATE
	var box := Rect2(-r, -r, r * 2, r * 2)
	var front := Pen.chip(box, r * 0.5)
	var back := Pen.chip(box.grow(0.1), r * 0.5 + 0.03)
	for i: int in front.size():
		var j := (i + 1) % front.size()
		made.tri(Vector3(0, 0, PROUD), _at(front[i], PROUD), _at(front[j], PROUD), Look.INK.lerp(Look.VIOLET, 0.12), Vector2(1, 1))
		var way := (front[i] + front[j]).normalized()
		made.quad(_at(front[i], PROUD), _at(back[i], 0), _at(back[j], 0), _at(front[j], PROUD), Look.INK.lerp(Look.VIOLET, 0.5 - way.y * 0.5))
	var glyph := Letters.glyph(icon)
	var unit := _wide * ICON / 100.0
	var middle := Vector2(glyph.width * 0.5, 50)
	for piece: Letters.Piece in glyph.pieces:
		var spots := PackedVector2Array()
		for ring: PackedVector2Array in piece.rings:
			spots.append_array(ring)
		for i: int in range(0, piece.faces.size(), 3):
			var a := spots[piece.faces[i]]
			var b := spots[piece.faces[i + 1]]
			var c := spots[piece.faces[i + 2]]
			# The shader leaves out faces that look away.
			var turned := (b - a).cross(c - a) < 0.0
			made.tri(_at((a - middle) * unit, PROUD + 0.06), _at(((c if turned else b) - middle) * unit, PROUD + 0.06),
				_at(((b if turned else c) - middle) * unit, PROUD + 0.06), Look.VIOLET.lerp(Look.LILAC, 0.5), Vector2(1, 0))
	return made.mesh()


static func _at(spot: Vector2, z: float) -> Vector3:
	return Vector3(spot.x, -spot.y, z)
