extends RefCounted

# What a hero's power puts on a fighter: a device on the back that says which hero it is, and a gun
# that looks like what it shoots. Everybody wears the same ones at the same size. At play size what's
# on the back is in the wearer's own colour, so that in a crowd nobody seems to wear a piece of somebody
# else. It's the outline that tells which one it is, and one mark in another colour.

const Facet := preload("res://game/view/crew/facet.gd")
const Physique := preload("res://game/view/crew/physique.gd")
# The device: its middle, +X toward the body, +Y up and +Z to the camera. The gun: the fist that holds
# it, +X down the line of fire. The bones after these carry what moves by itself.
const PACK := Physique.PACK
const GUN := Physique.GUN
# The device is drawn this much bigger than it's built. From across the canyon it's all there is to go by.
const HEFT := 1.25
# Which way something round lies: down the line of fire, or facing the camera.
const AIMED := Vector3(0, 0, -PI / 2)
const SEEN := Vector3(PI / 2, 0, 0)
# What the moving parts turn around, and the tilt of the planet's ring.
const HORN := Vector3(0.07, -0.05, 0)
const COMET := Vector3(0.05, -0.08, 0)
const WINGS := Vector3(0.09, 0.07, 0)
const TILT := Vector3(0.36, 0, 0.38)
const CLOCK := Vector3(0.17, 0, 0)
const JAW := Vector3(-0.02, -0.005, 0)
# Where shots leave each gun.
const MUZZLES: Array[Vector3] = [
	Vector3(0.27, 0.045, 0), Vector3(0.24, 0, 0), Vector3(0.32, 0, 0), Vector3(0.27, 0, 0), Vector3(0.34, 0, 0),
	Vector3(0.41, 0, 0), Vector3(0.32, 0, 0), Vector3(0.24, 0, 0), Vector3(0.20, 0, 0),
]
const GOLD := [Color("ffe63c"), Color("ffcc1a"), Color("f08a10")]
const VIOLET := [Color("d850ff"), Color("b82cff"), Color("6a12d8")]
const FLAME := [Color("ff5a24"), Color("ff341c"), Color("b8104c")]
const BLAZE := [Color("ffe25a"), Color("ffb01e"), Color("ff5a1f")]
const EMBER := [Color("fffbd0"), Color("ffe25a"), Color("ffb01e")]
const SCORCH := [Color("ff8a24"), Color("ff6418"), Color("e0282c")]
const CYAN := [Color("3ce4ff"), Color("12c8ff"), Color("0a70f0")]
const LIME := [Color("b4ff3a"), Color("94f82a"), Color("2cb43c")]
const FROG := [Color("34f08a"), Color("1cd874"), Color("0a9a78")]
const CREAM := [Color("fff4d8"), Color("ffe2b0"), Color("f0a070")]
const INDIGO := [Color("8082ff"), Color("5a5cf8"), Color("3420d0")]
const CRIMSON := [Color("ff4680"), Color("f82c6c"), Color("b80a70")]
const PINK := [Color("ff7cf4"), Color("ff5cf0"), Color("c01ac8")]
const WHITE := [Color("ffffff"), Color("f4f6ff"), Color("c4ceff")]
const GLASS := [Color("f4fffa"), Color("d0fff0"), Color("80d0ff")]
const NAVY := [Color("1a2cb0"), Color("0a1a8c"), Color("06085c")]

static var _meshes: Dictionary[int, ArrayMesh] = {}


static func mesh(hero: int) -> ArrayMesh:
	if hero not in _meshes:
		_meshes[hero] = shape(hero).build()
	return _meshes[hero]


# Only the gun, for when it's thrown: the corners of its triangles, clockwise seen from outside. It points
# along +X and turns about the origin. "tints" gets a colour for each corner.
static func gun(hero: int, tints := PackedColorArray()) -> PackedVector3Array:
	var kit := shape(hero)
	var bones: Array[Transform3D] = []
	bones.resize(Physique.BONES)
	bones.fill(Transform3D.IDENTITY)
	# Just after the last shot, so there's nothing in it.
	stir(hero, bones, 0.0, 0.2)
	var corners := PackedVector3Array()
	for i: int in kit._at.size():
		var bone := int(kit._rides[i].x)
		if bone in [GUN, GUN + 1] and bones[bone].basis.get_scale().x > 0.5:
			corners.append(bones[bone] * kit._at[i])
			tints.append(kit._lit[i])
	var box := AABB(corners[0], Vector3.ZERO)
	for at: Vector3 in corners:
		box = box.expand(at)
	for i: int in corners.size():
		corners[i] -= box.get_center()
	return corners


