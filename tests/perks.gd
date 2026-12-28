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
	_check_last_blast()
	_check_armed()
	_check_rebound()
	_check_pairs()
	_check_blades()
	_check_again()
	_check_call()
	_check_heeds()
	_check_carrying()
	_check_prizes()
	_check_partners()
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


# It gets further, and just as soon as any other. Only the rest of the way takes it longer.
func _check_giant() -> void:
	var lands: Array[int] = []
	var ends: Array[int] = []
	for case: Array in [[50, []], [84, []], [84, [Perk.GIANT]], [300, []], [300, [Perk.GIANT]]]:
		_pair(case[0], case[1])
		_aim(0, Vector2.RIGHT)
		_press(0, Controls.ATTACK)
		lands.append(0)
		ends.append(0)
		for tick: int in range(1, 40):
			for id: int in 2:
				_hold_up(id, Vector2(640 + case[0] * (id - 0.5), Stage.FLOOR - 16))
			_ticks(1)
			if not lands[-1] and "ko 0>1 slash" in _said:
				lands[-1] = tick
			if not ends[-1] and not _game.fighters[0].slashing():
				ends[-1] = tick
	if not lands[0] or lands != [lands[0], 0, lands[0], 0, 0]:
		_fail("Slashes 50 and 84 px away, a giant one that far, and two into nothing kill after these ticks: %s" % [lands])
	if ends[4] < ends[3] + 4:
		_fail("A slash into nothing takes %d ticks, and a giant one %d" % [ends[3], ends[4]])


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
	# If somebody sends it back, only one comes at whoever threw it.
	var sent := 0
	for late: int in range(8, 22):
		_pair(300, [Perk.SPLIT])
		_throw(0, Vector2.RIGHT)
		var most := 0
		for tick: int in 40:
			if tick == late:
				_aim(1, Vector2.LEFT)
				_press(1, Controls.ATTACK)
			_ticks(1)
			most = maxi(most, _game.swords.filter(func(sword: Sword) -> bool: return sword.hot and sword.by == 1).size())
		if most > 1:
			_fail("P2 sends a throw with SPLIT back, and %d swords come: %s" % [most, _said])
		sent += most
	if not sent:
		_fail("Nobody can send a throw with SPLIT back")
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


