extends Node
# Plays the soundtrack: one song for menus and maps by day, one for maps by night, and one for any map that
# could settle the match. A song loops in layers that stay in step. The calm one plays alone in menus and
# between fights, the band joins in for the fight, and a closing one when it's nearly over. A canyon that falls onto its
# back buries the band, and they play on under the rock. In a sword fight they all fall silent while a clock counts down to
# sudden death, and its bell brings them back. That's something special, so it's only for a match's first sudden death and for
# any that could settle it, and for the others they just take a step back. The golden sword is like a cork: as long as nobody
# has it, they sound as if they were stuck in the rock below it, and whoever pulls it out lets them out. Every fight starts a
# phrase of its song, so "go" is always a downbeat, and so is the end of a match.

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
# In beats a minute. The files are game/audio/<song>_<layer>.ogg: see tools/audio/music/pack.mjs.
const TEMPOS := {&"first_light": 105.0, &"neon_strata": 122.0, &"canyon_run": 136.0}
const BY_DAY := &"first_light"
const BY_NIGHT := &"neon_strata"
const DECIDER := &"canyon_run"
const LAYERS := ["calm", "band", "close", "under"]
# In beats. Four phrases make a song's loop, and the closing layer lasts for one.
const PHRASE := 16
const PHRASES := 4
# In beats. A canyon that has just fallen is left in peace for a bar, and then the band starts to knock from below. They
# dig themselves out for the end of a round, but not before their third bar.
const KNOCK := 3.5
const DIG := 7.5
# The menu song's phrase that opens on an E, under the fanfare for a match.
const HOME := 1
# A clip opens with this much of its own ending and loops to just after it: see tools/audio/music/play.mjs.
const RUN_IN := 0.125
const LEVEL := -8.8
# The calm layer alone is quieter than the band, so it comes up when it has to manage without.
const MENU_DB := 5.0
const FLOAT_DB := 3.0
# Under the golden sword the band plays on its own, and from further down than under a fallen canyon.
const STUCK_DB := -3.0
# The closing layer says by its rhythm that it's nearly over. It doesn't have to be loud.
const CLOSE_DB := -3.0
# A kill pushes the music down for at least DIP_TIME, until a beat brings it back.
const DIP_DB := -9.0
const DIP_TIME := 0.3
const DIP_BACK := 0.1
# A warning takes less, and then the music drifts back up in its own time.
const HUSH_DB := -3.0
const HUSH_BACK := 0.3
# As good as silent.
const REST_DB := -60.0
# A layer opens up this long before the beat it joins in on, so the beat itself is whole.
const JOIN := 0.04
# When the canyon falls over, the song slows down with it to this share of its speed. It's silent just before the
# canyon lands, because it starts to go this long before.
const RUN_DOWN := 0.2
const GONE := 0.25
# The song makes way this long before the next map. A browser can take half a second to build one, and until
# it's done nothing can fade.
const LEAVE := 0.15
# A fifth down and a fourth up, so the song stays in key with the effects.
const SPEEDS := {Rules.World.SLOW: 0.667, Rules.World.RUSH: 1.335}
# A map with a clock is nearly over when this much is left on it.
const LAST_SECONDS := 9.0

# How loud the player wants it, from 0 to 1.
var volume := 1.0
# Says how many microseconds have gone by. A slow computer skips some of the game's ticks but none of the song, so
# this is what keeps count of the beat. Without it ticks are all there is, as in tests, which run faster than any
# song, and in recordings.
var clock: Callable
# Two sets of voices, one per layer: a new start takes the spare set while the other one fades out.
var _sets: Array[Array] = [[], []]
var _live := 0
var _clips := {}
var _cold: Array[String] = []
var _song := &""
# Where the song has got to. A new start keeps count but stays silent until the old song is gone.
var _beat := 0.0
var _waiting := false
# How many beats the band has been under the rock for, and whether it fell on them or lay there from the start.
var _dug := 0.0
var _fell := false
var _speed := 1.0
# The phrase each song goes on from when it's needed again.
var _next := {}
var _series: Series
var _map := 0
var _go := false
var _dip := 0.0
var _hush := 0.0
var _rest := 0.0
# How long it is until everybody is back, in seconds.
var _stop := 0.0
# Whether the bell for sudden death has struck in this match yet.
var _struck := false
# When the last tick was.
var _then := 0
var _hidden: JavaScriptObject


func _ready() -> void:
	for voices: Array in _sets:
		for layer: String in LAYERS:
			var voice := AudioStreamPlayer.new()
			voice.bus = &"Music"
			add_child(voice)
			voices.append(voice)
	for song: StringName in TEMPOS:
		for layer: String in LAYERS:
			_cold.append("%s_%s" % [song, layer])
	if DisplayServer.get_name() != "headless" and not OS.has_feature("movie"):
		clock = Time.get_ticks_usec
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
	_then = clock.call()  # The song stands still while the page is hidden, so that time doesn't count.


