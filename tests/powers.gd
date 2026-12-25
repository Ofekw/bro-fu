extends SceneTree

const Arena = preload("res://game/arena.gd")
const Cast = preload("res://game/cast.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Powers = preload("res://game/powers.gd")
const Stage = preload("res://tests/stage.gd")

# Where a prize machine stands doesn't change what it offers.
const STOPS: Array[Vector2] = [Vector2(100, 400), Vector2(600, 400), Vector2(900, 400)]


func _initialize() -> void:
	if not _custom_pools():
		quit(1)
		return
	# A counter should still take a short step, not amplify the incoming shove.
	var step := _counter_distance(57) - _counter_distance(0) # Fan / Pull vs Temp.
	if step < 8 or step > 24:
		push_error("Pull after a shield break moved the caster an extra %.1f px" % step)
		quit(1)
		return
	for power: int in [151, 199]: # Frost and Haste Orb Boss.
		var drift := _orbit_drift(power)
		if absf(drift) > 0.5:
			push_error("%s released %.1f px off the aimed line" % [Powers.title(power), drift])
			quit(1)
			return
	var reached := {}
	var suits := Arena.Rules.new()
	suits.first = Arena.Rules.First.SUIT
	for key: int in Powers.COUNT:
		reached[_prize(key, suits).power] = true
	if reached.size() != Powers.COUNT:
		push_error("Only %d different opening powers in 240 maps" % reached.size())
		quit(1)
		return
	var rules := Arena.Rules.new()
	rules.ammo = 1
	rules.wide = false
	var arena := Arena.new(108, 4, rules)
	var cases := {Fighter.Hit.NONE: "moving misses", Fighter.Hit.KO: "clean KOs", Fighter.Hit.HURT: "shield breaks"}
	for expected: Fighter.Hit in cases:
		var traces := {}
		for power: int in reached:
			var trace := _play_cast(arena, power, expected)
			if trace.is_empty():
				push_error("Unexpected contact outcome for power %d in %s" % [power, cases[expected]])
				quit(1)
				return
			traces[trace] = power
		print("%d opening powers, %d distinct %s" % [reached.size(), traces.size(), cases[expected]])
		if traces.size() != reached.size():
			push_error("Each combination must change play even without a shield to break")
			quit(1)
			return
	if not _rosters():
		quit(1)
		return
	quit()


func _prize(key: int, rules: Arena.Rules) -> Arena.Pickup:
	return Arena.Pickup.new(STOPS, STOPS, key, rules)


func _custom_pools() -> bool:
	var mix := Arena.Rules.new()
	var pair := Arena.Rules.new()
	pair.first = Arena.Rules.First.SUIT
	pair.forms = 3
	var suits := [0, 0]
	var ready := [0, 0, 0, 0, 0, 0, 0, 0]
	var worlds := [[0, 0], [0, 0, 0, 0]]
	for key: int in Powers.COUNT:
		var offer := _prize(key, pair)
		if Powers.family(offer.power) not in [1, 2]:
			push_error("Disabled suit in the first offer")
			return false
		suits[Powers.family(offer.power) - 1] += 1
		for tally: Array in worlds:
			mix.worlds = (1 << tally.size()) - 1
			var item := _prize(key, mix)
			if item.world:
				tally[item.world - 1] += 1
			elif tally.size() == 2:
				ready[Powers.family(item.power) - 1] += 1
	print("First offers over 240 seeds: pair ", suits, " / mix ", ready, " / worlds ", worlds)
	if suits.min() < 100 or ready.min() < 12 or worlds[0].min() < 16 or worlds[1].min() < 6:
		push_error("Filtering and mixing should not starve an enabled suit or world")
		return false
	for key: int in 8:
		pair.wide = key % 2 == 0
		mix.wide = pair.wide
		if _layout(Arena.new(key, 4, pair)) != _layout(Arena.new(key, 4, mix)):
			push_error("A pool change must not move the rock, starts, gadgets or the opening prize")
			return false
	return true


func _layout(arena: Arena) -> Array:
	return [arena.ground.cells, arena.spawns, arena.pickups[0].pos, arena.caches.map(func(crate: Arena.Cache) -> Vector2: return crate.pos),
		arena.platforms.map(func(roof: Arena.Platform) -> Vector2: return roof.pos), arena.pods, arena.doors, arena.spikes]


func _counter_distance(power: int) -> float:
	var arena := Stage.room(Arena.new(108, 2))
	var start := Stage.MIDDLE - Vector2(128, 0)
	var body := Fighter.new(0, 0, start, arena)
	body.shielded = true
	body.power = power
	body.strike(1, Vector2.RIGHT)
	var still := Controls.Seat.new()
	body.advance(1.0 / 60, still, arena)
	var pulses: Array[Cast.Pulse] = []
	Cast.fire(body, pulses)
	for tick: int in 36:
		body.advance(1.0 / 60, still, arena)
	return body.pos.x - start.x


func _orbit_drift(power: int) -> float:
	var arena := Stage.room(Arena.new(108, 2))
	var body := Fighter.new(0, 0, Stage.MIDDLE, arena)
	body.power = power
	body.aim = Vector2(4, -3).normalized()
	var pulses: Array[Cast.Pulse] = []
	Cast.fire(body, pulses)
	for tick: int in 42:
		pulses[0].advance(1.0 / 60, arena)
	return body.aim.cross(arena.delta(body.center(), pulses[0].pos))


func _rosters() -> bool:
	var trios := {}
	var pairs := {}
	var suits := Arena.Rules.new()
	suits.worlds = 0
	for key: int in 2048:
		var pad := _prize(key, suits)
		var replay := _prize(key, suits)
		var families: Array[int] = []
		var patterns := {}
		var effects := {}
		for i: int in 3:
			var power := pad.power
			if power != replay.power or pad.pos != replay.pos:
				push_error("Non-repeatable draw for seed %d" % key)
				return false
			families.append(Powers.family(power))
			patterns[Powers.pattern(power)] = true
			effects[Powers.effect(power)] = true
			pad.take()
			replay.take()
		families.sort()
		if families[0] == families[1] or families[1] == families[2] or patterns.size() < 3 or effects.size() < 3:
			push_error("Duplicate gameplay trait for seed %d" % key)
			return false
		trios[families] = true
		for i: int in 3:
			for j: int in range(i + 1, 3):
				pairs[Vector2i(families[i], families[j])] = true
	print("2048 seeds: %d family trios, %d pairs" % [trios.size(), pairs.size()])
	return trios.size() == 56 and pairs.size() == 28


func _play_cast(arena: Arena, power: int, expected: Fighter.Hit) -> Array:
	# Run beneath a rival on a high roof, or shoot one on the same floor.
	# Compare occupied space over time, never the names, IDs, tints or modifiers.
	Stage.room(arena)
	var high := Vector2(640, 268)
	if expected == Fighter.Hit.NONE:
		arena.platforms.append(Arena.Platform.new(high.x, high.y, 160, Arena.Kind.ROOF))
	# Give the low part of Buzz's weave the open shaft between two roof lips.
	var x := 220 if Powers.family(power) == Powers.Family.BUZZ else 504
	var source := Fighter.new(0, 0, Vector2(x, Stage.FLOOR), arena)
	var point := high if expected == Fighter.Hit.NONE else Vector2(x + 264, Stage.FLOOR)
	var target := Fighter.new(1, 1, point, arena)
	target.shielded = expected == Fighter.Hit.HURT
	source.power = power
	var pulses: Array[Cast.Pulse] = []
	var trace := []
	var result := Fighter.Hit.NONE
	var runner := Controls.Seat.new()
	var forward := Controls.Seat.new()
	for tick: int in 180:
		arena.advance(1.0 / 60)
		runner.button(Controls.RIGHT, tick < 32)
		source.advance(1.0 / 60, runner, arena)
		runner.pressed = 0
		if target.hp:
			target.advance(1.0 / 60, forward, arena)
		if tick == 0:
			Cast.fire(source, pulses)
		var occupied: Array[Vector3i] = []
		for pulse: Cast.Pulse in pulses:
			if pulse.dead or pulse.blocked:
				continue
			pulse.advance(1.0 / 60, arena)
			if pulse.live():
				occupied.append(Vector3i(roundi(pulse.pos.x / 12), roundi(pulse.pos.y / 12), roundi(pulse.radius / 8)))
			var hit := pulse.contact(target)
			if hit != Fighter.Hit.NONE:
				if result != Fighter.Hit.NONE or target.shielded or bool(target.hp) != (hit == Fighter.Hit.HURT):
					return []
				result = hit
				forward.button(Controls.RIGHT, true)
		if tick % 5 == 0:
			trace.append([occupied, Vector2i(source.pos / 8), Vector2i(target.pos / 8), target.hp])
	return trace if result == expected and not source.ammo else []