# Holding Throw takes them to their sword instead of calling it, in the air as well. Rock in between makes way, and whoever is there is
# out, unless they slash at them or dash. If they let go, jump or dash on the way they fly on without it, and as long as they still
# hold the button they're soon off again. Blue rock holds them up, and then it comes to them, as it does after a tap.
func _check_hook() -> void:
	for case: String in ["open", "air", "returned", "somebody", "shield", "slash", "dash", "rock", "blue rock", "lets go", "jumps", "dashes", "tap", "sent back"]:
		_pair(500, [Perk.HOOK])
		_wall(776)
		var one := _game.fighters[0]
		var other := _game.fighters[1]
		var seats := _game.controls.seats
		var aside := Vector2(900, AIR)
		var there := Vector2(640, Stage.FLOOR - 16)
		_put(1, aside)
		_throw(0, Vector2.RIGHT, 386.0)
		for tick: int in 2 if case == "air" else 40:
			_hold_up(1, aside)
			_ticks(1)
		_said.clear()
		match case:
			"returned": one.sword.by = 1 # A rival has sent it here.
			"rock": Stage.rock(_game.arena, Vector2(496, Stage.FLOOR - 160), Vector2(592, Stage.FLOOR), Arena.Ground.ROCK)
			"blue rock": Stage.rock(_game.arena, Vector2(496, Stage.FLOOR - 240), Vector2(512, Stage.FLOOR))
		if case in ["somebody", "shield", "slash", "dash"]:
			_put(1, there)
			_aim(1, Vector2.LEFT if case == "slash" else Vector2.UP)
			other.shielded = case == "shield"
		_hold(0, Controls.THROW)
		if case == "tap":
			_ticks(3)
			seats[0].button(Controls.THROW, false)
		var fastest := 0.0
		var flew := false
		var off := -1
		var from := 0.0
		for tick: int in 70:
			if case not in ["somebody", "shield", "slash", "dash"]:
				_hold_up(1, aside)
			var gap := there.x - one.pos.x
			if one.tow and off < 0 and gap < (110.0 if case == "slash" else 40.0 if case == "dash" else 160.0):
				off = tick
				from = one.pos.x
				match case:
					"slash": _press(1, Controls.ATTACK)
					"dash": _press(1, Controls.DODGE)
					"lets go": seats[0].button(Controls.THROW, false)
					"jumps": _press(0, Controls.JUMP)
					"dashes": _press(0, Controls.DODGE)
					"sent back":
						one.sword.send_back(Vector2.LEFT, 1, Vector2(-200, 0))
						one.sword.hot = true
			_ticks(1)
			if one.tow:
				fastest = maxf(fastest, one.velocity.length())
			flew = flew or one.flung
			if "fetch 0" in _said and case != "lets go":
				break
		var wanted: Array[String] = ["hook 0>-1", "fetch 0", "unhook 0>-1"]
		match case:
			"somebody": wanted = ["hook 0>-1", "ko 0>1 ram"]
			"shield": wanted = ["hook 0>-1", "burst 0>1 ram", "fetch 0", "unhook 0>-1"]
			"slash": wanted = ["hook 0>-1", "ko 1>0 slash", "unhook 0>-1"]
			"blue rock": wanted = ["hook 0>-1", "recall 0", "unhook 0>-1", "fetch 0"]
			"lets go", "sent back": wanted = ["hook 0>-1", "unhook 0>-1"]
			"jumps", "dashes": wanted = ["hook 0>-1", "unhook 0>-1", "hook 0>-1", "fetch 0", "unhook 0>-1"]
			"tap": wanted = ["recall 0", "fetch 0"]
		_said.assign(_said.filter(func(what: String) -> bool: return what.get_slice(" ", 0) in ["hook", "unhook", "recall", "fetch", "ko", "burst", "stomp"]))
		if case == "somebody":
			# With them the round is over, and what's left of the way is part of the break.
			_said.resize(2)
		elif case == "sent back":
			_said.resize(2)
		if _said != wanted:
			_fail("A hook, %s: %s, not %s" % [case, _said, wanted])
		if case in ["open", "air", "returned", "shield", "dash", "rock"] and (one.tow or not one.sword.in_hand() or absf(one.pos.x - 740.0) > 60.0 or fastest < 900.0 or one.velocity.length() > Fighter.SPEED + 60.0):
			_fail("A hook, %s: they end up at %d with %.0f px/s, after %.0f" % [case, one.pos.x, one.velocity.length(), fastest])
		if case == "rock" and _game.arena.ground.hits(Rect2(536, one.pos.y - 24, 16, 16)):
			_fail("A hook doesn't leave a hole in the rock it takes them through")
		if case == "blue rock" and one.pos.x > 496.0:
			_fail("Blue rock doesn't hold up whoever has a hook, they're at %d" % one.pos.x)
		if case == "lets go" and (not flew or one.pos.x < from + 80.0):
			_fail("Whoever lets go of a hook flies on, not from %d to %d" % [from, one.pos.x])
	# Nobody runs into their partner.
	_pair(14, [Perk.HOOK])
	var body := _game.fighters[0]
	body.hitch(body.sword)
	for side: int in [1, 0]:
		_game.fighters[1].side = side
		if body.reaches(_game.fighters[1]) != (side == 1):
			_fail("Somebody on a hook runs into %s" % ("their partner" if side == 0 else "nobody"))
	# With two swords out they get one at a time, and one that blows up does that while they're on their way to it.
	_pair(700, [Perk.HOOK, Perk.TWIN])
	_wall(800)
	for far: float in [510.0, 0.0]:
		_throw(0, Vector2.RIGHT, far)
		_ticks(40)
	_said.clear()
	_hold(0, Controls.THROW)
	_ticks(60)
	if _said != ["hook 0>-1", "fetch 0", "unhook 0>-1"] or not _game.fighters[0].sword.in_hand() or _game.fighters[0].other.in_hand():
		_fail("A hook with two swords out: %s" % [_said])
	_pair(700, [Perk.HOOK, Perk.BLAST])
	_wall(800)
	_throw(0, Vector2.RIGHT)
	while "stick 0" not in _said and _said.size() < 9:
		_ticks(1)
	_said.clear()
	_hold(0, Controls.THROW)
	_ticks(90)
	if _said.count("boom 0") != 1 or not _game.fighters[0].sword.in_hand() or _game.fighters[0].hp <= 0:
		_fail("A hook that blows up: %s" % [_said])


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
	for case: String in ["near", "shield", "far", "behind", "own"]:
		_pair(700, [Perk.BLAST])
		_wall(560)
		_game.fighters[1].shielded = case == "shield"
		var spot := Vector2(560 - 40, Stage.FLOOR - 16)
		_throw(0, Vector2.RIGHT, 270.0)
		for tick: int in 40:
			if "stick 0" not in _said:
				_ticks(1)
		if case == "behind":
			_put(1, Vector2(560 + 34, Stage.FLOOR - 16))
		elif case != "own":
			_put(1, spot - Vector2(90 if case == "far" else 0, 40))
		var flew := false
		for tick: int in 40:
			if case == "own":
				# Near enough to be thrown, but not to get to it.
				_hold_up(0, spot - Vector2(20, 64))
			_ticks(1)
			flew = flew or _game.fighters[0].flung
		if ("ko 0>1 blast" in _said) != (case == "near") or ("burst 0>1 blast" in _said) != (case == "shield"):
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


