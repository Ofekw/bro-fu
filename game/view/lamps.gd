extends RefCounted
## Whatever burns lights up the canyon around it, in the colour of whoever it's about: a fist or a pair of boots that can hit
## and the floor they land on, a hole that was just blasted, a blow that was caught, and someone going down, whose light
## runs out through the neon of the rock in a wave.
## lamps.gdshaderinc does the lighting.

const Fighter = preload("res://game/fighter.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Series = preload("res://game/series.gd")

const UNIT := 32.0
# As many as the shaders take.
const MOST := 24
# How far each of them reaches, in pixels, and how long it lasts.
const LIMB := 110.0
const LANDING := 150.0
const LANDING_TIME := 0.25
const CATCH := 170.0
const CATCH_TIME := 0.2
const KNOCKOUT := 300.0
const KNOCKOUT_TIME := 0.6
# A hole lights the rock this far past its rim until it has cooled.
const RIM := 55.0
const COOLING := 0.6


class Lamp:
	var at: Vector2
	var reach: float
	var ink: Color
	var bright := 1.0
	# How long it lasts and how old it is. One that lasts no time at all burns for a tick.
	var life := 0.0
	var age := 0.0
	# How far its light runs out. It's all there at once if that's 0.
	var runs := 0.0

	func _init(place: Vector2, far: float, color: Color, lasts := 0.0, running := 0.0) -> void:
		at = place
		reach = far
		ink = color
		life = lasts
		runs = running

	func strength() -> float:
		return bright * (1.0 - age / life if life > 0.0 else 1.0)


var _series: Series
var _fading: Array[Lamp] = []


func show_match(series: Series) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	_series = series
	_fading.clear()
	if _series:
		_series.event.connect(_event)


## Lights everything painted with these.
func tick(flat: Overlay, dt: float, paints: Array[ShaderMaterial]) -> void:
	for i: int in range(_fading.size() - 1, -1, -1):
		_fading[i].age += dt
		if _fading[i].age >= _fading[i].life:
			_fading.remove_at(i)
	var lit := _fading.duplicate()
	for body: Fighter in _series.fighters if _series else []:
		var limb := flat.strike(body)
		if limb.is_finite():
			lit.append(Lamp.new(limb, LIMB, Look.CREW[body.id][0]))
	if lit.size() > MOST:
		lit.sort_custom(func(one: Lamp, other: Lamp) -> bool: return one.strength() > other.strength())
		lit.resize(MOST)
	var places := PackedVector4Array()
	var inks := PackedVector4Array()
	for lamp: Lamp in lit:
		var crest := lamp.runs * sqrt(lamp.age / lamp.life) if lamp.runs else 0.0
		places.append(Vector4(lamp.at.x, -lamp.at.y, lamp.reach, crest) / UNIT)
		inks.append(Vector4(lamp.ink.r, lamp.ink.g, lamp.ink.b, lamp.strength()))
	places.resize(MOST)
	inks.resize(MOST)
	for paint: ShaderMaterial in paints:
		paint.set_shader_parameter(&"lamps", lit.size())
		if lit:
			paint.set_shader_parameter(&"lamp_at", places)
			paint.set_shader_parameter(&"lamp_ink", inks)
			paint.set_shader_parameter(&"lamp_does", Look.hour.lamps)
			paint.set_shader_parameter(&"lamp_lap", Vector2(_series.arena.width, _series.arena.height) / UNIT)


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"dig" when actor >= 0:
			_fading.append(Lamp.new(at, value + RIM, Look.CREW[actor][0], COOLING))
		&"thud":
			_fading.append(Lamp.new(at, LANDING, Look.CREW[actor][0], LANDING_TIME))
		&"absorb":
			_fading.append(Lamp.new(at, CATCH, Look.CREW[actor][0], CATCH_TIME))
		&"ko":
			# It says who did it (see verdict.gd).
			var ink: Color = Look.CREW[actor if actor >= 0 else target][0]
			var wave := Lamp.new(at, KNOCKOUT, ink, KNOCKOUT_TIME, KNOCKOUT)
			wave.bright = 2.0
			_fading.append(wave)
			_fading.append(Lamp.new(at, KNOCKOUT * 0.3, ink, KNOCKOUT_TIME * 0.5))