## Whether this map could settle the match, as the board says it.
static func deciding(series: Series) -> bool:
	var last := series.mode != Series.Mode.LAST and series.map == series.map_limit
	return last or series.scores.max() == series.to_win - 1


## A fight has started, a match is over, or the canyon has fallen over or got up. It can start under something so
## big that it leaves the first beat to that.
func go(makes_way := false) -> void:
	_go = true
	if makes_way and _song:
		_dip = 60.0 / TEMPOS[_song]


## Makes room for a kill, or for something that lasts this many seconds.
func dip(seconds := DIP_TIME) -> void:
	if _song:
		_dip = maxf(_dip, _until_beat(seconds))


## Makes a little room for a warning, for this many seconds.
func hush(seconds: float) -> void:
	_hush = seconds


## Leaves this many seconds out altogether, in front of something big.
func rest(seconds: float) -> void:
	_rest = maxf(_rest, seconds)


## Whether the band stops to wait for the next sudden death.
func waits() -> bool:
	return not _struck or deciding(_series)


## The bell strikes for sudden death. If they've stopped for it, they're all back at once this many seconds later, at the start
## of a phrase, and otherwise on a beat.
func toll(seconds: float) -> void:
	if waits():
		_stop = seconds
	else:
		dip(seconds)
		_dug = DIG
	_struck = true


func tick(dt: float, series: Series, paused: bool) -> void:
	var passed := _passed(dt)
	_dip = maxf(0.0, _dip - passed)
	_hush = maxf(0.0, _hush - passed)
	var room := DIP_DB * smoothstep(0.0, DIP_BACK, _dip) + HUSH_DB * smoothstep(0.0, HUSH_BACK, _hush)
	if _rest > 0.0001:
		room = REST_DB
		_rest -= passed
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Music"), volume * db_to_linear(LEVEL + room))
	if _cold:
		_clip(_cold.pop_front())
		if _clips.size() < LAYERS.size():
			return
	var beats: float = passed * _speed * TEMPOS.get(_song, 0.0) / 60.0
	_beat = fposmod(_beat + beats, PHRASE * PHRASES)
	if series != _series:
		_series = series
		_map = 0
		_next.clear()
		_struck = false
	if series and series.map != _map:
		_open()
	var over := not series or series.phase == Series.Phase.DONE
	var menu := over or paused
	var fight := not menu and series.phase == Series.Phase.PLAY
	if fight and _stop > 0.0:
		_stop -= passed
		if _stop <= 0.0:
			# A kill that has only just happened keeps the first beat for itself, and nobody stays under the rock.
			go(_dip > 0.0)
			_dug = DIG
	elif not paused:
		_stop = 0.0
	# Nobody can dance in mid-air or while the ground turns over. As it falls, the band falls with it. Once it has hit
	# the ground or stands, the song goes on, even if the rest of it takes longer.
	var turn := series.arena.turn if fight else null
	var falls := turn and series.arena.world == Rules.World.TILT
	var hits := INF
	if turn and turn.kind == Rules.World.TILT:
		hits = ((Arena.SLAM if falls else Arena.STANDS) - turn.progress) * turn.length
		if hits <= 0.0:
			turn = null
			falls = false
	var lies := fight and not turn and series.arena.world == Rules.World.TILT
	if lies:
		_dug += beats
	elif not paused:
		_dug = 0.0
		_fell = falls
	var gold := fight and series.job != null and series.job.sword != null
	var stuck := gold and series.job.carrier == null
	var under := stuck or lies and not (_dug >= DIG and (gold or _closing()))
	var knocks := stuck or under and not (_fell and _dug < KNOCK)
	var below := db_to_linear(STUCK_DB) if stuck else 1.0
	var band := fight and not under and (falls or not turn and series.arena.world != Rules.World.FLOAT)
	var calm := db_to_linear(MENU_DB if menu else FLOAT_DB if fight and not band else 0.0)
	if stuck or not menu and series.phase == Series.Phase.RESULT and series.clock > series.intermission - LEAVE:
		calm = 0.0
	if turn and hits < GONE or fight and (_stop > 0.0 or _holds()):
		calm = 0.0
		band = false
		knocks = false
	if over and (_go or _song != BY_DAY):
		_start(BY_DAY, HOME * PHRASE if _go else 0)
	elif _go:
		_start(_song, roundf(_beat / PHRASE) * PHRASE)
		_play([calm, float(band), db_to_linear(CLOSE_DB) if band and _closing() else 0.0, below if knocks else 0.0])
	_go = false
	if falls:
		_set_speed(minf(_speed, lerpf(1.0, RUN_DOWN, turn.progress / Arena.SLAM)))
	else:
		_set_speed(move_toward(_speed, 1.0 if over else SPEEDS.get(series.arena.world, 1.0), dt))
	for voice: AudioStreamPlayer in _sets[1 - _live]:
		_fade(voice, 0.0, dt / 0.08)
		if voice.playing and voice.volume_linear == 0.0:
			voice.stop()
	if _waiting and not _sets[1 - _live].any(func(voice: AudioStreamPlayer) -> bool: return voice.playing):
		_play()
	if not _waiting:
		_fade(_sets[_live][0], calm, dt / 0.15)
		# A slow frame can last longer than JOIN, and then the beat comes before the next one. Whoever joins in after a
		# kill waits for the beat that ends the dip.
		var near := maxf(_until_beat(0.0), _dip) <= maxf(JOIN, passed)
		_let_in(1, band, near, dt)
		_let_in(2, band and _closing(), near, dt, db_to_linear(CLOSE_DB))
		_let_in(3, knocks, near or stuck, dt, below)


