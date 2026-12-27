extends "res://tests/sound.gd"

# The parts of the sound suite about cuts, lost swords and knockdowns on their own.


func _run() -> void:
	for part: Callable in [_clips, _clash, _blade, _cuts, _boops, _perks, _rumbles]:
		var before := failures
		part.call()
		print("%s: %d failed" % [part.get_method(), failures - before])
	print("failures: %d" % failures)
	quit(failures)
