extends "res://game/field.gd"
## What the 3D view still draws flat, just behind the fighters. The old 2D view without its
## backdrop, shrinking as each part moves into 3D.

# Seats that stand on the stage as models. Only what surrounds them is drawn here.
var modelled: Array[int] = []


func _ready() -> void:
	super()
	city.visible = false


# The HUD draws these three in front of the fighters: sights, numbers with shots left, and signs.
func _reticle(_body: Fighter) -> void:
	pass


func _tethers(_signs: Array[Rect2]) -> Array[Tag]:
	return []


func _sign(_signs: Array[Rect2], _at: Vector2, _rise: float, _upcoming := false) -> void:
	pass


func worker(at: Vector2, id: int, family: int, direction: float, pose: Pose, zoom := 2,
		flash := false, aim := Vector2.RIGHT, actor: WorkerBody = null, clock := 0.0,
		continuation := false, ready := false) -> void:
	if id not in modelled:
		super(at, id, family, direction, pose, zoom, flash, aim, actor, clock, continuation, ready)
