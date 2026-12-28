extends "res://game/view/crew/bro.gd"

# Officer Brotocol. What was left of him after his last shift has been bolted into this: a chest like a safe door on a waist
# like a drainpipe, legs like two boilers, a very small helmet on top of it all, and the chin, which nothing could dent. He
# moves in clicks, one part at a time, and his face never does.

# The red line in his visor is a part of its own, because it can go out.
const SCAN := 57
const STEEL := [Color("e6f4fd"), Color("a2c0dd"), Color("4c6596")]
const GLEAM := [Color("ffffff"), Color("f2faff"), Color("bcd6ee")]
const NAVY := [Color("3a4d78"), Color("1f2e4a"), Color("141b38")]
const JOINT := [Color("3a3d63"), Color("262747"), Color("16163a")]
const SKIN := [Color("ffe0c0"), Color("f5bf92"), Color("c27d60")]
const CLEFT := [Color("c98a68"), Color("a86a50"), Color("74453c")]
const SLIT := [Color("1c1c38"), Color("101026"), Color("08081a")]
const RED := [Color("ff6a58"), Color("ff2a3a"), Color("c8102e")]
const BRASS := [Color("ffe27c"), Color("e9b03c"), Color("a5662a")]
const BADGE := Vector3(0.206, 0.132, 0.120)

# The door on his chest, cut by cut from the bottom to the top. Each is one half of a rim, from the middle in front round to the
# middle behind: (forward, up, to the side). It's widest across the top, and in front it arches up over his belly.
const DOOR := [
	[Vector3(0.118, 0.066, 0), Vector3(0.126, 0.048, 0.049), Vector3(0.130, -0.022, 0.090), Vector3(0.090, -0.038, 0.123),
		Vector3(-0.026, -0.038, 0.137), Vector3(-0.084, -0.036, 0.102), Vector3(-0.098, -0.032, 0.042), Vector3(-0.096, -0.032, 0)],
	[Vector3(0.138, 0.058, 0), Vector3(0.147, 0.038, 0.058), Vector3(0.152, -0.036, 0.107), Vector3(0.106, -0.052, 0.146),
		Vector3(-0.030, -0.052, 0.162), Vector3(-0.098, -0.048, 0.121), Vector3(-0.114, -0.042, 0.049), Vector3(-0.112, -0.042, 0)],
	[Vector3(0.166, 0.068, 0), Vector3(0.177, 0.057, 0.070), Vector3(0.184, 0.004, 0.160), Vector3(0.130, -0.010, 0.216),
		Vector3(-0.036, -0.010, 0.232), Vector3(-0.118, -0.008, 0.169), Vector3(-0.136, -0.006, 0.058), Vector3(-0.132, -0.006, 0)],
	[Vector3(0.172, 0.079, 0), Vector3(0.188, 0.073, 0.058), Vector3(0.188, 0.066, 0.186), Vector3(0.140, 0.060, 0.244),
		Vector3(-0.040, 0.056, 0.255), Vector3(-0.126, 0.056, 0.190), Vector3(-0.144, 0.056, 0.058), Vector3(-0.140, 0.056, 0)],
	[Vector3(0.192, 0.088, 0), Vector3(0.216, 0.081, 0.052), Vector3(0.210, 0.077, 0.191), Vector3(0.156, 0.073, 0.258),
		Vector3(-0.040, 0.070, 0.269), Vector3(-0.130, 0.070, 0.200), Vector3(-0.148, 0.070, 0.058), Vector3(-0.144, 0.070, 0)],
	[Vector3(0.182, 0.178, 0), Vector3(0.202, 0.178, 0.058), Vector3(0.192, 0.176, 0.186), Vector3(0.140, 0.172, 0.248),
		Vector3(-0.040, 0.169, 0.255), Vector3(-0.128, 0.169, 0.193), Vector3(-0.146, 0.172, 0.058), Vector3(-0.142, 0.172, 0)],
	[Vector3(0.122, 0.220, 0), Vector3(0.132, 0.220, 0.052), Vector3(0.124, 0.218, 0.151), Vector3(0.086, 0.216, 0.195),
		Vector3(-0.036, 0.213, 0.200), Vector3(-0.102, 0.213, 0.151), Vector3(-0.120, 0.216, 0.052), Vector3(-0.116, 0.216, 0)],
	[Vector3(0.066, 0.240, 0), Vector3(0.070, 0.240, 0.035), Vector3(0.064, 0.239, 0.081), Vector3(0.044, 0.238, 0.102),
		Vector3(-0.024, 0.238, 0.107), Vector3(-0.060, 0.238, 0.081), Vector3(-0.072, 0.239, 0.035), Vector3(-0.070, 0.239, 0)],
]

# (phase, x, y, pitch). A foot is on the ground from 0.30 to -0.30, for 0.30 of a stride.
const STAMP := [
	Vector4(0.0, 0.30, 0.0, -0.20), Vector4(0.15, 0.0, 0.0, 0.0), Vector4(0.30, -0.30, 0.01, 0.50),
	Vector4(0.44, -0.33, 0.22, 1.0), Vector4(0.64, 0.10, 0.40, 0.50), Vector4(0.84, 0.33, 0.22, -0.10),
]

# A pose wants the red line out.
var _dark := false
# How far his feet are turned out, and how far a pose wants them to be.
var _splay := 0.0
var _apart := 0.0


func _init() -> void:
	mitt = STEEL
	super()
	thigh = 0.36
	shin = 0.36
	ankle = 0.075
	hip = 0.112
	toe = 0.176
	heel = 0.094
	sole = Vector3(0.188, 0.101, 0.150)
	loin = 0.065
	trunk = 0.150
	neck = Vector3(0, 0.312, 0)
	shoulder = Vector3(0, 0.124, 0.294)
	arm = 0.252
	fore = 0.220
	head_size = 0.70
	stands = 0.770
	hauls = Vector3(20.0, 0.40, 0.62)
	lasts = Vector2(0.9, 0.9)
	marches = true
	startled = Vector2(2.0, 2.0)
	clears = 0.194
	yields = 0.6
	draws = Vector2(-0.20, 0.85)
	# He's a plank: his back doesn't bend for anybody.
	# Everything of him is at a right angle, so this is too.
	waits = [Vector3(0.02, -0.06, 0.26), Vector3(0.08, -0.04, 0.26), Vector3(0.06, -0.06, 0.26), Vector3(-0.384, -0.10, 0.17)]
	tucks = Vector3(-0.4, -1, 0.1)
	nods = 0.40
	stoops = 0.095
	leans = 0.0
	strides = 0.205
	gait = 2.0
	eye_at = Vector3(0.068, 0.084, 0.027)
	# Narrow at the top, and a jaw wider than the helmet.
	skull_cuts = [
		[-0.078, [Vector2(0.112, 0), Vector2(0.113, 0.050), Vector2(0.066, 0.066), Vector2(0.012, 0.056), Vector2(-0.024, 0.040), Vector2(-0.042, 0.020), Vector2(-0.044, 0)]],
		[-0.050, [Vector2(0.138, 0), Vector2(0.140, 0.062), Vector2(0.080, 0.086), Vector2(0.012, 0.078), Vector2(-0.038, 0.054), Vector2(-0.062, 0.026), Vector2(-0.066, 0)]],
		[0.004, [Vector2(0.116, 0), Vector2(0.115, 0.054), Vector2(0.070, 0.077), Vector2(0.008, 0.074), Vector2(-0.046, 0.057), Vector2(-0.074, 0.030), Vector2(-0.078, 0)]],
		[0.060, [Vector2(0.092, 0), Vector2(0.087, 0.036), Vector2(0.056, 0.060), Vector2(0.004, 0.064), Vector2(-0.050, 0.060), Vector2(-0.082, 0.032), Vector2(-0.088, 0)]],
		[0.130, [Vector2(0.086, 0), Vector2(0.080, 0.034), Vector2(0.052, 0.058), Vector2(0.002, 0.064), Vector2(-0.050, 0.060), Vector2(-0.084, 0.032), Vector2(-0.090, 0)]],
	]


