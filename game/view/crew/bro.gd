extends "res://game/view/crew/physique.gd"

# What all the bros share: a tall, athletic human body, a face that can act, hands that open and close, and the sword in
# one of them. One bro is a short file on top of this, in bros/: his measurements, what he looks like, and whatever he
# does his own way. His colours are his own. Only the sword and its light belong to the player.

# Bones on top of the ones everybody has: two brows, two eyelids, the mouths he can make, two open hands and the one he calls
# his sword with. The ones behind that, and those between TRAIL and MITT, are for whatever each of them has that swings. FREE is
# the hilt in the other hand.
const Hilts := preload("res://game/view/crew/hilts.gd")
const Sword := preload("res://game/sword.gd")
const BROW := 45
const LID := 47
const MOUTH := 50
const SPREAD := 53
const FREE := 55
const FANNED := 56
const ALL := 64
enum { FLAT, GRIN, YELL }
# Cut in two, his upper half comes down on the cut and stays upright, or it stops in the air, or it comes down on its belly.
enum Finale { STANDS, HANGS, CRAWLS }

const TEETH := [Color("fffdf2"), Color("e8e2ea"), Color("a9a3cc")]
const MAW := [Color("7a1030"), Color("4c0a2c"), Color("260620")]
const TONGUE := [Color("ff6a78"), Color("d83a58"), Color("8a1c50")]
const PUPIL := [Color("1a1226"), Color("120c1e"), Color("0a0716")]

# How far a wrist bends. A blade that wants to go further tips inside the fist.
const WRIST := 0.85
# Shoulders this far from the middle need some help to get both hands on one hilt.
const BROAD := 0.2
# When the blade of a slash has come all the way round, as a share of the time that one takes.
const SWEEP := 0.64
# How far round it already is in the first picture after the button, and how far when it begins to kill.
const STARTS := 0.30
const ACROSS := 0.56
# How high the hips of somebody with ordinary legs are.
const USUAL := 0.662
# How far somebody throws himself at whoever he has hit when his arm alone doesn't get there, and how long he takes to get back,
# once they've been seen falling apart.
const LUNGES := 0.6
const RETURNS := 0.05
# How far a sword has to be drawn back until it lies flat behind him, as a share of all he has. And how far a blade gets from his fist.
const TIPPED := 0.6
const BEAM := 1.3
# How much bigger than usual the open hand gets that he holds out for his sword.
const BEGS := 0.60
# How far the rock is from the middle of somebody on a wall, in his own units: he's drawn a third bigger than the box the rules
# know. And how fast everybody slides down it.
const ROCK := 0.145
const SINKS := 2.6
# Nothing, for a part that isn't there right now.
const GONE := Transform3D(Basis(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001)), Vector3(0, 0.6, 0))

# How he stands: how high his hips are, how far he leans and how far apart his feet are. And how far he leans when he
# runs, and how low he gets for it.
var stands := USUAL
var leans := 0.02
var strides := 0.17
var rushes := 0.34
var crouches := 0.61
# How far he goes down into a slash when he stands. The longer the legs, the farther, or he'd cut over everybody.
var stoops := 0.075
# How far below his shoulder he holds a blade that he's about to throw downwards. Any higher and it would lie across his face.
var clears := 0.10
# How far he leans out for a slash or a throw while a hand holds him on the rock behind him, next to how far he would in the air. And
# where he draws his fist back to for a toss there, from that shoulder and in arm's lengths.
var yields := 1.0
var draws := Vector2(-0.45, -0.20)
# Where the fist with his sword is while he waits, from the middle of his chest: when he stands, when he runs, in the air and on a
# wall. Then which way that elbow goes, how much of the way his head goes along when he looks up or down, and how far his chest is
# turned to us then. Any less, and a broad one's shoulder is in front of his face.
var waits: Array[Vector3] = [Vector3(-0.08, -0.14, 0.16), Vector3(0.04, -0.14, 0.16), Vector3(0.0, -0.10, 0.16), Vector3(-0.30, -0.14, 0.17)]
var tucks := Vector3(-1, -0.2, 0.3)
var nods := 0.45
var fronts := 1.0
# How far he stretches the arm in a slash, less than all the way for somebody who's too close.
var tight := 1.0
# Half profiles of his head, chin at 0: a height and seven corners on the side of the camera, from the middle of the face
# to the middle of the back.
var skull_cuts := []
# How big his head is with everything on it, next to how it was drawn.
var head_size := 1.0
# Where the brows and the eyes are, on the camera's side.
var brow_at := Vector3(0.079, 0.110, 0.027)
var eye_at := Vector3(0.068, 0.092, 0.027)

# What the face does. An act sets these, and they go back to calm by themselves: the mouth, how far each brow is up, how
# angry they are and how far the lids are down.
var mouth := FLAT
var brows := Vector2.ZERO
var scowl := 0.0
var drowsy := 0.0
# How far he lies on his back, for whatever he wears.
var laid := 0.0
# How far his sole reaches forward and back from the ankle, and how far down his shin the part of it that goes with the boot
# begins.
var sole := Vector3(0.12, 0.055, 0.12)
# How far the open palm is turned from straight ahead to the camera.
var shown := 0.0
# How open his sword hand is. Only one that has lost its sword can be.
var palm := 0.0
# How far an open hand has grown that he holds out for his sword.
var begs := 0.0
# Which way his chest looks meanwhile, if it's the near arm: away from us, so that the shoulder is ahead of his chin and not
# in front of his face.
var averts := -0.85
# Whether it's always the far arm that does it, and whether that hand still has the sword it has caught for the near one.
var magnet := false
var lent := false
# What his halves do then, see encore(). How many seconds the upper one is at it and the other one stays on its feet, and whether
# that walks off meanwhile. And how far from straight up his arms go when he's cut, the one with the sword first.
var finale := Finale.STANDS
var lasts := Vector2(0.8, 0.5)
var marches := false
var startled := Vector2(0.65, 0.65)
# Seconds since his upper half got to where it does that, and less than 0 before. How fast it takes him along, in units, and how far
# up his front is if he lies on his belly.
var cue := -1.0
var tread := 0.0
var rears := 0.0
# How he drags himself to his partner by the arms: how far one pull takes him, in pixels, and from when to when in it he really gets
# anywhere. Then what he's told about it, see crawl.gd: how far he is in two pulls, from 0 to 2, how much he's at it, for how long he
# has been lying still, how much he's falling, and on which side of him we are.
var hauls := Vector3(24.0, 0.30, 0.95)
var stroke := 0.0
var hauling := 0.0
var rests := 0.0
var flails := 0.0
var seen := 1.0
# How far he had drawn back for the throw he's in: that's how hard he goes after it.
var drew := 0.0
# How surely he has his sword.
var _has := 1.0
# How far he had thrown himself at somebody the last time his bones moved.
var _went := Vector3.ZERO
# Whether that has only just happened. On the next picture they fall apart, and he's still there.
var _leapt := false
# What kind it is: one with a beam at both ends, one that's too big for one hand, or one for each hand.
var _double := false
var _giant := false
var _pair := false
# Where its light ends: how far along the blade, and how far to the side when it's a bent one.
var _end := Vector3(0.72, 0, 0)
# How surely the free hand is on the same hilt, whether it should be, and how far below the other one.
var _grips := 0.0
# How many times as long as the other one his free arm is.
var longer := 1.0
var _wants := 0.0
var _below := 0.0


func _init() -> void:
	thigh = 0.33
	shin = 0.33
	ankle = 0.055
	hip = 0.062
	toe = 0.12
	heel = 0.055
	loin = 0.07
	trunk = 0.10
	neck = Vector3(0, 0.185, 0)
	shoulder = Vector3(0, 0.135, 0.132)
	arm = 0.21
	fore = 0.185
	trigger = 1.0
	puncher = OFF_HAND
	grasp = Vector3(0.004, 0.052, 0)
	gait = 2.3
	breeze = Vector2(2.6, 1.0)
	crown = [HEAD, HAT, FACE, BROW, BROW + 1, LID, LID + 1, MOUTH, MOUTH + 1, MOUTH + 2]
	super()
	bones.resize(ALL)
	bones.fill(Transform3D.IDENTITY)


func mould(serial: int) -> Facet:
	var kit := super(serial)
	if head_size != 1.0:
		for bone: int in crown:
			kit.scales[bone] = head_size
	return kit


# Everything on the head goes with the head, and what a hand holds goes with the hand.
func pieces() -> PackedInt32Array:
	var owners := PackedInt32Array(PIECES)
	owners.resize(ALL)
	for bone: int in range(TRAIL, ALL):
		owners[bone] = PELVIS
	owners[MITT] = owners[puncher]
	owners[GUN] = HELD
	for bone: int in [BROW, BROW + 1, LID, LID + 1, MOUTH, MOUTH + 1, MOUTH + 2]:
		owners[bone] = SKULL
	owners[SPREAD] = owners[HAND]
	owners[SPREAD + 1] = owners[OFF_HAND]
	owners[FREE] = owners[OFF_HAND]
	owners[FANNED] = owners[OFF_HAND if magnet else HAND]
	var next := LOOSE
	for trail: Trail in trails:
		for i: int in trail.spots.size() - 1:
			owners[trail.first + i] = next if trail.loose else owners[trail.root]
		next += 1 if trail.loose else 0
	return owners


# --- What they're made of ------------------------------------------------------------------------


# Whoever jumps on a head does it in what he always wears, only three times as big. It gets equally long and high on everybody.
func _boot(kit: Facet, bone: int, _gap: Array) -> void:
	var limb := THIGH + 4 * (bone - BOOT)
	var by := (HEEL + CAP) / (sole.x + sole.y)
	var tall := (SHAFT + 0.05) / (ankle + shin - sole.z)
	var foot := Transform3D(Basis.from_scale(Vector3(by, tall, by)), Vector3(sole.y * by - HEEL, ankle * tall, 0))
	kit.moves = {limb + 3: [bone, foot], limb + 2: [bone, foot * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, shin, 0))]}
	kit.grain = 0.05
	_footwear(kit, limb)
	kit.moves = {}


# What he wears on that leg from the calf down.
func _footwear(_kit: Facet, _limb: int) -> void:
	pass


# The other half of an outline is the mirror image of the one on the camera's side, which goes from front to back.
static func _mirrored(half: Array) -> PackedVector2Array:
	var all := PackedVector2Array(half)
	for i: int in range(half.size() - 2, 0, -1):
		all.append(Vector2(half[i].x, -half[i].y))
	return all


# A swatch for each side of such an outline, from the half on the camera's side.
static func _twice(half: Array) -> Array:
	var all := half.duplicate()
	for i: int in range(half.size() - 1, -1, -1):
		all.append(half[i])
	return all


# Cuts through a trunk: a bone, a height on it and how far it reaches forward, back and sideways. A groove runs down the
# middle in front and behind.
func _cuts(kit: Facet, list: Array, groove := 0.90) -> Array:
	var rings := []
	for cut: Array in list:
		var f: float = cut[2]
		var b: float = cut[3]
		var s: float = cut[4]
		kit.on(cut[0])
		rings.append(kit.outline(cut[1], _mirrored([
			Vector2(f * groove, 0), Vector2(f, s * 0.40), Vector2(f * 0.74, s * 0.84), Vector2(0, s),
			Vector2(-b * 0.70, s * 0.86), Vector2(-b, s * 0.42), Vector2(-b * 0.88, 0)])))
	return rings


# A bare chest and belly over the hips, "burly" as wide. The pecs end in an edge that throws a shadow.
func _torso(kit: Facet, skin: Array, burly := 1.0) -> void:
	kit.paint(skin)
	var b := burly
	kit.skin(_cuts(kit, [
		[HIPS, -0.060, 0.064, 0.074, 0.084], [HIPS, 0.010, 0.068, 0.078, 0.102],
		[WAIST, 0.000, 0.064, 0.062, 0.088], [WAIST, 0.055, 0.074, 0.068, 0.100],
		[CHEST, 0.020, 0.084, 0.078, 0.122 * b], [CHEST, 0.036, 0.104, 0.080, 0.130 * b],
		[CHEST, 0.085, 0.098, 0.084, 0.140 * b], [CHEST, 0.128, 0.062, 0.076, 0.112 * b],
		[CHEST, 0.158, 0.040, 0.056, 0.056],
	]))
	_neck(kit, skin)


func _neck(kit: Facet, skin: Array, wide := 0.043) -> void:
	kit.paint(skin)
	kit.skin(rows(kit, CHEST, [Vector4(0.125, wide, wide * 1.15, wide * 1.1), Vector4(0.165, wide * 0.94, wide, wide)], 8, PI / 8)
		+ rows(kit, HEAD, [Vector4(0.022, wide * 0.92, wide * 0.98, wide * 0.95)], 8, PI / 8), false, false)


# An arm with muscles, from the shoulder to the wrist, and a fist. "burly" makes the muscles bigger, not the bones.
func _bare_arm(kit: Facet, bone: int, skin: Array, burly := 1.0, hand := 1.25) -> void:
	kit.paint(skin)
	var b := burly
	kit.skin(rows(kit, bone, [
		Vector4(-0.046 * b, 0.026 * b, 0.024 * b, 0.030 * b), Vector4(-0.016, 0.047 * b, 0.044 * b, 0.049 * b),
		Vector4(0.045, 0.047 * b, 0.045 * b, 0.046 * b), Vector4(0.105, 0.042 * b, 0.048 * b, 0.040 * b),
		Vector4(arm - 0.03, 0.033 * b, 0.033 * b, 0.032 * b),
	], 7, 0.2) + rows(kit, bone + 1, [Vector4(0, 0.034 * b, 0.030 * b, 0.032 * b)], 7, 0.2) + rows(kit, bone + 2, [
		Vector4(0.040, 0.043 * b, 0.036 * b, 0.041 * b), Vector4(0.095, 0.036 * b, 0.033 * b, 0.035 * b),
		Vector4(fore - 0.012, 0.024, 0.023, 0.024),
	], 7, 0.2))
	_grasp(kit, bone + 3, skin, hand)


# A leg with muscles, from the hip to the ankle.
func _bare_leg(kit: Facet, bone: int, skin: Array, burly := 1.0) -> void:
	kit.paint(skin)
	var b := burly
	kit.skin(rows(kit, bone, [
		Vector4(-0.035, 0.050 * b, 0.052 * b, 0.050 * b), Vector4(0.050, 0.066 * b, 0.064 * b, 0.060 * b),
		Vector4(0.150, 0.062 * b, 0.056 * b, 0.054 * b), Vector4(0.265, 0.045 * b, 0.040 * b, 0.041 * b),
	], 7, 0.2) + rows(kit, bone + 1, [Vector4(0, 0.047 * b, 0.038 * b, 0.041 * b)], 7, 0.2) + rows(kit, bone + 2, [
		Vector4(0.045, 0.040 * b, 0.050 * b, 0.041 * b), Vector4(0.115, 0.036 * b, 0.056 * b, 0.042 * b),
		Vector4(0.220, 0.027, 0.034, 0.028), Vector4(shin - 0.008, 0.024, 0.027, 0.024),
	], 7, 0.2))


# A fist: four fingers one above the other, the first one and the thumb towards +X.
func _grasp(kit: Facet, bone: int, skin: Array, size := 1.0, light := 0.0) -> void:
	kit.paint(skin, light)
	var big := Vector3.ONE * size
	kit.on(bone, Vector3(-0.002, 0.012, 0) * size, Vector3.ZERO, big)
	kit.box(Vector3(0.050, 0.040, 0.040), Vector2(1.15, 1.1))
	for i: int in 4:
		var long: float = [0.050, 0.056, 0.055, 0.047][i]
		kit.on(bone, Vector3(-0.026 + 0.0175 * i, 0.026 + long * 0.5, 0) * size, Vector3.ZERO, big)
		kit.box(Vector3(0.0165, long, 0.056), Vector2(0.95, 0.80))
	kit.on(bone, Vector3(0.030, 0.046, 0.020) * size, Vector3(0.35, 0, -0.35), big)
	kit.box(Vector3(0.018, 0.050, 0.022), Vector2(0.8, 0.8))


