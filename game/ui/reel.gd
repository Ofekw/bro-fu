extends RefCounted
## A gun that fires at nothing, over and over, for a picture of what it does. These are the game's own shots, so the
## picture can't get it wrong.

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")
const Family = Powers.Family

# How long it waits before it fires again.
const REST := 0.3
const STEP := 1.0 / 60
# How far a shot is followed, by power family. That's as much as it takes to tell what it does.
const SHOWN := [520.0, 400.0, 520.0, 520.0, 440.0, 420.0, 1100.0, 330.0, 360.0]
# Less will do each way when it fires both ways, unless its shots turn or explode further out.
const BOTH := 0.6
# A shot that comes back goes wherever the gun is by then. The gun drops this far, so its two ways can be told apart.
const DROPS := 36.0
const DROPS_IN := 0.12
# A shot from the far side is followed up to the gun, or a little past it if it explodes there.
const NEAR := 12.0
const PAST := -90.0
# Two shots that meet head-on are drawn this far off the line, one over it and one under it.
const ASIDE := 30.0
# The floor lies this much deeper for a volley that starts one shot below the gun.
const DEEPER := 52.0


# So much open air that nothing comes back round the other side.
class Air extends Arena:
	func _init() -> void:
		width = 1e4
		height = 1e4
		bottom = TOP + height


class Gunner extends Fighter:
	func _init(gun: int) -> void:
		stage = Air.new()
		pos = Vector2(5e3, 5e3)
		power = gun


# The way one shot takes, seen from the gun, and how big it is on the way.
class Way:
	var points := PackedVector2Array()
	var sizes := PackedFloat32Array()
	# How big it explodes at the end, if it does.
	var blast := 0.0

	func note(shot: Cast.Pulse, at: Vector2) -> void:
		if shot.burst:
			blast = shot.radius
		elif not points or points[-1].distance_to(at) > 1.0:
			points.append(at)
			sizes.append(shot.radius)


var family: int
# How many it sends out and where to, or -1 for the plain gun.
var pattern := -1
var shots: Array[Cast.Pulse] = []
# The ways of everything one press sends out.
var ways: Array[Way] = []
# How far below the gun the floor is that shots bounce off.
var floor_at := 0.0
var _gunner: Gunner
var _start: Vector2
var _middle: Vector2
var _rest := 0.0
var _reach: float
var _explodes: bool


func _init(gun: int) -> void:
	family = Powers.family(gun)
	if gun:
		pattern = Powers.pattern(gun)
	_explodes = family in [Family.COMET, Family.LAG]
	_reach = SHOWN[family]
	if pattern == Powers.Pattern.BACK and not _explodes and family != Family.SPIN:
		_reach *= BOTH
	_gunner = Gunner.new(gun)
	_start = _gunner.pos
	_middle = _gunner.center()
	_survey()


func tick(dt: float) -> void:
	if not shots:
		_rest -= dt
		if _rest > 0.0:
			return
		_rest = REST
		_fire()
	_move(dt)


# Where a shot is, seen from the gun.
func spot(shot: Cast.Pulse) -> Vector2:
	return shot.pos - _middle


# Fires once and notes where everything goes.
func _survey() -> void:
	_fire()
	var volley: Array[Cast.Pulse] = shots.duplicate()
	var each: Array[Way] = []
	for shot: Cast.Pulse in volley:
		each.append(Way.new())
	while shots:
		_move(STEP)
		for i: int in volley.size():
			var shot := volley[i]
			if shot in shots and shot.age >= 0.0 and not shot.hidden:
				each[i].note(shot, spot(shot))
	for way: Way in each:
		if way.points:
			ways.append(way)


func _move(dt: float) -> void:
	for i: int in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		shot.advance(dt, _gunner.stage)
		if shot.returning:
			_gunner.pos.y = minf(_gunner.pos.y + DROPS / DROPS_IN * dt, _start.y + DROPS)
		if shot.dead or _far(shot):
			shots.remove_at(i)


func _far(shot: Cast.Pulse) -> bool:
	var x := spot(shot).x
	return absf(x) > _reach or (_meets(shot) and x < (PAST if _explodes else NEAR))


# Whether it's the one that starts out ahead and comes back towards the gun.
func _meets(shot: Cast.Pulse) -> bool:
	return pattern == Powers.Pattern.PINCER and shot.velocity.x < 0.0


# A comet needs a little height to come down from, and Cashback a floor to bounce off.
func _fire() -> void:
	_gunner.pos = _start
	Cast.launch(_gunner, Vector2(1, -0.25 if family == Family.COMET else 0.0).normalized(), shots, true)
	if family == Family.CASH:
		var deck := _start.y + (DEEPER if pattern == Powers.Pattern.STACK else 0.0)
		floor_at = deck - Cast.Pulse.CORE - _middle.y
		for shot: Cast.Pulse in shots:
			shot.deck = deck
	elif pattern == Powers.Pattern.PINCER:
		for shot: Cast.Pulse in shots:
			shot.pos.y += ASIDE if _meets(shot) else -ASIDE