func pieces() -> PackedInt32Array:
	var owners := super()
	owners[SCAN] = SKULL
	return owners


func build_mesh() -> ArrayMesh:
	var kit := mould(1)
	kit.scales[SCAN] = head_size
	_bodywork(kit)
	for far: int in 2:
		_leg_plates(kit, far)
		_arm_plates(kit, far)
	_open_hand(kit, SPREAD, STEEL, -1.0, 1.4)
	_open_hand(kit, SPREAD + 1, STEEL, 1.0, 1.4)
	_fanned_hand(kit, STEEL, -1.0, 1.38, 1.12)
	_looks(kit)
	stumps(kit, 0.046, 0.068, 0.050, 0.042, 0.074, 0.050)
	return kit.build()


# The rim of something that isn't level: points on the camera's side, from front to back.
static func _rim(bone: int, half: Array) -> Facet.Ring:
	var all := PackedVector3Array(half)
	for i: int in range(half.size() - 2, 0, -1):
		all.append(half[i] * Vector3(1, 1, -1))
	return Facet.Ring.new(bone, all)


# Something painted on: a stroke from one spot to another that faces "out".
static func _stroke(kit: Facet, from: Vector3, to: Vector3, out: Vector3, wide: float) -> void:
	var side := (to - from).cross(out).normalized() * wide * 0.5
	kit.bare = true
	kit.quad(from + side, to + side, to - side, from - side)
	kit.bare = false


func _bodywork(kit: Facet) -> void:
	# His belly is a rubber bellows.
	kit.paint(JOINT)
	var folds := []
	for cut: Array in [
		[HIPS, 0.040, 0.060], [HIPS, 0.060, 0.082], [WAIST, 0.017, 0.064], [WAIST, 0.039, 0.082], [WAIST, 0.061, 0.064],
		[WAIST, 0.083, 0.082], [CHEST, -0.045, 0.064], [CHEST, -0.023, 0.082], [CHEST, -0.001, 0.064], [CHEST, 0.021, 0.082], [CHEST, 0.050, 0.070],
	]:
		var wide: float = cut[2]
		kit.on(cut[0])
		folds.append(kit.ring(cut[1], wide * 0.90, wide * 0.86, wide, 8, PI / 8))
	kit.skin(folds, false, false)
	kit.paint(NAVY)
	kit.skin(_cuts(kit, [
		[HIPS, -0.104, 0.044, 0.044, 0.024], [HIPS, -0.060, 0.082, 0.080, 0.056],
		[HIPS, -0.010, 0.096, 0.092, 0.112], [HIPS, 0.030, 0.090, 0.086, 0.110],
	]))
	# A belt, and a plate in front and behind.
	kit.paint(STEEL)
	kit.skin(_cuts(kit, [
		[HIPS, 0.018, 0.100, 0.096, 0.112], [HIPS, 0.028, 0.108, 0.104, 0.122],
		[HIPS, 0.054, 0.102, 0.098, 0.116], [HIPS, 0.064, 0.084, 0.080, 0.098],
	]))
	for way: float in [1.0, -1.0]:
		var plate := []
		for side: float in [1.0, -1.0]:
			for at: Vector3 in [
				Vector3(0.106, 0.040, 0.052), Vector3(0.118, -0.008, 0.044), Vector3(0.104, -0.056, 0.031), Vector3(0.060, -0.108, 0.014),
				Vector3(0.030, 0.040, 0.052), Vector3(0.020, -0.096, 0.014),
			]:
				plate.append(at * Vector3(way, 1, side))
		kit.on(HIPS)
		kit.hull(plate)
	var cuts := []
	for half: Array in DOOR:
		cuts.append(_rim(CHEST, half))
	# Hollow underneath, and a dark line under the two big plates.
	kit.on(CHEST)
	kit.paint(JOINT)
	kit.skin(cuts.slice(0, 2), true, false)
	kit.skin(cuts.slice(3, 5), false, false)
	kit.skin(cuts.slice(6, 8), false, true)
	kit.paint(STEEL)
	kit.skin(cuts.slice(1, 4), false, false)
	# They're dark under the arms, so that the arms stand out from them.
	kit.around = _twice([STEEL, STEEL, STEEL, JOINT, STEEL, STEEL, STEEL])
	kit.skin(cuts.slice(4, 7), false, false)
	kit.around = []
	kit.gloom = 0.0
	kit.paint(JOINT)
	for side: float in [1.0, -1.0]:
		for y: float in [0.095, 0.121, 0.147]:
			_stroke(kit, Vector3(-0.1490, y, 0.074 * side), Vector3(-0.1388, y, 0.153 * side), Vector3.LEFT, 0.013)
	# The seam down the middle.
	kit.paint(NAVY)
	_stroke(kit, Vector3(0.1970, 0.0880, 0), Vector3(0.1870, 0.1782, 0), Vector3.RIGHT, 0.013)
	_stroke(kit, Vector3(0.1870, 0.1782, 0), Vector3(0.1255, 0.2240, 0), Vector3(0.58, 0.81, 0), 0.013)
	# Where the light catches on it.
	kit.paint(GLEAM, 0.7)
	for side: float in [1.0, -1.0]:
		_stroke(kit, Vector3(0.1686, 0.2027, 0.065 * side), Vector3(0.1618, 0.2011, 0.151 * side), Vector3(0.50, 0.87, 0), 0.013)
	kit.bare = true
	kit.quad(Vector3(0.2158, 0.0946, -0.077), Vector3(0.2146, 0.0946, -0.102), Vector3(0.2021, 0.1584, -0.137), Vector3(0.2039, 0.1584, -0.111))
	kit.bare = false
	var shield := PackedVector2Array([
		Vector2(0.026, 0.024), Vector2(0, 0.034), Vector2(-0.026, 0.024), Vector2(-0.023, -0.010), Vector2(0, -0.036), Vector2(0.023, -0.010)])
	kit.paint(JOINT)
	kit.on(CHEST, BADGE, Vector3(-0.163, PI / 2, 0), Vector3.ONE * 1.18)
	kit.plate(shield, 0.006)
	kit.paint(BRASS, 0.3)
	kit.on(CHEST, BADGE + Vector3(0.005, 0, 0), Vector3(-0.163, PI / 2, 0), Vector3.ONE * 0.94)
	kit.plate(shield, 0.012, 0.72)
	kit.gloom = 1.0


