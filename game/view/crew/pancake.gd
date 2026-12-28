extends Node3D

# Somebody has just landed on his head. In here he goes on, out of sight: he turns to whoever is watching and puts everything he has
# out to the sides. What shows of that is as flat as a pancake, with his face in the middle of it.

const Fighter := preload("res://game/fighter.gd")
const Model := preload("res://game/view/crew/fighter_model.gd")
const Physique := preload("res://game/view/crew/physique.gd")
const Bro := preload("res://game/view/crew/bro.gd")

# How long it takes until he's flat, and how long the boots stay on him after that, in seconds.
const FLATTENS := 0.05
const HELD := Fighter.PERCH_TIME + 1.0 / 60.0
# How fast he comes up a little once they're gone, how fast he quivers, and how long there's anything about him that moves.
const SETTLES := 13.0
const QUIVERS := 36.0
const LASTS := 1.2
# What's out at his sides slaps up and down then, like a wet cloth: how far it curls up, how often, and how soon that's over.
const CURLS := 1.3
const SLAPS := 27.0
const CALMS := 7.5
# How wide, how tall and how deep his body is under the boots and afterwards, against how it was, and the same for his head.
const UNDER := Vector3(1.65, 0.10, 1.10)
const FREE := Vector3(1.45, 0.20, 1.00)
const HEAD_UNDER := Vector3(2.90, 0.50, 1.10)
const HEAD_FREE := Vector3(2.60, 1.15, 1.00)
# How far down between his shoulders that is, from 0 to 1, and how far in front of them, in units.
const SUNK := 0.45
const FORWARD := 0.10
# How far from above he's seen where the others stand on the ground, in radians.
const OPENS := 0.45
# On the lying canyon that's the way we look at the ground. More of him shows from up there, and his face is less squashed.
const LIES := 0.927295
const ROUNDER := 1.15
const FULLER := 1.15
const NEARER := 0.30

var _model: Model
var _figure: Physique
var _bro: Bro
var _from: Array[Transform3D]
var _skull: Array[int] = []
var _boxes: Array[AABB]
# Whether he faced left, which way is down, and whether the canyon lies on its back.
var _hand := 1.0
var _down := 1.0
var _lies := false
# How long ago it hit him, and how much of that wasn't spent standing still.
var _age := 0.0
var _played := 0.0
var _lift := -1.0


func _init(left: Model.Remains, still: Array[Transform3D], owners: PackedInt32Array, boxes: Array[AABB], hand: float) -> void:
	_figure = left.figure
	_bro = left.figure as Bro
	_figure.armed = 0.0
	_model = Model.revive(left)
	# That's for robots, who flail.
	_model._frantic = false
	add_child(_model)
	_from = still.duplicate()
	_boxes = boxes
	_hand = hand
	_lies = left.lies
	for bone: int in owners.size():
		if owners[bone] == Physique.SKULL:
			_skull.append(bone)


# How flat somebody is by then, from 0 to 1. Whoever did it goes down with him.
static func pressed(age: float) -> float:
	return 1.0 - pow(1.0 - clampf(age / FLATTENS, 0.0, 1.0), 2.0)


# As long as the boots are on him he can't go anywhere, not even down.
func held() -> bool:
	return _played <= HELD


func fresh() -> bool:
	return _played < 0.03


func stirs() -> bool:
	return _played < LASTS


# One picture on. "into" gets where every bone of him is by then. While the game stands still he only gets flatter.
func step(dt: float, waits: bool, down: float, into: Array[Transform3D]) -> void:
	_age += dt
	if not waits:
		_played += dt
	if down != _down:
		_down = down
		_lift = -1.0
	var free := maxf(0.0, _played - HELD)
	if _bro:
		_bro.cue = free
	_model.stagger(Model.Act.PANCAKE, dt, Vector2.ZERO, 0.0, down)
	var up := 1.0 - exp(-SETTLES * free) * cos(QUIVERS * free)
	var by := pressed(_age)
	var body := _flat(UNDER.lerp(FREE, up))
	if _lift < 0.0:
		_lift = 0.0 if _lies else _below(_flat(FREE))
	body.origin.y += _lift * down
	var head := _face(body, HEAD_UNDER.lerp(HEAD_FREE, up)) * _figure.bones[Physique.HEAD].affine_inverse()
	var curl := CURLS * exp(-CALMS * free) * absf(sin(SLAPS * free))
	for bone: int in into.size():
		var to := body * _figure.bones[bone]
		to.basis = Basis(Vector3.BACK, curl * to.origin.x * down) * to.basis
		to.origin.y += 0.5 * curl * to.origin.x * to.origin.x * down
		_blend(into, bone, to, by)
	for bone: int in _skull:
		_blend(into, bone, head * _figure.bones[bone], by)


# From how the body stands in its own space to how it lies there: turned around for whoever faced left or was upside down, squashed,
# and tipped so that we see it from above.
func _flat(size: Vector3) -> Transform3D:
	var stands := Basis(Vector3.BACK, 0.0 if _down > 0.0 else PI) * Basis.from_scale(Vector3(_hand, 1, 1))
	var deep := Vector3(size.x, size.y, size.z * ROUNDER) if _lies else size
	return Transform3D(Basis(Vector3.RIGHT, (LIES if _lies else OPENS) * _down) * Basis.from_scale(deep) * stands, Vector3.ZERO)


# Where his head is by then. It's flat as well, but it's still the right way up and looks at us.
func _face(body: Transform3D, size: Vector3) -> Transform3D:
	var x := Vector3.BACK
	var y := Vector3.UP * _down
	var neck := body * _figure.bones[Physique.HEAD].origin
	var chest := body * _figure.bones[Physique.CHEST].origin
	var tall := size.y * (FULLER if _lies else 1.0)
	return Transform3D(Basis(x * size.z, y * tall, x.cross(y) * _hand * size.x), neck.lerp(chest, SUNK) + x * (NEARER if _lies else FORWARD))


# How far down his lowest corner is.
func _below(body: Transform3D) -> float:
	var most := 0.0
	for bone: int in mini(_boxes.size(), _figure.bones.size()):
		if bone in _skull or not _boxes[bone].has_volume():
			continue
		var all := body * _figure.bones[bone]
		if all.basis.x.length_squared() < 0.01:
			continue
		for i: int in 8:
			most = maxf(most, -_down * (all * _boxes[bone].get_endpoint(i)).y)
	return most


# Axis by axis, because whoever faces left is mirrored and what's folded away has no size: neither can be turned.
func _blend(into: Array[Transform3D], bone: int, to: Transform3D, by: float) -> void:
	var from := _from[bone]
	var axes := Basis(from.basis.x.lerp(to.basis.x, by), from.basis.y.lerp(to.basis.y, by), from.basis.z.lerp(to.basis.z, by))
	if by < 1.0 and axes.determinant() * to.basis.determinant() <= 0.0:
		axes = to.basis
	into[bone] = Transform3D(axes, from.origin.lerp(to.origin, by))
