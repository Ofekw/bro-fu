extends "res://game/view/crew/bro.gd"

# The Bro-800. A killing machine from the future in a black leather jacket. One sleeve and half of its face have come off
# on the way here, and it hasn't noticed. It never hurries, since nobody has ever got far enough away for that.

# Two shreds of the sleeve that's gone.
const SHRED := 26
# The light in his eye, which can go out, and the thumb of his steel fist.
const LAMP := 57
const THUMB := 58

const SKIN := [Color("fdcd9a"), Color("eaa36e"), Color("b2684c")]
const NAPE := [Color("c98a62"), Color("a5684a"), Color("7a4a44")]
const FRAYED := [Color("f0b07e"), Color("cd8452"), Color("8e4c36")]
const CHAR := [Color("a0582e"), Color("6e3520"), Color("3a1a18")]
const CHROME := [Color("ffffff"), Color("b9cbe0"), Color("546894")]
const STEEL := [Color("c9dcea"), Color("7f9dbb"), Color("3f5680")]
const IRON := [Color("6f83a6"), Color("4a5a80"), Color("2c3658")]
const GAP := [Color("1c2238"), Color("141829"), Color("0c0f1e")]
const LEATHER := [Color("50577a"), Color("1f2235"), Color("0e101d")]
const LAPEL := [Color("656e94"), Color("2a2e48"), Color("141628")]
const PLEAT := [Color("353b58"), Color("16182b"), Color("0a0b17")]
const SHIRT := [Color("5c6286"), Color("363a52"), Color("1f2136")]
const CLOTH := [Color("494f72"), Color("1c1f33"), Color("0d0e1c")]
const CREASE := [Color("2f3550"), Color("141728"), Color("090a15")]
const BLACK := [Color("464b6c"), Color("1b1e31"), Color("0c0d19")]
const SOLE := [Color("5e6485"), Color("343850"), Color("1b1d31")]
const LACE := [Color("c8ccdc"), Color("9a9eb6"), Color("62668a")]
const ZIP := [Color("ffffff"), Color("d8e0ee"), Color("8a94b4")]
const HAIR := [Color("9a6438"), Color("744724"), Color("4a2c1c")]
const STUBBLE := [Color("835230"), Color("603a20"), Color("3c2418")]
const STERN := [Color("6e4426"), Color("4e2e1c"), Color("341f16")]
const TOP := [Color("b87c48"), Color("8c5a30"), Color("5e3a22")]
const GLASS := [Color("4a4a78"), Color("1c1a30"), Color("0c0a18")]
const SHEEN := [Color("cfe0ff"), Color("8fa9e6"), Color("6076b8")]
const EYE := [Color("ff3a34"), Color("ff1a26"), Color("dc0a1c")]
const CORE := [Color("ffc8b0"), Color("ffa890"), Color("ff7868")]

# Where his sword points when he has no use for it.
const HUNG := Vector3(-0.20, -0.66, 0.68)
# How far round the wrist the fingers of his steel fist are, in degrees, and how big it is.
const TURNED := 155.0
const OVERSIZE := 1.8
# That arm was built for something bigger: it's this many times as long as the one he was given to look human.
const LONGER := 1.14
# It doesn't fit under the jacket either, so it starts this much further out.
const APART := 0.030
# His jacket is this much narrower on that side, or it would hide where the steel begins.
const SLIM := 0.84
# Cuts through a leg of his trousers, for the thigh, the knee and the shin: how far down, then how far it reaches forward,
# back and sideways.
const TROUSERS := [
	[Vector4(-0.040, 0.080, 0.088, 0.082), Vector4(0.052, 0.114, 0.115, 0.108), Vector4(0.168, 0.110, 0.111, 0.106), Vector4(0.317, 0.094, 0.092, 0.094)],
	[Vector4(-0.020, 0.092, 0.090, 0.094), Vector4(0.020, 0.098, 0.092, 0.098)],
	[Vector4(0.045, 0.104, 0.102, 0.100), Vector4(0.146, 0.122, 0.120, 0.118), Vector4(0.196, 0.121, 0.121, 0.117), Vector4(0.223, 0.080, 0.084, 0.080)],
]

# One stride of his run: the moment in it, how far ahead and how high a foot is, and how far its toe points down.
const PISTON := [
	Vector4(0, 0.42, 0.02, -0.25), Vector4(0.12, 0.12, 0, 0), Vector4(0.32, -0.37, 0.02, 0.65),
	Vector4(0.45, -0.45, 0.25, 1.20), Vector4(0.64, 0.02, 0.41, 0.60), Vector4(0.82, 0.42, 0.34, -0.05),
]

# Where his head stops when he looks round, one after the other.
const SCAN: Array[float] = [1.45, 1.05, 1.45, 1.85]
# How long the steel hand keeps a sword that it has caught.
const PASSES := 0.17
# How deep a fall takes him down on a knee (a jump on the spot doesn't), and how high his hips are then.
const DEEP := 0.92
const KNEELS := 0.43

# Cuts through him and his jacket, from the hem up: a bone, a height on it, how far his shirt goes forward and sideways,
# where the jacket begins on this side and on the other, and how far that goes forward, back and sideways.
var _trunk := [
	[HIPS, 0.000, 0.088, 0.104, 0.084, 0.074, 0.146, 0.138, 0.204],
	[HIPS, 0.044, 0.098, 0.112, 0.083, 0.073, 0.152, 0.140, 0.214],
	[WAIST, 0.030, 0.106, 0.126, 0.082, 0.072, 0.160, 0.142, 0.228],
	[CHEST, -0.045, 0.120, 0.150, 0.080, 0.070, 0.166, 0.144, 0.242],
	[CHEST, 0.030, 0.136, 0.170, 0.078, 0.068, 0.170, 0.146, 0.254],
	[CHEST, 0.115, 0.132, 0.178, 0.074, 0.066, 0.170, 0.148, 0.264],
	[CHEST, 0.195, 0.094, 0.150, 0.066, 0.060, 0.156, 0.146, 0.268],
	[CHEST, 0.254, 0.058, 0.100, 0.056, 0.052, 0.120, 0.132, 0.266],
	[CHEST, 0.276, 0.042, 0.066, 0.050, 0.050, 0.064, 0.098, 0.140],
]
# How far his head is turned towards us at least.
var _least := 0.95
# What an act wants from what only he has. It lasts for one tick: the thumb, the light in his eye gone or flaring up, and how
# far his head hangs down.
var _thumb := 0.0
var _dark := 0.0
var _flare := 0.0
var _droop := 0.0
# How long he's been without his sword.
var _alone := 0.0


# How long one pull takes him when he has no legs left, in seconds.
const HAUL := 0.4


func _init() -> void:
	mitt = STEEL
	super()
	stands = 0.775
	hauls = Vector3(28.0, 0.35, 0.95)
	finale = Finale.CRAWLS
	lasts = Vector2(1.2, 0.7)
	startled = Vector2(1.9, 0.3)
	leans = -0.02
	strides = 0.235
	magnet = true
	stoops = 0.155
	clears = 0.217
	yields = 0.7
	# From the hip, like somebody who has never had to aim. His arm just hangs there, and only his wrist does something.
	waits = [Vector3(-0.13, -0.28, 0.22), Vector3(0.02, -0.17, 0.24), Vector3(-0.10, -0.26, 0.22), Vector3(-0.395, -0.18, 0.17)]
	tucks = Vector3(-1, -0.3, 0.2)
	nods = 0.45
	thigh = 0.372
	shin = 0.372
	hip = 0.098
	loin = 0.055
	trunk = 0.115
	shoulder = Vector3(0, 0.190, 0.305)
	arm = 0.26
	fore = 0.235
	neck = Vector3(0.012, 0.300, 0)
	toe = 0.170
	heel = 0.088
	head_size = 0.74
	sole = Vector3(0.202, 0.108, shin - 0.225)
	gait = 1.9
	lands = 0.36
	longer = LONGER
	eye_at = Vector3(0.0794, 0.1276, 0.0368)
	brow_at = Vector3(0.0954, 0.1472, 0.0368)
	crown.append(LAMP)
	skull_cuts = [
		[0., [Vector2(0.0989, 0), Vector2(0.0966, 0.0391), Vector2(0.0725, 0.0667), Vector2(0.0242, 0.0713), Vector2(-0.0368, 0.0621), Vector2(-0.0529, 0.0322), Vector2(-0.0575, 0)]],
		[0.031, [Vector2(0.1012, 0), Vector2(0.0978, 0.0414), Vector2(0.0736, 0.0701), Vector2(0.0242, 0.0747), Vector2(-0.0414, 0.0667), Vector2(-0.0644, 0.0356), Vector2(-0.0701, 0)]],
		[0.069, [Vector2(0.0943, 0), Vector2(0.0885, 0.0368), Vector2(0.0667, 0.0667), Vector2(0.0046, 0.0759), Vector2(-0.046, 0.0678), Vector2(-0.0725, 0.0391), Vector2(-0.0782, 0)]],
		[0.1081, [Vector2(0.0909, 0), Vector2(0.0839, 0.0379), Vector2(0.0633, 0.0667), Vector2(0.0034, 0.0759), Vector2(-0.0471, 0.0713), Vector2(-0.0759, 0.0414), Vector2(-0.0828, 0)]],
		[0.1276, [Vector2(0.0828, 0), Vector2(0.077, 0.0379), Vector2(0.0609, 0.0655), Vector2(0.0034, 0.0759), Vector2(-0.0471, 0.0713), Vector2(-0.077, 0.0414), Vector2(-0.0839, 0)]],
		[0.1518, [Vector2(0.0954, 0), Vector2(0.0885, 0.0379), Vector2(0.0655, 0.0667), Vector2(0.0023, 0.0759), Vector2(-0.0471, 0.0713), Vector2(-0.077, 0.0414), Vector2(-0.0839, 0)]],
		[0.2093, [Vector2(0.0885, 0), Vector2(0.0816, 0.0379), Vector2(0.0586, 0.0644), Vector2(0.0011, 0.0747), Vector2(-0.0471, 0.0701), Vector2(-0.0747, 0.0414), Vector2(-0.0816, 0)]],
	]
	_loose_end(SHRED, 145.0)
	_loose_end(SHRED + 2, 335.0)


# A shred of the torn sleeve that still hangs on, this far round the arm. It's leather, so it takes a run to lift it.
func _loose_end(first: int, way: float) -> void:
	var made := Trail.new(first, 2, OFF_ARM, _spot(way, 0.126, 0.004), _spot(way, 0.22, 1.0), 0.056)
	made.weight = 26.0
	made.drag = 6.0
	made.flutter = 0.35
	made.stiff = 6.0
	made.loose = false
	trails.append(made)


func pieces() -> PackedInt32Array:
	var owners := super()
	owners[LAMP] = SKULL
	owners[THUMB] = owners[OFF_HAND]
	return owners


# He's half a man and half a machine, and people have to see both. So he never turns his face away from us altogether,
# except where the mesh is measured.
func mould(serial: int) -> Facet:
	_least = 0.0
	var kit := super(serial)
	_least = 0.95
	return kit


func solve(planted: bool) -> void:
	dials[GAZE] = maxf(dials[GAZE], _least)
	if planted:
		_settle()
	super(planted)


