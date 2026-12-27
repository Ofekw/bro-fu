extends SceneTree

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Series = preload("res://game/series.gd")
const Cast = preload("res://game/cast.gd")
const Fighter = preload("res://game/fighter.gd")
const Stage = preload("res://tests/stage.gd")

# What a shot can do on its way that needs a sound of its own.
const CUES := [&"volley", &"comeback", &"burst", &"bounce"]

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
	_solo_starts()
	_solo_match()
	_bets()
	_no_bets()
	_photo_finish()
	_head_start()
	_shared_frame()
	_follow_camera()
	_stay_with_you()
	_reserve_return()
	_rotating_starts()
	_shared_gun()
	_opening_demo()
	_demo_in_the_open()
	_prize_race()
	_crate_lane()
	_cache_visits()
	_worlds()
	_heads_up()
	_grid_prize()
	_closest_claim()
	_pinata_hits()
	_pinata_catch()
	_pinata_walls()
	_shield_supply()
	_shield_break()
	_returning_volley()
	_moving_disc()
	_cover()
	_cover_order()
	_moving_cover()
	_seam_contacts()
	_orb_seam()
	_orb_activation()
	_transfer()
	_retracting_teeth()
	_cracking_glass()
	_dash_contacts()
	_dash_takes()
	_shot_calls()
	_shot_cues()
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
	_out_for()
	_objective_returns()
	_end_tether()
	_hot_desk()
	_desk_starts()
	_punch_run()
	_payday()
	_unclaimed_jobs()
	_shape_streaks()
	_team_trades()
	_synchronized_surges()
	_empty_hands()
	_fists()
	_boots()
	_dry_fire()
	_gold_hands()
	_gold_throws()
	_hop_home()
	_no_way_home()
	_last_moves()
	_bro_fu()
	_bro_fu_again()
	_bro_fu_ledge()
	_beam_way()
	_beam_reach()
	_beam_digs()
	_rally()
	_long_rally()
	_ball_from_anywhere()
	_rally_aim()
	_zombies()
	_lost_head()
	_shallow_graves()
	_burrows()
	_early_hand()
	_poison()
	_no_poison()
	quit(failures)


# The next map grows during the round, so it's ready before it opens. It's the one its seed gives anyway.
func _head_start() -> void:
	var game := _duel(Series.Mode.LAST)
	_ticks(game, 200)
	_knock_out(game, 1)
	var ready := false
	for tick: int in 200:
		ready = game._next and game._next.done
		_ticks(game, 1)
		if game.map == 2:
			break
	if game.map != 2 or not ready:
		_fail("The next map must be ready when the result has been up for its time")
	var fresh := Arena.new(game.arena.map_seed, 2, game.rules)
	if game.arena.ground.cells != fresh.ground.cells or game.arena.spawns != fresh.spawns or game.arena.special().pos != fresh.special().pos:
		_fail("A map that grew during a round must match one grown in one go")


# With the camera off, the whole arena shows and never moves.
func _shared_frame() -> void:
	for wide: bool in [false, true]:
		var inputs := Controls.new()
		for id: int in 2:
			inputs.seats[id].assign(id)
		var rules := Arena.Rules.new()
		rules.wide = wide
		rules.dynamic_camera = false
		rules.respawn = 1
		var game := Series.new(inputs, 108, Series.Mode.SLAYER, rules)
		var stage := game.arena
		var view := stage.view
		var shown := view * Rect2(0, Arena.TOP, stage.width, stage.height)
		var room := Rect2(0, Arena.strip, 1280, 720 - Arena.strip)
		if not room.grow(0.01).encloses(shown) or absf(shown.get_center().x - 640) > 0.01:
			_fail("The whole arena should sit centered below the status strip: wide=%s, %s" % [wide, shown])
		if view.x.x != view.y.y or view.x.y or view.y.x:
			_fail("The view must not stretch or turn the arena: wide=%s, %s" % [wide, view])
		_ticks(game, 68)
		inputs.seats[0].button(Controls.DODGE, true)
		inputs.seats[1].button(Controls.JUMP, true)
		var dashed := false
		var fell := false
		var returned := false
		for tick: int in 130:
			if tick == 60:
				game.pulses.append(Cast.Pulse.new(game.fighters[0], game.fighters[1].center(), Vector2.UP))
			_ticks(game, 1)
			dashed = dashed or game.fighters[0].dash > 0
			fell = fell or game.fighters[1].velocity.y > 0
			returned = returned or game.fighters[1].entry > 0
			if stage.view != view:
				_fail("The view moved on tick %d: wide=%s" % [tick, wide])
				break
		if not dashed or not fell or not returned:
			_fail("Expected a dash, a fall and a return under the still view: %s" % [[dashed, fell, returned]])


# With it on, the picture keeps its size and height and slides along with the fight. It carries on past
# the edges instead of jumping back, and a mouse aims at what it shows.
func _follow_camera() -> void:
	var game := _duel(Series.Mode.LAST)
	var stage := _room(game)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	for id: int in 2:
		game.fighters[id] = Fighter.new(id, id, Vector2(100 if id else 1180, Stage.FLOOR), stage)
	var rival := game.fighters[1]
	game._framing = Series.Framing.new(stage, game.fighters)
	var opening := stage.view
	var zoom := (720 - Arena.strip) / stage.height
	var apart := stage.on_screen(rival.center()) - stage.on_screen(game.fighters[0].center())
	if not opening.get_scale().is_equal_approx(Vector2(zoom, zoom)) or not apart.is_equal_approx(Vector2(200 * zoom, 0)):
		_fail("Two rivals either side of the edge should open side by side: %s, %s" % [opening, apart])
	_ticks(game, 68)
	if not stage.view.is_equal_approx(opening):
		_fail("The camera should wait for somebody to move: %s, %s" % [opening, stage.view])

	var inputs := game.controls
	inputs.seats[0].assign(Controls.WASD)
	inputs.pointer = stage.on_screen(rival.center())
	inputs.click = inputs.pointer
	inputs.seats[0].button(Controls.ATTACK, true)
	_ticks(game, 1)
	if game.pulses.size() != 1 or not game.pulses[0].velocity.normalized().is_equal_approx(Vector2.RIGHT):
		_fail("Clicking a rival across the edge should shoot the short way")
	game.pulses.clear()

	# Both run a lap and three quarters to the right.
	for id: int in 2:
		inputs.seats[id].button(Controls.RIGHT, true)
	var limit := Series.Framing.TOP_SPEED / 60 * 1.01
	for tick: int in 420:
		var slid := _slide(game)
		if slid.y or slid.x < -0.001 or slid.x > limit or stage.view.get_scale() != opening.get_scale():
			_fail("The picture jerked, turned back or changed size on tick %d: %s, %s" % [tick, slid, stage.view])
			break
		for body: Fighter in game.fighters:
			if absf(stage.on_screen(body.center()).x - 640) > 640 - Series.Framing.EDGE:
				_fail("The camera lost P%d on tick %d" % [body.id + 1, tick])
				return
	if opening.origin.x - stage.view.origin.x < stage.width * zoom:
		_fail("A lap of the map should take the camera all the way round: %s" % stage.view)
	# Everyone turning up opposite is the furthest it ever has to go. It still has to glide there.
	var opposite := (stage.view.affine_inverse() * (Arena.SCREEN * 0.5)).x + stage.width * 0.5
	for id: int in 2:
		game.fighters[id].center_on(Vector2(opposite - 100 + 200 * id, game.fighters[id].center().y))
	for tick: int in 90:
		if absf(_slide(game).x) > limit:
			_fail("The picture jumped to two people who turned up on the far side")
			break
	if absf(stage.on_screen(rival.center()).x - 640) > 640 - Series.Framing.EDGE:
		_fail("The camera should be back with the fight after a second and a half")


# P1 is the only one at the controls and runs once round the map, while the others stand together. The camera goes along, so
# P1 never leaves the picture at one side to turn up at the other.
func _stay_with_you() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(Controls.CPU if id else 0)
	var game := Series.new(inputs, 57, Series.Mode.LAST, _compact())
	var stage := _room(game)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	for id: int in 4:
		game.fighters[id] = Fighter.new(id, id % 2, Vector2(580 + id * 40, Stage.FLOOR), stage)
	game._framing = Series.Framing.new(stage, game.fighters, inputs)
	_ticks(game, 68)
	inputs.seats[0].button(Controls.RIGHT, true)
	for tick: int in 300:
		_ticks(game, 1)
		if absf(stage.on_screen(game.fighters[0].center()).x - 640) > 640 - Series.Framing.BRINK:
			_fail("The camera lost P1 on tick %d" % tick)
			break


# How far the picture slides in a tick, in screen pixels.
func _slide(game: Series) -> Vector2:
	var before := game.arena.view.origin
	_ticks(game, 1)
	return before - game.arena.view.origin


func _reserve_return() -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.respawn = 1
	var game := Series.new(inputs, 38, Series.Mode.PAY, rules)
	var stage := Stage.room(game.arena)
	# A loose check closes one start while the other pilot occupies the other.
	stage.spawns.assign([Vector2(540, Stage.FLOOR), Vector2(740, Stage.FLOOR)])
	game.job.cash = Vector2(740, Stage.FLOOR - 16)
	if game.job.gold:
		game.job.gold.center_on(game.job.cash)
		game.job.gold.home = false
	var survivor := Fighter.new(1, 1, stage.spawns[0], stage)
	var out := Fighter.new(0, 0, survivor.pos + Vector2(32, 0), stage)
	game.fighters.assign([out, survivor])
	_ticks(game, 68)
	game.pulses.append(Cast.Pulse.new(survivor, out.center(), Vector2.UP))
	_ticks(game, 60)
	if out.hp or game.fighters[0] != out:
		_fail("A pilot must stay out for the full second")
	_ticks(game, 1)
	var back := game.fighters[0]
	if not back.hp or not back.entry or back.pos != stage.reserve_spawns[1]:
		_fail("With both starts taken, come back on the reserve roof farthest from the survivor: %s" % back.pos)


func _transfer() -> void:
	for in_path: bool in [true, false]:
		var controls := Controls.new()
		controls.seats[0].assign(0)
		controls.seats[1].assign(1)
		var game := Series.new(controls, 108, Series.Mode.SLAYER)
		var stage := _room(game)
		var here := Vector2(560, Stage.FLOOR)
		var there := Vector2(1000, 408)
		stage.platforms.append(Arena.Platform.new(there.x, there.y, 240, Arena.Kind.ROOF))
		stage.doors.assign([here, there])
		var pilot := Fighter.new(0, 0, here, stage)
		game.fighters[0] = pilot
		pilot.power = 7
		var point := here + stage.delta(here, there) * 0.5 if in_path else there
		game.fighters[1] = Fighter.new(1, 1, stage.wrap_point(point + Vector2(-76, -16)), stage)
		_ticks(game, 68)
		# Leftward, the orbit climbs clear of the roof.
		pilot.aim = Vector2.LEFT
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
		var game := Series.new(inputs, 92, Series.Mode.SLAYER)
		var stage := _room(game)
		# One bed on the thin roof, one on rock.
		stage.spikes.assign([Vector2(560, Stage.FLOOR), Vector2(1140, Stage.FLOOR)])
		for id: int in 2:
			game.fighters[id] = Fighter.new(id, id, stage.spikes[id], stage)
		game.fighters[1].shielded = true
		_ticks(game, 68)
		var warning := []
		var risen := []
		game.event.connect(func(kind: StringName, _id: int, _other: int, _at: Vector2, _v: int) -> void:
			if kind == &"teeth":
				warning.append(true)
			elif kind == &"spikes":
				risen.append(true)
		)
		for tick: int in 300:
			_ticks(game, 1)
			if warning:
				break
		if not warning or not game.fighters[0].hp:
			_fail("Retracting spikes must signal before becoming dangerous")
			return
		_ticks(game, 55)
		if not game.fighters[0].hp or risen:
			_fail("The spike warning must leave nearly a second for a response")
		if escape:
			inputs.seats[0].button(Controls.DODGE, true)
		_ticks(game, 75)
		if bool(game.fighters[0].hp) != escape or game.scores.max():
			_fail("Dash must clear a rising trap, and a hazard cannot score a rival KO")
		if game.fighters[1].hp != 1 or game.fighters[1].shielded:
			_fail("A single extension can break a shield or KO, not both")
		if risen.size() != 1:
			_fail("Spikes must be heard once as they rise, not %d times" % risen.size())


func _cracking_glass() -> void:
	# P1 drops 40 px onto a pane.
	var game := _scrap([], Vector2(-60, -40))
	var pane := game.arena.platforms[0]
	pane.kind = Arena.Kind.GLASS
	var heard := []
	game.event.connect(func(kind: StringName, _a: int, _b: int, at: Vector2, width: int) -> void:
		if kind in [&"crack", &"glass"]:
			heard.append([kind, roundi(game.elapsed * 60), at, width])
	)
	_ticks(game, 100)
	if heard != [[&"crack", 12, pane.pos, 300], [&"glass", 53, pane.pos, 300]]:
		_fail("Glass must crack as someone lands and drop 41 ticks later: %s" % [heard])


func _timed_return() -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.respawn = 2
	rules.seconds = 15
	var game := Series.new(inputs, 108, Series.Mode.SLAYER, rules)
	var stage := _room(game)
	_ticks(game, 68)
	var first := game.fighters[1]
	game.pulses.append(Cast.Pulse.new(game.fighters[0], first.center(), Vector2.RIGHT))
	_ticks(game, 1)
	inputs.seats[1].button(Controls.ATTACK, true)
	_ticks(game, 119)
	if game.phase != Series.Phase.PLAY or game.fighters[1].hp or game.scores[0] != 1:
		_fail("A timed Slayer KO scores but must not end the map or return a player early")
		return
	_ticks(game, 1)
	var back := game.fighters[1]
	if back.hp != 1 or back.ammo != 5 or back.power != game.gun:
		_fail("Respawn at the configured time with fresh shots and the map's gun")
		return
	# Around the edge, 600 px from the survivor. The other free starts are 200 and 480 px away.
	if back.pos != stage.spawns[3]:
		_fail("Come back at the start farthest from the survivor: %s" % back.pos)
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


# How long a knockout lasts in the jobs while Respawn Time is on automatic.
func _out_for() -> void:
	for crowd: int in [2, 3]:
		var inputs := Controls.new()
		for id: int in crowd:
			inputs.seats[id].assign(id)
		var game := Series.new(inputs, 24, Series.Mode.PAY, _compact())
		_job_room(game)
		_ticks(game, 68)
		_knock_out(game, 1)
		var waited := 0
		while not game.fighters[1].hp and waited < 200:
			_ticks(game, 1)
			waited += 1
		if waited != (60 if crowd == 2 else 120):
			_fail("With %d players you're back after %d ticks" % [crowd, waited])


func _objective_returns() -> void:
	for mode: Series.Mode in [Series.Mode.RUN, Series.Mode.DESK]:
		for trade: bool in [false, true]:
			var inputs := Controls.new()
			inputs.seats[0].assign(0)
			inputs.seats[1].assign(1)
			var rules := Arena.Rules.new()
			rules.respawn = 1
			var game := Series.new(inputs, 1, mode, rules)
			var stage := _job_room(game)
			stage.spawns.resize(2)
			_ticks(game, 68)
			# Force one return site onto the live job, even when the opening sites are clear.
			if mode == Series.Mode.RUN:
				game.fighters[0] = Fighter.new(0, 0, game.job.stop.pos, stage)
				_ticks(game, 1)
				stage.spawns[1] = game.job.stop.pos
			else:
				_ticks(game, 300)
				stage.spawns[0] = game.job.stop.pos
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
			if not a.entry or not b.hp or (trade and not b.entry) or stage.delta(a.pos, b.pos).length() < 150:
				_fail("Separate returns from live or returning opponents: %s, trade=%s, %s / %s" % [Series.MODE_NAMES[mode], trade, a.pos, b.pos])
			if mode == Series.Mode.RUN:
				if a.pos != stage.spawns[0] or game.job.inside or game.tally != [1, 0, 0, 0]:
					_fail("Use the free start outside the gate without awarding a stamp")
			else:
				_ticks(game, 80)
				if not a.ground or not b.ground or game.tally.max() or game.job.owner >= 0:
					_fail("Find a safe permanent roof when the desk and opponent block both starts")


