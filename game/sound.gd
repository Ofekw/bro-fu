extends Node
# Everything players hear. tools/audio makes the clips in game/audio, and this picks them, places
# them across the screen and mixes them. It reads the game and never changes it, so its random
# numbers are its own.

const Arena = preload("res://game/arena.gd")
const Debris = preload("res://game/debris.gd")
const Powers = preload("res://game/powers.gd")
const Series = preload("res://game/series.gd")
const Family = Powers.Family
const CENTRE := Vector2(640, 360)
# Each cue's group, number of takes, level in decibels and how far its pitch may stray.
const CUES := {
	&"ko_blow": [&"kill", 4, -5.0, 0.03],
	&"ko_burst": [&"kill", 6, -2.0, 0.05],
	&"ko_chunk": [&"chunk", 5, -8.0, 0.12],
}
# Every group has voices of its own, so a busy fight can't cut a kill short.
const VOICES := {&"kill": 8, &"chunk": 4}
const PARTS := [Debris.Kind.ARM, Debris.Kind.BOOT, Debris.Kind.HELMET]
# A placed voice is half as loud on each side as one in the middle of the mix.
const PLACED_DB := 6.0
const DIP_DB := -9.0
const DIP_TIME := 0.42
const CAST_KEYS := [&"cast", &"spin", &"hype", &"comet", &"skip", &"buzz", &"cash", &"orbit", &"lag"]
const RATE := 22050
const SIXTEENTH := 60.0 / (112 * 4)
# Scale degrees start on the low A below D. Each bar has one bass root.
const D_MINOR := [-5, -4, -2, 0, 2, 3, 5, 7, 8, 10, 12, 14, 15, 17]
const ROOTS := [
	3, 3, 2, 0, 1, 2, 3, 3,
	5, 2, 6, 3, 1, 1, 2, 0,
	3, 0, 1, 2, 6, 5, 2, 0,
	1, 2, 5, 6, 1, 0, 3, 3,
]
# Sixteenth -> degrees above the root. Climb, fall across a gap, zigzag.
const CALLS := {
	Arena.Route.STAIRS: {1: 0, 4: 2, 7: 4, 11: 7},
	Arena.Route.CANYON: {1: 7, 5: 4, 12: 0},
	Arena.Route.SWITCHBACK: {1: 4, 3: 0, 6: 5, 10: 2, 13: 4},
}
const ANSWER := {2: 6, 6: 4, 9: 2, 13: 0}

var _voices: Array[AudioStreamPlayer] = []
var _samples: Dictionary[StringName, AudioStreamWAV] = {}
var _cursor := 0
var _step := 0
var _until := 0.0
var _guard: StringName
var _impact: StringName
var _hole := 0
var _rng := RandomNumberGenerator.new()
# The torn-off pieces the view is throwing about.
var debris: Debris
var _groups: Dictionary[StringName, Array] = {}
var _clips: Dictionary[StringName, AudioStream] = {}
var _cold: Array[StringName] = []
var _packs: Dictionary[StringName, Array] = {}
var _view := Transform2D.IDENTITY
var _kills: Array[Vector2] = []
var _flying: Array[Debris.Bit] = []
var _landed := 0.0
var _dip := 0.0


func _ready() -> void:
	for bus: String in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for group: StringName in VOICES:
		_groups[group] = []
		for i: int in VOICES[group]:
			_groups[group].append(_placed_voice())
	for cue: StringName in CUES:
		for take: int in CUES[cue][1]:
			_cold.append(StringName("%s_%d" % [cue, take + 1]))
	for i: int in 18:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_tone(&"tick", 0.06, 618, 935, 0.02)
	_tone(&"in", 0.22, 333, 960, 0)
	_tone(&"jump", 0.14, 159, 461, 0.05)
	_tone(&"cast", 0.15, 647, 121, 0.12)
	_tone(&"dash", 0.16, 308, 84, 0.42)
	_tone(&"launch", 0.29, 115, 1185, 0.16)
	_tone(&"warp", 0.25, 1390, 216, 0.03)
	_tone(&"glass", 0.17, 1207, 516, 0.64)
	_tone(&"bell", 0.33, 903, 1616, 0.02)
	_tone(&"quick", 0.25, 659, 1318, 0.01)
	_tone(&"hit", 0.16, 196, 42, 0.50)
	_dig_clip()
	_tone(&"alarm", 0.46, 294, 294, 0.01)
	_tone(&"kick", 0.20, 117, 33, 0.03)
	_tone(&"hat", 0.07, 189, 152, 0.95)
	_tone(&"bass", 0.36, 73, 73, 0)
	_tone(&"arp", 0.33, 294, 294, 0)
	for family: int in range(1, Powers.FAMILIES + 1):
		_cast_clip(family)


