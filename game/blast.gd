## A charge someone has lit. It burns down right where it was, inside the ring that shows how far it will reach, and
## then takes the rock round it and everyone in there. That includes whoever lit it.
extends "res://game/cast.gd".Pulse

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
# The same as one of Late Fee's, so there's only one ring to learn: how long it burns, how far it reaches, and for how
# long that still hurts once it has gone off.
const FUSE := 0.76
const REACH := 71.0
const LASTS := 0.38

## Which way the rock it's stuck to faces.
var way: Vector2i


func _init(lighter: Fighter, charge: Arena.Charge) -> void:
	super(lighter, charge.pos, Vector2(charge.way), 0.0, 0)
	way = charge.way
	family = Family.LAG
	velocity = Vector2.ZERO
	# It's already where it will go off.
	zone = pos


func advance(dt: float, arena: Arena) -> void:
	last = pos
	age += dt * (0.5 if arena.world == Arena.Rules.World.SLOW else 1.0)
	if age >= FUSE + LASTS:
		dead = true
	elif age >= FUSE and not burst:
		burst = true
		radius = REACH
		crater = pos
		cue = &"blast"


# It doesn't care whose side anyone is on, and nobody in there covers for anyone else.
func contact_order(actors: Array[Fighter]) -> Array[Fighter]:
	return actors


func contact(target: Fighter) -> Fighter.Hit:
	if not live() or _hit_mask & (1 << target.id) or not _reaches(target.center(), TARGET_RADIUS):
		return Fighter.Hit.NONE
	var hit := target.strike(power, push(target.center()), false, charge_claims)
	if hit != Fighter.Hit.NONE:
		_hit_mask |= 1 << target.id
	return hit
