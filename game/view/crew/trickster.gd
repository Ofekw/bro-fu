extends "res://game/view/crew/physique.gd"

# P2, the trickster: all legs and theatre. Horned hood, standing collar and a long split coat with
# a violet lining. Never runs when a flourish will do, and fires with the far arm like a duelist.

const ROSE := [Color("ff3c5a"), Color("f80a5c"), Color("6404a4")]
const COAT := [Color("ff2c5c"), Color("e2065e"), Color("5404a4")]
const HOSE := [Color("ff2f5e"), Color("dc0860"), Color("4a08a8")]
const SHADED := [Color("7424d0"), Color("3a10a6"), Color("16087c")]
const GLOVE := [Color("f02462"), Color("b40a72"), Color("4206a0")]
const PLUM := [Color("cc12a4"), Color("9205a8"), Color("3804a2")]
const LINING := [Color("b81ccc"), Color("7c06b6"), Color("2c06a4")]
const LAPEL := [Color("ffc67c"), Color("ff9468"), Color("d42080")]
const RUFF := [Color("ff4c68"), Color("ff145c"), Color("a80682")]
const TRIM := [Color("ffd0a0"), Color("ff8a80"), Color("ec3a80")]
const HORN := [Color("ffe8b0"), Color("ffb87e"), Color("e8508c")]
const INSIDE := [Color("5c10b8"), Color("3808a0"), Color("16066e")]
const SUIT := [Color("3448c8"), Color("181a8c"), Color("0a0650")]
const FACE_INK := [Color("1c2888"), Color("0a0c56"), Color("040434")]
const CHEEK := [Color("2f7ae6"), Color("124cb4"), Color("0a1a7c")]
const GOLD := [Color("fff27a"), Color("ffc42e"), Color("e8642a")]
const EYES := [Color("fffa6a"), Color("ffe62a"), Color("ffc01e")]
const LOPE := [
	Vector4(0.00, 0.44, 0.01, -0.30), Vector4(0.14, 0.02, 0.00, 0.00), Vector4(0.30, -0.46, 0.05, 0.95),
	Vector4(0.42, -0.64, 0.22, 1.50), Vector4(0.60, -0.28, 0.40, 1.45), Vector4(0.76, 0.27, 0.44, 0.75),
	Vector4(0.90, 0.56, 0.22, -0.10),
]
const MOONWALK := [
	Vector4(0.00, 0.30, 0.00, 0.00), Vector4(0.25, 0.00, 0.00, 0.00), Vector4(0.48, -0.30, 0.00, 0.05),
	Vector4(0.56, -0.28, 0.02, 0.80), Vector4(0.76, 0.00, 0.02, 0.65), Vector4(0.94, 0.27, 0.01, 0.35),
]
const TAILS := TRAIL
const SKULL_SIZE := Vector3(0.82, 0.86, 0.80)
# How long his show on the podium takes before it starts over.
const SHOW := 2.5
# When he hits the ground in a faint, and how often he looks up from there to see whether anybody cares.
const FAINTS := 1.02
const PEEKS := 2.4

var _whip := 0.0
var _whipping := 0.0
# How firmly the back of his hand is on his brow, and how far his eyes are shut.
var _woe := 0.0
var _shut := 0.0


func _init() -> void:
	mitt = GLOVE
	super()
	# Rock comes in his red, in orange and in pale pink, and so does blood. So he's one bright red all over, with a
	# bolder dark line and a white one that no rock has.
	by_day = [Color("ff3360"), Color("f41a4e"), Color("dc1452"), Color("fff0f4")]
	by_night = [Color("ff3a68"), Color("f0164e"), Color("cc0e50"), Color("ffe0e8")]
	lines = [Vector2(1.4, 2.6), Vector2(1.0, 2.4)]
	glow_ink = Color("ff9ab8")
	glint = Vector4(1.0, 0.72, 0.80, 0.6)
	spark = 0.70
	blood = Color("6e0030")
	# Dark stains all over the red would leave nothing but a dark shape from far away.
	stained = 0.12
	ashen = 0.2
	yawn = 0.070
	maw = 2.3
	crane = 0.16
	hip = 0.050
	thigh = 0.362
	shin = 0.378
	ankle = 0.060
	toe = 0.150
	heel = 0.060
	loin = 0.050
	trunk = 0.080
	neck = Vector3(0.022, 0.156, 0)
	shoulder = Vector3(0, 0.132, 0.126)
	# Under the back of the hood and over the coat tails. On a wall, past his knees.
	saddle = Vector3(-0.42, -0.04, 0.0)
	porch = Vector3(0.56, 0.42, 0.10)
	arm = 0.212
	fore = 0.196
	trigger = -1.0
	fold = 1.30
	guard = 1.15
	gait = 3.7
	breeze = Vector2(1.0, 0.0)
	# From nearest the camera to furthest: the lit flap, the plum one behind it and two of lining.
	for tail: Array in [
		[Vector3(0.046, 0.034, 0.108), Vector3(-0.86, -1, 0.56), 0.184, 3],
		[Vector3(-0.072, 0.024, 0.040), Vector3(-1.75, -1, 0.02), 0.186, 3],
		[Vector3(-0.060, 0.006, -0.060), Vector3(-0.40, -1, -0.06), 0.188, 3],
		[Vector3(0.020, 0.000, -0.096), Vector3(0.10, -1, -0.10), 0.200, 2],
	]:
		var first := TAILS
		for trail: Trail in trails:
			first += trail.spots.size() - 1
		var flap := Trail.new(first, tail[3], HIPS, tail[0], tail[1], tail[2])
		flap.stiff = 9.0
		flap.weight = 26.0
		flap.drag = 5.5
		flap.flutter = 0.55
		flap.sweep = 0.8
		flap.arc = 0.35
		flap.buoy = 0.6
		trails.append(flap)


