extends "res://game/view/crew/bro.gd"

# Major Broblem. One man against the whole jungle, and the jungle is worried. Arms as thick as his waist, a mane that no
# barber has come back from, a red headband and more brass than he could ever use. Whatever he does, he does it so that you
# see a muscle.

const TAIL := 22
const SMOOCH := 39
const PEC := 57
const PEAK := 61
const POUT := 63
# Two more mouths, for a kiss and for tears. They take the place of the one he has.
enum { PLAIN, KISS, SOB }

const SKIN := [Color("eeb072"), Color("c07c48"), Color("7f4631")]
const CREASE := [Color("8f4e30"), Color("703827"), Color("4a2228")]
# Under and between his pecs. What faces down gets darker by itself, so the last one is the lightest.
const FURROW := [Color("7d4428"), Color("7d4428"), Color("8e5233")]
# The shadow his jaw throws.
const NAPE := [Color("c98a55"), Color("9c603a"), Color("66382d")]
const SINEW := [Color("dd9d62"), Color("b07043"), Color("774233")]
const HAIR := [Color("6a4027"), Color("341e14"), Color("180d0f")]
const STRAND := [Color("472817"), Color("23130e"), Color("12090c")]
const CLOTH := [Color("ee2f2c"), Color("d81f2a"), Color("8a1230")]
const FOLDED := [Color("b4182a"), Color("9c1428"), Color("68102c")]
const MOSS := [Color("7f954e"), Color("59713b"), Color("334a36")]
const FERN := [Color("4f6a32"), Color("2f3f1e"), Color("1a2618")]
const PINE := [Color("35472a"), Color("1f2c1a"), Color("121b16")]
const BARK := [Color("a89561"), Color("7f6b45"), Color("50423a")]
const CANVAS := [Color("76834b"), Color("505c35"), Color("2f3a2a")]
const FLAP := [Color("5c6839"), Color("3c4728"), Color("232c22")]
const LEATHER := [Color("5a4a3c"), Color("362a24"), Color("1d1519")]
const STRAP := [Color("33251f"), Color("241a18"), Color("140e12")]
const BLACKING := [Color("565260"), Color("2c2935"), Color("15121d")]
const RUBBER := [Color("6d6872"), Color("423e49"), Color("242029")]
const LACE := [Color("d8cfb4"), Color("a89f86"), Color("6d6560")]
const STEEL := [Color("f2f5f6"), Color("aab4bd"), Color("666d7c")]
const BRASS := [Color("ffd25e"), Color("d79a2b"), Color("8a5420")]
const GILT := [Color("dc9a30"), Color("b3741c"), Color("6f3f1a")]
const LINK := [Color("67656f"), Color("3a3845"), Color("201e2a")]
const PAINT := [Color("4a7f38"), Color("2f5a2b"), Color("1b3a26")]
const LIPS := [Color("ff9d8c"), Color("df6455"), Color("963848")]
# How much bigger his chest is than anybody else's: deep, high and wide. And how small his head is on top of it.
const BULK := Vector3(1.20, 1.10, 1.12)
const SMALL := 0.84
const SHOULDER := Vector3(-0.004, 0.110, 0.249)
# Where the pec on this side sits on his chest.
const PEC_AT := Vector3(0.090, 0.070, 0.078) * BULK

# The spots on his trousers: a row for every stretch of a leg, from his hip down, and a letter for every side of it, from the
# front all the way round.
const WOODLAND := {"F": FERN, "P": PINE, "M": MOSS, "B": BARK}
const SPOTS: Array[String] = ["FFPPFFM", "MFPFFMM", "FFFFPPF", "FBFPPFF", "FBBFFFF", "FFBFFMF", "PFFFMMF", "PPFMFFF", "FPFFFPP", "FFFBFPF", "PPPPPPP"]
# The way a cartridge belt goes, seen from his chest: over his near shoulder, across his breastbone, round his far side and up
# his back again. Then the way it faces at each of those.
const SLING: Array[Vector3] = [
	Vector3(-0.092, 0.138, 0.110), Vector3(0.000, 0.162, 0.112), Vector3(0.062, 0.146, 0.099), Vector3(0.114, 0.116, 0.071),
	Vector3(0.136, 0.086, 0.037), Vector3(0.140, 0.054, 0.003), Vector3(0.136, 0.014, -0.031), Vector3(0.110, -0.030, -0.071),
	Vector3(0.056, -0.072, -0.108), Vector3(-0.010, -0.100, -0.122), Vector3(-0.078, -0.066, -0.084), Vector3(-0.122, 0.010, -0.030),
	Vector3(-0.124, 0.080, 0.036),
]
const FACING: Array[Vector3] = [
	Vector3(-0.60, 0.78, 0.10), Vector3(0.10, 1, 0.05), Vector3(0.60, 0.78, 0.15), Vector3(0.85, 0.50, 0.12),
	Vector3(0.97, 0.20, 0.05), Vector3(1, 0, 0), Vector3(0.97, -0.20, -0.05), Vector3(0.85, -0.30, -0.42),
	Vector3(0.62, -0.10, -0.77), Vector3(-0.10, 0, -1), Vector3(-0.80, 0, -0.60), Vector3(-1, 0, -0.20),
	Vector3(-1, 0.10, 0.10),
]
# How far the one from his far shoulder lies on top of the other, and how big the cartridges are.
const OVER: Array[float] = [0, 0, 0, 0.013, 0.024, 0.024, 0.024, 0.013, 0, 0, 0, 0, 0]
const CALIBRE: Array[float] = [0.85, 0.90, 0.95, 1.0, 1.05, 1.05, 1.05, 1.0, 0.95, 0.85, 0.7, 0.7, 0.7]
# How many of those stretches have cartridges on them. The rest is behind him.
const LOADED := 9
# How much farther down each cut through his arm goes on its outer side, so that one muscle reaches into the next.
const DIP: Array[float] = [0, 0, 0, 0.020, 0.035, 0.015, 0, 0, 0, -0.012, -0.012, 0, 0, 0]
# The curls that swing: the first bone of each, where it grows, how it hangs seen from his head and which way its end turns.
const LOCKS: Array[int] = [30, 32, 34, 36, 59]
const ROOTS: Array[Vector3] = [Vector3(-0.050, 0.015, 0.092), Vector3(-0.050, 0.015, -0.092), Vector3(-0.095, 0.010, 0.052), Vector3(-0.095, 0.010, -0.052), Vector3(-0.112, 0.005, 0)]
const HANG: Array[Vector3] = [Vector3(-0.25, -1, 0.35), Vector3(-0.25, -1, -0.35), Vector3(-0.55, -1, 0.15), Vector3(-0.55, -1, -0.15), Vector3(-0.65, -1, 0)]
const TURNS: Array[float] = [-1, 1, -1, 1, -1]
# His fingers from the little one up: a groove, the top of a finger, a groove and so on. How far along the handle that is,
# and how much farther it reaches. A finger's lower side is short and steep and its upper one wide.
const FINGERS: Array[Vector2] = [Vector2(-0.0375, -0.007), Vector2(-0.031875, -0.005), Vector2(-0.01875, -0.0035), Vector2(-0.013125, -0.0005), Vector2(0, 0), Vector2(0.005625, 0.002), Vector2(0.01875, 0.001), Vector2(0.024375, -0.001), Vector2(0.0375, -0.003)]
# The way of a finger round the handle: from its tip in the palm over two joints to its knuckle.
const GRIP: Array[Vector2] = [Vector2(0.034, 0.0275), Vector2(0.060, 0.0370), Vector2(0.083, 0.017), Vector2(0.083, -0.016), Vector2(0.048, -0.0325)]
# Which way the two ends of his headband stream in the picture while he stands still: over his far shoulder, where there's
# nothing else.
const CALM: Array[Vector3] = [Vector3(0.90, 0.36, -0.28), Vector3(0.95, 0.10, -0.28)]
# And while he's on the move: behind him and apart, with sky between them. The wind lifts the one and not the other.
const WIND: Array[Vector3] = [Vector3(-0.91, 0.41, 0.09), Vector3(-0.92, -0.32, 0.23)]
const LIFT: Array[float] = [1.6, -0.7]
# On which beats his pecs jump: the near one, the far one, and then near, near, far.
const RHYTHM: Array[Vector2] = [Vector2(0.0, 0), Vector2(0.42, 1), Vector2(0.84, 0), Vector2(1.05, 0), Vector2(1.26, 1)]

var _tails: Array[Trail] = []
# How high each pec is, from 0 to 1, and how deep he has breathed in.
var _pop := Vector2.ZERO
var _breath := 0.0
var _lips := PLAIN
# How far his feet are turned out and how surely he has the end of his headband in his fist, and what the act asks for.
var _apart := 0.0
var _dab := 0.0
var _wide := 0.0
var _weep := 0.0
# How far up to his eyes that fist is.
var _wipe := 0.0
# The same for how hard each biceps works, the near one first.
var _hard := Vector2.ZERO
var _flex := Vector2.ZERO
# And for how far he bows his head to us.
var _bowed := 0.0
var _bow := 0.0
# And for how far he stretches his neck for a kiss.
var _craned := Vector3.ZERO
var _yearn := Vector3.ZERO
# And for how far his hand has turned round the handle, so that we see his fingers.
var _rolled := 0.0
var _roll := 0.0
# Whether he leans on something, so that his headband just hangs there.
var _slack := false


func _init() -> void:
	mitt = SKIN
	super()
	thigh = 0.362
	shin = 0.360
	loin = 0.095
	trunk = 0.165
	stands = 0.727
	hauls = Vector3(30.0, 0.30, 0.95)
	leans = -0.05
	yields = 0.8
	strides = 0.275
	averts = -1.0
	rushes = 0.46
	crouches = 0.670
	stoops = 0.140
	hip = 0.068
	# From the hip, like everything he has ever fired.
	waits = [Vector3(-0.12, -0.13, 0.24), Vector3(0.02, -0.14, 0.26), Vector3(-0.05, -0.10, 0.26), Vector3(-0.40, 0.10, 0.16)]
	tucks = Vector3(-1, 0.1, 0.3)
	nods = 0.45
	toe = 0.150
	heel = 0.084
	sole = Vector3(0.160, 0.092, 0.144)
	shoulder = SHOULDER
	arm = 0.250
	fore = 0.230
	neck = Vector3(0.012, 0.240, 0)
	grasp = Vector3(0.0055, 0.093, 0)
	gait = 2.45
	eye_at = Vector3(0.063, 0.081, 0.0245)
	brow_at = Vector3(0.0665, 0.097, 0.0245)
	# More jaw than forehead.
	skull_cuts = [
		[-0.010, [Vector2(0.0915, 0), Vector2(0.0865, 0.0420), Vector2(0.047, 0.0655), Vector2(-0.0036, 0.0655), Vector2(-0.040, 0.0500), Vector2(-0.0585, 0.0240), Vector2(-0.063, 0)]],
		[0.0126, [Vector2(0.090, 0), Vector2(0.085, 0.0410), Vector2(0.046, 0.064), Vector2(-0.0036, 0.064), Vector2(-0.0396, 0.0490), Vector2(-0.0576, 0.0236), Vector2(-0.0621, 0)]],
		[0.0432, [Vector2(0.0756, 0), Vector2(0.0711, 0.0342), Vector2(0.0432, 0.0558), Vector2(0, 0.0585), Vector2(-0.0432, 0.0495), Vector2(-0.0684, 0.0261), Vector2(-0.0729, 0)]],
		[0.0684, [Vector2(0.0666, 0), Vector2(0.0621, 0.0279), Vector2(0.0423, 0.0495), Vector2(0.0018, 0.0549), Vector2(-0.045, 0.0513), Vector2(-0.0756, 0.0288), Vector2(-0.081, 0)]],
		[0.0837, [Vector2(0.0621, 0), Vector2(0.0576, 0.027), Vector2(0.0423, 0.0486), Vector2(0.0018, 0.0558), Vector2(-0.0468, 0.054), Vector2(-0.0792, 0.0306), Vector2(-0.0846, 0)]],
		[0.0999, [Vector2(0.0693, 0), Vector2(0.0639, 0.0279), Vector2(0.0441, 0.0486), Vector2(0, 0.0567), Vector2(-0.0468, 0.054), Vector2(-0.0792, 0.0306), Vector2(-0.0846, 0)]],
		[0.135, [Vector2(0.0594, 0), Vector2(0.054, 0.0261), Vector2(0.036, 0.0441), Vector2(-0.0036, 0.0522), Vector2(-0.045, 0.0486), Vector2(-0.072, 0.027), Vector2(-0.0774, 0)]],
		[0.1584, [Vector2(0.0306, 0), Vector2(0.027, 0.0153), Vector2(0.0144, 0.0279), Vector2(-0.009, 0.0324), Vector2(-0.0306, 0.0288), Vector2(-0.0468, 0.0162), Vector2(-0.0504, 0)]],
	]
	for i: int in 2:
		# They come out of his hair one above the other, and the second is heavier, so that there's sky between them.
		var tail := _loose(TAIL + i * 4, 4, HEAD, Vector3(-0.085, 0.102 - 0.026 * i, -0.045), CALM[i], 0.113)
		tail.weight = 7.0 + 4.0 * i
		tail.drag = 7.0
		tail.stiff = 9.0 + 2.0 * i
		tail.flutter = 0.55
		tail.sweep = 0.5
		# In a jump they stay up, where you can see them.
		tail.buoy = 0.85
		_tails.append(tail)
	for i: int in LOCKS.size():
		var lock := _loose(LOCKS[i], 2, HEAD, ROOTS[i], HANG[i], 0.068)
		lock.weight = 9.0
		lock.drag = 3.0
		lock.stiff = 14.0
		lock.flutter = 0.12
		lock.buoy = 0.6


