## The Bro-Fu as everyone sees it. Dashes run from someone with an arm up to the teammate who can answer. Once both arms
## are up, two ropes of light wind round the line between them, tighter and tighter, until they're just as wide as the
## beam will be, and a fist grows at either end. Then each of the two throws an arm of light, and the fists bump in the
## middle. The arms are gone as soon as it's over, and all that's left are two hands that open.
## Only the arms and their fists can hurt, so only they are solid, burn white and hang in front of everyone. Thin lines
## show where they will be.
extends "res://game/view/air.gd"

const BroFu = preload("res://game/bro_fu.gd")
const Shapes = preload("res://game/view/shot_models.gd")
const Shots = preload("res://game/view/shots.gd")

# How wide the line of dashes is, the dark rim round it, and how far it keeps from the middle of the two.
const LINE := 4.0
const RIM := 2.5
const CLEAR := 26.0
# How long a dash is, how far apart two of them start, and how fast they run.
const DASH := 14.0
const GAP := 34.0
const PACE := 170.0
# How far the knuckles of someone with an arm up are from their middle. The light starts right there, so that both of
# their own fists show, and this is how long one made of light is.
const FIST := 30.0
const LONG := 46.0
# Half as thick as a rope is, how far from the line it winds at first, and how much of the line it takes to go round
# once: at first, and when it's tight.
const ROPE := 3.2
const OPEN := 46.0
const SLACK := 120.0
const TWIST := 84.0
# How thick the lines along both edges of the beam to come are, and the dark rim round them.
const EDGE := 3.2
const EDGE_RIM := 1.8
# By now both of them stand still and the ropes are as tight as they get. Until it fires, the edges move apart.
const STILL := 1.0 - BroFu.POSE_TIME / BroFu.HUM_TIME
# How far that has come when the ropes are all the way out of the fists.
const OUT := 0.15
# How long the waves on the arms are and how fast they run towards the fists, how fast the arms flutter, and how far in
# front of the fight they are: past everyone, like a shot.
const WAVE := 76.0
const RUSH := 720.0
const FLUTTER := 95.0
const FRONT := 5.8
# For how long the fists stay squashed, how long the star behind them lasts and how large it is, and the same for the
# two arcs that run away from it.
const PRESS := 0.07
const STAR_TIME := 0.17
const STAR := 1.9
const ARC_TIME := 0.25
const ARC := 110.0
# How long what's left takes to go: the glow of the arms and the hands. Those are drawn back this far.
const GLOW_LEFT := 0.14
const HAND_LEFT := 0.5
const BACK := 50.0
# How far the light round all this reaches.
const HALO := 62.0

var _ropes := _light(Shapes.rope(), 32, true)
var _arms := _light(Shapes.arm(), 16, true)
var _arcs := _light(Shapes.ring([0.0], 1.25, 24), 16, true)
var _stars := _light(Shapes.bang(), 16)
var _balls := _light(Shapes.ball(), 16)
var _fists: Array[Part] = [_light(Shapes.fist(), 16), _light(Shapes.fist(true), 16)]
var _hands: Array[Part] = [_light(Shapes.hand(), 16), _light(Shapes.hand(true), 16)]
var _halos := _light(Shapes.disc(), 48, false, Look.glow())
var _embers: Dictionary[BroFu, Ember] = {}
var _clock := 0.0


# Half of the line: from the knuckles of one of the two to the middle.
class Half:
	var id: int
	var start: Vector2
	var way: Vector2
	var long: float
	# How large the fist is. Two who stand close together have less room for theirs.
	var size: float
	# Whether it's the second half. Its ropes are the mirror image of the other's, so that they meet.
	var second: bool

	func _init(whose: int, from: Vector2, to: Vector2, last: bool) -> void:
		id = whose
		way = (to - from).normalized()
		start = from + way * FIST
		long = maxf(0.0, from.distance_to(to) * 0.5 - FIST)
		size = clampf(long / LONG, 0.45, 1.0)
		second = last

	# This far out, and this far to the side of the line.
	func point(far: float, side := 0.0) -> Vector2:
		return start + way * far + way.orthogonal() * side

	# How far the knuckles are from the start, given how much of the line has burnt.
	func reach(front: float) -> float:
		return lerpf(minf(LONG * size, long), long, front)

	# Something that's 1 long, stretched from the start as far as this.
	func stretch(far: float, lift: float) -> Transform3D:
		return Shots._at(Shots._facing(way) * Basis.from_scale(Vector3(far, 1, 1)), 1.0, start, lift)

	# The light round everything up to there.
	func glow(far: float) -> Transform3D:
		return Shots._at(Shots._facing(way) * Basis.from_scale(Vector3(far * 0.6 + HALO * 0.5, HALO, 1)), 1.0, point(far * 0.5))


# What a beam leaves behind.
class Ember:
	var ids: Array[int]
	var from: Vector2
	var to: Vector2
	var front: float
	var age := 0.0

	func _init(pair: BroFu) -> void:
		ids = pair.ids
		from = pair.from
		to = pair.to
		front = pair.front


