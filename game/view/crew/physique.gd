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
# After the body's own come the fist everyone punches with, the open hand everyone dashes after and the
# boots everyone dives in, the near one first. Then what the power brings: a gun and a device for the
# back, with the parts of them that move. The undead carry nothing, so for them those are the hand that
# points out of a grave, its forearm, the broken floor around it and both forearms, down to the bone. Last
# come the other open hand, for a shot that is caught, the claws of the undead, the near one first, and their jaw.
const MITT := 40
const PALM := 41
const BOOT := 42
const GUN := 44
const PACK := 46
const BARE := 47
const OTHER_PALM := 49
const CLAW := 50
const JAW := 52
# How wide that fist is, and how far its knuckles are from the wrist.
const MITT_WIDE := 0.38
const KNUCKLES := 0.28
# How wide the open hand is, and how far its middle is from the wrist.
const PALM_WIDE := 0.36
const PALM_AT := 0.12
# How far a boot goes back and forward from the ankle, and how high up the leg goes into it.
const HEEL := 0.18
const CAP := 0.36
const SHAFT := 0.50
# How far a punch and an open hand reach from the middle of the hitbox, 30 px and 26, how far from it a caught
# shot hangs, and how far that middle is below the point a body turns about, at the size the stage draws a fighter.
const PUNCH := 30.0 / 32.0 / 1.35
const GRASP := 26.0 / 32.0 / 1.35
const CAUGHT := 22.0 / 32.0 / 1.35
const SUNK := 0.5 - 0.5 / 1.35
# How far from the middle of the hitbox a hand gets when it goes up for a Bro-Fu, and when it points
# at the other one. Hardly anybody's arm is that long, so it stretches, up to so many times its length.
const HAIL := 1.02
const POINT := 0.72
const LONGEST := 1.85
const SHORTEST := 0.75
# And how long one is that sticks out of the ground, or out of a loose head.
const LONE := 0.62

# What the undead show of their insides: the dark in there, bones and burning eyes.
const HOLLOW := [Color("0a0640"), Color("0a0640"), Color("0a0640")]
const IVORY := [Color("ffffff"), Color("f0f6ff"), Color("c4d2ff")]
const HOT := [Color.WHITE, Color.WHITE, Color.WHITE]

# The pieces a body comes apart into. Loose cloth and bags follow, one piece each.
enum { PELVIS, RIBS, SKULL, GUN_ARM, GUN_FORE, FREE_ARM, FREE_FORE, LEG, CALF, FAR_LEG, FAR_CALF, LOOSE, HELD = 29, WORN = 30 }
const PIECES := [
	PELVIS, PELVIS, RIBS, SKULL,
	GUN_ARM, GUN_ARM, GUN_FORE, GUN_FORE, FREE_ARM, FREE_ARM, FREE_FORE, FREE_FORE,
	LEG, LEG, CALF, CALF, FAR_LEG, FAR_LEG, FAR_CALF, FAR_CALF,
	SKULL, SKULL,
]