# Cloth that swings from a bone and stays with it.
func _loose(first: int, links: int, rider: int, at: Vector3, way: Vector3, each: float) -> Trail:
	var made := Trail.new(first, links, rider, at, way, each)
	made.weight = 16.0
	made.drag = 6.0
	made.flutter = 0.5
	made.loose = false
	trails.append(made)
	return made


func pieces() -> PackedInt32Array:
	var owners := super()
	owners[SMOOCH] = SKULL
	owners[POUT] = SKULL
	for i: int in 2:
		owners[PEC + i] = RIBS
		owners[PEAK + i] = GUN_ARM if i == 0 else FREE_ARM
	return owners


# --- What he looks like --------------------------------------------------------------------------


func build_mesh() -> ArrayMesh:
	var kit := mould(1)
	# No two facets of all that muscle have quite the same colour. Those of his face do.
	var even := kit.grain
	kit.grain = 0.08
	for i: int in 2:
		_fatigues(kit, THIGH + i * 4, 3 * i)
		_army_boot(kit, THIGH + i * 4)
		# The rest of him hides half of the far one, so that one is thicker.
		_mighty_arm(kit, ARM + i * 4, PEAK + i, 1.42 + 0.10 * i)
	_open_hand(kit, SPREAD, SKIN, -1.0, 1.70)
	_open_hand(kit, SPREAD + 1, SKIN, 1.0, 1.70)
	_fanned_hand(kit, SKIN, -1.0, 1.48, 1.12)
	_trunk(kit)
	_belt(kit)
	_bandolier(kit, 1.0)
	_bandolier(kit, -1.0)
	_knife(kit)
	kit.grain = even
	_looks(kit)
	stumps(kit, 0.044, 0.070, 0.100, 0.078, 0.058, 0.056)
	return kit.build()


# Wide trousers, gathered over the boots. His thighs fill them all the same.
func _fatigues(kit: Facet, bone: int, shift: int) -> void:
	kit.paint(FERN)
	var rings := rows(kit, bone, [
		Vector4(-0.040, 0.055, 0.064, 0.057), Vector4(0.055, 0.088, 0.092, 0.082), Vector4(0.155, 0.098, 0.088, 0.089),
		Vector4(0.262, 0.079, 0.067, 0.074), Vector4(0.322, 0.073, 0.063, 0.070),
	], 7, 0.2) + _hinge(kit, bone + 1, 0.024, Vector3(0.077, 0.061, 0.071)) + rows(kit, bone + 2, [
		Vector4(0.046, 0.074, 0.077, 0.075), Vector4(0.088, 0.088, 0.104, 0.098), Vector4(0.134, 0.108, 0.119, 0.115),
		Vector4(0.170, 0.098, 0.107, 0.104), Vector4(0.194, 0.052, 0.058, 0.054),
	], 7, 0.2)
	for i: int in rings.size() - 1:
		var sides := []
		for k: int in 7:
			sides.append(WOODLAND[SPOTS[i][(k + shift) % 7]])
		kit.around = sides
		kit.skin([rings[i], rings[i + 1]], false, false)
	kit.around = []
	if bone == THIGH:
		# A pocket on the side we see.
		var out := Vector3(cos(1.05), 0, -sin(1.05))
		kit.paint(CANVAS)
		kit.on(bone, out * 0.087 + Vector3(0, 0.195, 0), Vector3(0, 1.05, 0))
		_pad(kit, Vector3(0.034, 0.094, 0.084), Vector2(0.88, 0.88))
		kit.paint(FLAP)
		kit.on(bone, out * 0.091 + Vector3(0, 0.157, 0), Vector3(0, 1.05, 0))
		_pad(kit, Vector3(0.040, 0.028, 0.090), Vector2(0.80, 0.92))


# Laced up to the calf, with a sole like a tyre.
func _army_boot(kit: Facet, bone: int) -> void:
	kit.paint(BLACKING)
	kit.skin(rows(kit, bone + 2, [Vector4(0.168, 0.056, 0.063, 0.058), Vector4(0.280, 0.051, 0.058, 0.053), Vector4(shin + 0.004, 0.054, 0.050, 0.049)], 7, 0.2), false, true)
	kit.petty = true
	kit.bare = true
	kit.paint(LACE)
	kit.on(bone + 2)
	for i: int in 6:
		var y := 0.216 + 0.024 * i
		kit.quad(Vector3(0.0545, y - 0.004, 0.020), Vector3(0.0545, y - 0.004, -0.020), Vector3(0.0545, y + 0.004, -0.020), Vector3(0.0545, y + 0.004, 0.020))
	kit.bare = false
	kit.petty = false
	kit.paint(BLACKING)
	kit.on(bone + 3)
	kit.hull([
		Vector3(-0.068, -0.034, 0.036), Vector3(-0.068, -0.034, -0.036), Vector3(-0.060, 0.030, 0.032), Vector3(-0.060, 0.030, -0.032),
		Vector3(-0.038, 0.062, 0.036), Vector3(-0.038, 0.062, -0.036), Vector3(0.036, 0.056, 0.034), Vector3(0.036, 0.056, -0.034),
		Vector3(0.080, 0.016, 0.044), Vector3(0.080, 0.016, -0.044), Vector3(0.116, 0.004, 0.044), Vector3(0.116, 0.004, -0.044),
		Vector3(0.146, -0.012, 0.022), Vector3(0.146, -0.012, -0.022), Vector3(0.122, -0.034, 0.052), Vector3(0.122, -0.034, -0.052),
	])
	kit.paint(RUBBER)
	var whole_way := [Vector2(0.160, 0), Vector2(0.150, 0.034), Vector2(0.112, 0.060), Vector2(0.030, 0.052), Vector2(-0.030, 0.044), Vector2(-0.066, 0.046), Vector2(-0.088, 0.026), Vector2(-0.092, 0)]
	kit.skin([kit.outline(-0.040, _mirrored(whole_way)), kit.outline(-0.028, _mirrored(whole_way))])
	# With an arch between the ball of his foot and the heel.
	for part_of_it: Array in [
		[Vector2(0.160, 0), Vector2(0.150, 0.034), Vector2(0.112, 0.060), Vector2(0.034, 0.052), Vector2(0.030, 0)],
		[Vector2(-0.022, 0), Vector2(-0.026, 0.044), Vector2(-0.066, 0.046), Vector2(-0.088, 0.026), Vector2(-0.092, 0)],
	]:
		kit.skin([kit.outline(-ankle, _mirrored(part_of_it)), kit.outline(-0.040, _mirrored(part_of_it))], true, false)


# With the end of the trouser leg bulging over the top.
func _footwear(kit: Facet, limb: int) -> void:
	_army_boot(kit, limb)
	var rings := rows(kit, limb + 2, [
		Vector4(0.144, 0.066, 0.074, 0.068), Vector4(0.159, 0.074, 0.082, 0.076), Vector4(0.182, 0.072, 0.080, 0.074), Vector4(0.197, 0.052, 0.058, 0.054),
	], 7, 0.2)
	for i: int in 3:
		var sides := []
		for k: int in 7:
			sides.append(WOODLAND[SPOTS[SPOTS.size() - 3 + i][k]])
		kit.around = sides
		kit.skin([rings[i], rings[i + 1]], i == 0, false)
	kit.around = []


# Two cuts through a joint where one would do. They meet where it folds and are this far from the middle in front, so that
# a knee or an elbow is round when it bends.
func _hinge(kit: Facet, bone: int, apart: float, size: Vector3) -> Array:
	var rings := []
	for side: float in [-1.0, 1.0]:
		var ring: Facet.Ring = rows(kit, bone, [Vector4(0, size.x, size.y, size.z)], 7, 0.2)[0]
		for i: int in ring.at.size():
			ring.at[i].y = side * apart * maxf(0.0, ring.at[i].x / size.x)
		rings.append(ring)
	return rings


# The upper arm is wider than his head. The biceps has a bone to itself, and a mind of its own.
func _mighty_arm(kit: Facet, bone: int, peak: int, thick: float) -> void:
	kit.paint(SKIN)
	var rings := rows(kit, bone, [
		Vector4(-0.098, 0.040, 0.040, 0.042), Vector4(-0.066, 0.082, 0.080, 0.082), Vector4(-0.004, 0.108, 0.105, 0.107),
		Vector4(0.060, 0.103, 0.101, 0.101), Vector4(0.098, 0.088, 0.084, 0.085), Vector4(0.158, 0.088, 0.080, 0.083), Vector4(0.211, 0.066, 0.059, 0.062),
	], 7, 0.2) + _hinge(kit, bone + 1, 0.024, Vector3(0.066, 0.052, 0.057)) + rows(kit, bone + 2, [
		Vector4(0.045, 0.077, 0.066, 0.073), Vector4(0.095, 0.081, 0.069, 0.076), Vector4(0.160, 0.059, 0.052, 0.058), Vector4(fore - 0.008, 0.039, 0.037, 0.040),
		# It goes on inside the fist, so that there's a wrist in there when he bends it.
		Vector4(fore + 0.022, 0.030, 0.028, 0.031),
	], 7, 0.2)
	var outward := 1.0 if bone == ARM else -1.0
	for i: int in rings.size():
		var ring: Facet.Ring = rings[i]
		# His forearms are the worst.
		var by := thick * (1.20 if ring.bone == bone + 2 else 1.0)
		for k: int in ring.at.size():
			var spot := ring.at[k] * Vector3(by, 1, by)
			var out := spot.z * outward / 0.1
			spot.y += DIP[i] * maxf(out, -0.55 * out)
			ring.at[k] = spot
	kit.skin(rings)
	# It sits on the inside of the arm and points away from it. It starts deep in the arm, so that there's no gap.
	kit.on(peak, Vector3.ZERO, Vector3(0, 0, PI / 2), Vector3.ONE * thick)
	var belly := kit.ring(0.022, 0.056, 0.054, 0.042)
	kit.skin([kit.ring(-0.020, 0.074, 0.072, 0.050), belly], false, false)
	kit.spike(belly, Vector3(0.008, 0.036, 0))
	_knuckles(kit, bone + 3, 1.95, outward)


