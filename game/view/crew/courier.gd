extends "res://game/view/crew/physique.gd"

# P1, the courier: lean and always late. Long-billed cap, headset, a satchel and a scarf longer
# than they are. Runs like a sprinter with one hand on the bag, so the far arm does the shooting.

const MINT := [Color("d2ffb4"), Color("3fe08c"), Color("0b34ac")]
const LEAF := [Color("86ff4c"), Color("16bc64"), Color("0a309e")]
const LIME := [Color("8aff4a"), Color("34dc58"), Color("087e78")]
const SILK := [Color("96ff50"), Color("48e45c"), Color("0fa872")]
const TEAL := [Color("44f29a"), Color("069a90"), Color("0c1e9c")]
const DEEP := [Color("18b8a4"), Color("0b62ac"), Color("0c1a8c")]
const SKIN := [Color("a8ffc4"), Color("24cf94"), Color("0c3cb0")]
const GLOVE := [Color("f2fff4"), Color("6cecbc"), Color("1c50cc")]
const MITTEN := [Color("dcffd0"), Color("4cec9c"), Color("0a8a90")]
const WHITE := [Color("ffffff"), Color("d6f0ff"), Color("7aa0ff")]
const SUN := [Color("c4ff8a"), Color("74f060"), Color("12a070")]
const VISOR := [Color("ffe04a"), Color("ff9c1e"), Color("ff5230")]
const NAVY := [Color("2f7dff"), Color("1a3ccc"), Color("0c1684")]
const UNDER := [Color("54ea66"), Color("18b870"), Color("0a62a0")]
const SPRINT := [
	Vector4(0.00, 0.38, 0.01, -0.28), Vector4(0.15, -0.03, 0.00, 0.00), Vector4(0.30, -0.50, 0.04, 0.95),
	Vector4(0.42, -0.70, 0.23, 1.55), Vector4(0.58, -0.40, 0.46, 1.60), Vector4(0.74, 0.22, 0.40, 0.55),
	Vector4(0.88, 0.52, 0.19, -0.15),
]
const BIG := 1.08
const SLUNG := Vector3(-0.185, 0.040, 0.115)
const ELBOW_UP := Vector3(-0.7, 1.0, 0.15)
const SCARF := TRAIL
const TAIL := TRAIL + 6
const BAG := TRAIL + 10
# How long his show on the podium takes before it starts over, and when in it his cap is in the air.
const SHOW := 2.7
const TOSS := Vector2(1.20, 2.15)
# The same for his fit, when he stamps on that cap this many times, and how long each takes.
const FIT := 3.8
const STAMPS := 3
const STAMP := 0.30

# Where the satchel's handle hangs from the hips, and where it is now.
var _slung := SLUNG
var _hook := SLUNG
var _swing := 0.0
var _swinging := 0.0
# How far along its flight his cap is, how far down on the ground and how flat. At 0 it's on his head. And how firmly
# he has it by the bill, or his bare head in both hands.
var _flown := 0.0
var _floored := 0.0
var _crushed := 0.0
var _clutch := 0.0
var _rue := 0.0


func _init() -> void:
	mitt = MITTEN
	super()
	by_day = [Color("53ffa8"), Color("2fc47c"), Color("10b297"), Color("9effcc")]
	by_night = by_day
	split = 0.5
	soft = 0.5
	glow_ink = Color("9dffcf")
	hip = 0.058
	thigh = 0.355
	shin = 0.375
	ankle = 0.060
	toe = 0.130
	heel = 0.066
	loin = 0.065
	gait = 3.2
	fold = 1.35
	guard = 1.25
	arm = 0.208
	fore = 0.194
	trigger = -1.0
	neck = Vector3(0.056, 0.166, 0)

	shoulder = Vector3(-0.004, 0.122, 0.128)
	# The scarf passes behind it.
	saddle = Vector3(-0.34, 0.12, 0.06)
	var long := Trail.new(SCARF, 6, HEAD, Vector3(-0.052, 0.022, 0.010), Vector3(-1, 0.10, 0), 0.150)
	long.flutter = 1.1
	long.sweep = 3.6
	long.arc = 2.2
	long.buoy = 0.7
	long.drag = 8.0
	long.weight = 9.0
	var short := Trail.new(TAIL, 4, CHEST, Vector3(-0.056, 0.160, -0.030), Vector3(-1, -0.2, 0), 0.115)
	short.flutter = 1.6
	short.sweep = 1.8
	short.arc = 1.0
	short.buoy = 0.7
	short.drag = 7.0
	short.weight = 13.0
	trails = [long, short]


# --- Shape ---------------------------------------------------------------------------------------


# The cap counts, its bill doesn't.
func skull(boxes: Array) -> AABB:
	var face := super(boxes)
	var cap: AABB = boxes[HAT]
	return face.merge(AABB(Vector3(face.position.x, cap.position.y, face.position.z), Vector3(face.size.x, cap.size.y, face.size.z)))