static func shape(hero: int) -> Facet:
	var kit := Facet.new(700 + hero)
	# The gun has the colours of what comes out of it. On the back only these hold, and neither white nor
	# fire is one of them: those are for what can hurt.
	kit.brash = [GUN, GUN + 1]
	kit.loud = [NAVY, GOLD, VIOLET, LIME, CREAM]
	kit.deep = [INDIGO]
	kit.pale = [GLASS, EMBER]
	kit.gloom = 0.0
	kit.grain = 0.03
	match hero:
		1: _spin_doc(kit)
		2: _hype_man(kit)
		3: _tax_comet(kit)
		4: _skip_ad(kit)
		5: _buzz_ceo(kit)
		6: _cashback(kit)
		7: _orb_boss(kit)
		8: _late_fee(kit)
		_: _blaster(kit)
	return kit


# --- Shapes --------------------------------------------------------------------------------------


# Something round, given as (how far along, how wide) from one end to the other, with a swatch for
# every band.
static func _lathe(kit: Facet, bone: int, at: Vector3, turn: Vector3, list: Array, swatches: Array, sides := 8) -> void:
	kit.paint(swatches[0])
	kit.on(bone, at, turn)
	var rings := []
	for spot: Vector2 in list:
		rings.append(kit.ring(spot.x, spot.y, spot.y, spot.y, sides, PI / sides))
	kit.skin(rings, true, true, swatches)


static func _arc(kit: Facet, bone: int, at: Vector3, radius: float, wide: float, middle: float, half: float, thick: float) -> void:
	var bow := PackedVector2Array()
	for i: int in 10:
		var share := i / 4.0 if i < 5 else (9 - i) / 4.0
		bow.append(Vector2.from_angle(middle + half * (share * 2.0 - 1.0)) * (radius + wide * (0.5 if i < 5 else -0.5)))
	kit.on(bone, at)
	kit.plate(bow, thick)


# A plate with steel teeth that lean the way it turns.
static func _saw(kit: Facet, bone: int, size: float, thick: float, count := 8, plate := GOLD) -> void:
	var teeth := PackedVector2Array()
	for tooth: int in count:
		for spot: Vector2 in [Vector2(0, 0.66), Vector2(0.04, 1.0), Vector2(0.5, 0.78)]:
			teeth.append(Vector2.from_angle(TAU * (tooth + spot.x) / count) * spot.y * size)
	kit.paint(WHITE)
	kit.on(bone)
	kit.plate(teeth, thick)
	_lathe(kit, bone, Vector3.ZERO, SEEN, [Vector2(-0.9 * thick, 0.70 * size), Vector2(0.9 * thick, 0.70 * size)], [plate], 10)


# The block that swallows the fist.
static func _grip(kit: Facet) -> void:
	kit.paint(NAVY)
	kit.on(GUN, Vector3(0.02, 0, 0))
	kit.box(Vector3(0.15, 0.12, 0.12))


# What everybody starts with. There's nothing on the back.
static func _blaster(kit: Facet) -> void:
	kit.paint(NAVY)
	kit.on(GUN, Vector3(0.075, 0.045, 0))
	kit.box(Vector3(0.21, 0.085, 0.075), Vector2(0.92, 0.85))
	kit.on(GUN, Vector3(0, -0.01, 0), Vector3(0, 0, -0.2))
	kit.box(Vector3(0.05, 0.10, 0.05))
	kit.paint(WHITE)
	kit.on(GUN, Vector3(0.06, 0.05, 0))
	kit.box(Vector3(0.12, 0.035, 0.085))
	kit.paint(PINK, 0.8)
	kit.on(GUN, Vector3(0.215, 0.045, 0))
	kit.box(Vector3(0.07, 0.055, 0.055))


