extends "res://tests/record.gd"
# Records a match and also keeps every group of sounds on its own, so other mixes can be tried without playing it
# again. It takes record.gd's flags and --stems=FOLDER. The music is whatever the full mix has left over.
# With --hold=SECONDS every computer keeps an arm back that long before it punches, as people like to do.
# With --person=SEAT everything sounds as if somebody were playing there, though a computer still does. 0123 is all four.

var _taps: Dictionary[StringName, AudioEffectRecord] = {}
var _open: Object


func _initialize() -> void:
	flags["stems"] = ""
	flags["hold"] = ""
	flags["person"] = ""
	super()
	_split.call_deferred() # Runs once _run has made the game and started to wait.


# The sound asks who is playing only while it's told about something.
func _as_person(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	var sources: Dictionary[RefCounted, int] = {}
	for seat: String in flags.person:
		var one: RefCounted = game.series.controls.seats[seat.to_int()]
		sources[one] = one.get(&"source")
		one.set(&"source", -2)
	game.get(&"_sound").call(&"event", kind, actor, target, at, value)
	for one: RefCounted in sources:
		one.set(&"source", sources[one])


func _physics_process(_dt: float) -> bool:
	if flags.person and is_instance_valid(game) and game.series:
		var heard := Callable(game.get(&"_sound"), &"event")
		if game.series.event.is_connected(heard):
			game.series.event.disconnect(heard)
			game.series.event.connect(_as_person)
	if flags.hold and is_instance_valid(game):
		for brain: RefCounted in game.get(&"_brains"):
			if brain.get(&"_fist"):
				brain.set(&"_swing_at", -1.0 if brain.get(&"_fist_age") < flags.hold.to_float() else 80.0)
	# This runs before the game does, so it sees what the last frame left behind.
	var prize: Object = game.series.get(&"pinata") if is_instance_valid(game) and game.series else null
	if prize and prize != _open and prize.call(&"catchable"):
		_open = prize
		var spot := game.series.arena.on_screen(prize.get(&"pos"))
		print(JSON.stringify({"kind":"chute", "frame":Engine.get_process_frames() - 1, "at":[roundi(spot.x), roundi(spot.y)]}))
	return false


func _slapped(at: Vector2, hard: float, head: bool) -> void:
	print(JSON.stringify({"kind":"slap", "frame":Engine.get_process_frames(), "at":[roundi(at.x), roundi(at.y)], "hard":roundi(hard), "head":head}))


func _split() -> void:
	var stage: Object = game.get(&"stage")
	if stage and stage.get(&"gore"):
		stage.get(&"gore").connect(&"slapped", _slapped)
	var groups: Dictionary = game.get(&"_sound").get(&"_groups")
	for group: StringName in groups:
		var bus := AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, group)
		AudioServer.set_bus_send(bus, &"Effects")
		var tap := AudioEffectRecord.new()
		AudioServer.add_bus_effect(bus, tap)
		tap.set_recording_active(true)
		_taps[group] = tap
		for voice: AudioStreamPlayer2D in groups[group]:
			voice.bus = group


func _finalize() -> void:
	for group: StringName in _taps:
		_taps[group].set_recording_active(false)
		var take := _taps[group].get_recording()
		if take:
			take.save_to_wav("%s/%s.wav" % [flags.stems, group])