extends Node3D
## A prize as it hangs in a match: a power-up for a sword, or a suit on its parachute once its piñata is open. In the
## menus somebody dashes up to fetch it.

const Bindings = preload("res://game/bindings.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/props/models.gd")
const Part = preload("res://game/view/props/part.gd")
const Perks = preload("res://game/perks.gd")
const Stage = preload("res://game/view/stage.gd")

# The suit that's in it, or the power-up.
const SUIT := 5
const PERK := Perks.Perk.GIANT
# How much bigger its sign is than inside a piñata, and how far above it the parachute starts.
const LOOSE := 1.35
const HEM := 32.0
# How long it takes into a hand that comes by, and how long the next one takes to drop in, from how far above.
const FETCHES := 0.08
const DROPS := 0.2
const ABOVE := 0.6

# How big all of it is.
var bulk := 1.0


# Nothing on it moves by itself, so every part is put down once.
func build() -> void:
	visible = false
	var big := Basis.from_scale(Vector3.ONE * LOOSE)
	if Bindings.swords:
		_put(Models.disc(18.5), Look.PAPER, Vector2.ZERO, 0, big)
		_put(Models.disc(16.5), Look.INK, Vector2.ZERO, 3, big)
		_put(Models.emblem(Icon.perk(PERK), 24), Look.PAPER, Vector2.ZERO, 6, big)
		return
	for side: float in [-1.0, 1.0]:
		var low := Vector2(12 * side, 15)
		var rope := Vector2(25 * side, HEM) - low
		var form := Basis(Vector3.BACK, rope.angle()) * Basis.from_scale(Vector3(rope.length(), 2, 1))
		_put(Models.block(), Look.PAPER, low + rope * 0.5, -4, form)
	_put(Models.canopy(), Look.INK, Vector2(0, HEM), -3)
	for k: int in Models.BANDS.size():
		_put(Models.gore(k), Models.BANDS[k], Vector2(0, HEM), -1.5)
	_put(Models.disc(19), Look.INK, Vector2.ZERO, 0, big)
	_put(Models.disc(16), Look.POWER[SUIT], Vector2.ZERO, 3, big)
	_put(Models.emblem(Icon.POWERS[SUIT], 21), Look.INK, Vector2.ZERO, 6, big)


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
	scale = Vector3.ONE * maxf(size, 0.01) * bulk


func _put(shape: ArrayMesh, tint: Color, at: Vector2, near: float, form := Basis.IDENTITY) -> void:
	var part := Part.new(shape, 1, Look.paint())
	part.put(Transform3D(form, Vector3(at.x, at.y, near) / Stage.UNIT), Color(tint, 0))
	part.finish()
	add_child(part)
