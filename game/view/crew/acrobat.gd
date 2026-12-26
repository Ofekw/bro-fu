extends "res://game/view/crew/physique.gd"

# P4, the acrobat: half gecko, half swift. A crest of blades, round goggles, fins down a level back
# and legs that go on forever. Never upright and never still.

const GOLD := [Color("fffa6a"), Color("ffd022"), Color("f2501e")]
const AMBER := [Color("fff64c"), Color("ffcf20"), Color("f0441e")]
const HONEY := [Color("ffe244"), Color("ffb01e"), Color("e83c2a")]
const EMBER := [Color("ffc62c"), Color("ffa01c"), Color("e83028")]
const UNDER := [Color("ff9c1c"), Color("f8781a"), Color("dc4420")]
const DEEP := [Color("ffae1c"), Color("f98414"), Color("d43c22")]
const FACE_GOLD := [Color("fffa6a"), Color("ffd62a"), Color("ff8420")]
const TEAL := [Color("1c90ec"), Color("1270d0"), Color("0a32a4")]
const COBALT := [Color("1ea0ea"), Color("1060cc"), Color("0a2c98")]
const NAVY := [Color("2f74ff"), Color("1c46c4"), Color("0c1a80")]
const RIM := [Color("1c36b8"), Color("12248e"), Color("080f5c")]
# The dark backs of the crest.
const SPINE := [Color("1c38b8"), Color("12248e"), Color("080f5c")]
const WRAP := [Color("fffaea"), Color("ffe6bc"), Color("e08a8a")]
const LINEN := [Color("ffe9c6"), Color("ffcc94"), Color("d4788e")]
const LENS := [Color("6cf6ff"), Color("6cf6ff"), Color("22c4ff")]
const GLINT := [Color("ffffff"), Color("ffffff"), Color("d8ffff")]
const RUST := [Color("ff9a30"), Color("ff6a20"), Color("d02060")]

# A foot's loop in the run: (phase, x, y, pitch).
const SCISSOR := [
	Vector4(0.00, 0.21, 0.00, -0.20), Vector4(0.11, -0.18, 0.00, 0.05), Vector4(0.21, -0.55, 0.02, 0.95),
	Vector4(0.32, -0.88, 0.26, 1.80), Vector4(0.46, -0.80, 0.44, 2.20), Vector4(0.58, -0.40, 0.36, 2.00),
	Vector4(0.70, 0.12, 0.17, 0.50), Vector4(0.85, 0.46, 0.15, -0.30),
]
const SKIN := [AMBER, AMBER, GOLD, GOLD, HONEY]
const FAR_SKIN := [DEEP, DEEP, EMBER]
const TILTS := [0.0, 0.26, -0.10, -0.30, 0.12, -0.05, 0.32, -0.22]

const CREST := TRAIL
const FIN := TRAIL + 8
# Where each blade of the crest grows from the head, how far it lies back and how long a link is.
const SPRING := 16.0
const BLADES := [
	[Vector3(0.032, 0.158, 0.004), 0.42, 0.172],
	[Vector3(-0.018, 0.158, -0.008), 0.70, 0.196],
	[Vector3(-0.056, 0.130, 0.006), 0.95, 0.170],
	[Vector3(-0.074, 0.090, -0.006), 1.20, 0.135],
]

# How long his show on the podium takes before it starts over, and how long he lies there between two slaps.
const SHOW := 2.7
const MOPE := 2.4

# How far the crest lies back and the fins stand open, and where each is heading.
var _crest := 0.0
var _crest_to := 0.0
var _fins := 0.0
var _fins_to := 0.0
# How far the crest spreads into a fan facing the camera.
var _halo := 0.0
var _halo_to := 0.0
# The way each knee points when an act wants it somewhere odd, and how firmly.
var _knee: Array[Vector3] = [Vector3.RIGHT, Vector3.RIGHT]
var _knee_to: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _bent: Array[float] = [0.0, 0.0]
# How far the head is lifted clear of the arms.
var _raise := 0.0
var _raise_to := 0.0
# How far he's standing on his hands.
var _props := 0.0


func _init() -> void:
	mitt = GOLD
	super()
	glow_ink = Color("ffe45a")
	by_day = [Color("ffdc1a"), Color("f8b410"), Color("ee7416"), Color("fff28c")]
	by_night = by_day
	split = 0.5
	soft = 0.5
	hip = 0.052
	thigh = 0.355
	shin = 0.375
	ankle = 0.050
	toe = 0.125
	heel = 0.050
	loin = 0.060
	trunk = 0.105
	neck = Vector3(0.036, 0.250, 0)
	maw = 2.1
	crown += range(CREST, FIN)
	shoulder = Vector3(0, 0.130, 0.120)
	arm = 0.215
	fore = 0.225
	trigger = -1.0
	gait = 3.6
	fold = 1.35
	guard = -0.75
	saddle = Vector3(-0.44, -0.20, 0.0)
	# He hangs head down, so that's above him.
	porch = Vector3(0.50, 0.90, 0.0)
	for i: int in BLADES.size():
		var back: float = BLADES[i][1]
		var spike := Trail.new(CREST + i * 2, 2, HEAD, BLADES[i][0], Vector3(-sin(back), cos(back), 0), BLADES[i][2])
		spike.stiff = SPRING
		spike.weight = 3.0
		spike.drag = 4.5
		spike.loose = false
		trails.append(spike)


# --- Shape ---------------------------------------------------------------------------------------


func pieces() -> PackedInt32Array:
	var owners := super()
	owners[FIN] = RIBS
	owners[FIN + 1] = RIBS
	return owners


