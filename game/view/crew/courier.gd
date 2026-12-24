extends "res://game/view/crew/physique.gd"

# P1, the courier: lean and always late. Long-billed cap, headset, bag on the hip and a scarf
# longer than they are. Moves like a sprinter.

const MINT := [Color("b4ffb8"), Color("35d873"), Color("04639c")]
const LEAF := [Color("8cf53e"), Color("22b85a"), Color("045c94")]
const LIME := [Color("eaff4a"), Color("a6ee22"), Color("0c9a62")]
const TEAL := [Color("2fd49a"), Color("0a8f8c"), Color("0a2c9c")]
const DEEP := [Color("12a59a"), Color("0a5f98"), Color("081c84")]
const WHITE := [Color("ffffff"), Color("d6f0ff"), Color("7aa0ff")]
const SUN := [Color("fff466"), Color("ffc81e"), Color("ee6a1c")]
const VISOR := [Color("ffc02e"), Color("ff8a2a"), Color("ff4a3a")]
const SPRINT := [
	Vector4(0.00, 0.36, 0.01, -0.30), Vector4(0.15, -0.04, 0.00, 0.00), Vector4(0.30, -0.45, 0.04, 0.95),
	Vector4(0.42, -0.58, 0.24, 1.60), Vector4(0.58, -0.28, 0.40, 1.45), Vector4(0.74, 0.20, 0.38, 0.55),
	Vector4(0.88, 0.46, 0.18, -0.15),
]
const BIG := 1.14
const SCARF := TRAIL
const TAIL := TRAIL + 6
const BAG := TRAIL + 10


func _init() -> void:
	super()
	glow_ink = Color("9dffcf")
	ankle = 0.072
	toe = 0.16
	heel = 0.08
	gait = 2.9
	neck = Vector3(0, 0.175, 0)
	shoulder = Vector3(0, 0.140, 0.130)
	var long := Trail.new(SCARF, 6, CHEST, Vector3(-0.060, 0.18, 0.035), Vector3(-1, 0.25, 0), 0.145)
	long.flutter = 1.5
	long.drag = 8.0
	long.weight = 9.0
	var short := Trail.new(TAIL, 4, CHEST, Vector3(-0.060, 0.17, -0.035), Vector3(-1, -0.2, 0), 0.125)
	short.flutter = 1.8
	short.drag = 7.0
	short.weight = 12.0
	trails = [long, short]


# --- Shape ---------------------------------------------------------------------------------------