# A cover over a bolt, with a dark middle. It faces along its own +Y.
static func _disc(kit: Facet, bone: int, at: Vector3, turn: Vector3, wide: float, thick: float) -> void:
	kit.on(bone, at, turn)
	kit.paint(STEEL)
	var rings := []
	for cut: Vector2 in [Vector2(0, wide), Vector2(thick * 0.7, wide), Vector2(thick, wide * 0.76)]:
		rings.append(kit.ring(cut.x, cut.y, cut.y, cut.y, 8, PI / 8))
	kit.skin(rings, false)
	kit.paint(JOINT)
	kit.bare = true
	var hole := wide * 0.42
	kit.skin([kit.ring(thick, hole, hole, hole, 8, PI / 8), kit.ring(thick + 0.002, hole, hole, hole, 8, PI / 8)], false)
	kit.bare = false


# A boot, cut through at some height.
static func _tread(kit: Facet, y: float, front: float, back: float, side: float) -> Facet.Ring:
	return kit.outline(y, _mirrored([
		Vector2(front, 0), Vector2(front * 0.92, side * 0.64), Vector2(front * 0.46, side),
		Vector2(-back * 0.50, side * 0.94), Vector2(-back, side * 0.62), Vector2(-back, 0)]))


# A leg: steel shells like boilers over dark joints, and brighter edges above the knee, down the shin and on the toe. It has to
# be as light as the rest of him: with dark legs he passes for the one in the long black coat from across a room.
func _leg_plates(kit: Facet, far: int) -> void:
	var leg := THIGH + 4 * far
	kit.paint(JOINT)
	kit.skin(rows(kit, leg, [Vector4(-0.038, 0.044, 0.046, 0.042), Vector4(0.024, 0.078, 0.074, 0.070)], 8, PI / 8), true, false)
	kit.skin(rows(kit, leg, [Vector4(thigh - 0.110, 0.054, 0.052, 0.052)], 8, PI / 8)
		+ rows(kit, leg + 1, [Vector4(0, 0.060, 0.052, 0.056)], 8, PI / 8)
		+ rows(kit, leg + 2, [Vector4(0.085, 0.058, 0.056, 0.056)], 8, PI / 8), false, false)
	kit.skin(rows(kit, leg + 2, [Vector4(shin - 0.090, 0.050, 0.052, 0.050), Vector4(shin - 0.004, 0.048, 0.050, 0.048)], 8, PI / 8), false, false)
	kit.paint(STEEL)
	kit.skin(rows(kit, leg, [
		Vector4(0.004, 0.080, 0.078, 0.068), Vector4(0.046, 0.118, 0.110, 0.098), Vector4(0.122, 0.132, 0.122, 0.112),
		Vector4(0.206, 0.116, 0.106, 0.098), Vector4(0.258, 0.088, 0.080, 0.075),
	], 8, PI / 8), true, false)
	kit.paint(GLEAM)
	kit.skin(rows(kit, leg, [
		Vector4(0.252, 0.090, 0.082, 0.078), Vector4(0.262, 0.101, 0.092, 0.088), Vector4(0.300, 0.090, 0.082, 0.079), Vector4(0.310, 0.072, 0.066, 0.064),
	], 8, PI / 8))
	if far == 0:
		_holster(kit, leg)
	kit.paint(STEEL)
	kit.skin(rows(kit, leg + 2, [
		Vector4(0.046, 0.078, 0.068, 0.066), Vector4(0.090, 0.110, 0.098, 0.096),
		Vector4(0.200, 0.098, 0.098, 0.088), Vector4(0.308, 0.070, 0.076, 0.068),
	], 8, PI / 8))
	_ridge(kit, [Vector3(0.1250, 0.082, 0), Vector3(0.1115, 0.200, 0), Vector3(0.0815, 0.314, 0)],
		[Vector3(0.1035, 0.090, 0.0380), Vector3(0.0925, 0.200, 0.0345), Vector3(0.0665, 0.308, 0.0260)])
	_disc(kit, leg + 1, Vector3(0.056, 0, -0.014), Vector3(0, 0.6, -PI / 2), 0.052, 0.034)
	_steel_foot(kit, leg)


# The plate down his shin has an edge in the middle: (forward, along) there, and then (forward, along, sideways) beside it.
func _ridge(kit: Facet, line: Array[Vector3], rim: Array[Vector3]) -> void:
	kit.paint(GLEAM)
	var over := Vector3(1, 1, -1)
	for i: int in line.size() - 1:
		kit.quad(rim[i] * over, rim[i + 1] * over, line[i + 1], line[i])
		kit.quad(line[i], line[i + 1], rim[i + 1], rim[i])
	kit.facet(line[0], rim[0], rim[0] * over)


func _steel_foot(kit: Facet, leg: int) -> void:
	kit.on(leg + 3)
	kit.paint(JOINT)
	kit.skin([_tread(kit, -0.075, 0.176, 0.094, 0.076), _tread(kit, -0.052, 0.188, 0.101, 0.084)], true, false)
	kit.around = _twice([GLEAM, GLEAM, STEEL, STEEL, STEEL])
	kit.skin([_tread(kit, -0.052, 0.188, 0.101, 0.084), _tread(kit, -0.022, 0.179, 0.099, 0.082), _tread(kit, 0.006, 0.128, 0.090, 0.075)], false, false)
	kit.around = []
	kit.paint(STEEL)
	kit.skin([_tread(kit, 0.006, 0.128, 0.090, 0.075), _tread(kit, 0.046, 0.076, 0.078, 0.066)], false)


# With the lower half of the shell on his shin.
func _footwear(kit: Facet, limb: int) -> void:
	_steel_foot(kit, limb)
	kit.paint(JOINT)
	kit.skin(rows(kit, limb + 2, [Vector4(0.262, 0.054, 0.058, 0.054), Vector4(shin - 0.004, 0.056, 0.060, 0.054)], 8, PI / 8), false, false)
	kit.skin(rows(kit, limb + 2, [Vector4(0.150, 0.066, 0.066, 0.058), Vector4(0.176, 0.092, 0.091, 0.082)], 8, PI / 8), true, false)
	kit.paint(STEEL)
	kit.skin(rows(kit, limb + 2, [
		Vector4(0.166, 0.106, 0.104, 0.095), Vector4(0.208, 0.098, 0.098, 0.088), Vector4(0.276, 0.076, 0.081, 0.073),
	], 8, PI / 8), true, true, [GLEAM, STEEL])
	_ridge(kit, [Vector3(0.1280, 0.160, 0), Vector3(0.0950, 0.282, 0)], [Vector3(0.1010, 0.168, 0.0370), Vector3(0.0720, 0.274, 0.0290)])


# Where his sword goes when the shift is over: a dark case on the thigh, with a steel mouth.
static func _holster(kit: Facet, leg: int) -> void:
	kit.paint(NAVY)
	kit.on(leg, Vector3(-0.004, 0.142, -0.126))
	kit.box(Vector3(0.122, 0.160, 0.050), Vector2(0.80, 0.92))
	kit.paint(GLEAM)
	kit.on(leg, Vector3(-0.004, 0.066, -0.130))
	kit.box(Vector3(0.110, 0.022, 0.060))
	kit.bare = true
	kit.paint(JOINT)
	kit.on(leg, Vector3(-0.004, 0.150, -0.1495))
	kit.box(Vector3(0.054, 0.092, 0.008), Vector2(0.80, 1))
	kit.bare = false