func _end_tether() -> void:
	for power: int in [167, 145, 200]: # Frost Echo Orbit, Frost Spin, Haste Late Fee.
		var inputs := Controls.new()
		inputs.seats[0].assign(0)
		inputs.seats[1].assign(1)
		var rules := Arena.Rules.new()
		rules.respawn = 1
		var game := Series.new(inputs, 2026, Series.Mode.SLAYER, rules)
		var arena := _room(game)
		var start := Stage.MIDDLE - Vector2(142, 0)
		var original := Fighter.new(0, 0, start, arena)
		game.fighters[0] = original
		game.fighters[1] = Fighter.new(1, 1, start + Vector2(284, 0), arena)
		original.power = power
		_ticks(game, 68)
		arena.set_world(Arena.Rules.World.SLOW)
		# Send the disc out over the open shaft.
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
	_job_room(game)
	var roof := game.job.stop
	_ticks(game, 68)
	for id: int in [0, 2]:
		game.fighters[id] = Fighter.new(id, 0, roof.pos + Vector2(id * 36 - 36, 0), game.arena)
	_ticks(game, 60)
	if game.tally != [2, 0, 0, 0]:
		_fail("Two colleagues on the same desk must not earn double time")
	game.fighters[1] = Fighter.new(1, 1, roof.pos, game.arena)
	_ticks(game, 60)
	if game.tally != [2, 0, 0, 0]:
		_fail("A contested desk pays neither side")
	game.fighters[1] = Fighter.new(1, 1, game.arena.spawns[1], game.arena)
	_ticks(game, 29)
	for id: int in [0, 2]:
		game.pulses.append(Cast.Pulse.new(game.fighters[1], game.fighters[id].center(), Vector2.UP))
	_ticks(game, 1)
	if game.tally != [2, 0, 0, 0] or game.phase != Series.Phase.PLAY:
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
				rules.photo_finish = false
				rules.restless = false
				var idle := Series.new(inputs, 108, Series.Mode.DESK, rules)
				_ticks(idle, 3200)
				if idle.scores.max() or idle.phase != Series.Phase.DONE:
					_fail("Idle starts earned desk points: %dP, wide=%s, lifts=%s, %s" % [count, wide, lifts, idle.scores])

	var players := Controls.new()
	players.seats[0].assign(0)
	players.seats[1].assign(1)
	var game := Series.new(players, 1, Series.Mode.DESK)
	_job_room(game)
	_ticks(game, 68 + 299)
	# The start 80 px to its right cuts this desk short on that side.
	var next := game.job.upcoming
	game.fighters[0] = Fighter.new(0, 0, next.pos, game.arena)
	_ticks(game, 31)
	if game.tally != [1, 0, 0, 0]:
		_fail("Pre-positioning inside NEXT must earn time immediately when it lights")
	game.fighters[1] = Fighter.new(1, 1, next.pos - Vector2(24, 0), game.arena)
	_ticks(game, 30)
	if game.job.owner != Series.Objective.CONTESTED or game.tally != [1, 0, 0, 0]:
		_fail("An opposing pilot between the lit posts must contest the shortened desk")


func _punch_run() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 108, Series.Mode.RUN)
	_job_room(game)
	_ticks(game, 68)
	var gate := game.job.stop
	var preview := game.job.upcoming
	for id: int in [0, 1, 2]:
		game.fighters[id] = Fighter.new(id, id % 2, gate.pos, game.arena)
	game.fighters[3] = Fighter.new(3, 1, preview.pos, game.arena)
	_ticks(game, 1)
	if game.tally != [1, 1, 0, 0] or game.job.stop != preview:
		_fail("A tied arrival stamps once per side, then opens the previewed gate")
	_ticks(game, 36)
	if game.tally != [1, 1, 0, 0] or game.job.stop != preview:
		_fail("A runner camping in the next gate must actually leave it and re-enter")
	var direction := Controls.RIGHT if preview.pos.x < game.arena.width * 0.5 else Controls.LEFT
	inputs.seats[3].button(direction, true)
	_ticks(game, 13)
	inputs.seats[3].button(direction, false)
	inputs.seats[3].button(Controls.LEFT if direction == Controls.RIGHT else Controls.RIGHT, true)
	_ticks(game, 12)
	if game.tally != [1, 2, 0, 0] or game.job.stop == preview:
		_fail("A fresh pass through the gate should stamp immediately")
	var victim := Fighter.new(0, 0, game.job.stop.pos, game.arena)
	game.fighters[0] = victim
	game.pulses.append(Cast.Pulse.new(game.fighters[1], victim.center(), Vector2.UP))
	_ticks(game, 1)
	if game.tally != [1, 2, 0, 0] or victim.hp:
		_fail("A same-frame knockout must interrupt a stamp")


func _payday() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var game := Series.new(inputs, 24, Series.Mode.PAY)
	# One long floor, with room for a dash.
	Stage.rock(_job_room(game), Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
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
	if game.tally != [1, 0, 0, 0] or carrier.ammo != 5 or carrier.pos == game.job.stop.pos:
		_fail("A carrier can escape and earn team pay, but cannot shoot")
	var lost := carrier.center()
	game.fighters[1].power = 0
	game.pulses.append(Cast.Pulse.new(game.fighters[1], lost, Vector2.UP))
	_ticks(game, 1)
	if game.tally != [1, 0, 0, 0] or game.job.carrier or game.arena.delta(lost, game.job.cash).length() > 16:
		_fail("A KO at the pay tick must drop the check, not pay either side")
	# Where it comes to rest, if it was knocked loose.
	_ticks(game, 60)
	var rival := Fighter.new(3, 1, carrier.pos, game.arena)
	rival.center_on(game.job.cash)
	game.fighters[3] = rival
	_ticks(game, 31)
	if game.job.carrier != rival or game.tally != [1, 1, 0, 0]:
		_fail("A rival must be able to recover a dropped check and score for the other side")


func _unclaimed_jobs() -> void:
	for mode: Series.Mode in [Series.Mode.DESK, Series.Mode.RUN, Series.Mode.PAY]:
		var inputs := Controls.new()
		for id: int in [0, 2, 3]:
			inputs.seats[id].assign(id)
		var rules := Arena.Rules.new()
		rules.seconds = 15
		rules.photo_finish = false
		rules.restless = false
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
	game.fighters[2] = Fighter.new(2, 0, game.arena.spawns[2], game.arena)
	game.arena.spawns.fill(left)
	game.arena.reserve_spawns.fill(left)
	_ticks(game, 1)
	var back := game.fighters[0]
	back.ammo = 0
	_ticks(game, 1)
	if back == first or back.pos != left or back.ammo != 1:
		_fail("A returning fighter can refill on the same spot after a KO")


func _worlds() -> void:
	var distances := []
	for rule: int in Arena.Rules.WORLD_NAMES.size():
		# Turns have a suite of their own.
		if Arena.Rules.turns(rule):
			continue
		var inputs := Controls.new()
		for id: int in 2:
			inputs.seats[id].assign(id)
		var options := Arena.Rules.new()
		options.start_form = 0
		options.shield = true
		options.first = Arena.Rules.First.WORLD
		options.pinata = false
		options.heads_up = false
		options.worlds = (1 << (rule - 1)) if rule else 0
		options.forms = 1 << 2
		options.duration = 4
		options.special_delay = 2
		var game := Series.new(inputs, 70, Series.Mode.LAST, options)
		var pad := _prize(_room(game))
		var body := Fighter.new(0, 0, pad.pos, game.arena)
		game.fighters[0] = body
		# Too far round the edge for the shot below.
		game.fighters[1] = Fighter.new(1, 1, game.arena.reserve_spawns[0], game.arena)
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
		distances.append(game.arena.delta(start, body.center()))
		if rule == Arena.Rules.World.SLOW and (game.pulses.is_empty() or absf(game.pulses[0].age - 0.13333) > 0.001):
			_fail("Heat Haze should slow projectiles only")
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
			_fail("Tailwind must speed up only running; Heat Haze must not slow pilots")


func _heads_up() -> void:
	const FLIP := Arena.Rules.World.FLIP
	for cut_short: bool in [false, true]:
		var inputs := Controls.new()
		for id: int in 2:
			inputs.seats[id].assign(id)
		var options := Arena.Rules.new()
		options.heads_up = true
		options.pinata = false
		options.first = Arena.Rules.First.WORLD
		options.worlds = 1 << (FLIP - 1)
		options.duration = 4
		var game := Series.new(inputs, 70, Series.Mode.LAST, options)
		game.fighters[0] = Fighter.new(0, 0, _prize(_room(game)).pos, game.arena)
		var called := []
		game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, data: int) -> void:
			if kind in [&"omen", &"world"]:
				called.append([kind, actor, data])
		)
		_ticks(game, 68 + 81)
		if called != [[&"omen", 0, FLIP]] or game.coming != FLIP or not is_equal_approx(game.coming_in, 1.0):
			_fail("Taking a world prize must first give everyone a second's warning, got %s" % [called])
		if cut_short:
			game.pulses.append(Cast.Pulse.new(game.fighters[0], game.fighters[1].center(), Vector2.RIGHT))
			_ticks(game, 1 + 90 + 45 + 60)
			if game.map != 2 or game.coming or game.coming_in or called.size() != 1 or game.arena.world:
				_fail("A warning must not carry over to the next map, got %s" % [called])
			continue
		_ticks(game, 59)
		if called.size() != 1 or game.arena.world:
			_fail("The world must not change before its warning runs out")
		_ticks(game, 1)
		if called.back() != [&"world", 0, FLIP] or game.arena.world != FLIP or game.coming or game.fighters[1].down != -1:
			_fail("The world must change when its warning runs out, got %s" % [called])
		_ticks(game, 178)
		if called.size() != 2:
			_fail("The warning before a world ends came early")
		_ticks(game, 2)
		if called.back() != [&"omen", -1, 0]:
			_fail("A world must also warn a second before it ends, got %s" % [called])
		_ticks(game, 60)
		if called.size() != 4 or called.back() != [&"world", -1, 0]:
			_fail("The world must end a second after its last warning, got %s" % [called])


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
			rules.poison = false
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


# One gun goes off in the countdown. It has to cost nothing, touch nothing and be gone by the start.
func _opening_demo() -> void:
	const Powers := Series.Powers
	for suit: int in Powers.FAMILIES + 1:
		var rules := _compact()
		rules.start_form = suit
		rules.warm_up = false
		var inputs := Controls.new()
		for id: int in 2:
			inputs.seats[id].assign(id)
		var game := Series.new(inputs, 57, Series.Mode.LAST, rules)
		var stage := _wall(game.arena, Vector2(592, 440))
		game.fighters[0] = Fighter.new(0, 0, Vector2(560, 440), stage)
		game.fighters[1] = Fighter.new(1, 1, Vector2(480, 440), stage)
		for body: Fighter in game.fighters:
			body.facing = 1
			body.aim = Vector2.RIGHT
			body.power = game.gun
			body.entry = 0
		inputs.seats[1].aim = Vector2.UP
		var heard: Array[StringName] = []
		var cues: Array[StringName] = []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind in CUES:
				cues.append(kind)
			else:
				heard.append(kind)
		)
		var most := 0
		var ticks := 0
		while game.phase == Series.Phase.READY and ticks < 100:
			game.step(1.0 / 60)
			ticks += 1
			most = maxi(most, game.pulses.size())
			if ticks == 20 and suit not in [0, Powers.Family.CASH] and not game.pulses:
				_fail("Rock must not swallow suit %d's demonstration" % suit)
		var body := game.fighters[0]
		if heard != ([&"demo", &"go"] if suit else [&"go"]) or most != (2 if suit else 0) or game.pulses:
			_fail("Suit %d's countdown sent %s with %d shots, and left %d" % [suit, heard, most, game.pulses.size()])
		if suit not in [0, Powers.Family.CASH] and &"volley" not in cues:
			_fail("Suit %d's second shot must be heard in the countdown too" % suit)
		if body.ammo != rules.ammo or body.cooldown > 0 or body.volley or game.fighters.any(func(b: Fighter) -> bool: return b.hp <= 0):
			_fail("Suit %d's demonstration must not cost a shot or hurt anyone" % suit)
		if body.aim != Vector2.RIGHT or game.fighters[1].aim != Vector2.UP:
			_fail("Everyone must aim where they did before suit %d's demonstration" % suit)


