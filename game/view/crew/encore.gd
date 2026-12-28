extends Node3D

# Somebody was just cut in two, and nobody has told his halves. In here he goes on, out of sight and in one piece, and each half
# wears its share of the pose: the legs where he stood, and the upper half around a waist that isn't on anything any more.

const Model := preload("res://game/view/crew/fighter_model.gd")
const Physique := preload("res://game/view/crew/physique.gd")
const Bro := preload("res://game/view/crew/bro.gd")

# How long the pose he was cut in lingers, and how long his upper half takes to come round to the way it lands, in seconds.
const BLENDS := 0.12
const RIGHTS := 0.45
# How much straighter the cut gets than the blade went through him.
const EVENS := 0.8

# How far somebody crawling along is turned to whoever is watching, in radians.
const TURNS := 0.65

# Since they came apart.
var clock := 0.0

var _model: Model
var _bro: Bro
var _leant: Transform3D
# Where every bone was when he was cut, and where it would be by now. The same for his waist, without its size.
var _still: Array[Transform3D]
var _now: Array[Transform3D]
var _seat: Transform3D
var _waist: Transform3D


func _init(left: Model.Remains, leant: Transform3D, still: Array[Transform3D]) -> void:
	_model = Model.revive(left)
	add_child(_model)
	_bro = left.figure as Bro
	_bro.armed = 0.0
	_bro.cue = -1.0
	_leant = leant
	_still = still
	_now = still.duplicate()
	_seat = still[Physique.WAIST].orthonormalized()
	_waist = _seat


# His upper half has got to where it does it.
func begin() -> void:
	_bro.cue = 0.0


func begun() -> bool:
	return _bro.cue >= 0.0


func hangs() -> bool:
	return _bro.finale == Bro.Finale.HANGS


func sits() -> bool:
	return _bro.finale == Bro.Finale.STANDS


func marches() -> bool:
	return _bro.marches


func length() -> float:
	return _bro.lasts.x


func waits() -> float:
	return _bro.lasts.y


func pull() -> float:
	return _bro.tread


func ahead() -> Vector3:
	return _waist.basis.x


# One step on. "shift" is how far his upper half goes in it, in units and y down, because his clothes notice.
func step(dt: float, shift: Vector2, down: float, act := Model.Act.ENCORE) -> void:
	clock += dt
	if begun():
		_bro.cue += dt
	_bro.tread = 0.0
	_bro.rears = 0.0
	_model.stagger(act, dt, shift, 0.0, down)
	for bone: int in _now.size():
		_now[bone] = _leant * _model.limb(bone)
	_waist = _now[Physique.WAIST].orthonormalized()


# How he's turned in the picture if his upper half is turned like this, and the other way round. Both leave out how he bends.
func drawn(by: Basis) -> Basis:
	return by * _seat.basis * _waist.basis.inverse() * _stance()


func turned(drawn_like: Basis) -> Basis:
	return drawn_like * _stance().inverse() * _waist.basis * _seat.basis.inverse()


# How whoever goes on in here stands. Facing left he's mirrored.
func _stance() -> Basis:
	return (_now[Physique.WAIST] * _bro.bones[Physique.WAIST].affine_inverse()).basis.orthonormalized()


# Where these bones are by now, or, with "held", where they are as seen from his waist if that hasn't moved.
func dress(bones: Array[int], into: Array[Transform3D], held: bool) -> void:
	var back := _seat * _waist.affine_inverse() if held else Transform3D.IDENTITY
	var by := smoothstep(0.0, BLENDS, clock)
	for bone: int in bones:
		var from := _still[bone]
		var to := back * _now[bone]
		# Axis by axis, because whoever faces left is mirrored and what's folded away has no size: neither can be turned.
		var axes := Basis(from.basis.x.lerp(to.basis.x, by), from.basis.y.lerp(to.basis.y, by), from.basis.z.lerp(to.basis.z, by))
		# Something that flaps the other way by now would be turned inside out on its way there.
		if by < 1.0 and axes.determinant() * to.basis.determinant() <= 0.0:
			axes = to.basis
		into[bone] = Transform3D(axes, from.origin.lerp(to.origin, by))


# The way from the cut into one half by now, if that was the way when he was cut. "along" is where the rest of that half is.
func level(flush: Vector3, along: Vector3) -> Vector3:
	return flush.slerp(along.normalized(), EVENS * righted()).normalized()


# How far his upper half has come round to the way it lands, from 0 to 1.
func righted() -> float:
	return smoothstep(0.0, RIGHTS, clock)


# How his upper half is turned by now. "flush" is the way from the cut into it, and "over" what it goes head over heels about.
func turn(flush: Vector3, sky: Vector3, over: Vector3) -> Basis:
	var leans := (_waist.basis * _seat.basis.inverse()).get_rotation_quaternion()
	var pose := Basis(Quaternion.IDENTITY.slerp(leans, smoothstep(0.0, BLENDS, clock)))
	if hangs():
		return pose
	var by := righted()
	if not sits():
		# Face down, except for how far he gets it off the ground, and his head goes first. Seen from the side his shoulder would
		# hide it, so he's turned to whoever is watching.
		var lying := absf(sky.z) > 0.1
		var front := pose * _seat.basis.x
		front = (front.slide(sky) if lying else Vector3(front.x, 0, 0)).normalized()
		var prone := Basis(front.cross(sky), (_bro.rears - 0.5 * PI) * by) * pose
		return prone if lying else Basis(front.cross(Vector3.BACK), TURNS * by) * prone
	var up := pose * flush
	var level := Basis(over, PI * by) if up.dot(sky) < -0.98 else Basis(Quaternion.IDENTITY.slerp(Quaternion(up, sky), by))
	# It rocks a little where it comes down.
	var rocks := 0.14 * sin(15.0 * _bro.cue) * exp(-5.0 * _bro.cue) if begun() else 0.0
	return Basis(over, TAU * by + rocks) * level * pose