# --- Shape ---------------------------------------------------------------------------------------


func build_mesh() -> ArrayMesh:
	var kit := mould(23)
	kit.loud = [LAPEL, TRIM, HORN, GOLD, EYES, FACE_INK]
	kit.deep = [PLUM, LINING]
	for leg: int in 2:
		_leg(kit, THIGH + leg * 4, 1.0 - 2.0 * leg)
	_coat(kit)
	for side: int in 2:
		_arm(kit, ARM + side * 4)
	_hood(kit)
	stumps(kit, 0.040, 0.058, 0.050, 0.038, 0.060, 0.046)
	# The pads hide the ends of the shoulders, so they get their own.
	for side: float in [1.0, -1.0]:
		kit.wound(CHEST, Vector3(-0.006, 0.106, 0.184 * side), Vector3(0.1, -0.35, side), 0.052, GUN_ARM if side == trigger else FREE_ARM)
	return kit.build()


func _leg(kit: Facet, bone: int, side: float) -> void:
	# The near thigh stays in the shadow of the coat, so the flap over it and the leg never merge.
	kit.gloom = 1.0 if side > 0 else 0.45
	kit.paint(SHADED if side > 0 else HOSE)
	kit.skin(rows(kit, bone, [Vector4(-0.010, 0.070, 0.080, 0.062), Vector4(0.115, 0.080, 0.080, 0.066), Vector4(0.296, 0.050, 0.047, 0.045), Vector4(0.335, 0.051, 0.044, 0.045)]))
	kit.paint(HOSE)
	var limb := rows(kit, bone, [Vector4(0.318, 0.050, 0.046, 0.046)])
	limb += rows(kit, bone + 1, [Vector4(0.0, 0.050, 0.040, 0.046)])
	limb += rows(kit, bone + 2, [Vector4(0.052, 0.042, 0.056, 0.043), Vector4(0.136, 0.039, 0.068, 0.047), Vector4(0.268, 0.027, 0.035, 0.031), Vector4(0.352, 0.027, 0.031, 0.029)])
	kit.skin(limb)
	# A kneecap that catches the light.
	kit.paint(RUFF)
	kit.on(bone + 1)
	kit.hull([
		Vector3(0.066, -0.004, 0.0), Vector3(0.046, -0.058, 0.020), Vector3(0.046, -0.058, -0.020), Vector3(0.046, 0.052, 0.018), Vector3(0.046, 0.052, -0.018),
		Vector3(0.036, -0.006, 0.046), Vector3(0.036, -0.006, -0.046), Vector3(0.0, 0.0, 0.040), Vector3(0.0, 0.0, -0.040),
	])
	# Ankle boots with a turned-down cuff, a stacked heel and a toe you could pick a lock with.
	kit.paint(ROSE)
	kit.skin(rows(kit, bone + 2, [Vector4(0.264, 0.056, 0.066, 0.056), Vector4(0.302, 0.052, 0.060, 0.052), Vector4(0.340, 0.036, 0.042, 0.038)]))
	kit.on(bone + 3, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, side))
	kit.hull([
		Vector3(-0.036, 0.048, 0.028), Vector3(-0.036, 0.048, -0.028), Vector3(0.030, 0.050, 0.025), Vector3(0.030, 0.050, -0.025),
		Vector3(-0.054, -0.012, 0.027), Vector3(-0.054, -0.012, -0.027), Vector3(-0.046, -0.034, 0.025), Vector3(-0.046, -0.034, -0.025),
		Vector3(0.026, -0.036, 0.024), Vector3(0.026, -0.036, -0.024), Vector3(0.066, 0.000, 0.022), Vector3(0.066, 0.000, -0.022),
		Vector3(0.088, -0.052, 0.027), Vector3(0.088, -0.052, -0.027), Vector3(0.162, -0.030, 0.005), Vector3(0.162, -0.042, -0.005),
	])
	kit.paint(SUIT)
	kit.hull([
		Vector3(-0.058, -0.026, 0.025), Vector3(-0.058, -0.026, -0.025), Vector3(-0.012, -0.030, 0.024), Vector3(-0.012, -0.030, -0.024),
		Vector3(-0.054, -0.060, 0.018), Vector3(-0.054, -0.060, -0.018), Vector3(-0.026, -0.060, 0.018), Vector3(-0.026, -0.060, -0.018),
	])
	kit.hull([
		Vector3(0.014, -0.034, 0.024), Vector3(0.014, -0.034, -0.024), Vector3(0.088, -0.046, 0.030), Vector3(0.088, -0.046, -0.030),
		Vector3(0.080, -0.060, 0.027), Vector3(0.080, -0.060, -0.027), Vector3(0.170, -0.036, 0.005), Vector3(0.160, -0.050, -0.005),
	])
	kit.gloom = 1.0