# Careful whom you cut: with BLAST they go off a moment later. Whoever is still there goes with them, but a person who needs a moment to
# understand that and then runs gets away. The round is over with the last cut, so after that it only throws people about.
func _check_last_blast() -> void:
	for case: String in ["stays", "runs", "duel"]:
		if case == "duel":
			_pair(60, [])
		else:
			_match(57, 4)
			while _game.phase != Series.Phase.PLAY:
				_ticks(1)
			_said.clear()
		_game.perks.give(1, Perk.BLAST)
		var spot := _game.fighters[1].center()
		_put(0, spot + Vector2(36, 0))
		_game.cut(_game.fighters[0].sword, _game.fighters[1], &"slash")
		var flew := false
		# The last cut of a round takes its time.
		for tick: int in 120 if case == "duel" else roundi((Series.CUT_FREEZE + Perks.FUSE_LAST) / STEP) + 6:
			var ran := maxf(0.0, tick - 18) * Fighter.SPEED * STEP if case == "runs" else 0.0
			if case != "duel":
				_hold_up(0, spot + Vector2(36 + ran, 0))
			_ticks(1)
			flew = flew or _game.fighters[0].flung
		if _said.count("boom 1") != 1 or ("ko 1>0 blast" in _said) != (case == "stays") or (case == "duel" and not flew):
			_fail("Somebody with BLAST is cut, and whoever did it %s: %s" % [case, _said])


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
	for kit: Array in [[], [Perk.PIERCE], [Perk.BOUNCE]]:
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
	for kit: Array in [[], [Perk.BLAST], [Perk.BLAST, Perk.HOOK]]:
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
		if Perk.BLAST not in kit or Perk.HOOK in kit:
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
	perks.give(1, Perk.GIANT)
	_game.cut(_game.fighters[0].sword, _game.fighters[1], &"slash")
	for tick: int in 400:
		_ticks(1)
		if _game.map == 2 and _game.phase == Series.Phase.PLAY:
			break
	if _game.map != 2 or _game.fighters[0].kit != [Perk.HOOK, Perk.BOUNCE, Perk.PIERCE]:
		_fail("Power-ups last into the next round: %s" % _names(_game.fighters[0].kit))
	if _game.fighters[1].kit != [Perk.GIANT]:
		_fail("Through a knockout as well, and nobody gets one for it: %s" % _names(_game.fighters[1].kit))


# There's one from the start, and the next comes five seconds after it's taken. Once somebody is out, nothing new comes, but what's up
# already can still be taken.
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
		_ticks(60)
		if perks.prize:
			_put(2, perks.prize.center())
			_ticks(1)
		if perks.prize or perks.kits[2].size() != 2:
			_fail("Seed %d: with somebody out, the prize that's up still goes to whoever touches it: %s" % [seed_key, perks.kits])
		perks._to_come = 1
		_ticks(400)
		if perks.prize:
			_fail("Seed %d: with somebody out another prize comes" % seed_key)
	# Everyone together can carry more than there are, so then there's a second of each.
	_match(108, 4)
	var dealt := {}
	for i: int in Perk.size():
		var perk := _game.perks._deal(null)
		if dealt.has(perk):
			_fail("%s comes twice before all have been there" % Perks.NAMES[perk])
		dealt[perk] = true
	_game.perks._deal(null)
	# If nobody takes one, all the others come before it's back.
	_match(108, 4)
	var left := _game.perks._deal(null)
	_game.perks.prize = Perks.Prize.new(Stage.MIDDLE, left)
	_game.perks._put_back()
	for i: int in Perk.size() - 1:
		if _game.perks._deal(null) == left:
			_fail("Nobody has taken %s, and after %d others it's there again" % [Perks.NAMES[left], i])


