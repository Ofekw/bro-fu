extends "res://tests/sound.gd"

# Runs some parts of the suite and says when they were done, to see how long Godot then takes to leave:
#   godot --headless --path . --script lab/exitdebug.gd -- PART PART …
# PART is the name of a test, or match:MODE:HEARD:SWORDS.


func _run() -> void:
	var before := Time.get_ticks_msec()
	for part: String in OS.get_cmdline_user_args():
		if part.begins_with("match"):
			var how := part.split(":")
			Bindings.swords = how[3] == "true"
			var _story := _match(int(how[1]) as Series.Mode, how[2] == "true", Bindings.swords)
			Bindings.swords = false
		else:
			call(StringName(part))
	print("%s: %.1f s, %d objects, %d nodes, %d without a parent" % [" ".join(OS.get_cmdline_user_args()), (Time.get_ticks_msec() - before) / 1000.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	quit(0)