# An open hand with the palm towards +X, and with +Y where the fingers point. The thumb is on the side towards "side".
# People are meant to see it, so it stays bright on the far side too.
func _open_hand(kit: Facet, bone: int, skin: Array, side: float, size := 1.0) -> void:
	kit.paint(skin, 0.6)
	kit.gloom = 0.0
	var big := Vector3.ONE * size
	kit.on(bone, Vector3(0, 0.036, 0) * size, Vector3.ZERO, big)
	kit.box(Vector3(0.028, 0.072, 0.066), Vector2(0.9, 1.22))
	for i: int in 4:
		var at := (float(i) - 1.5) * side
		var long: float = [0.046, 0.060, 0.064, 0.055][i]
		kit.on(bone, Vector3(0, 0.068 + long * 0.5, at * (0.0215 + long * 0.045)) * size, Vector3(at * 0.09, 0, 0), big)
		kit.box(Vector3(0.018, long, 0.0165), Vector2(0.8, 0.74))
	kit.on(bone, Vector3(0.006, 0.050, side * 0.056) * size, Vector3(side * 0.75, 0, 0), big)
	kit.box(Vector3(0.021, 0.064, 0.022), Vector2(0.8, 0.72))
	kit.gloom = 1.0


# The hand he calls with: every finger as far from the next as it goes, because at play size an ordinary open hand closes up into
# a fist. The rest is as in _open_hand.
func _fanned_hand(kit: Facet, skin: Array, side: float, size: float, thick := 1.0, long := 1.0) -> void:
	var big := Vector3.ONE * size
	kit.paint(skin, 0.6)
	kit.gloom = 0.0
	kit.on(FANNED, Vector3(0, 0.034, 0) * size, Vector3.ZERO, big)
	kit.box(Vector3(0.030, 0.072, 0.066), Vector2(0.9, 1.20))
	for i: int in 5:
		var ends := _finger(i, side, long)
		var way := ends[1] - ends[0]
		kit.on(FANNED, (ends[0] + ends[1]) * 0.5 * size, Vector3(atan2(way.z, way.y), 0, 0), big)
		kit.box(Vector3(0.021 * thick, way.length(), (0.0195 if i < 4 else 0.024) * thick), Vector2(0.86, 0.76))
	kit.gloom = 1.0


# Where a finger of that hand begins and ends, from the little one to the thumb.
static func _finger(i: int, side: float, long: float) -> PackedVector3Array:
	var at := (float(i) - 1.5) * side
	var root := Vector3(0, 0.062, at * 0.019)
	var turn := at * 0.36
	if i == 4:
		root = Vector3(0.004, 0.026, side * 0.028)
		turn = side * 1.25
	var length: float = [0.078, 0.094, 0.096, 0.084, 0.074][i]
	return PackedVector3Array([root, root + Vector3(0, cos(turn), sin(turn)) * length * long])


# --- The head ------------------------------------------------------------------------------------


# The skin of the head, a band for every step up. "paints" has six swatches for each band, from the middle of the face to
# the middle of the back.
func _head_skin(kit: Facet, paints: Array) -> void:
	kit.on(HEAD)
	var rings := []
	for cut: Array in skull_cuts:
		rings.append(kit.outline(cut[0], _mirrored(cut[1])))
	for i: int in rings.size() - 1:
		kit.around = _twice(paints[mini(i, paints.size() - 1)])
		kit.paint(paints[mini(i, paints.size() - 1)][5])
		kit.skin([rings[i], rings[i + 1]], i == 0, i == rings.size() - 2)
	kit.around = []


# How far forward the face reaches at some height, this far from its middle.
func _brink(y: float, z: float) -> float:
	var at := 0
	while at < skull_cuts.size() - 2 and skull_cuts[at + 1][0] < y:
		at += 1
	var low: float = skull_cuts[at][0]
	var high: float = skull_cuts[at + 1][0]
	return lerpf(_edge_at(skull_cuts[at][1], absf(z)), _edge_at(skull_cuts[at + 1][1], absf(z)), clampf((y - low) / (high - low), 0.0, 1.0))


static func _edge_at(half: Array, z: float) -> float:
	for i: int in range(1, half.size()):
		if half[i].y >= z:
			var from: Vector2 = half[i - 1]
			var to: Vector2 = half[i]
			return lerpf(from.x, to.x, (z - from.y) / maxf(0.0001, to.y - from.y))
	return 0.0


# The point where a line from the middle of the skull comes out, or this far above it. Hair and headbands lie on that.
func _scalp(way: Vector3, out := 0.0) -> Vector3:
	var middle := Vector3(-0.008, 0.095, 0)
	var ray := way.normalized()
	var far := 0.03
	while far < 0.16 and _within(middle + ray * far):
		far += 0.002
	return middle + ray * (far + out)


func _within(at: Vector3) -> bool:
	if at.y < skull_cuts[0][0] or at.y > skull_cuts[-1][0]:
		return false
	var i := 0
	while i < skull_cuts.size() - 2 and skull_cuts[i + 1][0] < at.y:
		i += 1
	var by: float = (at.y - skull_cuts[i][0]) / (skull_cuts[i + 1][0] - skull_cuts[i][0])
	var ring := PackedVector2Array()
	for k: int in skull_cuts[i][1].size():
		ring.append((skull_cuts[i][1][k] as Vector2).lerp(skull_cuts[i + 1][1][k], by))
	return Geometry2D.is_point_in_polygon(Vector2(at.x, maxf(absf(at.z), 0.0005)), ring)


# Something flat on the face: corners as (z, height), counter-clockwise as seen from the front, where the camera's side
# is on the left. It lies this far off the skin.
func _mark(kit: Facet, bone: int, shape: Array, off := 0.003) -> void:
	var was := kit.bare
	kit.on(bone)
	kit.bare = true
	var spots: Array[Vector3] = []
	for at: Vector2 in shape:
		spots.append(Vector3(_brink(at.y, at.x) + off, at.y, at.x))
	for i: int in range(1, spots.size() - 1):
		kit.tri(spots[0], spots[i], spots[i + 1])
	kit.bare = was


# A nose and two ears.
func _nose(kit: Facet, skin: Array, long := 1.0) -> void:
	kit.on(HEAD)
	kit.paint(skin)
	var y := eye_at.y
	kit.hull([
		Vector3(_brink(y + 0.012, 0) - 0.004, y + 0.012, 0), Vector3(_brink(y - 0.026, 0) + 0.026 * long, y - 0.024, 0.004),
		Vector3(_brink(y - 0.026, 0) + 0.026 * long, y - 0.024, -0.004), Vector3(_brink(y - 0.034, 0.015) - 0.003, y - 0.033, 0.016),
		Vector3(_brink(y - 0.034, 0.015) - 0.003, y - 0.033, -0.016), Vector3(_brink(y, 0.010) - 0.004, y, 0.010),
		Vector3(_brink(y, 0.010) - 0.004, y, -0.010), Vector3(_brink(y - 0.034, 0) + 0.010, y - 0.036, 0),
	])


func _ears(kit: Facet, skin: Array, size := 1.0) -> void:
	kit.paint(skin)
	for side: float in [1.0, -1.0]:
		kit.on(HEAD, Vector3(-0.012, eye_at.y - 0.008, side * (0.060 + 0.005 * size)), Vector3(0, side * 0.40, 0), Vector3.ONE * size)
		kit.box(Vector3(0.030, 0.044, 0.014), Vector2(1.25, 1.0), Vector2(-0.004, side * 0.004))


# Eyes that look a little to the front, with a lid for each.
func _eyes(kit: Facet, skin: Array, iris: Array, wide := 0.015) -> void:
	for side: float in [1.0, -1.0]:
		var z := eye_at.z * side
		var y := eye_at.y
		kit.paint(TEETH)
		_mark(kit, HEAD, [Vector2(z - wide, y - 0.005), Vector2(z - wide * 0.8, y + 0.007), Vector2(z + wide * 0.8, y + 0.007), Vector2(z + wide, y - 0.005), Vector2(z, y - 0.010)])
		kit.paint(iris)
		_mark(kit, HEAD, [Vector2(z - 0.0065, y - 0.007), Vector2(z - 0.0065, y + 0.007), Vector2(z + 0.0065, y + 0.007), Vector2(z + 0.0065, y - 0.007)], 0.0045)
		kit.paint(skin)
		_mark(kit, LID + (0 if side > 0.0 else 1), [Vector2(z - wide * 1.1, y - 0.011), Vector2(z - wide, y + 0.010), Vector2(z + wide, y + 0.010), Vector2(z + wide * 1.1, y - 0.011)], 0.006)


# Thick brows, each round its own middle, so that they can tilt.
func _brows(kit: Facet, hair: Array, size := Vector3(0.012, 0.012, 0.042)) -> void:
	kit.paint(hair)
	for i: int in 2:
		kit.on(BROW + i, Vector3.ZERO, Vector3(0, -0.28 if i == 0 else 0.28, 0))
		kit.box(size, Vector2(0.7, 0.8))


# The mouths he can make. Only one of them shows at a time.
func _mouths(kit: Facet, y: float, wide := 1.0) -> void:
	kit.paint(MAW)
	_mark(kit, MOUTH + FLAT, [Vector2(-0.020 * wide, y - 0.003), Vector2(-0.019 * wide, y + 0.003), Vector2(0.019 * wide, y + 0.002), Vector2(0.020 * wide, y - 0.004)])
	kit.paint(TEETH)
	_mark(kit, MOUTH + GRIN, [Vector2(-0.016 * wide, y - 0.008), Vector2(-0.026 * wide, y + 0.009), Vector2(0.026 * wide, y + 0.009), Vector2(0.016 * wide, y - 0.008)], 0.004)
	kit.paint(MAW)
	_mark(kit, MOUTH + GRIN, [Vector2(-0.018 * wide, y - 0.011), Vector2(-0.030 * wide, y + 0.012), Vector2(0.030 * wide, y + 0.012), Vector2(0.018 * wide, y - 0.011)])
	_mark(kit, MOUTH + YELL, [Vector2(-0.015 * wide, y - 0.022), Vector2(-0.023 * wide, y - 0.004), Vector2(-0.018 * wide, y + 0.013), Vector2(0.018 * wide, y + 0.013), Vector2(0.023 * wide, y - 0.004), Vector2(0.015 * wide, y - 0.022)])
	kit.paint(TEETH)
	_mark(kit, MOUTH + YELL, [Vector2(-0.017 * wide, y + 0.005), Vector2(-0.016 * wide, y + 0.011), Vector2(0.016 * wide, y + 0.011), Vector2(0.017 * wide, y + 0.005)], 0.0045)
	kit.paint(TONGUE)
	_mark(kit, MOUTH + YELL, [Vector2(-0.012 * wide, y - 0.020), Vector2(-0.013 * wide, y - 0.010), Vector2(0.013 * wide, y - 0.010), Vector2(0.012 * wide, y - 0.020)], 0.0045)


# --- What moves by itself ------------------------------------------------------------------------


func fuss(dt: float) -> void:
	tight = move_toward(tight, 1.0, dt / 0.06)
	_went = nearer
	if not _leapt:
		nearer = nearer.move_toward(Vector3.ZERO, LUNGES * dt / RETURNS)
	_leapt = false
	drew = move_toward(drew, 0.0, 1.5 * dt)
	_has = move_toward(_has, armed, dt / 0.12)
	_grips = move_toward(_grips, _wants if armed > 0.5 and not _pair else 0.0, dt / 0.08)
	_wants = 0.0
	_unclench()
	_make_faces()
	_straighten()


# Hands first: sleeves and everything else that hangs on an arm comes after this.
func solve(planted: bool) -> void:
	super(planted)
	_hold_on()


# Nobody makes a face, or shows a palm, for longer than somebody tells them to.
func _straighten() -> void:
	mouth = FLAT
	shown = 0.0
	palm = 0.0
	begs = 0.0
	lent = false
	brows = Vector2.ZERO
	scowl = 0.0
	drowsy = 0.0
	laid = 0.0


# The fists close round what they hold, with the thumbs towards the blade.
func _hold_on() -> void:
	bones[GUN] = GONE
	bones[FREE] = GONE
	if armed < 0.5:
		return
	_clutch(OFF_HAND if lent else HAND, GUN, Vector3(dials[BLADE_X], dials[BLADE_Y], dials[BLADE_Z]))
	if _pair:
		var other := Vector3(dials[TWIN_X], dials[TWIN_Y], dials[TWIN_Z])
		# Whoever doesn't say where the second one points fans it out from the first.
		_clutch(OFF_HAND, FREE, other if other.length() > 0.05 else bones[GUN].basis.x.rotated(Vector3.BACK, -0.5))
	elif _grips > 0.0:
		_help()


func _clutch(hand: int, handle: int, line: Vector3) -> void:
	var limb := bones[hand].basis.orthonormalized()
	line = line.normalized() if line.length() > 0.05 else limb.x
	bones[hand].basis = _closed(limb, line)
	bones[handle] = Transform3D(_closed(limb, line, PI) * Basis.from_scale(Hilts.HEFTY if _giant else Vector3.ONE), bones[hand] * grasp)


# A hand at the end of this arm, turned round it and bent until its thumb points along the line, or as far as it goes.
static func _closed(limb: Basis, line: Vector3, most := WRIST) -> Basis:
	var slant := clampf(line.dot(limb.y), -1.0, 1.0)
	var aside := line - limb.y * slant
	aside = aside.normalized() if aside.length() > 0.05 else limb.x
	return _tipped(aside, limb.y, clampf(asin(slant), -most, most))


# The free hand takes the same hilt: as far below the other one as it should be, or wherever on it the arm can reach. If it
# can't reach any of it, it lets go.
func _help() -> void:
	if shoulder.z > BROAD:
		_bring()
	var way := bones[GUN].basis.x.normalized()
	var from := bones[CHEST] * (shoulder * Vector3(1, 1, -trigger))
	var pole := Vector3(dials[OFF_PX], dials[OFF_PY], dials[OFF_PZ])
	var was := bones[OFF_HAND].origin
	var out := bones[GUN].origin - from
	var most := (arm + fore) * longer * 0.98 + grasp.y * 0.6
	var middle := out.dot(way)
	var room := sqrt(maxf(0.0, middle * middle - out.length_squared() + most * most))
	var down := clampf(clampf(_below, middle - room, middle + room), 0.085, maxf(0.085, _below))
	var at := bones[GUN].origin - way * down
	var by := _grips * (1.0 - smoothstep(0.02, 0.10, at.distance_to(from) - most))
	var held := bones[OFF_HAND].basis.orthonormalized()
	# Where the wrist has to be depends on how the fist is turned, and that on where the wrist is. Going only half of the way
	# to the next guess keeps a big fist from flipping back and forth.
	for i: int in 5:
		_limb(OFF_ARM, from, was.lerp(at - held * grasp, by), pole, arm * longer, fore * longer)
		held = held.slerp(_closed(bones[OFF_HAND].basis.orthonormalized(), way), 1.0 if i == 0 else 0.5)
	_limb(OFF_ARM, from, was.lerp(at - held * grasp, by), pole, arm * longer, fore * longer)
	bones[OFF_HAND].basis = bones[OFF_HAND].basis.orthonormalized().slerp(held, by)


# With shoulders that far apart, one hand can hold a big sword where the other can't follow. Then it brings it closer.
func _bring() -> void:
	var way := bones[GUN].basis.x.normalized()
	for i: int in 3:
		var out := bones[GUN].origin - bones[OFF_ARM].origin
		var short := out - way * clampf(out.dot(way), 0.085, maxf(0.085, _below))
		var lack := short.length() - (arm + fore)
		if lack <= 0.0:
			return
		_limb(ARM, bones[ARM].origin, bones[HAND].origin - short.normalized() * lack, Vector3(dials[GUN_PX], dials[GUN_PY], dials[GUN_PZ]), arm, fore)
		_clutch(HAND, GUN, Vector3(dials[BLADE_X], dials[BLADE_Y], dials[BLADE_Z]))


static func _tipped(ahead: Vector3, up: Vector3, by: float) -> Basis:
	var x := ahead * cos(by) + up * sin(by)
	var y := up * cos(by) - ahead * sin(by)
	return Basis(x, y, x.cross(y))


