extends "res://lab/stems.gd"
# Walks through the menus at the pace of a person, with everything the page moves printed as it's heard, and then
# plays the match like stems.gd. It takes the same flags.


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		flags[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	root.unfocusable = true
	print(JSON.stringify({"kind":"open", "frame":Engine.get_process_frames()}))
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.rules = Main.Rules.new()
	for entry: String in flags.rules.split(",", false):
		var value := entry.get_slice(":", 1)
		game.rules.set(StringName(entry.get_slice(":", 0)), value.to_int() if value.is_valid_int() else value == "true")
	root.add_child(game)
	root.add_child(Gate.new())
	game.next_seed = flags.seed.to_int()
	_deal_alike(game.get(&"_sound"))
	var hud: Object = game.get(&"hud")
	if hud.has_signal(&"crumbled"):
		hud.connect(&"crumbled", _crumbled)
	if flags.draw == "no":
		_freeze()
	await create_timer(2.0).timeout
	await _page(KEY_ENTER, "modes")
	for i: int in MODES.find(flags.mode):
		_tap(KEY_TAB)
	await _page(KEY_ENTER, "fighters")
	for i: int in flags.seats.to_int():
		_tap(KEY_C)
		await create_timer(0.45).timeout
	await create_timer(1.0).timeout
	await _page(KEY_ENTER, "worlds")
	await _page(KEY_ENTER, "match")
	game.series.event.connect(_event)
	print(JSON.stringify({"kind":"start", "frame":Engine.get_process_frames()}))
	await create_timer(flags.seconds.to_float()).timeout
	print(JSON.stringify({"kind":"close", "frame":Engine.get_process_frames()}))
	game.queue_free()
	await process_frame
	quit()


func _page(code: Key, name: String) -> void:
	print(JSON.stringify({"kind":"page", "frame":Engine.get_process_frames(), "name":name}))
	_tap(code)
	if name != "match":
		await create_timer(2.0).timeout


func _crumbled(at: Vector2, wide: float) -> void:
	print(JSON.stringify({"kind":"crumbled", "frame":Engine.get_process_frames(), "at":[roundi(at.x), roundi(at.y)], "wide":snappedf(wide, 0.01)}))