# A fist: X runs along the handle to the first finger, Y away from the wrist, and its palm is at +Z. "side" is -1 for the
# other hand.
func _knuckles(kit: Facet, bone: int, size: float, side: float) -> void:
	var big := Vector3(side, 1, 1) * size
	kit.on(bone, Vector3.ZERO, Vector3.ZERO, big)
	kit.paint(SKIN)
	var rings := []
	for cut: Vector4 in [Vector4(-0.004, 0.021, 0.019, 0.019), Vector4(0.022, 0.034, 0.027, 0.027)]:
		rings.append(kit.outline(cut.x, PackedVector2Array([Vector2(cut.y, -cut.z), Vector2(cut.y, cut.w), Vector2(-cut.y, cut.w), Vector2(-cut.y, -cut.z)])))
	kit.skin(rings, false, false)
	# How far the grooves go in, along the way of a finger. They're deeper on the hand that shows us its fingers.
	var groove: Array[float] = [0.98, 0.84, 0.84, 0.84, 0.97]
	if side < 0.0:
		groove = [0.98, 0.92, 0.91, 0.91, 0.98]
	var tracks: Array[PackedVector3Array] = []
	for i: int in FINGERS.size():
		var line := PackedVector3Array()
		for k: int in GRIP.size():
			var at := GRIP[k] + Vector2(FINGERS[i].y if k in [2, 3] else 0.0, 0) - Vector2(0.052, 0)
			if i % 2 == 0:
				at *= groove[k]
			line.append(Vector3(FINGERS[i].x, 0.052 + at.x, at.y))
		tracks.append(line)
	for i: int in tracks.size() - 1:
		for k: int in GRIP.size() - 1:
			kit.quad(tracks[i][k], tracks[i + 1][k], tracks[i + 1][k + 1], tracks[i][k + 1])
	for k: int in [1, 2, 3]:
		kit.facet(tracks[0][0], tracks[0][k], tracks[0][k + 1])
		kit.facet(tracks[8][0], tracks[8][k + 1], tracks[8][k])
	# From the wrist the back of his hand and his palm fan out to every finger. Seen small, each of them makes one plane with
	# the parts of the fingers that face the same way, and only so has his fist the colour of the rest of him.
	var a := Vector3(0.034, 0.022, -0.027)
	var b := Vector3(0.034, 0.022, 0.027)
	var c := Vector3(-0.034, 0.022, 0.027)
	var d := Vector3(-0.034, 0.022, -0.027)
	for i: int in tracks.size() - 1:
		kit.facet(d if i < 4 else a, tracks[i][4], tracks[i + 1][4])
		kit.facet(c if i < 4 else b, tracks[i + 1][0], tracks[i][0])
	kit.facet(d, tracks[4][4], a)
	kit.facet(c, b, tracks[4][0])
	kit.quad(a, tracks[8][4], tracks[8][0], b)
	kit.quad(c, tracks[0][0], tracks[0][4], d)
	# It's dark between them.
	kit.paint(CREASE)
	kit.bare = true
	var half := Vector3(0.0022, 0, 0)
	for i: int in [2, 4, 6]:
		var deep: Array[Vector3] = []
		for spot: Vector3 in tracks[i]:
			deep.append(spot + (spot - Vector3(spot.x, 0.052, 0)).normalized() * 0.0018)
		kit.quad(deep[0] - half, deep[0] + half, deep[1] + half, deep[1] - half)
		kit.facet(deep[1] - half, deep[1] + half, deep[2])
		kit.facet(deep[3] - half, deep[3] + half, deep[4])
	if side < 0.0:
		# And beside the thumb.
		kit.quad(Vector3(0.0378, 0.026, -0.0075), Vector3(0.0378, 0.026, -0.0105), Vector3(0.0387, 0.066, -0.0105), Vector3(0.0387, 0.066, -0.0075))
	kit.bare = false
	kit.paint(SKIN)
	if side > 0.0:
		# Along the handle, over the tips of his fingers. Its lower end is open.
		kit.on(bone, Vector3(0.022, 0.026, 0.033) * size, Vector3(0, 0, -PI / 2), Vector3.ONE * size)
		kit.skin([
			kit.outline(-0.018, PackedVector2Array([Vector2(0.007, -0.009), Vector2(0.007, 0.009), Vector2(-0.007, 0.009), Vector2(-0.007, -0.009)])),
			kit.outline(0.018, PackedVector2Array([Vector2(0.006, -0.009), Vector2(0.006, 0.007), Vector2(-0.006, 0.007), Vector2(-0.006, -0.009)])),
		], false)
	else:
		kit.on(bone, Vector3(-0.034, 0.044, 0.006) * size, Vector3(0, 0, 0.30), big)
		_pad(kit, Vector3(0.022, 0.046, 0.026))


