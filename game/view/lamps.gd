extends RefCounted
## Whatever burns lights up the canyon around it, in the colour of whoever it's about: a shot in flight, a fist or
## a pair of boots that can hit and the floor they land on, a head on its leap, the flash as a shot leaves, a hole that
## was just blasted, a blow that was caught, the whole length of a Bro-Fu, and someone going down or coming back, whose
## light runs out through the neon of the rock in a wave.
## lamps.gdshaderinc does the lighting.

const Blows = preload("res://game/view/blows.gd")
const BroFu = preload("res://game/bro_fu.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
const Look = preload("res://game/view/look.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Series = preload("res://game/series.gd")

const UNIT := 32.0
# As many as the shaders take.
const MOST := 24
# How far each of them reaches, in pixels, and how long those last that don't fly.
const SHOT := 130.0
const LIMB := 110.0
const FLASH := 200.0
const FLASH_TIME := 0.12
const LANDING := 150.0
const LANDING_TIME := 0.25
const CATCH := 170.0
const CATCH_TIME := 0.2
const KNOCKOUT := 300.0
const KNOCKOUT_TIME := 0.6
const RESCUE := 260.0
const RESCUE_TIME := 0.6
# A hole lights the rock this far past its rim until it has cooled.
const RIM := 55.0
const COOLING := 0.6
# Two bros charging up, and then a lamp for every so many pixels of their beam, lit as it burns past. The light of the
# two fists that meet reaches further. All of it goes out this long after the beam.
const CHARGE := 170.0
const BEAM := 170.0
const BEAM_STEP := 100.0
const BUMP := 340.0
const BUMP_APART := 30.0
const AFTERGLOW := 0.25
# What light does while everything else is dark, in the terms of "lamps" in look.gd.
const DARK := Vector3(0.9, 0.9, 0.9)


class Lamp:
	var at: Vector2
	var reach: float
	var ink: Color
	var bright := 1.0
	# How long it lasts and how old it is, which is less than 0 for one that isn't lit yet. One that lasts no time at
	# all burns for a tick.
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
		return bright * (0.0 if age < 0.0 else 1.0 - age / life if life > 0.0 else 1.0)


var _series: Series
var _fading: Array[Lamp] = []


func show_match(series: Series) -> void:
	if _series and _series.event.is_connected(_event):
		_series.event.disconnect(_event)
	_series = series
	_fading.clear()
	if _series:
		_series.event.connect(_event)


## Lights everything painted with these. dark is how far two bros have put out the rest of the light, from 0 to 1.
func tick(flat: Overlay, dt: float, paints: Array[ShaderMaterial], dark: float) -> void:
	for i: int in range(_fading.size() - 1, -1, -1):
		_fading[i].age += dt
		if _fading[i].age >= _fading[i].life:
			_fading.remove_at(i)
	var lit := _fading.duplicate()
	for shot: Cast.Pulse in _series.pulses if _series else []:
		if shot.hidden or shot.dead or shot.age < 0 or shot.empty_gun:
			continue
		var ink: Color = Look.CREW[shot.caster.id][0]
		if shot.burst:
			lit.append(Lamp.new(shot.pos, shot.radius * 2.0, ink))
		else:
			var lamp := Lamp.new(flat.led(shot, shot.pos), SHOT * flat._round_size(shot), ink)
			# It grows, so the rock beside a fighter isn't lit before their shot has left.
			lamp.bright = smoothstep(0.0, 0.1, shot.age)
			lit.append(lamp)
	for body: Fighter in _series.fighters if _series else []:
		var limb := flat.strike(body)
		if limb.is_finite():
			lit.append(Lamp.new(limb, LIMB, Look.CREW[body.id][0]))
		if body.head and body.head.leaping:
			lit.append(Lamp.new(body.head.pos, LIMB, Look.CREW[body.id][0]))
	for pair: BroFu in _series.bros if _series else []:
		if pair.hum > 0.0:
			for i: int in 2:
				var lamp := Lamp.new(pair.to if i else pair.from, CHARGE, Look.CREW[pair.ids[i]][0])
				lamp.bright = pair.hum
				lit.append(lamp)
	if lit.size() > MOST:
		lit.sort_custom(func(one: Lamp, other: Lamp) -> bool: return one.strength() > other.strength())
		lit.resize(MOST)
	var places := PackedVector4Array()
	var inks := PackedVector4Array()
	for lamp: Lamp in lit:
		var crest := lamp.runs * sqrt(maxf(0.0, lamp.age) / lamp.life) if lamp.runs else 0.0
		places.append(Vector4(lamp.at.x, -lamp.at.y, lamp.reach, crest) / UNIT)
		inks.append(Vector4(lamp.ink.r, lamp.ink.g, lamp.ink.b, lamp.strength()))
	places.resize(MOST)
	inks.resize(MOST)
	for paint: ShaderMaterial in paints:
		paint.set_shader_parameter(&"lamps", lit.size())
		if lit:
			paint.set_shader_parameter(&"lamp_at", places)
			paint.set_shader_parameter(&"lamp_ink", inks)
			paint.set_shader_parameter(&"lamp_does", Look.hour.lamps.lerp(DARK, dark))
			paint.set_shader_parameter(&"lamp_lap", Vector2(_series.arena.width, _series.arena.height) / UNIT)


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	match kind:
		&"cast":
			_fading.append(Lamp.new(at, FLASH, Look.CREW[actor][0], FLASH_TIME))
		&"dig" when actor >= 0:
			_fading.append(Lamp.new(at, value + RIM, Look.CREW[actor][0], COOLING))
		&"thud":
			_fading.append(Lamp.new(at, LANDING, Look.CREW[actor][0], LANDING_TIME))
		&"hit":
			_fading.append(Lamp.new(at, CATCH, Look.GOLD[1], CATCH_TIME))
		&"absorb":
			_fading.append(Lamp.new(at, CATCH, Look.CREW[actor][0], CATCH_TIME))
		&"ko":
			# With swords it says who did it (see verdict.gd).
			var ink: Color = Look.CREW[actor if _series.rules.swords and actor >= 0 else target][0]
			var wave := Lamp.new(at, KNOCKOUT, ink, KNOCKOUT_TIME, KNOCKOUT)
			wave.bright = 2.0
			_fading.append(wave)
			_fading.append(Lamp.new(at, KNOCKOUT * 0.3, ink, KNOCKOUT_TIME * 0.5))
		&"rescue":
			var wave := Lamp.new(at, RESCUE, Look.CREW[target][0], RESCUE_TIME, RESCUE)
			wave.bright = 2.0
			var near := Lamp.new(at, RESCUE * 0.45, Look.CREW[actor][0], RESCUE_TIME * 0.6)
			for lamp: Lamp in [wave, near]:
				# With the flash as the two halves of their heart meet.
				lamp.age = -Blows.MEET
				_fading.append(lamp)
		&"beam":
			for pair: BroFu in _series.bros:
				if pair.caller == actor:
					_line(pair)


# The light of a whole beam: from both ends to the middle, where each half keeps to its own side.
func _line(pair: BroFu) -> void:
	var ends: Array[Vector2] = [pair.from, pair.to]
	var long := pair.from.distance_to(pair.to) * 0.5
	var count := maxi(1, ceili(long / BEAM_STEP))
	for i: int in 2:
		var way := ends[i].direction_to(ends[1 - i])
		for k: int in count + 1:
			var wait := BroFu.BURN_TIME * k / count
			var lamp := Lamp.new(ends[i] + way * minf(long * k / count, long - BUMP_APART), BUMP if k == count else BEAM,
					Look.CREW[pair.ids[i]][0], BroFu.BEAM_TIME + AFTERGLOW - wait)
			lamp.age = -wait
			lamp.bright = 1.5
			_fading.append(lamp)