# Whoever has the clearest shot fires, so the gun isn't shown behind a rock.
func _demo_in_the_open() -> void:
	for boxed: int in 2:
		var rules := _compact()
		rules.start_form = Series.Powers.Family.SPIN
		var inputs := Controls.new()
		for id: int in 2:
			inputs.seats[id].assign(id)
		var game := Series.new(inputs, 57, Series.Mode.LAST, rules)
		var stage := Stage.room(game.arena)
		Stage.rock(stage, Vector2(560, 296), Vector2(704, Stage.FLOOR))
		for id: int in 2:
			var body := Fighter.new(id, id, Vector2(540 if id == boxed else 740, Stage.FLOOR), stage)
			body.facing = 1
			body.power = game.gun
			game.fighters[id] = body
		var shown: Array[int] = []
		game.event.connect(func(kind: StringName, who: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"demo":
				shown.append(who)
		)
		for i: int in 12:
			game.step(1.0 / 60)
		if shown != [1 - boxed]:
			_fail("Fighter %d has the open shot, but the countdown showed %s" % [1 - boxed, shown])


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
	var stage := _room(game)
	var pad := _prize(stage)
	stage.caches.assign([Arena.Cache.new(Vector2(140, Stage.FLOOR)), Arena.Cache.new(Vector2(1140, Stage.FLOOR))])
	game.fighters[1] = Fighter.new(1, 1, stage.spawns[2], stage)
	_ticks(game, 68)
	for id: int in 2:
		game.controls.seats[id].aim = Vector2.UP
		game.controls.seats[id].button(Controls.ATTACK, true)
	_ticks(game, 61)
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
	if pad.cooldown <= 0 or game.pulses.is_empty() or stage.caches.any(func(c: Arena.Cache) -> bool: return c.cooldown > 0):
		_fail("An empty board can race for both crates while the disc returns, without skipping the prize timer")
	if actor.ammo != 0 or game.fighters[1].ammo != 0:
		_fail("A dry board must not grant passive ammo")


func _grid_prize() -> void:
	var game := _duel(Series.Mode.SLAYER)
	var stage := game.arena
	var middle := stage.width * 0.5
	var pad := stage.pickups[0]
	game.fighters[0] = Fighter.new(0, 0, pad.pos, stage)
	_ticks(game, 68 + 90)
	var form := pad.power
	_ticks(game, 60 * 21)
	# The prize and crates have moved in. Wait on the crate nearer the middle.
	var near := stage.caches[0].pos
	if absf(stage.caches[1].pos.x - middle) < absf(near.x - middle):
		near = stage.caches[1].pos
	for id: int in 2:
		game.fighters[id] = Fighter.new(id, id, near, stage)
	_ticks(game, 60 * 3)
	var stop := pad.pos
	if pad.power != form or pad.shield or pad.cooldown > 0:
		_fail("The closing grid must not replace or re-lock an unclaimed reload")
	var runner := Fighter.new(0, 0, stop, stage)
	runner.ammo = 0
	game.fighters[0] = runner
	_ticks(game, 1)
	if not runner.ammo or runner.shielded or runner.power != form or pad.pos == stop:
		_fail("As the grid closes, the one-shot race should keep moving")
	runner.pos = near
	var moved := 0
	for tick: int in 60 * 8:
		stop = pad.pos
		_ticks(game, 1)
		moved += int(pad.pos != stop)
		if game.elapsed < Series.BLACKOUT - 1 and absf(pad.pos.x - middle) >= middle - game.edge:
			_fail("The closing grid must not strand the prize: %d px from the middle, %d still safe" % [absf(pad.pos.x - middle), middle - game.edge])
			return
	if moved != 1:
		_fail("The grid should move an unclaimed prize to the middle once, not %d times" % moved)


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


func _pinata_hits() -> void:
	# P1's feet from the spot under it, what they press, their gun (-1 if it's empty) and which way that
	# should send it swinging (0 if nothing happens).
	for scenario: Array in [
		[Vector2.ZERO, Controls.JUMP, -1, 0],
		[Vector2(-70, 0), Controls.ATTACK, 0, 1],
		[Vector2(70, 0), Controls.ATTACK, 0, -1],
		[Vector2.ZERO, Controls.ATTACK, 0, 1],
		# Three discs that go through it and come back. One press is only ever one hit.
		[Vector2(-70, 0), Controls.ATTACK, 9, 1],
		# One that goes through it and dies out in the air, which isn't a miss.
		[Vector2(-70, 0), Controls.ATTACK, 2, 1],
		[Vector2(-50, -56), Controls.DODGE | Controls.RIGHT, -1, 1],
		[Vector2(50, -56), Controls.DODGE | Controls.LEFT, -1, -1],
	]:
		var said: Array[String] = []
		var game := _party(said)
		if game.pinata.pos != Vector2(640, 576) or game.pinata.hook != Vector2(640, 516):
			_fail("A full piñata must hang still above its spot, not at %s" % game.pinata.pos)
		var body := Fighter.new(0, 0, Stage.MIDDLE + scenario[0], game.arena)
		body.ammo = int(scenario[2] >= 0)
		body.power = maxi(0, scenario[2])
		game.fighters[0] = body
		var seat := game.controls.seats[0]
		seat.aim = body.center().direction_to(game.pinata.pos)
		for tick: int in range(1, 73):
			# Only a jump is held.
			seat.button(scenario[1], tick == 1 or (scenario[1] == Controls.JUMP and tick < 20))
			_ticks(game, 1)
			if tick == 12 and signf(game.pinata.angle) != scenario[3]:
				_fail("The piñata swung to %.2f, %s" % [game.pinata.angle, scenario])
		var hit: bool = scenario[3] != 0
		if said != (["gong -1 0", "whack 0 2"] if hit else ["gong -1 0"]) or game.pinata.bands != (2 if hit else 3) or body.ammo != int(hit):
			_fail("Hitting the piñata went %s and left %d bands and %d shots, %s" % [said, game.pinata.bands, body.ammo, scenario])
	# Under a low roof there's only room for a short rope, and a wall gets in the way of its swing.
	for scenario: Array in [[Rect2(600, 528, 80, 24), 7], [Rect2(680, 528, 24, 120), 60]]:
		var said: Array[String] = []
		var game := _party(said)
		var rock: Rect2 = scenario[0]
		Stage.rock(game.arena, rock.position, rock.end)
		game.pinata = null
		var pilot := Fighter.new(0, 0, Stage.MIDDLE - Vector2(70, 0), game.arena)
		game.fighters[0] = pilot
		game.controls.seats[0].aim = pilot.center().direction_to(Vector2(640, 576))
		for tick: int in 120:
			game.controls.seats[0].button(Controls.ATTACK, tick == 1)
			_ticks(game, 1)
			if absf(game.pinata.length - scenario[1]) > 0.5 or game.arena.ground.hits(_wrapping(game.pinata)):
				_fail("The piñata hung on %.1f px of rope at %s, near %s" % [game.pinata.length, game.pinata.pos, rock])
				break
		if said.back() != "whack 0 2":
			_fail("A piñata beside rock must still take hits, got %s" % [said])


func _pinata_catch() -> void:
	# How far it leans towards P2, and how many of eight catches each of them should win.
	for scenario: Array in [[-4, [8, 0]], [0, [4, 4]], [4, [0, 8]]]:
		var wins := [0, 0]
		for key: int in range(57, 65):
			var said: Array[String] = []
			var game := _party(said, key)
			var pad := game.arena.pickups[0]
			var form := pad.power
			_burst(game)
			var spill := game.pinata
			if said.back() != "whack 0 0" or not spill.loose or spill.velocity.x < 50 or spill.velocity.y > -400:
				_fail("The last hit must send the prize up and a little away, got %s going %s" % [said, spill.velocity])
				return
			spill.pos = Vector2(640 + scenario[0], 560)
			spill.velocity = Vector2.ZERO
			for id: int in 2:
				game.fighters[id] = Fighter.new(id, id, Vector2(628 + 24 * id, 576), game.arena)
			_ticks(game, 11)
			if said.back() != "whack 0 0":
				_fail("Nobody may catch the prize the moment it bursts, got %s" % [said])
			_ticks(game, 2)
			var id := int(said.back() == "pickup 1 %d" % form)
			var winner := game.fighters[id]
			wins[id] += 1
			if said.back() != "pickup %d %d" % [id, form] or not winner.shielded or winner.power != form or winner.ammo != 1:
				_fail("Whoever catches the prize must get all of it, got %s" % [said])
			_ticks(game, 1)
			if game.pinata == spill or game.pinata.bands != 3 or game.pinata.hanging() or pad.cooldown <= 0:
				_fail("The next piñata must go up empty as soon as this one is caught")
		if wins != scenario[1]:
			_fail("The closest must catch the prize, and a tie must be fair: %s, %s" % [wins, scenario])
	# On its way up it's for nobody. From the top on it floats down, long enough for everyone to get there.
	var said: Array[String] = []
	var game := _party(said)
	_burst(game)
	var prize := game.pinata
	prize.velocity.x = 0.0
	var rose := 0
	var fell := 0
	var top := prize.pos.y
	while not prize.grounded and rose + fell < 200:
		if prize.catchable() == (prize.velocity.y < 0.0) or prize.velocity.y > 151.0:
			_fail("The prize went at %s and could be caught: %s" % [prize.velocity, prize.catchable()])
			break
		rose += int(prize.velocity.y < 0.0)
		fell += int(prize.velocity.y >= 0.0)
		top = minf(top, prize.pos.y)
		_ticks(game, 1)
	if absi(rose - 30) > 2 or absf(top - 451.0) > 8.0 or fell < 66 or fell > 90:
		_fail("The prize rose to %.0f in %d ticks and floated down in %d" % [top, rose, fell])
	# One that nobody catches.
	said = []
	game = _party(said)
	_burst(game)
	game.pinata.velocity = Vector2.ZERO
	_ticks(game, 60 * 6 - 2)
	var waited := game.pinata.loose
	_ticks(game, 4)
	if not waited or not game.pinata.hanging() or game.pinata.bands != 1 or game.pinata.pos != Vector2(640, 576) or said.back() != "whack 0 0":
		_fail("A prize nobody catches must go back up after six seconds, one hit from bursting, got %s" % [said])
	# One with a world change inside: there's no prize to win until that's over.
	said = []
	game = _party(said, 57, Arena.Rules.World.FLOAT)
	_burst(game)
	game.pinata.pos = game.fighters[0].center()
	game.pinata.velocity = Vector2.ZERO
	_ticks(game, 13)
	for tick: int in 320:
		if game.pinata:
			_fail("A piñata was up during %s" % said.back())
			break
		_ticks(game, 1)
		if said.back() == "world -1 0":
			break
	if said != ["gong -1 1", "whack 0 0", "omen 0 1", "world 0 1", "omen -1 0", "world -1 0"]:
		_fail("Catching a world prize went %s" % [said])
	if not game.pinata or game.pinata.bands != 3 or game.pinata.hanging():
		_fail("The next piñata must go up as the world goes back to normal")


func _pinata_walls() -> void:
	var said: Array[String] = []
	var game := _party(said)
	game.pinata.bands = 2
	game.elapsed = Series.SHRINK - 0.1
	_ticks(game, 12)
	if not game.pinata.hanging() or game.pinata.bands != 2 or game.pinata.pos != Vector2(640, 576):
		_fail("The closing walls must leave a piñata in the middle as it was")
	game.elapsed = Series.SHRINK + 5
	game.pinata.bands = 1
	game.pinata.whack(Vector2.LEFT)
	game.pinata.velocity.x = -420.0
	_ticks(game, 30)
	var flying := game.pinata.loose
	_ticks(game, 30)
	if not flying or not game.pinata.hanging() or game.pinata.bands != 1 or said != ["gong -1 0"]:
		_fail("A prize that flies into the walls must go back up, one hit from bursting, got %s" % [said])
	# Everywhere the map can hang one after the first must have room for it to swing, unless it's the only other place.
	for key: int in 6:
		var rules := _compact()
		rules.pinata = true
		var stage := _duel(Series.Mode.LAST, key, rules).arena
		var pad := stage.pickups[0]
		for places: Array[Vector2] in [pad._stops, pad._shelter]:
			for stop: Vector2 in places.slice(1):
				pad.pos = stop
				var hung := Series.Pinata.new(pad, stage)
				var low := not stage.delta(hung.pos, stop).is_equal_approx(Vector2(0, 72)) or hung.length < 30
				if (low and places.size() > 2) or stage.ground.hits(_wrapping(hung)):
					_fail("On seed %d the piñata hangs at %s on %d px of rope, over %s" % [key, hung.pos, hung.length, stop])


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
	_room(game)
	game.fighters[0] = Fighter.new(0, 0, Vector2(504, Stage.FLOOR), game.arena)
	game.fighters[1] = Fighter.new(1, 1, Vector2(604, Stage.FLOOR), game.arena)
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
	_room(game)
	var runner := Fighter.new(0, 0, Vector2(120, Stage.FLOOR), game.arena)
	var rival := Fighter.new(1, 1, Vector2(1240, Stage.FLOOR), game.arena)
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
			var stage := Stage.clear(game.arena)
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
	Stage.rock(Stage.clear(duel.arena), Vector2(600, 400), Vector2(680, 480))
	duel.fighters[0] = Fighter.new(0, 0, Vector2(580, 450), duel.arena)
	duel.fighters[1] = Fighter.new(1, 1, Vector2(700, 450), duel.arena)
	duel.phase = Series.Phase.PLAY
	duel.controls.seats[0].aim = Vector2.RIGHT
	duel.controls.seats[0].button(Controls.ATTACK, true)
	_ticks(duel, 1)
	if duel.fighters[0].volley != 1 or duel.pulses or not duel.fighters[1].hp:
		_fail("The full side of a rock must block shots, not just its top")


func _cover_order() -> void:
	var duel := _duel(Series.Mode.SLAYER)
	_wall(_room(duel), Stage.MIDDLE)
	duel.phase = Series.Phase.PLAY
	duel.fighters[0] = Fighter.new(0, 0, Stage.MIDDLE - Vector2(25, 0), duel.arena)
	duel.fighters[1] = Fighter.new(1, 1, Stage.MIDDLE - Vector2(15, 0), duel.arena)
	duel.controls.seats[0].button(Controls.ATTACK, true)
	_ticks(duel, 1)
	if duel.fighters[1].hp:
		_fail("A point-blank rival on this side of the wall must be hit before the muzzle clips it")
	duel = _duel(Series.Mode.SLAYER)
	_room(duel)
	duel.phase = Series.Phase.PLAY
	duel.fighters[0] = Fighter.new(0, 0, Stage.MIDDLE, duel.arena)
	duel.fighters[0].power = 47 # Pincer Orb Boss extends beyond half the room's height.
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
		var stage := _wall(Stage.clear(game.arena), Vector2(0, 400))
		game.phase = Series.Phase.PLAY
		var source := game.fighters[0]
		game.fighters[1] = Fighter.new(1, 1, Vector2(1256 if front else 22, 376), stage)
		var shot := Cast.Pulse.new(source, Vector2(1220, 360), Vector2.RIGHT)
		shot.velocity.x = 5400
		game.pulses.append(shot)
		_ticks(game, 1)
		if not game.pulses.is_empty() or bool(game.fighters[1].hp) == front:
			_fail("A fast wrap shot must hit only on the near side of the wall, front=%s" % front)
	for power: int in [2, 4, 8, 41]: # Wave, blink, delayed blast and Pincer.
		var game := _duel(Series.Mode.SLAYER)
		_wall(_room(game), Stage.MIDDLE)
		game.phase = Series.Phase.PLAY
		game.fighters[0] = Fighter.new(0, 0, Stage.MIDDLE - Vector2(48, 0), game.arena)
		game.fighters[1] = Fighter.new(1, 1, Stage.MIDDLE + Vector2(24, 0), game.arena)
		game.fighters[0].power = power
		game.controls.seats[0].button(Controls.ATTACK, true)
		_ticks(game, 60)
		if not game.fighters[1].hp or game.pulses:
			_fail("A thin wall should stop the entire attack, power %d" % power)


func _moving_cover() -> void:
	var stage := Stage.clear(Arena.new(108, 2, _compact()))
	var source := Fighter.new(0, 0, Vector2(360, 340), stage)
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
		_room(game)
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
		_room(game)
		game.fighters[0] = Fighter.new(0, 0, Vector2(1250, Stage.FLOOR), game.arena)
		var rival := Fighter.new(1, 1, Vector2(x, Stage.FLOOR), game.arena)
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
	_room(game)
	var source := Fighter.new(0, 0, Vector2(1120, Stage.FLOOR), game.arena)
	var rival := Fighter.new(1, 1, Vector2(5, Stage.FLOOR), game.arena)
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
	var controls := Controls.new()
	for id: int in 3:
		controls.seats[id].assign(id)
		controls.seats[id].button(Controls.LEFT if id != 1 else Controls.RIGHT, true)
	var game := Series.new(controls, 1, Series.Mode.LAST)
	var stage := _room(game)
	# Brace against a wall, not the open edge. Dodge only inside the grid:
	# an empty dash takes longer to recover than the interval between beats.
	_wall(stage, Vector2(120, Stage.FLOOR))
	_wall(stage, Vector2(1152, Stage.FLOOR))
	var brace := 140.0
	for id: int in 3:
		var x := stage.width - brace if id == 1 else brace
		game.fighters[id] = Fighter.new(id, id, Vector2(x, Stage.FLOOR), stage)
	var beat := Series.SHRINK + Series.SURGE_PERIOD
	for tick: int in 2400:
		var tap := game.elapsed + 1.0 / 60 >= beat
		if tap:
			beat += Series.SURGE_PERIOD
		for seat: Controls.Seat in controls.seats:
			seat.button(Controls.DODGE, tap and game.edge + 1 >= brace)
		_ticks(game, 1)
		if game.elapsed < Series.BLACKOUT:
			for player: Fighter in game.fighters:
				if player.hp != Fighter.FULL_HP:
					_fail("Surge fixture lost HP before blackout at %.3fs" % game.elapsed)
					return
		if game.phase == Series.Phase.RESULT:
			break
	if game.phase != Series.Phase.RESULT or game.round_winner != -1 or game.scores.max() != 0:
		_fail("Perfect synchronized surge dodges must still end in a blackout draw")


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
		_fail("Seven blackouts without a hit must be a draw without credited kills")
	if tied.map_kos.max() != 0:
		_fail("No KO credit for surviving the grid")


func _shape_streaks() -> void:
	var replaced := 0
	for key: int in [1, 17, 108]:
		var orders: Array[Array] = []
		for match_index: int in 2:
			var game := _duel(Series.Mode.SLAYER, key)
			var seeds: Array[int] = []
			var last := -1
			for i: int in 7:
				var arena := game.arena
				if arena.shape == last:
					_fail("Seed %d repeats a shape at map %d" % [key, game.map])
				last = arena.shape
				seeds.append(arena.map_seed)
				var planned := key + i * 104729
				if match_index == 0 and arena.map_seed != planned:
					replaced += 1
					var replay := Arena.new(arena.map_seed, 2, game.rules)
					if arena.shape != replay.shape or arena.spawns != replay.spawns or arena.ground.cells != replay.ground.cells:
						_fail("A replacement must replay from its own seed")
					if arena.pickups[0].power != Arena.new(planned, 2, game.rules).pickups[0].power:
						_fail("A replacement must keep the original opening power")
				_play_map(game, 0)
				_ticks(game, 90)
			orders.append(seeds)
		if orders[0] != orders[1]:
			_fail("The same first seed must always deal the same maps: %s" % [orders])
	if not replaced:
		_fail("Expected at least one of these matches to need a replacement map")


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
		# Long enough for someone to have picked the next gun, too.
		_ticks(game, 140)
		for body: Fighter in game.fighters:
			if body.ko_by != -1:
				_fail("The next map must open without KO labels")


func _dash_contacts() -> void:
	for offset: int in [-1, 0, 3, 4, 5, 10, 11, 15]:
		var game := _duel(Series.Mode.LAST)
		_room(game)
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


# In a dash they take along whatever they brush past. Falling by just as close, they miss it.
func _dash_takes() -> void:
	for what: StringName in [&"ammo", &"prize", &"head", &"gold"]:
		for dash: float in [0.0, 0.1]:
			var said: Array[String] = []
			var game: Series
			var id := 0
			var spot := Stage.MIDDLE - Vector2(0, 8)
			match what:
				&"ammo":
					game = _quartet(said, 60, 1100)
					game.arena.caches.append(Arena.Cache.new(Stage.MIDDLE))
				&"prize":
					game = _party(said)
					_burst(game)
					_ticks(game, 40)
					spot = game.pinata.pos
				&"head":
					game = _quartet(said, 60, 1100)
					_knock_out(game, 0)
					_ticks(game, 60)
					id = 2
					spot = game.fighters[0].head.pos
				&"gold":
					game = _duel(Series.Mode.PAY)
					_job_room(game)
					_ticks(game, 68)
					spot = game.job.cash
			var body := game.fighters[id]
			body.ammo = 1
			body.ground = null
			body.velocity = Vector2.ZERO
			body.center_on(spot - Vector2(Fighter.HALF_WIDTH + 25, Fighter.HALF_HEIGHT + 25))
			body.dash = dash
			_ticks(game, 1)
			var taken := body.ammo > 1
			match what:
				&"prize": taken = said.back().begins_with("pickup 0")
				&"head": taken = game.fighters[0].hp > 0
				&"gold": taken = game.job.carrier == body
			if taken != (dash > 0):
				_fail("Passing the %s with %.1f s of dash left, taken: %s" % [what, dash, taken])


func _shot_calls() -> void:
	const SKIP := 4
	const PIERCING := 2
	# Where P1's shot starts from the middle of the fighter on the roof, its suit, what else
	# is going on, and everything that should be said about it.
	for scenario: Array in [
		[Vector2(-100, 0), 0, &"", [&"ko"]],
		[Vector2(-100, 0), PIERCING, &"entry", [&"dodge", &"miss"]],
		[Vector2(-100, 0), 0, &"dash", [&"absorb", &"ko"]],
		[Vector2(-100, -35), 0, &"", [&"dodge", &"miss"]],
		[Vector2(-100, -45), 0, &"", [&"miss"]],
		[Vector2(40, -35), 0, &"", [&"miss"]],
		[Vector2(-100, -35), 0, &"friend", [&"miss"]],
		[Vector2(-100, -38), 0, &"slab", [&"miss"]],
		[Vector2(-100, -35), 0, &"wall", [&"cover"]],
		[Vector2(-126, 0), SKIP, &"", [&"dodge", &"miss"]],
		[Vector2(-100, 0), 0, &"shield", [&"hit", &"miss"]],
	]:
		var extra: StringName = scenario[2]
		var inputs := Controls.new()
		for id: int in (4 if extra == &"friend" else 2):
			inputs.seats[id].assign(id)
		var game := Series.new(inputs, 108, Series.Mode.LAST)
		var stage := _room(game)
		_ticks(game, 68)
		for id: int in game.fighters.size():
			game.fighters[id] = Fighter.new(id, game.side_of(id), Vector2(100 + 30 * id, Stage.FLOOR), stage)
		var other := 2 if extra == &"friend" else 1
		var body := Fighter.new(other, game.side_of(other), Stage.MIDDLE, stage)
		game.fighters[other] = body
		var middle := body.center()
		var start: Vector2 = middle + scenario[0]
		game.fighters[0].power = scenario[1]
		var shot := Cast.Pulse.new(game.fighters[0], start, Vector2.RIGHT)
		game.pulses.append(shot)
		match extra:
			&"entry":
				body.entry = Fighter.ENTRY_TIME
			&"slab":
				Stage.rock(stage, Vector2(600, 600), Vector2(680, 608))
			&"wall":
				Stage.rock(stage, Vector2(600, 560), Vector2(608, 648))
			&"shield":
				# The next shot of the same volley goes through whoever just lost a shield.
				body.shielded = true
				var second := Cast.Pulse.new(game.fighters[0], start - Vector2(30, 0), Vector2.RIGHT)
				second.shield_hits = shot.shield_hits
				game.pulses.append(second)
		var said: Array[StringName] = []
		game.event.connect(func(kind: StringName, a: int, b: int, at: Vector2, power: int) -> void:
			if kind in [&"dodge", &"miss", &"cover", &"absorb", &"hit", &"ko"]:
				said.append(kind)
				if game.cause not in game.pulses or game.cause.power != power:
					_fail("The series must name the shot behind %s, %s" % [kind, scenario])
			elif kind in [&"dash", &"result"] and game.cause:
				_fail("No shot is behind %s" % kind)
			if kind == &"dodge" and ([a, b] != [other, 0] or at.distance_to(Vector2(middle.x, start.y)) > 1):
				_fail("Wrong dodge: P%d from P%d at %s, %s" % [a + 1, b + 1, at, scenario])
			if kind == &"miss" and [a, b] != [0, -1]:
				_fail("A miss belongs to whoever fired, %s" % [scenario])
		)
		for tick: int in 90:
			if extra == &"dash":
				# Into the shot, just before it arrives. That sends it back.
				inputs.seats[1].button(Controls.LEFT, true)
				inputs.seats[1].button(Controls.DODGE, tick >= 4)
			_ticks(game, 1)
		if said != scenario[3] or game.cause:
			_fail("A shot was called %s, %s" % [said, scenario])


func _shot_cues() -> void:
	const Powers := Series.Powers
	# A suit, how it fires, and what is heard how many seconds after the press.
	for scenario: Array in [
		[Powers.Family.SPIN, Powers.Pattern.HEAVY, [[&"comeback", 0.41]]],
		[Powers.Family.COMET, Powers.Pattern.HEAVY, [[&"burst", 0.65]]],
		[Powers.Family.LAG, Powers.Pattern.HEAVY, [[&"burst", 0.76]]],
		[Powers.Family.CASH, Powers.Pattern.HEAVY, [[&"bounce", 0.02]]],
		[Powers.Family.SKIP, Powers.Pattern.FAN, []],
		[Powers.Family.SKIP, Powers.Pattern.ECHO, [[&"volley", 0.37]]],
		[Powers.Family.SKIP, Powers.Pattern.STACK, [[&"volley", 0.21], [&"volley", 0.51]]],
		[Powers.Family.SKIP, Powers.Pattern.PINCER, [[&"volley", 0.16]]],
	]:
		var said: Array[String] = []
		var game := _scrap(said, Vector2(-140, 0))
		var form: int = scenario[0] + Powers.FAMILIES * scenario[1]
		var heard := []
		game.event.connect(func(kind: StringName, actor: int, _b: int, at: Vector2, power: int) -> void:
			if kind in CUES:
				heard.append([kind, game.elapsed])
				if actor != 0 or at != game.cause.pos or power != form:
					_fail("Wrong %s: P%d at %s with %d, %s" % [kind, actor + 1, at, power, scenario])
		)
		game.fighters[0].power = form
		# Into the roof for the one that bounces, clear of everything for the rest.
		game.controls.seats[0].aim = Vector2(1, 0.5).normalized() if scenario[0] == Powers.Family.CASH else Vector2.UP
		game.controls.seats[0].button(Controls.ATTACK, true)
		_ticks(game, 60)
		var right: bool = heard.size() == scenario[2].size()
		for i: int in mini(heard.size(), scenario[2].size()):
			right = right and heard[i][0] == scenario[2][i][0] and absf(heard[i][1] - scenario[2][i][1]) < 0.02
		if not right:
			_fail("A shot was heard as %s, %s" % [heard, scenario])


func _fists() -> void:
	# The ticks P1 presses and lets go of fire on with an empty gun, what P2 is up to, everything
	# that should be said about it and the shots P1 ends up with.
	for scenario: Array in [
		[[1, 2], &"", ["windup", "throw", "clonk by throw"], 0],
		[[1, 9], &"", ["windup", "throw", "clonk by throw"], 0],
		[[1, 2, 12, 13], &"", ["windup", "throw", "clonk by throw", "windup", "punch", "ko by punch", "loot"], 2],
		[[1, 11], &"", ["windup", "punch", "ko by punch", "loot"], 2],
		[[1, 41], &"", ["windup", "punch", "ko by punch", "loot"], 2],
		[[1, 13], &"empty", ["windup", "punch", "ko by punch", "loot"], 1],
		[[1, 13], &"shield", ["windup", "punch", "hit by punch"], 0],
		[[1, 13], &"dash", ["windup", "punch", "absorb by punch", "perfect by punch"], 0],
		[[1, 13], &"bedrock", ["windup", "punch"], 0],
		[[1, 13], &"dirt", ["windup", "punch", "dig", "ko by punch", "loot"], 2],
		[[1, 13], &"fists", ["windup", "windup", "punch", "punch", "clash"], 0],
		[[1, 13], &"gun", ["windup", "cast", "punch", "ko by punch", "loot", "ko by shot"], 2],
	]:
		var extra: StringName = scenario[1]
		var said: Array[String] = []
		var game := _scrap(said, Vector2(-40 if extra == &"gun" else -60, 0))
		var seats := game.controls.seats
		var fist := game.fighters[0]
		var rival := game.fighters[1]
		fist.ammo = 0
		rival.shielded = extra == &"shield"
		match extra:
			&"empty", &"fists":
				rival.ammo = 0
			&"bedrock", &"dirt":
				Stage.rock(game.arena, Vector2(608, 584), Vector2(616, 648), Stage.Ground.DIRT if extra == &"dirt" else Stage.Ground.BEDROCK)
		var down := false
		var drawn := 0
		for tick: int in range(1, 61):
			down = down != (tick in scenario[0])
			seats[0].button(Controls.ATTACK, down)
			seats[1].button(Controls.ATTACK, down if extra == &"fists" else extra == &"gun" and tick == 18)
			seats[1].button(Controls.DODGE, extra == &"dash" and tick == 19)
			var heard := said.size()
			_ticks(game, 1)
			for what: String in said.slice(heard):
				if what == "windup":
					drawn = tick
				elif what == "punch" and (tick - drawn) / 60.0 < Fighter.WINDUP_TIME:
					_fail("A punch came %d ticks after the arm went back, %s" % [tick - drawn, scenario])
				elif what == "clonk by throw" and not rival.busy:
					_fail("A gun on the head must leave them stumbling")
		if said != scenario[2] or fist.ammo != scenario[3]:
			_fail("Fire on ticks %s went %s and left %d shots, %s" % [scenario[0], said, fist.ammo, scenario])
		if said.back() == "clonk by throw":
			if rival.hp != Fighter.FULL_HP or rival.pos.x < 660 or not fist.unarmed:
				_fail("A thrown gun must cost P2 a step and P1 the gun")
			fist.ammo = 1
			_ticks(game, 1)
			if fist.unarmed:
				_fail("New shots must put a gun back in the hand")


func _boots() -> void:
	# P1's feet from P2's as P1 presses down, what else is going on, everything that should be said
	# about it and the shots P1 ends up with.
	for scenario: Array in [
		[Vector2(0, -200), &"", ["dive", "stomp", "ko by stomp", "loot"], 3],
		[Vector2(14, -200), &"", ["dive", "stomp", "ko by stomp", "loot"], 3],
		[Vector2(40, -200), &"", ["dive", "thud"], 2],
		[Vector2(-70, -200), &"run", ["dive", "thud"], 2],
		[Vector2(-10, -200), &"dash", ["dive", "absorb by stomp", "perfect by stomp", "thud"], 2],
		[Vector2(0, -200), &"shield", ["dive", "stomp", "hit by stomp"], 2],
		[Vector2(0, -200), &"fall", [], 2],
		[Vector2(0, -200), &"off", [], 2],
		[Vector2(40, -30), &"", [], 2],
		[Vector2(60, 0), &"", [], 2],
		# From under the roof, all the way round the map.
		[Vector2(60, 30), &"", ["dive", "thud"], 2],
	]:
		for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
			var extra: StringName = scenario[1]
			var said: Array[String] = []
			var game := _scrap(said, scenario[0], world)
			var stage := game.arena
			var diver := game.fighters[0]
			var rival := game.fighters[1]
			var crown := rival.pos - Vector2(0, 2 * Fighter.HALF_HEIGHT * rival.down)
			diver.ammo = 2
			rival.shielded = extra == &"shield"
			game.rules.boots = extra != &"off"
			diver.velocity.x = Fighter.SPEED if extra == &"run" else 0.0
			game.controls.seats[0].button(Controls.RIGHT, extra == &"run")
			var bounce := 0.0
			var mark := Vector2.INF
			for tick: int in range(1, 61):
				# The dash has to start on the tick the boots land, or it carries P2 clear of them.
				var close := stage.delta(diver.pos, crown).y * diver.down < Fighter.DIVE_SPEED / 60.0
				game.controls.seats[0].button(Controls.DROP, tick == 1 and extra != &"fall")
				game.controls.seats[1].button(Controls.DODGE, extra == &"dash" and close)
				var heard := said.size()
				_ticks(game, 1)
				if diver.diving and mark == Vector2.INF:
					mark = diver.landing
				if diver.diving and stage.delta(mark, diver.landing).length() > 3:
					_fail("The landing spot moved from %s to %s, %s" % [mark, diver.landing, scenario])
				for what: String in said.slice(heard):
					var off := stage.delta(diver.landing, diver.pos)
					if what in ["stomp", "thud"] and absf(off.x) > 1 or what == "thud" and absf(off.y) > 1:
						_fail("The landing spot was %s, not %s, %s" % [diver.landing, diver.pos, scenario])
					if what == "thud" and (diver.knee <= 0 or not diver.busy):
						_fail("A dive that misses must end on one knee")
				if "stomp" in said:
					bounce = maxf(bounce, stage.delta(diver.pos, crown).y * diver.down)
			if said != scenario[2] or diver.ammo != scenario[3]:
				_fail("A dive went %s and left %d shots in world %d, %s" % [said, diver.ammo, world, scenario])
			if "stomp" in said and bounce < 100:
				_fail("Landing on a head only bounced P1 %d px, %s" % [bounce, scenario])


func _dry_fire() -> void:
	# A press with an empty gun clicks once, however long it's held, unless an arm goes back.
	for scenario: Array in [
		[false, 0, ["empty"]],
		[false, 1, ["cast"]],
		[true, 0, ["windup"]],
		[true, 1, ["cast"]],
	]:
		var said: Array[String] = []
		var game := _scrap(said, Vector2(-60, 0))
		game.rules.fists = scenario[0]
		game.fighters[0].ammo = scenario[1]
		game.controls.seats[0].aim = Vector2.UP
		game.controls.seats[0].button(Controls.ATTACK, true)
		_ticks(game, 30)
		if said != scenario[2]:
			_fail("Holding fire went %s, %s" % [said, scenario])


# Whoever has the gold can't fight, so their empty gun stays quiet.
func _gold_hands() -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.fists = true
	var game := Series.new(inputs, 24, Series.Mode.PAY, rules)
	_job_room(game)
	_ticks(game, 68)
	var carrier := Fighter.new(0, 0, game.job.stop.pos, game.arena)
	carrier.ammo = 0
	game.fighters[0] = carrier
	_ticks(game, 1)
	var said: Array[String] = []
	_listen(game, said)
	inputs.seats[0].button(Controls.ATTACK, true)
	_ticks(game, 1)
	inputs.seats[0].button(Controls.ATTACK, false)
	_ticks(game, 30)
	if game.job.carrier != carrier or said:
		_fail("Fire with hands full of gold went %s" % [said])


# P1 picks up gold that can be thrown and lets fly at P2, 260 px to the right. P3 is P1's teammate.
func _gold_throws() -> void:
	# What's different, and everything that should come of it. The last number says how they got the gold: 0 off the
	# floor, 1 out of the air from their own side, 2 from a rival. Off P2's head it bounces on to P3, 300 px behind them.
	var stories := {
		&"nothing": ["carry 0 x0", "heave 0", "hurl 0", "ko 0>1 by gold", "carry 2 x0"],
		&"P1 is out of shots": ["carry 0 x0", "heave 0", "hurl 0", "ko 0>1 by gold", "carry 2 x0"],
		&"P1 holds fire": ["carry 0 x0", "heave 0", "hurl 0", "ko 0>1 by gold", "carry 2 x0"],
		&"P1 presses too soon": ["carry 0 x0"],
		&"P1 throws it straight up": ["carry 0 x0", "heave 0", "hurl 0", "carry 0 x1"],
		&"P2 dashes at it": ["carry 0 x0", "heave 0", "hurl 0", "carry 1 x2"],
		&"P3 runs ahead of it": ["carry 0 x0", "heave 0", "hurl 0", "carry 2 x1"],
		&"there's a wall": ["carry 0 x0", "heave 0", "hurl 0"],
		&"nobody fetches it": ["carry 0 x0", "heave 0", "hurl 0", "carry 0 x0"],
		&"P2 shoots P1": ["carry 0 x0", "cast 1", "ko 1>0 by shot", "drop 0", "carry 1 x0"],
	}
	for story: StringName in stories:
		var said: Array[String] = []
		var game := _gilded(said)
		var seats := game.controls.seats
		var bodies := game.fighters
		var close := story == &"P2 shoots P1"
		var walled := story in [&"there's a wall", &"nobody fetches it"]
		if walled:
			_wall(game.arena, Vector2(760, Stage.FLOOR))
		if close:
			bodies[1].center_on(Vector2(664, bodies[1].center().y))
		if story == &"P3 runs ahead of it":
			bodies[2].center_on(Vector2(700, bodies[2].center().y))
		if story == &"P1 is out of shots":
			bodies[0].ammo = 0
		seats[0].aim = Vector2.UP if story == &"P1 throws it straight up" else Vector2.RIGHT
		seats[1].aim = Vector2.LEFT
		var press := 5 if story == &"P1 presses too soon" else 15
		var release := 60 if story == &"P1 holds fire" else press
		# It has to be all the way back first.
		var due := maxi(release + 1, press + ceili(Fighter.HEAVE_TIME * 60))
		var flew := 0
		var fell := 0
		var pace := INF
		for tick: int in range(1, 415 if story == &"nobody fetches it" else 140):
			seats[0].button(Controls.ATTACK, tick >= press and tick <= release and not close)
			seats[1].button(Controls.ATTACK, tick == press and close)
			seats[1].button(Controls.LEFT, tick in range(20, 32) if close else story == &"P2 dashes at it" and tick in range(40, 50))
			seats[1].button(Controls.DODGE, story == &"P2 dashes at it" and tick in range(40, 44))
			seats[2].button(Controls.RIGHT, story == &"P3 runs ahead of it" and tick in range(24, 74))
			_ticks(game, 1)
			if said.back() == "hurl 0" and not flew:
				flew = tick
				if flew != due:
					_fail("Gold when it's %s must leave P1's hands after %d ticks, not %d" % [story, due, flew])
			if said.back() == "drop 0" and not fell:
				fell = tick
			elif said.back() == "carry 1 x0" and fell:
				if tick < fell + 15:
					_fail("Gold that has just been knocked loose is nobody's for a moment")
				fell = 0
			if tick < 74 and said.back() == "carry 2 x1":
				pace = minf(pace, bodies[2].velocity.x)
		if said != stories[story]:
			_fail("Gold when it's %s went %s" % [story, said])
		if story == &"P3 runs ahead of it" and not is_equal_approx(pace, Fighter.SPEED * Fighter.LADEN):
			_fail("Catching the gold must cost P3 a tenth of their speed, and it left them %f" % pace)
		if story == &"there's a wall" and (game.job.gold.hot or game.job.gold.velocity or game.job.cash.x > 750):
			_fail("Gold that ran into a wall must come to rest in front of it")


func _hop_home() -> void:
	# Where P3 and P2 stand, the ticks P1 holds jump from and lets go on, what else is going on,
	# everything that should happen to P1's head and who does it, and the shots P1 (-1 if they're
	# still out) and P3 end up with.
	for scenario: Array in [
		[645, 1100, [0, 0], &"", ["pop 0", "rescue 2", "return 0"], 1, 2],
		[500, 1100, [40, 70], &"", ["pop 0", "coil 0", "leap 0", "rescue 2", "return 0"], 1, 2],
		[500, 1100, [40, 70], &"jump", ["pop 0", "coil 0", "leap 0", "rescue 2", "return 0"], 2, 3],
		[500, 1100, [40, 70], &"dash", ["pop 0", "coil 0", "leap 0", "rescue 2", "return 0"], 1, 2],
		[500, 1100, [40, 70], &"rival", ["pop 0", "coil 0", "leap 0", "butt 0", "fizzle 0"], -1, 2],
		[500, 1100, [40, 50], &"", ["pop 0", "coil 0", "hop 0", "fizzle 0"], -1, 2],
		[60, 1100, [0, 0], &"", ["pop 0", "fizzle 0"], -1, 2],
		[60, 650, [0, 0], &"again", ["pop 0", "punt 1", "fizzle 0"], -1, 2],
	]:
		for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
			var extra: StringName = scenario[3]
			var said: Array[String] = []
			var game := _quartet(said, scenario[0], scenario[1], world)
			var seats := game.controls.seats
			var out := game.fighters[0]
			_knock_out(game, 0)
			var waited := 0.0
			for tick: int in range(1, 371):
				seats[0].button(Controls.JUMP, tick >= scenario[2][0] and tick < scenario[2][1])
				seats[2].button(Controls.JUMP, extra == &"jump" and tick >= 115)
				if extra in [&"dash", &"rival"] and said.back() == "leap 0":
					# Right in its way.
					var rival := Fighter.new(1, 1, out.head.pos - Vector2(0, 24 * out.head.down), game.arena)
					rival.dash = Fighter.DASH_WINDOW if extra == &"dash" else 0.0
					game.fighters[1] = rival
					extra = &""
				elif extra == &"again" and said.back() == "punt 1":
					out.head.center_on(game.fighters[1].center())
				var heard := said.size()
				_ticks(game, 1)
				if heard == said.size():
					continue
				if said.back() == "return 0":
					waited = tick / 60.0
				elif said.back() == "butt 0" and (not game.fighters[1].hp or game.fighters[1].reel <= 0):
					_fail("A head must bowl P2 over, not knock them out")
			var back := game.fighters[0]
			if said != scenario[4] or (back.ammo if back.hp else -1) != scenario[5] or game.fighters[2].ammo != scenario[6]:
				_fail("P1's head went %s and left %d and %d shots in world %d, %s" % [said, back.ammo, game.fighters[2].ammo, world, scenario])
			if scenario[0] == 645 and absf(waited - Fighter.Head.LOOSE) > 0.02:
				_fail("A head can be picked up once it has come off, not after %.2f s" % waited)
			if back.hp:
				# Away from P3, who'd take the shot instead.
				back.pos = game.arena.entry(Vector2(560, Stage.FLOOR))
				_knock_out(game, 0)
				if back.hp or said.count("pop 0") != 1:
					_fail("Nobody gets a second way home in one round, %s" % [scenario])


# With nobody to go home to, or no time left, a knockout is the end of it.
func _no_way_home() -> void:
	# How many are playing, what, the reason, what happens to P1's head and whether that ends the round.
	for scenario: Array in [
		[2, Series.Mode.LAST, &"", [], true],
		[3, Series.Mode.LAST, &"", [], false],
		[4, Series.Mode.SLAYER, &"", [], false],
		[4, Series.Mode.LAST, &"off", [], false],
		[4, Series.Mode.LAST, &"late", [], false],
		[4, Series.Mode.LAST, &"alone", [], true],
		[4, Series.Mode.LAST, &"both", ["pop 0"], true],
	]:
		var said: Array[String] = []
		var game := _quartet(said, 60, 1100, Arena.Rules.World.NORMAL, scenario[0], scenario[1])
		match scenario[2]:
			&"off": game.rules.hop_home = false
			&"late": game.elapsed = Series.SHRINK
			&"alone": game.fighters[2].hp = 0
		_knock_out(game, 0)
		if scenario[2] == &"both":
			_knock_out(game, 2)
		if said != scenario[3] or (game.phase == Series.Phase.RESULT) != scenario[4]:
			_fail("A knockout went %s and into phase %d, %s" % [said, game.phase, scenario])


# After the last knockout nobody can be hurt any more, but nobody freezes either.
func _last_moves() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		var said: Array[String] = []
		var game := _quartet(said, 645, 1100, world)
		game.scores[1] = Series.TO_WIN - 1
		var seats := game.controls.seats
		var runner := game.fighters[1]
		var brain := game.fighters[3]
		seats[3].assign(Controls.CPU)
		_knock_out(game, 0)
		# P2 runs right with a fist back, a CPU runs left, and the roof carries along whatever lands on it. Then P3
		# goes down, with a shot of theirs still on its way to P2.
		var head := game.fighters[0].head
		game.arena.platforms[0].shift_x = 3.0
		runner.ammo = 0
		seats[1].button(Controls.RIGHT | Controls.ATTACK, true)
		seats[3].button(Controls.LEFT, true)
		_ticks(game, 8)
		if head.grounded or not runner.windup:
			_fail("P1's head must still be in the air, and P2's fist back")
		game.pulses.append(Cast.Pulse.new(game.fighters[2], runner.center() - Vector2(60, 0), Vector2.RIGHT))
		_knock_out(game, 2)
		_ticks(game, 60)
		if game.phase != Series.Phase.RESULT or runner.hp <= 0 or runner.windup or runner.velocity.x != Fighter.SPEED:
			_fail("P2 must run on without a scratch or a fist in world %d, not at %s" % [world, runner.velocity])
		if brain.velocity.x:
			_fail("Nobody steers a CPU after the last knockout, so it must stop")
		var spot := head.pos
		seats[1].button(Controls.RIGHT, false)
		seats[1].button(Controls.LEFT, true)
		_ticks(game, 20)
		if not head.grounded or head.pos != spot:
			_fail("P1's head must come down and lie still in world %d, not go from %s to %s" % [world, spot, head.pos])
		seats[1].button(Controls.JUMP, true)
		_ticks(game, 90)
		if game.phase != Series.Phase.DONE or not runner.ground or runner.velocity.x:
			_fail("P2 must land and stop once the match is over in world %d, not fly at %s" % [world, runner.velocity])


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
				_room(game)
				_ticks(game, 68)
				var back := 4 - front
				var lane := Stage.MIDDLE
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
		_room(game)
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
		if guard.ammo != (2 if dash else 1) or (dash and not _one_ball(game)):
			_fail("An entry guard must absorb three pulses for one credit; passive entry gets none")


func _returning_guard() -> void:
	for dash: bool in [false, true]:
		var inputs := Controls.new()
		for id: int in 4:
			inputs.seats[id].assign(id)
		var rules := Arena.Rules.new()
		rules.respawn = 1
		var game := Series.new(inputs, 108, Series.Mode.SLAYER, rules)
		_room(game)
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
	_room(game)
	var guard := Fighter.new(1, 1, Vector2(650, Stage.FLOOR), game.arena)
	guard.shielded = true
	guard.ammo = 0
	game.fighters[0] = Fighter.new(0, 0, Vector2(520, Stage.FLOOR), game.arena)
	game.fighters[0].power = 213 # Echo Buzz CEO.
	inputs.seats[0].aim = Vector2(1, -0.09).normalized() # Clear the floor on the low weave.
	game.fighters[1] = guard
	game.fighters[3] = Fighter.new(3, 1, Vector2(764, Stage.FLOOR), game.arena)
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
	_room(game)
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
	if defender.ammo != 2 or not _one_ball(game):
		_fail("Two opponents' simultaneous Fans must pay two charges even at equal volley numbers")


# Whether all that's left in the air is one shot on its way back.
func _one_ball(game: Series) -> bool:
	return game.pulses.size() == 1 and game.pulses[0] is Series.Rally


func _guard_ties() -> void:
	for guard: int in [1, 3]:
		for direction: int in [-1, 1]:
			for behind: float in [0.0, 0.00006, 0.01]:
				var inputs := Controls.new()
				for id: int in 4:
					inputs.seats[id].assign(id)
				var game := Series.new(inputs, 108, Series.Mode.SLAYER)
				_room(game)
				_ticks(game, 68)
				var ally := 4 - guard
				var lane := Stage.MIDDLE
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
			_room(game)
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


# P1 puts an arm up on the first tick and P3 on the tenth. If both keep them up, whoever is between them is out.
func _bro_fu() -> void:
	# What else happens, and everything that should come of it.
	var stories := {
		&"nothing": ["offer 0", "answer 2", "beam 0", "ko 2"],
		&"nobody answers": ["offer 0", "snub 0"],
		&"never mind": ["offer 0"],
		&"P1 keeps tapping": ["offer 0"],
		&"P1 lets go": ["offer 0", "answer 2", "waver 0", "answer 0", "beam 2", "ko 2"],
		&"P1 dashes off": ["offer 0", "answer 2", "waver 0"],
		&"P1 is hit by a gun": ["offer 0", "answer 2", "waver 0", "answer 0", "beam 2", "ko 2"],
		&"P1 is a loose head": ["offer 0", "answer 2", "ko 1", "waver 0", "answer 0", "beam 2", "ko 0"],
		&"P1 is out": ["offer 0", "answer 2", "ko 1", "waver 0", "answer 0", "beam 2", "ko 2"],
		&"P2 dashes": ["offer 0", "answer 2", "beam 0", "absorb 1"],
		&"P2 has a shield": ["offer 0", "answer 2", "beam 0", "hit 2"],
		&"P2 jumps": ["offer 0", "answer 2", "beam 0"],
		&"P2 is the last one": ["offer 0", "answer 2", "beam 0", "ko 2", "result 0"],
	}
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for story: StringName in stories:
			var said: Array[String] = []
			var game := _bros(said, 690, world)
			var seats := game.controls.seats
			var caller := game.fighters[0]
			var rival := game.fighters[1]
			game.rules.hop_home = story != &"P1 is out"
			rival.shielded = story == &"P2 has a shield"
			if story == &"P2 is the last one":
				game.fighters[3].hp = 0
			var holds := 45 if story == &"nobody answers" else 20 if story in [&"never mind", &"P1 keeps tapping"] else 40 if story == &"P1 dashes off" else 999
			var answered := 0
			for tick: int in range(1, 131):
				var lets_go := (story == &"P1 lets go" and tick in range(20, 25)) or (story == &"P1 keeps tapping" and tick % 6 < 3)
				seats[0].button(Controls.BRO, tick < holds and not lets_go)
				seats[2].button(Controls.BRO, tick >= 10 and holds > 20 and holds != 45)
				# Nobody shoots with an arm up, however hard they try.
				seats[0].button(Controls.ATTACK, tick in range(11, 14) and story != &"P1 keeps tapping")
				seats[0].button(Controls.DODGE, story == &"P1 dashes off" and tick in range(36, 40))
				seats[1].button(Controls.DODGE, story == &"P2 dashes" and tick in range(44, 48))
				seats[1].button(Controls.JUMP, story == &"P2 jumps" and tick in range(36, 60))
				if tick == 20 and story == &"P1 is hit by a gun":
					caller.stagger(Vector2.LEFT, 100)
				elif tick == 20 and story in [&"P1 is a loose head", &"P1 is out"]:
					game.pulses.append(Cast.Pulse.new(rival, caller.center(), Vector2.RIGHT))
				var heard := said.size()
				_ticks(game, 1)
				for line: String in said.slice(heard):
					if line.begins_with("answer"):
						answered = tick
					elif line.begins_with("beam") and absi(tick - answered - 30) > 1:
						_fail("The others get half a second to scatter, not %d ticks, when %s" % [tick - answered, story])
			if said != stories[story]:
				_fail("The Bro-Fu went %s in world %d when %s" % [said, world, story])
			if caller.arm or caller.firing or (game.fighters[2].arm and story != &"P1 dashes off"):
				_fail("Arms must come down again when %s" % story)
			if story == &"P1 dashes off" and absf(caller.pos.x - 540) < 60:
				_fail("A dash must get P1 out of it, even just before it fires")


# Once a round, or every so often where people come back. With three players there are no pairs.
func _bro_fu_again() -> void:
	for mode: Series.Mode in [Series.Mode.LAST, Series.Mode.SLAYER]:
		var said: Array[String] = []
		var game := _bros(said, 1100, Arena.Rules.World.NORMAL, 4, mode)
		var beams := 0
		for id: int in [0, 2]:
			game.controls.seats[id].button(Controls.BRO, true)
		_ticks(game, 60 * 19)
		if said.count("beam 0") != 1:
			_fail("One beam is all a pair gets in 19 seconds, not %d" % said.count("beam 0"))
		if mode == Series.Mode.LAST:
			continue
		_ticks(game, 60 * 3)
		if said.count("beam 0") != 2:
			_fail("Where people come back, a pair gets another beam after 20 seconds")
	var said: Array[String] = []
	var game := _bros(said, 690, Arena.Rules.World.NORMAL, 3)
	for id: int in [0, 2]:
		game.controls.seats[id].button(Controls.BRO, true)
	_ticks(game, 60)
	if game.bros or said:
		_fail("With three players there's nobody to put an arm up for")


# With nothing under someone who's out, their arm comes out of the nearest floor. If that's shot away, it's the next.
func _bro_fu_ledge() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		var said: Array[String] = []
		var game := _bros(said, 640, world)
		var stage := game.arena
		Stage.rock(stage, Vector2(848, 560), Vector2(912, 584), Stage.Ground.DIRT)
		stage.paths().update(Rect2i(106, 59, 8, 3))
		game.rules.hop_home = false
		game.fighters[0].ground = null
		game.fighters[0].center_on(Vector2(950, 400))
		_knock_out(game, 0)
		game.controls.seats[0].button(Controls.BRO, true)
		_ticks(game, 40)
		for spot: Vector2 in [Vector2(888, 560 if stage.down > 0 else 584), Vector2(1064, 648 if stage.down > 0 else 672)]:
			var foot := game.bros[0].place(0) + Vector2(0, Fighter.HALF_HEIGHT * stage.down)
			if foot.distance_to(spot) > 0.1 or not game.fighters[0].arm:
				_fail("In world %d the arm must come out of the floor at %s, not at %s" % [world, spot, foot])
			stage.dig(Vector2(880, 572), 60)
			_ticks(game, 2)


# The line runs straight across the picture, so which way round the map it goes is up to the camera. Once it hums, it
# stays on that side.
func _beam_way() -> void:
	var said: Array[String] = []
	var game := _bros(said)
	var pair := game.bros[0]
	game.fighters[0].center_on(Vector2(200, 400))
	game.fighters[2].center_on(Vector2(1000, 400))
	for scenario: Array in [
		# Where the camera looks, how much it hums, and how far across the line goes.
		[640, 0.0, 800],
		[0, 0.0, -480],
		[640, 0.5, -480],
	]:
		game.arena.view = Transform2D(0, Arena.SCREEN * 0.5 - Vector2(scenario[0], 400))
		pair.hum = scenario[1]
		pair.follow(game.fighters)
		if absf(pair.to.x - pair.from.x - scenario[2]) > 0.01:
			_fail("The line goes %d px across, not %s" % [pair.to.x - pair.from.x, scenario])


# A beam hits whoever it touches, from one end to the other and no farther.
func _beam_reach() -> void:
	var said: Array[String] = []
	var pair := _bros(said).bros[0]
	pair.front = 1.0
	for scenario: Array in [
		# From where to where, where someone's middle is, and whether it gets them.
		[Vector2(300, 400), Vector2(700, 400), Vector2(500, 369), true],
		[Vector2(300, 400), Vector2(700, 400), Vector2(500, 367), false],
		[Vector2(300, 400), Vector2(700, 400), Vector2(290, 400), false],
		[Vector2(500, 200), Vector2(500, 600), Vector2(521, 400), true],
		[Vector2(500, 200), Vector2(500, 600), Vector2(523, 400), false],
		[Vector2(1200, 400), Vector2(1360, 400), Vector2(20, 400), true],
		[Vector2(1200, 400), Vector2(1360, 400), Vector2(640, 400), false],
	]:
		pair.from = scenario[0]
		pair.to = scenario[1]
		if (pair.reaches(1, scenario[2]) >= 0) != scenario[3]:
			_fail("The beam has the wrong reach, %s" % [scenario])


# It burns through rock from both ends, a few holes at a time, and leaves the floor they stand on alone.
func _beam_digs() -> void:
	var said: Array[String] = []
	var game := _bros(said, 1100)
	var ground := game.arena.ground
	Stage.rock(game.arena, Vector2(488, 648), Vector2(792, 672), Stage.Ground.DIRT)
	Stage.rock(game.arena, Vector2(600, 560), Vector2(704, 648), Stage.Ground.DIRT)
	var dug: Array[int] = [0]
	game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind == &"dig" and game.how == &"beam":
			dug[0] += 1
	)
	for id: int in [0, 2]:
		game.controls.seats[id].button(Controls.BRO, true)
	var most := 0
	for tick: int in 60:
		dug[0] = 0
		_ticks(game, 1)
		most = maxi(most, dug[0])
	if most < 1 or most > 4 or not ground.open(Vector2(560, 632), Vector2(180, 0)):
		_fail("The beam must burn a way through a wall, at most four holes at a time, not %d" % most)
	for x: int in range(496, 784, 8):
		if not ground.hits(Rect2(x + 1, 649, 6, 6)):
			_fail("The beam must leave the floor alone, and there's a hole at %d" % x)
			break


