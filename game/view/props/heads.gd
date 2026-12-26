extends RefCounted
## The round stone: a bro's head with a headband and sunglasses, about its own middle, in pixels. It's smug as long as it
## lies there, and it screams once it rolls. The white shapes are coloured when drawn.

const Look = preload("res://game/view/look.gd")
const Solid = preload("res://game/view/props/solid.gd")

const RADIUS := 36.0
# It isn't nearly as deep as it's wide, or it would stick out past the fighters. The light falls on it as if it were.
const DEEP := 12.0
# These don't take all of the light, so its face still stands out at night.
const SKIN: Array[Color] = [Color("fddb90", 0.45), Color("f3c27c", 0.45), Color("ffe9b8", 0.45)]
const HAIR: Array[Color] = [Color("7d0a80", 0.8), Color("5f0b73", 0.8), Color("9a1d8c", 0.8)]
const DARK := Color("010f66", 0)
const TEETH := Color("fffbe8", 0)
const TONGUE := Color("f62059", 0)

# From where to where its headband goes, and how much further up all of its upper face is when it screams.
const BAND := Vector2(11, 20)
const LIFT := 5.0
# The left lens, clockwise from its upper outer corner. Its inner corners come down when it screams.
const LENS: Array[Vector2] = [Vector2(-29, 9), Vector2(-3, 9), Vector2(-6, -6), Vector2(-22, -7)]
const GLARE: Array[Vector2] = [Vector2(-31, 9), Vector2(-3, 3), Vector2(-7, -8), Vector2(-22, -8)]
# How far out a swoosh goes round it and how thick it is, how far round it gets, and how many bends it takes.
const SWOOSH := Vector2(51, 12)
const SWEEP := 2.3
const BENDS := 10


## All of it that keeps its own colours.
static func face(screams: bool) -> ArrayMesh:
	var solid := Solid.new()
	var up := LIFT if screams else 0.0
	var hairline := (BAND.x + BAND.y) * 0.5 + up
	_slice(solid, -RADIUS, hairline, 1.0, SKIN)
	_slice(solid, hairline, RADIUS, 1.0, HAIR)
	for lens: Array in _lenses(screams):
		_plate(solid, Solid.inset(lens, -2.6), 15.5, 5, DARK)
		# The sky, in a slanted strip across the glass.
		var shine: Array[Vector2] = []
		for spot: Vector2 in [Vector2(0.28, 0.1), Vector2(0.48, 0.1), Vector2(0.36, 0.9), Vector2(0.18, 0.9)]:
			shine.append(lens[0].lerp(lens[1], spot.x).lerp(lens[3].lerp(lens[2], spot.x), spot.y))
		solid.cap(Solid.at(shine, 18.2), TEETH)
	solid.box(Vector3(-6, 1 + up, 6), Vector3(6, 7 + up, 15), DARK)
	for side: float in [-1.0, 1.0]:
		solid.box(Vector3(side * 31.5 - 3.5, 2 + up, 0), Vector3(side * 31.5 + 3.5, 8 + up, 9), DARK)
	_plate(solid, [Vector2(-3, 1 + up), Vector2(3, 1 + up), Vector2(7, -11 + up), Vector2(-7, -11 + up)], 20, 6, SKIN[1], 2.5)
	if screams:
		_shout(solid)
	else:
		_grin(solid)
		# Something to hold it up on either side, and a dark rim round all of it.
		for side: float in [-1.0, 1.0]:
			_plate(solid, Solid.inset(_wedge(side), -2.5), 1, -6, DARK)
			_plate(solid, _wedge(side), 9, -6, SKIN[1], 2.5)
		solid.cap(Solid.oval(20, Vector2.ONE * (RADIUS + 2.5), 0, -2), DARK)
	return solid.model()


## Its headband, in white.
static func band(screams: bool) -> ArrayMesh:
	var solid := Solid.new()
	var up := LIFT if screams else 0.0
	_slice(solid, BAND.x + up, BAND.y + up, 1.07, [Color(1, 1, 1, 0.5)])
	return solid.model()


## Its lenses, in white.
static func lenses(screams: bool) -> ArrayMesh:
	var solid := Solid.new()
	for lens: Array in _lenses(screams):
		_plate(solid, lens, 17.5, 14, Color(1, 1, 1, 0))
	return solid.model()


## What goes behind a rolling one, in white, for a rim this wide.
static func rim(wide: float) -> ArrayMesh:
	var solid := Solid.new()
	solid.cap(Solid.oval(24, Vector2.ONE * (RADIUS + wide), 0, 0), Color(1, 1, 1, 0))
	return solid.model()


