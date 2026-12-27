extends "res://game/view/crew/bro.gd"

# The Chosen Bro. He knows that none of this is real, so none of it upsets him. He's all length: endless legs, a neck that
# doesn't stop and a tiny head with tiny black glasses, in a long black coat that stands open and spreads like two wings.
# One palm tells everything to stop. What doesn't stop he bends away from, much farther back than anybody can.

# Six strips of the coat with three links each, and what hangs from either sleeve.
const SKIRT := 22
const CUFF := 57

const SKIN := [Color("fdcd9a"), Color("eaa36e"), Color("b2684c")]
const HAIR := [Color("4b4666"), Color("282341"), Color("161229")]
const STRAND := [Color("3a3554"), Color("1f1a35"), Color("110e22")]
const COAT := [Color("5c5a7c"), Color("353453"), Color("1e1d36")]
const FOLD := [Color("4b4969"), Color("2b2a46"), Color("19182f")]
const LAPEL := [Color("716f98"), Color("474570"), Color("2b2a4b")]
const LINING := [Color("585a94"), Color("38396b"), Color("232447")]
const SHIRT := [Color("4a4868"), Color("292843"), Color("18172c")]
const CLOTH := [Color("504e71"), Color("2e2d4a"), Color("1b1a32")]
const LEATHER := [Color("474561"), Color("232139"), Color("131226")]
const SOLE := [Color("a3a1c2"), Color("6c6a92"), Color("434168")]
const STEEL := [Color("ffffff"), Color("c7d0ee"), Color("7d8abf")]
const GLASS := [Color("3f3858"), Color("120e24"), Color("0a0818")]
const GLINT := [Color("dbe8ff"), Color("93adea"), Color("6076b8")]

# How far round from straight ahead each strip hangs, towards the camera. The first three are the wing on this side, the
# others the one on the far side. The coat is open in front, and slit behind, so that both legs always show.
const AROUND: Array[float] = [50.0, 102.0, 158.0, 202.0, 258.0, 310.0]
const WIDE: Array[float] = [0.028, 0.050, 0.072, 0.092]
const FALLS: Array[float] = [0.008, 0.012, 0.016, 0.020]
# How much lower than the rest each corner of the hem is, from the front edge of a wing to the slit.
const HEM: Array[float] = [0.034, -0.006, 0.012, -0.018, 0.028, -0.014, 0.008, -0.020, 0.030]
const LINK := 0.190
# Which way they hang: while he stands still, when he comes down through the air, and when he's flat on his back.
const CALM: Array[Vector3] = [
	Vector3(0.34, -1, 0.72), Vector3(-0.06, -1, 0.86), Vector3(-0.42, -1, 0.24),
	Vector3(-0.42, -1, -0.24), Vector3(0.04, -1, -1.00), Vector3(0.52, -1, -0.98),
]
const FLYING: Array[Vector3] = [
	Vector3(0.30, -0.55, 1.00), Vector3(-0.15, -0.35, 1.10), Vector3(-0.80, -0.80, 0.45),
	Vector3(-0.80, -0.80, -0.45), Vector3(-0.10, -0.30, -1.20), Vector3(0.40, -0.45, -1.10),
]
const SPREAD_OUT: Array[Vector3] = [
	Vector3(0.10, -1, 0.60), Vector3(-0.08, -1, 0.45), Vector3(-0.14, -1, 0.15),
	Vector3(-0.14, -1, -0.15), Vector3(-0.08, -1, -0.45), Vector3(0.10, -1, -0.70),
]

# How far each strip turns the cloth's inside to the front while he stands still, in degrees.
const TURNED: Array[float] = [100.0, 40.0, 0.0, 0.0, -32.0, -88.0]
# Where the corner of a sleeve's opening hangs from.
const CORNER := Vector3(0.090, 0.112, 0)
# Running away from us, on the canyon that lies, his coat would hide both feet. So it hangs shorter by this much there and
# swings this far to the other side.
const HITCH := 0.26
const SWAY := 0.50

# Long steps, and no hurry above the belt. The second list is for running away from us, on the canyon that lies: each heel
# kicks up high there, where the coat doesn't hide it.
const STEPS := [
	Vector4(0, 0.32, 0, -0.30), Vector4(0.15, -0.02, 0, 0), Vector4(0.30, -0.38, 0.03, 0.80),
	Vector4(0.45, -0.42, 0.26, 1.35), Vector4(0.65, -0.02, 0.30, 0.75), Vector4(0.85, 0.34, 0.16, -0.20),
]
const KICKS := [
	Vector4(0, 0.31, 0, -0.25), Vector4(0.15, -0.02, 0, 0), Vector4(0.30, -0.37, 0.05, 0.90),
	Vector4(0.45, -0.44, 0.40, 1.80), Vector4(0.65, -0.04, 0.37, 1.00), Vector4(0.85, 0.32, 0.18, -0.15),
]