# An open hand takes the place of a fist, which gets smaller while the open one grows. A hand with a sword in it never opens.
func _unclench() -> void:
	var grown := 1.0 + BEGS * begs
	var far := armed > 0.5 or magnet
	_spread(SPREAD, HAND, 0.0 if armed > 0.5 else palm, 1.0 if far else grown)
	_spread(SPREAD + 1, OFF_HAND, 0.0 if _pair and armed > 0.5 else clampf(dials[OPEN], 0.0, 1.0) * (1.0 - _grips), grown if far else 1.0)
	bones[FANNED] = GONE
	if begs > 0.0 and (magnet or not far):
		_hold_open(SPREAD + (1 if magnet else 0))


func _spread(hand: int, closed: int, open: float, grown := 1.0) -> void:
	var fist := bones[closed]
	if open <= 0.12:
		bones[hand] = GONE
		return
	bones[hand] = Transform3D(fist.basis.orthonormalized() * Basis(Vector3.UP, -shown) * smoothstep(0.1, 0.7, open) * grown, fist.origin)
	bones[closed].basis = fist.basis * maxf(0.001, 1.0 - smoothstep(0.1, 0.5, open))


# The hand he calls with turns its palm to whoever is watching, wherever the arm points, and the pull bends it back a little.
func _hold_open(usual: int) -> void:
	var along := bones[usual].basis.y
	var big := along.length()
	if big < 0.05:
		return
	var y := along / big
	var us := Vector3(0.25, 0, 1)
	var x := (us - y * us.dot(y)).normalized()
	bones[FANNED] = Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.RIGHT, 0.30 * y.x) * big, bones[usual].origin)
	bones[usual] = GONE


func _make_faces() -> void:
	var skull_bone := bones[HEAD]
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		var at := Vector3(brow_at.x, brow_at.y + brows[i], brow_at.z * side)
		bones[BROW + i] = skull_bone * Transform3D(Basis(Vector3.RIGHT, side * scowl), at * head_size)
		var shut := maxf(drowsy, 1.0 if fmod(clock + 0.02 * i, 3.4) < 0.10 else 0.0)
		var eye := Vector3(0, eye_at.y + 0.010, 0) * head_size
		bones[LID + i] = skull_bone * Transform3D(Basis.from_scale(Vector3(1, shut, 1)), eye - eye * shut) if shut > 0.05 else GONE
	for i: int in 3:
		bones[MOUTH + i] = skull_bone if i == mouth else GONE


# --- Arms ----------------------------------------------------------------------------------------


# Both arms: where the hand with the sword is from the shoulder, which way the blade points, where the free hand is and
# how open. Without a sword the same two hands go up in front of the chin as fists, unless "boxing" says otherwise.
func arms(hand: Vector3, blade: Vector3, free: Vector3, open := 0.0, elbow := Vector3(-0.5, -1, 0.4), other := Vector3(-0.5, -1, -0.4), boxing := 1.0) -> void:
	var up := (1.0 - _has) * boxing
	var bob := 0.012 * sin(clock * 9.0)
	gun(hand.lerp(Vector3(0.175, -0.035 + bob, -0.03), up), elbow.lerp(Vector3(0.1, -1, 0.6), up))
	off(free.lerp(Vector3(0.235, -0.060 - bob, 0.03), up), other.lerp(Vector3(0.1, -1, -0.6), up))
	_point(blade)
	dials[OPEN] = open * (1.0 - up)
	shown = 1.1


# Which way a blade goes: the one in his sword hand, or with TWIN_X the one in the other.
func _point(blade: Vector3, by := 1.0, dial := BLADE_X) -> void:
	for i: int in 3:
		dials[dial + i] = lerpf(dials[dial + i], blade[i], by)


# The free hand on its way from where arms() has put it to a point of another bone.
func _fetch(bone: int, at: Vector3, pole: Vector3, by: float) -> void:
	if by <= 0.0:
		return
	var from := Vector3(dials[OFF_X], dials[OFF_Y], dials[OFF_Z])
	var bend := Vector3(dials[OFF_PX], dials[OFF_PY], dials[OFF_PZ])
	grab(bone, at)
	off(from, bend.lerp(pole, by))
	dials[HOLD] = by


# A direction that follows the aim up and down, but not all the way. Whoever runs towards the eye or away from it holds his
# blade up, because pointed at us there would be nothing left of it to see. Once he points somewhere, that's left to point_out().
func along(calm: Vector3, follow := 0.5) -> Vector3:
	var way := calm.rotated(Vector3.BACK, aim.angle() * follow * (1.0 - minf(1.0, points.length())))
	return way.lerp(Vector3(0, way.length(), 0.4 * signf(calm.z)), 0.65 * absf(sin(bearing)))


# How high his hips are when somebody with ordinary legs has them at "height". Otherwise long legs would fold like a
# grasshopper's.
func _by_leg(height: float) -> float:
	return height * stands / USUAL


# From a shoulder to a place in front of his chest: ahead of it, up and across, however he's turned right now.
func _from_chest(at: Vector3, side := 1.0) -> Vector3:
	return _bend(1.0) * (at - shoulder * Vector3(1, 1, side))


# Bent this far forward while he's turned this far to the front, as a lean, a yaw and a roll. A plain bend only knows the plane
# of the picture, so somebody who faces the front would tip over sideways.
static func bowed(yaw: float, by: float) -> Vector3:
	return Vector3(atan2(sin(by), cos(yaw) * cos(by)), asin(sin(yaw) * cos(by)), atan2(sin(yaw) * sin(by), cos(yaw)))


# Legs apart, for whoever has more in his hands than one ordinary sword.
func _straddle(by: float) -> void:
	dials[HIP_Y] -= 0.035 * by
	dials[NEAR_X] -= 0.09 * by
	dials[FAR_X] += 0.11 * by


# How far apart two fists are on one hilt.
func _width() -> float:
	return (Hilts.LOWER if _double else 0.10) * (Hilts.HEFTY.x if _giant else 1.0)


# Both hands on it, its middle in front of his chest.
func _both_on(at: Vector3, blade: Vector3, by: float) -> void:
	blade = blade.normalized()
	var half := blade * _width() * 0.5
	_ease(GUN_X, _from_chest(at) + half, Vector3(-0.8, -0.5, 0.5), by)
	_ease(OFF_X, _from_chest(at, -1.0) - half, Vector3(0.6, -0.8, 0.2), by)
	_point(blade, by)
	_wants = 1.0
	_below = _width()


func wield(double_ended: bool, huge: bool, both: bool, light: Vector3) -> void:
	_end = light
	_double = double_ended
	_giant = huge
	_pair = both


func bear(footing: Footing) -> void:
	if armed < 0.5 or not (_double or _giant or _pair) or footing not in [Footing.STANDING, Footing.RUNNING, Footing.ALOFT]:
		return
	dials[HOLD] = 0.0
	dials[OPEN] *= 1.0 - _has
	if _pair:
		_brandish(footing, _has)
	elif _double:
		_staff(footing, _has)
	else:
		_lug(footing, _has)


# A beam at both ends, across the body: from high behind him to low in front of him, one fist at the chest, one below it.
func _staff(footing: Footing, by: float) -> void:
	match footing:
		Footing.RUNNING:
			_both_on(Vector3(0.16, -0.10, 0), along(Vector3(-0.90, 0.42, 0.06), 0.2), by)
		Footing.ALOFT:
			_both_on(Vector3(0.15, 0.10, 0), along(Vector3(-0.86, 0.50, 0.06), 0.35), by)
		_:
			_straddle(by)
			# Past his face and not in front of it.
			_both_on(Vector3(0.15, -0.05, 0.10), along(Vector3(-0.70, 0.71 + 0.05 * sin(clock * 2.2), -0.12), 0.35), by)


# Far too big for him. Standing he leans back to keep it up, and it trembles. Running he drags it along behind him, and in
# the air it lies over his shoulder: seen from the side he holds it up beside his ear, from the front in both fists on his chest.
func _lug(footing: Footing, by: float) -> void:
	match footing:
		Footing.RUNNING:
			_both_on(Vector3(0.10, -0.16, 0.10), along(Vector3(-0.95, 0.28, 0.08), 0.0), by)
		Footing.ALOFT:
			var front := smoothstep(0.65, 0.85, dials[YAW] + dials[TWIST])
			var blade := Vector3(-0.78, 0.60, 0.05).lerp(Vector3(-0.60, 0.78, 0.07), front)
			_both_on(Vector3(0.05, 0.14, 0.10).lerp(Vector3(0.16, -0.04, 0.10), front), along(blade, 0.35), by)
		_:
			dials[LEAN] -= 0.10 * by
			_straddle(by)
			_both_on(Vector3(0.19, -0.12, 0.03), along(Vector3(0.42 + 0.012 * sin(clock * 34.0) + 0.05 * sin(clock * 1.7), 0.91, 0), 0.35), by)


# One in each hand: arms wide, one blade up behind him and one up ahead. In a run both of them trail behind.
func _brandish(footing: Footing, by: float) -> void:
	var near := [Vector3(-0.30, 0.03, 0.08), Vector3(-0.42, 0.90, 0.10)]
	var far := [Vector3(0.30, 0.02, -0.04), Vector3(0.42, 0.90, -0.08)]
	var sway := 0.03 * sin(clock * 2.4)
	match footing:
		Footing.RUNNING:
			near = [Vector3(-0.29, -0.17, 0.10), Vector3(-0.95, 0.26, 0.14)]
			far = [Vector3(-0.30, -0.08, -0.12), Vector3(-0.84, 0.52, -0.14)]
		Footing.ALOFT:
			near = [Vector3(-0.28, 0.14, 0.08), Vector3(-0.66, 0.75, 0.10)]
			far = [Vector3(0.28, 0.15, -0.05), Vector3(0.66, 0.75, -0.08)]
		_:
			_straddle(by)
			dials[LEAN] -= 0.06 * by
			dials[NOD] -= 0.08 * by
			near = [near[0] + Vector3(0, sway, 0), near[1] + Vector3(-sway, 0, 0)]
			far = [far[0] + Vector3(0, sway, 0), far[1] + Vector3(sway, 0, 0)]
	_ease(GUN_X, near[0], Vector3(-0.3, -1, 0.4), by)
	_ease(OFF_X, far[0], Vector3(0.2, -1, -0.4), by)
	_point(along(near[1], 0.25), by)
	_point(along(far[1], 0.25), by, TWIN_X)


# How high above his feet something on his chest is.
func _above(at: Vector3) -> float:
	return dials[HIP_Y] + _bend(0.0).y.y * loin + _bend(0.5).y.y * trunk + (_bend(1.0) * at).y


# Between two slashes his sword already lies along the line of the next one, because nothing else on the screen says where that one
# goes. His fist stays close to him and his arm is bent: with a straight one everybody would take it for the slash.
func point_out(free: float, footing: Footing, lying: float) -> void:
	if free < 0.01 or points == Vector2.ZERO or footing in [Footing.BUSY, Footing.FLYING]:
		return
	var way := points.normalized()
	var walled := footing == Footing.WALLED
	if walled and way.x * grip > 0.0:
		# That way there's only rock.
		way.x = -way.x
	peer(way, free * (1.0 - lying), footing)
	# From above, his sword shoulder comes forward for whatever is below him, or his own leg would hide the light.
	dials[TWIST] *= 1.0 - free * lying * maxf(0.0, -way.y)
	if armed < 0.5:
		dials[GUN_Y] += 0.16 * way.y * free
		dials[OFF_Y] += 0.16 * way.y * free
		return
	var by := free * _has
	var grounded := footing in [Footing.STANDING, Footing.RUNNING] and lying < 0.5
	if (_double or _giant) and not _pair and not walled:
		_lay(way, grounded, lying, by)
		return
	var at := _waits_at(way, footing)
	var bent := tucks
	if walled:
		at.x = -absf(at.x) * signf(grip)
	if walled and grip > 0.0:
		# Out over the canyon, beside him, and that elbow hangs.
		at = waits[3]
		at.y = lerpf(at.y, -0.02 if way.y > 0.0 else -0.14, absf(way.y))
		bent = Vector3(-0.1, -1, 0.1)
	_hold_along(GUN_X, BLADE_X, at, way, 1.0, grounded, lying, by, bent)
	if _pair and not walled:
		# Side by side. On its way from below to above, the other one passes behind this one.
		var turn := lerpf(1.0, -1.0, smoothstep(0.05, 0.35, way.y)) * 0.20
		at += Vector3(0.20 * absf(way.x) - way.y * turn, way.x * turn, -0.05)
		_hold_along(OFF_X, TWIN_X, at, way, -1.0, grounded, lying, by, tucks)


# His head looks there. For whatever is above or below him his chest comes round as well, as far as it can without hiding his face,
# and he forgets his jokes. Whoever hangs on a wall only has his head for it.
func peer(way: Vector2, by: float, footing: Footing) -> void:
	var steep := absf(way.y)
	var looks := by * smoothstep(0.1, 0.6, steep)
	if footing == Footing.WALLED and grip > 0.0:
		# He looks over his shoulder, and that way round a nod goes the other way.
		dials[NOD] = lerpf(dials[NOD], nods * asin(way.y), looks)
		return
	dials[NOD] = lerpf(dials[NOD], -nods * asin(way.y), looks)
	dials[GAZE] = lerpf(dials[GAZE], clampf(dials[GAZE], 0.6, 0.85), looks)
	dials[COCK] *= 1.0 - looks
	if footing == Footing.WALLED:
		return
	# Both hands only get to one hilt from there anyway.
	var turns := (fronts - dials[YAW] - dials[TWIST]) * by * (maxf(steep, 0.8) if (_double or _giant) and not _pair else steep)
	dials[YAW] += 0.4 * turns
	dials[TWIST] += 0.6 * turns
	dials[LEAN] += (0.04 if way.y < 0.0 else -0.12) * steep * by
	sober(looks, footing)


# Where the fist with the sword waits in the picture, from the middle of his chest: in a place of its own for whatever is on a level
# with him, and ahead of him for the rest, so that the light never crosses his face. A broad one's arm wouldn't be bent any more if
# it was as far ahead as a slender one's.
func _waits_at(way: Vector2, footing: Footing) -> Vector3:
	var level := waits[0 if footing == Footing.STANDING else 1 if footing == Footing.RUNNING else 2]
	if footing == Footing.RUNNING:
		var step := TAU * stride * (1.0 if speed >= 0.0 else -1.0)
		level += Vector3(0.03 * cos(step), 0.012 * cos(2.0 * step), 0)
	else:
		level.y += 0.008 * sin(clock * 2.2)
	var ahead := Vector3(0.30 - 0.55 * shoulder.z, 0.06 if way.y > 0.0 else -0.02, 0.02 + 0.8 * shoulder.z)
	return level.lerp(ahead, absf(way.y))


# One fist and its sword along a line in the picture. Up or down, his elbow hangs, as if he was leaning on a stick. On the canyon's
# back he shows us his front or his back if that goes down or up, and then it's beside him, or his own legs or his head would be in
# front of it.
func _hold_along(hand: int, blade: int, at: Vector3, way: Vector2, side: float, grounded: bool, lying: float, by: float, bent: Vector3) -> void:
	var whole := (arm + fore) * 0.97
	var from := shoulder * Vector3(1, 1, side)
	var fist := pictured(at) - _bend(1.0) * from
	var aside := _bend(1.0) * Vector3(0, 0, side)
	var beside := pictured(Vector3(0, -0.02, 0.02) if way.y > 0.0 else Vector3(0, -0.74 * whole, 0.20)) + Vector3(aside.x, 0, aside.z).normalized() * 0.13
	fist = fist.lerp(beside, lying * absf(way.y)).limit_length(whole)
	if grounded:
		# The light ends above the rock. His fist goes up a little for that, and then the sword leans.
		var length := Hilts.MOUTH + _end.x
		var high := _above(from) - 0.04
		fist.y += clampf(-way.y * length - high - fist.y, 0.0, 0.10)
		if high + fist.y < -way.y * length:
			way.y = -maxf(0.0, high + fist.y) / length
			way.x = sqrt(1.0 - way.y * way.y)
	var hangs := Vector3(-0.45, -1, 0.25).lerp(Vector3(-1, 0.3, 0.45), lying * maxf(0.0, -way.y))
	_ease(hand, fist, bent.lerp(hangs, absf(way.y)) * Vector3(1, 1, side), by)
	_point(pictured(Vector3(way.x, way.y, 0)), by, blade)


