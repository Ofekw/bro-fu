extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")

var arena := Arena.new(70, 4)
var seat := Controls.Seat.new(0)
var body: Fighter
var failures := 0


func _initialize() -> void:
	_wrap()
	_held_wall()
	_chord()
	_dash_jump()
	_fresh_direction()
	_rail_reach()
	_floor_escape()
	var coast := _exit_travel(false)
	var carry := _exit_travel(true)
	if coast >= carry:
		_fail("Three frames out of dash: neutral %.1f px must travel less than forward %.1f px" % [coast, carry])
	quit(failures)


func _wrap() -> void:
	for direction: int in [-1, 1]:
		for dodge: bool in [false, true]:
			var x := 1278 if direction > 0 else 2
			body = Fighter.new(0, 0, Vector2(x, Arena.FLOOR_Y), arena)
			seat = Controls.Seat.new()
			seat.button(Controls.RIGHT if direction > 0 else Controls.LEFT, true)
			seat.button(Controls.DODGE, dodge)
			_step(6)
			var carried := body.pos.x if direction > 0 else Arena.WIDTH - body.pos.x
			if carried < (72 if dodge else 22) or carried > 75 or not body.ground or body.wall:
				_fail("Run/dash through the edge must land on the opposite walk without a wall: %s" % body.pos)
			if body.velocity.x * direction < (750 if dodge else 320):
				_fail("A seam cannot cancel horizontal momentum")
	body = Fighter.new(1, 1, Vector2(320, 670), arena)
	seat = Controls.Seat.new()
	body.velocity.y = 792
	_step(5)
	if body.ground or body.pos.y > 160 or body.velocity.y < 792:
		_fail("An open bottom gap must carry a fall back through the sky")
	body = Fighter.new(1, 1, Vector2(320, 108), arena)
	seat.button(Controls.JUMP, true)
	if _step(1) != Fighter.Move.FLIP or body.pos.y < 690 or body.velocity.y > -670 or body.air_jump:
		_fail("An upward wrap should keep the jump, not award another one")


func _face(away: int) -> Vector2:
	return arena.rails[0 if away > 0 else 1] + Vector2(away * Arena.RAIL_REACH, 0)


func _held_wall() -> void:
	body = Fighter.new(0, 0, _face(1) + Vector2(18, 0), arena)
	seat = Controls.Seat.new()
	seat.button(Controls.LEFT, true)
	seat.button(Controls.JUMP, true)
	_step(2)
	seat.button(Controls.JUMP, false)
	_step(5)
	seat.button(Controls.JUMP, true)
	if _step(1) != Fighter.Move.KICK or body.velocity.x <= 0 or body.velocity.y >= 0:
		_fail("Jumping at the wall should kick away and up")
	seat.button(Controls.DODGE, true)
	var start := body.pos
	if _step(1) != Fighter.Move.DASH:
		_fail("A dash can immediately follow a wall kick")
	_step(12)
	if body.pos.x - start.x < 114:
		_fail("Air dash must carry the kick away even with the wall direction held")
	seat.button(Controls.DODGE, false)
	_step(2)
	seat.button(Controls.DODGE, true)
	if _step(1) == Fighter.Move.DASH or body.velocity.x >= 0:
		_fail("Steering must return before another dash is allowed")


func _chord() -> void:
	var start := _face(1) - Vector2(0, 28)
	body = Fighter.new(0, 0, start, arena)
	seat = Controls.Seat.new()
	seat.button(Controls.LEFT, true)
	seat.button(Controls.JUMP, true)
	seat.button(Controls.DODGE, true)
	if _step(1) != Fighter.Move.DASH:
		_fail("Wall recovery chord must start absorbing immediately")
	_step(10)
	if body.pos.x < start.x + 90 or body.pos.y > start.y - 45:
		_fail("Wall chord needs outward and upward travel; ended at " + str(body.pos))
	if _step(1) == Fighter.Move.FLIP or not body.air_jump:
		_fail("A wall chord must not spend a second jump on exit")


func _dash_jump() -> void:
	for airborne: bool in [false, true]:
		for held: bool in [false, true]:
			for lead: int in 4:
				var start := Vector2(300, 610) if airborne else Vector2(540, Arena.FLOOR_Y)
				body = Fighter.new(0, 0, start, arena)
				seat = Controls.Seat.new()
				seat.button(Controls.DODGE, true)
				_step(lead)
				seat.button(Controls.JUMP, true)
				_step(1)
				seat.button(Controls.JUMP, held)
				_step(10 - lead)
				if body.dash <= 0 or body.pos.y != start.y:
					_fail("Queuing Jump must not cut a dash short")
				var exit := _step(1)
				if exit != (Fighter.Move.FLIP if airborne else Fighter.Move.JUMP):
					_fail("Lost Jump at dash +%d, airborne=%s held=%s" % [lead, airborne, held])
				_step(6)
				var rise := start.y - body.pos.y
				if (held and rise < 60) or (not held and (rise < 10 or rise > 35)):
					_fail("Jump height at dash exit must reflect tap versus hold")

	body = Fighter.new(0, 0, Vector2(540, Arena.FLOOR_Y - 4), arena)
	body.air_jump = false
	seat = Controls.Seat.new()
	seat.button(Controls.DODGE, true)
	seat.button(Controls.JUMP, true)
	for tick: int in 24:
		if _step(1) in [Fighter.Move.JUMP, Fighter.Move.FLIP]:
			_fail("A spent air jump must not replay on landing after a dash")
			return
	if body.ground != arena.floor_panel:
		_fail("Expected a landing after the spent air jump")


