extends "res://tests/sound.gd"

# The parts of the sound suite about the canyon that falls over.


func _run() -> void:
	for part: Callable in [_clips, _warnings, _tilts, _rumbles]:
		var before := failures
		part.call()
		print("%s: %d failed" % [part.get_method(), failures - before])
	print("failures: %d" % failures)
	quit(failures)