# What he does with his face and his free hand for fun, and stops doing by this much.
func sober(by: float, _footing: Footing) -> void:
	dials[HOLD] *= 1.0 - by


# The same with both hands on it, in front of his belly, or over his shoulder for whoever shows us his back. One that's too long to
# stand on its end leans.
func _lay(way: Vector2, grounded: bool, lying: float, by: float) -> void:
	var at := Vector3(0.16, -0.17, 0.02).lerp(Vector3(0.24, -0.02, 0.0), absf(way.y))
	at = at.lerp(Vector3(0.12, 0.26, 0.12), lying * maxf(0.0, way.y))
	if grounded:
		# What's below his hands: the light if he points down, and the lower one, if there is one, if he points up.
		var half := _width() * 0.5
		var tail := Hilts.GAP * (Hilts.HEFTY.x if _giant else 1.0) + _end.x - Hilts.MOUTH - half if _double else 0.2
		var deep := maxf(-way.y * (half + Hilts.MOUTH + _end.x), way.y * tail)
		var high := _above(at) - 0.04
		var lift := clampf(deep - high, 0.0, 0.14)
		at.y += lift
		if high + lift < deep:
			way.y *= (high + lift) / deep
			way.x = sqrt(1.0 - way.y * way.y)
	var fly := pictured(Vector3(way.x, way.y, 0))
	if _double and (_bend(1.0) * Vector3.BACK).dot(fly) < -0.3:
		# It's the same at both ends, so he needn't cross his arms for it.
		fly = -fly
	_both_on(at, fly, by)


# Without his sword he runs with his elbows.
func _pump(beat: float) -> void:
	if _has >= 1.0:
		return
	var near := swing(-0.15 - 0.85 * beat, 1.55, 0.12, 0.10)
	var far := swing(-0.15 + 0.85 * beat, 1.55, -0.12, -0.10)
	_ease(GUN_X, near[0], near[1], 1.0 - _has)
	_ease(OFF_X, far[0], far[1], 1.0 - _has)
	dials[OPEN] *= _has


# A slash, over whatever the legs are doing. Nobody waits for an arm to go up first: in the very first picture he has thrown all of
# himself into it and the blade is on its way. Then it comes round where the rules say it does: through where he aims just as it
# begins to kill, and as far out on the other side. "t" goes from 0 to 1, and "by" lets go of it again.
func slash(t: float, by := 1.0) -> void:
	var cut := _come_round(t)
	var on := _along(cut)
	var up := maxf(0.0, aim.y)
	var under := maxf(0.0, -aim.y)
	# Whatever his other hand was busy with has to wait, unless it keeps him on a wall. There only his shoulders, his head and his
	# sword arm go into it. The rest of him goes on hanging the way only he does, and leans out no farther than that hand can follow.
	var held := _anchored()
	var others := by * (1.0 - held)
	var gives := by * lerpf(1.0, yields, held)
	dials[HOLD] *= 1.0 - others
	dials[LEAN] += (0.20 + (0.28 * under - 0.24 * up) * (1.0 - held)) * gives
	var turned := _wound_up(cut, 1.0 - held)
	dials[BEND] += turned.x * gives
	dials[TWIST] += (turned.y - (0.20 + dials[TWIST]) * held) * by
	dials[NOD] += (0.30 * under - 0.30 * up) * by
	if footed and absf(speed) < 1.5:
		# Standing, he lunges.
		dials[HIP_Y] -= stoops * (1.5 + 0.5 * up + (0.5 * under if _double else 0.0)) * by
		dials[HIP_X] += lerpf(0.09, 0.13, on) * by
		dials[NEAR_X] -= 0.24 * by
		dials[NEAR_PITCH] += 0.45 * by
		dials[FAR_X] += 0.26 * by
	elif not footed:
		dials[FAR_X] += 0.12 * others
		dials[FAR_Y] += 0.14 * others
		dials[NEAR_X] -= 0.18 * others
		dials[NEAR_PITCH] += 0.5 * others
	# In the air all of him goes along. On the ground his feet stay where they are, unless he has to jump for it.
	var feet := Vector3(0.0, maxf(0.0, nearer.y), 0.0) if footed else nearer
	dials[HIP_X] += nearer.x * by
	dials[HIP_Y] += nearer.y * by
	for foot: int in [NEAR_X, FAR_X]:
		dials[foot] += feet.x * by
		dials[foot + 1] += feet.y * by
		if footed:
			_drag(foot, by * (1.0 if absf(speed) < 1.5 else smoothstep(0.0, 0.12, nearer.length())))
	if _pair:
		_cut(GUN_X, BLADE_X, 1.0, t, by)
		_cut(OFF_X, TWIN_X, -1.0, t, by)
	elif _double:
		_propel(t, by)
	else:
		_cut(GUN_X, BLADE_X, 1.0, t, by)
		if _giant:
			_ease(OFF_X, _from_chest(Vector3(0.20, 0, 0.05), -1.0), Vector3(0.6, -0.8, 0.2), by)
			_wants = 1.0
			_below = _width()
		else:
			# The other arm flies the other way.
			_ease(OFF_X, Vector3(-0.84, 0.10 + 0.24 * on, -0.46).normalized() * (arm + fore) * 0.98, Vector3(-0.3, -0.9, -0.4), others)
			dials[OPEN] = lerpf(dials[OPEN], 1.0, others)
	if by > 0.4:
		mouth = YELL
		scowl = 0.5


# A foot that stays behind follows him as soon as the leg isn't long enough. Otherwise he'd drop into a split.
func _drag(foot: int, by: float) -> void:
	var side := 1.0 if foot == NEAR_X else -1.0
	var whole := (thigh + shin) * 0.99
	var tall := dials[HIP_Y] - ankle - dials[foot + 1]
	var deep := dials[foot + 2] - side * hip * cos(dials[YAW])
	var reach := sqrt(maxf(0.0, whole * whole - tall * tall - deep * deep))
	var under := dials[HIP_X] - side * hip * sin(dials[YAW])
	dials[foot] = lerpf(dials[foot], clampf(dials[foot], under - reach, under + reach), by)


# How far round the blade has come by then. It passes whoever he aims at just as it begins to kill, so what it hits is where it is,
# and then it runs out. You can follow it from one picture to the next. Below 0 is where it would have come from.
static func _come_round(t: float) -> float:
	var lands := Sword.LANDS / Sword.SLASH_TIME
	if t < lands:
		return maxf(0.0, lerpf(STARTS, ACROSS, t / lands))
	var gone := clampf((t - lands) / (SWEEP - lands), 0.0, 1.0)
	return lerpf(ACROSS, 1.0, 1.0 - (1.0 - gone) * (1.0 - gone))


# How much of that has happened since the first picture.
static func _along(cut: float) -> float:
	return clampf((cut - STARTS) / (1.0 - STARTS), 0.0, 1.0)


# How far that bends his chest and turns it. "steep" is how much of his aim goes into it.
func _wound_up(cut: float, steep := 1.0) -> Vector2:
	# Two swords from two sides, or both hands in front of him, and there's nothing left to turn for.
	var on := _along(cut)
	return Vector2(lerpf(-0.12, 0.42, on) + (0.42 * maxf(0.0, -aim.y) - 0.25 * maxf(0.0, aim.y)) * steep,
			lerpf(-0.36, -1.0, on) * (0.3 if _pair or _double else 1.0))


# One arm's share of it. "side" is 1 for the sword hand, which comes down from behind the head, and -1 for the other one, which
# comes up from below.
func _cut(hand: int, blade: int, side: float, t: float, by: float) -> void:
	var to := _sweep(t, side)
	_ease(hand, to[0], to[1], by)
	_point(to[2], by, blade)


# Where that puts the fist, from his shoulder, then the way the elbow points and the way the blade does.
func _sweep(t: float, side: float) -> Array[Vector3]:
	var cut := _come_round(t)
	var on := smoothstep(0.48, 1.0, t)
	var ahead := flat.angle() + side * (lerpf(1.65, -1.20, cut) - 0.30 * on)
	var swept := flat.angle() + side * (lerpf(1.30, -0.75, cut) - 0.15 * on)
	var far := _outstretched(cut)
	var blade := pictured(Vector3(cos(ahead), sin(ahead), lerpf(0.30, 0.16 if _giant else -0.10, cut) * side))
	if _giant and not _pair and shoulder.z > BROAD:
		# A sword for both hands swings round the middle of a broad chest, or the other hand couldn't follow.
		return [_from_chest(Vector3(0, 0.04, 0)) + pictured(Vector3(cos(swept), sin(swept), 0.24).normalized() * far * 0.9),
				pictured(Vector3(-sin(swept), -0.6, 0.8)), blade]
	var there := Vector3(cos(swept), sin(swept), 0.24 * side).normalized() * far
	var elbow := Vector3(-sin(swept) * side, -0.6, 0.8 * side)
	if not _pair and not _giant:
		# An arm would hide his face up there. So he holds it out in front of him, stretched and below his chin, wherever the blade
		# points. Only when he cuts straight up, it goes behind his head and the blade over it.
		var front := smoothstep(-0.50, -0.20, cos(ahead)) * (1.0 - smoothstep(0.86, 0.90, aim.y))
		var whole := far / (1.0 - 0.30 * maxf(0.0, aim.y))
		var raised := smoothstep(-0.10, 0.05, there.y)
		var back := Vector3(minf(there.x, -0.10), maxf(there.y, 0.36 - 0.3 * clears), 0.02)
		var out := Vector3(0.0, minf(there.y, 0.14 - 0.7 * clears), there.z)
		out.x = maxf(0.30 * tight, sqrt(maxf(0.0, whole * whole - out.y * out.y - out.z * out.z)))
		there = there.lerp(back.lerp(out, front), raised)
		elbow = elbow.lerp(Vector3(-1.0, 0.1, 0.1).lerp(Vector3(0.6, -0.8, 0.15), front), raised)
	return [pictured(there), pictured(elbow), blade]


# How far from his shoulder the fist is when the blade has come this far round. With both hands on the hilt it's only as far as the
# other one can follow, which isn't as far for broad shoulders.
func _outstretched(cut: float) -> float:
	var far := (arm + fore) * lerpf(0.66, 0.97, smoothstep(0.0, STARTS, cut)) * (1.0 - 0.30 * maxf(0.0, aim.y)) * tight
	if _pair:
		return far * (0.74 if shoulder.z > BROAD else 0.96)
	return far * (0.82 - maxf(0.0, shoulder.z - 0.14)) if _giant else far


# With a beam at both ends it's a propeller: once all the way round, and both hands stay on it. It goes round him and not only
# round itself, so that one end of it gets as far as it cuts.
func _propel(t: float, by: float) -> void:
	var blade := _spun(t)
	var middle := _hub(blade)
	var half := blade * _width() * 0.5
	_ease(GUN_X, _from_chest(Vector3.ZERO) + pictured(middle + half), pictured(Vector3(-0.8, -0.6, 0.5)), by)
	_ease(OFF_X, _from_chest(Vector3.ZERO, -1.0) + pictured(middle - half), pictured(Vector3(0.8, -0.6, 0.2)), by)
	_point(pictured(blade), by)
	_wants = 1.0
	_below = _width()


# Which way the propeller's upper end points in the picture, and where its middle is from the one of his chest. It goes round
# evenly enough that you can follow it from one picture to the next, and it lies on the aim just when it begins to cut.
func _spun(t: float) -> Vector3:
	var lands := Sword.LANDS / Sword.SLASH_TIME
	var gone := lerpf(0.2, 0.5, t / lands) if t < lands else lerpf(0.5, 1.0, clampf((t - lands) / (0.7 - lands), 0.0, 1.0))
	var turned := flat.angle() + PI * (1.0 - gone - smoothstep(0.0, 1.0, gone))
	return Vector3(cos(turned), sin(turned), 0.06).normalized()


func _hub(blade: Vector3) -> Vector3:
	return Vector3(blade.x * 0.24, blade.y * 0.12 - 0.12, 0.20)


# The moment of a slash that has the light in this spot of the picture, and if there are several, the one nearest to "t". "seen"
# is how his own space gets into the picture. When somebody is so close that his fist would be behind them, he keeps the arm bent,
# and when they're too far away, he throws himself at them, and farther than usual if one of them is this much higher up. He'd
# rather do that than take the blade back, but if it isn't enough, back it goes: whoever dies has the light across the belly.
func meets(t: float, spot: Vector2, seen: Transform3D, high := 0.0) -> float:
	var bent := dials[BEND]
	var turned := dials[TWIST]
	tight = 1.0
	if not _double:
		var room := _on_screen(seen * bones[ARM].origin).distance_to(spot) / seen.basis.y.length()
		tight = clampf((room - 0.20) / _outstretched(1.0), 0.45, 1.0)
	var inward := seen.basis.inverse()
	var best := t
	var least := INF
	for i: int in range(-10, 41):
		var now := i / 40.0
		var from: Vector3
		var to: Vector3
		if _double:
			var blade := pictured(_spun(now))
			from = bones[CHEST].origin + pictured(_hub(_spun(now))) - blade * (_end.x + 0.3)
			to = from + 2.0 * blade * (_end.x + 0.3)
		else:
			# His shoulder goes round with it.
			var chest := _wound_up(_come_round(now))
			dials[BEND] = bent + chest.x
			dials[TWIST] = turned + chest.y
			var swept := _sweep(now, 1.0)
			var blade := swept[2].normalized()
			from = bones[CHEST].origin + _bend(1.0) * shoulder + swept[0] + blade * 0.13
			to = from + blade * _end.x + Vector3.BACK.cross(blade).normalized() * _end.y
		var near := Geometry2D.get_closest_point_to_segment(spot, _on_screen(seen * from), _on_screen(seen * to))
		# That's on top of how far he had gone when his bones got where they are.
		var leap := _went + inward * Vector3(spot.x - near.x, spot.y - near.y, 0)
		var far := leap.length()
		var worth := 0.12 * maxf(far, 0.06) + 0.3 * maxf(0.0, far - LUNGES) + 300.0 * maxf(0.0, far - LUNGES - high)
		worth += 3.0 * (t - now) * (t - now) if now < t else 0.15 * (now - t)
		if worth < least:
			least = worth
			best = now
			nearer = leap
	dials[BEND] = bent
	dials[TWIST] = turned
	nearer = nearer.limit_length(LUNGES + high)
	_leapt = true
	return best


static func _on_screen(at: Vector3) -> Vector2:
	return Vector2(at.x, at.y)