# An arm: a shoulder like a fender, a gauntlet that's a good deal bigger than what is in it, and dark joints between them.
func _arm_plates(kit: Facet, far: int) -> void:
	var limb := ARM + 4 * far
	var out := 1.0 - 2.0 * far
	kit.paint(JOINT)
	kit.skin(rows(kit, limb, [Vector4(0.070, 0.054, 0.054, 0.054), Vector4(arm - 0.040, 0.048, 0.048, 0.048)], 8, PI / 8)
		+ rows(kit, limb + 1, [Vector4(-0.012, 0.048, 0.046, 0.048), Vector4(0.012, 0.048, 0.046, 0.048)], 8, PI / 8)
		+ rows(kit, limb + 2, [Vector4(0.050, 0.048, 0.048, 0.048)], 8, PI / 8), false, false)
	kit.skin(rows(kit, limb + 2, [Vector4(0.155, 0.044, 0.044, 0.044), Vector4(fore - 0.001, 0.046, 0.046, 0.046)], 8, PI / 8), false)
	_disc(kit, limb + 1, Vector3(0.040, 0, 0), Vector3(0, 0, -PI / 2), 0.040, 0.026)
	kit.paint(STEEL)
	kit.on(limb)
	var rings := []
	for cut: Vector3 in [Vector3(-0.124, 0.064, 0.054), Vector3(-0.092, 0.118, 0.100), Vector3(-0.010, 0.140, 0.118), Vector3(0.074, 0.130, 0.110), Vector3(0.126, 0.090, 0.078)]:
		rings.append(kit.ring(cut.x, cut.y, cut.y, cut.z, 8, PI / 8, Vector2(0, 0.018 * out)))
	kit.skin(rings)
	kit.skin(rows(kit, limb + 2, [
		Vector4(0.020, 0.066, 0.060, 0.062), Vector4(0.056, 0.105, 0.091, 0.095),
		Vector4(0.116, 0.098, 0.087, 0.091), Vector4(0.168, 0.066, 0.061, 0.063),
	], 8, PI / 8))
	kit.on(limb)
	kit.paint(GLEAM, 0.7)
	_stroke(kit, Vector3(-0.057, -0.058, 0.1165 * out), Vector3(-0.115, -0.058, 0.0640 * out), Vector3(-0.70, -0.15, 0.70 * out), 0.016)
	_grasp(kit, limb + 3, STEEL, 1.75, 0.2)


# A strip round his helmet, along a path of (forward, sideways) and from one height to another.
static func _strip(kit: Facet, path: Array, low: float, high: float) -> void:
	kit.bare = true
	for i: int in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		kit.quad(Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, high, b.y), Vector3(a.x, high, a.y))
	kit.bare = false


# A helmet with a slit instead of eyes, and all the rest of him that's still skin: a nose, a mouth and the chin.
func _looks(kit: Facet) -> void:
	kit.paint(JOINT)
	var tube := []
	for cut: Vector2 in [
		Vector2(0.212, 0.064), Vector2(0.250, 0.060), Vector2(0.255, 0.048), Vector2(0.264, 0.048),
		Vector2(0.269, 0.055), Vector2(0.285, 0.055), Vector2(0.290, 0.042),
	]:
		tube.append(Vector4(cut.x, cut.y, cut.y + 0.006, cut.y + 0.004))
	kit.skin(rows(kit, CHEST, tube, 8, PI / 8) + rows(kit, HEAD, [Vector4(-0.010, 0.047, 0.053, 0.051)], 8, PI / 8), false, false)
	kit.gloom = 0.0
	_head_skin(kit, [[SKIN, SKIN, SKIN, SKIN, JOINT, JOINT]])
	kit.paint(SKIN)
	kit.on(HEAD)
	kit.hull([
		Vector3(0.092, 0.058, 0.011), Vector3(0.092, 0.058, -0.011), Vector3(0.122, 0.036, 0.006), Vector3(0.122, 0.036, -0.006),
		Vector3(0.100, 0.026, 0.018), Vector3(0.100, 0.026, -0.018), Vector3(0.112, 0.024, 0),
	])
	kit.paint(CLEFT)
	_mark(kit, HEAD, [Vector2(-0.005, -0.060), Vector2(-0.003, -0.026), Vector2(0.003, -0.026), Vector2(0.005, -0.060)])
	# The one mouth he has, with its corners down, and the one he makes when he's out cold.
	kit.paint(MAW)
	_mark(kit, MOUTH + FLAT, [Vector2(-0.028, 0.004), Vector2(-0.028, 0.013), Vector2(0.028, 0.013), Vector2(0.028, 0.004)])
	_mark(kit, MOUTH + FLAT, [Vector2(-0.047, -0.009), Vector2(-0.045, 0.000), Vector2(-0.028, 0.013), Vector2(-0.028, 0.004)])
	_mark(kit, MOUTH + FLAT, [Vector2(0.028, 0.004), Vector2(0.028, 0.013), Vector2(0.045, 0.000), Vector2(0.047, -0.009)])
	_mark(kit, MOUTH + YELL, [
		Vector2(-0.030, -0.044), Vector2(-0.044, -0.016), Vector2(-0.034, 0.018), Vector2(0.034, 0.018), Vector2(0.044, -0.016), Vector2(0.030, -0.044)])
	kit.paint(TEETH)
	_mark(kit, MOUTH + YELL, [Vector2(-0.036, 0.004), Vector2(-0.032, 0.015), Vector2(0.032, 0.015), Vector2(0.036, 0.004)], 0.0045)
	kit.paint(TONGUE)
	_mark(kit, MOUTH + YELL, [Vector2(-0.026, -0.041), Vector2(-0.031, -0.026), Vector2(0.031, -0.026), Vector2(0.026, -0.041)], 0.0045)
	# The lower edge of the helmet runs from the bridge of his nose down to the nape.
	kit.paint(STEEL)
	kit.on(HEAD)
	var shell := [_rim(HEAD, [
		Vector3(0.112, 0.054, 0), Vector3(0.105, 0.052, 0.046), Vector3(0.064, 0.044, 0.074), Vector3(0.018, 0.0, 0.079),
		Vector3(-0.050, -0.026, 0.072), Vector3(-0.092, -0.034, 0.040), Vector3(-0.100, -0.034, 0)])]
	for cut: Array in [
		[0.070, [Vector2(0.116, 0), Vector2(0.109, 0.048), Vector2(0.068, 0.077), Vector2(0.006, 0.083), Vector2(-0.056, 0.077), Vector2(-0.100, 0.042), Vector2(-0.109, 0)]],
		[0.116, [Vector2(0.120, 0), Vector2(0.112, 0.049), Vector2(0.070, 0.079), Vector2(0.006, 0.085), Vector2(-0.058, 0.079), Vector2(-0.104, 0.043), Vector2(-0.113, 0)]],
		[0.150, [Vector2(0.092, 0), Vector2(0.086, 0.040), Vector2(0.054, 0.064), Vector2(0.002, 0.070), Vector2(-0.052, 0.065), Vector2(-0.092, 0.036), Vector2(-0.100, 0)]],
		[0.172, [Vector2(0.046, 0), Vector2(0.042, 0.022), Vector2(0.026, 0.036), Vector2(-0.004, 0.040), Vector2(-0.038, 0.036), Vector2(-0.060, 0.020), Vector2(-0.066, 0)]],
	]:
		shell.append(kit.outline(cut[0], _mirrored(cut[1])))
	kit.skin(shell, false)
	for side: float in [1.0, -1.0]:
		_disc(kit, HEAD, Vector3(-0.012, 0.066, 0.080 * side), Vector3(PI / 2 * side, 0, 0), 0.036, 0.020)
	var slit := []
	var line := []
	for at: Vector2 in [
		Vector2(0.008, 0.0848), Vector2(0.069, 0.079), Vector2(0.1115, 0.0490), Vector2(0.119, 0),
		Vector2(0.1115, -0.0490), Vector2(0.069, -0.079), Vector2(0.008, -0.0848),
	]:
		slit.append(at * 1.02)
		line.append(at * 1.035)
	kit.on(HEAD)
	kit.paint(SLIT)
	_strip(kit, slit, 0.056, 0.122)
	kit.paint(GLEAM, 0.7)
	_stroke(kit, Vector3(0.103, 0.1335, 0.0455), Vector3(0.110, 0.1335, 0.004), Vector3(0.77, 0.64, 0), 0.010)
	kit.on(SCAN)
	kit.paint(RED, 0.9)
	_strip(kit, line.slice(1, 6), 0.080, 0.102)
	kit.gloom = 1.0


