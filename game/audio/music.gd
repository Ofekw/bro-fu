extends Node
# Plays the soundtrack. The menus have a song of their own, and a match has one on the same tune, in layers that loop in step.
# Between fights and in a pause all of that one plays behind a filter, which opens up just before a fight, and on "go" the band
# drops in without one.
# Most rounds are over within a few bars, so the song doesn't start over for each of them. With the last blow it goes on from
# about where it is, but so that the next "go" falls on half a phrase. The tune comes and goes by the phrase, so in every other
# round it only hits its first note at the start. When it's nearly over everybody plays. For anything big they go back to the top of
# a phrase: for the last seconds, for the last two if the tune isn't there yet, for a golden sword that's pulled out, for a canyon
# that hits the ground.
# With a kill the picture stands still, and the song gets stuck on the beat it was on. It stutters until the blow comes, more
# quietly after it, and then it's back on a beat.
# A canyon that falls onto its back buries the band, and they knock from under the rock until they've dug themselves out. The
# golden sword is like a cork: as long as nobody has it, they sound as if they were stuck in the rock below it, and whoever pulls
# it out lets them out. They all fall silent while a clock counts down to sudden death, and its bell brings them back. That's
# something special, so it's only for a match's first sudden death and for any that could settle it, and for the others they just
# take a step back. Whoever wins the match gets the tune as a fanfare.

const Arena = preload("res://game/arena.gd")
const Fighter = preload("res://game/fighter.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
# The files are game/audio/anthem_<layer>.ogg: see tools/audio/music/pack.mjs. What the menus play has no other layers.
const LAYERS := ["calm", "band", "close", "under", "tune", "stutter"]
const MENU := "menu"
# In beats a minute.
const TEMPO := 126.0
# In beats. A song loops after a whole number of phrases, and a round opens on either half of one.
const PHRASE := 16
const HALF := 8
# In beats. If "go" comes this much sooner or later than the song expects it, it can stay as it is until then.
const NEAR := 0.5
# In beats. The tune's first note comes half a beat before its phrase, and by then its layer has to be open.
const PICKUP := 0.6
# In beats. This is how much of it there is on "go" when it isn't its turn: enough for the first note, wherever a round opens.
const PUNCH := 0.6
# How much harder it hits that note than any other, because a great drum hits with it.
const HIT_DB := 6.0
# In beats. A canyon that has just fallen is left in peace for half a bar, and then the band starts to knock from below. Half a
# bar later they're out.
const KNOCK := 1.5
const DIG := 3.3
# In beats. After the end of a match everybody takes a breath, and then the fanfare has this long to itself. Its clip opens this
# many seconds before its first beat.
const PAUSE := 0.4
const FANFARE := 12.0
const LEAD := 0.02
# A clip opens with this much of its own ending and loops to just after it: see tools/audio/music/play.mjs.
const RUN_IN := 0.125
const LEVEL := -7.3
# The song behind its filter is quieter than the band, so it comes up when it has to manage without.
const MENU_DB := 5.0
const FLOAT_DB := 3.0
# Under the golden sword the band plays from further down than under a fallen canyon.
const STUCK_DB := -3.0
# Those who join in at the end say so by what they play. They don't have to be loud.
const CLOSE_DB := -3.0
# How much quieter the stutter is once the blow has come.
const AFTER_DB := -7.0
# Whatever is bigger than the music pushes it down for at least DIP_TIME, until a beat brings it back.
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
# A fifth down and a fourth up, so the song stays in key with the effects.
const SPEEDS := {Rules.World.SLOW: 0.667, Rules.World.RUSH: 1.335}
# A map with a clock is nearly over when this much is left on it.
const LAST_SECONDS := 9.0

enum { CALM, BAND, CLOSE, UNDER, TUNE, STUTTER }

# How loud the player wants it, from 0 to 1.
var volume := 1.0
# Says how many microseconds have gone by. A slow computer skips some of the game's ticks but none of the song, so
# this is what keeps count of the beat. Without it ticks are all there is, as in tests, which run faster than any
# song, and in recordings.
var clock: Callable
# In a browser it takes a few milliseconds to start a layer. All of them at once would cost the game a frame, and that just as a
# fight starts. So there only those start at once who can be heard, and the others follow one by one. The page puts them in step:
# see html/head_include in export_presets.cfg.
var in_turns := OS.has_feature("web")
# Two sets of voices, one per layer: a new start takes the spare set while the other one fades out.
var _sets: Array[Array] = [[], []]
var _live := 0
# Who hasn't started yet, and where in the clips everybody does.
var _late := []
var _from := 0.0
var _fanfare: AudioStreamPlayer
var _clips := {}
var _cold: Array[String] = []
# Which clip plays all by itself, instead of the layers.
var _solo := ""
# How many beats the song of a match has before it loops. The clips know.
var _loop := 2 * PHRASE
# Where the song has got to, and how many beats ago it last started from the top of a phrase or with a fight. Until it does, that's
# below zero. A new start keeps count but stays silent until the old song is gone.
var _beat := 0.0
var _played := 0.0
var _waiting := false
var _speed := 1.0
# The tune is there for two phrases out of four. This is how many beats of the four had gone by at that start.
var _sung := 0.0
# How many beats are left of a first note that's hit harder.
var _hit := 0.0
# Whether the song is on its way to a fight.
var _leads := false
# How loud the song was behind its filter before the band was let in.
var _calm := 0.0
# Whether the band is playing, whether it's nearly over, and whether they're about to go back to the top.
var _in := false
var _tight := false
var _top := false
# Whether the song is stuck, how much longer the picture stands still for it, and whether something louder has had its say.
var _stutters := false
var _frozen := 0.0
var _quiet := false
# How many beats the band has been under the rock for, and whether it fell on them or lay there from the start.
var _dug := 0.0
var _fell := false
var _series: Series
var _map := 0
var _go := false
var _dip := 0.0
var _hush := 0.0
var _rest := 0.0
# How long it is until everybody is back, in seconds.
var _stop := 0.0
# How much longer the winner of the match has the word, in seconds.
var _won := 0.0
# Whether the bell for sudden death has struck in this match yet.
var _struck := false
# When the last tick was.
var _then := 0
var _hidden: JavaScriptObject


func _ready() -> void:
	for voices: Array in _sets:
		for layer: String in LAYERS:
			voices.append(_voice())
	_fanfare = _voice()
	for layer: String in [MENU] + LAYERS + ["fanfare"]:
		_cold.append(layer)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("movie"):
		clock = Time.get_ticks_usec
	if OS.has_feature("web"):
		# A page in the background stops the game, but not a loop that is already playing.
		_hidden = JavaScriptBridge.create_callback(_page_hidden)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _hidden)


