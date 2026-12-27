extends "res://tests/hud.gd"
# Not for main: runs only the named checks and saves every picture they take.
# godot --audio-driver Dummy --path . --script try_checks.gd -- --out=OUT --checks=_big_words,_who_did_it

var _shots := 0
var _out := "."
var _now := ""


func _run() -> void:
	var checks := PackedStringArray()
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--out="):
			_out = word.substr(6)
		elif word.begins_with("--checks="):
			checks = word.substr(9).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	root.unfocusable = true
	await process_frame
	_boot()
	for check: String in checks:
		_now = check
		_shots = 0
		var before := failures
		await call(check)
		print("%s: %d failed" % [check, failures - before])
	game.free()
	await create_timer(0.2).timeout
	quit(failures)


func _picture() -> Image:
	var image: Image = await super()
	image.save_jpg("%s/%s-%02d.jpg" % [_out, _now.trim_prefix("_"), _shots], 0.9)
	_shots += 1
	if _now == "_big_words":
		var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
		var box := herald.gifts[0].box() if herald.gifts else herald.box()
		print("shown %s in tree %s box %s color %s" % [herald.visible, herald.is_visible_in_tree(), box, Main.Ui.Look.CREW[1][0]])
		for what: String in herald._shapes:
			var part: MultiMeshInstance3D = herald._shapes[what]
			if part.multimesh.visible_instance_count:
				var form := part.multimesh.get_instance_transform(0)
				print("  %s ×%d at %s on screen %s, color %s, visible %s" % [what, part.multimesh.visible_instance_count, form.origin,
					game.stage.camera.unproject_position(part.global_transform * form.origin), part.multimesh.get_instance_color(0), part.is_visible_in_tree()])
		for slack: int in [8, 20, 40, 80]:
			print("  slack %d: %d" % [slack, _painted(image, Rect2i(box), Main.Ui.Look.CREW[1][0], slack)])
	return image