# --- What moves by itself ------------------------------------------------------------------------


# The whole leg turns with the foot.
func _turn_out() -> void:
	for i: int in 2:
		var leg := THIGH + 4 * i
		var by := -_splay * (1.0 - 2.0 * i)
		var from := bones[leg].origin
		var turn := Basis((from - bones[leg + 3].origin).normalized(), by)
		for bone: int in range(leg, leg + 3):
			bones[bone] = Transform3D(turn * bones[bone].basis, from + turn * (bones[bone].origin - from))
		bones[leg + 3].basis = Basis(Vector3.UP, by) * bones[leg + 3].basis


# The sword on its way from his hand to his thigh, or there already.
func _hang_up() -> void:
	if _stowed <= 0.0 or armed < 0.5:
		return
	var way := bones[THIGH].basis.y.normalized()
	var aside := (Vector3.LEFT - way * way.dot(Vector3.LEFT)).normalized()
	var there := _tipped(way, aside, 0.0) * Basis.from_scale(Hilts.HEFTY if _giant else Vector3.ONE)
	bones[GUN] = bones[GUN].interpolate_with(Transform3D(there, bones[THIGH] * HUNG), _stowed)


func drape(stage: Transform3D) -> void:
	_turn_out()
	_hang_up()
	super(stage)


func fuss(dt: float) -> void:
	super(dt)
	_splay = move_toward(_splay, _apart, dt / 0.10)
	_apart = 0.0
	_dark = false
	# Whatever he does next, he does with the sword in his hand, and lit.
	_stowed = move_toward(_stowed, 0.0, dt / 0.10)
	doused = maxf(_out, move_toward(doused, 0.0, dt / 0.10))
	_out = 0.0


# His face doesn't change until he's out cold, and then the red line goes out as well.
func _make_faces() -> void:
	if drowsy < 0.3:
		mouth = FLAT
	super()
	bones[SCAN] = GONE if _dark or drowsy > 0.5 else bones[HEAD]


# --- How he moves --------------------------------------------------------------------------------


# From nothing to all of it in a moment, then a little too far, and back.
static func _click(t: float, from: float, over := 0.07) -> float:
	var x := (t - from) / over
	return clampf(x, 0.0, 1.0) + (0.16 * exp(1.0 - x) * sin((x - 1.0) * 2.6) if x > 1.0 else 0.0)


# Goes through a list like a machine: it stays on each for so many seconds and then it's on the next one.
static func _program(list: Array, t: float, each: float, over := 0.07) -> Variant:
	var n := list.size()
	var i := floori(t / each)
	return lerp(list[posmod(i - 1, n)], list[posmod(i, n)], _click(t, i * each, over))


# Without a sword he boxes like a toy that has been wound up: the one fist, the other one, and nothing else moves. From the side
# they go to and fro, from the front up and down on either side of him.
func arms(hand: Vector3, blade: Vector3, free: Vector3, open := 0.0, elbow := Vector3(-0.5, -1, 0.4), other := Vector3(-0.5, -1, -0.4), boxing := 1.0) -> void:
	var up := (1.0 - _has) * boxing
	var one: float = _program([0.0, 1.0], clock, 0.34, 0.05)
	var wide := smoothstep(0.55, 1.0, dials[YAW])
	var near := Vector3(lerpf(0.16, 0.37, one), -0.13, 0.10).lerp(Vector3(-0.07, lerpf(-0.08, 0.10, one), 0.14), wide)
	var far := Vector3(lerpf(0.36, 0.14, one), 0.0, 0.0).lerp(Vector3(0.10, lerpf(0.10, -0.08, one), 0.04), wide)
	super(hand.lerp(near, up), blade, free.lerp(far, up), open * (1.0 - up), elbow.lerp(Vector3(-0.4, -1, 0.3), up), other.lerp(Vector3(-0.2, -1, -0.5).lerp(Vector3(0.5, -1, -0.1), wide), up), 0.0)


# To attention, this far down in the knees: chest out, the sword upright beside him and the free arm down.
func _attention(yaw: float, low := 0.0) -> void:
	hips(0.0, stands - low, 0.0, yaw)
	near_foot(-strides - 0.3 * low, 0, 0.070)
	far_foot(strides + 0.3 * low, 0, -0.070)
	dials[TOES] = 1.20
	_apart = 0.45
	torso(0.0)
	head(-0.06 - aim.angle() * 0.40, 1.05)
	arms(Vector3(-0.16, -0.20, 0.14), along(Vector3(-0.08, 1, 0.05), 0.35), Vector3(0.15, -0.380, -0.02), 0.0, Vector3(-0.7, -1, 0.3), Vector3(1, -0.35, -0.1))


# He looks round in three clicks: head, chest, hips.
func idle() -> void:
	var t := fmod(clock, 5.6)
	var look := _click(t, 0.4) - _click(t, 3.0)
	var ribs := _click(t, 0.8) - _click(t, 3.4)
	var belt := _click(t, 1.2) - _click(t, 3.8)
	var yaw := lerpf(1.15, 0.90, belt)
	_attention(yaw, 0.03 * (1.0 - _has))
	torso(0.0, lerpf(1.25, 0.95, ribs) - yaw)
	head(-0.06 - aim.angle() * 0.40, lerpf(1.15, 0.60, look))


# He stamps, as on parade: the chest towards the people, the sword upright beside his shoulder. Hips and head stay at one
# height, and only the free arm goes to and fro, bent at a right angle.
func run() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var piston := clampf(cos(TAU * stride * way) * 1.8, -1.0, 1.0)
	hips(-0.01, 0.705, 0.05 if way > 0.0 else -0.04, 0.38)
	pace(STAMP, stride * way, 0.075, -0.075, 1.0 if way > 0.0 else 0.75)
	torso(0.03, 0.62 + 0.12 * piston)
	head(-aim.angle() * 0.40, 0.45)
	arms(Vector3(-0.15, -0.22 + 0.03 * piston, 0.14), along(Vector3(-0.20, 1, 0.08), 0.35), Vector3(0.14, -0.20, -0.04), 0.0, Vector3(-0.7, -1, 0.3), Vector3(-0.8, -1, -0.3), 0.0)
	var other := swing(-0.05 + 0.75 * piston, PI / 2, -0.10, -0.04)
	off(other[0], other[1])
	_pump(piston)


