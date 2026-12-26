extends Node
# The main scene of a test build for browsers. Computers play a match by themselves, and the page's tape (see
# listen.mjs) gets a note of everything that happens and of where the game thinks its music has got to.
# The page's address takes seed, mode, rules, title and volume, as in ?seed=78&rules=light:1,effects_volume:0

const Main = preload("res://game/main.gd")
const MODES := ["last", "slayer", "desk", "run", "pay"]

var game: Main
var flags := {"seed":"78", "mode":"last", "rules":"", "title":"2", "slide":""}
var ticks := 0


func _ready() -> void:
	process_physics_priority = 100
	for pair: String in str(JavaScriptBridge.eval("location.search", true)).trim_prefix("?").split("&", false):
		if flags.has(pair.get_slice("=", 0)):
			flags[pair.get_slice("=", 0)] = pair.get_slice("=", 1).uri_decode()
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.rules = Main.Rules.new()
	for entry: String in flags.rules.split(",", false):
		var value := entry.get_slice(":", 1)
		game.rules.set(StringName(entry.get_slice(":", 0)), value.to_int() if value.is_valid_int() else value == "true")
	add_child(game)
	game.next_seed = flags.seed.to_int()
	while not JavaScriptBridge.eval("!!(window.tape && tape.ready)", true):
		await get_tree().process_frame
	_mark("ready")
	await get_tree().create_timer(flags.title.to_float()).timeout
	if flags.slide:
		for level: int in [5, 2, 0, 10]:
			game.rules.music_volume = level
			_mark("volume %d" % level)
			await get_tree().create_timer(1.0).timeout
	_tap(KEY_ENTER)
	for i: int in MODES.find(flags.mode):
		_tap(KEY_TAB)
	_tap(KEY_ENTER)
	for i: int in 4:
		_tap(KEY_C)
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	if not game.series:
		_mark("no match")
		return
	game.series.event.connect(_event)
	_mark("start")


func _physics_process(_dt: float) -> void:
	ticks += 1
	if ticks % 12 == 0:
		var music: Node = game.get(&"_sound").get(&"_music")
		var voice: AudioStreamPlayer = music.get(&"_sets")[music.get(&"_live")][0]
		_mark("at %d %s %.4f %.4f %.4f %d" % [ticks, music.get(&"_song"), music.get(&"_beat"), music.get(&"_speed"),
			voice.get_playback_position(), int(music.get(&"_waiting"))])


func _event(kind: StringName, _actor: int, _target: int, _at: Vector2, value: int) -> void:
	if kind in [&"go", &"ko", &"round", &"done", &"world", &"turned", &"map"]:
		_mark("%s %d %d" % [kind, value, ticks])
	if kind == &"ko":
		await get_tree().physics_frame
		var music: Node = game.get(&"_sound").get(&"_music")
		_mark("dip %.4f %.4f" % [music.get(&"_dip"), music.get(&"_beat")])
	if kind == &"done":
		await get_tree().create_timer(4.0).timeout
		_mark("end")


func _mark(text: String) -> void:
	JavaScriptBridge.eval("tape.mark(%s)" % JSON.stringify(text), true)


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event, true)
