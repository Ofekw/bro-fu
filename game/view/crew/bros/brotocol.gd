extends "res://game/view/crew/bro.gd"

# Officer Brotocol. Half of him is a machine and the other half is a mustache. There's a rule for everything, he knows them
# all, and right now you're parked on one. He doesn't run, he rolls. He doesn't swing, he clicks. The donut isn't regulation.

const TICKET := 22
const DONUT := 26
const BITTEN := 27
const ROLLER := 28
const CURL := 30
const STUB := 32
const BASE := 33

const PLATE := [Color("f3f7ff"), Color("d0daf0"), Color("97a5d2")]
const GLOVE := [Color("ffffff"), Color("e6ebf9"), Color("a8b3dc")]
const NAVY := [Color("3a5a9c"), Color("22386e"), Color("141f48")]
const SEAM := [Color("b4bddc"), Color("98a3cc"), Color("6c78ac")]
const DARK := [Color("16204a"), Color("101838"), Color("0a0f28")]
const SKIN := [Color("ffe4c8"), Color("f9c89c"), Color("d2966e")]
const NECK := [Color("f0b080"), Color("d98e5c"), Color("a4623a")]
const SNOUT := [Color("ffa2d0"), Color("f264a8"), Color("bf4c82")]
const WHISKER := [Color("e08a38"), Color("b45e1e"), Color("783a16")]
const HAIR := [Color("a85a24"), Color("7e3e18"), Color("4e2612")]
const VISOR := [Color("3ce6ff"), Color("10c6f8"), Color("0a8ad8")]
const SHINE := [Color("ffffff"), Color("dcfbff"), Color("a8ecff")]
const RED := [Color("ff6a5e"), Color("f0203a"), Color("a80c3c")]
const BLUE := [Color("4c86ff"), Color("2452f0"), Color("1834b4")]
const METAL := [Color("a4b0d0"), Color("626f9c"), Color("364068")]
const GOLD := [Color("ffe860"), Color("fcc42c"), Color("cf7c1c")]
const STRIPE := [Color("c8e6ff"), Color("8fc0f0"), Color("5a86c8")]
const TYRE := [Color("434968"), Color("262a42"), Color("14152c")]
const PAPER := [Color("ffffff"), Color("f4f6fc"), Color("bcc4e2")]
const PRINT := [Color("5a78c8"), Color("3c58a8"), Color("283c7c")]
const ICING := [Color("ff8ac8"), Color("f45aa8"), Color("b43a8c")]
const DOUGH := [Color("f6c06a"), Color("dc9440"), Color("96592a")]
const CRUMB := [Color("ffe9b0"), Color("fbd488"), Color("c89450")]
const SPRINKLES := [Color("fff6d8"), Color("7af0ff"), Color("ffe23c"), Color("8a5cff")]

# How wide the ticket is, how long each link of it, and how many there are.
const SLIP := 0.040
const LINK := 0.17
const LINKS := 4
# How long it gets while he fights, and while he only stands there. All of it comes out when he's really cross.
const SHORT := 0.22
const LONG := 0.42
const TREAD := 0.072
const AXLE := Vector3(-0.116, 0.002, 0)
# The middle of the donut's ring and how thick that is.
const RING := 0.062
const TUBE := 0.030
# Where his hand is, as seen from his head, when he takes a bite.
const SNACK := Vector3(0.204, -0.160, -0.032)


# Paper that comes out of a slot. The end that hangs down is the oldest, so the links next to the slot wait in there.
class Strip:
	extends "res://game/view/crew/physique.gd".Trail
	var printed := 0.0
	var gust := Vector3.ZERO
	# Which way it falls.
	var down := Vector3.DOWN
	var _before := 0.0

	func _init(bone: int, links: int, rider: int, point: Vector3, direction: Vector3, length: float) -> void:
		super(bone, links, rider, point, direction, length)
		printed = links * length

	# How much of one link is out.
	func much(i: int) -> float:
		return clampf(printed - link * (spots.size() - 2 - i), 0.0, link)

	func step(anchor: Vector3, out: Vector3, shift: Vector3, wind: Vector3, _clock: float, dt: float, _taut := 0.0) -> void:
		var last := spots.size() - 1
		var pulled_in := printed < _before
		_before = printed
		spots[0] = anchor
		_was[0] = anchor
		for i: int in range(1, last + 1):
			var from := _was[i] - shift
			var now := spots[i] - shift
			var push := (wind + gust - (now - from) / dt) * drag + down * weight
			_was[i] = now
			spots[i] = now + (now - from) + push * dt * dt
		for turn: int in 4:
			for i: int in last:
				var line := spots[i + 1] - spots[i]
				var far := maxf(line.length(), 0.0001)
				var fix := line * ((far - much(i)) / far)
				if i == 0 or much(i - 1) < 0.001:
					spots[i + 1] -= fix
				else:
					spots[i] += fix * 0.5
					spots[i + 1] -= fix * 0.5
		var hold := 1.0 - exp(-stiff * dt)
		var way := out
		for i: int in last:
			var long := much(i)
			if long < 0.001:
				spots[i + 1] = spots[i]
				continue
			if stiff:
				var line := (spots[i + 1] - spots[i]).normalized()
				line = line.slerp(way, hold) if line.dot(way) > -0.95 else way
				spots[i + 1] = spots[i] + line * long
				way = line
		if pulled_in:
			_was = spots.duplicate()

	func cut(turned: Basis) -> Vector3:
		gust = Vector3.ZERO
		down = Vector3.DOWN
		return super(turned)


var _ticket: Strip
# How far the donut is on its way to the mouth, and whether an act wants it there.
var _fed := 0.0
var _full := false
# How long the donut still has a bite missing, and how long he's chewing on that.
var _eaten := 0.0
var _chewing := 0.0
# The siren: how often a second it turns by half, how far it has turned and how far it has slipped to one side.
var _rate := 2.2
var _beat := 0.0
var _spun := 0.0
var _askew := 0.0
var _rolled := 0.0
# How long the ticket should be, how long an act wants it, and the time since the last tick.
var _paper := 0.08
var _order := -1.0
var _due := 0.0
# Whether he has torn it off.
var _torn := false
# Whether he's in the middle of a jump.
var _aloft := false
# How far his feet point away from each other, and how far an act wants them to.
var _splay := 0.0
var _apart := 0.0
var _wag := Vector2.ZERO


func _init() -> void:
	mitt = GLOVE
	super()
	stands = 0.690
	leans = 0.0
	strides = 0.20
	gait = 2.6
	ankle = 0.070
	toe = 0.150
	heel = 0.122
	neck = Vector3(0, 0.240, 0)
	shoulder = Vector3(0, 0.126, 0.190)
	eye_at = Vector3(0.068, 0.121, 0.027)
	skull_cuts = [
		[-0.016, [Vector2(0.104, 0), Vector2(0.100, 0.034), Vector2(0.056, 0.050), Vector2(0.002, 0.053), Vector2(-0.036, 0.044), Vector2(-0.054, 0.022), Vector2(-0.056, 0)]],
		[-0.002, [Vector2(0.126, 0), Vector2(0.119, 0.040), Vector2(0.064, 0.062), Vector2(0.002, 0.067), Vector2(-0.046, 0.057), Vector2(-0.070, 0.028), Vector2(-0.074, 0)]],
		[0.052, [Vector2(0.108, 0), Vector2(0.100, 0.036), Vector2(0.060, 0.062), Vector2(0.004, 0.068), Vector2(-0.050, 0.060), Vector2(-0.080, 0.032), Vector2(-0.084, 0)]],
		[0.120, [Vector2(0.090, 0), Vector2(0.083, 0.034), Vector2(0.054, 0.061), Vector2(0.003, 0.067), Vector2(-0.052, 0.062), Vector2(-0.086, 0.034), Vector2(-0.092, 0)]],
	]
	_ticket = Strip.new(TICKET, LINKS, CHEST, Vector3(0.132, 0.040, 0), Vector3(0.12, -1, 0), LINK)
	_ticket.weight = 24.0
	_ticket.drag = 3.0
	_ticket.stiff = 3.0
	trails.append(_ticket)


