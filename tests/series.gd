extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Series = preload("res://game/series.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")

var failures := 0


func _initialize() -> void:
	var game := _duel(Series.Mode.LAST)
	if game.arena.pickups.size() != 1:
		_fail("There must be only one contested prize on the whole map")
	var victim := game.fighters[1]
	if Cast.Pulse.new(game.fighters[0], victim.center(), Vector2.RIGHT).contact(victim) != Fighter.Hit.KO:
		_fail("One clean hit on an unshielded player must be lethal")
	game = _duel(Series.Mode.LAST)
	_play_map(game, 0)
	if game.round_winner != 0 or game.scores[0] != 1 or game.fighters[1].hp != 0:
		_fail("The default attack must be able to end a duel and score a survival point")
	_check_sides()
	_shared_frame()
	_frame_hops()
	_frame_near_seam()
	_frame_drop()
	_frame_returns()
	_rotating_starts()
	_shared_gun()
	_prize_race()
	_crate_lane()
	_cache_visits()
	_worlds()
	_grid_prize()
	_closest_claim()
	_shield_supply()
	_shield_break()
	_returning_volley()
	_moving_disc()
	_cover()
	_post_exposure()
	_cover_order()
	_moving_cover()
	_seam_contacts()
	_orb_seam()
	_orb_activation()
	_transfer()
	_retracting_teeth()
	_dash_contacts()
	_front_guard()
	_entry_guard()
	_returning_guard()
	_guard_after_break()
	_independent_catches()
	_guard_ties()
	_stacked_guards()
	_buffer_counters()
	_cooling_counter()
	_complete_series()
	_timed_return()
	_objective_returns()
	_end_tether()
	_hot_desk()
	_desk_starts()
	_punch_run()
	_payday()
	_unclaimed_jobs()
	_district_streaks()
	_team_trades()
	_synchronized_surges()
	_empty_hands()
	quit(failures)


func _shared_frame() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(Controls.CPU if id == 3 else id)
	var game := Series.new(inputs, 108, Series.Mode.SLAYER)
	var stage := game.arena
	var roof := stage.circuit[0].pos
	for id: int in 4:
		game.fighters[id] = Fighter.new(id, id % 2, roof + Vector2(id * 40 - 60, 0), stage)
	_ticks(game, 68)
	var overview := stage.view
	_ticks(game, 12)
	if stage.view.x.x > overview.x.x + 0.1:
		_fail("A close opening should ease in, not cut away from the map")
	_ticks(game, 168)
	var close := stage.view
	if close.x.x < 0.94 or (close * roof).distance_to(Vector2(640, 392)) > 110:
		_fail("A sustained four-way fight should fill the frame: %s" % close)
		return
	inputs.seats[1].button(Controls.JUMP, true)
	_ticks(game, 60)
	if close != stage.view:
		_fail("A short excursion within the group should not pump the view")
	for id: int in [0, 3]:
		inputs.seats[id].button(Controls.LEFT if id == 0 else Controls.RIGHT, true)
		inputs.seats[id].button(Controls.DODGE, true)
	var previous := stage.view
	for tick: int in 250:
		for id: int in [0, 3]:
			# Take off from the supply roofs to clear the striped posts.
			inputs.seats[id].button(Controls.JUMP, tick >= 52 and tick < 90)
		_ticks(game, 1)
		for body: Fighter in game.fighters:
			var screen := stage.view * body.center()
			if screen.x < 0 or screen.x > 1280 or screen.y < 88 or screen.y > 696:
				_fail("The shared view lost P%d at %s" % [body.id + 1, screen])
				return
		if absf(previous.x.x - stage.view.x.x) > 0.022:
			_fail("The view snapped on split tick %d" % tick)
			return
		previous = stage.view
		if game.fighters[0].pos.x < 50 and game.fighters[3].pos.x > stage.width - 50:
			if stage.view != overview:
				_fail("Opposite physical edges must reveal the entire arena")
			return
	_fail("The split did not reach both physical edges")


func _frame_hops() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 108, Series.Mode.RUN)
	_ticks(game, 68 + 150)
	var settled := game.arena.view
	var pilot := game.fighters[0]
	var roof := pilot.ground
	for frame: int in 50:
		inputs.seats[0].button(Controls.JUMP, frame < 9)
		_ticks(game, 1)
		if game.arena.view != settled:
			_fail("A hop inside the group must not pull back as if falling through a solid roof")
			return
	if pilot.ground != roof:
		_fail("The short hop should finish on the starting roof")
	game.fighters[0] = Fighter.new(0, 0, game.arena.lift.pos, game.arena)
	for frame: int in 180:
		_ticks(game, 1)
		if game.arena.view.x.x < settled.x.x - 0.01:
			_fail("The center lift alone should not make the camera zoom in and out")
			return
	# The pilot's feet are supported even four pixels beyond the bridge lip.
	game = Series.new(inputs, 108, Series.Mode.RUN)
	for id: int in 4:
		game.fighters[id] = Fighter.new(id, id % 2, Vector2(1518 - 40 * id, 982), game.arena)
	_ticks(game, 68 + 180)
	settled = game.arena.view
	roof = game.fighters[0].ground
	for tick: int in 30:
		inputs.seats[0].button(Controls.JUMP, tick == 0)
		_ticks(game, 1)
		if game.arena.view.x.x != settled.x.x:
			_fail("A hop returning to the bridge lip should not trigger a pullback")
			return
	if not roof or game.fighters[0].ground != roof:
		_fail("The pilot should return to the same supported overhang")


func _frame_near_seam() -> void:
	for dash: bool in [true, false]:
		var inputs := Controls.new()
		for id: int in 2:
			inputs.seats[id].assign(id)
		var game := Series.new(inputs, 108, Series.Mode.RUN)
		var stage := game.arena
		var overview := stage.view
		var start := stage.floor_panel.pos
		if dash:
			start = Vector2(164, stage.spawns[0].y)
		else:
			stage.set_world(Arena.Rules.World.HEAVY)
		for id: int in 2:
			game.fighters[id] = Fighter.new(id, id, start + Vector2(40 * id, 0), stage)
		_ticks(game, 68 + 180)
		if not dash and stage.view.x.x < 0.58:
			_fail("A close fight on the center floor should zoom in before anyone drops")
		inputs.seats[0].button(Controls.LEFT, dash)
		inputs.seats[0].button(Controls.DODGE if dash else Controls.DROP, true)
		var screen := Vector2(640, 392)
		for tick: int in 12:
			var before := stage.view.affine_inverse() * screen
			_ticks(game, 1)
			if (stage.view * before).distance_to(screen) > 18:
				_fail("A fast crossing from rest should not snap the camera: %s" % start)
				break
		if stage.view != overview or game.fighters[0].pos.distance_to(start) < 900:
			_fail("The camera should be fully open as the pilots split across the seam")


func _frame_drop() -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var options := Arena.Rules.new()
	options.lifts = false
	var game := Series.new(inputs, 97, Series.Mode.RUN, options)
	var stage := game.arena
	var overview := stage.view
	stage.set_world(Arena.Rules.World.HEAVY)
	# Follow one another off the lower step over the right-hand shaft.
	for id: int in 2:
		game.fighters[id] = Fighter.new(id, id, Vector2(1744 - id * 32, 1150), stage)
	_ticks(game, 68 + 150)
	var screen := Vector2(640, 392)
	for tick: int in 42:
		inputs.seats[0].button(Controls.DROP, tick == 0)
		inputs.seats[1].button(Controls.DROP, tick == 5)
		var before := stage.view.affine_inverse() * screen
		_ticks(game, 1)
		if (stage.view * before).distance_to(screen) > 18:
			_fail("A fast drop through the bottom should not yank the view on arrival")
			return
		if game.fighters[0].center().y < 150 and game.fighters[1].center().y > stage.bottom - 110:
			if stage.view != overview:
				_fail("Opposite vertical edges need the full arena, too")
			_ticks(game, 150)
			if stage.view.x.x < 0.75:
				_fail("Follow both pilots back in after they regroup")
			return
	_fail("The staggered drop did not straddle the vertical seam")


func _frame_returns() -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var options := Arena.Rules.new()
	options.respawn = 1
	options.doors = false
	var game := Series.new(inputs, 103, Series.Mode.SLAYER, options)
	var stage := game.arena
	var left := stage.circuit[2].pos
	for id: int in 2:
		game.fighters[id] = Fighter.new(id, id, left + Vector2(id * 48, 0), stage)
	_ticks(game, 68 + 180)
	for id: int in 2:
		game.pulses.append(Cast.Pulse.new(game.fighters[1 - id], game.fighters[id].center(), Vector2.UP))
	_ticks(game, 1)
	if game.fighters[0].hp or game.fighters[1].hp:
		_fail("Expected both pilots out before the shared return")
	var screen := Vector2(640, 392)
	for tick: int in 60:
		var before := stage.view.affine_inverse() * screen
		_ticks(game, 1)
		if (stage.view * before).distance_to(screen) > 18:
			_fail("Open up for both returning seats before they reappear")
			return
	for body: Fighter in game.fighters:
		if not body.entry or not Rect2(32, 120, 1216, 544).has_point(stage.view * body.center()):
			_fail("Both returning pilots need room on screen")
	# A loose check can close one start while the other pilot occupies the other.
	game = Series.new(inputs, 38, Series.Mode.PAY, options)
	stage = game.arena
	var survivor := game.fighters[1]
	game.job.cash = game.fighters[0].center()
	var out := Fighter.new(0, 0, survivor.pos + Vector2(32, 0), stage)
	game.fighters[0] = out
	_ticks(game, 68 + 150)
	game.pulses.append(Cast.Pulse.new(survivor, out.center(), Vector2.UP))
	_ticks(game, 60)
	var last_center := stage.view.affine_inverse() * screen
	_ticks(game, 1)
	var reserve := game.fighters[0]
	if not reserve.entry or reserve.pos in stage.spawns or (stage.view * last_center).distance_to(screen) > 18:
		_fail("A return on a reserve roof must not yank the camera off the survivor")


