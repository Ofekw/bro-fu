extends SceneTree

# All four fighters share one hitbox, so all four bodies have to sit on it equally well. Whatever a
# body is doing, a shot at its hips or chest has to hit. Everything is measured at the size the
# stage draws it. And however a body goes, every piece of it has to come to rest on something, its
# blood has to stay on the rock, and whatever spills out has to get out of the way again, even if the
# map turns over meanwhile. A head that plays on has to look as big as the ball that can be hit, and a
# punch has to look as long as it is. A dash goes hand first, whichever way it goes, and a caught shot is in
# both hands. A hero's gun has to point where it shoots, and an arm that's up for a Bro-Fu has to go up as
# far on everybody. Somebody undead is as easy to hit as before, and the hand out of a grave points where they'll leap.
# Whoever a blast throws turns over in the air, still with the gun on the target, and is upright again once they're down.
# And a sword leaves two halves of a hero, with a gap between them that's there before the picture moves again. His blood isn't.
# Neither half has noticed yet, so each goes on for a while, where it's on something or up in the air, and then it lies there too.

const Arena = preload("res://game/arena.gd")
const Bro = preload("res://game/view/crew/bro.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Head = preload("res://game/head.gd")
const Perks = preload("res://game/perks.gd")
const Powers = preload("res://game/powers.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Sword = preload("res://game/sword.gd")
const Actors = preload("res://game/view/actors.gd")
const Overlay = preload("res://game/view/overlay.gd")
const Gore = preload("res://game/view/crew/gore.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Physique = preload("res://game/view/crew/physique.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Scraps = preload("res://game/view/crew/scraps.gd")
const Suits = preload("res://game/view/crew/suits.gd")
const Surfaces = preload("res://game/view/crew/surfaces.gd")
const Wreck = preload("res://game/view/crew/wreck.gd")
const Stage = preload("res://tests/stage.gd")
const Act = Model.Act
const Perk = Perks.Perk

const STEP := 1.0 / 60.0
const MIDDLE := Vector2(0, 0.5)
# A plain shot has a radius of 9 px and lands when it touches the target circle.
const REACH := 22.0 / Model.UNIT
# How far the four may differ in how high or how far off centre they carry their body, on average.
const SPREAD := 0.10
# Speeds and lengths an act really has in a match, y down. Nobody can be shot in WIN or KO, or on the podium.
const ACTS := {
	Act.IDLE: [Vector2.ZERO, 60], Act.RUN: [Vector2(10.1, 0), 60], Act.LEAP: [Vector2(8, -16), 24],
	Act.FALL: [Vector2(6, 14), 40], Act.FLIP: [Vector2(8, -14), 22], Act.CLING: [Vector2(0, 1.7), 60],
	Act.KICK: [Vector2(13, -20), 15], Act.DASH: [Vector2(28, 0), 11], Act.SLIDE: [Vector2(16, 0), 11],
	Act.DROP: [Vector2(0, 14), 15], Act.LAUNCH: [Vector2(5, -34), 24], Act.LAND: [Vector2.ZERO, 14],
	Act.HURT: [Vector2(-6, -4), 12], Act.HANG: [Vector2.ZERO, 60], Act.LUNGE: [Vector2(19.4, 0), 7],
	Act.TUCK: [Vector2.ZERO, 12], Act.BOOTS: [Vector2(0, 32.8), 24], Act.PERCH: [Vector2.ZERO, 5],
	Act.KNEEL: [Vector2.ZERO, 15], Act.CATCH: [Vector2.ZERO, 12], Act.FLUNG: [Vector2(18, -18), 45],
}
# How far from the middle of the hitbox a dash holds its open hand, in pixels.
const GRASP := 26.0
# How far in px the light in a bro's hand may be off the middle of the belly it has hit.
const MISS := 9.0
# What anybody can do with a fist drawn back.
const WOUND := [Act.IDLE, Act.RUN, Act.LEAP, Act.FALL, Act.CLING, Act.DASH]
const NAMES := ["P1", "P2", "P3", "P4"]


func _initialize() -> void:
	Model.cast.assign([-1, -1, -1, -1]) # The fighters with guns, for as long as their bodies are around.
	var problems := PackedStringArray()
	var sits := []
	var arms := PackedFloat32Array()
	for who: int in NAMES.size():
		sits.append(_sit(who, problems))
		_punch(who, problems)
		_dash(who, problems)
		_catch(who, problems)
		_haunt(who, problems)
		_dive(who, problems)
		_reel(who, problems)
		arms.append(_hail(who, problems))
		_carry(who, problems)
		_cock(who, problems)
		_climb(who, problems)
		_end(who, problems)
		for style: Wreck.Style in Wreck.Style.values():
			_rest(who, style, 108 + style, false, problems)
			_rest(who, style, 108 + style, true, problems)
		_rise(who, problems)
		_turn(who, problems)
		_tip(who, problems)
		_flood(who, problems)
		_litter(who, -1, problems)
		_loose(who, problems)
	var low: Vector2 = sits[0]
	var high: Vector2 = sits[0]
	for sit: Vector2 in sits:
		low = low.min(sit)
		high = high.max(sit)
	if high.x - low.x > SPREAD or high.y - low.y > SPREAD:
		problems.append("One body is easier to hit than another: they sit at %s from the middle" % [sits])
	var sorted := Array(arms)
	sorted.sort()
	print("With an arm up they reach %.2v above the floor" % [Vector2(sorted[0], sorted[-1])])
	if sorted[-1] - sorted[0] > SPREAD:
		problems.append("One arm goes up farther than another: they reach %s above the floor" % [arms])
	_throw(problems)
	for which: int in Roster.LIST.size():
		_fence(which, problems)
		_strike(which, problems)
		_cross(which, problems)
		_meet(which, problems)
		_show_at_once(which, problems)
		_go_out(which, problems)
		_burst(which, problems)
		_empower(which, problems)
		_rob(which, problems)
		_call_back(which, problems)
		_let_fly(which, problems)
		_flattened(which, problems)
		_lie(which, problems)
		_point_it_out(which, problems)
		_hold_to_rock(which, problems)
		_hold_together(which, problems)
		_sever(which, problems)
		_go_on(which, problems)
		_trodden(which, problems)
		_hold_back(which, problems)
		_unhead(which, problems)
		_litter(which, which, problems)
	for which: int in range(-1, Roster.LIST.size()):
		_spill(which, problems)
	for problem: String in problems:
		push_error(problem)
	quit(1 if problems else 0)


# What they do on the podium goes round and round. No limb may sink into the rock, and nothing may jump where it
# starts over.
func _end(who: int, problems: PackedStringArray) -> void:
	var limbs := {
		"head": Physique.HEAD, "hips": Physique.HIPS, "gun hand": Physique.HAND, "free hand": Physique.OFF_HAND,
		"near knee": Physique.THIGH + 1, "far knee": Physique.THIGH + 5, "near foot": Physique.THIGH + 3, "far foot": Physique.THIGH + 7,
	}
	for act: Act in [Act.BOAST, Act.SULK]:
		var model: Node3D = Model.build(who, 0)
		var title := "%s in %s" % [NAMES[who], Act.keys()[act]]
		var low := [INF, ""]
		var far := [0.0, ""]
		var was := {}
		for tick: int in 12:
			model.perform(Act.IDLE, STEP)
		for tick: int in 400:
			model.perform(act, STEP)
			for limb: String in limbs:
				var at: Vector3 = model.spot(limbs[limb])
				if at.y < low[0]:
					low = [at.y, "%s, tick %d" % [limb, tick]]
				if tick > 0 and at.distance_to(was[limb]) > far[0]:
					far = [at.distance_to(was[limb]), "%s, tick %d" % [limb, tick]]
				was[limb] = at
		print("%s: lowest %.3f (%s), fastest %.3f a tick (%s)" % ([title] + low + far))
		if not is_finite(low[0]) or low[0] < -0.02:
			problems.append("%s sinks into the rock: %.3f (%s)" % ([title] + low))
		if far[0] > 0.35:
			problems.append("%s jumps: %.3f (%s)" % ([title] + far))
		model.free()


# Plays every act at every angle, both ways, and returns where the body sits on average: how far
# off the middle of the hitbox to the side, and how far above it.
func _sit(who: int, problems: PackedStringArray) -> Vector2:
	var model: Node3D = Model.build(who, 0)
	var total := Vector2.ZERO
	var moments := 0
	var line := ""
	for step: int in ACTS.size() + WOUND.size() * 2:
		var wound := step >= ACTS.size()
		var act: Act = WOUND[(step - ACTS.size()) % WOUND.size()] if wound else ACTS.keys()[step]
		var hailing := step >= ACTS.size() + WOUND.size()
		# A dash takes the arm down.
		if hailing and act == Act.DASH:
			continue
		var title: String = Act.keys()[act] + (" with an arm up" if hailing else " with a fist drawn back" if wound else "")
		var worst := 0.0
		var where := ""
		model.windup = float(wound and not hailing)
		model.arm = float(hailing)
		for angle: int in range(0, 360, 30):
			for way: float in [1.0, -1.0]:
				model.aim = Vector2.from_angle(deg_to_rad(angle))
				model.pace = _pace(act, model.aim, way)
				model.wall = way
				model.tossed = way
				model.figure.thud = 1.0
				for tick: int in 12:
					model.perform(Act.IDLE, STEP)
				for tick: int in ACTS[act][1]:
					model.perform(act, STEP, model.pace * STEP)
					var hips := _flat(model.spot(Physique.HIPS)) - MIDDLE
					var chest := _flat(model.spot(Physique.CHEST, Vector3(0, 0.09, 0))) - MIDDLE
					if not (hips.is_finite() and chest.is_finite()):
						problems.append("%s breaks up in %s" % [NAMES[who], title])
						model.free()
						return Vector2.ZERO
					var far := maxf(hips.length(), chest.length())
					if far > worst:
						worst = far
						where = "hips %.2v, chest %.2v, aiming %d degrees, moving %s, tick %d" % [
							hips, chest, angle, "right" if way > 0 else "left", tick]
					total += Vector2(absf(hips.x + chest.x), hips.y + chest.y) * 0.5
					moments += 1
		line += "%s %.2f  " % [title.to_lower(), worst]
		if worst > REACH:
			problems.append("%s leaves the hitbox in %s: %s" % [NAMES[who], title, where])
	model.free()
	var sits := total / moments
	print("%s sits %.2f to the side and %.2f above the middle. Farthest, of %.2f allowed: %s" % [NAMES[who], sits.x, sits.y, REACH, line])
	return sits


# How fast an act goes: a dash the way it aims, everything else to one side.
func _pace(act: Act, aim: Vector2, way: float) -> Vector2:
	return aim * ACTS[act][0].x if act == Act.DASH else ACTS[act][0] * Vector2(way, 1)


# Punches in every direction, on the floor and on the ceiling. The fist has to end up right where the
# rules say it hits, whoever throws it.
func _punch(who: int, problems: PackedStringArray) -> void:
	var model: Node3D = Model.build(who, 0)
	for down: float in [1.0, -1.0]:
		model._down = down
		for angle: int in range(0, 360, 30):
			var way := Vector2.from_angle(deg_to_rad(angle))
			model.aim = way
			for tick: int in 15:
				model.perform(Act.IDLE, STEP)
			for tick: int in 7:
				model.perform(Act.LUNGE, STEP)
			var fist := _flat(model.spot(Physique.MITT, Vector3(0, Physique.KNUCKLES, 0))) - MIDDLE * down
			var goal := Vector2(way.x, -way.y) * Fighter.FIST_REACH / Model.UNIT
			if not fist.distance_to(goal) < 0.05:
				problems.append("%s punches at %d degrees%s and the fist is at %.2v, not %.2v" % [
					NAMES[who], angle, " upside down" if down < 0 else "", fist, goal])
	model.free()


# Dashes in all eight directions out of a run, a jump and a fall, on the floor and on the ceiling. The open hand
# goes first, as far ahead on everybody, then the head, the hips and both feet. A shot held back for the dash
# leaves a gun that's back on target.
func _dash(who: int, problems: PackedStringArray) -> void:
	var model: Node3D = Model.build(who, 0)
	for down: float in [1.0, -1.0]:
		model._down = down
		for before: Act in [Act.RUN, Act.LEAP, Act.FALL]:
			for angle: int in range(0, 360, 45):
				var title := "%s, dashing at %d degrees out of %s%s," % [
					NAMES[who], angle, Act.keys()[before], " upside down" if down < 0 else ""]
				model.aim = Vector2.RIGHT
				model.pace = ACTS[before][0]
				for tick: int in 15:
					model.perform(before, STEP, model.pace * STEP)
				model.aim = Vector2.from_angle(deg_to_rad(angle))
				model.pace = _pace(Act.DASH, model.aim, 1.0)
				for tick: int in 4:
					model.perform(Act.DASH, STEP, model.pace * STEP)
				var way := Vector2(model.aim.x, -model.aim.y)
				var palm := _flat(model.spot(Physique.PALM, Vector3(0, Physique.PALM_AT, 0))) - MIDDLE * down
				if palm.distance_to(way * GRASP / Model.UNIT) > 0.06:
					problems.append("%s has its open hand at %.2v" % [title, palm])
				var line := [palm.dot(way)]
				for bone: int in [Physique.HEAD, Physique.HIPS, Physique.FOOT, Physique.FAR_FOOT]:
					line.append((_flat(model.spot(bone)) - MIDDLE * down).dot(way))
				if line[0] < line[1] or line[1] < line[2] or line[2] < maxf(line[3], line[4]):
					problems.append("%s doesn't go hand, head, hips, feet: %s" % [title, line])
				model.fire()
				model.perform(Act.FALL, STEP, model.pace * STEP)
				var muzzle := _flat(model.muzzle()) - MIDDLE * down
				if muzzle.dot(way) < 0.2:
					problems.append("%s shoots from %.2v right after it" % [title, muzzle])
	model.free()


# Catches a shot from all eight directions, on its feet and in the air, on the floor and on the ceiling. Both hands
# have to be on it, and the body has to stay where it can be hit.
func _catch(who: int, problems: PackedStringArray) -> void:
	var model: Node3D = Model.build(who, 0)
	for down: float in [1.0, -1.0]:
		model._down = down
		for tick: int in 15:
			model.perform(Act.IDLE, STEP)
		for footed: bool in [true, false]:
			model.figure.footed = footed
			for angle: int in range(0, 360, 45):
				var way := Vector2.from_angle(deg_to_rad(angle))
				if footed and way.y * down > 0.1:
					continue
				model.aim = way
				model.pace = _pace(Act.DASH, way, 1.0)
				for tick: int in 6:
					model.perform(Act.DASH, STEP, model.pace * STEP)
				model.pace = Vector2.ZERO
				# While it drives them back, and just before it's off again.
				for left: float in [1.0, 0.001]:
					model.figure.let_go = left
					for tick: int in 8:
						model.perform(Act.CATCH, STEP)
					var title := "%s, %s a shot at %d degrees%s%s," % [
						NAMES[who], "catching" if left == 1.0 else "sending back", angle, " on its feet" if footed else "",
						" upside down" if down < 0 else ""]
					var ball := Vector2(way.x, -way.y) * 22.0 / Model.UNIT
					var other: Vector3 = model.spot(Physique.OTHER_PALM, Vector3(0, Physique.PALM_AT, 0))
					if model.figure.holder != Physique.HAND:
						other = model.muzzle()
					for hand: Vector3 in [model.spot(Physique.PALM, Vector3(0, Physique.PALM_AT, 0)), other]:
						var off := _flat(hand) - MIDDLE * down - ball
						if off.length() > 15.0 / Model.UNIT:
							problems.append("%s has a hand %.2v from it" % [title, off])
					for bone: int in [Physique.HIPS, Physique.CHEST]:
						var at := _flat(model.spot(bone)) - MIDDLE * down
						if at.length() > REACH:
							problems.append("%s has its body at %.2v" % [title, at])
	model.free()


# Somebody undead has to be as easy to hit as anybody else, and it pounces with its mouth open between two claws. The
# hand out of a grave points where they'll leap and stays out of the floor, and after a bite the gun is back.
func _haunt(who: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(108, 4)
	var body := Fighter.new(who, 0, arena.spawns[who], arena)
	body.entry = 0.0
	body.undead = true
	var model: Node3D = Model.build(who, 0)
	model.pose(body, STEP)
	if model._parts[2].visible or not model._parts[3].visible or not model._parts[4].visible:
		problems.append("%s doesn't look undead" % NAMES[who])
	for down: float in [1.0, -1.0]:
		model._down = down
		for act: Act in [Act.IDLE, Act.RUN, Act.LEAP, Act.FALL, Act.DASH]:
			var far := 0.0
			for angle: int in range(0, 360, 45):
				model.aim = Vector2.from_angle(deg_to_rad(angle))
				model.pace = Vector2.ZERO
				model.rear = 0.0
				for tick: int in 15:
					model.perform(Act.IDLE, STEP)
				model.pace = _pace(act, model.aim, 1.0)
				for rear: float in [0.0, 1.0]:
					model.rear = rear
					for tick: int in 20:
						model.perform(act, STEP, model.pace * STEP)
						far = maxf(far, (_flat(model.spot(Physique.HIPS)) - MIDDLE * down).length())
						far = maxf(far, (_flat(model.spot(Physique.CHEST, Vector3(0, 0.09, 0))) - MIDDLE * down).length())
				if act == Act.DASH:
					var way := Vector2(model.aim.x, -model.aim.y)
					var mouth := _flat(model.spot(Physique.HEAD))
					var sides := []
					for i: int in 2:
						sides.append(way.cross(_flat(model.spot(Physique.CLAW + i, Vector3(0, 0.2, 0))) - mouth))
					if sides[0] * sides[1] > -0.01:
						problems.append("%s pounces at %d degrees with both claws on one side of its head" % [NAMES[who], angle])
					if model.spot(Physique.JAW).distance_to(model.spot(Physique.HEAD)) < 0.03:
						problems.append("%s pounces at %d degrees with its mouth shut" % [NAMES[who], angle])
			if far > REACH:
				problems.append("%s leaves the hitbox undead in %s: %.2f" % [NAMES[who], Act.keys()[act], far])
		for i: int in 2:
			if model.limb(Physique.CLAW + i).basis.y.length() < 0.5:
				problems.append("%s has no claw %d undead" % [NAMES[who], i])
		var hand: AABB = model._parts[3].mesh.get_meta(&"boxes")[Physique.GUN]
		for angle: int in range(15, 180, 30):
			var way := Vector2.from_angle(deg_to_rad(-angle * down))
			for tick: int in 30:
				model.point(way, 0.5, down, STEP)
			var line := _flat(model.spot(Physique.GUN, Vector3(0, 0.5, 0)) - model.spot(Physique.GUN))
			if absf(line.angle_to(Vector2(way.x, -way.y))) > 0.15:
				problems.append("%s points along %.2v from its grave, not at %d degrees" % [NAMES[who], line, angle])
			for corner: int in 8:
				if _flat(model.spot(Physique.GUN, hand.get_endpoint(corner))).y * down < 0.0:
					problems.append("%s has its hand in the floor at %d degrees" % [NAMES[who], angle])
	body.undead = false
	for tick: int in 30:
		model.pose(body, STEP)
	if model._parts[3].visible or model._parts[4].visible:
		problems.append("%s keeps its claws once it's back among the living" % NAMES[who])
	model.free()


# Dives on the floor and on the ceiling, facing either way. The boots have to cover what the rules say
# a dive hits, as wide and as low on everybody.
func _dive(who: int, problems: PackedStringArray) -> void:
	var model: Node3D = Model.build(who, 0)
	var boxes: Array = model._parts[1].mesh.get_meta(&"boxes")
	for down: float in [1.0, -1.0]:
		model._down = down
		for way: float in [1.0, -1.0]:
			model.aim = Vector2(way, 0)
			for tick: int in 15:
				model.perform(Act.IDLE, STEP)
			for tick: int in 17:
				model.perform(Act.TUCK, STEP)
			for tick: int in 4:
				model.perform(Act.BOOTS, STEP)
			var room := Rect2(_flat(model.spot(Physique.BOOT)), Vector2.ZERO)
			for side: int in 2:
				for corner: int in 8:
					room = room.expand(_flat(model.spot(Physique.BOOT + side, boxes[Physique.BOOT + side].get_endpoint(corner))))
			var ends := Vector2(-room.position.x, room.end.x) * Model.UNIT
			var sole := (-room.position.y if down > 0 else room.end.y) * Model.UNIT
			if absf(ends.x - Fighter.BOOTS.x) > 2.0 or absf(ends.y - Fighter.BOOTS.x) > 2.0 or absf(sole - 4.0) > 1.0:
				problems.append("%s dives facing %s%s and the boots go %.1v px to the sides and %.1f px below the feet" % [
					NAMES[who], "right" if way > 0 else "left", " upside down" if down < 0 else "", ends, sole])
	model.free()


# Puts an arm up for a Bro-Fu, on the floor and on the ceiling: away from the floor while it waits,
# and at the other one when it hums. Returns how far off the floor the knuckles get.
func _hail(who: int, problems: PackedStringArray) -> float:
	var model: Node3D = Model.build(who, 0)
	var tall := 0.0
	model.arm = 1.0
	for down: float in [1.0, -1.0]:
		model._down = down
		for act: Act in [Act.IDLE, Act.RUN, Act.LEAP, Act.CLING, Act.FLIP]:
			model.pace = ACTS[act][0]
			for angle: int in range(0, 360, 45):
				model.aim = Vector2.from_angle(deg_to_rad(angle))
				for hum: float in [0.0, 1.0]:
					model.hum = hum
					for tick: int in 20:
						model.perform(act, STEP)
					var limb: int = Physique.ARM if model.figure.puncher == Physique.HAND else Physique.OFF_ARM
					var fist := _flat(model.spot(Physique.MITT, Vector3(0, Physique.KNUCKLES, 0)))
					var line := (fist - _flat(model.spot(limb))).normalized()
					var goal := Vector2(model.aim.x, -model.aim.y) if hum else Vector2(0, down)
					if line.dot(goal) < 0.93:
						problems.append("%s holds an arm out along %.2v, not %.2v, in %s at %d degrees" % [
							NAMES[who], line, goal, Act.keys()[act], angle])
					if act == Act.IDLE and down > 0 and not hum:
						tall = maxf(tall, fist.y)
	model.free()
	return tall


# Whatever a body does, the device on its back stays upright with its face to the camera, off the head and
# between the floor and the badge, unless it's folding up for a punch.
func _carry(who: int, problems: PackedStringArray) -> void:
	var model: Node3D = Model.build(who, 1)
	var head: AABB = model.figure.skull(Model._meshes[who].get_meta(&"boxes"))
	var ball := 0.25 * (head.size.x + head.size.y) * Actors.SIZE
	var nearest := INF
	var lowest := INF
	var highest := 0.0
	for act: Act in ACTS:
		for angle: int in range(0, 360, 60):
			for way: float in [1.0, -1.0]:
				model.aim = Vector2.from_angle(deg_to_rad(angle))
				model.pace = _pace(act, model.aim, way)
				model.wall = way
				for tick: int in 12:
					model.perform(Act.IDLE, STEP)
				for tick: int in ACTS[act][1]:
					model.perform(act, STEP, model.pace * STEP)
					var pack: Transform3D = model.limb(Physique.PACK)
					if pack.basis.x.length() < 0.9 * Suits.HEFT:
						continue
					var at := _flat(pack.origin)
					if pack.basis.z.normalized().z < 0.7 or pack.basis.y.normalized().y < 0.7:
						problems.append("%s's device turns or tips away in %s at %d degrees, tick %d" % [
							NAMES[who], Act.keys()[act], angle, tick])
						model.free()
						return
					nearest = minf(nearest, at.distance_to(_flat(model.limb(Physique.HEAD) * head.get_center())) - ball)
					lowest = minf(lowest, at.y)
					highest = maxf(highest, at.y)
	model.free()
	print("%s's device stays %.2f from the head and %.2f to %.2f above the feet" % [NAMES[who], nearest, lowest, highest])
	if nearest < 0.23 or lowest < 0.35 or highest > 1.25:
		problems.append("%s's device gets into the head, the floor or the badge" % NAMES[who])


# With a fist drawn back, the device is folded up until the punch is over. Whoever stands, runs or is in the air has the
# fist clear of the head and behind the chest, whichever way the punch goes. In a dash it stands out from the line they
# fly along.
func _cock(who: int, problems: PackedStringArray) -> void:
	var limits := {"fist to head": 0.45, "fist behind chest": 0.1, "fist beside dash": 0.6}
	var least := {}
	var where := {}
	var open := 0.0
	var model: Node3D = Model.build(who, 1)
	var head: AABB = model.figure.skull(Model._meshes[who].get_meta(&"boxes"))
	var ball := 0.25 * (head.size.x + head.size.y) * Actors.SIZE
	for act: Act in [Act.IDLE, Act.RUN, Act.LEAP, Act.FALL, Act.DASH]:
		for angle: int in range(0, 360, 30):
			for blow: int in (range(0, 360, 60) if act == Act.DASH else [angle]):
				model.aim = Vector2.from_angle(deg_to_rad(angle))
				model.blow = Vector2.from_angle(deg_to_rad(blow))
				model.pace = _pace(act, model.aim, 1.0)
				model.windup = 0.0
				for tick: int in 20:
					model.perform(act, STEP, model.pace * STEP)
				for tick: int in 17:
					model.windup = (tick + 1) / 17.0
					model.perform(act, STEP, model.pace * STEP)
					if tick < 11:
						continue
					open = maxf(open, model.limb(Physique.PACK).basis.x.length())
					var ahead := Vector2(model.aim.x, -model.aim.y)
					var fist := _flat(model.limb(Physique.MITT).origin)
					var gaps := {}
					if act == Act.DASH:
						gaps["fist beside dash"] = absf(ahead.cross(fist - MIDDLE))
					else:
						gaps["fist to head"] = fist.distance_to(_flat(model.limb(Physique.HEAD) * head.get_center())) - ball
						gaps["fist behind chest"] = (_flat(model.limb(Physique.CHEST).origin) - fist).dot(ahead)
					for what: String in gaps:
						if gaps[what] < least.get(what, INF):
							least[what] = gaps[what]
							where[what] = "%s, aiming %d degrees, punch at %d, tick %d" % [Act.keys()[act], angle, blow, tick]
	model.windup = 0.0
	model.pace = _pace(Act.LUNGE, model.aim, 1.0)
	for tick: int in 7:
		model.perform(Act.LUNGE, STEP, model.pace * STEP)
		open = maxf(open, model.limb(Physique.PACK).basis.x.length())
	for tick: int in 20:
		model.perform(Act.IDLE, STEP)
	if open > 0.1 or absf(model.limb(Physique.PACK).basis.x.length() / Suits.HEFT - 1.0) > 0.02:
		problems.append("%s's device doesn't fold up for a punch and open again" % NAMES[who])
	model.free()
	var line := ""
	for what: String in limits:
		line += "  %s %.2f (%s)" % [what, least[what], where[what]]
		if least[what] < limits[what]:
			problems.append("%s with a fist drawn back, %s: %.2f, less than %.2f (%s)" % [
				NAMES[who], what, least[what], limits[what], where[what]])
	print("%s with a fist drawn back:%s" % [NAMES[who], line])


# Hangs on a wall on either side, looking either way, on the floor's side of the world and on the ceiling's.
# The feet have to be on the rock and the device off it.
func _climb(who: int, problems: PackedStringArray) -> void:
	var model: Node3D = Model.build(who, 1)
	for down: float in [1.0, -1.0]:
		for wall: float in [1.0, -1.0]:
			for way: float in [1.0, -1.0]:
				model._down = down
				model.wall = wall
				model.aim = Vector2(way, 0)
				model.pace = Vector2.ZERO
				for tick: int in 20:
					model.perform(Act.IDLE, STEP)
				for tick: int in 30:
					model.perform(Act.CLING, STEP)
				var foot: float = _flat(model.limb(Physique.THIGH + 3).origin).x * wall
				var pack: float = _flat(model.limb(Physique.PACK).origin).x * wall
				if foot < 0.05 or pack > -0.1:
					problems.append("%s, %s on a wall on the %s, looking %s, has a foot %.2f towards it and the device %.2f" % [
						NAMES[who], "upright" if down > 0 else "upside down", "right" if wall > 0 else "left",
						"right" if way > 0 else "left", foot, pack])
	model.free()


# A gun that's thrown is a mesh of its own. It has to turn about its middle, and its triangles have to look outward.
func _throw(problems: PackedStringArray) -> void:
	for hero: int in Powers.HEROES.size():
		var tints := PackedColorArray()
		var gun: PackedVector3Array = Suits.gun(hero, tints)
		var box := AABB(gun[0], Vector3.ZERO)
		var volume := 0.0
		for i: int in range(0, gun.size(), 3):
			volume -= gun[i].dot(gun[i + 1].cross(gun[i + 2]))
			for k: int in 3:
				box = box.expand(gun[i + k])
		if volume <= 0.0 or box.get_center().length() > 0.001 or tints.size() != gun.size():
			problems.append("The gun of %s comes out wrong: %.2v big, volume %.4f, %d colours for %d corners" % [
				Powers.HEROES[hero], box.size, volume / 6.0, tints.size(), gun.size()])


# A bro with his sword. A slash kills on a whole circle round the middle of the body, so the blade has to come round when the
# rules say it does and reach about as far, whichever way he aims, looks and stands. Only a sword in the hand gives light,
# and somebody who's down lies low and is back on his feet by the time he can move.
func _fence(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var body := Fighter.new(1, 0, arena.spawns[1], arena)
	body.entry = 0.0
	var model: Node3D = Model.build(1, 0, which)
	var near := INF
	var far := 0.0
	var off := 0.0
	var early := INF
	var late := 0.0
	for down: float in [1.0, -1.0]:
		body.down = down
		for angle: int in range(0, 360, 30):
			var way := Vector2.from_angle(deg_to_rad(angle))
			body.sword.state = Sword.State.HAND
			body.aim = way
			for tick: int in 40:
				model.pose(body, STEP)
			body.sword.state = Sword.State.SLASH
			body.swing = way
			if absf(way.x) > 0.1:
				body.facing = signf(way.x)
			for tick: int in 10:
				body.sword.age = tick * STEP
				model.pose(body, STEP)
				if tick == 0:
					# All of its way can be seen already, and the blade is close to where that begins.
					early = minf(early, model._arcs[0].x if model._lights[2].visible else 0.0)
					late = maxf(late, model._arcs[0].x)
			var blades: Array = model.hilts()
			if blades.size() != 1 or not model._lights[0].visible:
				problems.append("%s has %d beams while he slashes" % [name, blades.size()])
				break
			var line := _flat(blades[0].basis.x)
			line.y = -line.y
			var side := (signf(way.x) if absf(way.x) > 0.1 else body.facing) * down
			off = maxf(off, absf(line.angle_to(way.rotated(body.sword.arc * side))))
			var tip := _flat(model.transform * (blades[0] * Vector3(0.72, 0, 0))) - Vector2(0, 0.5 * down)
			near = minf(near, tip.length() * Model.UNIT)
			far = maxf(far, tip.length() * Model.UNIT)
			body.sword.state = Sword.State.HAND
			model.pose(body, STEP)
			if model._arcs[0].x > -body.sword.arc or not model._lights[2].visible:
				problems.append("%s: a slash is over %.2f before the end of its way" % [name, model._arcs[0].x + body.sword.arc])
			for tick: int in 6:
				model.pose(body, STEP)
			if model._lights[2].visible:
				problems.append("%s: the way of a slash is still there long after it" % name)
	print("%s: at the end of a slash the tip is %.0f to %.0f px from his middle and at most %.2f off, and it begins %.2f to %.2f from where he aims" % [
			name, near, far, off, early, late])
	if early < 0.45 or late > body.sword.arc + 0.05:
		problems.append("%s: the blade begins a slash %.2f to %.2f from where he aims" % [name, early, late])
	if off > 0.5:
		problems.append("%s: the blade ends a slash %.2f away from where the rules have it" % [name, off])
	if near < body.sword.reach * 0.45 or far > body.sword.reach * 1.4:
		problems.append("%s: the tip is %.0f to %.0f px away at the end of a slash" % [name, near, far])
	body.down = 1.0
	body.sword.state = Sword.State.FLYING
	model.pose(body, STEP)
	if model.hilts() or model._lights[0].visible:
		problems.append("%s still has a beam after throwing his sword" % name)
	for boots: bool in [false, true]:
		var time := Fighter.SQUASH_TIME if boots else Fighter.DAZE_TIME
		body.daze = 0.0
		for tick: int in 30:
			model.pose(body, STEP)
		body.impact = Vector2.DOWN if boots else Vector2.RIGHT
		var lowest := INF
		var tall := 0.0
		for tick: int in ceili(time / STEP) + 6:
			body.daze = maxf(0.0, time - tick * STEP)
			model.pose(body, STEP)
			tall = model.spot(Physique.HEAD, Vector3(0, 0.1, 0)).y
			lowest = minf(lowest, tall)
		if lowest > 0.62 or tall < 0.85:
			problems.append("%s: his head is at %.2f when he's down%s and at %.2f afterwards" % [name, lowest, " under boots" if boots else "", tall])
	for bone: Transform3D in model.figure.bones:
		if not bone.is_finite():
			problems.append("%s has a bone nowhere" % name)
			break
	model.free()


# When a slash hits somebody, the game stands still. In that picture the light goes right across their belly, whatever his
# power-ups make of his sword, wherever they are and however far the slash has come, and that's also where they'll come apart. That
# goes for whoever is drawn first, him or them, on the ground and in the air, for somebody who was still flat from a jump on his
# head, and on the canyon's back when one of them is up in the air. A moment later the blade is where the rules have it again.
func _strike(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	var model: Node3D = Model.build(1, 0, which)
	var rival: Node3D = Model.build(2, 0, 0)
	model.scale = Vector3.ONE * Actors.SIZE
	rival.scale = model.scale
	var said := PackedStringArray()
	var turn := 0
	for bout: Array in [[[], 0], [[Perk.DOUBLE], 0], [[Perk.GIANT], 0], [[Perk.TWIN], 0], [[Perk.HOOK], 0], [[Perk.TWIN, Perk.HOOK, Perk.GIANT], 0], [[], 50]]:
		var kit: Array = bout[0]
		# How high a jump goes there.
		var high: float = bout[1]
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		body.entry = 0.0
		body.kit = kit
		perks._fit(body.sword, kit)
		if Perk.TWIN in kit:
			body.other = Sword.new(1, arena)
			perks._fit(body.other, kit)
		model.equip(kit, body.other != null)
		var worst := 0.0
		var where := ""
		for angle: int in range(0, 360, 45):
			var way := Vector2.from_angle(deg_to_rad(angle))
			if absf(way.x) > 0.1:
				body.facing = signf(way.x)
			# When it hits them, how far away they are, how far beside where he aims, and whether that was the last hit of the map,
			# because then the rules put every sword away in the same moment.
			for hit: Vector4 in [Vector4(3, 50, 0, 0), Vector4(3, 24, 0.9, 0), Vector4(6, 50, -0.9, 1), Vector4(9, 24, 0, 0), Vector4(9, 50, 0.9, 0)]:
				turn += 1
				var far := hit.y * (1.5 if Perk.GIANT in kit else 1.0)
				arena.world = Rules.World.NORMAL
				var other := Fighter.new(2, 0, body.pos + way.rotated(hit.z) * far, arena)
				other.entry = 0.0
				if high > 0.0:
					arena.world = Rules.World.TILT
				body.height = high * (turn % 2)
				other.height = high - body.height
				body.ground = arena.platforms[0] if turn % 4 < 2 and body.height == 0.0 else null
				if turn % 3 == 0:
					other.daze = Fighter.SQUASH_TIME
				for tick: int in 6:
					rival.pose(other, STEP)
				body.sword.state = Sword.State.HAND
				body.aim = way
				body.swing = way
				for tick: int in 12:
					model.pose(body, STEP)
				body.sword.slash()
				# How far from the end of its way the light still is. It may go back to get to them, but what it has swept stays swept.
				var left_over := INF
				for tick: int in int(hit.x) + 1:
					body.sword.age = tick * STEP
					if tick == int(hit.x):
						# It gets to them first, and everything stands still.
						body.sword.mark(2)
						model.pose(body, STEP)
						rival.pose(other, STEP)
						other.hp = 0
						other.ko_how = &"slash"
						Model.wounds.clear()
						if hit.w > 0.0:
							body.sword.go(Sword.State.HAND)
						if turn % 8 < 4:
							rival.pose(other, STEP)
					model.pose(body, STEP)
					if tick == 0 and Perk.DOUBLE not in kit and (model._arcs[0].x < 0.3 or model._arcs[0].x > 1.4):
						problems.append("%s with %s: the blade begins a slash %.2f from where he aims" % [name, kit, model._arcs[0].x])
					if model._arcs[0].x > left_over:
						problems.append("%s with %s: the way of a slash is still to come again at tick %d, %.2f of what had been swept" % [name, kit, tick, model._arcs[0].x - left_over])
					left_over = model._arcs[0].x
				if turn % 8 >= 4:
					rival.pose(other, STEP)
				var left: Model.Remains = Model.fallen.back()
				if left.stance.basis.y.length() < 0.95:
					problems.append("%s with %s: whoever he cuts is still flat, %.2f of their height" % [name, kit, left.stance.basis.y.length()])
				var belly: Vector3 = rival.transform.basis * (left.stance * left.figure.bones[Physique.CHEST].origin)
				var line: PackedVector2Array = Model.wounds.get(2, PackedVector2Array([Vector2.ZERO, Vector2.ZERO]))
				var off := Geometry2D.get_closest_point_to_segment(Vector2(belly.x, belly.y), line[0], line[1]).distance_to(Vector2(belly.x, belly.y))
				if off > worst:
					worst = off
					where = "at tick %d, aiming at %d degrees and hitting %.1f beside that, %d px away, %s: the belly is at %v, the light goes from %v to %v, and he threw himself %v at them" % [
							hit.x, angle, hit.z, far, "on the ground" if body.ground else "in the air", Vector2(belly.x, belly.y), line[0], line[1], model.figure.nearer]
				for tick: int in 12 if high > 0.0 else 3:
					body.sword.age += STEP
					model.pose(body, STEP)
				if absf(model._slip) > 0.001 or model.figure.nearer.length() > 0.05:
					problems.append("%s with %s: the blade stays %.2f of a slash away from where the rules have it, and he %v" % [name, kit, model._slip, model.figure.nearer])
		said.append("%.0f" % (worst * Model.UNIT))
		# A staff is held in the middle, and with a sword in each hand he can't turn his shoulder into it. They don't get that far.
		if worst * Model.UNIT > (2.0 * MISS if Perk.DOUBLE in kit or Perk.TWIN in kit else MISS):
			problems.append("%s with %s: the light misses whoever it has hit by %.0f px, %s" % [name, kit, worst * Model.UNIT, where])
	print("%s: with one sword, a double, a giant, two of them, a bent one, two huge bent ones and on the canyon's back the light is at most %s px off the belly it hits" % [name, ", ".join(said)])
	rival.free()
	model.free()


# Somebody can still slash back in the moment in which a slash has got to them. Then blade is on blade, and the one that was already
# across their belly has to stop there, no matter what his power-ups make of it. It doesn't cut through them after all.
func _cross(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	var model: Node3D = Model.build(1, 0, which)
	var rival: Node3D = Model.build(2, 0, 0)
	for kit: Array in [[], [Perk.DOUBLE], [Perk.GIANT], [Perk.TWIN]]:
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		body.kit = kit
		perks._fit(body.sword, kit)
		if Perk.TWIN in kit:
			body.other = Sword.new(1, arena)
			perks._fit(body.other, kit)
		model.equip(kit, body.other != null)
		for angle: int in range(0, 360, 60):
			var way := Vector2.from_angle(deg_to_rad(angle))
			var other := Fighter.new(2, 0, body.pos + way.rotated(0.9) * 40.0, arena)
			body.entry = 0.0
			other.entry = 0.0
			body.facing = signf(way.x) if absf(way.x) > 0.1 else 1.0
			body.aim = way
			body.swing = way
			for tick: int in 12:
				rival.pose(other, STEP)
				model.pose(body, STEP)
			body.sword.slash()
			for tick: int in 4:
				body.sword.age = tick * STEP
				if tick == 3:
					body.sword.mark(2)
				model.pose(body, STEP)
				if tick == 2 and Perk.DOUBLE in kit:
					var line: Vector3 = model.hilts()[0].basis.x
					var astray := absf(Vector2(line.x, -line.y).angle_to(way))
					if minf(astray, PI - astray) > 0.25:
						problems.append("%s with a double cuts at %d degrees, but it's %.2f rad off that by then" % [name, angle, minf(astray, PI - astray)])
			var hit: float = model.swipe
			body.lock_blades(-way)
			while body.lock > 0.0:
				model.pose(body, STEP)
				if model._lights[2].visible:
					problems.append("%s with %s: the way of his slash is still there while his blade is locked" % [name, kit])
				if model.swipe < 0.0 or model.swipe > Sword.LANDS / Sword.SLASH_TIME:
					problems.append("%s with %s: his blade is at %.2f of a slash while it's locked with the one that has stopped it at %.2f" % [name, kit, model.swipe, hit])
				body.lock -= STEP
			body.lock = 0.0
			body.reel = 0.0
			model.pose(body, STEP)
			if model.swipe >= 0.0:
				problems.append("%s with %s: his slash goes on at %.2f after their blades were locked" % [name, kit, model.swipe])
	rival.free()
	model.free()


# Where two blades cross there's a star, and that isn't halfway between two hitboxes: the light is up in their hands. So the stage takes
# the place from the beams themselves, whatever swords they are and on either side of a seam. It says so once, in the same picture.
func _meet(which: int, problems: PackedStringArray) -> void:
	var rival := (which + 1) % Roster.LIST.size()
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Rules.new()
	rules.swords = true
	rules.worlds = 0
	rules.tilt = Rules.Tilt.NEVER
	rules.perks = 0
	var game := Series.new(inputs, 110, Series.Mode.LAST, rules)
	var arena := Stage.room(game.arena)
	var flat := Overlay.new()
	flat.series = game
	flat.arena = arena
	var crew := Actors.new()
	var said: Array[Vector2] = []
	crew.met.connect(func(_one: int, _other: int, at: Vector2) -> void: said.append(at))
	var most := 0.0
	for kit: Array in [[], [Perk.TWIN], [Perk.DOUBLE], [Perk.GIANT]]:
		for middle: Vector2 in [Stage.MIDDLE, Vector2(0, Stage.FLOOR)]:
			var title := "%s with %s and %s at %.0v" % [Roster.LIST[which].name, kit, Roster.LIST[rival].name, middle]
			for id: int in 2:
				var way := Vector2(1 - 2 * id, 0)
				var body := Fighter.new(id, game.side_of(id), arena.wrap_point(middle - way * 22.0), arena)
				body.entry = 0.0
				body.facing = way.x
				body.aim = way
				body.swing = way
				if id == 0:
					body.kit = kit
					Perks._fit(body.sword, kit)
					if Perk.TWIN in kit:
						body.other = Sword.new(id, arena)
						Perks._fit(body.other, kit)
				game.fighters[id] = body
			Model.cast.assign([which, rival, -1, -1])
			crew.show_match(flat)
			Model.cast.assign([-1, -1, -1, -1])
			for tick: int in 12:
				crew.tick(flat, STEP)
			for body: Fighter in game.fighters:
				body.sword.slash()
			for tick: int in 2:
				for body: Fighter in game.fighters:
					body.sword.age = tick * STEP
				crew.tick(flat, STEP)
			said.clear()
			game._lock(game.fighters[0], game.fighters[1])
			crew.tick(flat, STEP)
			if said.is_empty():
				problems.append("%s: their blades have met, and the stage doesn't say so in that picture" % title)
				continue
			for id: int in 2:
				var model: Node3D = crew._models[id]
				var tip: Vector3 = Model.Rays.tip(game.fighters[id].kit)
				var off := INF
				for hilt: Transform3D in model.hilts():
					var from: Vector3 = model.transform * (hilt * (-tip if Perk.DOUBLE in game.fighters[id].kit else Vector3.ZERO)) * Model.UNIT
					var to: Vector3 = model.transform * (hilt * tip) * Model.UNIT
					var near := Vector2(from.x, -from.y) + arena.delta(Vector2(from.x, -from.y), said[0])
					off = minf(off, near.distance_to(Geometry2D.get_closest_point_to_segment(near, Vector2(from.x, -from.y), Vector2(to.x, -to.y))))
				most = maxf(most, off)
				if off > 10.0:
					problems.append("%s: the stage says their blades have met at %.0v, and that's %.0f px from the blade of %d" % [title, said[0], off, id])
			game.event.emit(&"clash", 0, 1, middle, 2) # Two thrown ones have met. That's none of theirs.
			crew.tick(flat, STEP)
			if said.size() != 1:
				problems.append("%s: their blades have met once, and the stage says so %d times" % [title, said.size()])
	print("%s and %s: where their blades meet is up to %.1f px off them" % [Roster.LIST[which].name, Roster.LIST[rival].name, most])
	crew.free()
	flat.free()


# Whatever he does with his sword is all there in the very first picture after the button, no matter what he was doing a moment ago.
# A button that shows nothing for a few pictures feels like a broken one.
func _show_at_once(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var model: Node3D = Model.build(1, 0, which)
	var lines := PackedStringArray()
	for press: String in ["slashes", "winds up", "throws", "clashes", "is thrown back"]:
		var alone := PackedVector2Array()
		var late := 0.0
		for before: String in ["idling", "a slash", "picking it up", "a catch", "a clash", "a dash", "his shield burst", "somebody's shield"]:
			var body := Fighter.new(1, 0, arena.spawns[1], arena)
			body.entry = 0.0
			body.aim = Vector2.RIGHT
			body.swing = Vector2.RIGHT
			var floor := body.ground
			_pass(model, body, 60)
			var idle := _limbs(model)
			match before:
				"a slash":
					body.sword.slash()
					for tick: int in 10:
						body.sword.age = tick * STEP
						_pass(model, body, 1)
					body.sword.state = Sword.State.HAND
					_pass(model, body, 2)
				"picking it up":
					body.sword.state = Sword.State.FLYING
					_pass(model, body, 40)
					body.sword.state = Sword.State.HAND
					_pass(model, body, 2)
				"a catch":
					body.sword.call_home(true)
					body.sword.pos = arena.wrap_point(body.center() + Vector2(200, 0))
					_pass(model, body, 12)
					body.sword.home()
					_pass(model, body, 2)
				"a clash":
					body.lock_blades(Vector2.LEFT)
					# Whoever slashes in the air looks different.
					body.ground = floor
					_pass(model, body, 2)
					body.lock = 0.0
					_pass(model, body, 3)
					body.reel = 0.0
				"a dash":
					body.dash = Fighter.DASH_WINDOW
					_pass(model, body, 3)
					body.dash = 0.0
				"his shield burst", "somebody's shield":
					if before == "his shield burst":
						model.spare()
					else:
						model.deny()
					_pass(model, body, 14)
			match press:
				"slashes":
					body.sword.slash()
				"winds up":
					body.drawn = STEP / Fighter.DRAW_TIME
				"throws":
					body.drawn = 1.0
					_pass(model, body, 4)
					body.drawn = 0.0
					body.sword.state = Sword.State.FLYING
				"clashes":
					body.lock_blades(Vector2.LEFT)
				"is thrown back":
					body.lock_blades(Vector2.LEFT)
					_pass(model, body, 2)
					body.lock = 0.0
			_pass(model, body, 1)
			var shown := _limbs(model)
			if alone.is_empty():
				alone = shown
				var moved := 0.0
				for i: int in idle.size():
					moved = maxf(moved, idle[i].distance_to(shown[i]))
				if moved < 0.4:
					problems.append("%s %s, and in the first picture nothing has moved more than %.2f" % [name, press, moved])
				continue
			for i: int in alone.size():
				var off := alone[i].distance_to(shown[i])
				late = maxf(late, off)
				if off > 0.15:
					problems.append("%s %s right after %s, and in the first picture his %s is still %.2f from where it is out of nothing" % [name, press, before, ["hand", "other hand", "head", "middle"][i], off])
			late = minf(late, 0.15)
		lines.append("%s %.2f" % [press, late])
	print("%s: how far the first picture is from what it should be when he %s" % [name, ", ".join(lines)])
	model.free()


# His beam goes out because he has pressed too often. Everybody on the couch has to see that he can't do anything now: the very next
# picture shows it, his hands never rest until there's light again, and then he's as ready as before. Nobody takes a hand above the
# head for a dead sword, or a light in the hilt.
func _go_out(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	rules.swing = Rules.Swing.BEAM
	var arena := Arena.new(110, 4, rules)
	var model: Node3D = Model.build(1, 0, which)
	var body := Fighter.new(1, 0, arena.spawns[1], arena)
	body.entry = 0.0
	body.aim = Vector2.RIGHT
	_pass(model, body, 60)
	var ready := _limbs(model)
	body.sword.dark = true
	body.sword.rest = Sword.OUT_TIME
	_pass(model, body, 1)
	var first := _farthest(ready, _limbs(model))
	var calmest := INF
	var highest := -INF
	var burns := 0.0
	var ways: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	while body.sword.rest > 0.0:
		body.sword.rest = maxf(0.0, body.sword.rest - STEP)
		_pass(model, body, 1)
		var light: Node3D = model._lights[0]
		if body.sword.rest < Sword.OUT_TIME - 0.12 and body.sword.rest > 0.12:
			burns = maxf(burns, light.transform.basis.x.length() if light.visible else 0.0)
			highest = maxf(highest, _limbs(model)[0].y - _limbs(model)[2].y)
		var spread := 0.0
		for hand: int in 2:
			ways[hand].append(_limbs(model)[hand])
			if ways[hand].size() > 18:
				ways[hand].remove_at(0)
			for spot: Vector2 in ways[hand]:
				spread = maxf(spread, spot.distance_to(ways[hand][0]))
		if ways[0].size() == 18 and body.sword.rest > 0.12:
			calmest = minf(calmest, spread)
	body.sword.dark = false
	_pass(model, body, 2)
	var after := _farthest(ready, _limbs(model))
	print("%s without his light: the next picture is %.2f off, one hand always goes %.2f to and fro, his fist stays %.2f below his head, and with light he's %.2f off" % [name, first, calmest, -highest, after])
	if first < 0.25:
		problems.append("%s has no light any more, and in the next picture nothing has moved more than %.2f" % [name, first])
	if calmest < 0.10:
		problems.append("%s has no light, and his hands move only %.2f in a third of a second" % [name, calmest])
	if burns > 0.0:
		problems.append("%s has no light, but there's %.2f of a beam in his hand" % [name, burns])
	if highest > 0.0:
		problems.append("%s has no light, but he holds it %.2f above his head like for a blow" % [name, highest])
	if after > 0.08:
		problems.append("%s has his light back, and he's still %.2f from how he waits" % [name, after])
	model.free()


# A shield takes a blow for him, or it takes his. The game stands still on that, so the very next picture has to have all of it. Since he
# can strike at any moment again, his sword goes on pointing where he aims, whatever the rest of him says about it.
func _burst(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var model: Node3D = Model.build(1, 0, which)
	for whose: String in ["his own", "somebody else's"]:
		var late := 0.0
		var says := INF
		var astray := 0.0
		var after := 0.0
		for degrees: int in [0, -50, 50]:
			var way := Vector2.from_angle(deg_to_rad(degrees))
			var body := Fighter.new(1, 0, arena.spawns[1], arena)
			var floor := body.ground
			body.entry = 0.0
			body.aim = way
			body.swing = way
			_pass(model, body, 60)
			var ready := _limbs(model)
			if whose == "his own":
				body.shielded = true
				body.strike(0, Vector2.LEFT)
				model.spare()
			else:
				model.deny()
			body.lock_blades(Vector2.LEFT)
			body.ground = floor
			var first := PackedVector2Array()
			var most := 0.0
			for tick: int in 80:
				_pass(model, body, 1)
				if tick == 0:
					first = _limbs(model)
				elif tick < 6 and whose == "his own":
					late = maxf(late, _farthest(first, _limbs(model)))
				var line: Vector3 = model.hilts()[0].basis.x
				if whose == "his own" or body.reel <= 0.0 and tick > 26:
					astray = maxf(astray, absf(Vector2(line.x, -line.y).angle_to(way)))
					most = maxf(most, ready[1].distance_to(_limbs(model)[1]) if tick > 20 else 0.0)
				for clock: StringName in [&"lock", &"reel", &"protection"]:
					body.set(clock, maxf(0.0, body.get(clock) - STEP))
				body.sword.rest = maxf(0.0, body.sword.rest - STEP)
			says = minf(says, most)
			after = maxf(after, _farthest(ready, _limbs(model)))
		print("%s when a shield bursts, %s: the first picture is %.2f off, his free hand goes %.2f far, his sword is up to %.2f rad off his aim, and in the end he's %.2f off" % [name, whose, late, says, astray, after])
		if late > 0.12:
			problems.append("%s's shield bursts, and what the first picture shows is still %.2f from what comes of it" % [name, late])
		if says < 0.25:
			problems.append("%s, %s shield has burst: his free hand has nothing to say about it, it moves only %.2f" % [name, whose, says])
		if astray > 0.45:
			problems.append("%s, %s shield has burst: his sword points %.2f rad past where he'd strike" % [name, whose, astray])
		if after > 0.08:
			problems.append("%s, %s shield has burst: later he's still %.2f from how he waits" % [name, whose, after])
	model.free()


func _pass(model: Node3D, body: Fighter, ticks: int) -> void:
	for tick: int in ticks:
		model.pose(body, STEP)


# Hangs him on a wall to either side of him. His hand has it from the very first picture, a boot soon after, and his sword and his
# eyes are on the canyon, or it's a fall. He keeps that hand on it while he cuts at somebody. The very next picture shows it when he
# lets go and when he jumps off.
func _hold_to_rock(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	# How far his hand and the nearer boot are from the rock at worst, and that hand while he cuts or draws his arm back.
	var off := Vector3.ZERO
	# How far he gets with one picture when he lets go, and when he jumps.
	var least := Vector2(INF, INF)
	for normal: float in [1.0, -1.0]:
		var side := "right" if normal < 0.0 else "left"
		var model: Node3D = Model.build(1, 0, which)
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		# The rock is as far from him as the rules say, and he's drawn bigger than they know.
		var face := -normal * Fighter.HALF_WIDTH / 32.0 / Actors.SIZE
		body.entry = 0.0
		body.ground = null
		body.facing = -normal
		body.aim = Vector2(-normal, 0)
		body.velocity = Vector2(0, 300)
		# He comes falling, with the rock ahead of him.
		_pass(model, body, 50)
		_hang_on(body, normal)
		for tick: int in 150:
			body.grip_time += STEP
			_pass(model, body, 1)
			off.x = maxf(off.x, absf(_flat(model.spot(Physique.OFF_HAND)).x - face))
			# The Bro-800 has steel fingers. His boots just hang there.
			if tick > 12 and which != 3:
				off.y = maxf(off.y, minf(absf(_flat(model.spot(Physique.FOOT)).x - face), absf(_flat(model.spot(Physique.FAR_FOOT)).x - face)))
			var blade: Vector2 = _flat(model.spot(Physique.HAND, Vector3(0.6, 0, 0)) - model.spot(Physique.HAND))
			var eyes: Vector2 = _flat(model.spot(Physique.HEAD, Vector3.RIGHT) - model.spot(Physique.HEAD))
			if eyes.x * normal < 0.1:
				problems.append("%s looks at the rock to his %s, and not at the canyon, after %d ticks: %.2v" % [name, side, tick, eyes])
				break
			if blade.x * normal < 0.5:
				problems.append("%s holds on to the rock to his %s with his sword at %.2v after %d ticks" % [name, side, blade, tick])
				break
		body.swing = body.aim
		body.sword.slash()
		for tick: int in int(Sword.SLASH_TIME / STEP):
			body.sword.age = tick * STEP
			_pass(model, body, 1)
			off.z = maxf(off.z, absf(_flat(model.spot(Physique.OFF_HAND)).x - face))
		body.sword.go(Sword.State.HAND)
		_pass(model, body, 40)
		for tick: int in 40:
			body.drawn = minf(1.0, tick * STEP / Fighter.WIND_TIME)
			_pass(model, body, 1)
			off.z = maxf(off.z, absf(_flat(model.spot(Physique.OFF_HAND)).x - face))
			var apart: float = _flat(model.spot(Physique.OFF_HAND)).distance_to(_flat(model.spot(Physique.HAND)))
			if tick > 12 and apart < 0.25:
				problems.append("%s draws his arm back on a wall to his %s, and nobody can tell which of his hands holds on: %.2f apart" % [name, side, apart])
				break
		body.drawn = 0.0
		_pass(model, body, 40)
		# He lets go, and nothing holds him any longer. A moment later he has turned his back on it.
		var before := _limbs(model)
		body.gripping = false
		body.wall = 0.0
		body.velocity = Vector2(40.0 * normal, 90)
		_pass(model, body, 1)
		least.x = minf(least.x, _farthest(before, _limbs(model)))
		for bone: int in [Physique.OFF_HAND, Physique.FOOT, Physique.FAR_FOOT]:
			if (_flat(model.spot(bone)).x - face) * normal < 0.08:
				problems.append("%s has let go of the rock to his %s and bone %d is still on it: %.2f" % [name, side, bone, (_flat(model.spot(bone)).x - face) * normal])
		_pass(model, body, 40)
		if model._side != normal:
			problems.append("%s let go of the rock to his %s long ago and still faces it" % [name, side])
		_hang_on(body, normal)
		_pass(model, body, 40)
		before = _limbs(model)
		body.gripping = false
		body.facing = normal
		body.velocity = Vector2(425.0 * normal, -830)
		_pass(model, body, 1)
		least.y = minf(least.y, _farthest(before, _limbs(model)))
		if model._side != normal:
			problems.append("%s shoves off from the rock to his %s and faces it" % [name, side])
		# Something throws him up in the open, long after he last had a wall on the other side.
		body.wall = 0.0
		body.velocity = Vector2(-200.0 * normal, 300)
		_pass(model, body, 40)
		body.facing = -normal
		body.velocity = Vector2(-425.0 * normal, -830)
		_pass(model, body, 1)
		if model._side != -normal:
			problems.append("%s is thrown up in the open and faces the other way" % name)
		model.free()
	print("%s holds on with his hand %.2f and a boot %.2f from the rock, that hand %.2f during a slash. He's %.2f away one picture after he lets go and %.2f after he jumps" % [name, off.x, off.y, off.z, least.x, least.y])
	if off.x > 0.12 or off.y > 0.12 or off.z > 0.2:
		problems.append("%s hangs on to nothing: his hand is up to %.2f from the rock, %.2f during a slash, and his boots are %.2f" % [name, off.x, off.z, off.y])
	if least.x < 0.3 or least.y < 0.4:
		problems.append("%s has hardly moved one picture after he lets go of a wall or jumps off it: %.2v" % [name, least])


# The rock is on the other side of him than he looks, and he slides down it as slowly as everybody does.
func _hang_on(body: Fighter, normal: float) -> void:
	body.gripping = true
	body.grip_time = 0.0
	body.wall = normal
	body.aim = Vector2(normal, 0)
	body.velocity = Vector2(0, Fighter.SLIDE)


# How far the one of these that moved most has got.
func _farthest(before: PackedVector2Array, after: PackedVector2Array) -> float:
	var far := 0.0
	for limb: int in before.size():
		far = maxf(far, before[limb].distance_to(after[limb]))
	return far


# Where his hands, his head and his hips are in the picture.
func _limbs(model: Node3D) -> PackedVector2Array:
	var spots := PackedVector2Array()
	for bone: int in [Physique.HAND, Physique.OFF_HAND, Physique.HEAD, Physique.HIPS]:
		spots.append(_flat(model.spot(bone)))
	return spots


# A bro with power-ups on his sword. Both hands are on one that's too long or too heavy for one, whether he stands, runs, jumps
# or cuts to any side. Of one in either hand the second is the mirror image of the first, and the first stays when the second is
# thrown. The light gets about as far as the rules cut, and what a slash leaves in the air is gone a moment later.
func _empower(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	var model: Node3D = Model.build(1, 0, which)
	print("%s: how far his light gets at the end of a slash to the right, down right, down and so on, in px from his middle" % name)
	for kit: Array in [[], [Perk.DOUBLE], [Perk.GIANT], [Perk.GIANT, Perk.DOUBLE], [Perk.TWIN], [Perk.TWIN, Perk.DOUBLE, Perk.GIANT],
			[Perk.SPLIT, Perk.HOOK, Perk.BLAST]]:
		var title := "%s with %s" % [name, "+".join(kit.map(func(perk: int) -> String: return Perk.keys()[perk]))]
		var both := Perk.TWIN not in kit and (Perk.DOUBLE in kit or Perk.GIANT in kit)
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		body.entry = 0.0
		body.kit = kit
		perks._fit(body.sword, kit)
		if Perk.TWIN in kit:
			body.other = Sword.new(1, arena)
			perks._fit(body.other, kit)
		var began := Time.get_ticks_usec()
		model.equip(kit, body.other != null)
		began = Time.get_ticks_usec() - began
		model.pose(body, STEP)
		# How far the free fist is from the hilt.
		var off := {}
		for act: Act in [Act.IDLE, Act.RUN, Act.LEAP]:
			model.pace = Vector2.ZERO if act == Act.IDLE else Vector2(10, 0)
			for tick: int in 40:
				model.perform(act, STEP, model.pace * STEP)
				if tick >= 20:
					off[Act.keys()[act]] = maxf(off.get(Act.keys()[act], 0.0), _off_hilt(model))
		# The least that any slash gets to a side it should cut on.
		var gets: Array[float] = []
		gets.resize(8)
		gets.fill(INF)
		off.slash = 0.0
		for turn: int in 8:
			var way := Vector2.from_angle(TAU * turn / 8)
			body.sword.state = Sword.State.HAND
			body.aim = way
			for tick: int in 20:
				model.pose(body, STEP)
			if model._lights[2].visible:
				problems.append("%s: his last slash hangs in the air for good" % title)
			body.sword.state = Sword.State.SLASH
			body.swing = way
			if absf(way.x) > 0.1:
				body.facing = signf(way.x)
			body.sword.age = 0.0
			var most: Array[float] = []
			most.resize(8)
			while body.sword.age < Sword.SLASH_TIME * 0.95:
				model.pose(body, STEP)
				body.sword.age += STEP * body.sword.pace
				if body.sword.age > Sword.SLASH_TIME * 0.4:
					off.slash = maxf(off.slash, _off_hilt(model))
				for blade: Transform3D in model.hilts():
					for end: Vector3 in [model._beam_end(), model._beam_end(true)] if Perk.DOUBLE in kit else [model._beam_end()]:
						var tip := (_flat(model.transform * (blade * end)) - Vector2(0, 0.5)) * Model.UNIT * Vector2(1, -1)
						for side: int in 8:
							most[side] = maxf(most[side], tip.dot(Vector2.from_angle(TAU * side / 8)))
			if not model._lights[2].visible:
				problems.append("%s: his slash leaves nothing in the air" % title)
			for side: int in 8:
				if absf(angle_difference(way.angle(), TAU * side / 8)) < body.sword.arc * 0.5:
					gets[side] = minf(gets[side], most[side])
		print("  %s: %s where the rules say %.0f; %.1f ms to make; his free hand is off the hilt by %s" % [title.get_slice(" with ", 1),
			" ".join(gets.map(func(far: float) -> String: return str(roundi(far)))), body.sword.reach, began / 1000.0,
			" ".join(off.values().map(func(far: float) -> String: return "%.3f" % far))])
		# Whoever is only just hit is drawn a little wider than the box that gets hit, and stands taller, so he's nearer from above.
		if gets.min() < body.sword.reach * 0.35 or gets.max() > body.sword.reach * 1.45:
			problems.append("%s: his light gets %.0f to %.0f px far where the rules say %.0f" % [title, gets.min(), gets.max(), body.sword.reach])
		for act: String in off:
			if both and off[act] > 0.06:
				problems.append("%s: his free hand is %.2f away from the hilt in %s" % [title, off[act], act])
		body.sword.state = Sword.State.HAND
		model.pose(body, STEP)
		var held: int = model.hilts().size()
		if held != (2 if body.other else 1) or model._lights[1].visible != (held == 2):
			problems.append("%s has %d swords in his hands" % [title, held])
		if body.other:
			if model._lights[0].transform.basis.determinant() * model._lights[1].transform.basis.determinant() > 0.0:
				problems.append("%s: his swords aren't the mirror image of each other" % title)
			body.other.state = Sword.State.FLYING
			model.pose(body, STEP)
			if model.hilts().size() != 1 or not model._lights[0].visible or model._lights[1].visible:
				problems.append("%s has %d swords left after throwing one" % [title, model.hilts().size()])
		for bone: Transform3D in model.figure.bones:
			if not bone.is_finite():
				problems.append("%s has a bone nowhere" % title)
				break
	model.free()


# A bro who's about to throw holds his sword behind his head along the line it's going to fly, and that goes for every aim. One
# whose sword is knocked away has that arm up over his head from the very first tick, because the game stands still on it. He
# hasn't thrown it, he keeps the other one of a pair, and he's over it before the sword is back.
func _rob(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	for pair: bool in [false, true]:
		var title := name + (" with two swords" if pair else "")
		var model: Node3D = Model.build(1, 0, which)
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		body.entry = 0.0
		if pair:
			body.kit = [Perk.TWIN]
			body.other = Sword.new(1, arena)
			for sword: Sword in [body.sword, body.other]:
				perks._fit(sword, body.kit)
		var off := 0.0
		var ahead := -INF
		for turn: int in 12:
			var way := Vector2.from_angle(TAU * turn / 12)
			body.aim = way
			body.drawn = 0.0
			for tick: int in 20:
				model.pose(body, STEP)
			body.drawn = 1.0
			for tick: int in 12:
				model.pose(body, STEP)
			var blade: Transform3D = model.hilts()[-1]
			var line := _flat(blade.basis.x)
			# He holds it along the way it's going to set out, which is a little above that.
			off = maxf(off, absf(Vector2(line.x, -line.y).angle_to(body.sword.launch(way, body.wound()))))
			var hand := _flat(model.spot(Physique.OFF_HAND if pair else Physique.HAND, Vector3.ZERO) - model.spot(Physique.CHEST, Vector3.ZERO))
			ahead = maxf(ahead, Vector2(hand.x, -hand.y).dot(way) * Model.UNIT)
		print("%s: about to throw his sword is at most %.2f off and his hand %.0f px or more behind his chest" % [title, off, -ahead])
		if off > 0.35 or ahead > 0.0:
			problems.append("%s: about to throw his sword is %.2f off and his hand %.0f px ahead of his chest" % [title, off, ahead])
		body.drawn = 0.0
		for push: float in [-1.0, 1.0]:
			body.aim = Vector2.RIGHT
			body.facing = 1.0
			body.velocity = Vector2.ZERO
			for tick: int in 30:
				model.pose(body, STEP)
			body.disarm(Vector2(push, 0))
			var lost: Sword = body.other if pair else body.sword
			lost.state = Sword.State.FLYING
			lost.pos = body.center() - Vector2(push * 5.0, 12)
			model.pose(body, STEP)
			var hand: Vector3 = model.spot(Physique.OFF_HAND if pair else Physique.HAND, Vector3.ZERO)
			var top: float = model.spot(Physique.HEAD, Vector3(0, 0.1, 0)).y
			if hand.y < top:
				problems.append("%s: his empty hand is at %.2f and his head at %.2f when his sword is knocked away" % [title, hand.y, top])
			if model.hilts().size() != (1 if pair else 0):
				problems.append("%s: %d beams when a sword is knocked away" % [title, model.hilts().size()])
			if model._throw_time < Model.HURL:
				problems.append("%s: throws a sword that is knocked away" % title)
			body.reel = 0.0
			for tick: int in ceili(Model.ROBBED / STEP):
				body.protection = maxf(0.0, body.protection - STEP)
				model.pose(body, STEP)
			if model._robbed < Model.ROBBED:
				problems.append("%s: still misses his sword %.2f s after losing it" % [title, model._robbed])
			if model._begs > 0.0:
				problems.append("%s: reaches for a sword that was knocked away, and that doesn't come" % title)
			lost.state = Sword.State.HAND
			body.protection = 0.0
		for bone: Transform3D in model.figure.bones:
			if not bone.is_finite():
				problems.append("%s has a bone nowhere after losing a sword" % title)
				break
		model.free()


# A bro who calls his sword holds a hand out at it straight from his shoulder, wide open and bigger than the other, wherever it
# comes from and whichever way up he stands. It lands in that very hand, on the line it flew. He has a slash to spare meanwhile if he
# has another sword.
func _call_back(which: int, problems: PackedStringArray) -> void:
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	for pair: bool in [false, true]:
		var title: String = Roster.LIST[which].name + (" with two swords" if pair else "")
		var model: Node3D = Model.build(1, 0, which)
		arena.world = Rules.World.NORMAL
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		body.entry = 0.0
		if pair:
			body.kit = [Perk.TWIN]
			body.other = Sword.new(1, arena)
			for sword: Sword in [body.sword, body.other]:
				perks._fit(sword, body.kit)
		var lost: Sword = body.other if pair else body.sword
		var shoulder := Physique.OFF_ARM if pair or model.figure.magnet else Physique.ARM
		var long: float = (model.figure.arm + model.figure.fore) * Actors.SIZE
		var off := 0.0
		var near := INF
		var jump := 0.0
		var bent := 0.0
		var pushed := 0.0
		# The right way up, upside down, and on the canyon's back, where the camera sees him from above. There he may have won before
		# it's back, with the very cut that it makes on its way.
		for stance: int in 3:
			var lies := minf(stance, 1.0)
			arena.world = Rules.World.TILT if lies else Rules.World.NORMAL
			model.winner = stance == 2
			for turn: int in 12 if lies else 24:
				var down := -1.0 if turn >= 12 else 1.0
				body.down = down
				var way := Vector2.from_angle(TAU * turn / 12)
				for tick: int in 40:
					model.pose(body, STEP)
				lost.call_home(true)
				lost.pos = arena.wrap_point(body.center() + way * 200.0 - Vector2(0, Model.SHOULDERS * down) * (1.0 - lies))
				for tick: int in 12:
					model.pose(body, STEP)
				var seen := Basis(Vector3.RIGHT, Actors.LEAN * lies)
				var palm := _flat(seen * model.palm())
				var from := _flat(seen * model.spot(shoulder))
				var reach := palm - from
				off = maxf(off, absf(Vector2(reach.x, -reach.y).angle_to(way)))
				# Straight at the camera or away from it he can't look any longer than that.
				near = minf(near, reach.length() / (1.0 - 0.15 * lies))
				lost.home()
				model.pose(body, STEP)
				var hilt: Transform3D = model.hilts()[-1]
				jump = maxf(jump, palm.distance_to(_flat(seen * hilt.origin)))
				bent = maxf(bent, absf(_flat(seen * hilt.basis.x).angle_to(Vector2(way.x, -way.y))))
				pushed = maxf(pushed, _flat(seen * model.spot(shoulder)).distance_to(from))
		print("%s: calling his sword his arm is at most %.2f off and at least %.2f of %.2f long, it lands %.2f from his palm and %.2f off its line and pushes him %.2f in a moment" % [
			title, off, near, long, jump, bent, pushed])
		if off > 0.25 or near < 0.85 * long:
			problems.append("%s: calls his sword with an arm that's %.2f off and %.2f of %.2f long" % [title, off, near, long])
		if jump > 0.4 or bent > 0.2:
			problems.append("%s: his sword lands %.2f from the hand he called it with and %.2f off its line" % [title, jump, bent])
		if pushed > 0.2:
			problems.append("%s: jumps %.2f when his sword lands in his hand" % [title, pushed])
		model.winner = false
		if pair:
			lost.call_home(true)
			for tick: int in 12:
				model.pose(body, STEP)
			body.sword.slash()
			model.pose(body, STEP)
			if model.swipe < 0.0 or model._begs > 0.0:
				problems.append("%s: can't slash with one sword while he calls the other" % title)
		model.free()


# A sword leaves from the fist that throws it: in that picture and in the next one his arm is stretched out from the shoulder along the
# way it flies, whichever of two it was, on the ground, in the air and on the canyon's back, and whichever way up he is.
func _let_fly(which: int, problems: PackedStringArray) -> void:
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	for pair: bool in [false, true]:
		var title: String = Roster.LIST[which].name + (" with two swords" if pair else "")
		var model: Node3D = Model.build(1, 0, which)
		arena.world = Rules.World.NORMAL
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		var floor := body.ground
		body.entry = 0.0
		if pair:
			body.kit = [Perk.TWIN]
			body.other = Sword.new(1, arena)
			for sword: Sword in [body.sword, body.other]:
				perks._fit(sword, body.kit)
		var shoulder := Physique.OFF_ARM if pair else Physique.ARM
		var long: float = (model.figure.arm + model.figure.fore) * Actors.SIZE
		var lines := PackedStringArray()
		for place: String in ["on the ground", "in the air", "on the canyon's back"]:
			var lies := 1.0 if place == "on the canyon's back" else 0.0
			var seen := Basis(Vector3.RIGHT, Actors.LEAN * lies)
			arena.world = Rules.World.TILT if lies else Rules.World.NORMAL
			body.ground = floor if place == "on the ground" else null
			var off := 0.0
			var near := INF
			for turn: int in 8 if lies or body.ground else 16:
				body.down = -1.0 if turn >= 8 else 1.0
				body.aim = Vector2.from_angle(TAU * turn / 8)
				body.drawn = 1.0
				_pass(model, body, 12)
				body.drawn = 0.0
				var flown := body.sword
				# There's no ground here for it to fly over with the canyon on its back.
				arena.world = Rules.World.NORMAL
				flown.fly(body.center(), body.aim)
				arena.world = Rules.World.TILT if lies else Rules.World.NORMAL
				if pair:
					body.sword = body.other
					body.other = flown
				for tick: int in 2:
					_pass(model, body, 1)
					var reach := _flat(seen * model.fist()) - _flat(seen * model.spot(shoulder))
					off = maxf(off, absf(Vector2(reach.x, -reach.y).angle_to(flown.way)))
					# Straight at the camera or away from it he can't look any longer than that.
					near = minf(near, reach.length() / (1.0 - 0.15 * lies))
				flown.home()
				_pass(model, body, 12)
			lines.append("%s %.2f off and %.2f long" % [place, off, near])
			if off > 0.2 or near < 0.85 * long:
				problems.append("%s: when he throws %s, his arm is %.2f off the way his sword flies and %.2f of %.2f long" % [title, place, off, near, long])
		print("%s: the arm that throws is %s, of %.2f" % [title, ", ".join(lines), long])
		model.free()


# Whoever is jumped on is flat for as long as he can't move, however long that is, and up again when he can.
func _flattened(which: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(110, 4, Rules.new())
	for long: float in [Fighter.SQUASH_TIME, Fighter.SQUASH_TIME + 0.2]:
		var model: Node3D = Model.build(1, 0, which)
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		body.entry = 0.0
		for tick: int in 30:
			model.pose(body, STEP)
		var tall: float = model.spot(Physique.HEAD).y
		var low := 0.0
		body.daze = long
		while body.daze > 0.0:
			if body.daze > 0.1 and body.daze < long - 0.1:
				low = maxf(low, model.spot(Physique.HEAD).y / tall)
			model.pose(body, STEP)
			body.daze -= STEP
		var up: float = model.spot(Physique.HEAD).y / tall
		print("%s: jumped on for %.2f s he's at most %.2f as tall until just before he can move, and %.2f then" % [
			Roster.LIST[which].name, long, low, up])
		if low > 0.7 or up < 0.85:
			problems.append("%s: jumped on for %.2f s he's %.2f as tall while he can't move and %.2f when he can" % [
				Roster.LIST[which].name, long, low, up])
		model.free()


# How far the middle of somebody's free fist is from the middle of the hilt in his other one.
func _off_hilt(model: Node3D) -> float:
	var hilt: Transform3D = model.figure.bones[Physique.GUN]
	var out: Vector3 = model.figure.bones[Physique.OFF_HAND] * model.figure.grasp - hilt.origin
	return out.slide(hilt.basis.x.normalized()).length()


# Whatever becomes of a bro, his skin never stretches across the picture: not with the big boots on, undead, as an arm or a
# hand out of the ground, or as a head on its own. It runs across the joints, and some of those have gone by then.
func _hold_together(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var body := Fighter.new(1, 0, arena.spawns[1], arena)
	body.entry = 0.0
	var model: Node3D = Model.build(1, 0, which)
	model.pose(body, STEP)
	var longest := {}
	for act: Act in [Act.TUCK, Act.BOOTS, Act.PERCH, Act.KNEEL, Act.IDLE]:
		for tick: int in 16:
			model.perform(act, STEP)
			if tick % 3 == 0:
				longest[Act.keys()[act]] = maxf(longest.get(Act.keys()[act], 0.0), _longest(model))
	body.undead = true
	for tick: int in 20:
		model.pose(body, STEP)
	longest.undead = _longest(model)
	if model.figure.armed > 0.0 or model._lights[0].visible:
		problems.append("%s has a sword undead" % name)
	model.mate = Vector2(0.9, -0.4)
	for tick: int in 20:
		model.point(Vector2(0.6, -0.8), 0.5, 1.0, STEP)
	longest.pointing = _longest(model)
	if not model._parts[3].visible or model._parts[0].visible:
		problems.append("%s shows more than a hand in his grave" % name)
	body.undead = false
	body.hp = 0
	model.pose(body, STEP)
	model.arm = 1.0
	for tick: int in 24:
		model._raise_dead(body, STEP)
	longest.arm = _longest(model)
	body.head = Head.new(body.center(), Vector2.RIGHT, 1.0, arena)
	for tick: int in 24:
		body.head.advance(STEP, Controls.Seat.new(), Vector2.INF)
		model.pose(body, STEP)
	longest.head = _longest(model)
	body.head = null
	var back := Fighter.new(1, 0, arena.spawns[1], arena)
	back.entry = 0.0
	for tick: int in 20:
		model.pose(back, STEP)
	longest.back = _longest(model)
	if not model._parts[0].visible or model._parts[3].visible or not model._lights[0].visible:
		problems.append("%s doesn't come back whole" % name)
	print("%s: his longest facets are %s" % [name, longest])
	for state: String in longest:
		if longest[state] > 0.7:
			problems.append("%s has a facet that is %.2f long in %s" % [name, longest[state], state])
	Model.fallen.clear()
	model.free()


# The longest edge anybody can see on a model, in units.
func _longest(model: Node3D) -> float:
	var most := 0.0
	var bones: Array[Transform3D] = model.figure.bones
	for part: MeshInstance3D in model._parts:
		if not part.visible or not part.mesh:
			continue
		var arrays: Array = part.mesh.surface_get_arrays(0)
		var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var riders: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i: int in range(0, spots.size() - 2, 3):
			var a := bones[roundi(riders[i].x)] * spots[i]
			var b := bones[roundi(riders[i + 1].x)] * spots[i + 1]
			var c := bones[roundi(riders[i + 2].x)] * spots[i + 2]
			most = maxf(most, maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a))))
	return sqrt(most)


# Throws somebody through the air, to either side and also upside down.
func _reel(who: int, problems: PackedStringArray) -> void:
	for way: float in [1.0, -1.0]:
		for down: float in [1.0, -1.0]:
			var arena := Arena.new(108, 4)
			var body := Fighter.new(who, 0, arena.spawns[who], arena)
			body.entry = 0.0
			body.down = down
			body.aim = Vector2(way, -0.4).normalized()
			var model: Node3D = Model.build(who, 0)
			for tick: int in 20:
				model.pose(body, STEP)
			var title := "%s, thrown to the %s%s," % [NAMES[who], "right" if way > 0 else "left", "" if down > 0 else " upside down"]
			if not body.fling(Vector2(600 * way, -400 * down)):
				problems.append("%s stays where they are" % title)
			var over := 0.0
			var off := 0.0
			for tick: int in 36:
				body.pos += Vector2(9 * way, -3 * down)
				model.pose(body, STEP)
				over = maxf(over, _tilt(model, down))
				if tick > 6:
					var line: Vector3 = model.limb(Physique.GUN).basis.x if model.figure.kitted() else model.spot(Physique.HAND) - model.spot(Physique.FORE)
					off = maxf(off, absf(_flat(line).angle_to(Vector2(body.aim.x, -body.aim.y))))
			if over < PI * 0.5:
				problems.append("%s only turns by %d degrees" % [title, rad_to_deg(over)])
			if off > 0.35:
				problems.append("%s aims %d degrees off" % [title, rad_to_deg(off)])
			body.flung = false
			for tick: int in 14:
				model.pose(body, STEP)
			if _tilt(model, down) > 0.6:
				problems.append("%s is still %d degrees off upright, a quarter of a second after it's over" % [title, rad_to_deg(_tilt(model, down))])
			model.free()


# How far somebody's back is from upright, however they face.
func _tilt(model: Node3D, down: float) -> float:
	var back := _flat(model.spot(Physique.CHEST, Vector3(0, 0.1, 0)) - model.spot(Physique.HIPS))
	return absf(back.angle_to(Vector2(0, down)))


# A sword goes right through him, and leaves every limb on one half of him. He's whole in the picture of the blow itself, and has to
# be well apart by the time it moves again. Neither half's skin may stretch after the limbs that went with the other one.
func _sever(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var who := posmod(which + 1, 4)
	var limbs := [
		[Physique.HEAD, Physique.ARM, Physique.FORE, Physique.OFF_ARM, Physique.OFF_FORE],
		[Physique.THIGH, Physique.SHIN, Physique.FAR_THIGH, Physique.FAR_SHIN],
	]
	var longest := 0.0
	var gaps := PackedVector2Array()
	for lying: bool in [false, true]:
		var arena := Arena.new(108 + who, 4)
		if lying:
			arena.start_lying()
		var gore := Gore.new()
		for blow: Array in [[&"slash", Vector2.RIGHT], [&"slash", Vector2.LEFT], [&"sword", Vector2.DOWN]]:
			var where := "%s with a %s going %v" % ["the canyon's back" if lying else "his feet", blow[0], blow[1]]
			gore.reset(arena)
			var model := _knock_out(who, arena, false, 0, which, blow[0], blow[1])
			gore.tick(STEP)
			var wreck: Wreck = gore.wrecks[0]
			if wreck.style != Wreck.Style.CUT or wreck.pieces.size() != 2:
				problems.append("%s, cut on %s, goes by %s in %d pieces" % [name, where, Wreck.Style.keys()[wreck.style], wreck.pieces.size()])
				model.free()
				continue
			for half: int in 2:
				var rows := wreck.pieces[half].rows
				for bone: int in limbs[0] + limbs[1]:
					if (_bone(rows, bone).basis.y.length() > 0.1) != (bone in limbs[half]):
						problems.append("%s, cut on %s: bone %d is on the wrong half" % [name, where, bone])
				longest = maxf(longest, _longest_left(wreck._bodies[0].mesh, wreck.pieces[half]))
			var gap := Vector2(_apart(wreck, arena), 0)
			for tick: int in 6:
				wreck.slide(STEP)
			gap.y = _apart(wreck, arena)
			gaps.append(gap)
			if gap.x > 1.0 or gap.y < 12.0:
				problems.append("%s, cut on %s: the halves are %.1f px apart at first and %.1f px when the picture moves again" % [name, where, gap.x, gap.y])
			var things := Vector3i(gore._scraps.all.size(), 0, 0)
			for tick: int in 260:
				gore.tick(STEP)
				var down := gore._scraps.all.filter(func(thing: Scraps.Scrap) -> bool: return thing.lying)
				things = things.max(Vector3i(0, gore._scraps.all.size(), down.size()))
			if not lying:
				_settled(who, wreck, arena, false, where, problems)
			var owns: int = Scraps.OWN[which].size()
			if things != Vector3i(0, owns, owns):
				problems.append("%s, cut on %s: %d of his things fly before he's in two, %d after that, and %d come down" % [name, where, things.x, things.y, things.z])
			model.free()
		gore.free()
	print("%s, cut in two: gaps of %s px, and his longest facet is %.2f" % [name, gaps, longest])
	if longest > 0.7:
		problems.append("%s, cut in two, has a facet that is %.2f long" % [name, longest])


# How far his trunk is over what half of somebody lies on, in pixels. A box's corners stick out further than what's in it.
func _hover(wreck: Wreck, half: Wreck.Piece) -> float:
	var low := -INF
	for bone: int in half.bones:
		var box := wreck._boxes[bone]
		if bone not in wreck._trunk or not box.has_volume():
			continue
		for corner: int in 8:
			var point := half.still[bone] * box.get_center().lerp(box.get_endpoint(corner), 0.8)
			point -= half.inward * minf(0.0, half.inward.dot(point - half.cut))
			low = maxf(low, -(half.turn * (point - half.home)).y)
	return half.reach(Vector3.DOWN) - low * wreck._ppu * half.size


# Somebody lands on a bro's head, whichever way he's facing. While the picture stands still for that he gets as flat as a pancake,
# and he stays one: on the ground and not in it, in one piece, and with his face in the middle, looking at us.
func _trodden(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var who := posmod(which + 1, 4)
	var seen := PackedStringArray()
	for lying: bool in [false, true]:
		for side: float in [1.0, -1.0]:
			var where := "%s, jumped on on %s and facing %s" % [name, "the canyon's back" if lying else "his feet", "right" if side > 0.0 else "left"]
			var arena := Arena.new(108 + who, 4)
			if lying:
				arena.start_lying()
			var model := _knock_out(who, arena, false, 0, which, &"stomp", Vector2.DOWN, side)
			var surfaces := Surfaces.new(arena)
			surfaces.update()
			var dice := RandomNumberGenerator.new()
			var wreck := Wreck.new(Model.fallen.pop_back(), Actors.SIZE * (Actors.TALLER if lying else 1.0), surfaces, dice, Wreck.Style.PANCAKE)
			var stood := _bulk(wreck).size
			wreck.slide(Series.CUT_FREEZE)
			var under := _bulk(wreck)
			for tick: int in 90:
				wreck.tick(STEP)
			var after := _bulk(wreck)
			var face := wreck._still[Physique.HEAD]
			seen.append("%.2v, then %.2v, then %.2v" % [_wide(stood), _wide(under.size), _wide(after.size)])
			# Seen from above there's more of him to see.
			var tallest := 0.95 if lying else 0.55
			if under.size.y > tallest or after.size.y > tallest + 0.1 or minf(under.size.x, after.size.x) < 1.2:
				problems.append("%s: he's %.2v under the boots and %.2v without them" % [where, _wide(under.size), _wide(after.size)])
			if not lying and minf(under.position.y, after.position.y) < -0.1:
				problems.append("%s: he's %.2f in the ground" % [where, -minf(under.position.y, after.position.y)])
			if face.basis.x.normalized().z < 0.8 or face.basis.y.normalized().y < 0.8 or absf(face.origin.x) > 0.3:
				problems.append("%s: his face is at %.2v and looks %.2v" % [where, face.origin, face.basis.x.normalized()])
			if wreck.pieces.size() != 1 or not wreck.pieces[0].flat:
				problems.append("%s: he's in %d pieces, or doesn't lie still" % [where, wreck.pieces.size()])
			wreck.free()
			model.free()
	print("%s jumped on: %s" % [name, ", ".join(seen)])


# How much room everything solid about somebody takes up, in units, from the spot he stood on.
func _bulk(wreck: Wreck) -> AABB:
	var bulk := AABB()
	for bone: int in mini(Physique.TRAIL, wreck._boxes.size()):
		if wreck._boxes[bone].has_volume() and wreck._still[bone].basis.x.length() > 0.02:
			var box := wreck._still[bone] * wreck._boxes[bone]
			bulk = bulk.merge(box) if bulk.has_volume() else box
	return bulk


func _wide(size: Vector3) -> Vector2:
	return Vector2(size.x, size.y)


# Cuts a bro in two where he stands, facing either way, and watches what his halves do before they notice. The upper one stands on
# its cut, or stays up in the air over the legs, or crawls off the way he was facing. The legs stay where they are or march off.
# All of that has to be over in time, with both halves lying there.
func _go_on(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var who := posmod(which + 1, 4)
	var seen := PackedStringArray()
	for lying: bool in [false, true]:
		for side: float in [1.0, -1.0]:
			var where := "%s, cut in two on %s and facing %s" % [name, "the canyon's back" if lying else "his feet", "right" if side > 0.0 else "left"]
			var arena := _wide_floor(who, lying)
			var model := _knock_out(who, arena, false, 0, which, &"slash", Vector2(-side, 0), side)
			var surfaces := Surfaces.new(arena)
			surfaces.update()
			var dice := RandomNumberGenerator.new()
			dice.seed = 7
			var wreck := Wreck.new(Model.fallen.pop_back(), Actors.SIZE * (Actors.TALLER if lying else 1.0), surfaces, dice, Wreck.Style.CUT)
			var top := wreck.pieces[0]
			var legs := wreck.pieces[1]
			var bro: Bro = wreck._encore._bro
			# How long each of them is at it, how upright the upper one sits, how high its cut is over what it's on, and how far they
			# get, ahead of him and up.
			var busy := Vector2.ZERO
			var upright := 1.0
			var props := 0.0
			var hovers := 0.0
			var from := Vector2.INF
			var to := Vector2.ZERO
			var stood := legs.at
			var went := 0.0
			var above := INF
			for tick: int in 300:
				wreck.tick(STEP)
				if legs.acts:
					busy.y += STEP
					went = arena.delta(stood, legs.at).x * side
				if top.acts and bro.cue > 0.0:
					busy.x += STEP
					if from == Vector2.INF:
						from = top.at
					to = arena.delta(from, top.at)
					above = minf(above, (legs.at.y - top.at.y) if top.hangs > 0.0 else INF)
					if bro.finale == Bro.Finale.CRAWLS and not lying:
						hovers = maxf(hovers, _hover(wreck, top))
					if bro.cue > 0.5:
						var spine := top.turn * (top.still[Physique.HEAD].origin - top.still[Physique.WAIST].origin).normalized()
						upright = minf(upright, minf(spine.y, (top.turn * top.flush).y))
						props = maxf(props, top.reach(Vector3.DOWN) + (top.turn * (top.cut - top.home)).y * wreck._ppu * top.size)
			seen.append("%.1f s, %.0v px, %.2f upright and %.0f px up, legs %.1f s, %.0f px" % [busy.x, to * Vector2(side, 1), upright, props, busy.y, went])
			var walks := absf(went) > 20.0
			if busy.x < bro.lasts.x - 0.05 or busy.y < bro.lasts.y - 0.05:
				problems.append("%s: his halves are at it for %.2v s" % [where, busy])
			if walks != bro.marches or bro.marches and went < 40.0:
				problems.append("%s: his legs get %.0f px ahead" % [where, went])
			match bro.finale:
				Bro.Finale.STANDS:
					# Unless he has slid off an edge.
					if upright < 0.93 or absf(to.x) > 24.0 and to.y > -24.0:
						problems.append("%s: his upper half sits only %.2f upright and moves %.0v px" % [where, upright, to])
					if props > 11.0:
						problems.append("%s: he stands on a hand, with his cut %.0f px in the air" % [where, props])
				Bro.Finale.CRAWLS:
					if to.x * side < 40.0:
						problems.append("%s: his upper half crawls %.0v px" % [where, to])
					if hovers > 15.0:
						problems.append("%s: his upper half crawls %.0f px over the ground" % [where, hovers])
					# Flat on his face, so there's nothing for him to roll over to.
					var rolls := top.turn.get_rotation_quaternion().get_angle()
					if rolls > 0.5 and not lying:
						problems.append("%s: his upper half turns by %.2f once it's done" % [where, rolls])
				Bro.Finale.HANGS:
					if above < 40.0:
						problems.append("%s: his upper half is only %.0f px over his legs" % [where, above])
			for piece: Wreck.Piece in wreck.pieces:
				if piece.acts or not piece.flat and not piece.gone:
					problems.append("%s: the half from part %d never notices" % [where, piece.part])
			wreck.free()
			model.free()
	print("%s goes on in two halves: %s" % [name, ", ".join(seen)])


# While the picture stands still for a cut, for as long as it does, there has to be nothing to see but how he comes apart. Then his
# blood and his things have to be there at once, and what he already had on him has to stay.
func _hold_back(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Rules.new()
	rules.swords = true
	rules.worlds = 0
	rules.tilt = Rules.Tilt.NEVER
	rules.perks = 0
	# Nobody gets him back up.
	rules.revive = 0
	var series := Series.new(inputs, 108 + which, Series.Mode.LAST, rules)
	var gore := Gore.new()
	gore.show_match(series)
	for long: float in [Series.CUT_FREEZE, Series.LAST_FREEZE]:
		gore.reset(series.arena)
		var model := _knock_out(which % 2, series.arena, false, 0, which, &"slash")
		Model.fallen[-1].material.set_shader_parameter(&"gore", 0.15)
		series.freeze = long
		gore.tick(STEP)
		gore._process(STEP)
		var wreck: Wreck = gore.wrecks[0]
		var gap := Vector2(_apart(wreck, series.arena), 0)
		var early := _spilt(gore)
		while series.freeze > 0.0001:
			series.freeze -= STEP
			gore._process(STEP)
			early = early.max(_spilt(gore))
		gap.y = _apart(wreck, series.arena)
		var stains := Vector2(wreck._material.get_shader_parameter(&"gore"), 0)
		for tick: int in 3:
			gore.tick(STEP)
		stains.y = wreck._material.get_shader_parameter(&"gore")
		var late := _spilt(gore)
		print("%s, cut in a picture that stands still for %.2f s: a gap of %.1v px, %.0v of blood and things in there and %.0v after it" % [name, long, gap, early, late])
		if gap.x > 1.0 or gap.y < 12.0 or gap.y > 24.0:
			problems.append("%s is %.1f px apart in the picture of the blow, and %.1f px after %.2f s of it" % [name, gap.x, gap.y, long])
		if early or not late.x or late.y != Scraps.OWN[which].size():
			problems.append("%s: %.0v of blood and things are in the way of the cut, and %.0v come after that" % [name, early, late])
		if stains.x < 0.149 or stains.y < stains.x:
			problems.append("%s was bloody before (0.15), but he's cleaner once he's cut: %.2v" % [name, stains])
		model.free()
	gore.free()


# How much blood there is, in the air and on the rock, and how many of somebody's things.
func _spilt(gore: Gore) -> Vector2i:
	var blood := 0
	for swarm: MultiMesh in [gore._ropes.swarm, gore._drops.swarm, gore._mess, gore._blots]:
		blood += swarm.visible_instance_count
	return Vector2i(blood, gore._scraps.all.size())


# His head comes off and the rest of him runs on. The head has to be well above him while the picture stands still, and in its own
# colours for good. Nobody may take what runs on for somebody alive: it goes pale, and no hand gets to where the head was.
func _unhead(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var who := posmod(which + 1, 4)
	var gaps := PackedFloat32Array()
	var highest := -INF
	for lying: bool in [false, true]:
		var where := "the canyon's back" if lying else "his feet"
		var arena := Arena.new(108 + who, 4)
		if lying:
			arena.start_lying()
		var gore := Gore.new()
		gore.reset(arena)
		var model := _knock_out(who, arena, false, 0, which, &"bite")
		gore.tick(STEP)
		var wreck: Wreck = gore.wrecks[0]
		if wreck.style != Wreck.Style.HEADLESS or not wreck.uncorked():
			problems.append("%s, bitten on %s, goes by %s" % [name, where, Wreck.Style.keys()[wreck.style]])
		else:
			gaps.append((wreck.gash().y - wreck.crown().y) * arena.down)
			if gore._scraps.all:
				problems.append("%s, bitten on %s: his things are in the way of his head" % [name, where])
			var ran := 0
			while wreck.uncorked() and ran < 200:
				ran += 1
				for hand: int in [Physique.HAND, Physique.OFF_HAND]:
					if not lying:
						highest = maxf(highest, (wreck.gash().y - wreck._spot(wreck._puppet, wreck._still[hand].origin).y) * arena.down)
				gore.tick(STEP)
			var body: float = wreck._material.get_shader_parameter(&"dead")
			var head: Variant = wreck._other.get_shader_parameter(&"dead")
			if ran < 20 or ran == 200 or body < 0.5 or head:
				problems.append("%s, bitten on %s, runs on for %d ticks and is %s pale then, and his head %s" % [name, where, ran, body, head])
		model.free()
		gore.free()
	print("%s without his head: it's %s px above his neck, and his hands get %d px above that" % [name, gaps, highest])
	if gaps.size() == 2 and (gaps[0] < 22.0 or gaps[1] < 17.0):
		problems.append("%s keeps his head on his neck: it's %s px above that when the picture stands still" % [name, gaps])
	if highest > 3.0:
		problems.append("%s runs on without his head, and his hands are where that was: %d px above his neck" % [name, highest])


# One floor from edge to edge with this one in the middle of it, so there's room for half of him to go up and to crawl off.
func _wide_floor(who: int, lies: bool) -> Arena:
	var arena := Stage.clear(Arena.new(108 + who, 4))
	Stage.rock(arena, Vector2(0, Stage.FLOOR), Vector2(arena.width, Stage.FLOOR + 48))
	arena.spawns[who] = Stage.MIDDLE
	arena.relief = Relief.new(arena.ground)
	arena.relief.finish()
	arena.relief.pits.clear()
	if lies:
		arena.start_lying()
	return arena


# How far the halves of somebody are from where they'd be on somebody whole, in pixels.
func _apart(wreck: Wreck, arena: Arena) -> float:
	var top := wreck.pieces[0]
	var legs := wreck.pieces[1]
	var spine := (top.home - legs.home) * wreck._ppu
	return (arena.delta(legs.at, top.at) - Vector2(spine.x, -spine.y)).length()


func _bone(rows: PackedVector4Array, bone: int) -> Transform3D:
	var x := rows[bone * 3]
	var y := rows[bone * 3 + 1]
	var z := rows[bone * 3 + 2]
	return Transform3D(Vector3(x.x, y.x, z.x), Vector3(x.y, y.y, z.y), Vector3(x.z, y.z, z.z), Vector3(x.w, y.w, z.w))


# The longest edge on half of somebody, in units, without what the shader folds away: the skin over a joint that's gone, and the
# raw end under one that isn't.
func _longest_left(mesh: Mesh, half: Wreck.Piece) -> float:
	var most := 0.0
	var severed: int = half.ink.get_shader_parameter(&"severed")
	var arrays: Array = mesh.surface_get_arrays(0)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var riders: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i: int in range(0, spots.size() - 2, 3):
		var mark := roundi(riders[i].y)
		if mark & 16 or mark & 3 == (1 if severed >> (mark >> 6) & 1 else 2):
			continue
		var corners := PackedVector3Array()
		for k: int in 3:
			corners.append(_bone(half.rows, roundi(riders[i + k].x)) * spots[i + k])
		for k: int in 3:
			most = maxf(most, corners[k].distance_to(corners[(k + 1) % 3]))
	return most


# Knocks somebody out where they start. What's left of them is the last thing in Model.fallen.
func _knock_out(who: int, arena: Arena, headless := false, power := 0, which := -1, how := &"", way := Vector2.RIGHT, side := 1.0) -> Node3D:
	var body := Fighter.new(who, 0, arena.spawns[who], arena)
	body.entry = 0.0
	body.facing = side
	body.aim = Vector2(side, 0)
	body.power = power
	if arena.lies:
		# Not up in the air over a hollow.
		body.height = arena.relief.under(body.center())
		body.find_footing()
	var model: Node3D = Model.build(who, power, which)
	model.position = Vector3(body.pos.x, -body.pos.y, 0) / Model.UNIT
	model.pose(body, STEP)
	body.hp = 0
	body.ko_how = how
	body.impact = way
	if headless:
		body.head = Head.new(body.center(), body.impact, 1.0, arena)
	model.pose(body, STEP)
	return model


# Knocks somebody out on a real map and looks at the pieces eight seconds later. A body whose head is
# still in play has to leave it out. And wherever one hits the rock, blood has to stick.
func _rest(who: int, style: Wreck.Style, map: int, headless: bool, problems: PackedStringArray) -> void:
	var arena := Arena.new(map, 4)
	# Everybody's gear takes its turn.
	var model := _knock_out(who, arena, headless, (style * 2 + int(headless)) % (Powers.FAMILIES + 1))
	var surfaces := Surfaces.new(arena)
	var dice := RandomNumberGenerator.new()
	dice.seed = map * 10 + who
	var wreck := Wreck.new(Model.fallen.pop_back(), Actors.SIZE, surfaces, dice, style)
	var clean := PackedStringArray()
	var hits := 0
	for tick: int in 480:
		surfaces.update()
		wreck.tick(STEP)
		for thud: Array in wreck.thuds:
			hits += 1
			if not thud[2] and not surfaces.flush(thud[0], thud[1]).is_finite():
				clean.append("%v facing %v" % [thud[0], thud[1]])
	if clean:
		problems.append("%s, %s on map %d: %d of %d hits leave no blood, such as at %s" % [
			NAMES[who], Wreck.Style.keys()[style], map, clean.size(), hits, clean[0]])
	_settled(who, wreck, arena, headless, "map %d" % map, problems)
	wreck.free()
	model.free()


func _settled(who: int, wreck: Wreck, arena: Arena, headless: bool, where: String, problems: PackedStringArray) -> void:
	# A wreck at rest isn't drawn again every tick, so make sure that it's drawn where it lies.
	var drawn := wreck._rows.duplicate()
	wreck._pose()
	for i: int in drawn.size():
		if drawn[i].distance_to(wreck._rows[i]) > 0.1:
			problems.append("%s, %s on %s: bone %d is drawn where it used to be" % [
				NAMES[who], Wreck.Style.keys()[wreck.style], where, i / 3])
			break
	for piece: Wreck.Piece in wreck.pieces:
		var trouble := ""
		if not piece.at.is_finite():
			trouble = "is nowhere"
		elif headless and piece.part == Physique.SKULL:
			trouble = "is a second head"
		elif piece.gone:
			continue
		elif not piece.flat:
			if _bottomless(piece, arena):
				continue
			trouble = "never comes to rest"
		elif arena.ground and arena.ground.hits(Rect2(piece.at - Vector2.ONE * 0.4, Vector2.ONE * 0.8)):
			trouble = "ends up inside the rock"
		elif piece.trail:
			for i: int in piece.trail.spots.size() - 1:
				var link := piece.trail.spots[i].distance_to(piece.trail.spots[i + 1])
				if not link < piece.trail.link * 3.0:
					trouble = "comes unravelled"
		if trouble:
			problems.append("%s, %s%s on %s: the piece from part %d %s at %v" % [
				NAMES[who], Wreck.Style.keys()[wreck.style], " with a loose head" if headless else "", where, piece.part, trouble, piece.at])


# Whether it falls right through the map, comes back in at the top and never lands.
func _bottomless(piece: Wreck.Piece, arena: Arena) -> bool:
	var ground := arena.ground
	return not ground.hits(Rect2(piece.at.x - 1, ground.origin.y, 2, ground.rows * ground.CELL))


# Two are knocked out, and one of them is about to come back as a zombie. Their old body has to go, and only theirs.
func _rise(who: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(108 + who, 4)
	var gore := Gore.new()
	gore.reset(arena)
	var other := (who + 1) % NAMES.size()
	var models := [_knock_out(who, arena), _knock_out(other, arena)]
	for tick: int in 60:
		gore.tick(STEP)
	gore._event(&"hand", who, -1, arena.spawns[who], 0)
	for tick: int in 60:
		gore.tick(STEP)
	var left := gore.wrecks.map(func(wreck: Wreck) -> int: return wreck._id)
	if left != [other]:
		problems.append("%s is coming out of the ground, and there are bodies of %s" % [NAMES[who], left])
	gore.free()
	for model: Node3D in models:
		model.free()


# Turns the map while somebody is still coming apart. Everything has to hang in the air until it's
# done and then come down on the other side, and each side has to keep its own stains.
func _turn(who: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(108 + who, 4)
	var gore := Gore.new()
	gore.reset(arena)
	var slaps := []
	gore.slapped.connect(func(at: Vector2, hard: float, _head: bool) -> void: slaps.append([at, hard]))
	var model := _knock_out(who, arena)
	for tick: int in 40:
		gore.tick(STEP)
	var near: Dictionary = gore._stains
	var count := near.size()
	var hung: Array = gore.wrecks[0].pieces.map(func(piece: Wreck.Piece) -> Vector2: return piece.at)
	arena.set_world(Rules.World.SWING)
	for tick: int in 40:
		gore.tick(STEP)
	if hung != gore.wrecks[0].pieces.map(func(piece: Wreck.Piece) -> Vector2: return piece.at):
		problems.append("%s: the pieces move while the map turns" % NAMES[who])
	arena.turn = null
	for tick: int in 300:
		gore.tick(STEP)
	for wreck: Wreck in gore.wrecks:
		_settled(who, wreck, arena, false, "the far side of map %d" % (108 + who), problems)
	# Once each for whatever isn't cloth, and once more if the body ran into something first.
	var solid := gore.wrecks[0].pieces.filter(func(piece: Wreck.Piece) -> bool: return not piece.trail and not piece.gone).size()
	if slaps.size() < solid or slaps.size() > gore.wrecks[0].pieces.size() + 1 or slaps.any(func(slap: Array) -> bool: return not slap[1] > 0.0):
		problems.append("%s: %d pieces come down, and %d can be heard: %s" % [NAMES[who], solid, slaps.size(), slaps])
	# By now even the last of it has dripped off.
	for tick: int in 900:
		gore.tick(STEP)
	var far: Dictionary = gore._stains
	var lost := gore._falling.size() + gore._due.size() + gore._leaks.size()
	arena.set_world(Rules.World.NORMAL)
	arena.turn = null
	gore.tick(STEP)
	print("%s: %d stains on the near side and %d on the far one" % [NAMES[who], count, far.size()])
	if is_same(near, far) or not is_same(near, gore._stains) or near.size() < count or not count:
		problems.append("%s: the sides of the map don't keep their own stains" % NAMES[who])
	if lost:
		problems.append("%s: %d drops never come down after a turn" % [NAMES[who], lost])
	gore.free()
	model.free()


# Tips the canyon over under somebody who's bleeding, and back again. The rock in its middle is the same
# on both sides, so blood on that has to go along, and end up where it was.
func _tip(who: int, problems: PackedStringArray) -> void:
	var rules := Rules.new()
	rules.worlds = 1 << (Rules.World.ROLL - 1)
	var arena := Arena.new(108 + who, 4, rules)
	arena.spawns[who] = _middle_floor(arena)
	var gore := Gore.new()
	gore.reset(arena)
	var model := _knock_out(who, arena)
	for tick: int in 200:
		gore.tick(STEP)
	var there := _stuck(gore, arena, who, problems)
	var counts := PackedInt32Array([there.size()])
	for effect: Rules.World in [Rules.World.ROLL, Rules.World.NORMAL]:
		arena.set_world(effect)
		for tick: int in 20:
			gore.tick(STEP)
		arena.turn = null
		gore.tick(STEP)
		counts.append(_stuck(gore, arena, who, problems).size())
	var back := _stuck(gore, arena, who, problems)
	var kept := there.keys().filter(func(place: Array) -> bool: return place in back).size()
	print("%s: %d stains in the middle of the canyon, %d once it's on its side, and %d back where they were" % [
		NAMES[who], counts[0], counts[1], kept])
	if counts[0] < 20 or counts[1] < counts[0] * 0.6 or kept < counts[0] * 0.6:
		problems.append("%s: the blood in the middle of the canyon doesn't go along when it tips over" % NAMES[who])
	gore.free()
	model.free()


# Where there's blood on the rock in the middle of the map. All of it has to be on a surface.
func _stuck(gore: Gore, arena: Arena, who: int, problems: PackedStringArray) -> Dictionary:
	var places := {}
	for stain: Gore.Stain in gore._stains.values():
		if stain.ledge:
			continue
		if not gore.surfaces.backed(stain.at, stain.facing) or gore._slots[stain.slot] != stain or stain.side != gore._side:
			problems.append("%s: there's a stain at %v with nothing behind it" % [NAMES[who], stain.at])
		if absf(stain.at.x - arena.width * 0.5) < arena.height * 0.5:
			places[[stain.at.round(), stain.facing.round()]] = true
	return places


# Pours blood on a floor. It has to spread without gaps, run down nothing but rock, and stop dripping at
# some point. And if the world turns upside down while it's wet, it has to come down like rain.
func _flood(who: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(108 + who, 4)
	var gore := Gore.new()
	gore.reset(arena)
	gore._pool(_middle_floor(arena), Vector2.UP, null, 900.0)
	_stuck(gore, arena, who, problems)
	var wet := {}
	var runs := 0
	for stain: Gore.Stain in gore._stains.values():
		if stain.facing == Vector2.UP:
			wet[stain.key.x] = true
		runs += int(stain.run >= 2.0)
	_held(gore, who, problems)
	var gaps: int = wet.keys().max() - wet.keys().min() + 1 - wet.size()
	if gaps:
		problems.append("%s: a pool of %d stretches has %d gaps" % [NAMES[who], wet.size(), gaps])
	for tick: int in 900:
		gore.tick(STEP)
	print("%s: a pool of %d stretches with %d runs" % [NAMES[who], wet.size(), runs])
	if gore._leaks:
		problems.append("%s: %d stains never stop dripping" % [NAMES[who], gore._leaks.size()])
	gore.reset(arena)
	gore._pool(_middle_floor(arena), Vector2.UP, null, 900.0)
	gore._leaks.clear()
	Rules.upends = false
	arena.set_world(Rules.World.FLIP)
	gore.tick(STEP)
	if gore._leaks.size() < 5:
		problems.append("%s: only %d stains rain from what's a ceiling now" % [NAMES[who], gore._leaks.size()])
	for tick: int in 30:
		gore.tick(STEP)
	_held(gore, who, problems)
	gore.free()
	Rules.upends = true


# Whatever runs down needs rock behind it all the way. Off a ceiling it's only a few pixels.
func _held(gore: Gore, who: int, problems: PackedStringArray) -> void:
	for stain: Gore.Stain in gore._stains.values():
		if stain.run < 2.0 or stain.facing.y * gore.surfaces.down > 0.0 or stain.ledge:
			continue
		var from := stain.at + (Vector2(stain.aside, 0) if stain.facing.y else -stain.facing * stain.aside)
		if not gore.surfaces.buried(from + Vector2(0, (stain.run - 2.0) * gore.surfaces.down)):
			problems.append("%s: blood at %v runs %.0f px down, past the end of the rock" % [NAMES[who], from, stain.run])


# Rock to stand on as near the middle of the map as there is, with room for a body to come apart.
func _middle_floor(arena: Arena) -> Vector2:
	for i: int in 70:
		var x := arena.width * 0.5 + (i + 1) / 2 * (8.0 if i & 1 else -8.0)
		for row: int in range(8, arena.ground.rows - 1):
			var at := Vector2(x, Arena.TOP + row * Arena.Ground.CELL)
			if arena.ground.at(at + Vector2(0, 2)) and not arena.ground.hits(Rect2(at - Vector2(28, 60), Vector2(56, 59))):
				return at
	return arena.heart


# Spills what somebody is full of on a real map and watches it until it has gone. A bro has only a few things.
func _litter(who: int, which: int, problems: PackedStringArray) -> void:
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
	var name: String = NAMES[who] if which < 0 else Roster.LIST[which].name
	if which < 0:
		scraps.burst(who, from, [Vector2.RIGHT], 1.0, 1.0)
		scraps.stare(from, 1.0)
	else:
		scraps.shed(which, from - Vector2(0, 16), from, 0.0, 1.0)
		if scraps.all.is_empty() and Scraps.OWN[which].is_empty():
			return
		if scraps.all.size() > 8:
			problems.append("%s: nobody can make out %d things at once" % [name, scraps.all.size()])
	var lost := ""
	var landed := 0
	for tick: int in 240:
		surfaces.update()
		scraps.tick(STEP, surfaces)
		for one: Scraps.Scrap in scraps.all:
			if not (one.at.is_finite() and one.turn.is_finite()):
				lost = "are nowhere"
			elif arena.ground and arena.ground.hits(Rect2(one.at - Vector2.ONE, Vector2.ONE * 2.0)):
				lost = "end up inside the rock"
			landed += int(one.lying)
	if scraps.all:
		lost = "never go away"
	elif not landed:
		lost = "never land"
	if lost:
		problems.append("%s: the scraps %s" % [name, lost])


# Knocks somebody's head off and lets it settle. It has to sit on the floor in the middle of its ball,
# get lower as a leap winds up, and make way for a whole body again.
func _loose(who: int, problems: PackedStringArray) -> void:
	var arena := Arena.new(108, 4)
	var body := Fighter.new(who, 0, arena.spawns[who], arena)
	body.entry = 0.0
	var model: Node3D = Model.build(who, 0)
	model.scale = Vector3.ONE * Actors.SIZE
	model.pose(body, STEP)
	var skull: AABB = model.figure.skull(Model._meshes[who].get_meta(&"boxes"))
	body.hp = 0
	body.head = Head.new(body.center(), Vector2.RIGHT, 1.0, arena)
	var seat := Controls.Seat.new()
	var heights := {}
	for tick: int in 300:
		seat.held = Controls.JUMP if tick >= 240 else 0
		body.head.advance(STEP, seat, Vector2.INF)
		model.pose(body, STEP)
		var ready: bool = body.head.grounded and not body.head.tumbling and absf(body.head.spin) < 0.01
		if tick < 60 or not ready or fmod(body.head.windup, 1.0) > 0.0:
			continue
		var box: AABB = model.limb(Physique.HEAD) * skull
		var low := box.position.y * Actors.SIZE * Model.UNIT
		var aside := box.get_center().x * Actors.SIZE * Model.UNIT
		if absf(low + Head.RADIUS) > 3.5 or absf(aside) > 2.5:
			problems.append("%s: the loose head sits %.1f px above the floor and %.1f px to the side" % [NAMES[who], low + Head.RADIUS, aside])
			break
		heights[body.head.windup] = box.size.y
	if not (0.0 in heights and 1.0 in heights):
		problems.append("%s: the loose head never settles" % NAMES[who])
	elif heights[1.0] > heights[0.0] * 0.75:
		problems.append("%s: the loose head doesn't squash for a leap" % NAMES[who])
	body.head = null
	model.pose(body, STEP)
	if model._inner.visible:
		problems.append("%s: the loose head stays after its time" % NAMES[who])
	model.pose(Fighter.new(who, 0, arena.spawns[who], arena), STEP)
	if not model._inner.visible or (_flat(model.spot(Physique.HIPS)) - MIDDLE).length() > REACH:
		problems.append("%s doesn't come back whole" % NAMES[who])
	Model.fallen.clear()
	model.free()


# Nothing else on the screen tells where a bro would slash, so his sword lies along that line while he waits, whatever is on it, and
# in the very next picture or nearly. A long one may lean where he stands, because none of them ends in the floor. But his arm
# stays bent, or everybody would dodge a slash that isn't one.
func _point_it_out(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var perks := Perks.new()
	# How far off that line in the first picture and in the third, how far one that's too long to stand on its end leans, and how far
	# the second fist is off it.
	var most := Vector4.ZERO
	var lowest := INF
	var farthest := 0.0
	for kit: Array in [[], [Perk.GIANT], [Perk.DOUBLE], [Perk.GIANT, Perk.DOUBLE], [Perk.TWIN]]:
		var both := not kit.is_empty() and Perk.TWIN not in kit
		var model: Node3D = Model.build(1, 0, which)
		var body := Fighter.new(1, 0, arena.spawns[1], arena)
		body.entry = 0.0
		body.kit = kit
		perks._fit(body.sword, kit)
		if Perk.TWIN in kit:
			body.other = Sword.new(1, arena)
			perks._fit(body.other, kit)
		model.equip(kit, body.other != null)
		# He has just got that sword, and first he's glad about it.
		for tick: int in 40:
			model.pose(body, STEP)
		for lain: float in [0.0, 1.0]:
			model.lain = lain
			for act: Act in [Act.IDLE, Act.RUN, Act.LEAP, Act.FALL]:
				var stands: bool = act in [Act.IDLE, Act.RUN] and lain == 0.0
				for angle: int in [-90, -45, 0, 45, 90]:
					var way := Vector2.from_angle(deg_to_rad(angle))
					var before := Act.RUN if act == Act.RUN else Act.IDLE
					model.aim = Vector2.RIGHT
					model.pace = ACTS[before][0]
					for tick: int in 12:
						model.perform(before, STEP, model.pace * STEP)
					model.aim = way
					model.pace = way * 10.1 if lain > 0.0 and act == Act.RUN else ACTS[act][0]
					var off := Vector2.ZERO
					for tick: int in 3:
						model.perform(act, STEP, model.pace * STEP)
						var line: Vector3 = model.hilts()[0].basis.x
						var astray := absf(Vector2(line.x, -line.y).angle_to(way))
						off[mini(tick, 1)] = minf(astray, PI - astray) if Perk.DOUBLE in kit else astray
					var title := "%s with %s aims at %d degrees in %s%s" % [name, "+".join(kit.map(func(perk: int) -> String: return Perk.keys()[perk])),
						angle, Act.keys()[act], " in Tilt World" if lain > 0.0 else ""]
					most.x = maxf(most.x, off.x)
					if both and stands:
						most.z = maxf(most.z, off.y)
					else:
						most.y = maxf(most.y, off.y)
					if off.x > (1.0 if both and stands else 0.44) or off.y > (1.0 if both and stands else 0.17):
						problems.append("%s, but his sword is %.2f rad off that at first and %.2f two pictures later" % [title, off.x, off.y])
					if both:
						var gap := _off_hilt(model)
						most.w = maxf(most.w, gap)
						if gap > 0.06:
							problems.append("%s with one hand, the other is %.2f away" % [title, gap])
					var hilt: Transform3D = model.hilts()[0]
					if kit.is_empty():
						var reached: Vector3 = model.spot(Physique.HAND) - model.spot(Physique.ARM)
						var out: float = Vector2(reached.x, -reached.y).dot(way) / (model.figure.arm + model.figure.fore)
						farthest = maxf(farthest, out)
						if out > 0.9:
							problems.append("%s with his arm %d%% stretched, as if he was slashing already" % [title, roundi(100.0 * out)])
					if stands:
						var low: float = (hilt * model._beam_end()).y
						if Perk.DOUBLE in kit:
							low = minf(low, (hilt * model._beam_end(true)).y)
						lowest = minf(lowest, low)
						if low < -0.04:
							problems.append("%s, and his light ends %.2f below the floor" % [title, -low])
		model.free()
	print("%s points where he'd slash: %.2f rad off at most in the next picture, %.2f two later, %.2f if it's long and he stands. The second fist is %.2f away, his arm is %d%% stretched at most, and the light ends %.2f above the floor"
		% [name, most.x, most.y, most.z, most.w, roundi(100.0 * farthest), lowest])


# On the canyon's back he turns to where he runs, but his blade is still where the rules have it: a slash ends as far round on the
# map as anywhere else, and he's about to throw along the line it's going to fly. Up and down is a hop there, not a fall.
func _lie(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name
	var rules := Rules.new()
	rules.swords = true
	var arena := Arena.new(110, 4, rules)
	var body := Fighter.new(1, 0, arena.spawns[1], arena)
	arena.world = Rules.World.TILT
	body.entry = 0.0
	body.ground = arena.platforms[0]
	var model: Node3D = Model.build(1, 0, which)
	var astray := 0.0
	var off := 0.0
	var aside := 0.0
	for angle: int in range(0, 360, 30):
		var way := Vector2.from_angle(deg_to_rad(angle))
		body.sword.state = Sword.State.HAND
		# First the other way, so that he has to turn all the way round.
		for side: float in [-1.0, 1.0]:
			body.aim = way * side
			body.velocity = way * side * 300.0
			for tick: int in 30:
				model.pose(body, STEP)
		if model._act != Model.Act.RUN:
			problems.append("%s doesn't run at %d degrees on the canyon's back" % [name, angle])
		var front: Vector3 = model.spot(Physique.HIPS, Vector3.RIGHT) - model.spot(Physique.HIPS, Vector3.ZERO)
		astray = maxf(astray, absf(Vector2(front.x, front.z).angle_to(way)))
		body.drawn = 1.0
		for tick: int in 12:
			model.pose(body, STEP)
		body.drawn = 0.0
		var line := _flat(model.hilts()[0].basis.x)
		aside = maxf(aside, absf(Vector2(line.x, -line.y).angle_to(way)))
		# And at somebody who's beside him.
		var swing := way.orthogonal()
		body.sword.state = Sword.State.SLASH
		body.swing = swing
		for tick: int in 10:
			body.sword.age = tick * STEP
			model.pose(body, STEP)
		line = _flat(model.hilts()[0].basis.x)
		off = maxf(off, absf(Vector2(line.x, -line.y).angle_to(swing.rotated(body.sword.arc * model._side))))
	print("%s on the canyon's back: %.2f from where he runs at most, %.2f from where he throws and %.2f from where he cuts" % [name, astray, aside, off])
	if astray > 0.6 or aside > 0.35 or off > 0.5:
		problems.append("%s on the canyon's back: %.2f from where he runs, %.2f from where he throws, %.2f from where he cuts" % [name, astray, aside, off])
	body.sword.state = Sword.State.HAND
	body.velocity = Vector2.DOWN * 300.0
	body.ground = null
	for rising: float in [460.0, -200.0]:
		body.rising = rising
		for tick: int in 10:
			model.pose(body, STEP)
		if model._act != (Model.Act.LEAP if rising > 0.0 else Model.Act.FALL):
			problems.append("%s: act %d at %d px/s up on the canyon's back" % [name, model._act, rising])
	for bone: Transform3D in model.figure.bones:
		if not bone.is_finite():
			problems.append("%s has a bone nowhere on the canyon's back" % name)
			break
	model.free()


# Knocks somebody out while the canyon lies on its back. All that's left of them comes down on the map around them, at the height
# the ground has there, and so does their blood. None of it is left once the canyon stands again.
func _spill(which: int, problems: PackedStringArray) -> void:
	var name: String = Roster.LIST[which].name if which >= 0 else "A robot"
	var who := posmod(which + 1, 4)
	var arena := Arena.new(108 + who, 4)
	arena.start_lying()
	var place := Fighter.new(who, 0, arena.spawns[who], arena).center()
	var surfaces := Surfaces.new(arena)
	var farthest := 0.0
	# Nobody gets stomped flat or knocked across the map there.
	for style: Wreck.Style in [Wreck.Style.BURST, Wreck.Style.HEADLESS, Wreck.Style.HALVED, Wreck.Style.BEAM, Wreck.Style.CUT]:
		var model := _knock_out(who, arena, false, 0, which)
		var dice := RandomNumberGenerator.new()
		dice.seed = who * 10 + style
		surfaces.update()
		var wreck := Wreck.new(Model.fallen.pop_back(), Actors.SIZE * Actors.TALLER, surfaces, dice, style)
		var inside := {}
		for tick: int in 170:
			wreck.tick(STEP)
			for rows: PackedVector4Array in [wreck._rows, wreck.pieces[-1].rows]:
				for bone: int in rows.size() / 3:
					if _bone(rows, bone).basis.determinant() < -1e-6:
						inside[bone] = tick
		if inside:
			problems.append("%s, %s on the canyon's back: bones %s show their inside" % [name, Wreck.Style.keys()[style], inside])
		for piece: Wreck.Piece in wreck.pieces:
			if piece.gone:
				continue
			var here := Vector2(piece.at.x, piece.over)
			var above := piece.high - surfaces.floor_at(here)
			var far := arena.delta(place, here).length()
			farthest = maxf(farthest, far)
			if not piece.lying or above < -1.0 or above > 26.0 or far > 420.0 or absf(piece.at.y - piece.over + Relief.RISE * piece.high) > 0.5:
				problems.append("%s, %s on the canyon's back: the piece from part %d ends up %d px away and %d px above the ground there%s" % [
					name, Wreck.Style.keys()[style], piece.part, far, above, "" if piece.lying else ", still flying"])
		wreck.free()
		model.free()
	var gore := Gore.new()
	gore.reset(arena)
	var model := _knock_out(who, arena, false, 0, which)
	for tick: int in 150:
		gore.tick(STEP)
	var blots: Array = gore._spots.filter(func(blot: Gore.Blot) -> bool: return blot != null)
	var widest := 0.0
	for blot: Gore.Blot in blots:
		widest = maxf(widest, arena.delta(place, blot.at).length())
		if blot.wide > 5.0 and not gore._fits(blot.at, blot.along * blot.long, blot.wide):
			problems.append("%s: blood hangs over a cliff at %v" % [name, blot.at])
	print("%s on the canyon's back: %d blots up to %d px away, pieces up to %d px" % [name, blots.size(), widest, farthest])
	# Whoever runs on without his head leaves a trail, and with long legs it's a long one.
	if blots.size() < 8 or blots.size() > 90 or widest > 480.0:
		problems.append("%s: %d blots of blood around him, up to %d px away" % [name, blots.size(), widest])
	if gore._stains:
		problems.append("%s: blood on walls that aren't there while the canyon lies on its back" % name)
	arena.set_world(Rules.World.NORMAL)
	for tick: int in 30:
		gore.tick(STEP)
	if gore._left > 0.0 or gore.wrecks.any(func(wreck: Wreck) -> bool: return wreck.pieces.any(func(piece: Wreck.Piece) -> bool: return piece.size > 0.02)):
		problems.append("%s: what's left of him goes along when the canyon gets up" % name)
	arena.turn = null
	gore.tick(STEP)
	if gore.wrecks or gore._falling or gore._blots.visible_instance_count:
		problems.append("%s: something of him is left once the canyon stands again" % name)
	gore.free()
	model.free()


func _flat(spot: Vector3) -> Vector2:
	return Vector2(spot.x, spot.y) * Actors.SIZE