# What he holds goes with the hand, or with the head once he has it between his teeth.
func pieces() -> PackedInt32Array:
	var owners := super()
	owners[DONUT] = SKULL if _fed > 0.5 else owners[OFF_HAND]
	owners[BITTEN] = owners[DONUT]
	owners[STUB] = owners[OFF_HAND]
	owners[ROLLER] = CALF
	owners[ROLLER + 1] = FAR_CALF
	for bone: int in [CURL, CURL + 1, BASE]:
		owners[bone] = SKULL
	return owners


# --- What he looks like --------------------------------------------------------------------------


func build_mesh() -> ArrayMesh:
	var kit := mould(1)
	_bodywork(kit)
	for far: int in 2:
		_leg_plates(kit, far)
		_arm_plates(kit, far)
	_open_hand(kit, SPREAD, GLOVE, -1.0, 1.35)
	_open_hand(kit, SPREAD + 1, GLOVE, 1.0, 1.35)
	_looks(kit)
	_siren(kit)
	_bake(kit)
	_papers(kit)
	stumps(kit, 0.054, 0.066, 0.046, 0.040, 0.060, 0.046)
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


# A box without an underside. At play size something this small is lit as one piece, and the sides of a closed one cancel out:
# that leaves it with no light at all.
static func _cover(kit: Facet, size: Vector3, taper := Vector2.ONE) -> void:
	var low := PackedVector2Array()
	var high := PackedVector2Array()
	for way: Vector2 in [Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(-0.5, -0.5)]:
		low.append(way * Vector2(size.x, size.z))
		high.append(low[-1] * taper)
	kit.skin([kit.outline(-size.y * 0.5, low), kit.outline(size.y * 0.5, high)], false)


# Large plates over a navy suit: the hips, a band round the ribs and the chest, with a star, a slot and a collar that stands up.
func _bodywork(kit: Facet) -> void:
	kit.paint(NAVY)
	kit.skin(_cuts(kit, [
		[HIPS, -0.030, 0.050, 0.056, 0.070], [HIPS, 0.030, 0.062, 0.064, 0.084],
		[WAIST, 0.010, 0.064, 0.064, 0.082], [CHEST, -0.020, 0.080, 0.074, 0.106],
	]), true, false)
	kit.paint(PLATE)
	kit.skin(_cuts(kit, [
		[HIPS, -0.096, 0.062, 0.050, 0.026], [HIPS, -0.052, 0.088, 0.078, 0.046],
		[HIPS, -0.002, 0.094, 0.088, 0.084], [HIPS, 0.032, 0.084, 0.080, 0.108],
	]))
	kit.skin(_cuts(kit, [[WAIST, 0.024, 0.084, 0.076, 0.108], [WAIST, 0.066, 0.104, 0.090, 0.138]]), false, false)
	kit.skin(_cuts(kit, [
		[CHEST, -0.024, 0.100, 0.086, 0.142], [CHEST, 0.018, 0.120, 0.098, 0.172],
		[CHEST, 0.098, 0.124, 0.104, 0.184], [CHEST, 0.140, 0.100, 0.096, 0.162], [CHEST, 0.162, 0.066, 0.068, 0.106],
	]))
	kit.paint(SEAM)
	_stroke(kit, Vector3(0.1140, 0.092, 0), Vector3(0.0925, 0.140, 0), Vector3.RIGHT, 0.006)
	kit.paint(NAVY)
	kit.skin([
		_rim(CHEST, [Vector3(0.076, 0.146, 0), Vector3(0.070, 0.150, 0.036), Vector3(0.048, 0.154, 0.070), Vector3(0, 0.156, 0.094), Vector3(-0.050, 0.156, 0.078), Vector3(-0.074, 0.156, 0.038), Vector3(-0.076, 0.156, 0)]),
		_rim(CHEST, [Vector3(0.068, 0.156, 0), Vector3(0.074, 0.176, 0.037), Vector3(0.050, 0.196, 0.066), Vector3(-0.002, 0.208, 0.078), Vector3(-0.048, 0.214, 0.066), Vector3(-0.070, 0.214, 0.033), Vector3(-0.074, 0.214, 0)]),
		_rim(CHEST, [Vector3(0.054, 0.150, 0), Vector3(0.061, 0.168, 0.030), Vector3(0.039, 0.188, 0.054), Vector3(-0.002, 0.200, 0.064), Vector3(-0.039, 0.206, 0.055), Vector3(-0.057, 0.206, 0.027), Vector3(-0.060, 0.206, 0)]),
	], false, false)
	kit.paint(NAVY, 0.35)
	for side: float in [1.0, -1.0]:
		kit.on(CHEST, Vector3(0.002, 0.156, 0.116 * side), Vector3(0.36 * side, 0, 0))
		kit.box(Vector3(0.156, 0.028, 0.062), Vector2(0.84, 0.9))
	kit.on(CHEST, Vector3(0.118, 0.048, 0), Vector3(0, 0, -PI / 2))
	_cover(kit, Vector3(0.042, 0.022, 0.128), Vector2(0.92, 0.97))
	kit.paint(DARK)
	kit.on(CHEST)
	_stroke(kit, Vector3(0.1305, 0.046, 0.053), Vector3(0.1305, 0.046, -0.053), Vector3.RIGHT, 0.018)
	# The star has a ridge down every point and a dark edge under it. Its points bend back towards his chest.
	kit.gloom = 0.0
	kit.on(CHEST, Vector3(0.119, 0.111, 0.091), Vector3(-0.42, PI / 2 - 0.30, 0))
	for under: int in 2:
		kit.paint(DARK if under else GOLD, 0.0 if under else 0.35)
		var star := PackedVector3Array()
		for i: int in 11:
			var point := i % 2 == 0
			var spot := Vector2.from_angle(PI / 2 + TAU * i / 10.0) * ((0.047 if point else 0.021) + (0.012 if point else 0.007) * under)
			star.append(Vector3(spot.x, spot.y, (-0.008 if point else -0.003) - 0.003 * under))
		for i: int in 10:
			kit.facet(Vector3(0, 0, -0.004 if under else 0.010), star[i], star[i + 1])
	kit.gloom = 1.0