func _arm(kit: Facet, bone: int) -> void:
	# The shooting arm is the far one, and it must never sink into the dark.
	kit.gloom = 0.25
	kit.paint(ROSE)
	var limb := rows(kit, bone, [Vector4(-0.036, 0.044, 0.044, 0.044), Vector4(0.028, 0.072, 0.064, 0.070), Vector4(0.104, 0.068, 0.056, 0.062), Vector4(0.176, 0.043, 0.039, 0.042)])
	limb += rows(kit, bone + 1, [Vector4(0.0, 0.050, 0.036, 0.043)])
	limb += rows(kit, bone + 2, [Vector4(0.040, 0.052, 0.046, 0.049), Vector4(0.100, 0.050, 0.047, 0.050)])
	kit.skin(limb)
	kit.paint(COAT)
	kit.skin(rows(kit, bone + 2, [Vector4(0.084, 0.048, 0.046, 0.048), Vector4(0.100, 0.060, 0.056, 0.060), Vector4(0.176, 0.074, 0.066, 0.072), Vector4(0.186, 0.050, 0.046, 0.050)]))
	kit.paint(GLOVE)
	_fist(kit, bone + 3, 1.26)
	kit.gloom = 1.0


func _coat(kit: Facet) -> void:
	kit.paint(SUIT)
	kit.skin(rows(kit, HIPS, [Vector4(-0.092, 0.042, 0.048, 0.054), Vector4(-0.018, 0.070, 0.076, 0.088), Vector4(0.040, 0.062, 0.062, 0.078)]))
	kit.paint(ROSE)
	var body := rows(kit, HIPS, [Vector4(0.030, 0.060, 0.060, 0.076)])
	body += rows(kit, WAIST, [Vector4(0.0, 0.056, 0.050, 0.068)])
	body += rows(kit, CHEST, [Vector4(0.0, 0.070, 0.060, 0.088), Vector4(0.080, 0.096, 0.082, 0.128), Vector4(0.138, 0.078, 0.078, 0.114), Vector4(0.178, 0.040, 0.048, 0.052)])
	kit.skin(body)
	# A dark shirt down the open front, and pale lapels to frame it.
	kit.paint(SUIT)
	var shirt := []
	for row: Array in [[HIPS, 0.030, 0.080, 0.032], [WAIST, 0.0, 0.078, 0.036], [CHEST, 0.0, 0.092, 0.042], [CHEST, 0.085, 0.118, 0.054], [CHEST, 0.150, 0.098, 0.048], [CHEST, 0.184, 0.064, 0.036]]:
		kit.on(row[0])
		var x: float = row[2]
		var z: float = row[3]
		shirt.append(kit.outline(row[1], [Vector2(x, 0), Vector2(x - 0.018, z), Vector2(x - 0.060, z * 0.8), Vector2(x - 0.060, -z * 0.8), Vector2(x - 0.018, -z)]))
	kit.skin(shirt)
	for side: float in [1.0, -1.0]:
		kit.on(CHEST, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, side))
		kit.paint(LAPEL)
		kit.hull([
			Vector3(0.124, 0.134, 0.044), Vector3(0.090, 0.112, 0.128), Vector3(0.112, 0.060, 0.106), Vector3(0.130, 0.050, 0.048),
			Vector3(0.090, -0.078, 0.036), Vector3(0.060, 0.080, 0.070),
		])
		# Padded shoulders with a peak. They belong to the coat, so they hold whatever the arm does.
		kit.paint(ROSE)
		kit.gloom = 0.5
		kit.hull([
			Vector3(-0.086, 0.196, 0.110), Vector3(0.026, 0.206, 0.128), Vector3(0.080, 0.150, 0.134), Vector3(-0.010, 0.150, 0.080),
			Vector3(0.070, 0.070, 0.168), Vector3(-0.088, 0.078, 0.164), Vector3(-0.030, 0.162, 0.222), Vector3(0.036, 0.142, 0.220),
			Vector3(-0.006, 0.076, 0.226), Vector3(-0.004, 0.036, 0.162),
		])
		kit.gloom = 1.0
	# A gold clasp at the throat, and a belt to match.
	kit.paint(GOLD, 0.15)
	kit.on(CHEST)
	kit.facet(Vector3(0.100, 0.168, -0.024), Vector3(0.100, 0.168, 0.024), Vector3(0.124, 0.112, 0.0))
	kit.paint(RUFF)
	kit.skin(rows(kit, HIPS, [Vector4(0.006, 0.076, 0.076, 0.096), Vector4(0.046, 0.068, 0.066, 0.084)]))
	kit.paint(GOLD, 0.15)
	kit.on(HIPS, Vector3(0.076, 0.026, 0.0))
	kit.box(Vector3(0.024, 0.056, 0.066))
	# The skirt of the coat, open at the front, from which the tails hang.
	var low := []
	var high := []
	for i: int in 8:
		var turn := lerpf(0.50, TAU - 0.75, i / 7.0)
		high.append(Vector3(cos(turn) * 0.068, 0.020, sin(turn) * 0.088))
		low.append(Vector3(cos(turn) * 0.088 - 0.010, -0.050 if i % 2 else -0.072, sin(turn) * 0.110))
	kit.on(HIPS)
	_sheet(kit, low, high, COAT, LINING)
	kit.grain = 0.07
	ribbon(kit, trails[3], [0.042, 0.050, 0.0], 0.20, LINING, PLUM)
	ribbon(kit, trails[2], [0.046, 0.060, 0.050, 0.0], 0.20, LINING, PLUM)
	ribbon(kit, trails[1], [0.040, 0.056, 0.048, 0.0], 0.20, PLUM, LINING)
	ribbon(kit, trails[0], [0.056, 0.066, 0.066, 0.056], 0.20, ROSE, LINING, 0.10, 0.55, TRIM)
	kit.grain = 0.05
	# The collar wraps the hood: high at the back, falling in a wing to the throat on each side.
	low = []
	high = []
	for spot: Array in [
		[Vector3(0.122, 0.092, 0.058), Vector3(0.128, 0.140, 0.058)], [Vector3(0.076, 0.136, 0.136), Vector3(0.090, 0.206, 0.124)],
		[Vector3(-0.044, 0.176, 0.150), Vector3(-0.056, 0.290, 0.140)], [Vector3(-0.088, 0.158, 0.046), Vector3(-0.122, 0.262, 0.050)],
	]:
		low.append(spot[0])
		high.append(spot[1])
	for i: int in range(3, -1, -1):
		low.append(low[i] * Vector3(1, 1, -1))
		high.append(high[i] * Vector3(1, 1, -1))
	var hem := []
	for i: int in low.size():
		hem.append(high[i].lerp(low[i], 0.17))
	kit.on(CHEST)
	kit.gloom = 0.3
	_sheet(kit, low, hem, RUFF, INSIDE)
	_sheet(kit, hem, high, TRIM, TRIM)
	kit.gloom = 1.0