func build_mesh() -> ArrayMesh:
	var kit := mould(7)
	# Small, he is gold from crest to toe, and only the goggles are blue.
	kit.loud = [RIM, LENS, GLINT]
	kit.deep = [SPINE]
	for leg: int in 2:
		_leg(kit, THIGH + leg * 4, 1.0 - 2.0 * leg)
	kit.paint(NAVY)
	kit.skin(rows(kit, HIPS, [Vector4(-0.090, 0.040, 0.050, 0.050), Vector4(-0.030, 0.092, 0.088, 0.100), Vector4(0.040, 0.092, 0.070, 0.100)]) + rows(kit, WAIST, [Vector4(0.024, 0.076, 0.060, 0.090)]))
	kit.paint(WRAP)
	kit.skin(rows(kit, WAIST, [Vector4(0.010, 0.086, 0.070, 0.098), Vector4(0.046, 0.074, 0.062, 0.086)]))
	kit.paint(UNDER)
	kit.skin(rows(kit, WAIST, [Vector4(0.030, 0.056, 0.048, 0.070)], 8, PI / 8) + rows(kit, CHEST, [Vector4(0.024, 0.066, 0.056, 0.086)], 8, PI / 8), false, false)
	_wrap(kit, rows(kit, CHEST, [
		Vector4(0.004, 0.058, 0.050, 0.080), Vector4(0.040, 0.092, 0.070, 0.116), Vector4(0.096, 0.104, 0.082, 0.130),
		Vector4(0.150, 0.080, 0.076, 0.108), Vector4(0.184, 0.046, 0.050, 0.056)], 8, PI / 8), 0.006, SKIN, UNDER)
	for side: float in [1.0, -1.0]:
		# A sleeveless top: dark armholes round the shoulders, and a chest under it.
		kit.paint(NAVY)
		kit.on(CHEST, shoulder * Vector3(1, 1, side) + Vector3(0.018, -0.016, 0.0), Vector3(PI * 0.5 * side, 0, 0))
		kit.skin([kit.ring(-0.050, 0.092, 0.092, 0.092, 8, PI / 8), kit.ring(0.010, 0.084, 0.084, 0.084, 8, PI / 8), kit.ring(0.014, 0.050, 0.050, 0.050, 8, PI / 8)], false, false)
		kit.paint(UNDER)
		kit.on(CHEST)
		kit.hull([
			Vector3(0.062, 0.160, 0.014 * side), Vector3(0.056, 0.156, 0.080 * side), Vector3(0.108, 0.120, 0.010 * side), Vector3(0.094, 0.116, 0.088 * side),
			Vector3(0.112, 0.082, 0.012 * side), Vector3(0.096, 0.078, 0.094 * side), Vector3(0.076, 0.034, 0.022 * side), Vector3(0.068, 0.036, 0.080 * side)])
	for side: int in 2:
		_arm(kit, ARM + side * 4)
	_head(kit)
	kit.gloom = 0.0
	_blade(kit, 0, [0.084, 0.050, 0.022], GOLD, EMBER)
	_blade(kit, 1, [0.060, 0.044, 0.020], TEAL, SPINE)
	_blade(kit, 2, [0.056, 0.040, 0.019], COBALT, SPINE)
	_blade(kit, 3, [0.048, 0.034, 0.016], TEAL, SPINE)
	kit.gloom = 1.0
	kit.paint(COBALT)
	for i: int in 2:
		kit.on(FIN + i)
		kit.spike(kit.ring(-0.02, 0.060 - 0.008 * i, 0.054 - 0.008 * i, 0.020, 4), Vector3(0.026, 0.290 - 0.045 * i, 0))
	stumps(kit, 0.040, 0.058, 0.052, 0.036, 0.066, 0.048)
	return kit.build()


func _leg(kit: Facet, bone: int, side: float) -> void:
	var limb := rows(kit, bone, [
		Vector4(-0.070, 0.014, 0.050, 0.034), Vector4(-0.044, 0.026, 0.094, 0.060), Vector4(0.030, 0.054, 0.110, 0.080),
		Vector4(0.130, 0.094, 0.094, 0.080), Vector4(0.235, 0.082, 0.066, 0.063), Vector4(0.318, 0.056, 0.048, 0.049)], 6, PI / 12)
	limb += rows(kit, bone + 1, [Vector4(0.0, 0.056, 0.040, 0.047)], 6, PI / 12)
	limb += rows(kit, bone + 2, [
		Vector4(0.045, 0.050, 0.060, 0.047), Vector4(0.120, 0.044, 0.090, 0.056), Vector4(0.225, 0.034, 0.058, 0.041),
		Vector4(0.310, 0.026, 0.034, 0.030)], 6, PI / 12)
	_wrap(kit, limb, 0.008, SKIN if side > 0.0 else FAR_SKIN)
	_bandage(kit, bone + 2, [Vector4(0.250, 0.038, 0.054, 0.043), Vector4(0.286, 0.036, 0.047, 0.040), Vector4(0.318, 0.035, 0.042, 0.038), Vector4(0.352, 0.032, 0.036, 0.034)], PI / 12)
	kit.on(bone + 3, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, side))
	kit.paint(TEAL)
	kit.hull([
		Vector3(-0.030, 0.044, 0.024), Vector3(-0.030, 0.044, -0.024), Vector3(0.028, 0.048, 0.022), Vector3(0.028, 0.048, -0.022),
		Vector3(-0.044, -0.006, 0.019), Vector3(-0.044, -0.006, -0.019), Vector3(-0.036, -0.044, 0.022), Vector3(-0.036, -0.044, -0.022),
		Vector3(0.080, -0.006, 0.026), Vector3(0.080, -0.006, -0.026), Vector3(0.082, -0.046, 0.031), Vector3(0.082, -0.046, -0.031),
	])
	kit.paint(COBALT)
	kit.hull([
		Vector3(-0.050, -0.008, 0.012), Vector3(-0.050, -0.008, -0.012), Vector3(-0.054, -0.052, 0.015), Vector3(-0.054, -0.052, -0.015),
		Vector3(0.000, -0.034, 0.028), Vector3(0.000, -0.034, -0.028), Vector3(0.050, -0.052, 0.033), Vector3(0.050, -0.052, -0.033),
	])
	kit.paint(GOLD if side > 0.0 else DEEP)
	kit.hull([
		Vector3(0.036, 0.046, 0.018), Vector3(0.036, 0.046, -0.018), Vector3(0.064, 0.018, 0.022), Vector3(0.064, 0.018, -0.022),
		Vector3(0.034, -0.012, 0.031), Vector3(0.034, -0.012, -0.031), Vector3(0.066, -0.024, 0.034), Vector3(0.066, -0.024, -0.034),
	])
	kit.paint(NAVY)
	kit.hull([
		Vector3(0.074, -0.004, 0.028), Vector3(0.074, -0.004, -0.028), Vector3(0.070, -0.052, 0.035), Vector3(0.070, -0.052, -0.035),
		Vector3(0.152, -0.038, 0.008), Vector3(0.152, -0.038, -0.014), Vector3(0.148, -0.052, 0.010), Vector3(0.148, -0.052, -0.016),
	])