# From the hip to the ground: white over navy, a kneecap, a big shin guard and a boot with a wheel behind its heel.
func _leg_plates(kit: Facet, far: int) -> void:
	var leg := THIGH + 4 * far
	kit.paint(NAVY)
	kit.skin(rows(kit, leg, [Vector4(-0.030, 0.036, 0.038, 0.034), Vector4(0.018, 0.066, 0.064, 0.058), Vector4(0.116, 0.070, 0.066, 0.060)], 8, PI / 8), true, false)
	kit.skin(rows(kit, leg, [Vector4(thigh - 0.100, 0.053, 0.050, 0.050)], 8, PI / 8)
		+ rows(kit, leg + 1, [Vector4(0, 0.054, 0.046, 0.050)], 8, PI / 8)
		+ rows(kit, leg + 2, [Vector4(0.085, 0.056, 0.052, 0.052)], 8, PI / 8), false, false)
	kit.skin(rows(kit, leg + 2, [Vector4(0.236, 0.050, 0.052, 0.050), Vector4(shin - 0.006, 0.048, 0.050, 0.047)], 8, PI / 8), false, false)
	kit.paint(PLATE)
	var plates := rows(kit, leg, [
		Vector4(0.058, 0.066, 0.062, 0.054), Vector4(0.092, 0.092, 0.086, 0.077),
		Vector4(0.176, 0.086, 0.078, 0.073), Vector4(0.244, 0.062, 0.058, 0.057),
	], 8, PI / 8)
	# High on the outside and low between the legs.
	for i: int in 2:
		for k: int in 8:
			plates[i].at[k].y += plates[i].at[k].z * (0.72 - 0.20 * i) * (1.0 - 2.0 * far)
	kit.skin(plates)
	kit.skin(rows(kit, leg + 2, [
		Vector4(0.060, 0.066, 0.056, 0.058), Vector4(0.094, 0.096, 0.080, 0.082),
		Vector4(0.186, 0.087, 0.083, 0.078), Vector4(0.258, 0.062, 0.064, 0.059),
	], 8, PI / 8))
	kit.paint(PLATE, 0.30)
	kit.on(leg + 1)
	var cap := []
	# The middle, the lower end and the upper end: first on the knee and then in front of it. This one is open at the back too.
	for cut: Array in [
		[Vector3(0.030, -0.014, 0.062), Vector3(0.034, -0.070, 0.032), Vector3(0.034, 0.052, 0.046)],
		[Vector3(0.086, -0.012, 0.034), Vector3(0.074, -0.050, 0.018), Vector3(0.082, 0.032, 0.024)],
	]:
		var far_side := Vector3(1, 1, -1)
		cap.append(Facet.Ring.new(leg + 1, PackedVector3Array([cut[0] * far_side, cut[1] * far_side, cut[1], cut[0], cut[2], cut[2] * far_side])))
	kit.skin(cap, false)
	kit.paint(STRIPE)
	# Down the thigh and the shin: how far out and how far down. The near leg has one more, for when he turns that foot out.
	for way: float in ([-1.0, 1.0] if far == 0 else [-1.0]):
		var out := Vector3(1, 0, way).normalized()
		for line: Array in [[leg, Vector2(0.0788, 0.122), Vector2(0.0747, 0.176), Vector2(0.0590, 0.234)], [leg + 2, Vector2(0.0830, 0.100), Vector2(0.0777, 0.186), Vector2(0.0598, 0.250)]]:
			kit.on(line[0])
			for i: int in [1, 2]:
				_stroke(kit, out * line[i].x + Vector3.UP * line[i].y, out * line[i + 1].x + Vector3.UP * line[i + 1].y, out, 0.011)
	var foot := leg + 3
	kit.on(foot)
	kit.paint(NAVY)
	var sole := _tread(kit, -0.070, 0.149, 0.064, 0.056)
	kit._lid(sole, false)
	# There's a gap between the toecap and the plate over the instep.
	kit.skin([
		sole, _tread(kit, -0.038, 0.157, 0.072, 0.061), _tread(kit, -0.010, 0.150, 0.069, 0.058),
		_tread(kit, 0.008, 0.118, 0.067, 0.056), _tread(kit, 0.019, 0.113, 0.068, 0.060), _tread(kit, 0.047, 0.069, 0.062, 0.054),
	], false, true, [NAVY, PLATE, PLATE, NAVY, PLATE])
	# A mudguard, the wheel under it and a hub on either side.
	kit.paint(PLATE, 0.45)
	kit.on(foot, Vector3(-0.094, 0.079, 0))
	_cover(kit, Vector3(0.074, 0.014, 0.062))
	kit.on(foot, Vector3(-0.160, 0.060, 0), Vector3(0, 0, 0.65))
	_cover(kit, Vector3(0.066, 0.014, 0.060))
	kit.on(ROLLER + far, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	kit.paint(TYRE)
	kit.skin([kit.ring(-0.024, TREAD, TREAD, TREAD, 10), kit.ring(0.024, TREAD, TREAD, TREAD, 10)])
	for side: float in [1.0, -1.0]:
		kit.on(ROLLER + far, Vector3(0, 0, 0.0255 * side), Vector3(PI / 2 * side, 0, 0))
		kit.bare = true
		kit.paint(PLATE)
		kit._lid(kit.ring(0, 0.046, 0.046, 0.046, 8), true)
		kit.bare = false
		kit.paint(NAVY)
		_stroke(kit, Vector3(-0.038, 0.0015, 0), Vector3(0.038, 0.0015, 0), Vector3.UP, 0.017)


# A boot, cut through at some height.
static func _tread(kit: Facet, y: float, front: float, back: float, side: float) -> Facet.Ring:
	return kit.outline(y, _mirrored([
		Vector2(front, 0), Vector2(front * 0.92, side * 0.64), Vector2(front * 0.46, side),
		Vector2(-back * 0.50, side * 0.94), Vector2(-back, side * 0.62), Vector2(-back, 0)]))


# A round navy shoulder, a white band round the upper arm, a thick forearm and a glove.
func _arm_plates(kit: Facet, far: int) -> void:
	var limb := ARM + 4 * far
	kit.paint(NAVY)
	# The band is part of the arm. On its own it would be one more thing that gets no light at play size.
	kit.skin(rows(kit, limb, [
		Vector4(-0.074, 0.036, 0.036, 0.036), Vector4(-0.042, 0.068, 0.068, 0.068), Vector4(0.016, 0.080, 0.080, 0.080),
		Vector4(0.086, 0.067, 0.068, 0.065), Vector4(0.150, 0.056, 0.060, 0.056),
	], 8, PI / 8) + rows(kit, limb + 1, [Vector4(-0.030, 0.033, 0.036, 0.044), Vector4(0.030, 0.033, 0.036, 0.044)], 8, PI / 8)
		+ rows(kit, limb + 2, [Vector4(0.040, 0.046, 0.044, 0.044)], 8, PI / 8), true, false, [NAVY, NAVY, NAVY, PLATE, NAVY])
	kit.paint(PLATE)
	kit.skin(rows(kit, limb + 2, [
		Vector4(0.020, 0.058, 0.052, 0.054), Vector4(0.050, 0.079, 0.071, 0.074),
		Vector4(0.128, 0.074, 0.070, 0.070), Vector4(0.164, 0.057, 0.055, 0.055),
	], 8, PI / 8))
	kit.paint(NAVY)
	kit.skin(rows(kit, limb + 2, [Vector4(0.150, 0.049, 0.049, 0.049), Vector4(fore - 0.001, 0.047, 0.047, 0.047)], 8, PI / 8), false)
	# White stays white, even in the shade.
	_grasp(kit, limb + 3, GLOVE, 1.45, 0.6)


# A helmet with a visor all round the front, and under that the half that's human.
func _looks(kit: Facet) -> void:
	_neck(kit, NECK, 0.065)
	kit.gloom = 0.0
	_head_skin(kit, [[SKIN, SKIN, SKIN, SKIN, HAIR, HAIR]])
	kit.gloom = 1.0
	kit.paint(PLATE)
	kit.on(HEAD)
	kit.skin([
		_rim(HEAD, [Vector3(0.082, 0.118, 0), Vector3(0.077, 0.116, 0.035), Vector3(0.054, 0.108, 0.063), Vector3(0.006, 0.078, 0.075), Vector3(-0.056, 0.052, 0.071), Vector3(-0.094, 0.044, 0.040), Vector3(-0.102, 0.043, 0)]),
		kit.outline(0.120, _mirrored([Vector2(0.092, 0), Vector2(0.086, 0.039), Vector2(0.059, 0.071), Vector2(0.004, 0.083), Vector2(-0.062, 0.077), Vector2(-0.106, 0.043), Vector2(-0.115, 0)])),
		kit.outline(0.186, _mirrored([Vector2(0.088, 0), Vector2(0.082, 0.038), Vector2(0.056, 0.068), Vector2(0.003, 0.080), Vector2(-0.059, 0.074), Vector2(-0.101, 0.042), Vector2(-0.110, 0)])),
		kit.outline(0.206, _mirrored([Vector2(0.066, 0), Vector2(0.061, 0.030), Vector2(0.041, 0.053), Vector2(-0.002, 0.062), Vector2(-0.046, 0.057), Vector2(-0.078, 0.032), Vector2(-0.085, 0)])),
	], false)
	# The visor is a box round the front of that. What shines in it is only paint, in a dark frame.
	var shield := [Vector2(0.124, 0), Vector2(0.118, 0.046), Vector2(0.086, 0.081), Vector2(0.016, 0.094), Vector2(-0.028, 0.088), Vector2(-0.050, 0.040), Vector2(-0.050, 0)]
	var rims := []
	for cut: Vector2 in [Vector2(0.102, 0.94), Vector2(0.109, 1.0), Vector2(0.170, 1.0), Vector2(0.180, 0.92)]:
		rims.append(kit.outline(cut.x, _mirrored(shield.map(func(at: Vector2) -> Vector2: return at * cut.y))))
	kit.gloom = 0.0
	kit.paint(PLATE, 0.30)
	kit.skin(rims)
	var band := [Vector2(0.066, 0.0858), Vector2(0.0872, 0.0818), Vector2(0.1196, 0.0466), Vector2(0.1258, 0), Vector2(0.1196, -0.0466), Vector2(0.0872, -0.0818), Vector2(0.066, -0.0858)]
	for stripe: Array in [[DARK, 0.121, 0.165, 1.0, 0.0], [VISOR, 0.125, 0.161, 1.010, 0.9]]:
		kit.paint(stripe[0], stripe[4])
		kit.bare = true
		for i: int in band.size() - 1:
			var a: Vector2 = band[i] * stripe[3]
			var b: Vector2 = band[i + 1] * stripe[3]
			kit.quad(Vector3(a.x, stripe[1], a.y), Vector3(b.x, stripe[1], b.y), Vector3(b.x, stripe[2], b.y), Vector3(a.x, stripe[2], a.y))
		kit.bare = false
	kit.paint(SHINE, 0.9)
	_stroke(kit, Vector3(0.0935, 0.147, 0.0785), Vector3(0.1205, 0.147, 0.0495), Vector3(1, 0, 1).normalized(), 0.008)
	kit.gloom = 1.0
	# Something over each ear. We hardly ever see the far one.
	for side: float in [1.0, -1.0]:
		kit.on(HEAD, Vector3(-0.016, 0.084, 0.070 * side), Vector3(PI / 2 * side, 0, 0))
		kit.paint(PLATE)
		var drum := [kit.ring(0, 0.055, 0.055, 0.055, 8, PI / 8), kit.ring(0.020, 0.055, 0.055, 0.055, 8, PI / 8), kit.ring(0.028, 0.049, 0.049, 0.049, 8, PI / 8)]
		kit.skin(drum if side > 0.0 else drum.slice(0, 2), false)
		kit.paint(NAVY)
		kit.skin([kit.ring(0.018, 0.047, 0.047, 0.047, 8, PI / 8), kit.ring(0.042, 0.041, 0.041, 0.041, 8, PI / 8)], false)
		if side > 0.0:
			kit.paint(PLATE)
			kit._lid(kit.ring(0.0435, 0.022, 0.022, 0.022, 8, PI / 8), true)
	_whiskers(kit)


# The nose is out in front of the visor. Under it hangs the mustache: two fat drops from the middle outwards, wider than the
# jaw, and their ends curl up. Those are loose.
func _whiskers(kit: Facet) -> void:
	kit.on(HEAD)
	kit.paint(HAIR)
	kit.hull([
		Vector3(-0.048, 0.062, 0.056), Vector3(-0.048, 0.062, -0.056), Vector3(-0.096, 0.062, 0.028), Vector3(-0.096, 0.062, -0.028),
		Vector3(-0.058, 0.018, 0.048), Vector3(-0.058, 0.018, -0.048), Vector3(-0.096, 0.006, 0.020), Vector3(-0.096, 0.006, -0.020), Vector3(-0.050, 0.004, 0),
	])
	# Where it sticks out under his ear, and to what point.
	for tuft: Array in [
		[Vector3(-0.034, 0.048, 0.062), Vector3(-0.052, -0.012, 0.070)], [Vector3(-0.060, 0.048, 0.054), Vector3(-0.088, -0.024, 0.060)],
		[Vector3(-0.084, 0.048, 0.036), Vector3(-0.120, -0.010, 0.040)],
	]:
		kit.hull([tuft[0] + Vector3(0.018, 0, 0.006), tuft[0] + Vector3(-0.020, 0, 0), tuft[0] + Vector3(0, 0, -0.022), tuft[1]])
	kit.gloom = 0.0
	# Open at the back, for the same reason as a cover.
	for side: float in [1.0, -1.0]:
		kit.on(HEAD, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, side))
		var bridge := Vector3(0.122, 0.148, 0)
		var wing := Vector3(0.118, 0.107, 0.027)
		var tip := Vector3(0.160, 0.109, 0.010)
		var end := Vector3(0.161, 0.110, 0)
		var under := Vector3(0.145, 0.094, 0)
		kit.paint(SNOUT, 0.25)
		kit.quad(bridge, wing, tip, end)
		kit.quad(wing, Vector3(0.100, 0.094, 0.020), under, tip)
		kit.facet(tip, under, end)
		# The dark line round it is only paint on the visor.
		kit.bare = true
		kit.paint(DARK)
		kit.facet(Vector3(0.129, 0.154, 0), Vector3(0.1245, 0.103, 0.036), Vector3(0.129, 0.098, 0))
		kit.bare = false
	kit.on(HEAD)
	kit.paint(MAW)
	_stroke(kit, Vector3(0.1308, 0.1033, 0.0189), Vector3(0.1414, 0.1012, 0.0117), Vector3(0.291, -0.715, 0.636), 0.006)
	kit.paint(WHISKER, 0.25)
	for i: int in 2:
		var side := 1.0 - 2.0 * i
		# Top, front, bottom, for every step from the middle to the end. Most of what we see is the part that catches light. The
		# near half ends in a long point on his cheek. The other one reaches farther forward, or the cheek would hide it.
		var cuts := [
			[FACE, Vector3(0.112, 0.101, 0), Vector3(0.134, 0.090, 0), Vector3(0.108, 0.078, 0)],
			[FACE, Vector3(0.112, 0.106, 0.022), Vector3(0.147, 0.078, 0.025), Vector3(0.108, 0.060, 0.022)],
		]
		cuts.append_array([
			[FACE, Vector3(0.108, 0.099, 0.040), Vector3(0.145, 0.062, 0.044), Vector3(0.102, 0.039, 0.038)],
			[FACE, Vector3(0.101, 0.080, 0.060), Vector3(0.131, 0.051, 0.065), Vector3(0.097, 0.037, 0.058)],
			[CURL, Vector3(-0.004, 0.012, 0.000), Vector3(0.009, 0.000, 0.004), Vector3(-0.008, -0.009, -0.002)],
			[CURL, Vector3(-0.012, 0.011, 0.011), Vector3(-0.006, 0.004, 0.016), Vector3(-0.014, -0.003, 0.011)],
		] if i == 0 else [
			[FACE, Vector3(0.106, 0.099, 0.046), Vector3(0.145, 0.060, 0.050), Vector3(0.100, 0.040, 0.044)],
			[FACE, Vector3(0.100, 0.078, 0.068), Vector3(0.130, 0.048, 0.072), Vector3(0.096, 0.035, 0.064)],
			[CURL + 1, Vector3(-0.006, 0.013, 0.004), Vector3(0.010, -0.001, 0.007), Vector3(-0.010, -0.011, 0.002)],
			[CURL + 1, Vector3(-0.006, 0.016, 0.011), Vector3(0.004, 0.009, 0.019), Vector3(-0.008, 0.000, 0.019)],
		])
		var rings := []
		for cut: Array in cuts:
			var spots := PackedVector3Array()
			for k: int in ([1, 2, 3] if side > 0.0 else [3, 2, 1]):
				spots.append(cut[k] * Vector3(1, 1, side) + Vector3(0.12 * cut[k].z * i, 0, 0))
			rings.append(Facet.Ring.new(cut[0], spots))
		kit.on(CURL + i)
		kit.skin(rings, false, false)
		kit.spike(rings[-1], Vector3(-0.026, 0.024, 0.018) if i == 0 else Vector3(-0.002, 0.030, -0.018))
	# A mouth like the line you sign on.
	kit.paint(MAW)
	_mark(kit, MOUTH + FLAT, [Vector2(-0.019, 0.043), Vector2(-0.017, 0.050), Vector2(0.017, 0.050), Vector2(0.019, 0.043)], 0.004)
	_mark(kit, MOUTH + YELL, [Vector2(-0.018, 0.006), Vector2(-0.027, 0.024), Vector2(-0.020, 0.068), Vector2(0.020, 0.068), Vector2(0.027, 0.024), Vector2(0.018, 0.006)], 0.006)
	kit.paint(TONGUE)
	_mark(kit, MOUTH + YELL, [Vector2(-0.014, 0.009), Vector2(-0.017, 0.020), Vector2(0.017, 0.020), Vector2(0.014, 0.009)], 0.0075)
	kit.paint(TEETH)
	_mark(kit, MOUTH + GRIN, [Vector2(-0.018, 0.026), Vector2(-0.028, 0.056), Vector2(0.028, 0.056), Vector2(0.018, 0.026)], 0.006)
	kit.gloom = 1.0


