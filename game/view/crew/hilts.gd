extends RefCounted

# What the swords of light come out of: a proper metal hilt for every bro. It lies along +X on the bone in the fist, which
# closes round the origin. The light leaves it at mouth(), along +X. For everybody it starts just as far from the fist and
# is just as long, because nobody's sword may be better than another's.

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
enum { LACQUER, JUNGLE, PATROL, ENGINE, ROYAL }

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
# The golden sword, blade and crown.
const GILDED := [Color("fff3b4"), Color("f7b21e"), Color("b0560c")]
const CROWN := [Color("ffe07a"), Color("e08a12"), Color("8a3a0c")]
# Its blade: half as wide at the hand as where the point begins, half as thick, and how far out both ends of that are. Then how
# long a glint takes from the hand to the point, and how long it's between two of them.
const BROAD := Vector2(0.112, 0.094)
const RIDGE := Vector2(0.068, 0.057)
const LONG := Vector2(0.56, 0.80)
const GLINTS := Vector2(0.28, 1.5)

static var _made := {}
# What the plain one of each kind is made of.
static var _plain := {}
static var _solid: ShaderMaterial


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
		ROYAL:
			_royal(kit)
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
	made.material_override = _alone()
	return made


# What something is made of that isn't on anybody's bones.
static func _alone() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	var rows := PackedVector4Array()
	for bone: int in BONES:
		rows.append_array([Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0)])
	material.set_shader_parameter(&"bones", rows)
	return material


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


# The golden sword is metal from its point to its pommel. It lies where a light would, so the fist closes round -MOUTH. Its blade
# has a ridge, which leaves one side of it in the light and the other in the shade however it's held. A crown guards the hand.
static func _royal(kit: Facet) -> void:
	kit.gloom = 0.0
	kit.on(0, Vector3.ZERO, Vector3(0, 0, -PI / 2))
	kit.paint(GILDED)
	var neck := kit.ring(LONG.x, BROAD.y, BROAD.y, RIDGE.y, 4)
	kit.skin([kit.ring(0.0, BROAD.x, BROAD.x, RIDGE.x, 4), neck], true, false)
	kit.spike(neck, Vector3(0, LONG.y, 0))
	for part: Array in [[WRAP, [Vector2(-0.27, 0.036), Vector2(-0.05, 0.036)]],
			[CROWN, [Vector2(-0.345, 0.030), Vector2(-0.325, 0.056), Vector2(-0.285, 0.056), Vector2(-0.262, 0.036)]]]:
		kit.paint(part[0])
		var rings := []
		for cut: Vector2 in part[1]:
			rings.append(kit.ring(cut.x, cut.y, cut.y, cut.y, 6, PI / 6))
		kit.skin(rings)
	kit.on(0)
	kit.paint(CROWN)
	var points := PackedVector2Array([Vector2(-0.06, 0.22), Vector2(0.17, 0.31), Vector2(0.05, 0.205), Vector2(0.15, 0.17), Vector2(0.04, 0.105)])
	var rim := PackedVector2Array()
	for point: Vector2 in points:
		rim.append(point)
	for i: int in range(points.size() - 1, -1, -1):
		rim.append(points[i] * Vector2(1, -1))
	rim.reverse()
	kit.plate(rim, 0.17, 0.82)


static func _gold() -> ShaderMaterial:
	if not _solid:
		_solid = _alone()
		_solid.set_shader_parameter(&"glint", Vector4(1, 1, 0.92, 0.85))
		_solid.set_shader_parameter(&"spark", 0.86)
	return _solid


# The light, for somebody with these power-ups. It starts at zero and goes along +X. Behind its three layers are the parts of the
# golden sword, which nobody sees until it's in their hand: the solid one, the glint that runs along that, and the rays of a
# beam that's worth a crown.
static func beam(ink: Color, kit := []) -> Node3D:
	var made := Rays.build(ink, kit, gap(kit))
	var solid := MeshInstance3D.new()
	solid.mesh = mesh(ROYAL)
	solid.material_override = _gold()
	var glint := MeshInstance3D.new()
	glint.mesh = _shape([[Vector2(-0.07, -1), Vector2(0, -1), Vector2(0.07, 1), Vector2(0, 1)]], [0.9, 0.9, 0.9, 0.9])
	glint.material_override = Rays.paint(Color.WHITE, [Vector3.ZERO, Vector2.ZERO, 0.0], 3)
	var rays := MeshInstance3D.new()
	rays.mesh = _halo()
	rays.material_override = Rays.paint(Color("fff3c8"), [Vector3.ZERO, Vector2.ZERO, 0.0], -1)
	for part: MeshInstance3D in [solid, glint, rays]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
		made.add_child(part)
	return made


# Flat shapes with four corners each that light.gdshader draws, and how much of each corner can be seen. The shader only draws the
# far side of things, so they go round the way they do on paper.
static func _shape(shapes: Array, seen: Array, z := 0.0) -> ArrayMesh:
	var spots := PackedVector3Array()
	var ways := PackedVector3Array()
	var tints := PackedColorArray()
	var corners := PackedInt32Array()
	for shape: Array in shapes:
		var first := spots.size()
		for i: int in 4:
			spots.append(Vector3(shape[i].x, shape[i].y, z))
			ways.append(Vector3.BACK)
			tints.append(Color(1, 1, 1, seen[i]))
		corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_INDEX] = corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


# Rays all round a beam, as they'd stand round something precious: from its root to beyond its tip, long and short in turn.
static func _halo() -> ArrayMesh:
	var shapes := []
	var spikes := []
	for i: int in 5:
		var along := 0.14 + 0.15 * i
		for side: float in [-1.0, 1.0]:
			spikes.append([Vector2(along, 0.075 * side), Vector2(0.45, side).normalized(), 0.20 if i % 2 else 0.30])
	for i: int in 5:
		spikes.append([Vector2(0.74, 0), Vector2.from_angle((i - 2) * 0.55), 0.20 if i % 2 else 0.34])
	for spike: Array in spikes:
		var from: Vector2 = spike[0]
		var way: Vector2 = spike[1]
		var aside := way.orthogonal() * 0.028
		var tip := from + way * float(spike[2])
		shapes.append([from - aside, from + aside, tip + aside * 0.12, tip - aside * 0.12])
	return _shape(shapes, [0.85, 0.85, 0.0, 0.0], -0.15)


# Where the glint on the solid one is this long after somebody has taken it. It's as wide as the blade there, and in between it's
# too small to see.
static func glint(since: float) -> Transform3D:
	var share := fmod(since, GLINTS.y) / GLINTS.x
	if share >= 1.0:
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO)
	var along := lerpf(0.02, LONG.y - 0.08, share)
	var wide := remap(along, 0.0, LONG.x, BROAD.x, BROAD.y) if along < LONG.x else remap(along, LONG.x, LONG.y, BROAD.y, 0.0)
	return Transform3D(Basis.from_scale(Vector3(1, wide, 1)), Vector3(along, 0, 0.08))