func _arm(kit: Facet, bone: int) -> void:
	kit.gloom = 0.25
	_wrap(kit, rows(kit, bone, [Vector4(-0.072, 0.034, 0.032, 0.036), Vector4(-0.036, 0.068, 0.064, 0.066), Vector4(0.024, 0.078, 0.070, 0.072), Vector4(0.078, 0.060, 0.054, 0.058), Vector4(0.112, 0.038, 0.036, 0.040)]), 0.007)
	var limb := rows(kit, bone, [Vector4(0.070, 0.046, 0.044, 0.046), Vector4(0.165, 0.038, 0.036, 0.038)])
	limb += rows(kit, bone + 1, [Vector4(0.0, 0.040, 0.036, 0.037)])
	limb += rows(kit, bone + 2, [Vector4(0.036, 0.046, 0.045, 0.046), Vector4(0.076, 0.052, 0.046, 0.050), Vector4(0.160, 0.032, 0.030, 0.032)])
	_wrap(kit, limb, 0.004)
	kit.paint(NAVY)
	kit.skin(rows(kit, bone, [Vector4(0.104, 0.052, 0.049, 0.052), Vector4(0.136, 0.048, 0.045, 0.048)]))
	_bandage(kit, bone + 2, [Vector4(0.106, 0.047, 0.043, 0.046), Vector4(0.142, 0.042, 0.038, 0.041), Vector4(0.178, 0.038, 0.035, 0.038), Vector4(0.214, 0.033, 0.031, 0.034)], PI / 6)
	if bone == OFF_ARM:
		kit.paint(COBALT)
		kit.on(bone + 2)
		kit.hull([
			Vector3(-0.020, 0.030, 0.0), Vector3(-0.020, 0.200, 0.012), Vector3(-0.020, 0.200, -0.012),
			Vector3(-0.076, 0.110, 0.0), Vector3(-0.040, 0.110, 0.014), Vector3(-0.040, 0.110, -0.014), Vector3(-0.104, 0.285, 0.0)])
	kit.paint(TEAL)
	kit.on(bone + 3)
	kit.hull([
		Vector3(0.024, -0.014, 0.022), Vector3(0.024, -0.014, -0.022), Vector3(-0.024, -0.014, 0.022), Vector3(-0.024, -0.014, -0.022),
		Vector3(0.036, 0.040, 0.016), Vector3(0.036, 0.040, -0.016), Vector3(-0.036, 0.040, 0.016), Vector3(-0.036, 0.040, -0.016),
		Vector3(0.0, 0.052, 0.016), Vector3(0.0, 0.052, -0.016),
	])
	for finger: Vector3 in [Vector3(0.026, 0.034, -0.50), Vector3(0.002, 0.044, 0.0), Vector3(-0.024, 0.034, 0.46), Vector3(0.026, 0.0, -1.20)]:
		var long := 0.066 if finger.z > -1.0 else 0.044
		kit.on(bone + 3, Vector3(finger.x, finger.y, 0), Vector3(0, 0, finger.z))
		kit.skin([kit.ring(-0.004, 0.015, 0.015, 0.013, 4), kit.ring(long * 0.6, 0.014, 0.014, 0.012, 4), kit.ring(long, 0.010, 0.010, 0.009, 4), kit.ring(long + 0.032, 0.002, 0.002, 0.002, 4)], false)
	kit.gloom = 1.0


# One blade of the crest: straight down its leading edge, the point swept back, bright in front of
# its ridge and dark behind.
func _blade(kit: Facet, which: int, wide: Array, front: Array, back: Array) -> void:
	var bone := CREST + which * 2
	var link: float = BLADES[which][2]
	kit.on(bone)
	var rings := [
		kit.ring(-0.034, wide[0], wide[0], wide[0] * 0.44, 4),
		kit.ring(link * 0.5, wide[1], wide[1], wide[1] * 0.40, 4, 0.0, Vector2(0.004, 0))]
	kit.on(bone + 1)
	rings.append(kit.ring(0.0, wide[2], wide[2], wide[2] * 0.40, 4, 0.0, Vector2(0.006, 0)))
	var tip := Vector3(0.018, link, 0)
	for side: int in 4:
		var next := (side + 1) % 4
		kit.paint(front if side in [1, 2] else back)
		for level: int in 2:
			var a: Facet.Ring = rings[level]
			var b: Facet.Ring = rings[level + 1]
			kit.tri(a.at[side], b.at[side], b.at[next], a.bone, b.bone, b.bone)
			kit.tri(a.at[side], b.at[next], a.at[next], a.bone, b.bone, a.bone)
		kit.tri(rings[2].at[side], tip, rings[2].at[next], bone + 1, bone + 1, bone + 1)


func _head(kit: Facet) -> void:
	kit.gloom = 0.0
	kit.paint(NAVY)
	kit.skin(rows(kit, CHEST, [Vector4(0.150, 0.046, 0.050, 0.050)]) + [_tilted(kit, HEAD, Vector3(-0.026, 0.036, 0), -0.95, 0.034, 0.038, 0.034)])
	kit.paint(FACE_GOLD, 0.08)
	kit.on(HEAD)
	kit.hull([
		Vector3(0.088, -0.008, 0.0), Vector3(0.012, 0.002, 0.034), Vector3(0.012, 0.002, -0.034),
		Vector3(-0.050, 0.030, 0.030), Vector3(-0.050, 0.030, -0.030), Vector3(0.078, 0.036, 0.034), Vector3(0.078, 0.036, -0.034),
		Vector3(0.104, 0.056, 0.010), Vector3(0.104, 0.056, -0.010), Vector3(0.092, 0.126, 0.034), Vector3(0.092, 0.126, -0.034),
		Vector3(0.000, 0.090, 0.062), Vector3(0.000, 0.090, -0.062), Vector3(-0.078, 0.084, 0.034), Vector3(-0.078, 0.084, -0.034),
		Vector3(0.052, 0.184, 0.024), Vector3(0.052, 0.184, -0.024), Vector3(-0.048, 0.170, 0.028), Vector3(-0.048, 0.170, -0.028),
	])
	# A shine on the forehead.
	kit.paint(GLINT, 0.6)
	kit.on(HEAD, Vector3(0.0025, 0.0017, 0))
	kit.facet(Vector3(0.084, 0.138, 0.029), Vector3(0.063, 0.168, 0.004), Vector3(0.056, 0.178, 0.022))
	kit.paint(COBALT)
	kit.on(HAT, Vector3(0.076, 0.132, -0.004), Vector3(0, 0, 0.26))
	kit.spike(kit.ring(0.0, 0.026, 0.026, 0.016, 4), Vector3(0.006, 0.150, 0))
	for side: float in [1.0, -1.0]:
		var turn := 0.28 * side
		kit.on(FACE, Vector3(0.078, 0.074, 0.046 * side), Vector3(0, -turn, -PI / 2))
		kit.paint(RIM)
		kit.skin([kit.ring(-0.030, 0.048, 0.048, 0.048, 10), kit.ring(0.022, 0.061, 0.061, 0.061, 10), kit.ring(0.030, 0.050, 0.050, 0.050, 10)], true, false)
		kit.paint(LENS, 0.85)
		kit.skin([kit.ring(0.026, 0.051, 0.051, 0.051, 10), kit.ring(0.036, 0.030, 0.030, 0.030, 10)], false)
		kit.paint(GLINT, 1.0)
		kit.facet(Vector3(-0.036, 0.038, 0.006), Vector3(-0.012, 0.040, 0.028), Vector3(-0.012, 0.040, 0.006))
		# The strap runs back to a round earpiece.
		kit.paint(NAVY)
		kit.on(HEAD, Vector3(0.020, 0.084, 0.056 * side), Vector3(0, 0.16 * side, 0.05))
		kit.box(Vector3(0.080, 0.028, 0.018))
		kit.on(HEAD, Vector3(-0.026, 0.070, 0.054 * side), Vector3(PI * 0.5 * side, 0, 0))
		kit.skin([kit.ring(-0.012, 0.036, 0.036, 0.036, 8), kit.ring(0.014, 0.036, 0.036, 0.036, 8)], false)
		kit.paint(GOLD)
		kit.skin([kit.ring(0.012, 0.027, 0.027, 0.027, 8), kit.ring(0.020, 0.020, 0.020, 0.020, 8)], false)
		kit.paint(RUST)
		kit.skin([kit.ring(0.018, 0.011, 0.011, 0.011, 6), kit.ring(0.026, 0.008, 0.008, 0.008, 6)], false)