func _hood(kit: Facet) -> void:
	kit.gloom = 0.0
	kit.paint(SUIT)
	kit.skin(rows(kit, CHEST, [Vector4(0.15, 0.036, 0.038, 0.038)]) + rows(kit, HEAD, [Vector4(0.03, 0.034, 0.040, 0.036)]))
	# A mask as dark as a cave, set flat enough that both eyes face the camera.
	kit.paint(FACE_INK)
	kit.on(HEAD, Vector3.ZERO, Vector3.ZERO, SKULL_SIZE)
	kit.hull([
		Vector3(0.078, 0.142, 0.072), Vector3(0.078, 0.142, -0.072), Vector3(0.100, 0.128, 0.014), Vector3(0.100, 0.128, -0.014),
		Vector3(0.082, 0.034, 0.066), Vector3(0.082, 0.034, -0.066), Vector3(0.106, 0.060, 0.0), Vector3(0.082, -0.044, 0.018), Vector3(0.082, -0.044, -0.018),
		Vector3(0.000, 0.000, 0.040), Vector3(0.000, 0.000, -0.040),
	])
	# A lighter fold over the nose and cheeks, so there is a face in there.
	kit.paint(CHEEK)
	kit.hull([
		Vector3(0.108, 0.070, 0.0), Vector3(0.090, 0.036, 0.056), Vector3(0.090, 0.036, -0.056), Vector3(0.126, 0.026, 0.0),
		Vector3(0.100, -0.024, 0.0), Vector3(0.080, 0.020, 0.0),
	])
	# The cowl is a dome that bulges at the back and falls away from the face.
	kit.paint(ROSE)
	kit.hull([
		Vector3(-0.030, 0.216, 0.022), Vector3(-0.030, 0.216, -0.022), Vector3(0.052, 0.200, 0.030), Vector3(0.052, 0.200, -0.030),
		Vector3(0.078, 0.140, 0.082), Vector3(0.078, 0.140, -0.082), Vector3(0.050, 0.034, 0.088), Vector3(0.050, 0.034, -0.088),
		Vector3(0.026, -0.044, 0.058), Vector3(0.026, -0.044, -0.058), Vector3(-0.026, 0.112, 0.104), Vector3(-0.026, 0.112, -0.104),
		Vector3(-0.086, 0.172, 0.046), Vector3(-0.086, 0.172, -0.046), Vector3(-0.116, 0.082, 0.040), Vector3(-0.116, 0.082, -0.040),
		Vector3(-0.086, -0.040, 0.050), Vector3(-0.086, -0.040, -0.050),
	])
	# The brow hangs over it in a V.
	kit.hull([
		Vector3(0.046, 0.206, 0.030), Vector3(0.046, 0.206, -0.030), Vector3(0.072, 0.146, 0.086), Vector3(0.072, 0.146, -0.086),
		Vector3(0.092, 0.138, 0.080), Vector3(0.092, 0.138, -0.080), Vector3(0.124, 0.094, 0.0), Vector3(0.108, 0.160, 0.020), Vector3(0.108, 0.160, -0.020),
	])
	# Eyes like two blades, wide at the temple and closing on the nose.
	kit.paint(EYES, 1.0)
	for side: float in [1.0, -1.0]:
		kit.on(FACE, Vector3.ZERO, Vector3.ZERO, SKULL_SIZE * Vector3(1, 1, side))
		kit.quad(Vector3(0.088, 0.128, 0.070), Vector3(0.092, 0.080, 0.066), Vector3(0.112, 0.054, 0.010), Vector3(0.109, 0.080, 0.011))
	# Horns grow out of the temples with a pale leading edge.
	for side: float in [1.0, -1.0]:
		var tip := Vector3(-0.034 - 0.014 * side, 0.385, 0.062)
		var root := [
			Vector3(0.082, 0.130, 0.080), Vector3(0.030, 0.122, 0.104), Vector3(-0.030, 0.158, 0.090),
			Vector3(-0.008, 0.208, 0.034), Vector3(0.054, 0.194, 0.040),
		]
		var middle := Vector3.ZERO
		for spot: Vector3 in root:
			middle += spot / root.size()
		kit.on(HAT, Vector3.ZERO, Vector3.ZERO, SKULL_SIZE * Vector3(1, 1, side))
		for i: int in root.size():
			var j := (i + 1) % root.size()
			var bend_a: Vector3 = root[i].lerp(tip, 0.42) + (root[i] - middle) * 0.10
			var bend_b: Vector3 = root[j].lerp(tip, 0.42) + (root[j] - middle) * 0.10
			kit.paint(HORN if i == 4 else ROSE)
			kit.quad(root[i], bend_a, bend_b, root[j])
			kit.facet(bend_a, tip, bend_b)
	kit.gloom = 1.0


