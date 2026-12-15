extends SceneTree

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")


func _initialize() -> void:
	var reached := {}
	for key: int in Powers.COUNT:
		var arena := Arena.new(key, 4)
		var pad := arena.pickups[0]
		for id: int in [0, 2]:
			if pad.pos.distance_to(arena.spawns[id]) != pad.pos.distance_to(arena.spawns[id + 1]):
				push_error("Seed %d gives unequal opening access" % key)
				quit(1)
				return
		reached[pad.power] = true
	if reached.size() != Powers.COUNT:
		push_error("Only %d different opening powers in 240 maps" % reached.size())
		quit(1)
		return
	var traces := {}
	for power: int in reached:
		var trace := _play_cast(power)
		if trace.is_empty() or traces.has(trace):
			push_error("Power %d missed or played identically to %s" % [power, traces.get(trace)])
			quit(1)
			return
		traces[trace] = power
	print("%d opening powers, %d different combat traces" % [reached.size(), traces.size()])
	if not _rosters():
		quit(1)
		return
	quit()


func _rosters() -> bool:
	var trios := {}
	var pairs := {}
	for key: int in 2048:
		var pad := Arena.new(key, 4).pickups[0]
		var replay := Arena.new(key, 4).pickups[0]
		var families: Array[int] = []
		var patterns := {}
		var effects := {}
		for i: int in 3:
			var power := pad.power
			if power != replay.power or pad.pos != replay.pos:
				push_error("Non-repeatable draw in arena %d" % key)
				return false
			families.append(Powers.family(power))
			patterns[Powers.pattern(power)] = true
			effects[Powers.effect(power)] = true
			pad.take()
			replay.take()
		families.sort()
		if families[0] == families[1] or families[1] == families[2] or patterns.size() < 3 or effects.size() < 3:
			push_error("Duplicate gameplay trait in arena %d" % key)
			return false
		trios[families] = true
		for i: int in 3:
			for j: int in range(i + 1, 3):
				pairs[Vector2i(families[i], families[j])] = true
	print("2048 maps: %d family trios, %d pairs" % [trios.size(), pairs.size()])
	return trios.size() == 56 and pairs.size() == 28


func _play_cast(power: int) -> Array:
	# Same floor, range and input for all casts. Compare space occupied over time
	# and actual movement after contact, never the names, IDs, tints or modifiers.
	var arena := Arena.new(108, 2)
	var source := Fighter.new(0, 0, Vector2(504, Arena.FLOOR_Y), arena)
	var target := Fighter.new(1, 1, Vector2(768, Arena.FLOOR_Y), arena)
	target.shielded = true
	source.power = power
	var pulses: Array[Cast.Pulse] = []
	Cast.fire(source, pulses)
	var trace := []
	var hit := false
	var forward := Controls.Seat.new()
	for tick: int in 144:
		arena.advance(1.0 / 60)
		source.advance(1.0 / 60, forward, arena)
		target.advance(1.0 / 60, forward, arena)
		var occupied: Array[Vector3i] = []
		for pulse: Cast.Pulse in pulses:
			if pulse.dead:
				continue
			pulse.advance(1.0 / 60, arena)
			if pulse.live():
				occupied.append(Vector3i(roundi(pulse.pos.x / 12), roundi(pulse.pos.y / 12), roundi(pulse.radius / 8)))
			if pulse.contact(target) != Fighter.Hit.NONE:
				if hit or not target.hp or target.shielded:
					push_error("A single volley must expend only the shield, form %d" % power)
					return []
				hit = true
				forward.button(Controls.RIGHT, true)
		if tick % 5 == 0:
			trace.append([occupied, Vector2i(source.pos / 8), Vector2i(target.pos / 8), target.hp])
	return trace if hit else []
