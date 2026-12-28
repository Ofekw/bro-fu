extends RefCounted

# One fighter's body: its measurements, its mesh and the way it moves. fighter_model.gd reads the
# simulation and picks an act. The act writes dials, and solve() turns dials into bones.
# Model space has the feet at the origin, +X the way it aims, +Y up and +Z toward the camera.

const Facet := preload("res://game/view/crew/facet.gd")

enum {
	HIPS, WAIST, CHEST, HEAD,
	ARM, ELBOW, FORE, HAND, OFF_ARM, OFF_ELBOW, OFF_FORE, OFF_HAND,
	THIGH, KNEE, SHIN, FOOT, FAR_THIGH, FAR_KNEE, FAR_SHIN, FAR_FOOT,
	HAT, FACE, TRAIL,
}
const BONES := 53
# After the body's own come the fist everyone punches with, the boots everyone dives in, the near one first, and what the hand
# holds.
const MITT := 40
const BOOT := 42
const GUN := 44
# How wide that fist is, and how far its knuckles are from the wrist.
const MITT_WIDE := 0.38
const KNUCKLES := 0.28
# How far a boot goes back and forward from the ankle, and how high up the leg goes into it.
const HEEL := 0.18
const CAP := 0.36
const SHAFT := 0.50
# How far a punch reaches from the middle of the hitbox, 30 px, and how far that middle is below the point a body turns about, at
# the size the stage draws a fighter.
const PUNCH := 30.0 / 32.0 / 1.35
const SUNK := 0.5 - 0.5 / 1.35
# How far the open hand gets that somebody dashes after, 26 px, and how far its middle is from the wrist.
const GRASP := 26.0 / 32.0 / 1.35
const PALM_AT := 0.12
# The pieces a body comes apart into. Loose cloth and bags follow, one piece each.
enum { PELVIS, RIBS, SKULL, GUN_ARM, GUN_FORE, FREE_ARM, FREE_FORE, LEG, CALF, FAR_LEG, FAR_CALF, LOOSE, HELD = 29 }
const PIECES := [
	PELVIS, PELVIS, RIBS, SKULL,
	GUN_ARM, GUN_ARM, GUN_FORE, GUN_FORE, FREE_ARM, FREE_ARM, FREE_FORE, FREE_FORE,
	LEG, LEG, CALF, CALF, FAR_LEG, FAR_LEG, FAR_CALF, FAR_CALF,
	SKULL, SKULL,
]

# Angles are radians. A positive lean, bend or nod tips forward; a positive yaw, twist or gaze
# turns toward the camera; a positive foot pitch points the toe down. Astride, the knees point apart, the near one
# ahead, or behind for -1. The blade points along BLADE, and the free hand can open.
enum {
	HIP_X, HIP_Y, LEAN, YAW, ROLL, BEND, TWIST, SIDE, NOD, GAZE, COCK,
	NEAR_X, NEAR_Y, NEAR_Z, NEAR_PITCH, FAR_X, FAR_Y, FAR_Z, FAR_PITCH, TOES, SPLAY,
	GUN_X, GUN_Y, GUN_Z, GUN_PX, GUN_PY, GUN_PZ,
	OFF_X, OFF_Y, OFF_Z, OFF_PX, OFF_PY, OFF_PZ,
	STRETCH, SPIN, TWIRL, FLARE, HOLD, ASTRIDE, BLADE_X, BLADE_Y, BLADE_Z, TWIN_X, TWIN_Y, TWIN_Z, OPEN, DIALS,
}

# What somebody who draws a fist back is standing on, or whether the rest of the body is busy with something else.
enum Footing { BUSY, STANDING, RUNNING, ALOFT, WALLED, FLYING }
# How long after his shield has burst it dawns on somebody that he's still alive, and how long he goes on about it. Then when the one
# whose blow it took starts to complain, and until when.
const SPARES := Vector2(0.30, 1.20)
const DENIES := Vector2(0.10, 1.10)


