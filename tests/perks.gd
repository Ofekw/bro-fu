extends SceneTree

# The power-ups of the sword fight: what each one does, who carries them for how long, how prizes come up, and whether every
# three of them work together.

const Arena = preload("res://game/arena.gd")
const Bindings = preload("res://game/bindings.gd")
const Blade = preload("res://game/view/blade.gd")
const Blades = preload("res://game/view/blades.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Herald = preload("res://game/ui/herald.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")
const Perk = Perks.Perk

const STEP := 1.0 / 60
const AIR := Stage.FLOOR - 200.0
# How many ticks after a tap the sword is in the air.
const DRAWN := 1

var _game: Series
# What has happened in the match so far, like "ko 0>1 blast".
var _said: Array[String] = []
var _failed := false
# Whether a sword in the hand takes the first hit.
var _disarms := false


func _initialize() -> void:
	_check_lists()
	_check_double()
	_check_twin()
	_check_giant()
	_check_split()
	_check_hook()
	_check_bounce()
	_check_pierce()
	_check_blast()
	_check_armed()
	_check_rebound()
	_check_pairs()
	_check_blades()
	_check_again()
	_check_call()
	_check_heeds()
	_check_carrying()
	_check_prizes()
	_check_gifts()
	_check_behind()
	_check_turns()
	_check_share()
	_check_scrums()
	_check_outlines()
	_check_colours()
	_check_trios()
	_game = null
	quit(int(_failed))


func _check_lists() -> void:
	var lists := [Perks.NAMES, Perks.HINTS, Perks.BUTTONS]
	if lists.any(func(list: Array) -> bool: return list.size() != Perk.size()) or Rules.SWORD_PERKS != (1 << Perk.size()) - 1:
		_fail("Every power-up needs a name, a hint, a button and a bit in the rules")
	var turns := Perks.TURNS.size()
	if [Perks.TURN_NAMES, Perks.TURN_HINTS].any(func(list: Array) -> bool: return list.size() != turns) or Rules.CARDS.size() != turns \
			or Rules.ALL_PERKS != (1 << (Perk.size() + turns)) - 1:
		_fail("Every turn of the canyon needs a name, a hint and a bit in the rules")
	for i: int in turns:
		if Rules.CARDS.get(Perks.TURNS[i]) != 1 << (Perk.size() + i):
			_fail("The rules mix up %s with another one" % Perks.TURN_NAMES[i])
	for row: int in Perks.BUTTONS:
		if row >= 0 and Bindings.ACTIONS[row] not in [Controls.ATTACK, Controls.THROW]:
			_fail("Row %d of the buttons neither slashes nor throws" % row)


# --- One at a time -------------------------------------------------------------------------------


# It hits behind them too, and in the air it's wider.
func _check_double() -> void:
	for kit: Array in [[], [Perk.DOUBLE]]:
		_pair(50, kit)
		_aim(0, Vector2.LEFT)
		_press(0, Controls.ATTACK)
		_ticks(12)
		if ("ko 0>1 slash" in _said) != (not kit.is_empty()):
			_fail("A slash away from somebody with %s: %s" % [_names(kit), _said])
		_pair(240, kit)
		_throw(0, Vector2.RIGHT, 240.0)
		for tick: int in 24:
			_hold_up(1, Vector2(760, Stage.FLOOR - 16 - 42))
			_ticks(1)
		if ("ko 0>1 sword" in _said) != (not kit.is_empty()):
			_fail("A throw past somebody's feet with %s: %s" % [_names(kit), _said])


# There's one in the other hand after a throw, and both can be fetched.
func _check_twin() -> void:
	_pair(700, [Perk.TWIN])
	_wall(800)
	var body := _game.fighters[0]
	if _game.swords.size() != 3:
		_fail("With TWIN there are %d swords, not 3" % _game.swords.size())
	_throw(0, Vector2.RIGHT, 510.0)
	_ticks(2)
	if not body.sword.in_hand() or body.other.in_hand():
		_fail("After one throw there's still a sword in the hand")
	_ticks(20)
	_throw(0, Vector2.RIGHT, 510.0)
	_ticks(40)
	if body.sword.in_hand() or body.other.in_hand() or _said.count("throw 0") != 2:
		_fail("After two throws both are gone: %s" % [_said])
	var spots := [body.sword.pos, body.other.pos]
	for spot: Vector2 in spots:
		_put(0, spot - Vector2(10, 0))
		_ticks(3)
	if not body.sword.in_hand() or not body.other.in_hand() or _said.count("fetch 0") != 2:
		_fail("Both can be fetched: %s" % [_said])
	_pair(40, [Perk.TWIN])
	_game.knock_down(_game.fighters[0], _game.fighters[1], Vector2.LEFT, &"punch")
	_ticks(2)
	if not _game.fighters[0].sword.in_hand():
		_fail("Whoever is knocked down with two swords only loses one")


# It gets further, and that takes longer.
func _check_giant() -> void:
	for kit: Array in [[], [Perk.GIANT]]:
		_pair(84, kit)
		_aim(0, Vector2.RIGHT)
		_press(0, Controls.ATTACK)
		var landed := -1
		for tick: int in 30:
			_hold_up(1, Vector2(682, Stage.FLOOR - 16))
			_hold_up(0, Vector2(598, Stage.FLOOR - 16))
			_ticks(1)
			if landed < 0 and "ko 0>1 slash" in _said:
				landed = tick
		if kit.is_empty() and landed >= 0:
			_fail("An ordinary slash gets somebody 84 px away")
		if kit and (landed < 5 or landed > 12):
			_fail("A giant slash lands after %d ticks" % landed)


# All three can hit, and only one is there to be fetched.
func _check_split() -> void:
	_pair(700, [Perk.SPLIT])
	_wall(800)
	_throw(0, Vector2.RIGHT)
	_ticks(2)
	var hot := _game.swords.filter(func(sword: Sword) -> bool: return sword.hot).size()
	if hot != 3:
		_fail("One throw is %d swords, not 3" % hot)
	_ticks(80)
	if _game.swords.size() != 2:
		_fail("Once they've landed, %d swords are left, not one each" % _game.swords.size())
	# The two on the sides are only light. Whatever else is on the sword, they cut somebody or they're gone.
	_pair(700, [Perk.SPLIT, Perk.BOUNCE])
	_wall(560)
	_throw(0, Vector2.RIGHT, 270.0)
	_ticks(2)
	if _game.swords.any(func(sword: Sword) -> bool: return Perk.SPLIT in _game.perks.looks(sword) and not sword.in_hand()):
		_fail("In the air one that has split still has beams on its sides")
	_ticks(80)
	if _said.count("ricochet 0") != 1 or _said.count("stick 0") != 2:
		_fail("SPLIT and BOUNCE: %s" % [_said])
	# An extra one that somebody has sent back is theirs, so nobody can call it.
	_pair(700, [Perk.SPLIT, Perk.HOOK])
	_wall(800)
	_throw(0, Vector2.RIGHT)
	_ticks(2)
	for sword: Sword in _game.swords:
		if sword.spare:
			sword.send_back(Vector2.RIGHT, 1)
	_call(0)
	if _game.swords.any(func(sword: Sword) -> bool: return sword.spare and sword.called):
		_fail("Extra swords that were sent back come when they're called")
	# All three cut, wherever they are a little later.
	var spots: Array[Vector2] = []
	for which: int in 6:
		_pair(300, [Perk.SPLIT])
		var from := Vector2(490, Stage.FLOOR - 116)
		_put(0, from)
		_throw(0, Vector2.RIGHT)
		for tick: int in 14:
			if not tick:
				_hold_up(0, from)
			_hold_up(1, Vector2(640, 130) if which < 3 else spots[which - 3])
			_ticks(1)
		if which < 3:
			spots.append(_game.swords.filter(func(sword: Sword) -> bool: return sword.owner == 0)[which].pos)
		elif "ko 0>1 sword" not in _said:
			_fail("Nobody gets hit by number %d of three, at %v: %s" % [which - 2, spots[which - 3], _said])


# Whoever is in its way back comes along to its owner's feet and can act at once. Without a hook they only lose their sword. Rock
# scrapes them off, unless the sword makes a tunnel, and a dash gets them away.
func _check_hook() -> void:
	_disarms = true
	for kit: Array in [[], [Perk.HOOK]]:
		for case: String in ["open", "rock", "tunnel", "dash"]:
			_pair(500, kit + ([Perk.PIERCE] if case == "tunnel" else []))
			Stage.rock(_game.arena, Vector2(776, Stage.FLOOR - 96), Vector2(792, Stage.FLOOR), Arena.Ground.BEDROCK)
			_put(1, Vector2(900, AIR))
			_throw(0, Vector2.RIGHT, 386.0)
			for tick: int in 40:
				_hold_up(1, Vector2(900, AIR))
				_ticks(1)
			if case in ["rock", "tunnel"]:
				Stage.rock(_game.arena, Vector2(496, Stage.FLOOR - 96), Vector2(560, Stage.FLOOR), Arena.Ground.ROCK)
			_put(1, Vector2(640, Stage.FLOOR - 16))
			_call(0)
			var hung := false
			for tick: int in 60:
				if _game.perks.hooked and not hung:
					hung = true
					if case == "dash":
						_ticks(4)
						_game.controls.seats[1].aim = Vector2.UP
						_press(1, Controls.DODGE)
				_ticks(1)
				if "fetch 0" in _said and not _game.perks.hooked:
					break
			var one := _game.fighters[0]
			var other := _game.fighters[1]
			var near := absf(other.pos.x - one.pos.x) < 45.0
			var what := "%s and %s in the way" % [_names(kit), case]
			if "disarm 0>1" not in _said or "fetch 0" not in _said or other.hp <= 0:
				_fail("%s: %s" % [what, _said])
			if hung != (Perk.HOOK in kit) or near != (Perk.HOOK in kit and case in ["open", "tunnel"]):
				_fail("%s: they end up %d px away, %s" % [what, absf(other.pos.x - one.pos.x), _said])
			if _game.perks.hooked or _said.count("hook 0>1") != _said.count("unhook 0>1"):
				_fail("%s: somebody still hangs on it: %s" % [what, _said])
			if near and (other.busy or absf(other.protection - Perks.GRACE) > 0.02):
				_fail("%s: whoever arrives should be able to fight back at once, and not be safe for %.2f s" % [what, other.protection])
	# It brings whoever has no sword as well, alive but flat on their back, instead of being the end of them. It goes a bit out of its
	# way for people, but not for somebody far aside. In sudden death it does neither.
	for case: String in ["bare", "near", "far", "sudden near", "sudden bare"]:
		for kit: Array in [[], [Perk.HOOK]]:
			_pair(500, kit)
			_wall(776)
			var there := Vector2(640, Stage.FLOOR - 16 - (0 if "bare" in case else 160 if case == "far" else 70))
			_throw(0, Vector2.RIGHT, 386.0)
			if "bare" in case:
				_game.fighters[1].sword.plant(Vector2(900, Stage.FLOOR))
			if "sudden" in case:
				_game.elapsed = _game.sudden
			for tick: int in 40:
				_hold_up(1, Vector2(900, AIR))
				_ticks(1)
			_hold(0, Controls.THROW)
			for tick: int in 60:
				if not _game.perks.hooked and "fetch 0" not in _said:
					_hold_up(1, there)
				_ticks(1)
			var brings := Perk.HOOK in kit and case in ["bare", "near"]
			if ("unhook 0>1" in _said) != brings or ("ko 0>1 sword" in _said) != ("bare" in case and not brings):
				_fail("%s with somebody %s aside of the way: %s" % [_names(kit), case, _said])
	# On its way out it turns round with whoever it hits, even right in front of a wall. So does a beam that has flown off its side.
	# A sword that has only just been caught holds once, and then there's nobody on it. Whoever had none lies there for a moment.
	for case: String in ["armed", "wall", "bare", "side", "firm", "sudden"]:
		for kit: Array in [[], [Perk.HOOK]]:
			_pair(300, kit + ([Perk.SPLIT] if case == "side" else []))
			var one := _game.fighters[0]
			var other := _game.fighters[1]
			var there := other.center()
			match case:
				"wall": _wall(800)
				"bare": other.sword.plant(Vector2(960, Stage.FLOOR))
				"firm": other.firm = 1.0
				"sudden": _game.elapsed = _game.sudden
			_throw(0, Vector2.RIGHT, 300.0)
			if case == "side":
				_ticks(1)
				var upper: Sword = _game.swords.filter(func(sword: Sword) -> bool: return sword.spare)[0]
				var ahead := upper.path(upper.pos, upper.velocity, STEP, 15)[-1]
				there = Vector2(ahead.x, ahead.y)
			for tick: int in 70:
				if not _said.any(func(line: String) -> bool: return line.contains("0>1") or line.contains("1>0")):
					_hold_up(1, there)
				_ticks(1)
				if "unhook 0>1" in _said:
					break
			var what := "%s thrown at somebody, %s" % [_names(kit), case]
			var hooks := Perk.HOOK in kit and case != "sudden"
			var near := absf(other.pos.x - one.pos.x) < 45.0
			if near != (hooks and case != "firm") or ("unhook 0>1" in _said) != near or _game.perks.hooked:
				_fail("%s: they end up %d px away, %s" % [what, absf(other.pos.x - one.pos.x), _said])
			if ("fetch 0" in _said) != (hooks and case != "side") or (hooks and case == "wall" and "stick 0" in _said):
				_fail("%s: it should be back by itself: %s" % [what, _said])
			if (other.hp <= 0) != (case == "sudden" or (case == "bare" and not hooks)) or other.sword.in_hand() != (case in ["firm", "sudden"]):
				_fail("%s: %s" % [what, _said])
			if near and (other.daze > 0.3) != (case == "bare"):
				_fail("%s: they lie there for another %.2f s" % [what, other.daze])
	_disarms = false

	# The two beams on its sides turn round with it, as long as they're in the air. Nobody has to catch them.
	for kit: Array in [[Perk.SPLIT], [Perk.SPLIT, Perk.HOOK]]:
		_pair(700, kit)
		_aim(0, Vector2.RIGHT)
		_press(0, Controls.THROW)
		var back := 0
		for tick: int in 120:
			_hold_up(0, Vector2(300, AIR))
			if tick in [DRAWN + 1, DRAWN + 12]:
				_game.controls.seats[0].button(Controls.THROW, tick == DRAWN + 1)
			_ticks(1)
			back = maxi(back, _game.swords.filter(func(sword: Sword) -> bool: return sword.spare and sword.called).size())
		if back != (2 if Perk.HOOK in kit else 0):
			_fail("%d side beams turn round with %s" % [back, _names(kit)])
		if _game.swords.size() != 2 or "fetch 0" not in _said:
			_fail("%s, thrown and called: %s, %d swords" % [_names(kit), _said, _game.swords.size()])

func _check_bounce() -> void:
	# In a shaft with bedrock on both sides. If it sees nobody it comes back to whoever threw it.
	for hidden: bool in [true, false]:
		_pair(700, [Perk.BOUNCE])
		_wall(400)
		_wall(200)
		if hidden:
			Stage.rock(_game.arena, Vector2(200, Stage.FLOOR - 128), Vector2(416, Stage.FLOOR - 112))
		_put(0, Vector2(300, Stage.FLOOR - 16))
		_throw(0, Vector2.RIGHT)
		for tick: int in 90:
			_ticks(1)
			_hold_up(0, Vector2(300, Stage.FLOOR - 200))
		if hidden:
			_expect("BOUNCE", ["throw 0", "ricochet 0", "ricochet 0", "ricochet 0", "stick 0"])
		else:
			_expect("BOUNCE with its owner in sight", ["throw 0", "ricochet 0", "fetch 0"])
		if _game.fighters[0].hp <= 0:
			_fail("Their own sword gets whoever has BOUNCE")

	# Off the wall it would go straight back. It turns to somebody above that, unless they're out of its sight.
	for hidden: bool in [false, true]:
		_pair(700, [Perk.BOUNCE])
		_wall(496)
		_put(0, Vector2(400, Stage.FLOOR - 16))
		var there := Vector2(486, Stage.FLOOR - 16) + Vector2(-160, 0).rotated(0.5)
		if hidden:
			Stage.rock(_game.arena, Vector2(368, Stage.FLOOR - 136), Vector2(384, Stage.FLOOR - 32))
		_throw(0, Vector2.RIGHT)
		for tick: int in 30:
			_hold_up(1, there)
			_ticks(1)
			_hold_up(0, Vector2(300, AIR))
		if ("ko 0>1 sword" in _said) == hidden:
			_fail("BOUNCE and somebody up to the side, hidden: %s, %s" % [hidden, _said])


# Through dirt and hard rock, and the way it leaves is wide enough to see through. Bedrock stops it.
func _check_pierce() -> void:
	for material: int in [Arena.Ground.DIRT, Arena.Ground.ROCK, Arena.Ground.BEDROCK]:
		_pair(300, [Perk.PIERCE])
		var stage := _game.arena
		Stage.rock(stage, Vector2(560, Stage.FLOOR - 96), Vector2(680, Stage.FLOOR), material)
		_throw(0, Vector2.RIGHT, 300.0)
		var way := PackedVector2Array()
		for tick: int in 40:
			_ticks(1)
			way.append(_game.fighters[0].sword.pos)
		var through := "ko 0>1 sword" in _said
		if through != (material != Arena.Ground.BEDROCK):
			_fail("PIERCE and 120 px of rock number %d: %s" % [material, _said])
		if through and Array(way).any(func(spot: Vector2) -> bool:
				return absf(spot.x - 620.0) < 60.0 and stage.ground.hits(Rect2(spot, Vector2.ZERO).grow(6))):
			_fail("There's no hole through rock number %d" % material)
	# Bedrock turns it back at once, whichever way it comes.
	for lean: float in [-0.25, -0.5, 0.1]:
		_pair(700, [Perk.PIERCE, Perk.BOUNCE])
		Stage.rock(_game.arena, Vector2(560, Stage.FLOOR - 240), Vector2(584, Stage.FLOOR))
		_put(0, Vector2(440, Stage.FLOOR - 60))
		_throw(0, Vector2.from_angle(lean))
		_ticks(12)
		if "ricochet 0" not in _said:
			_fail("One with PIERCE and BOUNCE hangs at bedrock, thrown %.2f rad up: %s" % [-lean, _said])
	_pair(700, [Perk.PIERCE])
	_throw(0, Vector2.RIGHT)
	for tick: int in 150:
		_hold_up(1, Vector2(990, AIR))
		_ticks(1)
	if _game.fighters[0].sword.state != Sword.State.STUCK:
		_fail("PIERCE has to stop somewhere")


# Everyone near where it sticks, but not whoever threw it and nobody behind rock.
func _check_blast() -> void:
	for case: String in ["near", "far", "behind", "own"]:
		_pair(700, [Perk.BLAST])
		_wall(560)
		var spot := Vector2(560 - 40, Stage.FLOOR - 16)
		_throw(0, Vector2.RIGHT, 270.0)
		for tick: int in 40:
			if "stick 0" not in _said:
				_ticks(1)
		if case == "behind":
			_put(1, Vector2(560 + 34, Stage.FLOOR - 16))
		elif case != "own":
			_put(1, spot - Vector2(0 if case == "near" else 90, 40))
		var flew := false
		for tick: int in 40:
			if case == "own":
				# Near enough to be thrown, but not to get to it.
				_hold_up(0, spot - Vector2(20, 64))
			_ticks(1)
			flew = flew or _game.fighters[0].flung
		if ("ko 0>1 blast" in _said) != (case == "near"):
			_fail("A blast with somebody %s: %s" % [case, _said])
		if case == "own" and (_game.fighters[0].hp <= 0 or not flew):
			_fail("Their own blast only throws them through the air: %s" % [_said])
		if _said.count("boom 0") != 1:
			_fail("It blows up %d times" % _said.count("boom 0"))

	# Whoever gets to it in time puts it out.
	_pair(700, [Perk.BLAST])
	_wall(560)
	_throw(0, Vector2.RIGHT)
	for tick: int in 60:
		_ticks(1)
		if "stick 0" in _said:
			break
	_put(0, _game.fighters[0].sword.pos - Vector2(20, 0))
	_ticks(60)
	if "fetch 0" not in _said or "boom 0" in _said:
		_fail("A sword that's fetched before it blows up: %s" % [_said])


# A sword in the hand stops a blast as well, and somebody with two of them can lose one after the other.
func _check_armed() -> void:
	_disarms = true
	_pair(700, [Perk.BLAST])
	_wall(560)
	_throw(0, Vector2.RIGHT, 270.0)
	_ticks(20)
	_put(1, Vector2(520, Stage.FLOOR - 56))
	_ticks(40)
	if "disarm 0>1" not in _said or _game.fighters[1].hp <= 0:
		_fail("A blast at somebody with a sword: %s" % [_said])

	_pair(300, [])
	_game.perks.give(1, Perk.TWIN)
	for wanted: String in ["disarm 0>1", "disarm 0>1", "ko 0>1 slash"]:
		_said.clear()
		_game.cut(_game.fighters[0].sword, _game.fighters[1], &"slash")
		if wanted not in _said:
			_fail("Somebody with TWIN is cut: %s, not %s" % [_said, wanted])
		# Until they can be hurt again.
		_ticks(40)
	_disarms = false


# When one that's thrown knocks another sword away, it drops, unless something makes more of it.
func _check_rebound() -> void:
	_disarms = true
	for kit: Array in [[], [Perk.PIERCE], [Perk.BOUNCE], [Perk.HOOK]]:
		_pair(200, kit)
		_throw(0, Vector2.RIGHT)
		var sword: Sword
		for thing: Sword in _game.swords:
			if thing.owner == 0:
				sword = thing
		for tick: int in 30:
			_ticks(1)
			if "disarm 0>1" in _said:
				break
		if "disarm 0>1" not in _said:
			_fail("A throw at somebody with a sword: %s" % [_said])
			continue
		_ticks(2)
		var goes := sword.velocity.normalized().x if sword.hot else 0.0
		var wanted := 1.0 if Perk.PIERCE in kit else -1.0 if kit else 0.0
		if absf(goes - wanted) > 0.3:
			_fail("After a hit one with %s goes %.1f, not %.1f" % [_names(kit), goes, wanted])
	_disarms = false


# What two of them make of each other that neither does alone.
func _check_pairs() -> void:
	# Three blasts, but only the big one has a ring.
	_pair(700, [Perk.SPLIT, Perk.BLAST])
	_wall(560)
	_throw(0, Vector2.RIGHT, 270.0)
	var rings := 0
	for tick: int in 60:
		_ticks(1)
		rings = maxi(rings, _game.perks.fuses.size())
	if _said.count("boom 0") != 3 or rings != 1:
		_fail("One throw with SPLIT and BLAST blows up %d times, with %d rings" % [_said.count("boom 0"), rings])

	# Side beams at both ends.
	_pair(700, [Perk.SPLIT, Perk.DOUBLE])
	_put(0, Vector2(500, AIR))
	_aim(0, Vector2.RIGHT)
	_press(0, Controls.THROW)
	for tick: int in DRAWN + 2:
		_hold_up(0, Vector2(500, AIR))
		_ticks(1)
	var behind := _game.swords.filter(func(sword: Sword) -> bool: return sword.hot and sword.velocity.x < 0.0)
	if behind.size() != 2:
		_fail("With SPLIT and DOUBLE %d fly off backwards" % behind.size())

	# Behind the rock it has gone through it turns to somebody up there, unless it only goes through.
	for kit: Array in [[Perk.PIERCE], [Perk.PIERCE, Perk.BOUNCE]]:
		_pair(700, kit)
		Stage.rock(_game.arena, Vector2(480, Stage.FLOOR - 96), Vector2(544, Stage.FLOOR), Arena.Ground.DIRT)
		_throw(0, Vector2.RIGHT)
		for tick: int in 40:
			_hold_up(1, Vector2(600, Stage.FLOOR - 16) + Vector2(200, 0).rotated(-0.5))
			_ticks(1)
		if ("ko 0>1 sword" in _said) != (Perk.BOUNCE in kit):
			_fail("%s and somebody up behind the rock: %s" % [_names(kit), _said])


# Blade against blade: a needle goes right through, and one that blows up does so when it's knocked away as well.
func _check_blades() -> void:
	_disarms = true
	for kit: Array in [[], [Perk.PIERCE]]:
		_pair(46, kit)
		for id: int in 2:
			_aim(id, Vector2(1 - 2 * id, 0))
			_press(id, Controls.ATTACK)
		_ticks(12)
		if ("disarm 0>1" in _said) == kit.is_empty() or ("clash 0>1" in _said) != kit.is_empty() or not _game.fighters[0].sword.in_hand():
			_fail("Two slashes at each other, one with %s: %s" % [_names(kit), _said])

		# In sudden death that would be the end of them, and nobody dies in a clash.
		_pair(46, kit)
		_game.elapsed = _game.sudden
		for id: int in 2:
			_aim(id, Vector2(1 - 2 * id, 0))
			_press(id, Controls.ATTACK)
		_ticks(12)
		if "clash 0>1" not in _said or _game.fighters[0].hp <= 0 or _game.fighters[1].hp <= 0:
			_fail("Two slashes at each other in sudden death, one with %s: %s" % [_names(kit), _said])

		_pair(300, kit)
		_throw(0, Vector2.RIGHT)
		_ticks(11)
		_aim(1, Vector2.LEFT)
		_press(1, Controls.ATTACK)
		_ticks(12)
		if ("disarm 0>1" in _said) == kit.is_empty() or _said.any(func(what: String) -> bool: return what.begins_with("parry") or what.begins_with("clash")) != kit.is_empty():
			_fail("A slash at a flying sword with %s: %s" % [_names(kit), _said])

	# One that bounces just drops, and hurts nobody on its way down, not even somebody who stands right in it.
	for perk: int in [Perk.BOUNCE, Perk.BLAST]:
		_pair(46, [perk])
		Stage.rock(_game.arena, Vector2(400, Stage.FLOOR - 320), Vector2(880, Stage.FLOOR - 304))
		_game.cut(_game.fighters[1].sword, _game.fighters[0], &"slash")
		var loose: Sword = _game.swords.filter(func(thing: Sword) -> bool: return thing.owner == 0)[0]
		var landed := -1
		var boom := -1
		for tick: int in 210:
			_hold_up(1, loose.pos if perk == Perk.BOUNCE else Vector2(1000, Stage.FLOOR - 16))
			_hold_up(0, Vector2(280, Stage.FLOOR - 16))
			_ticks(1)
			if landed < 0 and "stick 0" in _said:
				landed = tick
			if boom < 0 and "boom 0" in _said:
				boom = tick
		if (_said != ["disarm 1>0", "stick 0"]) if perk == Perk.BOUNCE else ("disarm 1>0" not in _said or "boom 0" not in _said):
			_fail("One with %s that's knocked away: %s" % [Perks.NAMES[perk], _said])
		if perk == Perk.BLAST and absf((boom - landed) * STEP - Perks.FUSE_LOST) > 0.1:
			_fail("One that's knocked away blows up %d ticks after it has landed" % (boom - landed))

	_disarms = false


# A tap on Throw while it's away sets one off in mid-air, and never calls it. Holding Throw calls it and never sets it off, not even
# if it already hums.
func _check_again() -> void:
	for kit: Array in [[], [Perk.BLAST], [Perk.HOOK], [Perk.BLAST, Perk.HOOK]]:
		_pair(300, kit)
		var there := _game.fighters[1].center() - Vector2(0, 50)
		_throw(0, Vector2.RIGHT, 300.0)
		for tick: int in 50:
			_hold_up(1, there)
			if tick == 16:
				# It's just underneath.
				_press(0, Controls.THROW)
				_said.clear()
			_ticks(1)
			if tick == 16 and ("ko 0>1 blast" in _said) != (Perk.BLAST in kit):
				_fail("A tap on Throw with %s: %s" % [_names(kit), _said])
		if "recall 0" in _said or "fetch 0" in _said:
			_fail("After a tap on Throw with %s: %s" % [_names(kit), _said])
		if Perk.BLAST not in kit:
			continue
		for sticks: bool in [false, true]:
			_pair(900, kit)
			_wall(560)
			_throw(0, Vector2.RIGHT)
			for tick: int in 60:
				if (_game.perks.fuses.size() > 0) if sticks else tick == 1:
					break
				_ticks(1)
			_said.clear()
			_call(0)
			_ticks(60)
			if _said != ["recall 0", "fetch 0"]:
				_fail("Holding Throw with %s, stuck already: %s: %s" % [_names(kit), sticks, _said])

# Holding Throw calls back whatever they've thrown. A BLAST doesn't go off then, in the air or stuck and humming, and with TWIN
# both of them come.
func _check_call() -> void:
	for wait: int in [10, 25]:
		_pair(700, [Perk.BLAST])
		_wall(640)
		_throw(0, Vector2.RIGHT)
		_ticks(wait)
		_said.clear()
		_hold(0, Controls.THROW)
		_ticks(60)
		if "boom 0" in _said or _said.count("recall 0") != 1 or _said.count("fetch 0") != 1:
			_fail("Holding Throw for a BLAST %d ticks after the throw: %s" % [wait, _said])

	_pair(700, [Perk.TWIN])
	_wall(800)
	for i: int in 2:
		_throw(0, Vector2.RIGHT)
		_ticks(40)
	_said.clear()
	_hold(0, Controls.THROW)
	_ticks(60)
	var body := _game.fighters[0]
	if _said.count("recall 0") != 2 or _said.count("fetch 0") != 2 or not body.sword.in_hand() or not body.other.in_hand():
		_fail("Holding Throw for both of their swords: %s" % [_said])


# A computer sees a rival whose sword has just been knocked away, and the sword on the way there. If that hums they had better
# not go near it.
func _check_heeds() -> void:
	for left: float in [Perks.FUSE_LOST, Perks.FUSE]:
		var hit: Array[int] = []
		for skill: Rules.Skill in [Rules.Skill.CHILLER, Rules.Skill.TRY_HARD, Rules.Skill.CRACKED]:
			hit.append(0)
			for key: int in 48:
				_pair(700, [Perk.BLAST])
				_game.controls.seats[1].assign(Controls.CPU)
				var brain := Cpu.new(key, 1, skill)
				var sword := _game.fighters[0].sword
				sword.plant(Vector2(640, Stage.FLOOR))
				_put(1, Vector2(640 + key * 5, Stage.FLOOR - 16))
				_ticks(1)
				_game.perks._light(sword, sword.pos, left)
				for tick: int in 60:
					_hold_up(0, Vector2(290, Stage.FLOOR - 16))
					if _game.freeze <= 0.0001:
						brain.drive(STEP, _game, _game.fighters[1], _game.controls.seats[1])
					_ticks(1)
					if "boom 0" in _said:
						break
				hit[-1] += int("ko 0>1 blast" in _said)
		var most := 9 if left == Perks.FUSE_LOST else 12
		if hit[Rules.Skill.TRY_HARD] > most or hit[Rules.Skill.CRACKED] > 2:
			_fail("They run from a sword that hums for %.2f s, times caught of 48: %s" % [left, hit])
		if left == Perks.FUSE_LOST and hit[Rules.Skill.CHILLER] < 2 * hit[Rules.Skill.TRY_HARD]:
			_fail("CHILLER is slow to run from one: %s" % [hit])


# --- Carrying and prizes -------------------------------------------------------------------------


# Three at most, the oldest goes first, and they last into the next round and through a knockout.
func _check_carrying() -> void:
	_pair(200, [Perk.DOUBLE, Perk.TWIN, Perk.GIANT])
	var perks := _game.perks
	perks.give(0, Perk.SPLIT)
	if perks.kits[0] != [Perk.TWIN, Perk.GIANT, Perk.SPLIT] or "unperk 0 =%d" % Perk.DOUBLE not in _said:
		_fail("A fourth one pushes out the oldest: %s, %s" % [_names(perks.kits[0]), _said])
	perks.give(0, Perk.TWIN)
	if perks.kits[0] != [Perk.GIANT, Perk.SPLIT, Perk.TWIN]:
		_fail("One they have already is new again: %s" % _names(perks.kits[0]))
	perks.give(0, Perk.HOOK)
	perks.give(0, Perk.BOUNCE)
	perks.give(0, Perk.PIERCE)
	var body := _game.fighters[0]
	if body.other or body.has(Perk.TWIN) or not body.has(Perk.PIERCE):
		_fail("Losing TWIN takes the second sword away")
	var plain := Sword.new(0, _game.arena)
	if not is_equal_approx(body.sword.reach, plain.reach * Perks.NEEDLE_REACH) or body.sword.arc != plain.arc or body.sword.pace != plain.pace:
		_fail("What they've lost still counts")
	_game.cut(_game.fighters[0].sword, _game.fighters[1], &"slash")
	for tick: int in 400:
		_ticks(1)
		if _game.map == 2 and _game.phase == Series.Phase.PLAY:
			break
	if _game.map != 2 or _game.fighters[0].kit != [Perk.HOOK, Perk.BOUNCE, Perk.PIERCE]:
		_fail("Power-ups last into the next round: %s" % _names(_game.fighters[0].kit))


# There's one from the start, the next comes five seconds after it's taken, and none once somebody is out.
func _check_prizes() -> void:
	for seed_key: int in [108, 2024, 57]:
		_match(seed_key, 4)
		var first := -1
		for tick: int in 220:
			_ticks(1)
			if _game.perks.prize:
				first = tick
				break
		if first < 40 or first > 100:
			_fail("Seed %d: the first prize comes after %d ticks" % [seed_key, first])
			continue
		while _game.phase != Series.Phase.PLAY:
			_ticks(1)
		_ticks(30)
		var perks := _game.perks
		var stage := _game.arena
		var prize := perks.prize
		if stage.ground.hits(Rect2(prize.center() - Vector2.ONE * 6, Vector2.ONE * 12)):
			_fail("Seed %d: the prize is inside rock" % seed_key)
		var perk := prize.perk
		_put(2, prize.center())
		_ticks(1)
		if perks.prize or perks.kits[2] != [perk] or "perk 2 =%d" % perk not in _said:
			_fail("Seed %d: whoever touches it has it: %s, %s" % [seed_key, perks.kits, _said])
		var wait := 0
		while not perks.prize and wait < 600 and _game.fighters.all(func(body: Fighter) -> bool: return body.hp > 0):
			_ticks(1)
			wait += 1
		if wait < 295 or wait > 330:
			_fail("Seed %d: the next one comes after %d ticks" % [seed_key, wait])
		if perks.prize and perks.prize.perk == perk:
			_fail("Seed %d: there's only one of each" % seed_key)
		_game.cut(_game.fighters[0].sword, _game.fighters[1], &"slash")
		# Everything stands still for a moment first.
		_ticks(10)
		if perks.prize:
			_fail("Seed %d: with somebody out there's still a prize" % seed_key)
		_ticks(400)
		if perks.prize:
			_fail("Seed %d: with somebody out another prize comes" % seed_key)
	# Everyone together can carry more than there are, so then there's a second of each. Once every cut kills there's nothing for a
	# hook to do, so that doesn't come up at all.
	for robs: bool in [true, false]:
		_disarms = robs
		_match(108, 4)
		var dealt := {}
		for i: int in Perk.size() - int(not robs):
			var perk := _game.perks._deal(null)
			if dealt.has(perk):
				_fail("%s comes twice before all have been there" % Perks.NAMES[perk])
			dealt[perk] = true
		if dealt.has(Perk.HOOK) != robs:
			_fail("A hook must only come up while a sword in the hand takes the first cut (%s)" % robs)
		_game.perks._deal(null)


# From the second round on, everybody who has nothing gets one before it starts.
func _check_gifts() -> void:
	for case: Array in [
		[1, [0, 0, 0, 0], [0, 0, 0, 0]],
		[2, [0, 1, 0, 2], [1, 1, 1, 2]],
		[2, [1, 1, 2, 3], [1, 1, 2, 3]],
		[4, [0, 1, 2, 3], [1, 1, 2, 3]],
		[3, [2, 2, 2, 2], [2, 2, 2, 2]],
		[3, [3, 3, 3, 3], [3, 3, 3, 3]],
	]:
		_match(57, 4)
		var perks := _game.perks
		_game.map = case[0]
		for id: int in 4:
			for perk: int in case[1][id]:
				perks.give(id, (perk * 3 + id) % Perk.size() as Perk)
		perks.open()
		_said.clear()
		while _game.phase == Series.Phase.READY:
			_ticks(1)
		var have := [0, 1, 2, 3].map(func(id: int) -> int: return perks.kits[id].size())
		if have != case[2]:
			_fail("Round %d with %s each starts with %s" % [case[0], case[1], have])


# It comes up where whoever has the fewest gets to it first, and of those whoever has won least.
func _check_behind() -> void:
	for poor: bool in [false, true]:
		_check_first(poor)


func _check_first(poor: bool) -> void:
	var sooner := 0
	var tries := 0
	for key: int in range(100, 112):
		_match(key, 4)
		_game.scores[1] = 2
		_game.scores[2] = 2
		_game.scores[3] = 3
		if poor:
			# They've won most, but everybody else has something by now.
			_game.scores[0] = 3
			for id: int in range(1, 4):
				_game.perks.give(id, id as Perk)
		_game.perks.open()
		var perks := _game.perks
		for tick: int in 200:
			_ticks(1)
			if perks.prize:
				break
		if not perks.prize:
			_fail("Seed %d: no prize" % key)
			continue
		var ways := _game.arena.paths()
		var costs := ways.field(ways.node_at(perks.prize.pos - Vector2(0, 16)))
		var mine := costs[ways.node_at(_game.fighters[0].center())]
		var others: Array = _game.fighters.slice(1).map(func(body: Fighter) -> int: return costs[ways.node_at(body.center())])
		tries += 1
		sooner += int(mine < others.min())
	var who := "has the fewest" if poor else "is behind"
	if sooner < tries * 0.75:
		_fail("Whoever %s gets there first on only %d of %d maps" % [who, sooner, tries])
	print("Whoever %s gets to the prize first on %d of %d maps" % [who, sooner, tries])


# --- Prizes that turn the canyon -----------------------------------------------------------------


# Whoever takes one turns the canyon for everybody after the usual warning, and it stays that way until somebody takes the next one.
# It takes none of their three places. Afterwards everybody has room, and so does every sword.
func _check_turns() -> void:
	var seen := {}
	for key: int in range(1, 13):
		_deathmatch(key, 4, Rules.Tilt.SOMETIMES, true)
		_game.perks.give(2, Perk.GIANT)
		var stage := _game.arena
		var tilts := true
		for i: int in 6:
			var there := stage.world == Rules.World.NORMAL
			if not _await_prize(420):
				_fail("Seed %d: prize %d doesn't come up" % [key, i + 1])
				break
			var effect := _game.perks.prize.world
			var middle := _game.perks.prize.center(stage.down)
			var wrong := (effect == Rules.World.TILT) != tilts if there else effect != stage.world
			if not effect or wrong:
				_fail("Seed %d: in %s prize %d is for %s" % [key, Rules.world_name(stage.world), i + 1, Rules.world_name(effect)])
				break
			if there:
				tilts = not tilts
			if stage.ground.hits(Rect2(middle - Vector2.ONE * 6, Vector2.ONE * 12)) if not stage.lies else stage.relief.pit_at(middle) != null:
				_fail("Seed %d: prize %d is out of reach" % [key, i + 1])
			seen[effect] = true
			# One sword is lost, and one flies.
			if not stage.lies:
				_game.fighters[0].sword.drop(_game.fighters[0].center())
			_said.clear()
			_put(2, middle)
			_ticks(1)
			if _game.perks.prize or _game.perks.kits[2] != [Perk.GIANT] or "omen 2 =%d" % (effect if there else 0) not in _said:
				_fail("Seed %d: whoever touches prize %d sets it off: %s, %s" % [key, i + 1, _game.perks.kits, _said])
			_ticks(58)
			if stage.turn:
				_fail("Seed %d: prize %d gives them no second's warning" % [key, i + 1])
			_ticks(2)
			if not stage.turn or stage.world != (effect if there else Rules.World.NORMAL):
				_fail("Seed %d: a second after prize %d the canyon hasn't turned" % [key, i + 1])
				break
			while stage.turn:
				_ticks(1)
			_check_room("Seed %d, after prize %d" % [key, i + 1])
			if not there and _game.fighters.any(func(body: Fighter) -> bool: return body.height != 0.0):
				_fail("Seed %d: it stands again, and somebody still has a height" % key)
	if seen.size() != 3:
		_fail("In %d maps there were only prizes for %s" % [12, seen.keys()])


# Of three or four prizes one is for the canyon, never two in a row, never soon after it has turned and never close to the end. Once
# somebody has taken one, it doesn't turn by itself any more. None hides anything else that stands about on the map, and neither
# the score nor the edge of the picture hides any of them.
func _check_share() -> void:
	var gaps: Array[int] = []
	var turns := 0
	var swords := 0
	var beside := 0
	for key: int in range(40, 60):
		_deathmatch(key, 4, Rules.Tilt.SOMETIMES)
		var since := 0
		var steady := INF
		var brought := false
		var before: Perks.Prize = null
		var shown := 0.0
		while _game.phase in [Series.Phase.READY, Series.Phase.PLAY]:
			_said.clear()
			_ticks(1)
			steady = 0.0 if _game.arena.turn else steady + STEP
			if brought and _said.any(func(line: String) -> bool: return line.begins_with("omen -1")):
				_fail("Seed %d: the canyon turns by itself after somebody has turned it" % key)
			var prize := _game.perks.prize
			if prize and prize != before:
				shown = 0.0
				var middle := prize.center(_game.arena.down)
				var high := (_game.arena.on_screen(middle) + (_game.arena.rise * _game.arena.relief.at(middle) if _game.arena.lies else Vector2.ZERO)).y
				if high < 60.0 or high > Arena.SCREEN.y - 40.0:
					_fail("Seed %d: a prize comes up %.0f px down the picture" % [key, high])
				if _game.arena.world != Rules.World.TILT:
					for toy: Vector2 in _game.arena.stones + _game.arena.pods + _game.arena.doors:
						beside += 1
						if _game.arena.delta(toy, prize.center(_game.arena.down)).length() < Perks.APART:
							_fail("Seed %d: a prize comes up at %s, right beside what's at %s" % [key, prize.pos, toy])
				if prize.world:
					turns += 1
					gaps.append(since)
					since = 0
					if steady < 6.9 or _game.rules.seconds - _game.elapsed < 9.9:
						_fail("Seed %d: a turn comes up %.1f s after the last one, %.1f s before the end" % [key, steady, _game.rules.seconds - _game.elapsed])
				else:
					swords += 1
					since += 1
			before = prize
			shown += STEP
			if prize and shown > 1.5:
				brought = brought or prize.world != Rules.World.NORMAL
				_put(int(_game.elapsed) % 4, prize.center(_game.arena.down))
	print("%d prizes are for a sword and %d for the canyon, and there were %d other things on their maps" % [swords, turns, beside])
	if not beside or not turns or gaps.min() < 2 or gaps.max() > 5 or swords < 2 * turns or swords > 5 * turns:
		_fail("%d prizes are for a sword and %d for the canyon, after %s" % [swords, turns, gaps])
	# Each turn can be switched off, and with only those left every prize is one. TILT WORLD has no say in that. In Golden Sword it
	# only falls if it's on its back anyway.
	const TILT := Rules.World.TILT
	const ROLL := Rules.World.ROLL
	const SWING := Rules.World.SWING
	for case: Array in [[Rules.ALL_PERKS & ~Rules.CARDS[TILT], Series.Mode.SLAYER, [SWING, ROLL]], [Rules.CARDS[ROLL], Series.Mode.SLAYER, [ROLL]],
			[Rules.CARDS[TILT], Series.Mode.SLAYER, [TILT]], [Rules.ALL_PERKS, Series.Mode.PAY, [SWING, ROLL]]]:
		for key: int in range(1, 5):
			_deathmatch(key, 4, Rules.Tilt.NEVER, case[0] & Rules.SWORD_PERKS != 0, case[1], case[0])
			if not _await_prize(420) or _game.perks.prize.world not in case[2]:
				_fail("Seed %d: %s brings %s" % [key, case, _game.perks.prize.world if _game.perks.prize else "nothing"])


# It falls over and gets up again while computers fight, with swords in the air and people in pits.
func _check_scrums() -> void:
	var turns := {}
	for key: int in range(1, 9):
		_deathmatch(key, 4, Rules.Tilt.SOMETIMES, true)
		var brains: Array[Cpu] = []
		for id: int in 4:
			_game.controls.seats[id].assign(Controls.CPU)
			brains.append(Cpu.new(key, id, Rules.Skill.TRY_HARD))
		var turning := false
		while _game.elapsed < 24.0 and _game.phase in [Series.Phase.READY, Series.Phase.PLAY]:
			if _game.phase == Series.Phase.PLAY and _game.freeze <= 0.0001:
				for id: int in 4:
					brains[id].drive(STEP, _game, _game.fighters[id], _game.controls.seats[id])
			_ticks(1)
			if turning and not _game.arena.turn:
				var how := "%s %s" % [Rules.world_name(_game.arena.world), "again" if _game.arena.world == Rules.World.NORMAL else ""]
				turns[how] = turns.get(how, 0) + 1
				_check_room("Seed %d at %.1f s, in %s" % [key, _game.elapsed, how])
			turning = _game.arena.turn != null
	print("While computers fight it has turned to %s" % turns)
	if turns.size() < 3:
		_fail("Computers have only turned it to %s" % turns)


# Nobody who's still in it is inside rock now, and no sword that lies about, nor the prize.
func _check_room(when: String) -> void:
	var stage := _game.arena
	if stage.lies:
		return
	for body: Fighter in _game.fighters:
		if body.hp > 0 and stage.ground.hits(body.box().grow(-0.5)):
			_fail("%s: P%d is inside rock" % [when, body.id + 1])
	for sword: Sword in _game.swords:
		if not sword.in_hand() and stage.ground.hits(Rect2(sword.pos - Vector2.ONE, Vector2.ONE * 2)):
			_fail("%s: P%d's sword is inside rock" % [when, sword.owner + 1])


func _await_prize(most: int) -> bool:
	for tick: int in most:
		if _game.perks.prize and _game.perks.prize.ready() and _game.phase == Series.Phase.PLAY:
			return true
		_ticks(1)
	return false


# With plenty of time on the clock, and nobody does anything by themselves.
func _deathmatch(key: int, people: int, tilt: Rules.Tilt, all_turns := false, mode := Series.Mode.SLAYER, perks := Rules.ALL_PERKS) -> void:
	var inputs := Controls.new()
	for id: int in people:
		inputs.seats[id].assign(id)
	var rules := Rules.new()
	rules.swords = true
	rules.disarms = _disarms
	rules.tilt = tilt
	rules.all_turns = all_turns
	rules.perks = perks
	rules.solo = true
	rules.seconds = 90
	_game = Series.new(inputs, key, mode, rules)
	_said.clear()
	_game.event.connect(_note)


# --- Together ------------------------------------------------------------------------------------


# Nobody can take one set of power-ups for another by the outline of the beam.
func _check_outlines() -> void:
	var seen := {}
	for kit: Array in _kits():
		var key := [Perk.TWIN in kit]
		for line: PackedVector3Array in Blade.strokes(kit):
			if line.size() < 2 or Blade.outline(line).size() < 4:
				_fail("%s has a broken outline" % _names(kit))
			for point: Vector3 in line:
				key.append(point.snappedf(0.02))
		if seen.has(key):
			_fail("%s looks like %s" % [_names(kit), _names(seen[key])])
		seen[key] = kit
		# What's drawn has to be all of it.
		var box := Rect2()
		for line: PackedVector3Array in Blade.strokes(kit):
			if Geometry2D.triangulate_polygon(Blade.outline(line)).is_empty():
				_fail("%s can't be filled in" % _names(kit))
			for point: Vector3 in line:
				box = box.merge(Rect2(point.x, point.y, 0, 0).grow(point.z * 0.95))
		var drawn := Blade.flat(kit, Color.RED).get_aabb()
		if not Rect2(drawn.position.x, drawn.position.y, drawn.size.x, drawn.size.y).encloses(box):
			_fail("%s is drawn as %s but goes from %s to %s" % [_names(kit), drawn, box.position, box.end])
	# On its disc beside a player's number, a sign has less room than anywhere else.
	for perk: int in Perk.size():
		var glyph := Herald.Letters.glyph(Herald.Icon.perk(perk))
		var far := 0.0
		for piece: Herald.Letters.Piece in glyph.pieces:
			for corner: Vector2 in piece.rings[0]:
				far = maxf(far, corner.distance_to(Vector2(glyph.width, 100) * 0.5))
		if not far or far * Herald.DRAWN > Herald.DARK * 0.5 - 1.0:
			_fail("The sign of %s doesn't fit onto its disc: %.1f from the middle" % [Perks.NAMES[perk], far * Herald.DRAWN])


# A sword that nobody holds is in its owner's colour, whatever's on it.
func _check_colours() -> void:
	var blades := Blades.new()
	var seen := {}
	for kit: Array in _kits():
		for id: int in 4 if kit.size() < 2 else 0:
			for hot: bool in [true, false]:
				var drawn := blades._sword(kit, id, hot)
				if seen.has(drawn):
					_fail("P%d's sword with %s is drawn as %s" % [id + 1, _names(kit), seen[drawn]])
				seen[drawn] = "P%d's with %s" % [id + 1, _names(kit)]
	blades.free()


# Every set of up to three, thrown, called and slashed about among rock of every kind, now and then with somebody in the way back.
# Nothing may break, and each of them has to change something about what the other two do.
func _check_trios() -> void:
	_disarms = true
	var traces := {}
	for kit: Array in _kits():
		traces[_key(kit)] = _play(kit)
	var same := 0
	for kit: Array in _kits():
		for perk: int in kit:
			var rest := kit.filter(func(other: int) -> bool: return other != perk)
			if traces[_key(kit)] == traces[_key(rest)]:
				same += 1
				_fail("%s adds nothing to %s" % [Perks.NAMES[perk], _names(rest)])
	_disarms = false
	print("%d sets of up to three played, %d without any effect" % [traces.size(), same])


func _play(kit: Array) -> Array:
	_pair(700, kit)
	var stage := _game.arena
	# Dirt with bedrock behind it on one side, a shaft on the other and a roof over it all.
	Stage.rock(stage, Vector2(520, Stage.FLOOR - 120), Vector2(560, Stage.FLOOR), Arena.Ground.DIRT)
	Stage.rock(stage, Vector2(664, Stage.FLOOR - 200), Vector2(688, Stage.FLOOR), Arena.Ground.BEDROCK)
	_wall(240)
	# Where nothing finds the other one, or the round would be over.
	_wall(968)
	_wall(1024)
	Stage.rock(stage, Vector2(968, Stage.FLOOR - 112), Vector2(1040, Stage.FLOOR - 96))
	var body := _game.fighters[0]
	var start := body.center()
	var trace := []
	var away := 0
	var most := 0
	var other := _game.fighters[1]
	var between := Vector2(1000, Stage.FLOOR - 16)
	for tick: int in 540:
		var beat := tick % 90
		# Every other throw is called back: twice once it has stuck, and once in the air.
		var calls := (34 if tick < 360 else 8) if tick / 90 % 2 else 90
		# Every one is wound up differently.
		if beat == 0:
			_aim(0, Vector2.from_angle(-0.25 * (tick / 90 % 4)))
			_game.controls.seats[0].button(Controls.THROW, true)
		if beat == [20, 8, 36, 8, 12, 1][tick / 90]:
			_game.controls.seats[0].button(Controls.THROW, false)
		if beat in [calls, calls + 12]:
			_game.controls.seats[0].button(Controls.THROW, beat == calls)
		if beat == 80:
			_aim(0, Vector2.RIGHT)
			_press(0, Controls.ATTACK)
		if beat < calls + 6 or beat > 74:
			_hold_up(1, Vector2(1000, Stage.FLOOR - 16))
			other.sword.home()
		elif other.sword.in_hand() and not body.sword.in_hand():
			if beat <= calls + 11:
				# Its way back begins about now.
				between = stage.wrap_point(body.center() + stage.delta(body.center(), body.sword.pos) * 0.5)
			_put(1, between)
		if not other.sword.in_hand():
			# They've had theirs, and the round has to go on. So their boots mustn't kill anybody either.
			other.protection = 1.0
			other.velocity.y = minf(other.velocity.y, 300.0)
		_ticks(1)
		if other.hp <= 0:
			_fail("%s: that was the end of the one in the way: %s" % [_names(kit), _said])
			return []
		if beat < 78:
			# Out of the way of one that comes back, or they'd catch it.
			_hold_up(0, start - Vector2(0, 90))
		if body.hp <= 0:
			_fail("%s: their own sword gets them" % _names(kit))
			return []
		most = maxi(most, _game.swords.size())
		away = 0 if body.sword.in_hand() else away + 1
		if away >= 60 and body.sword.state == Sword.State.STUCK:
			# They go and get it.
			_put(0, body.sword.pos - body.sword.way * body.sword.length * 0.5)
			away = 0
		elif not _finite(body.sword):
			_fail("%s: the sword is nowhere, at %s going %s" % [_names(kit), body.sword.pos, body.sword.velocity])
			return []
		if tick % 4 == 0:
			var spots := _game.swords.map(func(sword: Sword) -> Array: return [sword.state, (sword.pos / 8).round(), sword.reach, sword.edge])
			trace.append([spots, (body.pos / 8).round(), (other.pos / 8).round()])
	if most > 11:
		_fail("%s: there are %d swords at once" % [_names(kit), most])
	return [trace, _said.duplicate()]


func _finite(sword: Sword) -> bool:
	return sword.pos.is_finite() and sword.velocity.is_finite() and sword.way.is_finite()


# Every set of none, one, two or three.
func _kits() -> Array:
	var all := [[]]
	for a: int in Perk.size():
		all.append([a])
		for b: int in range(a + 1, Perk.size()):
			all.append([a, b])
			for c: int in range(b + 1, Perk.size()):
				all.append([a, b, c])
	return all


func _key(kit: Array) -> int:
	return kit.reduce(func(bits: int, perk: int) -> int: return bits | 1 << perk, 0)


func _names(kit: Array) -> String:
	return " + ".join(kit.map(func(perk: int) -> String: return Perks.NAMES[perk])) if kit else "nothing"


# --- Setting it up -------------------------------------------------------------------------------


# Two people on one long floor, this far apart and facing each other. The first one carries these, and no prizes come.
func _pair(apart: float, kit: Array) -> void:
	_match(57, 2)
	var stage := Stage.room(_game.arena)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	_ticks(68)
	_game.perks.prize = null
	_game.perks._to_come = 0
	_game.swords.clear()
	for id: int in 2:
		var body := Fighter.new(id, _game.side_of(id), Stage.MIDDLE + Vector2((id - 0.5) * apart, 0), stage)
		_game.fighters[id] = body
		_game.swords.append(body.sword)
		_game.perks.outfit(body)
	for perk: int in kit:
		_game.perks.give(0, perk)
	# With a pad, a throw that's nearly right gets there. Here it has to go exactly where it's aimed.
	_game.controls.seats[0].source = Controls.CPU
	_said.clear()


func _match(key: int, people: int) -> void:
	var inputs := Controls.new()
	for id: int in people:
		inputs.seats[id].assign(id)
	var rules := Rules.new()
	rules.swords = true
	rules.disarms = _disarms
	rules.worlds = 0
	rules.tilt = Rules.Tilt.NEVER
	rules.perks = Rules.SWORD_PERKS
	rules.solo = true
	_game = Series.new(inputs, key, Series.Mode.LAST, rules)
	_said.clear()
	_game.event.connect(_note)


func _note(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
	match kind:
		&"throw", &"fetch", &"recall", &"ricochet", &"boom", &"stick":
			_said.append("%s %d" % [kind, actor])
		&"clash", &"parry", &"disarm", &"hook", &"unhook":
			_said.append("%s %d>%d" % [kind, actor, target])
		&"perk", &"unperk", &"omen":
			_said.append("%s %d =%d" % [kind, actor, value])
		&"ko":
			_said.append("ko %d>%d %s" % [actor, target, _game.how])


# Bedrock from the floor up.
func _wall(x: float) -> void:
	Stage.rock(_game.arena, Vector2(x, Stage.FLOOR - 96), Vector2(x + 16, Stage.FLOOR))


func _put(id: int, middle: Vector2) -> void:
	var body := _game.fighters[id]
	body.center_on(middle)
	body.velocity = Vector2.ZERO
	body.ground = null


# Keep somebody where they are, whatever is or isn't under them.
func _hold_up(id: int, middle: Vector2) -> void:
	if _game.fighters[id].hp > 0:
		_put(id, middle)


func _ticks(count: int) -> void:
	for tick: int in count:
		_game.step(STEP)
		_game.controls.end_tick()


func _press(id: int, bit: int) -> void:
	_game.controls.seats[id].button(bit, true)
	_game.controls.seats[id].button(bit, false)


func _hold(id: int, bit: int) -> void:
	_game.controls.seats[id].button(bit, true)


# Hold Throw until the sword sets out, and let go.
func _call(id: int) -> void:
	_hold(id, Controls.THROW)
	for tick: int in 20:
		_ticks(1)
		if "recall %d" % id in _said:
			break
	_game.controls.seats[id].button(Controls.THROW, false)


func _aim(id: int, way: Vector2) -> void:
	_game.controls.seats[id].aim = way


# Wound up so that it comes down this far away. From the next tick on it's in the air.
func _throw(id: int, way: Vector2, far := 0.0) -> void:
	_aim(id, way)
	_game.controls.seats[id].button(Controls.THROW, true)
	_ticks(maxi(1, roundi(Fighter.winds_for(_game.fighters[id].sword.winds(far)) / STEP)))
	_game.controls.seats[id].button(Controls.THROW, false)


func _expect(name: String, said: Array[String]) -> void:
	if _said != said:
		_fail("%s: %s, not %s" % [name, _said, said])


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
