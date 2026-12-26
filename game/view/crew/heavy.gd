extends "res://game/view/crew/physique.gd"

# P3, the blue heavyweight: an old boxy monitor for a head, a cannon for an arm and a pixel smile.
# A gentle giant who happens to be a siege weapon. Everything he does has weight behind it.

const AZURE := [Color("00b8ff"), Color("045cff"), Color("0418f4")]
const BLUE := [Color("009cff"), Color("0238ff"), Color("0610dc")]
const ROYAL := [Color("0070ff"), Color("0224fa"), Color("060cc4")]
const UNDER := [Color("0448f0"), Color("0418e0"), Color("060cb8")]
const SKY := [Color("00d4ff"), Color("0084ff"), Color("0430ff")]
const STEEL := [Color("00ccff"), Color("0a74ff"), Color("0438f8")]
const FLANK := [Color("2cb0ff"), Color("0a78ff"), Color("0460ff")]
# The top of the cannon.
const ROOF := [Color("6ceaff"), Color("20b4ff"), Color("0468ff")]
# Side walls of the muscle, seen only edge on. They glow, or the rim light would turn them lilac.
const EDGE := [Color("0a5cf8"), Color("0448f0"), Color("0428d8")]
const NAVY := [Color("0a58e0"), Color("0412a8"), Color("040470")]
# Joints stay dark whichever way they turn, so every limb has a crease where it bends.
const JOINT := [Color("0828cc"), Color("040c90"), Color("040470")]
const CREASE := [Color("040c90"), Color("040c90"), Color("040470")]
# These keep their own colours however small he is: the monitor's and the cannon's frames, the lid,
# the screen, and everything that lights up. The rest of him turns one bright blue.
const SHELL := [Color("5cf8ff"), Color("44e8ff"), Color("1c8cff")]
const TRIM := [Color("5cf8ff"), Color("40e4ff"), Color("20c8ff")]
const WHITE := [Color("ffffff"), Color("e0ffff"), Color("8ce8ff")]
const SCREEN := [Color("0a18a0"), Color("0a1690"), Color("0a1070")]
const HALO := [Color("1450f0"), Color("1450f0"), Color("1450f0")]
const LIGHT := [Color("ffffff"), Color("e4ffff"), Color("b0ffff")]
# His stride, as (phase, foot ahead, foot up, foot pitch).
const STOMP := [
	Vector4(0.00, 0.42, 0.00, -0.10), Vector4(0.14, 0.00, 0.00, 0.00), Vector4(0.28, -0.44, 0.00, 0.50),
	Vector4(0.42, -0.55, 0.16, 1.00), Vector4(0.58, -0.25, 0.30, 0.90), Vector4(0.74, 0.20, 0.34, 0.20),
	Vector4(0.88, 0.48, 0.20, -0.15),
]
const CORD := TRAIL
const GRIT := TRAIL + 5
const GASP := TRAIL + 6
const GLEE := TRAIL + 7
const GONE := TRAIL + 8
const SLEEVE := TRAIL + 9
const WEEP := TRAIL + 10
# How far the monitor tips toward the camera, so its top catches the light.
const TIP := 0.40
# The middle of the monitor, from the neck.
const SET := Vector3(-0.02, 0.130, 0)
# The cannon's own upper arm is short: it hangs right off the shoulder.
const REACH := 0.225
# The cannon toes in toward the camera. Its line still runs dead along the aim, and its lit mouth shows.
const TOE_IN := 0.36
# How long he holds each of his three poses on the podium.
const FLEX := 0.8

enum Mood { SMILE, GRIT, GASP, GLEE, GONE, WEEP }

var _mood := Mood.SMILE
# Whether this act keeps the cannon on the target, and how far that has eased in.
var _steady := false
var _sure := 1.0
# Whether that target is a caught shot.
var _stops := false
# How much further than the hips each foot is turned out: near one to the camera, far one to the aim.
var _splayed := 0.0
var _turnout := 0.0
var _bob := Vector2.ZERO
var _bobbing := Vector2.ZERO
var _seat := Vector2.ZERO
# -1 while gravity is flipped.
var _upright := 1.0
# How far this act draws the cannon in to his side, and how far that has eased.
var _tuck := 0.0
var _tucked := 0.0
# Where every bone sits in the stance he is carved in.
var _still: Array[Transform3D] = []


func _init() -> void:
	super()
	boxy = 0.8
	glow_ink = Color("7fd8ff")
	by_day = [Color("2290ff"), Color("0a3ee0"), Color("0a2cc4"), Color("98e2ff")]
	by_night = [Color("50b6ff"), Color("226eff"), Color("144ce8"), Color("98e2ff")]
	glint = Vector4(0.80, 1.0, 1.0, 0.35)
	hip = 0.125
	thigh = 0.30
	shin = 0.30
	ankle = 0.080
	toe = 0.22
	heel = 0.12
	loin = 0.06
	trunk = 0.10
	neck = Vector3(0.06, 0.215, 0)
	shoulder = Vector3(0, 0.17, 0.32)
	arm = 0.28
	fore = 0.22
	trigger = -1.0
	gait = 3.3
	# A hero's gun takes the place of the front half of the cannon.
	holder = FORE
	grasp = Vector3(0, 0.25, 0)
	sleeve = SLEEVE
	# Slung over the near shoulder, because an arm that size would hide anything behind it, and low
	# enough to stay clear of the badge over his head.
	saddle = Vector3(-0.49, -0.06, 0.60)
	porch = Vector3(0.62, 0.48, 0.25)
	# One arm is a cannon, so he hits with the other.
	puncher = OFF_HAND
	coil = 0.55
	sideways = Vector2(1.4, 1.5)
	stretch_back = Vector2(1.05, 1.25)
	mitt = AZURE
	var cord := Trail.new(CORD, 5, HEAD, Vector3(-0.120, 0.150, 0), Vector3(-1.0, 0.10, 0), 0.090)
	cord.stiff = 7.0
	cord.flutter = 0.3
	cord.sweep = 0.8
	cord.arc = -1.4
	cord.buoy = 0.7
	cord.drag = 7.0
	cord.weight = 13.0
	cord.loose = false
	trails = [cord]
	maw = 1.25
	crane = 0.20
	sink = 0.0
	span = 1.3
	crown += range(CORD, SLEEVE) + [WEEP]


# --- Shape ---------------------------------------------------------------------------------------


# The stance he was painted in: near leg thrown back, fist hanging clear, cannon level.
func _stance() -> void:
	hips(-0.048, 0.565, 0.02, 0.85)
	near_foot(-0.51, 0.0, 0.11)
	far_foot(0.247, 0.0, -0.13)
	dials[TOES] = 0.80
	dials[SPLAY] = 0.40
	_splayed = 0.40
	_track(0.04)
	swing_off(-0.80, 1.05, 0.22, 0.05)


func build_mesh() -> ArrayMesh:
	var model: RefCounted = get_script().new()
	model._stance()
	model.solve(true)
	model.fuss(1.0)
	for trail: Trail in model.trails:
		var seat: Transform3D = model.bones[trail.root]
		trail.settle(seat * trail.at, (seat.basis * trail.rest).normalized())
	model.drape(Transform3D.IDENTITY)
	for mask: int in [FACE, HAT, GRIT, GASP, GLEE, GONE, WEEP]:
		model.bones[mask] = model.bones[HEAD]
	_still = model.bones
	var kit := mould(23)
	kit.rest = _still
	kit.loud = [SHELL, TRIM, WHITE, SCREEN, HALO, LIGHT]
	kit.grain = 0.02
	_legs(kit)
	_trunk(kit)
	_near_arm(kit)
	_far_arm(kit)
	_monitor(kit)
	_cord(kit)
	stumps(kit, 0.075, 0.10, 0.085, 0.070, 0.085, 0.065)
	return kit.build()


# Something solid behind a shell, placed the same way.
func _carve(kit: Facet, bone: int, points: Array) -> void:
	kit.bone = bone
	kit.place = _still[bone].affine_inverse()
	kit.hull(points)


# Muscle is built where it sits in the stance, then rides its bone: a rim, the corners inside it,
# the flat faces between them, and a plain back that closes behind. A swatch among the faces paints
# the ones after it.
func _shell(kit: Facet, bone: int, points: Array, rim: int, faces: Array, back := 0.0, shrink := 0.0, seam := EDGE) -> void:
	kit.bone = bone
	kit.place = _still[bone].affine_inverse()
	var own := kit.ink
	for face: Array in faces:
		if face[0] is Color:
			kit.paint(face)
			continue
		for i: int in range(1, face.size() - 1):
			kit.facet(points[face[0]], points[face[i]], points[face[i + 1]])
	var middle := Vector3.ZERO
	for i: int in rim:
		middle += points[i] / rim
	middle.z = back
	var rear: Array[Vector3] = []
	for i: int in rim:
		var spot: Vector3 = points[i]
		rear.append(Vector3(spot.x, spot.y, back).lerp(middle, shrink))
	if own != NAVY:
		kit.paint(seam, 0.55 if seam == EDGE else 0.9)
	for i: int in rim:
		var j := (i + 1) % rim
		kit.quad(points[i], rear[i], rear[j], points[j])
		if i > 0 and j > 0:
			kit.facet(rear[0], rear[j], rear[i])
	kit.paint(own)


# A round pin through a joint. The muscle either side turns about it and never shows a gap.
static func _knuckle(kit: Facet, bone: int, radius: float, half: float, z: float) -> void:
	kit.on(bone, Vector3(0, 0, z), Vector3(PI / 2, 0, 0))
	kit.skin([kit.ring(-half, radius, radius, radius, 8, PI / 8), kit.ring(half, radius, radius, radius, 8, PI / 8)])


# One slab of armour: cross-sections along a bone, each a box with its edges cut off.
static func _slab(kit: Facet, bone: int, list: Array, lift := 0.0, low := true, high := true) -> void:
	kit.on(bone)
	var rings := []
	for row: Vector3 in list:
		var h := row.y
		var f := row.z
		rings.append(kit.outline(row.x, PackedVector2Array([
			Vector2(h - lift, -f), Vector2(h - lift, f), Vector2(f - lift, h), Vector2(-f - lift, h),
			Vector2(-h - lift, f), Vector2(-h - lift, -f), Vector2(-f - lift, -h), Vector2(f - lift, -h)])))
	kit.skin(rings, low, high)


