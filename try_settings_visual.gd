extends "res://tests/hud.gd"

var _out := "."


func _run() -> void:
	var before := false
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--out="):
			_out = word.trim_prefix("--out=")
		elif word == "--before":
			before = true
	DirAccess.make_dir_recursive_absolute(_out)
	root.unfocusable = true
	await process_frame
	_fresh_3d()
	_key(KEY_O)
	_ticks(30)
	await _snap("untouched")
	_key(KEY_RIGHT)
	_ticks(1)
	await _snap("changed")
	_key(KEY_Q)
	_ticks(1)
	await _snap("controls")
	if not before:
		_key(KEY_ENTER)
		_ticks(1)
		await _snap("editing")
		_key(KEY_ESCAPE)
		_key(KEY_TAB)
		game.settings_path = "user://no-such-settings-folder/rules.cfg"
		_key(KEY_ESCAPE)
		_ticks(1)
		await _snap("failed-notice")
		_ticks(150)
		await _snap("failed-hint")
		_key(KEY_R)
		_ticks(1)
		await _snap("failed-confirm")
	game.free()
	await create_timer(0.2).timeout
	quit(failures)


func _snap(name: String) -> void:
	var image := await _picture()
	var error := image.save_jpg(_out.path_join(name + ".jpg"), 0.88)
	if error != OK:
		_fail("Could not save %s: %s" % [name, error_string(error)])