# Red on one side and blue on the other. A base that stays where it is and a lamp that turns on it.
func _siren(kit: Facet) -> void:
	kit.on(BASE)
	kit.paint(METAL)
	kit.skin([kit.ring(-0.016, 0.071, 0.071, 0.071, 10, PI / 2), kit.ring(0.016, 0.068, 0.068, 0.068, 10, PI / 2)], false)
	kit.on(HAT)
	kit.gloom = 0.0
	kit.glow = 0.45
	kit.around = [RED, RED, RED, RED, RED, BLUE, BLUE, BLUE, BLUE, BLUE]
	var lamp := [kit.ring(0.014, 0.063, 0.063, 0.063, 10, PI / 2), kit.ring(0.086, 0.054, 0.054, 0.054, 10, PI / 2), kit.ring(0.102, 0.040, 0.040, 0.040, 10, PI / 2)]
	kit.skin(lamp, false, false)
	kit.around = []
	for half: int in 2:
		kit.paint(RED if half == 0 else BLUE, 0.45)
		for i: int in 5:
			var from := i + 5 * half
			kit.facet(Vector3(0, 0.104, 0), lamp[2].at[(from + 1) % 10], lamp[2].at[from])
	kit.paint(SHINE, 0.9)
	for way: float in [0.94, 2.20, 4.08, 5.34]:
		var out := Vector3(cos(way), 0, sin(way))
		_stroke(kit, out * 0.0610 + Vector3.UP * 0.026, out * 0.0545 + Vector3.UP * 0.078, out, 0.011)
	kit.gloom = 1.0


