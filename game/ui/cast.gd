extends Node3D
## The fighters who act out the menus. Every tick a page says who stands where and what they do,
## and they get there by leaping. Anyone the page no longer asks for leaps out of the picture.

const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Hilts = preload("res://game/view/crew/hilts.gd")
const Physique = preload("res://game/view/crew/physique.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Act = FighterModel.Act

# How many pixels tall a fighter is at a scale of 1.
const PIXELS := 30.4
# Out of sight, past either side of the screen.
const WINGS := 24.0
# How long a landing shows.
const LANDING := 0.15
# How big somebody is at first who takes the place of another, before they grow.
const FRESH := 0.6
# How long somebody who is told to freeze still settles into the pose. Not out of a dash, because everything
# loose would fly on ahead.
const SETTLING := 0.12
# The most wind that loose clothes get while nothing moves. More would pull them out of shape.
const WIND := 10.0
# How far apart the feet of a runner have to be for it to freeze, in the fighter's own units.
const ASTRIDE := 0.9
# How high the middle of a fighter is at a scale of 1, how far in front of it a caught shot hangs, and how much
# nearer than that the hands on it are drawn, in world units.
const WAIST := 0.37
const BEFORE := 0.5
const FORE := 2.0
# How fast each pose thinks it is going, in the fighter's own units a second with y down.
const PACES := {
	Act.RUN: Vector2(10.1, 0), Act.LEAP: Vector2(8, -16), Act.FALL: Vector2(6, 14), Act.FLIP: Vector2(8, -14),
	Act.DASH: Vector2(28, 0), Act.DROP: Vector2(0, 14),
}
# The same for the legs of somebody who really runs somewhere. That's faster than they get anywhere, or it would be a stroll.
const JOG := 6.0


class Actor extends RefCounted:
	var model: FighterModel
	# What it stands on. It leaps when this changes, and otherwise moves along with it.
	var place := 0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var size := 1.0
	var act := Act.IDLE
	var side := 1.0
	# -1 hangs it upside down from its feet.
	var down := 1.0
	# How fast time runs for it.
	var tempo := 1.0
	# Where it points its weapon, y down, or zero for straight ahead.
	var aim := Vector2.ZERO
	# How far into its act it is, for a page that keeps time itself, or -1 for however long it has been at it.
	var into := -1.0
	# How long its hand has been up through the floor, or -1 for somebody who isn't in their grave.
	var rises := -1.0
	# How far the canyon lies on its back under it, up to 1. Then it turns to where it goes, and not only left and right.
	var lain := 0.0
	# Freezes it in the middle of its act, and how long it has been like that.
	var stopped := false
	var rests := 0.0
	# How much of the leap is behind it, how long it takes and how high it goes.
	var share := 1.0
	var takes := 0.4
	var high := 1.2
	var landed := INF
	var asked := false
	var leaving := false
	# What it was last posed as, for when nothing moves.
	var pose := []
	var was_down := 1.0

	func leap(spot: Vector3) -> void:
		from = model.position
		to = spot
		share = 0.0
		var far := from.distance_to(spot)
		takes = clampf(0.28 + far * 0.02, 0.32, 0.6)
		high = clampf(far * 0.25, 1.2, 4.0)

	func leave() -> void:
		leaving = true
		model.swing(INF)
		leap(Vector3(WINGS if model.position.x > 0.0 else -WINGS, 0, model.position.z))

	func play(as_act: Act, dt: float, shift: Vector2, pace: Vector2) -> void:
		if rises >= 0.0:
			model.point(model.aim, rises, down, dt)
			return
		if into >= 0.0 and as_act == act:
			model.figure.since = into - dt
		if minf(down, was_down) < 0.0:
			model.stagger(as_act, dt, shift, 0.0, down)
		else:
			model.pace = pace
			model.perform(as_act, dt, shift)
		was_down = down


var _actors: Dictionary[int, Actor] = {}


# Gets a fighter ready behind the scenes. Numbers past 3 are doubles of the same four. Whoever has become another bro is that one
# at once, a bit smaller at first, so he pops up.
func hire(id: int) -> Actor:
	if not _actors.has(id):
		_actors[id] = Actor.new()
	var actor := _actors[id]
	var old := actor.model
	if old and old.bro == FighterModel.bro_of(id % 4):
		return actor
	actor.model = FighterModel.build(id % 4, 0)
	actor.model.paint(&"fore", FORE)
	actor.model.visible = false
	add_child(actor.model)
	if old:
		actor.model.visible = old.visible
		actor.model.position = old.position
		actor.model.scale = old.scale * FRESH
		actor.model.aim = old.aim
		actor.pose = []
		old.visible = false
		old.queue_free()
	return actor


# Puts a fighter somewhere at once, so that its next leap starts there.
func take(id: int, at: Vector3, size: float) -> void:
	var actor := hire(id)
	actor.model.position = at
	actor.model.scale = Vector3.ONE * size
	actor.model.visible = true
	actor.leaving = true


# Puts one fighter in the place of another, in the middle of whatever that one is doing.
func swap(id: int, other: int) -> void:
	var goes := hire(id)
	var comes := hire(other)
	comes.model.position = goes.model.position
	comes.model.scale = goes.model.scale
	comes.model.visible = true
	comes.place = goes.place
	comes.share = 1.0
	comes.landed = INF
	comes.leaving = false
	goes.model.visible = false


# Whether a fighter is there already, so that asking for it takes no time.
func hired(id: int) -> bool:
	return _actors.has(id)


# Lets a fighter go for good. Only doubles, because everybody's first one is used all over the menus.
func dismiss(id: int) -> void:
	if _actors.has(id):
		_actors[id].model.queue_free()
		_actors.erase(id)


# Takes everyone out of the picture at once.
func clear() -> void:
	for actor: Actor in _actors.values():
		actor.model.visible = false


# Wants a fighter on a spot, "pixels" tall and facing one side. The page says so every tick for as
# long as the fighter should stay, and may change its "down", "tempo", "aim", "into", "rises", "lain" and "stopped" too, or have
# the model swing its sword.
func ask(id: int, place: int, spot: Vector3, pixels: float, act := Act.IDLE, side := 1.0) -> Actor:
	var actor := hire(id)
	var hidden := not actor.model.visible
	if hidden:
		actor.model.visible = true
		actor.model.position = Vector3(WINGS if spot.x > 0.0 else -WINGS, spot.y, spot.z)
		actor.model.scale = Vector3.ONE * pixels / PIXELS
	if hidden or actor.leaving or place != actor.place:
		actor.leap(spot)
	actor.place = place
	actor.to = spot
	actor.size = pixels / PIXELS
	actor.act = act
	actor.side = side
	actor.down = 1.0
	actor.tempo = 1.0
	actor.aim = Vector2.ZERO
	actor.into = -1.0
	actor.rises = -1.0
	actor.lain = 0.0
	actor.stopped = false
	actor.model.swing(INF)
	actor.asked = true
	actor.leaving = false
	return actor


# Where a shot hangs between the hands of whoever caught it, for a fighter this tall who stands here and faces
# this way, y down. In a dash the open hand is in the same place.
static func hands(spot: Vector3, pixels: float, way: Vector2) -> Vector3:
	var middle := Vector3(way.x, -way.y, 0) * Physique.CAUGHT + Vector3(0, WAIST, 0)
	return spot + middle * pixels / PIXELS + Vector3(0, 0, BEFORE)


# Somebody's sword without anybody holding it. It points along its own x.
static func loose(id: int) -> Node3D:
	var sword := Hilts.build(Roster.LIST[maxi(0, FighterModel.bro_of(id))].hilt)
	var light := Hilts.beam(Roster.INKS[id])
	light.transform = Hilts.mouth()
	sword.add_child(light)
	return sword


# Puts one there by its middle, for somebody this many pixels tall. The angle has y up, like the rest of the stage.
static func lay(sword: Node3D, middle: Vector3, angle: float, pixels: float) -> void:
	var big := pixels / PIXELS
	var along := Vector2.from_angle(angle) * Hilts.MIDDLE * big
	sword.visible = true
	sword.position = middle - Vector3(along.x, along.y, 0)
	sword.rotation.z = angle
	sword.scale = Vector3.ONE * big


# Whether a fighter has arrived where it was asked to stand.
func there(id: int) -> bool:
	return _actors.has(id) and _actors[id].share >= 1.0


# How far a fighter still is from where it was asked to stand, while it leaps there from another place.
func short(id: int) -> Vector3:
	if there(id) or not _actors.has(id) or absf(_actors[id].from.x) >= WINGS:
		return Vector3.ZERO
	return _actors[id].model.position - _actors[id].to


func tick(dt: float, still: bool) -> void:
	for actor: Actor in _actors.values():
		if actor.model.visible:
			if not actor.asked and not actor.leaving:
				actor.leave()
			actor.asked = false
			_move(actor, maxf(dt, 0.0001), still)


func _move(actor: Actor, dt: float, still: bool) -> void:
	var model := actor.model
	var before := model.position
	actor.share = 1.0 if still else minf(1.0, actor.share + dt / actor.takes)
	if actor.share >= 1.0 and actor.leaving:
		model.visible = false
		return
	var act := actor.act
	var side := actor.side
	if actor.share < 1.0:
		var t := actor.share
		model.position = actor.from.lerp(actor.to, t) + Vector3.UP * actor.high * 4.0 * t * (1.0 - t)
		act = Act.LEAP if t < 0.5 else Act.FALL
		side = 1.0 if actor.to.x >= actor.from.x else -1.0
		actor.down = 1.0
		actor.landed = 0.0
	else:
		model.position = actor.to
		if actor.landed < LANDING and not still:
			act = Act.LAND
			model.figure.thud = 0.6
		actor.landed += dt
	var size := actor.size if still else move_toward(model.scale.x, actor.size, dt * 12.0)
	model.scale = Vector3.ONE * size
	model.aim = actor.aim if actor.aim and actor.share >= 1.0 else Vector2(side, 0)
	if actor.lain > 0.0 and model.lain <= 0.0:
		# It turns from wherever it's looking now.
		model._front = model.aim.angle()
	model.lain = actor.lain
	var pace: Vector2 = PACES.get(act, Vector2.ZERO) * Vector2(side, 1)
	if act == Act.DASH:
		pace = model.aim * pace.length()
	if still:
		# Let it settle into the pose once, and leave it there.
		var pose := [act, side, actor.down, actor.rises >= 0.0, model.figure.armed, model.swipe, actor.lain, actor.aim]
		if pose != actor.pose:
			var turned := actor.pose and pose.slice(0, -1) == actor.pose.slice(0, -1)
			actor.pose = pose
			for i: int in 4 if turned else 24:
				actor.play(act, 0.03, pace.limit_length(WIND) * 0.03, pace)
		return
	actor.pose = []
	if not actor.stopped or act != actor.act:
		actor.rests = 0.0
	elif act != Act.DASH and actor.rests < SETTLING or (act == Act.RUN and absf(model.figure.dials[Physique.NEAR_X] - model.figure.dials[Physique.FAR_X]) < ASTRIDE):
		actor.rests += dt
	else:
		return
	dt *= actor.tempo
	var moved := (model.position - before) / size
	var shift := Vector2(moved.x, -moved.y)
	if actor.lain > 0.0:
		# There a pace goes over the ground, with down towards us.
		shift = Vector2(moved.x, moved.z)
		pace = shift / dt
		if act == Act.RUN and shift:
			pace = pace.normalized() * JOG
			shift = pace * dt
			model.aim = pace.normalized()
		model.risen = moved.y
		model.rises = moved.y / dt
	elif actor.share < 1.0:
		pace = shift / dt
	elif act == Act.RUN or act == Act.DASH:
		# It runs on the spot, so its loose clothes have to be told how fast it goes.
		shift += (pace.limit_length(WIND) if actor.stopped else pace) * dt
	actor.play(act, dt, shift, pace)