func build_mesh() -> ArrayMesh:
	var kit := mould(11)
	kit.loud = [LIME, SILK, UNDER, GLOVE]
	for leg: int in 2:
		_leg(kit, THIGH + leg * 4, 1.0 - 2.0 * leg)
	kit.paint(LEAF)
	kit.skin(rows(kit, HIPS, [Vector4(-0.090, 0.040, 0.044, 0.056), Vector4(-0.02, 0.076, 0.084, 0.098), Vector4(0.040, 0.062, 0.062, 0.084)]))
	kit.paint(WHITE)
	kit.skin(rows(kit, HIPS, [Vector4(0.028, 0.071, 0.073, 0.095), Vector4(0.052, 0.068, 0.070, 0.091)]))
	kit.paint(MINT)
	var trunk_rings := rows(kit, HIPS, [Vector4(0.045, 0.060, 0.060, 0.080)])
	trunk_rings += rows(kit, WAIST, [Vector4(0.0, 0.058, 0.052, 0.075)])
	trunk_rings += rows(kit, CHEST, [Vector4(0.0, 0.080, 0.064, 0.102), Vector4(0.075, 0.108, 0.082, 0.136), Vector4(0.138, 0.082, 0.076, 0.118), Vector4(0.176, 0.038, 0.046, 0.050)])
	kit.skin(trunk_rings)
	_strap(kit)
	for side: int in 2:
		_arm(kit, ARM + side * 4)
	_head(kit)
	_bag(kit)
	kit.gloom = 1.0
	kit.paint(LIME)
	kit.on(CHEST, Vector3(-0.004, 0.164, 0), Vector3(0, 0, -0.14))
	kit.skin([kit.ring(-0.030, 0.056, 0.064, 0.068, 7), kit.ring(-0.002, 0.080, 0.084, 0.084, 7), kit.ring(0.026, 0.056, 0.060, 0.062, 7)])
	kit.grain = 0.09

	ribbon(kit, trails[0], [0.020, 0.030, 0.052, 0.084, 0.108, 0.116, 0.100], 0.42, SILK, UNDER, 0.62)
	ribbon(kit, trails[1], [0.018, 0.034, 0.050, 0.050, 0.0], 0.32, LIME, UNDER)
	stumps(kit, 0.042, 0.062, 0.050, 0.038, 0.062, 0.050)
	return kit.build()


func _leg(kit: Facet, bone: int, side: float) -> void:
	kit.paint(TEAL)
	var limb := rows(kit, bone, [Vector4(0.0, 0.080, 0.086, 0.068), Vector4(0.13, 0.082, 0.080, 0.067), Vector4(0.285, 0.057, 0.050, 0.049)])
	limb += rows(kit, bone + 1, [Vector4(0.0, 0.045, 0.043, 0.048)])
	limb += rows(kit, bone + 2, [Vector4(0.055, 0.047, 0.062, 0.046), Vector4(0.145, 0.043, 0.072, 0.050), Vector4(0.275, 0.030, 0.041, 0.035), Vector4(0.362, 0.028, 0.032, 0.030)])
	kit.skin(limb)
	kit.paint(LEAF)
	var cut := rows(kit, bone, [Vector4(-0.055, 0.074, 0.076, 0.060), Vector4(0.015, 0.093, 0.094, 0.076)])
	kit.on(bone, Vector3.ZERO, Vector3(0, 0, -0.34))
	cut.append(kit.ring(0.116, 0.100, 0.116, 0.086, 6, PI / 6))
	kit.skin(cut)
	kit.paint(SUN)
	kit.skin(rows(kit, bone + 2, [Vector4(0.278, 0.040, 0.048, 0.043), Vector4(0.348, 0.049, 0.053, 0.049)]))
	# A high-top with a thick white sole.
	kit.on(bone + 3, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, side))
	kit.paint(LEAF)
	kit.hull([
		Vector3(-0.052, 0.034, 0.034), Vector3(-0.052, 0.034, -0.034), Vector3(0.036, 0.040, 0.032), Vector3(0.036, 0.040, -0.032),
		Vector3(-0.068, -0.030, 0.038), Vector3(-0.068, -0.030, -0.038), Vector3(0.076, 0.006, 0.036), Vector3(0.076, 0.006, -0.036),
		Vector3(0.136, -0.022, 0.028), Vector3(0.136, -0.022, -0.032), Vector3(0.088, -0.034, 0.045), Vector3(0.088, -0.034, -0.044),
	])
	kit.paint(WHITE)
	kit.hull([
		Vector3(-0.076, -0.028, 0.040), Vector3(-0.076, -0.028, -0.040), Vector3(-0.068, -0.061, 0.040), Vector3(-0.068, -0.061, -0.040),
		Vector3(0.092, -0.028, 0.050), Vector3(0.092, -0.028, -0.048), Vector3(0.092, -0.061, 0.048), Vector3(0.092, -0.061, -0.046),
		Vector3(0.152, -0.020, 0.026), Vector3(0.152, -0.020, -0.030), Vector3(0.134, -0.061, 0.025), Vector3(0.134, -0.061, -0.028),
	])


func _arm(kit: Facet, bone: int) -> void:
	# The shooting arm is the far one, and it must never sink into the dark.
	kit.gloom = 0.25
	kit.paint(TEAL)
	var limb := rows(kit, bone, [Vector4(0.06, 0.044, 0.042, 0.043), Vector4(0.15, 0.037, 0.035, 0.037)])
	limb += rows(kit, bone + 1, [Vector4(0.0, 0.041, 0.035, 0.037)])
	limb += rows(kit, bone + 2, [Vector4(0.04, 0.042, 0.041, 0.042), Vector4(0.09, 0.044, 0.040, 0.044), Vector4(0.165, 0.031, 0.031, 0.033)])
	kit.skin(limb)
	kit.paint(MINT)
	kit.skin(rows(kit, bone, [Vector4(-0.050, 0.026, 0.026, 0.030), Vector4(-0.016, 0.056, 0.052, 0.055), Vector4(0.040, 0.062, 0.056, 0.060), Vector4(0.088, 0.055, 0.051, 0.055)]))
	kit.paint(SUN)
	kit.skin(rows(kit, bone, [Vector4(0.080, 0.062, 0.057, 0.061), Vector4(0.110, 0.058, 0.054, 0.058)]))
	kit.paint(NAVY)
	kit.skin(rows(kit, bone + 2, [Vector4(0.100, 0.050, 0.047, 0.050), Vector4(0.165, 0.039, 0.037, 0.041)]))
	kit.paint(GLOVE)
	_fist(kit, bone + 3, 1.30)
	kit.gloom = 1.0


