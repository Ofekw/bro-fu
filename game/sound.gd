extends Node

const Powers = preload("res://game/powers.gd")
const RATE := 22050
const ROOTS := [0, -3, 5, 2]
const ARP := [0, 7, 12, 15, 19, 12, 7, 10]

var _voices: Array[AudioStreamPlayer] = []
var _samples: Dictionary[StringName, AudioStreamWAV] = {}
var _cursor := 0
var _beat := 0
var _until := 0.0
var _guard: StringName
var _impact: StringName
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for i: int in 18:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_tone(&"tick", 0.06, 618, 935, 0.02)
	_tone(&"in", 0.22, 333, 960, 0)
	_tone(&"jump", 0.14, 159, 461, 0.05)
	_tone(&"cast", 0.15, 647, 121, 0.12)
	_tone(&"dash", 0.16, 308, 84, 0.42)
	_tone(&"glass", 0.17, 1207, 516, 0.64)
	_tone(&"bell", 0.33, 903, 1616, 0.02)
	_tone(&"quick", 0.25, 659, 1318, 0.01)
	_tone(&"hit", 0.16, 196, 42, 0.50)
	_tone(&"stamp", 0.39, 142, 26, 0.42)
	_tone(&"alarm", 0.46, 294, 294, 0.01)
	_tone(&"kick", 0.20, 117, 33, 0.03)
	_tone(&"hat", 0.07, 189, 152, 0.95)
	_tone(&"bass", 0.36, 73, 73, 0)
	_tone(&"arp", 0.33, 294, 294, 0)


func _exit_tree() -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
		voice.stream = null


func _tone(key: StringName, duration: float, high: float, low: float, grit: float) -> void:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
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
		if key == &"stamp" and t > 0.095:
			# The punch clock's second, spring-loaded clack.
			sample += (sin(t * 1367) * 0.6 + noise * 0.4) * exp((0.095 - t) * 34)
		pcm.encode_s16(i * 2, roundi(clampf(sample, -1, 1) * 27900))
	clip.data = pcm
	_samples[key] = clip


func sound(key: StringName, db := -14.0, pitch := 1.0) -> void:
	if AudioServer.is_bus_mute(0):
		return
	var voice := _voices[_cursor]
	_cursor = (_cursor + 1) % _voices.size()
	voice.stream = _samples[key]
	voice.pitch_scale = pitch
	voice.volume_db = db
	voice.play()


func event(kind: StringName, _actor: int, _target: int, _at: Vector2, value: int) -> void:
	match kind:
		&"jump", &"flip", &"kick": sound(&"jump", -22, 1.35 if kind == &"kick" else 1.0)
		&"pickup": sound(&"in", -13, 0.83 + Powers.family(value) * 0.07)
		&"cast": sound(&"cast", -21, 0.74 + Powers.family(value) * 0.112)
		&"dash": sound(&"dash", -16)
		&"absorb", &"perfect":
			if _guard != &"perfect":
				_guard = kind
		&"catch": sound(&"tick", -18, 1.46)
		&"glass": sound(&"glass", -16)
		&"hit", &"ko":
			if _impact != &"ko":
				_impact = kind
		&"warning": sound(&"alarm", -12)
		&"go": sound(&"in", -11, 0.68)
		&"done":
			for pitch: float in [0.50, 0.75, 1.0]:
				sound(&"bell", -13, pitch)


func tick(dt: float, playing: bool) -> void:
	# Synchronized impacts share a cue instead of summing identical waveforms.
	if _guard == &"perfect":
		sound(&"quick", -10)
	elif _guard == &"absorb":
		sound(&"bell", -13, 1.14)
		sound(&"bell", -15, 1.7)
	if _impact == &"ko":
		sound(&"stamp", -8)
	elif _impact == &"hit":
		sound(&"hit", -10, _rng.randf_range(0.91, 1.08))
	_guard = &""
	_impact = &""
	_until -= dt
	if _until > 0:
		return
	_until += 0.13393
	var root: int = ROOTS[(_beat >> 4) % 4]
	var level := -24 if playing else -27
	if _beat % 4 == 0:
		sound(&"kick", level + 4)
	if _beat % 4 == 2:
		sound(&"hat", level - 7)
	if _beat % 8 in [0, 3, 6]:
		sound(&"bass", level, pow(2, root / 12.0))
	if _beat % 2 and _beat % 32 < 26:
		var note: int = ARP[(_beat >> 1) % 8]
		sound(&"arp", level - 8, pow(2, (root + note) / 12.0))
	_beat = (_beat + 1) % 64