static func _tilted(kit: Facet, bone: int, at: Vector3, turn: float, front: float, back: float, side: float) -> Facet.Ring:
	kit.on(bone, at, Vector3(0, 0, turn))
	return kit.ring(0.0, front, back, side, 6, PI / 6)


# Yellow skin with its corners knocked about and an ink picked for every facet, so it never lies flat.
static func _wrap(kit: Facet, rings: Array, rough: float, inks := SKIN, under := []) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = rings.size()
	for ring: Facet.Ring in rings:
		for i: int in ring.at.size():
			ring.at[i] += Vector3(dice.randf_range(-rough, rough), dice.randf_range(-rough, rough), dice.randf_range(-rough, rough))
	for level: int in rings.size() - 1:
		var a: Facet.Ring = rings[level]
		var b: Facet.Ring = rings[level + 1]
		for i: int in a.at.size():
			var j := (i + 1) % a.at.size()
			# He is always bent forward, so his front is his underside.
			var hidden := not under.is_empty() and a.at[i].x + a.at[j].x > 0.02
			kit.paint(under if hidden else inks[dice.randi() % inks.size()])
			if a.bone != b.bone or a.at[i].distance_squared_to(b.at[j]) < b.at[i].distance_squared_to(a.at[j]):
				kit.tri(a.at[i], b.at[i], b.at[j], a.bone, b.bone, b.bone)
				kit.paint(under if hidden else inks[dice.randi() % inks.size()])
				kit.tri(a.at[i], b.at[j], a.at[j], a.bone, b.bone, a.bone)
			else:
				kit.tri(a.at[i], b.at[i], a.at[j], a.bone, b.bone, a.bone)
				kit.paint(under if hidden else inks[dice.randi() % inks.size()])
				kit.tri(b.at[i], b.at[j], a.at[j], b.bone, b.bone, a.bone)


# Bandages: bands wound at a slant, one a shade darker.
static func _bandage(kit: Facet, bone: int, list: Array, turn: float) -> void:
	var rings := []
	for i: int in list.size():
		var row: Vector4 = list[i]
		kit.on(bone, Vector3(0, row.x, 0), Vector3(0, 0, 0.35 if i < list.size() - 1 else 0.0))
		rings.append(kit.ring(0.0, row.y, row.z, row.w, 6, turn))
	kit.skin(rings, true, true, [WRAP, LINEN, WRAP])


# A skull with the goggles still on. Both lenses are gone, and what looks out of them is out of its mind.
func grim(kit: Facet) -> void:
	_skull(kit, Vector3.ONE, [Vector3(0.108, -0.004, 0.052), Vector3(0.112, 0.050, 0.030), Vector3(0.098, 0.130, 0.040), Vector3(0.054, 0.190, 0.034),
		Vector3(-0.050, 0.176, 0.036), Vector3(0.0, 0.092, 0.070), Vector3(-0.082, 0.086, 0.040), Vector3(0.070, 0.036, 0.062), Vector3(0.030, 0.004, 0.052), Vector3(-0.050, 0.030, 0.034)],
		[Vector3(0.102, -0.030, 0.046), Vector3(0.096, -0.060, 0.030), Vector3(0.020, -0.020, 0.048), Vector3(0.030, -0.050, 0.036), Vector3(-0.030, 0.010, 0.044), Vector3(-0.026, -0.020, 0.036)])
	for side: float in [1.0, -1.0]:
		kit.on(FACE, Vector3(0.078, 0.074, 0.046 * side), Vector3(0, -0.28 * side, -PI / 2))
		kit.paint(HOLLOW, 1.0)
		kit.skin([kit.ring(0.034, 0.052, 0.052, 0.052, 10), kit.ring(0.041, 0.040, 0.040, 0.040, 10)])
		kit.paint(HOT, 1.0)
		var iris := 0.024 if side > 0.0 else 0.013
		kit.skin([kit.ring(0.036, iris, iris, iris, 6), kit.ring(0.048, iris, iris, iris, 6)])
	_cage(kit, [Vector4(0.004, 0.058, 0.050, 0.080), Vector4(0.040, 0.092, 0.070, 0.116), Vector4(0.096, 0.104, 0.082, 0.130), Vector4(0.150, 0.080, 0.076, 0.108)], 8, PI / 8, 1.10)


func cuff(kit: Facet) -> void:
	kit.paint(COBALT)
	for side: float in [1.0, -1.0]:
		kit.on(GUN + 1, Vector3(0, 0.30, 0), Vector3(0, 0, -0.9 * side))
		kit.spike(kit.ring(0.06, 0.05, 0.05, 0.02, 4), Vector3(0, 0.24, 0))