func _voice() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = &"Music"
	add_child(voice)
	return voice


func _exit_tree() -> void:
	for voice: AudioStreamPlayer in _sets[0] + _sets[1] + [_fanfare]:
		voice.stop()
		voice.stream = null


func _page_hidden(_args: Array) -> void:
	var hidden: bool = JavaScriptBridge.get_interface("document").hidden
	_begin(true) # Whoever came later than this couldn't be put in step any more.
	# A paused voice in a browser holds its last value, which would click. Muting hides that.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), hidden)
	for voice: AudioStreamPlayer in _sets[0] + _sets[1] + [_fanfare]:
		voice.stream_paused = hidden
	_then = clock.call()  # The song stands still while the page is hidden, so that time doesn't count.


## Whether this map could settle the match, as the board says it.
static func deciding(series: Series) -> bool:
	var last := series.mode != Series.Mode.LAST and series.map == series.map_limit
	return last or series.scores.max() == series.to_win - 1


## A fight has started, or the canyon has fallen over or got up. It can start under something so big that it leaves the first
## beat to that.
func go(makes_way := false) -> void:
	_go = true
	if makes_way:
		_dip = 60.0 / TEMPO


## Somebody has won the match.
func win() -> void:
	_won = (PAUSE + FANFARE) * 60.0 / TEMPO


## Makes room for a blow, or for something that lasts this many seconds.
func dip(seconds := DIP_TIME) -> void:
	_dip = maxf(_dip, _until_beat(seconds))
	_quiet = true


