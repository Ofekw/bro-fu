extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Stage = preload("res://tests/stage.gd")

# The walls in _walled face each other from here, with a roof between them.
const LEFT_WALL := 488.0
const RIGHT_WALL := 792.0
const HALFWAY := 408.0

var arena: Arena
var seat := Controls.Seat.new(0)
var body: Fighter
var failures := 0


func _initialize() -> void:
	Arena.Rules.upends = false # Here a flip makes everybody fall up.
	arena = _stage()
	Stage.room(arena)
	_glide()
	_dash_jump()
	_wrap()
	_wrap_landings()
	_hold_on()
	_jump_off()
	_rebound()
	_nearly()
	_turn_round()
	_lost_hold()
	_bulges()
	_walled()
	_beside()
	_held_wall()
	_chord()
	_fresh_direction()
	_wall_reach()
	_floor_escape()
	_thin_rock()
	_launch_pad()
	Stage.room(arena)
	var coast := _exit_travel(false)
	var carry := _exit_travel(true)
	if coast >= carry:
		_fail("Three frames out of dash: neutral %.1f px must travel less than forward %.1f px" % [coast, carry])
	_dash_off_roof()
	_dash_across_gravity_change()
	_jump_on_flip_expiry()
	_drop_dash()
	arena = _stage()
	_dash_ways()
	_dash_from_jump()
	_dash_footing()
	_dash_reach()
	quit(failures)


func _stage(rules := Arena.Rules.new()) -> Arena:
	return Arena.new(70, 4, rules)


# Nothing but one roof halfway up.
func _roof() -> void:
	Stage.clear(arena)
	arena.platforms.append(Arena.Platform.new(640, HALFWAY, RIGHT_WALL - LEFT_WALL, Arena.Kind.ROOF))


# The same roof with a wall at each end, tall enough for either gravity.
func _walled(top := 208.0, bottom := 608.0) -> void:
	_roof()
	Stage.rock(arena, Vector2(LEFT_WALL - 48, top), Vector2(LEFT_WALL, bottom))
	Stage.rock(arena, Vector2(RIGHT_WALL, top), Vector2(RIGHT_WALL + 48, bottom))


# On that roof with a shoulder against a wall, whichever way is down.
func _face(away: int) -> Vector2:
	return arena.face(Vector2(_wall_at(away) + away * Fighter.HALF_WIDTH, HALFWAY))


func _wall_at(away: int) -> float:
	return LEFT_WALL if away > 0 else RIGHT_WALL


func _glide() -> void:
	for forward: int in [0, -1, 1]:
		var start := Stage.MIDDLE - Vector2(128, 0)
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


# A shaft with a wall on either side, all the way round the map.
func _shaft(world := Arena.Rules.World.NORMAL) -> void:
	Stage.clear(arena)
	Stage.rock(arena, Vector2(LEFT_WALL - 48, 88), Vector2(LEFT_WALL, 696))
	Stage.rock(arena, Vector2(RIGHT_WALL, 88), Vector2(RIGHT_WALL + 48, 696))
	arena.set_world(world)
	arena.flipped = INF


# Somebody in the air this far from one of those walls, with the stick into it.
func _lean(away: int, speed := Vector2.ZERO, gap := 0.0) -> void:
	body = Fighter.new(0, 0, Vector2(_wall_at(away) + away * (Fighter.HALF_WIDTH + gap), 400), arena)
	body.velocity = speed * Vector2(-away, arena.down)
	seat = Controls.Seat.new(0)
	seat.motion(Vector2(-away, 0), false)


func _jump() -> Fighter.Move:
	seat.button(Controls.JUMP, false)
	seat.button(Controls.JUMP, true)
	return _step(1)


# From the floor a wall is only a wall. In the air they hold on to it once they're no longer rising, as long as they push
# against it, and slide down slowly.
func _hold_on() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for away: int in [1, -1]:
			_walled()
			arena.set_world(world)
			arena.flipped = INF
			var foot := _face(away)
			body = Fighter.new(0, 0, foot + Vector2(away * 30, 0), arena)
			seat = Controls.Seat.new(0)
			seat.motion(Vector2(-away, 0), false)
			for tick: int in 60:
				_step(1)
				if not body.ground or body.gripping or body.pos.y != foot.y:
					_fail("On the floor nobody holds on to a wall, tick %d, world %d" % [tick, world])
					return
			seat.button(Controls.JUMP, true)
			for tick: int in 40:
				var rises := body.ground != null or body.velocity.y * body.down < 0
				_step(1)
				if body.gripping == rises:
					_fail("They should hold on just when they stop rising, tick %d, world %d" % [tick, world])
					break

			_shaft(world)
			_lean(away, Vector2(0, 920))
			_step(5)
			if not body.gripping or body.velocity.y * body.down > Fighter.SLIDE:
				_fail("A wall should brake the fastest fall within 5 ticks, still %s" % body.velocity)
			# Far enough to come out at the other end of the map.
			for tick: int in 300:
				var before := body.pos
				_step(1)
				var slid := arena.delta(before, body.pos).y * body.down
				if not body.gripping or body.wall != away or absf(slid * 60 - Fighter.SLIDE) > 0.1:
					_fail("They should slide for as long as they push: tick %d, %.2f px, wall %s, world %d" % [tick, slid, body.wall, world])
					break
			var fall := body.velocity.y * body.down
			seat.motion(Vector2.ZERO, false)
			_step(1)
			if body.gripping or body.velocity.y * body.down < fall + 30:
				_fail("Letting go of the stick should let go of the wall at once")
			for stick: Vector2 in [Vector2(-0.35, 0.93), Vector2(-0.35, -0.93), Vector2(1, 0)]:
				_lean(away)
				seat.motion(stick * Vector2(away, 1), false)
				for tick: int in 10:
					_step(1)
					if body.gripping:
						_fail("Pointing %s must not hold on to a wall" % stick)
						break


