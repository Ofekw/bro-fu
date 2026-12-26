## The gold in Gold Rush while nobody has it, once it can be thrown. At its stop it hangs still. Thrown, it flies dead
## straight for a moment and knocks out the first rival it hits. As soon as it has run into anything it only lies about,
## for whoever gets to it first.
extends "res://game/ball.gd"

const Fighter = preload("res://game/fighter.gd")

const HALF := Vector2(6, 8)
const WEIGHT := 1700.0
## How fast it's thrown, and how long it goes dead straight.
const SPEED := 820.0
const STRAIGHT := 0.3
## How close to a body it has to come to hit it.
const REACH := 10.0
# How soon whoever threw it can have it back, and anyone at all when it has just been knocked loose. And how long it lies
# about before it's back at its stop.
const SLIP := 0.25
const LIFE := 6.0
# How it pops out of someone's hands: to the side, and up. It's too heavy to slide far.
const HOP := Vector2(160, 300)
# How it bounces off someone's head: in a high arc to the far side of the map, so whoever threw it has to run for it.
const BOUNCE := Vector2(380, 760)
const DRAG := 2600.0

## Whoever threw it.
var thrower: Fighter
## Thrown, and it hasn't run into anything yet, so it hurts.
var hot := false
## Hanging at its stop.
var home := true
var _age := 0.0


func _init(point: Vector2, arena: Arena) -> void:
	super(point, HALF, WEIGHT, arena)


## Thrown the way someone is aiming.
func hurl(from: Fighter) -> void:
	thrower = from
	home = false
	hot = true
	velocity = from.aim * SPEED
	tumbling = true


## Knocked loose, a little to this side.
func pop(way: float) -> void:
	_come_loose(way, HOP)


## Off the head of whoever it hit, and on past them.
func bounce() -> void:
	_come_loose(signf(velocity.x) if velocity.x else thrower.facing, BOUNCE)


func _come_loose(way: float, speed: Vector2) -> void:
	home = false
	hot = false
	_age = 0.0
	_fling(Vector2(way * speed.x, speed.y))


## Whether someone can take it just now. Out of the air it's for whoever is on the thrower's side, and for a rival only
## in a dash.
func catchable(body: Fighter) -> bool:
	# By number, because whoever comes back after a knockout is a new fighter.
	if not home and _age < SLIP and (not hot or body.id == thrower.id):
		return false
	return not hot or body.side == thrower.side or body.guards()


## Whether nobody has wanted it for so long that it should hang at its stop again.
func lost() -> bool:
	return not home and _age >= LIFE


func advance(dt: float) -> void:
	if home:
		return
	_age += dt
	_weight = 0.0 if hot and _age < STRAIGHT else WEIGHT
	_stay_put()
	if grounded:
		velocity.x = move_toward(velocity.x, 0.0, DRAG * dt)
		tumbling = tumbling and velocity.x != 0.0
	_roll(dt)


func _move(dt: float) -> void:
	var before := velocity
	super(dt)
	hot = hot and velocity == before and not grounded