func _ticks(game: Series, frames: int) -> void:
	for tick: int in frames:
		game.step(1.0 / 60)
		game.controls.end_tick()


func _check_sides() -> void:
	for solo: bool in [false, true]:
		_check_allies(solo)


func _check_allies(solo: bool) -> void:
	for count: int in [3, 4]:
		var rules := Arena.Rules.new()
		rules.solo = solo
		var controls := Controls.new()
		var join := InputEventKey.new()
		join.physical_keycode = KEY_C
		join.pressed = true
		for i: int in count:
			controls.feed(join, true)
		var game := Series.new(controls, 84, Series.Mode.LAST, rules)
		var actors := game.fighters
		for i: int in count:
			for j: int in range(i + 1, count):
				var target := Fighter.new(j, actors[j].side, actors[j].pos, game.arena)
				var pulse := Cast.Pulse.new(actors[i], target.center(), Vector2.RIGHT)
				var blocked := pulse.contact(target) == Fighter.Hit.NONE
				if blocked != (count == 4 and j - i == 2 and not solo):
					_fail("Three-way FFA has no allies; only P1+P3 and P2+P4 share immunity in 2v2, solo=%s" % solo)
		if game.sides.size() != (2 if count == 4 and not solo else count) or game.bros.size() != (2 if count == 4 and not solo else 0):
			_fail("%d players with solo=%s make sides %s and %d pairs" % [count, solo, game.sides, game.bros.size()])