# Angles are radians. A positive lean, bend or nod tips forward; a positive yaw, twist or gaze
# turns toward the camera; a positive foot pitch points the toe down. Astride, the knees point apart, the near one
# ahead, or behind for -1. Only the bros have a blade, which points along BLADE, and a free hand that can open.
enum {
	HIP_X, HIP_Y, LEAN, YAW, ROLL, BEND, TWIST, SIDE, NOD, GAZE, COCK,
	NEAR_X, NEAR_Y, NEAR_Z, NEAR_PITCH, FAR_X, FAR_Y, FAR_Z, FAR_PITCH, TOES, SPLAY,
	GUN_X, GUN_Y, GUN_Z, GUN_PX, GUN_PY, GUN_PZ,
	OFF_X, OFF_Y, OFF_Z, OFF_PX, OFF_PY, OFF_PZ,
	STRETCH, SPIN, TWIRL, FLARE, HOLD, GAPE, ASTRIDE, BLADE_X, BLADE_Y, BLADE_Z, TWIN_X, TWIN_Y, TWIN_Z, OPEN, DIALS,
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
# How far the resting elbow folds back from the line of fire.
var fold := 1.75
# How far the waiting forearm is cocked up from the line of fire, for a fist held high.
var guard := 0.0
# What only this body has on the arm that fires, if anything.
var sleeve := -1
# What the gun goes on, and where on that. Then where the device goes, from the chest.
var holder := HAND
var grasp := Vector3(0, 0.05, 0)
var saddle := Vector3(-0.28, 0.05, 0)
# And where while the back is against a wall, from the feet.
var porch := Vector3(0.47, 0.34, 0)
# The hand that punches, how far the chest winds up with it and what colour its glove is.
var puncher := HAND
var coil := 1.25
# The same with the whole body behind it: how far the chest turns away from side-on, and how many times its own length
# the arm gets, at first and right before the punch.
var sideways := Vector2(0.9, 1.3)
var stretch_back := Vector2(1.15, 1.45)
# How many times its own length that arm is, and how far it's up for a Bro-Fu. See hail().
var long := 1.0
var hailed := 0.0
var mitt: Array = [Color.WHITE, Color.WHITE, Color.WHITE]
# Ground covered by one full stride of both legs.
var gait := 2.8
# How much longer a landing takes when it was a deep fall, in seconds.
var lands := 0.14
# The air that keeps loose cloth alive: how fast it blows back, and up.
var breeze := Vector2(2.6, 1.2)
var trails: Array[Trail] = []
# Inks for the hands, the shimmer and the pieces, brightest first.
var glow_ink := Color.WHITE
# The colours that say whose fighter this is, which take over at play size: the lit side, the shaded
# side, the far leg, and the bright line round everybody who is still in play.
var by_day: Array[Color] = [Color("2f9bff"), Color("1440c8"), Color("0c2498"), Color("b8ecff")]
var by_night: Array[Color] = [Color("3fa6ff"), Color("1c5cf0"), Color("1440c8"), Color("b8ecff")]
# The lines round a small body, by day and by night: how thick the dark one is, where 1 is 1.5 pixels
# on a 720-high screen, and how many pixels of bright line go round that. What's left of the dead has
# only a dark one (see wreck.gd), so in the thick of it the bright ones are the ones to watch.
var lines: Array[Vector2] = [Vector2(1.0, 1.8), Vector2(0.8, 2.0)]
# How much light a small facet needs to count as lit, and how gradually it gets there.
var split := 0.4
var soft := 0.07
# What the brightest facets catch, how much of it, and how bright they have to be.
var glint := Vector4(1.0, 0.99, 0.88, 0.35)
var spark := 0.84
# Blood on it, which has to show.
var blood := Color(0.88, 0.03, 0.22)
# How bloody the undead stay, and how far their own colour pales towards the line around them.
var stained := 0.3
var ashen := 0.0
# How far their jaw drops. For a bite the head gets "maw" times as big, with everything in "crown" on it, on a neck
# "crane" longer, and the arms get "span" times as long. On its way to somebody the head hangs "sink" lower.
var yawn := 0.085
var maw := 1.9
var crane := 0.10
var sink := 0.08
var span := 1.5
var crown := [HEAD, HAT, FACE]
# How square a loose head is, from an egg at 0 to a box at 1.
var boxy := 0.2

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
var jolt := 0.0
var armed := 1.0
# How far the sword in his hand has gone out: 0 while it's lit, and at 1 there's only the hilt.
var doused := 0.0
var thud := 0.0
# How far a bro throws himself at whoever he has just hit when his arm alone doesn't get there: forward, up and towards us. The
# last one is up to whoever puts him into the picture, and only on the canyon's back is there any need for it.
var nearer := Vector3.ZERO
# The hero whose power it has, or 0. See suits.gd.
var suit := 0
# Whether the firing arm is on target. Otherwise the gun lies the way the hand does.
var sighted := false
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
# Which way a raised hand goes in the picture, how far, and how much it has come down to point.
var _hail_way := Vector2.UP
var _hail_far := HAIL
var _lowered := 0.0
# A caught shot: whether it's held standing on the floor, and how much longer, or how long ago it left below 0. How many
# times as long as usual both arms are for it. Then, for the free hand and for the gun hand, which way the thumb goes,
# where 1 is down while it points ahead, and which way the open hand points if that isn't straight on from the forearm.
var footed := true
var let_go := 1.0
var tug := 1.0
# How many times as long and as thick as usual the arm is that punches, and how many turns a flip had behind it when
# that arm went back.
var pulled := 1.0
var brawn := 1.0
var _turned := Vector2.ZERO
# When that arm got all the way back.
var _cocked := INF
# Which way that punch goes. A dash has the aim to itself.
var blow := Vector2.RIGHT
var thumbs := Vector2.ONE
var palms: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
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
	sighted = false


func off(to: Vector3, pole: Vector3) -> void:
	for i: int in 3:
		dials[OFF_X + i] = to[i]
		dials[OFF_PX + i] = pole[i]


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


# Somebody undead: one arm reaching out below the face and the other hanging, both with limp hands, a head that
# lolls and a foot that drags. "rear" is how far one has reared up for its pounce: it turns its face on you, with a
# claw on either side.
func haunt(walking: bool, aloft: bool, rear: float) -> void:
	var up := smoothstep(0.0, 1.0, rear)
	var sway := sin(TAU * stride) if walking else sin(clock * 2.6)
	if walking:
		dials[LEAN] *= 0.4
		dials[HIP_Y] -= 0.06
		dials[NEAR_Y] *= 0.7
		dials[FAR_Y] *= 0.15
		dials[FAR_PITCH] = maxf(dials[FAR_PITCH], 0.5)
	else:
		slouch(aloft)
	dials[HIP_X] += 0.06 * up
	dials[LEAN] += lerpf(0.10 + 0.04 * sway, -0.30, up)
	torso(lerpf(0.14, -0.25, up), 0.35 - dials[YAW], (0.14 if walking else 0.08) * sway * (1.0 - up))
	head(lerpf(0.42, -0.20, up), maxf(dials[GAZE], lerpf(0.8, 1.25, up)), 0.42 * sway * (1.0 - up))
	dials[HOLD] = 0.0
	dials[GAPE] = lerpf(0.22 + 0.07 * sin(clock * 5.0), 0.85, up)
	tug = maxf(tug, lerpf(1.0, span, 0.5 * up))
	# 0 is the free, near hand and 1 the one for the gun, the same order as in "palms". They stay apart, or they look
	# like one. The near one swings down and round to come up behind the head.
	for i: int in 2:
		var angle := lerpf(-0.90 if i == 0 else 0.15, -3.49 if i == 0 else 0.35, up) + 0.10 * sin(clock * 3.1 + 2.0 * i)
		var way := Vector2.from_angle(angle)
		var to := inside(Vector3(way.x, way.y, 0)) * (arm + fore) * 0.92 * tug
		var pole := inside(Vector3(way.y, -way.x, 0)) if i == 1 or up < 0.5 else inside(Vector3(-way.y, way.x, 0))
		if i == 0:
			off(to, pole)
		else:
			gun(to, pole)
		thumbs[i] = -1.0 if i == 1 and up > 0.5 else 1.0
		way = Vector2.from_angle(lerpf(angle - 0.6, -4.53 if i == 0 else 1.45, up))
		palms[i] = inside(Vector3(way.x, way.y, 0))


# How one stands, or hangs in the air: its own way, because P1 idles in a sprinter's crouch and P4 on one leg. No
# higher than this, or the chest leaves the hitbox. Only with the feet this far apart are the legs stiff.
func slouch(aloft: bool) -> void:
	dials[TOES] = 0.2
	dials[SPIN] = 0.0
	dials[TWIRL] = 0.0
	dials[SPLAY] = 0.0
	hips(-0.03, 0.60, 0.0, 0.35)
	near_foot(-0.20 if aloft else -0.46, 0.06 if aloft else 0.0, hip, 0.9 if aloft else 0.0)
	far_foot(0.14 if aloft else 0.34, -0.02 if aloft else 0.0, -hip, 0.7 if aloft else 0.0)


# Over the pose of a dash: a face full of teeth, turned to you, with a claw above and one below. The near
# hand goes below, so nothing hides the mouth.
func pounce() -> void:
	dials[HOLD] = 0.0
	dials[GAPE] = 1.0
	torso(-0.15, 0.5 - dials[YAW], 0)
	head(-1.45 + 0.5 * aim.angle(), 1.2)
	tug = maxf(tug, lerpf(1.0, span, smoothstep(0.0, 0.10, since)))
	for i: int in 2:
		var side := trigger if i == 0 else -trigger
		var way := aim.rotated(lerpf(1.9, 1.45 if i == 0 else 1.25, smoothstep(0.0, 0.35, since)) * side)
		var to := inside(Vector3(way.x, way.y, 0)) * (arm + fore) * 0.92 * tug
		var pole := inside(Vector3(-aim.x, -aim.y, 0))
		if i == 0:
			off(to, pole)
		else:
			gun(to, pole)
		# The fingers hook towards the mouth.
		thumbs[i] = side
		way = aim.rotated(0.1 * side)
		palms[i] = inside(Vector3(way.x, way.y, 0))


# Where the jaw of the undead is, seen from the head: shut at 0, wide open at 1.
func jaw(open: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, -yawn * open, 0))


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