# To attention, all the way up.
func leap() -> void:
	hips(0.0, 0.715, 0.0, 0.55)
	legs(0.04, -0.04, Vector2(0.785, 0.785), 0.9)
	torso(0.0, 0.30)
	head(-0.10 - aim.angle() * 0.40, 0.55)
	arms(Vector3(-0.15, -0.33, 0.12), along(Vector3(-0.15, 1, 0.10), 0.35), Vector3(0.10, -0.37, -0.05), 0.0, Vector3(-1, -0.4, 0.4), Vector3(-1, -0.2, -0.4), 0.0)


# And all the way down, like a safe out of a window.
func fall() -> void:
	hips(0.0, 0.715, 0.0, 0.85)
	legs(0.05, -0.05, Vector2(0.78, 0.78), 0.35)
	dials[TOES] = 0.60
	torso(0.0)
	head(0.16 - aim.angle() * 0.40, 0.75)
	arms(Vector3(-0.24, -0.25, 0.14), along(Vector3(-0.25, 1, 0.10), 0.35), Vector3(0.22, -0.26, -0.10), 0.0, Vector3(-0.6, -1, 0.5), Vector3(0.6, -1, -0.4), 0.0)


# Off a wall in one piece, fist first, the way he'd go through a door.
func kick() -> void:
	hips(0.02, _by_leg(0.610), 0.42, 0.45)
	near_foot(-_off_the_rock(), lerpf(0.26, 0.12, minf(since / 0.2, 1.0)), 0.060, 1.35)
	far_foot(0.24, 0.40, -0.050, 1.0)
	torso(-0.05, 0.30)
	head(-0.12 - aim.angle() * 0.40, 0.55)
	arms(Vector3(-0.18, -0.22, 0.16), along(Vector3(-0.35, 1, 0.10), 0.35), Vector3(0.36, 0.10, -0.06), 0.0, Vector3(-0.7, -1, 0.3), Vector3(-0.4, -1, -0.5), 0.0)


# Down a rope and by the book: at right angles to the rock, both soles flat against it, and one step after the other.
func _holds(wall: float) -> void:
	var step: float = _program([0.0, 1.0], clock, 0.30)
	hips(-0.26, 0.640, -0.10, 0.35)
	near_foot(wall, lerpf(0.34, 0.22, step), 0.110, -1.57)
	far_foot(wall, lerpf(0.22, 0.34, step), -0.090, -1.57)
	torso(0.05, 0.45)
	head(0.40 * aim.y, 2.4)
	arms(Vector3(-0.10, -0.30, 0.10), along(Vector3(-0.7, 0.8, 0.2), 0.3), Vector3(0.2, 0.1, 0), 0.0, Vector3(-0.2, -1, 0.2), Vector3(0.5, -0.6, -0.5), 0.0)
	grab(-1, Vector3(0.135, 1.06, -0.10), Vector3(0.5, -0.6, -0.5))


# Turned round he sits out there as if there was a chair, both soles flat on the rock behind him.
func _backed(wall: float) -> void:
	hips(0.28, 0.540, 0.08, 0.20)
	near_foot(wall, 0.36, 0.120, PI / 2)
	far_foot(wall, 0.24, -0.100, PI / 2)
	torso(0.0, -0.40)
	head(-aim.angle() * 0.40, 0.70)
	arms(Vector3(0.17, -0.12, 0.08), along(Vector3(0.45, 1, 0.05)), Vector3(-0.16, -0.16, -0.12), 0.0)
	grab(-1, Vector3(-0.135, 1.06, -0.10), Vector3(-0.5, -0.3, -0.7))


func _sags(more: float) -> void:
	dials[HIP_Y] -= 0.06 * more


# All in one piece, like something that has been knocked over.
func flip() -> void:
	dials[SPIN] = TAU * clampf(since / 0.34, 0.0, 1.0)
	hips(0.0, 0.715, 0.0, 0.40)
	legs(0.0, 0.0, Vector2(0.79, 0.79), 1.0)
	torso(0.0)
	head(0.0, 0.40)
	arms(Vector3(0.08, -0.37, 0.09), Vector3(1.0, 0.0, 0.10), Vector3(0.10, -0.36, -0.05), 0.0, Vector3(-1, 0, 0.4), Vector3(-1, 0, -0.4), 0.0)


# Folded up like a camp chair: the back stays straight, and both fists are out in front of him.
func slide() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	hips(-0.10 * way, 0.290, 0.0, 0.35)
	if way < 0.0:
		dials[TOES] = PI
	near_foot(0.12 * way, 0.0, 0.110)
	far_foot(0.20 * way, 0.0, -0.090)
	torso(0.0)
	head(-aim.angle() * 0.40, 0.45)
	arms(Vector3(0.33 * way, -0.10, 0.06), along(Vector3(way, 0.25, 0.05), 0.3), Vector3(0.34 * way, -0.12, 0.0), 0.0, Vector3(-0.3 * way, -1, 0.4), Vector3(-0.3 * way, -1, -0.4), 0.0)


# Like a lift that has reached its floor.
func land() -> void:
	_attention(1.15, 0.20 * thud * (1.0 - _click(since, 0.08, 0.05)))


# --- Once it's over ------------------------------------------------------------------------------


# Where the sword hangs on his thigh, and which way it points on its way there.
const HUNG := Vector3(-0.004, 0.096, -0.152)
const DOWN := Vector3(-0.10, -1.0, 0.12)
# Where a blade that spins goes from upright: ahead and across him. On its way back up it's outside of him.
const AHEAD := Vector3(0.75, 0.0, 0.66)

# Once he's switched off, that's when he first tries again.
const TRIES := 2.6

# How much of the way to his thigh the sword has gone, and how far its light is to be out.
var _stowed := 0.0
var _out := 0.0


# A salute, and it stays there. It's the free hand's, because the other one can't let go of the sword.
func win() -> void:
	var up := _click(since, 0.30, 0.08)
	_attention(1.15)
	head(-0.12, 1.30)
	arms(Vector3(-0.20, -0.22, 0.14), Vector3(-0.18, 1, 0.08), Vector3(0.11, -0.365, -0.05), up, Vector3(-0.7, -1, 0.3), Vector3(0.9, -0.8, -0.2), 0.0)
	# That's the wrist. The fingers go on from there to the corner of the visor, with the edge of the hand to the front.
	_fetch(HEAD, Vector3(0.05, 0.02, -0.144 - 0.085 * head_size), Vector3(1, -0.35, -0.1), up)
	shown = 2.7
	_point(Vector3(0.5, 1, -0.2), 1.0, TWIN_X)


# Orders are orders: his legs march off, and what's left of him salutes them.
func encore() -> void:
	var up := _click(maxf(0.0, cue), 0.10, 0.08)
	hips(-0.01, 0.705, 0.05, 0.38)
	pace(STAMP, 1.9 * since, 0.075, -0.075, 0.9)
	torso(0.03, 0.62)
	head(-0.12, 1.00)
	# The other hand is behind his back, elbow and all. The blade went through him right under his arms: whatever hung down
	# would prop him up, and an arm beside him makes him look as if he were lying down.
	arms(Vector3(0.12, 0.07, -0.39), Vector3(-0.18, 1, 0.08), Vector3(0.20, -0.10, 0.04), 1.0, Vector3(-1, 0.3, -0.3), Vector3(0.5, -1, -0.5), 0.0)
	_fetch(HEAD, Vector3(0.05, 0.02, -0.144 - 0.085 * head_size), Vector3(1, -0.35, -0.1), up)
	shown = 2.7
	tread = 1.75