# A donut with its icing towards +Z. A piece of it can go missing.
func _bake(kit: Facet) -> void:
	kit.gloom = 0.0
	var spots := []
	for i: int in 9:
		var way := TAU * i / 8.0
		var ring := PackedVector3Array()
		for k: int in 6:
			var up := TAU * k / 6.0
			var far := RING + TUBE * cos(up)
			ring.append(Vector3(cos(way) * far, sin(way) * far, sin(up) * TUBE))
		spots.append(ring)
	for i: int in 8:
		kit.on(BITTEN if i == 2 else DONUT)
		# The icing has run over the edge here and there.
		var over := i % 3 != 1
		for k: int in 6:
			var next := (k + 1) % 6
			kit.paint(ICING if k in [1, 2] or (k == 0 and over) else DOUGH, 0.25)
			kit.quad(spots[i][k], spots[i + 1][k], spots[i + 1][next], spots[i][next])
	kit.paint(CRUMB)
	for end: int in [2, 3]:
		for bone: int in [DONUT, BITTEN]:
			kit.on(bone)
			var ring: PackedVector3Array = spots[end]
			for k: int in range(1, 5):
				if (end == 2) == (bone == DONUT):
					kit.facet(ring[0], ring[k + 1], ring[k])
				else:
					kit.facet(ring[0], ring[k], ring[k + 1])
	for i: int in 12:
		var way := TAU * (i + 0.3) / 12.0
		var far := RING + (0.012 if i % 2 else -0.010)
		var spot := Vector3(cos(way) * far, sin(way) * far, TUBE * 0.93)
		var lie := Vector3(cos(i * 2.1), sin(i * 2.1), 0) * 0.007
		var ink: Color = SPRINKLES[i % SPRINKLES.size()]
		kit.on(BITTEN if way > PI / 2 and way < PI * 0.75 else DONUT)
		kit.paint([ink, ink, ink], 0.6)
		_stroke(kit, spot - lie, spot + lie, Vector3.BACK, 0.006)
	kit.gloom = 1.0


