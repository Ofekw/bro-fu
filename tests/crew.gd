extends SceneTree

# All four fighters share one hitbox, so all four bodies have to sit on it equally well. Whatever a
# body is doing, a shot at its hips or chest has to hit. Everything is measured at the size the
# stage draws it. And however a body goes, every piece of it has to come to rest on something, and
# whatever spills out has to get out of the way again.

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
const Actors = preload("res://game/view/actors.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Physique = preload("res://game/view/crew/physique.gd")
const Scraps = preload("res://game/view/crew/scraps.gd")
const Surfaces = preload("res://game/view/crew/surfaces.gd")
const Wreck = preload("res://game/view/crew/wreck.gd")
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
		for style: Wreck.Style in Wreck.Style.values():
			_rest(who, style, 108 + style, problems)
		_litter(who, problems)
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


# Knocks somebody out on a real map and looks at the pieces eight seconds later.
func _rest(who: int, style: Wreck.Style, map: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(map, 4)
	var body := Fighter.new(who, 0, arena.spawns[who], arena)
	body.entry = 0.0
	var model: Node3D = Model.build(who, 0)
	model.position = Vector3(body.pos.x, -body.pos.y, 0) / Model.UNIT
	model.pose(body, STEP)
	body.hp = 0
	body.impact = Vector2.RIGHT
	model.pose(body, STEP)
	var surfaces := Surfaces.new(arena)
	var dice := RandomNumberGenerator.new()
	dice.seed = map * 10 + who
	var wreck := Wreck.new(Model.fallen.pop_back(), Actors.SIZE, surfaces, dice, style)
	for tick: int in 480:
		surfaces.update()
		wreck.tick(STEP)
	for piece: Wreck.Piece in wreck.pieces:
		var trouble := ""
		if not piece.at.is_finite():
			trouble = "is nowhere"
		elif piece.gone:
			continue
		elif not piece.flat:
			trouble = "never comes to rest"
		elif arena.ground and arena.ground.hits(Rect2(piece.at - Vector2.ONE * 0.4, Vector2.ONE * 0.8)):
			trouble = "ends up inside the rock"
		elif piece.trail:
			for i: int in piece.trail.spots.size() - 1:
				var link := piece.trail.spots[i].distance_to(piece.trail.spots[i + 1])
				if not link < piece.trail.link * 3.0:
					trouble = "comes unravelled"
		if trouble:
			problems.append("%s, %s on map %d: the piece from part %d %s at %v" % [NAMES[who], Wreck.Style.keys()[style], map, piece.part, trouble, piece.at])
	wreck.free()
	model.free()


# Spills what somebody is full of on a real map and watches it until it has gone.
func _litter(who: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(108 + who, 4)
	var surfaces := Surfaces.new(arena)
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.use_colors = true
	swarm.use_custom_data = true
	swarm.mesh = Scraps.mesh()
	swarm.instance_count = Scraps.MOST
	var dice := RandomNumberGenerator.new()
	dice.seed = 108 + who
	var scraps := Scraps.new(swarm, dice)
	var from := arena.spawns[who] - Vector2(0, 24)
	scraps.burst(who, from, Vector2.RIGHT, 1.0, 1.0)
	scraps.stare(from, 1.0)
	var lost := ""
	var landed := 0
	for tick: int in 480:
		surfaces.update()
		scraps.tick(STEP, surfaces)
		for one: Scraps.Scrap in scraps.all:
			if not (one.at.is_finite() and one.turn.is_finite()):
				lost = "are nowhere"
			elif arena.ground and arena.ground.hits(Rect2(one.at - Vector2.ONE, Vector2.ONE * 2.0)):
				lost = "end up inside the rock"
			if one.lying and tick == 240:
				landed += 1
	if scraps.all:
		lost = "never go away"
	elif not landed:
		lost = "never land"
	if lost:
		problems.append("%s: the scraps %s" % [NAMES[who], lost])


func _flat(spot: Vector3) -> Vector2:
	return Vector2(spot.x, spot.y) * Actors.SIZE