# The throw. The sword left as soon as he wanted it to, so in the first picture his arm already points after it, and it's still
# stretched out in the next one. Then the swing carries him on. "t" goes from 0 to 1. Of two swords it's the one in the far hand that
# flies, so the one he still has never changes hands.
func hurl(t: float) -> void:
	var by := 1.0 - smoothstep(0.55, 1.0, t)
	var on := smoothstep(0.0, 0.38, t)
	var after := smoothstep(0.08, 0.42, t)
	var heft := lerpf(0.70, 1.35, drew)
	var side := -1.0 if armed > 0.5 else 1.0
	var level := absf(flat.x)
	var swept := flat.angle() - 1.25 * after
	var far := (arm + fore) * lerpf(0.99, 0.80, after)
	# On a wall he goes on hanging there the way he does, stretched out after it.
	var held := _anchored() if side > 0.0 else 0.0
	var others := by * (1.0 - held)
	var gives := by * lerpf(1.0, yields, held)
	dials[HOLD] *= 1.0 - others
	_ease(OFF_X if side < 0.0 else GUN_X, pictured(Vector3(cos(swept), sin(swept), (0.10 + 0.30 * after) * side).normalized() * far), pictured(Vector3(-sin(swept), -0.4, 0.8 * side)), by)
	if side < 0.0:
		_ease(GUN_X, Vector3(-0.25, 0.04, 0.14), Vector3(-0.5, -1, 0.4), by)
		_point(Vector3(-0.75, 0.66, 0.10), by)
		_wants = 0.0 if by > 0.3 else _wants
	else:
		_ease(OFF_X, Vector3(-0.24, -0.02, -0.16), Vector3(-0.6, -0.8, -0.4), others)
	dials[OPEN] = lerpf(dials[OPEN], 1.0, others)
	# All of him goes after it, further the harder he threw, and the back foot comes off the ground. Whoever has shoulders like a
	# wardrobe stays upright, or his face would be gone behind the one he throws with. In the air he folds up over a throw downwards.
	var under := maxf(0.0, -aim.y)
	var folds := lerpf(0.42 if shoulder.z > BROAD else 1.0, 0.42, held)
	dials[LEAN] += (0.38 * heft * folds + ((0.16 if footed else 0.42) * under - 0.30 * maxf(0.0, aim.y)) * (1.0 - held)) * gives
	dials[BEND] += lerpf(0.10, 0.36 * heft, on) * folds * gives
	dials[NOD] -= lerpf(0.42, 0.20, on) * level * by
	dials[TWIST] -= (lerpf(0.60, 0.85, on) * side + dials[TWIST] * held) * by
	if not footed or absf(speed) < 1.5:
		dials[NEAR_X] -= 0.28 * heft * others
		dials[NEAR_Y] += (0.14 * heft * heft if footed else 0.04) * others
		dials[NEAR_PITCH] += 0.9 * others
	if not footed:
		dials[NEAR_Y] += 0.26 * under * others
		dials[FAR_X] += lerpf(0.12, -0.20, under) * others
		dials[FAR_Y] += lerpf(0.08, 0.20, under) * others
		dials[FAR_PITCH] += 0.9 * under * others
	elif absf(speed) < 1.5:
		dials[HIP_X] += 0.14 * heft * by
		dials[HIP_Y] -= stoops * heft * by
		dials[FAR_X] += 0.30 * heft * by
		_drag(FAR_X, by)
	if by > 0.4:
		mouth = YELL
		scowl = 0.6


# A sword that's drawn back. The longer he holds it, the further it's going to fly, and that shows like on a clock. For a toss
# the blade stands up behind his head, and from there it tips over backwards, with his fist going down from his ear to his
# hip, until it lies flat out behind him. Most throws leave on the way there, so that takes its time, and his front leg goes up
# with it like a pitcher's. After that all of him bends over backwards like a bow, for all he has. So it's never across his
# face, and never in whoever he's going to throw it at. Seen from in front or from behind on the canyon's back it goes round beside
# him instead, on the side of his sword arm. Without a sword it's the wind-up of a punch.
func cock(by: float, strain: float, footing: Footing) -> void:
	if armed < 0.5:
		super(by, strain, footing)
		return
	drew = strain
	var was := dials.duplicate()
	poise(footing, strain)
	for i: int in DIALS:
		dials[i] = lerpf(was[i], dials[i], by)
	var on := _drawn(strain)
	var whole := arm + fore
	var fly := pictured(Vector3(flat.x, flat.y, 0))
	var side := -1.0 if _pair else 1.0
	var held := _anchored() if footing == Footing.WALLED else 0.0
	if held > 0.0:
		# He turns his back on us for it, so that the shoulder he hangs from is at the rock.
		var turn := lerpf(lerpf(-0.30, -0.70, on.x), -0.90, on.y)
		dials[TWIST] = lerpf(dials[TWIST], turn - dials[YAW], by * held)
		dials[GAZE] = lerpf(dials[GAZE], 0.50 - turn, by * held)
	else:
		dials[TWIST] += lerpf(lerpf(0.40, 0.80, on.x), 1.0, on.y) * by * side
	# Seen from in front or from behind, over his head would be across his face, so there it's beside him.
	var over := (pictured(Vector3(-flat.y, flat.x, 0)) * pow(cos(bearing), 2) + Vector3(0, 0, side) * absf(sin(bearing))).normalized()
	var tips := minf(strain / TIPPED, 1.0)
	var to := Vector2(absf(flat.x), flat.y).angle()
	var round := -1.0 if absf(bearing) > 0.5 else 1.0
	var from := to if round < 0.0 else 0.0
	var lowest := TAU if bearing else PI + 0.35
	var turns := lerpf(from + round * (PI - 1.15), to + round * (PI + 0.25 * absf(flat.x)), tips)
	# One with a blade at both ends goes behind his back like a staff.
	var back := pictured(Vector3(cos(turns), sin(turns), -0.5 if _double and not _pair else 0.0).normalized()) * whole * lerpf(0.80, 0.98, tips)
	if footing in [Footing.STANDING, Footing.RUNNING]:
		back = _off_the_floor(back, side, 0.09 + 0.12 * absf(fly.y))
		if not bearing:
			lowest = PI + asin(clampf((_at_shoulder(side).y + back.y - 0.12) / BEAM, 0.0, 0.35))
	elif held > 0.0:
		back = _sheathed(on, fly, strain).lerp(back, 1.0 - held)
	elif footing == Footing.WALLED and grip < 0.0:
		back = _up_the_wall(back, side)
	turns = lerpf(from + round * (PI - 1.30), minf(to + round * PI, lowest), tips)
	var blade := pictured(Vector3(cos(turns), sin(turns), 0))
	var near := Vector3.ZERO
	if footing == Footing.WALLED:
		# With the rock behind him there's no room for that, so there it lies along the way it's going to fly.
		near = pictured(Vector3(0, 0, side)) * smoothstep(0.03, 0.17, strain)
		blade = fly if _pair else fly + near * 0.22
	# With all he has he can hardly hold it any longer.
	var shake := 0.040 * sin(clock * 70.0) * smoothstep(0.8, 1.0, strain) * by
	var elbow := (over * 0.3 - fly + Vector3(0, 0, 0.9 * side)).lerp(Vector3(-0.2, -0.6, 0.9), held)
	_ease(OFF_X if _pair else GUN_X, back + over * shake + Vector3(0, 0, 0.05 * side) + near * 0.10, elbow, by)
	_ease(GUN_X if _pair else OFF_X, fly * whole * lerpf(0.78, 0.97, on.x) - over * shake, Vector3(0, -1, -0.3 * side), by)
	_point(blade, by, TWIN_X if _pair else BLADE_X)
	if _pair:
		_point(fly * 0.6 + over, by)
	_wants = 0.0
	dials[HOLD] *= 1.0 - by * (1.0 - held)
	dials[OPEN] = lerpf(dials[OPEN], 1.0, by * (1.0 - held))
	dials[HIP_X] += 0.3 * shake
	dials[BEND] += shake
	dials[NOD] += 1.5 * shake
	if by > 0.4:
		scowl = lerpf(0.4, 1.0, strain)
		mouth = GRIN