func _transfer() -> void:
	for in_path: bool in [true, false]:
		var controls := Controls.new()
		controls.seats[0].assign(0)
		controls.seats[1].assign(1)
		var rules := Arena.Rules.new()
		rules.pods = false
		rules.spikes = false
		var game := Series.new(controls, 108, Series.Mode.SLAYER, rules)
		var stage := game.arena
		var here := stage.doors[0]
		var there := stage.doors[1]
		var pilot := Fighter.new(0, 0, here, stage)
		game.fighters[0] = pilot
		pilot.power = 7
		var point := here + stage.delta(here, there) * 0.5 if in_path else there
		game.fighters[1] = Fighter.new(1, 1, stage.wrap_point(point + Vector2(76, 10)), stage)
		_ticks(game, 68)
		Cast.fire(pilot, game.pulses)
		var seat := controls.seats[0]
		seat.button(Controls.DROP, true)
		_ticks(game, 1)
		if pilot.pos.distance_to(there) > 6 or not pilot.ground:
			_fail("A Down press on the door must cross directly to the linked roof")
			return
		if bool(game.fighters[1].hp) != in_path:
			_fail("An orbit after transfer can hit at the destination, not across the unseen chord")
		if in_path:
			_ticks(game, 45)
			seat.button(Controls.DROP, false)
			seat.button(Controls.DROP, true)
			_ticks(game, 1)
			if pilot.pos.x < stage.width * 0.5:
				_fail("Holding or re-tapping Down cannot bounce between doors without leaving")


func _retracting_teeth() -> void:
	for escape: bool in [false, true]:
		var inputs := Controls.new()
		inputs.seats[0].assign(0)
		inputs.seats[1].assign(1)
		var rules := Arena.Rules.new()
		rules.pods = false
		rules.doors = false
		var game := Series.new(inputs, 92, Series.Mode.SLAYER, rules)
		var stage := game.arena
		for id: int in 2:
			game.fighters[id] = Fighter.new(id, id, stage.spikes[id], stage)
		game.fighters[1].shielded = true
		_ticks(game, 68)
		var warning := []
		game.event.connect(func(kind: StringName, _id: int, _other: int, _at: Vector2, _v: int) -> void:
			if kind == &"teeth":
				warning.append(true)
		)
		for tick: int in 300:
			_ticks(game, 1)
			if warning:
				break
		if not warning or not game.fighters[0].hp:
			_fail("Retracting spikes must signal before becoming dangerous")
			return
		_ticks(game, 55)
		if not game.fighters[0].hp:
			_fail("The spike warning must leave nearly a second for a response")
		if escape:
			inputs.seats[0].button(Controls.DODGE, true)
		_ticks(game, 75)
		if bool(game.fighters[0].hp) != escape or game.scores.max():
			_fail("Dash must clear a rising trap, and a hazard cannot score a rival KO")
		if game.fighters[1].hp != 1 or game.fighters[1].shielded:
			_fail("A single extension can break a shield or KO, not both")


func _timed_return() -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.respawn = 2
	rules.seconds = 15
	var game := Series.new(inputs, 108, Series.Mode.SLAYER, rules)
	_ticks(game, 68)
	var first := game.fighters[1]
	game.pulses.append(Cast.Pulse.new(game.fighters[0], first.center(), Vector2.RIGHT))
	_ticks(game, 1)
	inputs.seats[1].button(Controls.ATTACK, true)
	_ticks(game, 89)
	var waiting := game.arena.view.x.x
	_ticks(game, 30)
	if game.arena.view.x.x > waiting + 0.01:
		_fail("Do not zoom in on the survivor just before the other pilot comes back")
	if game.phase != Series.Phase.PLAY or game.fighters[1].hp or game.scores[0] != 1:
		_fail("A timed Slayer KO scores but must not end the map or return a player early")
		return
	_ticks(game, 1)
	var back := game.fighters[1]
	if back.hp != 1 or back.ammo != 5 or back.power != first.power or game.arena.delta(back.pos, game.fighters[0].pos).length() < 250:
		_fail("Respawn at the configured time with fresh shots, the map's gun and room to move")
		return
	game.pulses.append(Cast.Pulse.new(game.fighters[0], back.center(), Vector2.RIGHT))
	_ticks(game, 2)
	if back.hp != 1 or back.ammo != 5:
		_fail("Spawn protection must stop an overlapping shot and a held attack must not carry over")
	inputs.seats[1].button(Controls.ATTACK, false)
	inputs.seats[1].aim = Vector2.UP
	inputs.seats[1].button(Controls.ATTACK, true)
	game.pulses.append(Cast.Pulse.new(game.fighters[0], back.center(), Vector2.RIGHT))
	_ticks(game, 1)
	if back.ammo != 4 or back.hp != 0 or game.scores[0] != 2:
		_fail("A new cast should be available immediately but ends spawn protection")
	_ticks(game, 775)
	if game.phase != Series.Phase.PLAY:
		_fail("A timed map cannot end before its clock")
	_ticks(game, 1)
	if game.phase != Series.Phase.RESULT or game.round_winner != 0 or game.edge:
		_fail("Timed rounds settle on map KOs at the bell, without a closing grid")
	_ticks(game, 6700)
	if game.phase != Series.Phase.DONE or game.map != 7 or game.winner != 0:
		_fail("Timed Slayer must finish after seven maps including ties")
	inputs.release_devices()
	game = Series.new(inputs, 108, Series.Mode.LAST, rules)
	_ticks(game, 68)
	game.pulses.append(Cast.Pulse.new(game.fighters[0], game.fighters[1].center(), Vector2.RIGHT))
	_ticks(game, 1)
	if game.phase != Series.Phase.RESULT or game.scores[0] != 1:
		_fail("Slayer respawns must never change Last Man Standing")


func _objective_returns() -> void:
	for mode: Series.Mode in [Series.Mode.RUN, Series.Mode.DESK]:
		for trade: bool in [false, true]:
			var inputs := Controls.new()
			inputs.seats[0].assign(0)
			inputs.seats[1].assign(1)
			var rules := Arena.Rules.new()
			rules.respawn = 1
			var game := Series.new(inputs, 1, mode, rules)
			_ticks(game, 68)
			if mode == Series.Mode.RUN:
				game.fighters[0] = Fighter.new(0, 0, game.job.stop.pos, game.arena)
				_ticks(game, 1)
			else:
				_ticks(game, 300)
				# Force one return site onto the live desk even when opening sites are clear.
				game.arena.spawns[0] = game.job.stop.pos
			var left := game.fighters[0]
			var right := game.fighters[1]
			game.pulses.append(Cast.Pulse.new(right, left.center(), Vector2.UP))
			if trade:
				game.pulses.append(Cast.Pulse.new(left, right.center(), Vector2.UP))
			_ticks(game, 60)
			if game.fighters[0].hp or bool(game.fighters[1].hp) == trade:
				_fail("A one-second return must not happen early")
				continue
			_ticks(game, 1)
			var a := game.fighters[0]
			var b := game.fighters[1]
			if not a.entry or not b.hp or (trade and not b.entry) or game.arena.delta(a.pos, b.pos).length() < 150:
				_fail("Separate returns from live or returning opponents: %s, trade=%s, %s / %s" % [Series.MODE_NAMES[mode], trade, a.pos, b.pos])
			if mode == Series.Mode.RUN:
				if a.pos != game.arena.spawns[0] or game.job.inside or game.scores != [1, 0, 0, 0]:
					_fail("Use the free start outside the gate without awarding a stamp")
			else:
				_ticks(game, 80)
				if not a.ground or not b.ground or game.scores.max() or game.job.owner >= 0:
					_fail("Find a safe permanent roof when the desk and opponent block both starts")


func _end_tether() -> void:
	for power: int in [167, 145, 200]: # Frost Echo Orbit, Frost Spin, Haste Late Fee.
		var inputs := Controls.new()
		inputs.seats[0].assign(0)
		inputs.seats[1].assign(1)
		var rules := Arena.Rules.new()
		rules.respawn = 1
		var game := Series.new(inputs, 2026, Series.Mode.SLAYER, rules)
		var arena := game.arena
		var start := arena.floor_panel.pos - Vector2(142, 0)
		var original := Fighter.new(0, 0, start, arena)
		game.fighters[0] = original
		game.fighters[1] = Fighter.new(1, 1, start + Vector2(284, 0), arena)
		original.power = power
		_ticks(game, 68)
		arena.set_world(Arena.Rules.World.SLOW)
		# Send the disc down the open lane, away from the bridge overhead.
		inputs.seats[0].aim = Vector2.RIGHT if power == 200 else (Vector2.LEFT if power == 145 else Vector2.UP)
		inputs.seats[0].button(Controls.ATTACK, true)
		game.pulses.append(Cast.Pulse.new(game.fighters[1], original.center(), Vector2.LEFT))
		_ticks(game, 60)
		if original.hp or game.pulses.is_empty():
			_fail("A KO must not erase the old life's in-flight cast")
			continue
		_ticks(game, 1)
		var back := game.fighters[0]
		if not back.hp or back.center().distance_to(original.center()) < 120:
			_fail("The old and new bodies must be separate")
		if power == 167 and (game.pulses.size() != 1 or game.pulses[0].pos.distance_to(original.center()) > 140):
			_fail("Keep the launched orb in flight but dissolve the still-orbiting echo on return")
		if power == 145 and game.pulses:
			_fail("A disc cannot continue homing to an absent pilot")
		_ticks(game, 26)
		var expected := 1 if power == 200 else 0
		if game.scores != [expected, 1, 0, 0] or back.haste or not back.hp:
			_fail("Detached attacks can score for the original side but never buff or sweep to a new life")