# The free arm, given in the picture however the body is turned.
func fling(angle: float, bent: float, out := 0.0) -> void:
	var held := swing(angle, bent, out)
	off(inside(held[0]), inside(held[1]))


# Elbow by the ribs, forearm down the line of fire. A reach of 1 locks the arm out. A tumbling body
# turns under the arm, so set SPIN and TWIRL first and the arm turns back to stay on target.
func level(reach: float, out := 0.1) -> void:
	var rest := 1.0 - clampf(reach, 0, 1)
	var upper := aim.rotated(-lerpf(0.10, fold, rest))
	var lower := aim.rotated(guard * rest * maxf(0.0, aim.x))
	var high := inside(Vector3(upper.x, upper.y, out * trigger).normalized())
	gun(high * arm + inside(Vector3(lower.x, lower.y, 0)) * fore, high)
	sighted = true


# Chest, head and firing arm follow the aim whatever the legs are doing. "open" turns the chest
# to the camera and "gaze" the face.
func sight(lean: float, ready := 0.36, open := 0.50, gaze := 0.32, follow := 0.34) -> void:
	var angle := aim.angle()
	dials[BEND] = lean - angle * follow - jolt * 0.16
	dials[TWIST] = open - trigger * jolt * 0.50 - dials[YAW]
	head(-angle * 0.62 + 0.04, gaze, 0.0)
	level(ready + jolt * (1.0 - ready))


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


# Goes from the pose "driven", which is what the shot does to a body, to the one that's set now, which is what the body
# does to the shot. Both are made for one that comes in level, and this turns them to where it really comes from, about
# the middle of the hitbox. On the floor the feet stay where they are and the body leans back instead. The longer a
# shot takes to stop, the harder it shakes. Set everything but the hands first. Leaning back this much of the way for
# one from above keeps the hands off the face.
func brace(driven: PackedFloat32Array, back := 0.55) -> void:
	var push := shove()
	for i: int in DIALS:
		dials[i] = lerpf(driven[i], dials[i], push)
	var angle := aim.angle()
	var press := exp(-since * 30.0)
	var after := smoothstep(0.0, 0.05, -let_go)
	var strain := (1.0 - push) * lerpf(0.016, 0.034, smoothstep(0.15, 0.35, since + let_go))
	dials[STRETCH] = -0.12 * press
	dials[HIP_X] += 0.07 * press + 0.08 * after + strain * sin(clock * 80.0)
	dials[LEAN] += 0.12 * after + 2.0 * strain * sin(clock * 97.0)
	if footed:
		var share := back if angle > 0.0 else 0.30
		dials[SPIN] = 0.0
		dials[LEAN] -= angle * share
		dials[BEND] -= angle * 0.20
		dials[NOD] -= angle * (1.0 - share)
	else:
		# Under a shot from above, a body hangs.
		dials[SPIN] = -angle * (0.55 if angle > 0.0 else 1.0)
		dials[NOD] -= (angle + dials[SPIN]) * 0.7
	var sag := inside(Vector3(0, -SUNK, 0)) + Vector3(0, SUNK, 0)
	for dial: int in [HIP_X, NEAR_X, FAR_X]:
		dials[dial] += sag.x
		dials[dial + 1] += sag.y


