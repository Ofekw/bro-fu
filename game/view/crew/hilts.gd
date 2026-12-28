extends RefCounted

# What the swords of light come out of: a proper metal hilt for every bro. It lies along +X on the bone in the fist, which
# closes round the origin. The light leaves it at mouth(), along +X. For everybody it starts just as far from the fist and
# is just as long, because nobody's sword may be better than another's.

const Blade := preload("res://game/view/blade.gd")
const Facet := preload("res://game/view/crew/facet.gd")
const SHADER := preload("res://game/view/crew/bro.gdshader")
const Rays := preload("res://game/view/crew/rays.gd")

# Physique.GUN: the bone that every hilt rides. And the one for a second sword in the other hand.
const BONE := 44
const OTHER := 55
const BONES := 64
# Where the light starts, and how long it is. Together with the hilt that's Sword.length at the size the stage draws.
const MOUTH := 0.150
const REACH := 0.72
# The middle of the whole sword, which is where the rules say that a loose one is.
const MIDDLE := 0.36
# A hilt with light at both ends is two of them, pommel to pommel: how far down the lower one is, and how far it's from one
# light to the other.
const LOWER := 0.29
const GAP := LOWER + 2.0 * MOUTH
# What a giant beam comes out of, next to the ordinary hilt: longer, and a good deal thicker.
const HEFTY := Vector3(1.3, 1.7, 1.7)
enum { LACQUER, JUNGLE, PATROL, ENGINE }

const SILVER := [Color("ffffff"), Color("b4bedc"), Color("5c66a0")]
const LACQUERED := [Color("5c5a78"), Color("221f33"), Color("100d1e")]
const OLIVE := [Color("9aa860"), Color("66753c"), Color("3c4a3a")]
const WRAP := [Color("55555a"), Color("2f2e3a"), Color("171522")]
const WORN := [Color("6e6c6a"), Color("413f48"), Color("22202d")]
const BARE := [Color("ffffff"), Color("b6bab0"), Color("5e6258")]
const WHITE := [Color("ffffff"), Color("d6dcf0"), Color("8f9ad0")]
const NAVY := [Color("4a6ad8"), Color("2746a8"), Color("1a2a78")]
const GOLD := [Color("ffe07a"), Color("e8a83a"), Color("a8642e")]
const CHROME := [Color("ffffff"), Color("a8b4d4"), Color("56609c")]
const BRASS := [Color("ffe08a"), Color("d99a36"), Color("8a5230")]
const STEEL := [Color("5a6088"), Color("343a62"), Color("1c1f42")]

static var _solid := {}
static var _made := {}
# What the plain one of each kind is made of.
static var _plain := {}


static func mesh(kind: int, double := false, pair := false) -> ArrayMesh:
	var key := kind + 8 * int(double) + 16 * int(pair)
	if not _made.has(key):
		if not _plain.has(kind):
			var kit := Facet.new(21 + kind)
			kit.whole = true
			kit.pieces.resize(BONES)
			_forge(kit, kind)
			_made[kind] = kit.build()
			_plain[kind] = kit
		if key != kind:
			_made[key] = _several(_plain[kind], double, pair)
	return _made[key]


