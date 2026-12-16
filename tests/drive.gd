extends SceneTree

const Main = preload("res://game/main.gd")
const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Cast = preload("res://game/cast.gd")
const Series = preload("res://game/series.gd")
const Powers = preload("res://game/powers.gd")
const STEP := 1.0 / 60.0
const SCHEMES := ["cpu", "rush", "guard", "kite", "wall", "sample", "idle", "surge", "tape"]
const MODES := ["last", "slayer", "desk", "run", "pay"]
const BUTTONS := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_DPAD_DOWN]
const KEYS := [KEY_A, KEY_D, KEY_W, KEY_F, KEY_SPACE, KEY_S]
const CODES := "LRJFDS"

var game: Main
var styles := PackedStringArray()
var rules := "last"
var options := Main.Rules.new()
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
var headings: Dictionary[Vector2i, Vector2] = {}
var cursor := Vector2(640, 404)
var wall_dash := [-1, -1, -1, -1]
var captured := false


func _initialize() -> void:
	_run.call_deferred()


func _parse() -> bool:
	var steps := ""
	var aims := ""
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
			"--aim": aims = value
			"--rules":
				for entry: String in value.split(","):
					var setting := StringName(entry.get_slice(":", 0))
					var raw := entry.get_slice(":", 1)
					if entry.count(":") != 1 or (not raw.is_valid_int() and raw not in ["true", "false"]):
						return false
					var option: Variant = raw.to_int() if raw.is_valid_int() else raw == "true"
					if not options.accepts(setting, option):
						return false
					options.set(setting, option)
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
	if key < 0 or key > 999999 or rules not in MODES or duration < 1 or duration > 900:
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
	for change: String in aims.split(",", false):
		var parts := change.split(":")
		if parts.size() != 4 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_float() or not parts[3].is_valid_float():
			return false
		var tick := parts[0].to_int()
		var id := parts[1].to_int() - 1
		if tick < 1 or tick > duration * 60 or id < 0 or id >= styles.size() or styles[id] != "tape":
			return false
		var aim := Vector2(parts[2].to_float(), parts[3].to_float())
		if not aim.is_finite() or (not (mixed and id == 0) and maxf(absf(aim.x), absf(aim.y)) > 1):
			return false
		headings[Vector2i(tick, id)] = aim
	return true


func _run() -> void:
	if not _parse():
		push_error("Use --seed=0..999999 --mode=last|slayer|desk|run|pay --seats=2..4 styles %s --rules=ammo:1,wide:false. Tape: --moves=frame:seat:buttons --aim=frame:seat:x:y. Capture requires graphics and .png." % str(SCHEMES))
		quit(2)
		return
	if not capture.is_empty():
		AudioServer.set_bus_mute(0, true)
		root.unfocusable = true
		await process_frame
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.rules = options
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
	for i: int in MODES.find(rules):
		_tap(KEY_TAB)
	_tap(KEY_ENTER)
	if not game.series or game.series.players.size() != styles.size() or game.series.mode != MODES.find(rules):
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
				var stamp := Vector2i(frame, id)
				if headings.has(stamp):
					_aim(id, headings[stamp])
				next = tape.get(stamp, held[id])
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
	if not detail and kind not in [&"go", &"ko", &"warning", &"point", &"move", &"carry", &"drop", &"result", &"done"]:
		return
	var report := {"event":kind, "frame":frame, "t":snappedf(frame * STEP, 0.01),
		"map":match_now.map, "in_map":frame - map_start}
	if kind in [&"go", &"map"]:
		report.seed = match_now.arena.map_seed
		var offer := match_now.arena.special()
		report.opening = _offer(offer)
	elif kind in [&"result", &"done"]:
		report.winner = _side(actor)
		report.score = _scores()
		if match_now.job:
			report.points = match_now.job.points
	else:
		if actor >= 0:
			report.player = actor + 1
			if detail and kind in [&"cast", &"perfect", &"pickup", &"ammo", &"return"]:
				var body := match_now.fighters[match_now.players.find(actor)]
				report.ammo = body.ammo
				report.shield = body.shielded
				if kind == &"cast":
					report.aim = [snappedf(body.aim.x, 0.001), snappedf(body.aim.y, 0.001)]
		if target >= 0:
			report.target = target + 1
		if kind == &"world":
			report.world = Main.Rules.WORLD_NAMES[data]
		if kind == &"point":
			report.score = _scores()
		if kind in [&"cast", &"ko", &"pickup", &"hit", &"catch", &"absorb", &"perfect"]:
			var grid := actor < 0 or (kind in [&"absorb", &"perfect"] and target < 0)
			report.form = "GRID" if grid else Powers.title(data)
		if detail:
			report.xy = [roundi(at.x), roundi(at.y)]
	if match_now.job and kind in [&"go", &"move"]:
		var stop := match_now.job.cash if match_now.mode == Series.Mode.PAY else match_now.arena.face(match_now.job.stop.pos)
		report.goal = [roundi(stop.x), roundi(stop.y)]
	print(JSON.stringify(report))


