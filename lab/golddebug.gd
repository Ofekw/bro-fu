extends "res://tests/sound.gd"

# The part of the sound suite about the golden sword, on its own.


func _run() -> void:
	_clips()
	_golden()
	_corked()
	Bindings.swords = true
	if _match(Series.Mode.PAY, true, true) != _match(Series.Mode.PAY, false, true):
		_fail("A match about the golden sword came out differently with the sound on")
	Bindings.swords = false
	print("failures: %d" % failures)
	quit(failures)