# Four on their own. Everyone starts beside everyone else twice in six maps.
func _solo_starts() -> void:
	var game := _solo()
	var beside := {}
	for map: int in range(1, 7):
		game.map = map
		var starts: Array[int] = []
		for place: int in 4:
			starts.append(game._start_of(place))
		for start: int in 4:
			if start not in starts:
				_fail("Nobody starts at place %d of map %d: %s" % [start, map, starts])
		for a: int in 4:
			for b: int in range(a + 1, 4):
				if starts[a] % 2 == starts[b] % 2:
					beside[[a, b]] = beside.get([a, b], 0) + 1
	if beside.size() != 6 or beside.values().any(func(times: int) -> bool: return times != 2):
		_fail("On your own everyone must be your neighbour equally often, not %s" % beside)


# The round goes on until one is left, and the point is theirs alone. Four times makes the match.
func _solo_match() -> void:
	var game := _solo()
	for map: int in 4:
		_room(game)
		_ticks(game, 68)
		for out: int in [2, 0, 1]:
			if game.phase != Series.Phase.PLAY:
				_fail("The round ended before only P4 was left")
			_knock_out(game, out)
		_ticks(game, 60)
		if game.round_winner != 3 or game.scores != [0, 0, 0, map + 1]:
			_fail("P4 was the last one up, but side %d got it: %s" % [game.round_winner, game.scores])
			return
		_ticks(game, 140)
	if game.phase != Series.Phase.DONE or game.winner != 3:
		_fail("Four rounds must win P4 the match, not phase %d with winner %d" % [game.phase, game.winner])