func _legs(kit: Facet) -> void:
	for leg: int in 2:
		var bone := THIGH + leg * 4
		kit.gloom = 0.5 * leg
		var slim := 0.050 - 0.016 * leg
		kit.paint(JOINT, 0.6)
		_knuckle(kit, bone + 1, 0.066, 0.050, 0.030 + 0.030 * leg)
		kit.skin(rows(kit, bone + 2, [Vector4(0.22, slim, 0.056, slim), Vector4(0.31, slim, 0.052, slim)]))
	_carve(kit, FAR_THIGH, [Vector3(0.022, 0.579, 0.030), Vector3(0.003, 0.502, 0.050), Vector3(-0.042, 0.454, 0.030), Vector3(0.046, 0.563, -0.060), Vector3(0.034, 0.477, -0.020), Vector3(0.000, 0.395, -0.050), Vector3(0.050, 0.556, -0.170), Vector3(0.012, 0.392, -0.170), Vector3(-0.027, 0.511, -0.160)])
	kit.gloom = 0.0
	kit.paint(AZURE)
	_shell(kit, THIGH, [
		Vector3(-0.231, 0.570, 0.135), Vector3(-0.294, 0.520, 0.097), Vector3(-0.355, 0.415, 0.107), Vector3(-0.360, 0.375, 0.151), Vector3(-0.287, 0.385, 0.235),
		Vector3(-0.205, 0.319, 0.198), Vector3(-0.213, 0.300, 0.189), Vector3(-0.135, 0.378, 0.114), Vector3(-0.092, 0.454, 0.120), Vector3(-0.091, 0.477, 0.154),
		Vector3(-0.090, 0.549, 0.165), Vector3(-0.160, 0.587, 0.197), Vector3(-0.179, 0.562, 0.192), Vector3(-0.132, 0.511, 0.167), Vector3(-0.258, 0.435, 0.232),
		Vector3(-0.177, 0.371, 0.197), Vector3(-0.324, 0.427, 0.161),
	], 12, [[14, 15, 9, 13, 12], [13, 9, 10], [4, 5, 15, 14], [12, 13, 10, 11], [16, 14, 12, 1], [1, 12, 11, 0], [1, 2, 3, 16], [16, 3, 4, 14], [8, 9, 15, 5, 6, 7]], -0.02, 0.25)
	kit.paint(ROYAL)
	_shell(kit, SHIN, [
		Vector3(-0.484, 0.320, 0.110), Vector3(-0.580, 0.175, 0.134), Vector3(-0.587, 0.122, 0.153), Vector3(-0.505, 0.149, 0.200), Vector3(-0.419, 0.123, 0.158),
		Vector3(-0.402, 0.093, 0.138), Vector3(-0.386, 0.098, 0.136), Vector3(-0.266, 0.229, 0.160), Vector3(-0.251, 0.264, 0.178), Vector3(-0.224, 0.280, 0.179),
		Vector3(-0.207, 0.319, 0.200), Vector3(-0.284, 0.386, 0.242), Vector3(-0.287, 0.402, 0.215), Vector3(-0.364, 0.390, 0.163), Vector3(-0.378, 0.404, 0.141),
		Vector3(-0.370, 0.355, 0.194), Vector3(-0.370, 0.296, 0.226), Vector3(-0.454, 0.213, 0.211), Vector3(-0.288, 0.240, 0.175),
	], 15, [[11, 16, 18, 10], [18, 16, 17, 4, 5, 6, 7], [8, 9, 10, 18, 7], [1, 17, 16, 15, 13, 14, 0], [1, 2, 3, 17], [15, 16, 11], [15, 11, 12, 13], [17, 3, 4]], 0.03, 0.28)
	kit.paint(AZURE)
	_shell(kit, FOOT, [
		Vector3(-0.591, 0.104, 0.131), Vector3(-0.638, 0.059, 0.130), Vector3(-0.654, 0.000, 0.151), Vector3(-0.481, 0.000, 0.283), Vector3(-0.365, 0.000, 0.314),
		Vector3(-0.375, 0.065, 0.296), Vector3(-0.407, 0.119, 0.237), Vector3(-0.508, 0.141, 0.179), Vector3(-0.494, 0.075, 0.254), Vector3(-0.481, 0.066, 0.266),
		Vector3(-0.529, 0.062, 0.232),
	], 8, [[6, 7, 8, 9, 5], [3, 4, 5, 9], [10, 8, 7, 0, 1], [1, 2, 10], [3, 9, 8, 10, 2]], 0.03, 0.12)
	kit.gloom = 0.5
	_shell(kit, FAR_THIGH, [
		Vector3(0.031, 0.476, -0.038), Vector3(0.000, 0.390, -0.075), Vector3(0.121, 0.339, -0.068), Vector3(0.146, 0.340, -0.063), Vector3(0.191, 0.361, -0.047),
		Vector3(0.242, 0.353, -0.042), Vector3(0.254, 0.456, -0.042), Vector3(0.303, 0.461, -0.053), Vector3(0.288, 0.494, -0.048), Vector3(0.137, 0.586, -0.055),
		Vector3(0.063, 0.581, -0.043), Vector3(0.045, 0.561, -0.035), Vector3(0.091, 0.538, -0.034), Vector3(0.230, 0.476, -0.037), Vector3(0.241, 0.382, -0.030),
		Vector3(0.147, 0.428, -0.026),
	], 12, [[8, 9, 10, 11, 12, 13], [6, 7, 8, 13], [15, 14, 6, 13, 12], [0, 15, 12, 11], [15, 0, 1, 2, 3, 4, 5, 14]], -0.20, 0.25)
	_shell(kit, FAR_FOOT, [
		Vector3(0.175, 0.073, -0.065), Vector3(0.159, 0.017, -0.088), Vector3(0.168, 0.000, -0.094), Vector3(0.364, 0.000, -0.085), Vector3(0.485, 0.000, -0.179),
		Vector3(0.448, 0.066, -0.136), Vector3(0.328, 0.118, -0.110), Vector3(0.254, 0.115, -0.044), Vector3(0.340, 0.066, -0.053),
	], 8, [[7, 8, 5, 6], [8, 3, 4, 5], [8, 7, 0, 1, 2, 3]], -0.22, 0.05)
	kit.paint(BLUE)
	_shell(kit, FAR_SHIN, [
		Vector3(0.237, 0.360, -0.015), Vector3(0.195, 0.326, -0.024), Vector3(0.117, 0.278, -0.053), Vector3(0.094, 0.125, -0.099), Vector3(0.185, 0.056, -0.079),
		Vector3(0.260, 0.103, -0.091), Vector3(0.337, 0.096, -0.129), Vector3(0.380, 0.265, -0.077), Vector3(0.374, 0.287, -0.076), Vector3(0.381, 0.385, -0.035),
		Vector3(0.319, 0.466, -0.015), Vector3(0.243, 0.460, 0.018), Vector3(0.318, 0.379, -0.005), Vector3(0.292, 0.275, -0.031), Vector3(0.154, 0.258, -0.043),
	], 12, [[9, 10, 11, 12], [13, 8, 9, 12], [13, 7, 8], [0, 13, 12, 11], [4, 13, 0, 1, 14], [2, 3, 4, 14], [2, 14, 1], [13, 4, 5, 6, 7]], -0.25, 0.28)
	kit.paint(ROYAL)
	_shell(kit, FAR_FOOT, [
		Vector3(0.058, 0.114, -0.100), Vector3(0.026, 0.000, -0.128), Vector3(0.210, 0.000, -0.079), Vector3(0.210, 0.045, -0.071), Vector3(0.209, 0.081, -0.064),
		Vector3(0.094, 0.146, -0.083),
	], 6, [[0, 1, 2, 3, 4, 5]], -0.22, 0.05)
	kit.gloom = 0.0


