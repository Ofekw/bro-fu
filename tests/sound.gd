extends SceneTree
# Sound only exists when there's a screen, so the other suites never load it. This one plays whole matches
# through it without a screen: every name needs its clip, nothing may break, and no match may come out
# differently for being heard.

const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Sound = preload("res://game/sound.gd")
const STEP := 1.0 / 60
const LONGEST := 150 * 60

var failures := 0


# A script error doesn't stop Godot, so without this a broken sound would still pass.
class Errors extends Logger:
	var last := ""

	func _log_error(_function: String, file: String, line: int, code: String, why: String, _notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_SCRIPT:
			last = "%s:%d %s %s" % [file, line, code, why]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors := Errors.new()
	OS.add_logger(errors)
	_clips()
	_crowds()
	_menus()
	for mode: Series.Mode in Series.Mode.values():
		if _match(mode, true) != _match(mode, false):
			_fail("%s came out differently with the sound on" % Series.MODE_NAMES[mode])
	if errors.last:
		_fail(errors.last)
	OS.remove_logger(errors)
	if not failures:
		print("Every suit, world and match has its sounds")
	quit(failures)


func _sound() -> Sound:
	var sound := Sound.new()
	root.add_child(sound)
	return sound


func _clips() -> void:
	var sound := _sound()
	var wanted: Array[String] = []
	for family: int in Powers.Family.values():
		for kind: String in ["shot", "how", "suit"] if family else ["shot", "how"]:
			wanted.append("%s_%s" % [kind, Powers.Family.find_key(family)])
	for effect: String in Powers.Effect:
		wanted.append("tag_" + effect)
	for world: int in Rules.World.values():
		if world:
			for kind: String in ["omen", "world"]:
				wanted.append("%s_%s" % [kind, Rules.World.find_key(world)])
	for mode: int in [Series.Mode.DESK, Series.Mode.RUN, Series.Mode.PAY]:
		wanted.append("point_%s" % Series.Mode.find_key(mode))
	for animal: String in Sound.ANIMALS:
		wanted.append_array(["win_" + animal, "call_" + animal])
	var cues: Array = sound.get(&"_takes").keys()
	for name: String in wanted:
		if StringName(name.to_lower()) not in cues:
			_fail("Nothing to play for " + name)
	for kind: StringName in Sound.MIX:
		if not cues.any(func(cue: String) -> bool: return cue == kind or cue.begins_with(kind + "_")):
			_fail("MIX has a line for %s, which has no clips" % kind)
	for cue: String in cues:
		if not Sound.MIX.has(StringName(cue)) and not Sound.MIX.has(StringName(cue.get_slice("_", 0))):
			_fail("MIX has no line for " + cue)
	sound.free()


# Four identical impacts on a tick are one sound, or they'd pile up and clip.
func _crowds() -> void:
	var sound := _sound()
	for i: int in 4:
		sound.event(&"absorb", i, 0, Vector2(300 + 200 * i, 400), 0)
	sound.tick(STEP, null)
	var busy: Array = sound.get(&"_groups")[&"guard"].filter(func(voice: AudioStreamPlayer2D) -> bool: return voice.playing)
	if busy.size() != 1 or not is_equal_approx(busy[0].position.x, 600):
		_fail("Four blocks at once must share one voice in the middle of them, not %d" % busy.size())
	sound.free()


# Every press in a menu and every side that sits down has something to play. A missing clip is a script error.
func _menus() -> void:
	var sound := _sound()
	for press: Controls.Cue in Controls.Cue.values():
		sound.menu(press)
		sound.tick(STEP, null)
	for side: int in Sound.ANIMALS.size():
		sound.greet(side)
	sound.tick(STEP, null)
	sound.free()


# Four CPUs play until somebody wins, by every rule there is. Returns everything that happened.
func _match(mode: Series.Mode, heard: bool) -> Array:
	var inputs := Controls.new()
	var brains: Array[Cpu] = []
	for i: int in 4:
		inputs.seats[i].assign(Controls.CPU)
		brains.append(Cpu.new(108, i))
	var rules := Rules.new()
	rules.seconds = 15
	rules.heads_up = true
	rules.shield = true
	rules.fists = true
	rules.boots = true
	rules.hop_home = true
	rules.pinata = true
	var game := Series.new(inputs, 108, mode, rules)
	var story := []
	game.event.connect(func(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void: story.append([kind, actor, target, at, value]))
	var sound: Sound
	if heard:
		sound = _sound()
		game.event.connect(sound.event)
	for tick: int in LONGEST:
		if game.phase == Series.Phase.PLAY:
			for body: Fighter in game.fighters:
				if body.hp > 0 or body.head:
					brains[body.id].drive(STEP, game, body, inputs.seats[body.id])
		game.step(STEP)
		inputs.end_tick()
		if sound:
			sound.tick(STEP, game)
		if game.phase == Series.Phase.DONE:
			break
	if sound:
		for i: int in 180:
			sound.tick(STEP, game)
		sound.free()
	return story


func _fail(why: String) -> void:
	failures += 1
	push_error(why)