func _hot_desk() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 108, Series.Mode.DESK)
	var roof := game.job.stop
	_ticks(game, 68)
	for id: int in [0, 2]:
		game.fighters[id] = Fighter.new(id, 0, roof.pos + Vector2(id * 36 - 36, 0), game.arena)
	_ticks(game, 60)
	if game.scores != [2, 0, 0, 0]:
		_fail("Two colleagues on the same desk must not earn double time")
	game.fighters[1] = Fighter.new(1, 1, roof.pos, game.arena)
	_ticks(game, 60)
	if game.scores != [2, 0, 0, 0]:
		_fail("A contested desk pays neither side")
	game.fighters[1] = Fighter.new(1, 1, game.arena.spawns[1], game.arena)
	_ticks(game, 29)
	for id: int in [0, 2]:
		game.pulses.append(Cast.Pulse.new(game.fighters[1], game.fighters[id].center(), Vector2.UP))
	_ticks(game, 1)
	if game.scores != [2, 0, 0, 0] or game.phase != Series.Phase.PLAY:
		_fail("Resolve KOs before work time, without scoring kills or ending the shift")
	_ticks(game, 151)
	if game.job.stop == roof or not game.fighters[0].hp or not game.fighters[2].hp:
		_fail("Move the desk after five seconds and bring back both pilots by default")


func _desk_starts() -> void:
	for count: int in [2, 3, 4]:
		var inputs := Controls.new()
		for id: int in count:
			inputs.seats[id].assign(id)
		for wide: bool in [false, true]:
			for lifts: bool in [false, true]:
				var rules := Arena.Rules.new()
				rules.wide = wide
				rules.lifts = lifts
				rules.seconds = 15
				var idle := Series.new(inputs, 108, Series.Mode.DESK, rules)
				_ticks(idle, 3200)
				if idle.scores.max() or idle.phase != Series.Phase.DONE:
					_fail("Idle starts earned desk points: %dP, wide=%s, lifts=%s, %s" % [count, wide, lifts, idle.scores])

	var players := Controls.new()
	players.seats[0].assign(0)
	players.seats[1].assign(1)
	var game := Series.new(players, 1, Series.Mode.DESK)
	_ticks(game, 68 + 299)
	var next := game.job.upcoming
	game.fighters[0] = Fighter.new(0, 0, next.pos, game.arena)
	_ticks(game, 31)
	if game.scores != [1, 0, 0, 0]:
		_fail("Pre-positioning inside NEXT must earn time immediately when it lights")
	game.fighters[1] = Fighter.new(1, 1, next.pos - Vector2(24, 0), game.arena)
	_ticks(game, 30)
	if game.job.owner != Series.Objective.CONTESTED or game.scores != [1, 0, 0, 0]:
		_fail("An opposing pilot between the lit posts must contest the shortened desk")


func _punch_run() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 108, Series.Mode.RUN)
	_ticks(game, 68)
	var gate := game.job.stop
	var preview := game.job.upcoming
	for id: int in [0, 1, 2]:
		game.fighters[id] = Fighter.new(id, id % 2, gate.pos, game.arena)
	game.fighters[3] = Fighter.new(3, 1, preview.pos, game.arena)
	_ticks(game, 1)
	if game.scores != [1, 1, 0, 0] or game.job.stop != preview:
		_fail("A tied arrival stamps once per side, then opens the previewed gate")
	_ticks(game, 36)
	if game.scores != [1, 1, 0, 0] or game.job.stop != preview:
		_fail("A runner camping in the next gate must actually leave it and re-enter")
	var direction := Controls.RIGHT if preview.pos.x < game.arena.width * 0.5 else Controls.LEFT
	inputs.seats[3].button(direction, true)
	_ticks(game, 13)
	inputs.seats[3].button(direction, false)
	inputs.seats[3].button(Controls.LEFT if direction == Controls.RIGHT else Controls.RIGHT, true)
	_ticks(game, 12)
	if game.scores != [1, 2, 0, 0] or game.job.stop == preview:
		_fail("A fresh pass through the gate should stamp immediately")
	var victim := Fighter.new(0, 0, game.job.stop.pos, game.arena)
	game.fighters[0] = victim
	game.pulses.append(Cast.Pulse.new(game.fighters[1], victim.center(), Vector2.UP))
	_ticks(game, 1)
	if game.scores != [1, 2, 0, 0] or victim.hp:
		_fail("A same-frame knockout must interrupt a stamp")


func _payday() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 24, Series.Mode.PAY)
	_ticks(game, 68)
	var carrier := Fighter.new(2, 0, game.job.stop.pos, game.arena)
	game.fighters[2] = carrier
	_ticks(game, 1)
	if game.job.carrier != carrier or game.shot_ready(carrier):
		_fail("Touching the paycheck must identify its carrier and close their shot cue")
		return
	inputs.seats[2].button(Controls.ATTACK, true)
	inputs.seats[2].button(Controls.DODGE, true)
	_ticks(game, 59)
	if game.scores != [1, 0, 0, 0] or carrier.ammo != 5 or carrier.pos == game.job.stop.pos:
		_fail("A carrier can escape and earn team pay, but cannot shoot")
	var lost := carrier.center()
	game.fighters[1].power = 0
	game.pulses.append(Cast.Pulse.new(game.fighters[1], lost, Vector2.UP))
	_ticks(game, 1)
	if game.scores != [1, 0, 0, 0] or game.job.carrier or game.arena.delta(lost, game.job.cash).length() > 16:
		_fail("A KO at the pay tick must drop the check, not pay either side")
	var rival := Fighter.new(3, 1, carrier.pos, game.arena)
	game.fighters[3] = rival
	_ticks(game, 31)
	if game.job.carrier != rival or game.scores != [1, 1, 0, 0]:
		_fail("A rival must be able to recover a dropped check and score for the other side")


func _unclaimed_jobs() -> void:
	for mode: Series.Mode in [Series.Mode.DESK, Series.Mode.RUN, Series.Mode.PAY]:
		var inputs := Controls.new()
		for id: int in [0, 2, 3]:
			inputs.seats[id].assign(id)
		var rules := Arena.Rules.new()
		rules.seconds = 15
		var game := Series.new(inputs, 108, mode, rules)
		for i: int in 3:
			for id: int in game.fighters.size():
				var pilot := game.players[id]
				game.fighters[id] = Fighter.new(pilot, pilot, game.arena.caches[0].pos, game.arena)
			for tick: int in 1100:
				_ticks(game, 1)
				if game.map != i + 1 or game.phase == Series.Phase.DONE:
					break
		if game.phase != Series.Phase.DONE or game.map != 3 or game.winner != -1 or game.scores.max():
			_fail("Idle three-way shifts should draw after three maps, without spawn points")


func _crate_lane() -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.cache_delay = 2
	rules.cache_amount = 3
	rules.start_form = 5
	rules.shield = false
	rules.forms = 0
	rules.worlds = 0
	var game := Series.new(inputs, 108, Series.Mode.LAST, rules)
	if not game.arena.pickups.is_empty():
		_fail("Switching every special off must leave only the two crates")
		return
	var crates := game.arena.caches
	if crates.size() != 2:
		_fail("Two permanent ammo sites must remain when specials are off")
		return
	var stock := []
	game.event.connect(func(kind: StringName, id: int, _who: int, _p: Vector2, count: int) -> void:
		if kind == &"ammo":
			stock.append([id, count])
	)
	for id: int in 2:
		game.fighters[id] = Fighter.new(id, id, crates[id].pos, game.arena)
	var left := game.fighters[0]
	var right := game.fighters[1]
	var suit := left.power
	left.ammo = 0
	inputs.seats[0].aim = Vector2.UP
	_ticks(game, 68)
	inputs.seats[0].button(Controls.ATTACK, true)
	_ticks(game, 1)
	right.ammo = 4
	_ticks(game, 1)
	if stock != [[0, 3], [1, 1]] or left.ammo != 3 or right.ammo != 5 or left.power != suit or left.shielded or not game.pulses.is_empty():
		_fail("Independent ammo-only crates should respect cap, loadout and dry-input rules")
	left.pos.x += 70
	_ticks(game, 115)
	left.pos.x -= 70
	_ticks(game, 2)
	if left.ammo != 3:
		_fail("A 2 second crate must not restock before the selected time")
	_ticks(game, 4)
	if left.ammo != 5 or stock.size() != 3:
		_fail("A recharging crate must open independently after the configured delay")