# The ticket that comes out of his chest, and one that he has torn off already.
func _papers(kit: Facet) -> void:
	kit.gloom = 0.0
	for i: int in LINKS:
		var bone := TICKET + i
		var last := i + 1 == LINKS
		var next := bone if last else bone + 1
		var end := LINK if last else 0.0
		kit.paint(PAPER, 0.3)
		for side: float in [SLIP, -SLIP]:
			kit.tri(Vector3(0, 0, side), Vector3(0, 0, -side), Vector3(0, end, -side), bone, bone, next)
			kit.tri(Vector3(0, 0, side), Vector3(0, end, -side), Vector3(0, end, side), bone, next, next)
		kit.on(bone)
		kit.paint(PRINT)
		# What it was, and what it costs.
		for line: int in 4:
			var long: float = [0.036, 0.024, 0.031, 0.018][(line + i) % 4]
			var y := LINK * (0.15 + 0.22 * line)
			_stroke(kit, Vector3(0.0035, y, 0.030), Vector3(0.0035, y, 0.030 - long), Vector3.RIGHT, 0.007)
			_stroke(kit, Vector3(0.0035, y, -0.018), Vector3(0.0035, y, -0.031), Vector3.RIGHT, 0.007)
	kit.on(STUB)
	for way: float in [1.0, -1.0]:
		var out := Vector3.BACK * way
		kit.paint(PAPER, 0.9)
		kit.quad(Vector3(-0.075 * way, 0, 0), Vector3(0.075 * way, 0, 0), Vector3(0.075 * way, 0.29, 0), Vector3(-0.075 * way, 0.29, 0))
		kit.paint(PRINT, 0.4)
		for line: int in 3:
			var long: float = [0.080, 0.110, 0.096][line]
			_stroke(kit, Vector3(-0.055, 0.070 + 0.030 * line, 0.0035 * way), Vector3(-0.055 + long, 0.070 + 0.030 * line, 0.0035 * way), out, 0.012)
		# P for parking.
		kit.paint(RED, 0.8)
		for stroke: Array in [[Vector2(-0.030, 0.160), Vector2(-0.030, 0.272)], [Vector2(-0.030, 0.262), Vector2(0.036, 0.262)], [Vector2(-0.030, 0.212), Vector2(0.036, 0.212)], [Vector2(0.026, 0.212), Vector2(0.026, 0.262)]]:
			_stroke(kit, Vector3(stroke[0].x, stroke[0].y, 0.0035 * way), Vector3(stroke[1].x, stroke[1].y, 0.0035 * way), out, 0.020)
	kit.gloom = 1.0


# --- What moves by itself ------------------------------------------------------------------------


func carry() -> void:
	# All the chewing is done by the mustache.
	var bite := signf(sin(clock * 21.0)) if _chewing > 0.0 else 0.0
	bones[FACE] = bones[HEAD] * Transform3D(Basis(Vector3.RIGHT, 0.10 * bite), Vector3(0, 0.005 * bite, 0))


func drape(stage: Transform3D) -> void:
	_turn_out()
	_make_way(stage)
	super(stage)
	_fit(stage)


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


# Only what has been printed of the ticket has any length. It hangs flat against him, and in the wind it flutters and shows us
# its broad side.
func hang_trail(trail: Trail, back := Transform3D.IDENTITY) -> void:
	if trail != _ticket:
		super(trail, back)
		return
	var still := _ticket.spots
	var rush := clampf(absf(speed) / 6.0, 0.0, 1.0)
	_ticket.spots = still.duplicate()
	for i: int in range(1, LINKS + 1):
		_ticket.spots[i].y += 0.016 * i * rush * sin(clock * 26.0 - i * 1.7)
	super(trail, back)
	_ticket.spots = still
	var front := bones[CHEST].basis.x.lerp(back.basis * Vector3.BACK, maxf(rush, _dropping()))
	for i: int in LINKS:
		var line := bones[TICKET + i].basis.y
		var out := front - line * front.dot(line)
		out = out.normalized() if out.length() > 0.1 else bones[TICKET + i].basis.x
		# Any shorter and the shader would take it for a part that's hidden.
		bones[TICKET + i].basis = Basis(out, line * maxf(0.01, _ticket.much(i) / LINK), out.cross(line))


func _dropping() -> float:
	return clampf(-rise / 5.0, 0.0, 1.0)


# The ticket lies on his legs, and in the wind it flies past him on the side where we can see it. As he sets off it doesn't
# rise any higher than the slot, and when he falls it goes up behind his ear, or it would cover his face.
func _make_way(stage: Transform3D) -> void:
	var rush := clampf(absf(speed) / 6.0, 0.0, 1.0)
	var drop := _dropping()
	var skull := stage * bones[HEAD].origin
	# These spots are in the picture, where he may face left or have a ceiling for a floor.
	var hand := signf(stage.basis.determinant())
	var crown := Vector2(stage.basis.y.x, stage.basis.y.y).rotated(hand * dials[SPIN]).normalized()
	var up := Vector3(crown.x, crown.y, 0)
	var ahead := up.cross(Vector3.BACK) * hand
	# In the air the wind always comes from the front, or a jump backwards would blow the ticket in his face.
	_ticket.gust = ahead * minf(speed - 10.0 * drop, 0.0) if _aloft else Vector3.ZERO
	_ticket.down = -up
	for i: int in range(1, LINKS + 1):
		if _ticket.much(i - 1) < 0.001:
			continue
		var spot := _ticket.spots[i]
		for bone: int in [THIGH, SHIN, FAR_THIGH, FAR_SHIN]:
			spot = _beside(spot, stage * bones[bone].origin, stage * bones[bone + (1 if bone in [SHIN, FAR_SHIN] else 2)].origin, 0.100)
		spot = _beside(spot, stage * (bones[HIPS] * Vector3(0, -0.05, 0)), stage * bones[CHEST].origin, 0.108)
		var aside := lerpf(0.17, 0.24, drop) if i == 1 else 0.25
		spot.z = lerpf(spot.z, maxf(spot.z, aside), maxf(rush, drop))
		var past := spot - skull
		spot -= ahead * maxf(0.0, past.dot(ahead) + 0.17) * drop * clampf(1.0 + past.dot(up) / 0.08, 0.0, 1.0)
		if not _aloft:
			var high := maxf(_ticket.spots[0].dot(up), _ticket._was[i].dot(up))
			spot -= up * maxf(0.0, spot.dot(up) - high) * (1.0 - drop)
		_ticket.spots[i] = spot


# The nearest spot that is at least this far from a line.
static func _beside(spot: Vector3, from: Vector3, to: Vector3, gap: float) -> Vector3:
	var line := to - from
	var on := from + line * clampf((spot - from).dot(line) / maxf(0.0001, line.length_squared()), 0.0, 1.0)
	var away := spot - on
	return on + away * maxf(1.0, gap / maxf(0.0001, away.length()))


# Everything that's screwed on: the siren, the wheels, the donut and the ends of the mustache.
func _fit(stage: Transform3D) -> void:
	var seat := bones[HEAD] * Transform3D(Basis(Vector3.RIGHT, _askew), Vector3(-0.010, 0.090, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.118, 0))
	bones[BASE] = seat
	# Whichever way he looks, it's red on the left.
	bones[HAT] = seat * Transform3D(Basis(Vector3.UP, dials[GAZE] + _spun), Vector3.ZERO)
	for i: int in 2:
		var side := 1.0 - 2.0 * i
		bones[ROLLER + i] = bones[FOOT + 4 * i] * Transform3D(Basis(Vector3.BACK, -_rolled), AXLE)
		bones[CURL + i] = bones[FACE] * Transform3D(Basis(Vector3.RIGHT, -side * _wag.x), Vector3(0.106, 0.045, 0.077) if i == 0 else Vector3(0.120, 0.048, -0.080))
	# He has the donut by its edge. It leans out of his hand to turn its good side to us.
	var us := (stage.basis.inverse() * Vector3.BACK).normalized()
	var hand := bones[OFF_HAND]
	var up := hand.basis.y.normalized()
	var out := us - up * up.dot(us)
	out = out.normalized() if out.length() > 0.3 else hand.basis.z.normalized()
	var good := out.slerp(us, 0.5)
	var top := (up - good * up.dot(good)).normalized()
	var held := Transform3D(Basis(top.cross(good), top, good) * Basis.from_euler(Vector3(-0.15, -0.20, 0)), hand.origin + up * 0.088 - out * 0.032 + top * RING)
	var tilt := 0.40
	var fed := bones[FACE] * Transform3D(Basis(Vector3.FORWARD, Vector3(-sin(tilt), cos(tilt), 0), Vector3(cos(tilt), sin(tilt), 0)), Vector3(0.147, -0.040, 0))
	bones[DONUT] = held.interpolate_with(fed, smoothstep(0.0, 1.0, _fed))
	bones[BITTEN] = bones[DONUT] if _eaten <= 0.0 else GONE
	# When he faces left we see everything in a mirror, and then the back of the ticket is the side we can read.
	var turned := 0.0 if stage.basis.determinant() > 0.0 else PI
	bones[STUB] = Transform3D(Basis(Vector3.BACK, 0.12) * Basis(Vector3.UP, turned), hand.origin + up * 0.10) if _torn else GONE