# --- Motion --------------------------------------------------------------------------------------


# Carries hips and feet up the picture, whichever way the body is turned.
func lift(by: float) -> void:
	var way := inside(Vector3(0, by, 0))
	for dial: int in [HIP_X, NEAR_X, FAR_X]:
		dials[dial] += way.x
		dials[dial + 1] += way.y


func idle() -> void:
	# Balanced on one leg and never quite still: little hops, quick looks and a flicking crest.
	var beat := clock * 12.6
	var bounce := 0.5 - 0.5 * cos(beat)
	var hop := pow(bounce, 3.0) * (0.5 + 0.5 * sin(beat * 0.5))
	var sway := sin(clock * 4.1)
	dials[TWIRL] = 0.5
	hips(-0.17, 0.645 + 0.012 * bounce + 0.018 * hop, 1.02 - 0.05 * bounce, 0.10)
	near_foot(0.225, 0.030 * hop, 0.040, 0.02 + 0.25 * hop)
	far_foot(-0.48 - 0.03 * bounce, 0.47 + 0.03 * sway, -0.11, 1.45)
	_knee_to[1] = Vector3(-0.10, -0.94, -0.30)
	sight(0.06 - 0.05 * bounce, 0.42 + 0.04 * bounce, 0.25, 0.36)
	fling(-1.30 - 0.09 * sway - 0.05 * bounce, -0.24 + 0.10 * sway, 0.05)
	_look()


# The crest hangs limp. That has to be said here, because run() wants it up every tick. His chest sits higher than the
# others'.
func haunt(walking: bool, aloft: bool, rear: float) -> void:
	super(walking, aloft, rear)
	dials[HIP_Y] -= 0.03
	_crest_to = 0.6


# idle() turns the far knee the odd way.
func slouch(aloft: bool) -> void:
	super(aloft)
	_knee_to.fill(Vector3.ZERO)


func run() -> void:
	# Nose first, spine level, arm swept back, and legs that open like scissors.
	var at := stride + 0.13
	var beat := cos(TAU * at)
	var way := 1.0 if speed >= 0 else -1.0
	dials[TWIRL] = 0.25
	hips(-0.145 - 0.045 * way, 0.67 + 0.030 * cos(2.0 * TAU * (at - 0.36)), 1.15 + 0.05 * way, -0.22 * beat)
	pace(SCISSOR, at, 0.050, -0.050, way)
	if way < 0:
		dials[NEAR_X] -= 0.20
		dials[FAR_X] -= 0.20
		dials[TOES] = PI
	sight(0.05, 0.40 + 0.08 * beat, 0.10 + 0.18 * beat, 0.45)
	fling(-1.73 + 0.07 * way - 0.12 * beat, 0.06, 0.10)
	_crest_to = 0.02


func leap() -> void:
	if speed < -2.0:
		_split()
		return
	# Out of the water like a dolphin: one long curve from toes to goggles, tipping over the top.
	var going := clampf(speed / 8.0, 0.0, 1.0)
	var over := 1.0 - clampf(rise / 16.0, 0.0, 1.0)
	var along := lerpf(0.30, 0.95, going) + 0.40 * over * going
	var wave := sin(clock * 16.0)
	hips(-0.13 * sin(along), 0.66 - 0.13 * cos(along), along)
	dials[TWIRL] = 0.25
	var trail := along + 0.46 + 0.08 * wave
	near_foot(dials[HIP_X] - 0.72 * sin(trail), dials[HIP_Y] - 0.72 * cos(trail) - ankle, 0.045, trail + 1.40)
	trail += 0.18 - 0.10 * wave
	far_foot(dials[HIP_X] - 0.71 * sin(trail), dials[HIP_Y] - 0.71 * cos(trail) - ankle, -0.045, trail + 1.40)
	sight(-0.36, 0.42, 0.15, 0.42, 0.25)
	fling(-1.95 - 0.10 * wave, -0.25, 0.12)
	_crest_to = 0.25
	_fins_to = 0.35


# Leaping away from the target: a full split, still leaning in to see how the shot went.
func _split() -> void:
	var wave := sin(clock * 16.0)
	var over := 1.0 - clampf(rise / 16.0, 0.0, 1.0)
	dials[TWIRL] = 0.25
	hips(-0.11, 0.58, 0.90)
	near_foot(-0.78, 0.58 + 0.12 * over + 0.04 * wave, 0.05, 3.05)
	far_foot(0.42, 0.02 + 0.10 * over - 0.04 * wave, -0.05, 0.95)
	sight(-0.10, 0.45, 0.10, 0.42, 0.25)
	fling(-2.05 - 0.08 * wave, -0.25, 0.12)
	_crest_to = 0.10
	_fins_to = 0.35


func fall() -> void:
	# Spread wide like a flying squirrel, back to the camera and every fin open.
	var shake := sin(clock * 27.0)
	var drift := sin(clock * 6.0)
	hips(-0.12, 0.63 + 0.01 * drift, 1.32, -0.90 + 0.06 * drift)
	near_foot(-0.62 + 0.02 * shake, 0.15, 0.22, 1.9)
	far_foot(-0.68, 0.77 - 0.02 * shake, -0.22, 2.7)
	dials[SPLAY] = 1.2
	sight(-0.10, 0.60, -0.85, 0.50)
	fling(0.62 + 0.04 * shake, 0.45, 0.25)
	_crest_to = -0.12
	_fins_to = 1.0


func flip() -> void:
	# A layout: stretched from fingers to toes and turned over backward.
	var t := clampf(since / 0.35, 0, 1)
	var way := 1.0 if speed > -1.0 else -1.0
	dials[SPIN] = -TAU * smoothstep(0.0, 1.0, t) * way
	dials[TWIRL] = 0.35
	hips(0.09, 0.42, -0.18)
	near_foot(-0.17, -0.30, 0.045, 1.75)
	far_foot(-0.25, -0.26, -0.045, 1.85)
	sight(-0.30, 0.42, 0.20, 0.35, 0.10)
	dials[NOD] = -0.45
	off(Vector3(-0.17, 0.39, 0.04), Vector3(1, 0, 0))
	lift(0.10)
	_crest_to = 0.45


