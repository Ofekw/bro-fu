extends SceneTree

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")

const STEP := 1.0 / 60


func _initialize() -> void:
	if not _pursue_below_door():
		push_error("An armed CPU should step off a door to pursue a rival below, not wait or warp")
		quit(1)
		return
	if not _hold_fire():
		push_error("The CPU should wait for a clear lane without treating glass as cover")
		quit(1)
		return
	if not _refill_below_cache(Series.Mode.LAST) or not _refill_below_cache(Series.Mode.PAY):
		push_error("A dry CPU below a high cache must climb to it and resume firing")
		quit(1)
		return
	if not _close_reply(90, 14, true) or not _close_reply(90, 14, false) or not _close_reply(165, 10, false):
		push_error("The close reply must hold its aim, fire on time and hit unless the target jumps")
		quit(1)
		return
	if not _close_reply(100, 14, false, 45) or not _close_reply(100, 14, true, 45):
		push_error("A falling CPU must commit from its landing roof and still be baitable")
		quit(1)
		return
	if not _wrapped_reply(false) or not _wrapped_reply(true):
		push_error("A committed shot must account for landing across the Flip seam without tracking a jump")
		quit(1)
		return
	if not _close_reply(76, 14, false, 0, true):
		push_error("A backstep from a launch pad must not send the CPU off its firing line")
		quit(1)
		return
	if not _close_reply(76, 14, false, 8, true) or not _close_reply(76, 14, true, 8, true):
		push_error("A dash ending on a pad must not launch the committed reply")
		quit(1)
		return
	var punches := _bare_kos(&"punch", Vector2(-120, 0))
	var stomps := _bare_kos(&"stomp", Vector2(0, -150))
	var hunts := _bare_kos(&"stomp", Vector2(70, -190))
	if punches < 15 or stomps < 15 or hunts < 8:
		push_error("CPUs with empty guns should fight on: %d/20 punched an idle rival, and %d/20 and %d/20 stomped one from right above and from the side" % [punches, stomps, hunts])
		quit(1)
		return
	var hopped := _heads_home(0)
	var fetched := _heads_home(2)
	var bowled := _heads_home(0, true)
	if hopped < 9 or fetched < 9 or bowled < 9:
		push_error("A CPU's head should hop home, a CPU should fetch a teammate's, and a lost one should bowl a rival over: %d/10, %d/10 and %d/10" % [hopped, fetched, bowled])
		quit(1)
		return
	var answered := _bro_fus(true, 1100)
	var aimed := _bro_fus(false, 640)
	if answered < 9 or aimed < 8:
		push_error("A CPU should put its arm up for a person, and two CPUs should get whoever's between them: %d/10 and %d/10" % [answered, aimed])
		quit(1)
		return
	var caught := _catches(false)
	var raised := _catches(false, Vector2.UP)
	var returned := _catches(true)
	if caught < 4 or raised < 4 or returned < 10:
		push_error("A CPU should dare to catch a shot now and then, also from above, and send one back that was sent back to it: %d/20, %d/20 and %d/20" % [caught, raised, returned])
		quit(1)
		return
	var snatched := _snatches()
	if snatched < 12:
		push_error("A CPU without a shot that falls past a crate should dash down at it: %d/20" % snatched)
		quit(1)
		return
	var smashed := _smashes()
	if smashed < 8:
		push_error("A CPU left alone with a piñata should bring it down and catch the prize: %d/10" % smashed)
		quit(1)
		return
	# The caster falls through the shaft before the orb leaves its circle.
	if _duel(7, 310).x != 1:
		push_error("An orbital release followed the old floor line instead of the falling caster")
		quit(1)
		return
	var blink_hits := 0
	for gap: int in range(50, 501, 5):
		if _duel(4, gap).x < Fighter.FULL_HP:
			blink_hits += 1
	var distinct := 0
	var displacements := 0
	var remaining := 1
	for family: int in range(1, 9):
		for range_px: int in range(240, 301, 10):
			remaining = mini(remaining, _duel(32 + family, range_px).x)
		for gap: int in [90, 160, 220, 265, 310, 370, 430, 495]:
			for dodge: int in [-1, 13]:
				if _duel(8 + family, gap, dodge).x != _duel(32 + family, gap, dodge).x:
					distinct += 1
		# Use a direct hit: the second Pincer travels the other way.
		var push := _duel(family, 264)
		var pull := _duel(48 + family, 264)
		if push.y > 0 and pull.y < 0:
			displacements += 1
		else:
			push_error("Family %d push %s / pull %s" % [family, push, pull])
	var traps := 0
	for gap: int in range(10, 251, 20):
		if _duel(8, gap, -1, true).x < Fighter.FULL_HP:
			traps += 1
	print("Skip contacts %d/91; FAN vs STACK different coverage %d/128; push/pull %d/8; retreat zones %d/13; punches %d/20, stomps %d/20; heads home %d/10, fetched %d/10; Bro-Fu answered %d/10, aimed %d/10; caught %d/20, from above %d/20, sent back %d/20; crates %d/20; piñatas %d/10" %
		[blink_hits, distinct, displacements, traps, punches, stomps, hopped, fetched, answered, aimed, caught, raised, returned, snatched, smashed])
	if remaining < 0:
		push_error("One stacked volley killed a shielded player")
		quit(1)
	elif blink_hits < 35 or blink_hits > 76 or distinct < 18 or displacements < 8 or traps < 3:
		push_error("No safe blink gaps, redundant patterns, inverted displacement or ineffective lead")
		quit(1)
	else:
		quit()


