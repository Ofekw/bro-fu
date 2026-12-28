extends "drive.gd"
# How far beside its place every sword is drawn after it has cut somebody in the air.
var blades: Node2D
var known := {}


func _note_crowd(bout: Series) -> void:
	super(bout)
	if not blades:
		blades = preload("res://game/view/blades.gd").new()
		game.add_child(blades)
		blades.show_match(bout)
	blades._process(STEP)
	for sword: Object in blades._thrusts:
		if sword not in known:
			known[sword] = true
			var off: Vector3 = blades._thrusts[sword]
			print(JSON.stringify({"tick":frame, "off":snappedf(Vector2(off.x, off.y).length(), 0.1), "how":bout.how}))
	for sword: Object in known.keys():
		if sword not in blades._thrusts:
			known.erase(sword)