## A swoosh that goes round it clockwise while it spins on the spot, in white and this much bigger all round: thick in front
## and pointed at the end. Turned over it goes the other way.
static func swoosh(grown := 0.0) -> ArrayMesh:
	var solid := Solid.new()
	var last := []
	for bend: int in BENDS + 1:
		var part := float(bend) / BENDS
		var half := thick(part) * 0.5 + grown
		var way := Vector2.from_angle(lerpf(-grown, SWOOSH.x * SWEEP + grown * 2, part) / SWOOSH.x)
		var ends := [way * (SWOOSH.x - half), way * (SWOOSH.x + half)]
		if last:
			var corners: Array[Vector3] = []
			for corner: Vector2 in [last[0], ends[0], ends[1], last[1]]:
				corners.append(Vector3(corner.x, corner.y, 0))
			solid.quad(corners[0], corners[1], corners[2], corners[3], Color(1, 1, 1, 0))
			solid.quad(corners[3], corners[2], corners[1], corners[0], Color(1, 1, 1, 0))
		last = ends
	return solid.model()


## How thick a swoosh is this far along it, from 0 in front to 1.
static func thick(part: float) -> float:
	return SWOOSH.y * minf(1, part * 5 + 0.3) * (1 - part)


## A streak in white, one pixel wide where it starts and one long.
static func streak() -> ArrayMesh:
	var solid := Solid.new()
	solid.cap(Solid.at([Vector2(0, 0.5), Vector2(1, 0), Vector2(0, -0.5)], 0), Color(1, 1, 1, 0))
	return solid.model()


static func _lenses(screams: bool) -> Array:
	var left := []
	var right := []
	for corner: Vector2 in (GLARE if screams else LENS):
		var spot := corner + Vector2(0, LIFT if screams else 0.0)
		left.append(spot)
		right.push_front(Vector2(-spot.x, spot.y))
	# The right one starts at its upper inner corner, so the light falls on both from the same side.
	return [left, [right[2], right[3], right[0], right[1]]]


# One corner of its mouth is higher than the other, and it shows its teeth.
static func _grin(solid: Solid) -> void:
	var lips: Array[Vector2] = [Vector2(-17, -17), Vector2(19, -13), Vector2(15, -25), Vector2(-9, -27)]
	_plate(solid, lips, 14.5, 4, DARK)
	solid.cap(Solid.at(Solid.inset(lips, 2.4), 15.2), TEETH)
	for x: float in [-6.0, 1.5, 9.0]:
		solid.box(Vector3(x - 0.7, -26, 14.6), Vector3(x + 0.7, -14, 15.6), DARK)


# Its mouth is as wide open as it gets.
static func _shout(solid: Solid) -> void:
	solid.cap(Solid.oval(12, Vector2(18, 13.5), -20.5, 14.5), DARK)
	solid.cap(Solid.oval(10, Vector2(10, 5), -27.5, 15), TONGUE)
	var upper: Array[Vector2] = [Vector2(-11.5, -9.5), Vector2(11.5, -9.5), Vector2(15, -16), Vector2(-15, -16)]
	var lower: Array[Vector2] = [Vector2(-13, -28), Vector2(13, -28), Vector2(8.5, -32.2), Vector2(-8.5, -32.2)]
	solid.cap(Solid.at(upper, 15.4), TEETH)
	solid.cap(Solid.at(lower, 15.4), TEETH)
	for x: float in [-7.0, 0.0, 7.0]:
		solid.box(Vector3(x - 0.7, -16.5, 15), Vector3(x + 0.7, -9, 15.8), DARK)


static func _wedge(side: float) -> Array:
	var outline := [Vector2(-35, -36), Vector2(-33, -26), Vector2(-22, -30), Vector2(-15, -36)]
	if side < 0:
		return outline
	var other := []
	for corner: Vector2 in outline:
		other.push_front(Vector2(-corner.x, corner.y))
	return other


static func _plate(solid: Solid, outline: Array, near: float, far: float, tone: Color, cut := 0.6) -> void:
	solid.plate(outline, near, far, cut, tone, [tone], [tone])


# What lies between two heights of a ball that's been pressed flat.
static func _slice(solid: Solid, low: float, high: float, grown: float, tones: Array[Color]) -> void:
	var ball := Solid.sphere(1, 0.12, 5)
	var size := Vector3(RADIUS, RADIUS, DEEP) * grown
	for i: int in range(0, ball.size(), 3):
		var normal := (ball[i + 2] - ball[i]).cross(ball[i + 1] - ball[i]).normalized()
		if normal.z < -0.1:
			continue
		var facet := _cut([ball[i] * size, ball[i + 1] * size, ball[i + 2] * size], low, 1)
		facet = _cut(facet, high, -1)
		for corner: int in range(1, facet.size() - 1):
			solid.tri(facet[0], facet[corner], facet[corner + 1], tones[i / 3 % tones.size()])
			for last: int in range(solid.normals.size() - 3, solid.normals.size()):
				solid.normals[last] = normal


# What's left of a facet over this height, or under it.
static func _cut(facet: Array, height: float, side: float) -> Array:
	var kept := []
	for i: int in facet.size():
		var from: Vector3 = facet[i - 1]
		var to: Vector3 = facet[i]
		var here := (from.y - height) * side
		var there := (to.y - height) * side
		if here * there < 0:
			kept.append(from.lerp(to, here / (here - there)))
		if there >= 0:
			kept.append(to)
	return kept
