extends "res://game/view/crew/bro.gd"

# The Chosen Bro. He knows that none of this is real, so he never got dressed for it: a black bathrobe worn like a
# leather coat, duck pyjamas, bunny slippers, tiny sunglasses and a man bun. Nothing upsets him. He leans back from everything, with one palm up to tell it to stop.

const SKIRT := 22
const CUFF := 37
const SASH := 39
const EAR := 57

const SKIN := [Color("fdcd9a"), Color("eaa36e"), Color("b2684c")]
const HAIR := [Color("4d3a3c"), Color("2f2127"), Color("1b121d")]
const ROBE := [Color("504e66"), Color("333247"), Color("1e1d35")]
const FOLD := [Color("434158"), Color("2a293d"), Color("19182e")]
const EDGE := [Color("292840"), Color("1b1a2e"), Color("121124")]
const LINING := [Color("b2b6ca"), Color("858aa3"), Color("565b7e")]
const LAPEL := [Color("c6c9d8"), Color("9a9db5"), Color("666a90")]
const PYJAMA := [Color("9fc3e4"), Color("7ea5d0"), Color("5479b2")]
const DUCK := [Color("ffe04a"), Color("f6b42c"), Color("ba7530")]
const BEAK := [Color("ff8a2a"), Color("e2601c"), Color("9c3a2c")]
const FUR := [Color("ffffff"), Color("dfe3f4"), Color("a6add9")]
const PINK := [Color("ffb6c8"), Color("f2829f"), Color("b3527f")]
const GLASS := [Color("51486c"), Color("18132e"), Color("0d0a1c")]
const GLINT := [Color("cfe0ff"), Color("8fa9e6"), Color("6076b8")]
const STRAND := [Color("3c2c2f"), Color("23181e"), Color("140d17")]

# Five strips of cloth hang from the belt, this far round from straight ahead towards the camera. It's open in front.
const AROUND: Array[float] = [70.0, 122.0, 190.0, 278.0, 345.0]
const WIDE: Array[float] = [0.036, 0.052, 0.066, 0.076]
# Where they hang while he stands still: clear of the pyjama on this side, and like a curtain in the wind on the other.
const CALM: Array[Vector3] = [
	Vector3(0.20, -1, 0.28), Vector3(-0.05, -1, 0.37), Vector3(-0.33, -1, 0.27), Vector3(0.56, -1, -0.90), Vector3(1.30, -1, -1.19),
]
# And where they lie when he's flat on his back: spread out under him.
const SPREAD_OUT: Array[Vector3] = [
	Vector3(0.10, -1, 0.50), Vector3(-0.10, -1, 0.42), Vector3(-0.15, -1, 0), Vector3(-0.05, -1, -0.45), Vector3(0.10, -1, -0.75),
]
# How far the wind turns each of them round its own length, to show what's on the other side.
const TURNED: Array[float] = [0.0, 0.0, 0.0, 0.3, 0.65]
const FALLS: Array[float] = [0.010, 0.014, 0.018, 0.022]

# He never hurries. Only his feet do.
const SHUFFLE := [
	Vector4(0, 0.29, 0, -0.25), Vector4(0.15, -0.02, 0, 0), Vector4(0.30, -0.33, 0.02, 0.75),
	Vector4(0.45, -0.38, 0.22, 1.30), Vector4(0.65, -0.02, 0.25, 0.70), Vector4(0.85, 0.31, 0.15, -0.15),
]
# Running away from us, on the canyon that lies, his robe would hide both feet. So each heel kicks up high, and the robe
# hangs shorter by this much and swings this far to the other side.
const KICKS := [
	Vector4(0, 0.29, 0, -0.25), Vector4(0.15, -0.02, 0, 0), Vector4(0.30, -0.35, 0.04, 0.85),
	Vector4(0.45, -0.42, 0.36, 1.75), Vector4(0.65, -0.04, 0.32, 1.00), Vector4(0.85, 0.30, 0.16, -0.15),
]
const HITCH := 0.26
const SWAY := 0.50

var _tails: Array[Trail] = []
# How far each ear of his slippers is bent back and how fast it's going, and where the slippers were.
var _flop := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
# How far his glasses have slipped: round his nose, and down.
var askew := Vector2.ZERO
var _soles := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])