# Over the far shoulder, across the chest and down to the satchel.
func _strap(kit: Facet) -> void:
	kit.paint(NAVY)
	kit.on(0)
	var path := [
		[CHEST, Vector3(-0.030, 0.166, -0.070), Vector3(-0.062, 0.156, -0.076)],
		[CHEST, Vector3(0.080, 0.146, -0.040), Vector3(0.068, 0.120, -0.076)],
		[CHEST, Vector3(0.126, 0.074, 0.010), Vector3(0.122, 0.040, -0.024)],
		[CHEST, Vector3(0.092, 0.010, 0.074), Vector3(0.086, -0.024, 0.050)],
		[CHEST, Vector3(0.020, -0.004, 0.108), Vector3(0.010, -0.038, 0.092)],
		[BAG, Vector3(0.104, -0.036, 0.004), Vector3(0.112, -0.070, 0.004)],
	]
	for i: int in path.size() - 1:
		var a: Array = path[i]
		var b: Array = path[i + 1]
		kit.tri(a[2], a[1], b[1], a[0], a[0], b[0])
		kit.tri(a[2], b[1], b[2], a[0], b[0], b[0])


func _head(kit: Facet) -> void:
	var size := Vector3.ONE * BIG
	kit.gloom = 0.0
	kit.paint(SKIN, 0.12)
	kit.skin(rows(kit, CHEST, [Vector4(0.15, 0.036, 0.040, 0.038)]) + rows(kit, HEAD, [Vector4(0.03, 0.032, 0.040, 0.034)]))
	kit.on(HEAD, Vector3.ZERO, Vector3.ZERO, size)
	kit.hull([
		Vector3(0.066, 0.000, 0.017), Vector3(0.066, 0.000, -0.017), Vector3(0.002, 0.012, 0.047), Vector3(0.002, 0.012, -0.047),
		Vector3(-0.048, 0.030, 0.032), Vector3(-0.048, 0.030, -0.032), Vector3(0.062, 0.052, 0.046), Vector3(0.062, 0.052, -0.046),
		Vector3(0.082, 0.028, 0.015), Vector3(0.082, 0.028, -0.015), Vector3(0.074, 0.110, 0.044), Vector3(0.074, 0.110, -0.044),
		Vector3(0.008, 0.110, 0.066), Vector3(0.008, 0.110, -0.066), Vector3(-0.070, 0.105, 0.040), Vector3(-0.070, 0.105, -0.040),
	])
	# Under the cap he's as bald as an egg.
	kit.skin([kit.ring(0.105, 0.066, 0.070, 0.058, 8), kit.ring(0.140, 0.060, 0.064, 0.052, 8), kit.ring(0.165, 0.040, 0.046, 0.034, 8)])
	kit.hull([Vector3(0.076, 0.078, 0.010), Vector3(0.076, 0.078, -0.010), Vector3(0.106, 0.050, 0.0), Vector3(0.074, 0.044, 0.015), Vector3(0.074, 0.044, -0.015)])
	kit.paint(VISOR, 0.55)
	kit.on(HEAD, Vector3(0.010, 0.080, 0) * BIG, Vector3.ZERO, size)
	kit.skin([kit.ring(-0.024, 0.078, 0.0, 0.066, 8), kit.ring(0.020, 0.090, 0.0, 0.070, 8)])
	kit.paint(LIME)
	kit.on(HAT, Vector3(-0.002, 0.108, 0) * BIG, Vector3(0, 0, 0.09), size)
	kit.skin([
		kit.ring(-0.010, 0.083, 0.084, 0.072, 8), kit.ring(0.030, 0.082, 0.086, 0.072, 8),
		kit.ring(0.064, 0.062, 0.072, 0.056, 8), kit.ring(0.084, 0.026, 0.038, 0.026, 8),
	])
	# The bill: long enough to know them by.
	kit.hull([
		Vector3(0.040, 0.014, 0.068), Vector3(0.040, 0.014, -0.068), Vector3(0.040, -0.008, 0.068), Vector3(0.040, -0.008, -0.068),
		Vector3(0.145, 0.004, 0.060), Vector3(0.145, 0.004, -0.060), Vector3(0.145, -0.012, 0.060), Vector3(0.145, -0.012, -0.060),
		Vector3(0.192, -0.012, 0.034), Vector3(0.192, -0.012, -0.034), Vector3(0.188, -0.026, 0.034), Vector3(0.188, -0.026, -0.034),
		Vector3(0.115, 0.022, 0.0),
	])
	kit.paint(DEEP)
	kit.hull([
		Vector3(0.050, -0.006, 0.066), Vector3(0.050, -0.006, -0.066), Vector3(0.142, -0.012, 0.057), Vector3(0.142, -0.012, -0.057),
		Vector3(0.182, -0.026, 0.032), Vector3(0.182, -0.026, -0.032), Vector3(0.050, -0.018, 0.0), Vector3(0.142, -0.024, 0.0),
	])
	# Headset: a band over the cap, two cups and a microphone.
	kit.paint(NAVY)
	var arc := [Vector2(0.078, -0.020), Vector2(0.080, 0.026), Vector2(0.062, 0.066), Vector2(0.028, 0.090), Vector2(-0.028, 0.090), Vector2(-0.062, 0.066), Vector2(-0.080, 0.026), Vector2(-0.078, -0.020)]
	for i: int in arc.size() - 1:
		var a: Vector2 = arc[i]
		var b: Vector2 = arc[i + 1]
		kit.quad(Vector3(0.012, a.y, a.x), Vector3(0.012, b.y, b.x), Vector3(-0.014, b.y, b.x), Vector3(-0.014, a.y, a.x))
	for side: float in [1.0, -1.0]:
		kit.on(HEAD, Vector3(-0.004, 0.080, 0.066 * side) * BIG, Vector3(PI * 0.5 * side, 0, 0), size)
		kit.paint(NAVY)
		kit.skin([kit.ring(-0.008, 0.046, 0.046, 0.046, 8), kit.ring(0.018, 0.043, 0.043, 0.043, 8)])
		kit.paint([Color("d8fff6"), Color("4cf0e0"), Color("1f9cff")], 0.5)
		kit.skin([kit.ring(0.016, 0.028, 0.028, 0.028, 8), kit.ring(0.026, 0.022, 0.022, 0.022, 8)], false)
	kit.paint(NAVY)
	kit.on(HEAD, Vector3(0.034, 0.030, 0.062) * BIG, Vector3(0, 0.40, -0.62), size)
	kit.box(Vector3(0.090, 0.012, 0.012))
	kit.paint([Color("d8fff6"), Color("4cf0e0"), Color("1f9cff")], 0.8)
	kit.on(HEAD, Vector3(0.072, 0.004, 0.044) * BIG, Vector3(0, 0.4, 0), size)
	kit.box(Vector3(0.018, 0.015, 0.018))