# A chain of points dragged behind a bone: scarves, coat tails, crests, cords. It lives in the
# figure's own upright space, so a mirrored or tumbling body still trails the right way.
class Trail:
	var first: int
	var root: int
	var at: Vector3
	var rest: Vector3
	var link: float
	var stiff := 0.0
	var weight := 14.0
	var drag := 9.0
	var flutter := 0.0
	# A slow wave that rolls down the length of it.
	var sweep := 0.0
	# An updraught that grows toward the end, so it dips and then sweeps up clear of the body.
	var arc := 0.0
	# How little of a rising body's pull it feels, from 0 to 1. Keeps cloth off the legs in jumps.
	var buoy := 0.0
	# Broad side to the camera at 0, edge on at PI / 2.
	var face := 0.0
	# Whether it comes away on its own in a KO, or stays with the bone it hangs from.
	var loose := true
	var spots: PackedVector3Array
	var _was: PackedVector3Array

	func _init(bone: int, links: int, rider: int, point: Vector3, direction: Vector3, length: float) -> void:
		first = bone
		root = rider
		at = point
		rest = direction.normalized()
		link = length
		spots.resize(links + 1)
		_was.resize(links + 1)

	func settle(anchor: Vector3, out: Vector3) -> void:
		for i: int in spots.size():
			spots[i] = anchor + out * link * i
			_was[i] = spots[i]

	func step(anchor: Vector3, out: Vector3, shift: Vector3, breeze: Vector3, clock: float, dt: float, taut := 0.0) -> void:
		var last := spots.size() - 1
		var wind := 1.0 + 0.16 * shift.length() / dt
		if shift.y > 0:
			shift.y *= 1.0 - buoy
		spots[0] = anchor
		for i: int in range(1, last + 1):
			# The body moved by "shift", so the world slid back past it.
			var from := _was[i] - shift
			var now := spots[i] - shift
			var gust := breeze
			if flutter:
				var beat := clock * 17.0 - i * 1.25
				gust += Vector3(0.12 * sin(beat * 0.61), sin(beat), 0.5 * cos(beat * 0.8)) * flutter
			if sweep:
				gust.y += sweep * wind * sin(clock * 6.5 - i * 1.05)
			if arc:
				gust.y += arc * wind * (1.7 * i / last - 0.5)
			var push := (gust - (now - from) / dt) * drag
			push.y -= weight
			_was[i] = now
			spots[i] = now + (now - from) + push * dt * dt
		for turn: int in 3:
			for i: int in last:
				var line := spots[i + 1] - spots[i]
				var far := maxf(line.length(), 0.0001)
				var fix := line * ((far - link) / far)
				if i == 0:
					spots[1] -= fix
				else:
					spots[i] += fix * 0.5
					spots[i + 1] -= fix * 0.5
		if stiff + taut:
			var hold := 1.0 - exp(-(stiff + taut) * dt)
			var way := out
			for i: int in last:
				var line := (spots[i + 1] - spots[i]).normalized()
				line = line.slerp(way, hold) if line.dot(way) > -0.95 else way
				spots[i + 1] = spots[i] + line * link
				way = line

	# Lets go of the body and hangs limp. From here on its points are measured from the first one,
	# whose place it returns, and lie the way "turned" turns them.
	func cut(turned: Basis) -> Vector3:
		var knot := spots[0]
		for i: int in spots.size():
			spots[i] = turned * (spots[i] - knot)
			_was[i] = turned * (_was[i] - knot)
		stiff = 0.0
		arc = 0.0
		buoy = 0.0
		# Light enough to stream out above the knot as it falls.
		weight = minf(weight, 10.0)
		drag = maxf(drag, 8.0)
		flutter = maxf(flutter, 0.9)
		sweep = maxf(sweep, 2.0)
		return knot

	# Stops a point where something holds it up.
	func pin(i: int, where: Vector3) -> void:
		spots[i] = where
		_was[i] = where

	# Lies down on the ground instead of hanging through it.
	func rest_on(height: float) -> void:
		for i: int in range(1, spots.size()):
			if spots[i].y < height:
				pin(i, Vector3(spots[i].x, height, spots[i].z))

	# Turns it about the end it hangs from, against a body that tumbles, so it still streams the way
	# it did.
	func swing(by: Basis) -> void:
		var knot := spots[0]
		for i: int in spots.size():
			spots[i] = knot + by * (spots[i] - knot)
			_was[i] = knot + by * (_was[i] - knot)


# Measurements, in units of the 32 px hitbox. Each fighter sets their own.
var hip := 0.055
var thigh := 0.31
var shin := 0.31
var ankle := 0.055
var toe := 0.13
var heel := 0.06
var loin := 0.07
var trunk := 0.10
var neck := Vector3(0, 0.17, 0)
var shoulder := Vector3(0, 0.135, 0.115)
var arm := 0.19
var fore := 0.18
# The arm that fires: 1 is the near one, -1 the far one.
var trigger := 1.0
# Where in a hand what it holds goes.
var grasp := Vector3(0, 0.05, 0)
# The hand that punches, how far the chest winds up with it and what colour its glove is.
var puncher := HAND
var coil := 1.25
# The same with the whole body behind it: how far the chest turns away from side-on, and how many times its own length
# the arm gets, at first and right before the punch.
var sideways := Vector2(0.9, 1.3)
var stretch_back := Vector2(1.15, 1.45)
# How many times its own length that arm is.
var long := 1.0
var mitt: Array = [Color.WHITE, Color.WHITE, Color.WHITE]
# Ground covered by one full stride of both legs.
var gait := 2.8
# How much longer a landing takes when it was a deep fall, in seconds.
var lands := 0.14
# The air that keeps loose cloth alive: how fast it blows back, and up.
var breeze := Vector2(2.6, 1.2)
var trails: Array[Trail] = []
# Blood on it, which has to show.
var blood := Color(0.88, 0.03, 0.22)
# Everything that's on the head.
var crown := [HEAD, HAT, FACE]

# What the act reads.
var clock := 0.0
var since := 0.0
var stride := 0.0
var speed := 0.0
var rise := 0.0
var aim := Vector2.RIGHT
# On the canyon's back they turn all of themselves to where they're going, about their own middle: "bearing" is how far, nothing
# along the picture and more towards the eye, which is down the map. The aim is level then, straight ahead of them, and where it
# goes in the picture is "flat". Anywhere else the two are the same.
var bearing := 0.0
# Whichever way they go they show the camera a little more of themselves than that, and "swerve" is how much. It's how much farther
# round something is that's straight ahead of them.
var swerve := 0.0
var flat := Vector2.RIGHT
# Where a slash of his would go, in the same picture as "flat", while he's in a fight: his sword waits along that line. Nothing for
# whoever only poses.
var points := Vector2.ZERO
var armed := 1.0
# How far the sword in his hand has gone out: 0 while it's lit, and at 1 there's only the hilt.
var doused := 0.0
var thud := 0.0
# How far a bro throws himself at whoever he has just hit when his arm alone doesn't get there: forward, up and towards us. The
# last one is up to whoever puts him into the picture, and only on the canyon's back is there any need for it.
var nearer := Vector3.ZERO
# 1 when the gripped wall is ahead, -1 when it is behind.
var grip := 1.0
var climb := 0.0
# How long a blast has been turning it over: above 0 forwards, below 0 backwards.
var tumbled := 0.0
# How far through the air somebody is whom the canyon has thrown up as it landed on its back, from 0 to 1. Below 0 for all
# others.
var airtime := -1.0
# The wind while the world turns: 1 blows hard from behind, -1 from ahead.
var gust := 0.0
# Where the free hand ended up, from its shoulder.
var reached := Vector3.ZERO
var _grip_bone := -1
var _grip_at := Vector3.ZERO
# Whether there's a floor under his feet.
var footed := true
# How many times as long and as thick as usual the arm is that punches, and how many turns a flip had behind it when
# that arm went back.
var pulled := 1.0
var brawn := 1.0
var _turned := Vector2.ZERO
# When that arm got all the way back.
var _cocked := INF
# Which way that punch goes. A dash has the aim to itself.
var blow := Vector2.RIGHT
# Set by an act that ends up on the ground, so that whatever hangs from the body comes to rest there as well. And how
# far the knees have gone over with somebody who falls on their back, from ahead to up.
var downed := false
var kneeward := 0.0
# How surely he has a wall at his back, and how fast he slides down one: 1 is as fast as everybody does.
var backed := 0.0
var skids := 0.0
# Set for a moment after a new body arrives, so its cloth starts at rest.
var fresh := 0.0