func _cache_visits() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.cache_amount = 1
	rules.cache_delay = 1
	rules.respawn = 1
	var game := Series.new(inputs, 108, Series.Mode.SLAYER, rules)
	var left := game.arena.caches[0].pos
	for id: int in [0, 2]:
		game.fighters[id] = Fighter.new(id, 0, left, game.arena)
		game.fighters[id].ammo = 0
	var first := game.fighters[0]
	var second := game.fighters[2]
	_ticks(game, 68 + 130)
	if first.ammo != 1 or second.ammo != 1:
		_fail("Two stationary teammates must each get just one refill per visit: %d / %d" % [first.ammo, second.ammo])
	first.ground = null
	first.pos = game.arena.caches[1].pos
	_ticks(game, 1)
	if first.ammo != 2 or second.ammo != 1:
		_fail("The other crate remains available without unlocking a stationary partner")
	first.ground = null
	first.pos = left
	_ticks(game, 65)
	if first.ammo != 3 or second.ammo != 1:
		_fail("Only the teammate who left may claim another refill")
	game.arena.set_world(Arena.Rules.World.FLIP)
	_ticks(game, 1)
	game.arena.set_world(Arena.Rules.World.NORMAL)
	_ticks(game, 5)
	if first.ammo != 3 or second.ammo != 1:
		_fail("Flipping the same visit around a stationary hitbox cannot refresh a crate")
	game.pulses.append(Cast.Pulse.new(game.fighters[1], first.center(), Vector2.UP))
	_ticks(game, 60)
	if first.hp or second.ammo != 1:
		_fail("A KO must not clear a stationary partner's lock")
	# Return directly to the crate so leaving cannot hide a stale visit.
	game.arena.spawns[0] = left
	game.fighters[2] = Fighter.new(2, 0, game.arena.spawns[2], game.arena)
	_ticks(game, 1)
	var back := game.fighters[0]
	back.ammo = 0
	_ticks(game, 1)
	if back == first or back.pos != left or back.ammo != 1:
		_fail("A returning fighter can refill on the same spot after a KO")


func _worlds() -> void:
	var distances := []
	for rule: int in Arena.Rules.WORLD_NAMES.size():
		var inputs := Controls.new()
		for id: int in 2:
			inputs.seats[id].assign(id)
		var options := Arena.Rules.new()
		options.start_form = 0
		options.shield = true
		options.first = Arena.Rules.First.WORLD
		options.worlds = (1 << (rule - 1)) if rule else 0
		options.forms = 1 << 2
		options.duration = 4
		options.special_delay = 2
		var game := Series.new(inputs, 70, Series.Mode.LAST, options)
		var pad := game.arena.pickups[0]
		var body := Fighter.new(0, 0, pad.pos, game.arena)
		game.fighters[0] = body
		var called: Array[int] = []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, data: int) -> void:
			if kind == &"world":
				called.append(data)
		)
		_ticks(game, 68 + 82)
		if not rule:
			if Series.Powers.family(body.power) != 3 or not body.shielded:
				_fail("With worlds off only the selected suit should appear")
		elif called != [rule] or body.power or body.shielded:
			_fail("The requested world must activate alone, got %s for %d" % [called, rule])
			continue
		var start := body.center()
		inputs.seats[0].button(Controls.JUMP, true)
		inputs.seats[0].button(Controls.RIGHT, true)
		if rule == Arena.Rules.World.SLOW:
			inputs.seats[0].aim = Vector2.RIGHT
			inputs.seats[0].button(Controls.ATTACK, true)
		_ticks(game, 16)
		distances.append(body.center() - start)
		if rule == Arena.Rules.World.SLOW and (game.pulses.is_empty() or absf(game.pulses[0].age - 0.13333) > 0.001):
			_fail("Slow Mail should slow projectiles only")
		if not rule:
			continue
		if rule == Arena.Rules.World.FLIP and body.velocity.y <= 0:
			_fail("Jump under inverted gravity must point down")
		var wait := pad.cooldown
		_ticks(game, 180)
		if wait != pad.cooldown or called != [rule] or game.arena.pickups.size() != 1:
			_fail("The special slot should stay locked during an active world")
		_ticks(game, 60)
		if called != [rule, 0] or pad.cooldown >= wait or not pad.shield or Series.Powers.family(pad.power) != 3:
			_fail("After expiry the next enabled special should resume charging, not stack")
	if distances.size() == 6:
		if distances[1].y >= distances[0].y or distances[2].y <= distances[0].y or distances[3].y < 70:
			_fail("Jump did not reflect low, high and inverted gravity: %s" % [distances])
		if distances[4].x < distances[0].x * 1.19 or not distances[5].is_equal_approx(distances[0]):
			_fail("Rush Hour must accelerate only running; Slow Mail must not slow pilots")


func _rotating_starts() -> void:
	var controls := Controls.new()
	var ids := [0, 2, 3]
	var devices := [Controls.WASD, 7, Controls.CPU]
	for i: int in ids.size():
		controls.seats[ids[i]].assign(devices[i])
	var openings := {}
	for key: int in range(108, 111):
		var game := Series.new(controls, key, Series.Mode.LAST)
		var visited := [[], [], []]
		for round_index: int in 3:
			for i: int in ids.size():
				var body := game.fighters[i]
				if body.id != ids[i] or body.side != ids[i] or controls.seats[body.id].source != devices[i]:
					_fail("Rotating starts must not move seats, sides or input bindings")
					return
				var start := game.arena.spawns.find(body.pos)
				if start < 0 or start in visited[i]:
					_fail("P%d must visit each FFA start once in three maps" % (body.id + 1))
					return
				visited[i].append(start)
			if round_index == 2:
				break
			for tick: int in 2400:
				_ticks(game, 1)
				if game.phase == Series.Phase.RESULT:
					break
			var score := game.scores.duplicate()
			_ticks(game, 90)
			if game.map != round_index + 2 or game.scores != score:
				_fail("FFA scores must stay with the same players on the next map")
				return
		openings[visited[0][0]] = true
	if openings.size() != 3:
		_fail("The match seed must vary the opening FFA assignment")


func _shared_gun() -> void:
	const Powers := Series.Powers
	for mode: Series.Mode in [Series.Mode.LAST, Series.Mode.SLAYER]:
		for warm_up: bool in [true, false]:
			var inputs := Controls.new()
			for id: int in 2:
				inputs.seats[id].assign(id)
			var rules := Arena.Rules.new()
			rules.warm_up = warm_up
			var game := Series.new(inputs, 110, mode, rules)
			# P1 takes every map, so a side is halfway to winning from the third.
			for map: int in range(1, 5):
				var dealt := game.fighters[0].power
				var full := rules.starting_power(game.arena.map_seed)
				var one_shot := warm_up and map <= (2 if mode == Series.Mode.LAST else 3)
				if not dealt or game.fighters[1].power != dealt or game.fighters[0].shielded or game.fighters[1].shielded:
					_fail("Everyone must start map %d with the same special gun and no shield" % map)
				if Powers.family(dealt) != Powers.family(full) or Powers.effect(dealt) != Powers.effect(full):
					_fail("Warm Up must keep map %d's suit and effect" % map)
				if Powers.pattern(dealt) != (Powers.Pattern.HEAVY if one_shot else Powers.pattern(full)):
					_fail("Map %d in mode %d, Warm Up %s, dealt pattern %d of %d" % [map, mode, warm_up, Powers.pattern(dealt), Powers.pattern(full)])
				_ticks(game, 68)
				game.fighters[0].power = 0
				game.pulses.append(Cast.Pulse.new(game.fighters[0], game.fighters[1].center(), Vector2.RIGHT))
				_ticks(game, 101)


func _prize_race() -> void:
	var winners := [0, 0]
	for key: int in 16:
		var game := _duel(Series.Mode.LAST, key)
		var pad := game.arena.pickups[0]
		var point := pad.pos
		var form := pad.power
		var rung: Array[Vector2] = []
		game.event.connect(func(kind: StringName, _a: int, _b: int, at: Vector2, _v: int) -> void:
			if kind == &"gong":
				rung.append(at)
		)
		for id: int in 2:
			game.fighters[id] = Fighter.new(id, id, point + Vector2(-12 if id == 0 else 12, 0), game.arena)
		_ticks(game, 68 + 60)
		if rung or game.fighters.any(func(b: Fighter) -> bool: return b.shielded):
			_fail("The central prize must allow both roofs time to approach")
		_ticks(game, 25)
		if rung != [point]:
			_fail("The gong must ring once, where the prize is, when it's ready: %s" % [rung])
		var claimed := game.fighters.filter(func(b: Fighter) -> bool: return b.shielded)
		if claimed.size() != 1 or claimed[0].power != form or claimed[0].ammo != 1 or pad.pos == point or pad.cooldown <= 0:
			_fail("Simultaneous arrival must grant a single shield, form and charge and move the prize")
			return
		winners[claimed[0].id] += 1
	if winners != [8, 8]:
		_fail("Seat order must not decide every tied pickup")