func _trunk(kit: Facet) -> void:
	kit.paint(NAVY)
	var core := rows(kit, HIPS, [Vector4(0.020, 0.080, 0.080, 0.120)], 8, PI / 8)
	core += rows(kit, WAIST, [Vector4(0.0, 0.086, 0.080, 0.125)], 8, PI / 8)
	core += rows(kit, CHEST, [Vector4(0.0, 0.110, 0.100, 0.150), Vector4(0.080, 0.110, 0.110, 0.180)], 8, PI / 8)
	kit.skin(core)
	_shell(kit, HIPS, [
		Vector3(-0.129, 0.574, 0.075), Vector3(-0.099, 0.547, 0.076), Vector3(-0.093, 0.453, 0.070), Vector3(-0.047, 0.453, 0.070), Vector3(-0.005, 0.492, 0.075),
		Vector3(0.055, 0.574, 0.080), Vector3(0.057, 0.610, 0.082), Vector3(0.027, 0.604, 0.080), Vector3(-0.063, 0.606, 0.079), Vector3(-0.142, 0.613, 0.075),
		Vector3(-0.063, 0.487, 0.074),
	], 10, [[8, 9, 0, 1, 10, 4, 7], [4, 5, 6, 7], [2, 3, 4, 10], [1, 2, 10]], -0.09, 0.20)
	_shell(kit, CHEST, [
		Vector3(-0.224, 0.836, 0.089), Vector3(-0.285, 0.788, 0.075), Vector3(-0.218, 0.754, 0.089), Vector3(-0.166, 0.775, 0.101), Vector3(-0.122, 0.883, 0.111),
		Vector3(-0.149, 0.908, 0.105),
	], 0, [[2, 3, 4, 5, 0, 1]])
	_carve(kit, CHEST, [Vector3(0.003, 0.940, -0.020), Vector3(0.159, 1.004, -0.080), Vector3(0.211, 0.929, -0.080), Vector3(0.144, 0.855, -0.020), Vector3(0.020, 0.852, 0.020), Vector3(0.015, 0.988, -0.140), Vector3(0.198, 0.997, -0.160), Vector3(0.162, 0.871, -0.140)])
	kit.paint(SKY)
	_shell(kit, HIPS, [
		Vector3(-0.057, 0.590, 0.118), Vector3(0.024, 0.591, 0.110), Vector3(0.030, 0.603, 0.110), Vector3(-0.070, 0.605, 0.120),
	], 0, [[1, 2, 3, 0]])
	kit.paint(NAVY)
	# The back of the ribs, under everything else.
	kit.on(CHEST)
	kit.hull([
		Vector3(-0.165, 0.205, 0.095), Vector3(-0.165, 0.205, -0.095), Vector3(-0.180, 0.110, 0.110), Vector3(-0.180, 0.110, -0.110),
		Vector3(-0.115, -0.010, 0.080), Vector3(-0.115, -0.010, -0.080), Vector3(-0.060, 0.235, 0.150), Vector3(-0.060, 0.235, -0.150),
		Vector3(-0.060, 0.090, 0.230), Vector3(-0.060, 0.090, -0.230), Vector3(0.020, 0.180, 0.180), Vector3(0.020, 0.180, -0.180),
		Vector3(0.060, 0.020, 0.130), Vector3(0.060, 0.020, -0.130),
	], 0.004)
	kit.paint(JOINT)
	_carve(kit, WAIST, [Vector3(-0.090, 0.727, 0.100), Vector3(-0.003, 0.735, 0.150), Vector3(0.074, 0.727, 0.080), Vector3(-0.084, 0.656, 0.110), Vector3(-0.005, 0.655, 0.155), Vector3(0.063, 0.656, 0.085), Vector3(-0.063, 0.596, 0.085), Vector3(-0.003, 0.596, 0.115), Vector3(0.035, 0.599, 0.090), Vector3(-0.093, 0.719, 0.000), Vector3(0.076, 0.719, 0.000), Vector3(-0.065, 0.596, 0.000), Vector3(0.042, 0.598, 0.000)])
	kit.paint(BLUE)
	_shell(kit, CHEST, [
		Vector3(-0.163, 1.043, 0.016), Vector3(-0.130, 0.983, 0.048), Vector3(-0.073, 0.929, 0.090), Vector3(-0.027, 0.876, 0.130), Vector3(-0.057, 0.985, 0.084),
		Vector3(-0.072, 1.090, 0.053), Vector3(-0.126, 1.100, 0.021), Vector3(-0.158, 1.090, 0.029), Vector3(-0.197, 1.077, 0.031), Vector3(-0.134, 1.073, 0.021),
	], 9, [[0, 9, 7, 8], [7, 9, 6], [6, 9, 4, 5], [4, 9, 0, 1, 2, 3]], -0.17, 0.15)
	_shell(kit, CHEST, [
		Vector3(-0.180, 0.790, 0.180), Vector3(-0.213, 0.768, 0.159), Vector3(-0.268, 0.792, 0.117), Vector3(-0.287, 0.792, 0.103), Vector3(-0.243, 0.690, 0.100),
		Vector3(-0.187, 0.669, 0.135), Vector3(-0.130, 0.655, 0.160), Vector3(-0.073, 0.683, 0.170), Vector3(-0.039, 0.682, 0.172), Vector3(0.020, 0.699, 0.175),
		Vector3(0.031, 0.738, 0.220), Vector3(-0.004, 0.814, 0.214), Vector3(-0.035, 0.841, 0.210), Vector3(-0.070, 0.856, 0.206), Vector3(-0.101, 0.879, 0.195),
		Vector3(-0.145, 0.894, 0.181), Vector3(-0.142, 0.791, 0.202), Vector3(-0.156, 0.752, 0.201), Vector3(-0.089, 0.747, 0.215),
	], 16, [AZURE, [17, 16, 15, 0], [16, 13, 14, 15], [18, 10, 11, 12, 13, 16], [17, 18, 16], UNDER, [5, 6, 17, 0, 1], [5, 1, 2, 3, 4], [7, 18, 17, 6], [18, 7, 8, 9, 10]], 0.02, 0.20)
	kit.paint(ROYAL)
	_shell(kit, CHEST, [
		Vector3(-0.004, 0.815, 0.201), Vector3(0.013, 0.725, 0.209), Vector3(0.031, 0.730, 0.212), Vector3(0.039, 0.740, 0.213), Vector3(0.052, 0.828, 0.210),
		Vector3(0.045, 0.854, 0.209), Vector3(-0.024, 0.872, 0.196), Vector3(-0.037, 0.845, 0.194), Vector3(0.005, 0.808, 0.203),
	], 8, [[5, 6, 7, 0, 8, 4], [8, 0, 1, 2, 3, 4]], 0.05, 0.10)
	kit.paint(AZURE)
	_shell(kit, CHEST, [
		Vector3(-0.147, 0.923, 0.145), Vector3(-0.144, 0.887, 0.168), Vector3(-0.070, 0.857, 0.192), Vector3(-0.037, 0.846, 0.202), Vector3(-0.035, 0.866, 0.190),
		Vector3(-0.071, 0.923, 0.151), Vector3(-0.127, 0.975, 0.114), Vector3(-0.152, 0.993, 0.100),
	], 8, [[0, 1, 2, 3, 4, 5, 6, 7]], 0.00, 0.10)
	kit.paint(SKY)
	_shell(kit, CHEST, [
		Vector3(0.039, 0.740, 0.223), Vector3(0.022, 0.700, 0.209), Vector3(0.064, 0.653, 0.120), Vector3(0.103, 0.663, 0.109), Vector3(0.156, 0.750, 0.119),
		Vector3(0.170, 0.812, 0.106), Vector3(0.177, 0.845, 0.115), Vector3(0.163, 0.927, -0.024), Vector3(0.137, 0.924, 0.005), Vector3(0.136, 0.900, 0.052),
		Vector3(0.102, 0.851, 0.181), Vector3(0.052, 0.828, 0.213), Vector3(0.102, 0.725, 0.169), Vector3(0.106, 0.816, 0.163),
	], 12, [[6, 7, 8, 9, 10], [6, 10, 11, 13, 5], [13, 11, 0, 12, 4, 5], [1, 12, 0], [4, 12, 3], [3, 12, 1], [3, 1, 2]], 0.00, 0.20)
	kit.paint(LIGHT, 0.9)
	_shell(kit, CHEST, [
		Vector3(0.096, 0.759, 0.182), Vector3(0.135, 0.768, 0.146), Vector3(0.147, 0.810, 0.137), Vector3(0.107, 0.803, 0.171),
	], 0, [[0, 1, 2, 3]])