# Ribs below his shoulder pads, and a skull that sticks out of the hood.
func grim(kit: Facet) -> void:
	_cage(kit, [Vector4(-0.030, 0.088, 0.066, 0.100), Vector4(0.030, 0.108, 0.074, 0.116), Vector4(0.080, 0.126, 0.084, 0.134)])
	_skull(kit, SKULL_SIZE, [Vector3(0.146, 0.042, 0.058), Vector3(0.118, 0.134, 0.044), Vector3(0.070, 0.142, 0.076), Vector3(0.142, 0.086, 0.028),
		Vector3(0.100, 0.060, 0.078), Vector3(0.100, 0.038, 0.060), Vector3(0.040, 0.070, 0.062)],
		[Vector3(0.136, 0.006, 0.050), Vector3(0.124, -0.034, 0.032), Vector3(0.070, 0.014, 0.054), Vector3(0.046, -0.012, 0.050), Vector3(0.080, -0.038, 0.036), Vector3(0.040, 0.034, 0.056)],
		Vector3(0.114, 0.084, 0.044), Vector3(0.060, 0.056, 0.060))


func cuff(kit: Facet) -> void:
	kit.paint(TRIM)
	for i: int in 4:
		kit.on(GUN + 1, Vector3(0, 0.30, 0), Vector3(0, PI * 0.5 * i, -PI * 0.5))
		kit.spike(kit.ring(0.06, 0.055, 0.055, 0.055, 4), Vector3(0, 0.19, 0))


# --- Motion --------------------------------------------------------------------------------------


func idle() -> void:
	# Dancing on the spot to a tune only he can hear, one toe tapping out the beat.
	var sway := sin(clock * 6.2)
	var bounce := absf(cos(clock * 6.2))
	hips(-0.05 + 0.020 * sway, 0.628 + 0.018 * bounce, 0.26, 0.42 + 0.05 * sway, 0.05 * sway)
	near_foot(-0.525, 0.0, 0.070, 0.30)
	far_foot(0.150, 0.090 + 0.045 * (1.0 - bounce), -0.050, 1.25 - 0.22 * (1.0 - bounce))
	sight(0.04, 0.40, 1.10 - 0.07 * sway, 0.80)
	dials[COCK] = 0.10 * sway
	dials[NOD] += 0.07 * (1.0 - bounce)
	off(Vector3(-0.190 + 0.022 * sway, -0.246 - 0.026 * bounce, 0.070), Vector3(-1.0, 0.55, 0.3))


func run() -> void:
	var beat := cos(TAU * stride)
	if speed >= 0:
		hips(-0.05, 0.600 + 0.040 * cos(2.0 * TAU * (stride - 0.44)), 0.36, 0.16 - 0.18 * beat)
		pace(LOPE, stride, 0.048, -0.048, 1.06)
		sight(0.12, 0.38 + 0.08 * beat, 0.95 + 0.16 * beat, 0.74)
		swing_off(-0.95 + 0.80 * beat, 0.95 + 0.25 * beat, 0.20, 0.06)
	else:
		# Sliding away, still facing you.
		hips(-0.02, 0.598 + 0.012 * cos(2.0 * TAU * stride), -0.10, 0.25)
		pace(MOONWALK, stride, 0.050, -0.050)
		sight(0.02, 0.44, 0.95, 0.74)
		dials[NOD] += 0.10 * sin(TAU * stride * 2.0)
		swing_off(-0.55 + 0.45 * beat, 1.0, 0.25, 0.1)


func leap() -> void:
	# A flying kick: one leg dead level, the other tucked, arms thrown wide.
	var up := clampf(rise / 22.0, 0, 1)
	var way := 1.0 if speed > -1.0 else -1.0
	var reach := clampf(absf(speed) / 6.0, 0.0, 1.0)
	hips(-0.10 * reach * way, 0.584, lerpf(0.02, -0.16, reach) * way, 0.35)
	near_foot(lerpf(-0.06, -0.20 * way, reach), lerpf(lerpf(0.10, 0.04, up), 0.20, reach), 0.055, lerpf(1.40, 1.20, reach))
	far_foot(lerpf(0.16, 0.74 * way, reach), lerpf(0.28, lerpf(0.38, 0.52, up), reach), -0.050, lerpf(1.10, -0.55 * way, reach))
	sight(0.10 * reach, 0.40, 1.00, 0.74)
	swing_off(-1.55 - 0.35 * up, 0.45, 0.30)


func fall() -> void:
	# Coming down the stairs nobody else can see.
	var step := sin(clock * 9.0) * 0.05
	hips(0.0, 0.624, -0.05, 0.35)
	near_foot(-0.12, 0.02 + step, 0.050, 1.20)
	far_foot(0.22, 0.27 - step, -0.050, 0.85)
	sight(0.02, 0.40, 1.00, 0.76)
	swing_off(-2.05 + step * 2.0, 0.40, 0.35)


