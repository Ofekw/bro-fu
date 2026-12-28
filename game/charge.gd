## An explosive charge stuck to the face of the rock. Whatever hits it, or digs right up to it, lights it.
extends RefCounted

const Ground = preload("res://game/ground.gd")
## How big it is, from its middle outwards.
const SIZE := 13.0
# How far its middle is clear of the rock, so that a blast from there gets out.
const CLEAR := 6.0

## Its middle, and which way the rock it's stuck to faces.
var pos: Vector2
var way: Vector2i
## The cell it's stuck to.
var cell: int


func _init(ground: Ground, column: int, row: int, faces: Vector2i) -> void:
	way = faces
	cell = row * ground.columns + column
	pos = ground.corner(column, row) + Vector2.ONE * Ground.CELL * 0.5 + Vector2(way) * (Ground.CELL * 0.5 + CLEAR)


func box() -> Rect2:
	return Rect2(pos, Vector2.ZERO).grow(SIZE)
