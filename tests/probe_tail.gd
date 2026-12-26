extends SceneTree

const Model := preload("res://game/view/crew/fighter_model.gd")


func _process(_delta: float) -> bool:
	var model: Model = Model.build(1, 0)
	root.add_child(model)
	for tick: int in 130:
		model.perform(Model.Act.SULK, 1.0 / 60.0)
		if tick in [40, 56, 60, 64, 68, 72, 76, 80, 90, 110, 129]:
			var f := model.figure
			print(tick, " hips ", f.bones[0].origin, " up ", f.bones[0].basis.y, " breeze ", f.breeze, " downed ", f.downed)
			for t: Variant in f.trails:
				print("   from ", f.bones[t.root] * t.at, " out ", (f.bones[t.root].basis * t.rest).normalized(), " spots ", t.spots)
	return true