func flip() -> void:
	# A pirouette on nothing: one whirl under a face that never leaves you, the coat a disc at the hips.
	var t := clampf(since / 0.34, 0, 1)
	var open := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.78, 1.0, t))
	dials[TWIRL] = TAU * smoothstep(0.0, 1.0, t)
	dials[SPLAY] = 0.9 * open
	dials[FLARE] = 0.8 * open
	hips(0.0, 0.600, 0.0, 0.35 * (1.0 - open))
	near_foot(lerpf(-0.12, -0.02, open), lerpf(0.04, -0.11, open), 0.030, 1.45)
	far_foot(lerpf(0.22, 0.12, open), lerpf(0.24, 0.31, open), -0.030, 1.30)
	sight(0.0, 0.55, 0.6, 0.0, 0.0)
	head(-aim.angle() * 0.62 + 0.04, wrapf(0.40 - dials[TWIRL], -PI, PI))
	fling(lerpf(-1.75, -2.15, open), -0.35, 0.25)


func cling() -> void:
	var step := sin(climb * 34.0) if climb < 0.28 else 0.0
	var idle_foot := sin(clock * 6.0) * 0.012
	if grip > 0:
		hips(-0.12, 0.544, -0.16, 0.3)
		near_foot((0.1875 - ankle) * grip, 0.04 + 0.10 * step, 0.060, -PI / 2)
		far_foot((0.1875 - ankle) * grip, 0.34 - 0.10 * step, -0.060, -PI / 2)
		sight(0.15, 0.25, 0.6, 0.45)
		grab(-1, Vector3(0.160, 1.04 - 0.10 * step, 0.12), Vector3(-0.6, -0.6, 0.3))
	else:
		# Leaning on the wall as if waiting for a lift.
		hips(0.05, 0.594, -0.10, 0.5)
		near_foot((0.1875 - ankle) * grip, 0.26 + 0.08 * step, 0.060, PI / 2)
		far_foot(0.16, -0.06 + 0.06 * step + idle_foot, -0.050, 0.6)
		sight(0.02, 0.40, 1.00, 0.80)
		off(Vector3(-0.010, 0.215, 0.06), Vector3(-0.25, 0.5, 1.0))


func kick() -> void:
	var t := clampf(since / 0.22, 0, 1)
	hips(0.02, 0.594, 0.52, 0.2)
	near_foot(lerpf(-0.62, -0.50, t), lerpf(0.20, 0.12, t), 0.050, 1.35)
	far_foot(0.24, 0.40, -0.040, 1.0)
	sight(-0.10, 0.4, 0.95, 0.70)
	swing_off(-1.5, 0.25, 0.35)


func dash() -> void:
	# Snatches it like a dancer: one long leg out behind, the other knee drawn up.
	var flutter := sin(clock * 34.0) * 0.02
	dials[STRETCH] = 0.10 * exp(-since * 14.0)
	hips(0, 0, 0.10)
	torso(-0.12, -0.45, -0.30)
	head(-1.10, 0.55)
	var at := soar()
	near_foot(at.x - 0.16 + flutter, at.y - 0.78, 0.05, 1.45)
	far_foot(at.x + 0.12 - flutter, at.y - 0.40, -0.05, 1.0)
	swing_gun(-0.75, -0.15, 0.20)


func lunge() -> void:
	# A duelist's lunge that forgot the sword, upright and wide, with the free hand up behind for show.
	var at := lerpf(-0.50, -0.42, smoothstep(0.0, 0.12, since))
	hips(at, 0.38, 0.35, 0.1)
	torso(0.05, 1.15)
	head(0.05, 0.75)
	near_foot(at + 0.52, 0.0, 0.05)
	far_foot(at - 0.60, 0.0, -0.05, 0.2)
	swing_off(-2.2, 1.0, 0.25)
	thrust()


func tuck() -> void:
	# Folds up like a card trick: one whirl with his arms crossed.
	var t := clampf(since / 0.16, 0, 1)
	dials[TWIRL] = TAU * smoothstep(0.0, 1.0, t)
	dials[FLARE] = 0.8 * sin(PI * t)
	hips(-0.06, 0.48, 0.20, 0.30)
	stomp(-0.02)
	duck()
	sight(0.30, 0.30, 0.6, 0.45)
	grab(CHEST, Vector3(0.150, 0.085, -0.070), Vector3(0.3, -0.7, 0.9))


func boots() -> void:
	# Heels first with his arms out. Ta-da.
	var shake := sin(clock * 38.0) * 0.012
	hips(0, 0.65, 0, 0.5)
	stomp(-0.09, shake)
	torso(0, 0.5)
	head(0.30, 0.6)
	swing_gun(2.2, 0.15, 0.6)
	swing_off(-2.2, -0.15, 0.6)


func perch() -> void:
	# Both feet on your head, a quick bow, and up with his arms wide.
	var up := bounce()
	hips(-0.06, lerpf(0.40, 0.56, up), lerpf(0.55, -0.08, up), 0.4)
	torso(lerpf(0.55, -0.20, up), 0.3)
	head(lerpf(0.4, -0.35, up), 0.6)
	swing_gun(lerpf(0.9, 2.3, up), lerpf(1.6, 0.1, up), 0.5)
	swing_off(lerpf(-1.6, -2.3, up), lerpf(0.3, -0.1, up), 0.5)


func kneel() -> void:
	# Down on one knee with his hand out, and nobody there to propose to. It sinks in.
	var alas := smoothstep(0.08, 0.20, since)
	hips(-0.08, 0.35, 0.05, 0.35)
	near_foot(-0.48, 0, 0.08, 1.35)
	far_foot(0.30, 0, -0.08, 0)
	slump()
	torso(lerpf(0.05, 0.50, alas), 0.4)
	head(lerpf(-0.10, 1.05, alas), 0.5)
	swing_off(lerpf(1.75, 0.55, alas), 0.1, 0.1)
	swing_gun(lerpf(0.3, 0.1, alas), lerpf(2.1, 0.3, alas), 0.05, 0.3)


