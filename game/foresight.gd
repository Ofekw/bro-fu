## Where a fighter will be over the next moments if they go on holding the buttons they hold now. It's only a guess: it
## goes in strides instead of ticks, and leaves out recoil, lifts and whoever is in the way.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const BEAT := 0.05
const TICK := 1.0 / 60

## The middle of the body now, and after every beat from now on. They can run on past the edge of the map. If a door or
## a launch pad is about to take them somewhere else altogether, there's only the first.
var spots := PackedVector2Array()
## How much longer they're in a dash.
var dashing := 0.0

var _body: Fighter
var _rock: Arena.Ground
# How far they've got from where they are now. In the speeds, down is whichever way they fall.
var _made := Vector2.ZERO
var _speed := 0.0
var _gust := 0.0
var _fall := 0.0
var _weight := 0.0
var _stands := false
# Whether they'd hold on to a wall they run into.
var _grips := false


func _init(body: Fighter, seat: Controls.Seat, seconds: float) -> void:
	_body = body
	_rock = body.stage.ground
	_speed = body.velocity.x if body.thrown else clampf(body.velocity.x, -430.0, 430.0)
	_gust = body.gust()
	_fall = body.velocity.y * body.down
	_weight = Fighter.GRAVITY * body.stage.gravity
	_stands = body.ground != null
	dashing = body.dash
	spots.append(body.center())
	var rules := body.stage.rules
	var axis := seat.move_axis()
	var way := Vector2(body.dash_way.x, body.dash_way.y * body.down)
	var knee := body.knee
	var curl := body.hang
	var dives := body.diving
	var glide := body.coast
	# How much longer the jump off a wall carries them away from it.
	var lock := 0.0 if seat.pressed & (Controls.LEFT | Controls.RIGHT) or (axis and signf(axis) != body._kick_axis) else body._kick_lock
	var leaps := seat.pressed & Controls.DODGE and body.recharge <= 0.0 and knee <= 0.0 and not body.undead
	# About to fire or catch something, they hang still. Out of a pose, a dash is the only way. A zombie rears up before
	# it pounces.
	var still := body.firing or body.catching > 0.0 or (body.posing and not leaps) or (body.undead and body.windup > 0.0 and _stands)
	if still:
		pass
	elif leaps:
		way = _heading(seat)
		dashing = Fighter.DASH_WINDOW
		curl = 0.0
		dives = false
		_gust = 0.0
	elif seat.pressed & Controls.JUMP and dashing <= 0.0 and knee <= 0.0:
		if _stands and body.stage.station_at(body.pos, body.stage.pods) >= 0:
			return
		var kick := body.hold(axis)
		if not kick and body.wall * axis < 0.0 and (_fall >= 0.0 or body.rebounds()):
			kick = body.wall
		if _stands or kick or body.air_jump:
			_fall = -Fighter.JUMP_SPEED * (1.0 if _stands or kick else 0.88)
			if kick:
				_speed = 425.0 * kick
				lock = Fighter.KICK_LOCK
			_stands = false
			curl = 0.0
			dives = false
	elif seat.pressed & Controls.DROP and knee <= 0.0:
		if _stands:
			if not body.door_locked and body.stage.station_at(body.pos, body.stage.doors) >= 0:
				return
			if _rock.reach_y(_body.box(), _body.down) == _body.down:
				_leave_floor(Fighter.LIP + 1)
				_fall = 190.0
		elif rules.boots and dashing <= 0.0 and not body.busy and not body.undead and body.room_below(Fighter.DIVE_ROOM) >= Fighter.DIVE_ROOM:
			curl = Fighter.CURL_TIME
			dives = true
	if _fall < -340.0 and not seat.held & Controls.JUMP and not body.thrown and not body.flung and dashing <= 0.0 and lock <= 0.0:
		_fall = -340.0
	var run := Fighter.SPEED * (0.54 if body.frost > 0.0 else 1.32 if body.haste > 0.0 else 1.0) \
			* (Fighter.SHAMBLE if body.undead else Fighter.LADEN if body.laden else 1.0)
	if body.stage.world == Arena.Rules.World.RUSH:
		run = minf(430.0, run * 1.3)
	var dash := dashing
	for beat: int in ceili(seconds / BEAT):
		var left := BEAT
		_grips = false
		if still:
			left = 0.0
		elif dash > 0.0:
			var part := minf(dash, left)
			dash -= part
			left -= part
			_move(way * Fighter.DASH_SPEED * part)
			if dash <= 0.0:
				_speed = signf(way.x) * minf(absf(way.x) * Fighter.DASH_SPEED, 430.0)
				_fall = clampf(way.y * Fighter.DASH_SPEED, -Fighter.DASH_RISE, Fighter.DASH_FALL)
				glide = Fighter.COAST_TIME if way.x and rules.flow else 0.0
		elif curl > 0.0:
			var part := minf(curl, left)
			curl -= part
			left -= part
			_fall = 0.0
			if dives:
				_move(Vector2(_drift(0.0, Fighter.CURL_BRAKE, part), 0))
			elif curl <= 0.0:
				_fall = -Fighter.JUMP_SPEED * Fighter.SPRING
		if left <= 0.0:
			pass
		elif dives:
			_move(Vector2(0, Fighter.DIVE_SPEED * left))
			if _stands:
				dives = false
				knee = Fighter.KNEE_TIME
		else:
			var push := axis if knee <= 0.0 and lock <= 0.0 else 0.0
			knee = maxf(0.0, knee - left) if _stands else 0.0
			if _speed * push < 0 and not body.undead:
				_speed = 0.0
				glide = 0.0
			var pull := 620.0 if _speed * push > run else 6300.0 if _stands else 3650.0
			var flies := lock > 0.0 or (body.thrown and not _stands and (not push or body.undead))
			lock -= left
			var across := _speed * left if flies else _drift(push * run, pull, left)
			if glide > 0.0:
				var rest := 470.0 * pow(maxf(0.0, glide - left * 0.5) / Fighter.COAST_TIME, 1.5) * left
				glide -= left
				if rest > absf(across):
					across = signf(way.x if way.x else _speed) * rest
			if _gust:
				var gust := _gust
				_gust = move_toward(_gust, 0.0, (Fighter.IMPULSE_DECAY if _stands else Fighter.DRAG) * left)
				across += (gust + _gust) * 0.5 * left
			var before := _fall
			_fall = minf(920.0, _fall + _weight * left)
			_grips = rules.climb and push and before >= 0.0 and not _stands
			# All through a tick they fall as fast as they do by its end, so it's a little more than the average.
			_move(Vector2(across, minf(920.0, (before + _fall + _weight * TICK) * 0.5) * left))
		spots.append(spots[0] + _made)