# Something that sticks out of him along X. Its back is open: a small part that is closed all round faces nowhere, and the
# light can't find it.
func _pad(kit: Facet, size: Vector3, taper := Vector2(0.85, 0.85)) -> void:
	var h := size * 0.5
	var base: Array[Vector3] = [Vector3(-h.x, -h.y, h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(-h.x, h.y, h.z)]
	var face: Array[Vector3] = []
	for corner: Vector3 in base:
		face.append(Vector3(h.x, corner.y * taper.x, corner.z * taper.y))
	kit.quad(face[0], face[1], face[2], face[3])
	for i: int in 4:
		kit.quad(base[i], base[(i + 1) % 4], face[(i + 1) % 4], face[i])


# A flat piece that faces forward, with a twin on the other side of him.
func _twin(kit: Facet, side: float, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var over := Vector3(1, 1, side)
	if side > 0.0:
		kit.quad(a, b, c, d)
	else:
		kit.quad(d * over, c * over, b * over, a * over)


# Chest, belly, six-pack, navel. The two pecs have a bone each, and a sense of rhythm.
func _trunk(kit: Facet) -> void:
	kit.paint(SKIN)
	var rings := []
	# A bone, a height on it and how far he reaches forward, back and sideways.
	for cut: Array in [
		[HIPS, 0.034, 0.066, 0.072, 0.084], [WAIST, 0.006, 0.062, 0.068, 0.080], [WAIST, 0.080, 0.070, 0.076, 0.100],
		[CHEST, -0.004, 0.086, 0.092, 0.146], [CHEST, 0.042, 0.098, 0.112, 0.182], [CHEST, 0.092, 0.088, 0.116, 0.192],
		[CHEST, 0.130, 0.064, 0.096, 0.160], [CHEST, 0.160, 0.044, 0.062, 0.088],
	]:
		var f: float = cut[2]
		var b: float = cut[3]
		var s: float = cut[4]
		kit.on(cut[0], Vector3.ZERO, Vector3.ZERO, BULK if cut[0] == CHEST else Vector3.ONE)
		rings.append(kit.outline(cut[1], _mirrored([Vector2(f * 0.90, 0), Vector2(f, s * 0.40), Vector2(f * 0.74, s * 0.84), Vector2(0, s), Vector2(-b * 0.92, s * 0.62), Vector2(-b * 0.88, 0)])))
	kit.skin(rings, false)
	# His neck stands back from his jaw, in the shadow of it. A muscle comes down on each side, and they meet at his
	# collarbones.
	kit.paint(NAPE)
	kit.skin(rows(kit, CHEST, [Vector4(0.137, 0.052, 0.078, 0.070), Vector4(0.181, 0.049, 0.071, 0.064)], 8, PI / 8)
		+ rows(kit, HEAD, [Vector4(0.024, 0.052, 0.076, 0.068)], 8, PI / 8), false, false)
	kit.paint(SINEW)
	kit.on(CHEST, Vector3.ZERO, Vector3.ZERO, BULK)
	kit.bare = true
	for side: float in [1.0, -1.0]:
		var high := Vector3(0.030, 0.222, 0.0580)
		var low := Vector3(0.0645, 0.126, 0.016)
		_twin(kit, side, high, low, Vector3(0.0650, 0.126, 0.003), Vector3(0.0480, 0.222, 0.030))
		_twin(kit, side, Vector3(0.006, 0.222, 0.0590), Vector3(0.0595, 0.126, 0.027), low, high)
	kit.bare = false
	kit.paint(SKIN)
	_six_pack(kit)
	for side: float in [1.0, -1.0]:
		kit.on(PEC + (0 if side > 0.0 else 1), Vector3.ZERO, Vector3.ZERO, Vector3(1.12, 1.15, 1.18) * BULK)
		# The edge below runs in a curve from his breastbone down and up again to his armpit.
		var rim: Array[Vector3] = [Vector3(0.022, -0.020, -0.061 * side), Vector3(0.040, -0.046, -0.030 * side), Vector3(0.034, -0.050, 0.012 * side), Vector3(-0.012, -0.032, 0.070 * side)]
		kit.hull(rim + [
			Vector3(0.045, 0.004, -0.022 * side), Vector3(0.012, 0.042, -0.059 * side), Vector3(-0.028, 0.048, 0.040 * side), Vector3(0.022, 0.010, 0.046 * side),
			Vector3(-0.050, -0.016, -0.058 * side), Vector3(-0.055, 0.042, -0.050 * side), Vector3(-0.066, 0.036, 0.056 * side), Vector3(-0.060, -0.030, 0.067 * side),
		])
		kit.bare = true
		kit.paint(FURROW)
		var below := Vector3(-0.011, -0.009, 0)
		var deep: Array[float] = [0.7, 1.0, 1.0, 0.4]
		for i: int in 3:
			var a := rim[i] + below * deep[i]
			var b := rim[i + 1] + below * deep[i + 1]
			if side > 0.0:
				kit.quad(a, rim[i], rim[i + 1], b)
			else:
				kit.quad(b, rim[i + 1], rim[i], a)
		kit.bare = false
		kit.paint(SKIN)
	kit.paint(FURROW)
	kit.on(CHEST, Vector3.ZERO, Vector3.ZERO, BULK)
	_stroke(kit, [Vector3(0.0911, 0.036, 0.0040), Vector3(0.0901, 0.056, 0.0034), Vector3(0.0826, 0.092, 0.0030), Vector3(0.0636, 0.124, 0)])
	kit.paint(CREASE)
	kit.bare = true
	kit.on(WAIST, Vector3(0.0600, 0.011, 0))
	kit.quad(Vector3(0, -0.008, 0), Vector3(0, 0, -0.007), Vector3(0, 0.009, 0), Vector3(0, 0, 0.007))
	kit.bare = false


# One sheet of skin over his belly that goes in and out three times. Each block leans back a little into the light, and what
# you see between them is their undersides. Across: the middle, the thick of the block and where it ends.
func _six_pack(kit: Facet) -> void:
	var cuts := [
		[WAIST, Vector3(0.0589, 0.0220, 0), Vector3(0.0637, 0.0238, 0.027), Vector3(0.0640, 0.028, 0.042)],
		[WAIST, Vector3(0.0622, 0.0310, 0), Vector3(0.0755, 0.0328, 0.027), Vector3(0.0654, 0.037, 0.043)],
		[WAIST, Vector3(0.0636, 0.0710, 0), Vector3(0.0683, 0.0728, 0.027), Vector3(0.0689, 0.077, 0.048)],
		[WAIST, Vector3(0.0670, 0.0800, 0), Vector3(0.0803, 0.0818, 0.027), Vector3(0.0712, 0.086, 0.049)],
		[WAIST, Vector3(0.0775, 0.1170, 0), Vector3(0.0820, 0.1188, 0.027), Vector3(0.0870, 0.123, 0.053)],
		[WAIST, Vector3(0.0825, 0.1260, 0), Vector3(0.0955, 0.1278, 0.027), Vector3(0.0915, 0.132, 0.054)],
		[CHEST, Vector3(0.0842, 0.0180, 0), Vector3(0.0884, 0.0192, 0.027), Vector3(0.0934, 0.022, 0.058)],
	]
	for row: int in cuts.size() - 1:
		var low: Array = cuts[row]
		var high: Array = cuts[row + 1]
		for side: float in [1.0, -1.0]:
			var over := Vector3(1, 1, side)
			var above := over * (BULK if high[0] == CHEST else Vector3.ONE)
			for i: int in [1, 2]:
				var a: Vector3 = low[i] * over
				var b: Vector3 = high[i] * above
				var c: Vector3 = high[i + 1] * above
				var d: Vector3 = low[i + 1] * over
				if side > 0.0:
					kit.tri(a, b, c, low[0], high[0], high[0])
					kit.tri(a, c, d, low[0], high[0], low[0])
				else:
					kit.tri(a, c, b, low[0], high[0], high[0])
					kit.tri(a, d, c, low[0], low[0], high[0])


# A line down the middle of him, from below: how far in front, how high and how wide. It may end in a point.
func _stroke(kit: Facet, path: Array[Vector3]) -> void:
	var over := Vector3(1, 1, -1)
	kit.bare = true
	for i: int in path.size() - 1:
		kit.facet(path[i], path[i] * over, path[i + 1] * over)
		if path[i + 1].z > 0.0:
			kit.facet(path[i], path[i + 1] * over, path[i + 1])
	kit.bare = false


# Tiny hips, and a belt that would fit somebody else as well.
func _belt(kit: Facet) -> void:
	kit.paint(FERN)
	kit.skin(_cuts(kit, [[HIPS, -0.078, 0.061, 0.057, 0.035], [HIPS, -0.022, 0.073, 0.084, 0.097], [HIPS, 0.047, 0.069, 0.073, 0.089]], 0.97), true, false)
	kit.paint(LEATHER)
	kit.skin(_cuts(kit, [[HIPS, 0.038, 0.075, 0.080, 0.095], [HIPS, 0.045, 0.080, 0.085, 0.100], [HIPS, 0.080, 0.077, 0.083, 0.097], [HIPS, 0.086, 0.068, 0.073, 0.087]], 0.97), false)
	kit.paint(STEEL)
	kit.on(HIPS, Vector3(0.082, 0.063, 0))
	_pad(kit, Vector3(0.018, 0.052, 0.062), Vector2(0.86, 0.88))
	kit.bare = true
	kit.paint(LEATHER)
	kit.quad(Vector3(0.0096, -0.012, 0.017), Vector3(0.0096, -0.012, -0.017), Vector3(0.0096, 0.012, -0.017), Vector3(0.0096, 0.012, 0.017))
	kit.bare = false
	for turn: float in [-0.72, -1.30, 0.72]:
		var at := Vector3(cos(turn) * 0.087, 0.050, -sin(turn) * 0.104)
		kit.paint(CANVAS)
		kit.on(HIPS, at, Vector3(0, turn, 0))
		_pad(kit, Vector3(0.040, 0.060, 0.052), Vector2(0.90, 0.88))
		kit.paint(FLAP)
		kit.on(HIPS, at + Vector3(0, 0.022, 0), Vector3(0, turn, 0))
		_pad(kit, Vector3(0.047, 0.022, 0.057), Vector2(0.80, 0.92))


# One of two that cross on his breastbone. "side" is the shoulder it hangs from.
func _bandolier(kit: Facet, side: float) -> void:
	var count := SLING.size()
	var flip_side := Vector3(1, 1, side)
	var spots: Array[Vector3] = []
	var outs: Array[Vector3] = []
	var riders: Array[int] = []
	for i: int in count:
		var out := (FACING[i] * flip_side).normalized()
		outs.append(out)
		# Down at his waist he's no wider than anybody else.
		var grown := Vector3.ONE.lerp(BULK, clampf(1.0 + SLING[i].y * 10.0, 0.0, 1.0))
		spots.append(SLING[i] * grown * flip_side + out * (OVER[i] if side < 0.0 else 0.0))
		if i in [3, 4]:
			riders.append(PEC if side > 0.0 else PEC + 1)
		else:
			riders.append(WAIST if i > 6 and i < 11 else CHEST)
	var ways: Array[Vector3] = []
	for i: int in count:
		ways.append((spots[(i + 1) % count] - spots[(i + count - 1) % count]).normalized())
	# Dark, with a stripe of brass down the middle. At play size that's all there is of it, and two of them make an X.
	for i: int in count:
		var next_one := (i + 1) % count
		var borders: Array[Array] = []
		for share: float in [1.0, 0.52, -0.52, -1.0]:
			var ends := []
			for end: int in [i, next_one]:
				var across := outs[end].cross(ways[end]).normalized() * 0.045 * CALIBRE[end]
				ends.append(_seen_from(riders[end], spots[end] + outs[end] * 0.005 + across * share))
			borders.append(ends)
		for lane: int in 3:
			if lane == 1 and i > 0 and i < LOADED:
				kit.paint(BRASS if i % 2 == 1 else GILT, 0.8)
			else:
				kit.paint(STRAP, 0.85)
			var a := borders[lane]
			var b := borders[lane + 1]
			kit.tri(a[0], b[0], b[1], riders[i], riders[i], riders[next_one])
			kit.tri(a[0], b[1], a[1], riders[i], riders[next_one], riders[next_one])
	var ahead := 0.018
	# Nobody sees what's on his back, nor what lies under the other belt.
	for i: int in range(1, LOADED):
		var line := spots[i + 1] - spots[i]
		var far := line.length()
		var way := line / far
		while ahead < far:
			var by := ahead / far
			var big := lerpf(CALIBRE[i], CALIBRE[i + 1], by)
			var at := spots[i] + line * by
			ahead += 0.037 * big
			if side > 0.0 and absf(at.z) < 0.022:
				continue
			var out := outs[i].lerp(outs[i + 1], by)
			out = (out - way * out.dot(way)).normalized()
			var rider := riders[i] if by < 0.5 else riders[i + 1]
			kit.bone = rider
			kit.place = Transform3D(Basis(out, way * side, out.cross(way * side)).scaled_local(Vector3.ONE * big), _seen_from(rider, at))
			_cartridge(kit)
		ahead -= far


# Big enough to be seen from the other end of the canyon. X is out, Y along the belt and Z where it points. Brass at both
# ends, and a dark link round the middle.
func _cartridge(kit: Facet) -> void:
	var cut: Array[Vector2] = [Vector2(0, -0.0185), Vector2(0.021, -0.0095), Vector2(0.021, 0.0095), Vector2(0, 0.0185)]
	var ridge: Array[Vector3] = [Vector3(0.009, -0.006, 0.041), Vector3(0.009, 0.006, 0.041)]
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []
	for spot: Vector2 in cut:
		front.append(Vector3(spot.x, spot.y, 0.018))
		back.append(Vector3(spot.x, spot.y, -0.036))
	kit.petty = true
	kit.paint(BRASS)
	for i: int in 3:
		kit.quad(front[i], back[i], back[i + 1], front[i + 1])
	kit.quad(back[3], back[2], back[1], back[0])
	kit.paint(GILT)
	kit.quad(front[1], front[2], ridge[1], ridge[0])
	kit.facet(front[0], front[1], ridge[0])
	kit.facet(front[2], front[3], ridge[1])
	kit.bare = true
	kit.paint(LINK)
	var hoop: Array[Vector2] = [Vector2(0, -0.0195), Vector2(0.0225, -0.0105), Vector2(0.0225, 0.0105), Vector2(0, 0.0195)]
	for i: int in 3:
		var a := hoop[i]
		var b := hoop[i + 1]
		kit.quad(Vector3(a.x, a.y, 0.005), Vector3(a.x, a.y, -0.019), Vector3(b.x, b.y, -0.019), Vector3(b.x, b.y, 0.005))
	kit.petty = false
	kit.bare = false


# A spot on his chest as another bone up there has it.
func _seen_from(rider: int, at: Vector3) -> Vector3:
	if rider == WAIST:
		return at + Vector3(0, trunk, 0)
	if rider == PEC or rider == PEC + 1:
		return at - PEC_AT * Vector3(1, 1, 1.0 if rider == PEC else -1.0)
	return at


# A knife for the big things, on his far leg, and the strap that holds it there.
func _knife(kit: Facet) -> void:
	kit.paint(LEATHER)
	kit.skin(rows(kit, FAR_THIGH, [Vector4(0.122, 0.096, 0.089, 0.087), Vector4(0.146, 0.097, 0.087, 0.087)], 7, 0.2), false, false)
	kit.on(FAR_THIGH, Vector3(0.0845, 0, 0.0704), Vector3(0, 0.873, -0.35))
	kit.plate(PackedVector2Array([Vector2(-0.022, 0.004), Vector2(0.022, 0.004), Vector2(0.026, 0.125), Vector2(0.004, 0.180), Vector2(-0.022, 0.150)]), 0.026, 0.82)
	kit.paint(STEEL)
	kit.plate(PackedVector2Array([Vector2(-0.034, -0.014), Vector2(0.034, -0.014), Vector2(0.034, 0.004), Vector2(-0.034, 0.004)]), 0.032, 0.9)
	kit.plate(PackedVector2Array([Vector2(-0.015, -0.106), Vector2(0.015, -0.106), Vector2(0.015, -0.090), Vector2(-0.015, -0.090)]), 0.030, 0.85)
	kit.paint(BLACKING)
	kit.plate(PackedVector2Array([Vector2(-0.012, -0.012), Vector2(0.012, -0.012), Vector2(0.014, -0.090), Vector2(-0.014, -0.090)]), 0.028, 0.7)


func _looks(kit: Facet) -> void:
	_head_skin(kit, [
		[SKIN, SKIN, SKIN, SKIN, SKIN, HAIR], [SKIN, SKIN, SKIN, SKIN, SKIN, HAIR], [SKIN, SKIN, SKIN, SKIN, HAIR, STRAND],
		[SKIN, SKIN, SKIN, HAIR, STRAND, HAIR], [SKIN, SKIN, SKIN, HAIR, STRAND, HAIR], [SKIN, SKIN, HAIR, STRAND, HAIR, STRAND], [HAIR, STRAND, HAIR, STRAND, HAIR, STRAND],
	])
	_eyes(kit, SKIN, PUPIL, 0.0135)
	kit.paint(STRAND)
	for i: int in 2:
		# A dark line along the edge of the lid.
		var z := eye_at.z * (1.0 - 2.0 * i)
		_mark(kit, LID + i, [Vector2(z - 0.0145, eye_at.y - 0.0115), Vector2(z - 0.0145, eye_at.y - 0.0045), Vector2(z + 0.0145, eye_at.y - 0.0045), Vector2(z + 0.0145, eye_at.y - 0.0115)], 0.0068)
		kit.on(BROW + i, Vector3.ZERO, Vector3(0, -0.42 if i == 0 else 0.42, 0))
		_pad(kit, Vector3(0.013, 0.015, 0.041), Vector2(0.9, 0.88))
	_grins(kit, 0.041)
	# A short nose with two sides to it.
	kit.paint(SKIN)
	kit.on(HEAD)
	var bridge := Vector3(_brink(0.094, 0) + 0.002, 0.094, 0)
	var tip := Vector3(_brink(0.060, 0) + 0.026, 0.060, 0)
	var under := Vector3(_brink(0.052, 0) + 0.004, 0.052, 0)
	var wing := Vector3(_brink(0.054, 0.017) - 0.001, 0.054, 0.017)
	var other := wing * Vector3(1, 1, -1)
	kit.facet(bridge, wing, tip)
	kit.facet(bridge, tip, other)
	kit.facet(wing, under, tip)
	kit.facet(other, tip, under)
	# Stripes on his cheeks, so that nobody sees him coming. The long one starts below his eye and goes round his jaw.
	kit.paint(PAINT)
	_mark(kit, HEAD, [Vector2(-0.0450, 0.048), Vector2(-0.0475, 0.071), Vector2(-0.0290, 0.068), Vector2(-0.0300, 0.055)], 0.006)
	var before := Vector3(0.0600, 0.0432, 0.0478)
	var behind := Vector3(0.0440, 0.0508, 0.0577)
	kit.on(HEAD)
	kit.bare = true
	kit.quad(before, Vector3(0.0635, 0.062, 0.0358), Vector3(0.0503, 0.070, 0.0463), behind)
	kit.quad(Vector3(0.0488, 0.010, 0.0666), before, behind, Vector3(0.0142, 0.014, 0.0676))
	# The short one runs beside it, over the widest part of his jaw.
	before = Vector3(0.0667, 0.0126, 0.0564)
	behind = Vector3(0.0590, 0.0126, 0.0609)
	kit.quad(before, Vector3(0.0717, 0.033, 0.0441), Vector3(0.0657, 0.038, 0.0459), behind)
	kit.quad(Vector3(0.0607, 0.003, 0.0609), before, behind, Vector3(0.0553, 0.006, 0.0643))
	kit.bare = false
	# Small ears. There's little to hear up there.
	for side: float in [1.0, -1.0]:
		kit.paint(SKIN)
		kit.on(HEAD, Vector3(-0.016, 0.068, 0.057 * side), Vector3(0.12 * side, (0.38 - PI / 2) * side, 0), Vector3(1, 1, side))
		# How far back and how high its corners are: wide at the top and narrow at the lobe.
		var rim: Array[Vector3] = []
		var face: Array[Vector3] = []
		for at: Vector2 in [Vector2(0.003, -0.026), Vector2(-0.009, -0.023), Vector2(-0.012, 0.018), Vector2(0.006, 0.027), Vector2(0.018, 0.014), Vector2(0.017, -0.005)]:
			rim.append(Vector3(-0.011, at.y, at.x))
			face.append(Vector3(0.011, at.y * 0.8, at.x * 0.8))
		for i: int in 6:
			kit.quad(rim[i], rim[(i + 1) % 6], face[(i + 1) % 6], face[i])
			if i in [1, 2, 3, 4]:
				kit.facet(face[0], face[i], face[i + 1])
		kit.paint(NAPE)
		kit.bare = true
		kit.quad(Vector3(0.0118, -0.012, 0.005), Vector3(0.0118, -0.010, -0.004), Vector3(0.0118, 0.012, -0.006), Vector3(0.0118, 0.015, 0.008))
		kit.bare = false
	_hair(kit)
	_headband(kit)


# The mouths he has: a crooked snarl for every day, the two everybody has, a kiss and a lower lip that can't take any more.
func _grins(kit: Facet, y: float) -> void:
	_mouths(kit, y, 0.90)
	kit.paint(MAW)
	_mark(kit, MOUTH + FLAT, [Vector2(-0.033, y - 0.014), Vector2(-0.026, y + 0.006), Vector2(-0.004, y + 0.012), Vector2(0.027, y + 0.013), Vector2(0.036, y - 0.012)], 0.005)
	# A battle cry needs room.
	_mark(kit, MOUTH + YELL, [Vector2(-0.020, y - 0.033), Vector2(-0.030, y - 0.006), Vector2(-0.023, y + 0.012), Vector2(0.023, y + 0.012), Vector2(0.030, y - 0.006), Vector2(0.020, y - 0.033)], 0.0035)
	kit.paint(TEETH)
	_mark(kit, MOUTH + FLAT, [Vector2(-0.0285, y - 0.0095), Vector2(-0.0235, y + 0.003), Vector2(-0.004, y + 0.0085), Vector2(0.0245, y + 0.0095), Vector2(0.0315, y - 0.0085)], 0.0065)
	kit.petty = true
	kit.paint(MAW)
	_mark(kit, MOUTH + FLAT, [Vector2(-0.0270, y - 0.0042), Vector2(-0.0265, y - 0.0026), Vector2(0.0290, y + 0.0012), Vector2(0.0295, y - 0.0004)], 0.0080)
	for z: float in [-0.014, -0.002, 0.010, 0.021]:
		_mark(kit, MOUTH + FLAT, [Vector2(z - 0.0007, y - 0.008), Vector2(z - 0.0007, y + 0.006), Vector2(z + 0.0007, y + 0.006), Vector2(z + 0.0007, y - 0.008)], 0.0080)
	kit.petty = false
	# The shadow under his lower lip.
	kit.paint(NAPE)
	_mark(kit, MOUTH + FLAT, [Vector2(-0.010, y - 0.0230), Vector2(-0.010, y - 0.0200), Vector2(0.008, y - 0.0200), Vector2(0.008, y - 0.0230)])
	kit.paint(LIPS)
	for side: float in [1.0, -1.0]:
		kit.on(SMOOCH, Vector3(_brink(y, 0.0) + 0.016, y + 0.006 * side, 0), Vector3(0, 0, 0.26 * side))
		_pad(kit, Vector3(0.040, 0.014, 0.028), Vector2(0.60, 0.8))
	kit.on(POUT, Vector3(_brink(y - 0.012, 0.0) + 0.007, y - 0.012, 0))
	_pad(kit, Vector3(0.022, 0.015, 0.042), Vector2(0.9, 0.85))
	kit.paint(MAW)
	_mark(kit, POUT, [Vector2(-0.026, y - 0.011), Vector2(-0.015, y + 0.005), Vector2(0.015, y + 0.005), Vector2(0.026, y - 0.011)], 0.005)


# Big fat curls, from his forehead down to his shoulders: where each grows, where it ends, how fat it is and which way its
# end turns. The last ones swing.
func _hair(kit: Facet) -> void:
	var curls := [
		[Vector3(0.036, 0.152, 0.016), Vector3(0.108, 0.192, 0.056), 0.038, Vector3(1, -0.4, 0.2)],
		[Vector3(0.030, 0.152, -0.024), Vector3(0.094, 0.196, -0.072), 0.038, Vector3(0.5, 0.2, -1)],
		[Vector3(0.012, 0.142, 0.002), Vector3(0.062, 0.207, 0.012), 0.046, Vector3(1, -0.2, 0.2)],
		[Vector3(-0.040, 0.130, 0), Vector3(-0.066, 0.211, -0.008), 0.052, Vector3(-1, 0, 0.1)],
		[Vector3(0.004, 0.140, 0.040), Vector3(0.030, 0.190, 0.122), 0.046, Vector3(0.3, -0.3, 1)],
		[Vector3(0.004, 0.140, -0.040), Vector3(0.026, 0.186, -0.134), 0.046, Vector3(0.2, -0.2, -1)],
		[Vector3(-0.036, 0.118, 0.046), Vector3(-0.064, 0.174, 0.170), 0.056, Vector3(0, -0.2, 1)],
		[Vector3(-0.036, 0.118, -0.044), Vector3(-0.056, 0.186, -0.156), 0.055, Vector3(0, 0.3, -1)],
		[Vector3(-0.070, 0.116, 0.008), Vector3(-0.184, 0.182, 0.028), 0.062, Vector3(-1, 0, 0.2)],
		[Vector3(-0.046, 0.078, 0.050), Vector3(-0.080, 0.090, 0.212), 0.060, Vector3(0, 0.6, 1)],
		[Vector3(-0.040, 0.078, -0.050), Vector3(-0.052, 0.098, -0.214), 0.060, Vector3(0, 0.6, -1)],
		[Vector3(-0.078, 0.070, 0), Vector3(-0.232, 0.090, 0.011), 0.066, Vector3(-0.5, 1, 0)],
		[Vector3(-0.048, 0.034, 0.050), Vector3(-0.084, -0.006, 0.236), 0.065, Vector3(0, 1, 0.4)],
		[Vector3(-0.042, 0.034, -0.050), Vector3(-0.058, -0.004, -0.240), 0.065, Vector3(0, 1, -0.4)],
		[Vector3(-0.072, 0.020, 0), Vector3(-0.228, -0.032, 0), 0.070, Vector3(-0.4, 1, 0)],
	]
	for i: int in curls.size():
		_curl(kit, curls[i][0], curls[i][1], curls[i][2], curls[i][3])
	for i: int in LOCKS.size():
		_lock(kit, LOCKS[i], TURNS[i])
	# And a sideburn in front of each ear.
	kit.paint([HAIR[1], HAIR[1], HAIR[2]], 0.95)
	for side: float in [1.0, -1.0]:
		for tooth: Array in [[-0.008, 0.028, Vector2(0.016, 0.046)], [0.024, 0.045, Vector2(0.037, 0.074)]]:
			var spots: Array[Vector3] = []
			for at: Vector2 in [Vector2(tooth[0], 0.106), tooth[2], Vector2(tooth[1], 0.106)]:
				spots.append(Vector3(at.x, at.y, (0.0605 - 0.15 * at.x) * side))
			if side < 0.0:
				spots.reverse()
			kit.on(HEAD)
			kit.facet(spots[0], spots[1], spots[2])


# It swells in the middle and its end rolls over to one side. Where it grows it's open.
func _curl(kit: Facet, at: Vector3, tip: Vector3, wide: float, roll: Vector3) -> void:
	var tall := at.distance_to(tip)
	var up := (tip - at) / tall
	var aside := (roll - up * roll.dot(up)).normalized()
	kit.bone = HEAD
	kit.place = Transform3D(Basis(aside, up, aside.cross(up)), at)
	var peak := kit.place * Vector3(wide * 0.60, tall, 0)
	var rings: Array[Facet.Ring] = [
		kit.ring(0, wide * 0.72, wide * 0.72, wide * 0.72, 5),
		kit.ring(tall * 0.40, wide, wide, wide, 5, 0.35, Vector2(-0.10 * wide, 0)),
		kit.ring(tall * 0.78, wide * 0.70, wide * 0.70, wide * 0.70, 5, 0.70, Vector2(0.06 * wide, 0)),
	]
	for i: int in 5:
		var j := (i + 1) % 5
		for level: int in 2:
			var low := rings[level].at
			var high := rings[level + 1].at
			_comb(kit, low[i], high[i], high[j])
			_comb(kit, low[i], high[j], low[j])
		_comb(kit, rings[2].at[i], peak, rings[2].at[j])


# His hair swallows light, the sword's as well, or at play size he'd seem to wear a green helmet. So it isn't lit at all:
# every side of it is painted the way it looks in the sun.
func _comb(kit: Facet, a: Vector3, b: Vector3, c: Vector3) -> void:
	kit.paint(_sunlit((b - a).cross(c - a)), 0.95)
	kit.tri(a, b, c)


func _sunlit(way: Vector3) -> Array:
	var light := clampf(way.normalized().dot(Vector3(0.26, 0.84, 0.47)) * 1.2 + 0.8, 0.0, 2.0)
	var tone: Color = HAIR[2].lerp(HAIR[1], light) if light < 1.0 else HAIR[1].lerp(HAIR[0], light - 1.0)
	return [tone, tone, HAIR[2]]


# One that hangs down his neck and swings. "side" is where its end turns.
func _lock(kit: Facet, first: int, side: float) -> void:
	kit.on(first)
	var rings := [kit.ring(-0.034, 0.036, 0.036, 0.036, 5), kit.ring(0.022, 0.050, 0.050, 0.046, 5, 0.35)]
	kit.on(first + 1)
	rings.append(kit.ring(0.004, 0.050, 0.050, 0.046, 5, 0.70, Vector2(-0.006 * side, 0)))
	var thin := kit.ring(0.046, 0.034, 0.034, 0.034, 5, 1.05, Vector2(0.008 * side, 0))
	rings.append(thin)
	# Hanging down, its bones have Y at the floor and Z away from us.
	for i: int in 5:
		var turn := TAU * (i + 0.5) / 5.0 + 0.5
		kit.around.append(_sunlit(Vector3(cos(turn), 0.1, -sin(turn))))
	kit.paint(HAIR, 0.95)
	kit.skin(rings, false, false)
	kit.around = []
	kit.paint(_sunlit(Vector3(0, -0.2, 1)), 0.95)
	kit.spike(thin, Vector3(0.036 * side, 0.082, 0))


# Up in front and down behind, where it's tied in his hair.
func _headband(kit: Facet) -> void:
	var rings := []
	for cut: Vector2 in [Vector2(0.104, 0.000), Vector2(0.106, 0.010), Vector2(0.162, 0.013), Vector2(0.165, 0.000)]:
		var spots := PackedVector3Array()
		for at: Vector2 in _mirrored(_girth(minf(cut.x, 0.125), cut.y)):
			spots.append(Vector3(at.x, cut.x + 0.20 * (at.x - 0.06), at.y))
		rings.append(Facet.Ring.new(HEAD, spots))
	kit.on(HEAD)
	kit.paint(CLOTH, 0.85)
	kit.around = _twice([CLOTH, CLOTH, FOLDED, CLOTH, FOLDED, CLOTH])
	kit.skin(rings, false, false)
	kit.around = []
	# The knot, and both ends: how far each fold is from a straight line, how wide the cloth is there and how far it
	# stands out.
	kit.on(TAIL, Vector3(0, 0.006, 0))
	kit.paint(FOLDED, 0.85)
	kit.box(Vector3(0.040, 0.034, 0.036), Vector2(0.75, 0.75))
	for i: int in 2:
		var folds := [Vector3(0.0, 0.014, 0.0), Vector3(-0.020, 0.030, 0.012), Vector3(0.018, 0.040, -0.012), Vector3(-0.010, 0.042, 0.012), Vector3(0.0, 0.040, -0.010)]
		if i == 1:
			folds = [Vector3(0.0, 0.014, 0.0), Vector3(0.016, 0.030, -0.012), Vector3(-0.016, 0.040, 0.012), Vector3(0.012, 0.043, -0.012), Vector3(0.0, 0.040, 0.010)]
		_streamer(kit, TAIL + i * 4, folds, _tails[i].link)


# A stiff strip of cloth that is folded where its links meet and cut off on the slant.
func _streamer(kit: Facet, first: int, folds: Array, each: float) -> void:
	var links := folds.size() - 1
	for i: int in links:
		var a: Vector3 = folds[i]
		var b: Vector3 = folds[i + 1]
		var last := i == links - 1
		var end := first + (i if last else i + 1)
		var high := each if last else 0.0
		var corners := [
			Vector3(a.x + a.y, 0, a.z), Vector3(b.x + b.y, high + (0.026 if last else 0.0), b.z),
			Vector3(b.x - b.y, high - (0.030 if last else 0.0), b.z), Vector3(a.x - a.y, 0, a.z),
		]
		for turn: Array in [[0, 1, 2], [0, 2, 3]]:
			var riders: Array[int] = []
			for k: int in turn:
				riders.append(end if k in [1, 2] else first + i)
			kit.paint(CLOTH if (i + turn[1]) % 2 == 0 else FOLDED, 0.85)
			kit.tri(corners[turn[0]], corners[turn[1]], corners[turn[2]], riders[0], riders[1], riders[2])
			# The back is a little smaller than the front, or the two would cancel each other out in the light.
			var last_one: Vector3 = corners[turn[2]] * (Vector3(0.5, 1, 1) if i == 0 and turn[2] == 3 else Vector3.ONE)
			kit.paint(FOLDED if (i + turn[1]) % 2 == 0 else CLOTH, 0.85)
			kit.tri(corners[turn[0]], last_one, corners[turn[1]], riders[0], riders[2], riders[1])


# Half an outline of his head at some height, this much bigger all round.
func _girth(y: float, out: float) -> Array:
	var i := 0
	while i < skull_cuts.size() - 2 and skull_cuts[i + 1][0] < y:
		i += 1
	var by: float = (y - skull_cuts[i][0]) / (skull_cuts[i + 1][0] - skull_cuts[i][0])
	var half := []
	for k: int in skull_cuts[i][1].size():
		var at: Vector2 = (skull_cuts[i][1][k] as Vector2).lerp(skull_cuts[i + 1][1][k], by)
		half.append(at + at.normalized() * out)
	return half


# --- What moves by itself ------------------------------------------------------------------------


# His legs are short for all the places he wants to put his feet, so where they don't reach the ground he goes lower.
func solve(planted: bool) -> void:
	if planted:
		for leg: int in 2:
			var joint := Vector2(-sin(dials[YAW]), cos(dials[YAW])) * hip * (1.0 - 2.0 * leg) + Vector2(dials[HIP_X], 0)
			var apart := joint.distance_to(Vector2(dials[NEAR_X + leg * 4], dials[NEAR_Z + leg * 4]))
			dials[HIP_Y] = minf(dials[HIP_Y], dials[NEAR_Y + leg * 4] + ankle + sqrt(maxf(0.0, pow(thigh + shin, 2) * 0.995 - apart * apart)))
	super(planted)


# With the spine in place and the arms still to come: a breath that lifts everything he has up there, and the pecs.
func carry() -> void:
	super()
	# Most of the turn is in his waist, so that his belly looks where his chest does.
	bones[WAIST].basis = bones[WAIST].basis * Basis(Vector3.UP, -0.28 * dials[TWIST])
	# We look up at him from below, so he bows a little to look us in the eye.
	var tilted := Basis(Vector3.RIGHT, _bowed) * bones[HEAD].basis
	for bone: int in [HEAD, HAT, FACE]:
		bones[bone].basis = tilted.scaled_local(Vector3.ONE * SMALL)
		bones[bone].origin += _craned
	# Standing, the wind has his headband over his far shoulder. On the move it streams out behind him, whichever way he
	# looks, and against a wall or on his back it hangs.
	var rush := 0.0 if _slack else _rush()
	var behind := 1.0 if _slack else rush
	breeze.x = lerpf(-1.2, 2.6, rush)
	for i: int in 2:
		var way := Vector3(-0.36 + 0.30 * i, -1, 0.25) if _slack else CALM[i].lerp(WIND[i], rush)
		way = way.lerp(Vector3(0.30, -1, 0.20), laid)
		# The knot is at the far temple when they go that way, or his hair would hide a third of them.
		_tails[i].at = Vector3(-0.012, 0.137 - 0.018 * i, -0.084).lerp(Vector3(-0.085, 0.102 - 0.026 * i, -0.045), behind)
		_tails[i].rest = (tilted.inverse() * way).normalized()
		_tails[i].link = lerpf(0.118, 0.128, rush)
		_tails[i].arc = LIFT[i] * rush
	shoulder = SHOULDER + Vector3(-0.004, 0.012, 0.007) * _breath
	var chest := bones[CHEST]
	chest.basis = chest.basis.scaled_local(Vector3(1.0 + 0.09 * _breath, 1.0 + 0.03 * _breath, 1.0 + 0.05 * _breath))
	bones[CHEST] = chest
	for i: int in 2:
		var up: float = _pop[i]
		var swell := Basis(Vector3.BACK, 0.35 * up).scaled_local(Vector3(1.0 + 0.30 * up, 1.0 + 0.10 * up, 1.0 + 0.05 * up))
		bones[PEC + i] = chest * Transform3D(swell, PEC_AT * Vector3(1, 1, 1 - 2 * i) + Vector3(0.026, 0.026, 0) * up)
	if _dab > 0.0:
		# The fist waits below his chin, where it hides nothing, and goes up beside his far eye.
		var fist := Vector3(0.137, -0.130, -0.170).lerp(Vector3(0.084, 0.020 * sin(clock * 11.0), -0.160), _wipe)
		_place(OFF_X, -trigger, bones[HEAD] * fist, Vector3(1, -0.8, 0.3), smoothstep(0.0, 1.0, _dab))


func fuss(dt: float) -> void:
	super(dt)
	_pop = Vector2.ZERO
	_breath = 0.0
	_apart = move_toward(_apart, _wide, dt / 0.3)
	_dab = move_toward(_dab, _weep, dt / 0.3)
	_wide = 0.0
	_weep = 0.0
	_wipe = 0.0
	_slack = false
	_bowed = move_toward(_bowed, _bow, dt * 0.9)
	_bow = 0.0
	_craned = _craned.move_toward(_yearn, dt * 0.25)
	_yearn = Vector3.ZERO
	_hard = _hard.move_toward(_flex, dt / 0.15)
	_flex = Vector2.ZERO
	_rolled = move_toward(_rolled, _roll, dt / 0.3)
	_roll = 0.0
	if armed >= 0.5 and _rolled > 0.0 and not (_double or _giant):
		# The sword stays as it is, and his hand turns round the handle.
		var held := bones[GUN].basis.orthonormalized()
		bones[HAND].basis = bones[HAND].basis.orthonormalized().slerp(Basis(held.x, -0.65) * held, _rolled)
		bones[GUN].origin = bones[HAND] * grasp
	for i: int in 2:
		bones[FOOT + i * 4].basis = Basis(Vector3.UP, _apart * (2 * i - 1)) * bones[FOOT + i * 4].basis
		# The biceps lies inside his arm until he shows it.
		var swell := Vector3(0.10, 0.90, 0.70).lerp(Vector3(1.75, 1, 1.25), _hard[i])
		bones[PEAK + i] = bones[ARM + i * 4] * Transform3D(Basis.from_scale(swell), Vector3(-0.066 - 0.028 * _hard[i], 0.115, 0))
		# A joint grows wider as it bends, and his are wide enough.
		for joint: int in [ARM + i * 4 + 1, THIGH + i * 4 + 1]:
			var folded := smoothstep(0.4, 1.5, bones[joint - 1].basis.y.angle_to(bones[joint + 1].basis.y))
			bones[joint].basis.x *= lerpf(1.0, 0.65, folded)


func _make_faces() -> void:
	# He narrows his eyes at everything, unless he's shouting.
	if mouth != YELL:
		drowsy = maxf(drowsy, 0.26)
	super()
	for i: int in 2:
		# The inner ends go down when he scowls, and up when he's sad.
		bones[BROW + i].basis = bones[FACE].basis * Basis(Vector3.RIGHT, (2.0 * i - 1.0) * scowl)
	if _lips != PLAIN:
		for i: int in 3:
			bones[MOUTH + i] = GONE
	bones[SMOOCH] = bones[FACE] if _lips == KISS else GONE
	bones[POUT] = bones[FACE] * Transform3D(Basis.IDENTITY, Vector3(0, 0.0022 * sin(clock * 38.0), 0)) if _lips == SOB else GONE
	_lips = PLAIN


# How fast he's on his way, from 0 to 1.
func _rush() -> float:
	return clampf(speed / 6.0 + absf(rise) / 8.0, 0.0, 1.0)


func drape(stage: Transform3D) -> void:
	if _dab > 0.0:
		# Round the back of his head to the fist, over his fingers and out of it at the top.
		var fist := bones[OFF_HAND]
		var cheek := bones[HEAD] * Vector3(-0.020, 0.030, -0.105)
		var grip_at := fist * Vector3(0, 0.055, 0.070)
		var spots: Array[Vector3] = [cheek, cheek.lerp(grip_at, 0.5), grip_at, fist * Vector3(-0.015, 0.140, 0.066)]
		for i: int in 4:
			_tails[1].pin(i + 1, _tails[1].spots[i + 1].lerp(stage * spots[i], _dab))
	super(stage)
	# You know him by those two ends, so where they matter most there's more of them.
	for i: int in 8:
		bones[TAIL + i].basis.x *= lerpf(1.0, 1.15, maxf(_rush(), _dab))


# --- Acts ----------------------------------------------------------------------------------------

# Knees up to his belt.
const STAMPEDE := [
	Vector4(0, 0.35, 0.03, -0.30), Vector4(0.12, 0.12, 0, 0), Vector4(0.30, -0.29, 0.02, 0.65),
	Vector4(0.44, -0.41, 0.27, 1.30), Vector4(0.63, 0.03, 0.42, 0.75), Vector4(0.82, 0.34, 0.29, -0.15),
]


# How high each pec is, this long into the tune.
func _dance(t: float) -> Vector2:
	var high := Vector2.ZERO
	for beat: Vector2 in RHYTHM:
		var past := clampf((t - beat.x) / 0.22, 0.0, 1.0)
		high[int(beat.y)] += sin(past * PI)
	return high


# Fists on his waist and the elbows out, so that you can't see past him.
func _across(near: float, far: float) -> void:
	_ease(GUN_X, Vector3(0.04, -0.28, 0.04), Vector3(-1, 0.1, 0.1), near)
	_ease(OFF_X, Vector3(-0.04, -0.28, 0.05), Vector3(1, 0.1, -0.1), far)


# Legs wide apart and straight, and each foot turned out its own way.
func _plant(more: float) -> void:
	near_foot(-strides - more, 0, 0.115)
	far_foot(strides + more, 0, -0.100)
	dials[TOES] = 1.75
	dials[SPLAY] = 0.35
	_wide = 0.80


# The sword beside his head, and the other fist hanging there like a bucket of sand. Without a sword both are on his waist.
# "give" is how much a landing shakes them.
func _at_rest(give := 0.0) -> void:
	arms(Vector3(-0.12, 0.05 + 0.10 * give, 0.16), along(Vector3(-0.05, 1, 0.05), 0.3), Vector3(0.03 + 0.12 * give, -0.435 + 0.22 * give, 0.09), 0.0, Vector3(0, -1, -0.1), Vector3(0.7, 0.1, -0.6), 0.0)
	_across(1.0 - _has, 1.0 - _has)
	_roll = 0.0 if _double or _giant else 1.0


func sober(by: float, footing: Footing) -> void:
	super(by, footing)
	_pop *= 1.0 - by
	_flex *= 1.0 - by
	_yearn *= 1.0 - by
	_bow *= 1.0 - by
	if by > 0.5:
		_lips = PLAIN
	if footing == Footing.STANDING:
		_ease(OFF_X, Vector3(0.03, -0.435, 0.09), Vector3(0.7, 0.1, -0.6), by)


# Look at these.
func _guns(near: float, far: float, squeeze := 0.0) -> void:
	_ease(GUN_X, Vector3(-0.19 + 0.03 * squeeze, 0.235, 0.06), Vector3(-1, -0.15 + 0.2 * squeeze, 0.3), near)
	_ease(OFF_X, Vector3(0.19 - 0.03 * squeeze, 0.235, -0.06), Vector3(1, -0.15 + 0.2 * squeeze, -0.3), far)
	_flex = Vector2(near, far)


# He leans over to the arm on that side, near is 1 and far -1, the arm comes up to him, and there they meet.
func _smooch(side: float, by: float) -> void:
	var near := side > 0.0
	if near:
		_ease(GUN_X, Vector3(-0.125, 0.375, 0.03), Vector3(-1, 0, -0.2), by)
	else:
		_ease(OFF_X, Vector3(0.125, 0.375, 0.08), Vector3(1, 0, -0.2), by)
	var there := {BEND: -0.08, TWIST: 0.54, SIDE: 0.12 if near else -0.28, NOD: -0.45 if near else 0.30, GAZE: 2.89 if near else 0.25, COCK: 0.0}
	for dial: int in there:
		dials[dial] = lerpf(dials[dial], there[dial], by)
	_yearn += Vector3(-0.052 * side, -0.005, 0) * by
	if by > 0.4:
		_lips = KISS


# His pecs dance for a while. Then he remembers that he has another arm, and that he loves it.
func idle() -> void:
	var t := fmod(since, 6.8)
	var breath := sin(clock * 2.2)
	var up := _during(t, 3.5, 4.0, 6.0, 6.6)
	var love := _during(t, 3.7, 4.2, 5.9, 6.5)
	var squeeze := 0.5 - 0.5 * cos(clock * 8.0)
	var bare := 1.0 - _has
	_breath = 0.3 + 0.7 * breath
	_pop = _dance(fmod(t, 1.7)) * (1.0 - up)
	var tilt := _pop.x - _pop.y
	hips(0.0, stands + 0.005 * breath, leans, 0.90)
	_plant(0.0)
	torso(-0.05 - 0.02 * breath, 0.72 - 0.18 * love, 0.09 * tilt)
	head(lerpf(0.02 - aim.angle() * 0.45, 0.14, love), lerpf(1.12, 0.20, love), 0.09 * tilt)
	_bow = 0.18 * (1.0 - love)
	_at_rest()
	_guns(bare * up, up, squeeze)
	brows = Vector2(0.010 * _pop.x, 0.010 * _pop.y) + Vector2.ONE * 0.006 * love
	scowl = 0.42 * (1.0 - love)
	drowsy = lerpf(0.28, 0.42, love)
	mouth = GRIN if love > 0.6 else FLAT
	_smooch(-1.0, _during(t, 4.85, 5.10, 5.50, 5.75))


# The way a wardrobe would run.
func run() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var beat := cos(TAU * stride * way)
	var stamp := cos(2.0 * TAU * (stride * way - 0.44))
	hips(0.02, crouches - 0.015 + 0.036 * stamp, rushes if way > 0.0 else -0.10, 0.34 - 0.18 * beat)
	pace(STAMPEDE, stride * way, 0.085, -0.085, 1.14 if way > 0.0 else 0.85)
	torso(-0.12, 0.35 + 0.30 * beat)
	head(0.10 - aim.angle() * 0.40, 0.42)
	# The fist with the sword stays low and behind him, out of his face.
	var near := swing(lerpf(-0.20, -0.55, _has) - lerpf(0.80, 0.45, _has) * beat, lerpf(1.60, 1.35, _has), 0.20, 0.12)
	var far := swing(-0.15 + 0.95 * beat, 1.60, -0.18, -0.10)
	arms(near[0], Vector3(-1, -0.05 + 0.20 * beat, 0.12), far[0], 0.0, near[1], far[1], 0.0)
	_pop = Vector2.ONE * 0.30 * (1.0 - stamp)
	scowl = 0.45


func leap() -> void:
	var up := clampf(rise / 22.0, 0, 1)
	hips(0.0, 0.700, 0.10, 0.42)
	near_foot(0.18, lerpf(0.28, 0.42, up), 0.090, 0.35)
	far_foot(-0.29, lerpf(0.02, 0.07, up), -0.085, 1.15)
	torso(-0.12, 0.18)
	head(-0.25 - aim.angle() * 0.40, 0.45)
	arms(Vector3(-0.23, -0.25, 0.13), along(Vector3(-1.0, 0.10, 0.15), 0.35), Vector3(0.15, 0.43, -0.02), 0.0, Vector3(-0.8, -0.2, 0.6), Vector3(0.6, -0.4, -0.6), 0.0)
	mouth = YELL


# Off the wall, and he's an archer: one fist far out in front and the other behind his ear.
func kick() -> void:
	hips(0.02, 0.725, 0.42, 0.45)
	near_foot(-_off_the_rock(), lerpf(0.30, 0.14, minf(since / 0.2, 1.0)), 0.060, 1.35)
	far_foot(0.27, 0.46, -0.050, 1.0)
	torso(-0.10, 0.30)
	head(-0.20 - aim.angle() * 0.40, 0.75)
	arms(Vector3(-0.21, 0.19, 0.10), along(Vector3(-0.35, 1, 0.1), 0.35), Vector3(0.41, 0.18, -0.06), 0.0, Vector3(-1, -0.3, 0.3), Vector3(0.6, -0.6, -0.4), 0.0)
	mouth = YELL


# Nobody has told him that there's nothing under him.
func fall() -> void:
	var turn := clock * 2.7
	var beat := cos(TAU * turn)
	hips(0.0, 0.710, 0.08, 0.40 - 0.16 * beat)
	pace(STAMPEDE, turn, 0.085, -0.085, 1.14)
	torso(-0.06, 0.12 + 0.22 * beat)
	head(0.22 - aim.angle() * 0.40, 0.50)
	var near := swing(lerpf(0.10, -0.55, _has) - lerpf(0.95, 0.50, _has) * beat, lerpf(1.70, 1.35, _has), 0.25, 0.12)
	var far := swing(0.10 + 0.95 * beat, 1.70, -0.22, -0.10)
	arms(near[0], Vector3(-1, 0.30, 0.12), far[0], 0.0, near[1], far[1], 0.0)
	mouth = YELL
	brows = Vector2.ONE * 0.010


func flip() -> void:
	var t := clampf(since / 0.34, 0, 1)
	var ball := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.75, 1.0, t))
	dials[SPIN] = TAU * smoothstep(0.0, 1.0, t)
	hips(-0.08 * ball, lerpf(0.72, 0.56, ball), 0.10 + 0.55 * ball, 0.25)
	near_foot(lerpf(0.12, 0.07, ball), lerpf(0.22, 0.44, ball), 0.080, 0.6)
	far_foot(lerpf(0.02, 0.12, ball), lerpf(0.10, 0.40, ball), -0.080, 0.8)
	torso(0.45 * ball, 0.10)
	head(0.55 * ball, 0.35)
	arms(Vector3(0.22, -0.20, 0.13), Vector3(1.0, -0.35, 0.15), Vector3(0.22, -0.25, 0.00), 0.0, Vector3(-0.6, -0.8, 0.5), Vector3(-0.6, -0.8, -0.5), 0.0)
	mouth = GRIN


