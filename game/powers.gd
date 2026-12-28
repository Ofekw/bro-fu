extends RefCounted

enum Family { TEMP, SPIN, HYPE, COMET, SKIP, BUZZ, CASH, ORBIT, LAG }
enum Pattern { HEAVY, FAN, ECHO, BACK, STACK, PINCER }
enum Effect { PUSH, PULL, LIFT, FROST, HASTE }

const HEROES := ["TEMP", "SPIN DOC", "HYPE MAN", "TAX COMET", "SKIP AD", "BUZZ CEO", "CASHBACK", "ORB BOSS", "LATE FEE"]
const PATTERNS := ["HEAVY", "FAN", "ECHO", "BACK", "STACK", "PINCER"]
const EFFECTS := ["PUSH", "PULL", "LIFT", "FROST", "HASTE"]
const INTERVALS := [0.74, 0.90, 0.84, 0.90, 0.72, 0.96, 0.78, 0.92, 0.87]
const FAMILIES := 8
const BAND := FAMILIES * 6
const COUNT := BAND * 5


static func for_map(map_seed: int) -> Array[int]:
	# Consecutive seeds expose every opening form. The two refills draw
	# each trait without replacement on a stream independent of the terrain.
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed ^ 0x7B015
	var first := 1 + posmod(map_seed, COUNT)
	var deck: Array[int] = [first]
	var heroes := range(FAMILIES)
	var patterns := range(PATTERNS.size())
	var effects := range(EFFECTS.size())
	heroes.erase(family(first) - 1)
	patterns.erase(pattern(first))
	effects.erase(effect(first))
	for i: int in 2:
		var hero: int = heroes.pop_at(rng.randi_range(0, heroes.size() - 1))
		var cast: int = patterns.pop_at(rng.randi_range(0, patterns.size() - 1))
		var tag: int = effects.pop_at(rng.randi_range(0, effects.size() - 1))
		deck.append(1 + hero + FAMILIES * cast + BAND * tag)
	return deck


static func family(power: int) -> int:
	return 0 if power == 0 else 1 + (power - 1) % FAMILIES


static func pattern(power: int) -> int:
	return floori((maxi(0, power - 1) % BAND) / float(FAMILIES))


static func effect(power: int) -> int:
	return floori(maxi(0, power - 1) / float(BAND))


# A gun that has nothing in common with this one, always the same one for a key.
static func unlike(power: int, key: int) -> int:
	var hero := (family(power) + posmod(key, FAMILIES - 1)) % FAMILIES
	var cast := (pattern(power) + 1 + posmod(key, PATTERNS.size() - 1)) % PATTERNS.size()
	var tag := (effect(power) + 1 + posmod(key, EFFECTS.size() - 1)) % EFFECTS.size()
	return 1 + hero + FAMILIES * cast + BAND * tag


static func tempo(power: int) -> float:
	match effect(power):
		Effect.FROST: return 0.84
		Effect.HASTE: return 1.16
		_: return 1.0


static func interval(power: int) -> float:
	return INTERVALS[family(power)] + (0.16 if pattern(power) == Pattern.STACK else 0.0)


static func title(power: int) -> String:
	if power == 0:
		return HEROES[0]
	return "%s / %s / %s" % [HEROES[family(power)], PATTERNS[pattern(power)], EFFECTS[effect(power)]]
