extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")

var arena := Arena.new(70, 4)
var seat := Controls.Seat.new(0)
var body := Fighter.new(0, 0, Vector2(Arena.WALL + 28, Arena.FLOOR_Y), arena)
var failures := 0


func _initialize() -> void:
	_held_wall()
	_chord()
	_fresh_direction()
	var coast := _exit_travel(false)
	var carry := _exit_travel(true)
	if coast >= carry:
		_fail("Three frames out of dash: neutral %.1f px must travel less than forward %.1f px" % [coast, carry])
	quit(failures)


func _held_wall() -> void:
	seat.button(Controls.LEFT, true)
	seat.button(Controls.JUMP, true)
	_step(8)
	seat.button(Controls.JUMP, false)
	_step(3)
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
	body = Fighter.new(0, 0, Vector2(Arena.WALL, 480), arena)
	seat = Controls.Seat.new()
	seat.button(Controls.LEFT, true)
	seat.button(Controls.JUMP, true)
	seat.button(Controls.DODGE, true)
	if _step(1) != Fighter.Move.DASH:
		_fail("Wall recovery chord must start absorbing immediately")
	_step(10)
	if body.pos.x < Arena.WALL + 90 or body.pos.y > 435:
		_fail("Wall chord needs outward and upward travel; ended at " + str(body.pos))


func _fresh_direction() -> void:
	body = Fighter.new(0, 0, Vector2(Arena.WALL, 480), arena)
	seat = Controls.Seat.new()
	seat.button(Controls.JUMP, true)
	_step(2)
	seat.button(Controls.LEFT, true)
	seat.button(Controls.DODGE, true)
	var before := body.pos.x
	if _step(1) != Fighter.Move.DASH or body.pos.x >= before:
		_fail("Fresh direction at kick +2 must reverse a dash")


func _exit_travel(forward: bool) -> float:
	body = Fighter.new(0, 0, Vector2(300, 470), arena)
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