# Four on their own. Once only P3 and P4 are left, whoever is out can back one of them, and P3 wins.
func _bets() -> void:
	# P1 is out first. P3 stands on the left, P4 in the middle and P2 on the right, and P3 wins. Whom P1 backs, in order.
	var stories: Dictionary[StringName, Array] = {
		&"P1 pushes left": [2], &"P1 pushes up": [3], &"P1 pushes right": [1], &"P1 pushes down": [],
		&"P1 pushes left at once": [], &"P1 has been pushing left all along": [], &"P1 pushes left and then right": [2],
		&"P1 tilts the stick to the right": [1], &"P1 lets go of the stick first and then goes left": [2],
		&"P3 and P4 change places and P1 pushes left": [3], &"P3 and P4 are nearly level and P1 pushes left": [2],
		&"P1 is choosing, P3 and P4 change places and P1 pushes left": [2],
		&"P1 is choosing, P2 goes down and P1 pushes up": [3], &"P1 is choosing, P2 goes down and P1 pushes right": [],
		&"P2 is out too and P1 pushes right": [3], &"P2 is out too and P1 pushes up": [],
		&"P1 pushes right, P2 goes down and P1 pushes left": [1, 2], &"P1 pushes left, P2 goes down and P1 pushes right": [2],
		&"P1 is a computer and P4 has most shots": [3], &"P1 has a hand to bring up and pushes left": [],
	}
	for story: StringName in stories:
		var said: Array[String] = []
		var hand := story.begins_with("P1 has a hand")
		var game := _solo(func(rules: Arena.Rules) -> void:
			rules.bets = true
			rules.zombies = hand)
		_room(game)
		_ticks(game, 68)
		for id: int in 4:
			_stand(game, id, [590, 740, 540, 640][id])
		game.event.connect(func(kind: StringName, actor: int, target: int, _p: Vector2, _v: int) -> void:
			if kind in [&"bet", &"paid"]:
				said.append("%s %d>%d" % [kind, actor, target]))
		var seat := game.controls.seats[0]
		if story.begins_with("P1 is a computer"):
			seat.source = Controls.CPU
			game.fighters[3].ammo = 2
		if story.ends_with("all along"):
			seat.button(Controls.LEFT, true)
		if story.begins_with("P1 lets go"):
			seat.motion(Vector2.RIGHT, false)
		_knock_out(game, 0)
		if story.begins_with("P2 is out too"):
			_knock_out(game, 1)
		for tick: int in range(1, 60):
			match story:
				&"P1 pushes left at once": seat.button(Controls.LEFT, tick == 10)
				&"P1 pushes down": seat.button(Controls.DROP, tick == 30)
				&"P1 pushes up", &"P2 is out too and P1 pushes up": seat.raised = tick == 30
				&"P1 pushes left and then right", &"P1 pushes left, P2 goes down and P1 pushes right":
					seat.button(Controls.LEFT, tick == 30)
					seat.button(Controls.RIGHT, tick == 50)
				&"P1 pushes right, P2 goes down and P1 pushes left":
					seat.button(Controls.RIGHT, tick == 30)
					seat.button(Controls.LEFT, tick == 50)
				&"P1 tilts the stick to the right": seat.motion(Vector2.RIGHT if tick >= 30 else Vector2.ZERO, false)
				&"P1 lets go of the stick first and then goes left":
					seat.motion(Vector2.RIGHT if tick < 40 else Vector2.LEFT if tick >= 50 else Vector2.ZERO, false)
				&"P1 is choosing, P2 goes down and P1 pushes up": seat.raised = tick == 50
				&"P1 is choosing, P2 goes down and P1 pushes right": seat.button(Controls.RIGHT, tick == 50)
				_ when story.ends_with("pushes left"): seat.button(Controls.LEFT, tick == 30)
				_ when story.ends_with("pushes right"): seat.button(Controls.RIGHT, tick == 30)
			if tick == (25 if story.begins_with("P1 is choosing") else 10) and "P3 and P4" in story:
				var swapped := "P3 and P4 change" in story
				_stand(game, 2, 640 if swapped else 595)
				_stand(game, 3, 540 if swapped else 585)
			if tick == 40 and "P2 goes down" in story:
				_knock_out(game, 1)
			_ticks(game, 1)
		if hand:
			if said:
				_fail("Left and right must only steer the mound: %s" % [said])
			continue
		for id: int in [1, 3]:
			if game.fighters[id].hp > 0:
				_knock_out(game, id)
		_ticks(game, 100)
		var right: Array[String] = []
		for id: int in stories[story]:
			right.append("bet 0>%d" % id)
		var won: bool = not right.is_empty() and stories[story].back() == 2
		if won:
			right.append("paid 0>2")
		var shots := 2 if won else 1
		if said != right:
			_fail("Betting must go %s, not %s, when %s" % [right, said, story])
		elif game.map != 2 or game.fighters[0].ammo != shots or game.fighters[0].capacity != shots or game.fighters[1].ammo != 1:
			_fail("P1 must start map 2 with %d shots, not %d, and P2 with 1, when %s" % [shots, game.fighters[0].ammo, story])


# When there's nothing to bet on, or nothing to win with it.
func _no_bets() -> void:
	for story: StringName in [&"", &"the rule is off", &"it's two against two", &"KOs are timed", &"it's the last map"]:
		var change := func(rules: Arena.Rules) -> void:
			rules.bets = story != &"the rule is off"
			rules.solo = story != &"it's two against two"
			rules.respawn = 2 if story == &"KOs are timed" else 0
		var slayer := story in [&"KOs are timed", &"it's the last map"]
		var game := _solo(change, Series.Mode.SLAYER if slayer else Series.Mode.LAST)
		while story == &"it's the last map" and game.map < game.map_limit:
			game.phase = Series.Phase.RESULT
			game.clock = 1
			game.advance_result()
		if (game.bets == null) == (story == &""):
			_fail("There must only be bets with everyone on their own and another map to come, not when %s" % story)


# With Photo Finish on, the last five seconds of a job pay double, whoever has more points then wins the map, and two maps
# win the match.
func _photo_finish() -> void:
	var said: Array[String] = []
	var game := _close_desk(said)
	_ticks(game, 597)
	_stand(game, 0, 140)
	_ticks(game, 303)
	if said != ["double 5", "double 4", "double 3", "double 2", "double 1"] or game.job.points != [20, 0, 0, 0]:
		_fail("Each of the last five seconds must be called once and pay double: %s, %s" % [said, game.job.points])
	if game.phase != Series.Phase.RESULT or game.scores != [1, 0, 0, 0]:
		_fail("A map must be worth one, however many points it took: %s" % [game.scores])

	said.clear()
	game = _close_desk(said)
	_ticks(game, 1020)
	if game.phase != Series.Phase.PLAY or said.count("overtime 0") != 1:
		_fail("A level map must go on past its time, and say so once: %s" % [said])
	_stand(game, 1, 640)
	_ticks(game, 31)
	if game.phase != Series.Phase.RESULT or game.scores != [0, 1, 0, 0]:
		_fail("The next point must win a level map: %s" % [game.scores])

	game = _close_desk(said)
	_ticks(game, 1799)
	var going := game.phase == Series.Phase.PLAY
	_ticks(game, 2)
	if not going or game.phase != Series.Phase.RESULT or game.round_winner != -1 or game.scores.max():
		_fail("A map that's still level 15 seconds later must go to nobody")

	for solo: bool in [false, true]:
		for won: Array in [[0, 0], [0, 1, 1], [0, -1, 1], [0, 1, 2, 3, 2] if solo else [1, 0, 0]]:
			game = _close_desk(said, func(rules: Arena.Rules) -> void: rules.solo = solo)
			for side: int in won:
				if game.map > 1:
					_ticks(game, 68)
				if side >= 0:
					game.job.points[side] = 3
				game.elapsed = game.rules.seconds + (Series.OVERTIME if side < 0 else 0.0) - 0.05
				_ticks(game, 6)
				game.clock = Series.INTERMISSION
				game.advance_result()
			var last: int = won.back()
			var over := won != [0, -1, 1] or not solo
			var level := won == [0, -1, 1]
			if (game.phase == Series.Phase.DONE) != over or over and game.winner != (-1 if level else last):
				_fail("Two maps must win a match, on their own=%s: %s ended with %s, winner %d" % [solo, won, game.scores, game.winner])


# Two against two and fifteen seconds in the job room, far from its three stops. The last five are for the one at x 140.
func _close_desk(said: Array[String], change := Callable()) -> Series:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.photo_finish = true
	rules.worlds = 0
	rules.seconds = 15
	if change:
		change.call(rules)
	var game := Series.new(inputs, 108, Series.Mode.DESK, rules)
	_job_room(game)
	game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, value: int) -> void:
		if kind in [&"double", &"overtime"]:
			said.append("%s %d" % [kind, value]))
	_ticks(game, 68)
	for id: int in 4:
		_stand(game, id, [510, 770, 535, 745][id])
	return game


func _solo(change := Callable(), mode := Series.Mode.LAST) -> Series:
	var controls := Controls.new()
	for id: int in 4:
		controls.seats[id].assign(id)
	var rules := _compact()
	rules.solo = true
	rules.zombies = false
	if change:
		change.call(rules)
	return Series.new(controls, 57, mode, rules)


# Puts someone new in a seat, standing on the floor of the plain room.
func _stand(game: Series, id: int, x: float) -> void:
	game.fighters[id] = Fighter.new(id, game.side_of(id), game.arena.entry(Vector2(x, Stage.FLOOR)), game.arena)


func _compact() -> Arena.Rules:
	# Keep the original seam, prize and cooldown fixtures on the compact, one-shot rules.
	var rules := Arena.Rules.new()
	rules.ammo = 1
	rules.start_form = 0
	rules.shield = true
	rules.wide = false
	rules.worlds = 0
	rules.pinata = false
	return rules


func _duel(mode: Series.Mode, key := 57, rules := _compact()) -> Series:
	var controls := Controls.new()
	for id: int in 2:
		controls.seats[id].assign(id)
	return Series.new(controls, key, mode, rules)


# P1 and P2 on the plain roof with plain guns, fists and boots, in a match that goes on after a
# knockout. Gap is from P2's feet to P1's. Said gets everything they do to each other.
func _scrap(said: Array[String], gap: Vector2, world: Arena.Rules.World = Arena.Rules.World.NORMAL) -> Series:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.start_form = 0
	rules.worlds = 0
	rules.respawn = 8
	rules.fists = true
	rules.boots = true
	var game := Series.new(inputs, 57, Series.Mode.SLAYER, rules)
	var stage := _room(game)
	_ticks(game, 68)
	stage.set_world(world)
	var foot := Vector2(Stage.MIDDLE.x, stage.platforms[0].surface(stage.down))
	var half := Vector2(0, Fighter.HALF_HEIGHT * stage.down)
	game.fighters[1] = Fighter.new(1, 1, foot, stage)
	game.fighters[0] = Fighter.new(0, 0, stage.wrap_point(foot + gap * Vector2(1, stage.down) - half) + half, stage)
	_listen(game, said)
	return game


# Everything about fists, boots and hits, and what did it.
func _listen(game: Series, said: Array[String]) -> void:
	game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind in [&"windup", &"punch", &"throw", &"clonk", &"clash", &"dive", &"stomp", &"thud", &"loot", &"empty", &"cast", &"hit", &"ko", &"absorb", &"perfect", &"dig"]:
			said.append("%s by %s" % [kind, game.how] if game.how else String(kind))
	)