func _bag(kit: Facet) -> void:
	kit.paint(DEEP)
	kit.on(BAG, Vector3(0, -0.124, 0))
	kit.box(Vector3(0.226, 0.164, 0.096), Vector2(0.95, 0.86))
	# Something still undelivered.
	kit.paint(WHITE)
	kit.on(BAG, Vector3(-0.062, -0.030, -0.014), Vector3(0, 0, 0.42))
	kit.box(Vector3(0.092, 0.080, 0.012))
	kit.paint(TEAL)
	kit.on(BAG, Vector3(0, -0.080, 0.006))
	kit.box(Vector3(0.242, 0.086, 0.112), Vector2(0.94, 0.86))
	kit.paint(SUN)
	kit.on(BAG, Vector3(0, -0.126, 0.060))
	kit.box(Vector3(0.054, 0.044, 0.018))
	kit.paint(NAVY)
	kit.on(BAG, Vector3(0, -0.006, 0))
	kit.box(Vector3(0.084, 0.016, 0.024))
	for side: float in [-1.0, 1.0]:
		kit.on(BAG, Vector3(0.036 * side, -0.022, 0))
		kit.box(Vector3(0.014, 0.036, 0.022))


# A skull under the cap, and ribs where the shirt has gone.
func grim(kit: Facet) -> void:
	_skull(kit, Vector3.ONE * BIG, [Vector3(0.110, 0.030, 0.052), Vector3(0.100, 0.108, 0.046), Vector3(0.010, 0.112, 0.074), Vector3(-0.076, 0.106, 0.044),
		Vector3(0.112, 0.060, 0.022), Vector3(0.070, 0.052, 0.068), Vector3(0.040, 0.030, 0.058), Vector3(-0.052, 0.036, 0.036)],
		[Vector3(0.104, -0.002, 0.046), Vector3(0.098, -0.034, 0.030), Vector3(0.024, 0.010, 0.050), Vector3(0.028, -0.024, 0.038), Vector3(-0.030, 0.030, 0.046), Vector3(-0.026, -0.004, 0.038)],
		Vector3(0.086, 0.078, 0.042), Vector3(0.050, 0.046, 0.050))
	_cage(kit, [Vector4(0.0, 0.080, 0.064, 0.102), Vector4(0.075, 0.108, 0.082, 0.136), Vector4(0.138, 0.082, 0.076, 0.118)])


func cuff(kit: Facet) -> void:
	kit.paint(LIME)
	kit.skin(rows(kit, GUN + 1, [Vector4(0.27, 0.115, 0.115, 0.115), Vector4(0.34, 0.115, 0.115, 0.115)]))


# --- Motion --------------------------------------------------------------------------------------


func idle() -> void:
	# In the starting blocks, already late, nodding to whatever is in the headset.
	var bounce := 0.5 - 0.5 * cos(clock * 9.4)
	hips(-0.10 + bounce * 0.014, 0.545 + bounce * 0.036, 0.62 - bounce * 0.05, 0.10)
	near_foot(-0.69, 0.0, 0.055, 0.98 - bounce * 0.20)
	far_foot(0.08, 0.0, -0.055, 0.0)
	sight(0.12 + bounce * 0.06, 0.42 + bounce * 0.05, 0.72, 0.45)
	dials[NOD] += 0.20 * bounce - 0.06
	grab(BAG, Vector3(0, 0.012, 0), ELBOW_UP)