# How far into sending it back a body is with a shot in its hands, from 0 to 1. It goes to meet the shot, is driven
# back within three ticks however hard it leans in, and throws itself behind the shot for the last three.
func shove() -> float:
	return maxf(smoothstep(0.05, 0.0, since), smoothstep(0.05, 0.0, let_go))


# Puts both hands on that shot, the heels of them behind it and the fingers spread this far apart: the free one, which
# is the near one, over the top with its elbow out, and the other one underneath. For a shot from above they swap, or
# the near arm would hide the face. The wrists are given from its middle, as if it came in level. The arms get this many
# times as long as usual, and longer still after a shot that has just left.
func clasp(free: Vector3, other: Vector3, spread := 0.60, far := 1.15) -> void:
	var push := shove()
	var after := smoothstep(0.0, 0.05, -let_go)
	var over := 1.0 if aim.angle() < 0.5 else -1.0
	tug = lerpf(far, 1.32, after)
	thumbs = Vector2(over, -over)
	var turn := Basis(Vector3.BACK, aim.angle())
	var tall := 1.0 + dials[STRETCH]
	var ball := Vector3(aim.x, aim.y, 0) * (CAUGHT + 0.12 * after) - Vector3(0, SUNK, 0)
	# It swells until it's off.
	var size := Vector3(1, over, 1) * lerpf(0.88, 1.0, push)
	var spots: Array[Vector3] = []
	for i: int in 2:
		var wrist := (free if i == 0 else other) * size
		spots.append(inside(ball + turn * wrist) * Vector3(sqrt(tall), 1.0 / tall, sqrt(tall)) + Vector3(0, 0.5 / tall, 0))
		var way := Vector2.from_angle(spread * thumbs[i])
		palms[i] = inside(turn * Vector3(way.x, way.y, 0))
	grab(-1, spots[0], inside(turn * Vector3(-0.25, lerpf(over, -1.0, push), 0.5)))
	var from := Vector3(dials[HIP_X], dials[HIP_Y], 0) + _bend(0.0).y * loin + _bend(0.5).y * trunk + _bend(1.0) * (shoulder * Vector3(1, 1, trigger))
	gun(spots[1] - from, inside(turn * Vector3(-0.3, -over, -0.3)))


# Holds the fist up above everybody's heads for a Bro-Fu, whatever the legs are doing, and pumps it
# until the other one is up as well. As "hum" goes to 1 it comes down to point at them. This turns the
# rest of the body to it, and solve() puts the arm there.
func hail(by: float, hum: float, walled: bool) -> void:
	hailed = by
	_lowered = smoothstep(0.0, 0.3, hum)
	var pump := sin(clock * 15.0) * (1.0 - _lowered)
	var angle := lerp_angle(PI * 0.5 + 0.15 * (grip if walled else -1.0), aim.angle(), _lowered)
	_hail_way = Vector2.from_angle(angle + 0.05 * hum * sin(clock * 70.0))
	_hail_far = lerpf(HAIL + 0.03 * pump, POINT, _lowered)
	dials[HOLD] *= 1.0 - by
	var open := 1.1 if puncher == HAND else lerpf(0.8, -0.2, _lowered)
	dials[TWIST] = lerpf(dials[TWIST], open - dials[YAW], by)
	dials[BEND] -= (0.06 + 0.15 * _lowered) * by
	dials[NOD] -= 0.22 * by * (1.0 - _lowered)
	dials[HIP_Y] += (0.015 * pump - 0.045) * by


# The arm that's up, straight from its shoulder. The hand gets as far for everybody, unless a shoulder
# is too far down for it.
func _salute(limb: int, from: Vector3, to: Vector3, pole: Vector3) -> void:
	var turn := Basis(Vector3.UP, dials[TWIRL]) * Basis(Vector3.BACK, dials[SPIN])
	var middle := Vector3(0, 0.5 / (1.0 + dials[STRETCH]), 0) + turn * Vector3(0, -SUNK, 0)
	var at := turn.inverse() * (from - middle)
	var way := Vector3(_hail_way.x, _hail_way.y, 0)
	var beside := Vector3(at.x, at.y, 0)
	beside -= way * beside.dot(way)
	# Pointing up or down it clears the head or the knees by at least the length of an arm.
	var far := maxf(_hail_far, (at.dot(way) + arm + fore) * _lowered)
	# Nearer the camera than the head it goes past. An arm that leans out of the picture for that looks
	# shorter, so it's raised by as much as its fist loses.
	var goal := way * far + beside + Vector3(0, 0, maxf(at.z + 0.05, 0.16))
	goal += way * KNUCKLES * (1.0 - (goal - at).normalized().dot(way))
	to = to.lerp(middle + turn * goal, hailed)
	pole = pole.lerp(turn * Vector3(way.y, -way.x, 0), hailed)
	long = lerpf(1.0, clampf(from.distance_to(to) / (arm + fore) * 1.01, SHORTEST, LONGEST), hailed)
	_limb(limb, from, to, pole, arm * long, fore * long)
	for bone: int in [limb, limb + 2]:
		bones[bone].basis.y *= long