func hold() -> void:
	# Swept off one leg, which goes up under the shot, and then swings all the way back like a dancer's to throw it.
	hips(-0.16, 0.35, -0.30)
	torso(0.05, -0.25)
	head(-0.30, 0.60)
	near_foot(0.62, 0.08, 0.10, -0.4)
	far_foot(-0.06, 0, -0.05, 0)
	var driven := dials.duplicate()
	hips(-0.36, 0.48, 0.75)
	torso(-0.10, -0.25)
	head(-0.05, 0.60)
	near_foot(-1.0, 0.80, 0.05, 1.8)
	far_foot(-0.20, 0, -0.05, 0)
	brace(driven)
	clasp(Vector3(-0.27, 0.18, 0.10), Vector3(-0.27, -0.17, -0.04))


func slide() -> void:
	# On both knees like a guitar hero, one arm flung out behind.
	var way := 1.0 if speed >= 0 else -1.0
	hips(-0.02 * way, 0.385, -0.42 * way, 0.25)
	if way < 0:
		dials[TOES] = PI
	near_foot(-0.28 * way, 0.03, 0.080, 1.45)
	far_foot(-0.22 * way, 0.03, -0.080, 1.45)
	sight(0.06 * way, 0.40, 0.95, 0.72)
	swing_off(-2.25, 0.22, 0.35)


func drop() -> void:
	# Straight down with arms folded, like a coffin.
	hips(0.0, 0.640, 0.0, 0.3)
	near_foot(-0.02, -0.04, 0.035, 1.35)
	far_foot(0.03, 0.00, -0.035, 1.25)
	sight(0.0, 0.32, 0.6, 0.45)
	grab(CHEST, Vector3(0.150, 0.085, -0.070), Vector3(0.3, -0.7, 0.9))


func launch() -> void:
	hips(0.0, 0.574, 0.02, 0.35)
	near_foot(-0.07, -0.17, 0.050, 1.5)
	far_foot(0.14, 0.26, -0.050, 1.2)
	sight(-0.12, 0.40, 1.00, 0.70)
	swing_off(-2.7, 0.12, 0.3)
	dials[STRETCH] = 0.10


func land() -> void:
	# A curtsey.
	var press := exp(-since * 10.0) * thud
	hips(-0.02, lerpf(0.594, 0.37, press), 0.10, 0.35)
	near_foot(-0.34, 0.0, 0.070, 0.85)
	far_foot(0.20, 0.0, -0.060, 0.0)
	sight(0.12 + 0.35 * press, 0.40, 1.00, 0.72)
	swing_off(-1.4 - 0.4 * press, 0.35, 0.45)


func hurt() -> void:
	hips(-0.05, 0.584, -0.50, 0.3)
	near_foot(0.10, 0.06, 0.060, 0.4)
	far_foot(0.38, 0.26, -0.050, -0.2)
	torso(0.55, 0.45)
	head(-0.45, 0.4)
	swing_gun(1.7, 0.6, 0.4)
	swing_off(-1.7, 0.4, 0.45)


func flung() -> void:
	# Spread out like a starfish, facing you and wheeling over backward. Every arm and leg grabs for something of its own.
	var beat := clock * 15.0
	wheel(-1.5)
	hips(0.0, 0.57, 0.0, 1.25)
	dials[TOES] = 1.2
	dials[SPLAY] = 0.5
	dials[FLARE] = 0.7
	legs(-0.80 + 0.28 * sin(beat), 0.80 + 0.28 * sin(beat * 1.1 + 2.0), Vector2.ONE * 0.66, 0.0)
	dials[NEAR_PITCH] = 0.0
	dials[FAR_PITCH] = 0.0
	sight(0.0, 0.90, 1.25, 1.0, 0.0)
	head(-0.10, 1.05, 0.25 * sin(clock * 8.5))
	swing_off(-2.30 + 0.45 * sin(beat * 0.9 + 1.0), -0.15, 0.12)


func hang() -> void:
	# Lounging on nothing, one knee up, head on a hand.
	var drift := sin(clock * 2.2)
	hips(0.02, 0.44 + 0.02 * drift, -1.12, 0.70)
	near_foot(0.54, 0.32, 0.060, 0.5)
	far_foot(0.32, 0.22, -0.060, 0.6)
	sight(0.42, 0.40, 0.95, 0.65)
	head(-0.25 - aim.angle() * 0.4, 0.70, 0.10 * drift)
	off(Vector3(-0.09, 0.13, 0.07), Vector3(-1.0, -0.7, 0.4))


func win() -> void:
	# A deep bow, then arms wide for the applause.
	var act := fposmod(clock, 1.9) / 1.9
	var low := smoothstep(0.05, 0.22, act) * (1.0 - smoothstep(0.48, 0.66, act))
	hips(-0.02 - 0.06 * low, 0.660 - 0.05 * low, 0.10 + 0.50 * low, 0.55)
	near_foot(-0.22, 0.0, 0.070, 0.2 + 0.4 * low)
	far_foot(0.22, 0.0, -0.060, -0.15)
	torso(-0.15 + 0.75 * low, 0.25)
	head(-0.25 + 1.0 * low, 0.6)
	swing_gun(lerpf(2.1, 0.5, low), lerpf(0.35, 2.0, low), lerpf(0.5, 0.1, low), 0.3 * low)
	swing_off(lerpf(-2.1, -1.9, low), 0.3, 0.5)


