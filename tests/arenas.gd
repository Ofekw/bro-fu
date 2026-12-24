extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")


func _initialize() -> void:
	var calm := Arena.Rules.new()
	calm.lifts = false
	calm.glass = false
	calm.spikes = false
	calm.doors = false
	calm.pods = false
	for key: int in 24:
		var still := Arena.new(key, 4, calm)
		var live := Arena.new(key, 4)
		if still.spawns != live.spawns or still.caches[0].pos != live.caches[0].pos or still.lift or still.pods or still.spikes or still.doors:
			push_error("Opting out must remove mechanics, not reroll the arena")
			quit(1)
			return
		for roof: Arena.Platform in still.platforms:
			if roof.kind != Arena.Kind.ROOF:
				push_error("Only permanent roofs should remain after opting out")
				quit(1)
				return
	if not _light():
		quit(1)
		return
	if not _express():
		quit(1)
		return
	if not _launch_chutes():
		quit(1)
		return
	if not _upper_stairs(4) or not _upper_stairs(3):
		quit(1)
		return
	if not _upper_canyon():
		quit(1)
		return
	var layouts := {}
	var profiles := {}
	var saved: Array[int] = []
	for key: int in 1024:
		var arena: Arena
		for wide: bool in [true, false]:
			var rules := Arena.Rules.new()
			rules.wide = wide
			arena = Arena.new(key, 2 + key % 3, rules)
			var problem := _check(arena)
			if problem.is_empty() and arena.spawns.size() == 3:
				problem = _ffa_race(key, rules)
			if not problem.is_empty():
				push_error("Seed %d (wide=%s): %s" % [key, wide, problem])
				quit(1)
				return
		var shape: Array[Vector2] = []
		for p: Arena.Platform in arena.platforms:
			shape.append(p.home)
		layouts[shape] = true
		if key < 128:
			var x: Array[float] = []
			for p: Arena.Platform in arena.platforms:
				if p.home.x < 640 and p.home.y < Arena.FLOOR_Y and p.kind == Arena.Kind.ROOF:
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
	print("Arenas: %d distinct base layouts, 1024 seeds on both sizes" % layouts.size())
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


func _light() -> bool:
	var pinned := Arena.Rules.new()
	var dark := 0
	for key: int in 400:
		pinned.light = Arena.Rules.Light.DAY if key % 2 else Arena.Rules.Light.NIGHT
		var mixed := Arena.new(key, 4)
		var forced := Arena.new(key, 4, pinned)
		dark += int(mixed.night)
		if forced.night == bool(key % 2) or mixed.night != Arena.new(key, 4).night:
			push_error("Seed %d must repeat its light, and a pinned light must win" % key)
			return false
		if forced.spawns != mixed.spawns or forced.special().power != mixed.special().power:
			push_error("Pinning the light must not reroll map %d" % key)
			return false
	if dark < 80 or dark > 160:
		push_error("Most maps should be sunlit, with some at night. Got %d of 400 dark" % dark)
		return false
	return true


func _upper_stairs(count: int) -> bool:
	for key: int in 48:
		var arena := Arena.new(key, count)
		if arena.route != Arena.Route.STAIRS:
			continue
		var first := 2 if count == 4 else 0
		for id: int in [first, first + 1]:
			var start := arena.spawns[id]
			var body := Fighter.new(id, id % 2, start, arena)
			var seat := Controls.Seat.new(id)
			var outward := Controls.LEFT if id == first else Controls.RIGHT
			var inward := Controls.RIGHT if id == first else Controls.LEFT
			seat.button(outward, true)
			seat.button(Controls.JUMP, true)
			for tick: int in 42:
				body.advance(1.0 / 60, seat, arena)
				seat.pressed = 0
				if tick == 23 and (body.pos.y > start.y - 150 or not body.air_jump):
					push_error("Seed %d: P%d must have a full opening jump above the stairs" % [key, id + 1])
					return false
				if body.ground:
					break
			if body.ground not in [arena.circuit[2], arena.circuit[4]]:
				push_error("Seed %d: P%d missed the outer step" % [key, id + 1])
				return false
			var step := body.ground
			seat.button(outward, false)
			seat.button(Controls.JUMP, false)
			seat.button(inward, true)
			for tick: int in 72:
				if body.ground == step and absf(body.pos.x - step.pos.x) >= step.width * 0.5 - 16:
					seat.button(Controls.JUMP, true)
				body.advance(1.0 / 60, seat, arena)
				seat.pressed = 0
				if body.ground and body.ground != step:
					break
			if not body.ground or body.pos.y >= step.pos.y or body.ground.kind != Arena.Kind.ROOF:
				push_error("Seed %d: P%d missed the high return from the outer step" % [key, id + 1])
				return false
	return true


