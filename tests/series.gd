extends SceneTree
# What holds a match together: who fights whom and from where, what the camera shows, who comes back when, and how it's scored.
# What people do to each other with their swords is in swords.gd.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")
const World = Arena.Rules.World

var failures := 0


func _initialize() -> void:
	Arena.Rules.upends = false # Here a flip makes everybody fall up.
	_check_sides()
	_check_starts()
	_solo_match()
	_whole_matches()
	_trades()
	_last_moves()
	_head_start()
	_shared_frame()
	_follow_camera()
	_stay_with_you()
	_timed_return()
	_crowded_return()
	_out_for()
	_doors()
	_spikes()
	_cracking_glass()
	_gravity()
	quit(failures)


# Three are each on their own. Four are two pairs, the first and the third against the others, unless they play solo.
func _check_sides() -> void:
	for solo: bool in [false, true]:
		for people: int in [2, 3, 4]:
			var pairs := people == 4 and not solo
			var game := _start(Series.Mode.LAST, people, {&"solo": solo})
			for one: int in people:
				for other: int in range(one + 1, people):
					if (game.fighters[one].side == game.fighters[other].side) != (pairs and other - one == 2):
						_fail("Of %d players with solo=%s, P%d and P%d are on the wrong sides" % [people, solo, one + 1, other + 1])
			if game.sides.size() != (2 if pairs else people):
				_fail("%d players with solo=%s make sides %s" % [people, solo, game.sides])


# On their own, four people each start beside everybody else twice in six maps, and three at every start once in three.
func _check_starts() -> void:
	var game := _start(Series.Mode.LAST, 4, {&"solo": true})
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

	# Seats stay whose they are meanwhile, also when one in the middle is empty.
	var openings := {}
	for key: int in range(108, 111):
		var inputs := Controls.new()
		for id: int in [0, 2, 3]:
			inputs.seats[id].assign(id)
		var trio := Series.new(inputs, key, Series.Mode.LAST, _rules())
		var visited := [[], [], []]
		for round_index: int in 3:
			for i: int in 3:
				var body := trio.fighters[i]
				var start := trio.arena.spawns.find(body.pos)
				if body.id != [0, 2, 3][i] or body.side != body.id or start < 0 or start in visited[i]:
					_fail("Player %d of three starts map %d at %d, after %s" % [i + 1, round_index + 1, start, visited[i]])
					return
				visited[i].append(start)
			_ticks(trio, 68)
			_knock_out(trio, 0)
			_knock_out(trio, 1)
			_ticks(trio, 90)
			if trio.map != round_index + 2 or trio.scores != [0, 0, 0, round_index + 1]:
				_fail("The last one up of three gets the point and the next map opens, not %s on map %d" % [trio.scores, trio.map])
				return
		openings[visited[0][0]] = true
	if openings.size() != 3:
		_fail("Which of three starts where must depend on the match, too")


# The round goes on until one is left, and the point is theirs alone. Four times makes the match here.
func _solo_match() -> void:
	var game := _start(Series.Mode.LAST, 4, {&"solo": true, &"to_win": 4})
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