var dials := PackedFloat32Array()
var bones: Array[Transform3D] = []


func _init() -> void:
	dials.resize(DIALS)
	bones.resize(BONES)
	bones.fill(Transform3D.IDENTITY)


# --- Dials ---------------------------------------------------------------------------------------


func hips(x: float, y: float, lean: float, yaw := 0.0, roll := 0.0) -> void:
	dials[HIP_X] = x
	dials[HIP_Y] = y
	dials[LEAN] = lean
	dials[YAW] = yaw
	dials[ROLL] = roll


func torso(bend: float, twist := 0.0, side := 0.0) -> void:
	dials[BEND] = bend
	dials[TWIST] = twist
	dials[SIDE] = side


# The head holds its own angle, so it can stay on the target while the body rolls under it.
func head(nod: float, gaze := 0.0, cock := 0.0) -> void:
	dials[NOD] = nod
	dials[GAZE] = gaze
	dials[COCK] = cock


func near_foot(x: float, y: float, z: float, pitch := 0.0) -> void:
	dials[NEAR_X] = x
	dials[NEAR_Y] = y
	dials[NEAR_Z] = z
	dials[NEAR_PITCH] = pitch


func far_foot(x: float, y: float, z: float, pitch := 0.0) -> void:
	dials[FAR_X] = x
	dials[FAR_Y] = y
	dials[FAR_Z] = z
	dials[FAR_PITCH] = pitch


# Both legs by how far each is ahead of straight down, and how long, for somebody with nothing under their feet.
func legs(near: float, far: float, long: Vector2, point := 0.4) -> void:
	var from := Vector2(dials[HIP_X], dials[HIP_Y])
	near_foot(from.x + sin(near) * long.x, from.y - cos(near) * long.x, hip, point - near)
	far_foot(from.x + sin(far) * long.y, from.y - cos(far) * long.y, -hip, point - far)


# Both soles level and side by side, right where a dive hits.
func stomp(y: float, shake := 0.0) -> void:
	dials[TOES] = 0.2
	near_foot(-0.23 + shake, y, 0.14)
	far_foot(0.04 - shake, y, -0.14)


# Ducks down into the boots for the last moment before a dive.
func duck() -> void:
	var t := smoothstep(0.18, 0.28, since)
	dials[STRETCH] -= 0.14 * t
	dials[HIP_Y] -= 0.06 * t
	dials[NEAR_Y] += 0.06 * t
	dials[FAR_Y] += 0.06 * t


# Deep in the knees the moment it lands on somebody, and right up again three ticks later. Returns how
# far up that is, from 0 to 1.
func bounce() -> float:
	var up := smoothstep(-0.01, 0.05, since)
	stomp(0.0)
	dials[STRETCH] = lerpf(-0.14, 0.03, up)
	return up


# Lands flat on both boots, deep in the knees, and only then sinks to where the feet have just been put.
func slump() -> void:
	var goal := dials.slice(NEAR_X, SPLAY)
	var down := smoothstep(0.02, 0.09, since)
	stomp(0.0)
	for i: int in goal.size():
		dials[NEAR_X + i] = lerpf(dials[NEAR_X + i], goal[i], down)
	dials[STRETCH] -= 0.14 * exp(-28.0 * since)


# Hands are given from the shoulder. The pole is the side the elbow points to.
func gun(to: Vector3, pole: Vector3) -> void:
	for i: int in 3:
		dials[GUN_X + i] = to[i]
		dials[GUN_PX + i] = pole[i]


func off(to: Vector3, pole: Vector3) -> void:
	for i: int in 3:
		dials[OFF_X + i] = to[i]
		dials[OFF_PX + i] = pole[i]


# Flies after the free hand, held open: posed reaching straight up, then tipped over about the middle of the hitbox,
# so the hand gets exactly as far at every angle. Set the spine first. Returns where that puts the hips, to hang the
# legs from.
func soar() -> Vector2:
	dials[HOLD] = 0.0
	off(Vector3.UP * (arm + fore), Vector3(-1, 0, -0.3 * trigger))
	var from := _collar(-trigger)
	dials[SPIN] = PI * 0.5 - aim.angle()
	var low := inside(Vector3(0, -SUNK, 0))
	dials[HIP_X] = low.x - from.x
	dials[HIP_Y] = (0.5 + GRASP + low.y) / (1.0 + dials[STRETCH]) - from.y - (arm + fore) * 0.9995 - PALM_AT
	return Vector2(dials[HIP_X], dials[HIP_Y])


# An arm by its joints: the upper arm's angle ahead of straight down, then the bend.
func swing(angle: float, bent: float, out := 0.0, inward := 0.0) -> Array[Vector3]:
	var upper := Vector3(sin(angle), -cos(angle), out).normalized()
	var lower := Vector3(sin(angle + bent), -cos(angle + bent), out - inward).normalized()
	return [upper * arm + lower * fore, upper + Vector3(-0.08, 0, 0)]


func swing_off(angle: float, bent: float, out := 0.0, inward := 0.0) -> void:
	var held := swing(angle, bent, -out * trigger, -inward * trigger)
	off(held[0], held[1])


func swing_gun(angle: float, bent: float, out := 0.0, inward := 0.0) -> void:
	var held := swing(angle, bent, out * trigger, inward * trigger)
	gun(held[0], held[1])


# Both arms up and waving, over whatever the legs are doing.
func flail() -> void:
	var beat := clock * 15.0
	dials[HOLD] = 0.0
	swing_gun(2.55 + 0.55 * sin(beat), 0.45 + 0.35 * cos(beat), 0.45)
	swing_off(2.55 + 0.55 * cos(beat * 0.9), 0.45 + 0.35 * sin(beat * 0.9), 0.45)