func _init() -> void:
	mitt = SKIN
	super()
	stands = 0.665
	leans = -0.15
	neck.y = 0.208
	gait = 2.05
	eye_at = Vector3(0.068, 0.087, 0.026)
	brow_at = Vector3(0.079, 0.110, 0.027)
	skull_cuts = [
		[0.002, [Vector2(0.062, 0), Vector2(0.057, 0.017), Vector2(0.030, 0.033), Vector2(-0.005, 0.039), Vector2(-0.035, 0.034), Vector2(-0.050, 0.018), Vector2(-0.052, 0)]],
		[0.030, [Vector2(0.073, 0), Vector2(0.066, 0.022), Vector2(0.036, 0.045), Vector2(-0.004, 0.052), Vector2(-0.045, 0.046), Vector2(-0.066, 0.024), Vector2(-0.070, 0)]],
		[0.052, [Vector2(0.073, 0), Vector2(0.067, 0.026), Vector2(0.040, 0.052), Vector2(0.000, 0.058), Vector2(-0.048, 0.052), Vector2(-0.076, 0.028), Vector2(-0.080, 0)]],
		[0.078, [Vector2(0.072, 0), Vector2(0.067, 0.030), Vector2(0.046, 0.055), Vector2(0.002, 0.062), Vector2(-0.050, 0.058), Vector2(-0.084, 0.032), Vector2(-0.090, 0)]],
		[0.094, [Vector2(0.067, 0), Vector2(0.062, 0.030), Vector2(0.046, 0.054), Vector2(0.002, 0.063), Vector2(-0.052, 0.060), Vector2(-0.088, 0.034), Vector2(-0.094, 0)]],
		[0.112, [Vector2(0.075, 0), Vector2(0.069, 0.030), Vector2(0.048, 0.054), Vector2(0.000, 0.063), Vector2(-0.052, 0.060), Vector2(-0.088, 0.034), Vector2(-0.094, 0)]],
		[0.150, [Vector2(0.063, 0), Vector2(0.057, 0.028), Vector2(0.038, 0.048), Vector2(-0.004, 0.058), Vector2(-0.050, 0.054), Vector2(-0.080, 0.030), Vector2(-0.086, 0)]],
		[0.178, [Vector2(0.030, 0), Vector2(0.026, 0.016), Vector2(0.014, 0.030), Vector2(-0.010, 0.036), Vector2(-0.034, 0.032), Vector2(-0.052, 0.018), Vector2(-0.056, 0)]],
	]
	for i: int in AROUND.size():
		var way := deg_to_rad(AROUND[i])
		_tails.append(_hem(SKIRT + i * 3, 3, HIPS, Vector3(0.088 * cos(way), 0.040, 0.116 * sin(way)), CALM[i].normalized(), 0.170))
		_tails[i].stiff = 9.0 if i < 3 else 16.0
		_tails[i].flutter = 0.30 if i < 3 else 0.75
		_tails[i].buoy = 0.5
	for i: int in 2:
		_hem(CUFF + i, 1, FORE if i == 0 else OFF_FORE, Vector3(0.106, 0.116, 0), Vector3(0.6, 0.6, 0), 0.125)
	_hem(SASH, 1, HIPS, Vector3(0.086, 0.030, 0.080), Vector3(0.2, -1, 0.1), 0.22).flutter = 0.6


# Something heavy that hangs from a bone and stays with it.
func _hem(first: int, links: int, rider: int, at: Vector3, way: Vector3, long: float) -> Trail:
	var made := Trail.new(first, links, rider, at, way, long)
	made.weight = 20.0
	made.drag = 5.5
	made.loose = false
	trails.append(made)
	return made


func pieces() -> PackedInt32Array:
	var owners := super()
	for i: int in 4:
		owners[EAR + i] = CALF if i < 2 else FAR_CALF
	return owners


# --- What he looks like --------------------------------------------------------------------------


func build_mesh() -> ArrayMesh:
	var kit := mould(1)
	_trousers(kit)
	_slipper(kit, FOOT, EAR)
	_slipper(kit, FAR_FOOT, EAR + 2)
	_robe(kit)
	_panels(kit)
	_belt(kit)
	_sleeve(kit, ARM, CUFF)
	_sleeve(kit, OFF_ARM, CUFF + 1)
	_open_hand(kit, SPREAD, SKIN, -1.0, 1.20)
	_open_hand(kit, SPREAD + 1, SKIN, 1.0, 1.20)
	_looks(kit)
	stumps(kit, 0.044, 0.070, 0.046, 0.036, 0.062, 0.046)
	return kit.build()


# Cloth with a right side and a lining. The corners are (bone, spot on it).
func _cloth(kit: Facet, a: Array, b: Array, c: Array, outside := ROBE, inside := LINING) -> void:
	kit.paint(outside)
	kit.tri(a[1], b[1], c[1], a[0], b[0], c[0])
	kit.paint(inside)
	kit.tri(a[1], c[1], b[1], a[0], c[0], b[0])


# The upper half hangs open over a bare chest that he's rather proud of.
func _robe(kit: Facet) -> void:
	var rings := []
	for cut: Array in [
		[HIPS, 0.030, 0.066, 0.072, 0.078, 0.102, 0.002], [WAIST, 0.000, 0.064, 0.070, 0.070, 0.098, 0.008],
		[WAIST, 0.065, 0.074, 0.082, 0.078, 0.114, 0.024], [CHEST, 0.036, 0.084, 0.094, 0.086, 0.136, 0.038],
		[CHEST, 0.052, 0.101, 0.103, 0.088, 0.142, 0.042], [CHEST, 0.105, 0.086, 0.090, 0.088, 0.146, 0.052],
		[CHEST, 0.145, 0.052, 0.060, 0.074, 0.100, 0.050], [CHEST, 0.172, 0.038, 0.048, 0.064, 0.060, 0.040],
	]:
		var f: float = cut[2]
		var r: float = cut[3]
		var b: float = cut[4]
		var s: float = cut[5]
		var v: float = cut[6] * 1.15
		# It laps over towards the camera, so that's where it's open lower down.
		var skew := lerpf(0.040, 0.012, smoothstep(0.0, 6.0, rings.size()))
		var ring := []
		var last: bool = cut[1] > 0.17
		for at: Vector2 in _mirrored([
			Vector2(f, 0), Vector2(f - 0.004, v), Vector2(r + 0.014, v + 0.005), Vector2(r + 0.004, v + 0.058),
			Vector2(r * 0.55, s * 0.90), Vector2(-0.010, s), Vector2(-b * 0.72, s * 0.80), Vector2(-b, 0)]):
			# The collar stands up at the back.
			ring.append(Vector3(at.x, cut[1] + (0.034 * (r - at.x) / (r + b) if last else 0.0), at.y + skew * clampf(at.x / r, 0.0, 1.0)))
		rings.append(Facet.Ring.new(cut[0], PackedVector3Array(ring)))
	kit.around = _twice([SKIN, LINING, LAPEL, ROBE, FOLD, ROBE, FOLD])
	kit.paint(ROBE)
	kit.skin(rings, false, false)
	kit.around = []