func _empty_hands() -> void:
	var game := _duel(Series.Mode.SLAYER, 32)
	var casts := []
	game.event.connect(func(kind: StringName, id: int, _b: int, _p: Vector2, _data: int) -> void:
		if kind == &"cast":
			casts.append(id)
	)
	_ticks(game, 68)
	for id: int in 2:
		game.controls.seats[id].aim = Vector2.UP
		game.controls.seats[id].button(Controls.ATTACK, true)
	_ticks(game, 61)
	var pad := game.arena.pickups[0]
	var actor := game.fighters[0]
	if pad.cooldown <= 0:
		_fail("Spending both opening shots must not skip the shield race")
	actor.pos = pad.pos
	actor.ground = null
	var seat := game.controls.seats[0]
	# Squeeze again while empty, including the exact collection tick.
	for tick: int in 30:
		seat.button(Controls.ATTACK, false)
		seat.button(Controls.ATTACK, true)
		_ticks(game, 1)
		if actor.shielded:
			break
	_ticks(game, 60)
	if casts != [0, 1] or actor.ammo != 1 or not actor.shielded:
		_fail("Held fire or dry presses must not spend a prize refill")
	seat.aim = Vector2.RIGHT
	seat.button(Controls.ATTACK, false)
	seat.button(Controls.ATTACK, true)
	_ticks(game, 1)
	if casts != [0, 1, 0] or actor.ammo != 0 or game.pulses.size() != 3:
		_fail("A fresh press should pay once for the whole three-pulse Stack")
	_ticks(game, 52)
	if pad.cooldown <= 0 or game.pulses.is_empty() or game.arena.caches.any(func(c: Arena.Cache) -> bool: return c.cooldown > 0):
		_fail("An empty board can race for both crates while the disc returns, without skipping the prize timer")
	if actor.ammo != 0 or game.fighters[1].ammo != 0:
		_fail("A dry board must not grant passive ammo")


func _grid_prize() -> void:
	var game := _duel(Series.Mode.SLAYER)
	var pad := game.arena.pickups[0]
	game.fighters[0] = Fighter.new(0, 0, pad.pos, game.arena)
	_ticks(game, 68 + 90)
	var form := pad.power
	var start := pad.pos
	for id: int in 2:
		game.fighters[id] = Fighter.new(id, id, game.arena.floor_panel.pos + Vector2(80 if id else -80, 0), game.arena)
		game.fighters[id].ammo = 0
	_ticks(game, 60 * 29)
	if minf(pad.pos.x, Arena.WIDTH - pad.pos.x) <= game.edge or pad.power != form or pad.shield or pad.cooldown > 0:
		_fail("The closing grid must not strand, replace or re-lock an unclaimed reload at %s" % start)
		return
	var runner := Fighter.new(0, 0, pad.pos, game.arena)
	runner.ammo = 0
	game.fighters[0] = runner
	_ticks(game, 1)
	if not runner.ammo or runner.shielded or runner.power != form or minf(pad.pos.x, Arena.WIDTH - pad.pos.x) <= game.edge:
		_fail("After the grid closes, the one-shot race should keep moving between safe roofs")


func _closest_claim() -> void:
	var game := _duel(Series.Mode.LAST)
	var pad := game.arena.pickups[0]
	var empty := Fighter.new(0, 0, pad.pos, game.arena)
	var rival := Fighter.new(1, 1, pad.pos + Vector2.RIGHT * 28, game.arena)
	game.fighters = [empty, rival]
	empty.ammo = 0
	empty.shielded = true
	_ticks(game, 68 + 88)
	if not empty.ammo or not empty.shielded or rival.shielded:
		_fail("An empty player on the prize must not lose it to a more distant rival")
	if empty.strike(0, Vector2.LEFT) != Fighter.Hit.HURT or empty.shielded:
		_fail("Refreshing ammo must not stack a second shield")


func _shield_supply() -> void:
	var game := _duel(Series.Mode.SLAYER)
	var pad := game.arena.pickups[0]
	var rival := game.fighters[1]
	rival.ammo = 0
	game.fighters[0] = Fighter.new(0, 0, pad.pos, game.arena)
	_ticks(game, 68 + 125)
	var pilot := game.fighters[0]
	game.pulses.append(Cast.Pulse.new(rival, pilot.center(), Vector2.LEFT))
	_ticks(game, 1)
	if not pilot.hp or pilot.shielded:
		_fail("The opening prize must save a single clean hit")
	pilot.ammo = 0
	var next := pad.power
	var empty := Fighter.new(1, 1, pad.pos, game.arena)
	empty.ammo = 0
	game.fighters[1] = empty
	_ticks(game, 250)
	if empty.ammo != 1 or empty.power != next or empty.shielded or pilot.shielded:
		_fail("Later charges must grant a new form and a shot, not another shield trade")
	game.pulses.append(Cast.Pulse.new(pilot, empty.center(), Vector2.UP))
	_ticks(game, 1)
	if empty.hp or game.round_winner != 0:
		_fail("A clean hit ends the fight after a later recharge")


func _shield_break() -> void:
	for delay: int in [0, 12]:
		var inputs := Controls.new()
		for id: int in 4:
			inputs.seats[id].assign(id)
		var game := Series.new(inputs, 108, Series.Mode.SLAYER)
		_ticks(game, 68)
		var target := game.fighters[0]
		target.shielded = true
		game.pulses.append(Cast.Pulse.new(game.fighters[1], target.center(), Vector2.LEFT))
		_ticks(game, delay)
		game.pulses.append(Cast.Pulse.new(game.fighters[3], target.center(), Vector2.DOWN))
		_ticks(game, 1)
		if target.shielded or (target.hp > 0) != (delay == 0):
			_fail("Block an instant double hit, but not a separate shot after the break flash")


func _returning_volley() -> void:
	var game := _duel(Series.Mode.LAST)
	game.fighters[0] = Fighter.new(0, 0, Vector2(504, Arena.FLOOR_Y), game.arena)
	game.fighters[1] = Fighter.new(1, 1, Vector2(604, Arena.FLOOR_Y), game.arena)
	var target := game.fighters[1]
	target.shielded = true
	game.fighters[0].power = 225 # Staggered discs, each with an outward and a return pass.
	_ticks(game, 68)
	game.controls.seats[0].button(Controls.ATTACK, true)
	_ticks(game, 140)
	if not target.hp or target.shielded or target.protection > 0 or not game.pulses.is_empty():
		_fail("Neither the delayed lanes nor returning discs can KO after breaking a shield")
	game.pulses.append(Cast.Pulse.new(game.fighters[0], target.center(), Vector2.DOWN))
	_ticks(game, 1)
	if target.hp:
		_fail("Protection against a volley must not make the player immune to the next one")


func _moving_disc() -> void:
	var game := _duel(Series.Mode.SLAYER)
	var runner := Fighter.new(0, 0, Vector2(120, Arena.FLOOR_Y), game.arena)
	var rival := Fighter.new(1, 1, Vector2(1240, Arena.FLOOR_Y), game.arena)
	game.fighters = [runner, rival]
	runner.power = 1 # Throw right, then run left through the seam past the rival.
	_ticks(game, 68)
	var seat := game.controls.seats[0]
	seat.aim = Vector2.RIGHT
	seat.button(Controls.ATTACK, true)
	_ticks(game, 1)
	seat.button(Controls.LEFT, true)
	_ticks(game, 35)
	if not rival.hp or runner.pos.x >= rival.pos.x or runner.pos.x < 1064:
		_fail("The outbound disc must miss while its owner runs behind the rival")
	_ticks(game, 25)
	if rival.hp or rival.impact.x > -0.99 or game.scores[0] != 1:
		_fail("The returning disc must follow its moving owner back through the seam")


func _cover() -> void:
	for kind: Arena.Kind in [Arena.Kind.ROOF, Arena.Kind.LIFT, Arena.Kind.GLASS]:
		for flipped: bool in [false, true]:
			var game := _duel(Series.Mode.SLAYER)
			var stage := game.arena
			stage.platforms.clear()
			stage.rails.clear()
			var panel := Arena.Platform.new(640, 400, 160, kind)
			stage.platforms.append(panel)
			if flipped:
				stage.set_world(Arena.Rules.World.FLIP)
			var source := Fighter.new(0, 0, panel.pos, stage)
			var target := Fighter.new(1, 1, panel.pos + Vector2(0, 70 * stage.down), stage)
			game.fighters = [source, target]
			game.phase = Series.Phase.PLAY
			game.controls.seats[0].aim = Vector2.DOWN * stage.down
			game.controls.seats[0].button(Controls.ATTACK, true)
			_ticks(game, 6)
			if bool(target.hp) != (kind != Arena.Kind.GLASS) or game.pulses:
				_fail("Only glass should pass a shot fired into either face: kind %d, flip %s" % [kind, flipped])
	var duel := _duel(Series.Mode.SLAYER, 73)
	var wall := duel.arena.blocks[0]
	var y := wall.surface(-1) - 30
	duel.fighters[0] = Fighter.new(0, 0, Vector2(wall.left() - 20, y), duel.arena)
	duel.fighters[1] = Fighter.new(1, 1, Vector2(wall.right() + 20, y), duel.arena)
	duel.phase = Series.Phase.PLAY
	duel.controls.seats[0].aim = Vector2.RIGHT
	duel.controls.seats[0].button(Controls.ATTACK, true)
	_ticks(duel, 1)
	if duel.fighters[0].volley != 1 or duel.pulses or not duel.fighters[1].hp:
		_fail("The full side of a steel box must block shots, not just its top")


