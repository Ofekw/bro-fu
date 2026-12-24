extends "res://game/field.gd"
## What the 3D view still draws flat, on top of the stage. The old 2D view without its
## backdrop, shrinking as each part moves into 3D.


func _ready() -> void:
	super()
	city.visible = false
