extends SceneTree

# All four fighters share one hitbox, so all four bodies have to sit on it equally well. Whatever a
# body is doing, a shot at its hips or chest has to hit. Everything is measured at the size the
# stage draws it.

const Cast = preload("res://game/cast.gd")
const Actors = preload("res://game/view/actors.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Physique = preload("res://game/view/crew/physique.gd")
const Act = Model.Act

const STEP := 1.0 / 60.0
const MIDDLE := Vector2(0, 0.5)
# A plain shot has a radius of 9 px and lands when it touches the target circle.
const REACH := (Cast.Pulse.TARGET_RADIUS + 9.0) / Model.UNIT
# How far the four may differ in how high or how far off centre they carry their body, on average.
const SPREAD := 0.10
# Speeds and lengths an act really has in a match, y down. Nobody can be shot in WIN or KO.
const ACTS := {
	Act.IDLE: [Vector2.ZERO, 60], Act.RUN: [Vector2(10.1, 0), 60], Act.LEAP: [Vector2(8, -16), 24],
	Act.FALL: [Vector2(6, 14), 40], Act.FLIP: [Vector2(8, -14), 22], Act.CLING: [Vector2(0, 1.7), 60],
	Act.KICK: [Vector2(13, -20), 15], Act.DASH: [Vector2(28, 0), 11], Act.SLIDE: [Vector2(16, 0), 11],
	Act.DROP: [Vector2(0, 14), 15], Act.LAUNCH: [Vector2(5, -34), 24], Act.LAND: [Vector2.ZERO, 14],
	Act.HURT: [Vector2(-6, -4), 12], Act.HANG: [Vector2.ZERO, 60],
}
const NAMES := ["P1", "P2", "P3", "P4"]


func _initialize() -> void:
	var problems := PackedStringArray()
	var sits := []
	for who: int in NAMES.size():
		sits.append(_sit(who, problems))
	var low: Vector2 = sits[0]
	var high: Vector2 = sits[0]
	for sit: Vector2 in sits:
		low = low.min(sit)
		high = high.max(sit)
	if high.x - low.x > SPREAD or high.y - low.y > SPREAD:
		problems.append("One body is easier to hit than another: they sit at %s from the middle" % [sits])
	for problem: String in problems:
		push_error(problem)
	quit(1 if problems else 0)


# Plays every act at every angle, both ways, and returns where the body sits on average: how far
# off the middle of the hitbox to the side, and how far above it.
func _sit(who: int, problems: PackedStringArray) -> Vector2:
	var model: Node3D = Model.build(who, 0)
	var total := Vector2.ZERO
	var moments := 0
	var line := ""
	for act: Act in ACTS:
		var worst := 0.0
		var where := ""
		for angle: int in range(0, 360, 30):
			for way: float in [1.0, -1.0]:
				model.aim = Vector2.from_angle(deg_to_rad(angle))
				model.pace = ACTS[act][0] * Vector2(way, 1)
				model.wall = way
				model.figure.thud = 1.0
				for tick: int in 12:
					model.perform(Act.IDLE, STEP)
				for tick: int in ACTS[act][1]:
					model.perform(act, STEP, model.pace * STEP)
					var hips := _flat(model.spot(Physique.HIPS)) - MIDDLE
					var chest := _flat(model.spot(Physique.CHEST, Vector3(0, 0.09, 0))) - MIDDLE
					if not (hips.is_finite() and chest.is_finite()):
						problems.append("%s breaks up in %s" % [NAMES[who], Act.keys()[act]])
						model.free()
						return Vector2.ZERO
					var far := maxf(hips.length(), chest.length())
					if far > worst:
						worst = far
						where = "hips %.2v, chest %.2v, aiming %d degrees, moving %s, tick %d" % [
							hips, chest, angle, "right" if way > 0 else "left", tick]
					total += Vector2(absf(hips.x + chest.x), hips.y + chest.y) * 0.5
					moments += 1
		line += "%s %.2f  " % [Act.keys()[act].to_lower(), worst]
		if worst > REACH:
			problems.append("%s leaves the hitbox in %s: %s" % [NAMES[who], Act.keys()[act], where])
	model.free()
	var sits := total / moments
	print("%s sits %.2f to the side and %.2f above the middle. Farthest, of %.2f allowed: %s" % [NAMES[who], sits.x, sits.y, REACH, line])
	return sits


func _flat(spot: Vector3) -> Vector2:
	return Vector2(spot.x, spot.y) * Actors.SIZE