# Puts the free hand on a point of another bone, or of the ground if the bone is -1.
func grab(bone: int, at: Vector3, pole := Vector3(-1, 0.1, 0)) -> void:
	_grip_bone = bone
	_grip_at = at
	dials[HOLD] = 1.0
	off(Vector3.ZERO, pole)


# A direction in the picture, as seen from inside a body that is tumbling and twirling.
func inside(way: Vector3) -> Vector3:
	return Basis(Vector3.UP, dials[TWIRL]) * Basis(Vector3.BACK, dials[SPIN]) * way


# The same for a body that has turned to where it's going as well. What a blade does is flat in the picture everywhere, because
# that's where it cuts.
func pictured(way: Vector3) -> Vector3:
	return Basis(Vector3.UP, bearing) * inside(way)


# The way to something that's ahead of him, for an arm that has to be in line with it in the picture. What it goes aside so that it
# doesn't cover him, it only does as long as he's seen from the side.
func onward(way: Vector3) -> Vector3:
	return Basis(Vector3.UP, -swerve) * Vector3(way.x, way.y, way.z * pow(cos(bearing + swerve), 2))


# Elbow by the ribs, forearm along the aim. A reach of 1 locks the arm out. A tumbling body turns under the arm, so set SPIN and
# TWIRL first and the arm turns back to stay on target.
func level(reach: float, out := 0.1) -> void:
	var upper := aim.rotated(-lerpf(0.10, 1.75, 1.0 - clampf(reach, 0, 1)))
	var high := inside(Vector3(upper.x, upper.y, out * trigger).normalized())
	gun(high * arm + inside(Vector3(aim.x, aim.y, 0)) * fore, high)


func _ease(dial: int, to: Vector3, pole: Vector3, by: float) -> void:
	for i: int in 3:
		dials[dial + i] = lerpf(dials[dial + i], to[i], by)
		dials[dial + 3 + i] = lerpf(dials[dial + 3 + i], pole[i], by)


# 0, up to 1 between the first two moments and back down between the last two.
static func _during(now: float, from: float, there: float, until: float, over: float) -> float:
	return smoothstep(from, there, now) * (1.0 - smoothstep(until, over, now))


# Puts a hand on a point in the picture once the chest is in place, so only from carry(). "dial" is the arm's first
# one and "side" its shoulder's, "trigger" for the gun's.
func _place(dial: int, side: float, at: Vector3, pole: Vector3, by := 1.0) -> void:
	_ease(dial, at - bones[CHEST] * (shoulder * Vector3(1, 1, side)), pole, by)


# Draws a fist back for a punch. "by" is how much of that is in place, and "strain" how much of the wait is over. The
# whole body winds up for it, so its shape alone says who is about to hit whom. If the body is busy, only the arm goes
# back.
func cock(by: float, strain: float, footing: Footing) -> void:
	if strain < 1.0:
		_cocked = clock
	if footing in [Footing.BUSY, Footing.WALLED]:
		_wind(by, strain, footing == Footing.WALLED)
		return
	if footing == Footing.FLYING:
		_hoist(by, strain)
		return
	var was := dials.duplicate()
	if pulled == 1.0:
		_turned = (Vector2(was[SPIN], was[TWIRL]) / TAU).round() * TAU
	was[SPIN] -= _turned.x
	was[TWIRL] -= _turned.y
	var far := lerpf(stretch_back.x, stretch_back.y, strain) * (1.0 - 0.25 * maxf(0.0, aim.y))
	rear_back(strain, footing, far)
	for i: int in DIALS:
		dials[i] = lerpf(was[i], dials[i], by)
	pulled = maxf(pulled, lerpf(1.0, far, by))


# All of that pose at once, over whatever the act has the legs and the head do. The front leg and the front hand
# stretch out at the target, and all the weight goes back over the other leg, which bends deeper until the punch goes
# off. The shoulders are turned away, and the fist is behind the back, clear of the head and nearer the camera than
# anything they're wearing, on an arm "far" times as long as usual. Whoever is running slides along like that. If they
# hold the punch back for longer, they run on bent legs.
func rear_back(strain: float, footing: Footing, far: float) -> void:
	var side := trigger if puncher == HAND else -trigger
	var angle := aim.angle()
	var low := maxf(0.0, -aim.y)
	var high := maxf(0.0, aim.y)
	var sunk := pow(strain, 1.5)
	var turn := lerpf(sideways.x, sideways.y, sunk) * side
	var reach := thigh + shin
	var runs := smoothstep(0.05, 0.25, clock - _cocked) if footing == Footing.RUNNING else 0.0
	var lean := lerpf(-(0.35 + 0.35 * high) * aim.x + 0.15 * maxf(0.0, -angle), 0.15, runs)
	var steps := dials.slice(NEAR_X, TOES)
	dials[SPIN] = 0.0
	hips(-lerpf(0.16, 0.345, sunk) * (1.0 - 0.6 * runs) * reach * aim.x, 0.51, 0.4 * lean, 0.8 * turn * (1.0 - runs))
	dials[BEND] = 0.6 * lean
	if footing == Footing.ALOFT:
		var ahead := clampf(1.2 + 0.6 * angle, 0.2, 1.35)
		var behind := -0.35 + (0.2 if angle > 0.0 else 0.35) * angle
		var long := Vector2(0.99 - 0.25 * high, lerpf(0.62, 0.50, sunk)) * reach
		if puncher == HAND:
			legs(ahead, behind, long)
		else:
			legs(behind, ahead, Vector2(long.y, long.x))
	else:
		dials[HIP_Y] = lerpf(0.66, 0.50, sunk) * reach
		if puncher == HAND:
			near_foot(0.51 * reach, 0.0, 0.06)
			far_foot(-0.42 * reach, 0.0, -0.06)
		else:
			near_foot(-0.42 * reach, 0.0, 0.12)
			far_foot(0.51 * reach, 0.0, -0.12)
	for i: int in steps.size():
		dials[NEAR_X + i] = lerpf(dials[NEAR_X + i], steps[i], runs)
	dials[TOES] = 0.35 * turn * (1.0 - runs)
	dials[ASTRIDE] = (1.0 if puncher == HAND else -1.0) * (1.0 - runs)
	dials[TWIST] = turn - dials[YAW] - dials[TWIRL]
	dials[SIDE] = 0.0
	dials[HOLD] = 0.0
	var shake := lerpf(0.02, 0.07, strain) * sin(clock * 55.0)
	var share := 0.7 + 0.15 * sunk if angle > 0.0 else 0.55
	var held := swing(-1.95 + share * angle + shake, -0.10, 0.35 * (1.0 - low))
	if puncher == HAND:
		_ease(GUN_X, inside(held[0]) * far, inside(held[1]), 1.0)
		off(inside(Vector3(aim.x, aim.y, -0.15 * side).normalized()) * (arm + fore) * 0.94, inside(Vector3(aim.y, -aim.x, 0)))
	else:
		level(0.8)
		off(inside(held[0]) * far, inside(held[1]))