# He's heavy. Whatever he does on the ground, his hips come down until his boots are on it.
func _settle() -> void:
	var whole := (thigh + shin) * 0.995
	var across := hip * sin(dials[YAW])
	for dial: int in [NEAR_X, FAR_X]:
		if dials[dial + 1] < 0.01:
			var out := dials[dial] - dials[HIP_X] + (across if dial == NEAR_X else -across)
			dials[HIP_Y] = minf(dials[HIP_Y], dials[dial + 1] + ankle + sqrt(maxf(0.0, whole * whole - out * out)))


# The long arm first, and then the hands close on what they hold.
func _hold_on() -> void:
	_lengthen()
	super()


# Acts say where a hand goes for arms of the usual length. His goes that way as well, only further, unless it's on its way to
# something, stretched already, or holds a sword of its own, which cuts exactly as far as everybody else's.
func _lengthen() -> void:
	var by := pulled
	var most := maxf(LONGER, by)
	var free := Vector3(dials[OFF_X], dials[OFF_Y], dials[OFF_Z])
	var out := reached
	if not (_pair and armed > 0.5):
		out += free * (most / by - 1.0) * (1.0 - dials[HOLD])
	_reach_for(out, most)
	reached = out / most
	for bone: int in [OFF_ARM, OFF_FORE]:
		bones[bone].basis.y *= most / LONGER
	for bone: int in [OFF_ARM, OFF_ELBOW, OFF_FORE]:
		bones[bone].basis.x *= brawn
		bones[bone].basis.z *= brawn


func _reach_for(out: Vector3, long_by: float) -> void:
	var from := bones[OFF_ARM].origin - bones[CHEST].basis.z * APART
	_limb(OFF_ARM, from, from + out, Vector3(dials[OFF_PX], dials[OFF_PY], dials[OFF_PZ]), arm * long_by, fore * long_by)


func snap() -> void:
	super()
	var out := bones[OFF_HAND].origin - bones[OFF_ARM].origin
	_limb(OFF_ARM, bones[OFF_ARM].origin, bones[OFF_HAND].origin + out * 0.2, bones[OFF_ELBOW].basis.x, arm * LONGER, fore * LONGER)


# When he's switched off, his head drops towards us and not only forward.
func carry() -> void:
	super()
	if _droop > 0.0:
		bones[HEAD].basis *= Basis(Vector3.BACK, -_droop)
		bones[HAT] = bones[HEAD]
		bones[FACE] = bones[HEAD]


func wreck() -> void:
	super()
	bones[LAMP] = GONE


# --- What he looks like --------------------------------------------------------------------------


func build_mesh() -> ArrayMesh:
	var kit := mould(1)
	_trousers(kit)
	_stomper(kit, THIGH)
	_stomper(kit, FAR_THIGH)
	_belted(kit)
	_jacket(kit)
	_shoulders(kit)
	_lapels(kit)
	_sleeved(kit)
	_machine(kit)
	_ripped(kit)
	_throat(kit)
	_visage(kit)
	_shades(kit)
	_skull_plates(kit)
	_hedge(kit)
	stumps(kit, 0.058, 0.095, 0.064, 0.050, 0.082, 0.064)
	return kit.build()


# A spot round a limb: how far round from the outside of its bend, in degrees, how far out and how far down.
static func _spot(way: float, out: float, down: float) -> Vector3:
	return Vector3(cos(deg_to_rad(way)) * out, down, sin(deg_to_rad(way)) * out)


# A bar from one spot on a bone to another.
static func _bar(kit: Facet, bone: int, from: Vector3, to: Vector3, thick: float, end: float, sides := 6) -> void:
	var line := to - from
	kit.on(bone, from, Basis(Quaternion(Vector3.UP, line.normalized())).get_euler())
	kit.skin([kit.ring(0, thick, thick, thick, sides), kit.ring(line.length(), end, end, end, sides)])


# A piston from one spot on a bone to another: a thick barrel, a dark collar and the rod that comes out of it.
static func _piston(kit: Facet, bone: int, from: Vector3, to: Vector3, wide: float, barrel := 0.60) -> void:
	var line := to - from
	kit.on(bone, from, Basis(Quaternion(Vector3.UP, line.normalized())).get_euler())
	var rings := []
	for cut: Vector2 in [Vector2(0, 1), Vector2(barrel, 1), Vector2(barrel, 1.18), Vector2(barrel + 0.13, 1.18), Vector2(barrel + 0.13, 0.54), Vector2(1, 0.54)]:
		var thick := cut.y * wide
		rings.append(kit.ring(cut.x * line.length(), thick, thick, thick, 6, PI / 6))
	kit.skin(rings, true, false, [CHROME, IRON, IRON, IRON, STEEL])


# A band round a limb, or round this spot beside it, open at both ends. Each cut is how far down it is and how thick, and
# every strip between two of them has its own colours.
static func _segment(kit: Facet, bone: int, cuts: Array, swatches: Array, sides := 7, at := Vector3.ZERO) -> void:
	kit.on(bone, at)
	var rings := []
	for cut: Vector2 in cuts:
		rings.append(kit.ring(cut.x, cut.y, cut.y, cut.y, sides, PI / sides))
	kit.skin(rings, false, false, swatches)


# The same for anything flat. It stands on the current placement: how tall, how far out and how broad.
static func _block(kit: Facet, size: Vector3, share := 0.72) -> void:
	var rings := []
	for part: Vector2 in [Vector2(0.0, 0.5), Vector2(size.y, 0.5 * share)]:
		var tall := size.x * part.y
		var broad := size.z * part.y
		rings.append(kit.outline(part.x, PackedVector2Array([Vector2(tall, -broad), Vector2(tall, broad), Vector2(-tall, broad), Vector2(-tall, -broad)])))
	kit.skin(rings, false, true)


# Joins rows of points from the lowest up, like a skin that stays open down one side and at both ends. The colours are a
# list for every level, with one for every column. A cell can stand out as well: its level and column, and how far.
static func _sheath(kit: Facet, rings: Array, swatches: Array, light := 0.0, bulges := {}) -> void:
	for step: int in rings.size() - 1:
		var low: Facet.Ring = rings[step]
		var high: Facet.Ring = rings[step + 1]
		var together := low.bone == high.bone
		var row: Array = swatches[step % swatches.size()]
		for i: int in low.at.size() - 1:
			var a := low.at[i]
			var b := high.at[i]
			var c := high.at[i + 1]
			var d := low.at[i + 1]
			kit.paint(row[i % row.size()], light)
			if bulges.has(Vector2i(step, i)):
				var out: float = bulges[Vector2i(step, i)]
				var gap: Vector3 = kit.rest[high.bone].origin - kit.rest[low.bone].origin
				var middle := (a + b + c + d + gap * 2.0) / 4.0 + Vector3(out, 0, 0)
				kit.tri(a, b, middle, low.bone, high.bone, low.bone)
				kit.tri(b, c, middle, high.bone, high.bone, low.bone)
				kit.tri(c, d, middle, high.bone, low.bone, low.bone)
				kit.tri(d, a, middle, low.bone, low.bone, low.bone)
				continue
			var other := together and a.distance_squared_to(c) > b.distance_squared_to(d)
			if not together or a != b:
				kit.tri(a, b, d if other else c, low.bone, high.bone, high.bone)
			if not together or c != d:
				kit.tri(b if other else a, c, d, low.bone, high.bone, low.bone)


# A torn piece, counter-clockwise from outside with its tip in the middle, and another colour on its back. The two sides
# only have the tip in common. If they shared an edge they'd be taken for one plane, and that would face nowhere.
static func _shard(kit: Facet, bone: int, a: Vector3, tip: Vector3, b: Vector3, front: Array, back: Array, light := 0.0) -> void:
	kit.paint(front, light)
	kit.tri(a, tip, b, bone, bone, bone)
	kit.paint(back, light)
	kit.tri(a.lerp(tip, 0.04), b.lerp(tip, 0.04), tip, bone, bone, bone)


# Leather and thick cloth never hang smooth: every corner of a cut goes in or out a little, and up or down. The ones at
# either end can be spared.
static func _crumple(ring: Facet.Ring, k: int, by: float, spared := 0) -> void:
	for i: int in range(spared, ring.at.size() - spared):
		var at := ring.at[i]
		var out := Vector3(at.x, 0, at.z).normalized()
		ring.at[i] = at + out * by * sin(i * 2.3 + k * 4.1) + Vector3(0, by * sin(i * 3.7 + k * 1.9), 0)


# How far forward his chest reaches in one of those cuts, this far from the middle.
static func _breast(cut: Array, z: float) -> float:
	var f: float = cut[2]
	var s: float = cut[3]
	var at := absf(z) / s
	if at < 0.40:
		return lerpf(f * 0.90, f, at / 0.40)
	return lerpf(f, f * 0.74, clampf((at - 0.40) / 0.44, 0.0, 1.0))


# One side of the jacket in such a cut, from its edge round to the spine: the lining, the zip, and then flat sides with hard
# corners between them.
static func _half(cut: Array, edge: float) -> Array:
	var f: float = cut[6]
	var b: float = cut[7]
	var s: float = cut[8]
	return [
		Vector2(_breast(cut, edge), edge), Vector2(f * 0.985, edge + 0.004), Vector2(f, edge + 0.016), Vector2(f, (edge + 0.016 + s * 0.88) * 0.5),
		Vector2(f * 0.97, s * 0.88), Vector2(f * 0.72, s), Vector2(-b * 0.70, s), Vector2(-b, s * 0.80), Vector2(-b * 0.96, 0),
	]


# A black leather jacket like a crate. It hangs open over a black shirt, with a zip down either edge.
func _jacket(kit: Facet) -> void:
	kit.grain = 0.06
	kit.gloom = 0.5
	var front := []
	var coat := []
	var rim := PackedVector2Array()
	for i: int in _trunk.size():
		var cut: Array = _trunk[i]
		kit.on(cut[0])
		var cloth := PackedVector2Array()
		for z: float in [-cut[5] - 0.006, -0.40 * cut[3], 0.0, 0.40 * cut[3], cut[4] + 0.006]:
			cloth.append(Vector2(_breast(cut, z), z))
		front.append(kit.outline(cut[1], cloth))
		rim = PackedVector2Array(_half(cut, cut[4]))
		var other := _half(cut, cut[5])
		for k: int in range(7, -1, -1):
			rim.append(Vector2(other[k].x, -other[k].y * SLIM))
		if i == 0:
			coat.append(kit.outline(cut[1], _shrunk(rim, Vector2(0.60, 0.55))))
		var ring := kit.outline(cut[1], rim)
		_crumple(ring, i, 0.004, 3)
		coat.append(ring)
	# It's closed from below and round the neck.
	coat.append(kit.outline(0.204, _shrunk(rim, Vector2(0.55, 0.50))))
	# The shirt is cut round.
	var neckline: Facet.Ring = front[6]
	neckline.at[1].y -= 0.008
	neckline.at[2].y -= 0.014
	neckline.at[3].y -= 0.008
	_sheath(kit, front, [[SHIRT], [SHIRT], [SHIRT], [SHIRT], [SHIRT], [SHIRT], [SKIN], [SKIN]])
	var paints := [[PLEAT], _twice([PLEAT, ZIP, LAPEL, LAPEL, LAPEL, LAPEL, LAPEL, LAPEL])]
	while paints.size() < coat.size() - 2:
		paints.append(_twice([PLEAT, ZIP, LEATHER, LEATHER, LEATHER, LEATHER, LEATHER, LEATHER]))
	paints.append([PLEAT])
	_sheath(kit, coat, paints)
	kit.gloom = 1.0