func _near_arm(kit: Facet) -> void:
	kit.paint(JOINT, 0.6)
	_knuckle(kit, OFF_ELBOW, 0.080, 0.050, -0.040)
	kit.skin(rows(kit, OFF_HAND, [Vector4(-0.05, 0.070, 0.066, 0.070), Vector4(0.02, 0.072, 0.066, 0.070)]))
	_carve(kit, OFF_HAND, [Vector3(-0.475, 0.532, 0.285), Vector3(-0.399, 0.628, 0.320), Vector3(-0.371, 0.549, 0.375), Vector3(-0.448, 0.475, 0.325), Vector3(-0.334, 0.623, 0.280), Vector3(-0.308, 0.528, 0.325), Vector3(-0.336, 0.482, 0.300), Vector3(-0.411, 0.452, 0.275), Vector3(-0.476, 0.524, 0.220), Vector3(-0.406, 0.618, 0.200), Vector3(-0.338, 0.602, 0.200), Vector3(-0.324, 0.525, 0.230), Vector3(-0.422, 0.461, 0.200), Vector3(-0.303, 0.600, 0.255), Vector3(-0.297, 0.546, 0.265)])
	kit.paint(BLUE)
	_shell(kit, OFF_ARM, [
		Vector3(-0.431, 0.947, 0.212), Vector3(-0.516, 0.872, 0.200), Vector3(-0.546, 0.782, 0.214), Vector3(-0.520, 0.722, 0.223), Vector3(-0.425, 0.706, 0.250),
		Vector3(-0.343, 0.726, 0.248), Vector3(-0.276, 0.785, 0.262), Vector3(-0.264, 0.869, 0.268), Vector3(-0.334, 0.931, 0.259), Vector3(-0.437, 0.891, 0.228),
		Vector3(-0.377, 0.886, 0.254), Vector3(-0.473, 0.841, 0.233), Vector3(-0.412, 0.816, 0.262), Vector3(-0.351, 0.835, 0.260), Vector3(-0.306, 0.789, 0.261),
		Vector3(-0.387, 0.804, 0.262), Vector3(-0.342, 0.775, 0.259),
	], 9, [[1, 11, 9, 0], [0, 9, 10, 8], [12, 10, 9, 11], [15, 13, 10, 12], [16, 14, 13, 15], [14, 16, 5, 6], [10, 13, 7, 8], [14, 6, 7, 13], [1, 2, 11], [3, 4, 12, 11, 2], [4, 5, 16, 15, 12]], 0.05, 0.25)
	kit.paint(AZURE)
	_shell(kit, OFF_ARM, [
		Vector3(-0.356, 1.077, 0.141), Vector3(-0.438, 0.997, 0.132), Vector3(-0.437, 0.960, 0.142), Vector3(-0.367, 0.875, 0.261), Vector3(-0.333, 0.832, 0.232),
		Vector3(-0.278, 0.789, 0.194), Vector3(-0.188, 0.843, 0.206), Vector3(-0.137, 0.912, 0.170), Vector3(-0.141, 0.977, 0.178), Vector3(-0.153, 1.019, 0.192),
		Vector3(-0.187, 1.054, 0.184), Vector3(-0.248, 1.107, 0.178), Vector3(-0.304, 1.033, 0.252), Vector3(-0.269, 0.959, 0.283), Vector3(-0.376, 0.962, 0.233),
		Vector3(-0.293, 0.819, 0.219), Vector3(-0.201, 0.851, 0.216),
	], 12, [[12, 11, 0], [13, 9, 10, 11, 12], [8, 9, 13, 16, 6, 7], [15, 16, 13, 3], [13, 12, 14, 3], [12, 0, 1, 14], [3, 14, 1, 2], [15, 3, 4, 5, 6, 16]], 0.00, 0.25)
	_shell(kit, OFF_FORE, [
		Vector3(-0.575, 0.672, 0.260), Vector3(-0.530, 0.549, 0.275), Vector3(-0.497, 0.537, 0.276), Vector3(-0.401, 0.636, 0.324), Vector3(-0.318, 0.636, 0.323),
		Vector3(-0.316, 0.721, 0.323), Vector3(-0.356, 0.771, 0.323), Vector3(-0.401, 0.802, 0.324), Vector3(-0.459, 0.819, 0.323), Vector3(-0.530, 0.773, 0.295),
		Vector3(-0.582, 0.736, 0.261), Vector3(-0.446, 0.756, 0.329), Vector3(-0.395, 0.774, 0.324), Vector3(-0.345, 0.738, 0.324), Vector3(-0.335, 0.663, 0.330),
		Vector3(-0.422, 0.659, 0.339), Vector3(-0.511, 0.707, 0.302), Vector3(-0.464, 0.613, 0.319),
	], 11, [[15, 14, 13, 12, 11], [11, 12, 7, 8], [7, 12, 13, 5, 6], [14, 4, 5, 13], [9, 16, 11, 8], [15, 11, 16, 17], [16, 9, 10, 0, 1, 17], [3, 4, 14, 15], [3, 15, 17, 2], [1, 2, 17]], 0.13, 0.28)
	kit.paint(ROYAL)
	_shell(kit, OFF_HAND, [
		Vector3(-0.442, 0.471, 0.379), Vector3(-0.363, 0.554, 0.395), Vector3(-0.318, 0.569, 0.367), Vector3(-0.325, 0.633, 0.313), Vector3(-0.400, 0.639, 0.333),
		Vector3(-0.487, 0.535, 0.323),
	], 6, [[4, 5, 0, 1], [4, 1, 2, 3]], 0.20, 0.25)
	kit.paint(BLUE)
	_shell(kit, OFF_HAND, [
		Vector3(-0.375, 0.532, 0.415), Vector3(-0.349, 0.511, 0.383), Vector3(-0.320, 0.497, 0.353), Vector3(-0.288, 0.511, 0.345), Vector3(-0.285, 0.521, 0.352),
		Vector3(-0.285, 0.532, 0.355), Vector3(-0.308, 0.576, 0.389), Vector3(-0.325, 0.565, 0.401), Vector3(-0.358, 0.554, 0.429), Vector3(-0.333, 0.540, 0.401),
	], 9, [[8, 0, 1, 9], [1, 2, 3, 4, 9], [5, 6, 7, 8, 9, 4]], 0.27, 0.42, CREASE)
	_shell(kit, OFF_HAND, [
		Vector3(-0.393, 0.514, 0.390), Vector3(-0.365, 0.495, 0.358), Vector3(-0.347, 0.475, 0.342), Vector3(-0.327, 0.481, 0.340), Vector3(-0.322, 0.495, 0.347),
		Vector3(-0.351, 0.508, 0.363), Vector3(-0.375, 0.529, 0.396),
	], 7, [[0, 1, 5, 6], [1, 2, 3, 4, 5]], 0.25, 0.42, CREASE)
	_shell(kit, OFF_HAND, [
		Vector3(-0.418, 0.491, 0.362), Vector3(-0.390, 0.471, 0.329), Vector3(-0.370, 0.453, 0.320), Vector3(-0.352, 0.473, 0.328), Vector3(-0.369, 0.492, 0.338),
		Vector3(-0.396, 0.511, 0.371),
	], 6, [[5, 0, 1, 4], [1, 2, 3, 4]], 0.24, 0.42, CREASE)
	_shell(kit, OFF_HAND, [
		Vector3(-0.448, 0.468, 0.333), Vector3(-0.409, 0.447, 0.311), Vector3(-0.378, 0.449, 0.291), Vector3(-0.394, 0.468, 0.322), Vector3(-0.421, 0.487, 0.342),
	], 5, [[0, 1, 3, 4], [3, 1, 2]], 0.22, 0.42, CREASE)
	_shell(kit, OFF_HAND, [
		Vector3(-0.344, 0.612, 0.354), Vector3(-0.299, 0.604, 0.337), Vector3(-0.308, 0.586, 0.332), Vector3(-0.290, 0.541, 0.308), Vector3(-0.281, 0.548, 0.311),
		Vector3(-0.268, 0.577, 0.322), Vector3(-0.299, 0.630, 0.341), Vector3(-0.349, 0.618, 0.356), Vector3(-0.290, 0.578, 0.328),
	], 8, [[0, 1, 6, 7], [1, 8, 5, 6], [1, 2, 8], [4, 5, 8, 2, 3]], 0.24, 0.10, CREASE)


# The far arm is a cannon from the elbow out. +X is its underside, +Y runs down the line of fire.
func _far_arm(kit: Facet) -> void:
	kit.gloom = 0.2
	kit.paint(NAVY)
	kit.skin(rows(kit, ARM, [Vector4(0.02, 0.080, 0.080, 0.080), Vector4(REACH, 0.086, 0.086, 0.086), Vector4(REACH + 0.07, 0.060, 0.060, 0.060)]))
	_slab(kit, FORE, [Vector3(-0.075, 0.110, 0.066), Vector3(0.010, 0.150, 0.092)], 0.030, true, false)
	_slab(kit, FORE, [Vector3(0.180, 0.122, 0.074), Vector3(0.260, 0.114, 0.068)], 0.015, false, false)
	kit.gloom = 0.5
	kit.paint(AZURE)
	_shell(kit, ARM, [
		Vector3(0.166, 0.938, -0.100), Vector3(0.168, 0.860, -0.086), Vector3(0.167, 0.769, -0.077), Vector3(0.159, 0.722, -0.118), Vector3(0.248, 0.690, -0.176),
		Vector3(0.298, 0.708, -0.186), Vector3(0.359, 0.764, -0.168), Vector3(0.381, 0.802, -0.153), Vector3(0.429, 0.930, -0.190), Vector3(0.383, 1.012, -0.194),
		Vector3(0.275, 1.050, -0.108), Vector3(0.221, 1.040, -0.116), Vector3(0.298, 0.976, -0.060), Vector3(0.286, 0.874, -0.020), Vector3(0.251, 0.832, -0.020),
		Vector3(0.235, 0.768, -0.080), Vector3(0.198, 0.895, -0.072),
	], 12, [[16, 13, 12, 10, 11, 0], [12, 8, 9, 10], [13, 14, 7, 8, 12], [6, 7, 14, 15], [5, 6, 15, 4], [2, 3, 4, 15, 14], [1, 2, 14, 13, 16, 0]], -0.30, 0.25)
	kit.gloom = 0.2
	kit.paint(STEEL)
	# The first side faces the ground and the third the camera.
	kit.around = [UNDER, UNDER, STEEL, ROOF, ROOF, ROOF, STEEL, UNDER]
	_slab(kit, FORE, [Vector3(-0.020, 0.148, 0.094), Vector3(0.012, 0.174, 0.114), Vector3(0.180, 0.174, 0.114), Vector3(0.212, 0.138, 0.086)], 0.030)
	_slab(kit, SLEEVE, [Vector3(0.235, 0.118, 0.072), Vector3(0.250, 0.144, 0.090), Vector3(0.312, 0.144, 0.090)], 0.010, true, false)
	kit.around = []
	kit.paint(ROOF)
	kit.on(FORE, Vector3(-0.212, 0.075, 0.0))
	kit.box(Vector3(0.036, 0.130, 0.090))
	kit.paint(SHELL, 0.5)
	_slab(kit, SLEEVE, [Vector3(0.310, 0.144, 0.090), Vector3(0.338, 0.120, 0.076)], 0.010, false)
	# A cage of rails round the glowing barrel, pale above and deep below, with a square frame for a mouth.
	for a: float in [-1.0, 1.0]:
		kit.paint(FLANK if a < 0.0 else AZURE)
		kit.on(SLEEVE, Vector3(0.088 * a, 0.435, 0.072))
		kit.box(Vector3(0.036, 0.210, 0.046))
		kit.on(SLEEVE, Vector3(0.094 * a, 0.562, 0))
		kit.box(Vector3(0.036, 0.044, 0.120))
		kit.paint(TRIM, 0.5)
		for b: float in [-1.0, 1.0]:
			kit.on(SLEEVE, Vector3(0.090 * a, 0.558, 0.080 * b))
			kit.box(Vector3(0.060, 0.064, 0.056))
		kit.on(SLEEVE, Vector3(0, 0.572, 0.086 * a))
		kit.box(Vector3(0.130, 0.028, 0.034))
	kit.paint(AZURE)
	kit.on(SLEEVE, Vector3(0, 0.548, 0.080))
	kit.box(Vector3(0.130, 0.024, 0.030))
	kit.paint(NAVY)
	for a: float in [-0.084, 0.102]:
		kit.on(SLEEVE, Vector3(a, 0.560, 0.109))
		kit.quad(Vector3(0.010, -0.010, 0), Vector3(0.010, 0.010, 0), Vector3(-0.006, 0.010, 0), Vector3(-0.006, -0.010, 0))
	kit.on(SLEEVE)
	_glow(kit, 0.338, 0.560)
	kit.gloom = 0.0


# What's inside the barrel: a white-hot bar with its edges cut off, and the cuts shine cyan.
static func _glow(kit: Facet, low: float, high: float) -> void:
	var rims := []
	for spot: Vector2 in [Vector2(0.071, 0.067), Vector2(0.034, 0.090), Vector2(-0.034, 0.090), Vector2(-0.071, 0.067), Vector2(-0.071, -0.067), Vector2(0.071, -0.067)]:
		rims.append([Vector3(spot.x, low, spot.y), Vector3(spot.x, high, spot.y)])
	for i: int in 6:
		var a: Array = rims[i]
		var b: Array = rims[(i + 1) % 6]
		if i == 1:
			kit.paint(LIGHT, 1.0)
		else:
			kit.paint(TRIM, 0.9)
		kit.quad(b[0], a[0], a[1], b[1])


# Corners of the monitor at one depth: low near, low far, high far, high near.
static func _rim(x: float, wide: float, low: float, high: float) -> Array:
	return [SET + Vector3(x, low, wide), SET + Vector3(x, low, -wide), SET + Vector3(x, high, -wide), SET + Vector3(x, high, wide)]