# Cuts through the coat above the belt: a bone, a height on it, how far it reaches forward, back and sideways, half of the
# gap in front, and how far the front corners stand up.
const SHELL := [
	[HIPS, 0.036, 0.080, 0.076, 0.102, 0.078, 0.0], [WAIST, 0.006, 0.080, 0.074, 0.102, 0.076, 0.0],
	[WAIST, 0.052, 0.086, 0.078, 0.116, 0.080, 0.0], [CHEST, 0.036, 0.092, 0.084, 0.132, 0.080, 0.0],
	[CHEST, 0.092, 0.090, 0.086, 0.136, 0.074, 0.0], [CHEST, 0.134, 0.066, 0.078, 0.108, 0.060, 0.0],
	[CHEST, 0.158, 0.044, 0.056, 0.062, 0.046, 0.0], [CHEST, 0.218, 0.060, 0.074, 0.094, 0.090, 0.036],
]

var _tails: Array[Trail] = []
# How far his glasses have slipped: round his nose, and down.
var askew := Vector2.ZERO


func _init() -> void:
	mitt = SKIN
	super()
	thigh = 0.382
	shin = 0.382
	loin = 0.060
	trunk = 0.085
	hip = 0.056
	neck.y = 0.284
	head_size = 0.86
	shoulder = Vector3(0, 0.135, 0.112)
	stands = 0.775
	stoops = 0.105
	leans = -0.10
	crouches = 0.685
	gait = 2.35
	eye_at = Vector3(0.055, 0.079, 0.021)
	brow_at = Vector3(0.065, 0.098, 0.022)
	# A long, narrow face with a lot of chin.
	skull_cuts = [
		[0.000, [Vector2(0.060, 0), Vector2(0.055, 0.015), Vector2(0.030, 0.027), Vector2(0.000, 0.032), Vector2(-0.024, 0.028), Vector2(-0.038, 0.014), Vector2(-0.040, 0)]],
		[0.015, [Vector2(0.067, 0), Vector2(0.061, 0.019), Vector2(0.035, 0.034), Vector2(0.000, 0.041), Vector2(-0.032, 0.036), Vector2(-0.050, 0.018), Vector2(-0.054, 0)]],
		[0.037, [Vector2(0.061, 0), Vector2(0.056, 0.021), Vector2(0.036, 0.037), Vector2(0.000, 0.045), Vector2(-0.036, 0.041), Vector2(-0.060, 0.022), Vector2(-0.066, 0)]],
		[0.062, [Vector2(0.060, 0), Vector2(0.056, 0.024), Vector2(0.040, 0.042), Vector2(0.002, 0.049), Vector2(-0.040, 0.046), Vector2(-0.068, 0.026), Vector2(-0.074, 0)]],
		[0.080, [Vector2(0.055, 0), Vector2(0.051, 0.025), Vector2(0.038, 0.043), Vector2(0.002, 0.050), Vector2(-0.042, 0.048), Vector2(-0.072, 0.028), Vector2(-0.078, 0)]],
		[0.097, [Vector2(0.062, 0), Vector2(0.057, 0.025), Vector2(0.040, 0.043), Vector2(0.000, 0.050), Vector2(-0.042, 0.048), Vector2(-0.072, 0.028), Vector2(-0.078, 0)]],
		[0.128, [Vector2(0.053, 0), Vector2(0.048, 0.023), Vector2(0.032, 0.038), Vector2(-0.004, 0.046), Vector2(-0.042, 0.043), Vector2(-0.066, 0.025), Vector2(-0.072, 0)]],
		[0.152, [Vector2(0.024, 0), Vector2(0.020, 0.013), Vector2(0.010, 0.024), Vector2(-0.012, 0.028), Vector2(-0.032, 0.025), Vector2(-0.046, 0.014), Vector2(-0.048, 0)]],
	]
	for i: int in AROUND.size():
		var way := deg_to_rad(AROUND[i])
		var edge := i % 3 == 2 if i < 3 else i % 3 == 0
		_tails.append(_hem(SKIRT + i * 3, 3, HIPS, Vector3(0.076 * cos(way), 0.046, 0.092 * sin(way)), CALM[i].normalized(), LINK))
		_tails[i].stiff = 9.0 if edge else 16.0
		_tails[i].flutter = 0.35
		_tails[i].buoy = 0.5
	for i: int in 2:
		_hem(CUFF + i, 1, FORE if i == 0 else OFF_FORE, CORNER, Vector3(0.6, 0.6, 0), 0.085)


# Something heavy that hangs from a bone and stays with it.
func _hem(first: int, links: int, rider: int, at: Vector3, way: Vector3, long: float) -> Trail:
	var made := Trail.new(first, links, rider, at, way, long)
	made.weight = 20.0
	made.drag = 5.5
	made.loose = false
	trails.append(made)
	return made


# --- What he looks like --------------------------------------------------------------------------


func build_mesh() -> ArrayMesh:
	var kit := mould(1)
	_trousers(kit)
	_buckled(kit, THIGH)
	_buckled(kit, FAR_THIGH)
	_shirt(kit)
	_coat(kit)
	_wings(kit)
	_sleeve(kit, ARM, CUFF)
	_sleeve(kit, OFF_ARM, CUFF + 1)
	_long_hand(kit, SPREAD, -1.0)
	_long_hand(kit, SPREAD + 1, 1.0)
	_looks(kit)
	stumps(kit, 0.034, 0.064, 0.044, 0.034, 0.050, 0.036)
	return kit.build()