func _panels(kit: Facet) -> void:
	var columns := []
	for i: int in AROUND.size():
		for edge: int in [1, 0, -1]:
			# On the far side one half flies above the other.
			var lap := 1.6 if i == 4 else 1.4 if i == 3 and edge < 0 else 1.0
			# Under the belt the two front edges lie on top of each other. From there on down it falls open.
			var shut := [0.050, 0.022, 0.0, 0.0] if i == 0 and edge > 0 else [0.062, 0.030, 0.0, 0.0] if i == 4 and edge < 0 else [0.0, 0.0, 0.0, 0.0]
			var column := []
			for row: int in 4:
				var over: float = shut[row]
				var fall := FALLS[row] * absi(edge) + over * 0.6
				column.append([SKIRT + i * 3 + mini(row, 2), Vector3(-fall, _tails[i].link if row == 3 else 0.0, WIDE[row] * edge * lerpf(1.0, lap, row / 3.0) + over * edge)])
			columns.append(column)
	for i: int in columns.size() - 1:
		if i == 11:
			continue
		# Between two strips the cloth falls into a fold.
		var outside: Array = FOLD if i % 3 == 2 else ROBE
		for row: int in 3:
			_cloth(kit, columns[i][row + 1], columns[i][row], columns[i + 1][row], outside)
			_cloth(kit, columns[i][row + 1], columns[i + 1][row], columns[i + 1][row + 1], outside)


func _belt(kit: Facet) -> void:
	kit.paint(EDGE)
	kit.on(HIPS)
	kit.skin([kit.ring(0.020, 0.094, 0.100, 0.124, 10), kit.ring(0.066, 0.086, 0.092, 0.118, 10)])
	kit.paint(FOLD)
	kit.on(HIPS, Vector3(0.082, 0.042, 0.076), Vector3(0, -0.7, 0))
	kit.box(Vector3(0.032, 0.046, 0.042))
	kit.on(HIPS, Vector3(0.098, 0.060, 0.036), Vector3(0.5, -0.4, 0))
	kit.box(Vector3(0.018, 0.042, 0.062), Vector2(0.8, 0.7))
	kit.on(HIPS, Vector3(0.062, 0.060, 0.118), Vector3(-0.5, -1.0, 0))
	kit.box(Vector3(0.018, 0.042, 0.062), Vector2(0.8, 0.7))
	kit.on(SASH, Vector3(0.006, 0.110, 0.020), Vector3(0.10, 0, 0))
	kit.box(Vector3(0.011, 0.220, 0.036), Vector2(1, 1.2))
	kit.on(SASH, Vector3(-0.006, 0.085, -0.022), Vector3(-0.16, 0, 0))
	kit.box(Vector3(0.011, 0.170, 0.036), Vector2(1, 1.2))


# Sleeves like a wizard's. The corner of each opening hangs down wherever that is just then.
func _sleeve(kit: Facet, limb: int, corner: int) -> void:
	kit.paint(ROBE)
	kit.skin(rows(kit, limb, [
		Vector4(-0.052, 0.030, 0.030, 0.030), Vector4(-0.032, 0.056, 0.054, 0.055), Vector4(0.020, 0.064, 0.062, 0.061),
		Vector4(0.110, 0.058, 0.058, 0.056), Vector4(0.185, 0.062, 0.058, 0.060),
	], 8, PI / 8) + rows(kit, limb + 1, [Vector4(0, 0.070, 0.056, 0.062)], 8, PI / 8) + rows(kit, limb + 2, [
		Vector4(0.040, 0.086, 0.056, 0.068), Vector4(0.118, 0.120, 0.060, 0.082),
	], 8, PI / 8), true, false)
	kit.paint(LAPEL)
	kit.skin(rows(kit, limb + 2, [Vector4(0.112, 0.121, 0.063, 0.084), Vector4(0.136, 0.131, 0.065, 0.089)], 8, PI / 8), false, false)
	kit.paint(LINING)
	kit.skin(rows(kit, limb + 2, [Vector4(0.136, 0.131, 0.065, 0.089), Vector4(0.070, 0.082, 0.046, 0.058)], 8, PI / 8), false, true)
	var back := [limb + 2, Vector3(0.084, 0.040, 0)]
	var near := [limb + 2, Vector3(0.120, 0.134, 0.040)]
	var far := [limb + 2, Vector3(0.120, 0.134, -0.040)]
	var tips := [[corner, Vector3(0, 0.125, 0.026)], [corner, Vector3(0, 0.125, -0.026)]]
	_cloth(kit, near, back, tips[0])
	_cloth(kit, back, far, tips[1])
	_cloth(kit, back, tips[1], tips[0])
	kit.paint(SKIN)
	kit.skin(rows(kit, limb + 2, [Vector4(0.060, 0.036, 0.034, 0.034), Vector4(0.115, 0.034, 0.032, 0.032), Vector4(fore - 0.010, 0.026, 0.024, 0.026)], 7, 0.2))
	_grasp(kit, limb + 3, SKIN, 1.20)