# An old set on a soft neck: four chunky bars round a sunken screen, and the tube housing behind.
func _monitor(kit: Facet) -> void:
	kit.paint(NAVY)
	kit.skin(rows(kit, CHEST, [Vector4(0.170, 0.100, 0.090, 0.110)]) + rows(kit, HEAD, [Vector4(0.030, 0.076, 0.080, 0.085)]))
	kit.on(HEAD)
	kit.grain = 0.015
	var front := _rim(0.112, 0.150, -0.130, 0.112)
	var glass := _rim(0.112, 0.117, -0.082, 0.084)
	var deep := _rim(0.082, 0.108, -0.074, 0.076)
	# The lid starts behind the front edge and slopes down to it, so its white top always shows.
	var lid := _rim(0.066, 0.150, 0.098, 0.140)
	var brim := _rim(0.066, 0.150, -0.130, 0.098)
	var back := _rim(-0.105, 0.124, -0.104, 0.082)
	var peak := _rim(-0.105, 0.128, 0.082, 0.120)
	kit.paint(SHELL, 0.5)
	for i: int in 4:
		var j := (i + 1) % 4
		kit.quad(front[i], front[j], glass[j], glass[i])
	kit.quad(glass[0], glass[1], deep[1], deep[0])
	kit.paint(TRIM, 0.5)
	kit.quad(lid[0], lid[3], peak[3], peak[0])
	kit.quad(lid[2], lid[1], peak[1], peak[2])
	kit.paint(WHITE)
	kit.quad(front[3], front[2], lid[2], lid[3])
	kit.quad(lid[3], lid[2], peak[2], peak[3])
	kit.paint(FLANK)
	kit.quad(front[1], front[0], brim[0], brim[1])
	kit.facet(front[0], front[3], lid[0])
	kit.facet(front[0], lid[0], brim[0])
	kit.facet(front[3], lid[3], lid[0])
	kit.facet(front[1], lid[1], front[2])
	kit.facet(front[1], brim[1], lid[1])
	kit.facet(front[2], lid[1], lid[2])
	kit.quad(brim[0], brim[3], back[3], back[0])
	kit.quad(brim[2], brim[1], back[1], back[2])
	kit.quad(brim[1], brim[0], back[0], back[1])
	kit.quad(back[1], back[0], back[3], back[2])
	kit.quad(peak[1], peak[0], peak[3], peak[2])
	kit.paint(BLUE)
	kit.quad(glass[1], glass[2], deep[2], deep[1])
	kit.paint(NAVY)
	kit.quad(glass[2], glass[3], deep[3], deep[2])
	kit.quad(glass[3], glass[0], deep[0], deep[3])
	kit.paint(SCREEN, 0.9)
	kit.quad(deep[0], deep[1], deep[2], deep[3])
	# Vents down the side, and two knobs under the glass.
	kit.paint(NAVY)
	for i: int in 3:
		var a: Vector3 = brim[0].lerp(brim[3], 0.80 - 0.19 * i)
		var b: Vector3 = back[0].lerp(back[3], 0.80 - 0.19 * i)
		var up := Vector3(0, 0.009, 0)
		var out := Vector3(0, 0, 0.004)
		kit.quad(a.lerp(b, 0.72) - up + out, a.lerp(b, 0.20) - up + out, a.lerp(b, 0.20) + up + out, a.lerp(b, 0.72) + up + out)
	for u: float in [-0.090, 0.090]:
		_stroke(kit, HEAD, Vector2(u - 0.014, -0.106), Vector2(u + 0.014, -0.106), 0.016, 0.114)
	kit.grain = 0.0
	# The eyes and the smile light up the glass round them.
	kit.paint(HALO, 1.0)
	for side: float in [-1.0, 1.0]:
		_stroke(kit, FACE, Vector2(0.050 * side, -0.012), Vector2(0.050 * side, 0.076), 0.064, 0.086)
	kit.paint(LIGHT, 1.0)
	_faces(kit)
	kit.grain = 0.02


# A bar of light on the glass, seen from the front: x to the right and y up from the middle.
static func _stroke(kit: Facet, bone: int, a: Vector2, b: Vector2, wide: float, x := 0.090) -> void:
	var n := (b - a).normalized().orthogonal() * -wide * 0.5
	kit.on(bone)
	var spots := []
	for spot: Vector2 in [a - n, b - n, b + n, a + n]:
		spots.append(SET + Vector3(x, spot.y, -spot.x))
	kit.quad(spots[0], spots[1], spots[2], spots[3])


# Every face he can pull. The smile's eyes ride FACE and its mouth HAT, so they can blink.
func _faces(kit: Facet) -> void:
	for side: float in [-1.0, 1.0]:
		_stroke(kit, FACE, Vector2(0.050 * side, 0.000), Vector2(0.050 * side, 0.064), 0.030)
		_stroke(kit, HAT, Vector2(0.074 * side, -0.030), Vector2(0.074 * side, -0.010), 0.022)
		_stroke(kit, HAT, Vector2(0.054 * side, -0.049), Vector2(0.054 * side, -0.028), 0.022)
		_stroke(kit, GRIT, Vector2(0.092 * side, 0.064), Vector2(0.026 * side, 0.014), 0.038)
		_stroke(kit, GASP, Vector2(0.056 * side, 0.000), Vector2(0.056 * side, 0.068), 0.058)
		_stroke(kit, GLEE, Vector2(0.090 * side, 0.010), Vector2(0.056 * side, 0.058), 0.030)
		_stroke(kit, GLEE, Vector2(0.056 * side, 0.058), Vector2(0.022 * side, 0.010), 0.030)
		_stroke(kit, GONE, Vector2(0.026 * side, 0.002), Vector2(0.086 * side, 0.066), 0.026)
		_stroke(kit, GONE, Vector2(0.086 * side, 0.002), Vector2(0.026 * side, 0.066), 0.026)
		# Eyes shut tight, and tears all the way down.
		_stroke(kit, WEEP, Vector2(0.090 * side, 0.056), Vector2(0.024 * side, 0.056), 0.026)
		_stroke(kit, WEEP, Vector2(0.066 * side, 0.043), Vector2(0.066 * side, -0.066), 0.026)
	_stroke(kit, HAT, Vector2(-0.044, -0.057), Vector2(0.044, -0.057), 0.022)
	for i: int in 3:
		_stroke(kit, GRIT, Vector2(-0.066 + 0.047 * i, -0.044), Vector2(-0.028 + 0.047 * i, -0.044), 0.036)
	_stroke(kit, GASP, Vector2(0, -0.066), Vector2(0, -0.016), 0.058)
	kit.on(GLEE)
	var grin := []
	for spot: Vector2 in [Vector2(-0.040, -0.068), Vector2(0.040, -0.068), Vector2(0.070, -0.016), Vector2(-0.070, -0.016)]:
		grin.append(SET + Vector3(0.090, spot.y, -spot.x))
	kit.quad(grin[0], grin[1], grin[2], grin[3])
	_stroke(kit, GONE, Vector2(-0.060, -0.046), Vector2(0.060, -0.046), 0.024)
	_stroke(kit, WEEP, Vector2(-0.030, -0.034), Vector2(0.030, -0.034), 0.056)


# A power cord nobody ever plugs in.
func _cord(kit: Facet) -> void:
	kit.paint(AZURE)
	var rings := []
	for i: int in 5:
		rings += rows(kit, CORD + i, [Vector4(0.0, 0.026, 0.026, 0.026)], 4, 0.0)
	rings += rows(kit, CORD + 4, [Vector4(0.080, 0.026, 0.026, 0.026)], 4, 0.0)
	kit.skin(rings)
	kit.paint(SHELL, 0.5)
	kit.on(CORD + 4, Vector3(0, 0.110, 0))
	kit.box(Vector3(0.076, 0.084, 0.060))
	kit.paint(LIGHT, 0.6)
	for side: float in [-1.0, 1.0]:
		kit.on(CORD + 4, Vector3(0.022 * side, 0.176, 0))
		kit.box(Vector3(0.016, 0.050, 0.016))


# A hole in the chest plate and the ribs behind it, carved in his stance like the plates they sit in. And the bottom
# edge of the monitor hangs open like a jaw, with teeth above and below.
func grim(kit: Facet) -> void:
	var model: RefCounted = get_script().new()
	model._stance()
	model.solve(true)
	model.fuss(1.0)
	_still = model.bones
	kit.paint(HOLLOW, 1.0)
	var hole := []
	for spot: Vector2 in [Vector2(-0.150, 0.770), Vector2(-0.100, 0.700), Vector2(-0.010, 0.695), Vector2(0.030, 0.760), Vector2(-0.005, 0.835), Vector2(-0.110, 0.840)]:
		hole.append(Vector3(spot.x, spot.y, 0.17))
		hole.append(Vector3(spot.x, spot.y, 0.232))
	_carve(kit, CHEST, hole)
	kit.paint(IVORY, 0.8)
	for i: int in 2:
		var rib := []
		for corner: int in 8:
			rib.append(Vector3(0.045 if corner & 1 else -0.165, 0.735 + 0.070 * i + (0.018 if corner & 2 else -0.018), 0.245 if corner & 4 else 0.20))
		_carve(kit, CHEST, rib)
	kit.loud.append(SHELL)
	kit.paint(HOLLOW, 1.0)
	_stroke(kit, HEAD, Vector2(0, -0.130), Vector2(0, -0.020), 0.21, 0.1135)
	_stroke(kit, JAW, Vector2(0, -0.130), Vector2(0, -0.030), 0.21, 0.1125)
	kit.paint(SHELL, 0.5)
	kit.on(JAW, SET + Vector3(0.100, -0.112, 0))
	kit.box(Vector3(0.07, 0.044, 0.27))
	kit.paint(IVORY, 0.9)
	for i: int in 7:
		var upper := i % 2 == 0
		kit.on(HEAD if upper else JAW, SET + Vector3(0.116, -0.020 if upper else -0.092, -0.078 + 0.026 * i), Vector3(0, 0, PI if upper else 0.0))
		kit.spike(kit.ring(0.0, 0.006, 0.006, 0.022, 4), Vector3(0, 0.042, 0))


func cuff(kit: Facet) -> void:
	kit.paint(SHELL)
	kit.on(GUN + 1, Vector3(0, 0.30, 0))
	kit.box(Vector3(0.26, 0.10, 0.24))


