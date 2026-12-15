extends SceneTree

const Main = preload("res://game/main.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Cast = preload("res://game/cast.gd")
const Series = preload("res://game/series.gd")
const Powers = preload("res://game/powers.gd")
const STEP := 1.0 / 60.0
const SCHEMES := ["cpu", "rush", "guard", "kite", "wall", "sample", "idle", "surge", "tape"]
const BUTTONS := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_DPAD_DOWN]
const KEYS := [[KEY_A, KEY_D, KEY_W, KEY_F, KEY_G, KEY_S], [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_K, KEY_L, KEY_DOWN]]
const CODES := "LRJFDS"

var game: Main
var styles := PackedStringArray()
var rules := "last"
var key := 108
var duration := 300
var detail := false
var mixed := false
var capture := ""
var capture_frame := 0
var frame := 0
var map_start := 0
var peak := 0
var totals := {}
var held := [0, 0, 0, 0]
var tape := {}
var wall_dash := [-1, -1, -1, -1]
var captured := false


func _initialize() -> void:
	_run.call_deferred()


func _parse() -> bool:
	var steps := ""
	styles = "rush,cpu,guard,cpu".split(",")
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--seats": styles = value.split(",")
			"--mode": rules = value
			"--detail": detail = true
			"--mixed": mixed = true
			"--capture": capture = arg.trim_prefix("--capture=")
			"--moves": steps = value
			"--seed", "--seconds", "--frame":
				if not value.is_valid_int():
					return false
				if arg.begins_with("--seed"):
					key = value.to_int()
				elif arg.begins_with("--seconds"):
					duration = value.to_int()
				else:
					capture_frame = value.to_int()
			_: return false
	if key < 0 or key > 999999 or rules not in ["slayer", "last"] or duration < 1 or duration > 900:
		return false
	if styles.size() < 2 or styles.size() > 4:
		return false
	for style: String in styles:
		if style not in SCHEMES:
			return false
	if not capture.is_empty() and (DisplayServer.get_name() == "headless" or not capture.ends_with(".png")):
		return false
	if capture_frame < 0 or (capture_frame > 0 and capture.is_empty()):
		return false
	for change: String in steps.split(",", false):
		var parts := change.split(":")
		if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			return false
		var tick := parts[0].to_int()
		var id := parts[1].to_int() - 1
		if tick < 1 or tick > duration * 60 or id < 0 or id >= styles.size() or styles[id] != "tape":
			return false
		var mask := 0
		for letter: String in parts[2]:
			var bit := CODES.find(letter)
			if bit < 0:
				return false
			mask |= 1 << bit
		tape[Vector2i(tick, id)] = mask
	return true


func _run() -> void:
	if not _parse():
		push_error("Use --seed=0..999999 --mode=last|slayer --seats=2..4 comma-separated styles: %s. Capture requires a graphics driver and .png." % str(SCHEMES))
		quit(2)
		return
	if not capture.is_empty():
		AudioServer.set_bus_mute(0, true)
		root.unfocusable = true
		await process_frame
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	# Drive the production tick at exactly 60 Hz, independent of the display clock.
	game.set_physics_process(false)
	game.next_seed = key
	for id: int in styles.size():
		if styles[id] == "cpu":
			_tap(KEY_C)
		else:
			_send(id, 3, true)
			_send(id, 3, false)
	if rules == "slayer":
		_tap(KEY_TAB)
	_tap(KEY_ENTER)
	if not game.series or game.series.players.size() != styles.size():
		push_error("Viewport events did not produce the requested lobby")
		quit(1)
		return
	var match_now := game.series
	match_now.event.connect(_event)
	print(JSON.stringify({"event":"start", "seed":key, "mode":rules, "seats":styles, "mixed":mixed}))
	for i: int in duration * 60:
		frame = i + 1
		for body: Fighter in match_now.fighters:
			var id := body.id
			if styles[id] == "cpu":
				continue
			var next := 0
			if styles[id] == "tape":
				next = tape.get(Vector2i(frame, id), held[id])
			elif match_now.phase == Series.Phase.PLAY and body.hp > 0:
				next = _decide(body, styles[id], match_now)
			for bit: int in BUTTONS.size():
				if (held[id] ^ next) & (1 << bit):
					_send(id, bit, bool(next & (1 << bit)))
			held[id] = next
		game.tick(STEP)
		peak = maxi(peak, match_now.pulses.size())
		if not capture.is_empty() and not captured:
			if frame == capture_frame or (capture_frame == 0 and totals.has("ko")):
				await RenderingServer.frame_post_draw
				var error := root.get_texture().get_image().save_png(capture)
				if error != OK:
					push_error("Capture failed: " + error_string(error))
					quit(1)
					return
				captured = true
				print(JSON.stringify({"event":"capture", "frame":frame, "map":match_now.map}))
		if match_now.phase == Series.Phase.DONE:
			break
	var summary := {"event":"summary", "complete":match_now.phase == Series.Phase.DONE,
		"frame":frame, "seconds":snappedf(frame * STEP, 0.01), "maps":match_now.map,
		"score":_scores(), "winner":_side(match_now.winner), "peak_pulses":peak, "counts":totals}
	print(JSON.stringify(summary))
	game.queue_free()
	if not capture.is_empty():
		await create_timer(0.15).timeout
		if not captured:
			push_error("Capture frame or first KO not reached")
			quit(1)
			return
	quit()