# A dash goes on as it was, with the fist held out on the side away from the target. If that's along the body, it goes up
# instead, or nobody would see it against the legs.
func _hoist(by: float, strain: float) -> void:
	var side := trigger if puncher == HAND else -trigger
	var turn := aim.angle_to(-blow)
	var way := -1.0 if turn < -0.3 and turn > 0.3 - PI else 1.0
	var far := lerpf(stretch_back.x, stretch_back.y, strain)
	dials[BEND] -= 0.35 * way * by
	dials[TWIST] += 0.7 * coil * side * way * by
	var to := aim.rotated(way * clampf(absf(turn), 1.0, 2.0) + lerpf(0.02, 0.07, strain) * sin(clock * 55.0))
	var high := inside(Vector3(to.x, to.y, 0.2 * side).normalized())
	_ease(GUN_X if puncher == HAND else OFF_X, high * (arm + fore) * 0.97 * far, high + Vector3(-0.08, 0, 0), by)
	dials[HOLD] *= 1.0 - by
	pulled = maxf(pulled, lerpf(1.0, far, by))


# Only the arm, and the chest with it, over whatever the body is doing. With a wall behind, the fist goes up over the
# head.
func _wind(by: float, strain: float, walled: bool) -> void:
	var side := trigger if puncher == HAND else -trigger
	var shake := 0.05 * strain * sin(clock * 55.0)
	var held := swing(-3.5 + shake, 0.3, 0.35) if walled else swing(-1.95 + shake, -0.10, 0.35)
	if not walled:
		held = [inside(held[0]), inside(held[1])]
	_ease(GUN_X if puncher == HAND else OFF_X, held[0], held[1], by)
	if puncher == HAND:
		var ahead := Vector3(aim.x, aim.y, -0.15 * side).normalized()
		_ease(OFF_X, inside(ahead) * (arm + fore) * 0.94, inside(Vector3(aim.y, -aim.x, 0)), by)
	dials[HOLD] *= 1.0 - by
	dials[TWIST] += coil * side * by
	dials[BEND] -= 0.5 * by
	dials[HIP_X] -= 0.05 * by
	dials[HIP_Y] -= 0.05 * by


# Throws the whole body in behind its fist. Pose everything else first, for a punch that goes level along the floor:
# this turns all of it to the aim about the middle of the hitbox.
func thrust() -> void:
	dials[SPIN] = -aim.angle()
	var sag := inside(Vector3(0, -SUNK, 0)) + Vector3(0, SUNK, 0)
	for dial: int in [HIP_X, NEAR_X, FAR_X]:
		dials[dial] += sag.x
		dials[dial + 1] += sag.y
	reach_out()


# Puts the knuckles exactly where a punch hits, however far behind the body still is. The arm gets as long as that takes.
func reach_out() -> void:
	var side := trigger if puncher == HAND else -trigger
	var way := inside(Vector3(aim.x, aim.y, 0))
	var to := Vector3(0, 0.5, 0) + inside(Vector3(0, -SUNK, 0)) + way * (PUNCH - KNUCKLES)
	to -= Vector3(dials[HIP_X], dials[HIP_Y], 0) + _collar(side)
	var pole := inside(Vector3(aim.y, -aim.x, 0.3 * side))
	pulled = maxf(1.0, to.length() / (arm + fore) * 1.001)
	if puncher == HAND:
		gun(to, pole)
	else:
		dials[HOLD] = 0.0
		off(to, pole)


# Goes on over a fist that has already stopped, and comes back. The fist drops, as heavy as it is.
func overrun(by: float) -> void:
	var side := trigger if puncher == HAND else -trigger
	dials[LEAN] += 0.20 * by
	dials[BEND] += 0.25 * by
	dials[NOD] += 0.20 * by
	dials[TWIST] -= 0.45 * side * by
	dials[(GUN_X if puncher == HAND else OFF_X) + 1] -= 0.35 * by


# From the hips to the shoulder on this side.
func _collar(side: float) -> Vector3:
	return _bend(0.0).y * loin + _bend(0.5).y * trunk + _bend(1.0) * (shoulder * Vector3(1, 1, side))


# He throws his sword, t from 0 to 1.
func hurl(_t: float) -> void:
	pass


# A loop of (phase, x, y, pitch) keys, starting at phase 0.
static func loop(keys: Array, p: float) -> Vector3:
	p = fposmod(p, 1.0)
	var n := keys.size()
	var i := n - 1
	while keys[i].x > p:
		i -= 1
	var a: Vector4 = keys[(i + n - 1) % n]
	var b: Vector4 = keys[i]
	var c: Vector4 = keys[(i + 1) % n]
	var e: Vector4 = keys[(i + 2) % n]
	var ta := a.x - (1.0 if i == 0 else 0.0)
	var tc := c.x + (1.0 if i + 1 >= n else 0.0)
	var te := e.x + (1.0 if i + 2 >= n else 0.0)
	var span := tc - b.x
	var s := (p - b.x) / span
	var m := (c - a) / (tc - ta) * span
	var k := (e - b) / (te - b.x) * span
	var s2 := s * s
	var s3 := s2 * s
	var spot := b * (2 * s3 - 3 * s2 + 1) + m * (s3 - 2 * s2 + s) + c * (3 * s2 - 2 * s3) + k * (s3 - s2)
	return Vector3(spot.y, spot.z, spot.w)


