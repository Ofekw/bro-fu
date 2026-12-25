extends Node
# Plays the soundtrack. The song loops in layers that start together and stay in step: the calm one
# plays alone in menus and between fights, and the band joins in for the fight. Every fight starts a
# phrase of the song, so "go" is always a downbeat, and so is the end of a match.

const Series = preload("res://game/series.gd")
const LAYERS := ["first_light_calm", "first_light_band"]
# Four bars at 105 beats a minute. Four of these make the loop.
const PHRASE := 16 * 60.0 / 105
const PHRASES := 4
# The phrase that opens on an E, under the fanfare for a match.
const HOME := 1
# A clip opens with this much of its own ending and loops to just after it: see tools/audio/music/play.mjs.
const RUN_IN := 0.125
const LEVEL := -6.0
# The calm layer alone is quieter than the band, so menus turn it up.
const MENU_DB := 5.0
const DIP_DB := -9.0
const DIP_TIME := 0.42

# Two sets of voices, one per layer: a new fight starts the spare set while the other one fades out.
var _sets: Array[Array] = [[], []]
var _live := 0
var _cold := range(LAYERS.size())
var _at := 0.0
var _go := false
var _dip := 0.0
var _hidden: JavaScriptObject


func _ready() -> void:
	for voices: Array in _sets:
		for layer: String in LAYERS:
			var voice := AudioStreamPlayer.new()
			voice.bus = &"Music"
			add_child(voice)
			voices.append(voice)
	if OS.has_feature("web"):
		# A page in the background stops the game, but not a loop that is already playing.
		_hidden = JavaScriptBridge.create_callback(_page_hidden)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _hidden)


func _exit_tree() -> void:
	for voice: AudioStreamPlayer in _sets[0] + _sets[1]:
		voice.stop()
		voice.stream = null


func _page_hidden(_args: Array) -> void:
	var hidden: bool = JavaScriptBridge.get_interface("document").hidden
	# A paused voice in a browser holds its last value, which would click. Muting hides that.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), hidden)
	for voice: AudioStreamPlayer in _sets[0] + _sets[1]:
		voice.stream_paused = hidden


## A fight has started, or a match is over.
func go() -> void:
	_go = true


## Makes room for a kill.
func dip() -> void:
	_dip = DIP_TIME


func tick(dt: float, series: Series, paused: bool) -> void:
	_dip = maxf(0.0, _dip - dt)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), LEVEL + DIP_DB * smoothstep(0.0, 0.5, _dip / DIP_TIME))
	if _cold:
		_load(_cold.pop_front())
		if not _cold:
			_start(0)
		return
	_at = fmod(_at + dt, PHRASE * PHRASES)
	var menu := paused or not series or series.phase == Series.Phase.DONE
	var calm := db_to_linear(MENU_DB) if menu else 1.0
	var band := 1.0 if not menu and series.phase == Series.Phase.PLAY else 0.0
	if _go:
		_go = false
		var next := (int(_at / PHRASE) + 1) % PHRASES if series and series.map > 1 else 0
		_start(HOME if menu else next, calm, band)
	var live := _sets[_live]
	_fade(live[0], calm, 2.0 * dt)
	_fade(live[1], band, dt / (0.3 if band else 0.12))
	for voice: AudioStreamPlayer in _sets[1 - _live]:
		_fade(voice, 0.0, dt / 0.08)
		if voice.playing and voice.volume_linear == 0.0:
			voice.stop()


func _fade(voice: AudioStreamPlayer, to: float, step: float) -> void:
	voice.volume_linear = move_toward(voice.volume_linear, to, step)


# Browsers unpack a whole clip before it can play, which takes about a tenth of a second for each of these.
func _load(layer: int) -> void:
	var clip: AudioStreamOggVorbis = load("res://game/audio/%s.ogg" % LAYERS[layer])
	clip.loop = true
	clip.loop_offset = RUN_IN
	if OS.has_feature("web"):
		AudioServer.register_stream_as_sample(clip)
	for voices: Array in _sets:
		voices[layer].stream = clip


func _start(phrase: int, calm := 0.0, band := 0.0) -> void:
	_live = 1 - _live
	_at = phrase * PHRASE
	AudioServer.lock() # So that every layer starts on the same sample.
	for layer: int in LAYERS.size():
		var voice: AudioStreamPlayer = _sets[_live][layer]
		voice.volume_linear = [calm, band][layer]
		voice.play(RUN_IN + _at)
	AudioServer.unlock()