# Jump takes them up and away, even with the stick still into the wall. Then they can hold on again: higher up on the same
# wall, or to the one across.
func _jump_off() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		_shaft(world)
		for away: int in [1, -1]:
			for across: bool in [false, true]:
				_lean(away)
				_step(10)
				for time: int in 3:
					var from := body.pos
					var side := body.wall
					var move := _jump()
					if move != Fighter.Move.KICK or body.velocity.x * side < 400 or body.velocity.y * body.down > -700 or not body.air_jump:
						_fail("Jump from a wall should go up and away: move %d, %s" % [move, body.velocity])
						return
					if across:
						seat.motion(Vector2(side, 0), false)
					var out := 0.0
					var ticks := 0
					while not body.gripping and ticks < 90:
						_step(1)
						ticks += 1
						out = maxf(out, (body.pos.x - from.x) * side)
					var rise := arena.delta(body.pos, from).y * body.down
					if not body.gripping or body.wall != (-side if across else side) or out < 45 or (rise < 100 and not across):
						_fail("After jump %d they should hold on again: across %s, wall %s, %.0f px out, %.0f px up" % [time, across, body.wall, out, rise])
						return


# Whoever has come off one wall jumps off the next one as soon as they push against it, even on their way up. So does whoever has no
# second jump left. Once they've stood somewhere, Jump is that second jump again, up to the ledge above.
func _rebound() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for away: int in [1, -1]:
			for wide: int in [120, 56]:
				for early: int in [0, 3]:
					_shaft(world)
					var across := _wall_at(away) + away * wide
					Stage.rock(arena, Vector2(minf(across, _wall_at(-away)), 88), Vector2(maxf(across, _wall_at(-away)), 696))
					_lean(away)
					_step(10)
					_jump()
					seat.motion(Vector2(away, 0), false)
					for tick: int in 30:
						if (across - body.pos.x) * away - Fighter.HALF_WIDTH <= maxf(0.1, early * absf(body.velocity.x) / 60):
							break
						_step(1)
					var rises := body.velocity.y * body.down < -100
					if not early:
						_step(4)
					if body.gripping or body.outward and body._kick_lock <= 0:
						_fail("On the way up nobody holds on to a wall, or aims away from it")
					var move := _jump()
					for tick: int in 4:
						if move == Fighter.Move.NONE:
							move = _step(1)
					if not rises or move != Fighter.Move.KICK or body.velocity.x * away > -400 or not body.air_jump:
						_fail("Between walls %d px apart, Jump %d ticks before the second one should go on up off it: move %d, %s, world %d" % [
								wide, early, move, body.velocity, world])
			for left: bool in [false, true]:
				_shaft(world)
				_lean(away, Vector2(0, -500))
				body.air_jump = left
				if _jump() != (Fighter.Move.FLIP if left else Fighter.Move.KICK):
					_fail("Going up along a wall, Jump should be %s" % ["the second jump" if left else "a jump off it"])
	_walled()
	_lean(1)
	_step(10)
	_jump()
	seat.motion(Vector2.ZERO, false)
	for tick: int in 120:
		if not body.ground:
			_step(1)
	body.pos = _face(1)
	seat.motion(Vector2.LEFT, false)
	_jump()
	_step(8)
	if _jump() != Fighter.Move.FLIP:
		_fail("Once they've landed, Jump beside a wall should be the second jump again")