## Somebody has been cut, and the picture stands still for this many seconds from now. If something louder is going on, the
## stutter leaves room for it. If there's nobody playing who could get stuck, there's nothing to hear until then.
func stutter(seconds: float, makes_way := false) -> void:
	if not _in and not _stutters:
		rest(seconds)
		return
	_stutters = true
	_frozen = seconds + JOIN # The blow comes a tick later than that, and the band shouldn't be there before it.
	_quiet = makes_way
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
	while _cold:
		_clip(_cold.pop_front())
		if not series:
			break # One at a time keeps the title moving. A match can't start without them.
	var passed := _passed(dt)
	_dip = maxf(0.0, _dip - passed)
	_hush = maxf(0.0, _hush - passed)
	_frozen = maxf(0.0, _frozen - passed)
	_stutters = _stutters and _dip + _frozen > 0.0
	var room := HUSH_DB * smoothstep(0.0, HUSH_BACK, _hush)
	if not _stutters:
		room += DIP_DB * smoothstep(0.0, DIP_BACK, _dip)
	if _rest > 0.0001:
		room = REST_DB
		_rest -= passed
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Music"), volume * db_to_linear(LEVEL + room))
	var pace := TEMPO / 60.0 * _speed
	var beats := passed * pace
	_beat = fposmod(_beat + beats, _loop)
	_played += beats
	_hit = maxf(0.0, _hit - beats)
	if series != _series:
		_series = series
		_map = 0
		_leads = false
		_struck = false
	if series and series.map != _map:
		_open()
	elif series and series.phase == Series.Phase.RESULT and series.freeze <= 0.0001 and not _leads:
		_lead()
	elif not series and not _solo:
		_solo = MENU
		_stutters = false
		_won = 0.0
		_start(0)
	var over := not series or series.phase == Series.Phase.DONE
	_honour(series and over, passed)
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
	var stuck := fight and _corked()
	var under := stuck or lies and _dug < DIG
	var knocks := stuck or under and not (_fell and _dug < KNOCK)
	var below := db_to_linear(STUCK_DB) if stuck else 1.0
	var band := fight and not under and (falls or not turn and series.arena.world != Rules.World.FLOAT)
	var calm := 1.0 if _solo else db_to_linear(MENU_DB if menu else FLOAT_DB if fight else 0.0)
	if stuck or over and _won > 0.0:
		calm = 0.0
	if turn and hits < GONE or fight and (_stop > 0.0 or _holds()):
		calm = 0.0
		band = false
		knocks = false
	if not band:
		_calm = calm
	var closing := band and _closing()
	var full := db_to_linear(CLOSE_DB)
	var speed: float = 1.0 if over or _leads else SPEEDS.get(series.arena.world, 1.0)
	if _go and not over:
		if _leads:
			_start_round(_beat, series.map)
		else:
			_start(roundi(_beat / PHRASE) * PHRASE, 0.0, speed)
		_leads = false
		_hit = PUNCH
		_play([0.0 if band else calm, float(band), full if closing else 0.0, below if knocks else 0.0, float(band) * _hard(), 0.0])
		_in = band
		_tight = _tight or closing
		_top = false
		_stutters = false
		if not band:
			_played = PHRASE # Whenever they get to play, that's from the top.
	elif not paused:
		# They don't play the same bars again for everybody who comes by, so a phrase has to have gone by since. That goes for the last
		# two as well, unless the tune is still missing. If another kill gets in the way of the top, there's a new one.
		var back := not _in and _played >= PHRASE
		var ends := closing and not _tight and (_played >= PHRASE or not _sings())
		_top = band and (_top or back or ends or _played < 0.0 and _dip * pace > 0.05 - _played)
		if _top and (_quiet or not _stutters):
			_from_the_top()
			_top = false
		_in = band
		_tight = _tight or closing
	_go = false
	if falls:
		_set_speed(minf(_speed, lerpf(1.0, RUN_DOWN, turn.progress / Arena.SLAM)))
	else:
		_set_speed(move_toward(_speed, speed, dt))
	for voice: AudioStreamPlayer in _sets[1 - _live]:
		_leave(voice, dt / 0.08)
	if _waiting and not _sets[1 - _live].any(func(voice: AudioStreamPlayer) -> bool: return voice.playing):
		if _solo:
			_beat = 0.0 # It answers a button, and that's with its first beat.
			_play([_calm, 0.0, 0.0, 0.0, 0.0, 0.0])
		else:
			_play()
	if _waiting:
		return
	# A slow frame can last longer than JOIN, and then the beat comes before the next one. Whoever joins in after a kill waits for
	# the beat that ends the dip, and if they're going back to the top, for that.
	var top := -_played / pace if fight else 0.0
	var near := _frozen <= 0.0 and maxf(maxf(_until_beat(0.0), _dip), top) <= maxf(JOIN, passed)
	var there: bool = _sets[_live][BAND].volume_linear > 0.0
	var open := band and (not _stutters or near)
	_fade(_sets[_live][CALM], 0.0 if _stutters and not near or band and (near or there) else _calm, dt / (JOIN if _stutters else 0.15))
	_let_in(BAND, open, near, dt)
	_let_in(CLOSE, open and closing, near, dt, full)
	_let_in(UNDER, knocks and not _stutters, near or stuck, dt, below)
	# The tune's first note is a little early, and before "go" it only sounds if the band is about to play.
	var early := _played < 0.0 and _played >= -PICKUP and not _stutters and (band or not menu and _ready_to_play())
	var sings := closing or not over and (_sings() or _played >= 0.0 and _played < PUNCH)
	_let_in(TUNE, sings and (early or open and (_played >= 0.0 or near)), early or near or there, dt, _hard())
	var stuck_at := 0.0 if near or paused or not _stutters else db_to_linear(AFTER_DB) if _quiet else 1.0
	_fade(_sets[_live][STUTTER], stuck_at, 1.0 if stuck_at == 1.0 else dt / JOIN)
	if _late:
		_begin(not in_turns)


