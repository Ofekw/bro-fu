extends "res://game/field.gd"
## What the 3D view still draws flat, just behind the fighters. The old 2D view without its
## backdrop, shrinking as each part moves into 3D.

# Seats that stand on the stage as models. Only what surrounds them is drawn here.
var modelled: Array[int] = []


func _ready() -> void:
	super()
	city.visible = false


func worker(at: Vector2, id: int, family: int, direction: float, pose: Pose, zoom := 2,
		flash := false, aim := Vector2.RIGHT, actor: WorkerBody = null, clock := 0.0,
		continuation := false, ready := false) -> void:
	if id not in modelled:
		super(at, id, family, direction, pose, zoom, flash, aim, actor, clock, continuation, ready)
