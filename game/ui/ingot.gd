extends Node3D
## The gold of Gold Rush for the menus. Beside a fighter it's as big as it is in a match, and it looks the same.

const Actors = preload("res://game/view/actors.gd")
const Canyon = preload("res://game/ui/canyon.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Gold = preload("res://game/view/gold.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/props/models.gd")
const Part = preload("res://game/view/props/part.gd")
const Stage = preload("res://game/view/stage.gd")

# How much nearer than the fighters it is, so nobody's hands are in front of it.
const NEAR := 3.4
# How high up the middle of a body is, in pixels of a match.
const MIDDLE := 16.0
# How far behind it the end of its trail is, in seconds.
const TRAILS := Gold.TAIL / 60.0

var _parts: Array[Part] = []
var _cold: Part
var _hot: Part
var _back: Part
var _rim: Part
var _rim_back: Part
var _tail: Part


func build() -> void:
	_cold = _part(Models.ingot(Look.GOLD))
	_hot = _part(Models.ingot([Look.HOT, Look.HOT, Look.PAPER]))
	_back = _part(Models.ingot_back(2.5))
	_rim = _part(Models.ingot_back(5.0))
	_rim_back = _part(Models.ingot_back(7.5))
	_tail = _part(Models.taper(), 3)


func _part(shape: ArrayMesh, most := 1) -> Part:
	var part := Part.new(shape, most, Look.paint())
	_parts.append(part)
	add_child(part)
	return part


# Where somebody has it who stands here at this scale and holds it out this way, y down. Before a throw they take it
# back over their head, and "heave" is how far they are with that, up to 1.
static func hands(spot: Vector3, bulk: float, way: Vector2, heave := 0.0) -> Vector3:
	var at := (way * Gold.OUT).lerp(Vector2(0, -Gold.OVER) - way * Gold.BEHIND, 1.0 - pow(1.0 - heave, 5.0))
	return spot + Vector3(at.x, MIDDLE - at.y, 0) * bulk / Actors.SIZE / Stage.UNIT


# In the arms of a fighter, who got it this many seconds ago. At first it's bigger.
func hold(id: int, model: FighterModel, since: float) -> void:
	var bulk := model.scale.x
	# Its top stays up.
	var turn := model.aim.angle() + (PI if model.aim.x < 0.0 else 0.0)
	var grown := 1.0 + Gold.SWELL * maxf(0.0, 1.0 - since / Gold.POP)
	lay(hands(model.position, bulk, model.aim, model.windup), bulk, turn, grown, id if model.windup > 0.0 else -1, model.windup >= 1.0)


# On its way from one point to another after somebody threw it, this many seconds ago. It takes this long, and then its
# trail catches up.
func fly(id: int, from: Vector3, to: Vector3, since: float, takes: float, bulk: float) -> void:
	var at := from.lerp(to, minf(1.0, since / takes))
	var last := from.lerp(to, clampf((since - TRAILS) / takes, 0.0, 1.0))
	_streak(at, last, bulk, id)
	if since < takes:
		lay(at, bulk, Gold.TUMBLE * since * signf(to.x - from.x), 1.0, id, true)


# Where its middle is, how far it has turned clockwise, how much bigger it is than usual, whose throw it is, or -1, and
# whether it can hurt somebody, because then it's white-hot.
func lay(at: Vector3, bulk: float, turn: float, grown := 1.0, whose := -1, hot := false) -> void:
	if not _parts:
		return
	var size := grown * _size(bulk)
	var form := Basis(Vector3.BACK, -turn) * Basis.from_scale(Vector3(size, size, 0.1 * size))
	if whose < 0:
		_back.put(Transform3D(form, _nearer(at, 0.0)), Color(Look.INK, 0))
	else:
		_rim_back.put(Transform3D(form, _nearer(at, 0.0)), Color(Look.INK, 0))
		_rim.put(Transform3D(form, _nearer(at, 0.05)), Color(Look.CREW[whose][0], 0))
	(_hot if hot else _cold).put(Transform3D(form, _nearer(at, 0.1)), Color(1, 1, 1, 0))


# Once a tick, when it's where it belongs. If it hasn't been put anywhere, it's gone.
func finish() -> void:
	for part: Part in _parts:
		part.finish()


func _streak(at: Vector3, last: Vector3, bulk: float, whose: int) -> void:
	var way := last - at
	if not _parts or way.length() < 0.01:
		return
	var turned := Basis(Vector3.BACK, atan2(way.y, way.x))
	var far := way.length() * Stage.UNIT * _size(1.0) * Actors.SIZE
	for band: Array in [[Gold.WIDE.x + 2.0 * Gold.RIM, Look.INK, -0.2], [Gold.WIDE.x, Look.CREW[whose][0], -0.15], [Gold.WIDE.x * Gold.CORE, Look.HOT, -0.1]]:
		var wide: float = band[0]
		var tint: Color = band[1]
		_tail.put(Transform3D(turned * Basis.from_scale(Vector3(far, wide * _size(bulk), 1)), _nearer(at, band[2])), Color(tint, 0))


# How big a pixel of a match is beside a fighter at this scale. What's nearer has to be smaller to look the same.
static func _size(bulk: float) -> float:
	return bulk / Actors.SIZE * (1.0 - NEAR / Canyon.AWAY)


# Brings a point nearer along the line of sight, so it still covers the same spot on the screen.
static func _nearer(at: Vector3, more: float) -> Vector3:
	return at.lerp(Vector3(0, Canyon.EYE, Canyon.AWAY), (NEAR + more) / Canyon.AWAY)
