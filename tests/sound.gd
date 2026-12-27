extends SceneTree
# Sound only exists when there's a screen, so the other suites never load it. This one plays whole matches
# through it without a screen: every name needs its clip, nothing may break, and no match may come out
# differently for being heard.

const Arena = preload("res://game/arena.gd")
const Bindings = preload("res://game/bindings.gd")
const Choice = preload("res://game/ui/choice.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Moves = preload("res://game/ui/moves.gd")
const Music = preload("res://game/audio/music.gd")
const Perks = preload("res://game/perks.gd")
const Podium = preload("res://game/ui/podium.gd")
const Powers = preload("res://game/powers.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Rules = preload("res://game/rules.gd")
const Rumble = preload("res://game/rumble.gd")
const Series = preload("res://game/series.gd")
const Sound = preload("res://game/sound.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")
const STEP := 1.0 / 60
const LONGEST := 150 * 60

var failures := 0


# A script error doesn't stop Godot, so without this a broken sound would still pass.
class Errors extends Logger:
	var last := ""

	func _log_error(_function: String, file: String, line: int, code: String, why: String, _notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_SCRIPT:
			last = "%s:%d %s %s" % [file, line, code, why]


# Writes down what it plays, on which tick, how high and how much louder than usual.
class Ears extends "res://game/sound.gd":
	var now := 0
	var told := {}
	var pitches := {}
	var lifts := {}

	func play(cue: StringName, at := CENTRE, lift := 0.0, pitch := 1.0) -> AudioStreamPlayer2D:
		if cue:
			told.get_or_add(cue, []).append(now)
			pitches.get_or_add(cue, []).append(pitch)
			lifts.get_or_add(cue, []).append(lift)
		return super(cue, at, lift, pitch)

	func when(cue: StringName) -> Array:
		return told.get(cue, [])


# Two people with swords on an empty floor, this far apart, and what there is to hear of them. The first one carries these.
class Duel:
	var game: Series
	var ears := Ears.new()

	func _init(root: Node, apart: float, kit: Array = [], mode := Series.Mode.LAST) -> void:
		var inputs := Controls.new()
		for i: int in 2:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.swords = true
		rules.disarms = false
		game = Series.new(inputs, 57, mode, rules)
		game.perks._to_come = 0 # No prizes.
		var arena := Stage.room(game.arena)
		Stage.rock(arena, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
		game.swords.clear()
		for i: int in 2:
			var body := Fighter.new(i, game.side_of(i), Stage.MIDDLE + Vector2((i - 0.5) * apart, 0), arena)
			game.fighters[i] = body
			game.swords.append(body.sword)
		for perk: int in kit:
			game.perks.give(0, perk)
		game.phase = Series.Phase.PLAY
		root.add_child(ears)
		ears.tick(STEP, game)
		game.event.connect(ears.event)

	func run(ticks: int) -> void:
		for i: int in ticks:
			ears.now += 1
			game.step(STEP)
			game.controls.end_tick()
			ears.tick(STEP, game)

	# Keep somebody up here.
	func hold(id: int, at: Vector2) -> void:
		game.fighters[id].center_on(at)
		game.fighters[id].velocity = Vector2.ZERO
		game.fighters[id].ground = null

	# At the other one.
	func press(id: int, bit: int) -> void:
		var seat: Controls.Seat = game.controls.seats[id]
		seat.aim = game.arena.delta(game.fighters[id].center(), game.fighters[1 - id].center()).normalized()
		seat.button(bit, true)
		seat.button(bit, false)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors := Errors.new()
	OS.add_logger(errors)
	_clips()
	_crowds()
	_landings()
	_warnings()
	_tilts()
	_digs()
	_rocks()
	_roofs()
	_dives()
	_dashes()
	_arms()
	_bro_fu()
	_fists()
	_clash()
	_blade()
	_calls()
	_cuts()
	_boops()
	_pits()
	_calm()
	_words()
	_noon()
	_perks()
	_fuses()
	_golden()
	_corked()
	_parachutes()
	_tennis()
	_grunts()
	_dynamite()
	_zombies()
	_moles()
	_gold()
	_rollers()
	_torches()
	_switch()
	_bets()
	_balloon()
	_patterns()
	_menus()
	_guide()
	_stones()
	_results()
	_volumes()
	_songs()
	_soundtrack()
	_slow()
	_rumbles()
	for mode: Series.Mode in Series.Mode.values():
		if _match(mode, true) != _match(mode, false):
			_fail("%s came out differently with the sound on" % Series.MODE_NAMES[mode])
	Bindings.swords = true # So it's bros who fight.
	for mode: Series.Mode in Rules.modes(true):
		if _match(mode, true, true) != _match(mode, false, true):
			_fail("%s came out differently with swords and the sound on" % Series.MODE_NAMES[mode])
	Bindings.swords = false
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
	wanted.append_array(["turned_tilt", "stand_tilt", "stood_tilt", "tock_high", "tock_low"])
	for mode: int in [Series.Mode.DESK, Series.Mode.RUN, Series.Mode.PAY]:
		wanted.append("point_%s" % Series.Mode.find_key(mode))
	for animal: String in Sound.ANIMALS:
		wanted.append_array(["win_" + animal, "call_" + animal])
	for side: int in 2:
		for kind: String in ["offer", "answer", "snub"]:
			wanted.append("%s_%s" % [kind, Sound.ANIMALS[side]])
		for kind: String in ["rise", "rear", "pounce", "fling"]:
			wanted.append("%s_%s" % [kind, Sound.ANIMALS[side]])
	for how: String in ["punch", "stomp", "spikes", "walls", "rock", "beam", "rally", "match", "blast", "bite", "undead", "gold", "roll"]:
		wanted.append("how_" + how)
	wanted.append_array(["crash_small", "pop_lost"])
	for perk: String in Perks.Perk:
		wanted.append("perk_" + perk)
	for blade: String in Sound.BLADES:
		for kind: String in ["slash", "fly", "stick", "here", "ping", "fetch", "lost", "come", "palm"]:
			wanted.append("%s_%s" % [kind, blade])
	wanted.append_array(["slash_gold", "fly_gold", "stick_gold", "here_gold", "lost_gold", "take_gold", "come_gold", "palm_gold"])
	for bro: Dictionary in Roster.LIST:
		for about: String in ["ko", "two", "three", "robbed", "win"] if bro.has("voice") else []:
			wanted.append("says_%s_%s" % [bro.voice, about])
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
	# A way to die that hasn't got a sound yet is still a knockout.
	var inputs := Controls.new()
	for i: int in 2:
		inputs.seats[i].assign(i)
	var game := Series.new(inputs, 5, Series.Mode.SLAYER)
	game.how = &"boredom"
	sound.tick(STEP, game)
	sound.event(&"ko", 0, 1, Vector2(640, 400), 0)
	for i: int in 60:
		sound.tick(STEP, game)
	if not _heard(sound, &"kill") or _heard(sound, &"how"):
		_fail("Someone who dies in a new way goes with %s and %s" % [_heard(sound, &"kill"), _heard(sound, &"how")])
	sound.free()


# Four identical impacts on a tick are one sound, or they'd pile up and clip. They make room if someone dies.
func _crowds() -> void:
	var levels: Array[float] = []
	for dead: bool in [false, true]:
		var sound := _sound()
		for i: int in 4:
			sound.event(&"absorb", i, 0, Vector2(300 + 200 * i, 400), 0)
		if dead:
			sound.event(&"ko", 0, 1, Vector2(640, 400), 0)
		sound.tick(STEP, null)
		var busy: Array = sound.get(&"_groups")[&"guard"].filter(func(voice: AudioStreamPlayer2D) -> bool: return voice.playing)
		if busy.size() != 1 or not is_equal_approx(busy[0].position.x, 600):
			_fail("Four blocks at once must share one voice in the middle of them, not %d" % busy.size())
		levels.append(busy[0].volume_db)
		sound.free()
	if not is_equal_approx(levels[1] - levels[0], Sound.STEP_BACK_DB):
		_fail("Blocks at %s dB don't step back for a kill, they're at %s" % levels)
	# So are two people who die a few ticks apart, and each still bursts.
	for apart: int in [0, 1, 5, 6]:
		var sound := _sound()
		for i: int in 2:
			sound.event(&"ko", 0, i + 1, Vector2(300 + 600 * i, 400), 0)
			for t: int in apart:
				sound.tick(STEP, null)
		sound.tick(STEP, null)
		var heard := _heard(sound, &"kill")
		if heard.count("ko_burst") != 2 or heard.count("ko_blow") != (2 if apart > 5 else 1):
			_fail("Two knockouts %d ticks apart sound like %s" % [apart, heard])
		sound.free()
	# With every voice busy, whatever has been going the longest makes way for the next.
	var full := _sound()
	var voices: Array = full.get(&"_groups")[&"how"]
	for i: int in voices.size() + 1:
		full.play(&"how_temp", Vector2(i, 0))
	if voices[0].position.x != 1:
		_fail("The newest sound is cut off for the next one, and the oldest goes on")
	full.free()
	# These have to stop one by one, so two on a tick are two sounds. The same clip twice would peak twice as high.
	for kind: StringName in [&"windup", &"dive", &"coil"]:
		var sound := _sound()
		for i: int in 2:
			sound.event(kind, i, -1, Vector2(640, 400), 0)
		var pair: Array = sound.get(&"_groups")[Sound.MIX[kind][0]].slice(-2)
		if pair[0].stream == pair[1].stream:
			_fail("Two of %s on one tick play the same clip" % kind)
		sound.free()
	# A punch and a stomp that land together are as loud as either of them alone.
	levels.clear()
	for blows: Array in [[&"stomp"], [&"stomp", &"punch"]]:
		var sound := _sound()
		for i: int in blows.size():
			sound.event(blows[i], i, -1, Vector2(300 + 600 * i, 400), 0)
		sound.tick(STEP, null)
		for voice: AudioStreamPlayer2D in sound.get(&"_groups")[&"fist"]:
			if voice.playing and is_equal_approx(voice.position.x, 300):
				levels.append(voice.volume_db)
		sound.free()
	if levels.size() != 2 or not is_equal_approx(levels[0] - levels[1], Sound.MAKE_ROOM[&"fist"]):
		_fail("A stomp doesn't make room for a punch, it plays at %s" % [levels])
	# A big rock that breaks up right after another one makes room for it. One that comes later has it all to itself.
	var rocks := _sound()
	levels.clear()
	for gap: int in [0, 10, 30]:
		for i: int in gap:
			rocks.tick(STEP, null)
		rocks.event(&"crash", -1, -1, Vector2(640, 400), 200)
		levels.append(rocks.get(&"_queue")[-1].lift)
	if not is_equal_approx(levels[1] - levels[0], Sound.CRASH_DB) or not is_equal_approx(levels[2], levels[0]):
		_fail("Three big rocks in a row break up at %s" % [levels])
	rocks.free()


# A piece of someone that lands hard splats, one that only drops smacks and a head knocks. Right after the blow only a
# head is heard, and pieces that land together are one sound.
func _landings() -> void:
	const AT := Vector2(640, 400)
	for landing: Array in [
		[0, 900.0, true, []], [4, 900.0, false, []], [4, 300.0, true, ["ko_head"]],
		[20, 900.0, false, ["ko_chunk"]], [20, 300.0, false, ["ko_scrap"]],
	]:
		var sound := _sound()
		sound.event(&"ko", 0, 1, AT, 0)
		for i: int in landing[0]:
			sound.tick(STEP, null)
		for head: bool in [landing[2], false]:
			sound.slap(AT, landing[1], head)
		var heard := _heard(sound, &"chunk")
		if heard != landing[3]:
			_fail("What lands %d ticks after a knockout sounds like %s, not %s" % [landing[0], heard, landing[3]])
		sound.free()


# The cues playing in a group.
func _heard(sound: Sound, group: StringName) -> Array:
	return sound.get(&"_groups")[group].filter(func(voice: AudioStreamPlayer2D) -> bool: return voice.playing).map(
		func(voice: AudioStreamPlayer2D) -> String: return voice.stream.resource_path.get_file().rsplit("_", true, 1)[0])


# While the spikes or another world are on their way, what's playing, what starts and the music all step back
# once, however many warnings there are, and come back when it's over.
func _warnings() -> void:
	for kind: StringName in [&"teeth", &"omen"]:
		var sound := _sound()
		var before := _levels(sound)
		var playing: AudioStreamPlayer2D = sound.get(&"_groups")[&"guard"][-1]
		for i: int in 2:
			sound.event(kind, -1, -1, Vector2.ZERO, Rules.World.HEAVY)
		var during := _levels(sound)
		var hushed := playing.volume_db
		for i: int in ceili(Sound.HUSH / STEP):
			sound.tick(STEP, null)
		var after := _levels(sound)
		if not (during - before).is_equal_approx(Vector2.ONE * Music.HUSH_DB) or not is_equal_approx(hushed - before.x, Music.HUSH_DB):
			_fail("A block and the music at %s dB go to %s for %s, and a block that was playing to %s" % [before, during, kind, hushed])
		if not after.is_equal_approx(before):
			_fail("A block and the music at %s dB come back from %s at %s" % [before, kind, after])
		sound.free()


# The canyon falls onto its back, and the song runs down with it until it hits the ground. That's the first beat of a
# phrase, and so is when it stands again. In between the band plays on under the rock, from the second bar on. What's left
# of the turn after that changes nothing, but then everyone drops after the canyon, one by one.
func _tilts() -> void:
	var inputs := Controls.new()
	for i: int in 4:
		inputs.seats[i].assign(i)
	var rules := Rules.new()
	rules.restless = false
	var game := Series.new(inputs, 108, Series.Mode.LAST, rules)
	var ears := Ears.new()
	root.add_child(ears)
	game.event.connect(ears.event)
	var music: Node = ears.get(&"_music")
	# Moves on by a tick and returns how loud the calm layer, the band and the one from under the rock are.
	var run := func() -> Vector3:
		ears.now += 1
		game.step(STEP)
		inputs.end_tick()
		ears.tick(STEP, game)
		var voices: Array = music.get(&"_sets")[music.get(&"_live")]
		return Vector3(voices[0].volume_linear, voices[1].volume_linear, voices[3].volume_linear)
	while game.phase == Series.Phase.READY or music.get(&"_beat") < 2.5:
		run.call()
	for there: bool in [true, false]:
		if there:
			game._change_world(Rules.World.TILT, game.fighters[0])
		else:
			game.arena.world_left = Series.HEADS_UP + STEP * 1.5
			while not game.arena.turn:
				run.call()
		var first := &"world_tilt" if there else &"stand_tilt"
		var last := &"turned_tilt" if there else &"stood_tilt"
		var speeds: Array[float] = []
		var band := Vector2(float(not there), 0.0)
		var heard := Vector3.ZERO
		var before := Vector3.ZERO
		while game.arena.turn and not ears.when(last):
			before = heard
			heard = run.call()
			speeds.append(music.get(&"_speed"))
		var beat := wrapf(music.get(&"_beat"), -Music.PHRASE / 2.0, Music.PHRASE / 2.0)
		if before != Vector3.ZERO or heard.x == 0.0 or absf(beat) > 0.05 or Vector2(heard.y, heard.z) != band:
			_fail("When the canyon %s, the song goes from %s to %s on beat %.2f" % ["lands" if there else "stands", before, heard, beat])
		var slowest: float = speeds.min()
		if slowest > 0.3 if there else slowest < 1.0:
			_fail("While the canyon %s, the song slows down to %.2f" % ["falls" if there else "gets up", slowest])
		if speeds[-1] != 1.0:
			_fail("The song goes on at %.2f after a fall" % speeds[-1])
		# The landing has the first beat to itself.
		var room := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")) - Music.LEVEL
		if not is_equal_approx(room, Music.DIP_DB if there else 0.0):
			_fail("The song makes %.1f dB of room when the canyon %s" % [room, "lands" if there else "stands"])
		var wait := roundi(Arena.FALL_TIME * (Arena.SLAM if there else Arena.STANDS) / STEP)
		if ears.when(first).size() != 1 or ears.when(last) != [ears.now] or absi(ears.now - ears.when(first)[0] - wait) > 1:
			_fail("The canyon %s with %s" % ["falls" if there else "gets up", ears.told])
		var over := 0
		for i: int in 150:
			var now: Vector3 = run.call()
			var bar := fmod(music.get(&"_beat"), Music.PHRASE) - 4.0
			if absf(bar) < 0.1:
				continue
			band.y = float(there and bar > 0.0)
			if game.arena.turn:
				over = ears.now + 1
			elif ears.now == over and not there:
				ears.event(&"land", 0, -1, Vector2(640, 400), 0) # That's only somebody who jumped.
			if now.x == 0.0 or Vector2(now.y, now.z) != band or music.get(&"_speed") != 1.0:
				_fail("%d ticks after the canyon %s, the song is at %s and %.2f" % [i + 1, "lands" if there else "stands", now, music.get(&"_speed")])
				break
		if ears.when(last).size() != 1:
			_fail("The canyon %s more than once, on ticks %s" % ["lands" if there else "stands", ears.when(last)])
		var drops: Array = ears.when(&"plop")
		if drops.size() != 4 or drops[0] <= over and there or drops[-1] - drops[0] < 6 or drops[-1] - drops[0] > 9:
			_fail("After the canyon has fallen by tick %d, everyone drops on ticks %s" % [over, drops])
	if ears.when(&"omen_tilt").size() != 1 or ears.when(&"stand_tilt")[0] - ears.when(&"omen_tilt")[0] != roundi(Series.HEADS_UP / STEP):
		_fail("The canyon warns that it's about to get up on tick %s, and does on %s" % [ears.when(&"omen_tilt"), ears.when(&"stand_tilt")])
	ears.free()


# A band under the rock digs itself out for the last two, together with the closing layer. They wait for the beat that
# ends the dip after a kill, and for their third bar. A pause doesn't bury them again.
func _digs() -> void:
	var soft := db_to_linear(Music.CLOSE_DB)
	for story: Array in [[2.0, 8.0], [9.3, 10.0], [11.8, 13.0]]: # The beat of the kill and the one they're back on.
		var inputs := Controls.new()
		for i: int in 3:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.restless = false
		rules.tilt = Rules.Tilt.ALWAYS
		var game := Series.new(inputs, 108, Series.Mode.LAST, rules)
		var sound := _sound()
		game.event.connect(sound.event)
		var music: Node = sound.get(&"_music")
		music.set(&"_fell", true) # So did the map before this one.
		# Moves on by a tick and returns how loud the band, the closing layer and what's under the rock are.
		var run := func(paused: bool) -> Vector3:
			if not paused:
				game.step(STEP)
				inputs.end_tick()
			sound.tick(STEP, game, paused)
			var voices: Array = music.get(&"_sets")[music.get(&"_live")]
			return Vector3(voices[1].volume_linear, voices[2].volume_linear, voices[3].volume_linear)
		while game.phase == Series.Phase.READY:
			run.call(false)
		while music.get(&"_beat") < story[0]:
			var heard: Vector3 = run.call(false)
			if heard != Vector3(0, 0, 1):
				_fail("On beat %.2f of a map that lies on its back, the band is at %s" % [music.get(&"_beat"), heard])
				break
		game.fighters[2].hp = 0
		sound.event(&"ko", 0, 2, Vector2(640, 400), 0)
		while music.get(&"_beat") < 14.0:
			var heard: Vector3 = run.call(false)
			var late: float = music.get(&"_beat") - story[1]
			if not is_equal_approx(heard.y, minf(heard.x, soft)) or heard.x > 0.0 and late < -0.1 or heard.x < 1.0 and late > 0.1 or heard.z > 0.0 and late > -0.1:
				_fail("With two left on beat %.1f, the band is at %s on beat %.2f" % [story[0], heard, music.get(&"_beat")])
				break
		for i: int in 20:
			run.call(true)
		var after := Vector3.ZERO
		for i: int in 60:
			after = run.call(false)
			if after.z > 0.0:
				break
		if not after.is_equal_approx(Vector3(1, soft, 0)):
			_fail("A pause leaves a band that had dug itself out at %s" % after)
		sound.free()


# How loud a new block and the music are.
func _levels(sound: Sound) -> Vector2:
	sound.event(&"absorb", 0, 0, Vector2(640, 400), 0)
	sound.tick(STEP, null)
	return Vector2(sound.get(&"_groups")[&"guard"][-1].volume_db, AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")))


# A loose rock shakes until it drops, however long that is, so nobody walks under one that has gone quiet. Whoever is
# right under it feels it too, and nobody else.
func _rocks() -> void:
	var inputs := Controls.new()
	for i: int in 2:
		inputs.seats[i].assign(i)
	var game := Series.new(inputs, 91, Series.Mode.SLAYER)
	var arena := Stage.clear(game.arena)
	Stage.rock(arena, Vector2(0, Stage.FLOOR), Vector2(1280, Stage.FLOOR + 24))
	Stage.rock(arena, Vector2(480, 400), Vector2(800, 440), Stage.Ground.DIRT)
	arena.ground.settle()
	game.fighters = [Fighter.new(0, 0, Vector2(808, Stage.FLOOR), arena), Fighter.new(1, 1, Vector2(764, Stage.FLOOR), arena)]
	game.phase = Series.Phase.PLAY
	var rumble := Rumble.new(inputs)
	var felt := {}
	rumble.shake = func(pad: int, _heavy: float, _light: float, _seconds: float) -> void: felt[pad] = true
	rumble.series = game
	game.event.connect(rumble.event)
	arena.dig(Vector2(700, 420), 30, Stage.Ground.YIELD, -1)
	game.step(STEP)
	rumble.tick(STEP)
	if arena.boulders.size() != 1 or felt.keys() != [1]:
		_fail("%d pieces came loose over P2, and pads %s shook" % [arena.boulders.size(), felt.keys()])
		return
	for holds: float in [0.4, 0.55, 0.8]:
		var sound := _sound()
		sound.tick(STEP, game)
		game.boulder = arena.boulders[0]
		game.boulder.warning = holds
		sound.event(&"loose", 0, -1, Vector2(640, 400), 45)
		game.boulder = null
		sound.tick(STEP, game)
		var voice: AudioStreamPlayer2D = sound.get(&"_groups")[&"hazard"][-1]
		var heard := voice.stream.get_length() / voice.pitch_scale if voice.playing else 0.0
		if absf(heard - holds) > STEP:
			_fail("A rock shakes for %f s and sounds for %f s" % [holds, heard])
		sound.free()


# A roof cracks when it takes its first hit. If that cuts a piece off as well, only the piece can be heard, because someone
# may be under it.
func _roofs() -> void:
	for hit: Array in [[Vector2(640, 436), 21.0, ["split"]], [Vector2(700, 420), 30.0, ["loose"]]]:
		var inputs := Controls.new()
		inputs.seats[0].assign(0)
		var game := Series.new(inputs, 91, Series.Mode.SLAYER)
		var arena := Stage.room(game.arena)
		Stage.rock(arena, Vector2(480, 400), Vector2(800, 440), Stage.Ground.DIRT)
		arena.ground.settle()
		game.fighters = [Fighter.new(0, 0, Vector2(100, Stage.FLOOR), arena)]
		game.phase = Series.Phase.PLAY
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		arena.dig(hit[0], hit[1], Stage.Ground.YIELD, 0)
		for i: int in 6:
			game.step(STEP)
			sound.tick(STEP, game)
		if _heard(sound, &"hazard") != hit[2]:
			_fail("A hit at %s sounds like %s, not %s" % [hit[0], _heard(sound, &"hazard"), hit[2]])
		sound.free()


# A dive's whistle climbs for as long as they curl up and then falls with them, so it lasts exactly as long as the
# longest dive.
func _dives() -> void:
	var sound := _sound()
	sound.event(&"dive", 0, -1, Vector2(640, 400), 0)
	var whistle: AudioStreamPlayer2D = sound.get(&"_groups")[&"whistle"][-1]
	var heard := whistle.stream.get_length()
	if absf(heard - Fighter.CURL_TIME - Fighter.DIVE_TIME) > 2 * STEP:
		_fail("The whistle lasts %f s and a dive %f s" % [heard, Fighter.CURL_TIME + Fighter.DIVE_TIME])
	sound.free()


# The air rises with whoever dashes up and falls with whoever goes down, whichever way that is on screen and however late
# they pointed there. Once it's too late the dash stays level, and one that catches something at once has no air at all.
func _dashes() -> void:
	var inputs := Controls.new()
	for i: int in 2:
		inputs.seats[i].assign(i)
	var seat := inputs.seats[0]
	var game := Series.new(inputs, 57, Series.Mode.SLAYER)
	var arena := Stage.room(game.arena)
	game.phase = Series.Phase.PLAY
	for world: Rules.World in [Rules.World.NORMAL, Rules.World.FLIP]:
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2(1, -1).normalized()]:
			for late: int in [0, 3, 4, -1]:
				arena.set_world(world)
				for i: int in 2:
					game.fighters[i] = Fighter.new(i, i, [Vector2(400, 420), arena.spawns[1]][i], arena)
				var sound := _sound()
				sound.tick(STEP, game)
				game.event.connect(sound.event)
				seat.release()
				for tick: int in 8:
					if tick == maxi(late, 0):
						seat.motion(way, false)
					seat.button(Controls.DODGE, tick == 0)
					game.step(STEP)
					inputs.end_tick()
					if late < 0:
						game.fighters[0].dash = 0.0
					sound.tick(STEP, game)
				var wanted := ["dash"]
				if late >= 0:
					wanted.append("rush_level" if late > 3 or not way.y else "rush_up" if way.y < 0 else "rush_down")
				var heard := _heard(sound, &"move")
				heard.sort()
				if heard != wanted:
					_fail("A dash to %s that's pointed there after %d ticks, in world %d, sounds like %s, not %s" % [way, late, world, heard, wanted])
				sound.free()


# An arm that's held back creaks higher and higher without ever letting up, until it's let go. With the gold in it, it
# whistles.
func _arms() -> void:
	for arm: StringName in [&"windup", &"heave"]:
		var game := Series.new(Controls.new(), 5, Series.Mode.PAY)
		var body := Fighter.new(0, 0, Vector2(640, Stage.FLOOR), Stage.clear(game.arena))
		game.fighters = [body]
		game.phase = Series.Phase.PLAY
		body.set(arm, 0.5)
		var sound := _sound()
		sound.tick(STEP, game)
		sound.event(arm, 0, -1, body.center(), 0)
		if _heard(sound, &"arm") != [String(arm)]:
			_fail("An arm goes back with %s, not %s" % [_heard(sound, &"arm"), arm])
		body.set(arm, 1.0)
		var held := "strain" if arm == &"windup" else "boil"
		var top := 1.0
		var climbs: Array[float] = []
		for third: int in 3:
			for i: int in roundi(Sound.STRAIN_TIME / 3 / STEP):
				sound.tick(STEP, game)
			var heard := _heard(sound, &"arm")
			if held not in heard or heard.any(func(cue: String) -> bool: return cue not in [held, String(arm)]):
				_fail("An arm that's held back sounds like %s, not %s" % [heard, held])
			var pitches: Array = sound.get(&"_groups")[&"arm"].map(func(voice: AudioStreamPlayer2D) -> float: return voice.pitch_scale)
			climbs.append(pitches.max() / top)
			top = pitches.max()
		if climbs.min() < pow(Sound.STRAIN_PITCH[held], 0.2):
			_fail("%s climbs by %s while the arm's held back" % [held, climbs])
		body.set(arm, 0.0)
		for i: int in 10:
			sound.tick(STEP, game)
		if _heard(sound, &"arm"):
			_fail("%s goes on after the arm is let go" % [_heard(sound, &"arm")])
		sound.free()


# Two teammates say the Bro-Fu with a rival and some dirt between them. It breaks off when one of them lets go, and
# all the holes a beam makes are one crumble, with whatever it cracks on its way. If the other two do it as well, a tick
# later, that's still one beam.
func _bro_fu() -> void:
	for beams: int in 3:
		var inputs := Controls.new()
		for i: int in 4:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.bro_fu = true
		var game := Series.new(inputs, 57, Series.Mode.LAST, rules)
		var arena := Stage.room(game.arena)
		Stage.rock(arena, Vector2(600, Stage.FLOOR - 64), Vector2(640, Stage.FLOOR), Stage.Ground.DIRT)
		for i: int in 4:
			game.fighters[i] = Fighter.new(i, i % 2, Vector2([540, 690, 760, 1220][i], Stage.FLOOR), arena)
		game.phase = Series.Phase.PLAY
		var sound := _sound()
		game.event.connect(sound.event)
		var play := func(ticks: int) -> void:
			for i: int in ticks:
				game.step(STEP)
				inputs.end_tick()
				sound.tick(STEP, game)
		play.call(1)
		for id: int in maxi(beams, 1):
			inputs.seats[id].button(Controls.BRO, true)
		play.call(5)
		for id: int in maxi(beams, 1):
			inputs.seats[id + 2].button(Controls.BRO, true)
			play.call(1)
		play.call(11)
		var groups: Dictionary = sound.get(&"_groups")
		var answer: AudioStreamPlayer2D = groups[&"bro"][-1]
		if not _plays(answer, "answer") or answer.volume_db < Sound.MIX[&"answer"][1]:
			_fail("P3 has answered, and the last thing heard of it is %s" % answer.stream)
		if not beams:
			inputs.seats[0].button(Controls.BRO, false)
			play.call(8)
			if answer.playing:
				_fail("P1 has let go, but the two of them are still at it")
		else:
			play.call(24)
			sound.event(&"split", 0, -1, Stage.MIDDLE, 150)
			play.call(36)
			var fired := game.bros.filter(func(pair: Series.BroFu) -> bool: return pair.spent).size()
			var blasts := _heard(sound, &"blast")
			var crumbles := _playing(groups[&"rock"], "beam_rock") + _playing(groups[&"hazard"], "split")
			if game.fighters[1].hp > 0 or fired != beams or blasts != ["beam", "bump"] or crumbles != 1:
				_fail("%d of %d beams leave P2 with %d hp and sound like %s and %d crumbles" % [fired, beams, game.fighters[1].hp, blasts, crumbles])
			# It's as loud as ever while it gets someone, and makes room for whoever dies while it's still ringing.
			var blast: AudioStreamPlayer2D = groups[&"blast"][-2]
			var before := blast.volume_db - Sound.MIX[&"beam"][1] - Sound.PLACED_DB
			game.how = &"stomp"
			sound.event(&"ko", 2, 3, Stage.MIDDLE, 0)
			sound.tick(STEP, game)
			var after := blast.volume_db - Sound.MIX[&"beam"][1] - Sound.PLACED_DB
			if not is_zero_approx(before) or not is_equal_approx(after, Sound.STEP_BACK_DB):
				_fail("A beam steps back %s dB for whoever it gets, and %s for the next knockout" % [before, after])
		sound.free()


# The two fists of a beam are heard on the tick they meet. When the canyon turns first, the beam goes out and they never do.
func _fists() -> void:
	for turns: bool in [false, true]:
		var inputs := Controls.new()
		for i: int in 4:
			inputs.seats[i].assign(i)
		var game := Series.new(inputs, 57, Series.Mode.LAST, Rules.new())
		game.phase = Series.Phase.PLAY
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		var pair: Series.BroFu = game.bros[0]
		pair.caller = pair.ids[0]
		pair._fire(game.fighters)
		var met := false
		for i: int in 24:
			if turns and i == 6:
				game._change_world(Rules.World.SWING, game.fighters[0])
			sound.tick(STEP, game)
			var heard := _playing(sound.get(&"_groups")[&"blast"], "bump")
			if heard != int(met):
				_fail("%d ticks after a beam its fists have%s met, but %d of them can be heard" % [i, "" if met else "n't", heard])
				break
			game.step(STEP)
			inputs.end_tick()
			met = met or pair.front >= 1.0
		if met == turns:
			_fail("A beam's fists %s, although the canyon %s" % ["met" if met else "never met", "turned" if turns else "stood still"])
		sound.free()


# Two blades lock, everything else holds its breath, and the bang comes as they fly apart. It has the room to itself.
func _clash() -> void:
	var duel := Duel.new(root, 50)
	var body := duel.game.fighters[0]
	duel.ears.call(&"_hold", &"fly_steel", Stage.MIDDLE, func() -> bool: return true)
	var flying: AudioStreamPlayer2D = duel.ears.get(&"_held").keys()[0]
	var level := flying.volume_db
	duel.press(0, Controls.ATTACK)
	duel.press(1, Controls.ATTACK)
	var apart := 0
	for i: int in 40:
		var locked := body.lock > 0.0
		duel.run(1)
		if locked and body.lock <= 0.0:
			apart = duel.ears.now
		if (body.lock > 0.0) != (_rest(duel.ears) <= Sound.SILENT_DB):
			_fail("%d ticks into a clash that ended on %d, the rest is at %.1f dB" % [i, apart, _rest(duel.ears)])
			break
	if not apart or duel.ears.when(&"clash_bang") != [apart] or not is_equal_approx(flying.volume_db, level):
		_fail("Two swords fly apart on tick %d, with a bang on %s, and the rest goes on at %.1f dB instead of %.1f" % [apart, duel.ears.when(&"clash_bang"), flying.volume_db, level])
	duel.ears.free()


# How loud the loudest of everything is that isn't a blade or a kill, music included.
func _rest(sound: Sound) -> float:
	var loudest := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))
	var groups: Dictionary = sound.get(&"_groups")
	for group: StringName in groups:
		for voice: AudioStreamPlayer2D in groups[group] if group not in Sound.LOCKED else []:
			if voice.playing:
				loudest = maxf(loudest, voice.volume_db)
	return loudest


# A sword can be heard on its way out, on the way back and once it's home. It only answers now and then, and it whispers when
# somebody's partner points at it.
func _blade() -> void:
	var duel := Duel.new(root, 600)
	var ears := duel.ears
	var body := duel.game.fighters[0]
	Stage.rock(duel.game.arena, Vector2(800, Stage.FLOOR - 96), Vector2(816, Stage.FLOOR))
	duel.press(0, Controls.THROW)
	# Their arm goes back first.
	duel.run(8)
	var voice: AudioStreamPlayer2D = (ears.get(&"_held").keys() + [null])[0]
	if not voice or not _plays(voice, "fly_deep") or not voice.position.is_equal_approx(ears.call(&"_spot", body.sword.pos)):
		_fail("A sword at %s flies with %s" % [body.sword.pos, ears.told])
	if ears.when(&"draw") != [1] or ears.when(&"sling").size() != 1 or ears.when(&"sling")[0] < 2:
		_fail("Somebody draws their arm back and throws with %s" % ears.told)
	while body.sword.state == Sword.State.FLYING and ears.now < 120:
		duel.run(1)
	var stuck := ears.now
	duel.run(8)
	if ears.when(&"stick_deep") != [stuck] or voice.playing:
		_fail("A sword sticks on tick %d, but sounds like %s" % [stuck, ears.told])
	for i: int in 2:
		duel.press(0, Controls.THROW)
		duel.run(6)
	body.center_on(body.sword.pos)
	duel.run(1)
	if ears.when(&"here_deep").size() != 1 or ears.when(&"fetch_deep") != [ears.now]:
		_fail("Someone calls their sword twice and has it back on tick %d: %s" % [ears.now, ears.told])
	# Whoever is out shows their partner where theirs is.
	ears.event(&"ping", 0, 1, Stage.MIDDLE, 0)
	ears.tick(STEP, duel.game)
	if ears.when(&"ping_glass") != [ears.now] or ears.when(&"ping_deep"):
		_fail("The sword somebody's partner has lost sounds like %s" % ears.told)
	ears.free()

	var back := []
	for late: int in 22:
		duel = Duel.new(root, 260)
		duel.press(0, Controls.THROW)
		duel.run(late)
		duel.press(1, Controls.ATTACK)
		for i: int in 20:
			duel.run(1)
			if duel.ears.when(&"parry"):
				duel.run(6)
				back = duel.ears.get(&"_held").keys().map(func(one: AudioStreamPlayer2D) -> Vector2: return Vector2(one.pitch_scale, one.volume_db))
				break
		var there := Vector2(duel.ears.call(&"_step", 1), Sound.MIX[&"fly"][1] + Sound.PLACED_DB)
		duel.ears.free()
		if back:
			if back.size() != 1 or not there.is_equal_approx(back[0]):
				_fail("A sword that's sent back flies with this pitch and level: %s, not %s" % [back, there])
			break
	if not back:
		_fail("Nobody can be heard sending a sword back")


# Somebody keeps calling the sword they've thrown, whether it's stuck or still flies, and even once they've won. They strain at
# it until it tears loose, it rolls home, higher and louder all the way, and it smacks into their palm. If they let go at once,
# it only answers, and one that can blow up does that instead.
func _calls() -> void:
	for deed: Array in [[60, 80, false, []], [12, 80, false, []], [60, 80, true, []], [60, 3, false, []], [12, 3, false, [Perks.Perk.BLAST]]]:
		var patient: bool = deed[1] > 60 * Fighter.CALL_TIME
		var duel := Duel.new(root, 600, deed[3])
		var ears := duel.ears
		var seat: Controls.Seat = duel.game.controls.seats[0]
		var sword := duel.game.fighters[0].sword
		Stage.rock(duel.game.arena, Vector2(800, Stage.FLOOR - 96), Vector2(816, Stage.FLOOR))
		duel.press(0, Controls.THROW)
		duel.run(deed[0])
		ears.told.clear()
		var way: Array[Vector2] = []
		var lingers := {&"fly_deep": 0, &"pull": 0}
		if deed[2]:
			duel.game.phase = Series.Phase.RESULT
			duel.game.clock = 0.0
		seat.button(Controls.THROW, true)
		for i: int in 80:
			if i == deed[1]:
				seat.button(Controls.THROW, false)
			duel.run(1)
			for voice: AudioStreamPlayer2D in ears.get(&"_held"):
				var now := Vector2(voice.pitch_scale, voice.volume_db)
				for cue: StringName in lingers:
					lingers[cue] += int(sword.called and _plays(voice, cue))
				if sword.called and _plays(voice, "come_deep") and (not way or not now.is_equal_approx(way[-1])):
					way.append(now)
		seat.button(Controls.THROW, false)
		var heard := ears.told.keys().filter(func(cue: StringName) -> bool: return cue.get_slice("_", 0) in ["pull", "tug", "come", "palm", "here", "home", "fetch", "fly", "boom"])
		var wanted: Array = [&"pull", &"come_deep", &"tug", &"palm_deep"] if patient else [&"pull", &"boom" if deed[3] else &"here_deep"]
		if heard != wanted or heard.any(func(cue: StringName) -> bool: return ears.when(cue).size() != 1) or ears.get(&"_held"):
			_fail("Somebody who %s their sword hears %s" % ["keeps calling" if patient else "only asks for", ears.told])
		for i: int in range(1, way.size()):
			if way[i].x <= way[i - 1].x or way[i].y <= way[i - 1].y:
				_fail("A sword that comes nearer goes from %s to %s" % [way[i - 1], way[i]])
		if patient and way.size() < 4:
			_fail("Nobody can hear a sword come nearer: %s" % [way])
		if lingers.values().max() > 5:
			_fail("A sword that's on its way home still flies away from them or won't come loose for %s ticks" % lingers)
		ears.free()


# A cut stops the picture, and until that moves on there's nothing else to hear or feel. Then comes the blow. If they only
# lose their sword, that whirls away and nothing about it sounds like a kill.
func _cuts() -> void:
	var duel: Duel
	for mode: Series.Mode in [Series.Mode.SLAYER, Series.Mode.LAST]:
		duel = Duel.new(root, 50, [], mode)
		duel.game.rules.respawn = 2 # So a deathmatch goes on.
		var ears := duel.ears
		var rumble := Rumble.new(duel.game.controls)
		var felt := [{}, {}]
		rumble.series = duel.game
		rumble.shake = func(pad: int, heavy: float, _light: float, _seconds: float) -> void: felt[pad][ears.now] = heavy
		duel.game.event.connect(rumble.event)
		ears.call(&"_hold", &"fly_steel", Stage.MIDDLE, func() -> bool: return true)
		var flying: AudioStreamPlayer2D = ears.get(&"_held").keys()[0]
		duel.press(0, Controls.ATTACK)
		var stopped := []
		var silent := []
		for i: int in 40:
			duel.run(1)
			rumble.tick(STEP)
			if duel.game.freeze > 0.0001:
				stopped.append(ears.now)
			if _rest(ears) <= Sound.SILENT_DB:
				silent.append(ears.now)
		var over := mode == Series.Mode.LAST
		if stopped.size() != roundi((Series.LAST_FREEZE if over else Series.CUT_FREEZE) / STEP) or silent != stopped:
			_fail("Everything stops on %s and is silent on %s" % [stopped, silent])
			continue
		if not over and (not flying.playing or flying.volume_db <= Sound.SILENT_DB):
			_fail("A sword that's still in the air is never heard again after a cut")
		var blow: int = stopped[-1] + 1
		if ears.when(&"cut") != [stopped[0]] or ears.when(&"ko_blow") != [blow] or ears.when(&"ko_burst") != [blow]:
			_fail("Somebody is cut on tick %d and bursts on %d with %s" % [stopped[0], blow, ears.told])
		for pad: int in 2:
			if felt[pad].find_key(felt[pad].values().max()) != blow:
				_fail("The blow comes on tick %d, but pad %d feels %s" % [blow, pad, felt[pad]])
		ears.free()

	duel = Duel.new(root, 50)
	duel.game.rules.disarms = true
	duel.press(0, Controls.ATTACK)
	duel.run(20)
	var hit := duel.ears.when(&"disarm")
	if hit.size() != 1 or duel.ears.when(&"lost_glass") != [hit[0] + roundi(Series.DISARM_FREEZE / STEP) + 1]:
		_fail("Somebody's sword whirls away with %s" % duel.ears.told)
	for cue: StringName in [&"cut", &"ko_blow", &"clash_touch", &"clash_bang"]:
		if duel.ears.when(cue):
			_fail("Somebody has only lost their sword, but it sounds like %s" % cue)
	duel.ears.free()

	# Slashing back at the last moment breaks off what it sounded like until then.
	for disarms: bool in [true, false]:
		duel = Duel.new(root, 50)
		duel.game.rules.disarms = disarms
		duel.press(0, Controls.ATTACK)
		while not duel.game.holds() and duel.ears.now < 20:
			duel.run(1)
		var cue := "disarm" if disarms else "cut"
		var started: Array = duel.ears.get(&"_groups")[&"duel"].filter(func(voice: AudioStreamPlayer2D) -> bool: return _plays(voice, cue))
		duel.press(1, Controls.ATTACK)
		duel.run(12)
		if started.size() != 1 or _plays(started[0], cue) or duel.ears.when(&"clash_touch").size() != 1 or duel.ears.when(&"clash_bang").size() != 1:
			_fail("Somebody slashes back at the last moment, and it sounds like %s" % duel.ears.told)
		if duel.ears.when(&"lost_glass") or duel.ears.when(&"ko_blow") or _rest(duel.ears) <= Sound.SILENT_DB:
			_fail("Slashing back at the last moment sounds like it was too late: %s" % duel.ears.told)
		duel.ears.free()


# Whoever is punched can be heard to get up again, and so can whoever is jumped on, as the picture pops them up, however long
# they're flat. If they've still got their sword, it only drops, because one that whirls away has been cut out of a hand.
# Nothing about it sounds like a kill.
func _boops() -> void:
	for case: int in 4:
		var boots := case % 2 == 1
		var armed := case > 1
		var duel := Duel.new(root, 36)
		var ears := duel.ears
		var body := duel.game.fighters[0]
		var rival := duel.game.fighters[1]
		body.sword.drop(Vector2(300, Stage.FLOOR - 40))
		if not armed:
			rival.sword.drop(Vector2(900, Stage.FLOOR - 40))
		duel.run(30)
		if boots:
			body.center_on(rival.center() - Vector2(0, 130))
			body.ground = null
		else:
			duel.press(0, Controls.ATTACK)
		while rival.daze <= 0.0 and ears.now < 90:
			duel.run(1)
		var down := ears.now
		if boots and armed:
			rival.daze += 0.2 # As from high up on a rock.
		while rival.daze > 0.0 and ears.now < 200:
			duel.run(1)
		var up := ears.when(&"boop_up" if boots else &"up")
		if ears.when(&"boop" if boots else &"sock") != [down] or ears.when(&"flop").size() != int(not boots) or up.size() != 1 or ears.when(&"up" if boots else &"boop_up"):
			_fail("Somebody is down on tick %d and up on %d with %s" % [down, ears.now, ears.told])
		elif absi(ears.now - up[0] - roundi((Model.POPS if boots else Sound.WAKE) / STEP)) > 1:
			_fail("Somebody is up on tick %d, but gets up on %s" % [ears.now, up])
		duel.run(60)
		if ears.when(&"lost_glass") or ears.when(&"stick_glass").size() != 1:
			_fail("The sword of somebody who goes down %s one on tick %d: %s" % ["with" if armed else "without", down, ears.told])
		if ears.when(&"ko_blow") or ears.when(&"cut") or ears.when(&"windup"):
			_fail("Nobody has died, but it sounds like it: %s" % ears.told)
		ears.free()


# A pit in a canyon that's lying down answers whoever comes down in it, instead of their backside if they've been punched,
# and as loud for a computer far away as for anybody. If they spring right out again, that cuts it short, and it's all there
# is to hear of them getting up. A new one can be heard after its bang, but not that it was dug.
func _pits() -> void:
	for punched: bool in [false, true]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		duel.game.controls.seats[1].source = Controls.CPU
		for i: int in 30:
			ears.tick(STEP, duel.game)
		if punched:
			duel.game.fighters[1].daze = 1.0
			ears.event(&"knock", 0, 1, Stage.MIDDLE, 0)
			for i: int in 30:
				ears.tick(STEP, duel.game)
		ears.event(&"land", 1, -1, Stage.MIDDLE, 0)
		ears.event(&"tumble", 1, -1, Stage.MIDDLE, 0)
		ears.now += 1
		ears.tick(STEP, duel.game)
		if ears.when(&"tumble") != [ears.now] or ears.lifts[&"tumble"] != [0.0] or ears.when(&"flop"):
			_fail("Somebody who %s comes down in a pit with %s, this much louder: %s" % ["was punched" if punched else "jumped", ears.told, ears.lifts])
		var answers: Array = ears.get(&"_groups")[&"duel"].filter(func(voice: AudioStreamPlayer2D) -> bool: return _plays(voice, "tumble"))
		ears.event(&"kip", 1, -1, Stage.MIDDLE, 0)
		duel.game.fighters[1].daze = 0.0
		for i: int in 8:
			ears.now += 1
			ears.tick(STEP, duel.game)
		if ears.when(&"kip") != [2] or ears.when(&"up") or answers.size() != 1 or answers[0].playing:
			_fail("Somebody who %s springs out of a pit with %s, and its answer %s" % ["was punched" if punched else "jumped", ears.told,
				"goes on" if answers.any(func(voice: AudioStreamPlayer2D) -> bool: return voice.playing) else "is over"])
		ears.free()

	var duel := Duel.new(root, 600)
	var ears := duel.ears
	var slides := 1 + ceili(Sound.SLIDE / STEP - 0.01)
	for deed: Array in [[&"boom", Perks.BLAST], [&"dig", 48], [&"pit", 44]]:
		ears.event(deed[0], 0, -1, Stage.MIDDLE, deed[1])
	for i: int in slides + 5:
		ears.now += 1
		ears.tick(STEP, duel.game)
	if ears.when(&"boom") != [1] or ears.when(&"pit") != [slides] or ears.told.keys().any(func(cue: StringName) -> bool: return cue.begins_with("dig")):
		_fail("A bang that tears a pit open sounds like %s, not like rock that slides in on tick %d" % [ears.told, slides])
	ears.free()


# In a sword fight whatever matters most wins. Something small isn't heard under a bang, whatever starts pushes back what's
# still ringing, and for what blades do to each other everything else steps back. A body is worth a few splats, a dive is a
# warning for whoever is under it, and there's less to hear of what only computers do.
func _calm() -> void:
	for swords: bool in [true, false]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		var wait := func(ticks: int) -> void:
			for i: int in ticks:
				ears.tick(STEP, duel.game)
		duel.game.rules.swords = swords
		ears.play(&"clash_bang")
		var drowned := not ears.play(&"land")
		wait.call(60)
		if drowned != swords or not ears.play(&"land"):
			_fail("Somebody who lands during a bang %s heard %s swords" % ["isn't" if drowned else "is", "with" if swords else "without"])
		for i: int in 2:
			ears.event(&"ko", 0, 1, Stage.MIDDLE, 0)
			for piece: int in 5:
				wait.call(20)
				ears.slap(Stage.MIDDLE, 900.0, false)
			ears.slap(Stage.MIDDLE, 900.0, true)
		if ears.when(&"ko_chunk").size() != 2 * (Sound.PIECES if swords else 5) or ears.when(&"ko_head").size() != 2:
			_fail("Two bodies come down %s swords with %s" % ["with" if swords else "without", ears.told])
		ears.free()

	# What starts how many ticks after something else, whether with swords, and whether that has to step back for it. It
	# doesn't if they belong together, for something quiet or for rock. A sword that's on its way never does.
	for start: Array in [
		[&"slash_glass", 10, true, true], [&"slash_glass", 3, true, false], [&"sling", 10, true, false], [&"dig_big", 10, true, false],
		[&"slash_glass", 10, false, false],
	]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		duel.game.rules.swords = start[2]
		var old := ears.play(&"fetch_deep")
		ears.call(&"_hold", &"fly_steel", Stage.MIDDLE, func() -> bool: return true)
		var flying: AudioStreamPlayer2D = ears.get(&"_held").keys()[0]
		var level := Vector2(old.volume_db, flying.volume_db)
		for i: int in start[1]:
			ears.tick(STEP, duel.game)
		var newer := ears.play(start[0])
		if start[3]:
			level.x = newer.volume_db - Sound.NEWER
		if not Vector2(old.volume_db, flying.volume_db).is_equal_approx(level):
			_fail("%s leaves what was there at %s dB, not %s" % [start, Vector2(old.volume_db, flying.volume_db), level])
		ears.free()

	# What had to stop for two blades has stepped back for them when it goes on. A warning hasn't.
	var duel := Duel.new(root, 600)
	var ears := duel.ears
	var warning: AudioStreamPlayer2D = ears.call(&"_warn", &"omen_swing")
	var old := ears.play(&"fetch_deep")
	var loud := warning.volume_db
	for i: int in 20:
		if i == 10:
			ears.event(&"clash", 0, 1, Stage.MIDDLE, 1)
		ears.tick(STEP, duel.game)
	var level: float = Sound.MIX[&"clash_touch"][1] + Sound.PLACED_DB - Sound.NEWER
	if not is_equal_approx(warning.volume_db, loud) or not is_equal_approx(old.volume_db, level):
		_fail("After a clash a warning goes on at %.1f dB instead of %.1f, and the rest at %.1f instead of %.1f" % [warning.volume_db, loud, old.volume_db, level])
	ears.free()

	for deed: Array in [
		[&"clash", 1], [&"clash", 2], [&"parry", 1], [&"disarm", 0], [&"knock", 0], [&"boop", 0], [&"boom", Perks.BLAST], [&"ko", 0],
	]:
		duel = Duel.new(root, 600)
		ears = duel.ears
		duel.game.swords[1].drop(Stage.MIDDLE) # For the parry.
		var before := ears.play(&"sling").volume_db
		ears.event(deed[0], 0, 1, Stage.MIDDLE, deed[1])
		for i: int in 25:
			ears.tick(STEP, duel.game)
		var by := ears.play(&"sling").volume_db - before
		if not is_equal_approx(by, Sound.AWE_DB):
			_fail("After %s, what people do all the time is this much louder: %.1f" % [deed, by])
		for news: StringName in [&"disarm", &"sock", &"boop", &"stick_gold", &"here_gold"]:
			var voice := ears.play(news)
			if not voice or not is_equal_approx(voice.volume_db, Sound.MIX[news][1] + Sound.PLACED_DB):
				_fail("After %s, %s isn't as loud as ever, and everybody has to know about that" % [deed, news])
		ears.free()

	# Who slashes halfway between the two, how far apart they are, at whom, whether the other one, who is always played by
	# somebody, is still alive, and how much softer it is. What the other one does is never softer.
	for slash: Array in [
		[Controls.CPU, 600.0, -1, true, Sound.AMONG_DB], [Controls.CPU, 200.0, -1, true, 0.0], [Controls.CPU, 600.0, 1, true, 0.0],
		[Controls.CPU, 600.0, -1, false, 0.0], [Controls.WASD, 600.0, -1, true, 0.0],
	]:
		duel = Duel.new(root, slash[1])
		duel.game.controls.seats[0].source = slash[0]
		if not slash[3]:
			duel.game.fighters[1].hp = 0
		duel.ears.event(&"slash", 0, slash[2], Stage.MIDDLE, 0)
		duel.ears.event(&"slash", 1, -1, Stage.MIDDLE, 0)
		duel.ears.tick(STEP, duel.game)
		if duel.ears.lifts.get(&"slash_deep") != [slash[4]] or duel.ears.lifts.get(&"slash_glass") != [0.0]:
			_fail("A slash like %s is this much louder: %s" % [slash, duel.ears.lifts])
		duel.ears.free()

	# Everything a computer can do to itself, far from whoever is playing and close to them. From afar there's only the
	# sword and what it hits, and nobody holds their breath for that.
	for near: bool in [false, true]:
		duel = Duel.new(root, 200 if near else 600, [Perks.Perk.DOUBLE, Perks.Perk.GIANT, Perks.Perk.SPLIT])
		ears = duel.ears
		duel.game.controls.seats[0].source = Controls.CPU
		for kind: StringName in Sound.UNSEEN + ([&"slash", &"throw", &"disarm", &"knock", &"clash"] as Array[StringName]):
			ears.event(kind, 0, 0, Stage.MIDDLE, 1)
		var held := [ears.get(&"_lock") > 0.0, ears.get(&"_awe") > 0.0]
		for i: int in 8:
			ears.tick(STEP, duel.game)
		var due := [&"slash_deep", &"sling", &"fly_deep", &"disarm", &"sock", &"clash_touch", &"clash_bang"]
		if near:
			due += [&"draw", &"jump", &"flip", &"kick", &"land", &"dash", &"thud", &"dig_small", &"whirl", &"heft", &"fan", &"lost_deep"]
		if held != [near, near] or not ears.told.has_all(due) or not near and ears.told.size() != due.size():
			_fail("What a computer does %s somebody holds things up: %s. It sounds like %s" % ["next to" if near else "far from", held, ears.told])
		# They hear all about every kill and whoever they knock down themselves, and everybody drops after the canyon.
		ears.event(&"knock", 1, 0, Stage.MIDDLE, 0)
		ears.event(&"land", 0, -1, Stage.MIDDLE, 0)
		ears.tick(STEP, duel.game)
		duel.game.how = &"slash"
		ears.event(&"ko", 0, 0, Stage.MIDDLE, 0)
		ears.tick(STEP, duel.game)
		ears.set(&"_aloft", Sound.DROP_TIME)
		ears.event(&"land", 0, -1, Stage.MIDDLE, 0)
		ears.tick(STEP, duel.game)
		for cue: StringName in [&"flop", &"cut", &"plop"]:
			if ears.lifts.get(cue) != [0.0]:
				_fail("The %s of a computer %s somebody isn't as loud as anybody's: %s" % [cue, "next to" if near else "far from", ears.lifts])
		ears.free()

	# Who plays the one who dives and a rival, where from, and whether that's heard. Somebody else is alive far away.
	for dive: Array in [
		[0, 1, Vector2(0, -200), true], [0, 1, Vector2(200, -200), false], [0, 1, Vector2(0, 200), false],
		[Controls.CPU, 1, Vector2(0, -300), true], [Controls.CPU, Controls.CPU, Vector2(0, -300), false],
	]:
		duel = Duel.new(root, 600)
		var rival := duel.game.fighters[1]
		duel.game.fighters.append(Fighter.new(2, 2, rival.pos - Vector2(500, 0), duel.game.arena))
		duel.game.controls.seats[2].assign(2)
		for i: int in 2:
			duel.game.controls.seats[i].source = dive[i]
		duel.hold(0, rival.center() + dive[2])
		duel.ears.event(&"dive", 0, -1, rival.center() + dive[2], 0)
		if duel.ears.when(&"dive").is_empty() == dive[3]:
			_fail("A dive like %s sounds like %s" % [dive, duel.ears.told])
		duel.ears.free()

	# The canyon turns there and back. When it only swings, just the warning is as loud as ever, and nobody hears that it's
	# back the way it was.
	for turn: Array in [
		[Rules.World.SWING, true, {&"omen_swing": [0.0, 0.0], &"world_swing": [Sound.TURN_DB, Sound.TURN_DB], &"turned_swing": [Sound.TURN_DB]}],
		[Rules.World.SWING, false, {&"omen_swing": [0.0, 0.0], &"world_swing": [0.0, 0.0], &"turned_swing": [0.0, 0.0]}],
		[Rules.World.TILT, true, {&"omen_tilt": [0.0, 0.0], &"world_tilt": [0.0], &"stand_tilt": [0.0]}],
	]:
		duel = Duel.new(root, 600)
		duel.game.rules.swords = turn[1]
		for value: int in [turn[0], 0]:
			for kind: StringName in [&"omen", &"world", &"turned"]:
				duel.ears.event(kind, -1, -1, Vector2.ZERO, value)
		if duel.ears.lifts != turn[2]:
			_fail("The canyon turns there and back %s swords, this much louder: %s" % ["with" if turn[1] else "without", duel.ears.lifts])
		duel.ears.free()


# In a sword fight it's the bros who talk, each with his own voice, and all any of them ever says is one word. One of them
# speaks at a time, about whatever happened last, and only if there's somebody to hear it.
func _words() -> void:
	Bindings.swords = true
	var bro := Roster.LIST.find_custom(func(one: Dictionary) -> bool: return one.has("voice"))
	var line: String = "says_%s_" % Roster.LIST[bro].voice
	Model.cast.assign([bro, bro, bro])
	var after := func(wait: float) -> int: return ceili((wait - 0.001) / STEP)
	var again: int = 11 + after.call(Sound.SAYS_WAIT + Sound.QUIET_FOR)
	var brags: int = 11 + after.call(Sound.SAYS_WAIT + Sound.BRAGS)
	var sulks: int = 1 + after.call(Sound.SULKS)
	var itches: int = 1 + after.call(Sound.PATIENCE)
	var later: int = itches + 2 + after.call(Sound.SAYS_WAIT + Sound.QUIET_FOR)
	var proud := Sound.LANDING + Sound.PROUD_WAIT
	# Rounds in quick succession, so nobody gets a word in, and then the results.
	var rounds := func(winners: Array) -> Array:
		return range(winners.size()).map(func(i: int) -> Array: return [2 + i, &"result", winners[i], -1]) + [[101, &"done", winners[-1], -1]]
	# Who plays the three of them, what happens on which tick, and who then says what, how long after which tick. The first
	# and the last are on one side and close to each other, far from the second one.
	for story: Array in [
		# One knockout speaks for itself. Two in a row are something to talk about, unless the first was in another round or they
		# have been knocked out since.
		[[0, 1, 2], [[1, &"ko", 1, 0]], []],
		[[0, 1, 2], [[1, &"ko", 1, 0], [11, &"ko", 1, 2]], [[11, "ko", Sound.SAYS_WAIT, 1]]],
		[[0, 1, 2], [[1, &"ko", 0, 1], [11, &"ko", 2, 1]], []],
		[[0, 1, 2], [[1, &"ko", -1, 0], [11, &"ko", -1, 2]], []],
		[[0, 1, 2], [[1, &"ko", 1, 0], [6, &"map", -1, -1], [11, &"ko", 1, 2]], []],
		[[0, 1, 2], [[1, &"ko", 1, 0], [2, &"ko", 0, 1], [3, &"back", 1, -1], [11, &"ko", 1, 2]], []],
		[[0, 1, 2], [[1, &"ko", 0, 1], [2, &"ko", 1, 0], [11, &"ko", 1, 2]], []],
		# Whoever goes down first never gets to say it. Somebody else going down doesn't change a thing.
		[[0, 1, 2], [[1, &"ko", 1, 0], [11, &"ko", 1, 2], [15, &"ko", 0, 1]], []],
		[[0, 1, 2], [[1, &"ko", 1, 0], [11, &"ko", 1, 2], [15, &"ko", -1, 2]], [[11, "ko", Sound.SAYS_WAIT, 1]]],
		# They don't go on about it either.
		[[0, 1, 2], [[1, &"ko", 1, 0], [11, &"ko", 1, 2], [brags - 2, &"ko", 1, 0]], [[11, "ko", Sound.SAYS_WAIT, 1]]],
		[
			[0, 1, 2], [[1, &"ko", 1, 0], [11, &"ko", 1, 2], [brags + 2, &"ko", 1, 0]],
			[[11, "ko", Sound.SAYS_WAIT, 1], [brags + 2, "ko", Sound.SAYS_WAIT, 1]],
		],
		[[Controls.CPU, Controls.CPU, 2], [[1, &"ko", 1, 0], [11, &"ko", 1, 0]], [[11, "ko", Sound.SAYS_WAIT, 1]]],
		[[Controls.CPU, 1, 2], [[1, &"ko", 0, 1], [11, &"ko", 0, 1]], [[11, "ko", Sound.SAYS_WAIT, 0]]],
		[[0, Controls.CPU, Controls.CPU], [[1, &"ko", 2, 1], [11, &"ko", 2, 1]], []],
		# Whoever hasn't had a word for a good part of the match gets it for a single one, once it's quiet. Computers can wait.
		[[0, 1, 2], [[itches - 2, &"ko", 1, 0]], []],
		[[0, 1, 2], [[itches + 2, &"ko", 1, 0], [later - 2, &"ko", 2, 0]], [[itches + 2, "ko", Sound.SAYS_WAIT, 1]]],
		[
			[0, 1, 2], [[itches + 2, &"ko", 1, 0], [later + 2, &"ko", 2, 0], [later + 600, &"map", -1, -1], [later + 601, &"ko", 1, 0]],
			[[itches + 2, "ko", Sound.SAYS_WAIT, 1], [later + 2, "ko", Sound.SAYS_WAIT, 2]],
		],
		[[Controls.CPU, 1, 2], [[itches + 2, &"ko", 0, 1]], []],
		# It doesn't count if they never got to say it, but what they've said before does.
		[
			[0, 1, 2], [[itches + 2, &"ko", 1, 0], [itches + 6, &"ko", 2, 1], [itches + 7, &"back", 1, -1], [later + 2, &"ko", 1, 0]],
			[[later + 2, "ko", Sound.SAYS_WAIT, 1]],
		],
		[
			[0, 1, 2], [
				[1, &"ko", 1, 0], [11, &"ko", 1, 2], [brags + 2, &"ko", 1, 0], [brags + 6, &"ko", 2, 1], [brags + 7, &"back", 1, -1],
				[later + 2, &"ko", 1, 0],
			],
			[[11, "ko", Sound.SAYS_WAIT, 1]],
		],
		# Losing a sword is only worth a word if nobody has just said one, and only once in a while.
		[[0, 1, 2], [[1, &"disarm", 0, 1], [11, &"disarm", 1, 0]], [[1, "robbed", Sound.ROBBED_WAIT, 1]]],
		[[0, 1, 2], [[1, &"ko", 0, 1], [11, &"disarm", 1, 2]], [[11, "robbed", Sound.ROBBED_WAIT, 2]]],
		[[0, 1, 2], [[1, &"ko", 0, 1], [11, &"ko", 0, 1], [again - 2, &"disarm", 1, 0]], [[11, "ko", Sound.SAYS_WAIT, 0]]],
		[
			[0, 1, 2], [[1, &"ko", 0, 1], [11, &"ko", 0, 1], [again + 2, &"disarm", 1, 0]],
			[[11, "ko", Sound.SAYS_WAIT, 0], [again + 2, "robbed", Sound.ROBBED_WAIT, 0]],
		],
		[
			[0, 1, 2], [[1, &"disarm", 0, 1], [591, &"ko", 2, 0], [601, &"ko", 2, 0], [sulks - 1, &"disarm", 2, 1], [sulks + 3, &"disarm", 2, 1]],
			[[1, "robbed", Sound.ROBBED_WAIT, 1], [601, "ko", Sound.SAYS_WAIT, 2], [sulks + 3, "robbed", Sound.ROBBED_WAIT, 1]],
		],
		[
			[0, 1, 2], [[1, &"disarm", 0, 1], [itches - 2, &"disarm", 1, 0], [itches + 2, &"disarm", 1, 0]],
			[[1, "robbed", Sound.ROBBED_WAIT, 1], [itches + 2, "robbed", Sound.ROBBED_WAIT, 0]],
		],
		[[0, Controls.CPU, 2], [[1, &"disarm", 0, 1]], []],
		# Whoever knocked somebody out last speaks for their side when it wins a round, or somebody else who's still standing.
		[[0, 1, 2], [[1, &"ko", 2, 1], [1, &"result", 0, -1]], [[1, "ko", Sound.WIN_WAIT, 2]]],
		[[0, 1, 2], [[1, &"ko", 0, 1], [11, &"ko", 1, 0], [40, &"result", 0, -1]], [[40, "ko", Sound.WIN_WAIT, 2]]],
		[[0, Controls.CPU, Controls.CPU], [[1, &"ko", 2, 1], [40, &"result", 0, -1]], [[40, "ko", Sound.WIN_WAIT, 2]]],
		[[0, 1, 2], [[1, &"result", -1, -1]], []],
		# They make more of the second and the third. After the fourth they wait for the results. If it was close, whoever went
		# down last has something to say to that, unless he has won as well.
		[
			[0, 1, 2], [[1, &"ko", 2, 1], [1, &"result", 0, -1], [101, &"result", 0, -1], [201, &"result", 0, -1], [301, &"result", 0, -1], [401, &"done", 0, -1]],
			[[1, "ko", Sound.WIN_WAIT, 2], [101, "two", Sound.WIN_WAIT, 2], [201, "three", Sound.WIN_WAIT, 2], [401, "win", proud, 2]],
		],
		[[0, 1, 2], [[1, &"ko", 2, 1]] + rounds.call([1, 1, 0, 0, 0, 0]), [[101, "win", proud, 2]]],
		[[0, 1, 2], [[1, &"ko", 2, 1]] + rounds.call([1, 1, 1, 0, 0, 0, 0]), [[101, "win", proud, 2], [101, "robbed", proud + Sound.ANSWER_WAIT, 1]]],
		[
			[0, 1, 2], [[1, &"result", 0, -1], [2, &"result", 1, -1], [3, &"result", 0, -1], [4, &"result", 0, -1], [601, &"ko", 0, 1], [611, &"ko", 0, 1], [611, &"result", 0, -1]],
			[[4, "three", Sound.WIN_WAIT, 0]],
		],
		[[0, 1, 2], [[1, &"ko", 0, 1], [11, &"ko", -1, 2], [11, &"done", 0, -1]], [[11, "win", proud, 0]]],
		[[0, 1, 2], [[1, &"done", 1, -1]], [[1, "win", proud, 1]]],
		[[0, 1, 2], [[1, &"ko", -1, 1], [1, &"ko", -1, 0], [1, &"done", 1, -1]], [[1, "win", proud, 1], [1, "robbed", proud + Sound.ANSWER_WAIT, 0]]],
	]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		var bodies := duel.game.fighters
		duel.game.pairs = true
		duel.game.players.append(2)
		bodies.append(Fighter.new(2, 0, bodies[0].pos + Vector2(100, 0), duel.game.arena))
		for i: int in 3:
			duel.game.controls.seats[i].source = story[0][i]
		for now: int in range(1, story[1][-1][0] + 300):
			ears.now = now
			for deed: Array in story[1]:
				if deed[0] == now:
					if deed[1] == &"ko":
						bodies[deed[3]].hp = 0
					elif deed[1] == &"back":
						bodies[deed[2]].hp = 1
						continue
					elif deed[1] == &"result" and deed[2] >= 0:
						duel.game.scores[deed[2]] += 1
					ears.event(deed[1], deed[2], deed[3], bodies[maxi(deed[3], 0)].center(), 0)
			ears.tick(STEP, duel.game)
		var said := {}
		for one: Array in story[2]:
			said[one[0] + after.call(one[2])] = [line + one[1], pow(Sound.SECOND_BRO, one[3])]
		var heard := {}
		for cue: StringName in ears.told:
			if cue.begins_with("says") or cue.begins_with("win") and cue != &"win_none":
				for i: int in ears.told[cue].size():
					heard[ears.told[cue][i]] = [String(cue), ears.pitches[cue][i]]
		if heard != said:
			_fail("After %s they say %s, not %s" % [story, heard, said])
		ears.free()

	# Whoever wins the round has the last word. In a deathmatch it goes on. Nothing is said while everybody waits for the blow.
	for mode: Series.Mode in [Series.Mode.SLAYER, Series.Mode.LAST]:
		var duel := Duel.new(root, 50, [], mode)
		duel.game.rules.respawn = 2 # So a deathmatch goes on.
		duel.press(0, Controls.ATTACK)
		duel.run(75)
		var due := [duel.ears.when(&"ko_blow")[0] + after.call(Sound.WIN_WAIT)] if mode == Series.Mode.LAST else []
		if duel.ears.when(line + "ko") != due:
			_fail("Somebody is knocked out and their rival has something to say on %s, not %s" % [duel.ears.when(line + "ko"), due])
		duel.ears.free()

	# Where the clock ends a round, it's still only the ones they've won that count, and the last one waits for the results.
	for last: bool in [false, true]:
		var duel := Duel.new(root, 600, [], Series.Mode.SLAYER)
		duel.game.map = duel.game.map_limit if last else 3
		duel.ears.event(&"result", 0, -1, Vector2.ZERO, duel.game.map)
		for i: int in 60:
			duel.ears.tick(STEP, duel.game)
		if duel.ears.when(line + "ko").is_empty() != last:
			_fail("Somebody wins map %d of %d and says %s" % [duel.game.map, duel.game.map_limit, duel.ears.told])
		duel.ears.free()

	# The next match starts from nothing.
	var before := Duel.new(root, 600)
	var after_that := Duel.new(root, 600)
	before.ears.event(&"ko", 0, 1, Stage.MIDDLE, 0)
	before.ears.event(&"result", 0, -1, Vector2.ZERO, 1)
	before.ears.tick(STEP, after_that.game)
	for kind: StringName in [&"result", &"done"]:
		before.ears.event(kind, 0, -1, Vector2.ZERO, 1)
		for i: int in 300:
			before.ears.tick(STEP, after_that.game)
	if before.ears.when(line + "ko").size() != 1 or before.ears.when(line + "win").size() != 1 or before.ears.told.has(StringName(line + "robbed")):
		_fail("In the next match somebody wins a round, and then all of it, and what they say is %s" % before.ears.told)
	before.ears.free()
	after_that.ears.free()

	# What anybody has said in the last one doesn't count there, and neither does how long that took.
	var long := Duel.new(root, 600)
	var fresh := Duel.new(root, 600)
	for turn: Array in [[itches + 2, long.game, 0, true], [1, fresh.game, 1, false], [itches + 2, fresh.game, 0, true]]:
		for i: int in turn[0]:
			long.ears.tick(STEP, turn[1])
		var words := long.ears.when(line + "ko").size()
		long.ears.event(&"ko", turn[2], 1 - turn[2], Stage.MIDDLE, 0)
		for i: int in 240:
			long.ears.tick(STEP, turn[1])
		if (long.ears.when(line + "ko").size() > words) != turn[3]:
			_fail("%d s into %s match player %d knocks somebody out, and they %s" % [
					turn[0] * STEP, "a" if turn[1] == long.game else "the next", turn[2], "say nothing" if turn[3] else "say something"])
	long.ears.free()
	fresh.ears.free()

	# Nobody has a word to say while the clock counts down to sudden death, or right before that.
	for left: float in [4.5, 3.5]:
		for kind: StringName in [&"disarm", &"ko"]:
			var duel := Duel.new(root, 600)
			duel.game.elapsed = duel.game.sudden - left
			for i: int in Sound.STREAK:
				duel.ears.event(kind, 0, 1, Stage.MIDDLE, 0)
			for i: int in 40:
				duel.ears.tick(STEP, duel.game)
			if duel.ears.when(line + ("ko" if kind == &"ko" else "robbed")).is_empty() != (left < 4.0):
				_fail("There's a %s %.1f seconds before sudden death, and they say %s" % [kind, left, duel.ears.told])
			duel.ears.free()

	# Once somebody has started they finish the word, whatever goes off meanwhile, unless they're knocked out themselves.
	for gone: bool in [false, true]:
		var duel := Duel.new(root, 600)
		duel.game.fighters[1].hp = 0
		for i: int in Sound.STREAK:
			duel.ears.event(&"ko", 0, 1, Stage.MIDDLE, 0)
		for i: int in 40:
			duel.ears.tick(STEP, duel.game)
		var voice: AudioStreamPlayer2D = duel.ears.get(&"_groups")[&"says"][0]
		var level := voice.volume_db
		if gone:
			duel.ears.event(&"ko", 1, 0, Stage.MIDDLE, 0)
		else:
			duel.ears.play(&"clash_bang")
		if not voice.playing or not is_equal_approx(voice.volume_db, level + (Sound.SILENT_DB if gone else 0.0)):
			_fail("Somebody who's talking %s, and their voice goes from %.1f to %.1f dB" % ["is knocked out" if gone else "hears a bang", level, voice.volume_db])
		duel.ears.free()

	# They say hello as well. With guns that's still their animal.
	for swords: bool in [true, false]:
		Bindings.swords = swords
		var ears := Ears.new()
		root.add_child(ears)
		Model.cast.assign([bro, bro] if swords else [])
		ears.greet(1, 1)
		ears.tick(STEP, null)
		var hello := StringName(line + "ko" if swords else "call_" + Sound.ANIMALS[1])
		if ears.pitches.get(hello) != [Sound.SECOND_BRO if swords else 1.0] or ears.told.size() != 1:
			_fail("Somebody sits down with %s in their hands and says %s" % ["a sword" if swords else "a gun", ears.pitches])
		ears.free()


# Before the first sudden death of a sword fight the music stops, and a clock ticks away the last three seconds. With guns the
# horn goes again instead, and a map with a time limit ends on wooden blocks.
func _noon() -> void:
	var duel: Duel
	var ears: Ears
	for mode: Series.Mode in [Series.Mode.LAST, Series.Mode.SLAYER]:
		for swords: bool in [true, false]:
			duel = Duel.new(root, 600, [], mode)
			ears = duel.ears
			var game := duel.game
			var music: Node = ears.get(&"_music")
			game.rules.swords = swords
			game.rules.respawn = 2 # So a deathmatch has a time limit, here just after sudden death would have come.
			game.rules.seconds = 24
			var end := float(game.rules.seconds) if game.timed else game.sudden
			var songs := []
			for i: int in 250:
				ears.now = i
				game.elapsed = end - 4.0 + (i + 0.5) * STEP
				ears.tick(STEP, game)
				if i in [55, 170]:
					songs.append(_layers(music) != Vector4.ZERO)
			var due := {&"clack": [60, 120, 180]} if game.timed else {&"tock_high": [60, 180], &"tock_low": [120]} if swords else {&"warning": [240]}
			if ears.told != due or songs != [true, game.timed or not swords]:
				_fail("The last seconds with %s and %s sound like %s, and the music plays: %s" % [
					"swords" if swords else "guns", "a time limit" if game.timed else "none", ears.told, songs])
			ears.free()

	# Then its bell strikes, and every sword that's lying about flies home as one. No bang hides the clock.
	duel = Duel.new(root, 600)
	ears = duel.ears
	for i: int in 2:
		duel.game.fighters[i].sword.drop(Vector2(500 + 280 * i, Stage.FLOOR - 40))
	duel.game.elapsed = duel.game.countdown - 0.5
	duel.run(40)
	var clock: AudioStreamPlayer2D = ears.get(&"_groups")[&"round"][-1]
	var level := clock.volume_db
	ears.play(&"clash_bang")
	if not _plays(clock, "tock_high") or clock.volume_db != level:
		_fail("A bang takes the clock from %.1f to %.1f dB" % [level, clock.volume_db])
	duel.run(200)
	if ears.when(&"toll").size() != 1 or ears.when(&"home") != ears.when(&"toll") or ears.when(&"warning"):
		_fail("Sudden death starts with %s" % ears.told)
	for value: int in 2:
		ears.event(&"boing", 0, -1, Stage.MIDDLE, value)
		duel.run(1)
	if ears.when(&"boing") != [ears.now - 1] or ears.when(&"rope") != [ears.now]:
		_fail("A stone and then the ropes throw somebody back with %s" % ears.told)
	ears.free()

	# Only what matters more comes close to either. Everything else steps back at once, even if nothing else could make it, and
	# is softer for a moment.
	for strike: StringName in [&"clack", &"tock_low", &"tock_high", &"toll"]:
		duel = Duel.new(root, 600)
		ears = duel.ears
		var kill := ears.play(&"ko_burst")
		var perk := ears.play(&"perk_twin")
		var fetch := ears.play(&"fetch_deep")
		ears.call(&"_hold", &"dive", Stage.MIDDLE, func() -> bool: return true)
		var dive: AudioStreamPlayer2D = ears.get(&"_held").keys()[0]
		var before := [kill.volume_db, perk.volume_db]
		var most := ears.play(strike).volume_db - Sound.NEWER
		if [kill.volume_db, perk.volume_db] != before or not is_equal_approx(fetch.volume_db, most) or dive.volume_db > most + 0.01:
			_fail("When %s strikes, a kill and a power-up go from %s dB to %.1f and %.1f, and what should be at %.1f is at %.1f and %.1f" % [
				strike, before, kill.volume_db, perk.volume_db, most, fetch.volume_db, dive.volume_db])
		for later: bool in [false, true]:
			for news: StringName in [&"cut", &"ko_blow", &"perk_giant", &"home", &"disarm"]:
				var by: float = ears.play(news).volume_db - ears.call(&"_plan", news)[1] - Sound.PLACED_DB
				if not is_equal_approx(by, 0.0 if later or news != &"disarm" else Sound.CLEAR_DB):
					_fail("%s after %s, %s is this much louder: %.1f" % ["Some time" if later else "Right", strike, news, by])
			for i: int in ceili(Sound.CLEAR / STEP) + 1:
				ears.tick(STEP, duel.game)
		# A tap is only there to keep time.
		var slash := ears.play(&"slash_deep")
		var loud := slash.volume_db
		ears.play(strike, Sound.CENTRE, Sound.TAP_DB)
		var next := ears.play(&"slash_deep")
		if slash.volume_db != loud or next.volume_db != loud:
			_fail("A tap of %s takes a slash from %.1f to %.1f dB, and the next one is at %.1f" % [strike, loud, slash.volume_db, next.volume_db])
		ears.free()

	# As long after that as between two ticks everybody is back at once, on the first beat of a phrase and on top of the rock.
	# If the round is over by then, only the calm layer plays, and the next one doesn't have to wait for anything.
	for story: String in ["nothing", "a pause", "a fall", "the end"]:
		duel = Duel.new(root, 600)
		ears = duel.ears
		var music: Node = ears.get(&"_music")
		if story == "a fall":
			duel.game.arena.world = Rules.World.TILT
		duel.game.elapsed = duel.game.sudden - 1.0
		for i: int in 60:
			ears.tick(STEP, duel.game)
		duel.game.elapsed = duel.game.sudden
		ears.event(&"sudden", -1, -1, Vector2.ZERO, 0)
		var heard: Array[Vector4] = []
		var beats: Array[float] = []
		for i: int in 90:
			if i == 10 and story == "a pause":
				for k: int in 20:
					ears.tick(STEP, duel.game, true)
			elif i in [10, 40] and story == "the end":
				duel.game.phase = Series.Phase.RESULT if i == 10 else Series.Phase.PLAY
			ears.tick(STEP, duel.game)
			heard.append(_layers(music))
			beats.append(fmod(music.get(&"_beat"), Music.PHRASE))
		var back := heard.find_custom(func(one: Vector4) -> bool: return one.y > 0.0)
		if story == "the end":
			if back not in range(40, 80) or not heard[39].is_equal_approx(Vector4(1, 0, 0, 0)):
				_fail("A round that ends right after the bell has the layers at %s, and in the next one the band is there on tick %d" % [heard[39], back - 40])
		elif absi(back - roundi(Sound.NOON / STEP)) > 1 or heard.slice(30, back).any(func(one: Vector4) -> bool: return one != Vector4.ZERO):
			_fail("After the bell and %s the band is back on tick %d, and before that they're at %s" % [story, back, heard[maxi(back, 1) - 1]])
		elif beats[back] != 0.0 or not heard[back].is_equal_approx(Vector4(1, 1, db_to_linear(Music.CLOSE_DB), 0)):
			_fail("After the bell and %s they come back at %s on beat %.2f" % [story, heard[back], beats[back]])
		ears.free()

	# All that is for a match's first sudden death and for any that could settle it. For the others the clock taps along until
	# the last tick, where the band takes a step back, and that and the bell are louder. After the bell it's in front again on a
	# beat, with the closing layer and on top of the rock.
	for story: String in ["the next one", "a fall", "match point", "a new match", "one that never came"]:
		duel = Duel.new(root, 600)
		ears = duel.ears
		var other := Duel.new(root, 600)
		var music: Node = ears.get(&"_music")
		var heard: Array[Vector4] = []
		var dips: Array[float] = []
		for again: bool in [false, true]:
			var game := other.game if again and story == "a new match" else duel.game
			if again and story == "a fall":
				game.arena.world = Rules.World.TILT
			elif again and story == "match point":
				game.scores[0] = game.to_win - 1
			ears.told.clear()
			ears.lifts.clear()
			heard.clear()
			dips.clear()
			for i: int in 340:
				ears.now = i
				game.elapsed = game.sudden - 4.0 + (i + 0.5) * STEP
				if i == 200:
					music.set(&"_dug", 0.0) # As if the canyon had fallen over only just now.
				if i == 240 and (again or story != "one that never came"):
					ears.event(&"sudden", -1, -1, Vector2.ZERO, 0)
				ears.tick(STEP, game)
				heard.append(_layers(music))
				dips.append(music.get(&"_dip"))
		var all := Vector4(1, 1, 0, 0)
		var lone := story in ["the next one", "a fall"]
		var tap := Sound.TAP_DB if lone else 0.0
		var last := Sound.LONE_DB if lone else 0.0
		if ears.told != {&"tock_high": [60, 180], &"tock_low": [120], &"toll": [240]} or ears.lifts != {&"tock_high": [tap, last], &"tock_low": [tap], &"toll": [last]}:
			_fail("Sudden death again, with %s: the clock and the bell strike at %s and are this much louder: %s" % [story, ears.told, ears.lifts])
		if not lone:
			if heard.slice(80, 295).any(func(one: Vector4) -> bool: return one != Vector4.ZERO):
				_fail("After %s nobody stops for sudden death: %s" % [story, heard[170]])
		else:
			var before := Vector4(db_to_linear(Music.FLOAT_DB), 0, 0, 1) if story == "a fall" else all
			var front := dips.find(0.0, 180)
			var beat: float = 60.0 / Music.TEMPOS[music.get(&"_song")] / STEP
			var closes := heard.find_custom(func(one: Vector4) -> bool: return one.z > 0.0, 60)
			if dips[178] or not dips[181] or front not in range(299, 302 + ceili(beat)):
				_fail("Sudden death again, with %s: the band steps back too soon (%s), or until tick %d" % [story, dips[178], front])
			elif not heard[239].is_equal_approx(before) or not heard[339].is_equal_approx(all + Vector4(0, 0, db_to_linear(Music.CLOSE_DB), 0)) or absi(closes - front) > 3:
				_fail("Sudden death again, with %s: first %s, then %s, and the closing layer from tick %d on, not %d" % [story, heard[239], heard[339], closes, front])
		ears.free()
		other.ears.free()


# How loud the calm layer, the band, the closing layer and the one from under the rock are.
func _layers(music: Node) -> Vector4:
	var voices: Array = music.get(&"_sets")[music.get(&"_live")]
	return Vector4(voices[0].volume_linear, voices[1].volume_linear, voices[2].volume_linear, voices[3].volume_linear)


# A power-up says what it is when somebody gets it, and from then on their sword sounds like it.
func _perks() -> void:
	var duel := Duel.new(root, 600)
	var ears := duel.ears
	for perk: int in Perks.Perk.values():
		var now := ears.now
		duel.game.perks.give(0, perk)
		duel.run(60)
		var cue := StringName("perk_" + str(Perks.Perk.find_key(perk)).to_lower())
		if ears.when(cue) != [now]:
			_fail("%s is somebody's on tick %d, and says so on %s" % [cue, now, ears.when(cue)])
	if ears.when(&"shed").size() != Perks.Perk.size() - Perks.MOST:
		_fail("Out of %d, somebody can carry %d, and %d drop" % [Perks.Perk.size(), Perks.MOST, ears.when(&"shed").size()])
	duel.game.event.emit(&"prize", -1, -1, Stage.MIDDLE, 0)
	duel.run(1)
	if ears.when(&"gleam") != [ears.now]:
		_fail("One comes up on tick %d with %s" % [ears.now, ears.when(&"gleam")])
	ears.free()

	# Two of them during a countdown, a while after its blocks have started. The second one makes the first step back, unless
	# it's only a computer's. The blocks and the music stay as they are.
	for source: int in [1, Controls.CPU]:
		duel = Duel.new(root, 600)
		ears = duel.ears
		duel.game.controls.seats[1].source = source
		duel.game.phase = Series.Phase.READY
		duel.game.clock = 0.0
		while not ears.when(&"count"):
			duel.run(1)
		var voices: Array[AudioStreamPlayer2D] = [ears.get(&"_groups")[&"round"][-1]]
		var levels := [voices[0].volume_db]
		for id: int in 2:
			duel.run(12)
			duel.game.perks.give(id, id)
			duel.run(1)
			voices.append(ears.get(&"_groups")[&"prize"][-1])
			levels.append(voices[-1].volume_db)
		var ringing := voices.map(func(voice: AudioStreamPlayer2D) -> float: return voice.volume_db)
		var softer := Sound.AMONG_DB if source == Controls.CPU else 0.0
		var due := [levels[0], levels[1] if softer else levels[2] - Sound.NEWER, levels[1] + softer]
		if range(3).any(func(i: int) -> bool: return absf(ringing[i] - due[i]) > 0.01) or ears.get(&"_hush") > 0.0:
			_fail("Two power-ups in a countdown, the second one %s: %s dB, not %s, with %s" % ["a computer's" if softer else "somebody's", ringing, due, ears.told])
		ears.free()

	# A giant's sword is lower, and with one in each hand they take turns.
	for kit: Array in [[], [Perks.Perk.DOUBLE], [Perks.Perk.TWIN], [Perks.Perk.GIANT]]:
		duel = Duel.new(root, 600, kit)
		for i: int in 2:
			duel.press(0, Controls.ATTACK)
			duel.run(40)
		var low := 1.0 / Sound.FOURTH if Perks.Perk.GIANT in kit else 1.0
		var due := {&"slash_deep": [low, low * (Sound.FOURTH if Perks.Perk.TWIN in kit else 1.0)]}
		if Perks.Perk.DOUBLE in kit:
			due[&"whirl"] = [1.0, 1.0]
		if Perks.Perk.GIANT in kit:
			due[&"heft"] = [1.0, 1.0]
		for cue: StringName in [&"slash_deep", &"whirl", &"heft"]:
			if duel.ears.pitches.get(cue, []) != due.get(cue, []):
				_fail("Two slashes with %s: %s" % [kit, duel.ears.pitches])
		duel.ears.free()

	# The second one they fetch makes the pair complete.
	duel = Duel.new(root, 600, [Perks.Perk.TWIN])
	Stage.rock(duel.game.arena, Vector2(560, Stage.FLOOR - 96), Vector2(576, Stage.FLOOR))
	for i: int in 2:
		duel.press(0, Controls.THROW)
		duel.run(40)
	var pair := duel.game.swords.filter(func(sword: Sword) -> bool: return sword.owner == 0)
	pair[1].pos.x -= 100
	for sword: Sword in pair:
		duel.game.fighters[0].center_on(sword.pos)
		duel.run(2)
	if duel.ears.pitches.get(&"fetch_deep", []) != [1.0, Sound.FOURTH]:
		_fail("Fetching two swords sounds like %s" % duel.ears.pitches)
	duel.ears.free()

	# Three fly, and that's one sound.
	duel = Duel.new(root, 600, [Perks.Perk.SPLIT, Perks.Perk.DOUBLE])
	duel.press(0, Controls.THROW)
	duel.run(80)
	for cue: StringName in [&"sling", &"fan", &"whirl", &"fly_deep"]:
		if duel.ears.when(cue).size() != 1 or duel.ears.when(cue) != duel.ears.when(&"sling"):
			_fail("A throw that is three sounds like %s" % duel.ears.told)
	duel.ears.free()

	# Three that are called home are one sound. Whoever they hit on the way hangs on a hook, and from then on nobody hears a blade
	# come nearer but the reel, until they lie at somebody's feet. If they dash off it, the sword rolls on without them, and if
	# they get off a beam beside it, it has been rolling all along.
	var bites := {
		"aside": {&"come_deep": 1},
		"caught": {&"come_deep": 1, &"hook": 1, &"reel": 1, &"hook_home": 1},
		"dashes": {&"come_deep": 2, &"hook": 1, &"reel": 1, &"hook_lost": 1},
		"beside": {&"come_deep": 1, &"hook": 1, &"reel": 1, &"hook_lost": 1},
	}
	for case: String in bites:
		duel = Duel.new(root, 500, [Perks.Perk.HOOK, Perks.Perk.SPLIT])
		ears = duel.ears
		var seats := duel.game.controls.seats
		var cut := case in ["caught", "dashes"]
		duel.game.rules.disarms = true
		Stage.rock(duel.game.arena, Vector2(960, Stage.FLOOR - 96), Vector2(976, Stage.FLOOR))
		duel.press(0, Controls.THROW)
		for i: int in 60:
			duel.run(1)
			if ears.when(&"sling"):
				duel.hold(1, Vector2(890, Stage.FLOOR - 200))
		ears.told.clear()
		if cut:
			duel.hold(1, Vector2(640, Stage.FLOOR - 16))
		seats[0].button(Controls.THROW, true)
		var both := 0
		var ride: Array[float] = []
		for i: int in 90:
			if not cut:
				duel.hold(1, Vector2(890, Stage.FLOOR - 200))
			if case == "dashes" and ears.when(&"hook") == [ears.now - 9]:
				seats[1].aim = Vector2.UP
				seats[1].button(Controls.DODGE, true)
				seats[1].button(Controls.DODGE, false)
			if case == "beside" and ears.when(&"tug") == [ears.now - 3]:
				duel.game.perks.hooked[1] = duel.game.swords.filter(func(sword: Sword) -> bool: return sword.spare)[0]
				duel.game.event.emit(&"hook", 0, 1, Stage.MIDDLE, 0)
				duel.game.perks.hooked.clear()
				duel.game.event.emit(&"unhook", 0, 1, Stage.MIDDLE, 0)
			duel.run(1)
			var held: Array = ears.get(&"_held").keys()
			for reel: AudioStreamPlayer2D in held.filter(_plays.bind("reel")):
				ride.append(reel.position.x)
				both += int(held.any(_plays.bind("come_deep")))
		seats[0].button(Controls.THROW, false)
		var heard := {}
		for cue: StringName in ears.told:
			if cue.get_slice("_", 0) in ["pull", "tug", "come", "palm", "home", "fetch", "reel", "hook"]:
				heard[cue] = ears.when(cue).size()
		var wanted: Dictionary = {&"pull": 1, &"tug": 1, &"palm_deep": 1}.merged(bites[case])
		# One fades out while the other begins, each time they take turns.
		if heard != wanted or ears.get(&"_held") or both > 4 * wanted[&"come_deep"]:
			_fail("Three swords with a hook are called home, and somebody is %s: %s, and for %d ticks both can be heard" % [case, ears.told, both])
		elif cut and (ears.when(&"hook")[0] - ears.when(&"disarm")[0] < Series.DISARM_FREEZE / STEP or ride[-1] >= ride[0]):
			_fail("They're yanked off their feet too soon, or the reel doesn't come along: %s, %s" % [ears.told, ride])
		ears.free()

	# On its way out it brings them by itself. Nobody has called it, so nothing is torn loose and nothing rolls nearer. Whoever had
	# no sword to lose lies on their back, and can be heard to get up again.
	for armed: bool in [true, false]:
		duel = Duel.new(root, 300, [Perks.Perk.HOOK])
		ears = duel.ears
		duel.game.rules.disarms = true
		if not armed:
			duel.game.fighters[1].sword.drop(Vector2(1000, Stage.FLOOR - 40))
			duel.run(30)
		ears.told.clear()
		duel.press(0, Controls.THROW)
		duel.run(110)
		var wanted := {&"sling": 1, &"fly_deep": 1, &"hook": 1, &"reel": 1, &"hook_home": 1, &"palm_deep": 1, &"disarm" if armed else &"up": 1}
		var heard := {}
		for cue: StringName in ears.told:
			if cue in wanted or cue == &"fetch_deep" or cue.get_slice("_", 0) in ["pull", "tug", "come", "home", "hook", "disarm", "up", "ko", "cut"]:
				heard[cue] = ears.when(cue).size()
		if heard != wanted or ears.get(&"_held"):
			_fail("A hook gets somebody %s a sword on its way out, and it sounds like %s" % ["with" if armed else "without", ears.told])
		ears.free()

	duel = Duel.new(root, 600, [Perks.Perk.BOUNCE])
	for x: int in [200, 400]:
		Stage.rock(duel.game.arena, Vector2(x, Stage.FLOOR - 96), Vector2(x + 16, Stage.FLOOR))
	# With a lid on, or it'd see its owner and come back.
	Stage.rock(duel.game.arena, Vector2(200, Stage.FLOOR - 128), Vector2(416, Stage.FLOOR - 112))
	duel.hold(0, Vector2(300, Stage.FLOOR - 16))
	duel.press(0, Controls.THROW)
	for i: int in 60:
		duel.run(1)
		if duel.ears.when(&"sling"):
			duel.hold(0, Vector2(300, Stage.FLOOR - 200)) # Out of its way, or they'd catch it.
	var climbs: Array = duel.ears.pitches.get(&"ricochet", [])
	if climbs.size() != Perks.BOUNCES or climbs[0] >= climbs[1] or climbs[1] >= climbs[2]:
		_fail("A sword bounces %d times, at these pitches: %s" % [Perks.BOUNCES, climbs])
	duel.ears.free()

	# Two holes a tick are one growl, and that's all there is to hear of the rock.
	duel = Duel.new(root, 600, [Perks.Perk.PIERCE])
	Stage.rock(duel.game.arena, Vector2(560, Stage.FLOOR - 96), Vector2(800, Stage.FLOOR), Stage.Ground.DIRT)
	duel.press(0, Controls.THROW)
	duel.run(44)
	var growls := duel.ears.when(&"bore")
	if growls.size() < 2 or growls.size() > 3 or duel.ears.told.keys().any(func(cue: String) -> bool: return cue.begins_with("dig")):
		_fail("A sword goes through 240 px of dirt with %s" % duel.ears.told)
	duel.ears.free()

	# It hums until it blows up. Whoever is close feels that, and the hole it leaves has nothing to add.
	duel = Duel.new(root, 600, [Perks.Perk.BLAST])
	ears = duel.ears
	Stage.rock(duel.game.arena, Vector2(560, Stage.FLOOR - 96), Vector2(656, Stage.FLOOR), Stage.Ground.DIRT)
	var rumble := Rumble.new(duel.game.controls)
	var felt := {}
	rumble.series = duel.game
	rumble.shake = func(pad: int, _heavy: float, _light: float, _seconds: float) -> void: felt.get_or_add(pad, []).append(ears.now)
	duel.game.event.connect(rumble.event)
	duel.press(0, Controls.THROW)
	while not ears.when(&"boom") and ears.now < 90:
		duel.hold(1, Vector2(520, Stage.FLOOR - 66)) # Over it, and just within reach.
		duel.run(1)
		rumble.tick(STEP)
	# The bang goes on while the picture stands still, and they burst after that.
	var bang := ears.now
	var rest := _rest(ears)
	duel.run(20)
	var hums := ears.when(&"hum")
	if hums != ears.when(&"stick_deep").slice(0, 1) or ears.when(&"boom") != [bang] or rest <= Sound.SILENT_DB:
		_fail("A sword blows somebody up with %s, and the rest is at %.1f dB" % [ears.told, rest])
	elif ears.when(&"ko_blow") != [bang + roundi(Series.LAST_FREEZE / STEP)]:
		_fail("A sword blows up on tick %d, and somebody bursts on %s" % [bang, ears.when(&"ko_blow")])
	elif hums[0] not in felt.get(1, []) or hums[0] in felt.get(0, []):
		_fail("A sword starts to hum on tick %d, and that can be felt on %s" % [hums[0], felt])
	elif ears.lifts[&"ko_blow"] != [Sound.BANG_KO_DB]:
		_fail("Somebody a sword blows up doesn't make room for the bang: %s" % [ears.lifts[&"ko_blow"]])
	if ears.when(&"cut") or ears.told.keys().any(func(cue: String) -> bool: return cue.begins_with("dig")):
		_fail("A sword blows somebody up with %s" % ears.told)
	for i: int in 3:
		duel.game.perks.fuses.append(Perks.Fuse.new(duel.game.fighters[0].sword, Stage.MIDDLE, Perks.BLAST))
		duel.game.event.emit(&"hum", 0, -1, Stage.MIDDLE, roundi(Perks.BLAST))
	if ears.when(&"hum").size() != 2:
		_fail("Three swords that stick together hum %d times" % (ears.when(&"hum").size() - 1))
	ears.free()


func _fuses() -> void:
	# However long it has, its hum is all the way up when it's over. If its owner is quicker, that's all there is to hear.
	for left: float in [Perks.FUSE, Perks.FUSE_LOST]:
		var lost := Duel.new(root, 600)
		var fuses := lost.game.perks.fuses
		var fuse := Perks.Fuse.new(lost.game.fighters[0].sword, Stage.MIDDLE, Perks.BLAST)
		fuse.left = left
		fuse.whole = left
		fuses.append(fuse)
		lost.game.event.emit(&"hum", 0, -1, Stage.MIDDLE, roundi(Perks.BLAST))
		var voice: AudioStreamPlayer2D = lost.ears.get(&"_groups")[&"fuse"][-1]
		if not voice.playing or absf(voice.stream.get_length() - left) > 0.02:
			_fail("A sword that blows up in %.2f s hums for %.2f s" % [left, voice.stream.get_length() if voice.stream else 0.0])
		fuses.clear()
		for i: int in 8:
			lost.ears.tick(STEP, lost.game)
		if voice.playing:
			_fail("A sword that has %.2f s left hums on after it has been picked up" % left)
		# Another one that sticks a bit later can be heard too.
		fuses.append(fuse)
		fuse.left -= 0.15
		fuses.append(Perks.Fuse.new(lost.game.fighters[1].sword, Stage.MIDDLE, Perks.BLAST))
		lost.game.event.emit(&"hum", 1, -1, Stage.MIDDLE, roundi(Perks.BLAST))
		if not lost.ears.when(&"hum"):
			_fail("While a sword hums for %.2f s, nobody hears another one" % left)
		lost.ears.free()

	# The two beams beside a sword only pop, and the big bang after them is as big as ever.
	var duel := Duel.new(root, 600)
	var ears := duel.ears
	for value: float in [Perks.POP, Perks.POP, Perks.BLAST]:
		ears.now += 1
		var at := Vector2(500 + 60 * ears.now, 600)
		duel.game.event.emit(&"boom", 0, -1, at, roundi(value))
		duel.game.event.emit(&"dig", 0, -1, at, roundi(value * Perks.CRATER))
		ears.tick(STEP, duel.game)
	if ears.when(&"bulb") != [1, 2] or ears.when(&"boom") != [3] or ears.lifts[&"boom"] != [0.0] \
			or ears.told.keys().any(func(cue: String) -> bool: return cue.begins_with("dig")):
		_fail("Two beams and their sword blow up with %s at %s dB" % [ears.told, ears.lifts])
	ears.free()


# Everybody can hear who has the golden sword, when nobody has it any more and where it is then. In anybody's hand it sounds
# like gold, and after that they hear their own sword again. What it earns makes no sound.
func _golden() -> void:
	var duel := _with_gold(400)
	var ears := duel.ears
	Stage.rock(duel.game.arena, Vector2(800, Stage.FLOOR - 96), Vector2(816, Stage.FLOOR))
	for bit: int in [Controls.ATTACK, Controls.THROW]:
		duel.press(0, bit)
		duel.run(60)
	# Their own is still where they took the golden one, and leaps into their hand.
	duel.press(0, Controls.ATTACK)
	duel.run(30)
	var once: Array[StringName] = [&"take_gold", &"slash_gold", &"fly_gold", &"stick_gold", &"fetch_deep", &"slash_deep"]
	if once.any(func(cue: StringName) -> bool: return ears.when(cue).size() != 1) or ears.when(&"lost_gold"):
		_fail("Somebody takes the golden sword, slashes, throws it and slashes with their own: %s" % ears.told)
	ears.free()

	# However they lose it, that's heard once the picture moves on, and their own is still where it was.
	for way: StringName in [&"disarm", &"ko", &"knock", &"boop"]:
		duel = _with_gold(50)
		ears = duel.ears
		var body := duel.game.fighters[0]
		var rival := duel.game.fighters[1]
		var lost := []
		duel.game.rules.disarms = way == &"disarm"
		duel.game.event.connect(func(kind: StringName, _actor: int, _target: int, _at: Vector2, _value: int) -> void:
			if kind == way:
				lost.append(ears.now))
		if way == &"knock":
			rival.sword.drop(Vector2(1000, Stage.FLOOR - 40))
		if way == &"boop":
			rival.center_on(body.center() - Vector2(0, 130))
			rival.ground = null
		else:
			duel.press(1, Controls.ATTACK)
		var still := 0
		while ears.now < 200 and not ears.when(&"stick_gold"):
			duel.run(1)
			still += int(duel.game.freeze > 0.0001 and lost and not ears.when(&"lost_gold"))
		var heard := ears.when(&"lost_gold")
		if lost.size() != 1 or heard.size() != 1 or heard[0] - lost[0] - still not in [1, 2] or ears.lifts[&"lost_gold"] != [0.0] or ears.when(&"lost_deep") or ears.when(&"stick_gold").size() != 1:
			_fail("Somebody loses the golden sword with %s on %s, and after %d ticks it moves on: %s, %s" % [way, lost, still, ears.told, ears.lifts])
		ears.free()

	# None of it is softer when it's only between computers. If nobody wants it, it can be heard where it stands next.
	duel = _with_gold(600)
	ears = duel.ears
	ears.told.clear()
	ears.lifts.clear()
	duel.game.controls.seats[0].source = Controls.CPU
	var gold := duel.game.job.sword
	gold.plant(Stage.MIDDLE)
	for deed: Array in [[&"fetch", 0, 1], [&"carry", 0, 1], [&"point", 0, 2], [&"drop", 0, 0], [&"stick", 0, 2], [&"move", -1, 0]]:
		ears.event(deed[0], deed[1], -1, gold.pos, deed[2])
		ears.tick(STEP, duel.game)
	if ears.lifts != {&"take_gold": [0.0], &"lost_gold": [0.0], &"stick_gold": [0.0], &"here_gold": [0.0]}:
		_fail("A computer takes the golden sword and loses it, this much louder than usual: %s" % ears.lifts)
	ears.free()


# The golden sword is like a cork. As long as nobody has it, the band is stuck in the rock below it, from the start and as soon
# as somebody loses it. Whoever pulls it out lets them out on the first beat after it pops, and they never lose count. If the
# canyon lies on them too, they need some time to dig first.
func _corked() -> void:
	var stuck := Vector4(0, 0, 0, db_to_linear(Music.STUCK_DB))
	for there: bool in [false, true]:
		var duel := Duel.new(root, 600, [], Series.Mode.PAY)
		var music: Node = duel.ears.get(&"_music")
		duel.game.arena.world = Rules.World.TILT if there else Rules.World.NORMAL
		var buried := Vector4(db_to_linear(Music.FLOAT_DB), 0, 0, 1)
		var all := Vector4(1, 1, 0, 0)
		var heard: Array[Vector4] = []
		var beats: Array[float] = []
		for i: int in 600:
			var free := i < 95 or i in range(200, 205) or i in range(310, 400) or i in range(404, 470)
			if not free and not duel.game.job.carrier:
				duel.ears.event(&"fetch", 0, -1, Stage.MIDDLE, 1)
			duel.game.job.carrier = null if free else duel.game.fighters[0]
			duel.ears.tick(STEP, duel.game)
			heard.append(_layers(music))
			beats.append(music.get(&"_beat"))
		var songs := {90: stuck, 190: buried if there else all, 300: all, 320: stuck, 390: stuck, 415: stuck, 465: stuck, 590: all}
		for i: int in songs:
			if not heard[i].is_equal_approx(songs[i]):
				_fail("Nobody has the golden sword until 95, from 200 to 205, 310 to 400 and 404 to 470, and on tick %d%s it sounds like %s" % [i, " of a map on its back" if there else "", heard[i]])
		var beat: float = 60.0 / Music.TEMPOS[music.get(&"_song")] / STEP
		# The first time, the next beat comes too early for them, the second time just in time.
		for pull: int in ([470] if there else [95, 470]):
			var out := pull
			while out < pull + 90 and heard[out].y == 0.0:
				out += 1
			if absf(beats[out] - ceilf(beats[pull - 1] + Sound.POPS / STEP / beat)) > 0.1:
				_fail("Somebody pulls out the golden sword on tick %d and beat %.2f, and the band is out on beat %.2f" % [pull, beats[pull], beats[out]])
		if not there and heard.slice(205, 300).any(func(layers: Vector4) -> bool: return layers.y == 0.0):
			_fail("Nobody has the golden sword for five ticks, and the band is gone for longer")
		for i: int in range(20, beats.size()):
			if absf(wrapf(beats[i] - beats[i - 1], -1.0, 1.0) - 1.0 / beat) > 0.001:
				_fail("The band loses count on tick %d, between beat %.2f and %.2f" % [i, beats[i - 1], beats[i]])
				break
		duel.ears.free()


# Two people this far apart, and the first one has the golden sword.
func _with_gold(apart: float) -> Duel:
	var duel := Duel.new(root, apart, [], Series.Mode.PAY)
	var gold := duel.game.job.sword
	gold.owner = -1
	gold.plant(duel.game.fighters[0].pos)
	duel.game.swords.append(gold)
	duel.run(60) # It holds against everything for a moment.
	return duel


# What bursts out of the piñata says when anyone can have it, once. If someone was waiting for it up there, it's gone.
func _parachutes() -> void:
	for waiting: bool in [false, true]:
		var inputs := Controls.new()
		for i: int in 2:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.pinata = true
		var game := Series.new(inputs, 57, Series.Mode.SLAYER, rules)
		var arena := Stage.room(game.arena)
		var pad := Series.Arena.Pickup.new([Stage.MIDDLE], [Stage.MIDDLE], 57, rules)
		pad.cooldown = 0.0
		arena.pickups.append(pad)
		for i: int in 2:
			game.fighters[i] = Fighter.new(i, i, arena.spawns[i], arena)
		game.phase = Series.Phase.PLAY
		game.step(STEP)
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		var prize := game.pinata
		prize.bands = 1
		prize.whack(Vector2.UP)
		game.event.emit(&"whack", 0, -1, prize.pos, 0)
		var voices: Array = sound.get(&"_groups")[&"prize"]
		var early := 0
		for i: int in 90:
			var ready := prize.catchable()
			if not ready:
				early = _playing(voices, "whack_chute")
				if waiting:
					game.fighters[0] = Fighter.new(0, 0, prize.pos + Vector2(0, Fighter.HALF_HEIGHT), arena)
			game.step(STEP)
			sound.tick(STEP, game)
			if prize.catchable() and not ready and _playing(voices, "whack_chute") != int(not waiting):
				_fail("The parachute opens %d times as the prize can be caught. Someone was waiting for it: %s" % [_playing(voices, "whack_chute"), waiting])
		if early or _playing(voices, "whack_chute") != int(not waiting) or (game.pinata != prize) != waiting:
			_fail("The parachute opened %d times too soon and %d in all" % [early, _playing(voices, "whack_chute")])
		sound.free()


# Someone catches a shot and sends it back. However long it hangs there, they swing and push so that both end as it leaves,
# and nobody has blocked anything, however perfect it was. Each side has its own way of doing that. Once it has gone back
# and forth, the crowd holds its breath until it gets somebody, or until it's gone and they're all sorry.
func _tennis() -> void:
	const AT := Vector2(640, 400)
	var inputs := Controls.new()
	for i: int in 2:
		inputs.seats[i].assign(i)
	var game := Series.new(inputs, 57, Series.Mode.SLAYER)
	game.phase = Series.Phase.PLAY
	for rally: Array in [[0, 1, "cry_low", true], [1, 2, "huff_low", false], [0, 3, "cry_mid", true], [1, 8, "huff_top", false]]:
		var side: int = rally[0]
		var returns: int = rally[1]
		var watched := returns >= Sound.WATCHED
		var gear: Array = [["swing_strings", "rally_hit", "rally"], ["swing_pan", "rally_pan", "rally_fry"]][side]
		var wanted: Array = gear + [rally[2]] + (["breath"] if watched else [])
		wanted.sort()
		var sound := _sound()
		sound.tick(STEP, game)
		var voices: Array = sound.get(&"_groups")[&"rally"]
		if watched: # The same breath goes on from one return to the next.
			_send_back(game, sound, 1 - side, returns - 1)
			sound.tick(STEP, game)
			for voice: AudioStreamPlayer2D in voices:
				if not _plays(voice, "breath"):
					voice.stop()
			sound.get(&"_queue").clear()
		var ball := _send_back(game, sound, side, returns)
		var hangs := -ball.age
		var swung := INF # When the swing is over, and the push.
		var pushed := INF
		var hit := INF
		for i: int in 30:
			sound.tick(STEP, game)
			for voice: AudioStreamPlayer2D in voices:
				if is_inf(swung) and _plays(voice, gear[0]):
					swung = i * STEP + voice.stream.get_length() / voice.pitch_scale
				if is_inf(pushed) and _plays(voice, rally[2]):
					pushed = i * STEP + Sound.LEADS[rally[2].get_slice("_", 1)] / voice.pitch_scale
				if is_inf(hit) and _plays(voice, gear[1]):
					hit = i * STEP
		if absf(hit - hangs) > STEP or absf(swung - hangs) > 2 * STEP or absf(pushed - hangs) > 2 * STEP or _heard(sound, &"guard"):
			_fail("The ball leaves after %f s, the swing ends after %f s, the push after %f s and the hit comes after %f s, with %s" % [hangs, swung, pushed, hit, _heard(sound, &"guard")])
		var heard := _heard(sound, &"rally")
		heard.sort()
		if heard != wanted:
			_fail("P%d sends a ball back for the %dth time with %s, not %s" % [side + 1, returns, heard, wanted])
		if _heard(sound, &"ammo") != (["ammo_shell"] if returns == 1 else []):
			_fail("Return %d puts %s in the gun of whoever caught it" % [returns, _heard(sound, &"ammo")])
		if rally[3]:
			game.how = &"rally"
			sound.event(&"ko", side, 1 - side, AT, 0)
			game.how = &""
		game.pulses.clear()
		game.cause = null
		for i: int in 30:
			sound.tick(STEP, game)
		if rally[3] and _heard(sound, &"how") != ["how_match" if returns >= Sound.MATCH_POINT else "how_rally"]:
			_fail("A knockout by a ball that was sent back %d times sounds like %s" % [returns, _heard(sound, &"how")])
		if _playing(voices, "breath") or _playing(voices, "pity") != int(watched and not rally[3]):
			_fail("After %d returns the crowd goes on with %s. The ball got somebody: %s" % [returns, _heard(sound, &"rally"), rally[3]])
		sound.free()


# Whoever hit it last is still grunting as the next one catches it. That's over at once then, but the crowd goes on.
func _grunts() -> void:
	var inputs := Controls.new()
	for i: int in 2:
		inputs.seats[i].assign(i)
	var game := Series.new(inputs, 57, Series.Mode.SLAYER)
	game.phase = Series.Phase.PLAY
	var sound := _sound()
	sound.tick(STEP, game)
	var voices: Array = sound.get(&"_groups")[&"rally"]
	for returns: int in range(Sound.WATCHED, Sound.LONGEST):
		var side := returns % 2
		var grunt: String = Sound.GEAR[side][3]
		_send_back(game, sound, side, returns)
		for i: int in 20:
			sound.tick(STEP, game)
		var loud := voices.filter(func(voice: AudioStreamPlayer2D) -> bool: return _plays(voice, grunt)).map(func(voice: AudioStreamPlayer2D) -> float: return voice.volume_db)
		_send_back(game, sound, 1 - side, returns + 1)
		for i: int in 3:
			sound.tick(STEP, game)
		var left := voices.filter(func(voice: AudioStreamPlayer2D) -> bool: return _plays(voice, grunt)).map(func(voice: AudioStreamPlayer2D) -> float: return voice.volume_db)
		if loud.size() != 1 or left.size() != 1 or absf(loud[0] - left[0] - 3 * Sound.FADE_DB) > 0.01 or not _playing(voices, "breath"):
			_fail("%s number %d is at %s dB, and at %s dB once the next one has caught the ball, with %s" % [grunt, returns, loud, left, _heard(sound, &"rally")])
		for voice: AudioStreamPlayer2D in voices:
			if not _plays(voice, "breath"):
				voice.stop()
		sound.get(&"_queue").clear()
	sound.free()


# Someone catches a whole fan at once, perfectly, and it's on its way back.
func _send_back(game: Series, sound: Sound, side: int, returns: int) -> Series.Rally:
	const AT := Vector2(640, 400)
	var ball := Series.Rally.new(game.fighters[side], game.fighters[1 - side], returns)
	game.pulses.clear()
	game.pulses.append(ball)
	game.cause = ball
	game.fighters[side].refill_flash = 0.22 if returns == 1 else 0.0
	for i: int in 3:
		sound.event(&"absorb", side, 1 - side, AT, 0)
	sound.event(&"perfect", side, 1 - side, AT, 0)
	sound.event(&"rally", side, 1 - side, AT, returns)
	return ball


# Dynamite draws breath for exactly as long as it burns, in slow motion and after the round too, and goes off once, hole
# and all. If the canyon turns it goes out. Whoever is close to it feels it burn, and everyone feels it go off, P2 the
# most: it blows them away, and they yodel until they land.
func _dynamite() -> void:
	for then: StringName in [&"", &"slow", &"over", &"turn"]:
		var inputs := Controls.new()
		for i: int in 2:
			inputs.seats[i].assign(i)
		var game := Series.new(inputs, 91, Series.Mode.SLAYER)
		var arena := Stage.clear(game.arena)
		Stage.rock(arena, Vector2(0, Stage.FLOOR), Vector2(1280, Stage.FLOOR + 24))
		Stage.rock(arena, Vector2(640, 440), Vector2(736, Stage.FLOOR), Stage.Ground.DIRT)
		arena.ground.settle()
		var cell := arena.ground.cell_at(Vector2(644, 604))
		var charge := Stage.Arena.Charge.new(arena.ground, cell.x, cell.y, Vector2i.LEFT)
		game.fighters = [Fighter.new(0, 0, Vector2(600, Stage.FLOOR), arena), Fighter.new(1, 1, Vector2(500, Stage.FLOOR), arena)]
		game.phase = Series.Phase.PLAY
		if then == &"slow":
			arena.set_world(Rules.World.SLOW)
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		var rumble := Rumble.new(inputs)
		var felt := {}
		rumble.shake = func(pad: int, heavy: float, _light: float, _seconds: float) -> void: felt[pad] = maxf(heavy, felt.get(pad, 0.0))
		rumble.series = game
		game.event.connect(rumble.event)
		arena.set_off(charge, 1)
		var burns := INF # How long the fuse goes on, going by its clip and by when it goes off.
		var bang := INF
		var near := []
		var flies := 0
		var sings := 0
		var astray := 0
		for i: int in 170 if then == &"slow" else 95: # The next map would come after that.
			if i == 10 and then == &"over":
				game.phase = Series.Phase.RESULT
				game.clock = 0.0
			if i == 10 and then == &"turn":
				game.pulses.clear()
			game.step(STEP)
			sound.tick(STEP, game)
			rumble.tick(STEP)
			flies += int(game.fighters[1].flung)
			sings += int("fling_rooster" in _heard(sound, &"fuse"))
			for voice: AudioStreamPlayer2D in sound.get(&"_groups")[&"fuse"]:
				if game.fighters[1].flung and _plays(voice, "fling_rooster") and voice.position != sound.call(&"_spot", game.fighters[1].center()):
					astray += 1
			if not i:
				near = felt.keys()
				for voice: AudioStreamPlayer2D in sound.get(&"_groups")[&"fuse"]:
					if voice.playing:
						burns = voice.stream.get_length() / voice.pitch_scale
			if is_inf(bang) and _heard(sound, &"blast"):
				bang = i * STEP
				if _heard(sound, &"rock"):
					_fail("Dynamite goes off with %s" % [_heard(sound, &"rock")])
			if then == &"turn" and i == 20 and _heard(sound, &"fuse"):
				_fail("Dynamite goes on burning in a canyon that turns")
		if near != [0]:
			_fail("Dynamite burns next to P1, and pads %s shake" % [near])
		var wanted := [[], []] if then == &"turn" else [["blast"], [] if then == &"over" else ["how_blast"]]
		if [_heard(sound, &"blast"), _heard(sound, &"how")] != wanted or _heard(sound, &"fuse"):
			_fail("Dynamite (%s) ends with %s, %s and %s" % [then, _heard(sound, &"blast"), _heard(sound, &"how"), _heard(sound, &"fuse")])
		if then != &"turn" and (absf(burns - bang) > 2 * STEP or felt.size() != 2):
			_fail("Dynamite (%s) burns for %f s and goes off after %f s, and pads %s feel it" % [then, burns, bang, felt.keys()])
		# The voice takes a few ticks to die away.
		if then != &"turn" and (flies < 10 or sings < flies or sings > flies + 5 or astray or felt.get(1) != Rumble.KICK[0][0]):
			_fail("Dynamite (%s) sends P2 flying for %d ticks. They yodel for %d, are elsewhere for %d and feel %s" % [then, flies, sings, astray, felt])
		sound.free()


# Whoever dies at night drums their fingers on the ground until they leap out. A bite has a last word of its own, and so
# has the zombie that gets shot. If the walls get there first, the lid goes on. The third side has no voice of its own.
func _zombies() -> void:
	for then: StringName in [&"shot", &"bite", &"walls"]:
		var inputs := Controls.new()
		for i: int in 3:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.zombies = true
		var game := Series.new(inputs, 107, Series.Mode.LAST, rules)
		var arena := Stage.clear(game.arena)
		Stage.rock(arena, Vector2(0, Stage.FLOOR), Vector2(1280, Stage.FLOOR + 24))
		arena.night = true
		for i: int in 3:
			game.fighters[i] = Fighter.new(i, i, Vector2([700, 600, 100][i], Stage.FLOOR), arena)
		game.phase = Series.Phase.PLAY
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		var play := func(ticks: int) -> void:
			for i: int in ticks:
				game.step(STEP)
				sound.tick(STEP, game)
		var shoot := func(at: Vector2) -> void:
			game.pulses.append(Series.Cast.Pulse.new(game.fighters[0], at, Vector2.RIGHT))
		shoot.call(game.fighters[2].center())
		play.call(70)
		if _heard(sound, &"grave") != ["hand"]:
			_fail("P3 has a hand out of the ground, and it sounds like %s" % [_heard(sound, &"grave")])
		if then == &"walls":
			game.elapsed = (Series.SHRINK + Series.BLACKOUT) / 2
			play.call(10)
			if _heard(sound, &"grave") != ["lid"]:
				_fail("The walls go over P3's grave with %s" % [_heard(sound, &"grave")])
			sound.free()
			continue
		play.call(60)
		if _heard(sound, &"grave") != ["rise_coyote"]:
			_fail("P3 is out of the ground, and that sounds like %s" % [_heard(sound, &"grave")])
		var ghoul := game.fighters[2]
		if then == &"shot":
			shoot.call(ghoul.center())
		else:
			game.fighters[1] = Fighter.new(1, 1, ghoul.pos + ghoul.velocity * STEP, arena)
		play.call(40)
		var word: String = _heard(sound, &"how")[-1]
		if word != ("how_undead" if then == &"shot" else "how_bite") or ("bite" in _heard(sound, &"grave")) != (then == &"bite"):
			_fail("A %s ends with %s and %s" % [then, word, _heard(sound, &"grave")])
		sound.free()
	# A head that's lost for good doesn't come out of its box like one that somebody can bring home.
	for lost: int in 2:
		var sound := _sound()
		sound.event(&"pop", 0, 1, Sound.CENTRE, lost)
		for i: int in 10:
			sound.tick(STEP, null)
		if _heard(sound, &"head") != ["pop_lost" if lost else "pop"]:
			_fail("A head comes off%s with %s" % [" for good" if lost else "", _heard(sound, &"head")])
		sound.free()


# Whoever digs along under the floor scratches busily when they're quick and now and then when they lie still, and not once
# more after their hand has come up. Even the quickest hand has two scratches before it.
func _moles() -> void:
	var counts: Array[int] = []
	for speed: float in [0.0, Sound.FULL_SPEED]:
		var inputs := Controls.new()
		for i: int in 2:
			inputs.seats[i].assign(i)
		var game := Series.new(inputs, 107, Series.Mode.LAST)
		game.phase = Series.Phase.PLAY
		var sound := _sound()
		sound.tick(STEP, game)
		var grave := Fighter.Grave.new(Vector2(400, Stage.FLOOR - Fighter.HALF_HEIGHT), Vector2.UP, 1)
		game.fighters[1].grave = grave
		sound.event(&"burrow", game.fighters[1].id, -1, grave.pos, 0)
		var voices: Array = sound.get(&"_groups")[&"grave"]
		var last: AudioStreamPlayer2D = voices[-1]
		var count := 0
		for i: int in 42:
			grave.pos.x += speed * STEP
			sound.tick(STEP, game)
			if voices[-1] != last:
				last = voices[-1]
				count += 1
				if not _plays(last, "burrow") or absf(last.position.x - game.arena.on_screen(grave.pos).x) > 1:
					_fail("Someone digs along at %s, and that's %s at %s" % [grave.pos, last.stream.resource_path, last.position])
			if i == 11 and count < 2:
				_fail("A hand can come up by now, and there's been %d scratch" % count)
		counts.append(count)
		grave.out = STEP
		for i: int in 6:
			sound.tick(STEP, game)
		if _heard(sound, &"grave") or voices[-1] != last:
			_fail("Their hand is up, but they still dig with %s" % [_heard(sound, &"grave")])
		sound.free()
	if counts[0] < 2 or counts[1] < 2 * counts[0]:
		_fail("Someone under the floor scratches %d times lying still and %d times on the move" % counts)


# Whoever takes the gold back whistles like a kettle until they let fly. It turns over in the air, all the way across the
# speakers, until it meets a head, somebody catches it or it runs into a wall. Off a head it flies on, and lands harder.
func _gold() -> void:
	for then: String in ["how_gold", "carry_catch", "carry_snatch", "drop"]:
		var inputs := Controls.new()
		for i: int in 3:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.throw_gold = true
		var game := Series.new(inputs, 5, Series.Mode.PAY, rules)
		var arena := Stage.room(game.arena)
		Stage.rock(arena, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
		if then == "drop":
			Stage.rock(arena, Vector2(800, Stage.FLOOR - 64), Vector2(808, Stage.FLOOR))
		arena.circuit.assign([arena.platforms[0]])
		game.job = Series.Objective.new(arena, game.mode)
		game.fighters = [
			Fighter.new(0, 0, Vector2(640, Stage.FLOOR), arena), Fighter.new(1, 1, Vector2(900, Stage.FLOOR), arena),
			Fighter.new(2, 0, Vector2({"carry_catch": 780, "how_gold": 560}.get(then, 1200), Stage.FLOOR), arena),
		]
		game.phase = Series.Phase.PLAY
		game.job.carrier = game.fighters[0]
		game.job.gold = null
		game.job.held = 1.0
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		inputs.seats[0].aim = Vector2.RIGHT
		inputs.seats[1].aim = Vector2.LEFT
		var said: Array[String] = []
		var path: Array[float] = []
		var flies := 0
		var since := 0
		var landed := 0
		var ends := [then, "drop"] if then == "how_gold" else [then]
		for i: int in 130 if then == "how_gold" else 75:
			inputs.seats[0].button(Controls.ATTACK, i < 25)
			for key: int in [Controls.LEFT, Controls.DODGE]:
				inputs.seats[1].button(key, then == "carry_snatch" and i in range(33, 43))
			game.step(STEP)
			inputs.end_tick()
			sound.tick(STEP, game)
			flies += int(game.job.gold and game.job.gold.hot)
			since += int(not game.fighters[1].hp)
			for cue: String in _heard(sound, &"arm") + _heard(sound, &"job") + _heard(sound, &"how"):
				if cue not in said and cue != "point_pay":
					said.append(cue)
			for voice: AudioStreamPlayer2D in sound.get(&"_groups")[&"job"]:
				if _plays(voice, "hurl"):
					path.append(voice.position.x)
				elif _plays(voice, "drop") and voice.pitch_scale < 0.95 and not landed:
					landed = since
		if said != ["heave", "boil", "hurl"] + ends:
			_fail("The gold flies, and that's %s, which should end in %s" % [said, ends])
		if then == "how_gold" and landed not in range(45, 70):
			_fail("Gold that came off a head lands %d ticks later" % landed)
		# The voice takes a few ticks to die away.
		if flies < 5 or path.size() < flies or path.size() > flies + 8 or path[-1] - path[0] < 10 * (flies - 1):
			_fail("The gold (%s) flies for %d ticks. It's heard for %d, from %s to %s" % [then, flies, path.size(), path[0], path[-1]])
		sound.free()


# A stone head has only one mouth, and it's wherever the stone is by now. What comes out of it depends on what it runs
# into and over. If somebody hits it again on the same side right away it has nothing to add. After the round that's all only
# a joke. Once it has burst, nothing here holds on to it.
func _rollers() -> void:
	const LIES := Vector2(644, Stage.FLOOR - 36)
	const LEDGE := Vector2(100, 488)
	for way: Array in [
		# What comes next, what's in its way, when it's hit again and which way that sends it, and everything that makes it say.
		["nothing", 0, {}, ["rev", "roll", "roller_trundle", "roller_whoa", "smash"]],
		["dirt", Stage.Ground.DIRT, {}, ["rev", "roll", "ram", "roller_gargle", "roller_trundle", "roller_whoa", "smash"]],
		["bedrock", Stage.Ground.BEDROCK, {}, ["rev", "roll", "ram_hard", "roller_trundle", "roller_whoa", "smash"]],
		["P2", 0, {}, ["rev", "roll", "roller_trundle", "roller_whoa", "how_roll", "roller_sorry"]],
		["another shot", 0, {12: 1, 60: 1}, ["rev", "roll", "roller_trundle", "roller_whoa", "roll_again", "smash"]],
		["a shot from the other side", 0, {12: -1}, ["rev", "roll_again", "roll", "roller_trundle", "roller_whoa", "smash"]],
		["a shot from the front", 0, {48: -1}, ["rev", "roll", "roller_trundle", "roller_whoa", "roll_again", "smash"]],
		["the end of the round", 0, {}, ["rev", "roll", "roller_trundle", "roller_whoa"]],
	]:
		var inputs := Controls.new()
		for i: int in 2:
			inputs.seats[i].assign(i)
		var game := Series.new(inputs, 91, Series.Mode.SLAYER)
		var arena := Stage.clear(game.arena)
		arena._sides.erase(Rules.World.ROLL) # Nothing here is on the back of anything.
		Stage.rock(arena, Vector2(0, Stage.FLOOR), Vector2(1280, Stage.FLOOR + 24))
		Stage.rock(arena, Vector2(40, LEDGE.y), Vector2(264, LEDGE.y + 8))
		if way[1]:
			Stage.rock(arena, Vector2(760, 440), Vector2(960, Stage.FLOOR), way[1])
		arena.ground.settle()
		arena.ground.lay_stone(LIES)
		arena.stones = [LIES]
		arena.spawns.assign([LEDGE, LEDGE + Vector2(100, 0)])
		arena.reserve_spawns.assign(arena.spawns)
		game.fighters = [Fighter.new(0, 0, LEDGE, arena), Fighter.new(1, 1, Vector2(800, Stage.FLOOR) if way[0] == "P2" else arena.spawns[1], arena)]
		game.phase = Series.Phase.PLAY
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		arena.dig(LIES - Vector2(44, 0), 21, Stage.Ground.YIELD, 0)
		var gone: WeakRef = weakref(arena.rollers[0])
		var voices: Array = sound.get(&"_groups")[&"roller"]
		var held: Dictionary = sound.get(&"_held")
		var said: Array[String] = []
		var astray := 0
		var late: bool = way[0] == "the end of the round"
		var level: float = Sound.MIX[&"roller"][1] + Sound.PLACED_DB + (Sound.JOKE_DB if late else 0.0)
		for i: int in 90 if late else 420:
			if i == 10 and late:
				game.phase = Series.Phase.RESULT
				game.clock = 0.0
			if i in way[2]:
				arena.dig(arena.rollers[0].pos - Vector2(44 * way[2][i], 0), 21, Stage.Ground.YIELD, 0)
			game.step(STEP)
			inputs.end_tick()
			sound.tick(STEP, game)
			for cue: String in _heard(sound, &"roller") + _heard(sound, &"how"):
				if cue not in said:
					said.append(cue)
			var goes := voices.filter(func(voice: AudioStreamPlayer2D) -> bool: return voice in held and held[voice].call())
			var talks := goes.filter(func(voice: AudioStreamPlayer2D) -> bool: return not _plays(voice, "roller_trundle"))
			if talks.size() < goes.size() and arena.rollers[0].rev:
				_fail("On its way to %s a stone head rumbles while it spins on the spot" % way[0])
				break
			if talks.size() > 1:
				_fail("On its way to %s a stone head says %d things at once" % [way[0], talks.size()])
				break
			for voice: AudioStreamPlayer2D in talks:
				astray += int(voice.position != sound.call(&"_spot", arena.rollers[0].pos))
				if _plays(voice, "roller_whoa") and not is_equal_approx(voice.volume_db, level) and way[0] != "P2":
					_fail("On its way to %s a stone head screams at %.1f dB" % [way[0], voice.volume_db])
		if said != way[3]:
			_fail("On its way to %s a stone head is heard like this: %s" % [way[0], said])
		if astray:
			_fail("On its way to %s a stone head is somewhere else for %d ticks" % [way[0], astray])
		if not late and gone.get_ref():
			_fail("A stone head that has burst on its way to %s is still there" % way[0])
		sound.free()


# In Gate Run the bell for one gate has rung before the torch on the next one catches. If nobody scored, it catches at once.
func _torches() -> void:
	for scored: bool in [true, false]:
		var inputs := Controls.new()
		for i: int in 2:
			inputs.seats[i].assign(i)
		var game := Series.new(inputs, 5, Series.Mode.RUN)
		var sound := _sound()
		sound.tick(STEP, game)
		if scored:
			sound.event(&"point", 0, -1, Sound.CENTRE, 1)
		sound.event(&"move", 0, -1, Sound.CENTRE, 0)
		sound.tick(STEP, game)
		var first := _heard(sound, &"job")
		for i: int in 20:
			sound.tick(STEP, game)
		var then := _heard(sound, &"job")
		if first != (["point_run"] if scored else ["move"]) or then != (["point_run", "move"] if scored else ["move"]):
			_fail("The torch moves on and that's %s, then %s" % [first, then])
		sound.free()


# Whoever is out first hears and feels the switch arrive, and each gun has a taunt on its own side. Somebody who won't leave
# it alone is out of breath by the third time, and it only clacks until they stop. Then it says how that ended.
func _switch() -> void:
	var inputs := Controls.new()
	for i: int in 4:
		inputs.seats[i].assign(i)
	var rules := Rules.new()
	rules.poison = true
	var game := Series.new(inputs, 57, Series.Mode.LAST, rules)
	var arena := Stage.clear(game.arena)
	Stage.rock(arena, Vector2(0, Stage.FLOOR), Vector2(1280, Stage.FLOOR + 24))
	for i: int in 4:
		game.fighters[i] = Fighter.new(i, game.side_of(i), Vector2([540, 1100, 60, 1220][i], Stage.FLOOR), arena)
	game.phase = Series.Phase.PLAY
	var sound := _sound()
	sound.tick(STEP, game)
	game.event.connect(sound.event)
	var rumble := Rumble.new(inputs)
	var felt := {}
	rumble.shake = func(pad: int, heavy: float, _light: float, _seconds: float) -> void: felt.get_or_add(pad, []).append(heavy)
	rumble.series = game
	game.event.connect(rumble.event)
	var play := func(ticks: int, press := false) -> void:
		for i: int in ticks:
			inputs.seats[0].button(Controls.DODGE, press and not i)
			game.step(STEP)
			inputs.end_tick()
			sound.tick(STEP, game)
			rumble.tick(STEP)
	game.pulses.append(Series.Cast.Pulse.new(game.fighters[1], game.fighters[0].center(), Vector2.RIGHT))
	play.call(3)
	if _heard(sound, &"remote") != ["remote"]:
		_fail("P1 is out first, and the switch sounds like %s" % [_heard(sound, &"remote")])
	felt.clear()
	play.call(roundi(Choice.FLY / STEP))
	if _heard(sound, &"remote") != ["remote", "pick_left"] or felt.keys() != [0] or felt[0][-1] != Rumble.TAP[0][0]:
		_fail("The switch is up with the first gun lit, but P1 hears %s and feels %s" % [_heard(sound, &"remote"), felt])
	var voices: Array = sound.get(&"_groups")[&"remote"]
	var says := func(wanted: String, right: bool, when: String) -> void:
		var last: AudioStreamPlayer2D = voices[-1]
		if not _plays(last, wanted) or (last.position.x > Sound.CENTRE.x) != right:
			_fail("%s the switch plays %s at %s, not %s" % [when, last.stream.resource_path, last.position, wanted])
	var flicks := ["pick_right", "pick_left", "pick_wheeze", "pick_clack", "pick_clack"]
	for i: int in flicks.size():
		play.call(8)
		play.call(2, true)
		says.call(flicks[i], i % 2 == 0, "On flick %d" % (i + 1))
	play.call(roundi(Sound.PAUSE / STEP))
	says.call("pick_right", true, "After all that")
	play.call(2, true)
	says.call("pick_left", false, "On one more flick")
	sound.free()


# A bet says where the one they back is standing, and whose animal that is. Everyone who was right hears a shell for it,
# after the chips and before the winner's animal.
func _bets() -> void:
	var inputs := Controls.new()
	for i: int in 4:
		inputs.seats[i].assign(i)
	var rules := Rules.new()
	rules.solo = true
	rules.bets = true
	rules.poison = false
	rules.zombies = false
	var game := Series.new(inputs, 57, Series.Mode.LAST, rules)
	var arena := Stage.clear(game.arena)
	Stage.rock(arena, Vector2(0, Stage.FLOOR), Vector2(1280, Stage.FLOOR + 24))
	for i: int in 4:
		game.fighters[i] = Fighter.new(i, i, Vector2([300, 1000, 560, 760][i], Stage.FLOOR), arena)
	game.phase = Series.Phase.PLAY
	var sound := _sound()
	sound.tick(STEP, game)
	game.event.connect(sound.event)
	var play := func(ticks: int) -> void:
		for i: int in ticks:
			game.step(STEP)
			inputs.end_tick()
			sound.tick(STEP, game)
	for id: int in 2:
		game.pulses.append(Series.Cast.Pulse.new(game.fighters[2], game.fighters[id].center(), Vector2.RIGHT))
	play.call(60)
	for id: int in 2:
		inputs.seats[id].button(Controls.RIGHT, true)
	play.call(20)
	var voice: AudioStreamPlayer2D = sound.get(&"_groups")[&"remote"][-1]
	if _heard(sound, &"remote") != ["bet_right"] or voice.pitch_scale < 1.1:
		_fail("Two people back whoever is on the right, which sounds like %s at %.2f" % [_heard(sound, &"remote"), voice.pitch_scale])
	if _heard(sound, &"call") != ["call_goat"]:
		_fail("They back P4, and that's the call of %s" % [_heard(sound, &"call")])
	game.pulses.append(Series.Cast.Pulse.new(game.fighters[3], game.fighters[2].center(), Vector2.RIGHT))
	for i: int in 60:
		if game.phase == Series.Phase.PLAY:
			play.call(1)
	play.call(roundi(Sound.WIN_WAIT / STEP) - 2)
	if _heard(sound, &"remote") != ["bet_right", "paid"]:
		_fail("Two bets pay, which sounds like %s" % [_heard(sound, &"remote")])
	# The shots they won drop into their guns on the next map, but one of them is out again by then.
	while game.phase != Series.Phase.READY:
		play.call(1)
	var shells := _playing(sound.get(&"_groups")[&"ammo"], "ammo_shell")
	play.call(roundi(Sound.PAID_SHELL / STEP) - 2)
	var early := _playing(sound.get(&"_groups")[&"ammo"], "ammo_shell")
	game.fighters[0].hp = 0
	play.call(1 + ceili(Sound.SHELL_GAP / STEP))
	if early > shells or _playing(sound.get(&"_groups")[&"ammo"], "ammo_shell") != shells + 1:
		_fail("Of two shots that were won, one drops into a gun, which clicks %d times early and %d times in all" % [early - shells, _playing(sound.get(&"_groups")[&"ammo"], "ammo_shell") - shells])
	sound.free()


# The drum counts down the seconds that pay double, and then a point rings twice. While it's level after that, somebody blows
# up a balloon, faster and faster. The next point bursts it. If there isn't one, it runs out of air like any other draw.
func _balloon() -> void:
	for wins: bool in [true, false]:
		var inputs := Controls.new()
		for i: int in 2:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.photo_finish = true
		var game := Series.new(inputs, 5, Series.Mode.RUN, rules)
		var arena := Stage.room(game.arena)
		arena.circuit.assign([arena.platforms[0]])
		game.job = Series.Objective.new(arena, game.mode)
		game.fighters[0] = Fighter.new(0, 0, Vector2(60, Stage.FLOOR), arena)
		# P2 is in the gate or well away from it.
		var stand := func(x: float) -> void: game.fighters[1] = Fighter.new(1, 1, Vector2(x, Stage.FLOOR), arena)
		stand.call(1220)
		game.phase = Series.Phase.PLAY
		game.elapsed = rules.seconds - Series.PHOTO - 0.5 - 2 * STEP
		var sound := _sound()
		sound.tick(STEP, game)
		game.event.connect(sound.event)
		# What starts in a group within this long.
		var play := func(seconds: float, group: StringName) -> Array:
			for voice: AudioStreamPlayer2D in sound.get(&"_groups")[group]:
				voice.stop()
			for i: int in roundi(seconds / STEP):
				game.step(STEP)
				inputs.end_tick()
				sound.tick(STEP, game)
			return _heard(sound, group)
		# P2 runs through the gate, but the map stays level.
		var rings := func(times: int) -> void:
			stand.call(640)
			var bells: Array = play.call(0.25, &"job")
			stand.call(1220)
			play.call(0.25, &"job")
			game.job.points.fill(0)
			if bells.count("point_run") != times or bells.size() != times:
				_fail("A point that's worth %d sounds like %s" % [times, bells])
		rings.call(1)
		for left: int in [5, 4, 3, 2, 1]:
			var second: Array = play.call(0.5, &"round")
			if second[0] != ["double_one", "double_two", "double_three", "double_four", "double_five"][left - 1]:
				_fail("With %d left it sounds like %s" % [left, second])
			rings.call(2)
		var start: Array = play.call(2.1, &"round")
		play.call(10.6, &"round")
		var end: Array = play.call(2.1, &"round")
		var voice: AudioStreamPlayer2D = sound.get(&"_groups")[&"round"][-1]
		if start != ["overtime", "overtime_puff", "overtime_puff"] or end.count("overtime_puff") < 4 or voice.pitch_scale < 1.7:
			_fail("Somebody blows up a balloon, first with %s and then with %s at %.2f" % [start, end, voice.pitch_scale])
		if wins:
			stand.call(640)
		var over: Array = play.call(1, &"round").filter(func(cue: String) -> bool: return cue != "overtime_puff")
		if over != (["overtime_bang", "win_rooster"] if wins else ["clack", "clack", "win_none"]):
			_fail("Overtime is over, and it sounds like %s" % [over])
		sound.free()


# A gun that fires three at once strums them, and one that also fires behind itself says its word backwards too. What it does
# to people comes after the last bang. What a pattern holds back can be told by ear from what another one does: the same note
# again, one that climbs, or one that answers. Everyone counts their own.
func _patterns() -> void:
	for shots: Array in [
		[Powers.Pattern.HEAVY, {"shot_spin": [0], "shot_heavy": [0], "tag_push": [5]}],
		[Powers.Pattern.FAN, {"shot_spin": [0, 3, 6], "tag_push": [11]}],
		[Powers.Pattern.BACK, {"shot_spin": [0], "back_spin": [0], "tag_push": [5]}],
	]:
		var gun := _sound()
		gun.event(&"cast", 0, -1, Vector2(640, 400), Powers.Family.SPIN + 8 * shots[0])
		var when := {}
		for tick: int in 15:
			for cue: Sound.Cue in gun.get(&"_queue"):
				if cue.wait < 0.001:
					when.get_or_add(String(cue.name), []).append(tick)
			gun.tick(STEP, null)
		if when != shots[1]:
			_fail("A gun that fires %s sounds like %s" % [Powers.Pattern.find_key(shots[0]), when])
		gun.free()

	var sound := _sound()
	for pattern: Array in [[Powers.Pattern.ECHO, [1.0]], [Powers.Pattern.STACK, [Sound.FOURTH, Sound.FOURTH * Sound.FOURTH]], [Powers.Pattern.PINCER, [Sound.FIFTH]]]:
		var power: int = Powers.Family.SPIN + 8 * pattern[0]
		if Powers.pattern(power) != pattern[0]:
			_fail("%d isn't pattern %d" % [power, pattern[0]])
		for again: int in 2:
			for actor: int in 2:
				sound.event(&"cast", actor, -1, Vector2(640, 400), power)
			for late: float in pattern[1]:
				for actor: int in 2:
					sound.event(&"volley", actor, -1, Vector2(640, 400), power)
					var next: Sound.Cue = sound.get(&"_queue")[-1]
					if next.name != &"shot_spin" or not is_equal_approx(next.pitch, late):
						_fail("P%d's %s holds back %s at %f, not at %f" % [actor + 1, Powers.Pattern.find_key(pattern[0]), next.name, next.pitch, late])
	sound.free()


func _plays(voice: AudioStreamPlayer2D, cue: String) -> bool:
	return voice.playing and voice.stream.resource_path.get_file().begins_with(cue)


func _playing(voices: Array, cue: String) -> int:
	return voices.filter(func(voice: AudioStreamPlayer2D) -> bool: return _plays(voice, cue)).size()


# Every press in a menu and every side that sits down has something to play. A missing clip is a script error.
func _menus() -> void:
	var sound := _sound()
	for press: Controls.Cue in Controls.Cue.values():
		sound.menu(press)
		sound.tick(STEP, null)
	for side: int in Sound.ANIMALS.size():
		sound.greet(side, side)
	sound.tick(STEP, null)
	sound.free()


# Whatever somebody tries on the page with the controls sounds as it does in a match, without there being one. They whistle
# until they land, and hold an arm back until they punch.
func _guide() -> void:
	for id: int in 4:
		var side := id % 2
		var sound := _sound()
		var voices := []
		for group: Array in sound.get(&"_groups").values():
			voices += group
		for one: Array in [
			[&"jump", 0, "jump"], [&"flip", 0, "flip"], [&"land", 0, "land"], [&"kick", 0, "kick"],
			[&"dive", 0, "dive"], [&"thud", 0, "thud"],
			[&"cast", 1, "shot_temp"], [&"dig", 28, "dig_small"], [&"dig", 38, "dig_usual"], [&"dig", 52, "dig_big"], [&"cast", 0, "shot_last shot_temp"], [&"throw", 0, "throw"],
			[&"windup", 0, "windup"], [&"punch", 0, "punch"],
			[&"dash", -1, "dash rush_up"], [&"pickup", Moves.Gift.SUIT, "suit_buzz"], [&"dash", 1, "dash rush_down"],
			[&"dash", 0, "dash rush_level"], [&"dodge", 0, "dodge"],
			[&"rally", 0, ["cry_low rally rally_hit swing_strings", "huff_low rally_fry rally_pan swing_pan"][side]],
			[&"offer", 0, "offer_" + Sound.ANIMALS[side]], [&"answer", 0, "answer_" + Sound.ANIMALS[side]], [&"beam", 0, "beam bump"],
		]:
			sound.act(one[0], id, Vector2(640, 400), one[1])
			for i: int in 26:
				sound.tick(STEP, null)
			var heard := []
			for group: StringName in sound.get(&"_groups"):
				heard += _heard(sound, group)
			heard.sort()
			if " ".join(heard) != one[2]:
				_fail("When P%d tries a %s (%d), the guide sounds like %s, not %s" % [id + 1, one[0], one[1], heard, one[2]])
			for voice: AudioStreamPlayer2D in voices:
				if not sound.get(&"_held").has(voice):
					voice.stop()
		sound.free()


# The blocks of a page come up one after the other and each is heard, even while a match is paused. Any that move
# together are one sound.
func _stones() -> void:
	var sound := _sound()
	var voices: Array = sound.get(&"_groups")[&"stone"]
	sound.tick(STEP, null, true)
	for block: int in 3:
		for half: float in [0.0, 60.0]:
			sound.stone(Vector2(300 + 200 * block + half, 474), 2.2)
		for i: int in 3:
			sound.tick(STEP, null, true)
	var heard := voices.filter(func(voice: AudioStreamPlayer2D) -> bool: return voice.playing).size()
	if heard != 3:
		_fail("Three pairs of blocks make %d sounds" % heard)
	sound.free()


# The results page is timed in game/ui/podium.gd. The stone grinds for as long as the columns rise, and the word lands
# on the fanfare's big chord, or takes the air out of a draw.
func _results() -> void:
	const NEAR := 2.5 * STEP
	var lands := Podium.STANDS + Podium.DROPS * 0.37 # It drops in, goes too far and comes back.
	var inputs := Controls.new()
	for i: int in 4:
		inputs.seats[i].assign(Controls.CPU)
	var game := Series.new(inputs, 108, Series.Mode.LAST, Rules.new())
	for still: bool in [false, true]:
		for winner: int in [0, -1]:
			var sound := _sound()
			var began := {}
			var lasts := {}
			game.rules.still = still
			sound.tick(STEP, game)
			sound.event(&"done", winner, -1, Vector2.ZERO, 0)
			for i: int in 120:
				sound.tick(STEP, game)
				for voice: AudioStreamPlayer2D in sound.get(&"_groups")[&"round"]:
					if voice.playing:
						var clip := voice.stream.resource_path.get_file().get_basename().rsplit("_", true, 1)[0]
						if not began.has(clip):
							began[clip] = i * STEP
							lasts[clip] = voice.stream.get_length()
			var word: String = "win_none" if winner < 0 else "win_" + Sound.ANIMALS[winner]
			if absf(began.get(word, INF) - lands) > NEAR:
				_fail("%s comes at %s s, and the word lands at %f s" % [word, began.get(word), lands])
			if began.has("columns") == still:
				_fail("The columns %s" % ("make a sound, but they don't move" if still else "rise without a sound"))
			elif not still and (absf(began.columns - Podium.WAIT) > NEAR or absf(lasts.columns - (Podium.STANDS - Podium.WAIT) - 0.15) > 0.1):
				_fail("The columns sound from %f s for %f s, and rise from %f s to %f s" % [began.columns, lasts.columns, Podium.WAIT, Podium.STANDS])
			sound.free()


# Each volume turns down its own side only, all the way to silence.
func _volumes() -> void:
	var sound := _sound()
	for wanted: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
		sound.set_volumes(wanted.x, wanted.y)
		sound.tick(STEP, null)
		var heard := Vector2(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Music")), AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Effects")))
		if heard.sign() != wanted:
			_fail("Volumes of %s came out as %s" % [wanted, heard])
	sound.free()


# Every layer is cut to its song's tempo, or they'd slip out of step as they loop.
func _songs() -> void:
	for song: StringName in Music.TEMPOS:
		for layer: String in Music.LAYERS:
			var clip: AudioStream = load("res://game/audio/%s_%s.ogg" % [song, layer])
			var beats := Music.PHRASE * (1 if layer == "close" else Music.PHRASES)
			if absf(clip.get_length() - Music.RUN_IN - beats * 60.0 / Music.TEMPOS[song]) > 0.001:
				_fail("%s_%s is %f s long" % [song, layer, clip.get_length()])


# Every kind of map has its song, which gets to a new phrase just as the fight starts. A dip after a kill ends
# on a beat, and no song plays over another.
func _soundtrack() -> void:
	var sound := _sound()
	var music: Node = sound.get(&"_music")
	for opening: Array in [
		[Series.Mode.LAST, Rules.Light.DAY, 1, 0, Music.BY_DAY],
		[Series.Mode.LAST, Rules.Light.NIGHT, 2, Series.TO_WIN - 2, Music.BY_NIGHT],
		[Series.Mode.LAST, Rules.Light.NIGHT, 5, Series.TO_WIN - 1, Music.DECIDER],
		[Series.Mode.SLAYER, Rules.Light.DAY, 5, Series.TO_WIN - 1, Music.BY_DAY],
		[Series.Mode.SLAYER, Rules.Light.DAY, Series.MAPS, 0, Music.DECIDER],
		[Series.Mode.RUN, Rules.Light.DAY, 2, 0, Music.BY_DAY],
		[Series.Mode.RUN, Rules.Light.DAY, 2, 1, Music.DECIDER],
		[Series.Mode.RUN, Rules.Light.DAY, 3, 0, Music.DECIDER],
	]:
		var rules := Rules.new()
		rules.photo_finish = true
		rules.light = opening[1]
		var inputs := Controls.new()
		for i: int in 4:
			inputs.seats[i].assign(Controls.CPU)
		var game := Series.new(inputs, 108, opening[0], rules)
		game.map = opening[2]
		game.scores[1] = opening[3]
		while game.phase == Series.Phase.READY:
			game.step(STEP)
			sound.tick(STEP, game)
			_one_song(music)
		if music.get(&"_song") != opening[4]:
			_fail("%s plays where %s should" % [music.get(&"_song"), opening[4]])
		if absf(wrapf(music.get(&"_beat"), -Music.PHRASE / 2.0, Music.PHRASE / 2.0)) > 0.05:
			_fail("%s is on beat %f when the fight starts" % [opening[4], music.get(&"_beat")])
		music.call(&"dip")
		while music.get(&"_dip") > 0.0:
			sound.tick(STEP, game)
		var beat: float = music.get(&"_beat")
		if absf(beat - roundf(beat)) > 0.05:
			_fail("%s comes back from a dip on beat %f" % [opening[4], beat])
	for i: int in 30:
		sound.tick(STEP, null)
		_one_song(music)
	if music.get(&"_song") != Music.BY_DAY:
		_fail("The menus play " + music.get(&"_song"))
	sound.free()


# A slow computer skips ticks while the song plays on. A dip still has to end on a beat people can hear, and the
# band has to come back in on the next one.
func _slow() -> void:
	const FRAME := 50000
	const NEAR := FRAME + 1000  # A frame away at most, and a little for rounding.
	var sound := _sound()
	var music: Node = sound.get(&"_music")
	var now := [0]
	music.set(&"clock", func() -> int: return now[0])
	var inputs := Controls.new()
	for i: int in 4:
		inputs.seats[i].assign(Controls.CPU)
	var game := Series.new(inputs, 108, Series.Mode.LAST, Rules.new())
	var frame := func() -> void:  # Only has two ticks.
		now[0] += FRAME
		for i: int in 2:
			sound.tick(STEP, game)
	while game.phase == Series.Phase.READY:
		game.step(STEP)
		frame.call()
	music.call(&"go")
	frame.call()
	var start: int = now[0]
	var beat: float = 6e7 / Music.TEMPOS[music.get(&"_song")]
	var band: AudioStreamPlayer = music.get(&"_sets")[music.get(&"_live")][1]
	for i: int in 8:
		game.arena.world = Rules.World.FLOAT
		music.call(&"dip")
		while music.get(&"_dip") > 0.0:
			frame.call()
		var ended: int = now[0]
		game.arena.world = Rules.World.NORMAL
		while band.volume_linear == 0.0:
			frame.call()
		var dipped := wrapf(ended - start, -beat / 2, beat / 2)
		var joined := wrapf(now[0] - start, -beat / 2, beat / 2)
		if absf(dipped) > NEAR or absf(joined) > NEAR or now[0] - ended > beat:
			_fail("On a slow computer a dip ends %d ms after a beat, and %d ms later the band joins in %d ms after one" % [dipped / 1000, (now[0] - ended) / 1000, joined / 1000])
	sound.free()


func _one_song(music: Node) -> void:
	var songs := {}
	for voice: AudioStreamPlayer in music.get_children():
		if voice.playing and voice.volume_linear > 0.0:
			songs[voice.stream.resource_path.get_file().rsplit("_", true, 1)[0]] = true
	if songs.size() > 1:
		_fail("%s play at once" % " and ".join(songs.keys()))


# A pad shakes only for its own player, hardest when they go down, and never for long.
func _rumbles() -> void:
	var inputs := Controls.new()
	var seated := [3, Controls.CPU, Controls.WASD, 0]
	for i: int in 4:
		inputs.seats[i].assign(seated[i])
	var rumble := Rumble.new(inputs)
	var felt := {}
	rumble.shake = func(pad: int, heavy: float, light: float, seconds: float) -> void:
		felt.get_or_add(pad, []).append(Vector3(heavy, light, seconds))
	# Plays what happens on one tick and then half a second more. Each entry is an event, who did it, to whom and its value.
	var play := func(happened: Array) -> Dictionary:
		felt.clear()
		for one: Array in happened:
			rumble.event(one[0], one[1], one[2], Vector2.ZERO, one[3] if one.size() > 3 else 0)
		for i: int in 30:
			rumble.tick(STEP)
		return felt
	play.call([[&"ko", 3, 0]])
	if felt.keys().size() != 2 or felt[3].size() != 2 or felt[3][0].x <= felt[0][0].x:
		_fail("A knockout must shake the loser hardest and the winner less, not %s" % felt)
	for one: Array in [[&"ko", 1, 2], [&"cast", 1, -1], [&"pickup", 2, -1], [&"world", -1, -1]]:
		if play.call([one]):
			_fail("%s has nothing to do with either pad, but shook %s" % [one, felt])
	if play.call([[&"ko", -1, 0]]).keys() != [3] or play.call([[&"cast", 3, -1]]).keys() != [0]:
		_fail("A pad shook for somebody else: %s" % felt)
	# Swords that lock push harder than fists that meet, and there's nothing to feel of an empty gun that's thrown away.
	for swords: int in 2:
		play.call([[&"clash", 0, 3, swords]])
		if felt.size() != 2 or felt[0] != felt[3] or felt[0].size() != (Rumble.CLASH if swords else Rumble.KNOCK).size():
			_fail("Two %s that meet feel like %s" % ["swords" if swords else "fists", felt])
		if play.call([[&"throw", 0, -1, swords]]).size() != swords:
			_fail("A %s that's thrown feels like %s" % ["sword" if swords else "gun", felt])
	# A sword somebody calls pulls on their arm and knocks into their palm. One that comes by itself does neither.
	var arms := []
	for one: Array in [[&"recall", 0], [&"recall", 1], [&"fetch", 0], [&"fetch", 2]]:
		play.call([[one[0], 3, -1, one[1]]])
		arms.append(felt.get(0, []).reduce(func(most: float, step: Vector3) -> float: return maxf(most, step.x), 0.0))
	if arms[0] > 0.0 or arms[1] <= 0.0 or arms[3] <= arms[2]:
		_fail("A sword that comes by itself, one that's called and what they do in a hand are this hard: %s" % [arms])
	# Somebody comes down in a pit and springs right out again. That goes still first, then it snaps.
	rumble.event(&"tumble", 3, -1, Vector2.ZERO, 0)
	rumble.tick(STEP)
	var moment: Array = play.call([[&"kip", 3, -1]]).get(0, [])
	if moment.size() != 2 or moment[0].x + moment[0].y > 0.0 or moment[1].x <= 0.0:
		_fail("Whoever springs out of a pit they've just come down in feels %s" % [moment])
	# Whether somebody has lost their sword, been punched or been jumped on, they can count in their own hands.
	var shakes := []
	for kind: StringName in [&"disarm", &"knock", &"boop"]:
		play.call([[kind, 3, 0]])
		shakes.append(felt[3].filter(func(step: Vector3) -> bool: return step.length() > step.z).size())
	if shakes != [3, 1, 1]:
		_fail("A lost sword, a fist and boots are felt this many times: %s" % [shakes])
	# Whoever was jumped on feels it again when they pop up, however long that takes, unless they've been cut by then.
	rumble.series = Series.new(inputs, 108, Series.Mode.LAST, Rules.new())
	rumble.series.phase = Series.Phase.PLAY
	var squashed: Fighter = rumble.series.fighters[0]
	for flat: float in [Fighter.SQUASH_TIME, Fighter.SQUASH_TIME + 0.2, 0.0]:
		squashed.daze = flat if flat else 1.0
		squashed.hp = Fighter.FULL_HP if flat else 0
		felt.clear()
		rumble.event(&"boop", 3, 0, Vector2.ZERO, 0)
		var pops := []
		for i: int in 60:
			var before: int = felt.get(3, []).size()
			rumble.tick(STEP)
			if before and felt[3].size() > before:
				pops.append(squashed.daze)
			squashed.daze = maxf(0.0, squashed.daze - STEP)
		if pops.size() != int(flat > 0.0) or pops and absf(pops[0] - Model.POPS) > 1.5 * STEP:
			_fail("Somebody who's flat for %.2f s feels themselves pop up this long before they can move: %s" % [flat, pops])
	rumble.series = null
	# Everyone feels the canyon turn, and most of all when it lands on its back. Then that was it, and the end of the turn
	# adds nothing.
	var hardest := []
	for one: Array in [[&"turned", Rules.World.SWING], [&"bang", Rules.World.TILT], [&"bang", 0], [&"turned", Rules.World.SWING]]:
		rumble.event(&"world", -1, -1, Vector2.ZERO, one[1])
		if play.call([[one[0], -1, -1, one[1]]]).size() != 2:
			_fail("Not everyone feels the canyon turn: %s" % felt)
			return
		hardest.append(felt[0][0].x)
		if one[0] == &"bang" and play.call([[&"turned", -1, -1, one[1]]]):
			_fail("A canyon that has landed lands again in %s" % felt)
	if hardest[1] <= maxf(hardest[0], hardest[2]):
		_fail("The canyon lands on its back as softly as it turns: %s" % [hardest])
	if play.call([[&"sudden", -1, -1]]).size() != 2:
		_fail("Not everyone feels the bell for sudden death: %s" % felt)
	for kind: StringName in Rumble.FELT.keys() + [&"turned", &"bang", &"blast", &"double", &"slam", &"smash", &"sudden"]:
		play.call([[kind, 0, 3]])
		for pad: int in felt:
			var lasts := 0.0
			for step: Vector3 in felt[pad]:
				lasts += step.z - Rumble.OVERLAP
			if lasts > 0.45:
				_fail("%s shakes a pad for %.2f s" % [kind, lasts])
	# The Bro-Fu fills up in both their arms until one of them lets go. When it goes off, everyone feels it.
	play.call([[&"answer", 0, 3]])
	var rising: Array = felt[0].duplicate()
	rising.sort()
	if felt[0] != felt[3] or felt[0] != rising or felt[0].size() < 4:
		_fail("The hum doesn't build up the same in both pads: %s" % felt)
	rumble.event(&"answer", 0, 3, Vector2.ZERO, 0)
	rumble.tick(STEP)
	if play.call([[&"waver", 3, 0]]):
		_fail("The hum has broken off, but goes on in %s" % felt)
	if play.call([[&"beam", 1, 2]]).size() != 2:
		_fail("A beam went off, and only %s felt it" % felt)
	# Its two bros feel the fists meet as well, even when the beam has just got someone.
	rumble.event(&"beam", 0, 3, Vector2.ZERO, 0)
	for i: int in roundi(Series.BroFu.BURN_TIME / STEP):
		if i == 9:
			rumble.event(&"ko", 0, 1, Vector2.ZERO, 0)
		rumble.tick(STEP)
	felt.clear()
	rumble.tick(STEP)
	for pad: int in [0, 3]:
		if not felt.has(pad) or felt[pad][0].x < 1.0:
			_fail("Two fists meet, and all that the two bros feel is %s" % felt)
	# A shot fired right after a hit must not cut the hit short, and one tick makes one jolt.
	rumble.event(&"ko", 0, 1, Vector2.ZERO, 0)
	rumble.tick(STEP)
	if play.call([[&"cast", 0, -1]]):
		_fail("A shot cut a knockout short: %s" % felt)
	if play.call([[&"cast", 0, -1], [&"ko", 0, 1]])[3].size() != 1:
		_fail("Two things on one tick shook a pad twice: %s" % felt)
	rumble.level = 0.0
	if play.call([[&"ko", 3, 0]]):
		_fail("Rumble is off, but %s" % felt)


# Four CPUs play until somebody wins, by every rule there is. Returns everything that happened.
func _match(mode: Series.Mode, heard: bool, swords := false) -> Array:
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
	rules.bro_fu = true
	rules.rally = true
	rules.charges = true
	rules.zombies = true
	rules.swords = swords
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
				if body.hp > 0 or body.head or body.grave:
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
		var groups: Dictionary = sound.get(&"_groups")
		for group: StringName in [&"shot", &"tag", &"ammo", &"arm", &"job"] if swords else [&"sword", &"flight", &"duel", &"silly"]:
			if groups[group].any(func(voice: AudioStreamPlayer2D) -> bool: return voice.stream != null):
				_fail("%s can be heard in a %s" % [group, "sword fight" if swords else "gunfight"])
		sound.free()
	return story


func _fail(why: String) -> void:
	failures += 1
	push_error(why)