# A sawblade that never stops, and another one held between two prongs. Only the one that's about to fly is
# gold.
static func _spin_doc(kit: Facet) -> void:
	_saw(kit, PACK + 1, 0.25, 0.06, 8, NAVY)
	_lathe(kit, PACK, Vector3.ZERO, SEEN, [Vector2(-0.07, 0.09), Vector2(0.08, 0.075)], [GOLD], 6)
	_grip(kit)
	kit.paint(WHITE)
	for side: float in [1.0, -1.0]:
		kit.on(GUN, Vector3(0.15, 0, 0.055 * side))
		kit.box(Vector3(0.22, 0.045, 0.025))
	_saw(kit, GUN + 1, 0.165, 0.045, 7)


# A loudspeaker that throbs, with the sound coming out of the back of it. The gun is a horn too.
static func _hype_man(kit: Facet) -> void:
	kit.paint(NAVY)
	kit.on(PACK, HORN, Vector3(0, 0, -0.42))
	kit.box(Vector3(0.10, 0.15, 0.13))
	_lathe(kit, PACK, HORN, Vector3(0, 0.35, PI / 2 - 0.42), [Vector2(0.03, 0.055), Vector2(0.15, 0.15), Vector2(0.175, 0.155), Vector2(0.165, 0.12), Vector2(0.08, 0.05)], [VIOLET, WHITE, WHITE, NAVY])
	kit.paint(WHITE)
	_arc(kit, PACK + 1, Vector3.ZERO, 0.24, 0.065, PI - 0.42, 0.66, 0.08)
	_arc(kit, PACK + 2, Vector3.ZERO, 0.35, 0.065, PI - 0.42, 0.66, 0.08)
	_lathe(kit, GUN, Vector3.ZERO, AIMED, [Vector2(-0.06, 0.06), Vector2(0.05, 0.06), Vector2(0.28, 0.145), Vector2(0.31, 0.155), Vector2(0.30, 0.12), Vector2(0.18, 0.05)], [NAVY, VIOLET, WHITE, WHITE, NAVY])


# A charred rock with its tail up behind it, and a mortar with the next one in its mouth. One crater is much
# bigger than the others, or they'd be a pair of eyes.
static func _tax_comet(kit: Facet) -> void:
	kit.paint(NAVY)
	kit.on(PACK, COMET)
	kit.boulder(Vector3.ONE * 0.165, 0.07)
	for spot: Array in [[Vector3(0.028, 0.034, 0.12), 0.078], [Vector3(-0.085, -0.050, 0.09), 0.034], [Vector3(0.022, -0.098, 0.085), 0.030]]:
		_lathe(kit, PACK, COMET + spot[0], SEEN, [Vector2(0, spot[1]), Vector2(0.035, spot[1] * 0.8)], [GOLD], 6)
	kit.paint(EMBER)
	kit.on(PACK + 1)
	kit.spike(kit.ring(0.09, 0.095, 0.095, 0.095, 5), Vector3(0, 0.46, 0))
	kit.paint(SCORCH)
	for side: float in [1.0, -1.0]:
		kit.on(PACK + 2, Vector3.ZERO, Vector3(0, 0, 0.62 * side))
		kit.spike(kit.ring(0.09, 0.09, 0.09, 0.09, 5), Vector3(0, 0.35, 0))
	_lathe(kit, GUN, Vector3.ZERO, AIMED, [Vector2(-0.07, 0.075), Vector2(-0.01, 0.105), Vector2(0.18, 0.105), Vector2(0.24, 0.125), Vector2(0.24, 0.085), Vector2(0.15, 0.07)], [NAVY, FLAME, BLAZE, WHITE, NAVY])
	kit.paint(EMBER, 0.9)
	kit.on(GUN + 1)
	kit.boulder(Vector3.ONE * 0.08, 0.05)