func run() -> void:
	var beat := cos(TAU * stride)
	var y := 0.600 + 0.038 * cos(2.0 * TAU * (stride - 0.42))
	if speed >= 0:
		hips(-0.09, y, 0.70, -0.18 * beat)
		pace(SPRINT, stride, 0.052, -0.052)
		sight(0.16, 0.36 + 0.10 * beat, 0.72, 0.42)
		dials[TWIST] += 0.20 * beat
	else:
		# Legs run away while the chest stays on the target.
		hips(0.02, y - 0.02, -0.30, 1.75 - 0.18 * beat)
		pace(SPRINT, stride, 0.052, -0.052, -1.0)
		dials[TOES] = PI
		sight(0.34, 0.36, 0.72, 0.42)
	_slung.x += 0.035 * beat
	_slung.y += 0.030 * cos(2.0 * TAU * stride)
	grab(BAG, Vector3(0, 0.012, 0), ELBOW_UP)


func leap() -> void:
	# Over a hurdle: one leg thrown ahead, one left behind.
	var up := clampf(rise / 20.0, 0, 1)
	var way := signf(speed) if absf(speed) > 1.0 else 1.0
	var reach := clampf(absf(speed) / 6.0, 0.35, 1.0)
	hips(-0.02, 0.58, 0.30 * way * reach)
	if way < 0:
		dials[TOES] = PI
		dials[YAW] = 1.5
	near_foot(lerpf(-0.42, -0.64, up) * way * reach, lerpf(0.14, 0.13, up), 0.055, 1.35)
	far_foot(lerpf(0.36, 0.50, up) * way * reach, lerpf(0.20, 0.36, up), -0.055, lerpf(0.2, -0.25, up))
	sight(0.06, 0.40, 0.70, 0.42)
	swing_off(-2.15 - 0.25 * up, 0.35, 0.25)


func fall() -> void:
	# One hand to keep the cap on.
	var pedal := sin(clock * 13.0)
	hips(-0.02, 0.58, 0.10)
	near_foot(-0.42 + 0.05 * pedal, 0.16 + 0.05 * pedal, 0.06, 1.25)
	far_foot(0.34 - 0.05 * pedal, 0.12 - 0.05 * pedal, -0.06, -0.15)
	sight(0.06, 0.40, 0.70, 0.42)
	grab(HEAD, Vector3(-0.030, 0.212, 0.030), Vector3(-1.0, 0.75, 0.2))


func flip() -> void:
	# Head over heels with the legs split wide, one hand clamped on the cap.
	var t := clampf(since / 0.34, 0, 1)
	var way := 1.0 if speed > -1.0 else -1.0
	var wide := sin(PI * minf(1.0, t * 1.1))
	_slung = Vector3(-0.20, 0.10, 0.12)
	hips(0.0, lerpf(0.58, 0.50, wide), 0.10 * way)
	near_foot(lerpf(-0.42, -0.66, wide), lerpf(0.14, 0.32, wide), 0.055, 1.45)
	far_foot(lerpf(0.36, 0.60, wide), lerpf(0.20, 0.44, wide), -0.055, -0.15)
	sight(0.05, 0.40, 0.65, 0.42)
	dials[NOD] = 0.15
	grab(HEAD, Vector3(-0.030, 0.212, 0.030), Vector3(-1.0, 0.75, 0.2))
	dials[SPIN] = TAU * smoothstep(0.0, 1.0, t) * way


func cling() -> void:
	_slung = Vector3(-0.05 * grip, -0.01, 0.15)
	# Soles flat on the rock, one hand holding on above.
	var step := sin(climb * 34.0) if climb < 0.28 else 0.0
	var slip := sin(clock * 23.0) * 0.008
	var flat := (0.1875 - ankle) * grip
	if grip > 0:
		hips(-0.17, 0.52 + slip, -0.10)
		near_foot(flat, 0.10 + 0.12 * step, 0.07, -PI / 2)
		far_foot(flat, 0.34 - 0.12 * step, -0.07, -PI / 2)
		sight(0.10, 0.40, 0.60, 0.40)
		grab(-1, Vector3(0.165, 1.06 - 0.10 * step, 0.13), Vector3(-0.6, -0.6, 0.3))
	else:
		hips(0.10, 0.50 + slip, 0.30)
		near_foot(flat, 0.32 + 0.12 * step, 0.07, PI / 2)
		far_foot(flat, 0.00 - 0.10 * step, -0.07, PI / 2)
		sight(-0.10, 0.40, 0.85, 0.45)
		grab(-1, Vector3(-0.165, 1.02 + 0.10 * step, 0.12), Vector3(0.2, -1.0, 0.3))


func kick() -> void:
	_slung = Vector3(-0.16, 0.10, 0.12)
	# A long diagonal away from the wall.
	var t := clampf(since / 0.22, 0, 1)
	hips(0.04, 0.60, 0.62)
	near_foot(lerpf(-0.52, -0.44, t), lerpf(0.10, 0.20, t), 0.05, 1.45)
	far_foot(lerpf(0.26, 0.30, t), lerpf(0.44, 0.34, t), -0.05, 0.3)
	sight(-0.05, 0.40, 0.65, 0.42)
	swing_off(-1.1, 0.15, 0.2)


func dash() -> void:
	# Straight as an arrow, after a parcel that is about to hit the floor.
	var flutter := sin(clock * 40.0) * 0.02
	dials[STRETCH] = 0.10 * exp(-since * 14.0)
	hips(0, 0, 0.06)
	torso(-0.10, -0.45, -0.30)
	head(-1.15, 0.35)
	var at := soar()
	near_foot(at.x - 0.05 + flutter, at.y - 0.77, 0.05, 1.5)
	far_foot(at.x + 0.05 - flutter, at.y - 0.71, -0.06, 1.5)
	swing_gun(-0.50, -0.15, 0.10)
	_slung = Vector3(-0.14, 0.02, 0.15)