# On his knees, like at the end of a guitar solo.
func slide() -> void:
	var way := 1.0 if speed >= 0 else -1.0
	var thrill := sin(clock * 30.0) * 0.012
	hips(-0.10 * way, 0.345, -0.34 * way, 0.50 if way > 0.0 else 1.15)
	if way < 0:
		dials[TOES] = PI
	dials[SPLAY] = 0.30
	near_foot(-0.30 * way, -0.01, 0.120, 2.9)
	far_foot(-0.30 * way, -0.01, -0.120, 2.9)
	torso(-0.20 * way, 0.30)
	head(-0.30 - aim.angle() * 0.30, 0.70)
	arms(Vector3(-0.31, 0.25 + thrill, 0.20), Vector3(-0.50, 1, 0.1), Vector3(0.33, 0.25 - thrill, -0.14), 1.0, Vector3(-0.5, -0.9, 0.2), Vector3(0.5, -0.9, -0.2), 0.0)
	_breath = 1.0
	mouth = YELL


# Down on both boots and up again at once. Somebody might be looking.
func land() -> void:
	var press := exp(-since * 10.0) * thud
	hips(-0.02, lerpf(stands, 0.50, press), leans + 0.24 * press, 0.90)
	_plant(0.05 * press)
	torso(-0.05 + 0.28 * press, 0.72)
	head(0.02 - 0.10 * press - aim.angle() * 0.40, 1.12)
	_at_rest(press)
	_bow = 0.18
	scowl = 0.42
	drowsy = 0.28