# The fanfare for whoever has won the match. The song waits behind its filter until it's over.
func _honour(over: bool, passed: float) -> void:
	if not over:
		_leave(_fanfare, passed / 0.3)
	elif _won > 0.0:
		var before := _won
		var starts := FANFARE * 60.0 / TEMPO + LEAD
		_won -= passed
		if before > starts and _won <= starts and _fanfare.stream:
			_fanfare.volume_linear = 1.0
			_fanfare.play()
			_start(_next(), _won * TEMPO / 60.0)


# A new map is there. The song has known about it since the last blow, unless somebody couldn't wait for it or the game was paused.
# A match opens with the first phrase.
func _open() -> void:
	var left := _series.fights_in() * TEMPO / 60.0
	if is_inf(left):
		left = 0.0
	if not _leads or absf(_played + left) > NEAR:
		_start_round(_beat + left if _map else 0.0, _series.map, left)
	_leads = left > 0.0
	_map = _series.map
	_solo = ""
	_in = false
	_tight = false
	_top = false
	_stutters = false
	_won = 0.0


# The last blow of a round has come, or its time is up, and the song is on its way to the next one. It stutters until the calm layer
# is in time with that.
func _lead() -> void:
	_leads = true
	var left := _series.fights_in() * TEMPO / 60.0
	if is_inf(left):
		return # That was the match.
	_start_round(_beat + left, _series.map + 1, left)
	_play()
	if _in and not _stutters:
		_stutters = true
		_quiet = _dip > 0.0
		_dip = DIP_TIME
	if _dip > 0.0:
		# If the time ran out, nothing stood still, and the next fight is a tick closer. That mustn't cost a whole beat.
		_dip = _until_beat(DIP_TIME - JOIN)


# Back to the top of the next phrase, on the first beat that leaves the tune room for its first note. If the band is playing, it's
# stuck until then.
func _from_the_top() -> void:
	var wait := maxf(_dip, _until_beat(PICKUP * 60.0 / TEMPO / _speed))
	if _in:
		_quiet = _dip > 0.0
		_stutters = true
		_dip = wait
	_start(_next(), wait * TEMPO / 60.0 * _speed, _speed)
	_play()


# The beat the next phrase starts on. In its first beat it still counts as the next one: if a kill gets in the way of the top,
# that one comes a little later, and the song doesn't skip it.
func _next() -> int:
	return (floori((_beat - 1.0) / PHRASE) + 1) * PHRASE % _loop


# Whether it's the tune's turn. When the match could end it never stops.
func _sings() -> bool:
	return deciding(_series) or fposmod(_sung + _played + PICKUP, 4 * PHRASE) < 2 * PHRASE


# How loud the tune is. Its first note fades to what's normal while it lasts.
func _hard() -> float:
	return db_to_linear(HIT_DB * smoothstep(0.0, PUNCH / 2.0, _hit))


# Whether nobody has the golden sword.
func _corked() -> bool:
	return _series.job != null and _series.job.sword != null and _series.job.carrier == null