func _upper_canyon() -> bool:
	# The center roof rolls below the starts on the first map and above them on the second.
	for key: int in [57758, 27]:
		for id: int in [2, 3]:
			var arena := Arena.new(key, 4)
			var start := arena.spawns[id]
			var center := arena.circuit[0]
			var body := Fighter.new(id, id % 2, start, arena)
			var seat := Controls.Seat.new(id)
			for returning: bool in [false, true]:
				var goal := start if returning else center.pos
				var jump := 0 if returning else 22
				seat.button(Controls.LEFT, goal.x < body.pos.x)
				seat.button(Controls.RIGHT, goal.x > body.pos.x)
				for tick: int in 96:
					seat.button(Controls.JUMP, tick >= jump and tick < jump + 26)
					arena.advance(1.0 / 60)
					body.advance(1.0 / 60, seat, arena)
					seat.pressed = 0
					if body.gripping:
						push_error("Seed %d: P%d caught the Canyon wall heading to %s" % [key, id + 1, goal])
						return false
					if absf(body.pos.x - goal.x) < 12:
						break
				if absf(body.pos.x - goal.x) >= 12 or (not returning and body.ground != center):
					push_error("Seed %d: P%d missed the Canyon crossing to %s" % [key, id + 1, goal])
					return false
	return true


func _launch_chutes() -> bool:
	var districts := {}
	var worlds := [Arena.Rules.World.NORMAL, Arena.Rules.World.HEAVY, Arena.Rules.World.FLOAT, Arena.Rules.World.RUSH]
	for key: int in 48:
		var count := 2 + key % 3
		var arena := Arena.new(key, count)
		if arena.pods.is_empty():
			continue
		districts[arena.route] = true
		var crown := arena.floor_y
		for p: Arena.Platform in arena.platforms:
			if p.kind == Arena.Kind.ROOF:
				crown = minf(crown, p.pos.y)
		for pad: Vector2 in arena.pods:
			for offset: int in [0, 28, -28]:
				var start := Vector2(pad.x + offset, crown)
				for world: Arena.Rules.World in worlds:
					var stage := Arena.new(key, count)
					stage.set_world(world)
					var problem := _chute(stage, start)
					if problem:
						push_error("Seed %d, world %d, x%.1f: %s" % [key, world, start.x, problem])
						return false
	if districts.size() != Arena.Route.size():
		push_error("Need launch chutes in every district")
		return false
	return true


func _chute(arena: Arena, start: Vector2) -> String:
	var runner := _plunge(arena, start)
	if not runner or not runner.ground or runner.ground.kind != Arena.Kind.GLASS:
		return "the first drop must land on breakaway glass"
	var glass := runner.ground
	var seat := Controls.Seat.new()
	var outward := Controls.LEFT if start.x < arena.width / 2 else Controls.RIGHT
	# Stay at rest until the first tick without support.
	for tick: int in ceili(Arena.GLASS_WARNING * 60) + 24:
		arena.advance(1.0 / 60)
		seat.button(outward, not glass.solid)
		runner.advance(1.0 / 60, seat, arena)
		seat.pressed = 0
		if runner.gripping:
			break
	seat.button(Controls.JUMP, true)
	if not runner.gripping or runner.advance(1.0 / 60, seat, arena) != Fighter.Move.KICK:
		return "cannot catch the post and kick out of the collapsing chute"
	var chaser := _plunge(arena, start)
	seat = Controls.Seat.new()
	seat.button(Controls.JUMP, true)
	if not chaser or chaser.advance(1.0 / 60, seat, arena) != Fighter.Move.LAUNCH:
		return "after a break the chase must drop straight to the pad"
	return ""


func _plunge(arena: Arena, start: Vector2) -> Fighter:
	var body := Fighter.new(0, 0, start, arena)
	if not body.ground:
		return null
	var seat := Controls.Seat.new()
	seat.button(Controls.DROP, true)
	for tick: int in 90:
		arena.advance(1.0 / 60)
		body.advance(1.0 / 60, seat, arena)
		seat.pressed = 0
		if body.ground:
			break
	return body