# Both feet around one loop, half a turn apart.
func pace(keys: Array, p: float, near_z: float, far_z: float, reach := 1.0) -> void:
	var a := loop(keys, p)
	var b := loop(keys, p + 0.5)
	near_foot(a.x * reach, a.y, near_z, a.z)
	far_foot(b.x * reach, b.y, far_z, b.z)


# --- Bones ---------------------------------------------------------------------------------------


static func _frame(lean: float, yaw: float, roll: float) -> Basis:
	return Basis(Vector3.BACK, -lean) * Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, roll)


# The spine's own angle, from the hips at 0 to the chest at 1.
func _bend(share: float) -> Basis:
	var d := dials
	return _frame(d[LEAN] + d[BEND] * share, d[YAW] + d[TWIST] * share, d[ROLL] + d[SIDE] * share)


func solve(planted: bool) -> void:
	var d := dials
	var low := _bend(0.0)
	var mid := _bend(0.5)
	var high := _bend(1.0)
	var at := Vector3(d[HIP_X], d[HIP_Y], 0)
	bones[HIPS] = Transform3D(low, at)
	at += low.y * loin
	bones[WAIST] = Transform3D(mid, at)
	at += mid.y * trunk
	bones[CHEST] = Transform3D(high, at)
	bones[HEAD] = Transform3D(_frame(d[NOD], d[GAZE], d[COCK]), at + high * neck)
	bones[HAT] = bones[HEAD]
	bones[FACE] = bones[HEAD]
	carry()
	var from := at + high * (shoulder * Vector3(1, 1, trigger))
	var held := from + Vector3(d[GUN_X], d[GUN_Y], d[GUN_Z])
	var pole := Vector3(d[GUN_PX], d[GUN_PY], d[GUN_PZ])
	long = pulled
	var by := pulled if puncher == HAND else 1.0
	_limb(ARM, from, held, pole, arm * by, fore * by)
	from = at + high * (shoulder * Vector3(1, 1, -trigger))
	reached = Vector3(d[OFF_X], d[OFF_Y], d[OFF_Z])
	if d[HOLD] > 0.0:
		held = _grip_at if _grip_bone < 0 else bones[_grip_bone] * _grip_at
		reached = reached.lerp(held - from, d[HOLD])
	pole = Vector3(d[OFF_PX], d[OFF_PY], d[OFF_PZ])
	by = pulled if puncher == OFF_HAND else 1.0
	_limb(OFF_ARM, from, from + reached, pole, arm * by, fore * by)
	if pulled != 1.0:
		for bone: int in [_punching(), _punching() + 2]:
			bones[bone].basis.y *= pulled
	if brawn != 1.0:
		for i: int in 3:
			var bone := _punching() + i
			bones[bone].basis.x *= brawn
			bones[bone].basis.z *= brawn
	var heading := Basis(Vector3.UP, -d[TOES])
	for leg: int in 2:
		var side := 1.0 - 2.0 * leg
		var dial := NEAR_X + leg * 4
		var pitch := d[dial + 3]
		var sole := heading * Basis(Vector3.BACK, -pitch)
		var to := Vector3(d[dial], d[dial + 1] + ankle, d[dial + 2])
		if planted:
			# Whatever the pitch, neither toe nor heel sinks into the floor.
			var lowest := to.y - cos(pitch) * ankle - maxf(sin(pitch) * toe, -sin(pitch) * heel)
			to.y -= minf(0.0, lowest)
		var bone := THIGH + leg * 4
		var knee := heading * Vector3(1, 0.12, d[SPLAY] * side)
		knee = knee.lerp(Vector3(signf(d[ASTRIDE]), 0.1, 0.4) * side, absf(d[ASTRIDE]))
		if kneeward > 0.0:
			knee = Basis(Vector3.BACK, kneeward) * knee
		_limb(bone, bones[HIPS] * Vector3(0, 0, hip * side), to, knee, thigh, shin)
		bones[bone + 3].basis = sole


# The first bone of the arm that punches.
func _punching() -> int:
	return ARM if puncher == HAND else OFF_ARM


# Lets a stretched arm snap back to its own length, for a body that is about to come apart.
func snap() -> void:
	if long == 1.0:
		return
	var limb := _punching()
	var from := bones[limb].origin
	_limb(limb, from, from + (bones[limb + 3].origin - from) / long, bones[limb + 1].basis.x, arm, fore)
	bones[MITT].origin = bones[limb + 3].origin
	long = 1.0
	pulled = 1.0


# Two-bone reach. A limb's own +Y runs along it and its +X is the outside of the bend.
func _limb(bone: int, from: Vector3, to: Vector3, pole: Vector3, upper: float, lower: float) -> void:
	var line := to - from
	var far := line.length()
	line = line / far if far > 0.0001 else Vector3.DOWN
	far = clampf(far, absf(upper - lower) + 0.02, (upper + lower) * 0.9995)
	var side := pole - line * pole.dot(line)
	if side.length_squared() < 0.000001:
		side = Vector3.BACK.cross(line)
	side = side.normalized()
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	var out := sqrt(maxf(0.0, upper * upper - along * along))
	var joint := from + line * along + side * out
	var a := (line * along + side * out) / upper
	var b := (line * (far - along) - side * out) / lower
	var a_side := (side * along - line * out) / upper
	var b_side := (side * (far - along) + line * out) / lower
	var mid := (a + b).normalized()
	var mid_side := (a_side + b_side).normalized()
	# A mitred joint is wider than the limb, or the bend would pinch.
	var wide := minf(1.35, 1.0 / maxf(0.5, mid.dot(a)))
	bones[bone] = Transform3D(Basis(a_side, a, a_side.cross(a)), from)
	bones[bone + 1] = Transform3D(Basis(mid_side * wide, mid, mid_side.cross(mid)), joint)
	bones[bone + 2] = Transform3D(Basis(b_side, b, b_side.cross(b)), joint)
	bones[bone + 3] = Transform3D(Basis(b_side, b, b_side.cross(b)), from + line * far)