# The same hilt in more places. Somebody gets it in the middle of a fight, and there's no time to make every one from scratch.
static func _several(kit: Facet, double: bool, pair: bool) -> ArrayMesh:
	var places := [[BONE, Transform3D.IDENTITY]]
	if double:
		places.append([BONE, Transform3D(Basis(Vector3.UP, PI), Vector3(-LOWER, 0, 0))])
	if pair:
		for place: Array in places.duplicate():
			places.append([OTHER, place[1]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var boxes: Array[AABB] = []
	boxes.resize(OTHER + 1)
	var room: AABB = _made[_plain.find_key(kit)].get_meta(&"boxes")[BONE]
	for i: int in places.size():
		var bone: int = places[i][0]
		var place: Transform3D = places[i][1]
		boxes[bone] = (place * room).merge(boxes[bone]) if boxes[bone].size else place * room
		for slot: int in Mesh.ARRAY_MAX:
			if kit.arrays[slot] == null:
				continue
			var part: Variant = kit.arrays[slot].duplicate()
			match slot:
				Mesh.ARRAY_VERTEX:
					part = place * part
				Mesh.ARRAY_NORMAL:
					part = Transform3D(place.basis, Vector3.ZERO) * part
				Mesh.ARRAY_TEX_UV:
					# The fraction tells the shader that there's light at both ends.
					part = Transform2D(0, Vector2(bone - BONE + (0.25 if double else 0.0), 0)) * part
				Mesh.ARRAY_CUSTOM2:
					# Where its planes face, in bytes round 128. Half a turn leaves only the middle one as it is.
					if place != Transform3D.IDENTITY:
						for corner: int in range(0, part.size(), 4):
							part[corner] = mini(255, 256 - part[corner])
							part[corner + 2] = mini(255, 256 - part[corner + 2])
			if i == 0:
				arrays[slot] = part
			else:
				arrays[slot].append_array(part)
	var made := ArrayMesh.new()
	made.set_meta(&"boxes", boxes)
	made.set_meta(&"wounds", [])
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, kit.custom)
	made.custom_aabb = _made[_plain.find_key(kit)].custom_aabb
	return made


static func _forge(kit: Facet, kind: int) -> void:
	match kind:
		LACQUER:
			_lacquer(kit)
		JUNGLE:
			_jungle(kit)
		PATROL:
			_patrol(kit)
		_:
			_engine(kit)


static func _on(kit: Facet, at: Vector3, turn := Vector3.ZERO) -> void:
	kit.on(BONE, at, turn)


static func mouth(_kind := 0) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(MOUTH, 0, 0))


# How far behind the upper light the lower one of a double sword starts.
static func gap(kit: Array) -> float:
	return GAP * (HEFTY.x if Rays.Blade.Perk.GIANT in kit else 1.0)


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
	_on(kit, at, Vector3(0, 0, tilt - PI / 2))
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
		_on(kit, Vector3(along, 0, out * side))
		kit.box(Vector3(size.x, size.y, 0.007))
	kit.bare = false


# Long and slim, black lacquer with rings of silver.
static func _lacquer(kit: Facet) -> void:
	_tube(kit, SILVER, [Vector2(-0.150, 0.013), Vector2(-0.144, 0.019), Vector2(-0.112, 0.019)])
	_tube(kit, LACQUERED, [Vector2(-0.112, 0.0165), Vector2(0.070, 0.0165)])
	_band(kit, SILVER, -0.096, -0.089, 0.0195)
	_switch(kit, SILVER, 0.055, 0.0165, Vector2(0.016, 0.009))
	_tube(kit, SILVER, [Vector2(0.070, 0.021), Vector2(0.094, 0.021)])
	_tube(kit, LACQUERED, [Vector2(0.094, 0.0165), Vector2(0.112, 0.0165)])
	_band(kit, SILVER, 0.101, 0.107, 0.0205)
	_tube(kit, LACQUERED, [Vector2(0.112, 0.019), Vector2(0.140, 0.024)])
	_band(kit, SILVER, 0.138, 0.150, 0.0235)


# Olive and black, made for mud, with a grip that's been wrapped by hand: each turn of it lies a little askew. He opens
# bottles with the other end, so there's no paint left on that.
static func _jungle(kit: Facet) -> void:
	_tube(kit, BARE, [Vector2(-0.150, 0.018), Vector2(-0.142, 0.026), Vector2(-0.112, 0.026)])
	for i: int in 6:
		_tube(kit, WORN if i % 2 else WRAP, [Vector2(-0.016, 0.017), Vector2(-0.009, 0.0225), Vector2(0.009, 0.0225), Vector2(0.016, 0.017)], 8, Vector3(-0.102 + 0.029 * i, 0, 0), 0.17)
	_tube(kit, OLIVE, [Vector2(0.056, 0.024), Vector2(0.066, 0.031), Vector2(0.086, 0.031)])
	_tube(kit, WRAP, [Vector2(0.086, 0.021), Vector2(0.118, 0.021)])
	_tube(kit, OLIVE, [Vector2(0.097, 0.030), Vector2(0.109, 0.030)])
	_tube(kit, OLIVE, [Vector2(0.118, 0.028), Vector2(0.143, 0.031), Vector2(0.150, 0.026)])