# People press Jump a little after they've turned away from the wall or let go of the stick, or just before they touch it. Turning
# away counts for longer, and a stick that springs back a bit too far has only been let go.
func _nearly() -> void:
	_shaft()
	for away: int in [1, -1]:
		for stick: float in [1.0, 0.3, 0.0]:
			for late: int in [0, 2, 3, 5, 6, 8]:
				_lean(away)
				_step(6)
				seat.motion(Vector2(away * stick, 0), false)
				_step(late)
				if _jump() != (Fighter.Move.KICK if late < (6 if stick == 1.0 else 3) else Fighter.Move.FLIP):
					_fail("Wrong jump %d ticks after the stick has gone to %.1f away from the wall" % [late, stick])
		for early: int in [1, 3, 4]:
			for turns: bool in [false, true]:
				_lean(away, Vector2(Fighter.SPEED, 200), early * Fighter.SPEED / 60)
				var move := _jump()
				if turns:
					seat.motion(Vector2(away, 0), false)
				var ticks := 1
				while move == Fighter.Move.NONE and ticks < 8:
					move = _step(1)
					ticks += 1
				if move != Fighter.Move.KICK or ticks > early + 2 or not body.air_jump:
					_fail("Jump %d ticks before the wall should be a jump off it, turning %s: move %d after %d" % [early, turns, move, ticks])
	# They fall past its lower end before they touch it, so it's the second jump after all.
	Stage.rock(arena, Vector2(LEFT_WALL - 48, 384), Vector2(LEFT_WALL, 696), Arena.Ground.AIR)
	_lean(1, Vector2(Fighter.SPEED, 700), 4 * Fighter.SPEED / 60)
	var moves: Array[Fighter.Move] = [_jump()]
	for tick: int in 12:
		moves.append(_step(1))
	if moves.count(Fighter.Move.FLIP) != 1 or moves.find(Fighter.Move.FLIP) > 4 or moves.has(Fighter.Move.KICK):
		_fail("A jump at a wall that isn't there any more should be the second jump: %s" % [moves])


# Whoever turns round in the moment they get to a wall, or while they're going up along it, jumps off it. Letting go there, or
# turning any sooner, is no jump off a wall. A stick takes up to two ticks to cross the middle, and Jump waits for where it's going.
func _turn_round() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		_shaft(world)
		for away: int in [1, -1]:
			for left: int in [-1, 0, 1, 2, 3]:
				for rises: bool in [false, true]:
					for middle: int in [0, 1, 2]:
						for press: int in [0, 1, 2, 3]:
							var way := Vector2(Fighter.SPEED, -500 if rises else 200)
							var turned := _over(away, way, 4 - left, middle, press)
							if turned.x != (Fighter.Move.KICK if left < 3 else Fighter.Move.FLIP) or turned.y > maxi(0, middle - press):
								_fail("Turning round %d ticks before the wall over %d ticks and Jump %d ticks later: move %d after %d, rising %s, world %d" % [
										left, middle, press, turned.x, turned.y, rises, world])
					var let := _over(away, Vector2(Fighter.SPEED, -500 if rises else 200), 4 - left, 99, 0)
					if let.x != (Fighter.Move.KICK if left < 0 and not rises else Fighter.Move.FLIP) or let.y > 2:
						_fail("Letting go %d ticks before the wall: move %d after %d, rising %s, world %d" % [left, let.x, let.y, rises, world])
			_lean(away)
			seat.motion(Vector2(away, 0), false)
			if _jump() != Fighter.Move.FLIP:
				_fail("Nobody jumps off a wall they've never pushed against")


# Four ticks from a wall they push towards, their stick leaves it after some ticks, spends some more just past the middle and then
# points away. They press Jump so many ticks after it left. Which move comes of that, and how many ticks later.
func _over(away: int, way: Vector2, leaves: int, middle: int, press: int) -> Vector2i:
	_lean(away, way, 4 * Fighter.SPEED / 60)
	_step(leaves)
	for tick: int in 12:
		seat.motion(Vector2(away * (1.0 if tick >= middle else 0.3), 0), false)
		var move := _jump() if tick == press else _step(1)
		if move != Fighter.Move.NONE:
			return Vector2i(move, tick - press)
	return Vector2i(Fighter.Move.NONE, 99)


# The rock under their hands can go, and it goes on across the edge of the map. Without WALL GRIP they only jump off.
func _lost_hold() -> void:
	_shaft()
	_lean(1)
	_step(20)
	body.swing = Vector2.LEFT
	body.step_in()
	var start := body.pos.x
	_step(5)
	if not body.gripping or body.pos.x != start:
		_fail("A slash must not take anybody off their wall")
	Stage.rock(arena, Vector2(LEFT_WALL - 48, 88), Vector2(LEFT_WALL, 696), Arena.Ground.AIR)
	_step(2)
	if body.gripping or body.wall or body.velocity.y < 130:
		_fail("Whoever loses the rock they hold on to should fall")
	for away: int in [1, -1]:
		Stage.clear(arena)
		Stage.rock(arena, Vector2(arena.width - 48 if away > 0 else 0.0, 88), Vector2(arena.width if away > 0 else 48.0, 696))
		body = Fighter.new(0, 0, Vector2(20 if away > 0 else arena.width - 20, 300), arena)
		seat = Controls.Seat.new(0)
		seat.motion(Vector2(-away, 0), false)
		_step(20)
		if not body.gripping or body.wall != away or _jump() != Fighter.Move.KICK or body.velocity.x * away < 400:
			_fail("They should hold on to a wall across the edge of the map, facing %d" % away)
	arena.rules.climb = false
	_shaft()
	_lean(1)
	_step(20)
	if body.gripping or body.velocity.y < 600 or _jump() != Fighter.Move.KICK:
		_fail("Without WALL GRIP they fall past a wall, but can still jump off it")
	arena.rules.climb = true


