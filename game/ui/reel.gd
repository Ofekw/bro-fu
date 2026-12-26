extends RefCounted
## A gun that fires at nothing, over and over, for a picture of what it does. These are the game's own shots, so the
## picture can't get it wrong.

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")

# How long it waits before it fires again.
const REST := 0.3
# How far a shot is followed, ahead of the gun and behind it.
const AHEAD := 520.0
const BEHIND := 130.0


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


var family: int
var shots: Array[Cast.Pulse] = []
var _gunner: Gunner
var _rest := 0.0


func _init(gun: int) -> void:
	family = Powers.family(gun)
	_gunner = Gunner.new(gun)


func tick(dt: float) -> void:
	if not shots:
		_rest -= dt
		if _rest > 0.0:
			return
		_rest = REST
		_fire()
	for i: int in range(shots.size() - 1, -1, -1):
		shots[i].advance(dt, _gunner.stage)
		var x := spot(shots[i]).x
		if shots[i].dead or x > AHEAD or x < -BEHIND:
			shots.remove_at(i)


# Where a shot is, seen from the gun.
func spot(shot: Cast.Pulse) -> Vector2:
	return shot.pos - _gunner.center()


# A comet needs a little height to come down from, and Cashback a floor to bounce off.
func _fire() -> void:
	var climb := -0.25 if family == Powers.Family.COMET else 0.45 if family == Powers.Family.CASH else 0.0
	Cast.launch(_gunner, Vector2(1, climb).normalized(), shots, true)
	if family == Powers.Family.CASH:
		for shot: Cast.Pulse in shots:
			shot.deck = _gunner.pos.y
