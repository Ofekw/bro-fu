extends RefCounted

# What the swords of light come out of: a proper metal hilt for every bro. It lies along +X on the bone in the fist, which
# closes round the origin. The light leaves it at mouth(), along +X. For everybody it starts just as far from the fist and
# is just as long, because nobody's sword may be better than another's.

const Facet := preload("res://game/view/crew/facet.gd")
const SHADER := preload("res://game/view/crew/bro.gdshader")
const LIGHT := preload("res://game/view/crew/light.gdshader")

# Physique.GUN: the bone that every hilt rides.
const BONE := 44
const BONES := 64
# Where the light starts, and how long it is. Together with the hilt that's Sword.length at the size the stage draws.
const MOUTH := 0.150
const REACH := 0.72
# The middle of the whole sword, which is where the rules say that a loose one is.
const MIDDLE := 0.36
enum { LACQUER, JUNGLE, PATROL, ENGINE }

const SILVER := [Color("ffffff"), Color("b4bedc"), Color("5c66a0")]
const LACQUERED := [Color("5c5a78"), Color("221f33"), Color("100d1e")]
const OLIVE := [Color("9aa860"), Color("66753c"), Color("3c4a3a")]
const WRAP := [Color("55555a"), Color("2f2e3a"), Color("171522")]
const WORN := [Color("6e6c6a"), Color("413f48"), Color("22202d")]
const WHITE := [Color("ffffff"), Color("d6dcf0"), Color("8f9ad0")]
const NAVY := [Color("4a6ad8"), Color("2746a8"), Color("1a2a78")]
const GOLD := [Color("ffe07a"), Color("e8a83a"), Color("a8642e")]
const CHROME := [Color("ffffff"), Color("a8b4d4"), Color("56609c")]
const BRASS := [Color("ffe08a"), Color("d99a36"), Color("8a5230")]
const STEEL := [Color("5a6088"), Color("343a62"), Color("1c1f42")]

static var _made := {}


static func mesh(kind: int) -> ArrayMesh:
	if not _made.has(kind):
		var kit := Facet.new(21 + kind)
		kit.whole = true
		kit.pieces.resize(BONES)
		match kind:
			LACQUER:
				_lacquer(kit)
			JUNGLE:
				_jungle(kit)
			PATROL:
				_patrol(kit)
			_:
				_engine(kit)
		_made[kind] = kit.build()
	return _made[kind]


static func mouth(_kind := 0) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(MOUTH, 0, 0))


# A hilt on its own, for a sword that flies or sticks in the rock.
static func build(kind: int) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh(kind)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	var rows := PackedVector4Array()
	for bone: int in BONES:
		rows.append_array([Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0)])
	material.set_shader_parameter(&"bones", rows)
	made.material_override = material
	return made


# Rings round the hilt, each given as (how far along, how thick), in one colour.
static func _tube(kit: Facet, swatch: Array, cuts: Array, sides := 8, at := Vector3.ZERO, tilt := 0.0) -> void:
	kit.on(BONE, at, Vector3(0, 0, tilt - PI / 2))
	kit.paint(swatch)
	var rings := []
	for cut: Vector2 in cuts:
		rings.append(kit.ring(cut.x, cut.y, cut.y, cut.y, sides, PI / sides))
	kit.skin(rings)


# One that's too narrow for a line of its own.
static func _band(kit: Facet, swatch: Array, from: float, to: float, thick: float, sides := 8, at := Vector3.ZERO) -> void:
	kit.bare = true
	_tube(kit, swatch, [Vector2(from, thick), Vector2(to, thick)], sides, at)
	kit.bare = false


# The switch, once for either side of it.
static func _switch(kit: Facet, swatch: Array, along: float, out: float, size: Vector2) -> void:
	kit.bare = true
	kit.paint(swatch)
	for side: float in [-1.0, 1.0]:
		kit.on(BONE, Vector3(along, 0, out * side))
		kit.box(Vector3(size.x, size.y, 0.007))
	kit.bare = false


# Long and slim, black lacquer with rings of silver.
static func _lacquer(kit: Facet) -> void:
	_tube(kit, SILVER, [Vector2(-0.150, 0.013), Vector2(-0.144, 0.019), Vector2(-0.122, 0.019)])
	_tube(kit, LACQUERED, [Vector2(-0.122, 0.0165), Vector2(0.070, 0.0165)])
	_band(kit, SILVER, -0.112, -0.105, 0.0195)
	_band(kit, SILVER, -0.096, -0.089, 0.0195)
	_switch(kit, SILVER, 0.055, 0.0165, Vector2(0.016, 0.009))
	_tube(kit, SILVER, [Vector2(0.070, 0.021), Vector2(0.094, 0.021)])
	_tube(kit, LACQUERED, [Vector2(0.094, 0.0165), Vector2(0.112, 0.0165)])
	_band(kit, SILVER, 0.101, 0.107, 0.0205)
	_tube(kit, LACQUERED, [Vector2(0.112, 0.019), Vector2(0.140, 0.024)])
	_band(kit, SILVER, 0.138, 0.150, 0.0235)