# Rock is never quite straight. One cell in or out, and they slide on without losing it. Only a real ledge stops them.
func _bulges() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for away: int in [1, -1]:
			_shaft(world)
			for lump: Vector4 in [Vector4(0, 48, 8, 56), Vector4(0, 120, 8, 200), Vector4(-8, 240, 0, 296), Vector4(-8, 280, 8, 288)]:
				var from := Vector2(_wall_at(away) + lump.x * away, 400 + lump.y * arena.down)
				var to := Vector2(_wall_at(away) + lump.z * away, 400 + lump.w * arena.down)
				Stage.rock(arena, from.min(to), from.max(to), Arena.Ground.BEDROCK if lump.z else Arena.Ground.AIR)
			_lean(away)
			var fastest := 0.0
			var lost := 0
			var ticks := 0
			while not body.ground and ticks < 300:
				var before := body.pos.y
				_step(1)
				ticks += 1
				fastest = maxf(fastest, (body.pos.y - before) * body.down)
				if ticks > 3 and not body.gripping and not body.ground:
					lost += 1
			if lost or fastest > Fighter.SLIDE / 60 + 0.05 or absf((body.pos.y - 400) * body.down - 280) > 0.01:
				_fail("Down a bumpy wall facing %d they should slide to its ledge: lost it for %d ticks, up to %.1f px a tick, ended %.0f px down" % [
						away, lost, fastest, (body.pos.y - 400) * body.down])


# Beside a wall they don't hold on to, Jump is the ordinary second jump, straight up.
func _beside() -> void:
	for away: int in [1, -1]:
		for gap: int in [0, 3, 6]:
			var start := _face(away) + Vector2(away * gap, -40)
			body = Fighter.new(0, 0, start, arena)
			seat = Controls.Seat.new(0)
			var move := _jump()
			_step(9)
			if move != Fighter.Move.FLIP or body.air_jump or body.pos.x != start.x or body.pos.y > start.y - 80:
				_fail("Jump %d px from a wall took them %s, move %d" % [gap, body.pos - start, move])
		body = Fighter.new(0, 0, _face(away) - Vector2(0, 40), arena)
		body.velocity.y = -300
		seat = Controls.Seat.new(0)
		seat.motion(Vector2(-away, 0), false)
		if _jump() != Fighter.Move.FLIP or body.velocity.x * away > 0:
			_fail("On the way up past a wall nobody jumps off it")


# One cell of rock is enough to stop a dash, hold a grip and stop a jump from below.
func _thin_rock() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		Stage.clear(arena)
		Stage.rock(arena, Vector2(640, 248), Vector2(648, 568))
		Stage.rock(arena, Vector2(200, 400), Vector2(280, 408))
		arena.set_world(world)
		for side: int in [-1, 1]:
			var x := 640.0 if side < 0 else 648.0
			body = Fighter.new(0, 0, Vector2(x + side * 22, HALFWAY), arena)
			seat = Controls.Seat.new()
			seat.button(Controls.LEFT if side > 0 else Controls.RIGHT, true)
			seat.button(Controls.DODGE, true)
			for tick: int in 17:
				_step(1)
				if (body.pos.x - x) * side < Fighter.HALF_WIDTH:
					_fail("A dash went through one cell of rock, gravity %s, side %d" % [arena.down, side])
					return
			seat.button(Controls.JUMP, true)
			if not body.gripping or _step(1) != Fighter.Move.KICK or body.velocity.x * side < 400:
				_fail("Expected a grip and a kick off thin rock, gravity %s, side %d" % [arena.down, side])
		var ceiling := 408.0 if arena.down > 0 else 400.0
		body = Fighter.new(0, 0, Vector2(240, ceiling + 36 * arena.down), arena)
		body.velocity.y = -Fighter.JUMP_SPEED * arena.down
		seat = Controls.Seat.new()
		_step(1)
		if (body.pos.y - ceiling) * arena.down < 2 * Fighter.HALF_HEIGHT or body.velocity.y:
			_fail("A jump from below must stop at the rock, gravity %s" % arena.down)


