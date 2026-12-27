extends "res://tests/record.gd"
# A sword match with its sound. First everyone's sword on its own while the match waits, then the match, with a caption the
# first few times a sound comes by. It takes record.gd's flags.

const Type = preload("res://game/ui/type.gd")
const Ink = preload("res://game/ink.gd")
const Fighter = preload("res://game/fighter.gd")
const DARK := Color("241433")


class Intro extends Node2D:
	const WAIT := 24 # Ticks until the picture has settled.
	const NAMES := ["P1'S SWORD GROWLS", "P2'S SINGS LIKE A WET GLASS", "P3'S RINGS LIKE STEEL", "P4'S SPITS SPARKS"]
	const STEPS := [[0.1, "SLASH", "slash"], [0.6, "SLASH", "slash"], [1.15, "THROW", "fly"], [1.7, "STUCK", "stick"], [2.3, "FETCHED", "fetch"]]
	const FLIES := 0.55
	const EACH := 3.0
	const LOUDER := 7.0 # So the swords can be compared without turning it up.
	var film: SceneTree
	var clock := 0.0
	var waited := 0
	var next := 0
	var done := false

	func _physics_process(dt: float) -> void:
		var game: Variant = film.get(&"game")
		if done or not is_instance_valid(game) or not game.get(&"series"):
			return
		waited += 1
		if waited < WAIT:
			return
		game.set_physics_process(false)
		clock += dt
		var sound: Node = game.get(&"_sound")
		var id := next / STEPS.size()
		if id < 4 and clock >= id * EACH + float(STEPS[next % STEPS.size()][0]):
			_sound_out(sound, game.series, id, STEPS[next % STEPS.size()][2])
			next += 1
		sound.call(&"tick", dt, game.series)
		if clock >= EACH * 4 + 0.3:
			done = true
			game.set_physics_process(true)
		queue_redraw()

	func _sound_out(sound: Node, series: Object, id: int, kind: String) -> void:
		var at: Vector2 = series.get(&"fighters")[id].center()
		var blade := StringName("%s_%s" % [kind, sound.get_script().get_script_constant_map().BLADES[id]])
		if kind != "fly":
			sound.call(&"_soon", blade, at, LOUDER)
			return
		sound.call(&"_soon", &"sling", at, LOUDER)
		var began := clock
		var way := signf(640 - at.x) * 520.0
		sound.call(&"_hold", blade, at, func() -> bool: return clock < began + FLIES, LOUDER, 1.0,
			func() -> Vector2: return at + Vector2(way * (clock - began), 0))

	func _draw() -> void:
		var game: Variant = film.get(&"game")
		if done or waited < WAIT or not is_instance_valid(game) or not game.get(&"series"):
			return
		var id := mini(int(clock / EACH), 3)
		var body: Fighter = game.series.fighters[id]
		var spot: Vector2 = game.series.arena.on_screen(body.center())
		var tint: Color = Ink.PAINT[id]
		draw_arc(spot, 52, 0, TAU, 48, DARK, 9, true)
		draw_arc(spot, 52, 0, TAU, 48, tint, 5, true)
		draw_rect(Rect2(0, 612, 1280, 108), Color(DARK, 0.86))
		Type.draw(self, NAMES[id], Vector2(640, 626), 30, tint, HORIZONTAL_ALIGNMENT_CENTER)
		for i: int in STEPS.size():
			var on := next > id * STEPS.size() + i
			var now := next == id * STEPS.size() + i + 1
			Type.draw(self, STEPS[i][1], Vector2(340 + i * 150, 680), 18, Color.WHITE if now else Color(tint, 0.9 if on else 0.3), HORIZONTAL_ALIGNMENT_CENTER)


class Captions extends Node2D:
	const STAY := 2.2
	const MOST := 3
	const AGAIN := 8.0
	const TIMES := 2
	var film: SceneTree
	var lines: Array[Array] = []
	var said: Dictionary[String, float] = {}
	var told: Dictionary[String, int] = {}
	var clock := 0.0
	var _series: Object

	func _process(dt: float) -> void:
		clock += dt
		var game: Variant = film.get(&"game")
		if is_instance_valid(game) and game.get(&"series") != _series:
			_series = game.get(&"series")
			if _series:
				_series.connect(&"event", _heard)
		for line: Array in lines:
			line[2] += dt
		lines = lines.filter(func(line: Array) -> bool: return line[2] < STAY)
		queue_redraw()

	func _heard(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
		match kind:
			&"clash" when value == 1: _say("CLASH: ONE BREATH OF SILENCE, THEN THE BANG", Color.WHITE)
			&"clash" when value == 2: _say("TWO SWORDS MEET IN THE AIR", Color.WHITE)
			&"parry": _say("A THROWN SWORD, SENT BACK", Ink.PAINT[actor])
			&"ko": _say("A KILL: A CLEAN CUT, THEN THE SPLATTER", Color("ff6f91"))
			&"knock": _say("PUNCHED: RUBBER, SO THEY GET UP AGAIN", Ink.PAINT[target])
			&"boop": _say("BOOPED ON THE HEAD, AND UP AGAIN", Ink.PAINT[target])
			&"whistle": _say("THROW WHILE IT'S AWAY: P%d'S SWORD ANSWERS" % (actor + 1), Ink.PAINT[actor])
			&"fetch": _say("P%d HAS THE SWORD BACK" % (actor + 1), Ink.PAINT[actor])

	func _say(words: String, tint: Color) -> void:
		if clock - said.get(words, -AGAIN) < AGAIN or told.get(words, 0) >= TIMES:
			return
		said[words] = clock
		told[words] = told.get(words, 0) + 1
		lines.append([words, tint, 0.0])
		if lines.size() > MOST:
			lines.pop_front()

	func _draw() -> void:
		for i: int in lines.size():
			var line: Array = lines[i]
			var seen := clampf(line[2] / 0.08, 0, 1) * clampf((STAY - line[2]) / 0.4, 0, 1)
			var y := 682.0 - (lines.size() - 1 - i) * 27
			Type.draw(self, line[0], Vector2(34, y), 17, Color(line[1], seen), HORIZONTAL_ALIGNMENT_LEFT, 5.0, Color(DARK, seen))
			draw_rect(Rect2(26, y - 3, 3, 21), Color(line[1], seen))


func _initialize() -> void:
	super()
	var layer := CanvasLayer.new()
	layer.layer = 61
	for extra: Node2D in [Intro.new(), Captions.new()]:
		extra.set(&"film", self)
		layer.add_child(extra)
	root.add_child.call_deferred(layer)
	# The film keeps every other picture, so only those get drawn.
	process_frame.connect(func() -> void: RenderingServer.render_loop_enabled = Engine.get_process_frames() % 2 == 0)