# The skip button itself, on dark because the sky could be its colour, and a crossbow that fires one of
# its arrows.
static func _skip_ad(kit: Facet) -> void:
	for i: int in 2:
		kit.paint(NAVY)
		kit.on(PACK + 1 + i)
		kit.plate(PackedVector2Array([Vector2(-0.09, -0.18), Vector2(0.13, 0), Vector2(-0.09, 0.18)]), 0.06)
		kit.paint(CYAN)
		kit.plate(PackedVector2Array([Vector2(-0.062, -0.125), Vector2(0.082, 0), Vector2(-0.062, 0.125)]), 0.12, 0.85)
	kit.paint(NAVY)
	kit.on(PACK, Vector3(0.14, 0, 0))
	kit.box(Vector3(0.11, 0.31, 0.06))
	kit.paint(CYAN)
	kit.box(Vector3(0.055, 0.25, 0.12))
	_grip(kit)
	var arrow := PackedVector2Array()
	for spot: Vector2 in [Vector2(9.4, 0), Vector2(0.6, 8.4), Vector2(-7, 8.4), Vector2(-2.4, 0), Vector2(-7, -8.4), Vector2(0.6, -8.4)]:
		arrow.append(spot * 0.0125)
	kit.paint(CYAN)
	kit.on(GUN, Vector3(0.10, 0, 0))
	kit.plate(arrow, 0.09)
	kit.paint(WHITE)
	kit.on(GUN + 1)
	kit.plate(arrow, 0.09)


# A wasp's back end with wings that won't keep still. The gun is another, sting first.
static func _buzz_ceo(kit: Facet) -> void:
	var rump := Vector3(0.14, 0.02, 0)
	var down := Vector3(0, 0, 1.92)
	_lathe(kit, PACK, rump, down, [Vector2(0, 0.06), Vector2(0.04, 0.11), Vector2(0.125, 0.14), Vector2(0.18, 0.13), Vector2(0.265, 0.08), Vector2(0.32, 0.035)], [FROG, FROG, NAVY, LIME, NAVY], 7)
	kit.paint(GLASS)
	kit.on(PACK, rump, down)
	kit.spike(kit.ring(0.30, 0.035, 0.035, 0.035, 4), Vector3(0, 0.44, 0))
	var wing := PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0.12), Vector2(0.09, 0.26), Vector2(0.035, 0.37), Vector2(-0.05, 0.33), Vector2(-0.065, 0.16)])
	kit.on(PACK + 1, Vector3(0, 0, 0.05))
	kit.plate(wing, 0.025)
	kit.on(PACK + 2, Vector3(0, 0, -0.05), Vector3.ZERO, Vector3.ONE * 0.8)
	kit.plate(wing, 0.025)
	_lathe(kit, GUN, Vector3.ZERO, AIMED, [Vector2(-0.07, 0.05), Vector2(-0.02, 0.09), Vector2(0.04, 0.10), Vector2(0.10, 0.09), Vector2(0.17, 0.05)], [NAVY, LIME, NAVY, LIME], 7)
	kit.paint(WHITE)
	kit.on(GUN, Vector3.ZERO, AIMED)
	kit.spike(kit.ring(0.155, 0.04, 0.04, 0.04, 4), Vector3(0, 0.41, 0))


# A frog that rides along and looks straight at you, and another whose mouth the shots come out of.
static func _cashback(kit: Facet) -> void:
	kit.paint(FROG)
	kit.on(PACK, Vector3(0, -0.04, 0))
	kit.boulder(Vector3(0.21, 0.14, 0.115), 0.03)
	for side: float in [1.0, -1.0]:
		_lathe(kit, PACK, Vector3(0.115 * side, 0.11, 0.02), SEEN, [Vector2(-0.06, 0.095), Vector2(0.05, 0.095), Vector2(0.055, 0.078), Vector2(0.075, 0.06)], [FROG, FROG, CREAM], 7)
		_lathe(kit, PACK, Vector3(0.115 * side + 0.012, 0.11, 0.02), SEEN, [Vector2(0.07, 0.036), Vector2(0.09, 0.032)], [NAVY], 5)
		kit.paint(FROG)
		kit.on(PACK, Vector3(0.155 * side, -0.165, 0.05))
		kit.box(Vector3(0.11, 0.05, 0.09))
	kit.paint(NAVY)
	_arc(kit, PACK, Vector3(0, 0.12, 0.105), 0.20, 0.03, -PI / 2, 0.73, 0.02)
	kit.paint(CREAM)
	kit.on(PACK + 1)
	kit.boulder(Vector3(0.10, 0.06, 0.05), 0.0)
	kit.paint(FROG)
	kit.on(GUN, Vector3(0.12, 0.045, 0), Vector3(0, 0, 0))
	kit.box(Vector3(0.34, 0.09, 0.17), Vector2(0.8, 0.75), Vector2(-0.03, 0))
	for side: float in [1.0, -1.0]:
		kit.paint(WHITE)
		kit.on(GUN, Vector3(0.05, 0.115, 0.055 * side))
		kit.boulder(Vector3.ONE * 0.05, 0.0)
		kit.paint(NAVY)
		kit.on(GUN, Vector3(0.065, 0.12, 0.10 * side))
		kit.box(Vector3(0.04, 0.045, 0.02))
	kit.paint(FROG)
	kit.on(GUN + 1, Vector3(0.15, -0.025, 0))
	kit.box(Vector3(0.30, 0.05, 0.15))
	kit.paint(CRIMSON)
	kit.on(GUN + 1, Vector3(0.14, 0.008, 0))
	kit.box(Vector3(0.24, 0.02, 0.10))