func _trousers(kit: Facet) -> void:
	kit.paint(PYJAMA)
	kit.on(HIPS)
	kit.skin([kit.ring(-0.066, 0.052, 0.064, 0.074, 8, PI / 8), kit.ring(-0.010, 0.064, 0.074, 0.096, 8, PI / 8), kit.ring(0.034, 0.062, 0.070, 0.094, 8, PI / 8)])
	for limb: int in [THIGH, FAR_THIGH]:
		kit.paint(PYJAMA)
		var rings := rows(kit, limb, [
			Vector4(-0.030, 0.058, 0.062, 0.056), Vector4(0.050, 0.070, 0.074, 0.066), Vector4(0.180, 0.073, 0.073, 0.071), Vector4(0.295, 0.067, 0.066, 0.066),
		], 6, 0) + rows(kit, limb + 1, [Vector4(0, 0.068, 0.064, 0.066)], 6, 0) + rows(kit, limb + 2, [
			Vector4(0.045, 0.067, 0.067, 0.066), Vector4(0.140, 0.068, 0.070, 0.068),
		], 6, 0)
		# Somebody has walked on this hem.
		var hem := PackedVector3Array()
		for i: int in 12:
			var way := TAU * i / 12.0
			hem.append(Vector3(0.074 * cos(way), [0.228, 0.248, 0.222, 0.240, 0.216, 0.252][i % 6], 0.073 * sin(way)))
		kit.skin(rings, true, false)
		var last: Facet.Ring = rings[-1]
		for i: int in 6:
			var from: Vector3 = last.at[i]
			var to: Vector3 = last.at[(i + 1) % 6]
			var bone := limb + 2
			_ragged(kit, bone, from, to, hem[i * 2], hem[i * 2 + 1], hem[(i * 2 + 2) % 12])
		kit.paint(SKIN)
		kit.skin(rows(kit, limb + 2, [Vector4(0.170, 0.034, 0.037, 0.034), Vector4(shin - 0.004, 0.027, 0.031, 0.027)], 6, 0))
		# On the sides that show: straight out, and halfway to the front.
		for spot: Array in [
			[0, 0.080, -90.0, 0.068, 0.2], [0, 0.210, -90.0, 0.062, -0.3], [0, 0.140, -30.0, 0.066, -0.2], [0, 0.265, -30.0, 0.060, 0.3],
			[2, 0.070, -90.0, 0.058, 0.3], [2, 0.175, -90.0, 0.061, -0.2], [2, 0.040, -30.0, 0.059, 0.1], [2, 0.125, -30.0, 0.060, -0.3],
			[0, 0.090, 30.0, 0.069, 0.2], [0, 0.215, 30.0, 0.062, -0.2], [2, 0.100, 30.0, 0.059, 0.2], [2, 0.190, 30.0, 0.062, -0.1],
			[0, 0.150, -150.0, 0.066, 0.2], [2, 0.120, -150.0, 0.060, -0.2],
		]:
			_duck(kit, limb + spot[0], spot[1], deg_to_rad(spot[2]), spot[3], spot[4])


# The last bit of a trouser leg, down to an edge with a corner in it.
static func _ragged(kit: Facet, bone: int, from: Vector3, to: Vector3, low: Vector3, dip: Vector3, end: Vector3) -> void:
	for cut: Array in [[from, low, dip], [from, dip, to], [to, dip, end]]:
		kit.tri(cut[0], cut[1], cut[2], bone, bone, bone)


# A duck, swimming ahead. Flat on the cloth, "out" from the middle of the leg.
func _duck(kit: Facet, bone: int, down: float, way: float, out: float, tilt: float) -> void:
	var ahead := Vector3(-sin(way), 0, cos(way))
	var away := Vector3(cos(way), 0, sin(way))
	kit.bare = true
	kit.petty = true
	for part: Array in [
		[DUCK, 0.003, [Vector2(-0.016, -0.014), Vector2(0.010, -0.016), Vector2(0.021, -0.004), Vector2(0.010, 0.006), Vector2(-0.010, 0.002), Vector2(-0.026, 0.007)]],
		[DUCK, 0.004, [Vector2(0.004, 0.003), Vector2(0.020, 0.001), Vector2(0.023, 0.018), Vector2(0.008, 0.021)]],
		[BEAK, 0.004, [Vector2(0.021, 0.005), Vector2(0.035, 0.008), Vector2(0.022, 0.015)]],
		[PUPIL, 0.005, [Vector2(0.012, 0.010), Vector2(0.018, 0.010), Vector2(0.015, 0.017)]],
	]:
		kit.paint(part[0])
		var spots: Array[Vector3] = []
		for corner: Vector2 in part[2]:
			var at := corner.rotated(tilt) * 1.15
			spots.append(away * (out + part[1]) + ahead * at.x + Vector3(0, down - at.y, 0))
		for i: int in range(1, spots.size() - 1):
			kit.tri(spots[0], spots[i], spots[i + 1], bone, bone, bone)
	kit.bare = false
	kit.petty = false