func _express() -> bool:
	var rides := 0
	var plain := 0
	for key: int in 24:
		var arena := Arena.new(key, 4)
		var riders: Array[Fighter] = []
		for p: Arena.Platform in arena.platforms:
			if p.kind == Arena.Kind.LIFT and p != arena.lift:
				riders.append(Fighter.new(0, 0, p.pos, arena))
		if riders.is_empty():
			plain += 1
			continue
		if riders.size() != 2:
			push_error("Both flanks need the same express route")
			return false
		var seat := Controls.Seat.new()
		var start := riders[0].pos
		var carried := 0.0
		for tick: int in 300:
			arena.advance(1.0 / 60.0)
			for body: Fighter in riders:
				body.advance(1.0 / 60.0, seat, arena)
				if not body.ground or not body.pos.is_equal_approx(body.ground.pos):
					push_error("A hands-free rider slipped off the express")
					return false
			if absf(riders[0].pos.x + riders[1].pos.x - arena.width) > 0.1:
				push_error("Express platforms must follow mirrored paths")
				return false
			carried = maxf(carried, absf(riders[0].pos.x - start.x))
		if carried < 150:
			push_error("The extra lift must carry a rider to a different lane")
			return false
		seat.button(Controls.JUMP, true)
		if riders[0].advance(1.0 / 60.0, seat, arena) != Fighter.Move.JUMP:
			push_error("Jump must disengage from a moving express")
			return false
		rides += 1
	if not rides or not plain:
		push_error("Maps should vary between local lifts and express routes")
		return false
	return true


func _ffa_race(key: int, rules: Arena.Rules) -> String:
	var arena := Arena.new(key, 3, rules)
	var prize := arena.pickups[0]
	var target := prize.pos - Vector2(0, 24)
	var players: Array[Fighter] = []
	var inputs: Array[Controls.Seat] = []
	for id: int in 3:
		var spawn := arena.spawns[id]
		players.append(Fighter.new(id, id, spawn, arena))
		if absf(players[id].center().distance_to(target) - players[0].center().distance_to(target)) > 1:
			return "unequal three-way distances to the collectable center"
		inputs.append(Controls.Seat.new(id))
	# Run in from the high roofs or double-jump from below, without dashing.
	for tick: int in 90:
		arena.advance(1.0 / 60)
		for id: int in 3:
			var body := players[id]
			var seat := inputs[id]
			var dx := prize.pos.x - body.pos.x
			seat.button(Controls.LEFT, dx < -10)
			seat.button(Controls.RIGHT, dx > 10)
			seat.button(Controls.JUMP, arena.spawns[id].y > prize.pos.y and tick != 21)
			body.advance(1.0 / 60, seat, arena)
			seat.pressed = 0
		if prize.cooldown == 0:
			for body: Fighter in players:
				if body.center().distance_to(target) > 31:
					return "FFA start %d missed the opening charge" % body.id
			return ""
	return "opening prize did not charge"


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
	if arena.rules.wide and (arena.width < 2400 or arena.height < 1140):
		return "Wide needs more playable space on both axes"
	if not arena.rules.wide and Vector2(arena.width, arena.height) != Vector2(1280, 608):
		return "Compact must keep its original dimensions"
	var roofs: Array[Arena.Platform] = []
	var edges: Array[Arena.Platform] = []
	for p: Arena.Platform in arena.platforms:
		var clearance := 80 if p in arena.ferries else 140
		if p.left() < 0 or p.right() > arena.width or p.pos.y - Arena.TOP < clearance or p.pos.y > arena.floor_y:
			return "platform out of bounds or insufficient jump clearance at " + str(p.pos)
		# Make the real jumps without any help from temporary platforms.
		if p.kind != Arena.Kind.ROOF:
			p.solid = false
		elif p.pos.y == arena.floor_y and p != arena.floor_panel:
			edges.append(p)
		else:
			roofs.append(p)
	if edges.size() != 2 or edges[0].left() != 0 or edges[1].right() != arena.width:
		return "missing walk-through lane"
	for x: float in [arena.width * 0.25, arena.width * 0.75]:
		var falling := Fighter.new(0, 0, Vector2(x, arena.floor_y - 18), arena)
		var idle := Controls.Seat.new()
		for tick: int in 20:
			falling.advance(1.0 / 60, idle, arena)
		if falling.pos.y > 220 or falling.velocity.y < 600:
			return "missing open shaft at x%d" % x
	var reachable: Array[Arena.Platform] = [arena.floor_panel]
	for step: int in arena.platforms.size():
		var before := reachable.size()
		for p: Arena.Platform in roofs:
			if p in reachable:
				continue
			for lower: Arena.Platform in reachable:
				var gap := absf(p.home.x - lower.home.x) - (p.width + lower.width) * 0.5
				var rise := lower.home.y - p.home.y
				if rise > 0 and rise <= 265 and gap < 245 and _can_jump(lower, p, arena):
					reachable.append(p)
					break
		if before == reachable.size():
			break
	for p: Arena.Platform in roofs:
		if p not in reachable:
			return "isolated rooftop " + str(p.home)
	if arena.rules.wide:
		for side: int in [-1, 1]:
			var flank := false
			var lower := false
			for roof: Arena.Platform in reachable:
				var distance := (roof.pos.x - arena.width * 0.5) * side
				if distance > 800 and roof.pos.y < Arena.TOP + 240:
					flank = true
				if distance > 800 and roof.pos.y > arena.floor_y - 260:
					lower = true
			if not flank or not lower:
				return "the new outer blocks need permanent routes at both heights"
		for stop: Arena.Platform in arena.circuit:
			if stop not in reachable:
				return "a gate depends on optional terrain"
	for p: Arena.Platform in edges:
		var connected := false
		for other: Arena.Platform in reachable:
			if other.pos.y < p.pos.y and absf(other.pos.x - p.pos.x) < 425 and _can_jump(p, other, arena):
				connected = true
				break
		if not connected:
			return "no way up from the seam lane"
	for point: Vector2 in arena.spawns:
		if not _supported(point, reachable):
			return "unreachable spawn " + str(point)
		for gadget: Vector2 in arena.spikes + arena.doors + arena.pods:
			if arena.delta(point, gadget).length() < 75:
				return "device interferes with a safe spawn " + str(point)
		for other: Vector2 in arena.spawns:
			if point != other and arena.delta(point, other).length() < 220.0:
				return "spawn points are too close"
	if arena.caches.size() != 2 or arena.pickups.size() != 1:
		return "expected two crates and exactly one special slot"
	for crate: Arena.Cache in arena.caches:
		if not _supported(crate.pos, reachable) or absf(crate.pos.x - arena.width * 0.5) < 180:
			return "ammo cache needs a separate permanent route"
	if arena.caches[1].pos.x - arena.caches[0].pos.x < 360:
		return "ammo sites must stay distinct"
	var pad := arena.pickups[0]
	var seen := {}
	var first_refill := 0.0
	var center := arena.width * 0.5
	for stop: int in 3:
		if absf(pad.pos.x - center) > center * 0.55 or not _supported(pad.pos, reachable) or seen.has(pad.pos.y):
			return "prize must visit three accessible roofs in the central lanes"
		if stop == 0 and pad.pos.x != center:
			return "both teams need a centered opening shield"
		if stop == 1:
			first_refill = pad.pos.x - center
		if stop == 2 and (absf(first_refill) < 150 or signf(first_refill) * (pad.pos.x - center) > -150):
			return "each reload must require more than a single dash from the previous prize"
		seen[pad.pos.y] = true
		pad.take()
	return ""