func fuss(dt: float) -> void:
	var busy := _full or armed < 0.5 or _has < 0.5 or hailed > 0.0 or pulled > 1.01 or _double or _giant or _pair
	_fed = move_toward(_fed, 1.0 if busy else 0.0, dt / 0.10)
	super(dt)
	_splay = move_toward(_splay, _apart, dt / 0.10)
	_beat = fposmod(_beat + dt * (_rate + 0.15 * absf(speed)), 2.0)
	_spun = PI * (floorf(_beat) + clampf(fmod(_beat, 1.0) / 0.3, 0.0, 1.0))
	_rolled = fposmod(_rolled + speed * dt / TREAD, TAU)
	_eaten = maxf(0.0, _eaten - dt)
	_chewing = maxf(0.0, _chewing - dt)
	_write(dt)
	_wag.y += ((clampf(-rise * 0.03, -0.45, 0.45) - _wag.x) * 240.0 - _wag.y * 12.0) * minf(dt, 0.03)
	_wag.x = clampf(_wag.x + _wag.y * minf(dt, 0.03), -0.6, 0.6)
	_full = false
	_torn = false
	_aloft = false
	_apart = 0.0
	_order = -1.0
	_rate = 2.2
	_askew = 0.0


# The printer in his chest. Standing still it ticks away a line at a time, until that's enough and it all snaps back.
func _write(dt: float) -> void:
	if _order >= 0.0:
		_paper = _order
	elif absf(speed) > 3.0 or absf(rise) > 3.0:
		# Running away from us he'd wear it on his back.
		_paper = SHORT if bearing > -0.5 else 0.0
	else:
		_due += dt
		if _due > 0.2:
			_due = 0.0
			_paper = _paper + 0.03 if _paper < LONG else 0.06
			if _paper >= LONG:
				_due = -0.5
	_ticket.printed = move_toward(_ticket.printed, _paper, dt * (7.0 if _paper < _ticket.printed else 1.2))


# The hand that holds the donut stays closed.
func _unclench() -> void:
	if _fed < 0.5:
		dials[OPEN] = 0.0
	super()


# --- How he moves --------------------------------------------------------------------------------


# From nothing to all of it in a moment.
static func _click(t: float, from: float, over := 0.06) -> float:
	return clampf((t - from) / over, 0.0, 1.0)


# Goes through a list like a machine: it stays on each for so many seconds and then it's on the next one.
static func _program(list: Array, t: float, each: float, over := 0.07) -> Variant:
	var n := list.size()
	var i := floori(t / each)
	return lerp(list[posmod(i - 1, n)], list[posmod(i, n)], clampf((t - i * each) / over, 0.0, 1.0))


# Without a sword he boxes like a toy that has been wound up: the one fist, the other one, and nothing else moves. From the side
# they go to and fro, from the front up and down on either side of him.
func arms(hand: Vector3, blade: Vector3, free: Vector3, open := 0.0, elbow := Vector3(-0.5, -1, 0.4), other := Vector3(-0.5, -1, -0.4), boxing := 1.0) -> void:
	var up := (1.0 - _has) * boxing
	var one: float = _program([0.0, 1.0], clock, 0.34, 0.05)
	var wide := smoothstep(0.55, 1.0, dials[YAW])
	var near := Vector3(lerpf(0.16, 0.37, one), -0.13, 0.10).lerp(Vector3(-0.07, lerpf(-0.08, 0.10, one), 0.14), wide)
	var far := Vector3(lerpf(0.36, 0.14, one), 0.0, 0.0).lerp(Vector3(0.10, lerpf(0.10, -0.08, one), 0.04), wide)
	super(hand.lerp(near, up), blade, free.lerp(far, up), open * (1.0 - up), elbow.lerp(Vector3(-0.4, -1, 0.3), up), other.lerp(Vector3(-0.2, -1, -0.5).lerp(Vector3(0.5, -1, -0.1), wide), up), 0.0)


# The free hand on its way from where arms() has put it to a point of another bone.
func _fetch(bone: int, at: Vector3, pole: Vector3, by: float) -> void:
	if by <= 0.0:
		return
	var from := Vector3(dials[OFF_X], dials[OFF_Y], dials[OFF_Z])
	var bend := Vector3(dials[OFF_PX], dials[OFF_PY], dials[OFF_PZ])
	grab(bone, at)
	off(from, bend.lerp(pole, by))
	dials[HOLD] = by


# Legs apart, chin up, and his feet point away from each other.
func _attention(yaw: float, low := 0.0) -> void:
	hips(0.0, stands - low, 0.0, yaw)
	near_foot(-strides - 0.3 * low, 0, 0.070)
	far_foot(strides + 0.3 * low, 0, -0.070)
	dials[TOES] = 1.35
	_apart = 0.85
	torso(0.0)


# At attention. He looks left, he looks right, he writes it all down. Every seven seconds he's allowed a bite.
func idle() -> void:
	var t := fmod(clock + 1.0, 7.0)
	var bite := _click(t, 5.0) * (1.0 - _click(t, 5.5)) * (1.0 if _has > 0.9 else 0.0)
	_attention(1.10, 0.03 * (1.0 - _has))
	var look: float = _program([0.0, 0.40, 0.0, -0.35], clock, 0.9)
	head(-0.10 - aim.angle() * 0.40, lerpf(0.72 + look, 0.30, bite))
	arms(Vector3(-0.10, -0.20, 0.12), along(Vector3.UP, 0.35), Vector3(0.13, -0.08, 0.04), 0.0, Vector3(-0.7, -1, 0.3), Vector3(0.8, -1, -0.1))
	_fetch(HEAD, SNACK, Vector3(0.5, -1, -0.3), bite)
	if bite > 0.0 and t > 5.2:
		_eaten = 1.8
		_chewing = 1.6


# Theft of police property. The siren goes wild, and the ticket for it is being printed already.
func robbed(t: float, push: float, to: Vector2) -> void:
	super(t, push, to)
	_full = true
	_rate = 9.0
	_order = LINK * LINKS