# A tap on a launch pad always throws the same arc, until whoever is on it takes over.
func _launch_pad() -> void:
	var arcs: Array[Vector2] = []
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLOAT, Arena.Rules.World.HEAVY]:
		for takeover: int in [0, Controls.RIGHT, Controls.DODGE]:
			Stage.room(arena)
			arena.pods.append(Stage.MIDDLE)
			arena.throws.append(Vector2(-180, 1150))
			arena.set_world(world)
			arena.flipped = INF
			body = Fighter.new(0, 0, Stage.MIDDLE, arena)
			seat = Controls.Seat.new()
			seat.button(Controls.JUMP, true)
			if _step(1) != Fighter.Move.LAUNCH:
				_fail("Jump on a launch pad should fire even on a tap")
				return
			seat.button(Controls.JUMP, false)
			if takeover:
				_step(12)
				seat.button(takeover, true)
				var move := _step(1)
				if takeover == Controls.DODGE and move != Fighter.Move.DASH:
					_fail("Someone thrown by a pad must be able to dash out")
				if takeover == Controls.RIGHT and body.velocity.x < 0:
					_fail("Someone thrown by a pad must be able to steer against it")
				continue
			while body.velocity.y < 0:
				_step(1)
			arcs.append(body.pos - Stage.MIDDLE)
			if not body.air_jump:
				_fail("A pad must leave the air jump available")
	for arc: Vector2 in arcs:
		if arc.y > -300 or absf(arc.x) < 80 or arc.distance_to(arcs[0]) > 12:
			_fail("A pad's throw should peak in the same place in any gravity, got %s" % [arcs])


func _wrap() -> void:
	for direction: int in [-1, 1]:
		for dodge: bool in [false, true]:
			var x := arena.width - 2.0 if direction > 0 else 2.0
			body = Fighter.new(0, 0, Vector2(x, Stage.FLOOR), arena)
			seat = Controls.Seat.new()
			seat.button(Controls.RIGHT if direction > 0 else Controls.LEFT, true)
			seat.button(Controls.DODGE, dodge)
			_step(6)
			var carried := body.pos.x if direction > 0 else arena.width - body.pos.x
			if carried < (86 if dodge else 22) or carried > 90 or not body.ground or body.wall:
				_fail("Run/dash through the edge must land on the opposite walk without a wall: %s" % body.pos)
			if body.velocity.x * direction < (750 if dodge else 320):
				_fail("A seam cannot cancel horizontal momentum")
	body = Fighter.new(1, 1, Vector2(400, Stage.FLOOR + 20), arena)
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
	arena.set_world(Arena.Rules.World.FLIP)
	seat = Controls.Seat.new()
	body = Fighter.new(0, 0, Vector2(Stage.MIDDLE.x, 74), arena)
	body.velocity.y = -920
	_step(1)
	if not body.ground or body.pos.y != Stage.FLOOR + Arena.UNDERSIDE or body.velocity.y:
		_fail("Full inverted fall skipped the floor underside after wrapping: feet=%s" % body.pos)
	seat.button(Controls.DROP, true)
	_step(1)
	if body.ground or body.velocity.y >= 0:
		_fail("Drop must still leave the underside after a wrap landing")
	seat.release()
	body = Fighter.new(0, 0, Vector2(384, 74), arena)
	body.velocity.y = -920
	_step(1)
	if body.ground or body.pos.y < Stage.FLOOR or body.velocity.y != -920:
		_fail("An open shaft should keep full speed through an inverted wrap")
	arena.set_world(Arena.Rules.World.NORMAL)
	body = Fighter.new(0, 0, Vector2(Stage.MIDDLE.x, 106), arena)
	body.velocity.y = -920
	_step(5)
	if body.ground or body.pos.y >= Stage.FLOOR or body.velocity.y >= 0:
		_fail("A rising pilot must pass through the wrong side of the wrapped floor")


func _held_wall() -> void:
	body = Fighter.new(0, 0, _face(1) - Vector2(0, 60), arena)
	seat = Controls.Seat.new()
	seat.button(Controls.LEFT, true)
	_step(3)
	if _jump() != Fighter.Move.KICK:
		_fail("Jump should take them off the wall they hold on to")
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
				var start := Vector2(400, Stage.FLOOR - 40) if airborne else Stage.MIDDLE - Vector2(100, 0)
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

	body = Fighter.new(0, 0, Stage.MIDDLE - Vector2(100, 4), arena)
	body.air_jump = false
	seat = Controls.Seat.new()
	seat.button(Controls.DODGE, true)
	seat.button(Controls.JUMP, true)
	for tick: int in 24:
		if _step(1) in [Fighter.Move.JUMP, Fighter.Move.FLIP]:
			_fail("A spent air jump must not replay on landing after a dash")
			return
	if body.ground != arena.platforms[0]:
		_fail("Expected a landing after the spent air jump")