# An arm behind him that would go through the floor lies along it instead, just as long.
func _off_the_floor(back: Vector3, side: float, clear: float) -> Vector3:
	var low := clear - _at_shoulder(side).y
	if back.y >= low:
		return back
	var out := Vector3(back.x, 0, back.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.LEFT
	return out * sqrt(maxf(0.0, back.length_squared() - low * low)) + Vector3(0, low, 0)


# The same with the rock at his back: what doesn't fit between him and it goes up, just as long.
func _up_the_wall(back: Vector3, side: float) -> Vector3:
	var room := 0.04 - ROCK - _at_shoulder(side).x
	if back.x >= room:
		return back
	var up := Vector3(0, maxf(back.y, 0.2), back.z).normalized()
	return Vector3(room, 0, 0) + up * sqrt(maxf(0.0, back.length_squared() - room * room))


# One arm holds him on the rock behind him, and there's no room there for the other one. So he draws his sword back along himself, and
# the longer he holds it, the lower: from where he keeps it for a toss down to his heels. For somebody above him it comes from in front
# of his hip, and for somebody below him from over his shoulder.
func _sheathed(on: Vector2, fly: Vector3, strain: float) -> Vector3:
	var above := smoothstep(0.3, 0.9, fly.y)
	var below := smoothstep(0.3, 0.9, -fly.y)
	# From over his head it's past his face in a moment.
	var down := lerpf(on.x, smoothstep(0.03, 0.17, strain), smoothstep(0.3, 0.8, draws.y))
	var to := Vector2(lerpf(draws.x, -0.55, down), lerpf(lerpf(draws.y, -0.35, down), -0.75, on.y))
	to = to.lerp(Vector2(-0.40, lerpf(-0.45, -0.75, on.x)), above).lerp(Vector2(-0.10, lerpf(0.30, 0.75, on.x)), below) * (arm + fore)
	# Never into the rock.
	return Vector3(maxf(to.x, 0.06 - ROCK - _at_shoulder(1.0).x), to.y, 0.10)


# Where that shoulder is, seen from between his feet.
func _at_shoulder(side: float) -> Vector3:
	return Vector3(dials[HIP_X], dials[HIP_Y], 0) + _bend(0.0).y * loin + _bend(0.5).y * trunk + _bend(1.0) * (shoulder * Vector3(1, 1, side))


# What the rest of him does for that. Whoever is running or on a wall has no leg to spare, and in the air it's his heels that
# go up behind him. On the ground he doesn't lean back as far for somebody below him.
func poise(footing: Footing, strain: float) -> void:
	var on := _drawn(strain)
	var tips := 1.0 - 0.6 * smoothstep(0.1, 0.8, -flat.y)
	match footing:
		Footing.STANDING:
			var body := Vector4(-0.02, 0.985, -0.08, -0.06).lerp(Vector4(-0.10, 0.985, -0.36, -0.22), on.x).lerp(Vector4(0.16, 0.60, -0.75, -0.45), on.y)
			var near := Vector4(-0.15, 0, 0.09, 0).lerp(Vector4(-0.12, 0, 0.05, 0), on.x).lerp(Vector4(-0.20, 0, 0.10, 0.6), on.y)
			var far := Vector4(0.17, 0, -0.08, 0).lerp(Vector4(0.32, 0.46, -0.06, 0.35), on.x).lerp(Vector4(0.16 + 0.85 * stands, 0.02, -0.06, -0.55), on.y)
			hips(body.x, stands * body.y, body.z * tips, 0.40)
			near_foot(near.x, near.y, near.z, near.w)
			far_foot(far.x, far.y, far.z, far.w)
			torso(body.w * tips, 0.0)
			head(-0.05 - aim.angle() * 0.5, 0.40)
		Footing.ALOFT:
			var body := Vector4(0, 0, -0.06, -0.10).lerp(Vector4(0.02, 0, -0.26, -0.26), on.x).lerp(Vector4(0.12, 0, -0.42, -0.62), on.y)
			var near := Vector4(-0.16, 0.10, 0.09, 0.8).lerp(Vector4(-0.26, 0.20, 0.09, 1.2), on.x).lerp(Vector4(-0.46, 0.46, 0.09, 1.9), on.y)
			var far := Vector4(0.16, 0.24, -0.06, 0.4).lerp(Vector4(0.30, 0.46, -0.06, 0.3), on.x).lerp(Vector4(-0.34, 0.34, -0.06, 1.7), on.y)
			# For somebody right below him that knee would be in the way, so he arches for it all the more, with both heels up behind him.
			var dives := smoothstep(0.35, 0.8, -flat.y) * on.x * (1.0 - on.y)
			near = near.lerp(Vector4(-0.40, 0.34, 0.09, 1.7), dives)
			far = far.lerp(Vector4(-0.26, 0.24, -0.06, 1.5), dives)
			body = body.lerp(Vector4(0.10, 0, -0.40, -0.46), dives)
			dials[HIP_X] += body.x
			dials[LEAN] = dials[LEAN] * 0.4 + body.z
			near_foot(near.x, near.y, near.z, near.w)
			far_foot(far.x, far.y, far.z, far.w)
			torso(body.w, 0.0)
		Footing.RUNNING:
			var body := Vector4(0, 0, -0.10, -0.06).lerp(Vector4(0.03, -0.02, -0.50, -0.24), on.x).lerp(Vector4(0.14, -0.15, -1.00, -0.56), on.y)
			dials[HIP_X] += body.x
			dials[HIP_Y] += body.y
			dials[LEAN] += body.z * tips
			dials[BEND] += body.w * tips
		Footing.WALLED:
			# With the rock at his back he coils up against it. If a hand holds him there, he goes on hanging the way only he does, and
			# that arm gets longer and longer.
			var held := _anchored()
			var coils := backed * (1.0 - held)
			dials[BEND] -= lerpf(lerpf(0.04, 0.16, on.x), 0.36, on.y) * (1.0 - held)
			dials[LEAN] += lerpf(lerpf(0.05, 0.12, on.x), 0.20, on.y) * yields * held
			dials[HIP_Y] -= lerpf(0.10 * on.x, 0.20, on.y) * coils
			dials[FAR_Y] += lerpf(0.18 * on.x, 0.34, on.y) * coils
			_sags(lerpf(0.5 * on.x, 1.0, on.y) * held)


# How far that has come: to the second of those bodies, and from there to the third.
static func _drawn(strain: float) -> Vector2:
	return Vector2(minf(strain * 2.0, 1.0), smoothstep(0.5, 1.0, strain))


# Pulling it out of the rock with both hands, heels dug in. The blade is where he aims: in a wall he leans away from it,
# out of the floor he lifts it. It comes loose at the end, and he nearly goes over backward.
func pull(t: float) -> void:
	var out := smoothstep(0.72, 0.86, t)
	var tug := sin(clock * 40.0) * 0.012 * (1.0 - out)
	var deep := clampf(-aim.y * 1.3, 0.0, 1.0)
	var fly := Vector3(aim.x, aim.y, 0)
	hips(lerpf(-0.20, -0.12, deep) - 0.06 * out + tug, _by_leg(lerpf(0.60, 0.54, deep) + 0.06 * out), lerpf(-0.34, -0.12, deep) - 0.14 * t - 0.12 * out, 0.30)
	near_foot(lerpf(0.06, -0.26, deep), 0, 0.10, lerpf(-0.35, 0.1, deep))
	far_foot(lerpf(0.26, 0.24, deep), 0.16 * out, -0.08, -0.35 - 0.4 * out)
	torso(lerpf(0.10, 0.26, deep) - 0.30 * out, 0.12)
	head(-0.10 - 0.35 * out, 0.45)
	gun((fly * 0.34 + Vector3(0, -0.05, 0.02)).lerp(Vector3(0.10, 0.27, 0.14), out), Vector3(-0.3, -1, 0.5))
	off((fly * 0.33 + Vector3(0, -0.08, 0.16)).lerp(Vector3(0.20, 0.14, -0.10), out), Vector3(-0.3, -1, -0.5))
	_point(fly.lerp(Vector3(-0.25, 1.0, 0.1), out))
	mouth = GRIN if out > 0.5 else FLAT
	scowl = 0.6 * (1.0 - out)


# Two swords have met, and that throws both of them back: arms up, head back, one foot off the ground. "t" is in seconds. It's at its
# worst in the first picture.
func recoil(t: float) -> void:
	var by := 1.0 - smoothstep(0.18, 0.36, t)
	var hit := (1.0 - smoothstep(0.0, 0.30, t)) * by
	dials[LEAN] -= 0.46 * hit
	dials[BEND] -= 0.26 * hit
	dials[NOD] -= 0.34 * hit
	dials[TWIST] += 0.50 * hit
	dials[HIP_X] -= 0.10 * hit
	for foot: Vector2 in [Vector2(NEAR_X, -0.22), Vector2(NEAR_Y, 0.0), Vector2(NEAR_PITCH, 0.0), Vector2(FAR_X, 0.34), Vector2(FAR_Y, 0.30), Vector2(FAR_PITCH, -0.7)]:
		dials[int(foot.x)] = lerpf(dials[int(foot.x)], foot.y, hit)
	_ease(GUN_X, inside(Vector3(-0.10 - 0.16 * hit, 0.26 + 0.14 * hit, 0.14)), inside(Vector3(-0.8, 0.2, 0.6)), by)
	_point(inside(Vector3(-0.5 - 0.6 * hit, 1.0, 0.1)), by)
	if not _pair and not _double and not _giant:
		dials[HOLD] *= 1.0 - hit
		_ease(OFF_X, inside(Vector3(0.70, 0.66, -0.40)).normalized() * (arm + fore) * 0.98, inside(Vector3(0.2, -0.9, -0.5)), hit)
		dials[OPEN] = lerpf(dials[OPEN], 1.0, hit)
	if _pair:
		_ease(OFF_X, inside(Vector3(-0.10 - 0.10 * hit, 0.22 + 0.06 * hit, -0.14)), inside(Vector3(-0.8, 0.2, -0.6)), by)
		_point(inside(Vector3(-0.9 - 0.4 * hit, 0.8, -0.1)), by, TWIN_X)
	elif _double or _giant:
		_wants = 1.0
		_below = _width()
	if by > 0.4:
		brows = Vector2.ONE * 0.008
		mouth = YELL


# His beam is out. "t" is how many seconds ago that was, or since he last pressed the button in vain, and "left" how many it still
# takes. Until then he can neither cut nor throw, and that's an invitation, so the whole canyon has to see it: everybody has a shape of
# his own for it that he never has otherwise, with both hands low and well away from himself, while his legs go on with what they were
# doing. A hand above the head looks like a blow to come, and any light in the hilt like a blade.
func fiddle(t: float, left: float, footing: Footing) -> void:
	var by := smoothstep(0.0, 0.12, left) * _has
	if by <= 0.0 or footing in [Footing.BUSY, Footing.FLYING]:
		return
	var was := dials.duplicate()
	var both := _wants
	_wants = 0.0
	if footing == Footing.WALLED:
		_rattle(t)
	else:
		dials[HOLD] = 0.0
		if _pair:
			_clap(t)
		else:
			_tinker(t, footing)
	for i: int in DIALS:
		dials[i] = lerpf(was[i], dials[i], by)
	_wants = lerpf(both, _wants, by)


func _tinker(_t: float, _footing: Footing) -> void:
	pass


# With one hand on the rock there's only the other one to shake it, out where everybody can see it.
func _rattle(t: float) -> void:
	var out := -1.0 if grip > 0.0 else 1.0
	gun(_off_chest(Vector3(0.32 * out, -0.06 + 0.14 * cos(t * TAU / 0.18), 0.20)), Vector3(-0.3 * out, -1, 0.4))
	_point(Vector3(0.3 * out, -1, 0.1))


# Of two he bangs one on the other.
func _clap(t: float) -> void:
	var hit := _knock(t, 0.24)
	dials[NOD] = 0.15
	gun(_off_chest(Vector3(0.26, 0.24, 0.10).lerp(Vector3(0.32, 0.02, 0.02), hit)), Vector3(-0.5, -0.6, 0.6))
	off(_off_chest(Vector3(0.32, -0.26, -0.04).lerp(Vector3(0.32, -0.06, -0.02), hit), -1.0), Vector3(-0.3, -1, -0.5))
	dials[OPEN] = 0.0
	_point(Vector3(1, 0.6, 0.1).lerp(Vector3(1, 0.1, 0), hit))
	_point(Vector3(1, 0.25, -0.1), 1.0, TWIN_X)
	mouth = FLAT
	scowl = 0.6


# One blow after the other, "each" seconds apart: 1 while it lands, which is right away, and 0 while he reaches back for the next one.
static func _knock(t: float, each: float) -> float:
	var at := fposmod(t / each, 1.0)
	return 1.0 - smoothstep(0.16, 0.50, at) + smoothstep(0.78, 1.0, at)


# How far a hand has to be from its shoulder to get to a spot in the picture, however he bends and turns: one that's so far from the
# middle of his chest, or from where his head begins.
func _off_chest(at: Vector3, side := 1.0) -> Vector3:
	return at - _bend(1.0) * (shoulder * Vector3(1, 1, side))


func _off_neck(at: Vector3, side := 1.0) -> Vector3:
	return at + _bend(1.0) * (neck - shoulder * Vector3(1, 1, side))


# His shield has taken the blow that would have cut him in half. A moment later he can be running again, so the first picture has
# all of it: he cringes, like everybody who knows that this was it. Then it dawns on him that he's still in one piece. "t" is in
# seconds, and "free" is how much of him has time for that. All along, his sword points where he'd cut, because he can at any
# moment.
func spared(t: float, free: float, footing: Footing) -> void:
	var by := free * (1.0 - smoothstep(0.80, 1.0, t / SPARES.y))
	if by < 0.01 or footing in [Footing.WALLED, Footing.FLYING]:
		return
	var was := dials.duplicate()
	var both := _wants
	var dawns := smoothstep(SPARES.x - 0.08, SPARES.x + 0.03, t)
	if dawns > 0.0:
		_marvel(t - SPARES.x + 0.08, footing)
	if dawns < 1.0:
		var next := dials.duplicate()
		for i: int in DIALS:
			dials[i] = was[i]
		_cringe()
		for i: int in DIALS:
			dials[i] = lerpf(dials[i], next[i], dawns)
	for i: int in DIALS:
		dials[i] = lerpf(was[i], dials[i], by)
	_wants = lerpf(both, _wants, by)


# He had him, and then there was a shield. His sword has only just bounced off it, and what he thinks of that comes out from under it.
func denied(t: float, free: float, footing: Footing) -> void:
	var by := free * smoothstep(DENIES.x, DENIES.x + 0.14, t) * (1.0 - smoothstep(0.80, 1.0, t / DENIES.y))
	if by < 0.01 or footing in [Footing.WALLED, Footing.FLYING]:
		return
	var was := dials.duplicate()
	var both := _wants
	_fume(t - DENIES.x, footing)
	for i: int in DIALS:
		dials[i] = lerpf(was[i], dials[i], by)
	_wants = lerpf(both, _wants, by)


# Each of them in his own way: how he cringes, what he does about being alive, and what he does about somebody else still being it.
func _cringe() -> void:
	pass


func _marvel(_t: float, _footing: Footing) -> void:
	pass


func _fume(_t: float, _footing: Footing) -> void:
	pass


# His free hand, this far from its shoulder. Whoever has something in it, or needs it for his sword, leaves it there.
func _gesture(to: Vector3, elbow: Vector3, open := 0.0) -> void:
	if _pair or _double or _giant:
		return
	_wants = 0.0
	dials[HOLD] = 0.0
	off(to, elbow)
	dials[OPEN] = open


# His sword, held at this spot in front of his chest, along the line where the next slash would go.
func _keep_at(at: Vector3) -> void:
	if _pair or _double or _giant or _has < 0.5:
		return
	var way := points.normalized() if points else aim.normalized()
	gun(_off_chest(at), Vector3(-0.6, -1, 0.5))
	_point(Vector3(way.x, way.y, 0.1))


# A blade has torn the sword out of his hand. "t" is in seconds, "push" says which way that knocks him, 1 is ahead, and "to" is
# where the sword has got to from there. It's at its worst right away, because the game stands still for that moment: thrown
# back with a leg in the air, the arm torn up over his head and the hand wide open. As soon as he has his feet under him again
# he reaches after it. Of two swords it's the one in the far hand that goes, like in a throw.
func robbed(t: float, push: float, to: Vector2) -> void:
	var hit := 1.0 - smoothstep(0.10, 0.24, t)
	var after := (1.0 - hit) * (1.0 - smoothstep(0.44, 0.60, t))
	var side := -1.0 if armed > 0.5 else 1.0
	var lost := OFF_X if side < 0.0 else GUN_X
	var kept := GUN_X if side < 0.0 else OFF_X
	var length := arm + fore
	var way := to.normalized()
	_ease(lost, inside(Vector3(way.x, way.y, 0.25 * side)).normalized() * length * 0.99, inside(Vector3(way.y * 0.5 - 0.3, -0.8, 0.8 * side)), after)
	# He never takes his eyes off it, not even over his shoulder.
	dials[NOD] = lerpf(dials[NOD], -0.75 * atan2(way.y, absf(way.x)), after)
	dials[GAZE] = lerpf(dials[GAZE], 0.40 if way.x > -0.2 else 1.35, after)
	dials[BEND] += (0.16 * way.x - 0.10) * after
	dials[TWIST] -= 0.45 * way.x * side * after
	var was := dials.duplicate()
	if push < 0.1:
		dials[SPIN] = 0.0
		hips(-0.10, _by_leg(0.70), -0.20, 0.40)
		near_foot(-0.02, 0.12, 0.09, 0.6)
		far_foot(0.42, 0.40, -0.06, -0.1)
		torso(-0.16, 0.55 * side)
		head(-0.28, 0.75)
		_ease(lost, inside(Vector3(-0.40, 0.92, 0.10 * side)).normalized() * length, inside(Vector3(-0.8, -0.1, 0.6 * side)), 1.0)
		_ease(kept, inside(Vector3(0.90, -0.10, -0.45 * side)).normalized() * length * 0.95, inside(Vector3(0.1, -1, -0.5 * side)), 1.0)
	else:
		# From behind it's belly first, and everything else trails.
		dials[SPIN] = 0.0
		hips(0.12, _by_leg(0.70), 0.20, 0.35)
		near_foot(-0.20, 0.14, 0.09, 1.0)
		far_foot(-0.34, 0.42, -0.06, 1.3)
		torso(-0.50, 0.35 * side)
		head(-0.30, 0.75)
		_ease(lost, inside(Vector3(-0.50, 0.80, 0.35 * side)).normalized() * length, inside(Vector3(-0.8, -0.2, 0.6 * side)), 1.0)
		_ease(kept, inside(Vector3(-0.25, 0.85, -0.50 * side)).normalized() * length * 0.95, inside(Vector3(-0.8, -0.3, -0.6 * side)), 1.0)
	dials[OPEN] = 1.0
	for i: int in DIALS:
		dials[i] = lerpf(was[i], dials[i], hit)
	if side < 0.0:
		dials[OPEN] = maxf(dials[OPEN], after)
		_point(Vector3(0.5, 0.85, 0.1), hit)
	else:
		palm = maxf(hit, after)
	shown = 1.2
	_wants = 0.0
	if maxf(hit, after) > 0.4:
		mouth = YELL
		brows = Vector2.ONE * 0.012
		scowl = -0.5 * hit


# Got it back, and everybody may see that: up it goes, straight over his head. "t" goes from 0 to 1.
func regain(t: float) -> void:
	var by := 1.0 - smoothstep(0.50, 1.0, t)
	if _pair:
		# The second one.
		_ease(OFF_X, inside(Vector3(0.16, 0.35, -0.06)), inside(Vector3(0.3, 0.2, -1)), by)
		_point(inside(Vector3(0.30, 1, -0.05)), by, TWIN_X)
	else:
		_ease(GUN_X, inside(Vector3(0.10, 0.36, 0.06)), inside(Vector3(-0.3, 0.2, 1)), by)
		_point(inside(Vector3(0.12, 1, 0.05)), by)
	dials[BEND] -= 0.10 * by
	if by > 0.4:
		mouth = GRIN


# His sword comes back when he calls it. "t" is how many seconds he has been calling and "by" how far that has got, "to" is where
# it is from there. "strain" is how far it has shaken loose, and "free" how many seconds it has been on its way, less than 0 if it
# isn't. The arm goes straight out at it with the hand wide open, bigger than a hand can be, so that everybody sees who's calling
# and where it will come from, whatever his legs are doing. Of two swords it's the far hand's that's gone.
func summon(_t: float, by: float, to: Vector2, strain: float, free: float, footing: Footing) -> void:
	var out := smoothstep(0.0, 1.0, by)
	var way := to.normalized()
	var jolt := exp(-14.0 * free) if free >= 0.0 else 0.0
	if footing == Footing.STANDING:
		var was := dials.duplicate()
		hold_out(way, strain, jolt)
		for i: int in DIALS:
			dials[i] = lerpf(was[i], dials[i], out)
	else:
		dials[LEAN] -= (0.10 * strain + 0.14 * jolt) * way.x * out
	_beckon(way, out, strain)
	if out > 0.5:
		mouth = GRIN
		scowl = 0.5


# The arm, the hand and the eyes of that.
func _beckon(way: Vector2, by: float, strain: float) -> void:
	var side := -1.0 if armed > 0.5 or magnet else 1.0
	var shake := Vector3(sin(clock * 71.0), sin(clock * 83.0), 0) * 0.014 * strain
	_ease(OFF_X if side < 0.0 else GUN_X, inside(onward(Vector3(way.x, way.y, 0.22 * side)).normalized()) * (arm + fore) * 0.995 + shake, inside(Vector3(way.y * 0.5 - 0.3, -0.8, 0.8 * side)), by)
	dials[NOD] = lerpf(dials[NOD], -0.75 * atan2(way.y, absf(way.x)), by)
	dials[GAZE] = lerpf(dials[GAZE], (0.70 if way.x > -0.2 else 1.35) + (swerve if bearing < 0.0 else 0.0), by)
	dials[TWIST] = lerpf(dials[TWIST], clampf((_averted(way) if side > 0.0 else 1.5) + swerve - dials[YAW], -1.3, 1.3), by)
	if side < 0.0:
		# Whatever that hand was busy with has to wait.
		dials[HOLD] *= 1.0 - by
		dials[OPEN] = maxf(dials[OPEN], by)
	else:
		palm = maxf(palm, by)
	shown = 1.2
	begs = by
	_wants = 0.0


# Which way his chest looks while the near arm calls. Straight up it's always away from us, or that arm would hide his face.
func _averted(way: Vector2) -> float:
	return lerpf(averts, minf(averts, -0.85), smoothstep(0.4, 0.9, way.y))


# How he holds out against it when he stands still: away from the sword, with a heel in the ground and the other fist behind
# him. "jolt" is 1 when it comes loose all at once.
func hold_out(way: Vector2, strain: float, jolt: float) -> void:
	var level := maxf(0.0, way.x)
	hips(-0.15 * level - 0.07 * jolt + 0.010 * strain * sin(clock * 47.0), _by_leg(0.585 + 0.06 * maxf(0.0, way.y)), -0.28 * level - 0.16 * jolt, -0.10)
	near_foot(-0.30, 0, 0.10, 0.10)
	far_foot(0.36, 0.02, -0.06, -0.45)
	torso(-0.08 - 0.14 * jolt)
	if armed < 0.5:
		_ease(OFF_X, Vector3(-0.28, -0.20, -0.16), Vector3(-1, -0.3, -0.6), 1.0)
		dials[OPEN] = 0.0


# And there it is. "t" is how many seconds ago it hit his palm, and "to" where it came from. It comes so hard that it drives the
# hand back to his shoulder and the elbow out behind him, still on the line it flew, and throws him back. That's how he stays for a
# moment, and then he has it.
func seize(t: float, to: Vector2, footing: Footing) -> void:
	var by := 1.0 - smoothstep(0.13, 0.30, t)
	var driven := 1.0 - exp(-50.0 * t)
	var way := to.normalized()
	var side := -1.0 if _pair or magnet else 1.0
	if footing == Footing.STANDING:
		# That starts from how he stood there and called it.
		var was := dials.duplicate()
		hold_out(way, 1.0, 0.0)
		var held := dials.duplicate()
		stagger(way, driven)
		var still := exp(-25.0 * t)
		for i: int in DIALS:
			dials[i] = lerpf(was[i], lerpf(dials[i], held[i], still), by)
	else:
		dials[LEAN] -= (0.10 + 0.26 * driven) * way.x * by
	if _pair:
		dials[HOLD] *= 1.0 - by
	var out := onward(Vector3(way.x, way.y, 0.22 * side)).normalized() * (arm + fore)
	# So near the shoulder the hand leaves the elbow nowhere to go but straight back.
	var home := onward(Vector3(way.x, way.y, 0)) * 0.08 + Vector3(0, -0.09 * absf(way.x), 0.10 * side)
	var behind := onward(Vector3(-way.x, -way.y, 0)) + Vector3(0, -0.25, 0.25 * side)
	_ease(OFF_X if side < 0.0 else GUN_X, inside(out.lerp(home, driven)), inside(behind), by)
	_point(inside(onward(Vector3(way.x, way.y, 0.10))), by, TWIN_X if _pair else BLADE_X)
	var chest := lerpf((1.5 if side < 0.0 else _averted(way)) + swerve, 0.4 if side < 0.0 else 1.1, driven)
	dials[TWIST] = lerpf(dials[TWIST], clampf(chest - dials[YAW], -1.3, 1.3), by)
	dials[NOD] = lerpf(dials[NOD], -0.40 * atan2(way.y, absf(way.x)), by)
	dials[GAZE] = lerpf(dials[GAZE], 0.55, by)
	_wants = 0.0
	if by > 0.4:
		mouth = GRIN
		brows = Vector2.ONE * 0.008


# How it knocks him back when he stands still.
func stagger(way: Vector2, back: float) -> void:
	var level := maxf(0.0, way.x)
	hips(-0.05 - 0.12 * level * back, _by_leg(0.61 - 0.05 * back), -0.32 * level * back, 0.45)
	near_foot(-0.36, 0, 0.10, 0.20)
	far_foot(0.24, 0.07 * back, -0.06, -0.35 * back)
	torso(-0.16 * back)


# The middle of the hand that calls.
func called_to() -> Vector3:
	var far := armed > 0.5 or magnet
	var open := FANNED if magnet or not far else SPREAD + 1
	return bones[open if begs > 0.3 else OFF_HAND if far else HAND] * grasp


# Flat on his back and seeing stars. Now and then a leg twitches. The sword, if he still has it, lies on the ground above his
# head. "up" is how far he has got up again: first he sits, and then his legs remember what they're for.
func daze(t: float, up := 0.0) -> void:
	var twitch := maxf(0.0, sin(t * 5.0) - 0.75) * 0.5
	var bounce := 0.15 * exp(-8.0 * t) * absf(sin(t * 15.0))
	hips(0.16, 0.085 + bounce, -1.52 - bounce, 0.55)
	near_foot(0.80, 0.03 + twitch + bounce, 0.16, -1.15)
	far_foot(0.52, bounce, -0.10, 0.0)
	torso(-0.02, 0.10)
	head(-1.42, 0.75, 0.22 * sin(t * 2.4))
	gun(Vector3(-0.34, -0.04, 0.12), Vector3(-0.2, 0.2, 1))
	off(Vector3(0.22, 0.05, -0.24), Vector3(0, 0.4, -1))
	_point(Vector3(-1.0, 0.05, 0.25))
	dials[OPEN] = 1.0
	mouth = YELL if sin(t * 2.4) > 0.3 else FLAT
	brows = Vector2(0.007, -0.003)
	drowsy = 0.55
	laid = 1.0 - up
	if up <= 0.0:
		return
	var flat := dials.duplicate()
	hips(-0.06, _by_leg(0.40), 0.30, 0.45)
	near_foot(0.20, 0, 0.10)
	far_foot(-0.12, 0, -0.08, 0.5)
	torso(0.30, 0.12)
	head(0.10, 0.45)
	gun(Vector3(0.16, -0.25, 0.10), Vector3(-0.6, -0.5, 0.7))
	off(Vector3(0.24, -0.26, -0.06), Vector3(-0.5, -0.5, -0.7))
	_point(Vector3(0.8, 0.7, 0.2))
	for i: int in DIALS:
		dials[i] = lerpf(flat[i], dials[i], smoothstep(0.0, 1.0, up))


# His hands as far back and his feet as far forward as they go, both far apart, and his face to whoever is watching. How flat all
# that is, is up to pancake.gd.
func pancake() -> void:
	hips(0.0, stands * 0.45, 0.0, 0.5 * PI)
	near_foot(-0.34, 0, 0.26)
	far_foot(0.34, 0, 0.26)
	dials[TOES] = 0.5 * PI
	dials[SPLAY] = 1.5
	torso(0.0)
	head(0.0, 0.5 * PI)
	arms(Vector3(-0.29, 0.02, -0.26), Vector3.UP, Vector3(0.29, 0.02, -0.26), 1.0, Vector3(-0.2, 1, 0), Vector3(0.2, 1, 0), 0.0)
	palm = 1.0
	mouth = YELL
	brows = Vector2.ONE * 0.010


# --- What's left of him drags itself along ------------------------------------------------------


# Lying on his belly with his front up that far, what's up for him is ahead, and what's in front of him is the ground.
func _prone(ahead: float, up: float, side: float) -> Vector3:
	return Vector3(ahead * sin(rears) - up * cos(rears), ahead * cos(rears) + up * sin(rears), side)


# What's below his waist doesn't show any more, but his coat still asks where it is.
func _sprawl() -> void:
	hips(0.0, stands, leans, 0.0)
	near_foot(-strides, 0, 0.090)
	far_foot(strides, 0, -0.060)
	dials[TOES] = 0.30
	dials[SPLAY] = 0.45


# An arm that does every pull: how far ahead of his shoulder the hand is, and how high. It reaches out until "hauls" says that he's
# getting somewhere, and then the ground holds it.
func _heave(front: float, back: float, lifts: float, ground: float) -> Vector2:
	var at := fposmod(stroke, 1.0)
	if at < hauls.y:
		return Vector2(lerpf(back, front, smoothstep(0.0, 1.0, at / hauls.y)), ground + lifts * sin(PI * at / hauls.y))
	return Vector2(lerpf(front, back, smoothstep(hauls.y, hauls.z, at)), ground)


# The same for arms that take turns. "late" is how many pulls this one is behind.
func _paddle(late: float, front: float, back: float, lifts: float, ground: float) -> Vector2:
	var at := fposmod(stroke + late, 2.0)
	if at < 1.0:
		return Vector2(lerpf(front, back, smoothstep(hauls.y, hauls.z, at)), ground)
	return Vector2(lerpf(back, front, smoothstep(0.0, 1.0, at - 1.0)), ground + lifts * sin(PI * (at - 1.0)))


# Both hands while he pulls, and where they are once he lies still. If there's nothing under him any more, they row through the air.
func _lay_hands(hand: Vector3, free: Vector3, calm: Vector3, other: Vector3) -> void:
	var rows := clock * 22.0
	hand = calm.lerp(hand, hauling).lerp(Vector3(-0.05 + 0.20 * cos(rows), 0.26 + 0.12 * sin(rows), 0.14), flails)
	free = other.lerp(free, hauling).lerp(Vector3(-0.05 - 0.20 * cos(rows), 0.26 - 0.12 * sin(rows), -0.14), flails)
	arms(hand, along(Vector3(-0.35, -1, 0.1), 0.3), free, 1.0, _prone(-0.6, 0.2, 0.8), _prone(-0.6, 0.2, -0.8), 0.0)
	palm = 1.0
	shown = 0.9
	if flails > 0.5:
		mouth = YELL
		brows = Vector2.ONE * 0.012


# Jumped on: flat as an accordion until just before he can move again, and then he pops up. "up" is how far he has done that. As
# long as he's down the sword droops, so nobody takes him for somebody to be afraid of.
func squash(t: float, up := 0.0) -> void:
	var under := 1.0 - smoothstep(0.0, 0.8, up)
	stomp(0.0)
	hips(-0.03, stands - 0.10 - 0.05 * under, 0.0, 0.7)
	near_foot(0.30 * under + 0.12 * (1.0 - under), 0, 0.20)
	far_foot(-0.26 * under - 0.12 * (1.0 - under), 0, -0.16)
	torso(0.10 * under, 0.2)
	head(0.12 * under, 0.8, 0.10 * under * sin(t * 26.0))
	gun(Vector3(0.10, -0.10 - 0.10 * under, 0.34), Vector3(0, -0.6, 1))
	off(Vector3(0.12, -0.10, -0.32), Vector3(0, -0.6, -1))
	_point(Vector3(0.9, lerpf(0.35, -0.25, under), 0.3))
	dials[OPEN] = 1.0
	dials[STRETCH] = -under * smoothstep(0.0, 0.05, t) * (0.60 + 0.07 * sin(t * 26.0)) + 0.20 * smoothstep(0.6, 1.0, up)
	brows = Vector2.ONE * 0.010
	mouth = YELL if under > 0.0 else FLAT


# --- Acts ----------------------------------------------------------------------------------------

const SPRINT := [
	Vector4(0, 0.35, 0.02, -0.35), Vector4(0.12, 0.10, 0, 0), Vector4(0.30, -0.31, 0.02, 0.70),
	Vector4(0.42, -0.45, 0.21, 1.35), Vector4(0.62, -0.06, 0.31, 0.90), Vector4(0.82, 0.31, 0.20, -0.10),
]


func idle() -> void:
	var breath := sin(clock * 2.6)
	var low := 1.0 - _has
	hips(0.0, stands + 0.006 * breath - low * (0.045 - 0.014 * absf(sin(clock * 7.0))), leans + 0.05 * low, 0.50)
	near_foot(-strides * (0.95 + 0.25 * low), 0, 0.095)
	far_foot(strides * (1.0 + 0.2 * low), 0, -0.080)
	dials[TOES] = 0.38
	torso(0.04 + 0.015 * breath, 0.12)
	head(0.02 - aim.angle() * 0.45, 0.42)
	arms(Vector3(0.17, -0.19, 0.07), along(Vector3(0.30, 1, 0.05)), Vector3(0.05, -0.31, -0.10))


func run() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var beat := cos(TAU * stride * way)
	hips(0.02, crouches + 0.026 * cos(2.0 * TAU * (stride * way - 0.44)), rushes if way > 0.0 else -0.08, 0.26 - 0.16 * beat)
	pace(SPRINT, stride * way, 0.055, -0.055, 1.0 if way > 0.0 else 0.75)
	torso(0.06, 0.20 * beat)
	head(-0.04 - aim.angle() * 0.40, 0.36)
	arms(Vector3(-0.20, -0.20 + 0.03 * beat, 0.09), Vector3(-1.0, 0.28 - 0.10 * beat, 0.12), Vector3(0.16, -0.16, -0.06), 0.0, Vector3(-0.8, -0.5, 0.5), Vector3(-0.6, -0.8, -0.4), 0.0)
	var far := swing(-0.10 + 0.80 * beat, 1.40, -0.12, -0.10)
	off(far[0], far[1])
	_pump(beat)


func leap() -> void:
	var up := clampf(rise / 22.0, 0, 1)
	hips(0.0, _by_leg(0.615), 0.12, 0.32)
	near_foot(0.18, lerpf(0.26, 0.37, up), 0.080, 0.35)
	far_foot(-0.22, lerpf(0.02, 0.08, up), -0.070, 1.10)
	torso(-0.08, 0.18)
	head(-0.14 - aim.angle() * 0.40, 0.40)
	arms(Vector3(-0.09, 0.21, 0.12), along(Vector3(-0.35, 1, 0.1), 0.35), Vector3(0.24, 0.05, -0.10), 0.0, Vector3(-0.8, 0.2, 0.6))
	mouth = GRIN


func fall() -> void:
	var step := sin(clock * 9.0) * 0.04
	hips(0.0, _by_leg(0.640), -0.04, 0.38)
	near_foot(-0.15, 0.05 + step, 0.080, 0.95)
	far_foot(0.20, 0.22 - step, -0.070, 0.55)
	torso(0.02, 0.15)
	head(0.16 - aim.angle() * 0.40, 0.42)
	arms(Vector3(-0.02, 0.26, 0.15), along(Vector3(-0.45, 1, 0.1), 0.35), Vector3(0.14, 0.22 + step, -0.16), 1.0, Vector3(-0.6, 0.2, 1), Vector3(-0.2, 0.2, -1))


func flip() -> void:
	# Head over heels round his own belt, with the blade held out so that it draws a ring.
	var t := clampf(since / 0.34, 0, 1)
	var ball := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.75, 1.0, t))
	dials[SPIN] = TAU * smoothstep(0.0, 1.0, t)
	hips(-0.06 * ball, _by_leg(lerpf(0.62, 0.52, ball)), 0.10 + 0.50 * ball, 0.25)
	near_foot(0.12, lerpf(0.20, 0.33, ball), 0.070, 0.7)
	far_foot(0.02, lerpf(0.10, 0.27, ball), -0.070, 1.0)
	torso(0.30 * ball, 0.12)
	head(0.35 * ball, 0.35)
	arms(Vector3(0.20, -0.18, 0.13), Vector3(1.0, -0.35, 0.15), Vector3(0.22, -0.20, -0.10), 0.0, Vector3(-0.6, -0.8, 0.5), Vector3(-0.6, -0.8, -0.5), 0.0)
	mouth = GRIN