func cling() -> void:
	# Head down like a gecko. The feet walk up the rock and the rest of the body comes along.
	var away := -grip
	var flat := (0.1875 - ankle) * grip
	var held := smoothstep(0.24, 0.32, maxf(climb, since))
	var step := lerpf(sin(since * 24.0), 1.0, held)
	var sway := sin(clock * 3.6)
	var lean := 2.46 + 0.06 * sway
	hips(0.10 * away, 0.77 + 0.02 * sway, lean if grip < 0 else TAU - lean, 0.0 if grip < 0 else PI)
	dials[TOES] = PI if grip < 0 else 0.0
	near_foot(flat, 1.14 + 0.19 * step, 0.10, -PI / 2)
	far_foot(flat, 1.12 - 0.19 * step, -0.08, -PI / 2)
	_knee_to[0] = Vector3(away * 0.8, 0.3, 0.5)
	_knee_to[1] = Vector3(away * 0.8, 0.3, -0.5)
	sight(-0.35 * away, 0.42, dials[YAW], 0.40)
	dials[COCK] = PI + 0.16 * sway
	_raise_to = 0.10 if grip < 0 else 0.17
	grab(-1, Vector3(0.075 * grip, 0.46 - 0.06 * step, 0.10 * away), Vector3(0, -1, 0.3))
	_crest_to = -0.30
	_fins_to = 0.6


func kick() -> void:
	# Feet first off the rock and over backward, bent like a bow.
	var t := clampf(since / 0.26, 0, 1)
	var way := 1.0 if speed >= 0 else -1.0
	dials[SPIN] = TAU * 0.86 * smoothstep(0.0, 1.0, t) * way
	dials[TOES] = PI if way > 0 else 0.0
	hips(-0.13 * way, 0.42, 0.20 * way, PI if way > 0 else 0.0)
	near_foot(0.22 * way, -0.10, 0.05, 1.5)
	far_foot(0.10 * way, -0.16, -0.05, 1.5)
	sight(0.50 * way, 0.42, dials[YAW], 0.35, 0.0)
	dials[NOD] = 0.7 * way
	off(Vector3(0.30 * way, 0.31, 0.04), Vector3(-way, 0.4, 0))
	lift(0.10)
	_crest_to = 0.3


func dash() -> void:
	# A cat's pounce, both heels up behind him.
	var flutter := sin(clock * 40.0) * 0.02
	dials[STRETCH] = 0.10 * exp(-since * 14.0)
	hips(0, 0, 0.0)
	torso(-0.05, -0.45, -0.30)
	head(-1.05, 0.40)
	var at := soar()
	near_foot(at.x - 0.38 + flutter, at.y - 0.42, 0.04, 1.55)
	far_foot(at.x - 0.22 - flutter, at.y - 0.60, -0.04, 1.2)
	swing_gun(-0.60, -0.10, 0.15)
	_raise_to = 0.03
	_crest_to = 0.42
	_fins_to = -1.0
	# Or the wind lays his crest flat along his back.
	for i: int in BLADES.size():
		trails[i].stiff = 70.0


func lunge() -> void:
	# Off the floor with it, one knee under his chest and the other leg straight out behind.
	var at := lerpf(-0.50, -0.42, smoothstep(0.0, 0.12, since))
	hips(at, 0.40, 0.95)
	torso(0.0, 1.20)
	head(0.0, 0.40)
	near_foot(at + 0.10, 0.10, 0.04, 0.9)
	far_foot(at - 0.68, 0.34, -0.04, 1.5)
	swing_off(-1.5, -0.2, 0.30)
	thrust()
	_raise_to = 0.03
	_crest_to = 0.42
	_fins_to = -1.0
	for i: int in BLADES.size():
		trails[i].stiff = 70.0


func tuck() -> void:
	# One whole backflip, holding on to his boots.
	dials[SPIN] = -TAU * smoothstep(0.0, 0.16, since)
	hips(-0.05, 0.48, 0.30)
	stomp(-0.02)
	duck()
	torso(0.7, 0.2)
	head(0.6, 0.35)
	swing_gun(0.9, 0.8, 0.1)
	grab(-1, Vector3(-0.10, 0.48, 0.20), Vector3(-0.6, -0.2, 1.0))
	_crest_to = 0.42
	_fins_to = -1.0


func boots() -> void:
	# A dart: heels first, palms together, crest and fins wide open.
	var shake := sin(clock * 38.0) * 0.012
	hips(0, 0.62, 0, 0.35)
	stomp(-0.09, shake)
	torso(0, 0.2)
	head(0.30, 0.35)
	gun(Vector3(0.02, 0.43, 0.06), Vector3(0, 0, -1))
	off(Vector3(0.02, 0.435, -0.02), Vector3(0, 0, 1))
	_crest_to = -0.4
	_fins_to = 1.0


func perch() -> void:
	# Arms up, like he meant it.
	var up := bounce()
	hips(-0.02, lerpf(0.40, 0.56, up), lerpf(0.45, -0.05, up), 0.5)
	torso(lerpf(0.35, -0.15, up), 0.3)
	head(lerpf(0.4, -0.3, up), 0.4)
	swing_gun(lerpf(1.2, 2.6, up), lerpf(0.6, 0.1, up), 0.4)
	swing_off(lerpf(-1.2, -2.6, up), lerpf(-0.6, -0.1, up), 0.4)
	_fins_to = 1.0
	_crest_to = -0.3


func kneel() -> void:
	# Caught himself on one knee and one hand. His other arm still thinks it went well.
	var alas := smoothstep(0.08, 0.20, since)
	hips(-0.10, 0.34, 0.20, 0.3)
	near_foot(-0.48, 0, 0.10, 1.3)
	far_foot(0.32, 0, -0.10, 0)
	slump()
	torso(lerpf(0.25, 0.60, alas), 0.3)
	head(lerpf(0.10, 1.05, alas), 0.42)
	grab(-1, Vector3(0.20, 0.09, 0.24), Vector3(-0.8, 0.8, 0.5))
	swing_gun(lerpf(-2.4, -0.4, alas), -0.2, 0.2)
	_crest_to = lerpf(0.2, -0.7, alas)


func hold() -> void:
	# Thrown on his backside with all four paws on it, like a monkey with a coconut, and up again behind it.
	hips(-0.26 + 0.06 * maxf(0.0, aim.y), 0.17, -0.30)
	torso(0.30, -0.1)
	head(-0.25, 0.50)
	near_foot(0.34, 0.05, 0.16, -0.9)
	far_foot(0.46, 0.16, -0.12, -0.9)
	var driven := dials.duplicate()
	hips(-0.38, 0.34, 0.70)
	torso(0.0, -0.1)
	head(-0.05, 0.50)
	near_foot(-0.95, 0, 0.10, 1.0)
	far_foot(-0.25, 0, -0.10, 0.5)
	brace(driven)
	clasp(Vector3(-0.27, 0.18, 0.10), Vector3(-0.27, -0.17, -0.04))
	_crest_to = lerpf(-0.3, 0.3, shove())
	_fins_to = 1.0


