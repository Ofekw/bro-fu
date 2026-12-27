extends "res://tests/sound.gd"

# The parts of the sound suite about how loud everything is next to everything else on their own.


func _run() -> void:
	for part: Callable in [_clips, _crowds, _landings, _warnings, _dives, _clash, _blade, _cuts, _boops, _calm]:
		var before := failures
		part.call()
		print("%s: %d failed" % [part.get_method(), failures - before])
	print("failures: %d" % failures)
	quit(failures)