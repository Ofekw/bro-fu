extends Node3D
## The shots fighters fire in the menus: short bars of energy that fly out of the picture.

const Canyon = preload("res://game/ui/canyon.gd")
const Carve = preload("res://game/ui/carve.gd")
const Letters = preload("res://game/ui/letters.gd")
const Look = preload("res://game/view/look.gd")

const MANY := 4
const SPEED := 36.0
const REACH := 26.0
# The size of a letter unit: a bar is a hyphen.
const UNIT := 0.03

# A shot is gone once it's this far to the left: behind the panel, where there is one.
var left := -REACH
var _next := 0


func build(canyon: Canyon) -> void:
	var hyphen := Letters.glyph("-")
	var middle := Vector3(-hyphen.width * 0.5, -50, 0) * UNIT
	var bar := Carve.new(5)
	bar.bleached = false
	bar.sun = Vector3(0, 0.1, 1).normalized()
	bar.shade = [Look.GLOW, Look.HALO]
	bar.dye = func(_p: Vector3) -> Color: return Look.HOT
	bar.letter(hyphen, middle, UNIT * 100.0, 0.5, 4.0, 0.0)
	var core := bar.mesh()
	var glow := Canyon.halo(hyphen.pieces[0], UNIT, 38, Look.GLOW)
	var shine := ShaderMaterial.new()
	shine.shader = canyon.shine
	shine.set_shader_parameter(&"power", 0.9)
	for i: int in MANY:
		var bolt := Node3D.new()
		bolt.visible = false
		add_child(bolt)
		canyon.add(glow, middle - Vector3(0, 0, 0.3), shine, bolt)
		canyon.add(core, Vector3.ZERO, canyon.rock, bolt)


# Sends the next one off. "side" is 1 to the right and -1 to the left.
func fire(at: Vector3, side: float, size := 1.0) -> void:
	var bolt: Node3D = get_child(_next)
	_next = (_next + 1) % MANY
	bolt.position = at + Vector3(side * 0.9 * size, 0, 0)
	# Bars lean the way they fly.
	bolt.scale = Vector3(side, 1, 1) * size
	bolt.visible = true


func tick(dt: float) -> void:
	for bolt: Node3D in get_children():
		bolt.position.x += signf(bolt.scale.x) * SPEED * dt
		if bolt.position.x > REACH or bolt.position.x < left:
			bolt.visible = false


func clear() -> void:
	for bolt: Node3D in get_children():
		bolt.visible = false
