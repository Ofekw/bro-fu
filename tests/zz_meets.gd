extends SceneTree

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Sword = preload("res://game/sword.gd")
const Actors = preload("res://game/view/actors.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Physique = preload("res://game/view/crew/physique.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Bro = preload("res://game/view/crew/bro.gd")
const Perk = Perks.Perk
const STEP := 1.0 / 60.0


func _initialize() -> void:
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	for kit: Array in [[], [Perk.GIANT], [Perk.TWIN]]:
		for late: int in [3, 6]:
			print("\nKIT %s, contact at tick %d: angle beside the aim (+ is the side the blade comes from), then per distance: how far round the light is (rad from the aim, before it would be %s), moment of the slash, px it's off the belly after the lunge at most, px of lunge" % [kit, late, "at .15" if late == 3 else "at -.96"])
			for weighs: Array in [[0.0, 0.0, 0.0], [0.2, 3.0, 1.5], [0.1, 3.0, 3.0]]:
				Bro.WEIGHS = weighs
				print("  weights %s" % [weighs])
				for beside: float in [0.0, 0.5, 0.9, 1.3, -0.5, -0.9, PI]:
					var line := "   %5.2f " % beside
					for far: float in [6.0, 12.0, 18.0, 24.0, 36.0, 50.0]:
						if beside == PI and far > 16.0:
							continue
						var light := 0.0
						var moment := 0.0
						var worst := 0.0
						var lunge := 0.0
						var count := 0
						for which: int in [0, 4, 8]:
							var model: Node3D = Model.build(1, 0, which)
							var rival: Node3D = Model.build(2, 0, 0)
							model.scale = Vector3.ONE * Actors.SIZE
							rival.scale = model.scale
							var body := Fighter.new(1, 0, arena.spawns[1], arena)
							body.entry = 0.0
							body.kit = kit
							perks._fit(body.sword, kit)
							if Perk.TWIN in kit:
								body.other = Sword.new(1, arena)
								perks._fit(body.other, kit)
							model.equip(kit, body.other != null)
							for degrees: int in [0, 180, 45, 90, -90]:
								var way := Vector2.from_angle(deg_to_rad(-degrees))
								body.facing = signf(way.x) if absf(way.x) > 0.1 else 1.0
								body.ground = arena.platforms[0]
								body.sword.state = Sword.State.HAND
								body.aim = way
								body.swing = way
								for tick: int in 12:
									model.pose(body, STEP)
								body.sword.slash()
								body.sword.age = 0.0
								model.pose(body, STEP)
								# Which side it comes from, as an angle with y down.
								var side: float = -model._way
								var other := Fighter.new(2, 0, body.pos + way.rotated(beside * side) * far, arena)
								other.entry = 0.0
								other.ground = body.ground
								for tick: int in 6:
									rival.pose(other, STEP)
								for tick: int in range(1, late):
									body.sword.age = tick * STEP
									model.pose(body, STEP)
								body.sword.age = late * STEP
								body.sword.mark(2)
								rival.pose(other, STEP)
								model.pose(body, STEP)
								light += model._ends[0]
								moment += model.swipe + model._slip
								var mid := model.transform.basis * (Vector3(0, 0, 0))
								var from: Vector3 = model.transform.basis * (model._inner.transform * model._lights[0].transform.origin)
								var to: Vector3 = model.transform.basis * (model._inner.transform * (model._lights[0].transform * model._beam_end()))
								var there := (body.center() - other.center()) * -1.0 / Model.UNIT
								var spot: Vector3 = rival.belly(false) + Vector3(there.x, -there.y, 0)
								var flat := Vector2(spot.x, spot.y)
								var off := Geometry2D.get_closest_point_to_segment(flat, Vector2(from.x, from.y), Vector2(to.x, to.y)).distance_to(flat) * Model.UNIT
								worst = maxf(worst, off)
								lunge += model.figure.nearer.length() * Model.UNIT * Actors.SIZE
								count += 1
								body.sword.go(Sword.State.HAND)
								for tick: int in 30:
									model.pose(body, STEP)
							model.free()
							rival.free()
						line += " | %2d px: %5.2f t %.2f off %2.0f lunge %2.0f" % [far, light / count, moment / count, worst, lunge / count]
					print(line)
	quit()