func _fresh_direction() -> void:
	body = Fighter.new(0, 0, _face(1) - Vector2(0, 26), arena)
	seat = Controls.Seat.new()
	seat.button(Controls.JUMP, true)
	_step(2)
	seat.button(Controls.LEFT, true)
	seat.button(Controls.DODGE, true)
	var before := body.pos.x
	if _step(1) != Fighter.Move.DASH or body.pos.x >= before:
		_fail("Fresh direction at kick +2 must reverse a dash")


func _rail_reach() -> void:
	arena = Arena.new(209566, 4)
	for away: int in [1, -1]:
		var rail := _face(away)
		for gap: int in [3, 6]:
			for dash: bool in [false, true]:
				var start := rail + Vector2(away * gap, -40)
				body = Fighter.new(0, 0, start, arena)
				seat = Controls.Seat.new()
				seat.button(Controls.JUMP, true)
				seat.button(Controls.DODGE, dash)
				var action := _step(1)
				_step(9)
				if action != (Fighter.Move.DASH if dash else Fighter.Move.KICK) or body.pos.y > start.y - 50 or (body.pos.x - start.x) * away < 55:
					_fail("Missing near-rail recovery from %s, chord %s" % [start, dash])
		for gap: int in [3, 7]:
			body = Fighter.new(0, 0, rail + Vector2(away * gap, -40), arena)
			seat = Controls.Seat.new()
			seat.button(Controls.RIGHT if away > 0 else Controls.LEFT, gap == 3)
			seat.button(Controls.JUMP, true)
			if _step(1) != Fighter.Move.FLIP:
				_fail("Steering away or being out of reach must retain the normal air jump")
		body = Fighter.new(0, 0, rail + Vector2(away * 5, -40), arena)
		seat = Controls.Seat.new()
		body.velocity.y = 300
		seat.button(Controls.LEFT if away > 0 else Controls.RIGHT, true)
		_step(1)
		if body.wall != 0.0 or body.velocity.y < 300:
			_fail("Kick tolerance must not widen the wall or catch a falling fighter")
		body = Fighter.new(0, 0, rail + Vector2(away * 3, 0), arena)
		seat = Controls.Seat.new()
		seat.button(Controls.JUMP, true)
		if _step(1) != Fighter.Move.JUMP:
			_fail("A grounded jump by the rail must be a normal jump")


func _floor_escape() -> void:
	for away: int in [-1, 1]:
		var rail := _face(away)
		for gap: int in [0, 3, 6, 7]:
			for toward: bool in [true, false]:
				var start := rail + Vector2(gap * away, 0)
				body = Fighter.new(0, 0, start, arena)
				seat = Controls.Seat.new()
				seat.button(Controls.LEFT if (away > 0) == toward else Controls.RIGHT, true)
				seat.button(Controls.JUMP, true)
				seat.button(Controls.DODGE, true)
				var action := _step(1)
				_step(9)
				var escaped := body.pos.y < start.y - 50 and (body.pos.x - start.x) * away > 90
				if action != Fighter.Move.DASH or escaped != (gap <= 6 and toward):
					_fail("Wrong floor escape at x%d, toward=%s, ended %s" % [start.x, toward, body.pos])
				if not toward and (body.pos.x - start.x) * away < 120:
					_fail("Steering away must keep a full horizontal dash")
				if escaped and (_step(2) == Fighter.Move.FLIP or not body.air_jump):
					_fail("Floor escape must not repeat the jump on exit")


func _exit_travel(forward: bool) -> float:
	body = Fighter.new(0, 0, Vector2(510, 180), arena)
	seat = Controls.Seat.new()
	seat.button(Controls.RIGHT, forward)
	seat.button(Controls.DODGE, true)
	_step(11)
	var before := body.pos.x
	_step(3)
	return body.pos.x - before


func _step(ticks: int) -> Fighter.Move:
	var action := Fighter.Move.NONE
	for tick: int in ticks:
		arena.advance(1.0 / 60)
		action = body.advance(1.0 / 60, seat, arena)
		seat.pressed = 0
	return action


func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