# Last Man Standing ends as soon as somebody has won as many rounds as the rules say, Slayer after seven maps, also if nobody ever
# gets anybody.
func _whole_matches() -> void:
	for wins: int in [4, 7, 10, 0]:
		var mode := Series.Mode.LAST if wins else Series.Mode.SLAYER
		var game := _start(mode, 2, {&"seconds": 15, &"to_win": wins if wins else 4})
		var seeds := {}
		var maps := wins if wins else 7
		# P1 is better on this many of them, and P2 on the rest.
		var led := wins if wins else 4
		for map: int in maps:
			seeds[game.arena.map_seed] = true
			_until(game, Series.Phase.PLAY)
			_knock_out(game, 1 if map < led else 0)
			if mode == Series.Mode.SLAYER:
				if game.phase != Series.Phase.PLAY:
					_fail("A knockout must not end a map of Slayer")
				_until(game, Series.Phase.RESULT)
				if game.map_kos != ([1, 0, 0, 0] if map < led else [0, 1, 0, 0]):
					_fail("Between two maps only the last one's knockouts show, not %s" % [game.map_kos])
			if game.phase != Series.Phase.RESULT or game.round_winner != (0 if map < led else 1):
				_fail("Map %d in mode %d ends in phase %d with winner %d" % [map + 1, mode, game.phase, game.round_winner])
			_until(game, Series.Phase.DONE if map == maps - 1 else Series.Phase.READY)
		if seeds.size() != maps or game.phase != Series.Phase.DONE or game.winner != 0 or game.scores != [led, maps - led, 0, 0]:
			_fail("Mode %d ends in phase %d after %d different maps, %s, winner %d" % [mode, game.phase, seeds.size(), game.scores, game.winner])
	var calm := _start(Series.Mode.SLAYER, 2, {&"seconds": 15})
	_ticks(calm, 7 * (68 + 900 + 100))
	if calm.phase != Series.Phase.DONE or calm.map != 7 or calm.winner != -1 or calm.scores.max() or calm.map_kos.max():
		_fail("Seven maps without a knockout must be a draw, not %s with winner %d after map %d" % [calm.scores, calm.winner, calm.map])


# All four in the same moment: everybody gets a point for that in Slayer, and nobody the round in Last Man Standing.
func _trades() -> void:
	for mode: Series.Mode in [Series.Mode.SLAYER, Series.Mode.LAST]:
		var slays := mode == Series.Mode.SLAYER
		var game := _start(mode, 4)
		_ticks(game, 68)
		for id: int in 4:
			_cut_down(game, id)
		_ticks(game, 1)
		var each := 2 if slays else 0
		if game.scores != [each, each, 0, 0] or game.map_kos != game.scores or (game.phase == Series.Phase.RESULT) == slays:
			_fail("Four knockouts at once in mode %d make %s and %s in phase %d" % [mode, game.scores, game.map_kos, game.phase])
		if not slays and game.round_winner != -1:
			_fail("Nobody wins a round that nobody survives, not side %d" % game.round_winner)
		for body: Fighter in game.fighters:
			if body.ko_by != ((body.id + 1) % 4 if slays else -1):
				_fail("P%d must know who scored with them in mode %d, not %d" % [body.id + 1, mode, body.ko_by])


# After the last knockout whoever is left runs on, and nobody freezes in the air when the match is over.
func _last_moves() -> void:
	for world: World in [World.NORMAL, World.FLIP]:
		var game := _start(Series.Mode.LAST, 4)
		var stage := _room(game)
		stage.set_world(world)
		for body: Fighter in game.fighters:
			body.align_gravity()
		game.scores[1] = game.to_win - 1
		var seats := game.controls.seats
		seats[3].assign(Controls.CPU)
		var runner := game.fighters[1]
		var computer := game.fighters[3]
		_ticks(game, 68)
		# Upside down they run along underneath it.
		var floor_there := Stage.FLOOR + (24.0 if world == World.FLIP else 0.0)
		_put(runner, Vector2(1060, floor_there))
		_put(computer, Vector2(200, floor_there))
		_knock_out(game, 0)
		seats[1].button(Controls.RIGHT, true)
		seats[3].button(Controls.LEFT, true)
		_ticks(game, 8)
		_knock_out(game, 2)
		_ticks(game, 12)
		if game.phase != Series.Phase.RESULT or runner.velocity.x != Fighter.SPEED:
			_fail("P2 must run on in world %d, not at %s" % [world, runner.velocity])
		if computer.velocity.x:
			_fail("Nobody steers a computer after the last knockout, so it must stop")
		seats[1].button(Controls.RIGHT, false)
		seats[1].button(Controls.JUMP, true)
		_ticks(game, 110)
		if game.phase != Series.Phase.DONE or not runner.ground or runner.velocity.x:
			_fail("P2 must land and stop once the match is over in world %d, not fly at %s" % [world, runner.velocity])


# The next map grows during the round, so it's ready before it opens. It's the one its seed gives anyway.
func _head_start() -> void:
	var game := _start(Series.Mode.LAST)
	_ticks(game, 200)
	if not game._next:
		_fail("The next map must start to grow while people still play this one")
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
	if game.arena.ground.cells != fresh.ground.cells or game.arena.spawns != fresh.spawns:
		_fail("A map that grew during a round must match one grown in one go")