func _dash_off_roof() -> void:
	for sky: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		_roof()
		arena.set_world(sky)
		for lead: int in [0, 4, 10]:
			body = Fighter.new(0, 0, _face(-1) - Vector2(4, 0), arena)
			seat = Controls.Seat.new()
			seat.button(Controls.RIGHT, true)
			seat.button(Controls.DODGE, true)
			_step(lead)
			seat.button(Controls.JUMP, true)
			_step(11 - lead)
			var late := lead == 10
			if body.ground or _step(1) != (Fighter.Move.FLIP if late else Fighter.Move.JUMP):
				_fail("Wrong jump off a roof at dash +%d, world=%s" % [lead, sky])
			seat.button(Controls.JUMP, false)
			_step(1)
			seat.button(Controls.JUMP, true)
			if _step(1) != (Fighter.Move.NONE if late else Fighter.Move.FLIP):
				_fail("Only a jump queued on the roof or in ledge grace should leave an air jump")


func _dash_across_gravity_change() -> void:
	for expiring: bool in [false, true]:
		_roof()
		if expiring:
			arena.set_world(Arena.Rules.World.FLIP)
			arena.world_left = 8.0 / 60
		body = Fighter.new(0, 0, _face(-1) - Vector2(64, 0), arena)
		seat = Controls.Seat.new()
		seat.button(Controls.RIGHT, true)
		seat.button(Controls.DODGE, true)
		var lead := 0 if expiring else 6
		_step(lead)
		if (body.ground != null) != expiring:
			_fail("Expected a roof press before expiry and a ledge-grace press before pickup")
		seat.button(Controls.JUMP, true)
		_step(8 - lead)
		if not expiring:
			arena.set_world(Arena.Rules.World.FLIP)
			body.align_gravity()
		_step(3)
		var direction := -1 if expiring else 1
		if _step(1) != Fighter.Move.JUMP or body.velocity.y * direction <= 0:
			_fail("Queued roof jump must launch against the new gravity, expiring=%s" % expiring)
		seat.button(Controls.JUMP, false)
		_step(1)
		seat.button(Controls.JUMP, true)
		if _step(1) != Fighter.Move.FLIP or body.velocity.y * direction <= 0:
			_fail("Changing gravity mid-dash must leave the next air jump, expiring=%s" % expiring)


func _jump_on_flip_expiry() -> void:
	# The dash leaves this roof on tick two. Tick seven is the last grace press.
	for press: int in [2, 7, 8]:
		_roof()
		arena.set_world(Arena.Rules.World.FLIP)
		arena.world_left = press / 60.0
		body = Fighter.new(0, 0, _face(-1) - Vector2(4, 0), arena)
		seat = Controls.Seat.new()
		seat.button(Controls.RIGHT, true)
		seat.button(Controls.DODGE, true)
		_step(press - 1)
		if (body.ground != null) != (press == 2) or body.down != -1:
			_fail("Unexpected footing before Flip expiry on tick %d" % press)
		seat.button(Controls.JUMP, true)
		_step(1)
		if body.down != 1 or body.dash <= 0:
			_fail("Flip must expire during the dash on the Jump press")
		_step(11 - press)
		var airborne := press == 8
		if _step(1) != (Fighter.Move.FLIP if airborne else Fighter.Move.JUMP) or body.velocity.y >= 0:
			_fail("Wrong takeoff for Jump on Flip expiry at tick %d" % press)
		for retry: int in 2:
			seat.button(Controls.JUMP, false)
			_step(1)
			seat.button(Controls.JUMP, true)
			if _step(1) != (Fighter.Move.FLIP if not airborne and retry == 0 else Fighter.Move.NONE):
				_fail("Wrong remaining air jump after expiry on tick %d, retry %d" % [press, retry])


func _fresh_direction() -> void:
	body = Fighter.new(0, 0, _face(1) - Vector2(0, 26), arena)
	seat = Controls.Seat.new()
	seat.button(Controls.LEFT, true)
	_step(1)
	_jump()
	_step(1)
	seat.button(Controls.LEFT, false)
	seat.button(Controls.LEFT, true)
	seat.button(Controls.DODGE, true)
	var before := body.pos.x
	if _step(1) != Fighter.Move.DASH or body.pos.x >= before:
		_fail("Fresh direction at kick +2 must reverse a dash")