# An overhand throw of the empty gun, t from 0 to 1.
func hurl(t: float) -> void:
	var held := swing(lerpf(-2.4, aim.angle() - 1.5 * PI, t), lerpf(-0.6, 0.0, t), 0.15 * trigger)
	gun(inside(held[0]), inside(held[1]))
	dials[TWIST] -= trigger * lerpf(-0.6, 0.5, t)
	dials[BEND] += lerpf(-0.2, 0.2, t)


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
	long = pulled * tug if pulled != 1.0 else 1.0
	if hailed > 0.0 and puncher == HAND:
		_salute(ARM, from, held, pole)
	else:
		var by := tug * (pulled if puncher == HAND else 1.0)
		_limb(ARM, from, held, pole, arm * by, fore * by)
	from = at + high * (shoulder * Vector3(1, 1, -trigger))
	reached = Vector3(d[OFF_X], d[OFF_Y], d[OFF_Z])
	if d[HOLD] > 0.0:
		held = _grip_at if _grip_bone < 0 else bones[_grip_bone] * _grip_at
		reached = reached.lerp(held - from, d[HOLD])
	pole = Vector3(d[OFF_PX], d[OFF_PY], d[OFF_PZ])
	if hailed > 0.0 and puncher == OFF_HAND:
		_salute(OFF_ARM, from, from + reached, pole)
	else:
		var by := tug * (pulled if puncher == OFF_HAND else 1.0)
		_limb(OFF_ARM, from, from + reached, pole, arm * by, fore * by)
	if tug != 1.0:
		for bone: int in [ARM, FORE, OFF_ARM, OFF_FORE]:
			bones[bone].basis.y *= tug
	if pulled != 1.0 and hailed <= 0.0:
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


# That arm by itself, from one spot: the upper half along "stem" and the rest along "way", directions
# in the picture. "big" is how much of its full size it is.
func lone(from: Vector3, stem: Vector3, way: Vector3, big: float) -> void:
	var limb := _punching()
	long = LONE / (arm + fore)
	var bent := stem + Vector3(way.y, -way.x, 0) * 0.01
	_limb(limb, from, from + (stem * arm + way * fore) * long * 0.98 * big, bent, arm * long * big, fore * long * big)
	for i: int in 4:
		bones[limb + i].basis *= Basis.from_scale(Vector3(big, big * long if i % 2 == 0 else big, big))


# The hand out of a grave: which way it points in the picture, y up, and how long it has been up. "down" is -1 when
# the floor is overhead.
func point(way: Vector2, out: float, down: float) -> void:
	var grown := smoothstep(0.0, 0.10, out)
	var big := 1.2 * maxf(0.01, grown * (1.0 + 0.5 * sin(PI * grown)))
	way = way.rotated(lerpf(0.03, 0.09, smoothstep(0.2, 1.0, out)) * sin(clock * 60.0))
	var ahead := Vector3(way.x, way.y, 0)
	var stem := Vector3(0.30 * way.x, down, 0).normalized()
	var wrist := (stem * 0.36 + ahead * 0.03 * maxf(0.0, sin(clock * 14.0))) * big
	var side := stem.cross(Vector3.BACK)
	# The thumb is always on the upper side.
	var thumb := Vector3(-way.y, way.x, 0) * down * (1.0 if way.x >= 0.0 else -1.0)
	var size := Basis.from_scale(Vector3.ONE * big)
	bones[GUN] = Transform3D(Basis(thumb, ahead, thumb.cross(ahead)) * size, wrist)
	bones[GUN + 1] = Transform3D(Basis(side, stem, side.cross(stem)) * size, Vector3.ZERO)
	bones[PACK] = Transform3D(Basis(Vector3.RIGHT, 0.0 if down > 0.0 else PI) * size, Vector3.ZERO)


# Lets stretched arms snap back to their own length, for a body that is about to come apart.
func snap() -> void:
	for limb: int in [ARM, OFF_ARM]:
		var by := long if long != 1.0 and limb == _punching() else tug
		# A cannon never stretches.
		if by == 1.0 or (limb == ARM and holder != HAND):
			continue
		var from := bones[limb].origin
		_limb(limb, from, from + (bones[limb + 3].origin - from) / by, bones[limb + 1].basis.x, arm, fore)
	if long != 1.0:
		bones[MITT].origin = bones[_punching() + 3].origin
	long = 1.0
	tug = 1.0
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


# A strip of cloth along a trail: one width per joint, folded down its middle. A last width of 0
# is a point, a fork cuts a notch that deep into the last link, a slash cuts it on the slant, and a
# hem runs down the leading edge.
static func ribbon(kit: Facet, trail: Trail, widths: Array, depth: float, front: Array, back: Array, fork := 0.0, slash := 0.0, hem := []) -> void:
	var rims := []
	for i: int in widths.size():
		var bone := trail.first + mini(i, widths.size() - 2)
		var y := trail.link if i == widths.size() - 1 else 0.0
		var wide: float = widths[i]
		var crease := depth * wide * (1.0 if i % 2 else 0.45)
		var end := trail.link if i == widths.size() - 1 else 0.0
		var rim := [Vector3(wide, y - slash * end, -crease), Vector3(wide * 0.1, y - (fork + slash * 0.5) * end, crease), Vector3(-wide, y, -crease)]
		if hem:
			rim.insert(1, rim[0].lerp(rim[1], 0.24))
		rims.append([bone] + rim)
	for i: int in rims.size() - 1:
		var a: Array = rims[i]
		var b: Array = rims[i + 1]
		for j: int in a.size() - 2:
			var trimmed := j == 0 and not hem.is_empty()
			var p: Vector3 = a[1 + j]
			var q: Vector3 = a[2 + j]
			var r: Vector3 = b[1 + j]
			var s: Vector3 = b[2 + j]
			kit.paint(hem if trimmed else front)
			kit.tri(p, q, r, a[0], a[0], b[0])
			kit.tri(q, s, r, a[0], b[0], b[0])
			kit.paint(hem if trimmed else back)
			kit.tri(p, r, q, a[0], b[0], a[0])
			kit.tri(q, r, s, a[0], b[0], b[0])