# Cloth with a right side and a lining. The corners are (bone, spot on it).
func _cloth(kit: Facet, a: Array, b: Array, c: Array, outside := COAT, inside := LINING) -> void:
	kit.paint(outside)
	kit.tri(a[1], b[1], c[1], a[0], b[0], c[0])
	kit.paint(inside)
	kit.tri(a[1], c[1], b[1], a[0], c[0], b[0])


# A black shirt with a round collar over next to no chest, and a belt with a big square buckle.
func _shirt(kit: Facet) -> void:
	kit.paint(SHIRT)
	kit.skin(_cuts(kit, [
		[HIPS, 0.020, 0.054, 0.056, 0.078], [WAIST, 0.000, 0.052, 0.054, 0.074], [WAIST, 0.050, 0.060, 0.060, 0.086],
		[CHEST, 0.030, 0.074, 0.066, 0.104], [CHEST, 0.085, 0.070, 0.070, 0.110], [CHEST, 0.128, 0.048, 0.058, 0.084],
		[CHEST, 0.156, 0.038, 0.044, 0.042],
	], 0.96))
	kit.paint(LEATHER)
	kit.on(HIPS)
	kit.skin([kit.ring(0.014, 0.063, 0.065, 0.088, 10), kit.ring(0.056, 0.061, 0.063, 0.085, 10)])
	kit.paint(STEEL, 0.3)
	kit.on(HIPS, Vector3(0.066, 0.035, 0))
	kit.box(Vector3(0.012, 0.048, 0.056))
	kit.paint(LEATHER)
	kit.on(HIPS, Vector3(0.0715, 0.035, 0))
	kit.box(Vector3(0.004, 0.026, 0.034))
	kit.paint(STEEL, 0.3)
	kit.on(HIPS, Vector3(0.0735, 0.035, 0.008))
	kit.box(Vector3(0.004, 0.007, 0.030))


# Where the coat runs on one of those cuts: from its front edge on this side round the back to the other one.
static func _round(cut: Array) -> Array[Vector2]:
	var f: float = cut[2]
	var b: float = cut[3]
	var s: float = cut[4]
	var gap: float = cut[5]
	var half: Array[Vector2] = [
		Vector2(f, gap), Vector2(f * 0.86, lerpf(gap, s, 0.55)), Vector2(f * 0.42, s * 0.92),
		Vector2(-b * 0.20, s), Vector2(-b * 0.76, s * 0.74), Vector2(-b, 0),
	]
	for i: int in range(4, -1, -1):
		half.append(Vector2(half[i].x, -half[i].y))
	return half


# The coat above the belt. It's as thick as a finger, so it has an inside, and it ends in a collar that stands up.
func _coat(kit: Facet) -> void:
	var rings := []
	for i: int in SHELL.size() + 1:
		var cut: Array = SHELL[mini(i, SHELL.size() - 1)]
		var round_it := _round(cut)
		# The last one closes the rim.
		var inner := 0.90 if i < SHELL.size() else 0.98
		var spots := PackedVector3Array()
		for k: int in 22:
			var j := k if k < 11 else 21 - k
			var at := round_it[j] if k < 11 else round_it[j] * inner
			var rise: float = cut[6] * [1.0, 0.70, 0.22, 0.0, 0.05, 0.20][5 - absi(5 - j)]
			spots.append(Vector3(at.x, float(cut[1]) + rise, at.y))
		rings.append(Facet.Ring.new(cut[0], spots))
	var sides := [COAT, COAT, FOLD, COAT, COAT, COAT, COAT, FOLD, COAT, COAT, LAPEL]
	for i: int in 10:
		sides.append(LINING)
	sides.append(LAPEL)
	kit.around = sides
	kit.paint(COAT)
	kit.skin(rings, false, false)
	kit.around = []
	for side: float in [1.0, -1.0]:
		_lapel(kit, side, [Vector2(-0.030, 0.0), Vector2(-0.030, 0.10), Vector2(0.064, 1.10), Vector2(0.090, 0.62), Vector2(0.090, 0.0)])
		_lapel(kit, side, [Vector2(0.092, 0.0), Vector2(0.092, 0.60), Vector2(0.102, 1.20), Vector2(0.140, 0.90), Vector2(0.140, 0.0)])


# A flap folded back over his breast: corners as a height on his chest and how far round from the front edge, 1 being the
# first fold.
func _lapel(kit: Facet, side: float, shape: Array) -> void:
	var spots: Array[Vector3] = []
	for corner: Vector2 in shape:
		# The waist's cut, as seen from the chest.
		var heights := [SHELL[2][1] - trunk, SHELL[3][1], SHELL[4][1], SHELL[5][1]]
		var at := 0
		while at < 2 and heights[at + 1] < corner.x:
			at += 1
		var by := clampf((corner.x - heights[at]) / (heights[at + 1] - heights[at]), 0.0, 1.0)
		var low := _round(SHELL[2 + at])
		var high := _round(SHELL[3 + at])
		var k := int(corner.y)
		var spot := low[k].lerp(low[k + 1], corner.y - k).lerp(high[k].lerp(high[k + 1], corner.y - k), by)
		spots.append(Vector3(spot.x + 0.007, corner.x, (spot.y + 0.003) * side))
	kit.paint(LAPEL)
	kit.on(CHEST)
	for i: int in range(1, spots.size() - 1):
		if side > 0.0:
			kit.facet(spots[0], spots[i + 1], spots[i])
		else:
			kit.facet(spots[0], spots[i], spots[i + 1])