# Partners share whatever one of them gets to. Whoever is out by then has it once they're back.
func _check_partners() -> void:
	for out: bool in [false, true]:
		_match(57, 4, false)
		var perks := _game.perks
		if not _await_prize(200):
			_fail("No prize for two teams")
			return
		var perk := perks.prize.perk
		var partner := _game.fighters[2]
		if out:
			partner.hp = 0
		_said.clear()
		_put(0, perks.prize.center())
		_ticks(2)
		var said: Array[String] = ["perk 0 =%d" % perk]
		if not out:
			said.append("perk 2 =%d" % perk)
		_expect("Somebody whose partner is %s gets a power-up" % ("out" if out else "up"), said)
		if range(4).map(func(id: int) -> Array: return perks.kits[id]) != [[perk], [], [perk], []]:
			_fail("Partners don't share what one of them gets: %s" % perks.kits)


# It comes up where whoever has the fewest gets to it first, and of those whoever has won least. In teams that's one of the two.
func _check_behind() -> void:
	for poor: bool in [false, true]:
		_check_first(poor)
	_check_first(false, false)


func _check_first(poor: bool, solo := true) -> void:
	var sooner := 0
	var tries := 0
	for key: int in range(100, 112):
		_match(key, 4, solo)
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
		var first := _game.fighters.map(func(body: Fighter) -> Array: return [costs[ways.node_at(body.center())], body.side]).min() as Array
		tries += 1
		sooner += int(first[1] == 0)
	var who := ("has the fewest" if poor else "is behind") + ("" if solo else " in teams")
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
			var way := stage.way # What its card shows, unless it rolls.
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
			if effect in [Rules.World.SWING, Rules.World.FLIP] and stage.turn.way != way:
				_fail("Seed %d: prize %d turns the canyon the other way than its card says" % [key, i + 1])
			while stage.turn:
				_ticks(1)
			_check_room("Seed %d, after prize %d" % [key, i + 1])
			if not there and _game.fighters.any(func(body: Fighter) -> bool: return body.height != 0.0):
				_fail("Seed %d: it stands again, and somebody still has a height" % key)
	if seen.size() != 4:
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
	const FLIP := Rules.World.FLIP
	for case: Array in [[Rules.ALL_PERKS & ~Rules.CARDS[TILT], Series.Mode.SLAYER, [SWING, ROLL, FLIP]], [Rules.CARDS[ROLL], Series.Mode.SLAYER, [ROLL]],
			[Rules.CARDS[TILT], Series.Mode.SLAYER, [TILT]], [Rules.CARDS[FLIP], Series.Mode.SLAYER, [FLIP]],
			[Rules.ALL_PERKS, Series.Mode.PAY, [SWING, ROLL, FLIP]]]:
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
			for how: Array in [[true, false], [false, false], [false, true]]:
				var drawn := blades._sword(kit, id, how[0], how[1])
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
			other.velocity.y = minf(other.velocity.y, Fighter.TREAD * 0.5)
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


func _match(key: int, people: int, solo := true) -> void:
	var inputs := Controls.new()
	for id: int in people:
		inputs.seats[id].assign(id)
	var rules := Rules.new()
	rules.disarms = _disarms
	rules.worlds = 0
	rules.tilt = Rules.Tilt.NEVER
	rules.perks = Rules.SWORD_PERKS
	rules.solo = solo
	_game = Series.new(inputs, key, Series.Mode.LAST, rules)
	_said.clear()
	_game.event.connect(_note)


func _note(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
	match kind:
		&"throw", &"fetch", &"recall", &"ricochet", &"boom", &"stick":
			_said.append("%s %d" % [kind, actor])
		&"clash", &"parry", &"disarm", &"hook", &"unhook", &"stomp":
			_said.append("%s %d>%d" % [kind, actor, target])
		&"perk", &"unperk", &"omen":
			_said.append("%s %d =%d" % [kind, actor, value])
		&"ko", &"burst":
			_said.append("%s %d>%d %s" % [kind, actor, target, _game.how])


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