# Hangs each trail's links between its points. "stage" is the body's place in the upright figure.
func drape(stage: Transform3D) -> void:
	var back := stage.affine_inverse()
	for trail: Trail in trails:
		if downed:
			# Cloth is measured from the middle of the hitbox.
			trail.rest_on(-0.48)
		hang_trail(trail, back)


func hang_trail(trail: Trail, back := Transform3D.IDENTITY) -> void:
	for i: int in trail.spots.size() - 1:
		var a := back * trail.spots[i]
		var b := back * trail.spots[i + 1]
		var line := (b - a).normalized() if a != b else Vector3.UP
		var wide := Vector3.BACK.cross(line)
		wide = wide.normalized() if wide.length_squared() > 0.0001 else Vector3.UP
		var turn := trail.face
		if trail.flutter:
			turn += 0.55 * minf(1.0, trail.flutter * 4.0) * sin(clock * 9.0 - i * 1.1) * minf(1.0, i * 0.4)
		wide = wide.rotated(line, turn)
		bones[trail.first + i] = Transform3D(Basis(wide, line, wide.cross(line)), a)


# --- Overridden by each fighter --------------------------------------------------------------------


# Cross-sections up one bone, each given as (along, front, back, side).
static func rows(kit: Facet, bone: int, list: Array, sides := 6, turn := PI / 6) -> Array:
	kit.on(bone)
	var rings := []
	for row: Vector4 in list:
		rings.append(kit.ring(row.x, row.y, row.z, row.w, sides, turn))
	return rings


# An empty kit that knows this body: how it stands at ease and what it comes apart into.
func mould(serial: int) -> Facet:
	var made := Facet.new(serial)
	made.pieces = pieces()
	for i: int in DIALS:
		dials[i] = 0.0
	hips(0, thigh + shin + ankle, 0)
	near_foot(0, 0, hip)
	far_foot(0, 0, -hip)
	gun(Vector3(0, -arm - fore, 0), Vector3.LEFT)
	off(Vector3(0, -arm - fore, 0), Vector3.LEFT)
	solve(false)
	for trail: Trail in trails:
		var bone := bones[trail.root]
		trail.settle(bone * trail.at, (bone.basis * trail.rest).normalized())
	drape(Transform3D.IDENTITY)
	made.rest = bones.duplicate()
	return made


func build_mesh() -> ArrayMesh:
	return mould(1).build()


# What a fighter has only now and then: the fist they all punch with and the boots they all dive in, so nobody's are bigger.
func extras() -> ArrayMesh:
	var kit := mould(3)
	var gap := [Color("08083c"), Color("08083c"), Color("08083c")]
	kit.grain = 0.0
	# The heel of the hand, the dark that shows between the fingers and around the tip of the thumb,
	# the thumb.
	kit.paint(mitt)
	kit.on(MITT, Vector3(0, -0.015, 0))
	kit.box(Vector3(0.30, 0.17, 0.25), Vector2(1.15, 1.05))
	kit.paint(gap, 1.0)
	kit.on(MITT, Vector3(0, 0.13, -0.005))
	kit.box(Vector3(0.32, 0.24, 0.22))
	kit.on(MITT, Vector3(-0.015, 0.052, 0.140), Vector3(0, 0, 0.35))
	kit.box(Vector3(0.27, 0.14, 0.06))
	kit.paint(mitt)
	kit.on(MITT, Vector3(-0.065, 0.034, 0.165), Vector3(0, 0, 0.35))
	kit.box(Vector3(0.26, 0.08, 0.08), Vector2(0.9, 0.8))
	# Four curled fingers, each drawn from the side with the camera to the left of it.
	var curl := PackedVector2Array([Vector2(-0.130, 0.06), Vector2(-0.155, 0.17), Vector2(-0.120, 0.25),
		Vector2(-0.040, 0.28), Vector2(0.080, 0.27), Vector2(0.140, 0.20), Vector2(0.140, 0.04)])
	for i: int in 4:
		var taller: float = [-0.024, 0.008, 0.0, -0.040][i]
		kit.on(MITT, Vector3(-0.159 + 0.106 * i, taller, 0), Vector3(0, PI * 0.5, 0))
		kit.plate(curl, 0.062, 0.86)
	for side: int in 2:
		_boot(kit, BOOT + side, gap)
	return kit.build()


# One of the boots, with its origin under the ankle.
func _boot(_kit: Facet, _bone: int, _gap: Array) -> void:
	pass


func idle() -> void:
	pass


func run() -> void:
	pass


func leap() -> void:
	pass


func fall() -> void:
	pass


func flip() -> void:
	pass


func cling() -> void:
	pass


func kick() -> void:
	pass


func dash() -> void:
	pass


func slide() -> void:
	pass


func drop() -> void:
	pass


func launch() -> void:
	pass


func land() -> void:
	pass


func hurt() -> void:
	pass


func hang() -> void:
	pass


# Thrown through the air by a blast that hasn't hurt them: helpless.
func flung() -> void:
	pass


# Thrown up by the canyon as it lands, each in one of four ways of his own. He's upright again when "airtime" is 1.
func trick(_way: int) -> void:
	flung()


# Head over heels "rounds" times a second, backward if that's negative. It whips through upright, where anybody looks as
# if they'd just jumped, and lingers upside down, the longer the bigger "linger" is.
func wheel(rounds: float, linger := 0.6) -> void:
	var turn := tumbled * TAU * rounds
	dials[SPIN] = turn + linger * sin(turn)


