extends Node3D
## A prize as it hangs in a match: a power-up for a sword. In the menus somebody dashes up to fetch it.

const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/props/models.gd")
const Part = preload("res://game/view/props/part.gd")
const Perks = preload("res://game/perks.gd")
const Stage = preload("res://game/view/stage.gd")

# The power-up that's in it, and how big it is.
const PERK := Perks.Perk.GIANT
const BULK := 1.35
# How long it takes into a hand that comes by, and how long the next one takes to drop in, from how far above.
const FETCHES := 0.08
const DROPS := 0.2
const ABOVE := 0.6


# Nothing on it moves by itself, so every part is put down once.
func build() -> void:
	visible = false
	_put(Models.disc(18.5), Look.PAPER, 0)
	_put(Models.disc(16.5), Look.INK, 3)
	_put(Models.emblem(Icon.perk(PERK), 24), Look.PAPER, 6)


# Hangs there until a hand gets it, which was this long ago, and until the next one comes. Below 0 that's still to
# happen. Returns whether whoever got it wears it by now.
func offer(at: Vector3, hand: Vector3, gone: float, next: float) -> bool:
	if gone < 0.0:
		_hang(at, 1.0)
	elif next < 0.0:
		var pulled := minf(1.0, gone / FETCHES)
		_hang(at.lerp(hand, pulled), 1.0 - pulled)
	else:
		var size := minf(1.0, next / DROPS)
		_hang(at + Vector3(0, ABOVE * (1.0 - size), 0), size)
	return gone >= FETCHES


func _hang(at: Vector3, size: float) -> void:
	visible = size > 0.01
	position = at
	scale = Vector3.ONE * maxf(size, 0.01)


func _put(shape: ArrayMesh, tint: Color, near: float) -> void:
	var part := Part.new(shape, 1, Look.paint())
	part.put(Transform3D(Basis.from_scale(Vector3.ONE * BULK), Vector3(0, 0, near) / Stage.UNIT), Color(tint, 0))
	part.finish()
	add_child(part)