func cling() -> void:
	super()
	_bow = 0.16
	drowsy = 0.35


# One hand and one boot, like an ape on a tower. The rest of him hangs out over the canyon, where everybody can see it.
func _holds(wall: float) -> void:
	var sway := 0.02 * sin(clock * 2.6)
	hips(-0.22 + sway, 0.660, -0.16, 1.25)
	near_foot(-0.50, 0.30 + sway, 0.140, 0.70)
	far_foot(wall, 0.02 + _catches(0.0), -0.060, -1.20)
	dials[ASTRIDE] = -1.0
	torso(-0.05, 0.25, -0.05)
	head(-0.10 + 0.40 * aim.y, 2.4)
	arms(Vector3(-0.10, -0.30, 0.12), Vector3(-0.60, 0.80, 0.10), Vector3(0.2, 0.1, 0), 0.0, Vector3(-0.3, -1, 0.3), Vector3(0.8, -0.2, -0.5), 0.0)
	grab(-1, Vector3(0.135, 1.34, -0.11), Vector3(0.3, 0.5, -0.6))
	mouth = YELL if since < 0.5 else GRIN


# The ape has turned round: he hangs from the same hand, one sole flat on the rock behind him and the other leg out over the canyon.
func _backed(wall: float) -> void:
	hips(0.12, 0.62, 0.10, 0.30)
	near_foot(wall, 0.42, 0.100, PI / 2)
	far_foot(0.50 + 0.03 * sin(clock * 1.9), 0.10, -0.060, 0.70)
	torso(0.02, -0.40)
	head(-aim.angle() * 0.20, 0.80)
	arms(Vector3(0.26, -0.14, 0.12), Vector3(0.75, 0.70, 0.10), Vector3(-0.2, 0.2, 0), 0.0, Vector3(-0.3, -1, 0.4), Vector3(0.7, 0.7, -0.3), 0.0)
	# Without a sword he has that thumb behind his belt.
	_ease(GUN_X, Vector3(0.11, -0.35, 0.04), Vector3(-1, -0.3, 0.5), 1.0 - _has)
	grab(-1, Vector3(-0.135, 1.34, -0.11), Vector3(-0.5, -0.3, -0.7))
	_slack = true