func _hold_fire() -> bool:
	var controls := Controls.new()
	controls.seats[0].assign(Controls.CPU)
	controls.seats[1].assign(1)
	var game := Series.new(controls, 91, Series.Mode.LAST)
	Stage.room(game.arena)
	var lane := Stage.MIDDLE
	var pilot := Fighter.new(0, 0, lane - Vector2(125, 0), game.arena)
	game.fighters = [pilot, Fighter.new(1, 1, lane + Vector2(125, 0), game.arena)]
	var obstacle := Arena.Platform.new(lane.x, lane.y - 26, 32, Arena.Kind.ROOF)
	game.arena.platforms.append(obstacle)
	var cpu := Cpu.new(91, 0)
	var seat := controls.seats[0]
	cpu.drive(4.0, game, pilot, seat)
	if seat.pressed & Controls.ATTACK:
		return false
	obstacle.kind = Arena.Kind.GLASS
	cpu.drive(0.25, game, pilot, seat)
	return bool(seat.pressed & Controls.ATTACK)


func _pursue_below_door() -> bool:
	var controls := Controls.new()
	controls.seats[0].assign(0)
	controls.seats[1].assign(Controls.CPU)
	var game := Series.new(controls, 91, Series.Mode.LAST)
	game.phase = Series.Phase.PLAY
	Stage.room(game.arena)
	var door := Vector2(640, 408)
	game.arena.platforms.append(Arena.Platform.new(door.x, door.y, 240, Arena.Kind.ROOF))
	game.arena.doors.assign([Vector2(100, Stage.FLOOR), door])
	game.arena.set_world(Arena.Rules.World.HEAVY)
	var cpu := Cpu.new(game.initial_seed, 1)
	var runner := Fighter.new(1, 1, door - Vector2(24, 0), game.arena)
	game.fighters = [Fighter.new(0, 0, Stage.MIDDLE + Vector2(40, 0), game.arena), runner]
	for tick: int in 300:
		cpu.drive(STEP, game, runner, controls.seats[1])
		game.step(STEP)
		controls.end_tick()
		if runner.transfers:
			return false
		if runner.volley or not game.fighters[0].hp:
			return runner.pos.y > door.y
	return false


func _refill_below_cache(mode: Series.Mode) -> bool:
	var controls := Controls.new()
	controls.seats[0].assign(0)
	controls.seats[1].assign(Controls.CPU)
	var game := Series.new(controls, 91, mode)
	game.phase = Series.Phase.PLAY
	Stage.room(game.arena)
	# Directly under the cache, but farther down than a double jump can reach.
	var high := Vector2(640, 248)
	game.arena.platforms.append(Arena.Platform.new(high.x, high.y, 160, Arena.Kind.ROOF))
	game.arena.platforms.append(Arena.Platform.new(420, 448, 160, Arena.Kind.ROOF))
	game.arena.caches.assign([Arena.Cache.new(high), Arena.Cache.new(Vector2(1160, Stage.FLOOR))])
	game.arena.circuit.assign(game.arena.platforms)
	game.fighters[0] = Fighter.new(0, 0, Vector2(100, Stage.FLOOR), game.arena)
	if mode == Series.Mode.PAY:
		game.job.carrier = game.fighters[0]
		game.job.cash = game.job.carrier.center()
	var cpu := Cpu.new(game.initial_seed, 1)
	var runner := Fighter.new(1, 1, Stage.MIDDLE, game.arena)
	game.fighters[1] = runner
	runner.ammo = 0
	var refilled := false
	for tick: int in 300:
		cpu.drive(STEP, game, runner, controls.seats[1])
		game.step(STEP)
		controls.end_tick()
		if runner.id in game.arena.caches[0].visitors:
			refilled = true
		if runner.volley:
			return refilled
	return false