func _wall_reach() -> void:
	for away: int in [1, -1]:
		var wall := _face(away)
		for gap: int in [3, 6]:
			var start := wall + Vector2(away * gap, -40)
			body = Fighter.new(0, 0, start, arena)
			seat = Controls.Seat.new()
			seat.button(Controls.JUMP, true)
			seat.button(Controls.DODGE, true)
			var action := _step(1)
			_step(9)
			if action != Fighter.Move.DASH or body.pos.y > start.y - 50 or (body.pos.x - start.x) * away < 55:
				_fail("Jump and Dash together should go up and away from a wall this close: %s" % start)
		for gap: int in [3, 7]:
			body = Fighter.new(0, 0, wall + Vector2(away * gap, -40), arena)
			seat = Controls.Seat.new()
			seat.button(Controls.RIGHT if away > 0 else Controls.LEFT, gap == 3)
			seat.button(Controls.JUMP, true)
			if _step(1) != Fighter.Move.FLIP:
				_fail("Steering away or being out of reach must retain the normal air jump")
		body = Fighter.new(0, 0, wall + Vector2(away * 5, -40), arena)
		seat = Controls.Seat.new()
		body.velocity.y = 300
		seat.button(Controls.LEFT if away > 0 else Controls.RIGHT, true)
		_step(1)
		if body.wall != 0.0 or body.velocity.y < 300:
			_fail("Kick tolerance must not widen the wall or catch a falling fighter")
		body = Fighter.new(0, 0, wall + Vector2(away * 3, 0), arena)
		seat = Controls.Seat.new()
		seat.button(Controls.JUMP, true)
		if _step(1) != Fighter.Move.JUMP:
			_fail("A grounded jump by the wall must be a normal jump")


func _floor_escape() -> void:
	for away: int in [-1, 1]:
		var wall := _face(away)
		for gap: int in [0, 3, 6, 7]:
			for toward: bool in [true, false]:
				var start := wall + Vector2(gap * away, 0)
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


func _drop_dash() -> void:
	# Walls that stop level with the roof, so whoever drops off it can turn round underneath them. They only dash
	# sideways here, so holding Drop doesn't matter.
	var rules := Arena.Rules.new()
	rules.climb = false
	rules.dash_ways = false
	arena = _stage(rules)
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		if world == Arena.Rules.World.FLIP:
			_walled(432, 608)
		else:
			_walled(208, 408)
		arena.set_world(world)
		arena.flipped = INF
		for away: int in [-1, 1]:
			for delay: int in [0, 1, 6]:
				body = Fighter.new(0, 0, _face(away), arena)
				seat = Controls.Seat.new()
				seat.button(Controls.DROP, true)
				_step(delay)
				seat.button(Controls.LEFT if away > 0 else Controls.RIGHT, true)
				seat.button(Controls.DODGE, true)
				var start := body.pos
				var action := _step(1)
				var direction := -away if delay == 6 else away
				if action != Fighter.Move.DASH or (body.pos.x - start.x) * direction < 10:
					_fail("Dash must escape the wall until clear, then follow steering: drop +%d from %s" % [delay, start])
					return


