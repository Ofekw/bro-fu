## Lets a computer player see everyone else a moment late. While it makes up its mind they're all where they were then, moved on
## by as much as it can guess. It always knows exactly what it's doing itself.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")
const TICK := 1.0 / 60
# How much higher or lower the ground can be a few steps on for somebody who runs.
const LIFT := 8.0
const DROP := 24.0

var _late: int
var _wait: float
# The last few looks at everyone and every sword, oldest first.
var _looks: Dictionary[RefCounted, Array] = {}
# Whoever isn't shown as they are right now, and how they really are.
var _changed: Array[RefCounted] = []
var _real: Array[Look] = []
# What the canyon was like at the last look. Once that has changed, older looks are no use.
var _ground: Arena.Ground
var _lies := false
var _down := 1.0


class Look:
	func take(_what: RefCounted) -> void:
		pass

	func give(_what: RefCounted) -> void:
		pass


class FighterLook extends Look:
	var pos: Vector2
	var velocity: Vector2
	var ground: Arena.Platform
	var height: float
	var rising: float
	var daze: float
	var protection: float
	var dash: float
	var recharge: float
	var windup: float
	var lunge: float
	var hang: float
	var diving: bool
	var gripping: bool
	var shove: float
	var push: Vector2

	func take(what: RefCounted) -> void:
		var who: Fighter = what
		pos = who.pos
		velocity = who.velocity
		ground = who.ground
		height = who.height
		rising = who.rising
		daze = who.daze
		protection = who.protection
		dash = who.dash
		recharge = who.recharge
		windup = who.windup
		lunge = who.lunge
		hang = who.hang
		diving = who.diving
		gripping = who.gripping
		shove = who._shove
		push = who._cast_step

	func give(what: RefCounted) -> void:
		var who: Fighter = what
		who.pos = pos
		who.velocity = velocity
		who.ground = ground
		who.height = height
		who.rising = rising
		who.daze = daze
		who.protection = protection
		who.dash = dash
		who.recharge = recharge
		who.windup = windup
		who.lunge = lunge
		who.hang = hang
		who.diving = diving
		who.gripping = gripping
		who._shove = shove
		who._cast_step = push


class SwordLook extends Look:
	var state: Sword.State
	var age: float
	var rest: float
	var pos: Vector2
	var last: Vector2
	var way: Vector2
	var velocity: Vector2
	var hot: bool
	var by: int
	var over: float
	var rising: float
	var level: float
	var whirl: float
	var beam: float
	var turn: int
	var dark: bool

	func take(what: RefCounted) -> void:
		var sword: Sword = what
		state = sword.state
		age = sword.age
		rest = sword.rest
		pos = sword.pos
		last = sword.last
		way = sword.way
		velocity = sword.velocity
		hot = sword.hot
		by = sword.by
		over = sword.over
		rising = sword.rising
		level = sword.level
		whirl = sword.whirl
		beam = sword.beam
		turn = sword.turn
		dark = sword.dark

	func give(what: RefCounted) -> void:
		var sword: Sword = what
		sword.state = state
		sword.age = age
		sword.rest = rest
		sword.pos = pos
		sword.last = last
		sword.way = way
		sword.velocity = velocity
		sword.hot = hot
		sword.by = by
		sword.over = over
		sword.rising = rising
		sword.level = level
		sword.whirl = whirl
		sword.beam = beam
		sword.turn = turn
		sword.dark = dark


## [param late] is in ticks, and [param guess] is the share of that they can make up for.
func _init(late: int, guess: float) -> void:
	_late = late
	_wait = late * TICK * guess


## Show everyone but [param body] the way they looked a moment ago, until [method close].
func open(game: Series, body: Fighter) -> void:
	var stage := game.arena
	if stage.turn or _ground != stage.ground or _lies != stage.lies or _down != stage.down:
		_ground = stage.ground
		_lies = stage.lies
		_down = stage.down
		_looks.clear()
	if stage.turn:
		return
	var kept: Dictionary[RefCounted, Array] = {}
	for who: Fighter in game.fighters:
		if who != body and who.hp > 0 and _look_back(who, kept):
			_carry_on(who, _wait)
	for sword: Sword in game.swords:
		if sword.owner != body.id and _look_back(sword, kept):
			_fly_on(sword, _wait)
	_looks = kept


## Everyone is where they really are again.
func close() -> void:
	for i: int in _changed.size():
		_real[i].give(_changed[i])
	_changed.clear()
	_real.clear()