func _close_reply(gap: int, windup: int, jump: bool, setup_ticks := 0, pad := false) -> bool:
	var controls := Controls.new()
	controls.seats[0].assign(Controls.CPU)
	controls.seats[1].assign(1)
	var game := Series.new(controls, 91, Series.Mode.LAST)
	Stage.room(game.arena)
	var cpu := Cpu.new(91, 0)
	var start := Vector2(690 if pad else 630, Stage.FLOOR)
	if pad:
		game.arena.pods.append(start)
		game.arena.throws.append(Vector2(200, 1100))
	if pad and setup_ticks:
		start.x -= 45
	var approach := Fighter.DASH_SPEED * STEP * setup_ticks if pad else 0.0
	var source := Fighter.new(0, 0, start - Vector2(approach, 0), game.arena)
	var target := Fighter.new(1, 1, start + Vector2(gap, 0), game.arena)
	game.fighters = [source, target]
	game.phase = Series.Phase.PLAY
	for tick: int in setup_ticks:
		controls.seats[0].button(Controls.DODGE if pad else Controls.JUMP, true)
		game.step(STEP)
		controls.end_tick()
	if pad and setup_ticks and (source.dash <= 0 or game.arena.station_at(source.pos, game.arena.pods) >= 0):
		return false
	if not pad and setup_ticks and (source.ground or source.velocity.y <= 0):
		return false
	# Let the opening grace expire before a close follow-up becomes ready.
	source.begin_cast()
	source.cooldown = 0.0
	return _commit_reply(game, cpu, windup, jump)


func _wrapped_reply(jump: bool) -> bool:
	var controls := Controls.new()
	controls.seats[0].assign(Controls.CPU)
	controls.seats[1].assign(1)
	var game := Series.new(controls, 91, Series.Mode.LAST)
	game.phase = Series.Phase.PLAY
	Stage.room(game.arena)
	var high := Vector2(600, 288)
	game.arena.platforms.append(Arena.Platform.new(high.x, high.y, 160, Arena.Kind.ROOF))
	game.arena.set_world(Arena.Rules.World.FLIP)
	var source := Fighter.new(0, 0, game.arena.face(high), game.arena)
	game.fighters = [source, Fighter.new(1, 1, game.arena.face(Vector2(high.x + 85, Stage.FLOOR)), game.arena)]
	for tick: int in 20:
		controls.seats[0].button(Controls.DROP, tick == 0)
		game.step(STEP)
		controls.end_tick()
	if source.ground or source.velocity.y >= 0 or source.pos.y >= high.y:
		return false
	return _commit_reply(game, Cpu.new(91, 0), 14, jump)


func _commit_reply(game: Series, cpu: Cpu, windup: int, jump: bool) -> bool:
	var controls := game.controls
	var source := game.fighters[0]
	var target := game.fighters[1]
	var start := source.pos
	cpu.drive(4.0, game, source, controls.seats[0])
	var shown := Vector2.ZERO
	for tick: int in windup + 1:
		controls.seats[1].button(Controls.JUMP, jump and tick >= 10)
		game.step(STEP)
		controls.end_tick()
		if tick == 0:
			shown = source.aim
		if source.aim != shown:
			return false
		if source.cooldown > 0:
			for frame: int in 20:
				game.step(STEP)
				controls.end_tick()
			return tick == windup and shown.x > 0.9 and source.pos.x < start.x and (target.hp > 0) == jump
		cpu.drive(STEP, game, source, controls.seats[0])
	return false


# How many of 20 CPUs with empty guns knock out an idle rival this way within three seconds. Gap is
# from the rival's feet to the CPU's.
func _bare_kos(how: StringName, gap: Vector2) -> int:
	var kos := 0
	for key: int in range(1, 21):
		var controls := Controls.new()
		controls.seats[0].assign(Controls.CPU)
		controls.seats[1].assign(1)
		var rules := Arena.Rules.new()
		rules.fists = how == &"punch"
		rules.boots = how == &"stomp"
		var game := Series.new(controls, key, Series.Mode.LAST, rules)
		game.phase = Series.Phase.PLAY
		Stage.room(game.arena)
		var pilot := Fighter.new(0, 0, Stage.MIDDLE + gap, game.arena)
		var rival := Fighter.new(1, 1, Stage.MIDDLE, game.arena)
		game.fighters = [pilot, rival]
		pilot.ammo = 0
		rival.ammo = 0
		var cpu := Cpu.new(key, 0)
		for tick: int in 180:
			cpu.drive(STEP, game, pilot, controls.seats[0])
			game.step(STEP)
			controls.end_tick()
			if not rival.hp:
				break
		kos += int(rival.ko_how == how)
	return kos