func _post_exposure() -> void:
	for flank: int in [1, -1]:
		for exposed: bool in [true, false]:
			var inputs := Controls.new()
			for id: int in 2:
				inputs.seats[id].assign(id)
			var game := Series.new(inputs, 42, Series.Mode.PAY)
			var stage := game.arena
			var post := stage.rails[2 if flank > 0 else 3]
			var start := Vector2(post.x + 6 * flank, 274)
			var carrier := Fighter.new(0, 0, start, stage)
			game.fighters[0] = carrier
			# Shoot level from the high roof or from the far side of the same ledge.
			var side := flank if exposed else -flank
			var distance := 466 if exposed else 80
			game.fighters[1] = Fighter.new(1, 1, post + Vector2(distance * side, 0), stage)
			game.job.cash = carrier.center()
			_ticks(game, 69)
			inputs.seats[0].button(Controls.DROP, true)
			_ticks(game, 40)
			if game.job.carrier != carrier or not carrier.ground or carrier.ground.kind != Arena.Kind.GLASS:
				_fail("Expected the carrier to drop onto intact chute glass")
				return
			_ticks(game, 70)
			if not carrier.ground or carrier.pos.y != post.y:
				_fail("A neutral drop near the post must settle on the ledge, not its cap")
				return
			inputs.seats[1].aim = Vector2(-side, 0)
			inputs.seats[1].button(Controls.ATTACK, true)
			_ticks(game, 36)
			if bool(carrier.hp) == exposed or game.pulses or game.fighters[1].volley != 1:
				_fail("A chute carrier must be vulnerable only from the exposed face: flank %d, exposed %s, feet %s" % [flank, exposed, carrier.pos])
				return


func _cover_order() -> void:
	var duel := _duel(Series.Mode.SLAYER)
	var roof := duel.arena.floor_panel.pos
	duel.phase = Series.Phase.PLAY
	duel.arena.rails.assign([roof])
	duel.fighters[0] = Fighter.new(0, 0, roof - Vector2(25, 0), duel.arena)
	duel.fighters[1] = Fighter.new(1, 1, roof - Vector2(15, 0), duel.arena)
	duel.controls.seats[0].button(Controls.ATTACK, true)
	_ticks(duel, 1)
	if duel.fighters[1].hp:
		_fail("A point-blank rival on this side of the post must be hit before the muzzle clips it")
	duel = _duel(Series.Mode.SLAYER)
	duel.phase = Series.Phase.PLAY
	duel.arena.platforms.assign([duel.arena.floor_panel])
	duel.fighters[0] = Fighter.new(0, 0, roof, duel.arena)
	duel.fighters[0].power = 47 # Pincer Orb Boss extends beyond half the compact height.
	duel.controls.seats[0].aim = Vector2.DOWN
	duel.controls.seats[0].button(Controls.ATTACK, true)
	for tick: int in 40:
		_ticks(duel, 1)
		for pulse: Cast.Pulse in duel.pulses:
			if pulse.primary_volley < 0 and pulse.live():
				_fail("The long Pincer tether must not check the opposite route around the seam")
				return
	for front: bool in [false, true]:
		var game := _duel(Series.Mode.SLAYER)
		var stage := game.arena
		stage.platforms.clear()
		stage.rails.assign([Vector2(4, 400)])
		game.phase = Series.Phase.PLAY
		var source := game.fighters[0]
		game.fighters[1] = Fighter.new(1, 1, Vector2(1256 if front else 18, 376), stage)
		var shot := Cast.Pulse.new(source, Vector2(1220, 360), Vector2.RIGHT)
		shot.velocity.x = 5400
		game.pulses.append(shot)
		_ticks(game, 1)
		if not game.pulses.is_empty() or bool(game.fighters[1].hp) == front:
			_fail("A fast wrap shot must hit only on the near side of the post, front=%s" % front)
	for power: int in [2, 4, 8, 41]: # Wave, blink, delayed blast and Pincer.
		var game := _duel(Series.Mode.SLAYER)
		var lane := game.arena.floor_panel.pos
		game.arena.rails.assign([lane])
		game.phase = Series.Phase.PLAY
		game.fighters[0] = Fighter.new(0, 0, lane - Vector2(48, 0), game.arena)
		game.fighters[1] = Fighter.new(1, 1, lane + Vector2(18, 0), game.arena)
		game.fighters[0].power = power
		game.controls.seats[0].button(Controls.ATTACK, true)
		_ticks(game, 60)
		if not game.fighters[1].hp or game.pulses:
			_fail("A post should stop the entire attack, power %d" % power)


func _moving_cover() -> void:
	var stage := Arena.new(108, 2, _compact())
	var source := Fighter.new(0, 0, Vector2(360, 340), stage)
	stage.platforms.clear()
	stage.rails.clear()
	var lift := Arena.Platform.new(640, 400, 100, Arena.Kind.LIFT)
	stage.platforms.append(lift)
	lift.ride(Vector2(646, 400))
	var diagonal := Cast.Pulse.new(source, Vector2(578, 399), Vector2(1, -1).normalized())
	diagonal.velocity = Vector2(900, -300)
	diagonal.advance(1.0 / 60, stage)
	if not diagonal.blocked:
		_fail("An express corner must intercept during the tick even if the end poses miss")
	source.power = 6
	lift.ride(Vector2(646, 396))
	var coin := Cast.Pulse.new(source, Vector2(640, 394), Vector2.DOWN)
	coin.advance(1.0 / 60, stage)
	lift.ride(Vector2(646, 392))
	coin.advance(1.0 / 60, stage)
	if coin.blocked or coin.velocity.y >= 0 or coin.pos.y >= 391:
		_fail("Cashback must rebound clear of a rising lift, not stick or tunnel")


func _seam_contacts() -> void:
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(1, -1).normalized()]:
		var controls := Controls.new()
		for id: int in 3:
			controls.seats[id].assign(id)
		var game := Series.new(controls, 108, Series.Mode.SLAYER, _compact())
		var start := Vector2(640, 392)
		var end := start
		if direction.x:
			start.x = 1276 if direction.x > 0 else 4
			end.x = 8 if direction.x > 0 else 1272
		if direction.y:
			start.y = 692 if direction.y > 0 else 92
			end.y = 96 if direction.y > 0 else 688
		_ticks(game, 68)
		game.fighters[1] = Fighter.new(1, 1, end + Vector2(0, 16), game.arena)
		game.fighters[2] = Fighter.new(2, 2, Vector2(640, 408), game.arena)
		game.pulses.append(Cast.Pulse.new(game.fighters[0], start, direction))
		_ticks(game, 1)
		if game.fighters[1].hp or not game.fighters[2].hp or game.scores[0] != 1:
			_fail("Only the adjacent image should be hit at the seam, direction %s" % direction)
		if game.fighters[1].impact.dot(direction) < 0.99:
			_fail("The impact should follow the shot through the seam, not the long chord")


func _orb_seam() -> void:
	# Inside the empty center, on the ring, and beyond it on the release line.
	for x: int in [10, 46, 112]:
		var game := _duel(Series.Mode.SLAYER, 166)
		game.fighters[0] = Fighter.new(0, 0, Vector2(1250, Arena.FLOOR_Y), game.arena)
		var rival := Fighter.new(1, 1, Vector2(x, Arena.FLOOR_Y), game.arena)
		game.fighters[1] = rival
		game.fighters[0].power = 167 # Frost Echo Orb Boss.
		_ticks(game, 68)
		game.controls.seats[0].aim = Vector2.RIGHT
		game.controls.seats[0].button(Controls.ATTACK, true)
		_ticks(game, 1)
		if (rival.hp == 0) != (x == 46):
			_fail("Only the wrapped ring should hit at launch, rival x=%d" % x)
			continue
		_ticks(game, 38)
		if (rival.hp > 0) != (x == 10):
			_fail("The released orb should hit ahead but spare the empty center, rival x=%d" % x)


func _orb_activation() -> void:
	var game := _duel(Series.Mode.SLAYER, 108)
	var source := Fighter.new(0, 0, Vector2(1120, Arena.FLOOR_Y), game.arena)
	var rival := Fighter.new(1, 1, Vector2(5, Arena.FLOOR_Y), game.arena)
	game.fighters = [source, rival]
	source.power = 23 # Echo Orb Boss.
	var seat := game.controls.seats[0]
	seat.aim = Vector2.RIGHT
	_ticks(game, 68)
	seat.button(Controls.ATTACK, true)
	_ticks(game, 1)
	seat.button(Controls.RIGHT, true)
	seat.button(Controls.DODGE, true)
	_ticks(game, 22)
	if source.pos.x >= 200 or not rival.hp:
		_fail("A delayed orbit must not hit the empty space between the old launch point and the moving caster")


func _synchronized_surges() -> void:
	for key: int in [1, 2, 3, 8]:
		var controls := Controls.new()
		for id: int in 3:
			controls.seats[id].assign(id)
			controls.seats[id].button(Controls.LEFT if id != 1 else Controls.RIGHT, true)
		var game := Series.new(controls, key, Series.Mode.LAST)
		# Brace against a post, not the open edge. Dodge only inside the grid:
		# an empty dash takes longer to recover than the interval between beats.
		var rail := game.arena.rails[0] + Vector2.RIGHT * Arena.RAIL_REACH
		for id: int in 3:
			var point := Vector2(game.arena.width - rail.x, rail.y) if id == 1 else rail
			game.fighters[id] = Fighter.new(id, id, point, game.arena)
		var beat := Series.SHRINK + Series.SURGE_PERIOD
		for tick: int in 2400:
			var tap := game.elapsed + 1.0 / 60 >= beat
			if tap:
				beat += Series.SURGE_PERIOD
			for seat: Controls.Seat in controls.seats:
				seat.button(Controls.DODGE, tap and game.edge + 1 >= rail.x)
			_ticks(game, 1)
			if game.elapsed < Series.BLACKOUT:
				for player: Fighter in game.fighters:
					if player.hp != Fighter.FULL_HP:
						_fail("Surge fixture lost HP before blackout at %.3fs" % game.elapsed)
						return
			if game.phase == Series.Phase.RESULT:
				break
		if game.phase != Series.Phase.RESULT or game.round_winner != -1 or game.scores.max() != 0:
			_fail("Perfect synchronized surge dodges must still end in a blackout draw, seed %d" % key)