func _offer(item: Arena.Pickup) -> String:
	if not item:
		return "OFF"
	if item.world:
		return Main.Rules.WORLD_NAMES[item.world]
	if not item.power:
		return "SHIELD"
	return ("SHIELD + " if item.shield else "") + Powers.title(item.power)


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
	var left := body.pos.x < bout.arena.width * 0.5
	var outward := Controls.LEFT if left else Controls.RIGHT
	var tick := frame - map_start
	match style:
		"idle": return 0
		"surge":
			var closing := bout.elapsed + STEP - Series.SHRINK
			var beat := roundi(closing / Series.SURGE_PERIOD)
			var dodge := beat > 0 and absf(closing - beat * Series.SURGE_PERIOD) < STEP * 0.5
			return outward | (Controls.DODGE if dodge else 0)
		"wall":
			if wall_dash[body.id] == frame:
				return Controls.DODGE | Controls.ATTACK
			if body.wall != 0 and body.recharge <= 0:
				wall_dash[body.id] = frame + 3
				return Controls.JUMP | outward
			if body.ground and body.rail_normal(bout.arena, Fighter.KICK_REACH) == (1 if left else -1):
				return Controls.JUMP | Controls.DODGE | outward
			return outward
	var foe := bout.nearest_rival(body)
	if not foe:
		return 0
	var mouse := mixed and body.id == 0
	var delta := foe.pos - body.pos if mouse else bout.arena.delta(body.pos, foe.pos)
	var aim := delta + foe.velocity.limit_length(325) * minf(delta.length() / 900, 0.24)
	_aim(body.id, bout.arena.view * (body.center() + aim) if mouse else aim.normalized())
	var offer := bout.arena.special()
	var seeking := offer != null and (body.ammo == 0 or (not body.shielded and style in ["sample", "rush"]))
	var travel := offer.pos - body.pos if seeking else delta
	if not body.ammo and (not offer or not offer.power or offer.cooldown > 1.0):
		var best := INF
		for crate: Arena.Cache in bout.arena.caches:
			if crate.last_user == body.id:
				continue
			var offset := bout.arena.delta(body.pos, bout.arena.face(crate.pos))
			var cost := offset.length() + crate.cooldown * 250
			if cost < best:
				best = cost
				seeking = true
				travel = offset
	travel.y *= body.down
	var mask := 0
	if not seeking and style == "kite" and absf(delta.x) < 200 and tick % 40 < 24:
		travel.x *= -1
	if absf(travel.x) > (12 if seeking else 116):
		mask |= Controls.RIGHT if travel.x > 0 else Controls.LEFT
	if travel.y < -32 and tick % 32 < 18:
		mask |= Controls.JUMP
	if travel.y > 66 and absf(travel.x) < 152 and tick % 12 == 0:
		mask |= Controls.DROP
	if body.ammo and body.cooldown <= 0 and tick > 32 and (style != "sample" or body.power) and delta.length() < 465:
		mask |= Controls.ATTACK
	if style == "guard" and body.recharge <= 0:
		for pulse: Cast.Pulse in bout.pulses:
			if pulse.caster.side != body.side and bout.arena.delta(body.center(), pulse.pos).length() < 94:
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
	if mixed and id == 0 and bit == 3 and game.series:
		var mouse := InputEventMouseButton.new()
		mouse.position = cursor
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		root.push_input(mouse, true)
	elif mixed and id == 0:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEYS[bit]
		key_event.pressed = down
		root.push_input(key_event, true)
	elif bit == 3 and game.series:
		_axis(id, JOY_AXIS_TRIGGER_RIGHT, 1.0 if down else 0.0)
	else:
		var button := InputEventJoypadButton.new()
		button.device = id
		button.button_index = BUTTONS[bit]
		button.pressed = down
		root.push_input(button, true)


func _aim(id: int, aim: Vector2) -> void:
	if mixed and id == 0:
		cursor = aim
		var motion := InputEventMouseMotion.new()
		motion.position = cursor
		root.push_input(motion, true)
	else:
		_axis(id, JOY_AXIS_RIGHT_X, aim.x)
		_axis(id, JOY_AXIS_RIGHT_Y, aim.y)


func _axis(id: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = id
	event.axis = axis
	event.axis_value = value
	root.push_input(event, true)
