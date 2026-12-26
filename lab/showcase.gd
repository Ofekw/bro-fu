extends SceneTree
# Plays the game for a clip, with captions that name what's heard. One of three parts:
#   --part=pickups  one fighter runs from prize to prize and takes every kind there is
#   --part=guns     one fighter knocks a rival out with each suit's gun
#   --part=match    a real match between four CPUs
#   --part=scout    plays forty matches without a picture and names the one with the most to hear
# --stop=SECONDS ends it early, --seed=N picks the map, --night=1 the night look, --half=1 draws every other frame.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Main = preload("res://game/main.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Type = preload("res://game/ui/type.gd")

const SUITS := [
	["SPIN DOC", "A HUBCAP SPUN ON THE FLOOR", 1, "THE HUBCAP, FLUNG"],
	["HYPE MAN", "AN AIR HORN", 10, "THREE BLASTS IN A FAN"],
	["TAX COMET", "A FIREWORK GOES UP", 3, "A ROCKET DOWN A TUBE"],
	["SKIP AD", "A JINGLE THAT GETS STUCK", 20, "THE JINGLE, IN PIECES"],
	["BUZZ CEO", "A BEE GOES PAST YOUR EAR", 37, "CORK OUT, CROSS BEES"],
	["CASHBACK", "A TILL OPENS, A FROG CROAKS", 6, "RUNG UP, CHANGE THROWN"],
	["ORB BOSS", "A SAUCER WOBBLES DOWN", 7, "THE SAUCER GOES ROUND"],
	["LATE FEE", "A CUCKOO CLOCK", 8, "HALF A CUCKOO, FAST TICKING"],
]
const WORLDS := [
	["LOW GRAVITY", "A HARP, SLOWER AND SLOWER"],
	["HIGH GRAVITY", "THE ROPE SNAPS, THE WEIGHT LANDS"],
	["FLIP WORLD", "A TOY COW, TURNED OVER"],
	["TAILWIND", "RUNNING FEET AND A GUST"],
	["HEAT HAZE", "A RATTLESNAKE"],
	["SWING WORLD", "A GIANT BARN DOOR, NO OIL"],
	["ROLL WORLD", "A MILLSTONE GRINDS ROUND"],
]
const ZOOM := 1.75
const STEP := 80.0

var flags := {"part":"pickups", "stop":"200", "seed":"0", "night":"0", "half":"1", "seconds":"26"}
var game: Main
var caption := Caption.new()


# Only this script plays.
class Gate extends Node:
	func _input(event: InputEvent) -> void:
		if not event.has_meta(&"drive"):
			get_viewport().set_input_as_handled()


class Caption extends Node2D:
	var title := ""
	var words := ""
	var age := 0.0
	var linger := INF

	func say(a: String, b := "", stay := INF) -> void:
		title = a
		words = b
		linger = stay
		age = 0.0

	func _process(dt: float) -> void:
		age += dt
		queue_redraw()

	func _draw() -> void:
		if not title:
			return
		var seen := clampf(age / 0.12, 0, 1) * clampf((linger - age) / 0.3, 0, 1)
		var rise := (1.0 - seen) * 14.0
		Type.draw(self, title, Vector2(640, 596 + rise), 46, Color("fff6df", seen), Type.MID, 7.0, Color("241433", seen))
		if words:
			Type.draw(self, words, Vector2(640, 660 + rise), 21, Color("ffd36a", seen), Type.MID, 5.0, Color("241433", seen))