func _complete_series() -> void:
	for rules: Series.Mode in [Series.Mode.LAST, Series.Mode.SLAYER]:
		var game := _duel(rules)
		var seeds := {}
		var maps := 4 if rules == Series.Mode.LAST else 7
		for i: int in maps:
			seeds[game.arena.map_seed] = true
			_play_map(game, 0 if i < 4 else 1)
			if rules == Series.Mode.SLAYER:
				var credit := [1, 0, 0, 0] if i < 4 else [0, 1, 0, 0]
				if game.map_kos != credit:
					_fail("Slayer intermission must show only this map's credited KO")
			_ticks(game, 100)
		if seeds.size() != maps or game.phase != Series.Phase.DONE or game.winner != 0:
			_fail("Wrong end or repeated map in mode %d: %s" % [rules, game.scores])
		if game.scores[0] != 4 or game.scores[1] != maps - 4:
			_fail("Scores must persist across every map, even after a Slayer clinch")
	var tied := _duel(Series.Mode.SLAYER)
	for tick: int in 17000:
		tied.step(1.0 / 60)
		if tied.phase == Series.Phase.DONE:
			break
	if tied.map != 7 or tied.winner != -1 or tied.scores.max() != 0 or tied.phase != Series.Phase.DONE:
		_fail("Seven symmetrical blackouts must be a draw without credited kills")
	if tied.map_kos.max() != 0:
		_fail("No KO credit for surviving the grid")


func _district_streaks() -> void:
	# These original schedules had seven Uptowns and five consecutive Cuts.
	var schedules := [
		[17, 104746, 209475, 314204, 418933, 523662, 628391],
		[1, 104730, 209459, 314188, 418917, 523646, 628375],
	]
	for schedule: Array in schedules:
		var game := _duel(Series.Mode.SLAYER, schedule[0])
		var routes: Array[Arena.Route] = []
		var changed: Array[int] = []
		for key: int in schedule:
			var arena := game.arena
			if routes.size() >= 2 and routes[-2] == arena.route and routes[-1] == arena.route:
				_fail("Seed %d repeats a district three times at map %d" % [schedule[0], game.map])
				break
			routes.append(arena.route)
			if arena.map_seed != key:
				changed.append(game.map)
				var replay := Arena.new(arena.map_seed, 2, game.rules)
				if arena.route != replay.route or arena.spawns != replay.spawns:
					_fail("A replacement must replay from its own seed")
				if arena.pickups[0].power != Arena.new(key, 2, game.rules).pickups[0].power:
					_fail("A replacement must keep the original opening power")
			_play_map(game, 0)
			_ticks(game, 90)
		if changed != ([3, 6] if schedule[0] == 17 else [3]):
			_fail("Only third consecutive districts should change, seed %d changed %s" % [schedule[0], changed])


func _team_trades() -> void:
	for mode: Series.Mode in [Series.Mode.SLAYER, Series.Mode.LAST]:
		var game := _duel(mode)
		for i: int in [2, 3]:
			game.controls.seats[i].assign(i)
		game = Series.new(game.controls, 18, mode)
		_ticks(game, 68)
		for i: int in Fighter.FULL_HP:
			for body: Fighter in game.fighters:
				var enemy := game.fighters[body.id ^ 1]
				game.pulses.append(Cast.Pulse.new(enemy, body.center(), Vector2(enemy.facing, 0)))
			_ticks(game, 22)
		var expected := 2 if mode == Series.Mode.SLAYER else 0
		if game.phase != Series.Phase.RESULT or game.round_winner != -1 or game.scores != [expected, expected, 0, 0]:
			_fail("A full team trade must credit all four KOs in Slayer but no survival point")
		if mode == Series.Mode.SLAYER and game.map_kos != [2, 2, 0, 0]:
			_fail("Double team wipes must credit each side's KOs in the intermission")
		for body: Fighter in game.fighters:
			var scorer := (body.id ^ 1) if mode == Series.Mode.SLAYER else -1
			if body.ko_by != scorer:
				_fail("Each 2v2 Slayer victim must name the rival who scored, even in a trade")
		_ticks(game, 90)
		for body: Fighter in game.fighters:
			if body.ko_by != -1:
				_fail("The next map must open without KO labels")


func _dash_contacts() -> void:
	for offset: int in [-1, 0, 3, 4, 5, 10, 11, 15]:
		var game := _duel(Series.Mode.LAST)
		var cues := []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind in [&"absorb", &"perfect"]:
				cues.append(kind)
		)
		_ticks(game, 68)
		var runner := game.fighters[0]
		if offset >= 0:
			game.controls.seats[0].button(Controls.DODGE, true)
			_ticks(game, offset)
		var incoming := Cast.Pulse.new(game.fighters[1], runner.center(), Vector2.RIGHT)
		game.pulses.append(incoming)
		_ticks(game, 1)
		var protected := offset >= 0 and offset < 11
		if not incoming.dead or (runner.hp == Fighter.FULL_HP) != protected:
			_fail("Wrong contact result at dash offset %d" % offset)
		if protected and (runner.absorbed <= 0 or runner.velocity.y != 0 or runner.velocity.x < 700):
			_fail("An absorbed hit must not knock back the runner")
		var precise := protected and offset <= 3
		if cues.has(&"absorb") != protected or cues.has(&"perfect") != precise:
			_fail("Wrong contact tell at dash +%d" % offset)
		if protected and (runner.recharge <= 0.37) != precise:
			_fail("Only a precisely timed absorb should refund recovery")
		if offset == 3:
			var flash := runner.perfect_flash
			game.pulses.append(Cast.Pulse.new(game.fighters[1], runner.center(), Vector2.RIGHT))
			_ticks(game, 1)
			if cues != [&"absorb", &"perfect", &"absorb"] or not is_equal_approx(runner.recharge, 0.37 - 1.0 / 60):
				_fail("An ordinary follow-up must not repeat the perfect reward or sound")
			if runner.perfect_flash >= flash or runner.perfect_flash < 0.19:
				_fail("An ordinary follow-up must neither restart nor erase the gold flash")
			_ticks(game, 13)
			if runner.perfect_flash > 0.0:
				_fail("Gold feedback must expire after the brief perfect window")


func _front_guard() -> void:
	for front: int in [1, 3]:
		for direction: int in [-1, 1]:
			for scenario: Array in [[0, true], [5, true], [6, true], [1, true], [2, true], [2, false]]:
				var power: int = scenario[0]
				var guard: bool = scenario[1]
				var inputs := Controls.new()
				for i: int in 4:
					inputs.seats[i].assign(i)
				var game := Series.new(inputs, 108, Series.Mode.SLAYER)
				_ticks(game, 68)
				var back := 4 - front
				var lane := game.arena.floor_panel.pos
				var heading := Vector2(direction, 0)
				game.fighters[front] = Fighter.new(front, 1, lane + heading * 31, game.arena)
				game.fighters[back] = Fighter.new(back, 1, lane + heading * 34, game.arena)
				var source := game.fighters[0]
				source.power = power
				game.pulses.append(Cast.Pulse.new(source, lane - Vector2(0, 16), heading))
				if guard:
					inputs.seats[front].button(Controls.DODGE, true)
				_ticks(game, 1)
				if not guard:
					if game.fighters[front].hp or game.fighters[back].hp:
						_fail("An unguarded Hype wave must still hit both players")
				elif game.fighters[front].absorbed <= 0 or game.fighters[back].hp != Fighter.FULL_HP:
					_fail("P%d should guard P%d from power %d, direction %d" % [front + 1, back + 1, power, direction])


func _entry_guard() -> void:
	for dash: bool in [false, true]:
		var inputs := Controls.new()
		for id: int in 4:
			inputs.seats[id].assign(id)
		var rules := Arena.Rules.new()
		rules.respawn = 1
		var game := Series.new(inputs, 108, Series.Mode.SLAYER, rules)
		_ticks(game, 68)
		game.pulses.append(Cast.Pulse.new(game.fighters[0], game.fighters[1].center(), Vector2.UP))
		_ticks(game, 61)
		var guard := game.fighters[1]
		var heading := Vector2(-guard.facing, 0)
		game.fighters[0] = Fighter.new(0, 0, guard.pos - heading * 40, game.arena)
		game.fighters[0].power = 10 # Hype Fan
		game.fighters[3] = Fighter.new(3, 1, guard.pos + heading * 6, game.arena)
		guard.ammo = 1
		inputs.seats[0].aim = heading
		inputs.seats[0].button(Controls.ATTACK, true)
		inputs.seats[1].button(Controls.DODGE, dash)
		_ticks(game, 1)
		if not guard.entry or not guard.hp or bool(game.fighters[3].hp) != dash:
			_fail("Only an active dash during entry can stop a Fan for a teammate, dash=%s" % dash)
		if guard.ammo != (2 if dash else 1) or (dash and not game.pulses.is_empty()):
			_fail("An entry guard must absorb three pulses for one credit; passive entry gets none")