# --- Motion --------------------------------------------------------------------------------------


# Chest, monitor and cannon follow the aim whatever the legs are doing. "open" turns the chest to
# the camera and "tilt" lifts the near shoulder. A shot drives the whole upper body back.
func _track(lean: float, open := 1.0, tilt := 0.20, gaze := 0.80, follow := 0.30) -> void:
	var angle := aim.angle()
	dials[BEND] = lean - angle * follow - jolt * 0.20
	dials[TWIST] = open - jolt * 0.30 - dials[YAW]
	dials[SIDE] = -tilt
	head(-angle * (0.50 if angle > 0 else 0.32), gaze, -0.28)
	level(0.8)
	_steady = true
	if jolt > 0.9:
		# Whatever he was doing with it, the shot goes off now.
		_sure = 1.0
	if jolt > 0.25:
		_mood = Mood.GRIT


# Blows the cord somewhere it can be seen: "way" is where to and how hard, +X ahead and +Y up.
func _stream(way: Vector2, stiff := 3.0) -> void:
	var cord: Trail = trails[0]
	cord.stiff = stiff
	cord.arc = 0.0
	var lift := rise * _upright
	if lift > 0.0:
		lift *= 1.0 - cord.buoy
	breeze = Vector2(-_upright * (speed + way.x), lift + cord.weight / cord.drag + _upright * way.y)


func drape(stage: Transform3D) -> void:
	_upright = -1.0 if stage.basis.y.y * cos(dials[SPIN]) < 0.0 else 1.0
	super(stage)


func idle() -> void:
	var heave := sin(clock * 3.2)
	var sway := sin(clock * 1.6)
	_stance()
	hips(-0.048 + 0.020 * sway, 0.565 + 0.010 * heave, 0.02, 0.85)
	_track(0.04 + 0.02 * heave, 1.0, 0.20 + 0.03 * sway)
	swing_off(-1.02 + 0.04 * heave, 0.72 + 0.06 * sway, 0.26, 0.05)


# The cannon has lost its front half, so it's an arm like the other one.
func haunt(walking: bool, aloft: bool, rear: float) -> void:
	super(walking, aloft, rear)
	_steady = false


# On the floor he keeps his own wide stance.
func slouch(aloft: bool) -> void:
	super(aloft)
	if not aloft:
		_stance()
		hips(-0.05, 0.56, 0.02, 0.85)


# He bites with a monitor.
func pounce() -> void:
	super()
	_steady = false


func run() -> void:
	# A stomping charge. The fist swings behind him the whole way, so there's always sky round it.
	var beat := cos(TAU * stride)
	var y := 0.570 - 0.038 * cos(2.0 * TAU * (stride - 0.08))
	if speed >= 0:
		hips(-0.08, y, 0.26, 0.42 - 0.28 * beat)
		pace(STOMP, stride, 0.14, -0.13)
		dials[TOES] = 0.30
	else:
		hips(0.03, y, -0.10, 1.60 - 0.28 * beat)
		pace(STOMP, stride, 0.14, -0.13, -1.0)
		dials[TOES] = PI - 0.3
	dials[SPLAY] = 0.25
	_track(0.14, 0.95 + 0.20 * beat, 0.24 + 0.12 * beat)
	_tuck = 0.10
	swing_off(-1.54 - 0.42 * beat, 0.78 - 0.14 * beat, 0.16, 0.05)
	_stream(Vector2(-12.0 if speed >= 0 else 12.0, 5.5 + 2.5 * cos(TAU * (stride + 0.35))))


func leap() -> void:
	# A gorilla's jump: off one long leg, then both knees high and the fist cocked by his ear, still
	# running because nobody that size should be up here.
	var tuck := smoothstep(0.05, 0.40, since)
	var up := clampf(rise / 20.0, 0, 1)
	var way := signf(speed) if absf(speed) > 1.0 else 1.0
	var churn := sin(since * 15.0) * tuck
	hips(-0.13 * way, 0.58, 0.26 * way, 0.60 if way > 0 else 1.60)
	dials[TOES] = 0.5 if way > 0 else PI - 0.5
	dials[SPLAY] = 0.35
	near_foot((lerpf(-0.60, -0.50, tuck) + 0.09 * churn) * way, lerpf(0.05, 0.20, tuck) + 0.05 * churn, 0.16, 1.1 - 0.3 * churn)
	far_foot((lerpf(0.22, 0.30, tuck) - 0.09 * churn) * way, lerpf(0.17, 0.35, tuck) - 0.07 * churn, -0.14, 0.05 + 0.3 * churn)
	_track(0.08, 0.95 + 0.08 * churn, 0.26 + 0.06 * churn, 1.05)
	swing_off(lerpf(-1.30, -1.66, tuck) - 0.16 * churn, -1.25 - 0.08 * tuck, 0.18)
	_stream(Vector2(-22.0, -13.0) if way > 0 else Vector2(18.0, 12.0), 0.5)
	_tuck = 0.04
	if up > 0.5:
		_mood = Mood.GRIT


func fall() -> void:
	# Everything spread, bracing for it, and not at all sure about this.
	var pedal := sin(clock * 11.0)
	hips(-0.02, 0.60, -0.04 + 0.04 * pedal, 0.80)
	dials[TOES] = 0.7
	dials[SPLAY] = 0.5
	near_foot(-0.47 + 0.05 * pedal, 0.14 + 0.08 * pedal, 0.18, 0.4 + 0.2 * pedal)
	far_foot(0.47 + 0.05 * pedal, 0.17 - 0.08 * pedal, -0.14, -0.35 + 0.2 * pedal)
	_track(0.02, 1.0, 0.12 - 0.08 * pedal)
	swing_off(-1.90 - 0.30 * pedal, -0.20, 0.2)
	if rise < -13.0:
		_mood = Mood.GASP


func flip() -> void:
	# A cartwheel, with every limb flung as wide as it goes. The cannon swings round with his shoulder,
	# and snaps to the target only to fire.
	var t := clampf(since / 0.34, 0, 1)
	var wide := sin(PI * minf(1.0, t * 1.1))
	hips(0.0, lerpf(0.59, 0.55, wide), 0.04, lerpf(0.80, 1.10, wide))
	dials[TOES] = lerpf(0.7, 1.0, wide)
	dials[SPLAY] = 0.5
	near_foot(lerpf(-0.46, -0.58, wide), lerpf(0.13, 0.22, wide), 0.16, 0.5)
	far_foot(lerpf(0.44, 0.58, wide), lerpf(0.19, 0.24, wide), -0.13, -0.3)
	dials[SPIN] = TAU * lerpf(t, smoothstep(0.0, 1.0, t), 0.5) * (1.0 if speed > -1.0 else -1.0)
	_track(0.02, lerpf(0.95, 1.15, wide), 0.12)
	swing_off(lerpf(-1.90, -2.55, wide), -0.20, 0.25)
	if jolt > 0.0:
		_sure = 1.0
	else:
		_steady = false
		swing_gun(lerpf(1.50, 1.95, wide), 0.10, 0.15)
	_mood = Mood.GRIT


func cling() -> void:
	# Hanging off the rock by one huge hand, far too heavy for this.
	var slip := sin(clock * 5.0)
	var scrape := sin(clock * 23.0) * 0.006
	var flat := (0.1875 - ankle) * grip
	_mood = Mood.GRIT
	_tuck = 0.30
	if grip > 0:
		hips(-0.16, 0.53 + 0.012 * slip, -0.10, 0.5)
		_stream(Vector2(-6.5, -2.0))
		dials[SPLAY] = 0.3
		near_foot(flat, 0.13 + scrape, 0.16, -PI / 2)
		far_foot(-0.24 - 0.03 * slip, -0.02, -0.12, 0.9)
		_track(-0.05, 0.45, 0.50, 0.6)
		grab(-1, Vector3(0.10, 1.21 + 0.02 * slip, 0.20), Vector3(-1, 0.1, 0.4))
	else:
		hips(0.13, 0.55 + 0.012 * slip, 0.10, 0.9)
		_stream(Vector2(-7.0, -2.0))
		dials[SPLAY] = 0.3
		near_foot(flat, -0.07 + scrape, 0.16, PI / 2)
		far_foot(0.46 + 0.04 * slip, 0.04, -0.12, 0.5)
		_track(0.08, 1.1, 0.50)
		grab(-1, Vector3(-0.09, 1.21 + 0.02 * slip, 0.20), Vector3(-0.6, -1, 0.4))


func kick() -> void:
	# Shoves off with both feet and swings wide.
	var t := clampf(since / 0.30, 0, 1)
	hips(0.02, 0.59, 0.34, 0.5)
	dials[TOES] = 0.4
	dials[SPLAY] = 0.2
	near_foot(lerpf(-0.62, -0.56, t), lerpf(0.32, 0.22, t), 0.16, 1.4)
	far_foot(lerpf(-0.36, -0.20, t), lerpf(0.00, -0.06, t), -0.14, 1.1)
	_track(-0.04, 1.0, 0.30)
	swing_off(lerpf(-0.9, -1.85, t), lerpf(0.3, -0.5, t), 0.25)
	_stream(Vector2(-22.0, -11.0), 0.5)
	_tuck = 0.13
	_mood = Mood.GRIT


func dash() -> void:
	# A flying tackle, with the cannon trailing behind.
	var flutter := sin(clock * 34.0) * 0.02
	dials[STRETCH] = 0.08 * exp(-since * 14.0)
	hips(0, 0, 0.04, 0.5)
	dials[TOES] = 0.3
	dials[SPLAY] = 0.6
	torso(-0.10, 0.55)
	head(-clampf(PI * 0.5 - aim.angle(), 0.3, 1.5), 1.0)
	var at := soar()
	near_foot(at.x - 0.12 + flutter, at.y - 0.64, 0.16, 1.4)
	far_foot(at.x + 0.06 - flutter, at.y - 0.58, -0.14, 1.2)
	swing_gun(-0.35, 0.2, 0.3)
	_sure = 0.0
	_stream(Vector2(-20.0, 12.0))
	_mood = Mood.GRIT


