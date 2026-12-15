extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")


func _initialize() -> void:
	var layouts := {}
	var profiles := {}
	var saved: Array[int] = []
	for key: int in 1024:
		var arena := Arena.new(key, 2 + key % 3)
		var problem := _check(arena)
		if not problem.is_empty():
			push_error("Seed %d: %s" % [key, problem])
			quit(1)
			return
		var shape: Array[Vector2] = []
		for p: Arena.Platform in arena.platforms:
			shape.append(p.home)
		layouts[shape] = true
		if key < 128:
			var x: Array[float] = []
			for p: Arena.Platform in arena.platforms:
				if p.home.x < 640 and p.kind == Arena.Kind.ROOF:
					x.append(p.home.x)
			profiles[Vector2i(signf(x[1] - x[0]), signf(x[2] - x[1]))] = true
			if x[0] > 310 and x[1] < 235 and x[2] > 310:
				var direct := _climb(key, false)
				var detour := _climb(key, true)
				if direct > 0 and detour > direct:
					saved.append(detour - direct)
	if layouts.size() < 1000:
		push_error("Too many repeated routes")
		quit(1)
		return
	print("Arenas: %d distinct layouts, 1024 seeds" % layouts.size())
	if profiles.size() < 3 or saved.is_empty():
		push_error("Need distinct climbs and a working shortcut over the permanent route")
		quit(1)
		return
	saved.sort()
	print("Climb types %d; faster temporary routes %d; median saving %d frames" %
		[profiles.size(), saved.size(), saved[saved.size() >> 1]])
	if not _lift_drop():
		quit(1)
		return
	quit()


func _lift_drop() -> bool:
	var fast := 0
	for key: int in 48:
		var arena := Arena.new(key, 4)
		var lift := arena.lift
		var rider := Fighter.new(0, 0, lift.pos, arena)
		var seat := Controls.Seat.new()
		# A rising sine lift is fastest as it crosses its midpoint.
		for tick: int in 240:
			arena.advance(1.0 / 60)
			var crossing := lift.last_y > lift.home.y and lift.pos.y <= lift.home.y
			seat.button(Controls.DROP, crossing)
			rider.advance(1.0 / 60, seat, arena)
			if crossing:
				if rider.ground != null or rider.pos.y <= lift.pos.y:
					push_error("Rising lift caught Drop again on seed %d" % key)
					return false
				if (lift.last_y - lift.pos.y) * 60 > 280:
					fast += 1
				break
			if rider.ground != lift:
				push_error("Rider fell off before dropping on seed %d" % key)
				return false
	if not fast:
		push_error("No rapid lift ascent was reachable in four seconds")
		return false
	print("Successful fast-rising lift drops above 280 px/s: ", fast)
	return true


func _check(arena: Arena) -> String:
	# Only count permanent routes, even when the lift is parked and every bridge is gone.
	var reachable: Array[Arena.Platform] = [arena.floor_panel]
	for step: int in arena.platforms.size():
		var before := reachable.size()
		for p: Arena.Platform in arena.platforms:
			if p.kind != Arena.Kind.ROOF or p in reachable:
				continue
			for lower: Arena.Platform in reachable:
				var gap := absf(p.home.x - lower.home.x) - (p.width + lower.width) * 0.5
				var rise := lower.home.y - p.home.y
				if rise > 0 and rise <= 144 and gap <= 110:
					if arena.map_seed < 128 and not _can_jump(lower, p, arena):
						continue
					reachable.append(p)
					break
		if before == reachable.size():
			break
	for point: Vector2 in arena.spawns:
		if not _supported(point, reachable):
			return "unreachable spawn " + str(point)
		for other: Vector2 in arena.spawns:
			if point != other and point.distance_to(other) < 220.0:
				return "spawn points are too close"
	for pad: Arena.Pickup in arena.pickups:
		if not _supported(pad.pos, reachable):
			return "unreachable pickup " + str(pad.pos)
	for p: Arena.Platform in arena.platforms:
		if p.kind == Arena.Kind.ROOF and p not in reachable:
			return "isolated rooftop " + str(p.home)
		if p.left() < 0 or p.right() > 1280 or p.pos.y - Arena.CEILING < 140 or p.pos.y > 680:
			return "platform out of bounds or insufficient jump clearance at " + str(p.pos)
	return ""


func _climb(key: int, broken: bool) -> int:
	var arena := Arena.new(key, 4)
	var roofs: Array[Arena.Platform] = []
	for panel: Arena.Platform in arena.platforms:
		if panel.home.x < 640 and panel.kind == Arena.Kind.ROOF:
			roofs.append(panel)
		if broken and panel.kind == Arena.Kind.GLASS:
			panel.land()
	arena.advance(0.7)
	var goal_x := 460.0
	var body := Fighter.new(0, 0, Vector2(goal_x, roofs[0].pos.y), arena)
	var seat := Controls.Seat.new()
	var first := true
	for tick: int in 145:
		var aim := roofs[1].right() - 3 if broken and first else goal_x
		seat.button(Controls.LEFT, aim < body.pos.x - 6)
		seat.button(Controls.RIGHT, aim > body.pos.x + 6)
		if body.ground:
			seat.button(Controls.JUMP, false)
			if body.ground != roofs[2] and (not broken or not first or body.pos.x - aim <= 134):
				seat.button(Controls.JUMP, true)
		arena.advance(1.0 / 60)
		body.advance(1.0 / 60, seat, arena)
		seat.pressed = 0
		if body.ground and body.pos.y < roofs[0].pos.y:
			first = false
		if body.ground == roofs[2] and absf(body.pos.x - goal_x) < 12:
			return tick
	return -1


func _can_jump(start: Arena.Platform, target: Arena.Platform, arena: Arena) -> bool:
	var x := clampf(target.pos.x, start.left() + 12, start.right() - 12)
	var body := Fighter.new(0, 0, Vector2(x, start.pos.y), arena)
	var seat := Controls.Seat.new(0)
	seat.button(Controls.JUMP, true)
	for tick: int in 60:
		seat.button(Controls.LEFT, target.pos.x < body.pos.x - 8)
		seat.button(Controls.RIGHT, target.pos.x > body.pos.x + 8)
		arena.advance(1.0 / 60)
		body.advance(1.0 / 60, seat, arena)
		seat.pressed = 0
		if body.ground != null:
			return body.ground == target
	return false


func _supported(point: Vector2, roofs: Array[Arena.Platform]) -> bool:
	for p: Arena.Platform in roofs:
		if point.y == p.home.y and point.x > p.left() + 12 and point.x < p.right() - 12:
			return true
	return false