# With the camera off, the whole arena shows and never moves.
func _shared_frame() -> void:
	for wide: bool in [false, true]:
		var game := _start(Series.Mode.SLAYER, 2, {&"wide": wide, &"dynamic_camera": false, &"respawn": 1}, 108)
		var stage := game.arena
		var view := stage.view
		var shown := view * Rect2(0, Arena.TOP, stage.width, stage.height)
		if not Rect2(0, 0, 1280, 720).grow(0.01).encloses(shown) or absf(shown.get_center().x - 640) > 0.01:
			_fail("The whole arena should sit centered: wide=%s, %s" % [wide, shown])
		if view.x.x != view.y.y or view.x.y or view.y.x:
			_fail("The view must not stretch or turn the arena: wide=%s, %s" % [wide, view])
		_ticks(game, 68)
		game.controls.seats[0].button(Controls.DODGE, true)
		game.controls.seats[1].button(Controls.JUMP, true)
		var dashed := false
		var fell := false
		var returned := false
		for tick: int in 130:
			if tick == 60:
				_cut_down(game, 1)
			_ticks(game, 1)
			dashed = dashed or game.fighters[0].dash > 0
			fell = fell or game.fighters[1].velocity.y > 0
			returned = returned or game.fighters[1].entry > 0
			if stage.view != view:
				_fail("The view moved on tick %d: wide=%s" % [tick, wide])
				break
		if not dashed or not fell or not returned:
			_fail("Expected a dash, a fall and a return under the still view: %s" % [[dashed, fell, returned]])


# With it on, the picture keeps its size and height and slides along with the fight. It carries on past the edges instead of
# jumping back, and a mouse aims at what it shows.
func _follow_camera() -> void:
	var game := _start(Series.Mode.LAST)
	var stage := _room(game)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	for id: int in 2:
		game.fighters[id] = Fighter.new(id, id, Vector2(100 if id else 1180, Stage.FLOOR), stage)
	var rival := game.fighters[1]
	game._framing = Series.Framing.new(stage, game.fighters)
	var opening := stage.view
	var zoom := 720 / stage.height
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
	_ticks(game, 1)
	if not game.fighters[0].aim.is_equal_approx(Vector2.RIGHT):
		_fail("Clicking a rival across the edge should aim the short way, not %s" % game.fighters[0].aim)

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
	var game := _start(Series.Mode.LAST, 4)
	for id: int in range(1, 4):
		game.controls.seats[id].assign(Controls.CPU)
	var stage := _room(game)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	for id: int in 4:
		game.fighters[id] = Fighter.new(id, id % 2, Vector2(580 + id * 40, Stage.FLOOR), stage)
	game._framing = Series.Framing.new(stage, game.fighters, game.controls)
	_ticks(game, 68)
	game.controls.seats[0].button(Controls.RIGHT, true)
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


func _timed_return() -> void:
	var game := _start(Series.Mode.SLAYER, 2, {&"respawn": 2, &"seconds": 15})
	var stage := _room(game)
	_ticks(game, 68)
	_knock_out(game, 1)
	_ticks(game, 118)
	if game.phase != Series.Phase.PLAY or game.fighters[1].hp or game.scores[0] != 1:
		_fail("A knockout scores in Slayer, but it neither ends the map nor brings anybody back early")
		return
	_ticks(game, 1)
	var back := game.fighters[1]
	# Around the edge, 600 px from the survivor. The other free starts are 200 and 480 px away.
	if not back.hp or not back.sword.in_hand() or back.pos != stage.spawns[3]:
		_fail("Come back after two seconds with a sword, at the start farthest from the survivor: %s" % back.pos)
		return
	_knock_out(game, 1)
	if not back.hp:
		_fail("Nobody can be hurt the moment they come back")
	_until(game, Series.Phase.RESULT)
	if absf(game.elapsed - 15.0) > 0.02 or game.round_winner != 0 or game.edge:
		_fail("The bell ends a timed map, whoever has more knockouts wins it, and no walls close in")
	game = _start(Series.Mode.LAST, 2, {&"respawn": 2})
	_ticks(game, 68)
	_knock_out(game, 1)
	if game.phase != Series.Phase.RESULT or game.scores[0] != 1:
		_fail("Coming back in Slayer must never change Last Man Standing")