# From the belt down it's two wings. Between two strips the cloth falls into a fold.
func _wings(kit: Facet) -> void:
	for wing: int in 2:
		var columns := []
		for i: int in 3:
			for edge: int in [1, 0, -1]:
				var column := []
				var corner: float = HEM[columns.size() if wing == 0 else 8 - columns.size()]
				for row: int in 4:
					column.append([SKIRT + (wing * 3 + i) * 3 + mini(row, 2), Vector3(-FALLS[row] * absi(edge), LINK + corner if row == 3 else 0.0, WIDE[row] * edge)])
				columns.append(column)
		for i: int in 8:
			var outside: Array = FOLD if i % 3 == 2 else COAT
			for row: int in 3:
				_cloth(kit, columns[i][row + 1], columns[i][row], columns[i + 1][row], outside)
				_cloth(kit, columns[i][row + 1], columns[i + 1][row], columns[i + 1][row + 1], outside)


# Wide sleeves. The corner of each opening hangs down wherever that is just then.
func _sleeve(kit: Facet, limb: int, corner: int) -> void:
	kit.paint(COAT)
	kit.skin(rows(kit, limb, [
		Vector4(-0.050, 0.026, 0.026, 0.026), Vector4(-0.030, 0.050, 0.048, 0.050), Vector4(0.020, 0.056, 0.054, 0.054),
		Vector4(0.110, 0.048, 0.048, 0.046), Vector4(0.185, 0.050, 0.047, 0.048),
	], 8, PI / 8) + rows(kit, limb + 1, [Vector4(0, 0.056, 0.046, 0.050)], 8, PI / 8) + rows(kit, limb + 2, [
		Vector4(0.040, 0.068, 0.044, 0.054), Vector4(0.112, 0.092, 0.048, 0.064),
	], 8, PI / 8), true, false)
	kit.paint(LAPEL)
	kit.skin(rows(kit, limb + 2, [Vector4(0.108, 0.093, 0.051, 0.066), Vector4(0.130, 0.100, 0.053, 0.070)], 8, PI / 8), false, false)
	kit.paint(LINING)
	kit.skin(rows(kit, limb + 2, [Vector4(0.130, 0.100, 0.053, 0.070), Vector4(0.066, 0.064, 0.038, 0.048)], 8, PI / 8), false, true)
	var back := [limb + 2, Vector3(0.068, 0.040, 0)]
	var near := [limb + 2, Vector3(0.094, 0.128, 0.034)]
	var far := [limb + 2, Vector3(0.094, 0.128, -0.034)]
	var tips := [[corner, Vector3(0, 0.085, 0.022)], [corner, Vector3(0, 0.085, -0.022)]]
	_cloth(kit, near, back, tips[0])
	_cloth(kit, back, far, tips[1])
	_cloth(kit, back, tips[1], tips[0])
	kit.paint(SKIN)
	kit.skin(rows(kit, limb + 2, [Vector4(0.060, 0.033, 0.031, 0.031), Vector4(0.115, 0.031, 0.030, 0.030), Vector4(fore - 0.010, 0.025, 0.023, 0.025)], 7, 0.2))
	_grasp(kit, limb + 3, SKIN, 1.20)


# An open hand with long fingers, spread wide. As with _open_hand the palm looks towards +X, the fingers point along +Y and
# the thumb is on the side towards "side".
func _long_hand(kit: Facet, bone: int, side: float) -> void:
	var size := 1.36
	var big := Vector3.ONE * size
	kit.paint(SKIN, 0.6)
	kit.gloom = 0.0
	kit.on(bone, Vector3(0, 0.034, 0) * size, Vector3.ZERO, big)
	kit.box(Vector3(0.024, 0.070, 0.056), Vector2(0.85, 1.24))
	for i: int in 4:
		var at := (float(i) - 1.5) * side
		var long: float = [0.060, 0.080, 0.086, 0.074][i]
		var joint := Vector3(0, 0.066, at * 0.0175)
		for part: int in 2:
			# The last half of each finger bends back a little, like a dancer's.
			var turn := Vector3(at * 0.17, 0, 0.10 + 0.14 * part)
			var way := Basis.from_euler(turn) * Vector3(0, long * 0.5, 0)
			kit.on(bone, (joint + way * 0.5) * size, turn, big)
			kit.box(Vector3(0.0150, long * 0.53, 0.0150) * (1.0 - 0.12 * part), Vector2(0.9, 0.82))
			joint += way
	kit.on(bone, Vector3(0.004, 0.040, side * 0.050) * size, Vector3(side * 0.95, 0, 0), big)
	kit.box(Vector3(0.018, 0.064, 0.018), Vector2(0.8, 0.74))
	kit.gloom = 1.0


