extends Node3D
## Whatever hangs in the air between the rock and the shots. It's drawn a little nearer than the fight,
## but still over the very pixels where it is in the fight.

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Look = preload("res://game/view/look.gd")
const Models = preload("res://game/view/props/models.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Part = preload("res://game/view/props/part.gd")
const Series = preload("res://game/series.gd")

const UNIT := 32.0
# How far in front of the fight it hangs.
const DEPTH := 0.2

var _flat: Overlay
var _series: Series
var _arena: Arena
var _eye := Vector3.BACK
var _parts: Array[Part] = []
var _bars := _part(Models.block(), 512)


func show_match(flat: Overlay) -> void:
	_flat = flat
	_series = flat.series
	_arena = flat.arena


# How far to move something to each repeat of the map where it shows.
func _shifts(box: Rect2) -> Array[Vector2]:
	var lap := Vector2(_arena.width, _arena.height)
	var first := ((_flat._shown.position - box.end) / lap).ceil()
	var last := ((_flat._shown.end - box.position) / lap).floor()
	var shifts: Array[Vector2] = []
	for x: int in range(int(first.x), int(last.x) + 1):
		for y: int in range(int(first.y), int(last.y) + 1):
			shifts.append(Vector2(x, y) * lap)
	return shifts


# A point of the fight, brought nearer along the line of sight, so it still covers the same pixel.
func _spot(point: Vector2, z: float) -> Vector3:
	return Vector3(point.x / UNIT, -point.y / UNIT, 0).lerp(_eye, z / _eye.z)


# What's nearer has to be this much smaller to look the same size.
func _shrink(z: float) -> float:
	return 1.0 - z / _eye.z


# A straight bar that reaches half its width past both points, so bars that meet leave no gap.
func _bar(from: Vector2, to: Vector2, wide: float, z: float, tint: Color) -> void:
	var way := to - from
	var size := Vector3(way.length() + wide, wide, 1) * _shrink(z)
	var form := Basis(Vector3.BACK, -way.angle()) * Basis.from_scale(size)
	_bars.put(Transform3D(form, _spot((from + to) * 0.5, z)), tint)


func _part(shape: ArrayMesh, most: int) -> Part:
	var part := Part.new(shape, most, Look.paint())
	_parts.append(part)
	add_child(part)
	return part