# One arm out, the other one back, and both in one click, like a soldier somebody has wound up. As long as he has to lie still, he goes
# on looking left and right as he was told to.
func drag() -> void:
	var clicks := smoothstep(hauls.y, hauls.z, fposmod(stroke, 1.0))
	var pulls := Vector2(lerpf(0.32, -0.18, clicks), -0.10)
	var swings := Vector2(lerpf(-0.18, 0.32, clicks), -0.10 + 0.12 * sin(PI * clicks))
	var odd := stroke >= 1.0
	var near := pulls if odd else swings
	var far := swings if odd else pulls
	var t := fmod(rests, 3.0)
	var looks := _click(t, 0.6) - _click(t, 1.3) - _click(t, 1.8) + _click(t, 2.6)
	_sprawl()
	torso(-0.06, (0.24 if odd else -0.24) * (clicks - 0.5) * hauling)
	rears = lerpf(0.20, 0.28, hauling)
	head(lerpf(-0.75, -0.95, hauling), 0.45 * seen + 0.55 * looks * (1.0 - hauling))
	_lay_hands(
		_prone(near.x, near.y, 0.10), _prone(far.x, far.y, -0.10),
		_prone(0.22, -0.10, 0.12), _prone(0.22, -0.10, -0.12))


# On the podium he does what goes with his line: a turn of the wrist, another one, another one, the holster, and then "Bro."
func boast() -> void:
	_close_case(since - SPEECH)


# At attention, while his head clicks round to the eye. Then his line, move by move, and after that he's as satisfied as
# regulations allow. "t" is how long he has been saying it.
func _close_case(t: float) -> void:
	var up := _click(t, -0.14, 0.09)
	var over := smoothstep(0.52, 0.64, t)
	var home := smoothstep(0.64, 0.76, t)
	var done := _click(t, 0.80, 0.09)
	var down := -0.06 - 0.06 * done + 0.62 * (_click(t, 1.12, 0.06) - _click(t, 1.30, 0.07))
	var gaze := 0.30 + 0.40 * (_click(t, -1.29) + _click(t, -0.99) + _click(t, -0.69))
	_attention(1.15)
	torso(-0.05 * done)
	# He nods to where he looks. The dial for it only tilts a head that faces the eye, so it takes all three.
	head(atan2(sin(down), cos(down) * cos(gaze)), asin(cos(down) * sin(gaze)), atan2(sin(down) * sin(gaze), cos(gaze)))
	var turns := 0.0
	for i: int in 3:
		turns += clampf((t - 0.15 * i) / 0.13, 0.0, 1.0)
	var angle := TAU * turns + PI / 2 * smoothstep(0.52, 0.60, t)
	var blade := (Vector3(-0.08, 1, 0.05) * cos(angle) + AHEAD * sin(angle)).lerp(DOWN, smoothstep(0.57, 0.66, t))
	var hand := Vector3(-0.16, -0.20, 0.14).lerp(Vector3(-0.07, -0.13, 0.20), up).lerp(Vector3(0.0, -0.24, -0.01), over)
	hand = hand.lerp(Vector3(0.008, -0.366, -0.035), home).lerp(Vector3(-0.13, -0.345, 0.03), done)
	var free := Vector3(0.11, -0.365, -0.05).lerp(Vector3(0.13, -0.345, -0.03), done)
	arms(hand, blade.lerp(Vector3(0.4, 0.1, 0.9), done), free, 0.0, Vector3(-0.7, -1, 0.3).lerp(Vector3(-1, -0.2, -0.3), over), Vector3(0.9, -0.8, -0.2), 0.0)
	_point(Vector3(0.25, 1, -0.1), 1.0, TWIN_X)
	_stowed = smoothstep(0.66, 0.76, t)
	# The light goes out before it could go into the floor.
	_out = clampf((t - 0.50) / 0.09, 0.0, 1.0)


# Whoever has won may still hit something, and for that he needs the sword.
func slash(t: float, by := 1.0) -> void:
	_stowed *= 1.0 - by
	_out *= 1.0 - by
	super(t, by)


# Drawn back like a ratchet, in six clicks. Each of them comes when he's halfway there, so nobody gets a wrong idea of how far he's
# going to throw.
func cock(by: float, strain: float, footing: Footing) -> void:
	if strain >= 1.0 or armed < 0.5:
		super(by, strain, footing)
		return
	var at := strain * 6.0 + 0.5
	var tooth := floorf(at)
	super(by, clampf((tooth - 1.0 + _click(at - tooth, 0.0, 0.36)) / 6.0, 0.0, 1.0), footing)


# A straight arm on a shoulder like that would get further than the rules let it.
func _outstretched(cut: float) -> float:
	return super(cut) * (0.92 - 0.17 * maxf(0.0, aim.y))


# How he hangs there: turned this far to the front, bent this far over, and his head this far down.
const BOW := Vector3(1.30, 0.95, 1.30)


# Switched off, one part after the other: the sword and its arm, the head, and then everything above his waist folds over and
# hangs there. Every three seconds he starts up again, gets halfway, and that was it.
func sulk() -> void:
	var again := fmod(maxf(0.0, since - TRIES), 3.0)
	var up := _click(again, 0.0, 0.12) - _click(again, 0.62, 0.14)
	var limp := _click(since, 0.25)
	var bow := _click(since, 0.50)
	var fold := _click(since, 0.80, 0.14) - 0.55 * up
	_attention(lerpf(0.55, BOW.x, fold), 0.05 * _click(since, 1.10))
	var over := bowed(dials[YAW], BOW.y * fold)
	torso(over.x, over.y - dials[YAW], over.z)
	over = bowed(lerpf(1.05, BOW.x, fold), lerpf(-0.06 + 0.56 * bow, BOW.z, fold) - 0.60 * up)
	head(over.x, over.y, over.z)
	# Whenever he has just come down, his arms go on swinging for a while.
	var fell := since - 0.80 if since < TRIES + 0.62 else fmod(since - TRIES - 0.62, 3.0)
	var sway := 0.13 * sin(fell * 7.5) * exp(-fell * 1.4) if fell > 0.0 else 0.0
	var hand := Vector3(-0.16, -0.20, 0.14).lerp(Vector3(sway, -0.455, 0.04), limp)
	var free := Vector3(0.11, -0.365, -0.05).lerp(Vector3(sway * 1.3, -0.455, -0.04), bow)
	arms(hand, Vector3(-0.08, 1, 0.05).lerp(Vector3(0.62, -0.70, 0.20), limp), free, 0.0, Vector3(-1, -0.3, 0.3), Vector3(1, -0.3, -0.3), 0.0)
	var starting := up > 0.4 and fmod(since, 0.17) > 0.05
	_dark = not starting if since > 1.60 else since > 1.22 and fmod(since, 0.13) < 0.06
	# Half a blade is all that comes out, and not for long.
	_out = 0.55 if starting else clampf(limp, 0.0, 1.0)