# How many of 10 heads get back to a teammate across the shaft in time when only this seat has a CPU
# and nobody else moves. P1 has lost theirs, and P3 is the teammate. If it's lost for good, it's after the rivals
# across the other shaft instead.
func _heads_home(mover: int, lost := false) -> int:
	var home := 0
	for key: int in range(1, 11):
		var controls := Controls.new()
		for id: int in 4:
			controls.seats[id].assign(Controls.CPU if id == mover else id)
		var rules := Arena.Rules.new()
		rules.hop_home = true
		rules.zombies = lost
		var game := Series.new(controls, key, Series.Mode.LAST, rules)
		game.phase = Series.Phase.PLAY
		Stage.room(game.arena)
		game.arena.night = lost
		var stands: Array[float] = [540, 1100, 200, 1220]
		for id: int in 4:
			game.fighters[id] = Fighter.new(id, game.side_of(id), Vector2(stands[id], Stage.FLOOR), game.arena)
		# Nothing to shoot with, so they can't win the round first.
		game.fighters[2].ammo = 0
		game.fighters[0].rescued = lost
		game.pulses.append(Series.Cast.Pulse.new(game.fighters[1], game.fighters[0].center(), Vector2.RIGHT))
		game.step(STEP)
		var cpu := Cpu.new(key, mover)
		for tick: int in 360:
			cpu.drive(STEP, game, game.fighters[mover], controls.seats[mover])
			game.step(STEP)
			controls.end_tick()
			if game.fighters.any(func(body: Fighter) -> bool: return body.reel > 0) if lost else game.fighters[0].rescued:
				home += 1
				break
	return home


# How often in 10 tries P1 and P3 fire a Bro-Fu within five seconds. P3 is a CPU. P1 is a person who holds the button down
# with nobody between them, or another CPU that's keen to get P2, who just stands there. Nobody has a shot.
func _bro_fus(person: bool, rival: float) -> int:
	var fired := 0
	for key: int in range(1, 11):
		var controls := Controls.new()
		for id: int in 4:
			controls.seats[id].assign(Controls.CPU if id == 2 or (id == 0 and not person) else id)
		var rules := Arena.Rules.new()
		rules.bro_fu = true
		rules.fists = false
		rules.boots = false
		var game := Series.new(controls, key, Series.Mode.LAST, rules)
		game.phase = Series.Phase.PLAY
		Stage.room(game.arena)
		var stands: Array[float] = [540, rival, 740, 1220]
		var brains: Array[Cpu] = []
		for id: int in 4:
			game.fighters[id] = Fighter.new(id, game.side_of(id), Vector2(stands[id], Stage.FLOOR), game.arena)
			game.fighters[id].ammo = 0
			brains.append(Cpu.new(key, id))
			brains[id].reset_intent(game.map)
		brains[0]._ask_in = 0.0
		controls.seats[0].button(Controls.BRO, person)
		for tick: int in 300:
			for id: int in [2] if person else [0, 2]:
				brains[id].drive(STEP, game, game.fighters[id], controls.seats[id])
			game.step(STEP)
			controls.end_tick()
			if game.bros[0].beam > 0 and (person or not game.fighters[1].hp):
				fired += 1
				break
	return fired


# How many of 20 CPUs dash straight at a shot and send it back: one from a person, or one that person has sent back.
func _catches(sent_back: bool, from := Vector2.LEFT) -> int:
	var caught := 0
	for key: int in range(1, 21):
		var controls := Controls.new()
		controls.seats[0].assign(0)
		controls.seats[1].assign(Controls.CPU)
		var rules := Arena.Rules.new()
		rules.rally = true
		var game := Series.new(controls, key, Series.Mode.LAST, rules)
		game.phase = Series.Phase.PLAY
		Stage.room(game.arena)
		for id: int in 2:
			game.fighters[id] = Fighter.new(id, id, Vector2(500 if id == 0 else 780, Stage.FLOOR), game.arena)
		var body := game.fighters[1]
		var brain := Cpu.new(key, 1)
		brain.reset_intent(game.map)
		var shooter := game.fighters[0]
		shooter.protection = 9.0
		if sent_back:
			game.pulses.append(Series.Rally.new(shooter, body, 1))
		else:
			game.pulses.append(Cast.Pulse.new(shooter, body.center() + from * 256, -from))
		for tick: int in 60:
			brain.drive(STEP, game, body, controls.seats[1])
			game.step(STEP)
			controls.end_tick()
			if body.catching > 0:
				caught += 1
				break
	return caught