# A planet with a ring and a moon, and a claw that holds the next one.
static func _orb_boss(kit: Facet) -> void:
	kit.paint(INDIGO)
	kit.on(PACK)
	kit.boulder(Vector3.ONE * 0.19, 0.02)
	kit.paint(GLASS)
	kit.on(PACK, Vector3.ZERO, TILT)
	var hoop := []
	for spot: Vector2 in [Vector2(-0.016, 0.24), Vector2(-0.016, 0.33), Vector2(0.016, 0.33), Vector2(0.016, 0.24), Vector2(-0.016, 0.24)]:
		hoop.append(kit.ring(spot.x, spot.y, spot.y, spot.y, 10))
	kit.skin(hoop, false, false)
	kit.on(PACK + 1)
	kit.boulder(Vector3.ONE * 0.07, 0.0)
	_lathe(kit, GUN, Vector3.ZERO, AIMED, [Vector2(-0.07, 0.06), Vector2(0, 0.09), Vector2(0.10, 0.07)], [NAVY])
	kit.paint(WHITE)
	for side: float in [1.0, -1.0]:
		kit.on(GUN, Vector3(0.17, 0.115 * side, 0), Vector3(0, 0, -0.30 * side))
		kit.box(Vector3(0.19, 0.035, 0.06))
	kit.paint(INDIGO, 0.5)
	kit.on(GUN + 1)
	kit.boulder(Vector3.ONE * 0.095, 0.02)


# An alarm clock, and another to throw. Their hands go round once with every shot, just as the bomb's
# do, and the bells on the back ring when it goes off.
static func _late_fee(kit: Facet) -> void:
	_lathe(kit, PACK, Vector3.ZERO, SEEN, [Vector2(-0.075, 0.16), Vector2(0.075, 0.16), Vector2(0.075, 0.122), Vector2(0.08, 0.118)], [CRIMSON, CRIMSON, NAVY], 10)
	kit.paint(CRIMSON)
	for side: float in [1.0, -1.0]:
		kit.on(PACK, Vector3(0.10 * side, -0.16, 0), Vector3(0, 0, 0.5 * side))
		kit.box(Vector3(0.05, 0.08, 0.08))
		kit.on(PACK + 2, Vector3(0.092 * side, 0.172, 0), Vector3(0, 0, -0.55 * side))
		kit.boulder(Vector3(0.08, 0.062, 0.065), 0.0)
	kit.on(PACK + 2, Vector3(0, 0.195, 0))
	kit.box(Vector3(0.038, 0.075, 0.045))
	kit.paint(GOLD)
	kit.on(PACK, Vector3(0.03, 0, 0.09))
	kit.box(Vector3(0.09, 0.036, 0.02))
	kit.on(PACK + 1, Vector3(0, 0.038, 0))
	kit.box(Vector3(0.036, 0.112, 0.02))
	_grip(kit)
	_lathe(kit, GUN, CLOCK, SEEN, [Vector2(-0.055, 0.135), Vector2(0.055, 0.135), Vector2(0.055, 0.105), Vector2(0.06, 0.10)], [CRIMSON, CRIMSON, NAVY], 10)
	kit.paint(GOLD)
	kit.on(GUN, CLOCK + Vector3(0.03, 0, 0.065))
	kit.box(Vector3(0.07, 0.024, 0.015))
	kit.on(GUN + 1, Vector3(0, 0.042, 0))
	kit.box(Vector3(0.026, 0.095, 0.015))
	kit.paint(CRIMSON)
	for side: float in [1.0, -1.0]:
		kit.on(GUN, CLOCK + Vector3(0.06 * side, 0.145, 0))
		kit.boulder(Vector3(0.045, 0.035, 0.045), 0.0)