# A dash goes where they're pointing, whichever way is down, and up to three ticks late. It's as long as a level one
# and doesn't throw them on.
func _dash_ways() -> void:
	Stage.clear(arena)
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for point: Vector2 in [Vector2.ZERO, Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
			for late: int in [0, 3, 4]:
				arena.set_world(world)
				var start := Vector2(640, 400)
				body = Fighter.new(0, 0, start, arena)
				body.facing = 1
				seat = Controls.Seat.new()
				seat.source = Controls.WASD
				for tick: int in 11:
					if tick == late:
						seat.button(Controls.LEFT, point.x < 0)
						seat.button(Controls.RIGHT, point.x > 0)
						seat.button(Controls.JUMP, point.y < 0)
						seat.button(Controls.DROP, point.y > 0)
					seat.button(Controls.DODGE, true)
					_step(1)
				var way := point.normalized() * Vector2(1, arena.down) if point and late < 4 else Vector2.RIGHT
				var made := body.pos - start
				if made.distance_to(Vector2.RIGHT * 15 * late + way * 15 * (11 - late)) > 1 or body.dash <= 0:
					_fail("Pointing %s after %d ticks took a dash %s in world %d" % [point, late, made, world])
				if late == 4:
					continue
				seat.release()
				var top := 0.0
				for tick: int in 12:
					_step(1)
					top = maxf(top, (start.y + made.y - body.pos.y) * arena.down)
					if tick == 0 and body.velocity.y * arena.down > 510:
						_fail("A dash down must not end at %.0f px/s" % body.velocity.y)
				if top > 20:
					_fail("A dash %s threw them on for another %.0f px in world %d" % [point, top, world])


# On the keyboard Jump is up as well. While it's only holding up a jump, a dash to the side stays level. Each has how
# long ago they jumped, how long ago they last pressed the key, what else they hold, what they press just after Dash
# and where that takes them.
func _dash_from_jump() -> void:
	for scenario: Array in [
		[0, 0, Controls.RIGHT, 0, Vector2(1, -1)],
		[6, 6, Controls.RIGHT, 0, Vector2(1, -1)],
		[7, 7, Controls.RIGHT, 0, Vector2(1, 0)],
		[20, 20, Controls.RIGHT, 0, Vector2(1, 0)],
		[20, 4, Controls.RIGHT, 0, Vector2(1, -1)],
		[30, 30, Controls.RIGHT, 0, Vector2(1, -1)],
		[20, 20, 0, 0, Vector2(0, -1)],
		[20, 20, 0, Controls.RIGHT, Vector2(1, 0)],
		[20, 20, Controls.RIGHT, Controls.LEFT, Vector2(-1, 0)],
		[20, 20, Controls.RIGHT, Controls.JUMP, Vector2(1, -1)],
	]:
		Stage.clear(arena)
		Stage.rock(arena, Vector2(200, 600), Vector2(1080, 624))
		body = Fighter.new(0, 0, Vector2(400, 600), arena)
		seat = Controls.Seat.new()
		seat.source = Controls.WASD
		seat.held = scenario[2]
		var late: int = scenario[3]
		for left: int in range(scenario[0], -6, -1):
			seat.button(Controls.JUMP, left != scenario[1] + 1 and not (late == Controls.JUMP and left == -1))
			seat.button(Controls.DODGE, left == 0)
			if left == -2 and late & (Controls.LEFT | Controls.RIGHT):
				seat.button(Controls.LEFT | Controls.RIGHT, false)
				seat.button(late, true)
			_step(1)
		if not body.dash_way.is_equal_approx(scenario[4].normalized()):
			_fail("A dash went %s with %s" % [body.dash_way, scenario])


# What's under or beside them when they dash, where they point, a button pressed in the same tick and where that
# takes them.
func _dash_footing() -> void:
	for scenario: Array in [
		[&"rock", Controls.DROP, Controls.DROP, Vector2(1, 0)],
		[&"rock", Controls.LEFT | Controls.DROP, 0, Vector2(-1, 0)],
		[&"ledge", Controls.DROP, Controls.DROP, Vector2(0, 1)],
		[&"ledge", Controls.DROP, 0, Vector2(0, 1)],
		[&"ledge", Controls.JUMP, Controls.JUMP, Vector2(0, -1)],
		[&"wall", Controls.LEFT, 0, Vector2(1, 0)],
		[&"wall", Controls.LEFT | Controls.JUMP, 0, Vector2(0, -1)],
		[&"wall", Controls.LEFT | Controls.DROP, 0, Vector2(0, 1)],
		[&"wall", Controls.JUMP, Controls.JUMP, Vector2(0, -1)],
		[&"wall", Controls.LEFT | Controls.JUMP, Controls.JUMP, Vector2(0.84, -0.52)],
		[&"curl", 0, 0, Vector2(0, 1)],
	]:
		Stage.clear(arena)
		var start := Vector2(640, 400)
		match scenario[0]:
			&"rock": Stage.rock(arena, Vector2(400, 400), Vector2(880, 424))
			&"ledge": arena.platforms.append(Arena.Platform.new(640, 400, 300, Arena.Kind.ROOF))
			&"wall":
				Stage.rock(arena, Vector2(584, 200), Vector2(632, 600))
				start.x = 632 + Fighter.HALF_WIDTH
		body = Fighter.new(0, 0, start, arena)
		body.facing = 1
		seat = Controls.Seat.new()
		seat.source = Controls.WASD
		if scenario[0] == &"curl":
			seat.button(Controls.DROP, true)
			_step(1)
			seat.button(Controls.DROP, false)
			_step(2)
			start = body.pos
		seat.held = scenario[1]
		seat.pressed = scenario[2] | Controls.DODGE
		var action := _step(1)
		_step(5)
		var made := body.pos - start
		# Someone who drops through a ledge starts a little way under it.
		if action != Fighter.Move.DASH or (made - scenario[3] * 90).length() > 6:
			_fail("A dash went %s with %s" % [made, scenario])


# In a dash they take along whatever comes this close, on any side of them, but not out of rock.
func _dash_reach() -> void:
	for angle: int in range(0, 360, 45):
		Stage.clear(arena)
		body = Fighter.new(0, 0, Vector2(640, 400), arena)
		var side := Vector2.from_angle(deg_to_rad(angle)).snappedf(0.0001)
		var corner := body.center() + side.sign() * Vector2(Fighter.HALF_WIDTH, Fighter.HALF_HEIGHT)
		var near := corner + side * (Fighter.GRAB - 1)
		var walking := body.grabs(near)
		body.dash = 0.1
		if walking or not body.grabs(near) or body.grabs(corner + side * (Fighter.GRAB + 1)):
			_fail("Wrong reach in a dash at %d degrees" % angle)
		var cell := (near / 8).floor() * 8
		Stage.rock(arena, cell - Vector2(8, 8), cell + Vector2(16, 16))
		if body.grabs(near):
			_fail("Nobody can take a thing out of rock, at %d degrees" % angle)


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