# They were a present. The ears have a life of their own.
func _slipper(kit: Facet, foot: int, ear: int) -> void:
	kit.paint(FUR)
	kit.on(foot)
	var rings := []
	for cut: Array in [
		[-0.055, 0.146, 0.062, 0.060], [-0.036, 0.170, 0.078, 0.076], [0.000, 0.172, 0.080, 0.078],
		[0.034, 0.142, 0.066, 0.062], [0.058, 0.092, 0.040, 0.034],
	]:
		var f: float = cut[1]
		var b: float = cut[2]
		var s: float = cut[3]
		rings.append(kit.outline(cut[0], _mirrored([
			Vector2(f, 0), Vector2(f - 0.020, s * 0.62), Vector2(f * 0.50, s), Vector2(-0.010, s * 0.90), Vector2(-b * 0.80, s * 0.60), Vector2(-b, 0)])))
	kit.skin(rings)
	for i: int in 8:
		var way := 0.75 + (TAU - 1.5) * i / 7.0
		var out := Vector3(cos(way), 0.2, sin(way))
		var at := Vector3(0.046 + 0.108 * cos(way), [-0.034, 0.006, -0.018][i % 3], 0.066 * sin(way))
		var aside := Vector3(-sin(way), 0, cos(way)) * 0.022
		kit.hull([at + aside, at - aside, at + Vector3(0, 0.028, 0), at + out * 0.034])
	for side: float in [1.0, -1.0]:
		var bone := ear + (0 if side > 0.0 else 1)
		var turn := PI / 2 - 0.65 * side
		kit.paint(FUR)
		kit.on(bone, Vector3.ZERO, Vector3(0, turn, 0))
		kit.plate(PackedVector2Array([
			Vector2(-0.016, 0), Vector2(0.016, 0), Vector2(0.029, 0.055), Vector2(0.022, 0.112), Vector2(0.002, 0.140), Vector2(-0.018, 0.114), Vector2(-0.028, 0.055)]), 0.022)
		kit.bare = true
		kit.paint(PINK)
		kit.on(bone, Vector3(sin(turn), 0, cos(turn)) * 0.0125, Vector3(0, turn, 0))
		kit.plate(PackedVector2Array([Vector2(-0.007, 0.014), Vector2(0.007, 0.014), Vector2(0.016, 0.056), Vector2(0.010, 0.104), Vector2(-0.008, 0.106), Vector2(-0.015, 0.056)]), 0.004)
		_dot(kit, foot, PUPIL, Vector3(0.152, 0.020, 0.034 * side), Vector2(0.012, 0.015))
		_dot(kit, foot, FUR, Vector3(0.160, 0.026, 0.034 * side + 0.003), Vector2(0.004, 0.004))
		_dot(kit, foot, PINK, Vector3(0.150, -0.014, 0.054 * side), Vector2(0.015, 0.011))
		kit.bare = false
	kit.bare = true
	_dot(kit, foot, PINK, Vector3(0.175, 0.002, 0), Vector2(0.011, 0.009))
	kit.paint(PUPIL)
	for side: float in [1.0, -1.0]:
		kit.on(foot, Vector3(0.171, -0.020, 0.010 * side), Vector3(-0.6 * side, 0, 0))
		kit.box(Vector3(0.008, 0.0065, 0.024))
	kit.bare = false


# A round spot on the front of a slipper.
static func _dot(kit: Facet, foot: int, swatch: Array, at: Vector3, size: Vector2) -> void:
	kit.paint(swatch)
	kit.on(foot, at, Vector3(0, -atan2(at.z, 0.09), 0) + Vector3(0, 0, 0.22))
	kit.bare = true
	for i: int in range(1, 5):
		var fan: Array[Vector3] = []
		for k: int in [0, i, i + 1]:
			fan.append(Vector3(0, sin(TAU * k / 6.0) * size.y, -cos(TAU * k / 6.0) * size.x))
		kit.facet(fan[0], fan[1], fan[2])


func _looks(kit: Facet) -> void:
	_neck(kit, SKIN, 0.046)
	_head_skin(kit, [[SKIN, SKIN, SKIN, SKIN, SKIN, HAIR]])
	_ears(kit, SKIN, 1.25)
	_nose(kit, SKIN, 1.3)
	_eyes(kit, SKIN, PUPIL)
	_brows(kit, HAIR, Vector3(0.014, 0.012, 0.044))
	_mouths(kit, 0.036, 0.78)
	_combed(kit)
	# A mustache like two strokes of a pen, and a beard that ends in a point.
	kit.paint(HAIR)
	_mark(kit, HEAD, [Vector2(-0.036, 0.034), Vector2(-0.024, 0.052), Vector2(0, 0.059), Vector2(0, 0.047), Vector2(-0.022, 0.038)], 0.006)
	_mark(kit, HEAD, [Vector2(0.022, 0.038), Vector2(0, 0.047), Vector2(0, 0.059), Vector2(0.024, 0.052), Vector2(0.036, 0.034)], 0.006)
	_mark(kit, HEAD, [Vector2(-0.032, 0.008), Vector2(-0.036, 0.036), Vector2(-0.025, 0.038), Vector2(-0.018, 0.010)], 0.005)
	_mark(kit, HEAD, [Vector2(0.018, 0.010), Vector2(0.025, 0.038), Vector2(0.036, 0.036), Vector2(0.032, 0.008)], 0.005)
	kit.on(HEAD)
	kit.hull([
		Vector3(0.076, 0.024, 0.018), Vector3(0.076, 0.024, -0.018), Vector3(0.086, 0.020, 0), Vector3(0.050, 0.004, 0.032),
		Vector3(0.050, 0.004, -0.032), Vector3(0.108, -0.032, 0), Vector3(0.060, -0.016, 0),
	])
	# The bun, tied high, and the hair that didn't want to be in it.
	kit.on(HEAD, Vector3(-0.092, 0.200, 0), Vector3(0, 0, 0.6))
	kit.boulder(Vector3(0.048, 0.042, 0.046), 0.10)
	for hair: Array in [
		[Vector3(-0.120, 0.222, 0.012), Vector3(0.2, 0, 0.7), 0.034], [Vector3(-0.134, 0.194, -0.006), Vector3(-0.2, 0, 1.5), 0.030],
		[Vector3(-0.070, 0.034, 0.024), Vector3(0, 0, 2.6), 0.050],
		[Vector3(-0.070, 0.040, -0.014), Vector3(0, 0, 2.3), 0.050],
	]:
		kit.on(HEAD, hair[0], hair[1])
		kit.spike(kit.ring(0, 0.012, 0.012, 0.012, 3), Vector3(0.004, hair[2], 0))
	# Sunglasses that hide nothing. They ride the face, so that he can lose them.
	for side: float in [1.0, -1.0]:
		kit.paint(GLASS)
		kit.on(FACE, Vector3(0.087, eye_at.y - 0.008, 0.029 * side), Vector3(0, -0.30 * side, 0))
		kit.box(Vector3(0.011, 0.031, 0.051), Vector2(1, 1.14))
		kit.on(FACE, Vector3(0.038, eye_at.y + 0.003, 0.067 * side), Vector3(0, 0.10 * side, 0))
		kit.box(Vector3(0.090, 0.008, 0.007))
		kit.bare = true
		kit.paint(GLINT)
		kit.on(FACE, Vector3(0.0935, eye_at.y - 0.006, 0.026 * side + 0.004), Vector3(0, -0.30 * side, 0))
		kit.quad(Vector3(0, -0.007, 0.002), Vector3(0, -0.007, -0.006), Vector3(0, 0.008, -0.013), Vector3(0, 0.008, -0.005))
		kit.bare = false
	kit.paint(GLASS)
	kit.on(FACE, Vector3(0.091, eye_at.y + 0.001, 0))
	kit.box(Vector3(0.009, 0.008, 0.020))


