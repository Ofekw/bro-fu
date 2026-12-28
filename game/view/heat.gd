extends Node3D
## The light round a fist or a pair of boots that can hit, and the flash where a dive ends in the floor.

const Fighter = preload("res://game/fighter.gd")
const Hang = preload("res://game/view/hang.gd")
const Look = preload("res://game/view/look.gd")
const Forms = preload("res://game/view/forms.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")

# How far in front of the fight the flash is: clear of every fighter.
const AHEAD := 6.0
# How far the light of a fist or a pair of boots reaches.
const BLOW := 46.0
# How long the floor burns once a pair of boots has hit it, and how far that lights up.
const SPARK := 0.08
const LIT := 66.0

var _front := Node3D.new()
var _back := Node3D.new()
var _sparks := Part.new(Forms.spark(), 32, Look.burn())
var _glows := Part.new(Forms.disc(), 64, Look.glow())


func _init() -> void:
	add_child(_front)
	add_child(_back)
	_front.add_child(_sparks)
	_back.add_child(_glows)
	# After the patches that calm the rock behind it, and before the flat picture with the rubble.
	Look.glow().render_priority = 2
	_glows.sorting_offset = -500
	Look.burn().set_shader_parameter(&"depth", Hang.DEPTH)


## Once a tick, when the camera has found its place.
func tick(flat: Overlay, eye: Vector3) -> void:
	_front.transform = Hang.ahead(AHEAD, eye)
	_back.transform = Hang.ahead(Hang.BEHIND, eye)
	if flat.series:
		_strike(flat)
		_land(flat)
	_sparks.finish()
	_glows.finish()


# They burn themselves (facet.gdshader).
func _strike(flat: Overlay) -> void:
	for body: Fighter in flat.series.fighters:
		var limb := flat.strike(body)
		if limb.is_finite():
			for at: Vector2 in flat._images(limb, 60):
				_glows.put(Hang.at(Basis.IDENTITY, BLOW, at), Color(Look.CREW[body.id][0], 1.0))


# A dive ends in the floor. All of its heat goes into that at once, right where the boots are and no wider, and then
# there's only what it broke (blows.gd).
func _land(flat: Overlay) -> void:
	# Nobody dives while the canyon lies on its back. Whoever is down on one knee there has fallen into a pit.
	if flat.arena.tilt > 0.0:
		return
	for body: Fighter in flat.series.fighters:
		var left := 1.0 - (Fighter.KNEE_TIME - body.knee) / SPARK
		if body.hp <= 0 or body.knee <= 0 or left <= 0:
			continue
		var turn := Hang.facing(Vector2(0, -body.down)) * Basis.from_scale(Vector3(left, 0.75 + 0.25 * left, 1))
		for at: Vector2 in flat._images(body.pos - Vector2(0, 2 * body.down), 90):
			_sparks.put(Hang.at(turn, 1, at), Color(Look.CREW[body.id][0], 1.0))
			_glows.put(Hang.at(Basis.IDENTITY, LIT * (0.5 + 0.5 * left), at), Color(Look.CREW[body.id][0], left))