func boast() -> void:
	# Twice round on one toe with his coat flying, then a deep bow.
	var now := fposmod(since, SHOW)
	var whirl := sin(PI * clampf(now / 0.62, 0.0, 1.0))
	var low := _during(now, 1.05, 1.25, 1.95, 2.20)
	dials[TWIRL] = TAU * 2.0 * smoothstep(0.0, 0.62, now)
	dials[FLARE] = 0.9 * whirl
	hips(-0.02 - 0.06 * low, 0.660 - 0.05 * low + 0.03 * whirl, 0.10 + 0.50 * low, 0.55)
	near_foot(lerpf(-0.22, 0.0, whirl), 0.0, 0.070 * (1.0 - whirl), 0.2 + 0.4 * low + 0.6 * whirl)
	far_foot(lerpf(0.22, 0.12, whirl), 0.36 * whirl, -0.060, -0.15 + 0.6 * whirl)
	torso(-0.15 + 0.75 * low, 0.25)
	head(-0.25 + 1.0 * low, 0.6)
	swing_gun(lerpf(lerpf(2.1, 0.5, low), 2.95, whirl), lerpf(0.35, 2.0, low) * (1.0 - whirl), lerpf(0.5, 0.1, low), 0.3 * low)
	swing_off(lerpf(lerpf(-2.1, -1.9, low), -2.95, whirl), 0.3 * (1.0 - whirl), 0.5)


func sulk() -> void:
	# Woe is him. The back of his hand to his brow, further and further back on one leg, and he faints. Then he has to
	# look up: has nobody seen that?
	var drop := pow(clampf((since - FAINTS + 0.26) / 0.26, 0.0, 1.0), 2.0)
	var lain := maxf(0.0, since - FAINTS)
	var now := fposmod(lain, PEEKS)
	var peek := _during(now, 1.05, 1.20, 1.72, 1.86)
	var kick := exp(-6.0 * lain) if drop >= 1.0 else drop * drop
	var twitch := maxf(0.0, sin(TAU * (now - 0.55) / 0.24)) if now > 0.55 and now < 0.91 and lain > 0.0 else 0.0
	var reel := smoothstep(0.12, 0.74, since)
	var sway := 0.06 * sin(since * 13.0) * reel * (1.0 - drop)
	hips(lerpf(0.05 - 0.05 * reel, -0.13, drop), lerpf(0.665, 0.095, drop) + 0.05 * exp(-8.0 * lain) * absf(sin(lain * 13.0)), lerpf(0.02 - 0.42 * reel + sway, -1.50, drop), 0.75)
	near_foot(lerpf(-0.10, 0.56, drop), 0.42 * kick + 0.02 * drop, 0.075, -1.35 * drop)
	far_foot(lerpf(0.16 + 0.20 * reel, 0.52, drop), 0.20 * reel * (1.0 - drop) + 0.62 * kick + 0.13 * twitch, -0.065, lerpf(-0.45 * reel, -1.30, drop))
	torso(lerpf(-0.10 - 0.30 * reel, 0.0, drop) + 0.62 * peek, 0.15)
	head(lerpf(-0.25 - 0.60 * reel - sway, -1.42, drop) + 1.35 * peek, lerpf(0.75, 0.95, drop) - 0.55 * peek, 0.12)
	swing_gun(1.5, 1.5)
	swing_off(lerpf(-0.50 - 1.20 * reel - 3.0 * sway, 1.60, drop) - 0.45 * peek, lerpf(0.55, 0.0, drop), 0.45 + 0.5 * sin(PI * drop))
	kneeward = 1.45 * drop
	_woe = smoothstep(0.0, 0.18, since) * (1.0 - 0.75 * peek)
	_shut = smoothstep(0.0, 0.2, since) * (1.0 - peek)
	downed = drop > 0.6


func carry() -> void:
	if _woe > 0.0:
		_place(GUN_X, trigger, bones[HEAD] * Vector3(0.115, 0.125, -0.030), bones[CHEST].basis * Vector3(0.7, 0.8, trigger), _woe)


# The horns lag a beat behind the head and quiver when it stops. And he blinks.
func fuss(dt: float) -> void:
	var pull := clampf(speed * 0.016, -0.20, 0.20) + clampf(rise * 0.008, -0.16, 0.16) - 0.4 * gust
	_whipping += ((pull - _whip) * 420.0 - _whipping * 16.0) * dt
	_whip = clampf(_whip + _whipping * dt, -0.45, 0.45)
	bones[HAT] = bones[HEAD] * Transform3D(Basis(Vector3.BACK, _whip), Vector3.ZERO)
	var lids := 0.1 if fposmod(clock, 3.4) < 0.1 else 1.0 - 0.85 * _shut
	_woe = 0.0
	_shut = 0.0
	bones[FACE] = bones[HEAD] * Transform3D(Basis.from_scale(Vector3(1, lids, 1)), Vector3(0, 0.0735 * (1.0 - lids), 0))


# He dies with his eyes open.
func wreck() -> void:
	bones[FACE] = bones[HEAD]


# Eyes half shut and horns folded back, further for a bite.
func rot() -> void:
	bones[FACE] = bones[HEAD] * Transform3D(Basis.from_scale(Vector3(1, 0.45, 1)), Vector3(0, 0.0735 * 0.55, 0))
	bones[HAT] = bones[HEAD] * Transform3D(Basis(Vector3.BACK, 0.45 + 0.25 * dials[GAPE] + _whip), Vector3.ZERO)