# There's a program for that too. Click, the arm is up. Click, it's out. Click, the hand is open. The rest of him is at attention.
func summon(t: float, by: float, to: Vector2, strain: float, free: float, footing: Footing) -> void:
	super(t, by, to, strain, free, footing)
	var side := -1.0 if armed > 0.5 else 1.0
	var way := to.normalized()
	var out := onward(Vector3(way.x, way.y, 0.22 * side)).normalized()
	var up := out * arm + Vector3(-0.10, 1, 0).normalized() * fore
	var spot := up.lerp(out * (arm + fore) * 0.995, _click(t, 0.07, 0.04))
	_ease(OFF_X if side < 0.0 else GUN_X, inside(spot), inside(Vector3(way.y * 0.5 - 0.3, -0.8, 0.8 * side)), clampf(_click(t, 0.0, 0.05), 0.0, 1.0) * by)
	var hand := clampf(_click(t, 0.12, 0.03), 0.0, 1.0) * by
	if side < 0.0:
		dials[OPEN] = hand
	else:
		palm = hand
	if by > 0.5:
		mouth = FLAT


func hold_out(_way: Vector2, _strain: float, jolt: float) -> void:
	_attention(-0.10, 0.04 * jolt)
	if armed < 0.5:
		dials[OPEN] = 0.0


# Out of light, and his program has crashed. He hangs in his own shoulders like a scarecrow, across the picture, with his forearms
# dangling, and every 0.30 s head and arm click over to where they've got no business.
func _tinker(t: float, footing: Footing) -> void:
	if footing == Footing.STANDING:
		hips(0.0, _by_leg(0.655), 0.0, 0.60)
		near_foot(-0.13, 0, 0.10)
		far_foot(0.13, 0, -0.10)
		torso(0.0, 0.60)
	else:
		dials[BEND] = -dials[LEAN]
		dials[TWIST] = 1.20 - dials[YAW]
	var over: float = _program([1.0, 0.0], t + 0.07, 0.30)
	head(0.05, 0.25, lerpf(-0.35, 0.35, over))
	var near := 0.40 * sin(t * TAU / 0.60)
	var far := PI * over
	gun(Vector3(-0.25 - 0.22 * sin(near), -0.02 - 0.22 * cos(near), 0.04), Vector3(-1, 1, 0))
	# On its way up it passes in front of him. Stretched out sideways it would be a punch.
	off(Vector3(0.25 + 0.05 * sin(far), -0.02 - 0.22 * cos(far), -0.04 + 0.21 * sin(far)), Vector3(1, 1 if far < PI * 0.5 else -1, 0))
	dials[OPEN] = 1.0
	_point(Vector3(-0.1 - sin(near), -cos(near), 0))
	mouth = FLAT


# Section 1: a raised palm stops everything.
func _cringe() -> void:
	hips(-0.05, _by_leg(0.655), -0.26, 0.45)
	near_foot(-0.10, 0, 0.10)
	far_foot(0.16, 0.10, -0.10, -0.3)
	torso(-0.05)
	head(-0.10, 0.40)
	_keep_at(Vector3(0.18, -0.12, 0.18))
	_gesture(_off_chest(Vector3(0.42, 0.28, -0.18), -1.0), Vector3(0.2, -1, -0.5), 1.0)
	shown = 0.9
	mouth = FLAT


# Section 2: check for damage. He looks down, knocks on his armour twice, and reports to whoever is watching.
func _marvel(t: float, footing: Footing) -> void:
	var hit := _knock(t, 0.20)
	var done := _click(t, 0.42, 0.06)
	if footing == Footing.STANDING:
		hips(0.0, _by_leg(0.655), 0.0, 0.45)
		near_foot(-0.09, 0, 0.10)
		far_foot(0.09, 0, -0.10)
	torso(lerpf(0.05, 0.0, done), lerpf(0.10, 0.0, done))
	head(lerpf(0.60, 0.0, done), lerpf(0.50, 1.25, done))
	_gesture(_off_chest(Vector3(0.44, 0.10, -0.16).lerp(Vector3(0.21, 0.05, 0.02), hit), -1.0).lerp(Vector3(0.06, -0.44, -0.05), done), Vector3(0.3, -0.7, -0.8).lerp(Vector3(0.6, 0, -0.8), done))
	mouth = FLAT


# This isn't in the manual. He folds at the hips in one click, the hand goes to his face, and behind it the head shakes in clicks.
func _fume(t: float, footing: Footing) -> void:
	var no: float = _program([-0.24, 0.24], t, 0.15, 0.05) * smoothstep(0.24, 0.30, t)
	if footing == Footing.STANDING:
		hips(-0.17, _by_leg(0.650), 0.62, 0.45)
		near_foot(-0.09, 0, 0.10)
		far_foot(0.09, 0, -0.10)
		torso(0.34, 0.10)
	else:
		torso(0.20, 0.10)
	head(0.40, 0.40 + no)
	_keep_at(Vector3(0.14, -0.20, 0.18))
	_gesture(_off_chest(Vector3(0.27, 0.20, 0.02), -1.0), Vector3(0.7, -0.6, -0.7), 1.0)
	mouth = FLAT


# It turns him a quarter round, all of a piece, and he turns back.
func seize(t: float, to: Vector2, footing: Footing) -> void:
	super(t, to, footing)
	if footing == Footing.STANDING:
		dials[YAW] += 0.60 * _click(t, 0.0, 0.05) * (1.0 - clampf(_click(t, 0.18, 0.06), 0.0, 1.0))
	mouth = FLAT
	brows = Vector2.ZERO


func stagger(_way: Vector2, _back: float) -> void:
	_attention(0.75)


# As soon as he has his feet under him he's at attention again, with an empty hand, as if nothing had happened. Only his head
# clicks round to where the sword went, and back.
func robbed(t: float, push: float, to: Vector2) -> void:
	var calm := dials.duplicate()
	super(t, push, to)
	# Nobody sees him reach after it.
	var over := clampf((t - 0.16) / 0.07, 0.0, 1.0)
	for i: int in DIALS:
		dials[i] = lerpf(dials[i], calm[i], over)
	var by := _click(t, 0.16) * (1.0 - smoothstep(0.50, 0.60, t))
	if by <= 0.0:
		return
	# Back again only when he asks where it is, together with everything else.
	var look := _click(t, 0.34, 0.05)
	var way := to.normalized()
	for dial: int in [BEND, TWIST, SIDE]:
		dials[dial] = lerpf(dials[dial], 0.0, by)
	dials[NOD] = lerpf(dials[NOD], lerpf(-0.06, clampf(-0.75 * atan2(way.y, absf(way.x)), -0.6, 0.4), look), by)
	dials[GAZE] = lerpf(dials[GAZE], lerpf(1.05, 0.45 if way.x > 0.0 else PI - 0.45, look), by)
	_ease(GUN_X, Vector3(-0.12, -0.34, 0.06), Vector3(-1, -0.3, 0.4), by)
	_ease(OFF_X, Vector3(0.12, -0.34, -0.06), Vector3(1, -0.3, -0.4), by)
	if armed > 0.5:
		# Of two swords it's the far hand's that went.
		dials[OPEN] = maxf(dials[OPEN], by)
		_point(Vector3(-0.08, 1, 0.05), by)
	else:
		palm = maxf(palm, by)
		dials[OPEN] = lerpf(dials[OPEN], 0.0, by)