func build_mesh() -> ArrayMesh:
	var kit := Facet.new(11)
	for leg: int in 2:
		var side := 1.0 - 2.0 * leg
		var bone := THIGH + leg * 4
		kit.paint(TEAL)
		var limb := rows(kit, bone, [Vector4(0.02, 0.080, 0.084, 0.068), Vector4(0.12, 0.080, 0.078, 0.068), Vector4(0.25, 0.057, 0.050, 0.051)])
		limb += rows(kit, bone + 1, [Vector4(0.0, 0.061, 0.044, 0.051)])
		limb += rows(kit, bone + 2, [Vector4(0.06, 0.050, 0.066, 0.050), Vector4(0.13, 0.047, 0.076, 0.054), Vector4(0.24, 0.035, 0.044, 0.039), Vector4(0.30, 0.033, 0.036, 0.034)])
		kit.skin(limb)
		kit.paint(LEAF)
		kit.skin(rows(kit, bone, [Vector4(-0.06, 0.088, 0.090, 0.070), Vector4(0.02, 0.106, 0.108, 0.086), Vector4(0.150, 0.124, 0.126, 0.104)]))
		kit.paint(SUN)
		kit.skin(rows(kit, bone + 2, [Vector4(0.215, 0.046, 0.054, 0.049), Vector4(0.29, 0.056, 0.060, 0.056)]))
		_shoe(kit, bone + 3, side)
	kit.paint(LEAF)
	kit.skin(rows(kit, HIPS, [Vector4(-0.090, 0.055, 0.060, 0.070), Vector4(-0.02, 0.080, 0.088, 0.106), Vector4(0.045, 0.066, 0.068, 0.092)]))
	kit.paint(WHITE)
	kit.skin(rows(kit, HIPS, [Vector4(0.032, 0.073, 0.075, 0.099), Vector4(0.060, 0.070, 0.072, 0.095)]))
	kit.paint(MINT)
	var trunk_rings := rows(kit, HIPS, [Vector4(0.05, 0.062, 0.062, 0.084)])
	trunk_rings += rows(kit, WAIST, [Vector4(0.0, 0.060, 0.054, 0.080)])
	trunk_rings += rows(kit, CHEST, [Vector4(0.0, 0.082, 0.068, 0.106), Vector4(0.080, 0.104, 0.086, 0.136), Vector4(0.145, 0.080, 0.078, 0.116), Vector4(0.185, 0.040, 0.048, 0.050)])
	kit.skin(trunk_rings)
	for arm_side: int in 2:
		var bone := ARM + arm_side * 4
		kit.paint(TEAL)
		var limb := rows(kit, bone, [Vector4(0.06, 0.048, 0.046, 0.047), Vector4(0.15, 0.040, 0.038, 0.040)])
		limb += rows(kit, bone + 1, [Vector4(0.0, 0.044, 0.038, 0.040)])
		limb += rows(kit, bone + 2, [Vector4(0.04, 0.045, 0.044, 0.045), Vector4(0.09, 0.047, 0.043, 0.047), Vector4(0.16, 0.034, 0.034, 0.036)])
		kit.skin(limb)
		kit.paint(MINT)
		kit.skin(rows(kit, bone, [Vector4(-0.062, 0.036, 0.036, 0.038), Vector4(-0.022, 0.070, 0.063, 0.066), Vector4(0.045, 0.074, 0.066, 0.070), Vector4(0.090, 0.068, 0.062, 0.066)]))
		kit.paint(SUN)
		kit.skin(rows(kit, bone, [Vector4(0.078, 0.074, 0.067, 0.071), Vector4(0.112, 0.072, 0.066, 0.070)]))
		kit.paint(DEEP)
		kit.skin(rows(kit, bone + 2, [Vector4(0.105, 0.054, 0.051, 0.054), Vector4(0.160, 0.042, 0.040, 0.044)]))
		_fist(kit, bone + 3, 1.42)
	_head(kit)
	_bag(kit)
	kit.paint(LIME)
	kit.on(CHEST, Vector3(-0.004, 0.172, 0), Vector3(0, 0, -0.16))
	kit.skin([kit.ring(-0.040, 0.066, 0.076, 0.080, 7), kit.ring(-0.004, 0.098, 0.102, 0.102, 7), kit.ring(0.034, 0.066, 0.070, 0.072, 7)])
	kit.grain = 0.09
	var under := [Color("a8f03a"), Color("2cc45a"), Color("0a7c78")]
	ribbon(kit, trails[0], [0.050, 0.070, 0.088, 0.100, 0.102, 0.084, 0.0], 0.30, LIME, under)
	ribbon(kit, trails[1], [0.040, 0.058, 0.070, 0.062, 0.0], 0.32, LIME, under)
	return kit.build()


# A high-top with a thick white sole.
func _shoe(kit: Facet, bone: int, side: float) -> void:
	kit.on(bone, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, side))
	kit.paint(LEAF)
	kit.hull([
		Vector3(-0.064, 0.042, 0.040), Vector3(-0.064, 0.042, -0.040), Vector3(0.044, 0.048, 0.038), Vector3(0.044, 0.048, -0.038),
		Vector3(-0.086, -0.036, 0.046), Vector3(-0.086, -0.036, -0.046), Vector3(0.094, 0.010, 0.042), Vector3(0.094, 0.010, -0.042),
		Vector3(0.168, -0.024, 0.034), Vector3(0.168, -0.024, -0.038), Vector3(0.11, -0.040, 0.054), Vector3(0.11, -0.040, -0.052),
	])
	kit.paint(WHITE)
	kit.hull([
		Vector3(-0.096, -0.028, 0.048), Vector3(-0.096, -0.028, -0.048), Vector3(-0.086, -0.073, 0.048), Vector3(-0.086, -0.073, -0.048),
		Vector3(0.115, -0.030, 0.060), Vector3(0.115, -0.030, -0.058), Vector3(0.115, -0.073, 0.058), Vector3(0.115, -0.073, -0.056),
		Vector3(0.188, -0.022, 0.032), Vector3(0.188, -0.022, -0.036), Vector3(0.166, -0.073, 0.030), Vector3(0.166, -0.073, -0.034),
	])