func _climb(key: int, broken: bool) -> int:
	var rules := Arena.Rules.new()
	rules.wide = false
	var arena := Arena.new(key, 4, rules)
	var roofs: Array[Arena.Platform] = []
	for panel: Arena.Platform in arena.platforms:
		if panel.home.x < 640 and panel.home.y < Arena.FLOOR_Y and panel.kind == Arena.Kind.ROOF:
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
	var margin := 32 if start.pos.y == arena.rails[0].y else 14
	var x := clampf(target.pos.x, start.left() + margin, start.right() - margin)
	if target.is_block():
		# Rise beside a solid wall and steer in only after clearing the lip.
		var side := -1 if start.pos.x <= target.pos.x else 1
		x = clampf(target.pos.x + side * (target.width * 0.5 + 24), start.left() + margin, start.right() - margin)
	for double: bool in [false, true]:
		var body := Fighter.new(0, 0, Vector2(x, start.pos.y), arena)
		var seat := Controls.Seat.new(0)
		seat.button(Controls.JUMP, true)
		for tick: int in 80:
			if double and tick == 23:
				seat.button(Controls.JUMP, false)
				seat.button(Controls.JUMP, true)
			# Release into the landing rather than climbing back up its post.
			var at_rail := body.wall != 0 and body.overlaps_x(target)
			if target.is_block() and body.pos.y > target.pos.y:
				at_rail = absf(body.pos.x - target.pos.x) < target.width * 0.5 + 40
			seat.button(Controls.LEFT, not at_rail and target.pos.x < body.pos.x - 8)
			seat.button(Controls.RIGHT, not at_rail and target.pos.x > body.pos.x + 8)
			body.advance(1.0 / 60, seat, arena)
			seat.pressed = 0
			if body.ground == target:
				return true
			if body.ground:
				break
	return false


func _supported(point: Vector2, roofs: Array[Arena.Platform]) -> bool:
	for p: Arena.Platform in roofs:
		if point.y == p.home.y and point.x > p.left() + 12 and point.x < p.right() - 12:
			return true
	return false