# One knee drawn up, or he'd be nothing but a stick with teeth on it.
func pounce() -> void:
	var at := soar()
	near_foot(at.x + 0.20, at.y - 0.42, 0.05, 1.2)
	far_foot(at.x - 0.15, at.y - 0.74, -0.06, 1.5)
	super()


func lunge() -> void:
	# Special delivery: one long stride with all his weight behind it.
	var at := lerpf(-0.50, -0.42, smoothstep(0.0, 0.12, since))
	hips(at, 0.34, 0.80)
	torso(0.10, 1.25)
	head(0.10, 0.45)
	near_foot(at + 0.42, 0.0, 0.05)
	far_foot(at - 0.66, 0.08, -0.05, 1.1)
	swing_off(-1.75, -0.35, 0.30)
	_slung = Vector3(-0.14, 0.02, 0.15)
	thrust()


func tuck() -> void:
	# A cannonball, hugging the post.
	_slung = Vector3(0.14, 0.16, 0.14)
	hips(-0.10, 0.48, 0.35)
	stomp(-0.02)
	duck()
	torso(0.55, 0.30)
	head(0.25, 0.35)
	swing_gun(0.9, 0.9, 0.05)
	grab(BAG, Vector3(0, 0.012, 0), Vector3(-1, -0.25, 0))


func boots() -> void:
	# Express delivery, one hand on his cap and the satchel a good deal later.
	var shake := sin(clock * 38.0) * 0.012
	_slung = Vector3(-0.22, 0.52, 0.13)
	hips(-0.04, 0.63, 0.05)
	stomp(-0.09, shake)
	torso(0.40, 0.45)
	head(0.50, 0.45)
	swing_gun(2.5, 0.25, 0.35)
	grab(HEAD, Vector3(0.02, 0.24, 0.05), Vector3(-0.6, -0.6, 0.6))


func perch() -> void:
	# Hanging ten on somebody's head, and off it like a spring, bag and all.
	var up := bounce()
	_slung = Vector3(-0.16, 0.10, 0.12).lerp(Vector3(-0.10, 0.50, 0.13), up)
	hips(-0.08, lerpf(0.38, 0.56, up), lerpf(0.50, -0.05, up), 0.5)
	torso(lerpf(0.35, -0.15, up), 0.4)
	head(lerpf(0.35, -0.45, up), 0.5)
	swing_gun(lerpf(1.2, 2.7, up), 0.1, 0.5)
	swing_off(lerpf(-1.4, -2.7, up), -0.1, 0.5)


func kneel() -> void:
	# Nobody home. Down on one knee with his face in his hand, and his gun arm hanging.
	var alas := smoothstep(0.03, 0.20, since)
	_slung = Vector3(-0.20, 0.06, 0.12)
	hips(-0.12, 0.35, 0.05, 0.25)
	near_foot(-0.50, 0, 0.09, 1.35)
	far_foot(0.30, 0, -0.09, 0)
	slump()
	torso(lerpf(0.25, 0.55, alas), 0.35)
	head(lerpf(0.55, 1.0, alas), 0.35)
	swing_gun(0.35, 0.1, 0.15)
	grab(HEAD, Vector3(0.10, 0.13, 0.05), Vector3(0.2, -1, 0.6))


func hold() -> void:
	# Knocked down onto one knee behind the parcel of his life, and up off it again to return it to sender.
	_slung = Vector3(-0.20, 0.06, 0.12)
	hips(-0.17, 0.30, -0.30)
	torso(0.05, -0.20)
	head(-0.30, 0.50)
	near_foot(0.46, 0, 0.10, -0.4)
	far_foot(-0.30, 0, -0.07, 0.7)
	var driven := dials.duplicate()
	hips(-0.36, 0.38, 0.75)
	torso(-0.10, -0.20)
	head(0.0, 0.40)
	near_foot(0.02, 0, 0.10, 0)
	far_foot(-0.98, 0, -0.07, 1.0)
	brace(driven)
	clasp(Vector3(-0.27, 0.18, 0.10), Vector3(-0.27, -0.17, -0.04))


func slide() -> void:
	# Stealing home, one arm up for balance and the satchel bumping along behind.
	var way := 1.0 if speed >= 0 else -1.0
	var shake := sin(clock * 44.0) * 0.008
	_slung = Vector3(-0.30 * way, 0.02 + shake * 2.0, 0.10)
	hips(-0.12 * way, 0.25 + shake, -0.55 * way)
	if way < 0:
		dials[TOES] = PI
	near_foot(0.50 * way, 0.03 + shake, 0.06, -0.35)
	far_foot(0.12 * way, 0.0, -0.08, 0.1)
	sight(0.30 * way, 0.40, 0.75, 0.45)
	swing_off(-2.5 * way + shake * 6.0, 0.35, 0.25)


func drop() -> void:
	# Heels first, straight as a post.
	hips(0.0, 0.62, -0.16)
	near_foot(0.12, -0.14, 0.05, -0.35)
	far_foot(0.26, 0.02, -0.05, -0.45)
	sight(-0.02, 0.40, 0.55, 0.42)
	grab(HEAD, Vector3(-0.02, 0.215, 0.030), Vector3(0.2, 0.3, 1.0))


func launch() -> void:
	# One fist to the sky, one knee up.
	var shake := sin(clock * 40.0) * 0.012
	hips(0.0, 0.58, 0.04)
	near_foot(-0.10 + shake, -0.10, 0.05, 1.5)
	far_foot(0.16, 0.26, -0.05, 0.9)
	sight(-0.08, 0.40, 0.55, 0.40)
	swing_off(3.05, 0.0, 0.1)