# --- Motion --------------------------------------------------------------------------------------


# Never to nothing: a bone without a size has no normals either.
static func _full(share: float) -> Basis:
	return Basis.from_scale(Vector3.ONE * maxf(0.001, share))


# Moves whatever moves by itself, once the gun and the device are in place. "fired" is how long ago the
# last shot left, in seconds.
static func stir(hero: int, bones: Array[Transform3D], beat: float, fired: float) -> void:
	var kick := exp(-6.0 * fired)
	var gun := Transform3D.IDENTITY
	var one := Transform3D.IDENTITY
	var two := Transform3D.IDENTITY
	match hero:
		1:
			# Every shot speeds it up, by one whole turn, so it never skips. The gun's own blade is gone
			# until the shot comes back.
			one.basis = Basis(Vector3.BACK, -4.0 * beat - TAU * (1.0 - exp(-3.0 * fired)))
			gun = Transform3D(Basis(Vector3.BACK, -11.0 * beat) * _full(smoothstep(0.78, 0.9, fired)), Vector3(0.22, 0, 0))
		2:
			one = Transform3D(_full(1.0 + 0.10 * exp(-6.0 * fposmod(beat * 2.2, 1.0)) + 0.25 * kick), HORN)
			two = Transform3D(_full(1.0 + 0.10 * exp(-6.0 * fposmod(beat * 2.2 - 0.18, 1.0)) + 0.35 * kick), HORN)
		3:
			var up := Basis(Vector3.BACK, PI / 4)
			one = Transform3D(up * Basis.from_scale(Vector3(1, 1.0 + 0.16 * sin(31.0 * beat) + 0.5 * kick, 1)), COMET)
			two = Transform3D(up * Basis.from_scale(Vector3(1, 1.0 + 0.16 * sin(31.0 * beat + 2.4) + 0.5 * kick, 1)), COMET)
			gun = Transform3D(_full(smoothstep(0.2, 0.6, fired)), Vector3(0.22, 0, 0))
		4:
			one.origin.x = -0.145 + 0.035 * exp(-7.0 * fposmod(beat * 1.5, 1.0))
			two.origin.x = -0.01 + 0.035 * exp(-7.0 * fposmod(beat * 1.5 - 0.15, 1.0))
			gun.origin.x = 0.24 + 0.10 * kick
		5:
			var flap := 0.35 * sin(75.0 * beat)
			one = Transform3D(Basis(Vector3.BACK, 0.25 + flap), WINGS)
			two = Transform3D(Basis(Vector3.BACK, 1.15 - flap), WINGS)
		6:
			one = Transform3D(_full(1.0 + 0.3 * maxf(0.0, sin(3.2 * beat)) + 0.5 * kick), Vector3(0, -0.12, 0.07))
			gun = Transform3D(Basis(Vector3.BACK, -0.35 - 0.5 * kick), JAW)
		7:
			one.origin = Basis.from_euler(TILT) * Vector3(cos(2.6 * beat), 0, sin(2.6 * beat)) * 0.285
			gun = Transform3D(_full(smoothstep(0.35, 0.7, fired)), Vector3(0.21, 0, 0))
		8:
			var lap := Basis(Vector3.BACK, -TAU * minf(1.0, fired / 0.76))
			var alarm := smoothstep(0.7, 0.76, fired) * (1.0 - smoothstep(1.0, 1.4, fired))
			one = Transform3D(lap, Vector3(0, 0, 0.09))
			two.basis = Basis(Vector3.BACK, 0.22 * alarm * sin(70.0 * beat))
			gun = Transform3D(lap, CLOCK + Vector3(0, 0, 0.065))
	bones[GUN + 1] = bones[GUN] * gun
	bones[PACK + 1] = bones[PACK] * one
	bones[PACK + 2] = bones[PACK] * two