# Black trousers on legs like two strokes of a pen.
func _trousers(kit: Facet) -> void:
	kit.paint(CLOTH)
	kit.skin(_cuts(kit, [[HIPS, -0.062, 0.044, 0.054, 0.058], [HIPS, -0.012, 0.054, 0.062, 0.080], [HIPS, 0.036, 0.056, 0.060, 0.082]], 0.96))
	for limb: int in [THIGH, FAR_THIGH]:
		kit.skin(rows(kit, limb, [
			Vector4(-0.030, 0.044, 0.048, 0.044), Vector4(0.050, 0.052, 0.056, 0.050), Vector4(0.180, 0.045, 0.047, 0.044),
			Vector4(0.320, 0.038, 0.038, 0.037),
		], 8, PI / 8) + rows(kit, limb + 1, [Vector4(0, 0.041, 0.036, 0.038)], 8, PI / 8) + rows(kit, limb + 2, [
			Vector4(0.045, 0.037, 0.040, 0.036), Vector4(0.150, 0.034, 0.041, 0.035), Vector4(0.230, 0.035, 0.041, 0.035),
		], 8, PI / 8), true, false)


# The outline of a sole.
static func _tread(front: float, back: float, side: float) -> PackedVector2Array:
	return _mirrored([
		Vector2(front, 0), Vector2(front * 0.90, side * 0.62), Vector2(front * 0.52, side), Vector2(0, side * 0.82),
		Vector2(-back * 0.72, side * 0.80), Vector2(-back, side * 0.40), Vector2(-back, 0),
	])


# Boots with more buckles than anybody needs.
func _buckled(kit: Facet, limb: int) -> void:
	kit.on(limb + 3)
	kit.paint(SOLE)
	kit.skin([
		kit.outline(-0.055, _tread(0.140, 0.062, 0.044)), kit.outline(-0.032, _tread(0.146, 0.066, 0.048)), kit.outline(-0.028, _tread(0.136, 0.060, 0.043)),
		kit.outline(-0.002, _tread(0.131, 0.060, 0.045)), kit.outline(0.026, _tread(0.090, 0.057, 0.043)), kit.outline(0.060, _tread(0.055, 0.053, 0.043)),
	], true, false, [SOLE, SOLE, LEATHER])
	kit.skin(rows(kit, limb + 2, [
		Vector4(0.176, 0.054, 0.058, 0.052), Vector4(0.240, 0.051, 0.055, 0.049), Vector4(shin - 0.014, 0.048, 0.053, 0.046),
	], 8, PI / 8), true, false)
	var out := -1.0 if limb == THIGH else 1.0
	for i: int in 3:
		var y := 0.200 + 0.042 * i
		kit.paint(LAPEL)
		kit.bare = true
		kit.skin(rows(kit, limb + 2, [Vector4(y - 0.009, 0.056, 0.060, 0.054), Vector4(y + 0.009, 0.055, 0.059, 0.053)], 8, PI / 8), false, false)
		kit.paint(STEEL, 0.2)
		kit.on(limb + 2, Vector3(0.046, y, 0.034 * out), Vector3(0, -0.70 * out, 0))
		kit.box(Vector3(0.010, 0.026, 0.024))
		kit.bare = false
	kit.paint(LAPEL)
	kit.on(limb + 3)
	kit.bare = true
	kit.skin([kit.outline(0.018, _tread(0.103, 0.061, 0.047)), kit.outline(0.038, _tread(0.082, 0.059, 0.046))], false, false)
	kit.paint(STEEL, 0.2)
	kit.on(limb + 3, Vector3(0.062, 0.030, 0.040 * out), Vector3(0, -0.95 * out, 0.4))
	kit.box(Vector3(0.010, 0.026, 0.024))
	kit.bare = false


# A small head on a very long neck, everything on it combed and nothing on it moved.
func _looks(kit: Facet) -> void:
	_neck(kit, SKIN, 0.034)
	_head_skin(kit, [[SKIN, SKIN, SKIN, SKIN, SKIN, HAIR]])
	kit.paint(SKIN)
	for side: float in [1.0, -1.0]:
		kit.on(HEAD, Vector3(-0.010, 0.074, 0.050 * side), Vector3(0, side * 0.40, 0))
		kit.box(Vector3(0.026, 0.044, 0.013), Vector2(1.25, 1.0), Vector2(-0.004, side * 0.004))
	_nose(kit, SKIN, 0.95)
	_eyes(kit, SKIN, PUPIL, 0.013)
	_brows(kit, HAIR, Vector3(0.012, 0.006, 0.034))
	_mouths(kit, 0.030, 0.60)
	_slick(kit)
	# Narrow black glasses, as wide as his face. They ride it, so that he can lose them. Between them and the hair there's enough
	# forehead for a black bar across a face from across the room.
	for side: float in [1.0, -1.0]:
		var spot := Vector3(0.066, eye_at.y - 0.001, 0.0255 * side)
		var turn := Vector3(-0.12 * side, -0.32 * side, 0)
		kit.paint(GLASS)
		kit.on(FACE, spot, turn)
		kit.box(Vector3(0.011, 0.029, 0.045), Vector2(1, 1.10))
		kit.bare = true
		kit.paint(GLINT)
		kit.quad(Vector3(0.0066, -0.007, 0.008), Vector3(0.0066, -0.007, 0.001), Vector3(0.0066, 0.008, -0.008), Vector3(0.0066, 0.008, -0.001))
		kit.bare = false
		kit.paint(GLASS)
		kit.on(FACE, Vector3(0.026, eye_at.y + 0.006, 0.0515 * side), Vector3(0, 0.16 * side, 0))
		kit.box(Vector3(0.066, 0.007, 0.006))
	kit.on(FACE, Vector3(0.070, eye_at.y + 0.003, 0))
	kit.box(Vector3(0.008, 0.007, 0.014))


