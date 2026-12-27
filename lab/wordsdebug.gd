extends "res://tests/sound.gd"

# The parts of the sound suite about what the bros say on their own.


func _run() -> void:
	var errors := Errors.new()
	OS.add_logger(errors)
	for part: Callable in [_clips, _menus, _results, _words]:
		var before := failures
		part.call()
		print("%s: %d failed" % [part.get_method(), failures - before])
	if errors.last:
		_fail(errors.last)
	OS.remove_logger(errors)
	print("failures: %d" % failures)
	quit(failures)