# P2 shoots at P1, who dashes at the shot. It hangs in front of P1 for a moment and then goes back to P2.
func _rally() -> void:
	# What else happens, and everything that should come of it.
	var stories := {
		&"nothing": ["absorb 0", "rally 0>1 x1", "ko 0>1 by rally"],
		&"P3 is in the way": ["absorb 0", "rally 0>1 x1", "ko 0>1 by rally"],
		&"P2 dashes at it": ["absorb 0", "rally 0>1 x1", "absorb 1", "rally 1>0 x2", "ko 1>0 by rally"],
		&"P2 shoots at it": ["absorb 0", "rally 0>1 x1", "cast 1", "swat 0>1", "ko 0>1 by rally"],
		&"P4 shoots P1 in the back": ["absorb 0", "rally 0>1 x1", "absorb 0", "ko 0>1 by rally"],
		&"there's rock in the way": ["absorb 0", "rally 0>1 x1", "dig 0"],
		&"P1's side is knocked out": ["absorb 0", "rally 0>1 x1", "ko 3>0 by shot", "result 1"],
		&"P2 is out": ["absorb 0", "rally 0>3 x1", "ko 0>3 by rally", "result 0"],
		&"the shot comes from above": ["absorb 0"],
		&"it's an empty gun": ["absorb 0"],
		&"the rule is off": ["absorb 0"],
	}
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for story: StringName in stories:
			var said: Array[String] = []
			var game := _rallying(said, world)
			var stage := game.arena
			var seats := game.controls.seats
			var catcher := game.fighters[0]
			var rival := game.fighters[1]
			var down := Vector2(0, stage.down)
			game.rules.rally = story != &"the rule is off"
			var shot := Cast.Pulse.new(rival, rival.center() + Vector2.LEFT * 24, Vector2.LEFT)
			shot.empty_gun = story == &"it's an empty gun"
			match story:
				&"P3 is in the way":
					game.fighters[2].center_on(Vector2(660, rival.center().y))
					shot = Cast.Pulse.new(rival, rival.center() + Vector2.LEFT * 110, Vector2.LEFT)
				&"P1's side is knocked out": game.fighters[2].hp = 0
				&"P2 is out":
					rival.hp = 0
					game.fighters[3].center_on(Vector2(780, rival.center().y))
				&"the shot comes from above": shot = Cast.Pulse.new(rival, catcher.center() + Vector2.RIGHT * 70 - down * 60, down)
			game.pulses.append(shot)
			var caught := 999
			for tick: int in range(1, 108):
				var since := tick - caught
				seats[0].button(Controls.RIGHT, tick < 10)
				seats[0].button(Controls.DODGE, tick in range(2, 6))
				seats[1].button(Controls.LEFT, story == &"P2 dashes at it" and since in range(12, 22))
				seats[1].button(Controls.DODGE, story == &"P2 dashes at it" and since in range(16, 20))
				seats[1].aim = Vector2.LEFT
				seats[1].button(Controls.ATTACK, story == &"P2 shoots at it" and since in range(12, 14))
				if since == 2 and story == &"P4 shoots P1 in the back":
					game.pulses.append(Cast.Pulse.new(game.fighters[3], catcher.center() + Vector2.LEFT * 60, Vector2.RIGHT))
				elif since == 2 and story == &"there's rock in the way":
					Stage.rock(stage, Vector2(672, 600), Vector2(696, 696), Stage.Ground.DIRT)
				elif since == 14 and story == &"P1's side is knocked out":
					game.pulses.append(Cast.Pulse.new(game.fighters[3], catcher.center(), Vector2.RIGHT))
				var stood := catcher.pos
				_ticks(game, 1)
				if since < 8 and since > 0 and catcher.pos != stood:
					_fail("P1 must hang still with the shot when %s" % story)
				if caught == 999 and "rally" in "".join(said):
					caught = tick
			if said != stories[story]:
				_fail("A shot sent back went %s in world %d when %s" % [said, world, story])
			if catcher.catching or game.fighters[1].catching:
				_fail("Nobody can keep hanging there when %s" % story)


# Two people who never flinch. Every return is faster than the last, and the next dash is always ready in time.
func _long_rally() -> void:
	var said: Array[String] = []
	var game := _rallying(said)
	game.rules.rally = true
	game.pulses.append(Cast.Pulse.new(game.fighters[1], game.fighters[1].center() + Vector2.LEFT * 24, Vector2.LEFT))
	var paces := {}
	for tick: int in 420:
		for id: int in 2:
			var seat := game.controls.seats[id]
			var body := game.fighters[id]
			var due := false
			for shot: Cast.Pulse in game.pulses:
				var gap := game.arena.delta(shot.pos, body.center())
				if shot.caster != body and shot.age >= 0.0 and gap.dot(shot.velocity) > 0:
					due = gap.length() < (shot.reach() * 0.8 if shot is Series.Rally else 150.0)
				if shot is Series.Rally and shot.age >= 0.0:
					paces[shot.count] = shot.velocity.length()
			# Back to where they started in between.
			var home := 540.0 if id == 0 else 740.0
			var way := (1.0 if id == 0 else -1.0) if due else home - body.pos.x
			seat.button(Controls.LEFT, way < -4 or (due and way < 0))
			seat.button(Controls.RIGHT, way > 4 or (due and way > 0))
			seat.button(Controls.DODGE, due and body.recharge <= 0)
		_ticks(game, 1)
	var returns := said.filter(func(line: String) -> bool: return line.begins_with("rally")).size()
	if returns < 6 or "ko" in "".join(said):
		_fail("Two people who never flinch should keep a shot going, not %s" % [said])
	for count: int in range(1, 5):
		if paces.get(count + 1, 0.0) <= paces.get(count, INF):
			_fail("Return %d must be faster than return %d: %s" % [count + 1, count, paces])


# Whoever a ball is after dashes straight at it wherever it comes from, unless they're pointing somewhere else. With
# only sideways dashes, that's for as long as they don't face away from it.
func _ball_from_anywhere() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for scenario: Array in [
			[0, 0, true, true], [105, 0, true, true], [180, 0, true, true],
			[40, Controls.RIGHT, true, true], [75, Controls.RIGHT, true, false], [75, Controls.RIGHT | Controls.JUMP, true, true], [180, Controls.RIGHT, true, false],
			[0, 0, false, true], [75, 0, false, true], [105, 0, false, true], [140, 0, false, false], [180, 0, false, false],
		]:
			var angle: int = scenario[0]
			var said: Array[String] = []
			var game := _rallying(said, world)
			game.rules.rally = true
			game.rules.dash_ways = scenario[2]
			var thrower := game.fighters[0]
			var target := game.fighters[1]
			var way := Vector2.from_angle(deg_to_rad(-angle)) * Vector2(1, game.arena.down)
			thrower.ground = null
			thrower.center_on(target.center() + way * 240)
			target.facing = 1.0
			var ball := Series.Rally.new(thrower, target, 1)
			thrower.hold_shot(-ball.age)
			game.pulses.append(ball)
			var seat := game.controls.seats[1]
			for tick: int in 60:
				if ball.in_reach():
					seat.raised = bool(scenario[1] & Controls.JUMP)
					seat.button(Controls.RIGHT, bool(scenario[1] & Controls.RIGHT))
					seat.button(Controls.DODGE, true)
				_ticks(game, 1)
			if ("rally 1>0 x2" in said) != scenario[3]:
				_fail("A dash at a ball from %d degrees went %s in world %d: %s" % [angle, said, world, scenario])
	var nothing: Array[String] = []
	var walled := _rallying(nothing)
	var close := Series.Rally.new(walled.fighters[0], walled.fighters[1], 1)
	close.age = 0.0
	if not close.in_reach():
		_fail("A dash must catch a ball from 180 px away")
	Stage.rock(walled.arena, Vector2(632, 560), Vector2(648, 648), Stage.Ground.DIRT)
	if close.in_reach():
		_fail("Nobody can catch a ball through rock")


# It turns after whoever it's meant for, but once it's past them it flies straight on.
func _rally_aim() -> void:
	var said: Array[String] = []
	var game := _rallying(said)
	var stage := game.arena
	var target := game.fighters[1]
	target.ground = null
	target.center_on(Vector2(840, 400))
	game.fighters[0].center_on(Vector2(540, 400))
	var ball := Series.Rally.new(game.fighters[0], target, 1)
	for tick: int in 40:
		if ball.age >= 0.0:
			target.center_on(target.center() + Vector2.UP * 4)
		ball.advance(1.0 / 60, stage)
	if ball.velocity.y > -100:
		_fail("The ball must turn after someone who climbs away from it, not fly %s" % ball.velocity)
	target.center_on(ball.pos + Vector2.LEFT * 40)
	var straight := ball.velocity
	for tick: int in 20:
		ball.advance(1.0 / 60, stage)
	if ball.velocity != straight:
		_fail("Once it's past them it must fly straight on")


# The same four with Return to Sender's events in said. P1 has P2 at 200 px to the right, and nobody's head pops.
func _rallying(said: Array[String], world := Arena.Rules.World.NORMAL) -> Series:
	var heads: Array[String] = []
	var game := _quartet(heads, 100, 740, world)
	game.rules.hop_home = false
	var bout: WeakRef = weakref(game)
	game.event.connect(func(kind: StringName, actor: int, target: int, _p: Vector2, value: int) -> void:
		match kind:
			&"ko": said.append("ko %d>%d by %s" % [actor, target, (bout.get_ref() as Series).how])
			&"rally": said.append("rally %d>%d x%d" % [actor, target, value])
			&"swat": said.append("swat %d>%d" % [actor, target])
			&"absorb", &"cast", &"hit", &"dig", &"result": said.append("%s %d" % [kind, actor])
	)
	return game


# Up to four people in the plain room with plain guns, two shots each and Hop Home on. P1 stands at
# x 540, so their head rolls to a stop near 645. Said gets everything that happens to heads, and who did it.
func _quartet(said: Array[String], mate: float, rival: float, world: Arena.Rules.World = Arena.Rules.World.NORMAL, count := 4, mode: Series.Mode = Series.Mode.LAST) -> Series:
	var inputs := Controls.new()
	for id: int in count:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.start_form = 0
	rules.worlds = 0
	rules.respawn = 8
	rules.hop_home = true
	rules.zombies = false
	var game := Series.new(inputs, 57, mode, rules)
	var stage := _room(game)
	_ticks(game, 68)
	stage.set_world(world)
	var stands: Array[float] = [540, rival, mate, 1220]
	for id: int in count:
		var body := Fighter.new(id, game.side_of(id), stage.entry(Vector2(stands[id], Stage.FLOOR)), stage)
		body.ammo = 2
		game.fighters[id] = body
	game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind in [&"pop", &"coil", &"hop", &"leap", &"punt", &"butt", &"rescue", &"return", &"fizzle"]:
			said.append("%s %d" % [kind, actor])
	)
	return game


# The same four with The Bro-Fu on. P1 and P3 have P2 between them, and said gets everything that comes of it.
func _bros(said: Array[String], rival := 690.0, world := Arena.Rules.World.NORMAL, count := 4, mode := Series.Mode.LAST) -> Series:
	var heads: Array[String] = []
	var game := _quartet(heads, 760, rival, world, count, mode)
	game.rules.bro_fu = true
	game._pair_up()
	game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind in [&"offer", &"answer", &"waver", &"snub", &"beam", &"cast", &"hit", &"ko", &"absorb", &"result"]:
			said.append("%s %d" % [kind, actor])
	)
	return game


# Knocked out on a night map, P1 comes back up as a zombie. P1 aims at the spot where P2 stands.
func _zombies() -> void:
	# What else happens, and everything that should come of it.
	var stories := {
		&"nothing": ["ko 1>0 by shot", "hand 0", "rise 0"],
		&"P1 can't wait": ["ko 1>0 by shot", "hand 0", "rise 0"],
		&"P2 stands there": ["ko 1>0 by shot", "hand 0", "rise 0", "ko 0>1 by bite", "bite 0>1", "hand 1", "rise 1", "ko 1>0 by bite", "pop 0", "bite 1>0"],
		&"P2 dashes": ["ko 1>0 by shot", "hand 0", "rise 0", "absorb 1"],
		&"P2 has a shield": ["ko 1>0 by shot", "hand 0", "rise 0", "hit 0>1 by bite"],
		&"P2 shoots it": ["ko 1>0 by shot", "hand 0", "rise 0", "ko 1>0 by shot", "pop 0"],
		&"P3 is out as well": ["ko 1>0 by shot", "hand 0", "rise 0", "ko 3>2 by shot", "hand 2", "rise 2"],
		&"P3 is out before it": ["ko 1>0 by shot", "hand 0", "rise 0", "ko 3>2 by shot", "ko 1>0 by shot", "result 1"],
		&"only the zombie is left": ["ko 1>0 by shot", "hand 0", "rise 0", "ko 3>2 by shot", "ko 2>1 by shot", "ko 0>3 by shot", "result 0"],
		&"only zombies are left": ["ko 1>0 by shot", "hand 0", "rise 0", "ko 2>1 by shot", "hand 1", "rise 1", "ko 3>2 by shot", "ko 0>3 by shot", "result -1"],
		&"P3 is out first": ["ko 1>0 by shot", "result 1"],
		&"it pounces": ["ko 1>0 by shot", "hand 0", "rise 0", "rear 0", "pounce 0"],
		&"it's too late": ["ko 1>0 by shot", "ko -1>2 by walls", "ko -1>3 by walls", "result 1"],
		&"it's day": ["ko 1>0 by shot", "pop 0", "fizzle 0"],
		&"the rule is off": ["ko 1>0 by shot", "pop 0", "fizzle 0"],
	}
	# Who gets shot two thirds of a second after a zombie has come up, one after the other.
	var shot := {
		&"P2 shoots it": {"rise 0": [0]},
		&"P3 is out as well": {"rise 0": [2]},
		&"P3 is out before it": {"rise 0": [2, 0]},
		&"only the zombie is left": {"rise 0": [2, 1, 3]},
		&"only zombies are left": {"rise 0": [1], "rise 1": [2, 3]},
	}
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP, Arena.Rules.World.FLOAT]:
		for story: StringName in stories:
			var said: Array[String] = []
			var game := _haunted(said, 780 if story in [&"P2 stands there", &"P2 dashes", &"P2 has a shield"] else 1100, world)
			var seats := game.controls.seats
			var rival := game.fighters[1]
			game.arena.night = story != &"it's day"
			game.rules.zombies = story != &"the rule is off"
			game.fighters[2].hp = 0 if story == &"P3 is out first" else 1
			rival.shielded = story == &"P2 has a shield"
			if story == &"it's too late":
				game.elapsed = Series.SHRINK
			seats[0].aim = Vector2(0.96, -0.28 * game.arena.down).normalized()
			_knock_out(game, 0)
			var seen := {}
			for tick: int in range(1, 400):
				seats[0].button(Controls.JUMP, story == &"P1 can't wait" and tick % 6 < 3)
				seats[0].button(Controls.ATTACK, story == &"it pounces" and tick == 180)
				seats[1].button(Controls.DODGE, story == &"P2 dashes" and seen.has("rise 0") and tick == seen["rise 0"] + 11)
				for rise: String in shot.get(story, {}):
					if seen.has(rise) and tick == seen[rise] + 40:
						for id: int in shot[story][rise]:
							_knock_out(game, id)
				var heard := said.size()
				_ticks(game, 1)
				for line: String in said.slice(heard):
					seen[line] = tick
				if seen.get("bite 0>1") == tick:
					var biter := game.fighters[0]
					if biter.undead or biter.ammo != 2 or rival.hp or not rival.grave:
						_fail("A bite must swap the two of them")
			if said != stories[story]:
				_fail("The dead went %s in world %d when %s" % [said, world, story])
				continue
			var ghoul := game.fighters[0]
			match story:
				&"nothing", &"P1 can't wait":
					# Presses don't count until the ground has bulged for a moment.
					var comes := 60 if story == &"nothing" else 31
					var leaps := 120 if story == &"nothing" else 51
					if absi(seen["hand 0"] - comes) > 1 or absi(seen["rise 0"] - leaps) > 1:
						_fail("The hand came up after %d ticks and they leapt after %d when %s" % [seen["hand 0"], seen["rise 0"], story])
					if not ghoul.undead or ghoul.ammo or game._claimant(ghoul.pos):
						_fail("A zombie has no gun and can't pick anything up")
				&"P2 stands there":
					if ghoul.hp or ghoul.grave or game.fighters[1].undead:
						_fail("Nobody comes back up twice in a round")


# Put down as a zombie, all P1 has left is their head. P3 can't bring it home, but it gets in P2's way for as long as the
# round lasts.
func _lost_head() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		var said: Array[String] = []
		var game := _haunted(said, 1100, world)
		game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind in [&"rescue", &"punt", &"leap", &"butt"]:
				said.append("%s %d" % [kind, actor])
		)
		var stage := game.arena
		# Upside down until the end.
		stage.world_left *= 3.0
		Stage.rock(stage, Vector2(0, Stage.FLOOR), Vector2(1280, Stage.FLOOR + 24))
		var seat := game.controls.seats[0]
		var rival := game.fighters[1]
		var mate := game.fighters[2]
		var aside := stage.entry(Vector2(1100, Stage.FLOOR))
		game.fighters[3].hp = 0
		_knock_out(game, 0)
		_ticks(game, 165)
		_knock_out(game, 0)
		var head := game.fighters[0].head
		if not head:
			_fail("A zombie that's put down must leave its head, not %s" % [said])
			continue
		_ticks(game, 90)
		mate.center_on(head.pos)
		_ticks(game, 5)
		mate.pos = stage.entry(Vector2(60, Stage.FLOOR))
		# P2 boots it, but can't again before it has come to rest.
		for i: int in 2:
			rival.center_on(head.pos)
			_ticks(game, 3)
			rival.pos = aside
			_ticks(game, 120)
		seat.button(Controls.JUMP, true)
		_ticks(game, 30)
		seat.button(Controls.JUMP, false)
		_ticks(game, 1)
		rival.ground = null
		rival.center_on(head.pos)
		_ticks(game, 1)
		if rival.reel <= 0 or not rival.hp:
			_fail("A lost head must bowl P2 over in world %d, not knock them out" % world)
		rival.pos = aside
		_ticks(game, 360)
		if game.fighters[0].head != head:
			_fail("A lost head must last as long as the round")
		_knock_out(game, 2)
		if said != ["ko 1>0 by shot", "hand 0", "rise 0", "ko 1>0 by shot", "pop 0", "punt 1", "punt 1", "leap 0", "butt 0", "ko 3>2 by shot", "result 1"]:
			_fail("A lost head went %s in world %d" % [said, world])