func _init() -> void:
	_halos.sorting_offset = -500


# A shape in the material of the shots. Each stands on its own, so that it goes into the layer its copies ask for.
func _light(shape: ArrayMesh, most: int, custom := false, ink := Look.shot()) -> Part:
	var part := Part.new(shape, most, ink, custom)
	_parts.append(part)
	add_child(part)
	return part


func clear() -> void:
	_embers.clear()


## Once a tick, when the camera has found its place.
func tick(dt: float, eye: Vector3) -> void:
	_eye = eye
	if _series:
		_clock += dt
		_arena = _series.arena
		for pair: BroFu in _series.bros:
			if pair.beam > 0.0:
				_embers[pair] = Ember.new(pair)
				_draw_beam(pair)
			elif pair.hum > 0.0:
				_draw_hum(pair)
			elif pair.caller >= 0:
				_draw_call(pair)
		_draw_embers(dt)
	for part: Part in _parts:
		part.finish()


# Whoever has an arm up is asking the other one.
func _draw_call(pair: BroFu) -> void:
	var first := pair.caller == pair.ids[0]
	var start := pair.from if first else pair.to
	var gap := (pair.to - pair.from) * (1.0 if first else -1.0)
	var long := gap.length() - 2.0 * CLEAR
	var way := gap.normalized()
	var off := 0.0 if _flat.still else fposmod(_clock * PACE, GAP) - GAP
	for shift: Vector2 in _shifts(_box(pair.from, pair.to)):
		for i: int in maxi(0, ceili(long / GAP) + 1):
			var near := maxf(0.0, off + i * GAP)
			var far := minf(long, off + i * GAP + DASH)
			if far > near:
				_stroke(start + shift + way * (CLEAR + near), start + shift + way * (CLEAR + far), LINE, _tint(pair.caller))


# None of this can hurt yet, so it's behind everyone and in the colours of the two.
func _draw_hum(pair: BroFu) -> void:
	var back := Shots._layer(Shots.BEHIND, _eye)
	var tight := smoothstep(0.0, STILL, pair.hum)
	var full := clampf((pair.hum - STILL) / (1.0 - STILL), 0.0, 1.0)
	# It turns faster and faster.
	var spin := 0.0 if _flat.still else TAU * (0.8 * pair.hum + 1.7 * pair.hum * pair.hum)
	var shake := Vector2.ZERO if _flat.still else Vector2(sin(_clock * 97), cos(_clock * 83)) * 1.5 * full
	for half: Half in _halves(pair.ids, pair.from, pair.to):
		var tint := _tint(half.id)
		var far := half.long * smoothstep(0.0, OUT, pair.hum)
		_wind(back, half, pair.ids, far, lerpf(OPEN, BroFu.WIDE - ROPE, tight), lerpf(SLACK, TWIST, tight), spin)
		if full > 0.0:
			_mark_out(half, 0.0, BroFu.WIDE * full, tint)
			var size := half.size * lerpf(0.35, 1.0, full)
			var at := half.point(LONG * size) + shake
			_part_for(_fists, half).put(back * Shots._at(Shots._facing(half.way), size, at, 22), tint)
			_halos.put(back * Shots._at(Basis.IDENTITY, HALO * full, half.start), Color(tint, 0.9 * full))


# Both edges of what the beam will fill, from this far out to the middle.
func _mark_out(half: Half, near: float, wide: float, tint: Color) -> void:
	if near < half.long:
		for side: float in [-wide, wide]:
			_stroke(half.point(near, side), half.point(half.long, side), EDGE, tint, EDGE_RIM)


# Each half is the colour of the one it comes from.
func _draw_beam(pair: BroFu) -> void:
	var front := Shots._layer(FRONT, _eye)
	var back := Shots._layer(Shots.BEHIND, _eye)
	var met := _met(pair)
	var press := clampf(1.0 - met / PRESS, 0.0, 1.0) if met >= 0.0 else 0.0
	var squash := Basis.from_scale(Vector3(1.0 - 0.22 * press, 1.0 + 0.16 * press, 1))
	var wide := BroFu.WIDE + (0.0 if _flat.still else sin(_clock * FLUTTER) * 1.2)
	var halves := _halves(pair.ids, pair.from, pair.to)
	for half: Half in halves:
		var tint := Color(_tint(half.id), 1.0)
		var reach := half.reach(pair.front)
		var arm := reach - LONG * half.size * 0.5
		_mark_out(half, reach, BroFu.WIDE, _tint(half.id))
		if arm > 0.0:
			var run := 0.0 if _flat.still else fposmod(-_clock * RUSH / WAVE * TAU, TAU)
			_arms.put(front * half.stretch(arm, 0), tint, Color(run, arm / WAVE * TAU, 0, wide))
			_halos.put(back * half.glow(arm), Color(tint, 0.6))
		_balls.put(front * Shots._at(Basis(Vector3.UP, _clock * 9), 1.3, half.start, 14), tint)
		_part_for(_fists, half).put(front * Shots._at(Shots._facing(half.way) * squash, half.size, half.point(reach), 24), tint)
		_halos.put(back * Shots._at(Basis.IDENTITY, HALO * 1.5, half.point(reach)), Color(tint, 0.8))
	if met >= 0.0:
		_draw_bump(halves, met)