func slide() -> void:
	var shake := sin(clock * 44.0) * 0.008
	if speed >= 0:
		# Into the splits and along the floor on both legs, one arm up for the crowd.
		hips(-0.11, 0.19 + shake, 0.72)
		near_foot(0.65, 0.02 + shake, 0.06, -0.45)
		far_foot(-0.82, 0.02 - shake, -0.06, 2.8)
		fling(-2.08 + 0.12 * sin(clock * 21.0), -0.20, 0.15)
	else:
		# Skidding away backward, fingers dragging to a stop.
		hips(-0.20, 0.32 + shake, 1.15)
		near_foot(-0.44, 0.0, 0.10, 0.9)
		far_foot(0.50, 0.02 + shake, -0.10, -0.30)
		dials[SPLAY] = 1.0
		grab(-1, Vector3(0.24, 0.10, 0.24), Vector3(-0.8, 0.8, 0.5))
	sight(0.10, 0.65, 0.20, 0.45)
	_crest_to = 0.30 if speed >= 0 else -0.30


func drop() -> void:
	# Straight down on the nose, with the face turning out as it goes.
	dials[SPIN] = PI
	dials[TWIRL] = PI + 0.15 - 0.75 * smoothstep(0.0, 0.26, since)
	hips(0.0, 0.23, 0.0)
	near_foot(0.0, -0.53, 0.035, 1.5)
	far_foot(0.16, -0.23, -0.04, 1.4)
	sight(0.0, 0.85, 0.0, 0.0, 0.0)
	head(-0.35, 0.0, 0.0)
	off(Vector3(-0.22, -0.34, 0.10), Vector3(-1, 0, 0.3))
	_crest_to = 0.2


func launch() -> void:
	# A pirouette, straight up.
	dials[TWIRL] = 0.4 + since * 19.0
	hips(0.0, 0.54, 0.0)
	near_foot(0.0, -0.22, 0.03, 1.5)
	far_foot(0.10, 0.12, 0.0, 1.5)
	dials[SPLAY] = 1.0
	sight(-0.05, 0.42, 0.0, 0.0, 0.0)
	off(Vector3(0.02, 0.435, 0.02), Vector3(0, 0, 1))
	_crest_to = 0.35


func land() -> void:
	# Down on all threes, wide and low, crest thrown forward.
	var press := exp(-since * 8.0) * thud
	dials[TWIRL] = 0.25
	hips(-0.17, lerpf(0.52, 0.29, press), 1.24)
	near_foot(-0.86, 0.0, 0.10, 1.05)
	far_foot(-0.04, 0.0, -0.12, 0.0)
	sight(0.04 + 0.06 * press, 0.42, 0.05, 0.42)
	grab(-1, Vector3(0.40, 0.11, 0.24), Vector3(-0.8, 0.8, 0.5))
	_crest_to = -0.55 * press


func hurt() -> void:
	# Punched in the belly: the hips lead and everything else is left behind.
	dials[SPIN] = -since * 9.0
	hips(-0.10, 0.55, 0.72)
	near_foot(0.46, 0.04, 0.06, 0.66)
	far_foot(0.51, 0.20, -0.06, 0.42)
	torso(0.30, 0.2)
	head(1.05, 0.35)
	swing_gun(1.42, 0.15, 0.1)
	swing_off(1.10, 0.15, 0.2)
	lift(0.10)
	_crest_to = -0.5


func flung() -> void:
	# Best seat in the house: into the splits and round like a propeller, legs swapping sides, one arm up.
	var swap := clampf(1.6 * cos(clock * 11.0), -1.0, 1.0)
	wheel(-2.2)
	dials[TWIRL] = 0.35
	hips(0.0, 0.48, 0.0)
	legs(-1.45 * swap, 1.45 * swap, Vector2.ONE * 0.66, 0.9)
	sight(-0.25, 0.90, 0.60, 0.35, 0.0)
	dials[NOD] = -0.45
	swing_off(-2.90 - 0.25 * swap, -0.10, 0.20)
	_crest_to = 0.50
	_fins_to = 1.0


func hang() -> void:
	# Everyone else is flailing. This is the first peace and quiet all day.
	var breath := sin(clock * 2.4)
	dials[TWIRL] = 1.25
	dials[SPIN] = -PI * smoothstep(0.1, 1.8, since)
	hips(-0.06, 0.38 + 0.13 * cos(dials[SPIN]) + 0.020 * breath, 0.0)
	near_foot(0.16, dials[HIP_Y] - 0.13, -0.10, 0.4)
	far_foot(0.22, dials[HIP_Y] - 0.11, 0.10, 0.4)
	_knee_to[0] = Vector3(0.25, -0.12, 1.0)
	_knee_to[1] = Vector3(0.25, -0.12, -1.0)
	sight(0.0, 0.30, 0.0, 0.0, 0.1)
	grab(KNEE, Vector3(0.05, 0.03, 0.0), Vector3(-0.6, -0.2, 1.0))
	_halo_to = 1.0


func win() -> void:
	# Upside down, applauding with both feet.
	var clap := 0.5 + 0.5 * cos(clock * 10.0)
	var wide := 0.05 + 0.60 * clap
	dials[TWIRL] = 1.15
	hips(0.0, 0.875, PI, PI)
	near_foot(0.02, 1.385 - 0.10 * clap, -wide, -1.6)
	far_foot(0.02, 1.385 - 0.10 * clap, wide, -1.6)
	torso(0.0)
	head(PI + 0.12, PI, 0.0)
	_props = 1.0
	_halo_to = 1.0