# Nobody falls off a wall by looking at it, so he's turned to it with a hand and his boots, and to everybody else with his eyes
# and his sword. For a slash or a throw he has the rock at his back, and a hand and a boot on it.
func cling() -> void:
	skids = clampf(-rise / SINKS, 0.0, 2.5)
	var wall := (ROCK - ankle) * grip
	if grip > 0.0:
		_holds(wall)
		_lands_on(since)
	else:
		backed = 1.0
		_backed(wall)


# How he gets there: his hand has the rock at once, at the end of a long arm, and the rest of him swings in after it and gives a
# little.
func _lands_on(t: float) -> void:
	var late := 1.0 - smoothstep(0.03, 0.20, t)
	var gives := sin(PI * clampf((t - 0.08) / 0.14, 0.0, 1.0))
	dials[HIP_X] += 0.05 * gives - 0.10 * late
	dials[HIP_Y] -= 0.10 * late + 0.08 * gives
	dials[LEAN] += 0.35 * late
	dials[NEAR_X] -= 0.34 * late * (1.0 - absf(dials[ASTRIDE]))
	dials[NEAR_Y] += 0.05 * late
	dials[FAR_X] -= 0.22 * late


# A boot with somebody's weight on it: it catches on the rock, stays there while he sinks past it, and slips after him.
func _catches(at: float) -> float:
	var t := fposmod(clock * 8.0 + at, 1.0)
	return 0.17 * minf(skids, 1.5) * (t / 0.7 if t < 0.7 else (1.0 - t) / 0.3)


# How surely a hand and a boot keep him on the wall at his back. He lets go to throw himself at somebody.
func _anchored() -> float:
	return 0.0 if _pair or _double or _giant else backed * (1.0 - smoothstep(0.08, 0.30, nearer.length()))


# He let go of the rock this many seconds ago. From the first picture on there's sky between it and all of him: he goes over
# backward, runs on in the air, and the hand that held him flies up behind him, wide open.
func lose(t: float) -> void:
	var by := 1.0 - smoothstep(0.20, 0.28, t)
	var on := smoothstep(0.0, 0.17, t)
	var round := lerpf(1.95, 2.75, smoothstep(-0.03, 0.09, t)) + 0.16 * sin(t * 46.0)
	var step := Vector2.from_angle(0.3 + t * TAU / 0.22)
	var was := dials.duplicate()
	var middle := lerpf(-0.25, -0.29, on)
	hips(middle, _by_leg(0.66), lerpf(-0.22, -0.40, on), 0.95)
	near_foot(middle + 0.04 + 0.20 * step.x, _by_leg(0.09) + 0.10 * step.y, 0.090, -0.75 - 0.45 * step.x)
	far_foot(middle + 0.04 - 0.20 * step.x, _by_leg(0.09) - 0.10 * step.y, -0.060, -0.75 + 0.45 * step.x)
	torso(-0.15, 0.10)
	head(-0.10, 2.2)
	off(Vector3(cos(round), sin(round), -0.2).normalized() * (arm + fore) * 0.97, Vector3(sin(round), -cos(round), -0.3))
	dials[HOLD] = 0.0
	dials[OPEN] = 1.0
	for i: int in DIALS:
		dials[i] = lerpf(was[i], dials[i], by)
	if by > 0.4:
		mouth = YELL


# One hand has the rock and the other one has the sword. How the rest of him hangs there is everybody's own business.
func _holds(_wall: float) -> void:
	pass


# The same with the rock at his back, for a slash or a throw. That hand stays exactly where it was.
func _backed(_wall: float) -> void:
	pass


# And what gives way when he draws back there for all he has, from 0 to 1.
func _sags(_more: float) -> void:
	pass


# How rock shakes whatever is slowing him down on it.
func _scrapes(at: float) -> float:
	return 0.012 * sin(clock * 70.0 + at)


# Pushing off, with that boot still on the rock in the first picture.
func kick() -> void:
	hips(0.02, _by_leg(0.610), 0.50, 0.20)
	near_foot(-_off_the_rock(), lerpf(0.26, 0.12, minf(since / 0.2, 1.0)), 0.060, 1.35)
	far_foot(0.24, 0.40, -0.050, 1.0)
	torso(-0.05, 0.10)
	head(-0.12 - aim.angle() * 0.40, 0.40)
	arms(Vector3(0.24, 0.12, 0.10), along(Vector3(1.0, 0.5, 0.1)), Vector3(-0.24, -0.02, -0.14), 1.0, Vector3(-0.3, -0.8, 0.6), Vector3(-0.8, -0.3, -0.5))
	mouth = GRIN