# Olive and black, made for mud, with a grip that's been wrapped by hand: each turn of it lies a little askew.
static func _jungle(kit: Facet) -> void:
	_tube(kit, OLIVE, [Vector2(-0.150, 0.018), Vector2(-0.142, 0.026), Vector2(-0.116, 0.026)])
	for i: int in 6:
		_tube(kit, WORN if i % 2 else WRAP, [Vector2(-0.016, 0.017), Vector2(-0.009, 0.0225), Vector2(0.009, 0.0225), Vector2(0.016, 0.017)], 8, Vector3(-0.102 + 0.029 * i, 0, 0), 0.17)
	_tube(kit, OLIVE, [Vector2(0.056, 0.024), Vector2(0.066, 0.031), Vector2(0.086, 0.031)])
	_tube(kit, WRAP, [Vector2(0.086, 0.021), Vector2(0.118, 0.021)])
	_tube(kit, OLIVE, [Vector2(0.097, 0.030), Vector2(0.109, 0.030)])
	_tube(kit, OLIVE, [Vector2(0.118, 0.028), Vector2(0.143, 0.031), Vector2(0.150, 0.026)])


# As chunky as his armour: white, with rings of dark blue and a little gold.
static func _patrol(kit: Facet) -> void:
	_tube(kit, NAVY, [Vector2(-0.150, 0.024), Vector2(-0.143, 0.031), Vector2(-0.122, 0.031)])
	_band(kit, GOLD, -0.122, -0.113, 0.030)
	_tube(kit, WHITE, [Vector2(-0.113, 0.026), Vector2(0.056, 0.026)])
	_band(kit, NAVY, -0.092, -0.080, 0.0285)
	_tube(kit, GOLD, [Vector2(0.056, 0.032), Vector2(0.068, 0.032)])
	_tube(kit, WHITE, [Vector2(0.068, 0.028), Vector2(0.112, 0.028)])
	_band(kit, NAVY, 0.084, 0.097, 0.0305)
	_tube(kit, GOLD, [Vector2(0.112, 0.033), Vector2(0.122, 0.033)])
	_tube(kit, NAVY, [Vector2(0.122, 0.031), Vector2(0.145, 0.034), Vector2(0.150, 0.029)])


# Off a motorbike: raw chrome with cooling ribs, brass, and four pistons round its neck.
static func _engine(kit: Facet) -> void:
	_tube(kit, CHROME, [Vector2(-0.150, 0.020), Vector2(-0.141, 0.030), Vector2(-0.112, 0.030)], 6)
	_band(kit, BRASS, -0.112, -0.101, 0.027)
	_tube(kit, STEEL, [Vector2(-0.101, 0.018), Vector2(0.056, 0.018)])
	for i: int in 5:
		var from := -0.098 + 0.031 * i
		_tube(kit, CHROME, [Vector2(from, 0.025), Vector2(from + 0.019, 0.025)])
	_tube(kit, BRASS, [Vector2(0.056, 0.030), Vector2(0.062, 0.034), Vector2(0.088, 0.034)], 6)
	_tube(kit, STEEL, [Vector2(0.088, 0.015), Vector2(0.126, 0.015)])
	for i: int in 4:
		var at := Vector3(0, 0.023, 0).rotated(Vector3.RIGHT, PI / 4 + PI / 2 * i)
		_band(kit, CHROME, 0.086, 0.128, 0.0060, 6, at)
		_band(kit, BRASS, 0.086, 0.102, 0.0085, 6, at)
	_tube(kit, CHROME, [Vector2(0.126, 0.031), Vector2(0.144, 0.034), Vector2(0.150, 0.028)])


# A plain beam until the stage has a real one. It starts at zero and goes along +X. Its edge is a deeper shade of the
# player's colour, because pale green gets lost against the sky.
static func beam(ink: Color) -> Node3D:
	var made := Node3D.new()
	var deep := Color.from_hsv(ink.h, minf(1.0, ink.s * 1.25), ink.v * 0.94)
	var layers := [[0.100, Color(ink, 0.85), 2.2], [0.043, deep, 0.0], [0.019, Color.WHITE.lerp(ink, 0.06), 0.0]]
	for i: int in layers.size():
		var part := MeshInstance3D.new()
		var tube := CapsuleMesh.new()
		tube.radius = layers[i][0]
		tube.height = REACH + minf(tube.radius, 0.078) * 0.6
		tube.radial_segments = 12
		tube.rings = 3
		part.mesh = tube
		var material := ShaderMaterial.new()
		material.shader = LIGHT
		material.render_priority = i
		material.set_shader_parameter(&"ink", layers[i][1])
		material.set_shader_parameter(&"fades", layers[i][2])
		part.material_override = material
		part.transform = Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(REACH * 0.5, 0, 0))
		made.add_child(part)
	return made