func _returning_guard() -> void:
	for dash: bool in [false, true]:
		var inputs := Controls.new()
		for id: int in 4:
			inputs.seats[id].assign(id)
		var rules := Arena.Rules.new()
		rules.respawn = 1
		var game := Series.new(inputs, 108, Series.Mode.SLAYER, rules)
		_ticks(game, 68)
		game.arena.set_world(Arena.Rules.World.SLOW)
		var start := game.arena.spawns[1]
		var victim := Fighter.new(1, 1, start - Vector2(345, 0), game.arena)
		game.fighters[1] = victim
		game.fighters[0].power = 2
		var wave := Cast.Pulse.new(game.fighters[0], victim.center(), Vector2.RIGHT)
		game.pulses.append(wave)
		_ticks(game, 61)
		if victim.hp or not game.fighters[1].entry or not wave.live():
			_fail("The Slow Mail wave must outlive the fighter it knocked out")
			continue
		game.fighters[3] = Fighter.new(3, 1, start + Vector2(2, 0), game.arena)
		inputs.seats[1].button(Controls.DODGE, dash)
		_ticks(game, 8)
		if wave.dead != dash or bool(game.fighters[3].hp) != dash:
			_fail("A returning pilot can guard a partner even from the same wave, dash=%s" % dash)


func _guard_after_break() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 108, Series.Mode.SLAYER, _compact())
	var guard := Fighter.new(1, 1, Vector2(650, Arena.FLOOR_Y), game.arena)
	guard.shielded = true
	guard.ammo = 0
	game.fighters[0] = Fighter.new(0, 0, Vector2(520, Arena.FLOOR_Y), game.arena)
	game.fighters[0].power = 213 # Echo Buzz CEO.
	inputs.seats[0].aim = Vector2(1, -0.09).normalized() # Clear the floor on the low weave.
	game.fighters[1] = guard
	game.fighters[3] = Fighter.new(3, 1, Vector2(764, Arena.FLOOR_Y), game.arena)
	_ticks(game, 68)
	inputs.seats[0].button(Controls.ATTACK, true)
	_ticks(game, 31)
	if not guard.hp or guard.shielded:
		_fail("The first pulse must break the shield")
	inputs.seats[1].button(Controls.DODGE, true)
	_ticks(game, 23)
	if not guard.ammo or not game.fighters[3].hp:
		_fail("A perfect dash into the echo after a shield break should reload and save the partner")


func _independent_catches() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 108, Series.Mode.SLAYER)
	_ticks(game, 68)
	var defender := game.fighters[1]
	defender.ammo = 0
	for id: int in [0, 2]:
		var shooter := game.fighters[id]
		game.fighters[id] = Fighter.new(id, shooter.side, defender.pos - Vector2(40, 0), game.arena)
		game.fighters[id].power = 10
		inputs.seats[id].aim = Vector2.RIGHT
		inputs.seats[id].button(Controls.ATTACK, true)
	inputs.seats[1].button(Controls.DODGE, true)
	_ticks(game, 1)
	if defender.ammo != 2 or not game.pulses.is_empty():
		_fail("Two opponents' simultaneous Fans must pay two charges even at equal volley numbers")


func _guard_ties() -> void:
	for guard: int in [1, 3]:
		for direction: int in [-1, 1]:
			for behind: float in [0.0, 0.00006, 0.01]:
				var inputs := Controls.new()
				for id: int in 4:
					inputs.seats[id].assign(id)
				var game := Series.new(inputs, 108, Series.Mode.SLAYER)
				_ticks(game, 68)
				var ally := 4 - guard
				var lane := game.arena.floor_panel.pos
				var heading := Vector2(direction, 0)
				var target := lane + heading * 34
				# After one dash step the guard is level, one float step behind, or clearly behind.
				var start := target + heading * (15.0 + behind)
				game.fighters[guard] = Fighter.new(guard, 1, start, game.arena)
				game.fighters[ally] = Fighter.new(ally, 1, target, game.arena)
				game.fighters[0].power = 0
				inputs.seats[guard].button(Controls.DODGE, true)
				game.pulses.append(Cast.Pulse.new(game.fighters[0], lane - Vector2(0, 16), heading))
				_ticks(game, 1)
				var saved := behind < 0.01
				if (game.fighters[guard].absorbed > 0) != saved or (game.fighters[ally].hp == Fighter.FULL_HP) != saved:
					_fail("Guard tie depends on seat or steals a nearer hit: P%d, heading %d, gap %.5f" % [guard + 1, direction, behind])


func _stacked_guards() -> void:
	for early_id: int in [0, 2]:
		for gap: float in [0.0, 2.0]:
			var inputs := Controls.new()
			for id: int in 4:
				inputs.seats[id].assign(id)
			var game := Series.new(inputs, 108, Series.Mode.SLAYER)
			_ticks(game, 68)
			var early := game.fighters[early_id]
			inputs.seats[early.id].button(Controls.DODGE, true)
			_ticks(game, 4)
			var fresh := Fighter.new(2 - early.id, early.side, early.pos - Vector2(gap, 0), game.arena)
			game.fighters[fresh.id] = fresh
			inputs.seats[fresh.id].button(Controls.DODGE, true)
			game.pulses.append(Cast.Pulse.new(game.fighters[1], early.center() + Vector2(40, 0), Vector2.LEFT))
			_ticks(game, 1)
			if gap == 0:
				if early.absorbed > 0 or not fresh.precise or fresh.recharge > 0.37:
					_fail("Only the fresh P%d guard should earn the tied perfect" % (fresh.id + 1))
			elif early.absorbed <= 0 or early.precise or fresh.absorbed > 0:
				_fail("A fresh guard behind P%d must not steal the front absorb" % (early.id + 1))


func _buffer_counters() -> void:
	for offset: int in [0, 1, 2, 3, 4, 10]:
		var game := _duel(Series.Mode.LAST)
		_ticks(game, 68)
		var casts := []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"cast":
				casts.append(true)
		)
		var seat := game.controls.seats[0]
		seat.button(Controls.DODGE, true)
		_ticks(game, offset)
		seat.button(Controls.ATTACK, true)
		_ticks(game, 1)
		seat.button(Controls.ATTACK, false)
		_ticks(game, 10 - offset)
		if not casts.is_empty():
			_fail("Counter fired inside the dash")
		_ticks(game, 1)
		if casts.size() != 1:
			_fail("Lost tap at dash +%d frames" % offset)
		_ticks(game, 45)
		if casts.size() > 1:
			_fail("A single tap must never repeat")


func _cooling_counter() -> void:
	for delay: int in [4, 30]:
		var game := _duel(Series.Mode.LAST, 108)
		var seat := game.controls.seats[0]
		var player := game.fighters[0]
		seat.aim = Vector2.UP
		_ticks(game, 68)
		seat.button(Controls.ATTACK, true)
		_ticks(game, 1)
		seat.button(Controls.ATTACK, false)
		_ticks(game, delay - 1)
		seat.button(Controls.DODGE, true)
		game.pulses.append(Cast.Pulse.new(game.fighters[1], player.center(), Vector2.RIGHT))
		_ticks(game, 1)
		if player.ammo != 1 or not player.precise:
			_fail("A perfect guard must restore the spent shot")
		seat.button(Controls.ATTACK, true)
		_ticks(game, 1)
		seat.button(Controls.ATTACK, false)
		seat.button(Controls.DODGE, false)
		_ticks(game, 12)
		if player.ammo != 1:
			_fail("Counter must not bypass the firing rhythm")
		_ticks(game, 48)
		if player.ammo != (0 if delay == 30 else 1):
			_fail("Only a loaded counter close to cooldown expiry may fire")


func _ticks(game: Series, frames: int) -> void:
	for tick: int in frames:
		game.step(1.0 / 60)
		game.controls.end_tick()


func _check_sides() -> void:
	for count: int in [3, 4]:
		var controls := Controls.new()
		var join := InputEventKey.new()
		join.physical_keycode = KEY_C
		join.pressed = true
		for i: int in count:
			controls.feed(join, true)
		var game := Series.new(controls, 84, Series.Mode.LAST)
		var actors := game.fighters
		for i: int in count:
			for j: int in range(i + 1, count):
				var target := Fighter.new(j, actors[j].side, actors[j].pos, game.arena)
				var pulse := Cast.Pulse.new(actors[i], target.center(), Vector2.RIGHT)
				var blocked := pulse.contact(target) == Fighter.Hit.NONE
				if blocked != (count == 4 and j - i == 2):
					_fail("Three-way FFA has no allies; only P1+P3 and P2+P4 share immunity in 2v2")
		if count == 4:
			for i: int in [0, 2]:
				var left := game.arena.spawns[i]
				var right := game.arena.spawns[i + 1]
				if left.x + right.x != game.arena.width or left.y != right.y:
					_fail("Team starts must mirror one another")


func _compact() -> Arena.Rules:
	# Keep the original seam, prize and cooldown fixtures on the compact, one-shot rules.
	var rules := Arena.Rules.new()
	rules.ammo = 1
	rules.start_form = 0
	rules.shield = true
	rules.wide = false
	rules.worlds = 0
	return rules


func _duel(mode: Series.Mode, key := 57) -> Series:
	var controls := Controls.new()
	for id: int in 2:
		controls.seats[id].assign(id)
	return Series.new(controls, key, mode, _compact())


func _play_map(game: Series, attacking: int) -> void:
	# Keep the scoring duel on one roof, clear of the moving lift.
	for id: int in 2:
		var start := game.arena.floor_panel.pos + Vector2(-90 if id == 0 else 90, 0)
		game.fighters[id] = Fighter.new(id, id, start, game.arena)
	for tick: int in 2700:
		game.controls.seats[attacking].button(Controls.ATTACK, game.phase == Series.Phase.PLAY)
		game.step(1.0 / 60)
		game.controls.end_tick()
		if game.phase == Series.Phase.RESULT:
			game.controls.release_devices()
			return
	_fail("Duel did not resolve")


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