func _event(kind: StringName, actor: int, target: int, at: Vector2, data: int) -> void:
	var match_now := game.series
	totals[kind] = totals.get(kind, 0) + 1
	if kind == &"go":
		map_start = frame
	if not detail and kind not in [&"go", &"ko", &"warning", &"result", &"done"]:
		return
	var report := {"event":kind, "frame":frame, "t":snappedf(frame * STEP, 0.01),
		"map":match_now.map, "in_map":frame - map_start}
	if kind in [&"go", &"map"]:
		report.seed = match_now.arena.map_seed
		var deck := []
		for power: int in Powers.for_map(report.seed):
			deck.append(Powers.title(power))
		report.deck = deck
	elif kind in [&"result", &"done"]:
		report.winner = _side(actor)
		report.score = _scores()
	else:
		if actor >= 0:
			report.player = actor + 1
		if target >= 0:
			report.target = target + 1
		if kind in [&"cast", &"ko", &"pickup", &"hit", &"catch", &"absorb", &"perfect"]:
			var grid := actor < 0 or (kind in [&"absorb", &"perfect"] and target < 0)
			report.form = "GRID" if grid else Powers.title(data)
		if detail:
			report.xy = [roundi(at.x), roundi(at.y)]
	print(JSON.stringify(report))


func _scores() -> Dictionary:
	var result := {}
	for side: int in game.series.sides:
		result[_side(side)] = game.series.scores[side]
	return result


func _side(id: int) -> String:
	if id < 0:
		return "-"
	return ("AM" if id == 0 else "PM") if styles.size() == 4 else "P%d" % (id + 1)


func _decide(body: Fighter, style: String, bout: Series) -> int:
	var left := body.pos.x < 640
	var outward := Controls.LEFT if left else Controls.RIGHT
	var tick := frame - map_start
	match style:
		"idle": return 0
		"surge":
			var closing := bout.elapsed + STEP - Series.SHRINK
			var beat := roundi(closing / Series.SURGE_PERIOD)
			var dodge := beat > 0 and absf(closing - beat * Series.SURGE_PERIOD) < STEP * 0.5
			return outward | (Controls.DODGE if dodge else 0)
		"sample":
			if not body.power:
				return Controls.RIGHT if body.facing > 0 else Controls.LEFT
			return Controls.ATTACK
		"wall":
			if wall_dash[body.id] == frame:
				return Controls.DODGE | Controls.ATTACK
			if body.wall != 0 and body.recharge <= 0:
				wall_dash[body.id] = frame + 3
				return Controls.JUMP | outward
			if body.ground and (body.pos.x < 115 or body.pos.x > 1165):
				return Controls.JUMP | outward
			return outward | Controls.ATTACK
	var foe := Cast.Pulse.nearest(body, body.center(), bout.fighters)
	if not foe:
		return 0
	var delta := foe.pos - body.pos
	var move := Controls.RIGHT if delta.x > 0 else Controls.LEFT
	var mask := Controls.ATTACK
	if style == "kite" and absf(delta.x) < 200 and tick % 40 < 24:
		move = Controls.RIGHT if delta.x < 0 else Controls.LEFT
	if style == "rush" or absf(delta.x) > 128 or body.facing * delta.x < 0:
		mask |= move
	if delta.y < -32 and tick % 32 < 18:
		mask |= Controls.JUMP
	if delta.y > 82 and tick % 18 == 0:
		mask |= Controls.DROP
	if style == "guard" and body.recharge <= 0:
		for pulse: Cast.Pulse in bout.pulses:
			if pulse.caster.side != body.side and body.center().distance_to(pulse.pos) < 94:
				mask |= Controls.DODGE
				break
	return mask


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)


func _send(id: int, bit: int, down: bool) -> void:
	if mixed and id < 2:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEYS[id][bit]
		key_event.pressed = down
		root.push_input(key_event, true)
	else:
		var button := InputEventJoypadButton.new()
		button.device = id
		button.button_index = BUTTONS[bit]
		button.pressed = down
		root.push_input(button, true)
