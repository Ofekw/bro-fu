## A charge someone has lit. It burns down right where it was, inside the ring that shows how far it will reach, and
## then takes the rock round it and everyone in there. That includes whoever lit it.
extends "res://game/cast.gd".Pulse

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
# How long it burns and how far it reaches. Both are the same as for one of Late Fee's, so there's only one ring to
# learn. This lies about all the time, though, so it's over sooner once it has gone off: nobody should run into what's
# left of it.
const FUSE := 0.76
const REACH := 71.0
const LASTS := 0.2
## Outside the ring it hurts nobody, but this far away it still blows people off their feet. That's how fast those right
## beside the ring go, and those at the very edge.
const FLING_REACH := 210.0
const FLING := Vector2(1050, 600)

## Which way the rock it's stuck to faces.
var way: Vector2i
## True for the one tick in which it goes off.
var bang := false


func _init(lighter: Fighter, charge: Arena.Charge) -> void:
	super(lighter, charge.pos, Vector2(charge.way), 0.0, 0)
	way = charge.way
	family = Family.LAG
	velocity = Vector2.ZERO
	# It's already where it will go off.
	zone = pos


func advance(dt: float, arena: Arena) -> void:
	bang = false
	last = pos
	age += dt * (0.5 if arena.world == Arena.Rules.World.SLOW else 1.0)
	if age >= FUSE + LASTS:
		dead = true
	elif age >= FUSE and not burst:
		burst = true
		bang = true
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


## Blows this fighter away if they're near enough, through rock as well, and returns whether it did. Whoever is in the
## ring behind some rock stays there, because the fire gets to them next, unless it's harmless by now. It can't hurt
## anyone it has blown away.
func flings(target: Fighter, harmless := false) -> bool:
	var bit := 1 << target.id
	var push := blow(target.center())
	var outside := caster.stage.delta(pos, target.center()).length() > REACH + TARGET_RADIUS
	if not push or not (outside or harmless or _hit_mask & bit):
		return false
	if not target.fling(push):
		return false
	_hit_mask |= bit
	return true


## How fast the bang sends something there, and which way.
func blow(middle: Vector2) -> Vector2:
	var gap := caster.stage.delta(pos, middle)
	var away := maxf(REACH, gap.length())
	if away >= FLING_REACH:
		return Vector2.ZERO
	return gap.normalized() * remap(away, REACH, FLING_REACH, FLING.x, FLING.y)