func boast() -> void:
	# Over onto his hands, applause from both feet, once round, and back up.
	var now := fposmod(since, SHOW)
	var up := _during(now, 0.0, 0.36, 2.0, 2.3)
	var clap := 0.5 + 0.5 * cos(now * 17.0)
	var wide := 0.05 + 0.60 * clap
	var lean := PI * up
	var high := lerpf(0.66, 0.875, up) - 0.16 * sin(PI * up)
	var leg := lerpf(0.66, 0.51 - 0.10 * clap, up)
	var yaw := lerpf(0.5, PI, up)
	dials[TWIRL] = 1.15 * up + TAU * smoothstep(1.30, 1.95, now)
	hips(0.0, high, lean, yaw)
	# His knees go over with him.
	_knee_to.fill(_frame(lean, yaw, 0.0) * Vector3.RIGHT)
	near_foot(-sin(lean) * leg + 0.02 * up, high - cos(lean) * leg, lerpf(hip, -wide, up), -1.6 * up)
	far_foot(-sin(lean) * leg + 0.02 * up, high - cos(lean) * leg, lerpf(-hip, wide, up), -1.6 * up)
	torso(0.0)
	head((PI + 0.12) * up, lerpf(0.85, PI, up), 0.0)
	swing_gun(2.6, 0.2, 0.4)
	swing_off(-2.6, -0.2, 0.4)
	_props = up
	_halo_to = up


func sulk() -> void:
	# Flat on his face with his bottom in the air. A long sigh, then two slaps on the rock.
	var now := fposmod(since, MOPE)
	var sigh := _during(now, 0.75, 1.45, 1.50, 1.66)
	var slap := maxf(0.0, sin(TAU * (now - 1.8) / 0.3)) if now > 1.8 else 0.0
	hips(-0.10, 0.36 + 0.05 * sigh, 2.1 - 0.06 * sigh, 0.15)
	near_foot(-0.42, 0.0, 0.10, 1.3)
	far_foot(-0.40, 0.0, -0.10, 1.3)
	torso(0.0, 0.1)
	head(1.45 - 0.15 * sigh, 0.35)
	swing_gun(-1.35, 0.0, 0.15)
	swing_off(1.19 + 0.75 * slap, 0.0, 0.1)
	_crest_to = -0.7 + 0.5 * sigh


# Quick looks about, held between times, the way a bird does it. The crest flicks with each.
func _look() -> void:
	var at := clock * 1.7
	var now := fposmod(at, 1.0)
	var snap := smoothstep(0.0, 0.16, now)
	var tilt: float = lerpf(TILTS[int(at) % TILTS.size()], TILTS[(int(at) + 1) % TILTS.size()], snap)
	dials[COCK] += tilt
	dials[GAZE] += 0.6 * tilt
	_crest_to = -0.35 * sin(PI * minf(1.0, now * 3.0))


# Whatever knee an act turned out goes back under him, because these legs are for standing on.
func cock(by: float, strain: float, footing: Footing) -> void:
	super(by, strain, footing)
	if footing not in [Footing.BUSY, Footing.WALLED]:
		_knee_to.fill(Vector3.ZERO)


func solve(planted: bool) -> void:
	# Folded over, the head juts out low in front. Upright, it sits back on the shoulders.
	var up := smoothstep(0.55, 1.0, cos(dials[LEAN] + dials[BEND]))
	neck = Vector3(0.095, 0.235, 0).lerp(Vector3(0.030, 0.205, 0), up) - Vector3(_raise, 0, 0)
	super(planted)
	for leg: int in 2:
		if _bent[leg] < 0.01:
			continue
		var side := 1.0 - 2.0 * leg
		var bone := THIGH + leg * 4
		var sole := bones[bone + 3]
		var usual := Basis(Vector3.UP, -dials[TOES]) * Vector3(1, 0.12, dials[SPLAY] * side)
		_limb(bone, bones[HIPS] * Vector3(0, 0, hip * side), sole.origin, usual.lerp(_knee[leg], _bent[leg]), thigh, shin)
		bones[bone + 3].basis = sole.basis


func carry() -> void:
	# The crest shows its broad side however far the face turns.
	var turned := dials[TWIRL] + dials[GAZE]
	var broad := 0.6 * sin(2.0 * turned)
	for i: int in BLADES.size():
		var back: float = BLADES[i][1] + _crest * (0.7 + 0.3 * i)
		var fan := lerpf(0.74 * i - 1.11, 0.54 * i - 0.26, _props)
		var way := Basis(Vector3.UP, broad) * Vector3(-sin(back), cos(back), 0)
		trails[i].rest = way.slerp(Basis(Vector3.UP, turned) * Vector3(sin(fan), cos(fan), 0), _halo)
		trails[i].face = lerpf(broad, turned, _halo)
	for i: int in 2:
		var at := bones[CHEST] * Vector3(-0.062, 0.030 - 0.105 * i, 0)
		var out := lerpf(2.05, 1.45 + 0.35 * i, _fins) if _fins > 0.0 else lerpf(2.05, 3.05, -_fins)
		# They make room for a hero's device.
		bones[FIN + i] = Transform3D(bones[CHEST].basis * Basis(Vector3.BACK, out - 0.20) * Basis.from_scale(Vector3.ONE * (0.001 if suit else 1.0)), at)
	if _props > 0.0:
		for side: float in [trigger, -trigger]:
			_place(GUN_X if side == trigger else OFF_X, side, Vector3(0.05, 0.12, -0.17 * side), Vector3(-1, 0, -side), _props)
		sighted = false
	_props = 0.0


func fuss(dt: float) -> void:
	var soon := 1.0 - exp(-20.0 * dt)
	_crest = lerpf(_crest, _crest_to - 0.25 * jolt, soon)
	_fins = lerpf(_fins, _fins_to, soon)
	_halo = lerpf(_halo, _halo_to, soon)
	_halo_to = 0.0
	_raise = lerpf(_raise, _raise_to, soon)
	_crest_to = 0.0
	_fins_to = 0.0
	_raise_to = 0.0
	for i: int in BLADES.size():
		trails[i].stiff = SPRING
	for leg: int in 2:
		var odd := _knee_to[leg] != Vector3.ZERO
		_bent[leg] = lerpf(_bent[leg], 1.0 if odd else 0.0, soon)
		if odd:
			_knee[leg] = _knee[leg].lerp(_knee_to[leg], soon)
		_knee_to[leg] = Vector3.ZERO
	# Fingers that can't keep still.
	var stir := 1.0 + 0.14 * sin(clock * 29.0)
	bones[OFF_HAND].basis *= Basis(Vector3.BACK, 0.10 * sin(clock * 13.0)) * Basis.from_scale(Vector3(stir, 1, 1))


func alone(coiled: float, leaping: bool, _dizzy: bool) -> void:
	if coiled > 0.0 or leaping:
		_crest_to = 0.42 if leaping else -0.35 * coiled


# Goggles knocked askew.
func wreck() -> void:
	bones[FACE] *= Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0.008, 0.030, 0.0))


# The same, for as long as it walks.
func rot() -> void:
	wreck()
