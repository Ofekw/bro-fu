extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")

var arena := Arena.new(70, 4)
var seat := Controls.Seat.new(0)
var body: Fighter
var failures := 0


func _initialize() -> void:
	_glide()
	_grip()
	_inverted_grip()
	_pneumatic_jump()
	_rooftop_express()
	_wrap()
	_wrap_landings()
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


func _glide() -> void:
	for forward: int in [0, -1, 1]:
		var lane := arena.floor_panel.pos
		var start := lane - Vector2(128, 0)
		body = Fighter.new(0, 0, start, arena)
		seat = Controls.Seat.new()
		seat.button(Controls.DODGE, true)
		_step(11)
		if body.dash <= 0 or body.pos.x - start.x < 156:
			_fail("Glide should cover more ground during the same 11 guard ticks")
		var last := body.pos.x
		seat.button(Controls.RIGHT, forward > 0)
		seat.button(Controls.LEFT, forward < 0)
		_step(1)
		if body.dash > 0:
			_fail("The extra distance is not extra protection")
		if forward < 0 and body.pos.x >= last:
			_fail("A fresh reverse direction should brake on the first free tick")
		for tick: int in 10:
			var previous := body.velocity.x
			_step(1)
			if forward == 0 and (body.velocity.x > previous or (tick < 5 and body.velocity.x <= 0)):
				_fail("Neutral glide must coast with decaying speed")
				return
			if forward > 0 and body.velocity.x < 320:
				_fail("Holding toward the dash must blend into a run")
		var distance := body.pos.x - start.x
		if forward == 0 and (distance < 181 or distance > 199 or body.velocity.x != 0):
			_fail("Neutral glide should stop within one short slide, moved %.1f" % distance)


func _grip() -> void:
	for side: int in [1, -1]:
		var face := _face(side)
		var into := Controls.LEFT if side == 1 else Controls.RIGHT
		for y: int in [0, -16]:
			body = Fighter.new(0, 0, face + Vector2(side * 30, y), arena)
			seat = Controls.Seat.new()
			seat.button(into, true)
			_step(30)
			if not body.ground or body.pos.y != face.y:
				_fail("Walking or landing against a stripe must not start a climb")
			seat.button(into, false)
			_step(1)
			seat.button(into, true)
			_step(16)
			if face.y - body.pos.y < 35:
				_fail("A fresh steer into a rail should deliberately climb")
		body = Fighter.new(0, 0, face, arena)
		seat = Controls.Seat.new()
		seat.button(into, true)
		_step(20)
		if body.ground or face.y - body.pos.y < 40:
			_fail("Hold into stripes to climb the rail")
		var height := body.pos.y
		_step(24)
		if body.pos.y <= height or body.pos.y >= face.y or body.velocity.y > 70:
			_fail("A wall hold must turn into a slow downward slide")
		_step(120)
		if not body.ground or body.pos.y != face.y:
			_fail("Holding into a wall can't restart the climb indefinitely")
		body = Fighter.new(0, 0, face, arena)
		_step(24)
		seat.button(Controls.JUMP, true)
		if _step(1) != Fighter.Move.KICK or body.velocity.x * side < 400:
			_fail("A climbing pilot can kick away at once")


func _inverted_grip() -> void:
	arena.world = Arena.Rules.World.FLIP
	arena.world_left = 4
	for side: int in [-1, 1]:
		var foot := _face(side)
		body = Fighter.new(0, 0, foot, arena)
		seat = Controls.Seat.new()
		seat.motion(Vector2(-side, 0), false)
		_step(16)
		if not body.gripping or body.pos.y < foot.y + 60:
			_fail("Inverted rails and stick input must climb down from the underside")
		seat.button(Controls.JUMP, true)
		if _step(1) != Fighter.Move.KICK or body.velocity.y < 600 or body.velocity.x * side < 400:
			_fail("Inverted wall kick must launch down and away")
	arena.world = Arena.Rules.World.NORMAL


func _pneumatic_jump() -> void:
	var maps := 0
	for key: int in 16:
		var stage := Arena.new(key, 4)
		if stage.pods.is_empty():
			continue
		maps += 1
		for point: Vector2 in stage.pods:
			var jumper := Fighter.new(0, 0, point, stage)
			var input := Controls.Seat.new()
			input.button(Controls.JUMP, true)
			if jumper.advance(1.0 / 60, input, stage) != Fighter.Move.LAUNCH:
				_fail("Jump on a pneumatic plate should fire even on a tap")
				return
			input.pressed = 0
			input.button(Controls.JUMP, false)
			for tick: int in 32:
				stage.advance(1.0 / 60)
				jumper.advance(1.0 / 60, input, stage)
			if jumper.pos.y > point.y - 350 or absf(jumper.pos.x - point.x) < 72 or not jumper.air_jump:
				_fail("A launch should clear the upper flank with a flip to spare")
				return
			input.button(Controls.DODGE, true)
			if jumper.advance(1.0 / 60, input, stage) != Fighter.Move.DASH:
				_fail("A launched player must be able to dash out")
	if maps == 0 or maps == 16:
		_fail("Launch locations must vary by map")