# Take another look and show them the way they looked a while ago. False if we haven't known them for that long.
func _look_back(what: RefCounted, kept: Dictionary[RefCounted, Array]) -> bool:
	var looks: Array = _looks.get(what, [])
	var now: Look
	if looks.size() > _late:
		now = looks.pop_front()
	elif what is Sword:
		now = SwordLook.new()
	else:
		now = FighterLook.new()
	now.take(what)
	looks.append(now)
	kept[what] = looks
	if looks.size() <= _late:
		return false
	_changed.append(what)
	_real.append(now)
	var oldest: Look = looks[0]
	oldest.give(what)
	return true


# Where they'd be by now if they'd gone on like that.
func _carry_on(who: Fighter, wait: float) -> void:
	var stage := who.stage
	var fast := minf(who.dash, wait)
	var slow := wait - fast
	var speed := who.velocity.limit_length(Fighter.SPEED) if fast > 0.0 else who.velocity
	var way := who.velocity * fast + speed * slow + _fades(Vector2(who._shove, 0), wait) + _fades(who._cast_step, wait)
	who.dash -= fast
	who.recharge = maxf(0.0, who.recharge - wait)
	who.daze = maxf(0.0, who.daze - wait)
	who.protection = maxf(0.0, who.protection - wait)
	who._shove = move_toward(who._shove, 0.0, Fighter.IMPULSE_DECAY * wait)
	who._cast_step = who._cast_step.move_toward(Vector2.ZERO, Fighter.IMPULSE_DECAY * wait)
	who.velocity = speed
	if who.hang > wait:
		return
	var feet := Vector2(0, Fighter.HALF_HEIGHT * who.down)
	if who.tow:
		# Nothing turns them, and they don't fall either.
		who.pos = stage.wrap_point(who.center() + way) + feet
		return
	if stage.lies:
		var spot := who.center() + way
		if who.ground and not Slopes.sunk(who):
			# Nobody means to run into a pit.
			spot = stage.relief.beside(spot, Slopes.LIP)
		spot = stage.wrap_point(spot)
		var under := stage.relief.under(spot)
		var high := who.height + (who.rising - 0.5 * Fighter.GRAVITY * wait) * wait
		if who.ground or high <= under:
			who.height = under
			who.ground = who.ground if who.ground else who._perch
		else:
			who.height = high
			who.rising -= Fighter.GRAVITY * wait
		who.pos = spot + feet
		return
	if who.ground:
		way.x = stage.ground.reach_x(who.box(Vector2(0, -LIFT * who.down)), way.x)
		var room := who.room_below(LIFT + DROP, Vector2(way.x, -LIFT * who.down))
		way.y = (room - LIFT) * who.down if room < LIFT + DROP else 0.0
		if room >= LIFT + DROP:
			who.ground = null
	else:
		# On a wall they go on sliding just as fast.
		var pull := 0.0 if who.gripping else Fighter.GRAVITY * stage.gravity * who.down
		way.y += 0.5 * pull * slow * slow
		who.velocity.y += pull * slow
		way.x = stage.ground.reach_x(who.box(), way.x)
		var fall := way.y * who.down
		if fall > 0.0:
			var room := who.room_below(fall, Vector2(way.x, 0))
			if room < fall:
				who.ground = who._perch
				who.velocity.y = 0.0
			way.y = room * who.down
		else:
			way.y = stage.ground.reach_y(who.box(Vector2(way.x, 0)), way.y)
	who.pos = stage.wrap_point(who.center() + way) + feet


func _fly_on(sword: Sword, wait: float) -> void:
	sword.rest = maxf(0.0, sword.rest - wait)
	if sword.state == Sword.State.SLASH:
		sword.age += wait * sword.pace
		if sword.age >= Sword.SLASH_TIME:
			sword.state = Sword.State.HAND
	if not sword.hot:
		return
	var stage := sword.stage
	var way := sword.velocity * wait
	if stage.rules.arc and not stage.lies and not sword.called:
		var pull := Vector2(0, stage.down * Sword.PULL * stage.gravity * wait)
		way += pull * 0.5 * wait
		sword.velocity += pull
	way *= minf(1.0, stage.shot_cover(sword.pos, way, 2.0, false, false, sword.level if stage.lies else -INF).fraction)
	sword.pos = stage.wrap_point(sword.pos + way)
	sword.age += wait


# How far a push takes somebody that fades the way they all do.
func _fades(push: Vector2, wait: float) -> Vector2:
	var time := minf(wait, push.length() / Fighter.IMPULSE_DECAY)
	return push.normalized() * (push.length() - 0.5 * Fighter.IMPULSE_DECAY * time) * time