# Plays the pickups or the guns part. It acts just before the game does each tick.
class Guide extends Node:
	var game: Main
	var caption: Caption
	var part: String
	var middle: Vector2
	var turn := -1
	var clock := 0.0
	var side := 1.0
	var going := false
	var late := 0.0
	var started := false
	var over := 0.0
	var items: Array = []

	func _ready() -> void:
		process_physics_priority = -10
		if part == "guns":
			items = SUITS
			return
		for i: int in SUITS.size():
			items.append([SUITS[i][0], SUITS[i][1], {"power":i + 1}])
		items.append(["BLOCK SHIELD", "A VISOR SNAPS DOWN", {"shield":true}])
		items.append(["AMMO", "TWO SHELLS AND A PUMP", {"ammo":true}])
		for i: int in WORLDS.size():
			items.append([WORLDS[i][0], WORLDS[i][1], {"world":i + 1}])

	func _physics_process(dt: float) -> void:
		var series := game.series
		if not series:
			return
		var arena := series.arena
		if not started:
			started = true
			for i: int in 2:
				game.controls.seats[i].release()
				game.controls.seats[i].source = 90 + i
			series.event.connect(_heard)
			middle = (get_tree().get(&"spot") as Vector2)
			_put(series.fighters[0], middle + Vector2(-STEP * 0.4, 0))
			_put(series.fighters[1], middle + Vector2(arena.width * 0.5, -60))
			if part == "guns":
				_put(series.fighters[1], middle + Vector2(STEP * 1.1, 0))
				arena.pickups.clear()
			else:
				caption.say("THE PICKUPS", "THE GONG FILLS, THEN RINGS")
				_deal(series, arena)
			for crate: Arena.Cache in arena.caches:
				crate.cooldown = 900.0
		var close := Transform2D(0, Vector2.ONE * ZOOM, 0, Vector2(640, 400) - (middle - Vector2(0, 30)) * ZOOM)
		# A world that turns is worth seeing whole.
		if turn < 0 or going or not Rules.turns(items[turn][2].get("world", 0) if items[turn][2] is Dictionary else 0):
			arena.view = close if series.elapsed < 0.1 else arena.view.interpolate_with(close, 0.2)
		if series.phase >= Series.Phase.RESULT or clock > 9:
			push_error("The tour stopped at number %d" % turn)
			get_tree().quit(1)
			return
		if series.phase != Series.Phase.PLAY or arena.turn:
			return
		clock += dt
		series.elapsed = minf(series.elapsed, 40.0)
		if part == "guns":
			_guns(series, arena)
		else:
			_pickups(series, arena, dt)

	func _put(body: Fighter, at: Vector2) -> void:
		body.pos = at - Vector2(0, 2)
		body.velocity = Vector2.ZERO

	# One prize at a time, left and right of the middle in turn.
	func _pickups(series: Series, arena: Arena, dt: float) -> void:
		var star := series.fighters[0]
		var seat := game.controls.seats[0]
		var pad := arena.special()
		if arena.world and arena.world_left > 2.3 and not Rules.turns(arena.world):
			arena.world_left = 2.3
		if Rules.turns(arena.world) and arena.world_left > 2.4:
			arena.world_left = 2.4
		if not going and not arena.world and series.coming_in <= 0 and clock > 0.02:
			if turn + 1 >= items.size():
				over += dt
				if over > 1.6:
					get_tree().quit()
				return
			_deal(series, arena)
		if not going:
			seat.button(Controls.LEFT | Controls.RIGHT, false)
			return
		var item: Dictionary = items[turn][2]
		var goal := middle.x + STEP * side
		var ready := (arena.caches[0].cooldown <= 0 and clock > 1.2) if item.has("ammo") else pad.cooldown <= 0
		if ready:
			late += dt
		var way := goal - star.pos.x
		var run := late > 0.32
		seat.button(Controls.RIGHT, run and way > 5)
		seat.button(Controls.LEFT, run and way < -5)
		if late > 1.15 or star.pos.y > middle.y + 150 or absf(way) > STEP * 3:
			_put(star, Vector2(goal - side * 20, middle.y - 30))
			late = 0.33

	# Puts out the next thing to take.
	func _deal(series: Series, arena: Arena) -> void:
		turn += 1
		going = true
		clock = 0.0
		late = 0.0
		var item: Dictionary = items[turn][2]
		var at := middle + Vector2(STEP * side, -6)
		if item.has("ammo"):
			series.fighters[0].ammo = 1
			var crate := arena.caches[0]
			crate.pos = at
			crate.air = 0.0
			crate.cooldown = 0.0
			crate.visitors.clear()
			arena.special().pos = arena.wrap_point(middle + Vector2(0, arena.height * 0.5))
			arena.special().charge_time = 900.0
			arena.special().cooldown = 900.0
			return
		var pad := arena.special()
		pad.pos = at
		pad.air = 0.0
		pad.power = item.get("power", 0)
		pad.shield = item.get("shield", false)
		pad.world = item.get("world", 0) as Rules.World
		pad.charge_time = 1.7
		pad.cooldown = pad.charge_time

	# Fires each gun at a rival a few steps away.
	func _guns(series: Series, arena: Arena) -> void:
		var star := series.fighters[0]
		var seat := game.controls.seats[0]
		var rival := series.fighters[1]
		seat.button(Controls.ATTACK, false)
		seat.aim = Vector2.RIGHT
		star.facing = 1.0
		star.shielded = false
		if not rival.hp and rival.return_in < 1.0 and clock < 1.7:
			rival.return_in = 1.0
		elif not rival.hp:
			rival.return_in = minf(rival.return_in, 0.02)
		if clock < (0.6 if turn < 0 else 3.0):
			return
		turn += 1
		if turn >= items.size():
			get_tree().quit()
			return
		clock = 0.0
		star.volley += 1
		star.power = items[turn][2]
		star.ammo = 3
		star.cooldown = 0.0
		_put(star, middle + Vector2(-STEP * 0.9, 0))
		_put(rival, middle + Vector2(STEP * (0.35 if items[turn][0] == "ORB BOSS" else 1.0), 0))
		rival.entry = 0.0
		rival.protection = 0.0
		caption.say(items[turn][0], items[turn][3])
		seat.button(Controls.ATTACK, true)

	func _heard(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
		var spot := game.series.arena.on_screen(at)
		print(JSON.stringify({"kind":kind, "frame":Engine.get_process_frames(), "actor":actor, "target":target,
			"at":[roundi(spot.x), roundi(spot.y)], "value":value}))
		if part == "guns" or turn < 0:
			return
		var taken := kind == &"pickup" or kind == &"ammo" or (kind == &"world" and value and actor >= 0) or (kind == &"omen" and value)
		if taken and actor == 0 and going:
			going = false
			clock = 0.0
			side = -side
			caption.say(items[turn][0], items[turn][1])


var spot := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		flags[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	root.unfocusable = true
	var touring: bool = flags.part != "match"
	var rules := Rules.new()
	rules.light = 2 if flags.night == "1" else 1
	if flags.part == "scout":
		_scout(rules, flags.seconds.to_float())
		quit()
		return
	if touring:
		rules.respawn = 1 # Without this Slayer has one life a map, and the walls close in.
		rules.seconds = 60
		rules.spikes = false
		rules.warm_up = false
	var key: int = flags.seed.to_int()
	if touring:
		key = _find_level(rules, key)
	elif not key:
		key = 108
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.rules = rules
	root.add_child(game)
	root.add_child(Gate.new())
	game.next_seed = key
	(game.get(&"_sound").get(&"_rng") as RandomNumberGenerator).seed = 7
	var layer := CanvasLayer.new()
	layer.layer = 60
	layer.add_child(caption)
	root.add_child(layer)
	await create_timer(0.05).timeout
	_tap(KEY_ENTER)
	if touring:
		_tap(KEY_TAB)
	_tap(KEY_ENTER)
	for i: int in 2 if touring else 4:
		_tap(KEY_C)
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	if not game.series:
		push_error("The lobby didn't start a match")
		quit(1)
		return
	print("mode ", game.series.mode, " timed ", game.series.timed, " map ", game.series.arena.map_seed, " spot ", spot, " size ", root.size, " on ", RenderingServer.get_video_adapter_name())
	if touring:
		var guide := Guide.new()
		guide.game = game
		guide.caption = caption
		guide.part = flags.part
		root.add_child(guide)
	else:
		game.series.event.connect(func(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
			var here := game.series.arena.on_screen(at)
			print(JSON.stringify({"kind":kind, "frame":Engine.get_process_frames(), "actor":actor, "target":target, "at":[roundi(here.x), roundi(here.y)], "value":value}))
			if kind == &"pickup" and value:
				var suit: Array = SUITS[(value - 1) % 8]
				caption.say(suit[0], suit[1], 1.9)
			elif kind == &"world" and value and actor >= 0:
				caption.say(WORLDS[value - 1][0], WORLDS[value - 1][1], 1.9))
	if flags.half == "1":
		process_frame.connect(func() -> void: RenderingServer.render_loop_enabled = Engine.get_process_frames() % 2 == 0)
	print("began ", Time.get_ticks_msec())
	await create_timer(minf(flags.stop.to_float(), 200.0 if touring else flags.seconds.to_float())).timeout
	print("ended ", Time.get_ticks_msec(), " frame ", Engine.get_process_frames())
	quit()


# The CPUs and the match are the same as in the game, so a seed that sounds good here does so there.
func _scout(rules: Rules, seconds: float) -> void:
	Arena.strip = 0.0
	var best := -1.0
	var pick := 108
	for key: int in range(100, 140):
		var inputs := Controls.new()
		var brains: Array[Cpu] = []
		for i: int in 4:
			inputs.seats[i].assign(Controls.CPU)
			brains.append(Cpu.new(key, i))
		var series := Series.new(inputs, key, Series.Mode.LAST, rules)
		var seen := {}
		series.event.connect(func(kind: StringName, _actor: int, _target: int, _at: Vector2, value: int) -> void:
			var what := str(kind)
			if kind == &"pickup" and value:
				what += str((value - 1) % 8)
			elif kind == &"world" and value:
				what += str(value)
			seen[what] = seen.get(what, 0) + 1)
		for tick: int in int(seconds * 60):
			if series.phase == Series.Phase.PLAY:
				for body: Fighter in series.fighters:
					if body.hp > 0:
						brains[body.id].drive(1.0 / 60, series, body, inputs.seats[body.id])
			series.step(1.0 / 60)
			inputs.end_tick()
		var score := minf(seen.get("ko", 0), 8.0)
		for what: String in seen:
			if what.begins_with("pickup"):
				score += 4
			elif what.begins_with("world") and what != "world":
				score += 3
			elif what in ["perfect", "absorb", "glass", "spikes", "warp", "launch", "catch", "burst", "bounce"]:
				score += 1
		print("seed ", key, " score ", score, " ", seen.keys().filter(func(what: String) -> bool: return what.begins_with("pickup") or what.begins_with("world")), " knockouts ", seen.get("ko", 0))
		if score > best:
			best = score
			pick = key
	print("best seed ", pick)


# A map with a long level stretch near its middle, clear of anything that moves.
func _find_level(rules: Rules, only: int) -> int:
	var best := -1.0
	var pick := 1
	var controls := Controls.new()
	for i: int in 2:
		controls.seats[i].assign(Controls.CPU)
	for key: int in ([only] if only else range(1, 90)):
		var arena := Series.new(controls, key, Series.Mode.SLAYER, rules).arena
		var stops: Array = arena.special().get(&"_stops")
		for stop: Vector2 in stops:
			if absf(stop.x - 640) > 300 or stop.y < 260 or stop.y > 610:
				continue
			var ends := [_reach(arena, stop, -1.0), _reach(arena, stop, 1.0)]
			var here := Vector2(stop.x + (ends[1] - ends[0]) * 0.5, _floor(arena, stop.x + (ends[1] - ends[0]) * 0.5, stop.y))
			var room := minf(ends[0] + ends[1], 330.0) - absf(here.x - 640) * 0.1
			for thing: Vector2 in arena.doors + arena.pods:
				if arena.delta(here, thing).length() < 190:
					room -= 150
			if arena.lift and absf(arena.lift.pos.x - here.x) < 230:
				room -= 100
			if room > best and not is_nan(here.y):
				best = room
				pick = key
				spot = here
	print("level ground: ", best, " px at ", spot, " on map ", pick)
	return pick


func _reach(arena: Arena, from: Vector2, way: float) -> float:
	var y := _floor(arena, from.x, from.y)
	var far := 0.0
	while far < 190.0:
		var next := _floor(arena, from.x + way * (far + 4), y)
		if is_nan(next) or absf(next - y) > 9:
			break
		y = next
		far += 4
	return far


# The first rock at or just under a height, with room for a fighter over it.
func _floor(arena: Arena, x: float, y: float) -> float:
	for step: int in range(-14, 22, 2):
		if arena.ground.at(arena.wrap_point(Vector2(x, y + step))) > 0:
			return NAN if step == -14 or arena.ground.hits(Rect2(x - 5, y + step - 62, 10, 58)) else y + step
	return NAN


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		event.set_meta(&"drive", true)
		root.push_input(event, true)