func lunge() -> void:
	# Half a building falling over, shoulder first. The monitor stays the right way up and looks at you.
	var at := lerpf(-0.50, -0.40, smoothstep(0.0, 0.12, since))
	hips(at, 0.36, 0.50, -0.2)
	dials[TOES] = 0.3
	dials[SPLAY] = 0.3
	torso(0.10, -0.90)
	head(aim.angle(), 1.0)
	near_foot(at - 0.50, 0.06, 0.15, 0.9)
	far_foot(at + 0.34, 0.0, -0.14)
	# The cannon trails behind, and lets go of the line of fire at once.
	swing_gun(-1.3, 0.2, 0.3)
	thrust()
	_sure = 0.0
	_stream(Vector2(-20.0, 12.0))
	_mood = Mood.GRIT


# The front of the cannon goes, and the kick of that is the whole throw.
func hurl(_t: float) -> void:
	pass


func tuck() -> void:
	# An anvil, and delighted about it.
	hips(-0.05, 0.48, 0.15, 0.7)
	stomp(-0.02)
	duck()
	_track(0.05, 1.0, 0.2)
	swing_off(-2.2, -1.2, 0.2)
	_tuck = 0.30
	_stream(Vector2(0, -12.0))
	_mood = Mood.GLEE


func boots() -> void:
	# Two enormous soles, and a grin above them.
	var shake := sin(clock * 38.0) * 0.012
	hips(-0.02, 0.57, -0.06, 0.8)
	stomp(-0.09, shake)
	torso(0.10, 0.2)
	head(0.35, 1.0, -0.28)
	swing_gun(2.3, 0.2, 0.2)
	swing_off(-2.5, -0.2, 0.25)
	_stream(Vector2(0, 14.0))
	_mood = Mood.GLEE


func perch() -> void:
	# A squat on you, and out of it with a flex.
	var up := bounce()
	hips(-0.03, lerpf(0.37, 0.53, up), lerpf(0.35, -0.10, up), 0.8)
	torso(lerpf(0.30, -0.12, up), 0.2)
	head(lerpf(0.35, -0.15, up), 1.0, -0.28)
	swing_off(lerpf(-1.0, -1.85, up), lerpf(-0.4, -1.45, up), 0.1)
	swing_gun(lerpf(1.0, 1.85, up), lerpf(0.4, 1.45, up), 0.1)
	_mood = Mood.GLEE


func kneel() -> void:
	# A superhero landing, on nobody. His head goes down as he finds out.
	var alas := smoothstep(0.08, 0.20, since)
	hips(-0.04, 0.33, 0.20, 0.7)
	dials[TOES] = 0.6
	dials[SPLAY] = 0.45
	near_foot(-0.44, 0, 0.17, 1.3)
	far_foot(0.36, 0, -0.16, 0)
	slump()
	torso(lerpf(0.20, 0.45, alas), 0.1)
	head(lerpf(-0.10, 0.85, alas), 0.9, -0.28)
	grab(-1, Vector3(0.08, 0.17, 0.32), Vector3(-1, 0.4, 0.2))
	swing_gun(lerpf(-2.2, -0.6, alas), -0.2, 0.2)
	_mood = Mood.GRIT


func hold() -> void:
	# A sumo wrestler with a cannon: a paw over the top of it, the cannon's mouth against its back and the monitor behind
	# them both. Even he gets pushed back. Then he walks it out of the ring.
	hips(-0.18, 0.30, -0.15, 0.15)
	dials[TOES] = 0.3
	dials[SPLAY] = 0.6
	torso(0.05, -0.05, 0.18 - 0.10 * maxf(0.0, aim.y))
	head(-0.25, 0.85)
	near_foot(-0.46, 0, 0.24, 0.1)
	far_foot(0.30, 0, -0.20, -0.4)
	var driven := dials.duplicate()
	hips(-0.30, 0.34, 0.45, 0.15)
	head(0.0, 0.85)
	near_foot(-0.74, 0, 0.20, 0.5)
	far_foot(0.0, 0, -0.18, 0)
	# His arms are too short to lean back any further.
	brace(driven, 0.30)
	clasp(Vector3(-0.17, 0.25, 0.16), Vector3(-0.47, -0.02, -0.10), 0.20, 1.08)
	_steady = true
	_sure = 1.0
	_stops = true
	_stream(Vector2.ZERO)
	_mood = Mood.GRIT


func slide() -> void:
	# Heels dug in and leaning right back. Forward, his knuckles plough the ground; backward, that arm
	# goes up behind him for balance.
	var way := 1.0 if speed >= 0 else -1.0
	var shake := sin(clock * 40.0) * 0.008
	hips(-0.06 * way, 0.38 + shake, -0.42 * way, 0.8)
	dials[TOES] = 0.6 if way > 0 else PI - 0.6
	dials[SPLAY] = 0.45
	near_foot(0.48 * way, 0.0, 0.18, -0.55)
	far_foot(0.22 * way, 0.0, -0.14, -0.25)
	_track(0.04 * way, 1.0, 0.02)
	if way > 0:
		grab(-1, Vector3(-0.52, 0.17 + shake, 0.30), Vector3(-1, 0.4, 0.2))
	else:
		swing_off(-1.75 + 5.0 * shake, -0.45, 0.2)
		_tuck = 0.14
	_mood = Mood.GRIT


func drop() -> void:
	# A meteor: fist first, legs still up where he left them.
	var shake := sin(clock * 30.0) * 0.012
	hips(-0.18, 0.685, 1.10, 0.20)
	dials[TOES] = 0.45
	dials[SPLAY] = 0.35
	near_foot(-0.42, 1.18 + shake, 0.15, 2.7)
	far_foot(-0.76, 0.78 - shake, -0.14, 2.1)
	_track(0.08, 0.10, -0.60)
	swing_off(0.06 + shake, 0.04, 0.10)
	_tuck = 0.05
	_mood = Mood.GRIT


func launch() -> void:
	# One fist to the sky and everything else a straight line under it.
	var shake := sin(clock * 40.0) * 0.012
	hips(-0.02, 0.57, 0.08, 0.7)
	dials[TOES] = 0.6
	_stream(Vector2(-20.0, -14.0), 0.5)
	_tuck = 0.08
	near_foot(-0.24 + shake, -0.07, 0.14, 1.3)
	far_foot(0.16, 0.15 - shake, -0.10, 0.9)
	_track(-0.02, 0.9, 0.44)
	swing_off(PI + 0.60 + shake, 0.0, 0.1)
	_mood = Mood.GRIT


func land() -> void:
	# Lands on two feet and one enormous fist, looking right at you, then stomps back out to his stance.
	var press := (1.0 - smoothstep(0.12, 0.27, since)) * thud
	hips(lerpf(-0.06, 0.04, press), lerpf(0.55, 0.37, press), 0.10, 0.8)
	dials[TOES] = 0.75
	dials[SPLAY] = 0.55
	near_foot(lerpf(-0.53, -0.02, press), 0.12 * sin(PI * press), 0.16, 0.0)
	far_foot(0.40, 0.0, -0.15, 0.0)
	_track(0.02 - 0.14 * press, 1.0, 0.24 - 0.70 * press)
	_tuck = 0.05 + 0.07 * press
	if press > 0.5:
		grab(-1, Vector3(-0.50, 0.17, 0.26), Vector3(-1, 0.4, 0.2))
	else:
		swing_off(-1.02, 0.72, 0.26, 0.05)


func hurt() -> void:
	var flail := sin(clock * 15.0)
	hips(-0.02, 0.57, -0.30 - 0.03 * flail, 0.8)
	dials[TOES] = 0.7
	dials[SPLAY] = 0.5
	near_foot(-0.10, 0.05, 0.16, -0.2)
	far_foot(0.46, 0.25 + 0.04 * flail, -0.14, -0.4)
	torso(-0.10, 0.2)
	head(-0.55 + 0.05 * flail, 0.9)
	swing_gun(1.9 + 0.08 * flail, 0.3, 0.3)
	swing_off(-2.42 - 0.12 * flail, -0.35, 0.3)
	_stream(Vector2(-4.0, 11.0))
	_mood = Mood.GASP


func flung() -> void:
	# Goes over all in one piece, like a wardrobe down the stairs, with everything he has spread wide and his screen to
	# the camera. The free arm paddles.
	var row := clock * 12.0
	wheel(1.3, 0.25)
	hips(0.0, 0.50, 0.0, 1.25)
	dials[TOES] = 1.2
	dials[SPLAY] = 0.6
	legs(-0.85 + 0.20 * sin(row), 0.85 + 0.20 * sin(row * 1.1 + 2.0), Vector2.ONE * 0.59, 0.0)
	_track(0.0, 1.25, 0.10, 1.0, 0.0)
	# Any shorter and his own chest would hide it.
	level(1.0)
	head(-0.10, 1.10, 0.20 * sin(row * 0.6))
	swing_off(-2.10 + 0.50 * sin(row), -0.15, 0.10)
	lengthen(0.10)
	_stream(Vector2(-4.0, 11.0))
	_mood = Mood.GASP


func hang() -> void:
	# A slow, helpless starfish on his back.
	var drift := sin(clock * 2.6)
	var loll := cos(clock * 1.9)
	hips(-0.02, 0.55 + 0.015 * drift, -0.36 + 0.10 * loll, 0.8)
	dials[TOES] = 0.7
	dials[SPLAY] = 0.7
	near_foot(-0.42 + 0.03 * loll, 0.08 + 0.05 * drift, 0.18, 0.8)
	far_foot(0.52, 0.17 - 0.05 * drift, -0.14, -0.4)
	_track(-0.08, 1.0, 0.06)
	swing_off(-2.62 - 0.16 * drift, -0.15 + 0.2 * loll, 0.3)
	_stream(Vector2(1.2 + 2.0 * drift, 5.0), 1.5)
	_mood = Mood.GASP


func win() -> void:
	# Both barrels: the biggest flex in the game.
	var pump := 0.5 + 0.5 * sin(clock * 7.0)
	hips(0.0, 0.55 + 0.03 * pump, 0.0, 1.45)
	dials[TOES] = 1.40
	dials[SPLAY] = 0.6
	near_foot(-0.36, 0.0, 0.05, 0.0)
	far_foot(0.36, 0.0, -0.05, 0.0)
	torso(-0.04, 0.0, 0.04 * sin(clock * 3.5))
	head(0.05 * sin(clock * 3.5), 1.35)
	swing_off(-1.75, -1.35 - 0.25 * pump, 0.1)
	swing_gun(1.75, 1.35 + 0.25 * pump, 0.1)
	_stream(Vector2(-2.0 + 3.0 * sin(clock * 9.0), 7.0))
	_mood = Mood.GLEE


