## How much power-ups are worth. Four computer players get random ones at the start of every round, for a lot of rounds, and
## one line says how each round went. tools/odds.py runs this many times over and adds it up. It isn't a suite: nothing here
## is right or wrong.
##
##   godot --headless --path . --script tests/odds.gd -- --rounds=100 --seed=1 --carry=3
##
## --carry says how many each of them gets, such as 3, or 0,0,0,3 for one who's ahead of everybody. --only=GIANT+TWIN gives
## the first of them these and random ones to the others. --rules is as in tests/drive.gd.
extends SceneTree

const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const STEP := 1.0 / 60.0
# A round that takes longer than this isn't going to end.
const PATIENCE := 90.0

var rounds := 100
var key := 1
var carry := [3]
var only: Array = []
var rules := Rules.new()
var _dice := RandomNumberGenerator.new()
var _kos: Array[Dictionary] = []
var _counts := {}
# How many ticks each of them was alive in, how many of those without a sword, and how often they threw one.
var _alive := [0, 0, 0, 0]
var _bare := [0, 0, 0, 0]
var _throws := [0, 0, 0, 0]
var _match: Series


func _init() -> void:
	rules.swords = true
	rules.solo = true
	_parse()
	_dice.seed = key
	# A few rounds on a map each, so that the maps count for as much as the players do.
	var played := 0
	while played < rounds:
		played += _play(mini(8, rounds - played))
	quit()


func _parse() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1)
		match argument.get_slice("=", 0):
			"--rounds":
				rounds = value.to_int()
			"--seed":
				key = value.to_int()
			"--carry":
				carry = Array(value.split(",")).map(func(part: String) -> int: return part.to_int())
			"--only":
				only = Array(value.split("+")).map(func(perk: String) -> int: return Perks.NAMES.find(perk))
			"--rules":
				for entry: String in argument.trim_prefix("--rules=").split(","):
					rules.set(entry.get_slice(":", 0), str_to_var(entry.get_slice(":", 1)))


# One match that never ends, as many rounds of it as this.
func _play(some: int) -> int:
	var inputs := Controls.new()
	inputs.solo = true
	for id: int in 4:
		inputs.seats[id].assign(Controls.CPU)
	var start := _dice.randi_range(0, 999999)
	_match = Series.new(inputs, start, Series.Mode.LAST, rules)
	_match.event.connect(_event)
	var minds: Array[Cpu] = []
	for id: int in 4:
		minds.append(Cpu.new(start, id, rules.skill))
	for i: int in some:
		var kits := _hand_out(i)
		_kos.clear()
		_counts.clear()
		for list: Array in [_alive, _bare, _throws]:
			list.fill(0)
		var ticks := 0
		while _match.phase in [Series.Phase.READY, Series.Phase.PLAY] and ticks < PATIENCE / STEP:
			if _match.phase == Series.Phase.PLAY:
				ticks += 1
				for body: Series.Fighter in _match.fighters:
					if body.hp > 0:
						_alive[body.id] += 1
						_bare[body.id] += int(not body.sword.in_hand())
						minds[body.id].drive(STEP, _match, body, inputs.seats[body.id])
			_match.step(STEP)
			inputs.end_tick()
		print(JSON.stringify({"match": start, "round": i, "world": _match.arena.world, "kits": kits, "winner": _match.round_winner,
			"seconds": snappedf(ticks * STEP, 0.01), "kos": _kos, "counts": _counts, "alive": _alive, "bare": _bare, "throws": _throws}))
		if ticks >= PATIENCE / STEP:
			return i + 1
		# Nobody ever wins the match, and nobody waits for the next map.
		_match.scores = [0, 0, 0, 0]
		while _match.phase == Series.Phase.RESULT:
			_match.clock = _match.intermission
			_match.step(STEP)
			inputs.end_tick()
	return some


# What everyone has in this round, instead of what they had before, and no prizes.
func _hand_out(turn: int) -> Array[Array]:
	var kits: Array[Array] = []
	for id: int in 4:
		# Whoever is special sits somewhere else every time.
		var place := posmod(id + turn, 4)
		var kit: Array = only.duplicate() if only and place == 0 else []
		var deck := range(Perks.NAMES.size())
		while kit.size() < carry[place % carry.size()]:
			var perk: int = deck.pop_at(_dice.randi_range(0, deck.size() - 1))
			if perk not in kit:
				kit.append(perk)
		kits.append(kit)
	var perks := _match.perks
	if perks:
		perks.prize = null
		perks._to_come = 0
		perks.presents.clear()
		for body: Series.Fighter in _match.fighters:
			perks.kits[body.id] = kits[body.id].duplicate()
			perks.outfit(body)
	return kits


func _event(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
	_counts[kind] = _counts.get(kind, 0) + 1
	if kind == &"throw":
		_throws[actor] += 1
	if kind == &"ko":
		_kos.append({"by": actor, "on": target, "how": str(_match.how), "seconds": snappedf(_match.elapsed, 0.01)})
	elif kind == &"disarm":
		_kos.append({"by": actor, "on": target, "how": "disarm %d" % value, "seconds": snappedf(_match.elapsed, 0.01)})