# With somebody at every start, whoever comes back does so on the reserve roof farthest from all of them.
func _crowded_return() -> void:
	var game := _start(Series.Mode.SLAYER, 3, {&"respawn": 1})
	var stage := _room(game)
	stage.spawns.resize(2)
	_put(game.fighters[1], stage.spawns[0])
	_put(game.fighters[2], stage.spawns[1] + Vector2(40, 0))
	_put(game.fighters[0], Stage.MIDDLE)
	_ticks(game, 68)
	_knock_out(game, 0)
	_ticks(game, 58)
	if game.fighters[0].hp:
		_fail("Whoever is out must stay out for the full second")
	_ticks(game, 1)
	var back := game.fighters[0]
	if not back.hp or not back.entry or back.pos != stage.reserve_spawns[0]:
		_fail("With both starts taken, come back on the reserve roof farthest from everybody, not at %s" % back.pos)


# How long a knockout lasts with the golden sword while Respawn Time is on automatic.
func _out_for() -> void:
	for people: int in [2, 3]:
		var game := _start(Series.Mode.PAY, people)
		_ticks(game, 68)
		_knock_out(game, 1)
		var waited := 1
		while not game.fighters[1].hp and waited < 200:
			_ticks(game, 1)
			waited += 1
		if waited != (60 if people == 2 else 120):
			_fail("With %d players you're back after %d ticks" % [people, waited])


# Down takes somebody through a door and out of the other one. Holding it or tapping again doesn't send them straight back.
func _doors() -> void:
	var game := _start(Series.Mode.SLAYER)
	var stage := _room(game)
	var here := Vector2(560, Stage.FLOOR)
	var there := Vector2(1000, 408)
	stage.platforms.append(Arena.Platform.new(there.x, there.y, 240, Arena.Kind.ROOF))
	stage.doors.assign([here, there])
	_put(game.fighters[0], here)
	_ticks(game, 68)
	var seat := game.controls.seats[0]
	seat.button(Controls.DROP, true)
	_ticks(game, 1)
	if game.fighters[0].pos.distance_to(there) > 6 or not game.fighters[0].ground:
		_fail("Down on a door must take them to the other one, not to %s" % game.fighters[0].pos)
	_ticks(game, 45)
	seat.button(Controls.DROP, false)
	seat.button(Controls.DROP, true)
	_ticks(game, 1)
	if game.fighters[0].pos.x < stage.width * 0.5:
		_fail("Holding Down or tapping it again can't bounce between doors without leaving")


# P1 stands on spikes, and P2 doesn't.
func _spikes() -> void:
	for escape: bool in [false, true]:
		var game := _start(Series.Mode.SLAYER)
		var stage := _room(game)
		stage.spikes.assign([Vector2(560, Stage.FLOOR)])
		_put(game.fighters[0], stage.spikes[0])
		_put(game.fighters[1], Vector2(1140, Stage.FLOOR))
		_ticks(game, 68)
		var heard: Array[StringName] = []
		game.event.connect(func(kind: StringName, _id: int, _other: int, _at: Vector2, _v: int) -> void:
			if kind in [&"teeth", &"spikes", &"ko"]:
				heard.append(kind)
		)
		for tick: int in 300:
			_ticks(game, 1)
			if heard:
				break
		if heard != [&"teeth"]:
			_fail("Spikes must give a warning before they hurt, not %s" % [heard])
			return
		_ticks(game, 55)
		if heard.size() != 1:
			_fail("The warning must leave nearly a second to get away, not %s" % [heard])
		game.controls.seats[0].button(Controls.DODGE, escape)
		_ticks(game, 75)
		if heard != ([&"teeth", &"spikes"] if escape else [&"teeth", &"spikes", &"ko"]) or game.scores.max():
			_fail("Only a dash clears spikes, and nobody scores for them: %s, %s, dash=%s" % [heard, game.scores, escape])