# Hair pulled back into the knot. The line where it starts runs from the middle of the forehead round the ear to the nape.
func _combed(kit: Facet) -> void:
	var middle := Vector3(-0.008, 0.095, 0)
	var knot := (Vector3(-0.078, 0.176, 0) - middle).normalized()
	var strands := []
	for from: Vector3 in [
		Vector3(0.066, 0.140, 0), Vector3(0.056, 0.152, 0.026), Vector3(0.040, 0.122, 0.052), Vector3(0.024, 0.056, 0.060), Vector3(0.004, 0.060, 0.064),
		Vector3(-0.006, 0.112, 0.064), Vector3(-0.044, 0.066, 0.062), Vector3(-0.064, 0.012, 0.036), Vector3(-0.074, 0.006, 0),
	]:
		var way := (from - middle).normalized()
		var strand := []
		for step: Vector2 in [Vector2(0, -0.003), Vector2(0.06, 0.007), Vector2(0.32, 0.014), Vector2(0.64, 0.015), Vector2(1, 0.008)]:
			strand.append(_scalp(way.slerp(knot, step.x), step.y))
		strands.append(strand)
	kit.on(HEAD)
	for i: int in strands.size() - 1:
		kit.paint(HAIR if i % 2 == 0 else STRAND)
		for k: int in 4:
			for side: int in [1, -1]:
				var flip := Vector3(1, 1, side)
				var a: Vector3 = strands[i][k] * flip
				var b: Vector3 = strands[i][k + 1] * flip
				var c: Vector3 = strands[i + 1][k + 1] * flip
				var d: Vector3 = strands[i + 1][k] * flip
				if side > 0:
					kit.quad(a, b, c, d)
				else:
					kit.quad(d, c, b, a)


# --- What moves by itself ------------------------------------------------------------------------


# How much of his back he shows us.
func _away() -> float:
	return maxf(0.0, -sin(bearing))


# The skirt follows the hips and makes room for a thigh that comes up. In a hurry all of it flies behind him.
func carry() -> void:
	var back := bones[HIPS].basis.inverse()
	var near := (back * bones[THIGH].basis.y).normalized()
	var far := (back * bones[FAR_THIGH].basis.y).normalized()
	var rush := clampf(absf(speed) / 5.0 + absf(rise) / 8.0, 0.0, 1.0)
	var away := rush * _away()
	var sway := SWAY * away * cos(TAU * stride * signf(speed))
	for i: int in _tails.size():
		_tails[i].link = 0.170 * (1.0 - HITCH * away)
		_tails[i].face = deg_to_rad(AROUND[i]) + dials[YAW] + TURNED[i] * (1.0 - rush)
		var knee := near if i < 2 else far
		if i == 2:
			knee = near if near.x < far.x else far
		var ahead := knee.x if i != 2 else -knee.x
		var calm := CALM[i].lerp(Vector3(-0.30, -1, CALM[i].z * 0.6), rush).lerp(SPREAD_OUT[i], laid)
		calm.z += sway
		_tails[i].rest = calm.normalized().lerp(knee, 0.6 * clampf(ahead, 0.0, 1.0) * (1.0 - laid)).normalized()
		_tails[i].arc = 0.0 if i < 3 else 1.2 * (1.0 - laid)


func drape(stage: Transform3D) -> void:
	_sew()
	for i: int in _tails.size():
		if i < 3:
			_keep_off(_tails[i], stage, THIGH)
		if i > 1:
			_keep_off(_tails[i], stage, FAR_THIGH)
	super(stage)


# The strips are sewn together, so none of them flies off by itself. Only between the last two is the robe open.
func _sew() -> void:
	for i: int in 3:
		for k: int in range(1, 4):
			var line := _tails[i + 1].spots[k] - _tails[i].spots[k]
			var much := line.length() - (0.12 + 0.045 * k)
			if much > 0.0:
				var by := line.normalized() * much * 0.5
				_tails[i].spots[k] += by
				_tails[i + 1].spots[k] -= by


# Cloth lies on a leg and doesn't go through it.
func _keep_off(tail: Trail, stage: Transform3D, leg: int) -> void:
	var from := stage * bones[leg].origin
	var knee := stage * bones[leg + 1].origin
	var to := stage * bones[leg + 3].origin
	for i: int in range(1, 4):
		var spot := tail.spots[i]
		for part: int in 2:
			var a := from if part == 0 else knee
			var line := (knee if part == 0 else to) - a
			var on := a + line * clampf((spot - a).dot(line) / maxf(0.0001, line.length_squared()), 0.0, 1.0)
			var gap := (spot - on).length()
			var least := 0.108 if part == 0 else 0.092
			if gap < least and gap > 0.0001:
				spot = on + (spot - on) * (least / gap)
		tail.spots[i] = spot


