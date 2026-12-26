## What power-ups do in a sword fight. The match calls each of these as it happens. Here, none of them does anything.
extends RefCounted

const Fighter = preload("res://game/fighter.gd")
const Sword = preload("res://game/sword.gd")


## Someone has started to slash. Their sword's [code]reach[/code] and [code]arc[/code] count from here on.
func slash(_body: Fighter) -> void:
	pass


## A sword has just left its owner's hand, and hasn't moved yet.
func throw(_sword: Sword) -> void:
	pass


## A sword in the air is about to move.
func fly(_sword: Sword, _dt: float) -> void:
	pass


## A deadly sword has run into something here, and [param _normal] is the way out of it. Return true if it flies on.
func rock(_sword: Sword, _at: Vector2, _normal: Vector2) -> bool:
	return false


## A sword has stuck in something.
func land(_sword: Sword) -> void:
	pass


## A sword has knocked somebody out, with a slash or in the air.
func cut(_sword: Sword, _rival: Fighter) -> void:
	pass


## Someone has their sword back.
func fetch(_body: Fighter, _sword: Sword) -> void:
	pass


func dash(_body: Fighter) -> void:
	pass


func jump(_body: Fighter) -> void:
	pass


## Someone has jumped on a rival's head.
func stomp(_body: Fighter, _rival: Fighter) -> void:
	pass


func punch(_body: Fighter, _rival: Fighter) -> void:
	pass


## Someone has pressed Throw while their sword is away. Return true if that did something.
func whistle(_body: Fighter) -> bool:
	return false


## A sword, a fist or a pair of boots is about to get somebody. [param _how] is slash, sword, punch or stomp. Return true if
## it doesn't count.
func struck(_body: Fighter, _by: Fighter, _how: StringName) -> bool:
	return false