func _head(kit: Facet) -> void:
	var size := Vector3.ONE * BIG
	kit.paint(TEAL)
	kit.skin(rows(kit, CHEST, [Vector4(0.15, 0.040, 0.042, 0.040)]) + rows(kit, HEAD, [Vector4(0.03, 0.034, 0.042, 0.036)]))
	# Jaw and face, a little ahead of the neck.
	kit.on(HEAD, Vector3(0.012, 0, 0) * BIG, Vector3.ZERO, size)
	kit.skin([
		kit.ring(0.000, 0.052, 0.030, 0.028, 6), kit.ring(0.040, 0.070, 0.058, 0.052, 6),
		kit.ring(0.095, 0.074, 0.074, 0.062, 6), kit.ring(0.130, 0.066, 0.070, 0.058, 6),
	])
	kit.paint(DEEP)
	kit.skin([kit.ring(-0.004, 0.057, 0.034, 0.032, 6), kit.ring(0.036, 0.075, 0.056, 0.055, 6), kit.ring(0.054, 0.072, 0.056, 0.055, 6)])
	kit.paint(VISOR, 0.8)
	kit.on(HEAD, Vector3(0.034, 0.080, 0) * BIG, Vector3.ZERO, size)
	kit.skin([kit.ring(-0.026, 0.047, 0.0, 0.052, 6), kit.ring(0.020, 0.058, 0.0, 0.060, 6)])
	kit.paint(LIME)
	kit.on(HAT, Vector3(0.006, 0.105, 0) * BIG, Vector3(0, 0, 0.10), size)
	kit.skin([
		kit.ring(-0.012, 0.082, 0.086, 0.070, 7), kit.ring(0.030, 0.080, 0.088, 0.070, 7),
		kit.ring(0.066, 0.058, 0.070, 0.052, 7), kit.ring(0.084, 0.024, 0.034, 0.024, 7),
	])
	# The bill: long enough to know them by.
	kit.paint([Color("fff466"), Color("ffd21e"), Color("22a050")])
	kit.hull([
		Vector3(0.055, -0.014, 0.068), Vector3(0.055, -0.014, -0.068), Vector3(0.055, 0.016, 0.062), Vector3(0.055, 0.016, -0.062),
		Vector3(0.160, 0.006, 0.066), Vector3(0.160, 0.006, -0.066), Vector3(0.160, -0.012, 0.066), Vector3(0.160, -0.012, -0.066),
		Vector3(0.250, -0.024, 0.036), Vector3(0.250, -0.024, -0.036), Vector3(0.246, -0.038, 0.036), Vector3(0.246, -0.038, -0.036),
	])
	for side: float in [1.0, -1.0]:
		kit.on(HEAD, Vector3(-0.006, 0.080, 0.062 * side) * BIG, Vector3(PI * 0.5 * side, 0, 0), size)
		kit.skin([kit.ring(-0.008, 0.048, 0.048, 0.048, 7), kit.ring(0.016, 0.048, 0.048, 0.048, 7), kit.ring(0.030, 0.030, 0.030, 0.030, 7)], true, true, [WHITE, SUN])
	kit.paint(WHITE)
	kit.on(HEAD, Vector3(0.042, 0.030, 0.066) * BIG, Vector3(0, -0.35, 0.55), size)
	kit.box(Vector3(0.095, 0.013, 0.013))


func _bag(kit: Facet) -> void:
	kit.paint(DEEP)
	kit.on(BAG, Vector3(-0.03, -0.095, 0.0))
	kit.box(Vector3(0.225, 0.165, 0.095), Vector2(0.92, 0.85))
	kit.paint(TEAL)
	kit.on(BAG, Vector3(-0.03, -0.055, 0.010))
	kit.box(Vector3(0.240, 0.105, 0.102), Vector2(0.94, 0.90))
	kit.paint(SUN)
	kit.on(BAG, Vector3(-0.03, -0.108, 0.058))
	kit.box(Vector3(0.052, 0.040, 0.018))
	# The strap crosses the chest from the far shoulder.
	kit.paint(DEEP)
	kit.on(CHEST)
	var over := [Vector3(-0.02, 0.162, -0.082), Vector3(0.080, 0.132, -0.062), Vector3(0.112, 0.072, -0.012), Vector3(0.098, 0.012, 0.058)]
	var under := [Vector3(-0.050, 0.160, -0.082), Vector3(0.054, 0.114, -0.084), Vector3(0.108, 0.038, -0.040), Vector3(0.096, -0.026, 0.034)]
	for i: int in 3:
		kit.facet(under[i], over[i], over[i + 1])
		kit.facet(under[i], over[i + 1], under[i + 1])

# --- Motion --------------------------------------------------------------------------------------


