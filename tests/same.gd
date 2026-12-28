## Plays sword matches between computer players and boils everything that counts in every tick down to one number per match.
## The same numbers before and after a change mean that every match went exactly the same way. tools/same.py runs this for
## hundreds of matches and compares them. It isn't a suite: nothing here is right or wrong.
## With --listen that includes every sound: which one, when, where, how loud and how high.
##
##   godot --headless --path . --script tests/same.gd -- --from=0 --matches=20
extends SceneTree

const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Model = preload("res://game/view/crew/fighter_model.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const STEP := 1.0 / 60.0
# A match may take this long. Then there's enough of it to go by.
const PATIENCE := 150.0
const MODES := [Series.Mode.SLAYER, Series.Mode.LAST, Series.Mode.PAY]

var _match: Series
var _print := 0
var _events := {}
var _listens := false


# Boils down everything it plays.
class Ears extends "res://game/sound.gd":
	var print := 0
	var told := {}
	var ticks := 0

	func _init() -> void:
		_rng.seed = 7

	func play(cue: StringName, at := CENTRE, lift := 0.0, pitch := 1.0) -> AudioStreamPlayer2D:
		var voice := super(cue, at, lift, pitch)
		if cue:
			told[cue] = told.get(cue, 0) + 1
			print = hash([print, ticks, String(cue), at, lift, pitch, [voice.stream.resource_path, voice.volume_db, voice.pitch_scale] if voice else []])
		return voice

	func tick(dt: float, series: Series, paused := false) -> void:
		ticks += 1
		super(dt, series, paused)
		if ticks % 10 == 0:
			var music: Node = get(&"_music")
			print = hash([print, music.get(&"song"), music.get(&"_beat"), music.get(&"_speed"),
					music.get(&"_sets")[music.get(&"_live")].map(func(layer: AudioStreamPlayer) -> float: return layer.volume_db)])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from := 0
	var matches := 20
	for argument: String in OS.get_cmdline_user_args():
		match argument.get_slice("=", 0):
			"--from": from = argument.get_slice("=", 1).to_int()
			"--matches": matches = argument.get_slice("=", 1).to_int()
			"--listen": _listens = true
	for i: int in range(from, from + matches):
		_play(i)
	quit()


# Every number is a match of another kind, so that together they see everything there is.
func _play(number: int) -> void:
	var rules := Rules.new()
	if "swords" in rules:
		rules.set(&"swords", true)
	rules.solo = number % 2 == 0
	rules.skill = (number / 3 % 3) as Rules.Skill
	rules.disarms = number % 7 == 6
	rules.tilt = [rules.tilt, rules.tilt, Rules.Tilt.ALWAYS, Rules.Tilt.FALLS][number / 5 % 4]
	var inputs := Controls.new()
	inputs.solo = rules.solo
	var seats := 4 if number % 4 else 2 + number / 4 % 3
	for id: int in seats:
		inputs.seats[id].assign(Controls.CPU)
	_print = 0
	_events.clear()
	_match = Series.new(inputs, 1000 + number * 7919 % 990000, MODES[number % 3], rules)
	_match.event.connect(_event)
	var ears: Ears
	if _listens:
		# Each of them has a voice of their own.
		Model.cast.assign(range(number, number + seats).map(func(bro: int) -> int: return bro % 4))
		ears = Ears.new()
		root.add_child(ears)
		_match.event.connect(ears.event)
		if number % 2:
			inputs.seats[0].source = 0 # As if somebody were playing. Then there's less to hear of the others.
	var minds := {}
	for id: int in _match.players:
		minds[id] = Cpu.new(number, id, rules.skill)
	var ticks := 0
	while _match.phase != Series.Phase.DONE and ticks < PATIENCE / STEP:
		ticks += 1
		if _match.phase == Series.Phase.PLAY:
			for body: Series.Fighter in _match.fighters:
				if body.hp > 0:
					minds[body.id].drive(STEP, _match, body, inputs.seats[body.id])
		_match.step(STEP)
		inputs.end_tick()
		_take(minds)
		if ears:
			ears.tick(STEP, _match)
	if ears:
		for i: int in 240: # What the results sound like.
			ears.tick(STEP, _match)
		_print = hash([_print, ears.print])
	print(JSON.stringify({"match": number, "mode": _match.mode, "seats": seats, "ticks": ticks, "maps": _match.map, "winner": _match.winner, "print": _print, "events": ears.told if ears else _events}))
	if ears:
		ears.free()


# All that decides how it goes on: where everyone and every sword is, the map, the clock, the score, and every die.
func _take(minds: Dictionary) -> void:
	var now := [_print, _match.phase, _match.clock, _match.elapsed, _match.freeze, _match.scores, _match.map, _match.edge, _match._dice.state, \
			_match.arena._rng.state, _match.arena.world, _match.arena.tilt, _match.arena.view]
	for body: Series.Fighter in _match.fighters:
		now.append_array([body.pos, body.velocity, body.hp, body.aim, body.facing, body.down, body.recharge, minds[body.id]._rng.state])
	for sword: RefCounted in _match.swords:
		now.append_array([sword.pos, sword.velocity, sword.way, sword.hot, sword.owner, sword.in_hand()])
	if _match.perks:
		now.append([_match.perks.kits, _match.perks.prize.perk if _match.perks.prize else -1, _match.perks.prize.pos if _match.perks.prize else Vector2.ZERO])
	_print = hash(now)


func _event(kind: StringName, actor: int, target: int, at: Vector2, value: int) -> void:
	_events[kind] = _events.get(kind, 0) + 1
	_print = hash([_print, String(kind), actor, target, at, value])