# Each map's song starts on the end of a phrase, so that "go" falls on the next one.
func _open() -> void:
	if _map:
		_next[_song] = int(_beat / PHRASE) + 1
	_map = _series.map
	var song := DECIDER if deciding(_series) else BY_NIGHT if _series.arena.night else BY_DAY
	var lead_in := _series.queue_opens_at() + Series.EARLY - _series.clock
	_start(song, _next.get(song, 0) * PHRASE - lead_in * TEMPOS[song] / 60.0)


# The last seconds on the clock, or without one the last two standing, sudden death with swords and the wait for it with guns.
func _closing() -> bool:
	if _series.timed:
		return _series.elapsed >= _series.rules.seconds - LAST_SECONDS
	var standing := _series.fighters.filter(func(body: Fighter) -> bool: return body.hp > 0).size()
	var from := _series.sudden if _series.rules.swords else _series.countdown
	return _series.elapsed >= from or (standing == 2 and _series.fighters.size() > 2)


# Whether there's nothing to hear but the clock that counts down to sudden death.
func _holds() -> bool:
	var counts := _series.elapsed >= _series.countdown and _series.elapsed < _series.sudden
	return counts and _series.rules.swords and not _series.timed and waits()


# How much of the song has gone by since the last tick, in seconds.
func _passed(dt: float) -> float:
	if not clock:
		return dt
	var before := _then
	_then = clock.call()
	return (_then - before) / 1e6


# How long it is until the first beat that's at least this far away.
func _until_beat(least: float) -> float:
	var beats: float = TEMPOS[_song] / 60.0 * _speed
	return (ceilf(_beat + least * beats) - _beat) / beats


func _set_speed(speed: float) -> void:
	if speed == _speed:
		return
	_speed = speed
	AudioServer.lock()
	for voice: AudioStreamPlayer in _sets[_live]:
		voice.pitch_scale = speed
	AudioServer.unlock()


# Whatever stays as loud as it is gets left alone, because every change makes work for the audio thread.
func _fade(voice: AudioStreamPlayer, to: float, step: float) -> void:
	var before := voice.volume_linear
	var loud := move_toward(before, to, step)
	if loud != before and (loud == 0.0 or not is_equal_approx(loud, before)):
		voice.volume_linear = loud


# A layer can drop out at any time, but it joins in on a beat.
func _let_in(layer: int, wanted: bool, near: bool, dt: float, full := 1.0) -> void:
	var voice: AudioStreamPlayer = _sets[_live][layer]
	if not wanted:
		_fade(voice, 0.0, dt / 0.12)
	elif voice.volume_linear > 0.0 or near:
		_fade(voice, full, dt / JOIN)


# Browsers unpack a whole clip before it can play, which takes about a tenth of a second for each of these.
func _clip(id: String) -> AudioStreamOggVorbis:
	if not _clips.has(id):
		var clip: AudioStreamOggVorbis = load("res://game/audio/%s.ogg" % id)
		clip.loop = true
		clip.loop_offset = RUN_IN
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(clip)
		_clips[id] = clip
	return _clips[id]


func _start(song: StringName, beat: float) -> void:
	_live = 1 - _live
	_song = song
	_beat = fposmod(beat, PHRASE * PHRASES)
	_speed = 1.0
	_waiting = true


# Every layer plays from here on, whether it can be heard yet or not.
func _play(loud: Array[float] = [0.0, 0.0, 0.0, 0.0]) -> void:
	_waiting = false
	for layer: int in LAYERS.size():
		var voice: AudioStreamPlayer = _sets[_live][layer]
		voice.stream = _clip("%s_%s" % [_song, LAYERS[layer]])
		voice.volume_linear = loud[layer]
		voice.pitch_scale = 1.0
	AudioServer.lock() # So that every layer starts on the same sample.
	for layer: int in LAYERS.size():
		var beats := PHRASE if layer == 2 else PHRASE * PHRASES
		_sets[_live][layer].play(RUN_IN + fmod(_beat, beats) * 60.0 / TEMPOS[_song])
	AudioServer.unlock()
