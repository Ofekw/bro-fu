extends SceneTree
# Records what the game sounds like without playing it out loud. Godot's movie mode writes the real
# mix, in step with the picture:
#   python tools\quiet.py --audio-driver Dummy --write-movie C:\out\take.avi --path . --script <full path to this file> -- FLAGS
# A match:      --seed=108 --seconds=20 --mode=last|slayer|desk|run|pay --seats=4 --rules=light:2,ammo:1 --title=2
# With swords:  --rules=swords:true --kits=RETURN+BLAST,,GIANT gives the first and the third player these power-ups
# Single cues:  --cues=C:\out\plan.json, holding {"ticks":300, "cues":[{"tick":30, "kind":"ko", "at":[640,360]}]}
# Add --view=2d for the flat look, or --mute=Music to leave the music out (--mute=Effects leaves only the music).
# --draw=no freezes the picture, which is quicker when only the sound matters.
# A cue has an event's kind (with actor, target and value), or the name of a clip in game\audio without its
# number. Events that look at the match, such as a prize or a reload, need the clip. With "holds":0.9 it's let go after
# that many seconds, as the game does once whatever it belongs to is over.
#
# Unlike tests\drive.gd, this lets Main run its own clock and leaves the sound on.

const Main = preload("res://game/main.gd")
const Perks = preload("res://game/perks.gd")
const Series = preload("res://game/series.gd")
const Sound = preload("res://game/sound.gd")
const MODES := ["last", "slayer", "desk", "run", "pay"]

var game: Main
var flags := {"seed":"108", "seconds":"20", "mode":"last", "seats":"4", "rules":"", "title":"0", "cues":"", "view":"", "mute":"", "draw":"", "kits":""}


# Only events from this script reach the game, so nobody's keyboard or pad can join a recording.
class Gate extends Node:
	func _input(event: InputEvent) -> void:
		if not event.has_meta(&"drive"):
			get_viewport().set_input_as_handled()


# Fires a list of cues into the game's sound, with no game around it.
class Bench extends Node:
	var sound := Sound.new()
	var cues: Array
	var ticks := 0
	var now := 0
	var held: Dictionary[AudioStreamPlayer2D, int] = {}

	func _ready() -> void:
		add_child(sound)

	func _physics_process(dt: float) -> void:
		now += 1
		for cue: Dictionary in cues:
			if int(cue.tick) != now:
				continue
			var at := Vector2(cue.at[0], cue.at[1]) if cue.has("at") else Vector2(640, 360)
			if cue.has("cue"):
				# Older versions of the game don't say which voice it was.
				var voice: Variant = sound.call(&"play", StringName(cue.cue), at, cue.get("lift", 0.0), cue.get("pitch", 1.0))
				if voice and cue.has("holds"):
					held[voice] = now + roundi(cue.holds * 60)
			else:
				sound.event(StringName(cue.kind), int(cue.get("actor", 0)), int(cue.get("target", 1)), at, int(cue.get("value", 0)))
			print(JSON.stringify(cue.merged({"frame":Engine.get_process_frames()})))
		for voice: AudioStreamPlayer2D in held.keys():
			if now >= held[voice]:
				voice.volume_db -= 10
				if voice.volume_db < -50:
					voice.stop()
					held.erase(voice)
		sound.tick(dt, null)
		if now >= ticks:
			get_tree().quit()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var name := arg.get_slice("=", 0).trim_prefix("--")
		if not flags.has(name):
			push_error("Unknown flag " + arg)
			quit(2)
			return
		flags[name] = arg.substr(name.length() + 3)
	root.unfocusable = true
	print(JSON.stringify({"kind":"open", "frame":Engine.get_process_frames()}))
	if flags.draw == "no":
		_freeze()
	if flags.cues:
		if not FileAccess.file_exists(flags.cues):
			push_error("There's no plan at " + flags.cues)
			quit(2)
			return
		var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(flags.cues))
		var bench := Bench.new()
		bench.cues = plan.cues
		bench.ticks = int(plan.ticks)
		root.add_child(bench)
		_deal_alike(bench.sound)
		if not plan.get("music", false):
			_mute("Music")
		return
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.rules = Main.Rules.new()
	for entry: String in flags.rules.split(",", false):
		var value := entry.get_slice(":", 1)
		game.rules.set(StringName(entry.get_slice(":", 0)), value.to_int() if value.is_valid_int() else value == "true")
	game.swords = game.rules.swords
	root.add_child(game)
	root.add_child(Gate.new())
	game.next_seed = flags.seed.to_int()
	_deal_alike(game.get(&"_sound"))
	if flags.mute:
		_mute(flags.mute)
	await create_timer(maxf(0.05, flags.title.to_float())).timeout
	_tap(KEY_ENTER)
	var games := Main.Rules.modes(game.rules.swords)
	for i: int in posmod(games.find(MODES.find(flags.mode)) - games.find(game.mode), games.size()):
		_tap(KEY_TAB)
	_tap(KEY_ENTER)
	for i: int in flags.seats.to_int():
		_tap(KEY_C)
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	if not game.series or game.series.mode != MODES.find(flags.mode):
		push_error("The lobby didn't start that match")
		quit(1)
		return
	game.series.event.connect(_event)
	var kits: PackedStringArray = flags.kits.split(",")
	for id: int in kits.size():
		for perk: String in kits[id].split("+", false):
			game.series.perks.give(id, Perks.NAMES.find(perk))
	print(JSON.stringify({"kind":"start", "frame":Engine.get_process_frames()}))
	await create_timer(flags.seconds.to_float()).timeout
	print(JSON.stringify({"kind":"close", "frame":Engine.get_process_frames()}))
	game.queue_free()
	await process_frame
	quit()


# Two recordings of one match should differ only where the sounds do, so both draw the same takes in the same order.
func _deal_alike(sound: Sound) -> void:
	if sound:
		(sound.get(&"_rng") as RandomNumberGenerator).seed = 7


# The movie needs a few real pictures first, or it has nothing to repeat.
func _freeze() -> void:
	for i: int in 5:
		await process_frame
	RenderingServer.render_loop_enabled = false


func _mute(bus: String) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), true)


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	var spot := game.series.arena.on_screen(at)
	var facts := {"kind":kind, "frame":Engine.get_process_frames(), "actor":actor, "target":target,
		"at":[roundi(spot.x), roundi(spot.y)], "value":value, "map":game.series.map}
	if kind == &"go":
		facts.merge({"night":game.series.arena.night, "scores":game.series.scores})
	elif kind == &"ko":
		facts.how = game.series.how
	print(JSON.stringify(facts))


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		event.set_meta(&"drive", true)
		root.push_input(event, true)