# Short black hair, combed straight back until it shines, with a small wave in front. The line where it starts runs from the
# middle of the forehead past the sideburn and round the ear to the nape.
func _slick(kit: Facet) -> void:
	var middle := Vector3(-0.008, 0.095, 0)
	var knot := (Vector3(-0.078, 0.086, 0) - middle).normalized()
	var strands := []
	for from: Vector3 in [
		Vector3(0.050, 0.134, 0), Vector3(0.040, 0.142, 0.022), Vector3(0.026, 0.120, 0.040), Vector3(0.012, 0.050, 0.044), Vector3(0.000, 0.052, 0.048),
		Vector3(-0.006, 0.098, 0.050), Vector3(-0.036, 0.058, 0.046), Vector3(-0.052, 0.012, 0.028), Vector3(-0.060, 0.006, 0),
	]:
		var way := (from - middle).normalized()
		var strand := []
		var wave := [Vector2(0, -0.002), Vector2(0.09, 0.019), Vector2(0.30, 0.024), Vector2(0.62, 0.017), Vector2(1, 0.006)]
		if strands.size() > 2:
			wave = [Vector2(0, -0.002), Vector2(0.06, 0.006), Vector2(0.32, 0.011), Vector2(0.64, 0.011), Vector2(1, 0.006)]
		for step: Vector2 in wave:
			strand.append(_scalp(way.slerp(knot, step.x), step.y))
		strands.append(strand)
	kit.on(HEAD)
	for i: int in strands.size() - 1:
		kit.paint(HAIR if i % 2 == 0 else STRAND)
		for k: int in 4:
			for side: int in [1, -1]:
				var turned := Vector3(1, 1, side)
				var a: Vector3 = strands[i][k] * turned
				var b: Vector3 = strands[i][k + 1] * turned
				var c: Vector3 = strands[i + 1][k + 1] * turned
				var d: Vector3 = strands[i + 1][k] * turned
				if side > 0:
					kit.quad(a, b, c, d)
				else:
					kit.quad(d, c, b, a)
	# The ends at the back of his head never lie down.
	kit.paint(HAIR)
	for tuft: Array in [[Vector3(-0.60, 0.80, 0.18), 1.15, 0.036], [Vector3(-0.85, 0.45, -0.20), 1.55, 0.040], [Vector3(-0.90, 0.05, 0.22), 1.95, 0.034]]:
		kit.on(HEAD, _scalp(tuft[0], 0.004), Vector3(0, 0, tuft[1]))
		kit.spike(kit.ring(0, 0.015, 0.013, 0.013, 3), Vector3(0.004, tuft[2], 0))


# --- What moves by itself ------------------------------------------------------------------------


# How much of his back he shows us.
func _away() -> float:
	return maxf(0.0, -sin(bearing))


# Each wing goes with the leg on its side and makes room for a thigh that comes up. In a hurry they fly out behind him, the
# far one higher, so that its lining shows between his legs. When he comes down through the air they open.
func carry() -> void:
	var back := bones[HIPS].basis.inverse()
	var near := (back * bones[THIGH].basis.y).normalized()
	var far := (back * bones[FAR_THIGH].basis.y).normalized()
	var rush := clampf(absf(speed) / 5.0, 0.0, 1.0)
	var falling := clampf(-rise / 9.0, 0.0, 1.0)
	var away := rush * _away()
	var sway := SWAY * away * cos(TAU * stride * signf(speed))
	for i: int in _tails.size():
		var tail := _tails[i]
		tail.link = LINK * (1.0 - HITCH * away)
		tail.face = deg_to_rad(AROUND[i] + TURNED[i] * (1.0 - 0.8 * rush)) + dials[YAW]
		var knee := near if i < 3 else far
		var ahead := -knee.x if i == 2 or i == 3 else knee.x
		var calm := CALM[i].lerp(FLYING[i], falling)
		calm = calm.lerp(Vector3(-0.34, -1.0 + 0.3 * falling, calm.z * 0.7), rush).lerp(SPREAD_OUT[i], laid)
		calm.z += sway
		tail.rest = calm.normalized().lerp(knee, 0.6 * clampf(ahead, 0.0, 1.0) * (1.0 - laid)).normalized()
		tail.arc = 1.2 * rush * (1.0 - laid) if i > 2 else 0.0


func drape(stage: Transform3D) -> void:
	_sew()
	for i: int in _tails.size():
		_keep_off(_tails[i], stage, THIGH if i < 3 else FAR_THIGH)
	super(stage)


# The three strips of a wing are sewn together, so none of them flies off by itself.
func _sew() -> void:
	for i: int in [0, 1, 3, 4]:
		for k: int in range(1, 4):
			var line := _tails[i + 1].spots[k] - _tails[i].spots[k]
			var much := line.length() - (0.09 + 0.045 * k)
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
			var least := 0.086 if part == 0 else 0.074
			if gap < least and gap > 0.0001:
				spot = on + (spot - on) * (least / gap)
		tail.spots[i] = spot


