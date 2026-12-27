extends "res://tests/sound.gd"

# The part of the sound suite about swords that blow up, on its own.


func _run() -> void:
	_clips()
	_fuses()
	_perks()
	print("failures: %d" % failures)
	quit(failures)
