extends "res://tests/record.gd"
# A sword match with its sound, in which everybody has power-ups from the start (--kits=â€¦). Captions say who carries what, and
# name each power-up the first few times it does something. It takes record.gd's flags, and --list=N for the round that
# opens with who carries what.

const Type = preload("res://game/ui/type.gd")
const Ink = preload("res://game/ink.gd")
const DARK := Color("241433")


class Captions extends Node2D:
	const STAY := 2.0
	const MOST := 3
	const AGAIN := 5.0
	const TIMES := 2
	const SHOWN := 3.6
	const PERK := ["DOUBLE", "TWIN", "GIANT", "SPLIT", "RETURN", "BOUNCE", "PIERCE", "BLAST"]
	var film: SceneTree
	var lines: Array[Array] = []
	var said: Dictionary[String, float] = {}
	var told: Dictionary[String, int] = {}
	var clock := 0.0
	## When the round that's shown begins, in seconds since the film's clock began. Until then nothing is said.
	var opened := -1.0
	var list := 1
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

	func _has(id: int, what: int) -> bool:
		return what in _series.get(&"perks").kits[id]

	func _heard(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
		match kind:
			&"map" when _series.get(&"map") == list:
				opened = clock
			&"perk" when _series.get(&"phase") == 1 or clock - opened > SHOWN + 1.0:
				_say("P%d TAKES %s" % [actor + 1, PERK[value]], Ink.PAINT[actor], 9)
			&"unperk":
				_say("AND LOSES " + PERK[value], Ink.PAINT[actor], 9)
			&"slash" when _has(actor, 2):
				_say("GIANT: SLOWER AND LOWER", Ink.PAINT[actor])
			&"throw" when _has(actor, 3):
				_say("SPLIT: THREE AT ONCE", Ink.PAINT[actor])
			&"throw" when _has(actor, 0):
				_say("DOUBLE: IT SPINS", Ink.PAINT[actor])
			&"recall":
				_say("RETURN: IT'S COMING BACK", Ink.PAINT[actor])
			&"ricochet" when value == 1:
				_say("BOUNCE: OFF THE ROCK", Ink.PAINT[actor])
			&"hum":
				_say("BLAST: ABOUT TO BLOW", Ink.PAINT[actor])
			&"clash" when value == 1:
				_say("CLASH", Color.WHITE)
			&"parry":
				_say("SENT BACK", Ink.PAINT[actor])
			&"disarm":
				_say("P%d LOSES THEIR SWORD" % (target + 1), Ink.PAINT[target], 3)
			&"ko":
				_say("P%d IS OUT" % (target + 1), Color("ff6f91"), 9)

	func _say(words: String, tint: Color, times := TIMES) -> void:
		if clock - said.get(words, -AGAIN) < AGAIN or told.get(words, 0) >= times:
			return
		said[words] = clock
		told[words] = told.get(words, 0) + 1
		lines.append([words, tint, 0.0])
		if lines.size() > MOST:
			lines.pop_front()

	func _draw() -> void:
		if _series and opened >= 0 and clock - opened < SHOWN:
			var seen := clampf((SHOWN - clock + opened) / 0.4, 0, 1)
			for id: int in 4:
				var names := " + ".join((_series.get(&"perks").kits[id] as Array).map(func(perk: int) -> String: return PERK[perk]))
				Type.draw(self, "P%d  %s" % [id + 1, names], Vector2(640, 560 + id * 33), 24, Color(Ink.PAINT[id], seen), Type.MID, 6.0, Color(DARK, seen))
			return
		for i: int in lines.size():
			var line: Array = lines[i]
			var seen := clampf(line[2] / 0.08, 0, 1) * clampf((STAY - line[2]) / 0.4, 0, 1)
			var y := 676.0 - (lines.size() - 1 - i) * 32
			Type.draw(self, line[0], Vector2(34, y), 21, Color(line[1], seen), HORIZONTAL_ALIGNMENT_LEFT, 6.0, Color(DARK, seen))
			draw_rect(Rect2(24, y - 3, 4, 25), Color(line[1], seen))


func _initialize() -> void:
	super()
	var layer := CanvasLayer.new()
	layer.layer = 61
	var captions := Captions.new()
	captions.film = self
	flags.list = "1"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--list="):
			captions.list = arg.get_slice("=", 1).to_int()
	layer.add_child(captions)
	root.add_child.call_deferred(layer)
	# The film keeps every other picture, so only those get drawn.
	process_frame.connect(func() -> void: RenderingServer.render_loop_enabled = Engine.get_process_frames() % 2 == 0)