func fuss(dt: float) -> void:
	super(dt)
	breeze = Vector2(2.6, 1.0)
	_flop_ears(dt)
	var level := Vector3(0, eye_at.y, 0)
	var turn := Basis(Vector3.RIGHT, askew.x)
	bones[FACE] = bones[HEAD] * Transform3D(turn, level - turn * level + Vector3(0.010, -1, 0) * askew.y)
	askew = Vector2.ZERO


# Even dead he's still wearing them.
func rot() -> void:
	super()
	var level := Vector3(0, eye_at.y, 0)
	var turn := Basis(Vector3.RIGHT, 0.45)
	bones[FACE] = bones[HEAD] * Transform3D(turn, level - turn * level + Vector3(0.006, -0.022, 0))


# A sleeve goes with its arm wherever that turns up.
func lone(from: Vector3, stem: Vector3, way: Vector3, big: float) -> void:
	super(from, stem, way, big)
	var limb := _punching()
	var hang := (-0.55 * way + Vector3(0, -0.45, 0)).normalized()
	var across := hang.cross(Vector3.BACK).normalized()
	bones[CUFF + (0 if limb == ARM else 1)] = Transform3D(
		Basis(across, hang, across.cross(hang)) * big, bones[limb + 2] * Vector3(0.106, 0.116, 0))


func _flop_ears(dt: float) -> void:
	for i: int in 2:
		var foot := bones[FOOT if i == 0 else FAR_FOOT]
		var way := foot.basis.inverse() * (foot.origin - _soles[i]) / maxf(dt, 0.0001)
		_soles[i] = foot.origin
		for k: int in 2:
			var at := i * 2 + k
			var bent := _flop[at]
			var goal := 0.10 + 0.05 * k + clampf((way.x + speed * 0.35) * 0.10, -0.7, 1.1)
			bent.y += ((goal - bent.x) * 260.0 - bent.y * 13.0) * minf(dt, 0.03)
			bent.x = clampf(bent.x + bent.y * minf(dt, 0.03), -1.0, 1.5)
			_flop[at] = bent
			bones[EAR + at] = foot * Transform3D(Basis.from_euler(Vector3((0.20 if k == 0 else -0.20), 0, bent.x)), Vector3(0.068, 0.036, 0.036 if k == 0 else -0.036))

# --- How he moves --------------------------------------------------------------------------------


# He stands there as if somebody else were being shot at. Every now and then his glasses need a push.
func idle() -> void:
	var breath := sin(clock * 1.7)
	var low := 1.0 - _has
	hips(-0.03 + 0.04 * low, 0.694 + 0.005 * breath - 0.040 * low, -0.09, 0.80)
	near_foot(-0.035 - 0.14 * low, 0, 0.070)
	far_foot(0.135 + 0.10 * low, 0, -0.030)
	dials[TOES] = 1.30
	torso(-0.03, 0.05)
	head(-0.30 - aim.angle() * 0.40, 0.85)
	_stop(Vector3(-0.10, -0.08, 0.12), along(Vector3(-0.10, 1, 0.08), 0.35), Vector3(0.17, 0.00, 0.02))
	var at := fmod(clock + 2.0, 7.0)
	if at > 5.6 and _has > 0.9:
		var push := smoothstep(5.6, 5.85, at) * (1.0 - smoothstep(6.6, 7.0, at))
		grab(FACE, Vector3(0.140, 0.010 + 0.012 * smoothstep(6.0, 6.2, at), 0.010), Vector3(0.5, -1, -0.2))
		dials[HOLD] = push
		dials[OPEN] *= 1.0 - push
		brows = Vector2.ONE * 0.006 * push


# The palm that tells it all to stop. With the sword gone it beckons, and the other hand waits behind his back.
func _stop(hand: Vector3, blade: Vector3, palm: Vector3) -> void:
	var low := 1.0 - _has
	var beckon := 0.05 * maxf(0.0, sin(clock * 6.0)) * low
	gun(hand.lerp(Vector3(-0.17, -0.27, 0.05), low), Vector3(-0.8, -0.8, 0.5).lerp(Vector3(-1, 0.1, 0.8), low))
	_point(blade)
	off(palm.lerp(Vector3(0.33 - beckon, 0.01 + beckon * 0.6, 0.00), low), Vector3(0.3, -1, -0.3))
	dials[OPEN] = 1.0
	shown = 1.3


# He throws like a crane: one knee up, and for as long as he waits he stands on the other leg, not quite steady.
func poise(footing: Footing) -> void:
	super(footing)
	if footing == Footing.STANDING:
		var sway := 0.03 * sin(clock * 5.0)
		hips(-0.08 + sway, 0.672, -0.14 + sway, 0.45)
		near_foot(-0.10, 0, 0.05)
		far_foot(0.22, 0.34, -0.06, 0.6)
		torso(-0.10 - sway, 0.0)


# For once something does surprise him, and his glasses jump. There are eyes behind them after all.
func robbed(t: float, push: float, to: Vector2) -> void:
	super(t, push, to)
	var up := (0.050 + 0.045 * sin(PI * minf(1.0, t / 0.4))) * (1.0 - smoothstep(0.34, 0.44, t))
	askew = Vector2(0.40 * (1.0 - smoothstep(0.50, 0.60, t)), -up)