## Where the middle of the body will be this many seconds from now.
func at(time: float) -> Vector2:
	var beat := mini(int(time / BEAT), spots.size() - 1)
	return spots[beat].lerp(spots[mini(beat + 1, spots.size() - 1)], fposmod(time / BEAT, 1.0))


# Which way a dash goes from here. The rock they're on or beside turns it.
func _heading(seat: Controls.Seat) -> Vector2:
	var wall := 0.0 if _stands else _body.wall
	var facing := signf(seat.move_axis()) if seat.move_axis() else _body.facing
	if wall * facing < 0:
		facing = wall
	var way := seat.heading() if _body.stage.rules.dash_ways else Vector2.ZERO
	if not way:
		return Vector2(facing, 0)
	if _stands and way.y > 0 and _rock.reach_y(_body.box(), _body.down) != _body.down:
		return Vector2(signf(way.x) if way.x else facing, 0)
	if wall * way.x < 0:
		return Vector2(0, signf(way.y)) if way.y else Vector2(wall, 0)
	if way.y:
		_leave_floor(Fighter.LIP + 1 if way.y > 0 and _stands else 0.0)
	return way


# Off the floor they're on, and this far through it.
func _leave_floor(depth: float) -> void:
	_stands = false
	_made.y += depth * _body.down


# How far they get to the side while their speed goes towards this one.
func _drift(goal: float, pull: float, time: float) -> float:
	var before := _speed
	_speed = move_toward(_speed, goal, pull * time)
	return (before + _speed) * 0.5 * time


# As far that way as the rock lets them. They step over anything low, but not on their way up, and once they're on a
# floor they follow it.
func _move(way: Vector2) -> void:
	var down := _body.down
	var lip := Fighter.STEP if _stands else Fighter.LIP if way.y >= 0 else 0.0
	var body := _body.box(_made)
	body.size.y -= lip
	if down < 0:
		body.position.y += lip
	var across := _rock.reach_x(body, way.x)
	_made.x += across
	if across != way.x:
		_speed = 0.0
		if _gust * way.x > 0:
			_gust *= -Fighter.REBOUND
		if _grips:
			# They slide down it from now on, but it takes a moment to brake a fast fall.
			_fall = minf(_fall, maxf(Fighter.SLIDE, _fall - Fighter.BRAKE * BEAT))
			way.y = minf(way.y, _fall * BEAT)
	if way.y < 0 and not _stands:
		var rise := _rock.reach_y(_body.box(_made), way.y * down)
		if rise != way.y * down:
			_fall = 0.0
		_made.y += rise
		return
	var drop := lip if _stands else way.y
	# Rounding alone mustn't count as a floor.
	var room := _body.room_below(lip + drop, _made - Vector2(0, lip * down)) - lip
	if room < drop - 0.01:
		_made.y += room * down
		_fall = 0.0
		_stands = true
	elif _stands:
		# They've been falling since the tick in which the floor ended, somewhere in this stride.
		var share := 0.0
		for part: float in [0.5, 0.25, 0.125, 0.0625]:
			if _body.room_below(lip + drop, _made - Vector2(across * (share + part), lip * down)) >= lip + drop:
				share += part
		var time := BEAT * share + TICK * 0.5
		_stands = false
		_fall = _weight * time
		_made.y += (_fall + _weight * TICK) * 0.5 * time * down
	else:
		_made.y += drop * down
