extends RefCounted

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")

const WINDOW := Vector2(Arena.WIDTH, Arena.HEIGHT)
const CENTER := WINDOW * 0.5 + Vector2(0, Arena.TOP)
const OVERVIEW := 1.0 / Arena.WIDE_FACTOR
const FLOOR_ZOOM := 0.60
const REST := Vector2(96, 86)
const MARGIN := Vector2(60, 48)

var _focus := Vector2.INF
var _speed := Vector2.ZERO
var _zoom := OVERVIEW
var _hold := 0.0
var _living := 0


func _lead(body: Fighter, arena: Arena) -> Vector2:
	var lead := body.estimated_travel(0.30, 1050)
	if lead.y * body.down < 0:
		var rise := body.velocity.y * body.velocity.y / (2.0 * Fighter.GRAVITY * arena.gravity)
		lead.y = -body.down * minf(absf(lead.y), rise)
	elif lead.y:
		# Ignore a fall that ends on a roof or the vertical lift. Glass
		# and express cars can move out from under the landing.
		for roof: Arena.Platform in arena.platforms:
			if roof.kind != Arena.Kind.ROOF and roof != arena.lift:
				continue
			if not body.overlaps_x(roof) or not body.overlaps_x(roof, lead.x):
				continue
			var gap := roof.surface(body.down) - body.pos.y
			if gap * body.down >= 0 and absf(gap) < absf(lead.y):
				lead.y = gap
	return lead


func _edge_limit(ahead: Rect2, low: Vector2, high: Vector2, down: float) -> float:
	var start := ahead.position - low
	var end := high - ahead.end
	# From rest a dash covers its first 165 px in just eleven ticks.
	var side := clampf((minf(start.x, end.x) - 20) / 320, 0, 1)
	var limit := lerpf(OVERVIEW, 1.0, side * side)
	var rise := start.y if down > 0 else end.y
	var fall := end.y if down > 0 else start.y
	limit = minf(limit, lerpf(OVERVIEW, 1.0, clampf((rise - 64) / 256, 0, 1)))
	# Even a heavy-gravity Drop from the floor gives nine ticks to pull
	# back. A free fall from higher up needs the full 392 px of runway.
	var floor_limit := lerpf(OVERVIEW, FLOOR_ZOOM, clampf(fall / 60, 0, 1))
	var runway := lerpf(OVERVIEW, 1.0, clampf((fall - 136) / 256, 0, 1))
	return minf(limit, maxf(floor_limit, runway))


func advance(dt: float, arena: Arena, fighters: Array[Fighter]) -> void:
	var low := Vector2(0, Arena.TOP)
	var high := Vector2(arena.width, arena.bottom)
	var near := high
	var far := low
	var ahead := Rect2()
	var count := 0
	var returning := false
	for body: Fighter in fighters:
		if not body.hp:
			returning = returning or (body.return_in > 0 and body.return_in <= 0.85)
			continue
		var p := body.center()
		# Physical edges matter here, even when the shortest shot wraps.
		near = near.min(p)
		far = far.max(p)
		if not count:
			ahead = Rect2(p, Vector2.ZERO)
		count += 1
		var lead := _lead(body, arena)
		ahead = ahead.expand(p).expand(p + lead)
		for i: int in arena.doors.size():
			var door := arena.face(arena.doors[i])
			if body.pos.distance_to(door) < 240 or (body.pos + lead).distance_to(door) < 218:
				ahead = ahead.expand(arena.doors[1 - i])
	if not count and not returning:
		_speed = Vector2.ZERO
		_focus = arena.view.affine_inverse() * CENTER
		return
	if returning:
		if not count:
			near = _focus
			far = _focus
			ahead = Rect2(_focus, Vector2.ZERO)
		for spawn: Vector2 in arena.spawns + arena.reserve_spawns:
			ahead = ahead.expand(arena.face(spawn) - Vector2(0, Fighter.HALF_HEIGHT * arena.down))
	if count < _living:
		_hold = 0.45
	_living = count

	var span := ahead.size.max(Vector2.ONE)
	var target := clampf(minf(960 / span.x, 410 / span.y), OVERVIEW, _edge_limit(ahead, low, high, arena.down))
	_hold = maxf(0.0, _hold - dt)
	if target < _zoom or target == OVERVIEW:
		_hold = 0.32
		var rate := _zoom * 1.3
		if target > OVERVIEW:
			rate = minf(rate, 0.12 + (_zoom - target) * 9)
		_zoom = move_toward(_zoom, target, rate * dt)
	elif not returning and not _hold and (target > _zoom + 0.035 or target == 1.0 or target == FLOOR_ZOOM):
		_zoom = move_toward(_zoom, target, minf(0.32, 0.04 + (target - _zoom) * 2.4) * dt)

	# Never trade a pilot for smoothness. Only constrain the eased camera
	# when a real body, rather than a predicted landing, needs the room.
	var fit := (WINDOW - MARGIN * 2) / (far - near).max(Vector2.ONE)
	_zoom = minf(_zoom, maxf(OVERVIEW, minf(fit.x, fit.y)))
	var half := WINDOW * (0.5 / _zoom)
	var middle := (near + far) * 0.5
	if not _focus.is_finite():
		_focus = middle
	var safe := (half - (far - near) * 0.5 - MARGIN).max(Vector2.ZERO)
	var slack := REST.min(safe)
	var goal := _focus.clamp(middle - slack, middle + slack)
	# Start panning for a door or return before the tighter crop needs it.
	var room := (WINDOW * (0.5 / target) - ahead.size * 0.5 - MARGIN * 1.7).max(Vector2.ZERO)
	goal = goal.clamp(ahead.get_center() - room, ahead.get_center() + room)
	var speed := ((goal - _focus) * 5.0).limit_length(780)
	_speed = _speed.lerp(speed, 1.0 - exp(-18.0 * dt))
	_focus = (_focus + _speed * dt).clamp(middle - safe, middle + safe)
	var center := _focus.clamp(low + half, high - half)
	arena.view = Transform2D(0, Vector2.ONE * _zoom, 0, (CENTER - center * _zoom).round())