# How many of 20 CPUs dash down at a crate that they'd otherwise fall past.
func _snatches() -> int:
	var dashed := 0
	for key: int in range(1, 21):
		var controls := Controls.new()
		controls.seats[0].assign(Controls.CPU)
		controls.seats[1].assign(1)
		var game := Series.new(controls, key, Series.Mode.LAST)
		game.phase = Series.Phase.PLAY
		Stage.room(game.arena).caches.append(Arena.Cache.new(Stage.MIDDLE))
		var body := Fighter.new(0, 0, Stage.MIDDLE + Vector2(60, -170), game.arena)
		game.fighters = [body, Fighter.new(1, 1, Vector2(1220, Stage.FLOOR), game.arena)]
		body.ammo = 0
		var brain := Cpu.new(key, 0)
		brain.reset_intent(game.map)
		for tick: int in 60:
			brain.drive(STEP, game, body, controls.seats[0])
			game.step(STEP)
			controls.end_tick()
			if body.dash > 0:
				dashed += int(body.dash_way.y > 0.5)
				break
	return dashed


# How many of 10 CPUs bring the piñata down and catch what's inside within 15 seconds, with their rival
# walled in where nobody can get at them.
func _smashes() -> int:
	var caught: Array[int] = []
	for key: int in range(1, 11):
		var controls := Controls.new()
		controls.seats[0].assign(Controls.CPU)
		controls.seats[1].assign(1)
		var rules := Arena.Rules.new()
		rules.pinata = true
		rules.worlds = 0
		var game := Series.new(controls, key, Series.Mode.LAST, rules)
		game.phase = Series.Phase.PLAY
		var stage := Stage.room(game.arena)
		stage.pickups.append(Arena.Pickup.new([Stage.MIDDLE], [Stage.MIDDLE], key, rules))
		Stage.rock(stage, Vector2(1192, 584), Vector2(1248, 592))
		Stage.rock(stage, Vector2(1192, 592), Vector2(1200, 648))
		Stage.rock(stage, Vector2(1240, 592), Vector2(1248, 648))
		game.fighters = [Fighter.new(0, 0, Vector2(540, Stage.FLOOR), stage), Fighter.new(1, 1, Vector2(1220, Stage.FLOOR), stage)]
		game.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"pickup":
				caught.append(actor)
		)
		var cpu := Cpu.new(key, 0)
		var before := caught.size()
		for tick: int in 900:
			cpu.drive(STEP, game, game.fighters[0], controls.seats[0])
			game.step(STEP)
			controls.end_tick()
			if caught.size() > before:
				break
	return caught.count(0)


func _duel(power: int, gap: int, dodge := -1, retreat := false) -> Vector2i:
	var controls := Controls.new()
	for id: int in 2:
		controls.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.wide = false
	var game := Series.new(controls, 91, Series.Mode.SLAYER, rules)
	Stage.room(game.arena)
	var lane := 1180 if retreat else 768
	# Let Buzz weave below the firing line over an open shaft.
	if power in [5, 53]:
		lane = 485
	var source := Fighter.new(0, 0, Vector2(lane - gap, Stage.FLOOR), game.arena)
	var target := Fighter.new(1, 1, Vector2(lane, Stage.FLOOR), game.arena)
	game.fighters = [source, target]
	target.shielded = true
	source.power = power
	controls.seats[0].aim = Vector2.RIGHT
	for tick: int in 68:
		game.step(STEP)
		controls.end_tick()
	controls.seats[1].button(Controls.RIGHT, retreat)
	var first_push := 0
	for tick: int in range(-6 if retreat else 0, 120):
		controls.seats[0].button(Controls.ATTACK, tick == 0)
		controls.seats[1].button(Controls.DODGE, tick >= 0 and tick == dodge)
		var before := target.pos.x
		var exposed := not target.shielded
		game.step(STEP)
		controls.end_tick()
		if exposed and first_push == 0:
			first_push = roundi(target.pos.x - before)
	return Vector2i(int(target.shielded) if target.hp else -1, first_push)