# From the belt up he's leaning on a bar somewhere. From the belt down there's a fire.
func run() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var beat := cos(TAU * stride * way)
	hips(-0.03, 0.622 + 0.014 * cos(2.0 * TAU * (stride * way - 0.44)), -0.20 if way > 0.0 else 0.02, 0.42 - 0.08 * beat)
	var away := _away()
	var steps := SHUFFLE
	if away > 0.01:
		steps = []
		for i: int in KICKS.size():
			steps.append(SHUFFLE[i].lerp(KICKS[i], away))
	pace(steps, stride * way, 0.062 + 0.030 * away, -0.062 - 0.030 * away, 1.0 if way > 0.0 else 0.75)
	torso(-0.02, 0.05 * beat)
	head(-0.06 - aim.angle() * 0.40, 0.42)
	_stop(Vector3(-0.13, -0.15 + 0.01 * beat, 0.13), along(Vector3(-0.50, 1, 0.10), 0.3), Vector3(0.25, 0.03 + 0.01 * beat, -0.05))


# The crane, as seen on television.
func leap() -> void:
	var up := clampf(rise / 22.0, 0, 1)
	hips(0.0, 0.640, -0.12, 0.45)
	near_foot(0.10, lerpf(0.29, 0.36, up), 0.080, 0.85)
	far_foot(-0.08, lerpf(0.02, -0.03, up), -0.065, 1.15)
	torso(-0.06, 0.12)
	head(-0.10 - aim.angle() * 0.40, 0.45)
	arms(Vector3(-0.21, 0.17, 0.11), along(Vector3(-0.10, 1, 0.1), 0.35), Vector3(0.27, 0.16, -0.08), 1.0, Vector3(-0.5, -0.9, 0.5), Vector3(0.2, -1, -0.4), 0.0)


# He isn't falling. The floor's coming to him.
func fall() -> void:
	var sway := 0.015 * sin(clock * 5.0)
	hips(0.0, 0.640, -0.10, 0.45)
	near_foot(-0.04, 0.03, 0.078, 0.80)
	far_foot(0.13, 0.12, -0.065, 0.55)
	torso(-0.02, 0.10)
	head(0.10 - aim.angle() * 0.40, 0.45)
	arms(Vector3(-0.17, 0.07 + sway, 0.16), along(Vector3(-0.30, 1, 0.1), 0.35), Vector3(0.24, 0.02 - sway, -0.13), 1.0, Vector3(-0.5, -0.8, 0.8), Vector3(0.1, -1, -0.6), 0.0)


# Over backwards, stretched out, because it looks better.
func flip() -> void:
	var t := clampf(since / 0.34, 0, 1)
	var arch := sin(PI * t)
	dials[SPIN] = -TAU * smoothstep(0.0, 1.0, t)
	hips(0.0, 0.62, -0.10 - 0.22 * arch, 0.35)
	near_foot(-0.08 - 0.12 * arch, 0.05 + 0.10 * arch, 0.062, 1.2)
	far_foot(0.02 - 0.12 * arch, 0.14 + 0.08 * arch, -0.062, 1.2)
	torso(-0.22 * arch, 0.10)
	head(-0.25 * arch, 0.40)
	arms(Vector3(-0.12, 0.20, 0.18), Vector3(-0.6, 1, 0.3), Vector3(0.12, 0.24, -0.16), 1.0, Vector3(-0.3, 0, 1), Vector3(-0.3, 0, -1), 0.0)


# Limbo. It gets under anything.
func slide() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var shake := 0.01 * sin(clock * 30.0)
	hips(-0.08 * way, 0.370, -1.02 * way, 0.35)
	if way < 0:
		dials[TOES] = PI
	near_foot(0.18 * way, 0.0, 0.110)
	far_foot(0.40 * way, 0.0, -0.090, -0.10 * way)
	torso(-0.14 * way, 0.10)
	head(-0.55 * way - aim.angle() * 0.30, 0.55)
	# He holds the bar himself.
	arms(Vector3(-0.02 * way, 0.33 + shake, 0.12), along(Vector3(way, 0.04, 0.1), 0.3), Vector3(-0.20 * way, -0.10 - shake, -0.24), 1.0, Vector3(-0.8 * way, 0.2, 1), Vector3(-0.4, 0.4, -1), 0.0)
	brows = Vector2.ONE * 0.005


# Nobody keeps him down here. The sword stands beside him like a candle, well clear of his face.
func boast() -> void:
	var float_by := 0.022 * sin(clock * 1.9)
	hips(-0.02, 0.60 + float_by, -0.04, 0.80)
	near_foot(0.12, 0.36 + float_by, 0.050, 0.30)
	far_foot(0.02, 0.36 + float_by, 0.130, 0.30)
	dials[SPLAY] = 1.0
	dials[TOES] = 0.60
	torso(0.0, 0.10)
	head(-0.10, 0.62)
	arms(Vector3(-0.08, -0.10, 0.31), Vector3(-0.16, 1, 0.10), Vector3(0.14, -0.18, -0.16), 1.0, Vector3(-0.3, -0.9, 0.3), Vector3(-0.4, -0.6, -1), 0.0)
	drowsy = 0.75


func win() -> void:
	# A bow that says it was never close, and then the palm once more.
	var t := fmod(clock, 3.2)
	var bow := smoothstep(0.2, 0.7, t) * (1.0 - smoothstep(1.3, 1.9, t))
	hips(0.02 - 0.05 * bow, stands, leans + 0.55 * bow, 0.55)
	near_foot(-0.08, 0, 0.080)
	far_foot(0.10, 0, -0.075)
	dials[TOES] = 0.45
	torso(-0.05 + 0.35 * bow, 0.10)
	head(-0.10 + 0.55 * bow, 0.50)
	arms(Vector3(-0.07, -0.17, 0.14), Vector3(-0.10, 1, 0.08), Vector3(0.20, -0.02, 0.02).lerp(Vector3(0.10, -0.16, 0.12), bow), 1.0, Vector3(-0.8, -0.8, 0.5), Vector3(0.3, -1, -0.3), 0.0)