# P1 drops 40 px onto a pane.
func _cracking_glass() -> void:
	var game := _start(Series.Mode.SLAYER)
	var pane := _room(game).platforms[0]
	pane.kind = Arena.Kind.GLASS
	_put(game.fighters[1], Vector2(1140, Stage.FLOOR))
	_ticks(game, 68)
	_put(game.fighters[0], Stage.MIDDLE - Vector2(60, 40))
	var heard := []
	game.event.connect(func(kind: StringName, _a: int, _b: int, at: Vector2, width: int) -> void:
		if kind in [&"crack", &"glass"]:
			heard.append([kind, roundi(game.elapsed * 60), at, width])
	)
	_ticks(game, 100)
	if heard != [[&"crack", 12, pane.pos, 300], [&"glass", 53, pane.pos, 300]]:
		_fail("Glass must crack as someone lands and drop 41 ticks later: %s" % [heard])


# The same jump to the right with every pull there is. Whoever falls up jumps down.
func _gravity() -> void:
	var jumps := {}
	for world: World in [World.NORMAL, World.FLOAT, World.HEAVY, World.FLIP]:
		var game := _start(Series.Mode.LAST)
		_room(game)
		_put(game.fighters[1], Vector2(1140, Stage.FLOOR))
		_ticks(game, 68)
		var said: Array[int] = []
		var wanted: Array[int] = []
		game.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, data: int) -> void:
			if kind == &"world":
				said.append(data)
		)
		if world:
			wanted.append(world)
			game._change_world(world, null)
		var body := game.fighters[0]
		var start := body.center()
		game.controls.seats[0].button(Controls.JUMP | Controls.RIGHT, true)
		_ticks(game, 16)
		jumps[world] = game.arena.delta(start, body.center())
		if said != wanted or game.arena.world != world or body.down != (-1.0 if world == World.FLIP else 1.0):
			_fail("World %d must be on for everybody and said once, not %s" % [world, said])
	if jumps[World.FLOAT].y >= jumps[World.NORMAL].y or jumps[World.HEAVY].y <= jumps[World.NORMAL].y or jumps[World.FLIP].y < 70:
		_fail("A jump must go higher with less pull, lower with more and down when it's upside down: %s" % jumps)


# --- What the checks above are made of ---


# Swords, and nothing that happens by itself.
func _rules(changes := {}) -> Arena.Rules:
	var rules := Arena.Rules.new()
	rules.swords = true
	rules.perks = 0
	rules.restless = false
	rules.handicap = 0
	rules.tilt = Arena.Rules.Tilt.NEVER
	for rule: StringName in changes:
		rules.set(rule, changes[rule])
	return rules


# A match between this many people, each with a gamepad.
func _start(mode: Series.Mode, people := 2, changes := {}, key := 57) -> Series:
	var inputs := Controls.new()
	for id: int in people:
		inputs.seats[id].assign(id)
	return Series.new(inputs, key, mode, _rules(changes))


func _ticks(game: Series, count: int) -> void:
	for tick: int in count:
		game.step(1.0 / 60)
		game.controls.end_tick()


# Until it gets that far.
func _until(game: Series, phase: Series.Phase) -> void:
	for tick: int in 2000:
		if game.phase == phase:
			return
		_ticks(game, 1)
	_fail("Map %d never got to phase %d" % [game.map, phase])


# Puts a running match in the shared room, with everyone at its starts.
func _room(game: Series) -> Arena:
	var stage := Stage.room(game.arena)
	for i: int in game.fighters.size():
		_put(game.fighters[i], stage.spawns[i])
	return stage


# Stands somebody here, with their feet on whatever is there.
func _put(body: Fighter, foot: Vector2) -> void:
	body.pos = foot
	body.velocity = Vector2.ZERO
	body.find_footing()


# The next one over cuts them down, whatever is between the two.
func _cut_down(game: Series, place: int) -> void:
	var body := game.fighters[place]
	var by := game.fighters[(place + 1) % game.fighters.size()]
	game._impact(body.strike(0, Vector2.RIGHT), body, by, 0, &"slash")


func _knock_out(game: Series, place: int) -> void:
	_cut_down(game, place)
	_ticks(game, 1)


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