# Over an open shaft or in rock that has filled up, the hand comes out of the nearest floor instead.
func _shallow_graves() -> void:
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for spot: Vector2 in [Vector2(365, 400), Vector2(640, 300), Vector2(120, 500)]:
			var said: Array[String] = []
			var game := _haunted(said, 1100, world)
			var stage := game.arena
			var out := game.fighters[0]
			out.ground = null
			out.center_on(spot)
			_knock_out(game, 0)
			_ticks(game, 70)
			var foot := out.grave.pos + Vector2(0, Fighter.HALF_HEIGHT * stage.down)
			var under := Rect2(foot + Vector2(-4, 0 if stage.down > 0 else -4), Vector2(8, 4))
			var roof := stage.platforms[0]
			var on_roof := absf(foot.x - roof.pos.x) < roof.width * 0.5 and absf(foot.y - roof.surface(stage.down)) < 2
			if said != ["ko 1>0 by shot", "hand 0"] or not (on_roof or stage.ground.hits(under)):
				_fail("Knocked out at %s in world %d, the hand came up at %s: %s" % [spot, world, foot, said])


# Until the hand comes up, P1 crawls along under the ground: along a floor, over a step, with a lift and round the map,
# but not over a ledge or through a wall. The leap points the same way. The hand always comes up with floor around it.
func _burrows() -> void:
	# Which way P1 steers, and how far along the hand comes up.
	var stories := {
		&"nobody steers": [0, 540],
		&"nothing is in the way": [1, 722],
		&"there's a ledge": [-1, 506],
		&"they lie at a ledge": [0, 506],
		&"there's a wall": [1, 634],
		&"there's a step": [1, 722],
		&"the floor moves": [1, 722],
		&"the map ends": [-1, 1268],
	}
	for world: Arena.Rules.World in [Arena.Rules.World.NORMAL, Arena.Rules.World.FLIP]:
		for story: StringName in stories:
			if world and story in [&"there's a wall", &"there's a step"]:
				continue
			var said: Array[String] = []
			var game := _haunted(said, 1100, world)
			game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
				if kind == &"burrow":
					said.append("burrow %d" % actor)
			)
			var stage := game.arena
			var roof := stage.platforms[0]
			var out := game.fighters[0]
			match story:
				&"there's a wall": _wall(stage, Stage.MIDDLE)
				&"there's a step": Stage.rock(stage, Stage.MIDDLE - Vector2(40, 8), Stage.MIDDLE + Vector2(64, 0))
				&"the map ends":
					out.ground = null
					out.center_on(Vector2(170, Stage.FLOOR + (-16 if stage.down > 0 else 40)))
				&"they lie at a ledge":
					out.ground = null
					out.center_on(Vector2(490, roof.surface(stage.down) - Fighter.HALF_HEIGHT * stage.down))
			_knock_out(game, 0)
			var way: int = stories[story][0]
			for tick: int in 63:
				game.controls.seats[0].button(Controls.LEFT if way < 0 else Controls.RIGHT, way != 0)
				if story == &"the floor moves":
					roof.ride(roof.pos - Vector2(0, 2))
				_ticks(game, 1)
			var hand := out.grave.pos
			var goal: float = stories[story][1]
			if said != ["ko 1>0 by shot", "burrow 0", "hand 0"] or absf(stage.delta(hand, Vector2(goal, hand.y)).x) > 6:
				_fail("In world %d, the hand came up at %s when %s: %s" % [world, hand, story, said])
			if way and signf(out.grave.aim.x) != way:
				_fail("In world %d, the hand pointed to %s when %s" % [world, out.grave.aim, story])
			if story != &"the map ends" and absf(hand.y + Fighter.HALF_HEIGHT * stage.down - roof.surface(stage.down)) > 1:
				_fail("In world %d, the hand wasn't on the roof when %s" % [world, story])


# Once the ground has bulged for a moment, a press brings P1's hand up right away, and they leap as soon as it's been up for
# long enough. Without a press both come by themselves.
func _early_hand() -> void:
	# When P1 presses, when their hand comes up and when they leap, in ticks after the knockout.
	for times: Array in [[0, 61, 120], [25, 61, 120], [31, 32, 52], [45, 46, 66], [70, 61, 81], [90, 61, 90]]:
		var said: Array[String] = []
		var game := _haunted(said, 1100, Arena.Rules.World.NORMAL)
		_knock_out(game, 0)
		var hand := 0
		var rise := 0
		for tick: int in range(1, 130):
			game.controls.seats[0].button(Controls.JUMP, tick == times[0])
			_ticks(game, 1)
			if not hand and said.back() == "hand 0":
				hand = tick
			if not rise and said.back() == "rise 0":
				rise = tick
		if [hand, rise] != times.slice(1):
			_fail("With a press at %d the hand must come up at %d and the leap at %d, not %d and %d" % (times + [hand, rise]))


# The same four on a night map with zombies on, and everything that happens to the dead in said.
func _haunted(said: Array[String], rival: float, world: Arena.Rules.World) -> Series:
	var heads: Array[String] = []
	var game := _quartet(heads, 60, rival, world)
	game.arena.night = true
	game.rules.zombies = true
	var bout: WeakRef = weakref(game)
	game.event.connect(func(kind: StringName, actor: int, target: int, _p: Vector2, _v: int) -> void:
		match kind:
			&"ko", &"hit": said.append("%s %d>%d by %s" % [kind, actor, target, (bout.get_ref() as Series).how])
			&"bite": said.append("bite %d>%d" % [actor, target])
			&"hand", &"rise", &"rear", &"pounce", &"absorb", &"pop", &"fizzle", &"result": said.append("%s %d" % [kind, actor])
	)
	return game


# Whoever is out first chooses the next map's gun, and everybody gets it.
func _poison() -> void:
	# What P1 and the others do, and everything that should come of it.
	var stories := {
		&"nothing": ["ko 0", "remote 0 0", "ko 2", "result 1"],
		&"P1 presses": ["ko 0", "remote 0 0", "pick 0 1", "ko 2", "result 1"],
		&"P1 presses twice": ["ko 0", "remote 0 0", "pick 0 1", "pick 0 0", "ko 2", "result 1"],
		&"P1 presses at once": ["ko 0", "remote 0 0", "ko 2", "result 1"],
		&"P1 presses during the break": ["ko 0", "remote 0 0", "ko 2", "result 1", "pick 0 1"],
		&"P2 presses": ["ko 0", "remote 0 0", "ko 2", "result 1"],
		&"P1 is brought back": ["ko 0", "remote 0 0", "pick 0 1", "ko 1", "rescue 2", "remote 1 1", "ko 3", "result 0"],
		&"P1 is a computer": ["ko 0", "remote 0 0", "ko 1", "remote 1 0", "ko 2", "result 1"],
		&"P1 and P2 go together": ["ko 1", "ko 0", "remote 0 0", "ko 2", "result 1"],
		&"P1 and P2 go together and P2 is behind": ["ko 1", "ko 0", "remote 1 0", "ko 2", "result 1"],
	}
	for story: StringName in stories:
		var said: Array[String] = []
		var game := _picking(said, Series.Mode.LAST, func(rules: Arena.Rules) -> void:
			rules.hop_home = story == &"P1 is brought back")
		var seats := game.controls.seats
		var remote := game.remote
		var together := String(story).begins_with("P1 and P2")
		if story == &"P1 is a computer":
			seats[0].source = Controls.CPU
		if story == &"P1 and P2 go together and P2 is behind":
			game.scores[0] = 1
		if together:
			game.pulses.append(Cast.Pulse.new(game.fighters[2], game.fighters[1].center(), Vector2.RIGHT))
		_knock_out(game, 0)
		var pressed: Array = {
			&"P1 presses": [30], &"P1 presses twice": [30, 40], &"P1 presses at once": [10], &"P1 presses during the break": [80],
			&"P2 presses": [30], &"P1 is brought back": [30],
		}.get(story, [])
		var last := 3 if story == &"P1 is brought back" else 2
		for tick: int in range(1, 60):
			seats[1 if story == &"P2 presses" else 0].button(Controls.DODGE, tick in pressed)
			if story == &"P1 is brought back":
				if tick == 32:
					var head := game.fighters[0].head
					game.fighters[2].center_on(head.pos)
				if tick == 40:
					_knock_out(game, 1)
					continue
			if story == &"P1 is a computer" and tick == 30:
				_knock_out(game, 1)
				continue
			_ticks(game, 1)
		_knock_out(game, last)
		for tick: int in range(61, 200):
			if game.phase == Series.Phase.READY:
				break
			seats[0].button(Controls.DODGE, tick in pressed)
			_ticks(game, 1)
		if said != stories[story]:
			_fail("Choosing the next gun went %s when %s" % [said, story])
		elif game.map != 2 or game.gun != remote.guns[remote.pick] or game.fighters.any(func(body: Fighter) -> bool: return body.power != game.gun):
			_fail("Everyone must start map 2 with gun %s, not %d when %s" % [remote.guns, game.gun, story])
		elif remote.guns[0] != game.rules.starting_power(game.arena.map_seed, game.early()) or remote.guns[0] == remote.guns[1]:
			_fail("It must be the gun the map would have had or another one, not %s" % [remote.guns])
		elif game.remote == remote or game.remote.holder >= 0:
			_fail("Every map needs a choice of its own")


# When there's nothing to choose, and how long there is for it otherwise.
func _no_poison() -> void:
	for story: StringName in [&"the rule is off", &"KOs are timed", &"everyone has the plain gun", &"it's the last map", &"it decides the match"]:
		var said: Array[String] = []
		var last_map := story == &"it's the last map"
		var timed := story == &"KOs are timed"
		var game := _picking(said, Series.Mode.SLAYER if last_map or timed else Series.Mode.LAST, func(rules: Arena.Rules) -> void:
			rules.poison = story != &"the rule is off"
			rules.respawn = 2 if timed else 0
			if story == &"everyone has the plain gun":
				rules.start_form = 0)
		if last_map:
			while game.map < game.map_limit:
				game.phase = Series.Phase.RESULT
				game.clock = 1
				game.advance_result()
			_room(game)
			_ticks(game, 80)
		if story == &"it decides the match":
			game.scores[1] = Series.TO_WIN - 1
		_knock_out(game, 0)
		_ticks(game, 5)
		if story != &"it decides the match" and game.remote:
			_fail("There's nothing to choose when %s" % story)
		_knock_out(game, 2)
		if game.remote:
			_fail("There's no next gun to choose when %s" % story)

	# Someone who's knocked out last thing gets a little longer, but nobody waits for a computer.
	for source: int in [0, Controls.CPU]:
		for early: bool in [false, true]:
			var said: Array[String] = []
			var game := _picking(said)
			game.controls.seats[0].source = source
			game.controls.seats[2].source = Controls.CPU
			if not early:
				game.fighters[2].hp = 0
				game.remote.out = [2]
			_knock_out(game, 0)
			if early:
				_ticks(game, 90)
				_knock_out(game, 2)
			var wait := game.intermission
			var right := Series.Remote.LEAST if source == 0 and not early else Series.INTERMISSION
			if game.phase != Series.Phase.RESULT or absf(wait - right) > 0.02:
				_fail("The break after a KO %s must last %.2f s, not %.2f" % ["early on" if early else "last thing", right, wait])


# Four people in the plain room with plain guns, two shots each, and the next gun up for choice. Said gets everything
# that happens to it.
func _picking(said: Array[String], mode := Series.Mode.LAST, change := Callable()) -> Series:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.worlds = 0
	rules.poison = true
	rules.hop_home = false
	rules.zombies = false
	if change:
		change.call(rules)
	var game := Series.new(inputs, 57, mode, rules)
	var stage := _room(game)
	_ticks(game, 68)
	var stands: Array[float] = [540, 1100, 60, 1220]
	for id: int in 4:
		var body := Fighter.new(id, game.side_of(id), stage.entry(Vector2(stands[id], Stage.FLOOR)), stage)
		body.ammo = 2
		game.fighters[id] = body
	game.event.connect(func(kind: StringName, actor: int, target: int, _p: Vector2, value: int) -> void:
		match kind:
			&"remote", &"pick": said.append("%s %d %d" % [kind, actor, value])
			&"ko": said.append("ko %d" % target)
			&"rescue", &"result": said.append("%s %d" % [kind, actor])
	)
	return game


# One clean shot from the next seat along, going right.
func _knock_out(game: Series, id: int) -> void:
	var shooter := game.fighters[(id + 1) % game.fighters.size()]
	game.pulses.append(Cast.Pulse.new(shooter, game.fighters[id].center(), Vector2.RIGHT))
	_ticks(game, 1)


func _play_map(game: Series, attacking: int) -> void:
	# Keep the scoring duel on one plain roof.
	_room(game)
	for id: int in 2:
		var start := Stage.MIDDLE + Vector2(-90 if id == 0 else 90, 0)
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


# Puts a running match in the shared room, with everyone at its starts.
func _room(game: Series) -> Arena:
	var stage := Stage.room(game.arena)
	for i: int in game.fighters.size():
		var body := game.fighters[i]
		game.fighters[i] = Fighter.new(body.id, body.side, stage.spawns[i], stage)
	return stage


# A prize in the middle of the roof that always comes back there.
func _prize(stage: Arena) -> Arena.Pickup:
	var pad := Arena.Pickup.new([Stage.MIDDLE], [Stage.MIDDLE], stage.map_seed, stage.rules)
	stage.pickups.append(pad)
	return pad


# P1 and P2 at their starts in the plain room, as the piñata over the middle of its roof fills up. Said gets
# everything that happens to it, who did it and the number that goes with it.
func _party(said: Array[String], key := 57, world := Arena.Rules.World.NORMAL) -> Series:
	var rules := _compact()
	rules.pinata = true
	if world:
		rules.first = Arena.Rules.First.WORLD
		rules.worlds = 1 << (world - 1)
		rules.duration = 4
		rules.heads_up = true
	var game := _duel(Series.Mode.SLAYER, key, rules)
	_prize(_room(game))
	game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, data: int) -> void:
		if kind in [&"gong", &"whack", &"miss", &"pickup", &"omen", &"world"]:
			said.append("%s %d %d" % [kind, actor, data])
	)
	_ticks(game, 68 + 81)
	return game


# P1 shoots the last band off the piñata from its left.
func _burst(game: Series) -> void:
	var body := Fighter.new(0, 0, Stage.MIDDLE - Vector2(70, 0), game.arena)
	game.fighters[0] = body
	game.pinata.bands = 1
	game.controls.seats[0].aim = body.center().direction_to(game.pinata.pos)
	for tick: int in 30:
		game.controls.seats[0].button(Controls.ATTACK, tick == 0)
		_ticks(game, 1)
		if game.pinata.loose:
			return


func _wrapping(pinata: Series.Pinata) -> Rect2:
	const HALF := Vector2.ONE * Series.Pinata.RADIUS
	return Rect2(pinata.pos - HALF, HALF * 2)


# The room with three job stops: the roof, then the walkway on either side of the edge.
func _job_room(game: Series) -> Arena:
	var stage := _room(game)
	stage.circuit.assign([
		stage.platforms[0],
		Arena.Platform.new(1140, Stage.FLOOR, 160, Arena.Kind.ROCK),
		Arena.Platform.new(140, Stage.FLOOR, 160, Arena.Kind.ROCK),
	])
	game.job = Series.Objective.new(stage, game.mode)
	return stage


# The room with the gold hanging over P1's head and a long floor on both sides. P2 is on the right, P3 and P4 are out
# of the way. Said gets everything that happens to the gold, to P1's empty gun and to anyone it hits.
func _gilded(said: Array[String]) -> Series:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.start_form = 0
	rules.worlds = 0
	rules.throw_gold = true
	var game := Series.new(inputs, 24, Series.Mode.PAY, rules)
	var stage := _job_room(game)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	_ticks(game, 68)
	var stands: Array[float] = [640, 900, 1200, 100]
	for id: int in 4:
		game.fighters[id] = Fighter.new(id, game.side_of(id), Vector2(stands[id], Stage.FLOOR), stage)
	var bout: WeakRef = weakref(game)
	game.event.connect(func(kind: StringName, actor: int, target: int, _p: Vector2, value: int) -> void:
		match kind:
			&"carry": said.append("carry %d x%d" % [actor, value])
			&"ko": said.append("ko %d>%d by %s" % [actor, target, (bout.get_ref() as Series).how])
			&"heave", &"hurl", &"drop", &"absorb", &"cast", &"empty", &"throw", &"windup": said.append("%s %d" % [kind, actor])
	)
	return game


# A wall one cell thick and 64 px tall, standing on this point.
func _wall(stage: Arena, foot: Vector2) -> Arena:
	Stage.rock(stage, foot - Vector2(0, 64), foot + Vector2(8, 0))
	return stage