func boast() -> void:
	# A bodybuilder's show: three poses, each snapped into and held until he shakes.
	var now := fposmod(since, FLEX)
	var which := int(since / FLEX)
	if which > 0:
		_flex((which - 1) % 3)
		var was := dials.duplicate()
		_flex(which % 3)
		var there := smoothstep(0.0, 0.11, now) + 0.12 * sin(PI * clampf((now - 0.08) / 0.16, 0.0, 1.0))
		for i: int in DIALS:
			dials[i] = lerpf(was[i], dials[i], there)
	else:
		_flex(0)
	var strain := smoothstep(0.25, 0.70, now)
	dials[SIDE] += 0.025 * strain * sin(clock * 44.0)
	dials[COCK] += 0.035 * strain * sin(clock * 38.0)
	_stream(Vector2(-2.0 + 3.0 * sin(clock * 9.0), 7.0))


func _flex(which: int) -> void:
	dials[TOES] = 1.40
	dials[SPLAY] = 0.6
	match which:
		0:
			# Both barrels.
			hips(0.0, 0.565, 0.0, 1.45)
			near_foot(-0.36, 0.0, 0.05)
			far_foot(0.36, 0.0, -0.05)
			torso(-0.04)
			head(0.0, 1.35)
			swing_off(-1.75, -1.55, 0.1)
			swing_gun(1.75, 1.55, 0.1)
			_mood = Mood.GLEE
		1:
			# The crab: fist against cannon, and everything else bulging.
			hips(0.0, 0.46, 0.0, 1.45)
			near_foot(-0.42, 0.0, 0.05)
			far_foot(0.42, 0.0, -0.05)
			torso(0.0)
			head(0.10, 1.35)
			swing_off(-0.85, 1.95, 0.30)
			swing_gun(0.85, -1.95, -0.30)
			_mood = Mood.GRIT
		_:
			# The archer, cannon at the sky.
			hips(-0.06, 0.52, -0.15, 1.30)
			near_foot(-0.46, 0.0, 0.05)
			far_foot(0.34, 0.0, -0.05)
			torso(-0.10)
			head(-0.10, 0.9)
			swing_off(-1.9, 4.25, 0.25)
			swing_gun(2.35, 0.05, 0.1)
			_mood = Mood.GLEE


func sulk() -> void:
	# On his bottom, kicking and hammering the ground, in floods of tears. It isn't FAIR.
	var beat := sin(clock * 13.0)
	var left := maxf(0.0, beat)
	var right := maxf(0.0, -beat)
	hips(0.0, 0.15 + 0.02 * absf(beat), -0.12, 1.30)
	dials[TOES] = 1.40
	dials[SPLAY] = 0.7
	near_foot(-0.42, 0.03 + 0.12 * right, 0.34, -1.1)
	far_foot(0.42, 0.03 + 0.12 * left, 0.28, -1.1)
	torso(-0.05, 0.1, 0.10 * beat)
	head(-0.18, 1.35, 0.14 * beat)
	swing_off(lerpf(-0.75, -2.55, left), lerpf(0.45, -0.30, left), 0.25)
	swing_gun(lerpf(0.75, 2.55, right), lerpf(-0.45, 0.30, right), 0.25)
	_stream(Vector2(-1.5, 3.0))
	_mood = Mood.WEEP


# The set tips toward the camera, and nods a beat behind the shoulders.
func carry() -> void:
	var seat := bones[HEAD]
	seat.basis = Basis(Vector3.BACK, _bob.x) * Basis(Vector3.RIGHT, TIP) * seat.basis
	seat.origin.y += _bob.y
	bones[HEAD] = seat


func fuss(dt: float) -> void:
	_lay(dt)
	_roll_arm()
	_turn_out(dt)
	_shake(dt)
	_feel()
	trails[0].stiff = 7.0
	trails[0].arc = -1.4
	breeze = Vector2(2.6 * _upright, 1.2)


# Lays the cannon: its barrel points exactly down the line of fire, and the elbow goes wherever
# it must for that line to pass close to where shots really leave.
func _lay(dt: float) -> void:
	_sure = move_toward(_sure, 1.0 if _steady else 0.0, dt / 0.08)
	_steady = false
	_tucked = move_toward(_tucked, _tuck, dt * 2.0)
	_tuck = 0.0
	var from := bones[ARM].origin
	var upper := bones[ARM].basis.y.normalized()
	var lower := bones[FORE].basis.y.normalized()
	if _sure > 0.0:
		var line := aim.rotated(dials[SPIN])
		var under := line.orthogonal()
		var off_line := Vector2(from.x, from.y - 0.5).dot(under)
		var steep := sin(aim.angle())
		var want := -0.25 + (0.39 if steep > 0 else -0.05) * steep
		var ball := inside(Vector3(aim.x, aim.y, 0) * CAUGHT - Vector3(0, SUNK, 0))
		if _stops:
			want = Vector2(ball.x, ball.y).dot(under)
		var sag := clampf(want - off_line, -0.94 * REACH, 0.94 * REACH)
		var out := 0.05
		var ahead := sqrt(maxf(0.0, REACH * REACH - sag * sag - out * out)) - 0.13 * jolt - _tucked * (1.0 - 0.6 * jolt)
		if _stops:
			# No further than the back of the shot.
			var gap := (Vector2(ball.x - from.x, ball.y - from.y + 0.5)).dot(line)
			ahead = clampf(gap - 0.54, -absf(ahead), absf(ahead))
		out = sqrt(maxf(0.0, REACH * REACH - sag * sag - ahead * ahead))
		var elbow := line * ahead + under * sag
		var sure := smoothstep(0.0, 1.0, _sure)
		upper = upper.slerp(Vector3(elbow.x, elbow.y, -out).normalized(), sure)
		lower = lower.slerp(Vector3(line.x * cos(TOE_IN), line.y * cos(TOE_IN), sin(TOE_IN)), sure)
	var flank := Vector3(lower.y, -lower.x, 0)
	flank = flank.normalized() if flank.length_squared() > 0.0001 else Vector3.DOWN
	var rear := (Quaternion(lower, upper) * flank).normalized()
	var joint := from + upper * REACH
	var mid := (upper + lower).normalized()
	var mid_side := (rear + flank).normalized()
	bones[ARM] = Transform3D(Basis(rear, upper, rear.cross(upper)), from)
	bones[ELBOW] = Transform3D(Basis(mid_side * minf(1.35, 1.0 / maxf(0.5, mid.dot(upper))), mid, mid_side.cross(mid)), joint)
	bones[FORE] = Transform3D(Basis(flank, lower, flank.cross(lower)), joint)
	bones[HAND] = Transform3D(bones[FORE].basis, joint + lower * fore)
	_stops = false
	# An empty cannon has thrown its front half away.
	var full := 1.0 if armed and not suit else 0.001
	bones[SLEEVE] = bones[FORE] * Transform3D(Basis.from_scale(Vector3.ONE * full), Vector3(0, -0.07 * jolt, 0))


# Rolls the free arm so the same side always faces the camera, however high he lifts it.
func _roll_arm() -> void:
	for bone: int in [OFF_ARM, OFF_ELBOW, OFF_FORE, OFF_HAND]:
		var limb := bones[bone].basis
		var side := limb.y.cross(Vector3.BACK)
		if side.length() > 0.2:
			side = side.normalized()
			bones[bone].basis = Basis(side * limb.x.length(), limb.y, side.cross(limb.y))


# Swings the near toe further to the camera and the far toe further to the aim.
func _turn_out(dt: float) -> void:
	_turnout = move_toward(_turnout, _splayed, dt * 5.0)
	_splayed = 0.0
	bones[FOOT].basis = Basis(Vector3.UP, -_turnout) * bones[FOOT].basis
	bones[FAR_FOOT].basis = Basis(Vector3.UP, _turnout) * bones[FAR_FOOT].basis


# The monitor bobs on its neck as the chest moves under it.
func _shake(dt: float) -> void:
	var seat := Vector2(bones[CHEST].origin.x, bones[CHEST].origin.y)
	var shift := seat - _seat
	_seat = seat
	if shift.length() > 0.2:
		shift = Vector2.ZERO
	_bobbing += (-_bob * 260.0 - _bobbing * 16.0) * dt
	_bobbing += Vector2(shift.x * 6.0, -shift.y * 0.8)
	_bob += _bobbing * dt
	_bob = Vector2(clampf(_bob.x, -0.3, 0.3), clampf(_bob.y, -0.03, 0.03))


# Shows one face and folds the rest away.
func _feel() -> void:
	var seat := bones[HEAD]
	var away := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), seat.origin)
	var masks := [GRIT, GASP, GLEE, GONE, WEEP]
	for i: int in masks.size():
		bones[masks[i]] = seat if _mood == i + 1 else away
	if _mood == Mood.SMILE:
		var lid := 0.12 if fposmod(clock, 3.1) < 0.11 else 1.0
		var line := SET.y + 0.040
		bones[FACE] = seat * Transform3D(Basis.from_scale(Vector3(1, lid, 1)), Vector3(0, line * (1.0 - lid), 0))
		bones[HAT] = seat
	else:
		bones[FACE] = away
		bones[HAT] = away
	_mood = Mood.SMILE


func pieces() -> PackedInt32Array:
	var owners := super()
	for bone: int in [GRIT, GASP, GLEE, GONE, WEEP]:
		owners[bone] = SKULL
	owners[SLEEVE] = GUN_FORE
	return owners


func alone(coiled: float, leaping: bool, dizzy: bool) -> void:
	_mood = Mood.GRIT if coiled > 0.0 or leaping else Mood.GASP if dizzy else Mood.SMILE


# Out cold.
func wreck() -> void:
	_mood = Mood.GONE
	_feel()


# X for eyes, whatever he's doing.
func rot() -> void:
	wreck()