static func _shrunk(rim: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var made := PackedVector2Array()
	for spot: Vector2 in rim:
		made.append(spot * by)
	return made


# How far ahead his jacket is, this high on his chest and this far from the middle.
func _ahead(y: float, z: float) -> float:
	var i := 3
	while i < _trunk.size() - 2 and _trunk[i + 1][1] < y:
		i += 1
	var spots: Array[float] = []
	for cut: Array in [_trunk[i], _trunk[i + 1]]:
		var f: float = cut[6]
		var s: float = cut[8] * (SLIM if z < 0.0 else 1.0)
		spots.append(lerpf(f, f * 0.72, clampf((absf(z) - s * 0.88) / (s * 0.12), 0.0, 1.0)))
	var low: float = _trunk[i][1]
	var high: float = _trunk[i + 1][1]
	return lerpf(spots[0], spots[1], clampf((y - low) / (high - low), 0.0, 1.0))


# Straps on his shoulders, and what holds the hem together.
func _shoulders(kit: Facet) -> void:
	for side: float in [1.0, -1.0]:
		kit.paint(LAPEL)
		kit.on(CHEST, Vector3(0.010, 0.266, 0.180 * side), Vector3(0.10 * side, 0, 0))
		kit.box(Vector3(0.080, 0.018, 0.150), Vector2(0.86, 0.94))
		kit.bare = true
		kit.paint(ZIP, 0.3)
		kit.on(CHEST, Vector3(0.010, 0.279, 0.130 * side), Vector3(0.10 * side, 0, 0))
		kit.skin([kit.ring(0, 0.011, 0.011, 0.011)], false, true)
		for stud: Vector2 in [Vector2(0.104, 0.022), Vector2(0.160, 0.022)]:
			kit.on(HIPS, Vector3(0.1455, stud.y, stud.x * side), Vector3(0, 0, -PI / 2))
			kit.skin([kit.ring(0, 0.0095, 0.0095, 0.0095)], false, true)
		kit.bare = false


# Wide lapels, each with a zip along its edge, and a collar that's up.
func _lapels(kit: Facet) -> void:
	kit.gloom = 0.5
	for side: float in [1.0, -1.0]:
		var other_way := Vector3(1, 1, side)
		for flap: Array in [
			[Vector2(0.082, -0.030), Vector2(0.120, -0.010), Vector2(0.224, 0.142), Vector2(0.186, 0.176), Vector2(0.066, 0.182)],
			[Vector2(0.060, 0.190), Vector2(0.172, 0.190), Vector2(0.206, 0.222), Vector2(0.130, 0.262), Vector2(0.056, 0.264)],
		]:
			var spots: Array[Vector3] = []
			for at: Vector2 in flap:
				var x := _ahead(at.y, at.x)
				spots.append(Vector3(x + 0.024, at.y, at.x))
				spots.append(Vector3(x, at.y, at.x))
			kit.paint(LAPEL)
			kit.on(CHEST, Vector3.ZERO, Vector3.ZERO, other_way)
			kit.hull(spots, 0.0)
		kit.bare = true
		kit.paint(ZIP, 0.3)
		kit.on(CHEST, Vector3.ZERO, Vector3.ZERO, other_way)
		kit.quad(Vector3(0.1935, -0.012, 0.1190), Vector3(0.1935, -0.006, 0.1130), Vector3(0.1925, 0.143, 0.2150), Vector3(0.1925, 0.137, 0.2210))
		for stud: Vector3 in [Vector3(0.193, 0.150, 0.190), Vector3(0.158, 0.217, 0.180)]:
			kit.on(CHEST, stud * other_way, Vector3(0, 0, -PI / 2 + (0.0 if stud.y < 0.2 else 0.5)))
			kit.skin([kit.ring(0.004, 0.0105, 0.0105, 0.0105)], false, true)
		# A pocket with a zip as well.
		kit.on(CHEST, Vector3.ZERO, Vector3.ZERO, other_way)
		kit.quad(Vector3(0.171, 0.004, 0.160), Vector3(0.171, -0.076, 0.203), Vector3(0.171, -0.080, 0.196), Vector3(0.171, 0.000, 0.153))
		kit.bare = false
	kit.on(CHEST)
	for lining: bool in [false, true]:
		var low := PackedVector3Array()
		var high := PackedVector3Array()
		for i: int in 7:
			var way := deg_to_rad(302.0 - 244.0 * i / 6.0 if lining else 58.0 + 244.0 * i / 6.0)
			var back := 0.5 - 0.5 * cos(way)
			var wide := 0.094 if lining else 0.102
			low.append(Vector3(-0.004 + (wide - 0.004) * cos(way), 0.244, (wide + 0.010) * sin(way)))
			high.append(Vector3(-0.008 + (wide + 0.008) * cos(way), 0.282 + 0.044 * back, (wide + 0.004) * sin(way)))
		_sheath(kit, [Facet.Ring.new(CHEST, low), Facet.Ring.new(CHEST, high)], [[PLEAT if lining else LAPEL]])
	kit.gloom = 1.0


# The top of his trousers seen from above, and this much further out.
static func _waistband(by: float) -> PackedVector2Array:
	var rim := PackedVector2Array()
	for spot: Vector2 in [
		Vector2(0.114, 0.066), Vector2(0.082, 0.154), Vector2(-0.070, 0.158), Vector2(-0.112, 0.074),
		Vector2(-0.112, -0.074), Vector2(-0.070, -0.158), Vector2(0.082, -0.154), Vector2(0.114, -0.066),
	]:
		rim.append(spot + spot.normalized() * by)
	return rim


# A belt with a buckle like a garage door.
func _belted(kit: Facet) -> void:
	kit.paint(CLOTH)
	kit.on(HIPS)
	kit.skin([kit.ring(-0.104, 0.070, 0.074, 0.070, 8, PI / 8), kit.outline(-0.062, _waistband(-0.004)), kit.outline(0.030, _waistband(0.0))])
	kit.paint(BLACK)
	kit.skin([kit.outline(-0.042, _waistband(0.010)), kit.outline(0.006, _waistband(0.010))], false, false)
	kit.paint(CHROME, 0.10)
	kit.on(HIPS, Vector3(0.123, -0.018, 0), Vector3(0, 0, -PI / 2))
	_block(kit, Vector3(0.070, 0.016, 0.086), 0.88)
	kit.bare = true
	kit.paint(BLACK)
	kit.on(HIPS, Vector3(0.1395, -0.018, 0))
	kit.quad(Vector3(0, -0.017, 0.024), Vector3(0, -0.017, -0.024), Vector3(0, 0.017, -0.024), Vector3(0, 0.017, 0.024))
	kit.paint(CHROME, 0.10)
	kit.quad(Vector3(0.001, -0.005, 0.026), Vector3(0.001, -0.005, 0.0), Vector3(0.001, 0.005, 0.0), Vector3(0.001, 0.005, 0.026))
	kit.bare = false


# Two pillars. Thick cloth in big folds, stuffed into the boots.
func _trousers(kit: Facet) -> void:
	kit.grain = 0.06
	for limb: int in [THIGH, FAR_THIGH]:
		var rings := []
		for part: int in 3:
			for cut: Vector4 in TROUSERS[part]:
				rings.append(rows(kit, limb + part, [cut], 8, PI / 8 * (rings.size() % 2))[0])
		for i: int in range(1, rings.size() - 1):
			_crumple(rings[i], i, 0.006)
		kit.paint(CLOTH)
		kit.skin(rings, false, false, [CLOTH, CLOTH, CLOTH, CLOTH, CREASE, CLOTH, CLOTH, CLOTH, CREASE])
	kit.grain = 0.05


# One half of a boot seen from above.
static func _last(front: float, back: float, side: float) -> PackedVector2Array:
	return _mirrored([
		Vector2(front, 0), Vector2(front - 0.018, side * 0.64), Vector2(front * 0.52, side), Vector2(-back * 0.30, side * 0.86),
		Vector2(-back * 0.86, side * 0.66), Vector2(-back, 0),
	])


# Boots for kicking in doors that weren't locked.
func _stomper(kit: Facet, limb: int) -> void:
	var foot := limb + 3
	var below := limb + 2
	kit.on(foot)
	kit.paint(SOLE)
	kit.skin([kit.outline(-0.055, _last(0.190, 0.100, 0.090)), kit.outline(-0.016, _last(0.202, 0.108, 0.097))])
	kit.paint(BLACK)
	kit.skin([
		kit.outline(-0.018, _last(0.188, 0.098, 0.086)), kit.outline(0.022, _last(0.184, 0.100, 0.089)), kit.outline(0.052, _last(0.134, 0.094, 0.080)),
		kit.outline(0.084, _last(0.084, 0.088, 0.077)),
	], false, false)
	kit.skin(rows(kit, below, [
		Vector4(shin - 0.159, 0.098, 0.106, 0.098), Vector4(shin - 0.119, 0.097, 0.105, 0.097), Vector4(shin - 0.115, 0.084, 0.092, 0.084), Vector4(shin - 0.019, 0.080, 0.088, 0.078),
	], 8, PI / 8), true, false, [BLACK, PLEAT, BLACK])
	kit.bare = true
	kit.paint(LACE, 0.2)
	kit.on(foot)
	for i: int in 3:
		var low := Vector3(0.144 - 0.026 * i, 0.053 + 0.017 * i, 0)
		var high := low + Vector3(-0.010, 0.007, 0)
		kit.quad(low + Vector3(0, 0, 0.038), low - Vector3(0, 0, 0.038), high - Vector3(0, 0, 0.038), high + Vector3(0, 0, 0.038))
	kit.on(below)
	for i: int in 3:
		var down := shin - 0.097 + 0.024 * i
		var out := 0.080 - 0.001 * i
		kit.quad(Vector3(out, down + 0.005, -0.030), Vector3(out, down + 0.005, 0.030), Vector3(out, down - 0.005, 0.030), Vector3(out, down - 0.005, -0.030))
	kit.bare = false
	# The buckles are on the outside.
	var way := -45.0 if limb == THIGH else 45.0
	kit.paint(ZIP, 0.2)
	kit.on(below, _spot(way, 0.094, shin - 0.139), Vector3(0, -deg_to_rad(way), -PI / 2))
	_block(kit, Vector3(0.024, 0.010, 0.032), 0.80)


# With what's stuffed into it.
func _footwear(kit: Facet, limb: int) -> void:
	_stomper(kit, limb)
	var rings := rows(kit, limb + 2, [
		Vector4(shin - 0.225, 0.096, 0.094, 0.094), Vector4(shin - 0.199, 0.120, 0.118, 0.116), Vector4(shin - 0.169, 0.114, 0.116, 0.112), Vector4(shin - 0.149, 0.084, 0.088, 0.084),
	], 8, PI / 8)
	for i: int in range(1, 3):
		_crumple(rings[i], i, 0.006)
	kit.paint(CLOTH)
	kit.skin(rings, true, false, [CLOTH, CREASE, CLOTH])


# The arm he was given to pass for a man, in leather down to the wrist.
func _sleeved(kit: Facet) -> void:
	kit.grain = 0.06
	var cuts := []
	kit.on(ARM)
	for cut: Array in [[-0.106, 0.096, 0.60], [-0.088, 0.114, 0.65], [0.020, 0.119, 0.60], [0.095, 0.116, 0.50], [0.165, 0.101, 0.40], [0.215, 0.093, 0.35]]:
		var wide: float = cut[1]
		cuts.append(kit.ring(cut[0], wide, wide, wide, 8, 0.0, Vector2.ZERO, cut[2]))
	kit.on(ELBOW)
	cuts.append(kit.ring(0, 0.088, 0.086, 0.088, 8, 0.0, Vector2.ZERO, 0.30))
	kit.on(FORE)
	for cut: Array in [[0.040, 0.100], [0.105, 0.102], [0.160, 0.086]]:
		var wide: float = cut[1]
		cuts.append(kit.ring(cut[0], wide, wide * 0.96, wide * 0.97, 8, 0.0, Vector2.ZERO, 0.35))
	for i: int in range(2, cuts.size()):
		_crumple(cuts[i], i, 0.006)
	kit.paint(LEATHER)
	kit.skin(cuts, true, false, [LAPEL, LEATHER, LEATHER, LEATHER, LEATHER, PLEAT, LEATHER, LEATHER, LEATHER])
	_segment(kit, FORE, [Vector2(0.156, 0.080), Vector2(0.160, 0.091), Vector2(0.204, 0.087), Vector2(0.206, 0.060)], [PLEAT, LAPEL, PLEAT], 8)
	kit.bare = true
	kit.paint(ZIP, 0.3)
	kit.on(FORE, _spot(150.0, 0.0905, 0.181), Vector3(0, -deg_to_rad(150.0), -PI / 2))
	kit.skin([kit.ring(0, 0.0105, 0.0105, 0.0105)], false, true)
	kit.bare = false
	kit.grain = 0.05
	kit.paint([SKIN[1], SKIN[2], NAPE[2]])
	_bar(kit, FORE, Vector3(0, 0.190, 0), Vector3(0, fore + 0.010, 0), 0.050, 0.043)
	_grasp(kit, HAND, SKIN, 1.52)
	_open_hand(kit, SPREAD, SKIN, -1.0, 1.50)


# A tube of bright metal on a limb, with streaks in it like a mirror. Each cut is how far down it is and how thick.
static func _tube(kit: Facet, bone: int, cuts: Array, at := Vector3.ZERO, streaks := [CHROME, CHROME, STEEL, CHROME, STEEL, CHROME, CHROME, STEEL, CHROME, STEEL]) -> void:
	kit.on(bone, at)
	var rings := []
	for cut: Vector2 in cuts:
		rings.append(kit.ring(cut.x, cut.y, cut.y, cut.y, streaks.size(), PI / streaks.size()))
	kit.around = streaks
	kit.skin(rings, true, true)
	kit.around = []


# The arm he came with, made for somebody bigger and never meant to be seen: a ball for a shoulder, three pistons down to an
# axle, and four more from there to the wrist.
func _machine(kit: Facet) -> void:
	var upper := arm * LONGER
	var lower := fore * LONGER
	kit.gloom = 0.0
	kit.grain = 0.05
	# A dark shaft all the way down, so that there's a gap between any two of them.
	kit.paint(GAP)
	_bar(kit, OFF_ARM, Vector3(0, 0.02, 0), Vector3(0, upper - 0.02, 0), 0.058, 0.050)
	_bar(kit, OFF_FORE, Vector3(0, 0.02, 0), Vector3(0, lower - 0.01, 0), 0.052, 0.044)
	_tube(kit, OFF_ARM, [Vector2(-0.070, 0.074), Vector2(-0.030, 0.104), Vector2(0.024, 0.110), Vector2(0.066, 0.100), Vector2(0.088, 0.072)])
	for way: float in [245.0, 5.0, 125.0]:
		_piston(kit, OFF_ARM, _spot(way, 0.066, 0.078), _spot(way, 0.058, upper - 0.030), 0.047)
	# His elbow is an axle with a brass wheel on either end.
	kit.on(OFF_ELBOW, Vector3(0, 0, -0.112), Vector3(PI / 2, 0, 0))
	for part: Array in [[0.0, 0.030, 0.072, CHROME], [0.030, 0.062, 0.088, IRON], [0.062, 0.162, 0.070, STEEL], [0.162, 0.194, 0.088, IRON], [0.194, 0.224, 0.072, CHROME]]:
		var wide: float = part[2]
		kit.paint(part[3])
		kit.skin([kit.ring(part[0], wide, wide, wide, 8), kit.ring(part[1], wide, wide, wide, 8)])
	for way: float in [245.0, 335.0, 65.0, 155.0]:
		_piston(kit, OFF_FORE, _spot(way, 0.070, 0.052), _spot(way, 0.052, lower - 0.024), 0.038, 0.56)
	# A heavy cuff holds them together at the wrist.
	_segment(kit, OFF_FORE, [Vector2(lower - 0.052, 0.060), Vector2(lower - 0.046, 0.084), Vector2(lower - 0.024, 0.084), Vector2(lower - 0.022, 0.078), Vector2(lower - 0.004, 0.074), Vector2(lower, 0.050)], [STEEL, CHROME, IRON, IRON, IRON], 8)
	_gauntlet(kit)
	_steel_hand(kit)
	_steel_fan(kit)
	kit.grain = 0.05
	kit.gloom = 1.0


# A steel fist, and four fingers in front of it. The thumb has a bone to itself, since he's found out what it's for.
func _gauntlet(kit: Facet) -> void:
	kit.on(OFF_HAND, Vector3.ZERO, Vector3(0, -deg_to_rad(TURNED), 0), Vector3.ONE * OVERSIZE)
	var hand := []
	for cut: Vector4 in [Vector4(-0.004, 0.018, 0.018, 0.022), Vector4(0.030, 0.018, 0.028, 0.0370), Vector4(0.080, 0.016, 0.022, 0.0355)]:
		hand.append(kit.outline(cut.x, PackedVector2Array([Vector2(cut.y, -cut.w), Vector2(cut.y, cut.w), Vector2(-cut.z, cut.w), Vector2(-cut.z, -cut.w)])))
	kit.around = [STEEL, STEEL, CHROME, STEEL]
	kit.skin(hand.slice(0, 2), false, false)
	kit.around = [GAP, STEEL, CHROME, STEEL]
	kit.paint(CHROME)
	kit.skin(hand.slice(1), false, true)
	kit.around = []
	kit.bare = true
	kit.paint(GAP)
	for i: int in 3:
		var z := 0.0184 * (i - 1)
		kit.quad(Vector3(-0.0294, 0.036, z - 0.0014), Vector3(-0.0294, 0.036, z + 0.0014), Vector3(-0.0242, 0.080, z + 0.0022), Vector3(-0.0242, 0.080, z - 0.0022))
	kit.bare = false
	for i: int in 4:
		var z := -0.0276 + 0.0184 * i
		var end: float = [0.074, 0.080, 0.079, 0.072][i]
		var finger := []
		for cut: Vector2 in [Vector2(0.026, 0.034), Vector2(end, 0.039)]:
			finger.append(kit.outline(cut.x, PackedVector2Array([Vector2(0.016, z - 0.0080), Vector2(cut.y, z - 0.0058), Vector2(cut.y, z + 0.0058), Vector2(0.016, z + 0.0080)])))
		_sheath(kit, finger, [[STEEL, CHROME, STEEL]], 0.05)
		kit.paint(CHROME, 0.05)
		kit.quad(Vector3(0.039, end, z - 0.0058), Vector3(-0.004, end + 0.014, z - 0.0078), Vector3(-0.004, end + 0.014, z + 0.0078), Vector3(0.039, end, z + 0.0058))
	kit.on(THUMB, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * OVERSIZE)
	kit.skin([kit.ring(-0.006, 0.018, 0.018, 0.018, 4, PI / 4), kit.ring(0.030, 0.0185, 0.0185, 0.0185, 4, PI / 4), kit.ring(0.060, 0.013, 0.013, 0.013, 4, PI / 4)], false, true)


# The same hand open: long steel fingers in three pieces, with a dark knuckle under each.
func _steel_hand(kit: Facet) -> void:
	var hand := SPREAD + 1
	var big := 1.80
	kit.on(hand, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * big)
	kit.paint(STEEL)
	kit.skin([kit.ring(-0.004, 0.020, 0.020, 0.026, 6), kit.ring(0.014, 0.018, 0.020, 0.034, 6)], false, false)
	kit.on(hand, Vector3(0, 0.040, 0) * big, Vector3.ZERO, Vector3.ONE * big)
	kit.paint(STEEL)
	kit.box(Vector3(0.030, 0.056, 0.068), Vector2(0.9, 1.16))
	for i: int in 4:
		var at := float(i) - 1.5
		var size: float = [0.066, 0.078, 0.080, 0.070][i]
		var root := Vector3(0, 0.070, at * 0.0205)
		var way := Vector3(0.16, 1.0, at * 0.24).normalized()
		var curl := Vector3(0.95, 1.0, at * 0.10).normalized()
		var middle := root + way * size * 0.52
		kit.paint(GAP)
		kit.on(hand, root * big, Vector3.ZERO, Vector3.ONE * big)
		kit.box(Vector3(0.020, 0.010, 0.017))
		kit.paint(CHROME)
		_bar(kit, hand, (root + way * 0.004) * big, middle * big, 0.0098 * big, 0.0084 * big, 5)
		kit.paint(GAP)
		kit.on(hand, middle * big, Vector3.ZERO, Vector3.ONE * big)
		kit.box(Vector3(0.021, 0.009, 0.020))
		kit.paint(STEEL)
		_bar(kit, hand, (middle + curl * 0.004) * big, (middle + curl * size * 0.52) * big, 0.0090 * big, 0.0050 * big, 5)
	kit.paint(CHROME)
	var base := Vector3(0.006, 0.022, 0.030)
	var bent := base + Vector3(0.010, 0.022, 0.026)
	_bar(kit, hand, base * big, bent * big, 0.0115 * big, 0.0098 * big, 5)
	kit.paint(STEEL)
	_bar(kit, hand, bent * big, (bent + Vector3(0.012, 0.030, 0.006)) * big, 0.0098 * big, 0.0056 * big, 5)


# And with its fingers fanned out, for calling his sword.
func _steel_fan(kit: Facet) -> void:
	var big := 1.56
	var full := Vector3.ONE * big
	kit.on(FANNED, Vector3.ZERO, Vector3.ZERO, full)
	kit.paint(STEEL)
	kit.skin([kit.ring(-0.004, 0.020, 0.020, 0.026, 6), kit.ring(0.014, 0.018, 0.020, 0.034, 6)], false, false)
	kit.on(FANNED, Vector3(0, 0.036, 0) * big, Vector3.ZERO, full)
	kit.box(Vector3(0.030, 0.058, 0.070), Vector2(0.9, 1.16))
	for i: int in 5:
		var ends := _finger(i, 1.0, 1.06)
		var middle := ends[0].lerp(ends[1], 0.5)
		kit.paint(GAP)
		kit.on(FANNED, ends[0] * big, Vector3.ZERO, full)
		kit.box(Vector3(0.022, 0.014, 0.020))
		kit.paint(CHROME)
		_bar(kit, FANNED, ends[0] * big, middle * big, 0.0122 * big, 0.0104 * big, 5)
		kit.paint(GAP)
		kit.on(FANNED, middle * big, Vector3.ZERO, full)
		kit.box(Vector3(0.024, 0.012, 0.023))
		kit.paint(STEEL)
		_bar(kit, FANNED, middle * big, (ends[1] + Vector3(0.012, 0, 0)) * big, 0.0112 * big, 0.0066 * big, 5)


# What's left of the other sleeve, and of the arm that was in it: leather, then skin, both burnt off in shreds. It's gone in
# front, where everybody can see what was under it, and hangs down further at the back.
func _ripped(kit: Facet) -> void:
	kit.gloom = 0.2
	kit.on(OFF_ARM)
	var cap := []
	for cut: Array in [[-0.106, 0.096], [-0.088, 0.116], [-0.052, 0.128], [-0.008, 0.130], [-0.014, 0.119], [0.010, 0.121]]:
		var wide: float = cut[1]
		var rim: Facet.Ring = kit.ring(cut[0], wide, wide, wide, 8, 0.0, Vector2.ZERO, 0.62)
		if cap.size() > 2:
			for i: int in rim.at.size():
				rim.at[i].y += 0.036 * sin(deg_to_rad(45.0 * i + 20.0))
		cap.append(rim)
	kit.paint(LAPEL)
	kit.skin([cap[0], cap[1], cap[2], cap[3]], true, false, [LAPEL, LEATHER, LEATHER])
	kit.paint(CHAR)
	kit.skin([cap[3]], false, true)
	# The skin goes on for a finger's breadth. That's all there is of it.
	kit.paint(FRAYED)
	kit.skin([cap[4], cap[5]], false, false)
	for i: int in 8:
		var from := (cap[5] as Facet.Ring).at[i]
		var to := (cap[5] as Facet.Ring).at[(i + 1) % 8]
		var deep: float = [0.040, 0.026, 0.050, 0.030, 0.044, 0.020, 0.032, 0.024][i]
		_shard(kit, OFF_ARM, from, from.lerp(to, 0.55) + Vector3(0, deep, 0), to, FRAYED, CHAR, 0.10)
	var hem: Facet.Ring = cap[3]
	for i: int in 8:
		var from := hem.at[i]
		var to := hem.at[(i + 1) % 8]
		var deep: float = [0.044, 0.030, 0.056, 0.030, 0.050, 0.016, 0.030, 0.022][i]
		var out := Vector3(1.05, 1, 1.05)
		_shard(kit, OFF_ARM, from * out - Vector3(0, 0.012, 0), from.lerp(to, 0.4) * out + Vector3(0, deep, 0), to * out - Vector3(0, 0.012, 0), LEATHER, CHAR)
	kit.gloom = 0.0
	for trail: Trail in trails:
		_strip(kit, trail)
	kit.gloom = 1.0


# A shred of the sleeve on its two bones, singed where it has frayed.
static func _strip(kit: Facet, trail: Trail) -> void:
	var top := trail.first
	var end := top + 1
	var size := trail.link
	var wide := size * 0.40
	var a := Vector3(wide * 0.75, 0, 0)
	var b := Vector3(-wide * 0.75, 0, 0)
	var c := Vector3(wide, 0, wide * 0.25)
	var d := Vector3(-wide, 0, -wide * 0.15)
	var tip := Vector3(wide * 0.75, size * 0.62, 0)
	var nick := Vector3(wide * 0.15, size * 0.42, wide * 0.20)
	var low := Vector3(-wide * 0.40, size, 0)
	for cut: Array in [
		[CHAR, a, b, d, top, top, end], [CHAR, a, d, c, top, end, end], [CHAR, c, d, nick, end, end, end],
		[FRAYED, c, nick, tip, end, end, end], [FRAYED, d, low, nick, end, end, end],
	]:
		kit.paint(cut[0], 0.5)
		kit.tri(cut[1], cut[2], cut[3], cut[4], cut[5], cut[6])
		kit.paint(FRAYED, 0.5)
		kit.tri(cut[1], cut[3], cut[2], cut[4], cut[6], cut[5])
	# Both sides count as one plane. This is just enough to tip the scales, so that it faces somewhere.
	kit.paint(CHAR, 0.5)
	kit.tri(a, b, Vector3(0, size * 0.08, 0), top, top, top)


# A neck like a bollard: skin on one side, cables on the other.
func _throat(kit: Facet) -> void:
	kit.grain = 0.05
	for part: Array in [
		[rows(kit, CHEST, [Vector4(0.205, 0.086, 0.076, 0.098), Vector4(0.268, 0.076, 0.074, 0.084)], 8, PI / 8), [SKIN, NAPE, NAPE, NAPE, GAP, STEEL, GAP, SKIN]],
		[rows(kit, CHEST, [Vector4(0.268, 0.076, 0.074, 0.084)], 8, PI / 8) + rows(kit, HEAD, [Vector4(0.032, 0.080, 0.082, 0.088)], 8, PI / 8), [NAPE, NAPE, NAPE, NAPE, GAP, STEEL, GAP, NAPE]],
	]:
		kit.around = part[1]
		kit.paint(NAPE)
		kit.skin(part[0], false, false)
	kit.around = []


# Something painted on his face, as (z, height): any convex shape, counter-clockwise from the front with his right on the left.
func _painted(kit: Facet, swatch: Array, shape: Array, off_by := 0.004, light := 0.0) -> void:
	kit.paint(swatch, light)
	_mark(kit, HEAD, shape, off_by)


# One half of a hard face with nothing going on in it.
func _visage(kit: Facet) -> void:
	kit.on(HEAD)
	kit.grain = 0.05
	var rings: Array[Facet.Ring] = []
	for cut: Array in skull_cuts:
		rings.append(kit.outline(cut[0], _mirrored(cut[1])))
	# His jaw goes up towards the ears.
	for i: int in rings[0].at.size():
		rings[0].at[i].y += 0.0276 * (1.0 - smoothstep(0.0, 0.069, rings[0].at[i].x))
	kit.around = [SKIN, SKIN, SKIN, NAPE, NAPE, NAPE, STEEL, STEEL, STEEL, CHROME, CHROME, CHROME]
	kit.skin(rings, false, true)
	kit.around = []
	kit.paint([NAPE[2]])
	kit.skin([rings[0]], true, false)
	# Where his skin ends it's torn, with a burn along the edge. Each flap has a lower end, an upper end and a reach.
	_painted(kit, CHAR, [Vector2(-0.0040, 0.0023), Vector2(-0.0040, 0.1955), Vector2(0.0034, 0.1955), Vector2(0.0034, 0.0023)], 0.0052)
	for flap: Vector3 in [Vector3(0.0023, 0.0340, 0.0150), Vector3(0.0740, 0.0980, 0.0040), Vector3(0.1500, 0.1800, 0.0190), Vector3(0.1720, 0.1955, 0.0070)]:
		var middle := lerpf(flap.x, flap.y, 0.6)
		_painted(kit, CHAR, [Vector2(0.0040, flap.x), Vector2(-flap.z - 0.0065, middle), Vector2(0.0040, flap.y)], 0.0058)
		_painted(kit, SKIN, [Vector2(0.0040, flap.x + 0.0040), Vector2(-flap.z, middle), Vector2(0.0040, flap.y - 0.0040)], 0.0070)
	# His nose, or the half of it he has.
	kit.on(HEAD)
	kit.paint(SKIN)
	kit.hull([
		Vector3(_brink(0.1357, 0) - 0.0046, 0.1357, 0.0011), Vector3(_brink(0.1357, 0.0092) - 0.0046, 0.1334, 0.0115), Vector3(0.1242, 0.0943, 0.0011), Vector3(0.1219, 0.0943, 0.008),
		Vector3(0.0897, 0.0805, 0.0011), Vector3(0.0897, 0.0839, 0.023), Vector3(0.0874, 0.1012, 0.0184),
	], 0.0)
	# A mouth like a slot, and it stays that way whatever happens.
	_painted(kit, MAW, [Vector2(0.0046, 0.0535), Vector2(0.0046, 0.0604), Vector2(0.0414, 0.0581), Vector2(0.0437, 0.0494)], 0.0046)
	_painted(kit, [SKIN[1], SKIN[2], SKIN[2]], [Vector2(0.0092, 0.0368), Vector2(0.0069, 0.046), Vector2(0.0345, 0.0437), Vector2(0.0322, 0.0379)], 0.0034)
	# One brow, dark and level.
	kit.paint(STERN)
	kit.on(HEAD, Vector3(_brink(0.1587, 0.0368) + 0.0034, 0.1598, 0.0379), Vector3(0.10, -0.30, 0))
	kit.box(Vector3(0.0184, 0.0149, 0.0598), Vector2(0.7, 0.9))
	kit.paint(SKIN)
	kit.on(HEAD, Vector3(-0.0046, 0.1127, 0.0816), Vector3(0, 0.35, 0))
	kit.box(Vector3(0.0368, 0.0552, 0.0184), Vector2(1.25, 1.0), Vector2(-0.0046, 0.0046))


# Dark glasses, or the half of them that's left.
func _shades(kit: Facet) -> void:
	var spots: Array[Vector3] = []
	for at: Vector2 in [Vector2(0.0034, 0.1242), Vector2(0.0034, 0.1507), Vector2(0.069, 0.153), Vector2(0.0667, 0.1184), Vector2(0.0414, 0.1046), Vector2(0.0161, 0.1069)]:
		var x := maxf(_brink(at.y, at.x), 0.0575)
		spots.append(Vector3(x + 0.0184, at.y, at.x))
		spots.append(Vector3(x - 0.0069, at.y, at.x))
	kit.on(HEAD)
	kit.paint(GLASS)
	kit.hull(spots, 0.0)
	kit.paint(BLACK)
	kit.on(HEAD, Vector3(0.0253, 0.1403, 0.0805))
	kit.box(Vector3(0.0966, 0.0161, 0.0092))
	_painted(kit, SHEEN, [Vector2(0.0138, 0.1288), Vector2(0.0253, 0.146), Vector2(0.0391, 0.146), Vector2(0.0253, 0.1265)], 0.0201, 0.3)
	_painted(kit, SHEEN, [Vector2(0.0345, 0.1265), Vector2(0.046, 0.1449), Vector2(0.0517, 0.1449), Vector2(0.0403, 0.1265)], 0.0201, 0.3)


# And the half that doesn't need any: a steel skull with a lamp in its socket and teeth all the way back.
func _skull_plates(kit: Facet) -> void:
	kit.gloom = 0.0
	var z := -eye_at.z
	var y := eye_at.y
	# The socket is a dark hole, so the lamp has something to shine in.
	_painted(kit, GAP, [Vector2(-0.0667, 0.115), Vector2(-0.0644, 0.1472), Vector2(-0.0391, 0.1587), Vector2(-0.0092, 0.1495), Vector2(-0.008, 0.1196), Vector2(-0.0276, 0.1012), Vector2(-0.0506, 0.1012)], 0.0046)
	kit.paint(CHROME)
	for bone: Array in [
		[Vector2(-0.0046, 0.1472), Vector2(-0.0069, 0.1633), Vector2(-0.0391, 0.1771), Vector2(-0.0713, 0.161), Vector2(-0.069, 0.1472), Vector2(-0.0391, 0.161)],
		[Vector2(-0.0138, 0.0966), Vector2(-0.0276, 0.1035), Vector2(-0.0506, 0.1035), Vector2(-0.0713, 0.1173), Vector2(-0.0713, 0.0966), Vector2(-0.0414, 0.0805)],
	]:
		var spots: Array[Vector3] = []
		for at: Vector2 in bone:
			var x := maxf(_brink(at.y, at.x), 0.0529)
			spots.append(Vector3(x + 0.0149, at.y, at.x))
			spots.append(Vector3(x - 0.0069, at.y, at.x))
		kit.on(HEAD)
		kit.hull(spots, 0.0)
	_painted(kit, GAP, [Vector2(-0.0184, 0.0805), Vector2(-0.0069, 0.1058), Vector2(-0.0069, 0.0782)], 0.0046)
	_painted(kit, GAP, [Vector2(-0.069, 0.046), Vector2(-0.069, 0.0874), Vector2(-0.0483, 0.0759), Vector2(-0.0506, 0.0345)], 0.0046)
	_painted(kit, GAP, [Vector2(-0.0483, 0.0345), Vector2(-0.0506, 0.0736), Vector2(-0.0069, 0.0736), Vector2(-0.0069, 0.0345)], 0.0034)
	kit.paint(TEETH, 0.2)
	for row: Array in [[0.0638, 0.0167], [0.0454, 0.0155]]:
		for i: int in 4:
			var across := -0.0121 - 0.0106 * i
			var up: float = row[0]
			kit.on(HEAD, Vector3(_brink(up, across) + 0.0023, up, across), Vector3(0, 0.10 + 0.14 * i, -PI / 2))
			_block(kit, Vector3(row[1], 0.008, 0.009), 0.85)
	_painted(kit, GAP, [Vector2(-0.0299, 0.0034), Vector2(-0.0299, 0.0299), Vector2(-0.0253, 0.0299), Vector2(-0.0253, 0.0034)], 0.0046)
	# The lamp has a bone to itself, so that it can go out.
	var turned := Vector3(0, 0.30, -PI / 2)
	kit.paint(EYE, 0.85)
	kit.on(LAMP, Vector3(_brink(y, z) + 0.0023, y + 0.0023, z), turned)
	kit.skin([kit.ring(0, 0.0275, 0.0275, 0.0275, 8), kit.ring(0.013, 0.0215, 0.0215, 0.0215, 8)], false, true)
	kit.bare = true
	kit.paint(CORE, 0.9)
	kit.on(LAMP, Vector3(_brink(y, z) + 0.0023, y + 0.0023, z), turned)
	kit.skin([kit.ring(0.0135, 0.0065, 0.0065, 0.0065, 6)], false, true)
	kit.bare = false
	kit.gloom = 1.0


# Short at the sides and straight up on top, in spikes. Nobody has ever seen a comb near it.
func _hedge(kit: Facet) -> void:
	kit.on(HEAD)
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	# From the middle of his forehead round to the back of his neck, with the height of the hairline.
	var half: Array[Vector3] = [
		Vector3(0.1023, 0.1943, 0), Vector3(0.1023, 0.1932, 0.0242), Vector3(0.1, 0.1955, 0.0494), Vector3(0.0909, 0.1932, 0.0713), Vector3(0.0552, 0.1943, 0.0816), Vector3(0.0161, 0.1886, 0.0857),
		Vector3(0.0161, 0.1012, 0.0857), Vector3(-0.0069, 0.0805, 0.0857), Vector3(-0.0322, 0.0828, 0.0857), Vector3(-0.0575, 0.0782, 0.0839), Vector3(-0.0805, 0.0805, 0.0621),
		Vector3(-0.0885, 0.0759, 0.0322), Vector3(-0.0885, 0.0805, 0),
	]
	for i: int in half.size() * 2 - 2:
		var at := half[mini(i, half.size() * 2 - 2 - i)]
		if i >= half.size():
			at.z = -at.z
		low.append(at)
		high.append(Vector3(at.x, 0.2230 + 0.08 * at.x, at.z))
	kit.around = _twice([HAIR, STUBBLE, HAIR, STUBBLE, HAIR, HAIR, STUBBLE, HAIR, STUBBLE, HAIR, STUBBLE, HAIR])
	kit.paint(TOP)
	kit.skin([Facet.Ring.new(HEAD, low), Facet.Ring.new(HEAD, high)], false, false)
	kit.around = []
	kit.paint(TOP)
	kit.skin([Facet.Ring.new(HEAD, high)], false, true)
	for i: int in high.size():
		var a := high[i]
		var b := high[(i + 1) % high.size()]
		if not a.is_equal_approx(b):
			_shard(kit, HEAD, a, a.lerp(b, [0.3, 0.7, 0.5][i % 3]) * Vector3(1.06, 1, 1.06) + Vector3(0, [0.0270, 0.0190, 0.0320][i % 3], 0), b, TOP, HAIR, 0.5)
	for tuft: Vector3 in [Vector3(0.066, 0.040, 0.030), Vector3(0.070, 0.036, -0.026), Vector3(0.036, 0.044, 0.004), Vector3(0.018, 0.038, 0.050), Vector3(0.022, 0.042, -0.048), Vector3(-0.022, 0.040, 0.020), Vector3(-0.026, 0.038, -0.030)]:
		kit.paint(TOP if tuft.y > 0.039 else HAIR)
		kit.on(HEAD, Vector3(tuft.x, 0.2180 + 0.08 * tuft.x, tuft.z))
		kit.spike(kit.ring(0, 0.026, 0.026, 0.024, 4), Vector3(0.006, tuft.y, tuft.z * 0.12))
	kit.paint(STUBBLE)
	for side: float in [1.0, -1.0]:
		var from := 0.0857 if side > 0.0 else -0.069
		var to := 0.069 if side > 0.0 else -0.0857
		kit.on(HEAD)
		kit.quad(Vector3(0.0161, 0.1012, from), Vector3(0.0161, 0.1012, to), Vector3(0.0161, 0.1886, to), Vector3(0.0161, 0.1886, from))


# --- What moves by itself ------------------------------------------------------------------------


func fuss(dt: float) -> void:
	super(dt)
	_alone = _alone + dt if armed < 0.5 else 0.0
	# His feet point the way his knees do.
	var out := atan(dials[SPLAY])
	bones[FOOT].basis = Basis(Vector3.UP, -out) * bones[FOOT].basis
	bones[FAR_FOOT].basis = Basis(Vector3.UP, out) * bones[FAR_FOOT].basis
	_thumbs_up(smoothstep(0.0, 0.5, _thumb), 1.0 + 0.25 * smoothstep(0.5, 1.0, _thumb))
	var lit := (1.0 - _dark) * (1.0 + 0.40 * _flare)
	var at := Vector3(_brink(eye_at.y, eye_at.z), eye_at.y, -eye_at.z) * head_size
	bones[LAMP] = bones[HEAD] * Transform3D(Basis.from_scale(Vector3.ONE * lit), at - at * lit) if lit > 0.05 else GONE
	_thumb = 0.0
	_dark = 0.0
	_flare = 0.0
	_droop = 0.0


# His steel thumb lies across the fingers. When he has something to say it points up, whatever the arm does.
func _thumbs_up(up: float, size: float) -> void:
	var round_by := deg_to_rad(TURNED)
	if up > 0.0:
		var line := bones[OFF_FORE].basis.y
		var ahead := Vector3(line.x, 0, line.z).normalized() if absf(line.y) < 0.98 else Vector3.RIGHT
		var side := ahead.cross(Vector3.UP)
		var raised := Basis(side * cos(round_by) - Vector3.UP * sin(round_by), ahead, side * sin(round_by) + Vector3.UP * cos(round_by))
		bones[OFF_HAND].basis = bones[OFF_HAND].basis.orthonormalized().slerp(raised, up) * size
	var turn := lerpf(0.10, PI, up)
	var way := Vector3(sin(turn), lerpf(0.22, -0.16, up), -cos(turn)).normalized()
	bones[THUMB] = bones[OFF_HAND] * Transform3D(Basis(Vector3.UP, -round_by), Vector3.ZERO) * Transform3D(Basis(Quaternion(Vector3.UP, way)), Vector3(0.040, 0.034, 0.034).lerp(Vector3(0.006, 0.034, 0.030), up) * OVERSIZE)


# Two pillars, and a chest for whoever is watching.
func _stand(sunk := 0.0, wide := 0.0) -> void:
	hips(0.0, stands - sunk, leans, 1.25)
	near_foot(-strides - wide, 0, 0.090)
	far_foot(strides + wide, 0, -0.060)
	dials[TOES] = 1.40
	dials[SPLAY] = 0.45
	torso(0.02, 0.10)


# --- How he moves --------------------------------------------------------------------------------


# His head turns in steps, and there's a long stop after each.
func _scan() -> float:
	var at := clock / 1.3
	var i := int(at) % SCAN.size()
	return lerpf(SCAN[(i + SCAN.size() - 1) % SCAN.size()], SCAN[i], smoothstep(0.0, 0.16, fmod(at, 1.0)))


# Both arms hang down. The steel one is a load to carry: it pulls straight at the ground, in front of his leg, with its claw
# open as if a throat were missing in it.
func _dangle() -> void:
	arms(Vector3(-0.060, -0.455, 0.010), along(HUNG, 0.3), Vector3(0.050, -0.474, 0.060), 1.0, Vector3(-0.3, 0.0, -1.0), Vector3(0.8, 0.0, -0.6), 0.0)
	shown = 0.9


# Nothing moves but his head. Once in a while it stops at whoever is watching, and he lets them know what he thinks of them:
# one thumb.
func idle() -> void:
	var t := fmod(since, 8.0)
	var at_us := _during(t, 4.2, 4.4, 7.0, 7.2)
	_stand()
	head(-aim.angle() * 0.40 * (1.0 - at_us), lerpf(_scan(), 1.35, at_us))
	_dangle()
	if _has < 0.9:
		_empty_hand(_alone)
	elif not (_pair or _double or _giant):
		_approve(_during(t, 4.7, 5.1, 6.7, 7.2), _during(t, 5.05, 5.20, 6.6, 6.75))


# Something was in there a moment ago. He looks at the hand, tries it out, and looks up again.
func _empty_hand(t: float) -> void:
	var looks := _during(t, 0.10, 0.50, 2.20, 2.60) if t < 2.6 else 0.0
	var rest := Vector3(dials[OFF_X], dials[OFF_Y], dials[OFF_Z])
	off(rest.lerp(Vector3(0.10, -0.06, 0.20), looks), Vector3(-0.15, -0.2, -1.0).lerp(Vector3(0.5, -1, -0.3), looks))
	dials[NOD] = lerpf(dials[NOD], 0.34, looks)
	dials[GAZE] = lerpf(dials[GAZE], 1.60, looks)
	dials[OPEN] = 1.0 - looks * (0.5 - 0.5 * cos(clampf(t - 0.6, 0.0, 1.5) * TAU / 0.75))
	palm = 1.0
	_flare = 1.0 if t > 2.6 and t < 2.9 else 0.0


# With one hand on the sword, the steel one is yanked back like a piston, and that's what drives the blade round.
func slash(t: float, by := 1.0) -> void:
	var low := dials[HIP_Y]
	super(t, by)
	if footed:
		# On his knee there's nothing left to go down for.
		dials[HIP_Y] = maxf(dials[HIP_Y], minf(low, KNEELS))
	if _pair or _double or _giant:
		return
	_ease(OFF_X, Vector3(-0.40, -0.12, -0.14).normalized() * 0.48, Vector3(-0.2, -1.0, 0.3), by)
	dials[OPEN] = lerpf(dials[OPEN], 0.0, by)


# Bending is for others. He tips over backwards in one piece with a leg straight out in front, and at the end of it he stands on his
# heels like a plank that somebody forgot to let go of.
func poise(footing: Footing, strain: float) -> void:
	super(footing, strain)
	if footing != Footing.STANDING:
		return
	var on := _drawn(strain)
	var tips := 1.0 - 0.6 * smoothstep(0.1, 0.8, -flat.y)
	var tilt := lerpf(lerpf(0.06, 0.36, on.x), 0.88, on.y) * tips
	var heel := lerpf(lerpf(-0.04, 0.16, on.x), 0.50, on.y) * tips
	var leg := stands * 0.985
	var at := Vector2(heel - sin(tilt) * leg, cos(tilt) * leg)
	hips(at.x, at.y, -tilt, 0.40)
	torso(0.0, 0.0)
	near_foot(heel, 0, 0.09, -0.8 * tilt)
	var up := lerpf(lerpf(0.16, 0.95, on.x), tilt + 0.10, on.y)
	far_foot(at.x + sin(up) * leg, maxf(0.0, at.y - cos(up) * leg), -0.06, -0.8 * up)


# A freight train. Nothing above the belt knows about it, except for the arms. He keeps his chest to us and the steel arm in
# front of it, so it's never lost behind the jacket.
func run() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var beat := cos(TAU * stride * way)
	hips(0.0, 0.732, 0.10 * way, 0.48 - 0.08 * beat)
	pace(PISTON, stride * way, 0.095, -0.095, 0.86 if way > 0.0 else 0.70)
	torso(0.02, 0.36 + 0.10 * beat)
	head(-aim.angle() * 0.40, 0.95)
	var near := swing(-0.25 - 0.45 * beat, 1.25, 0.16, 0.06)
	var far := swing(0.42 + 0.34 * beat, 1.35, -0.02, -0.10)
	gun(near[0], near[1])
	off(far[0], far[1])
	_point(along(Vector3(0.62, 0.78, 0.10), 0.3))
	dials[OPEN] = 0.0
	palm = 0.0


# Straight up, like a lift.
func leap() -> void:
	hips(0.0, stands, 0.0, 0.80)
	near_foot(-0.060, -0.015, 0.100, 0.90)
	far_foot(0.060, 0.000, -0.090, 0.90)
	torso(0.0, 0.10)
	head(-0.08 - aim.angle() * 0.40, 1.0)
	arms(Vector3(-0.10, -0.44, 0.09), along(Vector3(-0.25, -1, 0.40), 0.35), Vector3(0.13, -0.44, 0.03), 1.0, Vector3(-1, 0, 0.3), Vector3(0.8, 0, -0.6), 0.0)
	shown = 0.9


# He waits until it's over, with the blade beside him, clear of his face.
func fall() -> void:
	hips(0.0, stands, -0.02, 0.90)
	near_foot(-0.13, 0.0, 0.105)
	far_foot(0.13, 0.0, -0.095)
	dials[TOES] = 0.90
	dials[SPLAY] = 0.35
	torso(0.02, 0.10)
	head(0.10 - aim.angle() * 0.40, 1.05)
	arms(Vector3(-0.17, -0.36, 0.12), Vector3(-0.22, 1, 0.10), Vector3(0.25, -0.38, 0.02), 1.0, Vector3(-0.6, -0.3, -0.6), Vector3(0.7, 0.2, -0.7), 0.0)
	shown = 0.9


# The ground gives before he does. After a deep fall that takes a knee and the steel fist.
func land() -> void:
	if thud > DEEP:
		_arrive(smoothstep(0.14, 0.25, since))
		return
	var press := exp(-since * 9.0) * thud
	_stand(0.090 * press, 0.05 * press)
	dials[LEAN] += 0.10 * press
	dials[BEND] += 0.10 * press
	head(0.10 * press - aim.angle() * 0.40, 1.30)
	_dangle()
	dials[OPEN] = 1.0 - press


# How he arrives: on one knee, with the steel fist in the ground and the sword held out behind him. "up" is how far he has
# raised his face to whoever is watching.
func _arrive(up: float) -> void:
	var dip := 0.05 * exp(-since * 16.0)
	hips(-0.08, KNEELS - dip, 0.14, 0.95)
	near_foot(-0.46, 0.0, 0.120, 1.20)
	far_foot(0.15, 0.0, -0.110, 0.0)
	torso(0.52, 0.10)
	head(0.62 - 0.70 * up, 1.05)
	arms(Vector3(-0.36, 0.10, 0.08), along(Vector3(-0.70, 0.75, 0.15), 0.0), Vector3(0.22, -0.43 + dip / LONGER, 0.08), 0.0, Vector3(-0.3, -1.0, 0.3), Vector3(0.9, 0.1, -0.3), 0.0)
	_flare = up


# After a stomp that hit nobody he stays down there a little longer, and says nothing about it.
func kneel() -> void:
	_arrive(0.0)


# Like a crate on an axle.
func flip() -> void:
	var t := clampf(since / 0.34, 0, 1)
	dials[SPIN] = TAU * smoothstep(0.0, 1.0, t)
	hips(0.0, stands, 0.0, 0.60)
	near_foot(-0.030, 0.020, 0.090, 0.20)
	far_foot(0.030, 0.030, -0.090, 0.20)
	torso(0.0, 0.10)
	head(0.0, 0.95)
	arms(Vector3(-0.05, -0.43, 0.09), Vector3(-0.10, -1, 0.30), Vector3(0.05, -0.43, -0.06), 1.0, Vector3(-1, 0, 0.3), Vector3(-1, 0, -0.3), 0.0)


# On one knee, with the steel hand dragging behind.
func slide() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	hips(-0.04 * way, 0.440, -0.18 * way, 0.70)
	near_foot(-0.44 * way, 0.0, 0.110, 1.10 * way)
	far_foot(0.50 * way, 0.0, -0.090, -0.15 * way)
	torso(0.16 * way, 0.10)
	head(-0.05 - aim.angle() * 0.40, 1.0)
	arms(Vector3(0.24 * way, -0.10, 0.12), along(Vector3(0.45 * way, 1, 0.1), 0.35), Vector3(-0.30 * way, -0.20, -0.10), 1.0, Vector3(-0.2 * way, -1, 0.4), Vector3(-0.8 * way, 0, -0.8), 0.0)


# Steel fingers go into rock like into butter, and below them he hangs like a plumb line. His boots have nothing to do with it.
func _holds(_wall: float) -> void:
	var swings := 0.03 * sin(clock * 2.2)
	hips(-0.24 + swings, 0.720, -0.10, 1.35)
	near_foot(-0.18 + 2.0 * swings, -0.08, 0.060, 1.1)
	far_foot(-0.10 + 2.0 * swings, -0.09, -0.050, 1.1)
	dials[SPLAY] = 4.0
	torso(0.0, 0.15)
	head(0.40 * aim.y, 2.1 + 0.3 * _scan())
	arms(Vector3(-0.10, -0.32, 0.10), along(Vector3(-0.7, 0.8, 0.2), 0.3), Vector3(0.2, 0.1, 0), 0.0, Vector3(-0.2, -1, 0.2), Vector3(0.8, -0.2, -0.5), 0.0)
	grab(-1, Vector3(0.140, lerpf(1.45, 1.55, smoothstep(0.03, 0.20, since)), -0.10), Vector3(0.3, -0.2, -1.0))


# Turned round he hangs there just the same, but for one knee: seen from the side, two straight legs are a single spike. Empty-handed
# too: he doesn't box.
func _backed(_wall: float) -> void:
	var swings := 0.03 * sin(clock * 2.2)
	hips(0.01 + swings, 0.760, -0.04, 0.20)
	near_foot(0.02 + 2.0 * swings, -0.08, 0.070, 0.9)
	far_foot(0.10 + 2.0 * swings, 0.10, -0.050, 0.7)
	torso(0.0, -0.40)
	head(-aim.angle() * 0.40, 0.80)
	arms(Vector3(0.17, -0.12, 0.08), along(Vector3(0.45, 1, 0.05)), Vector3(-0.16, -0.16, -0.12), 0.0, Vector3(-0.5, -1, 0.4), Vector3(-0.5, -1, -0.4), 0.0)
	grab(-1, Vector3(-0.140, 1.55, -0.10), Vector3(-0.5, -0.3, -0.7))


func _sags(more: float) -> void:
	dials[HIP_X] += 0.04 * more
	dials[HIP_Y] -= 0.03 * more
	dials[NEAR_X] -= 0.10 * more
	dials[FAR_X] -= 0.10 * more
	dials[FAR_Y] += 0.06 * more


# Somebody has shown him how people do it. He does it once, and gets it right.
func win() -> void:
	_stand()
	head(0.0, 1.35)
	_dangle()
	_approve(smoothstep(0.05, 0.50, since), smoothstep(0.45, 0.70, since))


# He can't be stopped. He comes down on his belly and hauls himself along by the bare arm, three times, with his chin up. He's
# reaching out once more when the light in his eye goes out, and then he drops.
func encore() -> void:
	var t := cue / HAUL + 0.35
	# He lands with that arm stretched out already.
	var at := 0.35 if cue < 0.0 else fposmod(t, 1.0) if t < 3.0 else minf(t - 3.0, 0.35)
	var falls := smoothstep(3.80, 4.10, t)
	var by := clampf((at - 0.35) / 0.6, 0.0, 1.0)
	var bent := smoothstep(0.35, 0.95, at) if at >= 0.35 else 1.0 - smoothstep(0.0, 0.35, at)
	hips(0.0, stands, leans, 0.25)
	near_foot(-strides, 0, 0.090)
	far_foot(strides, 0, -0.060)
	dials[TOES] = 0.30
	dials[SPLAY] = 0.45
	torso(-0.12, 0.10)
	rears = lerpf(0.38 + 0.14 * sin(PI * by), 0.0, falls)
	head(lerpf(-1.15, -0.45, falls), lerpf(0.35, 0.60, falls))
	# The hands stay on the ground, which is further below his shoulders while he has them up.
	var ground := lerpf(-0.10, -0.04, falls)
	arms(_prone(-0.30, ground - 0.22, -0.02), along(Vector3(-0.35, -1, 0.1), 0.3), _prone(lerpf(0.40, -0.02, bent), ground, lerpf(-0.14, 0.02, bent)), 1.0, _prone(0.3, -1, 0.5), _prone(-0.6, 0.2, -0.8), 0.0)
	shown = 0.9
	if cue >= 0.0 and t < 3.0:
		tread = 0.50 * 6.0 * by * (1.0 - by) / (0.6 * HAUL)
	_dark = smoothstep(3.65, 3.80, t)


# It takes more than that to change his face, but the light in his eye goes out.
func pancake() -> void:
	super()
	mouth = FLAT
	brows = Vector2.ZERO
	_dark = 1.0 if cue > 0.55 or fmod(cue, 0.18) > 0.12 else 0.0


# The same haul once more, for as long as it takes. Lying still, the light in his eye flickers, and his thumb goes up: he'll be back.
func drag() -> void:
	var at := fposmod(stroke, 1.0)
	var by := clampf((at - hauls.y) / (hauls.z - hauls.y), 0.0, 1.0)
	var bent := smoothstep(hauls.y, hauls.z, at) if at >= hauls.y else 1.0 - smoothstep(0.0, hauls.y, at)
	var up := (1.0 - hauling) * _during(fmod(rests, 4.0), 0.9, 1.3, 2.6, 2.9)
	_sprawl()
	torso(-0.12, 0.10)
	rears = lerpf(0.14, 0.34 + 0.14 * sin(PI * by), hauling)
	head(lerpf(-0.60, -1.15, hauling), 0.35 * seen)
	_lay_hands(
		_prone(-0.30, -0.32, -0.02), _prone(lerpf(0.42, -0.12, bent), -0.10, lerpf(-0.14, 0.02, bent)),
		_prone(-0.16, -0.16, 0.10), _prone(0.18, lerpf(-0.10, 0.20, up), -0.10))
	# It would take more than this to change his face.
	mouth = FLAT
	brows = Vector2.ZERO
	_thumb = up
	_dark = 1.0 if hauling < 0.5 and fmod(rests, 1.7) > 1.45 and fmod(rests, 0.12) > 0.05 else 0.0


# His one word, with the thumb held out to us. Then the pressure comes off in one long hydraulic breath. Later he does the thumb
# again, in case somebody has missed it.
func boast() -> void:
	var line := since - SPEECH
	var said := _during(line, -0.06, 0.04, 0.47, 0.80)
	var sigh := _during(line, 1.02, 1.12, 1.40, 1.75)
	var t := fmod(maxf(0.0, line - 2.5), 5.0)
	_stand(0.035 * sigh)
	head(0.10 * said + 0.14 * sigh, 1.35)
	_dangle()
	_approve(
		maxf(_during(line, -0.70, -0.25, 1.02, 1.50), _during(t, 0.8, 1.9, 4.0, 4.6)),
		maxf(_during(line, -0.30, -0.06, 0.95, 1.05), _during(t, 1.7, 2.1, 4.0, 4.3)))
	dials[OFF_X] += 0.08 * said
	dials[OFF_Z] += 0.10 * said


# No thumb and no lamp for anybody then.
func sober(by: float, footing: Footing) -> void:
	super(by, footing)
	_thumb *= 1.0 - by
	_flare *= 1.0 - by
	if footing == Footing.STANDING:
		_ease(OFF_X, Vector3(0.050, -0.474, 0.060), Vector3(0.8, 0.0, -0.6), by)


# The steel fist goes up beside his head, and then the thumb.
func _approve(up: float, thumb: float) -> void:
	off(Vector3(dials[OFF_X], dials[OFF_Y], dials[OFF_Z]).lerp(Vector3(0.20, 0.02, 0.06), up), Vector3(-0.15, -0.2, -1.0).lerp(Vector3(0.3, -1, -0.6), up))
	dials[OPEN] = 1.0 - smoothstep(0.0, 0.2, up)
	_thumb = thumb
	_flare = smoothstep(0.8, 1.0, thumb)


# Switched off. He sinks into himself and stays like that. Now and then the light in his eye tries again.
func sulk() -> void:
	var t := fmod(clock, 6.0)
	var off_by := smoothstep(0.0, 0.7, since)
	_stand(0.060 * off_by)
	torso(0.42 * off_by, 0.10)
	head(0.30 * off_by, lerpf(1.35, 1.15, off_by))
	_dangle()
	dials[GUN_X] += 0.02 * off_by
	dials[GUN_Z] += 0.17 * off_by
	_droop = 0.62 * off_by
	_dark = (1.0 if fmod(t, 3.0) > 0.12 or t < 3.0 else 0.4) * off_by


# He doesn't ask for it, he's waiting for it: a hand with its palm up, and an eye that burns. Nothing else on him has moved.
func summon(t: float, by: float, to: Vector2, strain: float, free: float, footing: Footing) -> void:
	super(t, by, to, strain, free, footing)
	_flare = by
	mouth = FLAT
	brows = Vector2.ZERO
	scowl = 0.0


func hold_out(_way: Vector2, _strain: float, _jolt: float) -> void:
	_stand(0.02, 0.04)
	if armed < 0.5:
		_ease(GUN_X, Vector3(-0.050, -0.474, 0.060), Vector3(-0.8, 0.0, 0.6), 1.0)
		palm = 0.0


# Out of light. Why, he doesn't know. He says so with both arms, over and over, and nothing in his face moves.
func _tinker(t: float, footing: Footing) -> void:
	var up := _knock(t, 0.36)
	if footing == Footing.STANDING:
		hips(0.0, _by_leg(0.655), 0.0, 0.65)
		near_foot(-0.13, 0, 0.10)
		far_foot(0.13, 0, -0.10)
		torso(0.0)
	else:
		dials[BEND] = -dials[LEAN]
		dials[TWIST] = 0.65 - dials[YAW]
	head(0.05, 0.50, 0.40 if fposmod(t / 0.72, 1.0) < 0.5 else -0.40)
	gun(Vector3(-0.34, -0.12, 0.06).lerp(Vector3(-0.38, 0.05, 0.06), up), Vector3(-0.1, -1, 0.2))
	off(Vector3(0.34, -0.12, -0.06).lerp(Vector3(0.38, 0.05, -0.06), up), Vector3(0.1, -1, -0.2))
	dials[OPEN] = 1.0
	_point(Vector3(-0.4, -1, 0))
	mouth = FLAT
	brows = Vector2.ZERO
	scowl = 0.0


# He doesn't. The shield flies to pieces round him, and he stands there.
func _cringe() -> void:
	hips(0.0, _by_leg(0.655), -0.06, 0.45)
	near_foot(-0.13, 0, 0.10)
	far_foot(0.13, 0, -0.10)
	torso(-0.04)
	head(0.0, 0.45)
	_keep_at(Vector3(0.20, -0.14, 0.20))
	_gesture(Vector3(-0.06, -0.46, -0.08), Vector3(0.8, 0, -0.6))
	mouth = FLAT


# There's dust on his jacket now. He looks down and brushes it off.
func _marvel(t: float, footing: Footing) -> void:
	var at := fposmod(t / 0.30, 1.0)
	var sweep := smoothstep(0.20, 0.45, at) * (1.0 - smoothstep(0.78, 1.0, at))
	if footing == Footing.STANDING:
		hips(0.0, _by_leg(0.655), 0.0, 0.45)
		near_foot(-0.13, 0, 0.10)
		far_foot(0.13, 0, -0.10)
		torso(0.0, 0.10)
	else:
		dials[BEND] = 0.0
	var up := smoothstep(0.60, 0.70, t)
	head(lerpf(0.36, 0.0, up), lerpf(0.80, 0.45, up))
	_gesture(_off_chest(Vector3(0.15, 0.17, 0.20).lerp(Vector3(0.48, 0.30, 0.02), sweep), -1.0).lerp(Vector3(0, -0.46, -0.06), up), Vector3(0.7, -0.5, -0.4), 1.0)
	mouth = FLAT


# That doesn't add up. He turns to whoever is watching, tilts his head, and scratches it with steel fingers.
func _fume(t: float, footing: Footing) -> void:
	var scrapes := 0.05 * sin(t * TAU / 0.24)
	if footing == Footing.STANDING:
		hips(0.0, _by_leg(0.640), 0.0, 1.10)
		near_foot(-0.20, 0, 0.08)
		far_foot(0.20, 0, -0.08)
		torso(0.0, 0.0, 0.16)
	else:
		dials[BEND] = 0.0
	head(0.02, 1.00, -0.35)
	_keep_at(Vector3(0.10, -0.16, 0.24))
	_gesture(_off_neck(Vector3(0.21 + scrapes, 0.19, 0.02), -1.0), Vector3(1, 0.5, -0.2), 1.0)
	mouth = FLAT


# The steel hand catches it, and its arm gives as far as the shoulder. He doesn't. Then it hands the sword over to the other one, in
# front of his chest.
func seize(t: float, to: Vector2, footing: Footing) -> void:
	var hand := Vector3(dials[GUN_X], dials[GUN_X + 1], dials[GUN_X + 2])
	if footing == Footing.STANDING:
		hand = Vector3(-0.050, -0.474, 0.060)
	super(t, to, footing)
	if not _pair:
		var way := to.normalized()
		var by := 1.0 - smoothstep(PASSES, 0.30, t)
		var driven := 1.0 - exp(-40.0 * t)
		var over := smoothstep(0.08, PASSES, t)
		dials[TWIST] = lerpf(dials[TWIST], clampf(lerpf(1.5 + swerve, 1.2, driven) - dials[YAW], -1.3, 1.3), by)
		var chest := dials[YAW] + dials[TWIST]
		var ahead := Vector3(cos(chest), 0, sin(chest))
		var aside := Vector3(-ahead.z, 0, ahead.x) * shoulder.z
		var middle := ahead * 0.24 + Vector3(0, -0.20, 0)
		var out := onward(Vector3(way.x, way.y, -0.22)).normalized() * (arm + fore)
		var home := (onward(Vector3(way.x, way.y, 0)) + ahead) * 0.10
		_ease(OFF_X, inside(out.lerp(home, driven).lerp(middle + aside, over)), inside(Vector3(-0.4 * way.x, -1.0, 0.3)), by)
		_ease(GUN_X, hand.lerp(inside(middle - aside), smoothstep(0.02, PASSES, t)), inside(Vector3(-0.8, -0.5, 0.3)), by)
		lent = t < PASSES
		if lent:
			dials[OPEN] = 0.0
	_flare = exp(-6.0 * t)
	mouth = FLAT
	brows = Vector2.ZERO


func stagger(way: Vector2, _back: float) -> void:
	hold_out(way, 0.0, 0.0)


# It takes the sword out of his hand and the arm goes up with it. The rest of him hasn't noticed: he doesn't budge and doesn't
# make a face. Then the steel arm goes out for it like a crane, with its claw open.
func robbed(t: float, push: float, to: Vector2) -> void:
	var was := dials.duplicate()
	super(t, push, to)
	for i: int in [HIP_X, HIP_Y, LEAN, YAW, ROLL, TOES, SPLAY]:
		dials[i] = was[i]
	for i: int in 4:
		dials[NEAR_X + i] = was[NEAR_X + i]
		dials[FAR_X + i] = was[FAR_X + i]
	dials[LEAN] += (-0.14 if push < 0.1 else 0.14) * (1.0 - smoothstep(0.10, 0.24, t))
	var way := to.normalized()
	if armed < 0.5 and way.x > -0.2:
		var after := _during(t, 0.10, 0.24, 0.44, 0.60)
		_ease(GUN_X, Vector3(-0.060, -0.455, 0.010), Vector3(-0.3, 0.0, -1.0), after)
		_ease(OFF_X, inside(Vector3(way.x, way.y, 0.15)).normalized() * (arm + fore) * 0.97, inside(Vector3(0.1, -1.0, -0.5)), after)
		dials[TWIST] = lerpf(dials[TWIST], was[TWIST] + 0.30 * way.x, after)
		dials[OPEN] = maxf(dials[OPEN], after)
	else:
		# That sleeve is as big as his head. If he reached up with it, there'd be nothing else to see of him.
		var lost := OFF_Y if armed > 0.5 else GUN_Y
		dials[lost] = lerpf(dials[lost], minf(dials[lost], -0.05), smoothstep(0.10, 0.24, t))
	mouth = FLAT
	brows = Vector2.ZERO
	scowl = 0.0