# As chunky as his armour: white with a grip of dark blue, and a little gold.
static func _patrol(kit: Facet) -> void:
	_tube(kit, WHITE, [Vector2(-0.150, 0.024), Vector2(-0.143, 0.031), Vector2(-0.112, 0.031)])
	_band(kit, GOLD, -0.112, -0.102, 0.030)
	_tube(kit, NAVY, [Vector2(-0.102, 0.026), Vector2(0.056, 0.026)])
	_tube(kit, GOLD, [Vector2(0.056, 0.032), Vector2(0.068, 0.032)])
	_tube(kit, WHITE, [Vector2(0.068, 0.028), Vector2(0.112, 0.028)])
	_band(kit, NAVY, 0.084, 0.097, 0.0305)
	_tube(kit, GOLD, [Vector2(0.112, 0.033), Vector2(0.122, 0.033)])
	_tube(kit, NAVY, [Vector2(0.122, 0.031), Vector2(0.145, 0.034), Vector2(0.150, 0.029)])


# Off a motorbike: raw chrome with cooling ribs, brass, and four pistons round its neck.
static func _engine(kit: Facet) -> void:
	_tube(kit, CHROME, [Vector2(-0.150, 0.020), Vector2(-0.141, 0.030), Vector2(-0.108, 0.030)], 6)
	_band(kit, BRASS, -0.108, -0.098, 0.027)
	_tube(kit, STEEL, [Vector2(-0.098, 0.018), Vector2(0.056, 0.018)])
	for i: int in 5:
		var from := -0.098 + 0.031 * i
		_tube(kit, WORN, [Vector2(from, 0.025), Vector2(from + 0.019, 0.025)])
	_tube(kit, BRASS, [Vector2(0.056, 0.030), Vector2(0.062, 0.034), Vector2(0.088, 0.034)], 6)
	_tube(kit, STEEL, [Vector2(0.088, 0.015), Vector2(0.126, 0.015)])
	for i: int in 4:
		var at := Vector3(0, 0.023, 0).rotated(Vector3.RIGHT, PI / 4 + PI / 2 * i)
		_band(kit, CHROME, 0.086, 0.128, 0.0060, 6, at)
		_band(kit, BRASS, 0.086, 0.102, 0.0085, 6, at)
	_tube(kit, CHROME, [Vector2(0.126, 0.031), Vector2(0.144, 0.034), Vector2(0.150, 0.028)])


# The light, for somebody with these power-ups. It starts at zero and goes along +X. Behind its three layers are the parts of the
# golden sword that nobody sees before it's in their hand: the solid one, its glint, and the rays round one that's still light.
static func beam(ink: Color, kit := []) -> Node3D:
	var made := Rays.build(ink, kit, gap(kit))
	var glint := Blade.Paint.new()
	glint.fill(Blade.star(), Color.WHITE)
	# Long and short in turn.
	var rays := Blade.Paint.new()
	for i: int in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		rays.ray(way * (1.25 if i % 2 else 1.6), way.orthogonal() * 0.17, Color("ffd970"))
	for look: Array in [[null, Rays.AFTER_FLAT + 2], [glint.solid(Rays.REACH), Rays.AFTER_FLAT + 3], [rays.solid(Rays.REACH), Rays.AFTER_CALM]]:
		var part := MeshInstance3D.new()
		var skin := Rays.paint(Color.WHITE, [Vector3.ZERO, Vector2.ZERO, 0.0], look[1])
		skin.set_shader_parameter(&"painted", 1.0)
		part.mesh = look[0]
		part.material_override = skin
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
		made.add_child(part)
	return made


# The golden sword as metal, where a light would be: the hilt is part of it. The side with more y is in the light, or the other.
static func solid(kit: Array, up: bool) -> ArrayMesh:
	var which := Rays.key(kit) * 2 + int(up)
	if which not in _solid:
		var long := gap(kit) / Rays.REACH if Blade.Perk.DOUBLE in kit else Blade.HILT
		_solid[which] = Blade.metal(kit, up, long).solid(Rays.REACH)
	return _solid[which]