# He rolls. Toes up, back straight, the sword out in front like a stop sign, and now and then he pushes off.
func run() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	var p := fposmod(stride * 0.45, 1.0)
	var push := (_click(p, 0.0, 0.10) * (1.0 - _click(p, 0.30, 0.12))) if way > 0.0 else 0.0
	hips(-0.03, 0.672 - 0.020 * push, -0.17 if way > 0.0 else 0.05, 0.40)
	near_foot(lerpf(0.06, -0.40, push), 0.07 * push, 0.068, lerpf(-0.34, 0.80, push))
	far_foot(0.13, 0.0, -0.068, -0.34)
	torso(0.0)
	head(-aim.angle() * 0.40, 0.60)
	arms(Vector3(0.31, -0.13, 0.08), along(Vector3(-0.05, 1, 0.05), 0.35), Vector3(0.09, -0.05, 0.04), 0.0, Vector3(-0.3, -1, 0.3), Vector3(0.2, -1, -0.4))


# He leaves the ground the way he does everything: at attention, saluting.
func leap() -> void:
	_aloft = true
	hips(0.0, 0.640, 0.0, 0.50)
	legs(0.03, -0.03, Vector2(0.715, 0.715), 1.05)
	torso(0.0)
	head(-0.06 - aim.angle() * 0.40, 0.50)
	arms(Vector3(-0.09, -0.36, 0.10), along(Vector3(-0.05, 1, 0.10), 0.35), Vector3(0.17, 0.10, 0.10), 0.0, Vector3(-1, -0.2, 0.4), Vector3(1, -0.2, -0.4))


# Somebody has to guide him in, so he does it himself.
func fall() -> void:
	_aloft = true
	var out := absf(fposmod(clock * 2.6, 2.0) - 1.0)
	out = clampf((out - 0.35) / 0.3, 0.0, 1.0)
	hips(0.0, 0.640, 0.0, 1.10)
	legs(0.05, -0.05, Vector2(0.70, 0.70), 0.9)
	dials[TOES] = 0.6
	torso(0.0)
	head(0.10 - aim.angle() * 0.30, 0.70)
	arms(Vector3(-0.19, 0.18, 0.09).lerp(Vector3(-0.35, 0.02, 0.16), out), along(Vector3(-0.25, 1, 0.1), 0.35), Vector3(0.35, 0.02, -0.14).lerp(Vector3(0.19, 0.18, -0.07), out), 0.0, Vector3(-1, -1, 0.3), Vector3(1, -1, -0.3), 0.0)


# All in one piece, like something that has been knocked over.
func flip() -> void:
	_aloft = true
	dials[SPIN] = TAU * clampf(since / 0.34, 0.0, 1.0)
	hips(0.0, 0.660, 0.0, 0.40)
	legs(0.0, 0.0, Vector2(0.725, 0.725), 1.0)
	torso(0.0)
	head(0.0, 0.40)
	arms(Vector3(0.08, -0.37, 0.09), Vector3(1.0, 0.0, 0.10), Vector3(0.10, -0.36, -0.05), 0.0, Vector3(-1, 0, 0.4), Vector3(-1, 0, -0.4), 0.0)


# Low over his wheels, with both arms straight ahead. He'd call it aerodynamic.
func slide() -> void:
	var way := 1.0 if speed >= 0.0 else -1.0
	hips(-0.10 * way, 0.285, 0.50 * way, 0.30)
	if way < 0:
		dials[TOES] = PI
	near_foot(0.05 * way, 0.0, 0.085, -0.25)
	far_foot(0.13 * way, 0.0, -0.085, -0.25)
	torso(0.10 * way)
	head(0.05 - aim.angle() * 0.40, 0.40)
	arms(Vector3(0.36 * way, 0.04, 0.02), along(Vector3(way, 0.10, 0.05), 0.3), Vector3(0.36 * way, 0.02, 0.0), 0.0, Vector3(-0.2 * way, -1, 0.4), Vector3(-0.2 * way, -1, -0.4), 0.0)


# Like a lift that has reached its floor.
func land() -> void:
	var press := thud * (1.0 - _click(since, 0.08, 0.05))
	_attention(1.10, 0.20 * press)
	head(-0.10 - aim.angle() * 0.40, 0.72)
	arms(Vector3(-0.10, -0.20, 0.12), along(Vector3.UP, 0.35), Vector3(0.13, -0.08, 0.04), 0.0, Vector3(-0.7, -1, 0.3), Vector3(0.8, -1, -0.1))


func cling() -> void:
	super()
	_full = grip > 0


# Print, tear, hold it out. You've been written up.
func win() -> void:
	var t := fmod(clock, 3.6)
	var reach := _click(t, 0.75) * (1.0 - _click(t, 1.15))
	var show := _click(t, 1.15, 0.09) * (1.0 - _click(t, 3.35, 0.10))
	_full = true
	_order = 0.02 if t > 1.12 else 0.42 * minf(1.0, ceilf(t * 10.0) / 7.0)
	_torn = t > 1.08 and t < 3.42
	_attention(1.10)
	head(lerpf(0.20 * reach, -0.10, show), lerpf(0.60, 1.05, show))
	arms(Vector3(-0.10, -0.22, 0.12), Vector3(-0.05, 1, 0.05), Vector3(0.17, -0.18, 0.0).lerp(Vector3(0.21, 0.07, 0.24), show), 0.0, Vector3(-0.7, -1, 0.3), Vector3(0.6, -1, -0.2), 0.0)
	_fetch(CHEST, Vector3(0.190, -0.080, -0.030), Vector3(0.8, -1, -0.3), reach)


# The crossroads are his.
func boast() -> void:
	var beat := 0.62
	_full = true
	_rate = 5.5
	var bend: float = _program([0.0, 1.0, 0.0, 1.0], clock, beat)
	_attention(1.20, 0.015 * bend)
	var gaze: float = _program([1.15, 0.15, 1.15, 2.15], clock, beat)
	head(-0.10, gaze)
	var stop := Vector3(0.20, 0.18, -0.02)
	var near: Vector3 = _program([Vector3(-0.10, -0.24, 0.12), Vector3(-0.10, -0.24, 0.12), Vector3(-0.19, 0.18, 0.07), Vector3(-0.37, 0.0, 0.10)], clock, beat)
	var far: Vector3 = _program([stop, Vector3(0.38, 0.0, -0.08), stop, Vector3(0.10, 0.02, 0.24)], clock, beat)
	arms(near, Vector3(-0.10, 1, 0.05), far, 1.0, Vector3(-1, -1, 0.3), Vector3(1, -1, -0.3), 0.0)


# He sits where he was towed to. The siren has slipped and the donut doesn't taste of anything.
func sulk() -> void:
	var t := fmod(clock, 4.0)
	var bite := _click(t, 1.0, 0.5) * (1.0 - _click(t, 1.9, 0.4))
	_askew = 0.95
	_rate = 0.7
	_order = 0.10
	hips(-0.16, 0.100, -0.10, 0.62)
	near_foot(0.40, 0, 0.170, -1.15)
	far_foot(0.46, 0, -0.020, -1.15)
	dials[TOES] = 0.55
	torso(0.42)
	head(lerpf(0.46, 0.05, bite), 0.62, 0.10)
	arms(Vector3(-0.13, -0.33, 0.10), Vector3(-1.0, 0.10, 0.25), Vector3(0.17, -0.13, 0.10), 0.0, Vector3(-1, 0.2, 0.4), Vector3(0.4, -1, -0.4), 0.0)
	_fetch(HEAD, SNACK, Vector3(0.5, -1, -0.3), bite)
	if t > 1.4 and t < 1.6:
		_eaten = 2.0
		_chewing = 1.8