func _sags(more: float) -> void:
	dials[HIP_Y] -= 0.07 * more
	dials[FAR_Y] += 0.06 * more


# A leg as high as it goes, like a pitcher in the last inning.
func poise(footing: Footing, strain: float) -> void:
	super(footing, strain)
	if footing == Footing.STANDING:
		var on := _drawn(strain)
		var kick := on.x * on.x * (1.0 - on.y)
		dials[FAR_X] += 0.14 * kick
		dials[FAR_Y] += 0.32 * kick
		dials[FAR_PITCH] -= 0.9 * kick


# And at the end of it he can't keep quiet any longer.
func cock(by: float, strain: float, footing: Footing) -> void:
	super(by, strain, footing)
	if armed > 0.5 and by > 0.4 and strain > 0.8:
		mouth = YELL


# Both arms up and everything he has in his lungs. Somewhere a flock of birds takes off.
func _roar(by: float) -> void:
	if by <= 0.0:
		return
	var shake := 0.008 * sin(clock * 55.0)
	# Up and out rather than straight up: his fists stay under 1.435.
	_ease(GUN_X, Vector3(-0.28 + shake, 0.235, 0.06), Vector3(-1, 0.1, 0.3), by)
	_ease(OFF_X, Vector3(0.28 + shake, 0.235, -0.06), Vector3(1, 0.1, -0.3), by)
	dials[NOD] = lerpf(dials[NOD], -0.62, by)
	dials[GAZE] = lerpf(dials[GAZE], 0.45, by)
	dials[BEND] = lerpf(dials[BEND], -0.24, by)
	_breath = maxf(_breath, by)
	_bow *= 1.0 - by
	if by > 0.5:
		mouth = YELL
		scowl = 0.5


# Which arm gets a look and a kiss, this long into a round of 3.2 seconds: the near one at 0, the far one half a round later.
# Everything goes on the turn of his head.
func _kisses(t: float) -> void:
	var near := _during(t, 0.0, 0.35, 1.25, 1.6)
	var far := _during(t, 1.6, 1.95, 2.85, 3.2)
	dials[GAZE] += 1.25 * near - 1.0 * far
	dials[NOD] += 0.10 * (far - near)
	dials[SIDE] += 0.05 * (near - far)
	drowsy = 0.40 * maxf(near, far)
	_bow *= 1.0 - maxf(near, far)
	mouth = GRIN
	_smooch(1.0, _during(t, 0.55, 0.78, 1.12, 1.35))
	_smooch(-1.0, _during(t, 2.15, 2.38, 2.72, 2.95))


# First everybody has to hear it. Then both of them, and one kiss each: he doesn't have a favourite.
func win() -> void:
	var roar := 1.0 - smoothstep(1.15, 1.45, since)
	var t := fmod(maxf(0.0, since - 1.3), 4.2)
	var squeeze := (0.5 - 0.5 * cos(clock * 8.0)) * (1.0 - roar)
	hips(0.0, stands - 0.015 - 0.020 * squeeze, -0.04, 0.95)
	_plant(0.02)
	torso(-0.08, 0.54)
	head(-0.06, 1.20)
	arms(Vector3.ZERO, Vector3(-0.10, 1, 0.05), Vector3.ZERO, 0.0, Vector3(-1, 0, 0), Vector3(1, 0, 0), 0.0)
	_guns(1.0, 1.0, squeeze)
	_bow = 0.18
	_breath = 0.6
	mouth = GRIN
	if t > 1.0:
		_kisses(t - 1.0)
	else:
		_pop = Vector2.ONE * absf(sin(clock * 9.0))
	_roar(roar)


# His upper half comes down on its cut like a bust on a shelf, and flexes. His legs are planted just as wide.
func encore() -> void:
	var t := maxf(0.0, cue)
	hips(0.0, stands - 0.015, -0.04, 0.95)
	_plant(0.02)
	torso(-0.08, 0.54)
	head(-0.06, 1.20)
	arms(Vector3.ZERO, Vector3(-0.10, 1, 0.05), Vector3.ZERO, 0.0, Vector3(-1, 0, 0), Vector3(1, 0, 0), 0.0)
	_guns(1.0, 1.0, 0.5 - 0.5 * cos(t * 11.0))
	_bow = 0.18
	_breath = 0.6
	_pop = Vector2.ONE * absf(sin(t * 9.0))
	mouth = YELL if t < 0.25 else GRIN