func land() -> void:
	var press := exp(-since * 11.0) * thud
	hips(-0.05, lerpf(0.58, 0.30, press), 0.30 + 0.25 * press, 0.2)
	near_foot(-0.32, 0.0, 0.07, 0.95)
	far_foot(0.20, 0.0, -0.07, 0.0)
	sight(0.12 + 0.35 * press, 0.42, 0.80, 0.45)
	if thud > 0.35 and since < 0.12:
		grab(-1, Vector3(0.06, 0.05, 0.22), Vector3(-1, 0.4, 0.5))
	else:
		grab(BAG, Vector3(0, 0.012, 0), Vector3(-1, -0.25, 0))


func hurt() -> void:
	hips(-0.06, 0.56, -0.55)
	near_foot(0.18, 0.10, 0.06, -0.2)
	far_foot(0.32, 0.22, -0.06, -0.4)
	torso(0.7, 0.4)
	head(-0.3, 0.3)
	swing_gun(1.9, 0.5, 0.4)
	swing_off(2.3, 0.3, 0.4)


func flung() -> void:
	# Late even now: he runs on, on nothing at all, head over heels and with the satchel after him.
	var step := clock * 19.0
	wheel(1.7)
	_slung = Vector3(-0.30, 0.36 + 0.05 * sin(step), 0.15)
	hips(0.0, 0.54, 0.10, 0.30)
	legs(1.15 * sin(step), -1.15 * sin(step), Vector2(0.56 - 0.12 * cos(step), 0.56 + 0.12 * cos(step)))
	sight(-0.10, 0.90, 1.00, 0.40, 0.0)
	head(-0.25, 0.80)
	swing_off(-step * 0.8, 0.25, 0.35)


func hang() -> void:
	# Weightless: whatever isn't tied down floats off, satchel first.
	var drift := sin(clock * 3.6)
	_slung = Vector3(-0.27, 0.46 + 0.03 * drift, 0.13)
	hips(0.0, 0.52 + 0.015 * drift, 0.10 + 0.12 * drift, 0.35)
	near_foot(-0.40 - 0.04 * drift, 0.18 + 0.08 * drift, 0.12, 1.4)
	far_foot(0.40, 0.22 - 0.08 * drift, -0.10, -0.3)
	sight(-0.12, 0.36, 0.7, 0.45)
	swing_off(-0.95 - 0.3 * drift, 0.25, 0.55)


func win() -> void:
	# Signed for.
	_click(maxf(0.0, sin(clock * 8.0)))


# Clicks both heels out to one side at the top of a hop.
func _click(hop: float) -> void:
	var tap := smoothstep(0.35, 0.9, hop)
	hips(0.05 * hop, lerpf(0.66, 0.98, hop), 0.06 - 0.26 * hop, 1.05)
	dials[TOES] = 1.0 - 0.6 * hop
	near_foot(lerpf(-0.21, -0.46, hop) + 0.05 * tap, lerpf(0.0, 0.56, hop), 0.06, 1.2 * hop)
	far_foot(lerpf(0.21, -0.42, hop) + 0.02 * tap, lerpf(0.0, 0.44, hop), -0.02, 1.2 * hop)
	torso(-0.05 - 0.10 * hop, 0.0)
	head(-0.15, 0.85)
	swing_gun(2.65 + 0.20 * hop, 0.25, 0.35)
	swing_off(-2.65 - 0.20 * hop, -0.25, 0.35)


func boast() -> void:
	# Two clicks of the heels. Then his cap flies a lap of honour, and lands back on his head.
	var now := fposmod(since, SHOW)
	_click(absf(sin(PI * now / 0.45)) if now < 0.9 else 0.0)
	var tips := _during(now, 0.90, 1.05, 1.12, 1.24) + _during(now, 2.03, 2.13, 2.25, 2.45)
	if tips > 0.0:
		grab(HEAD, Vector3(0.12, 0.14, 0.06))
		dials[HOLD] = tips
		swing_off(-2.65, -0.25, 0.35)
	if now > 1.08 and now < 2.20:
		swing_off(1.5, 0.0, 0.2)
	dials[GAZE] = lerpf(0.85, 0.25, _during(now, 1.12, 1.30, 1.70, 2.10))
	if now > TOSS.x and now < TOSS.y:
		_flown = (now - TOSS.x) / (TOSS.y - TOSS.x)