# How far behind him the rock is by now, up to where his leg ends.
func _off_the_rock() -> float:
	return minf(0.30 + 9.8 * since, 0.64)


func dash() -> void:
	# After his own open hand like a man who has seen a sale.
	var flutter := sin(clock * 34.0) * 0.02
	dials[STRETCH] = 0.10 * exp(-since * 14.0)
	hips(0, 0, 0.08)
	torso(-0.10, -0.15, 0.10)
	head(-1.05, 0.50)
	var at := soar()
	near_foot(at.x - 0.14 + flutter, at.y - _by_leg(0.80), 0.060, 1.45)
	far_foot(at.x + 0.10 - flutter, at.y - _by_leg(0.62), -0.055, 1.30)
	swing_gun(-0.60, -0.10, 0.22)
	_point(Vector3(-0.35, -1.0, 0.10))
	mouth = YELL


func lunge() -> void:
	var at := lerpf(-0.50, -0.40, smoothstep(0.0, 0.12, since))
	hips(at, _by_leg(0.44), 0.34, 0.10)
	torso(0.08, 0.75)
	head(0.02, 0.50)
	near_foot(at - 0.58, 0.0, 0.070, 0.35)
	far_foot(at + 0.46, 0.0, -0.060)
	swing_gun(-0.9, 0.9, 0.25)
	_point(Vector3(-1.0, 0.45, 0.2))
	thrust()
	mouth = YELL
	scowl = 0.6


func tuck() -> void:
	hips(-0.06, _by_leg(0.52), 0.30, 0.35)
	stomp(-0.02)
	duck()
	torso(0.28, 0.15)
	head(0.25, 0.45)
	arms(Vector3(0.06, 0.26, 0.12), Vector3(0.25, 1, 0.1), Vector3(0.16, 0.18, -0.12), 0.0, Vector3(-0.5, 0.2, 1), Vector3(-0.2, 0.1, -1), 0.0)


func boots() -> void:
	var shake := sin(clock * 38.0) * 0.012
	hips(0, _by_leg(0.68), 0, 0.50)
	stomp(-0.09, shake)
	torso(-0.04, 0.30)
	head(0.32, 0.55)
	arms(Vector3(-0.06, 0.30, 0.20), Vector3(-0.35, 1, 0.1), Vector3(0.10, 0.30, -0.18), 1.0, Vector3(-0.3, 0.1, 1), Vector3(0, 0.1, -1), 0.0)
	mouth = YELL


func perch() -> void:
	var up := bounce()
	hips(-0.05, _by_leg(lerpf(0.42, 0.60, up)), lerpf(0.45, -0.04, up), 0.45)
	torso(lerpf(0.40, -0.12, up), 0.25)
	head(lerpf(0.40, -0.18, up), 0.55)
	arms(Vector3(lerpf(0.10, -0.05, up), lerpf(-0.10, 0.31, up), 0.14), Vector3(-0.15, 1, 0.1), Vector3(0.12, lerpf(-0.10, 0.27, up), -0.18), 1.0, Vector3(-0.6, -0.2, 1), Vector3(-0.2, -0.2, -1), 0.0)
	mouth = GRIN


func kneel() -> void:
	var alas := smoothstep(0.08, 0.20, since)
	hips(-0.06, _by_leg(0.37), 0.12, 0.35)
	near_foot(-0.50, 0, 0.09, 1.35)
	far_foot(0.28, 0, -0.08, 0)
	slump()
	torso(lerpf(0.10, 0.34, alas), 0.22)
	head(lerpf(0.0, 0.60, alas), 0.45)
	arms(Vector3(0.22, -0.20, 0.08), Vector3(0.75, 0.55, 0.1), Vector3(0.20, lerpf(-0.05, -0.27, alas), -0.08), 1.0, Vector3(-0.5, -1, 0.4), Vector3(-0.5, -1, -0.4), 0.0)
	brows = Vector2.ONE * 0.006 * alas


func slide() -> void:
	# Into home base, with one leg ahead.
	var way := 1.0 if speed >= 0 else -1.0
	hips(-0.10 * way, 0.235, -0.62 * way, 0.30)
	if way < 0:
		dials[TOES] = PI
	near_foot(0.02 * way, 0.0, 0.110, 0.1)
	far_foot(0.52 * way, 0.03, -0.080, -0.45 * way)
	torso(0.24 * way, 0.10)
	head(0.02 - aim.angle() * 0.40, 0.42)
	arms(Vector3(-0.10, 0.20, 0.14), along(Vector3(-0.6, 1, 0.1), 0.35), Vector3(-0.22, -0.20, -0.14), 1.0, Vector3(-0.8, 0, 0.6), Vector3(-0.6, 0, -0.6))
	mouth = GRIN


func drop() -> void:
	hips(0.0, _by_leg(0.665), 0.02, 0.35)
	near_foot(-0.04, -0.03, 0.050, 1.30)
	far_foot(0.05, 0.02, -0.050, 1.20)
	torso(0.0, 0.12)
	head(0.30 - aim.angle() * 0.30, 0.42)
	arms(Vector3(-0.03, 0.35, 0.10), Vector3(-0.10, 1, 0.05), Vector3(0.05, 0.34, -0.12), 1.0, Vector3(-0.6, 0, 1), Vector3(-0.2, 0, -1))
	mouth = YELL


func launch() -> void:
	hips(0.0, _by_leg(0.600), 0.02, 0.35)
	near_foot(-0.08, -0.15, 0.060, 1.5)
	far_foot(0.15, 0.26, -0.060, 1.1)
	torso(-0.10, 0.12)
	head(-0.35 - aim.angle() * 0.30, 0.42)
	arms(Vector3(0.05, 0.35, 0.10), Vector3(0.12, 1, 0.05), Vector3(-0.10, -0.32, -0.14), 1.0)
	dials[STRETCH] = 0.10
	mouth = GRIN


func land() -> void:
	var press := exp(-since * 10.0) * thud
	hips(-0.02, lerpf(stands - 0.03, _by_leg(0.42), press), leans + 0.24 * press, 0.45)
	near_foot(-strides - 0.08 * press, 0.0, 0.100, 0.15 * press)
	far_foot(strides + 0.06 * press, 0.0, -0.085)
	dials[TOES] = 0.35
	torso(0.05 + 0.22 * press, 0.12)
	head(0.02 - 0.10 * press - aim.angle() * 0.40, 0.42)
	arms(Vector3(0.10, -0.22 + 0.16 * press, 0.12), along(Vector3(0.10, 1, 0.1)), Vector3(0.10, -0.26 + 0.14 * press, -0.18), 1.0 * press)


func hurt() -> void:
	hips(-0.05, _by_leg(0.600), -0.45, 0.35)
	near_foot(0.10, 0.06, 0.070, 0.4)
	far_foot(0.38, 0.26, -0.060, -0.2)
	torso(0.45, 0.35)
	head(-0.45, 0.45)
	# With shoulders as high and wide as some have, that arm would be right across the face.
	swing_gun(1.7 if shoulder.z < BROAD else 1.05, 0.6, 0.4)
	swing_off(-1.7, 0.4, 0.45)
	_point(Vector3(0.5, 1, 0.2))
	mouth = YELL
	brows = Vector2.ONE * 0.009


func flung() -> void:
	# Wheeling over backward. Every arm and leg grabs for something of its own.
	var beat := clock * 15.0
	wheel(-1.5)
	hips(0.0, 0.59, 0.0, 1.05)
	dials[TOES] = 1.0
	dials[SPLAY] = 0.5
	dials[FLARE] = 0.7
	legs(-0.70 + 0.28 * sin(beat), 0.70 + 0.28 * sin(beat * 1.1 + 2.0), Vector2.ONE * _by_leg(0.68), 0.0)
	dials[NEAR_PITCH] = 0.0
	dials[FAR_PITCH] = 0.0
	torso(0.0, 0.1)
	head(-0.10, 1.0, 0.25 * sin(clock * 8.5))
	swing_gun(-2.1 + 0.45 * sin(beat * 0.9 + 1.0), -0.15, 0.2)
	swing_off(2.2 + 0.45 * sin(beat * 1.05), 0.15, 0.2)
	_point(Vector3(-0.6, 1, 0.1))
	dials[OPEN] = 1.0
	mouth = YELL
	brows = Vector2.ONE * 0.010


# The canyon lands on its back and throws them up. The bang tears everybody's arms and legs out alike, and then each does a
# trick of his own, so that anybody can tell them apart in the air: a long backflip, two rolls in a ball, a belly flop that
# he swims his way out of, and a pirouette.
func trick(way: int) -> void:
	var t := airtime
	var before := dials.duplicate()
	flung()
	var torn := dials
	dials = before
	# What they all come out of it with: feet first, and ready to land.
	drop()
	mouth = GRIN
	var held := 1.0 - smoothstep(0.74, 0.98, t)
	match way:
		0: _arch(t, held)
		1: _ball(t, held)
		2: _flop(t)
		3: _twirl(t, held)
	var own := smoothstep(0.06, 0.22, t)
	for i: int in DIALS:
		if i != SPIN and i != TWIRL:
			dials[i] = lerpf(torn[i], dials[i], own)


# How much of his turn is over by now, from 0 to 1. It waits for the snap, is soon at its fastest and runs out in the air.
func _whirled(t: float) -> float:
	return smoothstep(0.0, 1.0, pow(clampf((t - 0.05) / 0.87, 0.0, 1.0), 0.7))


# Over backward, as long as he can make himself, with the sword at the far end.
func _arch(t: float, by: float) -> void:
	dials[SPIN] = -TAU * _whirled(t)
	dials[LEAN] = lerpf(dials[LEAN], -0.16, by)
	legs(-0.42 * by, -0.12 * by, Vector2(_by_leg(0.70), _by_leg(0.66)), lerpf(0.6, 1.35, by))
	torso(-0.42 * by, 0.10)
	head(-0.60 * by, 0.40)
	swing_gun(lerpf(2.6, 3.35, by), 0.05, 0.15)
	swing_off(lerpf(2.4, 3.10, by), 0.05, 0.25)
	_point(Vector3(-0.20, 1, 0.08))
	dials[OPEN] = 1.0


# Twice forward, rolled up, with the blade sticking out so that it draws a ring round him.
func _ball(t: float, by: float) -> void:
	dials[SPIN] = 2.0 * TAU * _whirled(t)
	hips(-0.08 * by, _by_leg(lerpf(0.64, 0.50, by)), 0.62 * by, 0.25)
	near_foot(lerpf(-0.04, 0.16, by), lerpf(0.0, 0.40, by), 0.080, lerpf(1.2, 0.5, by))
	far_foot(lerpf(0.05, 0.06, by), lerpf(0.02, 0.34, by), -0.080, lerpf(1.2, 0.8, by))
	torso(0.42 * by, 0.12)
	head(0.50 * by, 0.35)
	gun(Vector3(0.20, -0.16, 0.14).lerp(Vector3(-0.03, 0.35, 0.10), 1.0 - by), Vector3(-0.6, -0.8, 0.5))
	off(Vector3(0.24, -0.24, -0.08).lerp(Vector3(0.05, 0.34, -0.12), 1.0 - by), Vector3(-0.6, -0.8, -0.5))
	_point(Vector3(1.0, -0.30, 0.15).lerp(Vector3(-0.10, 1, 0.05), 1.0 - by))


# Flat on his belly on nothing at all, and that isn't what he had in mind.
func _flop(t: float) -> void:
	var by := (1.0 - exp(-14.0 * t)) * (1.0 - smoothstep(0.62, 0.94, t))
	var beat := clock * 24.0
	dials[SPIN] = 1.42 * by
	hips(0.0, _by_leg(0.60), -0.22 * by, lerpf(0.35, 0.80, by))
	legs(lerpf(0.05, -0.55, by) + 0.30 * by * sin(beat), lerpf(-0.05, 0.15, by) - 0.30 * by * sin(beat), Vector2.ONE * _by_leg(0.64), 0.9)
	torso(-0.30 * by, 0.10)
	head(-0.75 * by, lerpf(0.42, 0.95, by))
	swing_gun(2.55 + 0.50 * by * sin(beat * 0.9), 0.25, 0.40)
	swing_off(lerpf(2.55, 1.25, by) + 0.55 * by * cos(beat * 0.9), 0.35, 0.45)
	_point(Vector3(lerpf(-0.10, 0.45, by), 1, 0.10))
	dials[FLARE] = 0.6 * by
	dials[OPEN] = 1.0
	mouth = YELL
	brows = Vector2.ONE * 0.010


# Bolt upright, one knee up, and round twice with both arms out.
func _twirl(t: float, by: float) -> void:
	dials[TWIRL] = 2.0 * TAU * _whirled(t)
	hips(0.0, _by_leg(0.66), 0.0, lerpf(0.35, 0.0, by))
	near_foot(lerpf(-0.04, 0.16, by), lerpf(0.0, 0.34, by), lerpf(0.060, 0.150, by), lerpf(1.2, 0.9, by))
	far_foot(0.0, -0.05 * by, -0.040, 1.35)
	torso(-0.06 * by, 0.0)
	head(-0.12 * by, lerpf(0.42, 0.0, by))
	gun(Vector3(-0.03, 0.35, 0.10).lerp(Vector3(0.04, 0.02, 0.38), by), Vector3(-0.6, -0.6, 0.6))
	off(Vector3(0.05, 0.34, -0.12).lerp(Vector3(0.04, 0.02, -0.38), by), Vector3(-0.6, -0.6, -0.6))
	_point(Vector3(-0.10, 1, 0.05).lerp(Vector3(0.05, 0.10, 1.0), by))
	dials[FLARE] = by
	dials[OPEN] = 1.0


func hang() -> void:
	var drift := sin(clock * 2.2)
	hips(0.0, _by_leg(0.62) + 0.02 * drift, 0.10, 0.45)
	near_foot(-0.14, 0.04 + 0.02 * drift, 0.080, 1.1)
	far_foot(0.14, 0.18 - 0.02 * drift, -0.070, 0.8)
	torso(-0.04, 0.12)
	head(-0.05 - aim.angle() * 0.40, 0.45)
	arms(Vector3(0.17, -0.12, 0.10), along(Vector3(0.35, 1, 0.05)), Vector3(0.12, -0.14, -0.20), 1.0)


# Once the columns stand, the winner boasts for this long before he says his one word (sound.gd: LANDING + PROUD_WAIT).
const SPEECH := 0.79


func win() -> void:
	# The sword up again and again, on tiptoe each time.
	var beat := 0.5 - 0.5 * cos(clock * 7.0)
	hips(0.0, stands - 0.03 + 0.045 * beat, -0.06, 0.60)
	near_foot(-strides * 1.2, 0, 0.110, 0.35 * beat)
	far_foot(strides * 1.1, 0, -0.095, 0.30 * beat)
	dials[TOES] = 0.45
	torso(-0.08, 0.12)
	head(-0.22, 0.62)
	arms(Vector3(-0.04, 0.24 + 0.13 * beat, 0.16), Vector3(-0.10, 1, 0.05), Vector3(0.02, -0.16, -0.24), 0.0, Vector3(-0.3, 0, 1), Vector3(-0.3, 0.2, -1), 0.0)
	mouth = GRIN
	brows = Vector2.ONE * 0.005


func boast() -> void:
	win()


func sulk() -> void:
	# Hanging everything there is to hang.
	var breath := sin(clock * 1.5)
	hips(-0.02, stands - 0.03 + 0.006 * breath, 0.10, 0.55)
	near_foot(-0.10, 0, 0.085)
	far_foot(0.09, 0, -0.080)
	dials[TOES] = 0.40
	torso(0.42, 0.10)
	head(0.62 + 0.03 * breath, 0.60, 0.12)
	arms(Vector3(0.08, -0.36, 0.05), Vector3(0.7, -0.6, 0.1), Vector3(0.10, -0.36, -0.05), 0.0, Vector3(-1, -0.3, 0.3), Vector3(-1, -0.3, -0.3), 0.0)
	brows = Vector2(-0.002, 0.004)
	scowl = -0.35
	drowsy = 0.35