# A standing sheet between two edges, one swatch outside and one inside: collars, visors.
static func _sheet(kit: Facet, low: Array, high: Array, outside: Array, inside: Array) -> void:
	for i: int in low.size() - 1:
		kit.paint(outside)
		kit.quad(low[i], high[i], high[i + 1], low[i + 1])
		kit.paint(inside)
		kit.quad(low[i], low[i + 1], high[i + 1], high[i])


# A closed hand, thumb side forward.
static func _fist(kit: Facet, bone: int, size: float) -> void:
	kit.on(bone, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * size)
	kit.hull([
		Vector3(0.022, -0.012, 0.024), Vector3(0.022, -0.012, -0.024), Vector3(-0.022, -0.012, 0.024), Vector3(-0.022, -0.012, -0.024),
		Vector3(0.036, 0.034, 0.030), Vector3(0.036, 0.034, -0.030), Vector3(-0.036, 0.024, 0.030), Vector3(-0.036, 0.024, -0.030),
		Vector3(0.026, 0.070, 0.026), Vector3(0.026, 0.070, -0.026), Vector3(-0.024, 0.064, 0.026), Vector3(-0.024, 0.064, -0.026),
	])
	kit.hull([Vector3(0.026, 0.004, 0.012), Vector3(0.026, 0.004, -0.014), Vector3(0.046, 0.016, 0.014), Vector3(0.046, 0.016, -0.012), Vector3(0.050, 0.052, 0.006), Vector3(0.036, 0.056, -0.010)])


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


# What a fighter has only now and then: the fist they all punch with, the open hands they all dash and
# catch with and the boots they all dive in, so nobody's are bigger.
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
	_paw(kit, PALM, gap)
	if holder == HAND:
		_paw(kit, OTHER_PALM, gap)
	for side: int in 2:
		_boot(kit, BOOT + side, gap)
	return kit.build()


# What the undead show of their insides, and the hand that comes up out of a grave. Ask a new body for it.
func bared() -> ArrayMesh:
	var kit := mould(4)
	_grave_hand(kit, by_night[0])
	# Bone stays white and hollows dark however small they are, or both sink into the colour of the body.
	kit.loud = [IVORY, HOLLOW, HOT]
	kit.paint(IVORY, 0.7)
	for i: int in 2:
		kit.skin(rows(kit, BARE + i, [Vector4(0.0, 0.066, 0.066, 0.060), Vector4(0.05, 0.036, 0.036, 0.036),
			Vector4(fore - 0.055, 0.036, 0.036, 0.036), Vector4(fore - 0.005, 0.066, 0.066, 0.060)]))
		_claw(kit, CLAW + i)
	grim(kit)
	return kit.build()


# That hand: it points, and it has a crown of shards round its wrist in "ink".
func _grave_hand(kit: Facet, ink: Color) -> void:
	var gap := [Color("08083c"), Color("08083c"), Color("08083c")]
	kit.grain = 0.0
	# Its +Z flips with its direction, so both sides are the same. +X is the thumb's side.
	kit.paint(gap, 1.0)
	kit.on(GUN, Vector3(-0.09, 0.17, 0))
	kit.box(Vector3(0.24, 0.22, 0.15))
	kit.paint(mitt)
	kit.on(GUN, Vector3(-0.01, 0.08, 0))
	kit.box(Vector3(0.24, 0.20, 0.17), Vector2(1.25, 1.1))
	kit.on(GUN, Vector3(0.095, 0.36, 0))
	kit.box(Vector3(0.11, 0.42, 0.12), Vector2(0.8, 0.8))
	for i: int in 3:
		kit.on(GUN, Vector3(-0.005 - 0.085 * i, 0.235, 0))
		kit.box(Vector3(0.072, 0.14, 0.20))
	kit.on(GUN, Vector3(0.175, 0.12, 0), Vector3(0, 0, -0.75))
	kit.box(Vector3(0.075, 0.20, 0.10))
	kit.skin(rows(kit, GUN + 1, [Vector4(0.0, 0.085, 0.085, 0.085), Vector4(0.20, 0.080, 0.080, 0.080), Vector4(0.34, 0.095, 0.095, 0.095)]))
	cuff(kit)
	# The camera sees the floor edge on, so a flat crack wouldn't show.
	kit.paint([ink, ink, ink], 1.0)
	for i: int in 5:
		var x := -0.22 + 0.11 * i
		var tall: float = [0.10, 0.14, 0.08, 0.13, 0.09][i]
		kit.on(PACK, Vector3(x, 0, 0.02 * (i % 2)), Vector3(0, 0, -2.2 * x))
		kit.spike(kit.ring(0.0, 0.045, 0.045, 0.05, 4), Vector3(0, tall, 0))


# A chest you can count the ribs of. "list" are its own cross-sections there, as rows() takes them.
func _cage(kit: Facet, list: Array, sides := 6, turn := PI / 6, wide := 1.04) -> void:
	var low: float = list[0].x + 0.008
	var high: float = list[-1].x - 0.008
	kit.paint(HOLLOW, 1.0)
	var band := [_between(list, low, wide)]
	for row: Vector4 in list.slice(1, -1):
		band.append(Vector4(row.x, row.y * wide, row.z * wide, row.w * wide))
	band.append(_between(list, high, wide))
	kit.skin(rows(kit, CHEST, band, sides, turn))
	kit.paint(IVORY, 0.8)
	# Two bold ones. A third would leave no dark between them from as far away as anybody plays.
	for i: int in 2:
		var y := lerpf(low, high, (i + 0.5) / 2.0)
		kit.skin(rows(kit, CHEST, [_between(list, y - 0.018, wide + 0.06), _between(list, y + 0.018, wide + 0.06)], sides, turn))