# Butterfly, because one arm at a time is for recruits. Both of them fly out in front of him, and then he heaves himself after them with
# a roar. As long as he has to lie still, he hammers on the ground with his fist.
func drag() -> void:
	var at := fposmod(stroke, 1.0)
	var pull := clampf((at - hauls.y) / (hauls.z - hauls.y), 0.0, 1.0)
	var reach := _heave(0.40, -0.28, 0.26, -0.10)
	var beat := fmod(rests, 1.9)
	var knock := absf(sin(PI * beat / 0.24)) if beat < 0.72 else 0.0
	_sprawl()
	torso(-0.12)
	rears = lerpf(0.14, 0.26 + 0.24 * sin(PI * pull), hauling)
	head(lerpf(-0.25, -1.25, hauling), 0.35 * seen)
	_lay_hands(
		_prone(reach.x, reach.y, 0.14), _prone(reach.x, reach.y, -0.14),
		_prone(0.24, -0.10 + 0.26 * knock, 0.12), _prone(0.16, -0.10, -0.16))
	palm = maxf(hauling, flails)
	_breath = 0.6
	scowl = 1.0
	if at > hauls.y and hauling > 0.5:
		mouth = YELL


# Flat, and still flexing.
func pancake() -> void:
	super()
	var pumps := 0.5 - 0.5 * cos(cue * 13.0)
	arms(Vector3(-0.21 + 0.06 * pumps, 0.02, -0.20), Vector3.UP, Vector3(0.21 - 0.06 * pumps, 0.02, -0.20), 0.0, Vector3(-1, 0.2, 0.4), Vector3(1, 0.2, 0.4), 0.0)
	palm = 0.0
	_pop = Vector2.ONE * pumps


# First his line. Then the whole programme: broad, tall, and the one where everything trembles.
func boast() -> void:
	var line := since - SPEECH
	var t := fmod(maxf(0.0, line - 1.35), 11.0)
	var tall := _during(t, 3.4, 3.8, 7.6, 8.0)
	var crab := _during(t, 8.0, 8.3, 10.5, 10.9)
	var squeeze := 0.5 - 0.5 * cos(clock * 8.0)
	var shake := sin(clock * 62.0) * 0.007 * crab
	hips(0.0, stands - 0.015 - 0.020 * squeeze * tall - 0.090 * crab, -0.04 + 0.12 * crab, 1.00)
	_plant(0.02)
	if t < 3.4:
		_pop = _dance(fmod(t, 1.7))
	var tilt := _pop.x - _pop.y
	torso(-0.08 + 0.34 * crab, 0.54, 0.07 * tilt)
	head(-0.04 + 0.12 * crab, 1.22, 0.12 * tilt)
	arms(Vector3.ZERO, Vector3(-1, -0.10, 0.25).lerp(Vector3(-0.10, 1, 0.05), tall), Vector3.ZERO, 0.0, Vector3(-1, 0, 0), Vector3(1, 0, 0), 0.0)
	_across(1.0, 1.0)
	_guns(tall, tall, squeeze)
	_ease(GUN_X, Vector3(0.15 + shake, -0.25, 0.15), Vector3(-1, 0.25, 0.2), crab)
	_ease(OFF_X, Vector3(-0.15 + shake, -0.25, 0.17), Vector3(1, 0.25, -0.2), crab)
	_flex = Vector2.ONE * maxf(tall, crab)
	_bow = 0.18
	_breath = lerpf(0.4, 1.0, crab)
	mouth = GRIN
	if t < 3.4:
		brows = Vector2(0.010 * _pop.x, 0.010 * _pop.y)
	elif t > 4.1 and t < 7.3:
		_kisses(t - 4.1)
	elif crab > 0.5:
		_pop = Vector2.ONE * (0.6 + 60.0 * shake)
		mouth = YELL
		scowl = 0.6
	_drum(line)


# A roar with eight blows on his own chest, one hand after the other. "t" is how long he has been roaring.
func _drum(t: float) -> void:
	var by := _during(t, -0.20, 0.06, 1.22, 1.55)
	if by <= 0.0:
		return
	_roar(by)
	# The near fist lands at 0.20 s and every 0.27 s after that, the far one halfway between.
	var beat := PI * (t - 0.20) / 0.27
	var near := 1.0 - absf(sin(beat)) if t > 0.065 and t < 1.145 else 0.0
	var far := 1.0 - absf(cos(beat)) if t > 0.20 and t < 1.28 else 0.0
	# His chest looks at us, so his fists come from our side with the elbows out, and the blade stays clear of his face.
	_ease(GUN_X, Vector3(-0.06, -0.035, 0.31).lerp(Vector3(0.100, -0.080, 0.190), near), Vector3(-1, -0.7, 0.1), by)
	_ease(OFF_X, Vector3(0.06, -0.160, 0.31).lerp(Vector3(-0.130, -0.225, 0.190), far), Vector3(1, -0.7, 0.1), by)
	_point(Vector3(-0.55, -1, 0.35), by)
	dials[TWIST] += 0.10 * (far - near) * by
	# He roars at the crowd, not at the sky.
	dials[GAZE] = lerpf(dials[GAZE], 1.15, by)
	dials[NOD] = lerpf(dials[NOD], -0.26, by)
	_pop = _pop.lerp(Vector2(near, far), by)
	_flex = _flex.lerp(Vector2.ONE, by)


# He just needs a moment. And something dry.
func sulk() -> void:
	# Two short sobs and a long one, and then the headband has to help.
	var t := fmod(since, 3.8)
	var sob := _during(t, 0.0, 0.08, 0.10, 0.34) + _during(t, 0.40, 0.48, 0.50, 0.74) + _during(t, 0.80, 0.95, 1.15, 1.80)
	_wipe = _during(t, 1.70, 2.00, 3.40, 3.75)
	hips(-0.12, 0.115, -0.04, 0.95)
	near_foot(0.15, 0, 0.290, -0.25)
	far_foot(0.46, 0, 0.020, -0.25)
	dials[TOES] = 0.95
	_wide = -0.40
	torso(0.38 - 0.14 * sob, 0.25)
	head(0.20 - 0.12 * sob, 1.40, 0.14)
	arms(Vector3(-0.08, -0.37, 0.12), Vector3(-1, -0.10, 0.15), Vector3(0.12, -0.30, 0.02), 0.0, Vector3(-1, 0.1, -0.2), Vector3(1, -0.8, 0.3), 0.0)
	_breath = 1.5 * sob
	_bow = 0.10
	_weep = 1.0
	_slack = true
	_lips = SOB
	brows = Vector2.ONE * 0.007
	scowl = -0.40
	drowsy = 0.30 + 0.40 * _wipe


# --- What the sword makes him do -----------------------------------------------------------------


# He doesn't call it, he yells for it, and drags at it with everything he has. When it comes he goes back a whole step, and yells
# at it once more because it took so long.
func summon(t: float, by: float, to: Vector2, strain: float, free: float, footing: Footing) -> void:
	super(t, by, to, strain * 1.8, free, footing)
	_flex = Vector2.ONE * by
	dials[NOD] -= 0.22 * by
	dials[GAZE] = lerpf(dials[GAZE], 0.95, by)
	if by > 0.5:
		mouth = YELL
		brows = Vector2.ZERO
		scowl = 1.0


func hold_out(way: Vector2, strain: float, jolt: float) -> void:
	super(way, strain, jolt)
	var level := maxf(0.0, way.x)
	dials[HIP_X] -= 0.05 * level
	dials[LEAN] -= 0.14 * level
	_plant(0.06)
	dials[TOES] = 0.80
	dials[FAR_X + 3] = -0.45 * level


# Out of light. He holds it upside down in both fists, as far from himself as he can, and shakes it with his whole back, like a
# bottle with something stuck in it, and never so high that he'd hide his face. In the air his knees are up, so there he does it
# above them.
func _tinker(t: float, footing: Footing) -> void:
	var stands_up := footing == Footing.STANDING
	var down := 0.5 + 0.5 * cos(t * TAU / 0.24)
	if stands_up:
		hips(lerpf(-0.04, -0.09, down), _by_leg(lerpf(0.62, 0.56, down)), lerpf(-0.10, 0.20, down), 0.45)
		near_foot(-0.24, 0, 0.10)
		far_foot(0.24, 0, -0.10)
		torso(lerpf(-0.10, 0.42, down), -0.10)
	else:
		dials[BEND] = lerpf(-0.10, 0.45, down) - dials[LEAN]
		dials[TWIST] = 0.35 - dials[YAW]
	head(lerpf(0.05, 0.10, down), 0.50)
	var fist := Vector3(0.42, 0.09, 0.06).lerp(Vector3(0.44, -0.24 if stands_up else -0.10, 0.06), down)
	var blade := Vector3(0.3, -1, 0).normalized()
	gun(_off_chest(fist), Vector3(-0.2, -1, 0.4))
	off(_off_chest(fist - blade * _width() + Vector3(-0.03, 0, -0.02), -1.0), Vector3(0.2, -1, 0.2))
	_point(blade)
	_wants = 1.0
	_below = _width()
	mouth = YELL
	brows = Vector2.ZERO
	scowl = 1.0


# He pulls his head in, throws an arm over it and yells with his eyes shut.
func _cringe() -> void:
	hips(-0.06, _by_leg(0.52), 0.30, 0.45)
	near_foot(-0.22, 0, 0.10)
	far_foot(0.24, 0, -0.10)
	torso(0.30, 0.10)
	head(0.65, 0.50)
	_keep_at(Vector3(0.22, -0.10, 0.18))
	_gesture(_off_chest(Vector3(0.10, 0.42, -0.05), -1.0), Vector3(0.4, 0.3, -0.9), 1.0)
	mouth = YELL
	drowsy = 1.0


# Alive! He drums on his chest like a gorilla, and the whole canyon has to hear it.
func _marvel(t: float, footing: Footing) -> void:
	var hit := _knock(t, 0.17)
	if footing == Footing.STANDING:
		hips(0.0, _by_leg(lerpf(0.66, 0.63, hit)), lerpf(-0.12, -0.05, hit), 0.45)
		near_foot(-0.24, 0, 0.10)
		far_foot(0.24, 0, -0.10)
		torso(lerpf(-0.20, -0.06, hit))
	else:
		dials[BEND] = lerpf(-0.18, -0.04, hit)
	head(lerpf(-0.55, -0.36, hit), 0.60)
	_gesture(_off_chest(Vector3(0.48, 0.24, -0.22).lerp(Vector3(0.20, 0.03, 0.02), hit), -1.0), Vector3(0.3, 0.2, -0.9))
	_flex = Vector2.ONE
	mouth = YELL
	scowl = 1.0


# Cheated! He stamps his foot and shakes his fist at whoever is to blame, like a small child on its way to bed.
func _fume(t: float, footing: Footing) -> void:
	var sway := cos(t * TAU / 0.24)
	if footing == Footing.STANDING:
		var at := fposmod(t / 0.40, 1.0)
		var lifts := smoothstep(0.15, 0.60, at) * (1.0 - smoothstep(0.78, 0.92, at))
		hips(0.02, _by_leg(lerpf(0.60, 0.65, lifts)), 0.08, 0.45)
		near_foot(-0.26, 0, 0.10)
		far_foot(0.26, 0.26 * lifts, -0.10, 0.4 * lifts)
		torso(0.05)
	else:
		dials[BEND] = 0.10
	head(-0.14 + 0.06 * sway, 0.50)
	_gesture(_off_chest(Vector3(0.45 + 0.04 * sway, 0.29 + 0.09 * sway, -0.16), -1.0), Vector3(0.3, -1, -0.5))
	_flex = Vector2(0, 1)
	mouth = YELL
	scowl = 1.0


func seize(t: float, to: Vector2, footing: Footing) -> void:
	super(t, to, footing)
	_flex = Vector2.ONE * (1.0 - smoothstep(0.15, 0.30, t))
	if t < 0.24:
		mouth = YELL
		scowl = 1.0


func stagger(way: Vector2, back: float) -> void:
	super(way, back)
	var level := maxf(0.0, way.x)
	dials[HIP_X] -= 0.17 * level * back
	dials[LEAN] -= 0.22 * level * back
	dials[FAR_Y] = 0.20 * level * back
	dials[FAR_X + 3] = -0.70 * level * back


# Take his sword and you've hurt him, and the whole jungle gets to hear that.
func robbed(t: float, push: float, to: Vector2) -> void:
	super(t, push, to)
	var howl := smoothstep(0.20, 0.30, t) * (1.0 - smoothstep(0.48, 0.60, t))
	if howl <= 0.0:
		return
	dials[NOD] = lerpf(dials[NOD], -0.70, howl)
	dials[GAZE] = lerpf(dials[GAZE], 0.45, howl)
	dials[BEND] = lerpf(dials[BEND], -0.22, howl)
	_ease(OFF_X, inside(Vector3(0.32, 0.20, -0.10)), inside(Vector3(1, 0.1, -0.3)), howl)
	dials[OPEN] = lerpf(dials[OPEN], 1.0, howl)
	if armed < 0.5:
		_ease(GUN_X, inside(Vector3(-0.29, 0.20, 0.16)), inside(Vector3(-1, 0.1, 0.3)), howl)
		palm = maxf(palm, howl)
	mouth = YELL
	brows = Vector2.ONE * 0.008