# Chest, head and firing arm follow the aim whatever the legs are doing.
func _sight(lean: float, ready := 0.36, open := 0.50) -> void:
	var angle := aim.angle()
	dials[BEND] = lean - angle * 0.34 - jolt * 0.16
	dials[TWIST] = open - jolt * 0.55 - dials[YAW]
	head(-angle * 0.62 + 0.04, 0.32, 0.0)
	level(ready + jolt * (1.0 - ready))


func idle() -> void:
	# On their toes, already late.
	var bounce := absf(sin(clock * 5.0))
	hips(-0.03, 0.560 + bounce * 0.026, 0.16, 0.12)
	near_foot(-0.19, 0.0, 0.055, 0.55 - bounce * 0.18)
	far_foot(0.15, 0.0, -0.055, 0.0)
	_sight(0.16)
	swing_off(0.35 + bounce * 0.10, 1.75, 0.10, 0.45)


func run() -> void:
	var beat := cos(TAU * stride)
	var y := 0.565 + 0.040 * cos(2.0 * TAU * (stride - 0.42))
	if speed >= 0:
		hips(-0.02, y, 0.52, -0.18 * beat)
		pace(SPRINT, stride, 0.050, -0.050)
		_sight(0.16)
		dials[TWIST] += 0.30 * beat
		swing_off(0.30 + 1.05 * beat, 1.65 + 0.25 * beat, 0.10, 0.10)
	else:
		# Legs run away while the chest stays on the target.
		hips(0.02, y, -0.30, 1.75 - 0.18 * beat)
		pace(SPRINT, stride, 0.050, -0.050, -1.0)
		dials[TOES] = PI
		_sight(0.34)
		swing_off(-0.40 - 0.9 * beat, 1.4, 0.15, 0.10)


func leap() -> void:
	var up := clampf(rise / 24.0, 0, 1)
	var way := signf(speed) if absf(speed) > 1.0 else 1.0
	hips(-0.02, 0.56, 0.34 * way + 0.05)
	if way > 0:
		near_foot(lerpf(-0.24, -0.42, up), lerpf(0.10, 0.06, up), 0.05, 1.25)
		far_foot(lerpf(0.20, 0.30, up), lerpf(0.22, 0.36, up), -0.05, 0.35)
	else:
		dials[TOES] = PI
		dials[YAW] = 1.5
		near_foot(lerpf(0.24, 0.42, up), lerpf(0.10, 0.06, up), 0.05, 1.25)
		far_foot(lerpf(-0.20, -0.30, up), lerpf(0.22, 0.36, up), -0.05, 0.35)
	_sight(0.10)
	swing_off(1.7 + 0.5 * up, 0.9, 0.35)


func fall() -> void:
	var flail := sin(clock * 15.0) * 0.12
	hips(0.0, 0.58, 0.10)
	near_foot(-0.20 + flail * 0.3, 0.10, 0.06, 0.75)
	far_foot(0.17 - flail * 0.3, 0.05, -0.06, 0.15)
	_sight(0.12)
	swing_off(2.35 + flail, 0.55, 0.45)


func flip() -> void:
	var t := clampf(since / 0.34, 0, 1)
	var tuck := sin(PI * minf(1.0, t * 1.15))
	hips(0.0, lerpf(0.56, 0.46, tuck), 0.35 + 0.35 * tuck)
	near_foot(lerpf(-0.10, 0.06, tuck), lerpf(0.05, 0.25, tuck), 0.05, 0.8)
	far_foot(lerpf(0.15, 0.13, tuck), lerpf(0.05, 0.31, tuck), -0.05, 0.6)
	_sight(0.15 + 0.6 * tuck)
	dials[NOD] = 0.9 * tuck
	swing_off(1.2, 1.2, 0.2)
	dials[SPIN] = TAU * smoothstep(0.0, 1.0, t) * (1.0 if speed > -1.0 else -1.0)


func cling() -> void:
	var step := sin(climb * 34.0) if climb < 0.28 else 0.0
	var wall := 0.17 * grip
	hips(-0.02 * grip, 0.50, 0.12 * grip)
	if grip > 0:
		near_foot(wall, 0.10 + 0.10 * step, 0.07, -1.0)
		far_foot(wall, 0.30 - 0.10 * step, -0.07, -1.0)
		_sight(-0.05, 0.25)
		swing_off(2.5 - 0.2 * step, 0.25, 0.1)
	else:
		# Back to the wall, one sole flat against it.
		near_foot(-0.13, 0.26 + 0.08 * step, 0.07, 1.35)
		far_foot(0.02, 0.0 + 0.06 * step, -0.06, 0.9)
		_sight(0.10)
		swing_off(-2.5, -0.35, 0.1)