static func _between(list: Array, y: float, wide: float) -> Vector4:
	for i: int in range(1, list.size()):
		var a: Vector4 = list[i - 1]
		var b: Vector4 = list[i]
		if y <= b.x or i == list.size() - 1:
			var row := a.lerp(b, clampf((y - a.x) / (b.x - a.x), 0.0, 1.0))
			return Vector4(y, row.y * wide, row.z * wide, row.w * wide)
	return list[0]


# A hand down to the bone, with its origin at the wrist: a narrow palm, three long fingers spread wide, each
# hooked at the knuckle, and a thumb. All thin, because from far away only the gaps make it a hand.
func _claw(kit: Facet, bone: int) -> void:
	kit.on(bone, Vector3(0, 0.03, 0))
	kit.box(Vector3(0.07, 0.08, 0.05), Vector2(1.35, 1.0))
	for i: int in 4:
		var angle: float = [0.76, 0.12, -0.52, -1.40][i]
		var long: float = [0.28, 0.33, 0.29, 0.21][i]
		var side: float = [-0.036, 0.0, 0.036, 0.040][i]
		kit.on(bone, Vector3(side, 0.065 if i < 3 else 0.025, 0), Vector3(0, 0, angle))
		var knuckle := kit.ring(long * 0.5, 0.019, 0.019, 0.022, 4, 0.0, Vector2(-0.012, 0))
		kit.skin([kit.ring(0.0, 0.014, 0.014, 0.017, 4), knuckle])
		kit.spike(knuckle, Vector3(0.02, long, 0))


# A bare skull with a jaw that drops. "face" and "chin" are the points of the near half of each, and they start with the
# corner of the upper lip and of the lower one. "eye" is the middle of the near socket and "hole" its size, for those who
# have no other eyes. A light burns in each.
func _skull(kit: Facet, size: Vector3, face: Array, chin: Array, eye := Vector3.ZERO, hole := Vector3.ZERO) -> void:
	var lip: Vector3 = face[0]
	var low: Vector3 = chin[0]
	var front := minf(lip.x, low.x) - 0.008
	var wide := minf(lip.z, low.z) - 0.002
	# The dark comes down with the jaw. While that's shut, it's inside the skull.
	var top := lip.y + yawn / size.y + 0.012
	var gullet := [Vector3(front, low.y - 0.006, wide), Vector3(front - 0.02, top, wide), Vector3(0, low.y - 0.006, wide), Vector3(0, top, wide)]
	for part: Array in [[HEAD, face, IVORY, 0.7], [JAW, chin, IVORY, 0.7], [JAW, gullet, HOLLOW, 1.0]]:
		kit.paint(part[2], part[3])
		kit.on(part[0], Vector3.ZERO, Vector3.ZERO, size)
		var spots := []
		for spot: Vector3 in part[1]:
			spots.append_array([spot, spot * Vector3(1, 1, -1)])
		kit.hull(spots)
	kit.paint(IVORY, 0.9)
	for i: int in 5:
		var upper := i % 2 == 0
		var at := Vector3(lip.x, lip.y + 0.004, lip.z * 0.31 * (i - 2)) if upper else Vector3(low.x, low.y - 0.004, lip.z * 0.31 * (i - 2))
		kit.on(HEAD if upper else JAW, at * size, Vector3(0, 0, PI if upper else 0.0), size)
		kit.spike(kit.ring(0.0, 0.006, 0.006, lip.z * 0.27, 4), Vector3(0, 0.040 if upper else 0.034, 0))
	if not hole:
		return
	for side: float in [1.0, -1.0]:
		var at := eye * Vector3(1, 1, side)
		kit.paint(HOLLOW, 1.0)
		kit.on(HEAD, at * size, Vector3.ZERO, size)
		kit.box(hole)
		kit.paint(HOT, 1.0)
		for shift: Vector3 in [Vector3(hole.x * 0.46, -0.004, 0), Vector3(hole.x * 0.12, -0.004, hole.z * 0.46 * side)]:
			kit.on(HEAD, (at + shift) * size, Vector3.ZERO, size)
			kit.box(Vector3(0.012 if shift.z == 0.0 else 0.016, 0.015, 0.015 if shift.z == 0.0 else 0.012))


# The open hand, with its origin at the wrist: a dark cuff, a flat palm, three fat fingers spread wide
# and a thumb.
func _paw(kit: Facet, bone: int, gap: Array) -> void:
	kit.paint(gap, 1.0)
	kit.on(bone, Vector3(0, -0.005, 0))
	kit.box(Vector3(0.115, 0.05, 0.10))
	kit.paint(mitt)
	kit.on(bone, Vector3(0, 0.085, 0))
	kit.box(Vector3(0.15, 0.14, 0.09), Vector2(1.25, 1.0))
	for i: int in 3:
		var angle := 0.5 * (1 - i)
		kit.on(bone, Vector3(-0.062 + 0.062 * i - 0.08 * sin(angle), 0.15 + 0.08 * cos(angle), 0), Vector3(0, 0, angle))
		kit.box(Vector3(0.066, 0.17, 0.07), Vector2(1.15, 1.0))
	kit.on(bone, Vector3(0.13, 0.09, 0.01), Vector3(0, 0, -1.05))
	kit.box(Vector3(0.062, 0.14, 0.07))