func sulk() -> void:
	# Off with the cap, down with it, and he stamps it flat. Only then does he see what he has done, and breaks down over it.
	var now := fposmod(since, FIT)
	var beat := (now - 0.30) / STAMP
	var part := fposmod(beat, 1.0)
	var stamping := beat > 0.0 and beat < STAMPS
	var high := sin(PI * minf(1.0, part / 0.62)) if stamping else 0.0
	var hit := exp(-7.0 * (part - 0.62)) if stamping and part > 0.62 else 0.0
	var slam := _during(now, 0.08, 0.24, 0.28, 0.40)
	hips(-0.07 + 0.04 * hit, 0.66 - 0.07 * slam + 0.03 * high - 0.07 * hit, 0.12 + 0.25 * slam + 0.12 * hit, 0.60)
	near_foot(0.15 - 0.03 * high, 0.03 + 0.36 * high, 0.060, -0.15 * high)
	far_foot(-0.13, 0.0, -0.070)
	torso(0.30 + 0.35 * slam + 0.15 * hit - 0.15 * high, 0.10)
	head(0.60 - 0.10 * high + 0.12 * hit, 0.60)
	# Fists from the shoulders all the way down with every stamp.
	var pump := high if stamping else 0.25
	swing_gun(lerpf(0.30, 0.75, pump), lerpf(0.05, 2.05, pump), 0.25)
	swing_off(lerpf(-0.30, -0.75, pump), lerpf(-0.05, -2.05, pump), 0.25)
	var knelt := _during(now, 1.28, 1.48, 3.36, 3.66)
	if knelt > 0.0:
		# On both knees, head thrown back. Then he folds up over it, and his shoulders shake.
		var over := _during(now, 2.05, 2.40, 3.25, 3.45)
		var sob := over * maxf(0.0, sin(since * 5.0)) * sin(clock * 30.0)
		var stood := dials.duplicate()
		hips(-0.12 - 0.05 * over, 0.36 - 0.06 * over, -0.10 + 0.55 * over, 0.85 - 0.20 * over)
		near_foot(-0.52, 0.0, 0.085, 1.35)
		far_foot(-0.47, 0.0, -0.085, 1.35)
		torso(-0.28 + 0.80 * over + 0.05 * sob, 0.05)
		head(-0.60 + 1.85 * over + 0.06 * sob, 0.80 - 0.15 * over)
		for i: int in range(HIP_X, GUN_X):
			dials[i] = lerpf(stood[i], dials[i], knelt)
		downed = true
	_rue = _during(now, 1.36, 1.58, 3.02, 3.18)
	_clutch = _during(now, 0.0, 0.10, 0.18, 0.25) + _during(now, 3.04, 3.20, 3.44, 3.58)
	_floored = pow(clampf((now - 0.10) / 0.16, 0.0, 1.0), 2.0) * (1.0 - smoothstep(3.22, 3.46, now))
	if beat > 0.62:
		var ago := (beat - 0.62 - minf(floorf(beat - 0.62), STAMPS - 1)) * STAMP
		_crushed = lerpf(0.50, 0.80, exp(-14.0 * ago))


# The satchel hangs from its strap and lags a beat behind the hips.
func carry() -> void:
	var hook := bones[HIPS].origin + _hook.rotated(Vector3.BACK, _swing * 0.5)
	bones[BAG] = Transform3D(Basis(Vector3.BACK, _swing - dials[LEAN] * 0.45) * Basis(Vector3.UP, 0.42), hook)
	if _floored > 0.0:
		# Head over heels on its way down, and flat on the ground between his feet.
		var mid := Vector3(0, 0.15, 0)
		var size := Vector3(1.0 + 0.15 * _crushed, 1.0 - _crushed, 1.0 + 0.15 * _crushed)
		var lying := Vector3(0.15, 0.008 + (0.15 - 0.082 * BIG) * (1.0 - _crushed), 0.05)
		var spot := (bones[HEAD] * mid).lerp(lying, _floored) + Vector3(0.20, 0.06, 0.05) * sin(PI * _floored)
		var turn := bones[HEAD].basis.orthonormalized().slerp(Basis(Vector3.UP, -0.35), _floored)
		if _crushed <= 0.0:
			turn = Basis(Vector3.BACK, -TAU * _floored) * turn
		turn *= Basis.from_scale(Vector3.ONE.lerp(size, _floored))
		bones[HAT] = Transform3D(turn, spot - turn * mid)
	if _rue > 0.0:
		for side: float in [trigger, -trigger]:
			var elbow := bones[CHEST].basis * Vector3(0.25, 0.35, side)
			_place(GUN_X if side == trigger else OFF_X, side, bones[HEAD] * Vector3(0.0, 0.19, 0.085 * side), elbow, _rue)
	if _clutch > 0.0:
		_place(OFF_X, -trigger, bones[HAT] * (Vector3(0.17, 0.10, 0.04) * BIG), Vector3(-0.6, 0.2, 1), _clutch)


func fuss(dt: float) -> void:
	_hook = _hook.lerp(_slung, 1.0 - exp(-18.0 * dt))
	_slung = SLUNG
	var pull := clampf(-speed * 0.028, -0.42, 0.42) + 0.12 * sin(stride * TAU * 2.0) * minf(1.0, absf(speed))
	pull += clampf(rise * 0.045, -0.75, 0.30) + 0.6 * gust
	_swinging += ((pull - _swing) * 160.0 - _swinging * 13.0) * dt
	_swing = clampf(_swing + _swinging * dt, -0.9, 0.9)
	if _flown > 0.0:
		# Out in front of him and back, spinning flat, and down onto his head from above.
		var away := sin(PI * _flown)
		var mid := Vector3(0, 0.15, 0)
		var spot := bones[HEAD] * mid + Vector3(0.80 * away, -0.12 * sin(TAU * _flown), 0.25 * away)
		var turn := bones[HEAD].basis.orthonormalized().slerp(Basis.IDENTITY, away) * Basis(Vector3.UP, TAU * 4.0 * _flown)
		bones[HAT] = Transform3D(turn, spot - turn * mid)
	_flown = 0.0
	_floored = 0.0
	_crushed = 0.0
	_clutch = 0.0
	_rue = 0.0


# The cap has slipped, and his bite lifts it.
func rot() -> void:
	var at := Vector3(0, 0.12, 0)
	var turn := Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.BACK, 0.25 + 0.35 * dials[GAPE])
	bones[HAT] = bones[HEAD] * Transform3D(turn, at - turn * at)