# Whether "go" is still to come and lets the band play.
func _ready_to_play() -> bool:
	return _series.phase == Series.Phase.READY and not _corked() and _series.arena.world not in [Rules.World.TILT, Rules.World.FLOAT]


# The last seconds on the clock, or without one the last two standing and sudden death.
func _closing() -> bool:
	if _series.timed:
		return _series.elapsed >= _series.rules.seconds - LAST_SECONDS
	var standing := _series.fighters.filter(func(body: Fighter) -> bool: return body.hp > 0).size()
	return _series.elapsed >= _series.sudden or (standing == 2 and _series.fighters.size() > 2)


# Whether there's nothing to hear but the clock that counts down to sudden death.
func _holds() -> bool:
	var counts := _series.elapsed >= _series.countdown and _series.elapsed < _series.sudden
	return counts and not _series.timed and waits()


# How much of the song has gone by since the last tick, in seconds.
func _passed(dt: float) -> float:
	if not clock:
		return dt
	var before := _then
	_then = clock.call()
	return (_then - before) / 1e6


# How long it is until the first beat that's at least this far away.
func _until_beat(least: float) -> float:
	var beats := TEMPO / 60.0 * _speed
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


# Fades out and stops.
func _leave(voice: AudioStreamPlayer, step: float) -> void:
	_fade(voice, 0.0, step)
	if voice.playing and voice.volume_linear == 0.0:
		voice.stop()


# A layer can drop out at any time, but it joins in on a beat. It's gone at once if the song is stuck, and the tune has no time to
# lose between two of its notes.
func _let_in(layer: int, wanted: bool, near: bool, dt: float, full := 1.0) -> void:
	var voice: AudioStreamPlayer = _sets[_live][layer]
	if not wanted:
		_fade(voice, 0.0, dt / (0.03 if _stutters or layer == TUNE else 0.12))
	elif voice.volume_linear > 0.0 or near:
		_fade(voice, full, dt / JOIN)


# Browsers unpack a whole clip before it can play, which takes about a tenth of a second for each of these.
func _clip(layer: String) -> AudioStreamOggVorbis:
	if not _clips.has(layer):
		var clip: AudioStreamOggVorbis = load("res://game/audio/anthem_%s.ogg" % layer)
		clip.loop = layer != "fanfare"
		clip.loop_offset = RUN_IN
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(clip)
		_clips[layer] = clip
		if layer in LAYERS:
			_loop = roundi((clip.get_length() - RUN_IN) * TEMPO / 60.0)
		elif layer == "fanfare":
			_fanfare.stream = clip
	return _clips[layer]


# The song gets to this beat in so many beats from now. The tune is there from then on, for one phrase.
func _start(beat: int, beats := 0.0, speed := 1.0) -> void:
	_live = 1 - _live
	_beat = fposmod(beat - beats, _loop)
	_played = -beats
	_sung = PHRASE
	_speed = speed
	_waiting = true


# A round starts in so many beats from now, on the half of a phrase that's nearest to this beat. The tune comes and goes at the top
# of a phrase, and in every other round it isn't there until then.
func _start_round(beat: float, map: int, beats := 0.0) -> void:
	var half := roundi(beat / HALF) * HALF
	_start(half, beats)
	_sung = 3 * PHRASE + half % PHRASE if map % 2 == 0 else PHRASE - half % PHRASE


# Every layer plays from here on, whether it can be heard yet or not. What plays by itself takes the first one's voice.
func _play(loud: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]) -> void:
	_waiting = false
	_late = []
	_from = RUN_IN + _beat * 60.0 / TEMPO
	for layer: int in LAYERS.size():
		var voice: AudioStreamPlayer = _sets[_live][layer]
		voice.volume_linear = loud[layer]
		voice.pitch_scale = _speed
		if _solo and layer:
			voice.stop()
		else:
			voice.stream = _clip(_solo if _solo else LAYERS[layer])
			_late.append(voice)


# Starts whoever hasn't yet, or only those who can be heard by now, and if that's nobody, one of the others.
func _begin(all: bool) -> void:
	var now := _late.filter(func(voice: AudioStreamPlayer) -> bool: return all or voice.volume_linear > 0.0)
	if not now:
		now = _late.slice(0, 1)
	AudioServer.lock() # So that they all start on the same sample.
	for voice: AudioStreamPlayer in now:
		voice.play(_from)
		_late.erase(voice)
	AudioServer.unlock()