# One of the boots, with its origin under the ankle: studs, a thick sole, a fat toe and a short shaft.
func _boot(kit: Facet, bone: int, gap: Array) -> void:
	var size := Vector3.ONE * 1.2
	kit.paint(gap, 1.0)
	for x: float in [-0.10, 0.02, 0.13, 0.24]:
		kit.on(bone, Vector3(x, 0.0225, 0) * size, Vector3.ZERO, size)
		kit.box(Vector3(0.07, 0.045, 0.15))
	kit.on(bone, Vector3.ZERO, Vector3.ZERO, size)
	# The dark between the sole and the rest.
	kit.skin([_slice(kit, 0.11, 0.305, 0.155, 0.110, 0.045, 0.09), _slice(kit, 0.13, 0.305, 0.155, 0.110, 0.045, 0.09)])
	kit.paint(mitt)
	kit.skin([_slice(kit, 0.045, 0.30, 0.15, 0.105, 0.045, 0.09), _slice(kit, 0.115, 0.30, 0.15, 0.105, 0.045, 0.09)])
	kit.skin([
		_slice(kit, 0.125, 0.285, 0.135, 0.100, 0.040, 0.09),
		_slice(kit, 0.185, 0.290, 0.135, 0.102, 0.042, 0.09),
		_slice(kit, 0.235, 0.235, 0.130, 0.088, 0.036, 0.07),
		_slice(kit, 0.275, 0.110, 0.125, 0.075, 0.045, 0.04),
		_slice(kit, 0.330, 0.065, 0.120, 0.074, 0.045, 0.03),
		_slice(kit, 0.400, 0.070, 0.125, 0.080, 0.048, 0.03),
	])
	kit.skin([_slice(kit, 0.385, 0.090, 0.145, 0.100, 0.055, 0.035), _slice(kit, 0.455, 0.090, 0.145, 0.100, 0.055, 0.035)])


# A cut through a boot at one height: how far it goes forward, back and to the sides, how wide the toe
# is there and how far back its corners are cut.
func _slice(kit: Facet, y: float, front: float, back: float, side: float, nose: float, cut: float) -> Facet.Ring:
	return kit.outline(y, PackedVector2Array([
		Vector2(front, -nose), Vector2(front, nose), Vector2(front - cut, side), Vector2(0.05 - back, side),
		Vector2(-back, side * 0.6), Vector2(-back, side * -0.6), Vector2(0.05 - back, -side), Vector2(front - cut, -side),
	]))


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


# Thrown through the air by a blast that hasn't hurt them: helpless, except for the arm with the gun.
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


# Both hands on a shot that has just been caught, until it goes back where it came from.
func hold() -> void:
	pass


# Runs after idle() for a head on its own: how far a leap is wound up, whether it's in one, and
# whether it's rolling or still coming off.
func alone(_coiled: float, _leaping: bool, _dizzy: bool) -> void:
	pass


# How much of the head counts as a ball once it's loose, on the head bone. Horns and crests stick out.
func skull(boxes: Array) -> AABB:
	return boxes[HEAD].merge(boxes[FACE])


# Which piece each bone goes with.
func pieces() -> PackedInt32Array:
	var owners := PackedInt32Array(PIECES)
	owners.resize(BONES)
	var next := LOOSE
	var free := TRAIL
	for trail: Trail in trails:
		for i: int in trail.spots.size() - 1:
			owners[trail.first + i] = next if trail.loose else owners[trail.root]
		next += 1 if trail.loose else 0
		free = maxi(free, trail.first + trail.spots.size() - 1)
	for bone: int in range(free, MITT):
		owners[bone] = next
		next += 1
	owners[MITT] = owners[puncher]
	owners[PALM] = owners[OFF_HAND]
	for bone: int in range(PALM + 1, BONES):
		owners[bone] = PELVIS if bone < GUN else HELD if bone < PACK else WORN
	owners[OTHER_PALM] = owners[HAND]
	return owners


# Which piece each one hangs from. It always has a lower number.
func parents() -> PackedInt32Array:
	var owners := pieces()
	var over := PackedInt32Array([PELVIS, PELVIS, RIBS, RIBS, GUN_ARM, RIBS, FREE_ARM, PELVIS, LEG, PELVIS, FAR_LEG])
	for trail: Trail in trails:
		if trail.loose:
			over.append(owners[trail.root])
	over.resize(32)
	over[HELD] = GUN_FORE
	over[WORN] = RIBS
	return over


# Whether it has anything from suits.gd. An arm that is a cannon has no use for the plain gun.
func kitted() -> bool:
	return suit > 0 or holder == HAND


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


# What shows that it's undead, on its chest and its head. Goes into the mesh of bared().
func grim(_kit: Facet) -> void:
	pass


# And something of its own around the wrist of the hand that points out of its grave, bone GUN + 1.
func cuff(_kit: Facet) -> void:
	pass


# What a sword is for. The bros know how, everybody else makes do. "t" is how far through a slash, from 0 to 1, and for
# the others how long it has been going on. "by" lets go of it, and "up" is how far they've got up again.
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


# Runs after fuss() on somebody undead: hats slip and eyes glaze over.
func rot() -> void:
	pass


# Runs once, on the bones it died in, before the body comes apart: a face to pull, a bag to spill.
func wreck() -> void:
	pass