func _exit_tree() -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
		voice.stream = null
	for group: Array in _groups.values():
		for voice: AudioStreamPlayer2D in group:
			voice.stop()
			voice.stream = null


func _placed_voice() -> AudioStreamPlayer2D:
	var voice := AudioStreamPlayer2D.new()
	voice.bus = &"Effects"
	voice.attenuation = 0.0
	voice.panning_strength = 2.0
	add_child(voice)
	# A voice starts in its internal tick. An idle one would miss this tick's, and a browser would
	# play it silent until the next.
	voice.set_physics_process_internal(true)
	voice.finished.connect(voice.set_physics_process_internal.bind(true))
	return voice


# Browsers unpack a whole clip the first time it plays. Do that ahead of time, one clip a tick.
func _warm_up() -> void:
	if _cold:
		_clip(_cold.pop_front())


func _clip(id: StringName) -> AudioStream:
	if not _clips.has(id):
		_clips[id] = load("res://game/audio/%s.res" % id)
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(_clips[id])
	return _clips[id]


# Takes are dealt like cards, so none repeats until the rest have had a turn.
func _deal(cue: StringName) -> AudioStream:
	var takes: int = CUES[cue][1]
	var pack: Array = _packs.get_or_add(cue, [])
	if pack.size() <= 1 and takes > 1:
		# Whatever is left goes on top, so a new pack can't open with the last one's final card.
		var fresh := range(1, takes + 1).filter(func(take: int) -> bool: return take not in pack)
		for i: int in range(fresh.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var swap: int = fresh[i]
			fresh[i] = fresh[j]
			fresh[j] = swap
		pack = fresh + pack
		_packs[cue] = pack
	var take: int = pack.pop_back() if takes > 1 else 1
	return _clip(StringName("%s_%d" % [cue, take]))


## Plays a cue at a point on the 1280 x 720 screen.
func play(cue: StringName, at := CENTRE, lift := 0.0, pitch := 1.0) -> void:
	if AudioServer.is_bus_mute(0):
		return
	var plan: Array = CUES[cue]
	var group: Array = _groups[plan[0]]
	var voice: AudioStreamPlayer2D = group.pop_front()
	# Voices queue up in the order they were last used, and an idle one goes first.
	for i: int in group.size():
		if not voice.playing:
			break
		group.append(voice)
		voice = group.pop_front()
	group.append(voice)
	voice.stream = _deal(cue)
	voice.position = at
	voice.volume_db = plan[2] + lift + PLACED_DB
	voice.pitch_scale = pitch * _rng.randf_range(1.0 - plan[3], 1.0 + plan[3])
	voice.play()


func _tone(key: StringName, duration: float, high: float, low: float, grit: float) -> void:
	var n := roundi(duration * RATE)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var phase := 0.0
	for i: int in n:
		var t := i / float(RATE)
		var s := i / float(n)
		var frequency := lerpf(high, low, s)
		if key == &"quick":
			frequency = high if t < 0.045 else high * 1.5 if t < 0.09 else low
		phase += TAU * frequency / RATE
		var wave := sin(phase) * 0.7 + signf(sin(phase * 2)) * 0.16 + sin(phase * 3) * 0.14
		var env := minf(1, t * 525.0) * (1.0 - s) * (1.0 - s)
		var noise := _rng.randf_range(-1, 1)
		var sample := lerpf(wave, noise, grit) * env
		pcm.encode_s16(i * 2, roundi(clampf(sample, -1, 1) * 27900))
	_store(key, pcm)


func _dig_clip() -> void:
	# A thud inside the rock, then loose stones rattling to a stop.
	var n := roundi(0.4 * RATE)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var phase := 0.0
	var hiss := 0.0
	var stone := 0.0
	for i: int in n:
		var t := i / float(RATE)
		phase += TAU * (44 + 130 * exp(-34 * t)) / RATE
		hiss = lerpf(hiss, _rng.randf_range(-1, 1), 0.42)
		if _rng.randf() < 0.0045 * (1 - t / 0.4):
			stone = _rng.randf_range(0.4, 1.0)
		stone *= 0.987
		var crack := hiss * exp(-42 * t)
		var sample := 0.78 * sin(phase) * exp(-13 * t) + 0.8 * crack + 0.75 * hiss * stone * (1 - t / 0.4)
		pcm.encode_s16(i * 2, roundi(clampf(sample * smoothstep(0, 0.001, t), -1, 1) * 27900))
	_store(&"dig", pcm)


func _store(key: StringName, pcm: PackedByteArray) -> void:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	_samples[key] = clip


func _cast_clip(family: int) -> void:
	# Bake the articulation into one short voice, even for a volley or double note.
	var n := roundi(0.18 * RATE)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i: int in n:
		var t := i / float(RATE)
		var envelope := minf(1, t * 625) * (1.0 - smoothstep(0.15, 0.18, t))
		var sample := _cast_wave(family, t) * envelope
		pcm.encode_s16(i * 2, roundi(clampf(sample, -1, 1) * 27900))
	_store(CAST_KEYS[family], pcm)


func _cast_wave(family: int, t: float) -> float:
	var cycle := TAU * t
	match family:
		Family.SPIN:
			var rotor := sin(cycle * (26 - 45 * t))
			var phase := cycle * (710 - 850 * t) + 2.6 * rotor
			return (sin(phase) * 0.66 + sin(phase * 2.03) * 0.34) * (0.68 + 0.32 * rotor) * exp(-8 * t)
		Family.HYPE:
			var brass := cycle * (165 + 180 * t)
			return tanh(1.35 * sin(brass) + 0.58 * sin(brass * 2.01)) * (1 - exp(-160 * t)) * exp(-10 * t)
		Family.COMET:
			var arc := cycle * (350 + t * (6400 - 22000 * t))
			return (sin(arc) * 0.73 + sin(arc * 2.13) * 0.27) * exp(-9 * t)
		Family.SKIP:
			var blink := fmod(t, 0.06)
			var step := TAU * blink * (932 if t < 0.06 else 622 if t < 0.12 else 311)
			var gate := smoothstep(0, 0.002, blink) * (1 - smoothstep(0.019, 0.026, blink))
			return (sin(step) * 0.76 + sin(step * 3) * 0.24) * gate * exp(-5 * t)
		Family.BUZZ:
			var wing := cycle * 253 + 1.8 * sin(cycle * 13)
			return sin(wing + 1.45 * sin(wing * 2.01)) * exp(-13 * t)
		Family.CASH:
			var bounce := maxf(0, t - 0.064)
			var coin := (sin(cycle * 1175) * 0.65 + sin(cycle * 1832) * 0.35) * exp(-35 * t)
			return coin + sin(TAU * 784 * bounce) * smoothstep(0, 0.002, bounce) * exp(-33 * bounce) * 0.8
		Family.ORBIT:
			var pass_by := 11 * sin(cycle * 5)
			return (sin(cycle * 353 + pass_by) * 0.58 + sin(cycle * 531 - pass_by) * 0.42) * exp(-8 * t)
		Family.LAG:
			var stamp := cycle * (370 if t < 0.06 else 233)
			var denied := 1 - smoothstep(0.02, 0.026, t) + smoothstep(0.064, 0.068, t) * (1 - smoothstep(0.09, 0.16, t))
			return (sin(stamp) * 0.58 + sin(stamp * 1.065) * 0.32) * denied
	push_error("Missing cast sound for family %d" % family)
	return 0.0


func sound(key: StringName, db := -14.0, pitch := 1.0, bus := &"Effects") -> void:
	if AudioServer.is_bus_mute(0):
		return
	var voice := _voices[_cursor]
	_cursor = (_cursor + 1) % _voices.size()
	voice.stream = _samples[key]
	voice.bus = bus
	voice.pitch_scale = pitch
	voice.volume_db = db
	voice.play()


func event(kind: StringName, _actor: int, _target: int, at: Vector2, value: int) -> void:
	match kind:
		&"jump", &"flip", &"kick": sound(&"jump", -22, 1.35 if kind == &"kick" else 1.0)
		&"pickup": sound(&"in", -13, 0.83 + Powers.family(value) * 0.07)
		&"ammo": sound(&"quick", -17, 0.92)
		&"return": sound(&"in", -16, 1.23)
		&"world": sound(&"bell", -12, 0.72 if value else 0.48)
		&"move": sound(&"in", -19, 0.8)
		&"point": sound(&"tick", -15, 1.45 if value % 2 else 1.22)
		&"carry": sound(&"quick", -12, 0.86)
		&"drop": sound(&"warp", -14, 0.64)
		&"cast": sound(CAST_KEYS[Powers.family(value)], -21, 0.74 if value == 0 else 1.0)
		&"dash": sound(&"dash", -16)
		&"launch": sound(&"launch", -15)
		&"warp": sound(&"warp", -17)
		&"absorb", &"perfect":
			if _guard != &"perfect":
				_guard = kind
		&"catch": sound(&"tick", -18, 1.46)
		&"dig": _hole = maxi(_hole, value)
		&"glass": sound(&"glass", -16)
		&"hit": _impact = kind
		&"ko": _kills.append(at)
		&"map": _flying.clear()
		&"warning": sound(&"alarm", -12)
		&"teeth": sound(&"tick", -17, 0.58)
		&"go": sound(&"in", -11, 0.68)
		&"result":
			# Leave space for the KO, then start the next district on a downbeat.
			_step = (ceili(_step / 16.0) % ROOTS.size()) * 16
			_until = 0.0
		&"done":
			for pitch: float in [0.50, 0.75, 1.0]:
				sound(&"bell", -13, pitch)


# Everyone who dies on the same tick shares one blow, and each bursts where they stood.
func _kill() -> void:
	var crowd := log(_kills.size()) / log(2)
	play(&"ko_blow", CENTRE, crowd)
	for at: Vector2 in _kills:
		play(&"ko_burst", _view * at, -2.0 * crowd)
	_dip = DIP_TIME
	_kills.clear()
	if debris:
		for bit: Debris.Bit in debris.bits:
			if bit.kind in PARTS and not bit.bounced and bit not in _flying:
				_flying.append(bit)


# A torn-off piece slaps down where the view shows it land.
func _land(dt: float) -> void:
	_landed -= dt
	for i: int in range(_flying.size() - 1, -1, -1):
		var bit := _flying[i]
		if bit.bounced and _landed <= 0:
			_landed = 0.05
			var weight := clampf(absf(bit.velocity.y) / 330.0, 0.25, 1.0)
			play(&"ko_chunk", _view * bit.pos, linear_to_db(weight), 0.86 if bit.kind == Debris.Kind.HELMET else 1.0)
		if bit.bounced or bit.life <= 0:
			_flying.remove_at(i)


func tick(dt: float, series: Series) -> void:
	_view = series.arena.view if series else Transform2D.IDENTITY
	_warm_up()
	_land(dt)
	if _kills:
		_kill()
		_impact = &""
	_dip = maxf(0.0, _dip - dt)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), DIP_DB * smoothstep(0.0, 0.5, _dip / DIP_TIME))
	# Synchronized impacts share a cue instead of summing identical waveforms.
	if _guard == &"perfect":
		sound(&"quick", -10)
	elif _guard == &"absorb":
		sound(&"bell", -13, 1.14)
		sound(&"bell", -15, 1.7)
	if _impact:
		sound(&"hit", -10, _rng.randf_range(0.91, 1.08))
	if _hole:
		sound(&"dig", -13, clampf(28.0 / _hole, 0.55, 1.1))
	_guard = &""
	_impact = &""
	_hole = 0
	if series and series.phase in [Series.Phase.RESULT, Series.Phase.DONE]:
		return
	_until -= dt
	if _until > 0:
		return
	_until += SIXTEENTH
	var route := series.arena.route if series else Arena.Route.STAIRS
	_music(route, -24 if series and series.phase == Series.Phase.PLAY else -27)
	_step = (_step + 1) % (16 * ROOTS.size())


func _music(route: Arena.Route, level: int) -> void:
	var bar := _step >> 4
	var beat := _step % 16
	if bar % 8 == 7 and beat >= 8:
		return
	var root: int = ROOTS[bar]
	var breakdown := bar >= 16 and bar < 20
	var driving := (bar >= 8 and bar < 16) or (bar >= 24 and bar < 30)
	if not breakdown:
		if beat % 8 == 0 or (driving and beat % 8 == 4):
			sound(&"kick", level + 4, 1.0, &"Music")
		if beat % 4 == 2:
			sound(&"hat", level - 7, 1.0, &"Music")
	if beat == 0 or (breakdown and beat == 10) or (not breakdown and beat in [3, 6, 11, 14]):
		var bass: int = D_MINOR[root + 4 if beat == 11 else root]
		sound(&"bass", level, pow(2, bass / 12.0), &"Music")
	if bar % 4 == 3:
		return
	var phrase: Dictionary = ANSWER if bar % 4 == 1 else CALLS[route]
	if phrase.has(beat):
		var note: int = D_MINOR[root + phrase[beat]]
		sound(&"arp", level - 6, pow(2, note / 12.0), &"Music")