func _rooftop_express() -> void:
	for key: int in 24:
		var stage := Arena.new(key, 4)
		var crown := stage.floor_y
		for roof: Arena.Platform in stage.platforms:
			if roof.kind == Arena.Kind.ROOF:
				crown = minf(crown, roof.pos.y)
		for point: Vector2 in stage.pods:
			for sky: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLOAT, Arena.Rules.World.HEAVY]:
				stage.set_world(sky)
				var jumper := Fighter.new(0, 0, point, stage)
				var input := Controls.Seat.new()
				input.button(Controls.JUMP, true)
				jumper.advance(1.0 / 60, input, stage)
				input.pressed = 0
				input.button(Controls.JUMP, false)
				for tick: int in 120:
					stage.advance(1.0 / 60)
					jumper.advance(1.0 / 60, input, stage)
					if not jumper.air_jump:
						_fail("A single pad tap should leave the air jump available")
						return
					if jumper.ground:
						break
				if not jumper.ground or jumper.pos.y != crown or absf(jumper.pos.x - point.x) > 220:
					_fail("Neutral Wide launch missed its near crown: seed %d, world %d, %s to %s, expected y=%d" % [key, sky, point, jumper.pos, crown])
					return


func _wrap() -> void:
	for direction: int in [-1, 1]:
		for dodge: bool in [false, true]:
			var x := arena.width - 2.0 if direction > 0 else 2.0
			body = Fighter.new(0, 0, Vector2(x, arena.floor_y), arena)
			seat = Controls.Seat.new()
			seat.button(Controls.RIGHT if direction > 0 else Controls.LEFT, true)
			seat.button(Controls.DODGE, dodge)
			_step(6)
			var carried := body.pos.x if direction > 0 else arena.width - body.pos.x
			if carried < (86 if dodge else 22) or carried > 90 or not body.ground or body.wall:
				_fail("Run/dash through the edge must land on the opposite walk without a wall: %s" % body.pos)
			if body.velocity.x * direction < (750 if dodge else 320):
				_fail("A seam cannot cancel horizontal momentum")
	body = Fighter.new(1, 1, Vector2(400, arena.floor_y + 20), arena)
	seat = Controls.Seat.new()
	body.velocity.y = 792
	_step(5)
	if body.ground or body.pos.y > 160 or body.velocity.y < 792:
		_fail("An open bottom gap must carry a fall back through the sky")
	body = Fighter.new(1, 1, Vector2(320, 108), arena)
	seat.button(Controls.JUMP, true)
	if _step(1) != Fighter.Move.FLIP or body.pos.y < arena.bottom or body.velocity.y > -670 or body.air_jump:
		_fail("An upward wrap should keep the jump, not award another one")


func _wrap_landings() -> void:
	for wide: bool in [true, false]:
		var rules := Arena.Rules.new()
		rules.wide = wide
		var stage := Arena.new(108, 4, rules)
		stage.set_world(Arena.Rules.World.FLIP)
		var input := Controls.Seat.new()
		var pilot := Fighter.new(0, 0, Vector2(stage.width / 2, 74), stage)
		pilot.velocity.y = -920
		pilot.advance(1.0 / 60, input, stage)
		if pilot.ground != stage.floor_panel or pilot.pos.y != stage.floor_y + 22 or pilot.velocity.y:
			_fail("Full inverted fall skipped the floor underside after wrapping: wide=%s, feet=%s" % [wide, pilot.pos])
		input.button(Controls.DROP, true)
		pilot.advance(1.0 / 60, input, stage)
		if pilot.ground or pilot.velocity.y >= 0:
			_fail("Drop must still leave the underside after a wrap landing")
		input.release()
		pilot = Fighter.new(0, 0, Vector2(stage.width * 0.3, 74), stage)
		pilot.velocity.y = -920
		pilot.advance(1.0 / 60, input, stage)
		if pilot.ground or pilot.pos.y < stage.floor_y or pilot.velocity.y != -920:
			_fail("An open shaft should keep full speed through an inverted wrap")
		stage.set_world(Arena.Rules.World.NORMAL)
		pilot = Fighter.new(0, 0, Vector2(stage.width / 2, 106), stage)
		pilot.velocity.y = -920
		for i: int in 5:
			pilot.advance(1.0 / 60, input, stage)
		if pilot.ground or pilot.pos.y >= stage.floor_y or pilot.velocity.y >= 0:
			_fail("A rising pilot must pass through the wrong side of the wrapped floor")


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
				var start := Vector2(400, arena.floor_y - 40) if airborne else arena.floor_panel.pos - Vector2(100, 0)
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

	body = Fighter.new(0, 0, arena.floor_panel.pos - Vector2(100, 4), arena)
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