func kick() -> void:
	var t := clampf(since / 0.22, 0, 1)
	hips(0.02, 0.56, 0.55)
	near_foot(lerpf(-0.52, -0.36, t), lerpf(0.10, 0.12, t), 0.05, 1.4)
	far_foot(0.24, 0.40, -0.05, 0.5)
	_sight(0.05)
	swing_off(2.0, 0.3, 0.3)


func dash() -> void:
	# Flat out: a thrown newspaper.
	var way := 1.0 if speed >= 0 else -1.0
	hips(-0.10 * way, 0.46, 1.12 * way)
	if way < 0:
		dials[TOES] = PI
	near_foot(-0.66 * way, 0.26, 0.05, 1.5)
	far_foot(-0.56 * way, 0.16, -0.05, 1.5)
	_sight(0.16 * way)
	dials[STRETCH] = 0.0
	swing_off(-1.2 * way - 0.4, 0.2, 0.25)


func slide() -> void:
	var way := 1.0 if speed >= 0 else -1.0
	hips(-0.12 * way, 0.27, -0.42 * way)
	if way < 0:
		dials[TOES] = PI
	near_foot(0.44 * way, 0.02, 0.06, -0.25)
	far_foot(0.10 * way, 0.0, -0.08, 0.2)
	_sight(0.22 * way)
	swing_off(-0.9 * way, 0.3, 0.45)


func drop() -> void:
	hips(0.0, 0.62, 0.02)
	near_foot(-0.05, 0.03, 0.05, 1.2)
	far_foot(0.05, 0.16, -0.05, 0.9)
	_sight(0.04)
	swing_off(2.9, 0.15, 0.25)


func launch() -> void:
	hips(0.0, 0.52, 0.10)
	near_foot(-0.10, -0.10, 0.05, 1.45)
	far_foot(0.02, -0.02, -0.05, 1.3)
	_sight(-0.10)
	swing_off(3.0, 0.05, 0.1)
	dials[STRETCH] = 0.10


func land() -> void:
	var press := exp(-since * 12.0) * thud
	hips(-0.03, lerpf(0.50, 0.30, press), 0.35)
	near_foot(-0.21, 0.0, 0.07, 0.6)
	far_foot(0.17, 0.0, -0.07, 0.0)
	_sight(0.30 + 0.3 * press)
	swing_off(-0.6, 0.5, 0.5)


func hurt() -> void:
	hips(-0.06, 0.52, -0.55)
	near_foot(0.16, 0.10, 0.06, -0.2)
	far_foot(0.28, 0.20, -0.06, -0.4)
	torso(0.7, 0.4)
	head(-0.3, 0.3)
	swing_gun(1.9, 0.5, 0.4)
	swing_off(2.3, 0.3, 0.4)


func hang() -> void:
	# Weightless and swimming for a deadline.
	var drift := sin(clock * 4.0)
	hips(0.0, 0.50, 0.55 + 0.1 * drift, 0.35)
	near_foot(-0.40, 0.18 + 0.05 * drift, 0.10, 1.2)
	far_foot(-0.10, 0.06 - 0.05 * drift, -0.10, 0.9)
	_sight(-0.15)
	swing_off(1.9 + 0.3 * drift, 0.4, 0.45)


func win() -> void:
	var pump := absf(sin(clock * 6.5))
	hips(0.0, 0.58 + 0.06 * pump, -0.05, 0.75)
	near_foot(-0.10, 0.05 * pump, 0.10, 0.6 * pump)
	far_foot(0.12, 0.05 * pump, -0.10, 0.6 * pump)
	torso(-0.10, 0.1)
	head(-0.25, 0.7)
	swing_gun(2.7 + 0.25 * pump, 0.25, 0.25)
	swing_off(-0.35, 1.9, 0.5)


# The bag swings from the strap a beat behind the hips.
func fuss(_dt: float) -> void:
	var lag := clampf(-rise * 0.025, -0.4, 0.5)
	var back := clampf(-speed * 0.03, -0.45, 0.45)
	var hook := bones[HIPS] * Vector3(-0.065, 0.045, 0.105)
	bones[BAG] = Transform3D(Basis(Vector3.BACK, back * 0.8 + 0.12 * sin(stride * TAU * 2.0) - dials[LEAN] * 0.35), hook + Vector3(-0.02, lag * 0.1, 0))