# How long ago the two fists met, or less than 0.
func _met(pair: BroFu) -> float:
	return BroFu.BEAM_TIME - BroFu.BURN_TIME - pair.beam if pair.front >= 1.0 else -1.0


# A star and two arcs where the fists have met. They can't hurt, so they're behind everyone and in colour.
func _draw_bump(halves: Array[Half], since: float) -> void:
	var back := Shots._layer(Shots.BEHIND, _eye)
	var star := 1.0 - since / STAR_TIME
	var share := since / ARC_TIME
	for half: Half in halves:
		var middle := half.point(half.long)
		var turn := Shots._facing(-half.way)
		if star > 0.0:
			_stars.put(back * Shots._at(turn, STAR * (0.55 + 0.45 * sqrt(star)), middle, -24 - int(half.second)), _tint(half.id))
		# Before there's nothing left of it but its outline.
		if share < 0.8:
			var radius := ARC * (1.0 - (1.0 - share) * (1.0 - share))
			_arcs.put(back * Shots._at(turn, 1.0, middle, -30), _tint(half.id), Color(maxf(20.0, radius), 1.6 * (1.0 - share), 0, 0))


# What's left can't hurt any more, so the arms are gone at once, and the rest is in the colours of the two, behind everyone.
func _draw_embers(dt: float) -> void:
	var back := Shots._layer(Shots.BEHIND, _eye)
	for pair: BroFu in _embers.keys():
		if pair.beam > 0.0:
			continue
		var ember := _embers[pair]
		if ember.age >= HAND_LEFT:
			_embers.erase(pair)
			continue
		var halves := _halves(ember.ids, ember.from, ember.to)
		var glow := maxf(0.0, 1.0 - ember.age / GLOW_LEFT)
		var share := ember.age / HAND_LEFT
		# It opens at once, waits a moment and shrinks.
		var open := lerpf(0.55, 1.1, smoothstep(0.0, 0.18, share)) * (1.0 - smoothstep(0.6, 1.0, share))
		var wave := 0.0 if _flat.still else sin(ember.age * 75.0) * 0.14
		for half: Half in halves:
			var tint := _tint(half.id)
			var arm := half.reach(ember.front) - LONG * half.size * 0.5
			if arm > 0.0 and glow > 0.0:
				_halos.put(back * half.glow(arm), Color(tint, 0.6 * glow))
			var at := half.point(arm - BACK * (1.0 - (1.0 - share) * (1.0 - share)))
			_part_for(_hands, half).put(back * Shots._at(Basis(Vector3.BACK, wave) * Shots._facing(half.way), half.size * open, at, 22), tint)
			_halos.put(back * Shots._at(Basis.IDENTITY, HALO * 1.5, at), Color(tint, 0.8 * (1.0 - share)))
		if ember.front >= 1.0:
			_draw_bump(halves, BroFu.BEAM_TIME - BroFu.BURN_TIME + ember.age)
		ember.age += dt


# Both ropes, from the start as far as this. Their waves run towards the middle.
func _wind(layer: Transform3D, half: Half, ids: Array[int], far: float, wide: float, pitch: float, spin: float) -> void:
	var turns := far * TAU / pitch
	for rope: int in 2:
		var angle := fposmod(PI * rope - spin, TAU)
		var twist := Color(wide, PI - angle, -turns, ROPE) if half.second else Color(wide, angle, turns, ROPE)
		_ropes.put(layer * half.stretch(far, 0), _tint(ids[rope]), twist)


# The hand whose thumb is up, whichever way it goes.
func _part_for(hands: Array[Part], half: Half) -> Part:
	return hands[int((half.way.x < 0) != (_arena.down < 0))]


# Both halves of the line, wherever the map shows them.
func _halves(ids: Array[int], from: Vector2, to: Vector2) -> Array[Half]:
	var halves: Array[Half] = []
	for shift: Vector2 in _shifts(_box(from, to)):
		halves.append(Half.new(ids[0], from + shift, to + shift, false))
		halves.append(Half.new(ids[1], to + shift, from + shift, true))
	return halves


func _box(from: Vector2, to: Vector2) -> Rect2:
	return Rect2(from, Vector2.ZERO).expand(to).grow(ARC + 10.0)


# A bar with a dark rim.
func _stroke(from: Vector2, to: Vector2, wide: float, tint: Color, rim := RIM) -> void:
	_bar(from, to, wide + 2.0 * rim, DEPTH, Color(Look.INK, 0))
	_bar(from, to, wide, DEPTH + 0.05, tint)


func _tint(id: int) -> Color:
	return Color(Look.CREW[id][0], 0)
