extends "res://tests/sound.gd"

# The parts of the sound suite about the soundtrack and the band under the rock.


func _run() -> void:
	for part: Callable in [_tilts, _digs, _songs, _soundtrack, _slow]:
		var before := failures
		part.call()
		print("%s: %d failed" % [part.get_method(), failures - before])
	print("failures: %d" % failures)
	quit(failures)
