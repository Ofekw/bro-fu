extends "res://game/view/crew/physique.gd"


func build_mesh() -> ArrayMesh:
	var kit := Facet.new(2)
	kit.on(HIPS)
	kit.box(Vector3(0.2, 0.2, 0.2))
	return kit.build()


func idle() -> void:
	hips(0, 0.56, 0)
	near_foot(0, 0, 0.05)
	far_foot(0, 0, -0.05)
	level(0.4)
	swing_off(0, 0.4)