# Pulls the whole body longer, from the middle of the hitbox and not from the feet.
func lengthen(by: float) -> void:
	var low := 0.5 / (1.0 + dials[STRETCH])
	dials[STRETCH] += by
	low -= 0.5 / (1.0 + dials[STRETCH])
	for dial: int in [HIP_Y, NEAR_Y, FAR_Y]:
		dials[dial] -= low


func win() -> void:
	pass


# What he still does when he's in two halves that haven't heard: the upper one with his arms and his face, the other one with his legs.
func encore() -> void:
	win()


# How he drags himself along by his arms when his upper half is all that's left of him.
func drag() -> void:
	encore()


# What he looks like once somebody has jumped on his head, before he gets squashed flat: see pancake.gd.
func pancake() -> void:
	stomp(0.0)


# The moment a punch is out: the whole body behind one fist.
func lunge() -> void:
	pass


# A dive in four parts: curled up in the air, boots first, standing on somebody's head, and down on
# one knee after missing it.
func tuck() -> void:
	pass


func boots() -> void:
	pass


func perch() -> void:
	pass


func kneel() -> void:
	pass


# After a match, on the podium: the winner's own show, over and over, and how a loser takes it.
func boast() -> void:
	pass


func sulk() -> void:
	pass


# Which piece each bone goes with.
func pieces() -> PackedInt32Array:
	return PackedInt32Array(PIECES)


# Which piece each one hangs from. It always has a lower number.
func parents() -> PackedInt32Array:
	var owners := pieces()
	var over := PackedInt32Array([PELVIS, PELVIS, RIBS, RIBS, GUN_ARM, RIBS, FREE_ARM, PELVIS, LEG, PELVIS, FAR_LEG])
	for trail: Trail in trails:
		if trail.loose:
			over.append(owners[trail.root])
	over.resize(32)
	over[HELD] = GUN_FORE
	return over


# Raw ends for both sides of every joint. They stay hidden until the body comes apart. Each is
# given as the radius there.
func stumps(kit: Facet, neck_wide: float, waist_wide: float, shoulder_wide: float, elbow_wide: float, hip_wide: float, knee_wide: float) -> void:
	kit.wound(CHEST, neck * Vector3(0.7, 0.98, 0), Vector3(0.2, 1, 0), neck_wide, SKULL)
	kit.wound(HEAD, Vector3(-0.005, 0.010, 0), Vector3.DOWN, neck_wide)
	kit.wound(WAIST, Vector3.ZERO, Vector3.UP, waist_wide, RIBS)
	kit.wound(CHEST, Vector3.ZERO, Vector3.DOWN, waist_wide)
	for side: float in [1.0, -1.0]:
		var limb := ARM if side == trigger else OFF_ARM
		var leg := THIGH if side > 0 else FAR_THIGH
		kit.wound(CHEST, shoulder * Vector3(1, 1, side * 0.85), Vector3(0, 0.15, side), shoulder_wide, PIECES[limb])
		kit.wound(limb, Vector3(0, -shoulder_wide * 0.9, 0), Vector3.DOWN, shoulder_wide)
		kit.wound(limb + 1, Vector3.ZERO, Vector3.UP, elbow_wide, PIECES[limb + 2])
		kit.wound(limb + 2, Vector3(0, 0.040, 0), Vector3.DOWN, elbow_wide)
		kit.wound(HIPS, Vector3(0, -hip_wide * 0.9, hip * side), Vector3(0, -1, 0.7 * side), hip_wide, PIECES[leg])
		kit.wound(leg, Vector3(0, -hip_wide * 0.4, 0), Vector3.DOWN, hip_wide)
		kit.wound(leg + 1, Vector3.ZERO, Vector3.UP, knee_wide, PIECES[leg + 2])
		kit.wound(leg + 2, Vector3(0, 0.055, 0), Vector3.DOWN, knee_wide)


# Runs once the spine and head are in place but before the arms, for bags a hand may hold.
func carry() -> void:
	pass


# Runs after the bones are solved, for hats, faces and bags that move on their own.
func fuss(_dt: float) -> void:
	pass


# What a sword is for. "t" is how far through a slash, from 0 to 1, and for the others how long it has been going on. "by" lets go
# of it, and "up" is how far they've got up again.
func slash(t: float, _by := 1.0) -> void:
	hurl(t)


# When the blade is in this spot of the picture, for those who have one.
func meets(t: float, _spot: Vector2, _seen: Transform3D, _high := 0.0) -> float:
	return t


func recoil(_t: float) -> void:
	pass


# What he does while his beam is out.
func fiddle(_t: float, _left: float, _footing: Footing) -> void:
	pass


# His shield has just taken a blow for him, or somebody else's has taken his.
func spared(_t: float, _free: float, _footing: Footing) -> void:
	pass


func denied(_t: float, _free: float, _footing: Footing) -> void:
	pass


func regain(_t: float) -> void:
	pass


func summon(_t: float, _by: float, _to: Vector2, _strain: float, _free: float, _footing: Footing) -> void:
	pass


func seize(_t: float, _to: Vector2, _footing: Footing) -> void:
	pass


func called_to() -> Vector3:
	return Vector3.ZERO


func pull(_t: float) -> void:
	kneel()


func daze(_t: float, _up := 0.0) -> void:
	hurt()


func squash(_t: float, _up := 0.0) -> void:
	land()


# What kind of sword it is: one with a beam at both ends, one that's too big for one hand, or one for each hand. Then where its
# light ends, from where it starts.
func wield(_double_ended: bool, _huge: bool, _both: bool, _light: Vector3) -> void:
	pass


# How he carries one of those while the rest of him does what it always does.
func bear(_footing: Footing) -> void:
	pass


# How he holds it while he waits: along the line where the next slash would go. "free" is how much of him has time for that, and
# "lying" how much of it he leaves to the sword alone.
func point_out(_free: float, _footing: Footing, _lying: float) -> void:
	pass


# Runs once, on the bones it died in, before the body comes apart: a face to pull, a bag to spill.
func wreck() -> void:
	pass
