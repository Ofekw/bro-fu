extends SceneTree

# Stills and a motion sheet of the live title.
# --out=<dir> --times=1.0,2.5 (seconds) --name=title --sheet=<columns>x<rows>@<from>+<step> --view=3d
# --rules=bro_fu:false sets house rules. --after=SECONDS lets the title run before the keys. --pointer=x,y --still --seat --notice=TEXT --pad
# --keys=KEY,KEY where P1:A is button A on gamepad 1, WAIT:0.5 lets half a second pass, SHOT:NAME saves a still
# and CLICK:x:y clicks. STRIP:NAME:x:y:w:h:across:count:step saves the same part of the screen again and again. HOLD:P1:B presses without letting go, and FREE:P1:B lets go. AXIS:P1:0:1.0 pushes a stick.
const STEP := 1.0 / 60.0
const PAD := {"A": 0, "B": 1, "X": 2, "Y": 3, "BACK": 4, "START": 6, "L3": 7, "R3": 8, "LB": 9, "RB": 10, "UP": 11, "DOWN": 12, "LEFT": 13, "RIGHT": 14}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(240.0).timeout.connect(quit.bind(1))
	var out := ""
	var times: PackedStringArray = ["2.5"]
	var title := "title"
	var sheet := ""
	var keys: PackedStringArray = []
	var flags := {}
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--out": out = arg.trim_prefix("--out=")
			"--times": times = value.split(",")
			"--name": title = value
			"--sheet": sheet = value
			"--keys": keys = value.split(",")
			_: flags[arg.get_slice("=", 0)] = value
	root.unfocusable = true
	await process_frame
	# So many gamepads (21, 22 and on) count as plugged in.
	var game: Node = load("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	root.add_child(game)
	for i: int in flags.get("--pads", "0").to_int():
		game._pad_changed(21 + i, true)
	game.set_physics_process(false)
	if flags.has("--seed"):
		game.next_seed = flags["--seed"].to_int()
	if flags.has("--still"):
		game.rules.still = true
	for rule: String in flags.get("--rules", "").split(",", false):
		game.rules.set(rule.get_slice(":", 0), str_to_var(rule.get_slice(":", 1)))
	if flags.has("--seat"):
		game.controls._cpu(true)
	var began := Time.get_ticks_usec()
	game.tick(STEP)
	print("first tick %.0f ms" % [(Time.get_ticks_usec() - began) / 1000.0])
	if flags.has("--pointer"):
		var at := Vector2(flags["--pointer"].get_slice(",", 0).to_float(), flags["--pointer"].get_slice(",", 1).to_float())
		var move := InputEventMouseMotion.new()
		move.position = at * Vector2(root.size) / Vector2(1280, 720)
		move.global_position = move.position
		root.push_input(move)
	var slowest := []
	for i: int in roundi(flags.get("--after", "0").to_float() * 60):
		began = Time.get_ticks_usec()
		game.tick(STEP)
		slowest.append(Time.get_ticks_usec() - began)
	if slowest:
		print("ticks so far, in ms: ", slowest.slice(0, 20).map(func(us: int) -> float: return snappedf(us / 1000.0, 0.1)))
	for key: String in keys:
		if key.begins_with("WAIT:"):
			for i: int in roundi(key.trim_prefix("WAIT:").to_float() * 60):
				game.tick(STEP)
			continue
		if key.begins_with("WIN:"):
			# The match is over, and this side has won it.
			var best := key.trim_prefix("WIN:").to_int()
			for side: int in game.series.scores.size():
				game.series.scores[side] = 4 if side == best else (side + 1) % 4
			game.series.map = maxi(game.series.map, game.series.map_limit)
			game.series.phase = game.series.Phase.RESULT
			game.series.clock = game.series.INTERMISSION
			game.tick(STEP)
			continue
		if key.begins_with("SHOT:"):
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var path := out.path_join(key.trim_prefix("SHOT:") + ".jpg")
			print("%s %s" % [path, error_string(root.get_texture().get_image().save_jpg(path, 0.88))])
			continue
		if key.begins_with("STRIP:"):
			var part := key.split(":")
			var box := Rect2i(part[2].to_int(), part[3].to_int(), part[4].to_int(), part[5].to_int())
			var across := part[6].to_int()
			var count := part[7].to_int()
			var page := Image.create(box.size.x * across, box.size.y * ceili(float(count) / across), false, Image.FORMAT_RGB8)
			for i: int in count:
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				frame.convert(Image.FORMAT_RGB8)
				page.blit_rect(frame, box, Vector2i(i % across, i / across) * box.size)
				for t: int in roundi(part[8].to_float() * 60):
					game.tick(STEP)
			var path := out.path_join(part[1] + ".jpg")
			print("%s %s" % [path, error_string(page.save_jpg(path, 0.85))])
			continue
		if key.begins_with("POINT:") or key.begins_with("CLICK:"):
			var spot := Vector2(key.get_slice(":", 1).to_float(), key.get_slice(":", 2).to_float())
			var motion := InputEventMouseMotion.new()
			motion.position = spot
			motion.global_position = spot
			root.push_input(motion, true)
			for down: bool in [true, false]:
				if key.begins_with("CLICK:"):
					var click := InputEventMouseButton.new()
					click.button_index = MOUSE_BUTTON_LEFT
					click.position = spot
					click.pressed = down
					root.push_input(click, true)
			game.tick(STEP)
			continue
		if key.begins_with("AXIS:"):
			var lean := InputEventJoypadMotion.new()
			lean.device = 20 + key.get_slice(":", 1).substr(1).to_int()
			lean.axis = key.get_slice(":", 2).to_int()
			lean.axis_value = key.get_slice(":", 3).to_float()
			root.push_input(lean)
			game.tick(STEP)
			continue
		var held := key.begins_with("HOLD:")
		var freed := key.begins_with("FREE:")
		if held or freed:
			key = key.substr(5)
		for down: bool in ([true] if held else [false] if freed else [true, false]):
			if key.begins_with("P"):
				if key.contains(":"):
					var press := InputEventJoypadButton.new()
					press.device = 20 + key.substr(1).to_int()
					press.button_index = PAD[key.get_slice(":", 1)]
					press.pressed = down
					root.push_input(press)
					continue
			var event := InputEventKey.new()
			event.physical_keycode = OS.find_keycode_from_string(key)
			event.keycode = event.physical_keycode
			event.pressed = down
			root.push_input(event)
		began = Time.get_ticks_usec()
		game.tick(STEP)
		print("%s took %.1f ms" % [key, (Time.get_ticks_usec() - began) / 1000.0])
	if flags.has("--pad"):
		var press := InputEventJoypadButton.new()
		press.button_index = JOY_BUTTON_RIGHT_STICK
		press.pressed = true
		press.device = 9
		root.push_input(press)
	if flags.has("--notice"):
		game._note(flags["--notice"].replace("_", " "))
	if flags.has("--pad") or flags.has("--notice"):
		game.tick(STEP)
	var clock := 1
	for time: String in times:
		while clock < roundi(time.to_float() * 60):
			game.tick(STEP)
			clock += 1
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path := out.path_join("%s%s.png" % [title, "" if times.size() == 1 else "-" + time.replace(".", "_")])
		print("%s %s" % [path, error_string(root.get_texture().get_image().save_png(path))])
	if sheet:
		var columns := sheet.get_slice("x", 0).to_int()
		var rows := sheet.get_slice("x", 1).get_slice("@", 0).to_int()
		var from := sheet.get_slice("@", 1).to_float()
		var step := sheet.get_slice("+", 1).to_float()
		var cell := Vector2i(640, 360) if columns <= 3 else Vector2i(480, 270)
		var page := Image.create(cell.x * columns, cell.y * rows, false, Image.FORMAT_RGB8)
		for i: int in columns * rows:
			while clock < roundi((from + step * i) * 60):
				game.tick(STEP)
				clock += 1
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var small := root.get_texture().get_image()
			small.convert(Image.FORMAT_RGB8)
			small.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			page.blit_rect(small, Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * cell)
		var path := out.path_join(title + "-motion." + ("png" if flags.has("--png") else "jpg"))
		print("%s %s" % [path, error_string(page.save_png(path) if flags.has("--png") else page.save_jpg(path, 0.88))])
	if flags.has("--time"):
		# How long the script side of a tick takes.
		began = Time.get_ticks_usec()
		for i: int in 300:
			game.tick(STEP)
		print("tick %.2f ms" % [(Time.get_ticks_usec() - began) / 300000.0])
	quit()
