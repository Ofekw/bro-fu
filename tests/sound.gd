extends SceneTree
# Sound only exists when there's a screen, so the other suites never load it. This one plays whole matches
# through it without a screen: every name needs its clip, nothing may break, and no match may come out
# differently for being heard.

const Arena = preload("res://game/arena.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Music = preload("res://game/audio/music.gd")
const Pancake = preload("res://game/view/crew/pancake.gd")
const Perks = preload("res://game/perks.gd")
const Podium = preload("res://game/ui/podium.gd")
const Relief = preload("res://game/relief.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Rules = preload("res://game/rules.gd")
const Rumble = preload("res://game/rumble.gd")
const Series = preload("res://game/series.gd")
const Sound = preload("res://game/sound.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")
const STEP := 1.0 / 60
# How far the song gets in a tick.
const BEATS := STEP * Music.TEMPO / 60.0
const LONGEST := 150 * 60

var failures := 0


# A script error doesn't stop Godot, so without this a broken sound would still pass.
class Errors extends Logger:
	var last := ""

	func _log_error(_function: String, file: String, line: int, code: String, why: String, _notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_SCRIPT:
			last = "%s:%d %s %s" % [file, line, code, why]


# Writes down what it plays, on which tick, how high, how much louder than usual and where.
class Ears extends "res://game/sound.gd":
	var now := 0
	var told := {}
	var pitches := {}
	var lifts := {}
	var levels := {}
	var places := {}

	func play(cue: StringName, at := CENTRE, lift := 0.0, pitch := 1.0) -> AudioStreamPlayer2D:
		if cue:
			told.get_or_add(cue, []).append(now)
			pitches.get_or_add(cue, []).append(pitch)
			lifts.get_or_add(cue, []).append(lift)
			places.get_or_add(cue, []).append(at)
		var voice := super(cue, at, lift, pitch)
		if voice:
			levels.get_or_add(cue, []).append(voice.volume_db)
		return voice

	func when(cue: StringName) -> Array:
		return told.get(cue, [])


# Two people with swords on an empty floor, this far apart, and what there is to hear of them. The first one carries these. Two
# more are their partners, a good way behind them.
class Duel:
	var game: Series
	var ears := Ears.new()
	var rumble: Rumble

	func _init(root: Node, apart: float, kit: Array = [], mode := Series.Mode.LAST, people := 2) -> void:
		var inputs := Controls.new()
		for i: int in people:
			inputs.seats[i].assign(i)
		var rules := Rules.new()
		rules.disarms = false
		game = Series.new(inputs, 57, mode, rules)
		game.perks._to_come = 0 # No prizes.
		var arena := Stage.room(game.arena)
		Stage.rock(arena, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
		game.swords.clear()
		for i: int in people:
			var out := apart if i < 2 else apart + 600.0
			var body := Fighter.new(i, game.side_of(i), Stage.MIDDLE + Vector2((i % 2 - 0.5) * out, 0), arena)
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
			_listen()

	func _listen() -> void:
		ears.tick(STEP, game)
		if rumble:
			rumble.tick(STEP)

	# How hard each pad shakes on which tick, from now on.
	func pads() -> Array[Dictionary]:
		var felt: Array[Dictionary] = []
		for body: Fighter in game.fighters:
			felt.append({})
		rumble = Rumble.new(game.controls)
		rumble.series = game
		rumble.shake = func(pad: int, heavy: float, _light: float, _seconds: float) -> void: felt[pad][ears.now] = heavy
		game.event.connect(rumble.event)
		return felt

	# Count down to a fight on this map, which starts on this beat of the song.
	func start(map: int, beat: int) -> void:
		game.map = map
		game.phase = Series.Phase.READY
		game.clock = 0.0
		var before := beat - game.fights_in() * Music.TEMPO / 60.0
		var music: Node = ears.get(&"_music")
		music.set(&"_beat", fposmod(before, music.get(&"_loop")))
		while game.phase == Series.Phase.READY:
			run(1)

	# Keep somebody up here.
	func hold(id: int, at: Vector2) -> void:
		game.fighters[id].center_on(at)
		game.fighters[id].velocity = Vector2.ZERO
		game.fighters[id].ground = null

	# The canyon lies on its back.
	func lie() -> void:
		game.arena.relief = Relief.new(game.arena.ground)
		game.arena.relief.finish()
		game.arena.start_lying()

	# The first one comes down on the other one's head, or flies into them on a hook.
	func tread(towed: bool) -> void:
		var body := game.fighters[0]
		ears.now += 1
		body.tow = body.sword if towed else null
		game.call(&"_tread", body, game.fighters[1])
		body.tow = null
		_listen()

	# Throw at the other one, wound up so that it comes down this far away. On the next tick it's in the air.
	func throw(id: int, far: float) -> void:
		var seat: Controls.Seat = game.controls.seats[id]
		seat.aim = game.arena.delta(game.fighters[id].center(), game.fighters[1 - id].center()).normalized()
		seat.button(Controls.THROW, true)
		run(maxi(1, roundi(Fighter.winds_for(game.fighters[id].sword.winds(far)) / STEP)))
		seat.button(Controls.THROW, false)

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
	_at_once()
	_crowds()
	_landings()
	_warnings()
	_tilts()
	_digs()
	_stuck()
	_tunes()
	_closes()
	_joins()
	_flows()
	_in_turns()
	_rocks()
	_roofs()
	_dives()
	_dashes()
	_clash()
	_blade()
	_misses()
	_winds()
	_beams()
	_walls()
	await _mends()
	_calls()
	_cuts()
	_shields()
	_boops()
	_pits()
	_under_a_bang()
	_calm()
	_words()
	_noon()
	_perks()
	_fuses()
	_golden()
	_corked()
	_menus()
	_guide()
	_stones()
	_results()
	_fanfares()
	_volumes()
	_song()
	_title()
	_soundtrack()
	_slow()
	_rumbles()
	for mode: Series.Mode in Rules.modes():
		if _match(mode, true) != _match(mode, false):
			_fail("%s came out differently with the sound on" % Series.MODE_NAMES[mode])
	if errors.last:
		_fail(errors.last)
	OS.remove_logger(errors)
	if not failures:
		print("Every sword, world and match has its sounds")
	quit(failures)


func _sound() -> Sound:
	var sound := Sound.new()
	root.add_child(sound)
	return sound


func _clips() -> void:
	var sound := _sound()
	var wanted: Array[String] = []
	for world: Rules.World in [Rules.World.FLOAT, Rules.World.HEAVY, Rules.World.FLIP, Rules.World.SWING, Rules.World.ROLL, Rules.World.TILT]:
		for kind: String in ["omen", "world"]:
			wanted.append("%s_%s" % [kind, Rules.World.find_key(world)])
	# Whatever turns the canyon has to be heard coming to rest as well.
	for world: Rules.World in [Rules.World.FLIP, Rules.World.SWING, Rules.World.ROLL]:
		wanted.append("turned_" + Rules.World.find_key(world))
	wanted.append_array(["turned_tilt", "stand_tilt", "stood_tilt", "tock_high", "tock_low", "crash_small"])
	for how: String in ["spikes", "walls", "blast"]:
		wanted.append("how_" + how)
	for perk: String in Perks.Perk:
		wanted.append("perk_" + perk)
	for blade: String in Sound.BLADES:
		for kind: String in ["slash", "snuff", "relight", "wind", "full", "fly", "stick", "here", "ping", "fetch", "lost", "come", "palm"]:
			wanted.append("%s_%s" % [kind, blade])
	for kind: String in ["slash", "snuff", "relight", "wind", "full", "fly", "stick", "here", "lost", "take", "come", "palm"]:
		wanted.append(kind + "_gold")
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
	sound.event(&"ko", -1, 1, Vector2(640, 400), 0)
	for i: int in 60:
		sound.tick(STEP, game)
	if not _heard(sound, &"kill") or _heard(sound, &"how"):
		_fail("Someone who dies in a new way goes with %s and %s" % [_heard(sound, &"kill"), _heard(sound, &"how")])
	sound.free()


# Whatever answers a button or a hit comes on that very tick, and it's nearly at its loudest at once. If it had to swell first,
# the whole game would feel late. A rope answers with its bite, and the flight on it swells in behind that.
func _at_once() -> void:
	const PIECE := 0.002
	var duel := Duel.new(root, 600)
	duel.press(0, Controls.ATTACK)
	duel.run(1)
	if duel.ears.when(&"slash_deep") != [1]:
		_fail("Somebody slashes on tick 1 with %s" % duel.ears.told)
	duel.ears.free()
	var sound := _sound()
	var takes: Dictionary = sound.get(&"_takes")
	for cue: StringName in takes:
		if cue.get_slice("_", 0) not in ["slash", "snuff", "flint", "draw", "wind", "full", "sling", "whoosh", "hook", "strike", "punch", "kick", "cling", "jump", "land", "dash", "clash", "parry", "burst", "cut", "stomp", "disarm", "sock", "ko"]:
			continue
		for i: int in takes[cue]:
			var clip: AudioStream = sound.call(&"_clip", StringName("%s_%d" % [cue, i + 1]))
			var voice := clip.instantiate_playback()
			voice.start()
			var frames := voice.mix_audio(1.0, ceili(clip.get_length() * AudioServer.get_mix_rate()))
			var size := roundi(PIECE * AudioServer.get_mix_rate())
			var pieces: Array[float] = []
			for from: int in range(0, frames.size(), size):
				var power := 0.0
				for frame: Vector2 in frames.slice(from, from + size):
					power += frame.length_squared()
				pieces.append(power)
			var most: float = pieces.max()
			var late := pieces.find_custom(func(power: float) -> bool: return power > 0.1 * most) * PIECE
			if most <= 0.0 or late > 0.005:
				_fail("%s %d takes %.3f s to get within 10 dB of its loudest" % [cue, i + 1, late])
	sound.free()


# Four identical impacts on a tick are one sound, or they'd pile up and clip.
func _crowds() -> void:
	var blocks := _sound()
	for i: int in 4:
		blocks.event(&"absorb", i, 0, Vector2(300 + 200 * i, 400), 0)
	blocks.tick(STEP, null)
	var busy: Array = blocks.get(&"_groups")[&"guard"].filter(func(voice: AudioStreamPlayer2D) -> bool: return voice.playing)
	if busy.size() != 1 or not is_equal_approx(busy[0].position.x, 600):
		_fail("Four blocks at once must share one voice in the middle of them, not %d" % busy.size())
	blocks.free()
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
		full.play(&"how_blast", Vector2(i, 0))
	if voices[0].position.x != 1:
		_fail("The newest sound is cut off for the next one, and the oldest goes on")
	full.free()
	# Everyone who dives has to stop one by one, so two on a tick are two sounds. The same clip twice would peak twice as high.
	var dives := _sound()
	if dives.play(&"dive").stream == dives.play(&"dive").stream:
		_fail("Two people who dive on one tick play the same clip")
	dives.free()
	# A punch and a pair of boots that land together are as loud as either of them alone.
	var levels: Array[float] = []
	for blows: Array in [[&"thud"], [&"thud", &"punch"]]:
		var sound := _sound()
		for i: int in blows.size():
			sound.act(blows[i], i, Vector2(300 + 600 * i, 400), 0)
		sound.tick(STEP, null)
		for voice: AudioStreamPlayer2D in sound.get(&"_groups")[&"fist"]:
			if voice.playing and is_equal_approx(voice.position.x, 300):
				levels.append(voice.volume_db)
		sound.free()
	if levels.size() != 2 or not is_equal_approx(levels[0] - levels[1], Sound.MAKE_ROOM[&"fist"]):
		_fail("A pair of boots doesn't make room for a punch, it plays at %s" % [levels])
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
# phrase, and so is when it stands again. In between the band plays on under the rock, from half a bar later until they've dug
# themselves out. What's left of the turn after that changes nothing, but then everyone drops after the canyon, one by one.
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
		var band := Vector2(float(not there), 0.0) # The song only goes on behind its filter while they're under the rock.
		var heard := Vector3.ZERO
		var before := Vector3.ZERO
		while game.arena.turn and not ears.when(last):
			before = heard
			heard = run.call()
			speeds.append(music.get(&"_speed"))
		var beat := wrapf(music.get(&"_beat"), -Music.PHRASE / 2.0, Music.PHRASE / 2.0)
		if before != Vector3.ZERO or (heard.x > 0.0) != there or absf(beat) > 0.05 or Vector2(heard.y, heard.z) != band:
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
		var tune: float = music.get(&"_sets")[music.get(&"_live")][Music.TUNE].volume_linear
		if not is_equal_approx(tune, 0.0 if there else db_to_linear(Music.HIT_DB)):
			_fail("When the canyon %s, the tune hits its first note at %.2f" % ["lands" if there else "stands", tune])
		var wait := roundi(Arena.FALL_TIME * (Arena.SLAM if there else Arena.STANDS) / STEP)
		if ears.when(first).size() != 1 or ears.when(last) != [ears.now] or absi(ears.now - ears.when(first)[0] - wait) > 1:
			_fail("The canyon %s with %s" % ["falls" if there else "gets up", ears.told])
		var over := 0
		for i: int in 150:
			var now: Vector3 = run.call()
			var beats := (i + 1) * BEATS
			if there and (absf(beats - 2.0) < 0.15 or beats > Music.DIG - 2.0 * BEATS):
				continue
			band.y = float(there and beats > 2.0)
			if game.arena.turn:
				over = ears.now + 1
			elif ears.now == over and not there:
				ears.event(&"land", 0, -1, Vector2(640, 400), 0) # That's only somebody who jumped.
			if (now.x > 0.0) != there or Vector2(now.y, now.z) != band or music.get(&"_speed") != 1.0:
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


# A band under the rock digs itself out on beat 4, and then everybody plays from the top. A kill that leaves two brings on the
# closing layer, and one that gets in the way of the top puts it off. A pause doesn't bury them again.
func _digs() -> void:
	const NEAR := 0.12
	var soft := db_to_linear(Music.CLOSE_DB)
	# The beat of the kill, the one where they start from the top, and the one from which on everybody plays.
	for story: Vector3 in [Vector3(INF, 4, 4), Vector3(1, 4, 4), Vector3(3.6, 5, 5), Vector3(5.3, 4, 6)]:
		var killed := story.x
		var top := story.y
		var back := story.z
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
			var layers := _layers(music)
			return Vector3(layers.y, layers.z, layers.w)
		while game.phase == Series.Phase.READY:
			run.call(false)
		var beats := 0.0
		while beats < 10.0:
			if beats < killed and beats + BEATS >= killed:
				game.fighters[2].hp = 0
				sound.event(&"ko", 0, 2, Vector2(640, 400), 0)
			beats += BEATS
			var heard: Vector3 = run.call(false)
			if absf(beats - top) < NEAR or absf(beats - back) < NEAR:
				continue
			if beats > killed and beats < killed + 0.3 or beats > Music.DIG - 2.0 * BEATS and beats < Music.DIG + 0.3:
				continue
			var plays := beats > back or beats > top and beats < killed
			var wanted := Vector3(float(plays), soft if plays and beats > killed else 0.0, float(beats < Music.DIG))
			var off := wrapf(music.get(&"_beat") - (beats - top), -Music.PHRASE / 2.0, Music.PHRASE / 2.0) if plays else 0.0
			if not heard.is_equal_approx(wanted) or absf(off) > 0.05:
				_fail("With a kill on beat %.1f of a map that lies on its back, they're at %s on beat %.2f, and %.2f beats off" % [killed, heard, beats, off])
				break
		for i: int in 20:
			run.call(true)
		var after := Vector3.ZERO
		for i: int in 60:
			after = run.call(false)
			if after.x == 1.0 or after.z > 0.0:
				break
		if not after.is_equal_approx(Vector3(1, soft if killed < INF else 0.0, 0)):
			_fail("A pause leaves a band that had dug itself out at %s" % after)
		sound.free()


# With a kill the picture stands still. From the tick the blade gets to somebody until the blow comes, the song is stuck on the
# beat it was on, and there's nothing else of it to hear. Then it stutters more quietly until the band is back, on the first beat
# that isn't too soon. If that was the last one standing, it's the calm layer, a bar before the next fight. Under a bang it's quiet
# all along, and if there's only the calm layer, that's silent for as long as the picture stands still.
func _stuck() -> void:
	const FROZEN := 10
	for story: String in ["a cut", "a throw", "a bang", "the last cut", "a cut nobody plays to"]:
		for late: int in [1, 12, 19, 25]: # The band is this many ticks past a beat. After 19 the picture moves on right on the next.
			var duel := Duel.new(root, 600)
			var ears := duel.ears
			var music: Node = ears.get(&"_music")
			var alone := story == "a cut nobody plays to"
			duel.game.arena.world = Rules.World.FLOAT if alone else Rules.World.NORMAL
			for i: int in 10:
				ears.tick(STEP, duel.game)
			music.call(&"go")
			var before := ceili(4 / BEATS) + late
			for i: int in before:
				ears.tick(STEP, duel.game)
			duel.game.freeze = (FROZEN - 0.5) * STEP
			if story != "a throw":
				ears.event(&"touch", 0, 1, Stage.MIDDLE, 1)
			var back := ceilf((before + FROZEN - 1) * BEATS + Music.DIP_TIME * Music.TEMPO / 60.0) / BEATS - before
			for i: int in 60:
				if i == (0 if story == "a throw" else 3):
					ears.event(&"ko", 0, 1, Stage.MIDDLE, 0)
					if story == "the last cut":
						duel.game.phase = Series.Phase.RESULT
						back = i + duel.game.fights_in() / STEP - 4.0 / BEATS
				if story == "a bang":
					ears.set(&"_boom", 1.0)
				ears.tick(STEP, duel.game)
				duel.game.freeze = maxf(0.0, duel.game.freeze - STEP)
				var voices: Array = music.get(&"_sets")[music.get(&"_live")]
				var band := Vector2(voices[Music.BAND].volume_linear, voices[Music.TUNE].volume_linear)
				var calm: float = voices[Music.CALM].volume_linear
				var stutter: float = voices[Music.STUTTER].volume_linear
				var room := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")) - Music.LEVEL
				var frozen := i < FROZEN
				var wrong := false
				if alone:
					wrong = band != Vector2.ZERO or stutter > 0.0 or (room <= Music.REST_DB + 0.1) != frozen
				else:
					var over := i > back
					var level := 0.0 if over else 1.0 if frozen and story != "a bang" else db_to_linear(Music.AFTER_DB)
					if i >= 3 and absf(i - back) > 3.0:
						wrong = band != Vector2.ONE * float(over and story != "the last cut") or not over and calm > 0.0 or absf(room) > 0.01
					if i >= 3 and absf(i - back) > 3.0 and absi(i - FROZEN - 1) > 2:
						wrong = wrong or not is_equal_approx(stutter, level)
					wrong = wrong or story == "the last cut" and i > back + 10 and calm < 1.0
				if wrong:
					_fail("%d ticks after %s, which came %d after a beat, the band and the tune are at %s, the stutter at %.2f, the calm layer at %.2f and all of it at %.1f dB" % [
						i, story, late, band, stutter, calm, room])
					break
			ears.free()


# The tune sings for a phrase, has a rest for two, is back for two and so on. Its first note comes half a beat before the phrase
# does. A round can open in the middle of one, and in every other round there's only one note of it until the next. In a map that
# could settle the match it never stops. However far on in the song it opens, all of it plays before it comes round again.
func _tunes() -> void:
	# The map, where in the song it opens, and on which beats the tune comes, goes and comes again. Nobody counts down to the first.
	for story: Array in [[1, 0, 0, 16, 48], [3, 0, 0, 16, 48], [3, 8, 0, 24, 56], [2, 0, 16, 48, 80], [2, 40, 8, 40, 72]]:
		for last: bool in [false, true]:
			var duel := Duel.new(root, 600)
			var music: Node = duel.ears.get(&"_music")
			if last:
				duel.game.scores[0] = duel.game.to_win - 1
			for i: int in 10:
				duel.ears.tick(STEP, duel.game)
			if story[0] == 1:
				music.call(&"go")
			else:
				duel.start(story[0], story[1])
			for i: int in floori(60 / BEATS):
				duel.ears.tick(STEP, duel.game)
				var beat := i * BEATS + 0.5
				var heard: float = music.get(&"_sets")[music.get(&"_live")][Music.TUNE].volume_linear
				var more := Music.PUNCH - i * BEATS
				var sings: bool = last or more > 0.0 or beat >= story[2] and beat < story[3] or beat >= story[4]
				var wrong := heard < 1.0 if more > 0.0 else heard != float(sings)
				if wrong and absf(more) > 0.1 and fmod(story[1] + beat, Music.PHRASE) < Music.PHRASE - 0.2:
					_fail("On beat %.2f of a fight on map %d that opens on beat %d%s, the tune is at %.2f" % [
						beat - 0.5, story[0], story[1], " and could settle it" if last else "", heard])
					break
			var gone := floori(60 / BEATS) * BEATS
			var ends := fposmod(story[1] + gone, music.get(&"_loop"))
			if absf(music.get(&"_beat") - ends) > 0.1:
				_fail("A fight that opens on beat %d is on beat %.2f after %.2f more, and not on %.2f" % [story[1], music.get(&"_beat"), gone, ends])
			duel.ears.free()


# When a clock brings on the end there's no kill to hold the song up. If the tune is still missing, or they've played for a phrase,
# it gets stuck all the same, until everybody plays from the top of the next one, and that's only once. If somebody is cut right
# before that, the top waits for the beat that's theirs.
func _closes() -> void:
	const FROZEN := 6
	const LONG := 530
	var top := 0
	# The map, where in the song it opens, after how many ticks the end begins, and whether there's a cut right before the top.
	for story: Array in [[2, 0, 101, false], [2, 0, 101, true], [3, 8, 480, false], [2, 40, 101, false]]:
		var tight: int = story[2]
		var cut: bool = story[3]
		var duel := Duel.new(root, 600, [], Series.Mode.SLAYER)
		var game := duel.game
		var music: Node = duel.ears.get(&"_music")
		game.rules.respawn = 2
		for i: int in 10:
			duel.ears.tick(STEP, game)
		duel.start(story[0], story[1])
		var stuck: Array[int] = []
		var back: Array[int] = []
		var beat := 0.0
		for i: int in tight + LONG:
			game.elapsed = game.rules.seconds - Music.LAST_SECONDS + (i - tight + 0.5) * STEP
			if cut and i == top - 4:
				game.freeze = (FROZEN - 0.5) * STEP
				duel.ears.event(&"ko", 0, 1, Stage.MIDDLE, 0)
			duel.ears.tick(STEP, game)
			game.freeze = maxf(0.0, game.freeze - STEP)
			var voices: Array = music.get(&"_sets")[music.get(&"_live")]
			if voices[Music.STUTTER].volume_linear > 0.0:
				stuck.append(i)
			elif stuck and voices[Music.BAND].volume_linear == 1.0:
				if back.is_empty() or i > back[-1] + 1:
					var next := ceilf((story[1] + tight * BEATS) / Music.PHRASE) * Music.PHRASE
					beat = wrapf(music.get(&"_beat") - next, music.get(&"_loop") / -2.0, music.get(&"_loop") / 2.0)
					if absf(beat) > 0.15 or voices[Music.CLOSE].volume_linear < 0.7 or voices[Music.TUNE].volume_linear != 1.0:
						_fail("The end begins %.2f beats after the top with the layers at %s" % [beat, _layers(music)])
				back.append(i)
		var least := top - 4 + FROZEN + Music.DIP_TIME / STEP if cut else tight + (Music.PICKUP - BEATS) / BEATS
		if stuck.is_empty() or back.is_empty() or stuck[0] != tight or back[-1] != tight + LONG - 1 or stuck.size() + back.size() < LONG - 3 or stuck[-1] > back[0]:
			_fail("The last seconds begin on tick %d%s, the song is stuck from %s to %s and back from %s" % [
				tight, " and somebody is cut on %d" % (top - 4) if cut else "", stuck.slice(0, 1), stuck.slice(-1), back.slice(0, 1)])
		elif back[0] < least - 2 or back[0] > least + (Music.PICKUP + 1.0) / BEATS + 2:
			_fail("The last seconds begin on tick %d, and everybody is back on %d instead of %d or later" % [tight, back[0], least])
		else:
			top = back[0]
		duel.ears.free()


# If the tune has only just begun when it's nearly over, the song plays on, and whoever was still missing joins in on the next beat.
func _joins() -> void:
	const TIGHT := 101
	var duel := Duel.new(root, 600, [], Series.Mode.SLAYER)
	var game := duel.game
	var music: Node = duel.ears.get(&"_music")
	for i: int in 10:
		duel.ears.tick(STEP, game)
	duel.start(3, 0)
	var joins := ceilf(TIGHT * BEATS)
	for i: int in 2 * TIGHT:
		game.elapsed = game.rules.seconds - Music.LAST_SECONDS + (i - TIGHT + 0.5) * STEP
		duel.ears.tick(STEP, game)
		var beats := (i + 1) * BEATS
		var wanted := Vector4(0, 1, db_to_linear(Music.CLOSE_DB) if beats > joins else 0.0, 0)
		if absf(beats - joins) > 0.15 and not _layers(music).is_equal_approx(wanted) or absf(music.get(&"_beat") - beats) > 0.05:
			_fail("The last seconds begin on tick %d, and on beat %.2f the song is on %.2f, with the layers at %s" % [TIGHT, beats, music.get(&"_beat"), _layers(music)])
			break
	duel.ears.free()


# From round to round the song goes on from about where it is, but so that the next fight opens on half a phrase. It takes that
# step with the last blow and stutters until there's a whole bar left, and that belongs to the calm layer. If somebody can't wait
# for the next map, or a slow computer is late with it, it takes another step. Nobody can tell the start on "go" from the bar before.
func _flows() -> void:
	var duel := Duel.new(root, 600)
	var game := duel.game
	var music: Node = duel.ears.get(&"_music")
	game.rules.restless = false
	game.rules.tilt = Rules.Tilt.NEVER
	var now := [0]
	music.set(&"clock", func() -> int: return now[0])
	var run := func(ticks: int) -> void:
		for i: int in ticks:
			now[0] += roundi(STEP * 1e6)
			duel.run(1)
	var places := {}
	var stories := ["a kill", "another", "one more", "its time is up", "a kill in slow motion", "START is pressed", "the map is late", "the map is very late"]
	for story: String in stories:
		var skips := story == "START is pressed"
		var late: float = {"the map is late": 0.15, "the map is very late": 0.4}.get(story, 0.0)
		if "slow" in story:
			game._change_world(Rules.World.SLOW, game.fighters[0])
		run.call(100 + 90 * stories.find(story))
		if story != "its time is up":
			game.cut(game.fighters[0].sword, game.fighters[1], &"slash")
		game._end_map(-1)
		var goes: float = music.get(&"_beat") + game.fights_in() * Music.TEMPO / 60.0
		var heard: Array[Vector4] = []
		var live: int = music.get(&"_live")
		var starts := 0
		var beat := 0.0
		while game.phase != Series.Phase.PLAY:
			if game.phase == Series.Phase.RESULT and game.clock > 0.5:
				if skips:
					game.advance_result()
				now[0] += roundi(late * 1e6)
				late = 0.0
			beat = music.get(&"_beat") + BEATS
			run.call(1)
			starts += int(live != music.get(&"_live"))
			live = music.get(&"_live")
			var voices: Array = music.get(&"_sets")[live]
			heard.append(Vector4(voices[Music.CALM].volume_linear, voices[Music.BAND].volume_linear, voices[Music.TUNE].volume_linear, voices[Music.STUTTER].volume_linear))
		var loop: int = music.get(&"_loop")
		var place := roundi(beat / Music.HALF) * Music.HALF
		places[place % loop] = true
		var steps := skips or "very" in story
		var off := absf(beat - place)
		if off > (Music.NEAR if "late" in story and not steps else 0.05) or starts != (3 if steps else 2):
			_fail("With %s the song is %.2f beats off when the fight starts, and takes %d steps" % [story, off, starts])
		var far := absf(wrapf(place - goes, -loop / 2.0, loop / 2.0))
		if not skips and far > Music.HALF / 2.0 + Music.NEAR:
			_fail("With %s the song goes on %.1f beats from where it was" % [story, far])
		for i: int in range(3, heard.size() - 1):
			var beats := (i + 1 - heard.size()) * BEATS
			var tune: bool = game.map % 2 == 1 and beats > -Music.PICKUP - 0.1
			var one := heard[i]
			if one.y > 0.0 or one.z > 0.0 and not tune or beats > -1.0 and one.x < 0.9:
				_fail("With %s, %.2f beats before a fight, the layers are at %s" % [story, -beats, one])
				break
			if steps or "late" in story or absf(beats + 4.0) < 0.15:
				continue
			if one.x < 0.9 or one.w > 0.0 if beats > -4.0 else one.x > 0.0 or one.w == 0.0:
				_fail("With %s, %.2f beats before a fight, the calm layer is at %.2f and the stutter at %.2f" % [story, -beats, one.x, one.w])
				break
	if places.size() < 3:
		_fail("However long a round takes, the next one opens on beat %s" % [places.keys()])
	duel.ears.free()


# In a browser only those start at once who can be heard, and the others follow one by one. They all do from the same place, because
# that tells the page who belongs together. Anywhere else everybody starts at once.
func _in_turns() -> void:
	for web: bool in [true, false]:
		var duel := Duel.new(root, 600)
		var music: Node = duel.ears.get(&"_music")
		music.set(&"in_turns", web)
		AudioServer.lock() # Nobody gets any further than where they start.
		duel.start(1, 0)
		var before := []
		var late := 0
		for i: int in 300:
			if i == 60:
				duel.game.cut(duel.game.fighters[0].sword, duel.game.fighters[1], &"slash")
				duel.game._end_map(-1)
			if i:
				duel.run(1)
			var voices: Array = music.get(&"_sets")[music.get(&"_live")]
			var play := voices.filter(func(voice: AudioStreamPlayer) -> bool: return voice.playing)
			var silent := play.filter(func(voice: AudioStreamPlayer) -> bool: return voice.volume_linear == 0.0 and voice not in before)
			late = late + 1 if play.size() < voices.size() else 0
			if late > (5 if web else 0):
				_fail("%d ticks into a fight the song still isn't complete" % i)
			elif voices.any(func(voice: AudioStreamPlayer) -> bool: return voice.volume_linear > 0.0 and voice not in play):
				_fail("%d ticks into a fight one of the layers should be heard, but it hasn't started" % i)
			elif play.any(func(voice: AudioStreamPlayer) -> bool: return voice.get_playback_position() != play[0].get_playback_position()):
				_fail("%d ticks into a fight the layers have started from different places" % i)
			elif web and silent.size() > (0 if i == 0 else 1):
				_fail("%d ticks into a fight %d layers start at once that nobody can hear" % [i, silent.size()])
			before = play
		AudioServer.unlock()
		duel.ears.free()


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
	var heard := sound.play(&"dive").stream.get_length()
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
	Rules.upends = false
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
	Rules.upends = true


# Two blades that meet bang on that very tick.
func _clash() -> void:
	var duel := Duel.new(root, 50)
	duel.press(0, Controls.ATTACK)
	duel.press(1, Controls.ATTACK)
	while duel.game.fighters[0].lock <= 0.0 and duel.ears.now < 20:
		duel.run(1)
	var met := duel.ears.now
	duel.run(20)
	if duel.ears.when(&"clash_bang") != [met]:
		_fail("Two swords meet on tick %d and sound like it on %s" % [met, duel.ears.when(&"clash_bang")])
	duel.ears.free()


# How loud the loudest of everything is that isn't a blade or a kill, music included.
func _rest(sound: Sound, music := true) -> float:
	var loudest := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")) if music else Sound.SILENT_DB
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


# Winding up for a throw clicks from step to step, higher and louder, and rings on the very tick it won't go any further. It stops as
# soon as they do something else, and stands still with the picture. A toss doesn't click, and nor does what computers do among
# themselves. The further they've wound up, the more there is to hear of the throw and of where it ends.
func _winds() -> void:
	const STEPS := [7, 12, 17, 22, 27, 32]
	var thrown := {}
	for deed: Array in [["all the way", 60, STEPS, [36]], ["for a toss", 6, [], []], ["and then slashes", 60, [7, 12], []],
			["through a standstill", 60, [7, 12, 23, 28, 33, 38], [42]], ["among computers", 60, [], []]]:
		var story: String = deed[0]
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		var seat: Controls.Seat = duel.game.controls.seats[0]
		var rumble := Rumble.new(duel.game.controls)
		var felt := {}
		rumble.series = duel.game
		rumble.shake = func(_pad: int, _heavy: float, light: float, _seconds: float) -> void: felt[ears.now] = light
		Stage.rock(duel.game.arena, Vector2(800, Stage.FLOOR - 400), Vector2(816, Stage.FLOOR))
		if story == "among computers":
			seat.source = Controls.CPU
		seat.aim = Vector2.RIGHT
		seat.button(Controls.THROW, true)
		for i: int in deed[1]:
			if i == 15 and story == "and then slashes":
				seat.button(Controls.ATTACK, true)
				seat.button(Controls.ATTACK, false)
			elif i == 15 and story == "through a standstill":
				duel.game.freeze = 5.5 * STEP
			duel.run(1)
			rumble.tick(STEP)
		seat.button(Controls.THROW, false)
		while ears.now < 200 and duel.game.fighters[0].sword.state != Sword.State.STUCK:
			duel.run(1)
		if ears.when(&"wind_deep") != deed[2] or ears.when(&"full_deep") != deed[3]:
			_fail("Somebody winds up %s, which clicks on %s and rings on %s" % [story, ears.when(&"wind_deep"), ears.when(&"full_deep")])
		if not felt.has_all(deed[2] + deed[3]):
			_fail("Somebody winds up %s, and it clicks on %s, but their pad does on %s" % [story, deed[2] + deed[3], felt.keys()])
		for climbs: Array in [ears.pitches.get(&"wind_deep", []), ears.lifts.get(&"wind_deep", []), deed[2].map(func(at: int) -> float: return felt.get(at, 0.0))]:
			for i: int in range(1, climbs.size()):
				if climbs[i] <= climbs[i - 1]:
					_fail("Somebody winds up %s, and that climbs like this: %s" % [story, climbs])
					break
		thrown[story] = [&"sling", &"whoosh", &"stick_deep"].map(func(cue: StringName) -> Array: return ears.lifts.get(cue, []))
		ears.free()
	var hard: Array = thrown["all the way"]
	var toss: Array = thrown["for a toss"]
	var heard := (hard + toss).map(func(lifts: Array) -> int: return lifts.size())
	if heard != [1, 1, 1, 1, 0, 1] or hard[0][0] <= toss[0][0] or hard[2][0] <= toss[2][0]:
		_fail("A throw with everything they've got and a toss sound like %s and %s" % [hard, toss])
	var both := Duel.new(root, 600)
	for i: int in 2:
		both.game.controls.seats[i].button(Controls.THROW, true)
	both.run(40)
	var clicks := [&"wind_deep", &"wind_glass"].map(func(cue: StringName) -> Array: return both.ears.lifts.get(cue, []))
	if clicks[0].size() != STEPS.size() or clicks[0] != clicks[1] or absf(clicks[0][-1] + 3.0) > 0.1:
		_fail("Two wind up at once, and that's this much louder than one: %s" % [clicks])
	both.ears.free()


# Slashes at nothing empty a sword's battery, and they get higher the less of it there is. Then it goes out, and the ring of the last
# slash with it. Meanwhile every press strikes a flint, and it can be heard and felt to light up again, unless they slash that very
# moment or have lost it by then.
func _beams() -> void:
	for story: String in ["waits", "slashes at once", "is knocked down", "is a computer"]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		var body := duel.game.fighters[0]
		var human := story != "is a computer"
		var rumble := Rumble.new(duel.game.controls)
		var felt := []
		var begun := {}
		var struck := []
		rumble.series = duel.game
		rumble.shake = func(_pad: int, _heavy: float, _light: float, _seconds: float) -> void: felt.append(ears.now)
		duel.game.event.connect(rumble.event)
		duel.game.event.connect(func(kind: StringName, _actor: int, _target: int, _at: Vector2, _value: int) -> void:
			begun.get_or_add(kind, []).append(ears.now))
		if not human:
			duel.game.controls.seats[0].source = Controls.CPU
		var rings := false
		while ears.now < 200 and not begun.has(&"relight"):
			var gone: int = ears.now - begun[&"snuff"][0] if begun.has(&"snuff") else -1
			var hurries := story == "slashes at once" and absf(body.sword.out - 3 * STEP) < 0.5 * STEP
			if ears.now in [0, 20, 40] or gone in [5, 20] or hurries:
				duel.press(0, Controls.ATTACK)
				if gone > 0:
					struck.append(ears.now + 1)
			if gone == 30 and story == "is knocked down":
				duel.game.knock_down(body, duel.game.fighters[1], Vector2.LEFT, &"punch")
			duel.run(1)
			rumble.tick(STEP)
			if gone == 5:
				rings = "slash_deep" in _heard(ears, &"sword")
				duel.game.freeze = 4.5 * STEP # One press is one press, even if the picture stands still.
		var slashes: Array = begun.get(&"slash", [])
		var out: Array = begun.get(&"snuff", [])
		var back: Array = begun.get(&"relight", [])
		var who := "Somebody with an empty battery who %s" % story
		if slashes.size() != (4 if story == "slashes at once" else 3) or out.size() != 1 or back.size() != 1:
			_fail("%s: %s" % [who, begun])
			ears.free()
			continue
		var pitches: Array = ears.pitches[&"slash_deep"].slice(0, 3)
		if pitches != Array(Sound.THIN):
			_fail("%s slashes at these pitches: %s" % [who, pitches])
		if ears.when(&"snuff_deep") != out or rings:
			_fail("%s has none from tick %d on: %s, and the slash %s" % [who, out[0], ears.when(&"snuff_deep"), "rings on" if rings else "stops"])
		if ears.when(&"flint") != (struck if human else []):
			_fail("%s presses on %s and strikes on %s" % [who, struck, ears.when(&"flint")])
		if ears.when(&"relight_deep") != (back if story in ["waits", "is a computer"] else []):
			_fail("%s has it back on tick %d and hears %s" % [who, back[0], ears.told])
		if human and (out[0] not in felt or back[0] not in felt):
			_fail("%s feels something on %s" % [who, felt])
		ears.free()


# Whoever misses hardly makes a noise, whatever they do it with and even if it scratches the rock. What they hit can be heard.
func _misses() -> void:
	var kits := {"a double sword": [Perks.Perk.DOUBLE], "one in each hand": [Perks.Perk.TWIN], "a giant's sword": [Perks.Perk.GIANT]}
	for way: String in ["a sword", "a fist"] + kits.keys():
		for rock: bool in [false, true]:
			var duel := Duel.new(root, 600, kits.get(way, []))
			if rock:
				Stage.rock(duel.game.arena, Vector2(368, Stage.FLOOR - 64), Vector2(432, Stage.FLOOR), Stage.Ground.DIRT)
			if way == "a fist":
				duel.game.swords[0].drop(Vector2(900, Stage.FLOOR - 40))
			duel.run(60)
			duel.ears.levels.clear()
			for i: int in 3:
				duel.press(0, Controls.ATTACK)
				duel.run(40 if way == "a fist" else 20)
			var heard := duel.ears.levels
			heard.erase(&"snuff_deep")
			var goes := &"punch" if way == "a fist" else &"slash_deep"
			var loudest: float = heard.values().map(func(levels: Array) -> float: return levels.max()).max()
			if heard.get(goes, []).size() != 3 or heard.has(&"dig_small") != rock or loudest > Sound.MIX[&"cut"][1] - 10.0:
				_fail("Missing three times with %s%s sounds like this: %s" % [way, " and scratching the rock" if rock else "", heard])
			duel.ears.free()


# Whoever catches hold of a wall smacks a hand onto it, harder out of a fast fall, and feels it. It scrapes for as long as they slide,
# and two of them are as loud as one, but a long slide sinks back to a trickle. A notch in the rock isn't a new wall, but after a
# jump off it, it is one again. Nobody hears what computers do among themselves.
func _walls() -> void:
	var smacks: Array[float] = []
	for story: String in ["slowly", "fast", "among computers"]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		var body: Fighter = duel.game.fighters[0]
		var seat: Controls.Seat = duel.game.controls.seats[0]
		var rumble := Rumble.new(duel.game.controls)
		var felt: Array[int] = []
		rumble.series = duel.game
		rumble.shake = func(_pad: int, _heavy: float, _light: float, _seconds: float) -> void: felt.append(ears.now)
		Stage.rock(duel.game.arena, Vector2(640, 104), Vector2(656, Stage.FLOOR))
		duel.hold(0, Vector2(640 - Fighter.HALF_WIDTH, 200))
		if story == "fast":
			body.velocity.y = 900.0
		elif story == "among computers":
			seat.source = Controls.CPU
		var grabs: Array[int] = []
		var held := 0
		var gone := 0
		var since := 0
		for i: int in 200:
			# They slip off for a moment, then let go, and later they jump off and come back.
			seat.button(Controls.RIGHT, i < 40 or i in range(43, 60) or i >= 75)
			seat.button(Controls.JUMP, i == 100)
			duel.run(1)
			rumble.tick(STEP)
			held = held + 1 if body.gripping else 0
			gone = 0 if body.gripping else gone + 1
			since = 0 if held == 1 or ears.when(&"scrape").has(ears.now) else since + 1
			if held == 1 and i != 43:
				grabs.append(ears.now)
			var most := 17 if body.grip_time < Sound.WEARS.x else 33
			if story != "among computers" and held and since > most or gone > 5 and _heard(ears, &"wall"):
				_fail("Somebody falls %s and hasn't scraped for %d ticks, %d after grabbing a wall and %d after letting go" % [story, since, held, gone])
		if story == "among computers":
			grabs.clear()
		if grabs.size() != 3 and story != "among computers" or ears.when(&"cling") != grabs or felt != grabs or ears.when(&"kick").size() != mini(grabs.size(), 1):
			_fail("Somebody falls %s and gets hold of a wall on %s, which smacks on %s, is felt on %s and sends them off on %s" % [
				story, grabs, ears.when(&"cling"), felt, ears.when(&"kick")])
		elif grabs:
			smacks.append(ears.lifts[&"cling"][0])
		ears.free()
	if smacks.size() != 2 or smacks[1] < smacks[0] + 3.0:
		_fail("Hands smack onto a wall this much louder, slowly and fast: %s" % [smacks])
	var both := Duel.new(root, 600)
	Stage.rock(both.game.arena, Vector2(640, 104), Vector2(656, Stage.FLOOR))
	for i: int in 2:
		both.hold(i, Vector2(656 + Fighter.HALF_WIDTH if i else 640 - Fighter.HALF_WIDTH, 200))
		both.game.controls.seats[i].button(Controls.LEFT if i else Controls.RIGHT, true)
	both.run(30)
	var rubs: Array = both.ears.lifts.get(&"scrape", [])
	if rubs.size() < 4 or rubs.any(func(lift: float) -> bool: return absf(lift + 3.0) > 0.1):
		_fail("Two slide down a wall, this much louder than one: %s" % [rubs])
	both.ears.free()
	var long := Duel.new(root, 600)
	Stage.rock(long.game.arena, Vector2(640, 104), Vector2(656, Stage.FLOOR))
	long.hold(0, Vector2(640 - Fighter.HALF_WIDTH, 200))
	long.game.controls.seats[0].button(Controls.RIGHT, true)
	long.run(240)
	rubs = long.ears.lifts.get(&"scrape", [0.0])
	var late := long.ears.when(&"scrape").filter(func(tick: int) -> bool: return tick > 120)
	if rubs[0] < 0.0 or rubs[-1] > Sound.WORN_DB or late.size() < 3 or late.size() > 6:
		_fail("Somebody slides down a wall for four seconds, this loud %s, and still scrapes on %s" % [rubs, late])
	long.ears.free()


# In teams somebody's partner can bring them back by standing on them. Their heart beats at once, for the partner to hear and to feel,
# and before they're up there's all of them to be heard coming back together. If their partner goes down, too, or leaves, that breaks
# off at once. Coming back, they hear only what's still to be done.
func _mends() -> void:
	for how: String in ["stays", "falls, too", "leaves"]:
		var duel := Duel.new(root, 50, [], Series.Mode.LAST, 4)
		duel.game.rules.revive = 2
		duel.press(1, Controls.ATTACK)
		while duel.game.fighters[0].hp > 0 and duel.ears.now < 200:
			duel.run(1)
		# Not into the same slash.
		duel.run(20)
		var felt := duel.pads()
		var body := duel.game.fighters[0]
		var partner := duel.game.fighters[2]
		partner.center_on(body.center())
		while not body.lifted and duel.ears.now < 400:
			duel.run(1)
		var came := duel.ears.now
		while not duel.ears.when(&"mend") and duel.ears.now < 400:
			duel.run(1)
		var from := duel.ears.now
		var beats: Array = duel.ears.when(&"heart").duplicate()
		var late := [came, came + Sound.PULSE / STEP, came + (2.0 - Series.GATHERS) / STEP]
		if beats.size() != 2 or beats[0] != came or absf(beats[1] - late[1]) > 1.5 or absf(from - late[2]) > 1.5 or not felt[2].has(came):
			_fail("Their partner stands by them from %d on, their heart beats on %s and they come back together on %d, not on %s; the partner feels %s" % [
				came, beats, from, late, felt[2]])
		duel.run(20)
		if how != "stays":
			if how == "leaves":
				partner.center_on(partner.center() - Vector2(90, 0))
			else:
				partner.strike(Vector2.UP)
			duel.run(12)
			if "mend" in _heard(duel.ears, &"pad"):
				_fail("Somebody's partner %s while they're bringing them back, and that doesn't break off: %s" % [how, duel.ears.told])
		duel.run(60)
		var ups := duel.ears.when(&"return")
		var due := from + roundi(Series.GATHERS / STEP)
		if duel.ears.when(&"mend") != [from] or ups.size() != int(how == "stays") or ups.any(func(tick: int) -> bool: return absi(tick - due) > 1):
			_fail("Somebody is cut, their partner %s, they come back together on %s and get up on %s, not on %d" % [
				how, duel.ears.when(&"mend"), ups, due])
		if how == "leaves":
			var left := body.return_in
			partner.center_on(body.center())
			while not body.lifted and duel.ears.now < 800:
				duel.run(1)
			var again := duel.ears.now
			# It takes a moment of real time for a voice to know where it is.
			for i: int in 3:
				await physics_frame
			var voices: Array = duel.ears.get(&"_groups")[&"pad"].filter(func(voice: AudioStreamPlayer2D) -> bool: return _plays(voice, "mend"))
			var at: float = voices[0].get_playback_position() if voices else 0.0
			duel.run(roundi(left / STEP) + 2)
			if duel.ears.when(&"mend") != [from, again] or duel.ears.when(&"heart") != beats or at < Series.GATHERS - left or duel.ears.when(&"return").size() != 1:
				_fail("Their partner is back on %d with %.2f s to go, and they hear %s, from %.2f s on, and get up on %s" % [
					again, left, duel.ears.told, at, duel.ears.when(&"return")])
		duel.ears.free()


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


# A cut stops the picture, and so do boots on a head. Until that moves on there's nothing else to hear or feel but a song that's
# stuck, and then comes the blow. A head that's been jumped on pops off right after that, unless the body lies on its back. If
# somebody only loses their sword, that whirls away and nothing about it sounds like a kill.
func _cuts() -> void:
	var duel: Duel
	for story: String in ["cut", "cut as the last one", "jumped on", "jumped on as the last one", "jumped on in a canyon that lies on its back", "run over by somebody on a hook"]:
		var over := "last" in story
		var lying := "lies" in story
		var towed := "hook" in story
		var cue := &"cut" if "cut" in story else &"strike" if towed else &"stomp"
		duel = Duel.new(root, 50, [], Series.Mode.LAST if over else Series.Mode.SLAYER)
		duel.game.rules.respawn = 2 # So a deathmatch goes on.
		var ears := duel.ears
		var rival := duel.game.fighters[1]
		var felt := duel.pads()
		ears.call(&"_hold", &"fly_steel", Stage.MIDDLE, func() -> bool: return true)
		var flying: AudioStreamPlayer2D = ears.get(&"_held").keys()[0]
		if cue == &"cut":
			duel.press(0, Controls.ATTACK)
		elif lying:
			duel.lie()
		elif not towed:
			duel.hold(0, rival.center() - Vector2(0, 130))
		var stopped := []
		var silent := []
		for i: int in 60:
			if (lying or towed) and i == 10:
				duel.tread(towed)
			else:
				duel.run(1)
			if duel.game.freeze > 0.0001:
				stopped.append(ears.now)
			if _rest(ears, false) <= Sound.SILENT_DB:
				silent.append(ears.now)
		if stopped.size() != roundi((Series.LAST_FREEZE if over else Series.CUT_FREEZE) / STEP) or silent != stopped:
			_fail("Somebody is %s. Everything stops on %s and is silent on %s" % [story, stopped, silent])
			continue
		if not over and (not flying.playing or flying.volume_db <= Sound.SILENT_DB):
			_fail("A sword that's still in the air is never heard again after somebody is %s" % story)
		var blow: int = stopped[-1] + 1
		var pops := [blow + roundi(Pancake.HELD / STEP)] if cue == &"stomp" else []
		if ears.when(cue) != [stopped[0]] or ears.when(&"ko_blow") != [blow] or ears.when(&"ko_burst") != [blow] or ears.when(&"stomp_pop") != pops:
			_fail("Somebody is %s on tick %d and bursts on %d with %s" % [story, stopped[0], blow, ears.told])
		for other: StringName in [&"cut", &"stomp", &"strike", &"boop", &"boop_up"]:
			if other != cue and ears.when(other):
				_fail("Somebody is %s, but it sounds like %s" % [story, other])
		for pad: int in 2:
			if not felt[pad].has(stopped[0]) or felt[pad].find_key(felt[pad].values().max()) != blow:
				_fail("Somebody is %s on tick %d, and the blow comes on %d, but pad %d feels %s" % [story, stopped[0], blow, pad, felt[pad]])
		ears.free()

	duel = Duel.new(root, 50)
	duel.game.rules.disarms = true
	duel.press(0, Controls.ATTACK)
	duel.run(20)
	var hit := duel.ears.when(&"disarm")
	if hit.size() != 1 or duel.ears.when(&"lost_glass") != [hit[0] + roundi(Series.DISARM_FREEZE / STEP) + 1]:
		_fail("Somebody's sword whirls away with %s" % duel.ears.told)
	for cue: StringName in [&"cut", &"ko_blow", &"clash_bang"]:
		if duel.ears.when(cue):
			_fail("Somebody has only lost their sword, but it sounds like %s" % cue)
	duel.ears.free()

	# Slashing back at the last moment breaks off what it sounded like until then.
	for cue: String in ["disarm", "cut", "burst_hit"]:
		duel = Duel.new(root, 50)
		duel.game.rules.disarms = cue == "disarm"
		duel.game.fighters[1].shielded = cue == "burst_hit"
		duel.press(0, Controls.ATTACK)
		while not duel.game.holds() and duel.ears.now < 20:
			duel.run(1)
		var started: Array = duel.ears.get(&"_groups")[&"duel"].filter(func(voice: AudioStreamPlayer2D) -> bool: return _plays(voice, cue))
		duel.press(1, Controls.ATTACK)
		duel.run(12)
		if started.size() != 1 or _plays(started[0], cue) or duel.ears.when(&"clash_bang").size() != 1:
			_fail("Somebody slashes back at the last moment, and it sounds like %s" % duel.ears.told)
		if duel.ears.when(&"lost_glass") or duel.ears.when(&"ko_blow") or duel.ears.when(&"burst") or _rest(duel.ears) <= Sound.SILENT_DB:
			_fail("Slashing back at the last moment sounds like it was too late: %s" % duel.ears.told)
		duel.ears.free()


# Whatever gets to a shield, it cracks on that very tick and bursts once the picture moves on, which is also when both pads shake
# hardest. Nobody has died or lost a sword, so nothing may sound like it, and not like two swords that meet either.
func _shields() -> void:
	for how: String in ["slash", "thrown sword", "pair of boots", "hook", "blast"]:
		var blast := how == "blast"
		var duel := Duel.new(root, 600 if blast else 240 if "sword" in how else 50, [], Series.Mode.SLAYER, 4 if blast else 2)
		var ears := duel.ears
		var rival := duel.game.fighters[1]
		var felt := duel.pads()
		rival.shielded = true
		ears.call(&"_hold", &"fly_steel", Stage.MIDDLE, func() -> bool: return true)
		match how:
			"slash": duel.press(0, Controls.ATTACK)
			"thrown sword": duel.throw(0, 240)
			"pair of boots": duel.hold(0, rival.center() - Vector2(0, 130))
			"hook": duel.tread(true)
			"blast":
				# Their partner stands right beside them and has one too. Both together are one sound.
				for id: int in [2, 3]:
					duel.game.fighters[id].center_on(duel.game.fighters[id - 2].center() + Vector2(20, 0))
				duel.game.fighters[3].shielded = true
				var fuse := Perks.Fuse.new(duel.game.fighters[0].sword, rival.center(), Perks.BLAST)
				fuse.left = STEP
				duel.game.perks.fuses.append(fuse)
		var stopped := []
		var bursts := []
		while ears.now < (bursts[0] + 20 if bursts else 60):
			duel.run(1)
			if duel.game.freeze > 0.0001:
				stopped.append(ears.now)
			if _rest(ears, false) <= Sound.SILENT_DB:
				_fail("A %s gets to a shield, and on tick %d it's as silent as when somebody dies" % [how, ears.now])
			bursts = ears.when(&"burst")
		if bursts.size() != 1 or ears.when(&"burst_hit") != [bursts[0] - roundi(Series.CUT_FREEZE / STEP)] or bursts[0] != stopped[-1] + 1:
			_fail("A %s gets to a shield, the picture stands still on %s, and it sounds like %s" % [how, stopped, ears.told])
			continue
		for pad: int in 2:
			if felt[pad].find_key(felt[pad].values().max()) != bursts[0]:
				_fail("A %s bursts a shield on tick %d, but pad %d feels %s" % [how, bursts[0], pad, felt[pad]])
		for cue: StringName in ears.told:
			if cue in [&"cut", &"disarm", &"stomp", &"strike"] or cue.get_slice("_", 0) in ["ko", "lost", "clash"]:
				_fail("A %s bursts a shield, but it sounds like %s" % [how, cue])
		ears.free()

	# When a round starts, everybody hears that some have one. Two of them are one sound.
	for shields: int in 3:
		var duel := Duel.new(root, 200)
		for id: int in shields:
			duel.game.fighters[id].shielded = true
		duel.game.event.emit(&"map", -1, -1, Vector2.ZERO, 0)
		duel.run(10)
		if duel.ears.when(&"shield").size() != mini(shields, 1):
			_fail("A round starts with %d shields and %s" % [shields, duel.ears.told])
		duel.ears.free()


# Whoever is punched can be heard to get up again, and so can whoever falling rock comes down on, as the picture pops them up.
# If they've still got their sword, it only drops, because one that whirls away has been cut out of a hand. Nothing about it
# sounds like a kill.
func _boops() -> void:
	for case: int in 4:
		var rock := case % 2 == 1
		var armed := case > 1
		var duel := Duel.new(root, 36)
		var ears := duel.ears
		var body := duel.game.fighters[0]
		var rival := duel.game.fighters[1]
		body.sword.drop(Vector2(300, Stage.FLOOR - 40))
		if not armed:
			rival.sword.drop(Vector2(900, Stage.FLOOR - 40))
		duel.run(30)
		if rock:
			ears.now += 1
			duel.game.knock_down(rival, body, Vector2.DOWN, &"rock")
			ears.tick(STEP, duel.game)
		else:
			duel.press(0, Controls.ATTACK)
		while rival.daze <= 0.0 and ears.now < 90:
			duel.run(1)
		var down := ears.now

		while rival.daze > 0.0 and ears.now < 200:
			duel.run(1)
		var up := ears.when(&"boop_up" if rock else &"up")
		if ears.when(&"boop" if rock else &"sock") != [down] or ears.when(&"flop").size() != int(not rock) or up.size() != 1 or ears.when(&"up" if rock else &"boop_up"):
			_fail("Somebody is down on tick %d and up on %d with %s" % [down, ears.now, ears.told])
		elif absi(ears.now - up[0] - roundi((Model.POPS if rock else Sound.WAKE) / STEP)) > 1:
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


# Whatever matters most wins. Something small isn't heard under a bang, and a body is worth a few splats.
func _under_a_bang() -> void:
	var duel := Duel.new(root, 600)
	var ears := duel.ears
	var wait := func(ticks: int) -> void:
		for i: int in ticks:
			ears.tick(STEP, duel.game)
	ears.play(&"clash_bang")
	var drowned := not ears.play(&"land")
	wait.call(60)
	if not drowned or not ears.play(&"land"):
		_fail("Somebody who lands %s heard" % ["isn't" if drowned else "during a bang is"])
	for i: int in 2:
		ears.event(&"ko", 0, 1, Stage.MIDDLE, 0)
		for piece: int in 5:
			wait.call(20)
			ears.slap(Stage.MIDDLE, 900.0, false)
		ears.slap(Stage.MIDDLE, 900.0, true)
	if ears.when(&"ko_chunk").size() != 2 * Sound.PIECES or ears.when(&"ko_head").size() != 2:
		_fail("Two bodies come down with %s" % ears.told)
	ears.free()


# Whatever starts pushes back what's still ringing, and for what blades do to each other everything else steps back. A dive is a
# warning for whoever is under it, and there's less to hear of what only computers do.
func _calm() -> void:
	# What starts how many ticks after something else, and whether that has to step back for it. It doesn't if they belong
	# together, for something quiet or for rock. A sword that's on its way never does.
	for start: Array in [[&"parry", 10, true], [&"parry", 3, false], [&"slash_glass", 10, false], [&"dig_big", 10, false]]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		var old := ears.play(&"perk_twin")
		ears.call(&"_hold", &"fly_steel", Stage.MIDDLE, func() -> bool: return true, 10.0)
		var flying: AudioStreamPlayer2D = ears.get(&"_held").keys()[0]
		var level := Vector2(old.volume_db, flying.volume_db)
		for i: int in start[1]:
			ears.tick(STEP, duel.game)
		var newer := ears.play(start[0])
		if start[2]:
			level.x = newer.volume_db - Sound.NEWER
		if not Vector2(old.volume_db, flying.volume_db).is_equal_approx(level):
			_fail("%s leaves what was there at %s dB, not %s" % [start, Vector2(old.volume_db, flying.volume_db), level])
		ears.free()

	# What's still ringing steps back for two blades that meet. News for everybody doesn't.
	var duel := Duel.new(root, 600)
	var ears := duel.ears
	var gold: AudioStreamPlayer2D = ears.call(&"_warn", &"take_gold")
	var old := ears.play(&"perk_twin")
	var loud := gold.volume_db
	for i: int in 20:
		if i == 10:
			ears.event(&"clash", 0, 1, Stage.MIDDLE, 1)
		ears.tick(STEP, duel.game)
	var level: float = Sound.MIX[&"clash_bang"][1] + Sound.PLACED_DB - Sound.NEWER
	if not is_equal_approx(gold.volume_db, loud) or not is_equal_approx(old.volume_db, level):
		_fail("After a clash the news goes on at %.1f dB instead of %.1f, and the rest at %.1f instead of %.1f" % [gold.volume_db, loud, old.volume_db, level])
	ears.free()

	for deed: Array in [
		[&"clash", 1], [&"clash", 2], [&"parry", 1], [&"disarm", 0], [&"knock", 0], [&"boop", 0], [&"boom", Perks.BLAST], [&"ko", 0],
	]:
		duel = Duel.new(root, 600)
		ears = duel.ears
		duel.game.swords[1].drop(Stage.MIDDLE) # For the parry.
		var before := ears.play(&"warp").volume_db
		ears.event(deed[0], 0, 1, Stage.MIDDLE, deed[1])
		for i: int in 25:
			ears.tick(STEP, duel.game)
		var by := ears.play(&"warp").volume_db - before
		if not is_equal_approx(by, Sound.AWE_DB):
			_fail("After %s, what people do all the time is this much louder: %.1f" % [deed, by])
		for news: StringName in [&"disarm", &"sock", &"boop", &"stomp", &"stick_gold", &"here_gold"]:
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
		var held: bool = ears.get(&"_awe") > 0.0
		for i: int in 8:
			ears.tick(STEP, duel.game)
		var due := [&"slash_deep", &"sling", &"fly_deep", &"disarm", &"sock", &"clash_bang"]
		if near:
			due += [&"draw", &"jump", &"flip", &"kick", &"land", &"dash", &"thud", &"dig_small", &"whirl", &"fan", &"whoosh", &"lost_deep"]
		if held != near or not ears.told.has_all(due) or not near and ears.told.size() != due.size():
			_fail("What a computer does %s somebody holds things up: %s. It sounds like %s" % ["next to" if near else "far from", held, ears.told])
		# They hear all about every kill and whoever they knock down themselves, and everybody drops after the canyon.
		ears.event(&"knock", 1, 0, Stage.MIDDLE, 0)
		ears.event(&"land", 0, -1, Stage.MIDDLE, 0)
		ears.tick(STEP, duel.game)
		duel.game.how = &"slash"
		ears.event(&"stomp", 0, 0, Stage.MIDDLE, 0)
		ears.event(&"ko", 0, 0, Stage.MIDDLE, 0)
		ears.tick(STEP, duel.game)
		ears.set(&"_aloft", Sound.DROP_TIME)
		ears.event(&"land", 0, -1, Stage.MIDDLE, 0)
		ears.tick(STEP, duel.game)
		for cue: StringName in [&"flop", &"cut", &"stomp", &"plop"]:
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

	# The canyon turns there and back. When it only swings, nobody hears that it's back the way it was.
	for turn: Array in [
		[Rules.World.SWING, {&"omen_swing": [0.0, 0.0], &"world_swing": [0.0, 0.0], &"turned_swing": [0.0]}],
		[Rules.World.FLIP, {&"omen_flip": [0.0, 0.0], &"world_flip": [0.0, 0.0], &"turned_flip": [0.0]}],
		[Rules.World.TILT, {&"omen_tilt": [0.0, 0.0], &"world_tilt": [0.0], &"stand_tilt": [0.0]}],
	]:
		duel = Duel.new(root, 600)
		for value: int in [turn[0], 0]:
			for kind: StringName in [&"omen", &"world", &"turned"]:
				duel.ears.event(kind, -1, -1, Vector2.ZERO, value)
		if duel.ears.lifts != turn[1]:
			_fail("The canyon turns there and back, this much louder: %s" % duel.ears.lifts)
		duel.ears.free()


# In a sword fight it's the bros who talk, each with his own voice, and all any of them ever says is one word. One of them
# speaks at a time, about whatever happened last, and only if there's somebody to hear it.
func _words() -> void:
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
		# When nobody has won, somebody from each side says they have.
		[[0, 1, 2], [[1, &"ko", 2, 1], [1, &"done", -1, -1]], [[1, "win", 0.0, 2], [1, "win", Sound.LANDING * 0.5, 1]]],
		[[0, 1, 2], [[1, &"ko", -1, 1], [1, &"ko", -1, 0], [1, &"done", 1, -1]], [[1, "win", proud, 1], [1, "robbed", proud + Sound.ANSWER_WAIT, 0]]],
	]:
		var duel := Duel.new(root, 600)
		var ears := duel.ears
		var bodies := duel.game.fighters
		duel.game.rules.to_win = 4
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

	# They say hello as well.
	var ears := Ears.new()
	root.add_child(ears)
	Model.cast.assign([bro, bro])
	ears.greet(1)
	ears.tick(STEP, null)
	if ears.pitches != {StringName(line + "ko"): [Sound.SECOND_BRO]}:
		_fail("The second one to sit down as the same bro says %s" % ears.pitches)
	ears.free()
	Model.cast.clear()


# Before the first sudden death the music stops, and a clock ticks away the last three seconds. A map with a time limit ends on
# wooden blocks.
func _noon() -> void:
	var duel: Duel
	var ears: Ears
	for mode: Series.Mode in [Series.Mode.LAST, Series.Mode.SLAYER]:
		duel = Duel.new(root, 600, [], mode)
		ears = duel.ears
		var game := duel.game
		var music: Node = ears.get(&"_music")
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
		if ears.told != ({&"clack": [60, 120, 180]} if game.timed else {&"tock_high": [60, 180], &"tock_low": [120]}) or songs != [true, game.timed]:
			_fail("The last seconds with %s sound like %s, and the music plays: %s" % ["a time limit" if game.timed else "none", ears.told, songs])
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
	ears.event(&"boing", 0, -1, Stage.MIDDLE, 1)
	duel.run(1)
	if ears.when(&"rope") != [ears.now]:
		_fail("The ropes throw somebody back with %s" % ears.told)
	ears.free()

	# Only what matters more comes close to either. Everything else steps back at once, even if nothing else could make it, and
	# is softer for a moment.
	for strike: StringName in [&"clack", &"tock_low", &"tock_high", &"toll"]:
		duel = Duel.new(root, 600)
		ears = duel.ears
		var kill := ears.play(&"ko_burst")
		var perk := ears.play(&"perk_twin")
		var blade := ears.play(&"disarm")
		ears.call(&"_hold", &"dive", Stage.MIDDLE, func() -> bool: return true)
		var dive: AudioStreamPlayer2D = ears.get(&"_held").keys()[0]
		var before := [kill.volume_db, perk.volume_db]
		var most := ears.play(strike).volume_db - Sound.NEWER
		if [kill.volume_db, perk.volume_db] != before or not is_equal_approx(blade.volume_db, most) or dive.volume_db > most + 0.01:
			_fail("When %s strikes, a kill and a power-up go from %s dB to %.1f and %.1f, and what should be at %.1f is at %.1f and %.1f" % [
				strike, before, kill.volume_db, perk.volume_db, most, blade.volume_db, dive.volume_db])
		for later: bool in [false, true]:
			for news: StringName in [&"cut", &"stomp", &"ko_blow", &"perk_giant", &"home", &"disarm"]:
				var by: float = ears.play(news).volume_db - ears.call(&"_plan", news)[1] - Sound.PLACED_DB
				if not is_equal_approx(by, 0.0 if later or news != &"disarm" else Sound.CLEAR_DB):
					_fail("%s after %s, %s is this much louder: %.1f" % ["Some time" if later else "Right", strike, news, by])
			for i: int in ceili(Sound.CLEAR / STEP) + 1:
				ears.tick(STEP, duel.game)
		# A tap is only there to keep time.
		var tug := ears.play(&"tug")
		var loud := tug.volume_db
		ears.play(strike, Sound.CENTRE, Sound.TAP_DB)
		var next := ears.play(&"tug")
		if tug.volume_db != loud or next.volume_db != loud:
			_fail("A tap of %s takes a tug from %.1f to %.1f dB, and the next one is at %.1f" % [strike, loud, tug.volume_db, next.volume_db])
		ears.free()

	# As long after that as between two ticks everybody is back at once, on the first beat of a phrase and on top of the rock.
	# If the round is over by then, only the calm layer plays, and the next one doesn't have to wait for the bell.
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
			if back not in range(40, 90) or not heard[39].is_equal_approx(Vector4(1, 0, 0, 0)):
				_fail("A round that ends right after the bell has the layers at %s, and in the next one the band is there on tick %d" % [heard[39], back - 40])
		elif absi(back - roundi(Sound.NOON / STEP)) > 1 or heard.slice(30, back).any(func(one: Vector4) -> bool: return one != Vector4.ZERO):
			_fail("After the bell and %s the band is back on tick %d, and before that they're at %s" % [story, back, heard[maxi(back, 1) - 1]])
		elif beats[back] != 0.0 or not heard[back].is_equal_approx(Vector4(0, 1, db_to_linear(Music.CLOSE_DB), 0)):
			_fail("After the bell and %s they come back at %s on beat %.2f" % [story, heard[back], beats[back]])
		ears.free()

	# All that is for a match's first sudden death and for any that could settle it. For the others the clock taps along until
	# the last tick, where the band takes a step back, and that and the bell are louder. After the bell it's in front again on a
	# beat, from the top, with the closing layer and out of the rock.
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
			game.map += int(again)
			ears.told.clear()
			ears.lifts.clear()
			heard.clear()
			dips.clear()
			for i: int in 340:
				ears.now = i
				game.elapsed = game.sudden - 4.0 + (i + 0.5) * STEP
				if i <= 200:
					music.set(&"_dug", 0.0) # As if the canyon had fallen over only just now.
				if i == 240 and (again or story != "one that never came"):
					ears.event(&"sudden", -1, -1, Vector2.ZERO, 0)
				ears.tick(STEP, game)
				heard.append(_layers(music))
				dips.append(music.get(&"_dip"))
		var all := Vector4(0, 1, 0, 0)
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
			var closes := heard.find_custom(func(one: Vector4) -> bool: return one.z > 0.0, 60)
			var beat: float = fmod(music.get(&"_beat"), Music.PHRASE) - (339 - front) * BEATS
			if dips[178] or not dips[181] or front not in range(299, 302 + ceili(1 / BEATS)):
				_fail("Sudden death again, with %s: the band steps back too soon (%s), or until tick %d" % [story, dips[178], front])
			elif not heard[239].is_equal_approx(before) or not heard[339].is_equal_approx(all + Vector4(0, 0, db_to_linear(Music.CLOSE_DB), 0)) or absi(closes - front) > 3:
				_fail("Sudden death again, with %s: first %s, then %s, and the closing layer from tick %d on, not %d" % [story, heard[239], heard[339], closes, front])
			elif absf(beat) > 0.05:
				_fail("Sudden death again, with %s: they're back on beat %.2f of a phrase" % [story, beat])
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

	# A giant's sword is lower, and with one in each hand they take turns.
	for kit: Array in [[], [Perks.Perk.DOUBLE], [Perks.Perk.TWIN], [Perks.Perk.GIANT]]:
		duel = Duel.new(root, 600, kit)
		for i: int in 2:
			duel.press(0, Controls.ATTACK)
			duel.run(60) # Long enough to fill up their battery again.
		var low := 1.0 / Sound.FOURTH if Perks.Perk.GIANT in kit else 1.0
		var due := {&"slash_deep": [low, low * (Sound.FOURTH if Perks.Perk.TWIN in kit else 1.0)]}
		if duel.ears.pitches != due:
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

	# Whoever has a hook strains at their sword like anybody who calls theirs. Then the line goes tight and takes them along until they
	# can pick it up, or it snaps because they've let go. After a tap it comes to them like any other, right into their palm. Rock on the
	# way is one crash and not one on every tick, and whoever is there goes down like a set of pins.
	var flights := {
		"holds": {&"hook": 1, &"reel": 1, &"hook_home": 1, &"fetch_deep": 1},
		"crashes through rock": {&"hook": 1, &"reel": 1, &"dig_usual": 1, &"hook_home": 1, &"fetch_deep": 1},
		"runs somebody over": {&"hook": 1, &"reel": 1, &"strike": 1, &"hook_home": 1, &"fetch_deep": 1},
		"lets go": {&"hook": 1, &"reel": 1, &"hook_lost": 1},
		"taps": {&"tug": 1, &"come_deep": 1, &"palm_deep": 1},
	}
	for case: String in flights:
		duel = Duel.new(root, 500, [Perks.Perk.HOOK], Series.Mode.SLAYER)
		duel.game.rules.respawn = 2
		ears = duel.ears
		var button := duel.game.controls.seats[0]
		var aside := Vector2(890, Stage.FLOOR - 200)
		Stage.rock(duel.game.arena, Vector2(960, Stage.FLOOR - 96), Vector2(976, Stage.FLOOR))
		duel.throw(0, 570.0)
		for i: int in 60:
			duel.run(1)
			duel.hold(1, aside)
		if "rock" in case:
			Stage.rock(duel.game.arena, Vector2(496, Stage.FLOOR - 160), Vector2(592, Stage.FLOOR), Arena.Ground.ROCK)
		elif "somebody" in case:
			aside = Vector2(640, Stage.FLOOR - 16)
		ears.told.clear()
		button.button(Controls.THROW, true)
		var ride: Array[float] = []
		for i: int in 70:
			if duel.game.fighters[1].hp > 0:
				duel.hold(1, aside)
			if i == {"lets go": 20, "taps": 4}.get(case, 69):
				button.button(Controls.THROW, false)
			duel.run(1)
			for reel: AudioStreamPlayer2D in ears.get(&"_held").keys().filter(_plays.bind("reel")):
				ride.append(reel.position.x)
		var heard := {}
		for cue: StringName in ears.told:
			if cue.get_slice("_", 0) in ["pull", "tug", "come", "palm", "home", "fetch", "reel", "hook", "dig", "strike"]:
				heard[cue] = ears.when(cue).size()
		if heard != {&"pull": 1}.merged(flights[case]) or ears.get(&"_held") or (ride and ride[-1] <= ride[0]):
			_fail("Somebody with a hook %s, and it sounds like %s, with the reel at %s" % [case, ears.told, ride])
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

	# However many holes that takes, it's one growl or a few, and that's all there is to hear of the rock.
	duel = Duel.new(root, 600, [Perks.Perk.PIERCE])
	Stage.rock(duel.game.arena, Vector2(560, Stage.FLOOR - 96), Vector2(800, Stage.FLOOR), Stage.Ground.DIRT)
	duel.throw(0, 640.0)
	duel.run(44)
	var growls := duel.ears.when(&"bore")
	if growls.size() < 1 or growls.size() > 3 or duel.ears.told.keys().any(func(cue: String) -> bool: return cue.begins_with("dig")):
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
	duel.game.controls.seats[0].pointed = Vector2.RIGHT # Straight ahead, or it would turn to whoever's up there.
	duel.press(0, Controls.THROW)
	while not ears.when(&"boom") and ears.now < 90:
		duel.hold(1, Vector2(520, Stage.FLOOR - 80)) # Over it, and just within reach.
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
	for way: StringName in [&"disarm", &"ko", &"knock", &"stomp"]:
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
		if way == &"stomp":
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
# as somebody loses it. Whoever pulls it out lets them out on the first beat after it pops, and they never lose count. They play
# from the top then, unless they've only just done that. If the canyon lies on them too, they need some time to dig first.
func _corked() -> void:
	var stuck := Vector4(0, 0, 0, db_to_linear(Music.STUCK_DB))
	for there: bool in [false, true]:
		var duel := Duel.new(root, 600, [], Series.Mode.PAY)
		var music: Node = duel.ears.get(&"_music")
		duel.game.arena.world = Rules.World.TILT if there else Rules.World.NORMAL
		var buried := Vector4(db_to_linear(Music.FLOAT_DB), 0, 0, 1)
		var all := Vector4(0, 1, 0, 0)
		var heard: Array[Vector4] = []
		var beats: Array[float] = []
		var first := 40 if there else 95 # Before they'd have dug themselves out anyway.
		for i: int in 600:
			var free := i < first or i in range(200, 205) or i in range(310, 400) or i in range(404, 470)
			if not free and not duel.game.job.carrier:
				duel.ears.event(&"fetch", 0, -1, Stage.MIDDLE, 1)
			duel.game.job.carrier = null if free else duel.game.fighters[0]
			if i == 10:
				music.call(&"go")
			duel.ears.tick(STEP, duel.game)
			heard.append(_layers(music))
			beats.append(music.get(&"_beat"))
		var songs := {first - 5: stuck, 190: all, 300: all, 320: stuck, 390: stuck, 415: stuck, 465: stuck, 590: all}
		if there:
			songs[80] = buried
		for i: int in songs:
			if not heard[i].is_equal_approx(songs[i]):
				_fail("Nobody has the golden sword until %d, from 200 to 205, 310 to 400 and 404 to 470, and on tick %d%s it sounds like %s" % [first, i, " of a map on its back" if there else "", heard[i]])
		for pull: int in ([470] if there else [95, 470]):
			var out := pull
			while out < pull + 90 and heard[out].y == 0.0:
				out += 1
			var began := beats[pull - 1]
			var wait := maxf(Sound.POPS / STEP * BEATS, Music.PICKUP if pull == 95 else 0.0)
			var top := absf(wrapf(beats[out], -Music.PHRASE / 2.0, Music.PHRASE / 2.0)) < 0.1
			if absf(began + (out - pull + 1) * BEATS - ceilf(began + wait)) > 0.1 or top != (pull == 95):
				_fail("Somebody pulls out the golden sword on tick %d and beat %.2f, and the band is out %d ticks later on beat %.2f" % [pull, beats[pull], out - pull, beats[out]])
		if not there and heard.slice(205, 300).any(func(layers: Vector4) -> bool: return layers.y == 0.0):
			_fail("Nobody has the golden sword for five ticks, and the band is gone for longer")
		for i: int in range(20, beats.size()):
			if absf(wrapf(beats[i] - beats[i - 1] - BEATS, -0.5, 0.5)) > 0.001:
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


func _plays(voice: AudioStreamPlayer2D, cue: String) -> bool:
	return voice.playing and voice.stream.resource_path.get_file().begins_with(cue)


# Every press in a menu and every side that sits down has something to play. A missing clip is a script error.
func _menus() -> void:
	var sound := _sound()
	for press: Controls.Cue in Controls.Cue.values():
		sound.menu(press)
		sound.tick(STEP, null)
	for id: int in 4:
		sound.greet(id)
	sound.tick(STEP, null)
	sound.free()


# Whatever somebody tries on the page with the controls sounds as it does in a match, without there being one. They whistle
# until they land.
func _guide() -> void:
	for id: int in 4:
		var sound := _sound()
		var voices := []
		for group: Array in sound.get(&"_groups").values():
			voices += group
		for one: Array in [
			[&"jump", 0, "jump"], [&"flip", 0, "flip"], [&"land", 0, "land"],
			[&"cling", 0, "cling"], [&"scrape", 0, "scrape"], [&"kick", 0, "kick"],
			[&"dive", 0, "dive"], [&"thud", 0, "thud"], [&"punch", 0, "punch"], [&"sock", 0, "sock"], [&"boop", 0, "boop"],
			[&"dash", -1, "dash rush_up"], [&"dash", 1, "dash rush_down"], [&"dash", 0, "dash rush_level"], [&"dodge", 0, "dodge"],
			[&"slash", 0, "slash_" + Sound.BLADES[id]], [&"disarm", 0, "disarm"], [&"lost", 0, "lost_" + Sound.BLADES[id]], [&"cut", 0, "cut"],
			[&"stomp", 0, "stomp stomp_pop"],
			[&"sling", 0, "sling"], [&"stick", 0, "stick_" + Sound.BLADES[id]], [&"fetch", 0, "fetch_" + Sound.BLADES[id]],
			[&"clash", 0, "clash_bang"], [&"recall", 0, "tug"],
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
		# The hand on the wall is quiet as soon as they jump off it.
		for kind: StringName in [&"scrape", &"kick"]:
			sound.act(kind, id, Vector2(640, 400), 0)
			for i: int in 6:
				sound.tick(STEP, null)
		if _heard(sound, &"wall"):
			_fail("P%d has jumped off the wall in the guide, but their hand still scrapes down it" % [id + 1])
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
# on the fanfare's big chord, or takes the air out of a draw and shuts everybody up. The winner has his say once the fanfare is
# through.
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
				for voice: AudioStreamPlayer2D in sound.get(&"_groups")[&"round"] + sound.get(&"_groups")[&"says"]:
					if voice.playing:
						var clip := voice.stream.resource_path.get_file().get_basename().rsplit("_", true, 1)[0]
						clip = "says" if clip.begins_with("says_") else clip
						if clip == "says" and began.has("win_none"):
							_fail("Somebody is still talking %f s after the air went out" % (i * STEP - began.win_none))
						if not began.has(clip):
							began[clip] = i * STEP
							lasts[clip] = voice.stream.get_length()
			var word := "win_none" if winner < 0 else "says"
			var due := lands if winner < 0 else lands + Sound.PROUD_WAIT
			if absf(began.get(word, INF) - due) > NEAR:
				_fail("%s comes at %s s instead of %f s, and the word lands at %f s" % [word, began.get(word), due, lands])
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


# Whoever wins the match gets the tune as a fanfare, on a page of its own. Once it's over, the song goes on behind its filter, from
# the top. After a draw it goes on all along, and whoever starts the next match doesn't have to hear the rest.
func _fanfares() -> void:
	for winner: int in [0, -1]:
		var duel := Duel.new(root, 600)
		var music: Node = duel.ears.get(&"_music")
		var fanfare: AudioStreamPlayer = music.get(&"_fanfare")
		duel.game.phase = Series.Phase.RESULT
		duel.game.scores.fill(duel.game.to_win)
		for i: int in 60:
			duel.ears.tick(STEP, duel.game)
		duel.game.phase = Series.Phase.DONE
		duel.ears.event(&"done", winner, -1, Vector2.ZERO, 0)
		var began := 0
		var calm: Array[float] = []
		var beats: Array[float] = []
		for i: int in 420:
			duel.ears.tick(STEP, duel.game)
			began = i + 1 if not began and fanfare.playing else began
			calm.append(_layers(music).x)
			beats.append(fmod(music.get(&"_beat"), Music.PHRASE))
		var due := (Music.PAUSE * 60.0 / Music.TEMPO - Music.LEAD) / STEP
		var over := ceili((Music.PAUSE + Music.FANFARE) * 60.0 / Music.TEMPO / STEP)
		if winner < 0:
			if began or calm.min() < 0.999:
				_fail("After a draw there's a fanfare from tick %d on, and the calm layer goes down to %.2f" % [began, calm.min()])
		elif absf(began - due) > 1.0 or calm.slice(12, over - 2).max() > 0.0 or calm[over + 12] < 1.0 or beats[over] > 0.1:
			_fail("The fanfare begins on tick %d instead of %.1f. The calm layer goes to %.2f before tick %d, on beat %.2f, and to %.2f after it" % [
				began, due, calm.slice(12, over - 2).max(), over, beats[over], calm[over + 12]])
		var next := Duel.new(root, 600)
		for leaves: bool in [false, true]:
			fanfare.play()
			fanfare.volume_linear = 1.0
			music.call(&"win")
			for i: int in 20:
				duel.ears.tick(STEP, null if leaves else next.game)
			if fanfare.playing or music.get(&"_won") > 0.0:
				_fail("A fanfare goes on in the %s" % ("menus" if leaves else "next match"))
		next.ears.free()
		duel.ears.free()


# The song has all of its clips. Every layer is cut to the tempo and has as many phrases as the others, or they'd slip out of step
# as they loop. The song of the menus has as many as it likes.
func _song() -> void:
	var sound := _sound()
	var music: Node = sound.get(&"_music")
	while music.get(&"_cold"):
		sound.tick(STEP, null)
	var clips: Dictionary = music.get(&"_clips")
	for layer: String in Music.LAYERS + [Music.MENU, "fanfare"]:
		var clip: AudioStreamOggVorbis = clips[layer]
		var beats := (clip.get_length() - Music.RUN_IN) * Music.TEMPO / 60.0
		var loops := layer != "fanfare"
		var loop := roundi(beats / Music.PHRASE) * Music.PHRASE if layer == Music.MENU else music.get(&"_loop") as int
		if clip.loop != loops:
			_fail("The %s layer %s" % [layer, "loops" if clip.loop else "stops after one time"])
		elif not loops and clip.get_length() < Music.LEAD + Music.FANFARE * 60.0 / Music.TEMPO:
			_fail("%s is %f s long" % [clip.resource_path, clip.get_length()])
		elif loops and (absf(beats - loop) > 0.002 or loop < 2 * Music.PHRASE or loop % Music.PHRASE):
			_fail("%s loops after %f beats" % [clip.resource_path, beats])
	sound.free()


# The menus have a song of their own. It's there on the first tick, and whoever comes back from a match gets it with its first beat
# and at full volume at once. It plays all by itself, and a match, even one that's paused, only has its own.
func _title() -> void:
	const LEAVES := 9 # In ticks. The old song has this long to go, and it's at its loudest in a pause.
	const AHEAD := 0.003 # In seconds. Godot unpacks a little of a clip before it plays, and counts that as played.
	var sound := _sound()
	var music: Node = sound.get(&"_music")
	var duel := Duel.new(root, 600)
	AudioServer.lock() # Nobody gets any further than where they start.
	for place: String in ["title", "match", "pause", "menus", "match", "menus"]:
		var solo := place in ["title", "menus"]
		for i: int in 40:
			sound.tick(STEP, null if solo else duel.game, place == "pause")
			var plays := []
			var loudest := 0.0
			for voice: AudioStreamPlayer in music.get(&"_sets")[0] + music.get(&"_sets")[1]:
				if voice.playing:
					plays.append(voice.stream.resource_path.get_file().get_basename().trim_prefix("anthem_"))
					loudest = maxf(loudest, voice.volume_linear)
			plays.sort()
			var wanted: Array = [Music.MENU] if solo else Music.LAYERS.duplicate()
			wanted.sort()
			if i < (0 if place == "title" else LEAVES):
				continue
			if plays != wanted or solo and loudest != 1.0:
				_fail("%d ticks into the %s there's %s to hear, at %.2f" % [i, place, plays, loudest])
				break
			var at: float = music.get(&"_sets")[music.get(&"_live")][Music.CALM].get_playback_position()
			if solo and (at < Music.RUN_IN or at > Music.RUN_IN + AHEAD):
				_fail("In the %s the song starts at %f s, and its first beat is at %f s" % [place, at, Music.RUN_IN])
				break
	AudioServer.unlock()
	duel.ears.free()
	sound.free()


# The song gets to half a phrase just as the fight starts, and then the band has it, without the filter. A match opens with the
# first phrase, and after that it's whichever half is nearest. The tune hits its first note with them, whether it's its turn or not,
# and harder than any other.
# A dip after a blow ends on a beat, and one start of the song never plays over another for long.
func _soundtrack() -> void:
	var sound := _sound()
	var music: Node = sound.get(&"_music")
	var last := Rules.new().to_win - 1
	for opening: Array in [
		[Series.Mode.LAST, 1, 0],
		[Series.Mode.LAST, 2, last - 1],
		[Series.Mode.LAST, 5, last],
		[Series.Mode.SLAYER, 5, last],
		[Series.Mode.SLAYER, Series.MAPS, 0],
		[Series.Mode.PAY, 2, 0],
		[Series.Mode.PAY, 2, 1],
	]:
		var inputs := Controls.new()
		for i: int in 4:
			inputs.seats[i].assign(Controls.CPU)
		var game := Series.new(inputs, 108, opening[0], Rules.new())
		game.event.connect(sound.event)
		game.map = opening[1]
		game.scores[1] = opening[2]
		var both := 0
		for again: bool in [false, true]:
			var goes := 0.0
			if again: # As if the next map were as quick as that.
				game.phase = Series.Phase.READY
				game.clock = 0.0
				game.map += 1
				goes = music.get(&"_beat") + game.fights_in() * Music.TEMPO / 60.0
			var before := 0.0
			while game.phase == Series.Phase.READY:
				before = music.get(&"_beat")
				game.step(STEP)
				sound.tick(STEP, game)
				var sets: Array = music.get(&"_sets")
				both = both + 1 if sets.all(func(voices: Array) -> bool: return voices.any(func(voice: AudioStreamPlayer) -> bool: return voice.playing and voice.volume_linear > 0.0)) else 0
				if both > 6:
					_fail("Two starts of the song play at once for %d ticks" % both)
			var beat := before + BEATS
			var loop: int = music.get(&"_loop")
			var far := absf(wrapf(beat - goes, -loop / 2.0, loop / 2.0))
			if absf(beat - roundf(beat / Music.HALF) * Music.HALF) > 0.05 or far > (Music.HALF / 2.0 if again else 0.0) + 0.05:
				_fail("The song is on beat %.2f when the fight on map %d starts, and %.2f would have been next" % [beat, game.map, goes])
			var tune: float = music.get(&"_sets")[music.get(&"_live")][Music.TUNE].volume_linear
			if game.job == null and game.arena.world == Rules.World.NORMAL and (not is_equal_approx(tune, db_to_linear(Music.HIT_DB)) or not _layers(music).is_equal_approx(Vector4(0, 1, 0, 0))):
				_fail("The fight on map %d starts with the tune at %.2f and the layers at %s" % [game.map, tune, _layers(music)])
			for i: int in 10:
				sound.tick(STEP, game)
			music.call(&"dip")
			while music.get(&"_dip") > 0.0:
				sound.tick(STEP, game)
			var back: float = music.get(&"_beat")
			if absf(back - roundf(back)) > 0.05:
				_fail("The song comes back from a dip on beat %f" % back)
		game.event.disconnect(sound.event)
	sound.free()


# A slow computer skips ticks while the song plays on. A dip still has to end on a beat people can hear, and the band has to come
# back in on the next one, or on the one after that if it plays from the top.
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
	var beat := 6e7 / Music.TEMPO
	for i: int in 8:
		game.arena.world = Rules.World.FLOAT
		music.call(&"dip")
		while music.get(&"_dip") > 0.0:
			frame.call()
		var ended: int = now[0]
		game.arena.world = Rules.World.NORMAL
		while _layers(music).y == 0.0 and now[0] < ended + 3e6:
			frame.call()
		var dipped := wrapf(ended - start, -beat / 2, beat / 2)
		var joined := wrapf(now[0] - start, -beat / 2, beat / 2)
		if absf(dipped) > NEAR or absf(joined) > NEAR or now[0] - ended > beat * (1 + Music.PICKUP):
			_fail("On a slow computer a dip ends %d ms after a beat, and %d ms later the band joins in %d ms after one" % [dipped / 1000, (now[0] - ended) / 1000, joined / 1000])
	sound.free()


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
	for one: Array in [[&"ko", 1, 2], [&"slash", 1, -1], [&"perk", 2, -1], [&"world", -1, -1]]:
		if play.call([one]):
			_fail("%s has nothing to do with either pad, but shook %s" % [one, felt])
	if play.call([[&"ko", -1, 0]]).keys() != [3] or play.call([[&"slash", 3, -1]]).keys() != [0]:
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
	# Whoever lets go of their hook isn't pulled any more either.
	rumble.event(&"hook", 3, -1, Vector2.ZERO, 0)
	rumble.tick(STEP)
	if not felt.has(0) or play.call([[&"unhook", 3, -1]]):
		_fail("The line has snapped, but it still pulls: %s" % felt)
	# Somebody comes down in a pit and springs right out again. That goes still first, then it snaps.
	rumble.event(&"tumble", 3, -1, Vector2.ZERO, 0)
	rumble.tick(STEP)
	var moment: Array = play.call([[&"kip", 3, -1]]).get(0, [])
	if moment.size() != 2 or moment[0].x + moment[0].y > 0.0 or moment[1].x <= 0.0:
		_fail("Whoever springs out of a pit they've just come down in feels %s" % [moment])
	# Whether somebody has lost their sword, been punched or got a rock on the head, they can count in their own hands.
	var shakes := []
	for kind: StringName in [&"disarm", &"knock", &"boop"]:
		play.call([[kind, 3, 0]])
		shakes.append(felt[3].filter(func(step: Vector3) -> bool: return step.length() > step.z).size())
	if shakes != [3, 1, 1]:
		_fail("A lost sword, a fist and a falling rock are felt this many times: %s" % [shakes])
	# Whoever a rock fell on feels it again when they pop up, however long that takes, unless they've been killed by then.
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
	for kind: StringName in Rumble.FELT.keys() + [&"turned", &"bang", &"blast", &"slam", &"smash", &"sudden"]:
		play.call([[kind, 0, 3]])
		for pad: int in felt:
			var lasts := 0.0
			for step: Vector3 in felt[pad]:
				lasts += step.z - Rumble.OVERLAP
			if lasts > 0.45:
				_fail("%s shakes a pad for %.2f s" % [kind, lasts])
	# A slash right after a hit must not cut the hit short, and one tick makes one jolt.
	rumble.event(&"ko", 0, 1, Vector2.ZERO, 0)
	rumble.tick(STEP)
	if play.call([[&"slash", 0, -1]]):
		_fail("A slash cut a knockout short: %s" % felt)
	if play.call([[&"slash", 0, -1], [&"ko", 0, 1]])[3].size() != 1:
		_fail("Two things on one tick shook a pad twice: %s" % felt)
	rumble.level = 0.0
	if play.call([[&"ko", 3, 0]]):
		_fail("Rumble is off, but %s" % felt)


# Four CPUs play until somebody wins. Returns everything that happened. If it can be heard, no more than a third of it may push the
# rest back: when everything stands out, nothing does.
func _match(mode: Series.Mode, heard: bool) -> Array:
	var inputs := Controls.new()
	var brains: Array[Cpu] = []
	for i: int in 4:
		inputs.seats[i].assign(Controls.CPU)
		brains.append(Cpu.new(108, i))
	var rules := Rules.new()
	rules.seconds = 15
	var game := Series.new(inputs, 108, mode, rules)
	var story := []
	game.event.connect(func(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void: story.append([kind, actor, target, at, value]))
	var sound: Ears
	if heard:
		sound = Ears.new()
		root.add_child(sound)
		game.event.connect(sound.event)
	for tick: int in LONGEST:
		if game.phase == Series.Phase.PLAY:
			for body: Fighter in game.fighters:
				if body.hp > 0:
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
		var levels: Array = sound.levels.values().reduce(func(all: Array, some: Array) -> Array: return all + some, [])
		var loud := levels.filter(func(level: float) -> bool: return level >= Sound.SPEAKS).size()
		if loud * 3 > levels.size():
			_fail("%d of the %d sounds in a match of %s push the rest back" % [loud, levels.size(), Series.MODE_NAMES[mode]])
		sound.free()
	return story


func _fail(why: String) -> void:
	failures += 1
	push_error(why)