func fuss(dt: float) -> void:
	super(dt)
	breeze = Vector2(2.6, 1.0)
	var level := Vector3(0, eye_at.y, 0) * head_size
	var turn := Basis(Vector3.RIGHT, askew.x)
	bones[FACE] = bones[HEAD] * Transform3D(turn, level - turn * level + Vector3(0.010, -1, 0) * askew.y)
	askew = Vector2.ZERO


# Even dead he's still wearing them.
func rot() -> void:
	super()
	var level := Vector3(0, eye_at.y, 0) * head_size
	var turn := Basis(Vector3.RIGHT, 0.45)
	bones[FACE] = bones[HEAD] * Transform3D(turn, level - turn * level + Vector3(0.005, -0.018, 0))


# A sleeve goes with its arm wherever that turns up.
func lone(from: Vector3, stem: Vector3, way: Vector3, big: float) -> void:
	super(from, stem, way, big)
	var limb := _punching()
	var hang := (-0.55 * way + Vector3(0, -0.45, 0)).normalized()
	var across := hang.cross(Vector3.BACK).normalized()
	bones[CUFF + (0 if limb == ARM else 1)] = Transform3D(
		Basis(across, hang, across.cross(hang)) * big, bones[limb + 2] * CORNER)


# --- How he moves --------------------------------------------------------------------------------


# He stands there as if somebody else were being attacked. Every now and then his glasses need a push.
func idle() -> void:
	var breath := sin(clock * 1.7)
	var low := 1.0 - _has
	hips(-0.03 + 0.04 * low, 0.788 + 0.005 * breath - 0.045 * low, -0.08, 1.0)
	near_foot(-0.10 - 0.10 * low, 0, 0.085)
	far_foot(0.17 + 0.08 * low, 0, -0.035)
	dials[TOES] = 1.15
	torso(-0.04, 0.05)
	head(-0.20 - aim.angle() * 0.40, 0.85)
	_stop(Vector3(-0.12, -0.10, 0.12), along(Vector3(-0.10, 1, 0.08), 0.35), Vector3(0.345, 0.045, 0.045))
	var at := fmod(clock + 2.0, 7.0)
	if at > 5.6 and _has > 0.9:
		var push := smoothstep(5.6, 5.85, at) * (1.0 - smoothstep(6.6, 7.0, at))
		grab(FACE, Vector3(0.108, 0.002 + 0.012 * smoothstep(6.0, 6.2, at), 0.010), Vector3(0.5, -1, -0.2))
		dials[HOLD] = push
		dials[OPEN] *= 1.0 - push
		brows = Vector2.ONE * 0.006 * push


# The palm that tells it all to stop. With the sword gone it beckons, and the other hand waits behind his back.
func _stop(hand: Vector3, blade: Vector3, palm_at: Vector3) -> void:
	var low := 1.0 - _has
	var beckon := 0.05 * maxf(0.0, sin(clock * 6.0)) * low
	gun(hand.lerp(Vector3(-0.17, -0.27, 0.05), low), Vector3(-0.8, -0.8, 0.5).lerp(Vector3(-1, 0.1, 0.8), low))
	_point(blade)
	off(palm_at.lerp(Vector3(0.33 - beckon, 0.01 + beckon * 0.6, 0.00), low), Vector3(0.3, -1, -0.3))
	dials[OPEN] = 1.0
	shown = 1.3


# He throws like a crane: one knee up, and for as long as he waits he stands on the other leg, not quite steady.
func poise(footing: Footing) -> void:
	super(footing)
	if footing == Footing.STANDING:
		var sway := 0.03 * sin(clock * 5.0)
		hips(-0.08 + sway, 0.775, -0.14 + sway, 0.45)
		near_foot(-0.10, 0, 0.05)
		far_foot(0.24, 0.40, -0.06, 0.6)
		torso(-0.10 - sway, 0.0)


# He bends away from it, a lot farther than a back can, and both of his boots stay where they are. For once something does
# surprise him too: his glasses jump, and there are eyes behind them after all.
func robbed(t: float, push: float, to: Vector2) -> void:
	super(t, push, to)
	if push < 0.1:
		var bent := 1.0 - smoothstep(0.16, 0.36, t)
		var was := dials.duplicate()
		var side := -1.0 if armed > 0.5 else 1.0
		var length := arm + fore
		hips(0.10, 0.620, -0.70, 0.45)
		near_foot(0.02, 0, 0.100)
		far_foot(0.26, 0, -0.070)
		dials[TOES] = 0.60
		torso(-0.70, 0.15 * side)
		head(0.12, 0.70)
		_ease(OFF_X if side < 0.0 else GUN_X, inside(Vector3(-0.24, 0.95, 0.30 * side)).normalized() * length, inside(Vector3(-0.8, -0.1, 0.6 * side)), 1.0)
		_ease(GUN_X if side < 0.0 else OFF_X, inside(Vector3(-0.45, -0.72, -0.55 * side)).normalized() * length * 0.97, inside(Vector3(-0.3, -1, -0.5 * side)), 1.0)
		for i: int in DIALS:
			dials[i] = lerpf(was[i], dials[i], bent)
	var up := (0.050 + 0.045 * sin(PI * minf(1.0, t / 0.4))) * (1.0 - smoothstep(0.34, 0.44, t))
	askew = Vector2(0.40 * (1.0 - smoothstep(0.50, 0.60, t)), -up)


