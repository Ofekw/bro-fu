extends Node3D
## The 3D side of the title and the menus: one canyon where things rise out of the ledge and
## sink back into it from page to page.

const Canyon = preload("res://game/ui/canyon.gd")
const Title = preload("res://game/ui/title.gd")

var canyon := Canyon.new()
var title := Title.new()


func _ready() -> void:
	add_child(canyon)
	title.canyon = canyon
	canyon.add_child(title)


func refresh(dt: float, still: bool, pull: Vector2, camera: Camera3D) -> void:
	if still:
		canyon.rest()
	else:
		canyon.tick(dt, pull, title.chase())
	title.tick(dt, still)
	canyon.frame(camera)