# From the belt up he's leaning on a bar somewhere. From the belt down he's in a hurry.
func run() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var beat := cos(TAU * stride * way)
	hips(-0.03, 0.720 + 0.016 * cos(2.0 * TAU * (stride * way - 0.44)), -0.22 if way > 0.0 else 0.02, 0.42 - 0.08 * beat)
	var away := _away()
	var steps := STEPS
	if away > 0.01:
		steps = []
		for i: int in KICKS.size():
			steps.append(STEPS[i].lerp(KICKS[i], away))
	pace(steps, stride * way, 0.060 + 0.030 * away, -0.060 - 0.030 * away, 1.0 if way > 0.0 else 0.75)
	torso(-0.04, 0.05 * beat)
	head(-0.06 - aim.angle() * 0.40, 0.42)
	_stop(Vector3(-0.13, -0.15 + 0.01 * beat, 0.13), along(Vector3(-0.50, 1, 0.10), 0.3), Vector3(0.32, 0.04 + 0.01 * beat, -0.05))


# Straight up with one knee at his chest, as if the floor had let go of him.
func leap() -> void:
	var up := clampf(rise / 22.0, 0, 1)
	hips(0.0, 0.725, -0.12, 0.50)
	near_foot(0.12, lerpf(0.34, 0.42, up), 0.080, 0.85)
	far_foot(-0.08, lerpf(0.02, -0.03, up), -0.065, 1.15)
	torso(-0.06, 0.12)
	head(-0.10 - aim.angle() * 0.40, 0.45)
	arms(Vector3(-0.21, 0.17, 0.11), along(Vector3(-0.10, 1, 0.1), 0.35), Vector3(0.30, 0.18, -0.08), 1.0, Vector3(-0.5, -0.9, 0.5), Vector3(0.2, -1, -0.4), 0.0)
	shown = 1.2


# He isn't falling. The floor's coming to him, and his coat opens like wings.
func fall() -> void:
	var sway := 0.015 * sin(clock * 5.0)
	hips(0.0, 0.725, -0.10, 0.55)
	near_foot(-0.05, 0.03, 0.078, 0.80)
	far_foot(0.15, 0.17, -0.065, 0.55)
	torso(-0.02, 0.10)
	head(0.10 - aim.angle() * 0.40, 0.50)
	arms(Vector3(-0.19, 0.10 + sway, 0.18), along(Vector3(-0.30, 1, 0.1), 0.35), Vector3(0.28, 0.00 - sway, -0.17), 1.0, Vector3(-0.5, -0.8, 0.8), Vector3(0.1, -1, -0.6), 0.0)
	shown = 1.2


# Over backwards, stretched out, because it looks better.
func flip() -> void:
	var t := clampf(since / 0.34, 0, 1)
	var arch := sin(PI * t)
	dials[SPIN] = -TAU * smoothstep(0.0, 1.0, t)
	hips(0.0, 0.69, -0.10 - 0.22 * arch, 0.35)
	near_foot(-0.08 - 0.12 * arch, 0.05 + 0.10 * arch, 0.062, 1.2)
	far_foot(0.02 - 0.12 * arch, 0.14 + 0.08 * arch, -0.062, 1.2)
	torso(-0.24 * arch, 0.10)
	head(-0.25 * arch, 0.40)
	arms(Vector3(-0.12, 0.20, 0.18), Vector3(-0.6, 1, 0.3), Vector3(0.12, 0.24, -0.16), 1.0, Vector3(-0.3, 0, 1), Vector3(-0.3, 0, -1), 0.0)


# He goes under it, flat on nothing at all.
func slide() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var shake := 0.01 * sin(clock * 30.0)
	hips(-0.08 * way, 0.370, -1.06 * way, 0.35)
	if way < 0:
		dials[TOES] = PI
	near_foot(0.20 * way, 0.0, 0.110)
	far_foot(0.46 * way, 0.0, -0.090, -0.10 * way)
	torso(-0.18 * way, 0.10)
	head(-0.55 * way - aim.angle() * 0.30, 0.55)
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


# A bow that says it was never close, and then the palm once more.
func win() -> void:
	var t := fmod(clock, 3.2)
	var bow := smoothstep(0.2, 0.7, t) * (1.0 - smoothstep(1.3, 1.9, t))
	hips(0.02 - 0.05 * bow, stands, leans + 0.55 * bow, 0.70)
	near_foot(-0.09, 0, 0.080)
	far_foot(0.13, 0, -0.070)
	dials[TOES] = 0.60
	torso(-0.05 + 0.35 * bow, 0.10)
	head(-0.12 + 0.55 * bow, 0.60)
	arms(Vector3(-0.09, -0.17, 0.14), Vector3(-0.10, 1, 0.08), Vector3(0.29, 0.03, 0.02).lerp(Vector3(0.10, -0.16, 0.12), bow), 1.0, Vector3(-0.8, -0.8, 0.5), Vector3(0.3, -1, -0.3), 0.0)
	shown = 1.3
