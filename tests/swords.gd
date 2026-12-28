extends SceneTree

# The sword fight. Above all: two people who slash or throw at each other never both go down.

const Arena = preload("res://game/arena.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Eyes = preload("res://game/eyes.gd")
const Fighter = preload("res://game/fighter.gd")
const Rules = Arena.Rules
const Series = preload("res://game/series.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")

const STEP := 1.0 / 60
# How many ticks after the press a slash kills.
const LANDS := 2
# How many ticks after two swords have met somebody can do each of these again.
const FREE_AGAIN := {"runs": 2, "jumps": 2, "dashes": 2, "slashes": 9, "winds up for a throw": 9}
# How far two people who dash at each other get, with both dashes together.
const DASHED := 300.0

var _game: Series
# What has happened in the match so far, like "clash 0>1".
var _said: Array[String] = []
var _failed := false
# Whether a sword in the hand takes the first hit.
var _disarms := false
# How many slashes into nothing their battery is good for.
var _battery := 3
# How many seconds somebody's partner has to stand on them.
var _revive := 0


# Writes down what the match asks it, and answers however the check wants.
class Spy extends "res://game/perks.gd":
	var calls: Array[StringName] = []
	var saves := false
	var bounces := false

	func slash(_body: Fighter) -> void:
		calls.append(&"slash")

	func throw(_sword: Sword) -> void:
		calls.append(&"throw")

	func fly(_sword: Sword, _dt: float) -> void:
		calls.append(&"fly")

	func rock(sword: Sword, _at: Vector2, normal: Vector2) -> bool:
		calls.append(&"rock")
		if bounces:
			sword.velocity = sword.velocity.bounce(normal)
			sword.way = sword.velocity.normalized()
		return bounces

	func land(_sword: Sword) -> void:
		calls.append(&"land")

	func disarm(_body: Fighter, _sword: Sword, _by: Fighter) -> void:
		calls.append(&"disarm")

	func fetch(_body: Fighter, _sword: Sword) -> void:
		calls.append(&"fetch")

	func dash(_body: Fighter) -> void:
		calls.append(&"dash")

	func jump(_body: Fighter) -> void:
		calls.append(&"jump")

	func stomp(_body: Fighter, _rival: Fighter) -> void:
		calls.append(&"stomp")

	func punch(_body: Fighter, _rival: Fighter) -> void:
		calls.append(&"punch")

	func whistle(_body: Fighter) -> bool:
		calls.append(&"whistle")
		return true

	func called(_sword: Sword) -> void:
		calls.append(&"called")

	func struck(_body: Fighter, _by: Fighter, how: StringName, _sword: Sword = null) -> bool:
		calls.append(StringName("struck by " + how))
		return saves


func _initialize() -> void:
	_check_slashes_meet()
	_check_slash()
	_check_what_you_see()
	_check_free_again()
	_check_slash_help()
	_check_battery()
	_check_throw()
	_check_draw()
	_check_leap()
	_check_buried()
	_check_call()
	_check_call_cuts()
	_check_call_lost()
	_check_call_parried()
	_check_call_broken()
	_check_call_gold()
	_check_freeze()
	_check_last_moment()
	_check_slow_end()
	_check_slow_matches()
	_check_revive()
	_check_revive_on_ledges()
	_check_crawl()
	_check_crawl_lying()
	_check_revive_after_a_turn()
	_check_revived_by_computers()
	_check_shield()
	_check_comeback()
	_check_sent_back()
	_check_throws_meet()
	_check_fists()
	_check_boots()
	_check_aiming()
	_check_partners_head()
	_check_rock()
	_check_rockfall()
	_check_perks()
	_check_disarm()
	_check_loose()
	_check_firm()
	_check_last_duel()
	_check_watch()
	_check_ping()
	_check_ropes()
	_check_way_round()
	_check_gold()
	_check_gold_lost()
	_check_gold_thrown()
	_check_gold_matches()
	_check_eyes()
	_check_mercy()
	_check_timing()
	_check_heads()
	_check_company()
	_check_walled_in()
	_check_cave()
	_check_niche()
	_check_buttons()
	_game = null
	quit(int(_failed))


# However much later the other one starts, from either side, on foot, in the air and out of a dash.
func _check_slashes_meet() -> void:
	for way: String in ["standing", "jumping", "one jumping", "dashing"]:
		for apart: float in [30.0, 50.0, 70.0, 90.0]:
			for first: int in 2:
				for late: int in 11:
					_pair(apart + (DASHED if way == "dashing" else 0.0))
					var told := "%s, %d px apart, P%d %d ticks before the other" % [way, apart, first + 1, late]
					var start := 0
					if way == "dashing":
						_press(0, Controls.DODGE)
						_press(1, Controls.DODGE)
						start = 10
					elif way != "standing":
						_hold(first, Controls.JUMP)
						if way == "jumping":
							_hold(1 - first, Controls.JUMP)
						start = 6
					for tick: int in start + late + 24:
						if tick == start:
							_slash_at(first)
						if tick == start + late:
							_slash_at(1 - first)
						_ticks(1)
					var clashes := _said.count("clash 0>1")
					if _dead() == 2:
						_fail("Slashing at each other, %s: both are dead. %s" % [told, _said])
					elif clashes > 1:
						_fail("Slashing at each other, %s: they clash %d times" % [told, clashes])
					elif clashes and _dead():
						_fail("Slashing at each other, %s: they clash and somebody dies. %s" % [told, _said])
					elif way == "standing" and late <= LANDS + 3 and not clashes:
						_fail("Slashing at each other, %s: there's no clash. %s" % [told, _said])
					elif clashes and way == "standing" and _apart() < apart + 40:
						_fail("Slashing at each other, %s: the clash leaves them %d px apart" % [told, _apart()])


func _check_slash() -> void:
	_pair(50)
	_slash_at(0)
	_ticks(LANDS)
	_expect("A slash before it lands", ["slash 0"])
	_ticks(6)
	_expect("A slash", ["slash 0", "ko 0>1 slash"])

	_pair(50)
	_slash_at(0)
	_game.controls.seats[1].aim = Vector2.RIGHT
	_press(1, Controls.ATTACK)
	_ticks(12)
	_expect("A slash at someone who slashes the other way", ["slash 0", "slash 1", "ko 0>1 slash"])

	# It stops a sword only where it goes itself.
	for off: float in [-1.35, -1.1, 1.1, 1.35]:
		_pair(50)
		_game.controls.seats[1].assign(Controls.WASD)
		_slash_at(0)
		_slash_beside(1, off)
		_ticks(12)
		_expect("A slash at someone who slashes %.2f beside it" % off,
			["slash 0", "slash 1", "clash 0>1" if absf(off) < 1.2 else "ko 0>1 slash"])
		var stopped := 0
		for late: int in 28:
			_pair(260)
			_game.controls.seats[1].assign(Controls.WASD)
			_throw_at(0)
			for tick: int in 40:
				if tick == late:
					_slash_beside(1, off, _game.fighters[0].sword.pos)
				_ticks(1)
			stopped += int("parry 1>0" in _said)
		if (stopped > 4) != (absf(off) < 1.2):
			_fail("Slashing %.2f beside a flying sword stops it on %d different ticks" % [off, stopped])

	_pair(50)
	_game.controls.seats[0].aim = Vector2.LEFT
	_press(0, Controls.ATTACK)
	_ticks(12)
	_expect("A slash away from someone", ["slash 0"])

	_pair(60)
	Stage.rock(_game.arena, Vector2(632, Stage.FLOOR - 64), Vector2(648, Stage.FLOOR))
	_slash_at(0)
	_ticks(12)
	_expect("A slash at a wall with someone behind it", ["slash 0"])

	_pair(200)
	_slash_at(0)
	_ticks(3)
	_press(0, Controls.ATTACK)
	_ticks(12)
	_expect("A second slash that's pressed too early", ["slash 0"])
	_ticks(8)
	_expect("A second slash that's pressed too early, later on", ["slash 0", "slash 0"])


# Everybody looks taller than the box they stand in, and what you see is what counts: a slash gets their head and their feet too,
# and a thrown sword gets them by the head. Behind a rock that's lower than that nobody's safe.
func _check_what_you_see() -> void:
	for off: Vector2 in [Vector2(54, 0), Vector2(0, -76), Vector2(0, 76), Vector2(68, 0), Vector2(0, -90), Vector2(0, 90)]:
		_pair(300)
		var from := _game.fighters[0].center() + Vector2(0, -200)
		for tick: int in 12:
			_keep(0, from)
			_keep(1, from + off)
			if not tick:
				_slash_at(0)
			_ticks(1)
		if (_game.fighters[1].hp <= 0) != (off in [Vector2(54, 0), Vector2(0, -76), Vector2(0, 76)]):
			_fail("A slash at somebody %v away %s" % [off, "gets them" if _game.fighters[1].hp <= 0 else "doesn't get there"])
	for high: float in [24.0, 40.0]:
		_pair(54)
		Stage.rock(_game.arena, Vector2(632, Stage.FLOOR - high), Vector2(648, Stage.FLOOR))
		_slash_at(0)
		_ticks(12)
		var said: Array[String] = ["slash 0"]
		if high < 32:
			said.append("ko 0>1 slash")
		_expect("A slash over %d px of rock" % high, said)
	for high: float in [-34.0, -12.0, 36.0, 58.0]:
		_pair(300)
		var at := _game.fighters[1].center() + Vector2(0, -200)
		var sword := _game.fighters[0].sword
		sword.fly(at + Vector2(-70, -high), Vector2.RIGHT)
		sword.set_out(sword.launch_at(Vector2(70, 0), Sword.SPEED))
		for tick: int in 10:
			_keep(1, at)
			_ticks(1)
		if (_game.fighters[1].hp <= 0) != (high > -20 and high < 50):
			_fail("A sword that flies by %d px over somebody's middle %s" % [high, "gets them" if _game.fighters[1].hp <= 0 else "misses"])


# In the air at this place, whatever they fall or step.
func _keep(id: int, at: Vector2) -> void:
	var body := _game.fighters[id]
	body.center_on(at)
	body.ground = null
	body.velocity = Vector2.ZERO


# Two blades that meet hold on to each other for two ticks and no longer. As soon as they're apart both can run, jump and dash, and
# soon after that they can slash and throw again. Nobody should ever stand there pressing buttons that do nothing.
func _check_free_again() -> void:
	for act: String in FREE_AGAIN:
		_pair(50)
		var body := _game.fighters[0]
		_slash_at(0)
		_slash_at(1)
		_ticks(LANDS + 1)
		_expect("Slashing at each other at once", ["slash 0", "slash 1", "clash 0>1"])
		_said.clear()
		var after := 0
		for tick: int in 30:
			match act:
				"runs":
					_hold(0, Controls.RIGHT)
				"jumps":
					_press(0, Controls.JUMP)
				"dashes":
					_press(0, Controls.DODGE)
				"slashes":
					_slash_at(0)
				"winds up for a throw":
					_throw_at(0)
			_ticks(1)
			if act == "runs" and body.velocity.x > 0.0 or act == "jumps" and body.velocity.y < -300.0 or act == "dashes" and body.dash > 0.0 \
					or act == "slashes" and "slash 0" in _said or act == "winds up for a throw" and body.drawn > 0.0:
				after = tick + 1
				break
		if not after or after > FREE_AGAIN[act]:
			_fail("After two swords have met it takes %d ticks until somebody %s again, not %d" % [after, act, FREE_AGAIN[act]])


# From a gamepad it turns to somebody right beside them if it would go past, even if they're a step too far away. But not all the
# way round, not through rock, and not away from a sword that's flying at them. A mouse is good enough without that.
func _check_slash_help() -> void:
	for apart: float in [50.0, 78.0]:
		for off: float in [-2.0, -1.4, 1.4, 2.0]:
			_pair(apart)
			_slash_beside(0, off)
			_ticks(12)
			_expect("A slash %.1f beside somebody %d px away" % [off, apart], ["slash 0", "ko 0>1 slash"])
	for why: String in ["with a mouse", "with rock in between", "who's behind them", "who's in its way as it is"]:
		_pair(50)
		var off := 3.0 if why == "who's behind them" else 1.0 if why == "who's in its way as it is" else 2.0
		if why == "with a mouse":
			_game.controls.seats[0].assign(Controls.WASD)
		if why == "with rock in between":
			Stage.rock(_game.arena, Vector2(632, Stage.FLOOR - 64), Vector2(648, Stage.FLOOR))
		_slash_beside(0, off)
		var way := _game.controls.seats[0].aim
		_ticks(1)
		if _game.fighters[0].swing.distance_to(way) > 0.01:
			_fail("A slash %.1f beside somebody %s turns from %v to %v" % [off, why, way, _game.fighters[0].swing])

	_pair(50)
	var body := _game.fighters[0]
	_game.fighters[1].sword.fly(body.center() + Vector2(-130, 0), Vector2.RIGHT, 0.0)
	_slash_beside(0, 2.1)
	_ticks(12)
	if body.hp <= 0 or "clash 0>1" not in _said:
		_fail("With somebody beside them a slash doesn't meet the sword that's flying at them: %s" % [_said])


# Every slash into nothing uses up some of a sword's battery, and once that's empty there's no beam for a second: not to slash with,
# not to throw and not to stop anybody. Up to then it cuts as far as ever. However often they press meanwhile, it's back just as
# soon, and shortly before that a press counts for the next slash.
func _check_battery() -> void:
	var goes := {0: [6, 0], 1: [2, 2], 3: [3, 1], 5: [5, 1]}
	for most: int in goes:
		_battery = most
		_pair(300)
		_hammer(100)
		var counted := [_said.count("slash 0"), _said.count("snuff 0")]
		if counted != goes[most]:
			_fail("Hammering at nothing for 100 ticks with a battery for %d: %s" % [most, _said])
	_battery = 3

	# It only takes a slash that gets to nothing at all.
	for what: String in ["nothing", "dirt", "bedrock", "a slash", "a flying sword", "somebody just near enough"]:
		_pair({"a slash": 50.0, "somebody just near enough": 57.0}.get(what, 300.0))
		_waste(2)
		var body := _game.fighters[0]
		var at := snappedf(body.pos.x, 8)
		match what:
			"dirt", "bedrock":
				Stage.rock(_game.arena, Vector2(at + 24, Stage.FLOOR - 64), Vector2(at + 88, Stage.FLOOR),
						Arena.Ground.DIRT if what == "dirt" else Arena.Ground.BEDROCK)
			"a slash": _slash_at(1)
			"a flying sword": _game.fighters[1].sword.fly(body.center() + Vector2(130, 0), Vector2.LEFT, 0.0)
		if body.sword.beam > 0.0:
			_fail("After two slashes into nothing there's one left, not %.2f of the battery" % body.sword.beam)
		_slash_at(0)
		_ticks(20)
		var met := {"nothing": "snuff 0", "dirt": "dig 0 =20", "bedrock": "slash 0", "a slash": "clash 0>1", "a flying sword": "parry 0>1",
				"somebody just near enough": "ko 0>1 slash"}
		if met[what] not in _said or ("snuff 0" in _said) != (what == "nothing"):
			_fail("The last slash of a battery, and it gets to %s: %s" % [what, _said])

	# Half a second at rest makes up for one of them, so it takes three in a hurry.
	for wait: int in [36, 42]:
		_pair(300)
		_hammer(160, wait)
		if ("snuff 0" in _said) != (wait == 36):
			_fail("A slash into nothing every %d ticks: %s" % [wait, _said])
	_pair(300)
	_waste(2)
	_ticks(60)
	if _game.fighters[0].sword.beam < 1.0:
		_fail("A second after two slashes into nothing the battery is full again, not at %.2f" % _game.fighters[0].sword.beam)

	for presses: Array in [[], [5, 25], [5, 25, 40]]:
		_pair(300)
		_waste(3)
		_said.clear()
		for tick: int in 70:
			if tick in presses:
				_slash_at(0)
			_ticks(1)
			if _said:
				if absi(tick - 49) > 1 or (_said[0] == "slash 0") != (40 in presses):
					_fail("Their beam is back after %d ticks, with Slash pressed on %s: %s" % [tick, presses, _said])
				break

	_pair(120)
	_waste(3)
	_game.fighters[1].center_on(_game.fighters[0].center() + Vector2(50, 0))
	_said.clear()
	_slash_at(1)
	_ticks(1)
	_slash_at(0)
	_ticks(12)
	_expect("A slash at somebody whose beam is out", ["slash 1", "ko 1>0 slash"])

	_pair(300)
	_waste(3)
	_said.clear()
	_throw_at(0)
	_ticks(8)
	_hold(0, Controls.THROW)
	_ticks(roundi(Sword.OUT_TIME / STEP))
	_expect("Throw while their beam is out", ["relight 0"])
	_release(0, Controls.THROW)
	_ticks(1)
	_expect("Throw, held until their beam is back", ["relight 0", "throw 0"])


# It flies straight, gets whoever it hits, sticks where it lands, and only its owner can have it back.
func _check_throw() -> void:
	_pair(240)
	_throw_at(0)
	_ticks(26)
	_expect("A throw", ["throw 0", "ko 0>1 sword"])

	_pair(600)
	var stage := _game.arena
	Stage.rock(stage, Vector2(800, Stage.FLOOR - 96), Vector2(816, Stage.FLOOR))
	var body := _game.fighters[0]
	var rival := _game.fighters[1]
	var sword := body.sword
	_throw_far(0, 470.0)
	_ticks(48)
	_expect("A throw at a wall", ["throw 0", "stick 0 =1"])
	if sword.state != Sword.State.STUCK or absf(stage.delta(sword.point(), Vector2(800, sword.pos.y)).x) > 16:
		_fail("A sword thrown at a wall ends up at %s, in state %d" % [sword.pos, sword.state])
	rival.center_on(sword.pos - Vector2(8, 0))
	_ticks(20)
	_press(0, Controls.THROW)
	_ticks(1)
	_expect("Someone else at a stuck sword, then a call for it", ["throw 0", "stick 0 =1", "whistle 0 =1"])
	rival.center_on(Vector2(1100, body.center().y))
	body.center_on(sword.pos - Vector2(8, 0))
	_ticks(2)
	_expect("Its owner at a stuck sword", ["throw 0", "stick 0 =1", "whistle 0 =1", "fetch 0"])
	if not sword.in_hand():
		_fail("A sword that has been fetched isn't in the hand")


# The arm goes back first and stays there for as long as the button is held. A slash or a dash calls it off.
func _check_draw() -> void:
	_pair(600)
	_aim(0)
	_hold(0, Controls.THROW)
	_ticks(30)
	_expect("Holding Throw", [])
	_game.controls.seats[0].button(Controls.THROW, false)
	_ticks(1)
	_expect("Letting go of Throw", ["throw 0"])
	for bit: int in [Controls.ATTACK, Controls.DODGE]:
		_pair(600)
		_aim(0)
		_hold(0, Controls.THROW)
		_ticks(10)
		_press(0, bit)
		_ticks(2)
		_game.controls.seats[0].button(Controls.THROW, false)
		_ticks(20)
		var said: Array[String] = []
		if bit == Controls.ATTACK:
			said.append("slash 0")
		_expect("Letting go of Throw after a %s" % ("slash" if said else "dash"), said)


# From close by it jumps into its owner's hand, but not through rock.
func _check_leap() -> void:
	for walled: bool in [false, true]:
		_pair(600)
		var body := _game.fighters[0]
		if walled:
			Stage.rock(_game.arena, body.pos + Vector2(12, -96), body.pos + Vector2(28, 0))
		body.sword.drop(body.pos + Vector2(40, -40))
		_ticks(40)
		if ("fetch 0" in _said) == walled:
			_fail("A sword 40 px away, %s: %s" % ["behind a wall" if walled else "with nothing in between", _said])


# With its handle in the rock it's whatever sticks out that jumps.
func _check_buried() -> void:
	_pair(600)
	var body := _game.fighters[0]
	Stage.rock(_game.arena, body.pos + Vector2(12, -96), body.pos + Vector2(36, -56))
	Stage.rock(_game.arena, body.pos + Vector2(36, -96), body.pos + Vector2(52, 0))
	body.sword._stand(body.pos + Vector2(30, -46), Vector2.DOWN, 0.0)
	_ticks(40)
	if "fetch 0" not in _said:
		_fail("A sword beside them with its handle in the rock: %s, at %s" % [_said, body.sword.pos])


# Holding Throw brings back whatever they've thrown, through rock and all, until its handle is in their palm. A tap doesn't, and
# whoever holds on after that doesn't throw it again.
func _check_call() -> void:
	for walled: bool in [false, true]:
		var body := _stuck()
		if walled:
			Stage.rock(_game.arena, Vector2(560, Stage.FLOOR - 96), Vector2(576, Stage.FLOOR))
		_press(0, Controls.THROW)
		_ticks(20)
		_expect("A tap of Throw while their sword is away", ["whistle 0 =1"])
		if body.sword.state != Sword.State.STUCK or body.calling:
			_fail("After a tap of Throw their sword is in state %d" % body.sword.state)
		_said.clear()
		_hold(0, Controls.THROW)
		var left := 0.0
		var ticks := 0
		while not body.sword.in_hand() and ticks < 60:
			left = _game.arena.delta(body.center(), body.sword.pos - body.sword.way * body.sword.length * 0.5).length()
			_ticks(1)
			ticks += 1
		_expect("Holding Throw%s" % (" with rock in between" if walled else ""), ["whistle 0 =1", "recall 0", "fetch 0 home"])
		if ticks > 40 or left <= Sword.PALM or left > Sword.PALM + 20.0:
			_fail("A sword they call is there after %d ticks, and a tick earlier its handle was %.0f px from them" % [ticks, left])
		_ticks(20)
		_release(0, Controls.THROW)
		_ticks(20)
		if not body.sword.in_hand() or body.drawn or "throw 0" in _said:
			_fail("Holding on after they've caught it throws it again: %s" % [_said])
		_press(0, Controls.THROW)
		_ticks(10)
		if "throw 0" not in _said:
			_fail("After they've called it back they can't throw it: %s" % [_said])


# It cuts whoever is in its way, like a throw, and flies on. Letting go doesn't stop it any more.
func _check_call_cuts() -> void:
	for disarms: bool in [false, true]:
		var body := _stuck(disarms)
		_game.fighters[1].center_on(Vector2(560, body.center().y))
		_hold(0, Controls.THROW)
		for tick: int in 90:
			if "recall 0" in _said:
				_release(0, Controls.THROW)
			_ticks(1)
		var told := _said.filter(func(line: String) -> bool: return not line.begins_with("stick"))
		var wanted := ["whistle 0 =1", "recall 0", "disarm 0>1" if disarms else "ko 0>1 sword", "fetch 0 home"]
		if told != wanted:
			_fail("Somebody in the way of a sword that's called: %s, not %s" % [told, wanted])


# One that somebody has knocked out of their hand doesn't come. That they have to fetch.
func _check_call_lost() -> void:
	_pair(600)
	var body := _game.fighters[0]
	_game._lose_sword(body, _game.fighters[1], Vector2.LEFT)
	_ticks(90)
	_said.clear()
	_hold(0, Controls.THROW)
	_ticks(40)
	_expect("Holding Throw for a sword that was knocked away", ["whistle 0 =0"])
	if body.sword.state != Sword.State.STUCK or body.calling:
		_fail("Holding Throw moves a sword that was knocked away: it's in state %d" % body.sword.state)


# Whoever is in its way can send it back where it came from.
func _check_call_parried() -> void:
	var good := 0
	for late: int in 24:
		var body := _stuck()
		_game.fighters[1].center_on(Vector2(560, body.center().y))
		_game.controls.seats[1].aim = Vector2.RIGHT
		_hold(0, Controls.THROW)
		for tick: int in 90:
			if tick == late:
				_press(1, Controls.ATTACK)
			if "recall 0" in _said:
				_release(0, Controls.THROW)
			_ticks(1)
		if "parry 1>0" in _said:
			good += 1
			if _dead() or body.sword.state != Sword.State.STUCK:
				_fail("A called sword that's sent back by a slash %d ticks after the press: %s" % [late, _said])
		elif "ko 0>1 sword" not in _said:
			_fail("A slash %d ticks after they call it neither sends it back nor dies: %s" % [late, _said])
	print("Ticks on which a slash sends a called sword back: %d" % good)
	if good < 5 or good > 16:
		_fail("A called sword can be sent back on %d different ticks" % good)


# Whoever is knocked down loses their hold on it, and if they still hold Throw once they're up it sets out again. Without them
# it's gone.
func _check_call_broken() -> void:
	var body := _stuck()
	_hold(0, Controls.THROW)
	_ticks(16)
	_game.knock_down(body, _game.fighters[1], Vector2.RIGHT, &"punch")
	_ticks(10)
	if body.sword.hot or body.sword.called or body.sword.in_hand() or body.calling:
		_fail("Somebody who's knocked down still calls their sword: %s" % [_said])
	_ticks(90)
	if _said.count("recall 0") != 2 or not body.sword.in_hand():
		_fail("Still holding Throw once they're up again: %s" % [_said])

	body = _stuck()
	_game.fighters[1].center_on(body.center() - Vector2(40, 0))
	_hold(0, Controls.THROW)
	_ticks(12)
	_slash_at(1)
	_ticks(12)
	if _dead() != 1 or body.sword in _game.swords:
		_fail("The sword of somebody who dies while they call it: %s" % [_said])


# The golden sword comes to nobody who calls it. Whoever takes it while their own is on its way drops that.
func _check_call_gold() -> void:
	var gold := _gold(400.0, 0.0)
	var body := _game.fighters[0]
	_ticks(60)
	# Away from their own, which stands where the golden one was.
	body.center_on(body.center() + Vector2(120, 0))
	Stage.rock(_game.arena, Vector2(704, Stage.FLOOR - 96), Vector2(720, Stage.FLOOR))
	_throw_at(0)
	_ticks(40)
	_said.clear()
	_hold(0, Controls.THROW)
	_ticks(60)
	_expect("Holding Throw for the golden sword", ["whistle 0 =0"])
	if gold.state != Sword.State.STUCK:
		_fail("The golden sword comes to whoever calls it: it's in state %d" % gold.state)

	gold = _gold(600.0, -60.0)
	Stage.rock(_game.arena, Vector2(800, Stage.FLOOR - 96), Vector2(832, Stage.FLOOR))
	body = _game.fighters[0]
	_throw_at(0)
	_ticks(48)
	_hold(0, Controls.THROW)
	_ticks(14)
	if not body.sword.called:
		_fail("Their own sword doesn't come while the golden one stands there: %s" % [_said])
	body.center_on(gold.pos)
	_ticks(60)
	if body.sword != gold or body.own.called or body.own.hot:
		_fail("They take the golden sword while their own is on its way: %s" % [_said])

	# The line of light that pulls at their own sword is gone as soon as they have the golden one, even if it had only begun.
	gold = _gold(600.0, -60.0)
	Stage.rock(_game.arena, Vector2(800, Stage.FLOOR - 96), Vector2(832, Stage.FLOOR))
	body = _game.fighters[0]
	_throw_at(0)
	_ticks(48)
	_hold(0, Controls.THROW)
	_ticks(4)
	if body.own.tug <= 0.0 or body.own.called:
		_fail("After four ticks of holding Throw their sword is pulled by %.2f: %s" % [body.own.tug, _said])
	body.center_on(gold.pos)
	_ticks(2)
	if body.sword != gold or body.own.tug > 0.0:
		_fail("They take the golden sword while they pull at their own, and that's still pulled by %.2f: %s" % [body.own.tug, _said])


# The first of two people 600 px apart has thrown their sword at the other one, and it's stuck in a wall in between.
func _stuck(disarms := false) -> Fighter:
	_disarms = disarms
	_pair(600)
	_disarms = false
	Stage.rock(_game.arena, Vector2(800, Stage.FLOOR - 96), Vector2(832, Stage.FLOOR))
	_throw_far(0, 470.0)
	_ticks(48)
	var body := _game.fighters[0]
	if body.sword.state != Sword.State.STUCK:
		_fail("Their sword isn't stuck in the wall, it's in state %d" % body.sword.state)
	_said.clear()
	return body


# Everything stands still for a moment when somebody is cut, and what they press meanwhile still counts.
func _check_freeze() -> void:
	_pair(50)
	var body := _game.fighters[0]
	_slash_at(0)
	for tick: int in 12:
		_ticks(1)
		if _dead():
			break
	if not is_equal_approx(_game.freeze, Series.CUT_FREEZE - Series.LAST_MOMENT):
		_fail("A cut stops everything for another %.2f s" % _game.freeze)
	var at := body.pos
	_ticks(1)
	_press(0, Controls.JUMP)
	_ticks(2)
	if body.pos != at:
		_fail("Someone moves %s while everything stands still" % (body.pos - at))
	_ticks(6)
	if body.velocity.y * body.down >= 0:
		_fail("A jump pressed while everything stands still never comes")


# A slash that gets to somebody makes everything stand still first, and only then does it take their sword or their life. If they
# slash back in that moment, it's still a clash, unless their own sword has only just come to rest or has gone.
func _check_last_moment() -> void:
	_check_slashing_back()
	var hold := roundi(Series.LAST_MOMENT / STEP)
	for why: String in ["has only just slashed", "has no sword", "loses it to somebody else just then"]:
		_disarms = true
		_pair(50)
		var rival := _game.fighters[1]
		if why == "has only just slashed":
			_game.controls.seats[1].aim = Vector2.RIGHT
			_press(1, Controls.ATTACK)
			_ticks(8)
		elif why == "has no sword":
			rival.sword.drop(Vector2(900, Stage.FLOOR - 40))
		_said.clear()
		_slash_at(0)
		_ticks(LANDS + 1)
		if why == "loses it to somebody else just then":
			rival.sword.drop(Vector2(900, Stage.FLOOR - 40))
		_slash_at(1)
		_ticks(hold)
		var said: Array[String] = ["slash 0"]
		if why == "has only just slashed":
			said.append("disarm 0>1")
		elif why == "has no sword":
			said.append("ko 0>1 slash")
		_expect("Pressing Slash when a slash gets to somebody who %s" % why, said)

	# That's part of how long it stands still anyway, and there's nothing to wait for if they can't be hurt.
	for long: float in [0.0, Series.DISARM_FREEZE, Series.CUT_FREEZE]:
		_disarms = long == Series.DISARM_FREEZE
		_pair(50)
		_game.fighters[1].protection = 1.0 if long == 0.0 else 0.0
		_slash_at(0)
		var still := 0
		for tick: int in 30:
			_ticks(1)
			still += int(_game.freeze > 0.0001)
		if still != roundi(long / STEP):
			_fail("A slash stops everything for %d ticks, not for %.2f s: %s" % [still, long, _said])
	_disarms = false


# On every tick of this moment somebody can still slash back, and on none after it.
func _check_slashing_back() -> void:
	var hold := roundi(Series.LAST_MOMENT / STEP)
	for disarms: bool in [true, false]:
		var worst := "disarm 0>1" if disarms else "ko 0>1 slash"
		for late: int in hold + 1:
			_disarms = disarms
			_pair(50)
			_slash_at(0)
			_ticks(LANDS + 1)
			if not _game.holds():
				_fail("A slash gets to somebody and nothing stands still")
			_ticks(late)
			var so_far: Array[String] = ["slash 0"]
			if late == hold:
				so_far.append(worst)
			_expect("A slash that got to somebody %d ticks ago" % late, so_far)
			_slash_at(1)
			_ticks(24)
			if late == hold:
				if "clash 0>1" in _said:
					_fail("Slashing back %d ticks after a slash has got to them is still a clash: %s" % [late, _said])
				continue
			_expect("Slashing back %d ticks after a slash has got to them" % late, ["slash 0", "slash 1", "clash 0>1"])
			if _dead() or not _game.fighters[1].sword.in_hand():
				_fail("Slashing back %d ticks after a slash has got to them is a clash, but it still costs them something" % late)


# The cut that decides a round goes by in slow motion and from close by, with whoever it got in the picture. The next round is on no
# later for it, and by the time the score opens everything is as it was before. Nobody can skip it with a press they meant for the fight.
func _check_slow_end() -> void:
	for how: String in ["a slash", "a throw from far away", "the last slash of a match", "a slash with the camera at rest", "a slash with everything kept still"]:
		_pair(440 if "far away" in how else 50)
		_game._framing = null if "at rest" in how else Series.Framing.new(_game.arena, _game.fighters, _game.controls)
		_game.rules.still = "kept still" in how
		if "match" in how:
			_game.scores[0] = _game.to_win - 1
		if "far away" in how:
			_throw_far(0)
		else:
			_slash_at(0)
		for tick: int in 120:
			if _dead():
				break
			_ticks(1)
		var long := Series.SLOW_FINAL if "match" in how else Series.SLOW
		if not is_equal_approx(_game.slow_left(), _game.freeze + long):
			_fail("After %s it's slow for %.2f s, and %.2f s of that it stands still" % [how, _game.slow_left(), _game.freeze])
		var plain := _game.arena.view.get_scale().x
		var closest := plain
		var last := Series.SLOWEST
		var took := 0
		while _game.phase not in [Series.Phase.PLAY, Series.Phase.DONE] and took < 300:
			_game.advance_result()
			_ticks(1)
			took += 1
			if _game.phase != Series.Phase.RESULT:
				continue
			var pace := _game.pace()
			var zoom := _game.arena.view.get_scale().x
			closest = maxf(closest, zoom)
			if _game.freeze > 0.0001:
				if pace:
					_fail("After %s everything stands still, but its pace is %.2f" % [how, pace])
				continue
			if pace < last - 0.001 or pace > last + 0.12:
				_fail("After %s the pace jumps from %.2f to %.2f" % [how, last, pace])
			last = pace
			if _game.clock < Series.RESULT_GUARD - 0.001:
				if _game.slow_left() <= 0.0:
					_fail("After %s it's over %.2f s too early" % [how, Series.RESULT_GUARD - _game.clock])
			elif pace < 1.0 or _game.slow_left() > 0.001 or _game.closeness() > 0.001 or not is_equal_approx(zoom, plain):
				_fail("After %s the score opens at a pace of %.2f and %.2f times as close" % [how, pace, zoom / plain])
		var gets := Series.CLOSER_FINAL if "match" in how else 1.0 if "at rest" in how or "kept still" in how else Series.CLOSER
		if absf(closest / plain - gets) > 0.01:
			_fail("After %s the camera gets %.2f times as close, not %.2f" % [how, closest / plain, gets])
		if "match" not in how and took * STEP > 2.42:
			_fail("After %s the next round is on %.2f s later" % [how, took * STEP])

	for how: String in ["a cut that decides nothing", "a round that nobody was cut for"]:
		_pair(50, Series.Mode.SLAYER if "nothing" in how else Series.Mode.LAST)
		if "nothing" in how:
			_slash_at(0)
		else:
			_game.fighters[1].strike(Vector2.UP)
		for tick: int in 40:
			_ticks(1)
			if _game.slow_left() > 0.0 or _game.closeness() > 0.0 or (_game.freeze <= 0.0001 and _game.pace() < 1.0):
				_fail("After %s everything is slow for %.2f s" % [how, _game.slow_left()])
				break
		if not _dead():
			_fail("Nobody is down after %s" % how)


# On maps of the game's own, standing or lying, whoever was cut last is in the picture while it's close, wherever they were and whoever
# did it. While the canyon stands nothing above or below it comes into the picture.
func _check_slow_matches() -> void:
	for lies: bool in [false, true]:
		var seen := 0
		for key: int in [340, 341, 342]:
			var brains := _company(key, Rules.Skill.CRACKED, Series.Mode.LAST, lies)
			var out: Fighter
			var plain := 1.0
			for tick: int in 1500:
				_think(_game.fighters, brains)
				_ticks(1)
				var stage := _game.arena
				if _game.phase != Series.Phase.RESULT:
					out = null
					plain = stage.view.get_scale().x
					continue
				if not out and _game._felled:
					out = _game._felled[-1]
					seen += 1
				if out and _game.closeness() > 0.999:
					var at := stage.on_screen(_game._framing._shows(stage, out))
					if not Rect2(Vector2.ZERO, Arena.SCREEN).grow(-60).has_point(at):
						_fail("Seed %d, %s: whoever was cut last shows at %v" % [key, "lying" if lies else "standing", at])
				if not stage.lies and ((stage.view * Vector2(0, Arena.TOP)).y > 0.5 or (stage.view * Vector2(0, stage.bottom)).y < Arena.SCREEN.y - 0.5):
					_fail("Seed %d: the picture shows more than the map from top to bottom: %s" % [key, stage.view])
				if _game.clock >= Series.RESULT_GUARD and not is_equal_approx(stage.view.get_scale().x, plain):
					_fail("Seed %d: the score opens %.2f times as close" % [key, stage.view.get_scale().x / plain])
		if seen < 6:
			_fail("Only %d rounds %s ended with a cut" % [seen, "lying" if lies else "standing"])

# In teams somebody who's cut lies there until their partner has stood on them for long enough, all in all. The round is over once both
# of them are down.
func _check_revive() -> void:
	for needs: int in [0, 1, 2]:
		_revive = needs
		_teams()
		_slash_at(0)
		_ticks(20)
		var out := _game.fighters[1]
		var there := out.center()
		var stood := 0
		# Up to them, away in the middle of it, and back again.
		for part: Array in [[Vector2(50, 0), 90], [Vector2(-36, 0), needs * 30], [Vector2(48, 0), 90], [Vector2(12, 0), 200]]:
			var near: bool = absf(part[0].x) <= Series.BESIDE.x
			_game.fighters[3].center_on(there + part[0])
			for tick: int in part[1]:
				if _game.fighters[1].hp > 0:
					break
				_ticks(1)
				stood += int(near)
		var back := _game.fighters[1]
		if not needs:
			if back.hp > 0 or _game.waits(back) or _game.phase != Series.Phase.PLAY:
				_fail("Somebody who's cut can be brought back, though nobody asked for that")
			continue
		if back.hp <= 0 or absi(stood - needs * 60) > 1:
			_fail("Somebody's partner has to stand on them for %d s, not for %.2f" % [needs, stood * STEP])
		if not (back.center() - there).abs().is_equal_approx(Vector2(Series.ASIDE, 0)) or _game.fighters[3].center().distance_to(back.center()) < Series.ASIDE or back.entry <= 0.0 or not back.sword.in_hand():
			_fail("They get up %s from where they lay, safe for %.1f s" % [back.center() - there, back.entry])
		if _game.swords != _game.fighters.map(func(body: Fighter) -> Sword: return body.sword) and _game.swords.size() != 4:
			_fail("Everybody has one sword afterwards, not %d in all" % _game.swords.size())

	_revive = 1
	_teams()
	_slash_at(0)
	_ticks(20)
	_game.fighters[3].strike(Vector2.UP)
	_ticks(1)
	if _game.phase != Series.Phase.RESULT or _game.round_winner != 0:
		_fail("Both of a side are down, and the round goes on")

	# A lift takes them along.
	_teams()
	var lift := Arena.Platform.new(Stage.MIDDLE.x + 180, Stage.FLOOR - 60, 120, Arena.Kind.LIFT)
	_game.arena.platforms.append(lift)
	var rider := _game.fighters[1]
	rider.center_on(lift.pos - Vector2(0, Fighter.HALF_HEIGHT))
	_game.cut(_game.fighters[0].sword, rider, &"slash")
	_ticks(12)
	for way: float in [-1.5, 1.5]:
		for tick: int in 40:
			lift.ride(lift.pos + Vector2(0, way))
			_ticks(1)
		if absf(rider.pos.y - lift.pos.y) > 2.0:
			_fail("Somebody lies on a lift that goes %s, and they're %.0f px from it" % ["up" if way < 0.0 else "down", rider.pos.y - lift.pos.y])

	# Whoever is cut in the air lies on the ground below, and nobody gets to them behind the ropes.
	for roped: bool in [false, true]:
		_teams()
		var out := _game.fighters[1]
		out.center_on(Stage.MIDDLE + Vector2(90, -170))
		_game.cut(_game.fighters[0].sword, out, &"slash")
		_game.fighters[3].center_on(Stage.MIDDLE + Vector2(90, 0) - Vector2(0, Fighter.HALF_HEIGHT))
		_ticks(20)
		_game.edge = out.pos.x + 1.0 if roped else 0.0
		_ticks(1)
		_game.edge = 0.0
		_ticks(60)
		var back := _game.fighters[1]
		if (back.hp > 0) == roped or absf(back.pos.x - Stage.MIDDLE.x - 90.0) > Series.ASIDE + 1.0 or absf(back.pos.y - Stage.FLOOR) > 1.0:
			_fail("Somebody is cut in the air%s, and they're %s at %s" % [", and then the ropes pass them" if roped else "", "up" if back.hp > 0 else "down", back.pos])
	_revive = 0


# All of the place has level ground under it, and that's also as far as it counts. Near the end of a ledge or a wall it's further in, and
# on a narrow ledge it's narrower. Each case is where the ledge begins and ends, where a wall on it begins, where somebody is cut, and
# where the middle of the place is then and how far it goes from there.
func _check_revive_on_ledges() -> void:
	_revive = 1
	var high := Stage.FLOOR - 160
	for case: Array in [[480, 680, 0, 676, 640, 40], [480, 680, 0, 580, 580, 40], [480, 680, 600, 590, 558, 40], [600, 656, 0, 652, 628, 28], [632, 640, 0, 636, 636, 12]]:
		_teams()
		Stage.rock(_game.arena, Vector2(case[0], high), Vector2(case[1], high + 16))
		if case[2]:
			Stage.rock(_game.arena, Vector2(case[2], high - 64), Vector2(case[1], high))
		var out := _game.fighters[1]
		out.center_on(Vector2(case[3], high - Fighter.HALF_HEIGHT))
		_game.cut(_game.fighters[0].sword, out, &"slash")
		_ticks(12)
		if absf(out.pos.x - case[4]) > 3.0 or absf(out.berth - case[5]) > 3.0 or absf(out.pos.y - high) > 0.1:
			_fail("Somebody is cut at %d on a ledge from %d to %d, and the place is at %s and goes %.0f px from there" % [case[3], case[0], case[1], out.pos, out.berth])

	# On a flight of steps the place stays where it is, so whoever stands on it does until they're up.
	_teams()
	for i: int in 12:
		Stage.rock(_game.arena, Vector2(560 + 8 * i, high - 8 * i), Vector2(680, high - 8 * i + 8))
	var out := _game.fighters[1]
	out.center_on(Vector2(620, high - 64 - Fighter.HALF_HEIGHT))
	_game.cut(_game.fighters[0].sword, out, &"slash")
	_ticks(12)
	var place := out.pos
	_ticks(70)
	if out.pos != place:
		_fail("Somebody lies on a flight of steps at %s, and 70 ticks later at %s" % [place, out.pos])
	_game.fighters[3].center_on(out.center())
	_game.fighters[3].ground = null
	_ticks(62)
	if _game.fighters[1].hp <= 0:
		_fail("Somebody lies on a flight of steps, and their partner stands on them for nothing")

	# There's no room for them to lie any further in on a ledge that's narrower than they are.
	_teams()
	Stage.rock(_game.arena, Vector2(592, high), Vector2(680, high + 16))
	Stage.rock(_game.arena, Vector2(600, high - 64), Vector2(680, high))
	out = _game.fighters[1]
	out.center_on(Vector2(594, high - Fighter.HALF_HEIGHT))
	_game.cut(_game.fighters[0].sword, out, &"slash")
	_ticks(40)
	if _game.arena.ground.hits(out.box()) or absf(out.pos.y - high) > 0.1:
		_fail("Somebody is cut on a ledge of 8 px in front of a wall, and they lie at %s, in the rock" % out.pos)
	_revive = 0


# Whoever waits for their partner drags themselves along with the stick, once everything has come down: over small steps, up to a wall,
# and off the end of a ledge if there's a floor below. Each case is where they're cut and which way they push, where they've got to
# after a little over two seconds of that, and for how long they fall on the way.
func _check_crawl() -> void:
	_revive = 1
	var high := Stage.FLOOR - 160
	for case: Array in [
		["the floor", Vector2(500, Stage.FLOOR), 1, Vector2(684, Stage.FLOOR), 0], ["a step", Vector2(500, Stage.FLOOR), -1, Vector2(316, Stage.FLOOR - 16), 0],
		["a wall", Vector2(860, Stage.FLOOR), 1, Vector2(914, Stage.FLOOR), 0], ["the end of the last floor", Vector2(980, Stage.FLOOR), 1, Vector2(1045, Stage.FLOOR), 0],
		["the end of a ledge", Vector2(640, high), 1, Vector2(792, Stage.FLOOR), 23],
	]:
		_teams()
		_game.rules.crawl = true
		for box: Array in [[Vector2(240, Stage.FLOOR - 16), Vector2(328, Stage.FLOOR)], [Vector2(920, Stage.FLOOR - 64), Vector2(936, Stage.FLOOR)],
				[Vector2(560, high), Vector2(704, high + 16)], [Vector2(400, 200), Vector2(480, 216)]]:
			Stage.rock(_game.arena, box[0], box[1])
		Stage.rock(_game.arena, Vector2(1040, Stage.FLOOR), Vector2(1200, Stage.FLOOR + 24), Arena.Ground.AIR)
		_game.fighters[3].center_on(Vector2(440, 200 - Fighter.HALF_HEIGHT))
		var out := _game.fighters[1]
		out.center_on(case[1] - Vector2(0, Fighter.HALF_HEIGHT))
		_game.cut(_game.fighters[0].sword, out, &"slash")
		_game.controls.seats[1].motion(Vector2(case[2], 0), false)
		var still := 0
		var falls := 0
		for tick: int in roundi((Series.CUT_FREEZE + Series.LIES_STILL + 2.3) / STEP):
			var was := out.pos
			_ticks(1)
			still += int(not out.crept)
			falls += int(out.drops > 0.0)
			if out.crawls and (signf(out.crawls.x) != case[2] or absf(out.pos.x - was.x) > Series.CRAWL * STEP + 0.01):
				_fail("On %s somebody drags themselves %.1f px along in a tick, at %v" % [case[0], out.pos.x - was.x, out.crawls])
		if absi(still - roundi((Series.CUT_FREEZE + Series.LIES_STILL) / STEP)) > 1 or absi(falls - case[4]) > 1 or out.pos.distance_to(case[3]) > 4.0:
			_fail("On %s somebody lies still for %d ticks, falls for %d and gets to %v" % [case[0], still, falls, out.pos])
		# As soon as they let go they lie where all of the place has ground under it.
		_game.controls.seats[1].motion(Vector2.ZERO, false)
		_ticks(40)
		if out.crawls or out.berth < Series.BESIDE.x - 3.0 or not _game._carries(out, out.berth - 1.0) or not _game._carries(out, 1.0 - out.berth):
			_fail("On %s somebody lets go and lies at %v, and the place goes %.0f px from there" % [case[0], out.pos, out.berth])
		# They can't drag themselves out from under their partner.
		_game.controls.seats[1].motion(Vector2(case[2], 0), false)
		_game.fighters[3].center_on(out.center())
		_game.fighters[3].ground = null
		_ticks(2)
		var place := out.pos
		_ticks(30)
		if out.pos != place or out.crawls or not out.lifted:
			_fail("On %s somebody's partner stands on them, and they move %v" % [case[0], out.pos - place])
	_revive = 0


# Lying on its back they get everywhere except into a pit, and just as fast in every direction.
func _check_crawl_lying() -> void:
	_revive = 1
	for key: int in range(320, 326):
		_company(key, Rules.Skill.TRY_HARD, Series.Mode.LAST, true)
		_game.rules.crawl = true
		while _game.phase != Series.Phase.PLAY:
			_ticks(1)
		var out := _game.fighters[1]
		var seat := _game.controls.seats[1]
		seat.source = 1
		_game.cut(_game.fighters[0].sword, out, &"slash")
		_ticks(60)
		for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2(-1, 1).normalized()]:
			seat.motion(way, false)
			var from := out.center()
			_ticks(60)
			var gone := _game.arena.delta(from, out.center())
			if gone.length() > Series.CRAWL + 1.0 or gone.dot(way) < Series.CRAWL * 0.6:
				_fail("Seed %d: somebody pushes %v for a second and drags themselves %v along" % [key, way, gone])
		for pit: Arena.Relief.Pit in _game.arena.relief.pits:
			out.center_on(pit.at + Vector2(-pit.radius - 20.0, 3.0))
			seat.motion(Vector2.RIGHT, false)
			for tick: int in 90:
				_ticks(1)
				if _game.arena.relief.pit_at(out.center()):
					_fail("Seed %d: somebody drags themselves into a pit at %v" % [key, pit.at])
					break
	_revive = 0


# When the canyon turns the place comes along: it's on the ground there, clear of the rock, and their partner can still use it. In the
# middle of the map there's often rock where they lay.
func _check_revive_after_a_turn() -> void:
	for world: Rules.World in [Rules.World.SWING, Rules.World.ROLL, Rules.World.FLIP, Rules.World.TILT]:
		for key: int in range(330, 336):
			_company(key, Rules.Skill.TRY_HARD)
			while _game.phase != Series.Phase.PLAY:
				_ticks(1)
			var stage := _game.arena
			var out := _game.fighters[1]
			if world != Rules.World.TILT:
				out.center_on(stage.circuit[key % stage.circuit.size()].pos - Vector2(0, Fighter.HALF_HEIGHT))
				out.ground = null
			_game.cut(_game.fighters[0].sword, out, &"slash")
			_ticks(10)
			_game.turn_over(_game.fighters[0], world)
			var waited := 0
			while waited < 300 and (stage.world != world or stage.turn):
				_ticks(1)
				waited += 1
			_ticks(1)
			var lies_well: bool = not stage.relief.pit_at(out.center()) if stage.lies else out.room_below(8.0) < 1.0 and not stage.ground.hits(out.box().grow(-1.0))
			_game.fighters[3].center_on(out.center())
			_game.fighters[3].ground = null
			_ticks(80)
			if not lies_well or _game.fighters[1].hp <= 0:
				_fail("Seed %d: after %s P2 lies %s and is %s" % [key, Rules.world_name(world), "well" if lies_well else "badly", "back" if _game.fighters[1].hp > 0 else "still there"])


# Computers do that as well, if there's nobody near who could stop them, on a map of the game's own and in the lying canyon.
func _check_revived_by_computers() -> void:
	for lies: bool in [false, true]:
		var backs := 0
		for key: int in range(300, 310):
			var brains := _company(key, Rules.Skill.TRY_HARD, Series.Mode.LAST, lies)
			while _game.phase != Series.Phase.PLAY:
				_ticks(1)
			var out := _game.fighters[1]
			for rival: int in [0, 2]:
				_game.fighters[rival].sword.drop(_game.arena.wrap_point(out.pos + Vector2(500, 0)))
			_game.cut(_game.fighters[0].sword, out, &"slash")
			for tick: int in 420:
				_think([_game.fighters[3]], brains)
				_ticks(1)
				if _game.fighters[1].hp > 0:
					backs += 1
					break
		if backs < 8:
			_fail("Computers bring their partner back in %d of 10 rounds%s" % [backs, " in the lying canyon" if lies else ""])

# A shield takes one hit, whatever it is, and that's the end of it. Whoever did it comes away from them, and for half a second nobody
# can do anything to them. The next hit kills.
func _check_shield() -> void:
	for how: String in ["slash", "sword", "stomp", "slash when the first cut only disarms"]:
		_disarms = "disarms" in how
		var means := how.get_slice(" ", 0)
		if means == "stomp":
			_above()
		else:
			_pair(240 if means == "sword" else 50)
		_disarms = false
		var body := _game.fighters[0]
		var rival := _game.fighters[1]
		rival.shielded = true
		match means:
			"slash": _slash_at(0)
			"sword": _throw_at(0)
		for tick: int in 40:
			_ticks(1)
			if _said and _said[-1].begins_with("burst"):
				break
		if "burst 0>1 " + means not in _said or rival.hp <= 0 or rival.shielded or not rival.sword.in_hand() or body.sword.hot:
			_fail("A shield, and a %s: %s" % [how, _said])
		var from := body.center()
		var highest := 0.0
		var safe := 0
		while safe < 90 and rival.strike(Vector2.RIGHT) == Fighter.Hit.NONE:
			_ticks(1)
			safe += 1
			highest = maxf(highest, from.y - body.center().y)
		if rival.hp > 0 or safe < 30 or safe > 40:
			_fail("After a %s has burst their shield, nobody can do anything to them for %d ticks" % [how, safe])
		if means == "slash" and _apart() < 110.0 or means == "stomp" and highest < 80.0:
			_fail("A %s on a shield leaves them %d px apart, and whoever did it goes up %d px" % [how, _apart(), highest])


# Whoever is as many rounds behind the leader as the settings say starts the next one with a shield, and of two partners one does. Once
# they've caught up they don't any more, and in the other games nobody ever does.
func _check_comeback() -> void:
	for case: Array in [
		[3, [2, 0], []], [3, [3, 0], [1]], [3, [3, 1], []], [3, [6, 3], [1]], [2, [1, 3], [0]], [4, [3, 0], []], [4, [0, 4], [0]], [0, [6, 0], []],
	]:
		for people: int in [2, 4]:
			if people == 2:
				_pair(200)
			else:
				_teams()
			_next_round(case[0], case[1])
			var sides := _shielded().map(func(id: int) -> int: return _game.side_of(id))
			if sides != case[2]:
				_fail("With a shield from %d behind and %s won, these sides have one: %s" % [case[0], case[1], sides])
	# Of two partners it's whoever was cut first, and they keep it after a round in which nobody was.
	for first: int in [1, 3]:
		_teams()
		for id: int in [0, first, 4 - first]:
			_game._impact(_game.fighters[id].strike(Vector2.RIGHT), _game.fighters[id], null, 0, &"slash")
		for round_on: int in 2:
			_next_round(3, [4, 0])
			if _shielded() != [first]:
				_fail("P%d was cut first, and these have a shield %d rounds later: %s" % [first + 1, round_on + 1, _shielded()])
	for mode: Series.Mode in [Series.Mode.SLAYER, Series.Mode.PAY]:
		_pair(200, mode)
		_next_round(2, [6, 0])
		if _game.fighters.any(func(body: Fighter) -> bool: return body.shielded):
			_fail("Somebody has a shield in game %d" % mode)


func _shielded() -> Array:
	return _game.fighters.filter(func(body: Fighter) -> bool: return body.shielded).map(func(body: Fighter) -> int: return body.id)


# The round is over, with this many won by each side, and the next one begins.
func _next_round(handicap: int, won: Array) -> void:
	_game.rules.handicap = handicap
	for side: int in 2:
		_game.scores[side] = won[side]
	var map := _game.map
	_game._end_map(0 if won[0] > won[1] else 1)
	for tick: int in 400:
		_ticks(1)
		if _game.map > map and _game.phase == Series.Phase.PLAY:
			return
	_fail("The next round never begins")


# There's a comfortable moment for it, and it goes back to whoever threw it, every time.
func _check_sent_back() -> void:
	var good := 0
	for late: int in 28:
		_pair(260)
		_throw_at(0)
		for tick: int in 60:
			if tick == late:
				_slash_at(1)
			_ticks(1)
		if "parry 1>0" in _said:
			good += 1
			if "ko 1>0 sword" not in _said or _dead() != 1:
				_fail("A sword sent back %d ticks after the throw doesn't get its owner: %s" % [late, _said])
		elif "ko 0>1 sword" not in _said:
			_fail("A slash %d ticks after a throw neither sends it back nor dies: %s" % [late, _said])
	if good < 7 or good > 16:
		_fail("A flying sword can be sent back on %d different ticks" % good)
	for late: int in 5:
		_pair(80)
		_throw_at(0)
		for tick: int in 40:
			if tick == 3 + late:
				_slash_at(1)
			_ticks(1)
		if "parry 1>0" in _said or "ko 1>0 sword" in _said:
			_fail("A sword sent back from close by, %d ticks after the throw, gets its owner: %s" % [3 + late, _said])


# Even from close by, and however much later the other one throws.
func _check_throws_meet() -> void:
	for apart: float in [30.0, 60.0, 120.0, 300.0]:
		for late: int in 21:
			_pair(apart)
			_throw_at(0)
			for tick: int in 70:
				if tick == late:
					_throw_at(1)
				_ticks(1)
			var told := "Throwing at each other from %d px, %d ticks apart" % [apart, late]
			if _dead() == 2:
				_fail("%s: both are dead. %s" % [told, _said])
			elif not late and (_dead() or "clash 0>1" not in _said):
				_fail("%s: the swords don't meet. %s" % [told, _said])
			elif "clash 0>1" in _said and not _dead():
				for body: Fighter in _game.fighters:
					if body.sword.state == Sword.State.FLYING:
						_fail("%s: P%d's sword is still in the air" % [told, body.id + 1])


# A fist doesn't kill. It leaves someone dazed and without their sword, and then that's over.
func _check_fists() -> void:
	_pair(36)
	var body := _game.fighters[0]
	var rival := _game.fighters[1]
	body.sword.drop(Vector2(300, Stage.FLOOR - 40))
	_ticks(30)
	if not rival.sword.in_hand() or body.sword.state != Sword.State.STUCK:
		_fail("The swords aren't where the check wants them")
	_slash_at(0)
	for tick: int in 40:
		_ticks(1)
		if "knock 0>1" in _said:
			break
	if "knock 0>1" not in _said or rival.daze <= 0.0 or rival.sword.in_hand():
		_fail("A punch: dazed for %.2f s, sword in state %d. %s" % [rival.daze, rival.sword.state, _said])
	var dazed := 0
	while rival.daze > 0.0 and dazed < 120:
		_ticks(1)
		dazed += 1
	if dazed < 40 or dazed > 60 or _dead():
		_fail("A punch: up again after %d ticks, %d dead" % [dazed, _dead()])


# Boots on a head kill, whatever that one has in their hand and whatever the house rules say, and whoever has jumped bounces
# off. A dash gets the other one out of it, and a slash upwards gets the one who jumps.
func _check_boots() -> void:
	for how: String in ["armed", "bare", "down", "in sudden death", "when the first cut only disarms"]:
		_disarms = "disarms" in how
		_above()
		var body := _game.fighters[0]
		var rival := _game.fighters[1]
		match how:
			"bare": rival.sword.drop(Vector2(1000, Stage.FLOOR - 40))
			"down": rival.daze = Fighter.DAZE_TIME
			"in sudden death": _game.elapsed = _game.sudden + 0.1
		_ticks(24)
		var from := body.center().y
		var top := from
		for tick: int in 60:
			_ticks(1)
			top = minf(top, body.center().y)
		if _said.filter(func(word: String) -> bool: return word.begins_with("stomp") or word.begins_with("ko")) != ["stomp 0>1", "ko 0>1 stomp"]:
			_fail("Boots on somebody's head, %s: %s" % [how, _said])
		elif body.hp <= 0 or from - top < 80.0:
			_fail("Boots on somebody's head, %s: they only bounce %.0f px" % [how, from - top])
	_disarms = false
	for tick: int in [6, 12, 17]:
		_above()
		_ticks(tick)
		_press(1, Controls.DODGE)
		_ticks(40 - tick)
		if _dead() or "stomp 0>1" in _said:
			_fail("Somebody dashes %d ticks into the fall of the boots over them: %s" % [tick, _said])
	for tick: int in [9, 12, 15, 17]:
		_above()
		_ticks(tick)
		_slash_up(1)
		_ticks(40 - tick)
		_expect("A slash upwards, %d ticks into the fall of the boots over them" % tick, ["slash 1", "ko 1>0 slash"])
	# With a mouse it stays a slash to the side.
	_above()
	_game.controls.seats[1].assign(Controls.WASD)
	_ticks(13)
	_game.controls.seats[1].aim = Vector2.RIGHT
	_press(1, Controls.ATTACK)
	_ticks(27)
	_expect("A slash to the side under boots", ["slash 1", "stomp 0>1", "ko 0>1 stomp"])
	# A short drop will do.
	_above(Vector2(0, -52))
	_ticks(20)
	_expect("Somebody drops onto a head that's 20 px below their feet", ["stomp 0>1", "ko 0>1 stomp"])
	# But it takes feet that come down from above.
	for case: Array in [["past their shoulder", Vector2(20, -130), 0.0], ["into them from the side", Vector2(4, -14), 500.0], ["from a hand's breadth above", Vector2(0, -36), 0.0]]:
		_above(case[1])
		_game.fighters[0].velocity.y = case[2]
		_ticks(20)
		_expect("Somebody comes down %s" % case[0], [])


# The first one is up in the air, over the other one's head. In 18 ticks they're down on it.
func _above(off := Vector2(0, -130)) -> void:
	_pair(36)
	var body := _game.fighters[0]
	body.center_on(_game.fighters[1].center() + off)
	body.ground = null


func _slash_up(id: int) -> void:
	_game.controls.seats[id].aim = Vector2.UP
	_press(id, Controls.ATTACK)


# Off a partner's head they only bounce, and that one doesn't even let go of their sword.
func _check_partners_head() -> void:
	_company(5, Rules.Skill.CRACKED)
	_ticks(68)
	var stage := Stage.room(_game.arena)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	_game.swords.clear()
	for id: int in 4:
		var body := Fighter.new(id, _game.side_of(id), Stage.MIDDLE + Vector2((id - 1.5) * 150, 0), stage)
		_game.fighters[id] = body
		_game.swords.append(body.sword)
	_said.clear()
	_game.event.connect(_note)
	var body := _game.fighters[0]
	var friend := _game.fighters[2]
	body.center_on(friend.center() - Vector2(0, 130))
	body.ground = null
	_ticks(20)
	var from := body.center().y
	_ticks(12)
	if _said != ["boing 0>2"] or _dead() or friend.daze > 0.0 or not friend.sword.in_hand() or from - body.center().y < 40.0:
		_fail("Boots on a partner's head: %s, %d dead, dazed for %.2f s, bounced %.0f px" % [_said, _dead(), friend.daze, from - body.center().y])


# A slash takes a bite out of dirt, and a throw bores into it. A stuck sword falls when what it's stuck in goes.
func _check_rock() -> void:
	_pair(600)
	var stage := _game.arena
	var body := _game.fighters[0]
	var from := Vector2(400, Stage.FLOOR - 160)
	Stage.rock(stage, from, Vector2(480, Stage.FLOOR), Arena.Ground.DIRT)
	body.center_on(Vector2(370, body.center().y))
	_slash_at(0)
	_ticks(10)
	_expect("A slash at dirt", ["slash 0", "dig 0 =20"])
	body.center_on(Vector2(300, Stage.FLOOR - 100))
	body.ground = null
	_throw_at(0)
	_ticks(18)
	_expect("A throw into dirt", ["slash 0", "dig 0 =20", "throw 0", "dig 0 =12", "stick 0 =0"])
	_said.clear()
	stage.dig(body.sword.point(), 44)
	_ticks(60)
	if _said != ["stick 0 =2"] and _said != ["stick 0 =3"]:
		_fail("A sword whose rock has gone: %s, at %s" % [_said, body.sword.pos])


# Falling rock only squashes people. It comes down round them, and they get up again.
func _check_rockfall() -> void:
	_pair(600)
	var stage := _game.arena
	var rival := _game.fighters[1]
	Stage.rock(stage, Vector2(480, 400), Vector2(800, 440), Arena.Ground.DIRT)
	stage.ground.settle()
	rival.center_on(Vector2(764, rival.center().y))
	stage.dig(Vector2(700, 420), 30, Arena.Ground.YIELD, 0)
	var dazed := 0
	for tick: int in 150:
		_ticks(1)
		dazed += int(rival.daze > 0.0)
	if _dead() or _said.count("boop 0>1") != 1 or dazed < 20 or dazed > 40:
		_fail("Someone under falling rock is down for %d ticks, %d dead. %s" % [dazed, _dead(), _said])


func _check_perks() -> void:
	var spy := Spy.new()
	_pair(200)
	_game.perks = spy
	_press(0, Controls.JUMP)
	_ticks(30)
	_press(0, Controls.DODGE)
	_ticks(4)
	_heard(spy, "A jump and a dash", [&"jump", &"dash"])

	_pair(50)
	_game.perks = spy
	spy.saves = true
	_slash_at(0)
	_ticks(10)
	_heard(spy, "A slash that a power-up stops", [&"slash", &"struck by slash"])
	if _dead():
		_fail("A power-up can't save anyone from a slash")
	spy.saves = false
	_ticks(20)
	spy.calls.clear()
	_slash_at(0)
	_ticks(10)
	_heard(spy, "A slash", [&"slash", &"struck by slash"])

	_disarms = true
	_pair(50)
	_disarms = false
	_game.perks = spy
	_slash_at(0)
	_ticks(10)
	_heard(spy, "A slash at somebody with a sword", [&"slash", &"struck by slash", &"disarm"])

	for bounces: bool in [true, false]:
		_pair(600)
		_game.perks = spy
		Stage.rock(_game.arena, Vector2(560, Stage.FLOOR - 96), Vector2(576, Stage.FLOOR))
		spy.bounces = bounces
		_throw_at(0)
		_ticks(26)
		if bounces:
			_heard(spy, "A throw that bounces", [&"throw", &"fly", &"rock"])
			if _game.fighters[0].sword.velocity.x >= 0:
				_fail("A power-up can't make a sword bounce")
	_heard(spy, "A throw that doesn't", [&"throw", &"fly", &"rock", &"land"])
	var body := _game.fighters[0]
	_press(0, Controls.THROW)
	_ticks(1)
	_heard(spy, "A tap of Throw while their sword is away", [&"whistle"])
	_hold(0, Controls.THROW)
	_ticks(12)
	if &"whistle" in spy.calls:
		_fail("Holding Throw also counts as a tap: %s" % [spy.calls])
	_heard(spy, "Holding it", [&"called"])
	body.center_on(body.sword.pos)
	_ticks(3)
	_heard(spy, "Fetching it", [&"fetch"])

	for boots: bool in [false, true]:
		_pair(36)
		_game.perks = spy
		body = _game.fighters[0]
		body.sword.drop(Vector2(300, Stage.FLOOR - 40))
		_ticks(30)
		spy.calls.clear()
		if boots:
			body.center_on(_game.fighters[1].center() - Vector2(0, 130))
			body.ground = null
			_ticks(24)
			_heard(spy, "Boots", [&"struck by stomp", &"stomp"])
		else:
			_slash_at(0)
			_ticks(24)
			_heard(spy, "A fist", [&"struck by punch", &"punch"])


# A cut knocks the sword out of their hand, and only the next one kills. Whoever has thrown theirs has nothing to stop one.
func _check_disarm() -> void:
	_disarms = true
	for thrown: bool in [false, true]:
		_pair(240 if thrown else 50)
		var body := _game.fighters[0]
		var rival := _game.fighters[1]
		if thrown:
			_throw_at(0)
		else:
			_slash_at(0)
		for tick: int in 24 if thrown else 9:
			_ticks(1)
			if thrown and "disarm 0>1" in _said:
				break
		var said: Array[String] = ["throw 0" if thrown else "slash 0", "disarm 0>1"]
		_expect("A cut at someone with a sword", said)
		if _dead() or rival.sword.in_hand() or body.sword.hot:
			_fail("After it %d are dead, the sword is in state %d" % [_dead(), rival.sword.state])
		if rival.strike(Vector2.RIGHT) != Fighter.Hit.NONE:
			_fail("Somebody who has just lost their sword can be cut in the same moment")
		var from := rival.sword.pos
		var way := rival.sword.way
		var top := from.y
		var turned := 0.0
		for tick: int in 36:
			_ticks(1)
			top = minf(top, rival.sword.pos.y)
			turned += absf(way.angle_to(rival.sword.way))
			way = rival.sword.way
		if from.y - top < 100 or turned < PI * 2.0:
			_fail("A sword knocked out of a hand rises %.0f px and turns %.1f times" % [from.y - top, turned / TAU])
		if thrown:
			body.sword.home()
		rival.sword.drop(Vector2(300, Stage.FLOOR - 40))
		rival.center_on(body.center() + Vector2(50, 0))
		_slash_at(0)
		_ticks(9)
		if _dead() != 1 or "ko 0>1 slash" not in _said:
			_fail("A cut at someone who has just lost their sword: %s" % [_said])

	_pair(120)
	_slash_at(0)
	_press(1, Controls.DODGE)
	_ticks(12)
	if "disarm 0>1" in _said or not _game.fighters[1].sword.in_hand():
		_fail("A dash through a slash costs the sword: %s" % [_said])

	_pair(260)
	_throw_at(0)
	for tick: int in 40:
		if tick == 13:
			_slash_at(1)
		_ticks(1)
	if "ko 1>0 sword" not in _said:
		_fail("A sword that's sent back doesn't get whoever threw it: %s" % [_said])
	_disarms = false


# A lost sword starts clear of the body it comes from, so that their hand is plainly empty. Beside a wall it stays out of it.
func _check_loose() -> void:
	for wall: bool in [false, true]:
		_pair(300)
		var body := _game.fighters[0]
		if wall:
			Stage.rock(_game.arena, Vector2(504, Stage.FLOOR - 80), Vector2(560, Stage.FLOOR))
		_game._lose_sword(body, _game.fighters[1], Vector2.LEFT)
		var off := _game.arena.delta(body.center(), body.sword.pos)
		if wall and _game.arena.ground.hits(Rect2(body.sword.pos, Vector2.ZERO).grow(2)):
			_fail("A sword lost beside a wall starts in the rock, at %s from them" % off)
		elif not wall and (off.x < 20 or off.y > -20):
			_fail("A lost sword starts at %s from them, not clear of their body" % off)


# A sword they've only just caught holds once, whatever hits it and whatever they do. That's over after half a second.
func _check_firm() -> void:
	_disarms = true
	for way: String in ["slash", "throw", "late slash", "slash after one of their own"]:
		var throws := way == "throw"
		_pair(180 if throws else 50)
		var body := _game.fighters[1]
		body.sword.drop(body.pos + Vector2(8, -30))
		for tick: int in 60:
			if not body.sword.in_hand():
				_ticks(1)
		_said.clear()
		if way == "late slash":
			_ticks(36)
		elif way == "slash after one of their own":
			_game.controls.seats[1].aim = Vector2.RIGHT
			_press(1, Controls.ATTACK)
			_ticks(1)
			_said.clear()
		if throws:
			_throw_at(0)
		else:
			_slash_at(0)
		_ticks(24 if throws else 9)
		var said: Array[String] = ["throw 0" if throws else "slash 0"]
		said.append("clash 1>0" if throws else "disarm 0>1" if way == "late slash" else "clash 0>1")
		_expect("A %s at a sword that's just been caught" % way, said)
	_disarms = false


# At the end the walls stop where there's still room for a duel, every sword that's lying about flies home and any cut is the
# end, so that it's a sword that wins the round.
func _check_last_duel() -> void:
	for dazed: bool in [false, true]:
		_pair(300)
		var body := _game.fighters[0]
		body.sword.drop(Vector2(300, Stage.FLOOR - 40))
		_game.elapsed = _game.walls_from - 0.5
		_ticks(25)
		if "recall 0" in _said:
			_fail("A lost sword flies home before the walls move: %s" % [_said])
		_said.clear()
		if dazed:
			body.daze = 1.0
		_ticks(45)
		var said: Array[String] = ["recall 0"]
		if not dazed:
			said.append("fetch 0")
		_expect("A lost sword%s once the walls move" % (" of somebody who's dazed" if dazed else ""), said)
		_ticks(30)
		if not body.sword.in_hand():
			_fail("A lost sword never gets home once the walls move")

	_disarms = true
	for late: bool in [false, true]:
		for both: bool in [false, true]:
			_pair(50)
			_game.elapsed = _game.walls_from + (0.1 if late else -1.0)
			_slash_at(0)
			if both:
				_slash_at(1)
			_ticks(9)
			var wanted := "clash 0>1" if both else "ko 0>1 slash" if late else "disarm 0>1"
			if _said[-1] != wanted or _dead() != int(late and not both):
				_fail("%.1f s before the walls start, a slash%s: %s" % [
					_game.walls_from - _game.elapsed, " at a slash" if both else "", _said])
	_disarms = false

	_pair(300)
	var middle := _game.arena.width * 0.5
	for wait: float in [9.0, Series.STAND_OFF - 0.5]:
		_game.elapsed = _game.walls_from + wait
		_ticks(2)
		if not is_equal_approx(_game.edge, middle - Series.RING) or _game.closing or _dead():
			_fail("%.1f s after they've started, the walls are %.0f px from the middle and %d are dead" % [
				wait, middle - _game.edge, _dead()])
	_game.elapsed = _game.walls_from + Series.STAND_OFF + 8.0
	_ticks(2)
	if _game.edge < middle - Series.RING + 10 or not _game.closing:
		_fail("The walls never move on")
	# Once they've closed it's one at a time, whoever is further out first, and never the last one.
	_game.fighters[1].center_on(_game.fighters[1].center() - Vector2(20, 0))
	_game.elapsed = _game.blackout
	_ticks(60)
	if _dead() != 1 or _game.fighters[0].hp > 0 or _game.scores[1] != 1:
		_fail("Once the walls have closed %d are dead, and the score is %s" % [_dead(), _game.scores])

	# Only swords that end up behind the walls come home by themselves after that.
	for x: float in [300.0, 600.0]:
		_pair(300)
		_game.elapsed = _game.walls_from + 9.0
		_ticks(2)
		_game.fighters[1].sword.drop(Vector2(x, Stage.FLOOR - 40))
		_said.clear()
		_ticks(60)
		if ("recall 1" in _said) != (x < middle - Series.RING):
			_fail("With the walls %.0f px from the middle, a sword at %.0f: %s" % [Series.RING, x, _said])

	# The ring gets to the middle of the picture wherever they are when it starts. Whoever is at the controls never leaves the
	# picture on the way there, to turn up at its other edge.
	for side: float in [-1.0, 1.0]:
		_pair(60)
		_game.controls.seats[1].assign(Controls.CPU)
		var width := _game.arena.width
		for id: int in 2:
			_game.fighters[id].center_on(Vector2(fposmod(side * (40 if id == 0 else -40), width), Stage.FLOOR - 200))
		_game._framing = Series.Framing.new(_game.arena, _game.fighters, _game.controls)
		var shown := func(x: float) -> float:
			var focus := (_game.arena.view.affine_inverse() * (Arena.SCREEN * 0.5)).x
			return wrapf(x - focus, -width * 0.5, width * 0.5)
		_game.elapsed = _game.walls_from - STEP
		var off: float = shown.call(middle)
		var spot: float = shown.call(_game.fighters[0].pos.x)
		for tick: int in ceili((Series.CENTRE + 0.1) / STEP):
			_ticks(1)
			var now: float = shown.call(_game.fighters[0].pos.x)
			if absf(now - spot) > 60:
				_fail("%.1f s into it the only one at the controls jumps from %.0f to %.0f in the picture" % [tick * STEP, spot, now])
				break
			spot = now
		if absf(off) < 100 or absf(shown.call(middle)) > 1:
			_fail("The ring is %.0f px off the middle of the picture when it starts, and %.0f once they've had time" % [
				off, shown.call(middle)])


# Whoever is out first waits 10 s for sudden death at the most, though it never comes before 12 s, and in a duel it always
# comes after 18 s. The countdown, the walls and the swords that fly home all come with it.
func _check_watch() -> void:
	for wait: Array in [[1.0, 12.0, 4], [6.0, 16.0, 4], [15.0, 22.0, 4], [INF, 22.0, 4], [INF, 22.0, 3], [INF, 18.0, 2]]:
		_company(5, Rules.Skill.CRACKED, Series.Mode.LAST, false, wait[2])
		_ticks(80)
		var out: float = wait[0]
		var starts: float = wait[1]
		var body := _game.fighters[0]
		var far := _game.arena.spawns[0]
		for spot: Vector2 in _game.arena.spawns:
			if _game.arena.delta(body.pos, spot).length() > _game.arena.delta(body.pos, far).length():
				far = spot
		var told := {}
		_game.event.connect(func(kind: StringName, _actor: int, _target: int, _at: Vector2, _value: int) -> void:
			if kind in [&"warning", &"sudden", &"recall"]:
				told[kind] = told.get(kind, []) + [snappedf(_game.elapsed, 0.1)])
		if is_finite(out):
			_game.elapsed = out - STEP
			_game.fighters[3].hp = 0
		else:
			_game.elapsed = starts - 4.0
		var walls := INF
		while _game.elapsed < starts + 0.5:
			if _game.edge > 0.0:
				walls = minf(walls, _game.elapsed)
			elif body.sword.in_hand() and _game.elapsed > starts - 1.0:
				body.sword.drop(far - Vector2(0, 40))
			_ticks(1)
		if told != {&"warning":[starts - 3.0], &"sudden":[starts], &"recall":[starts]} or absf(walls - starts) > 0.1:
			_fail("With %d people and one out after %.1f s sudden death should come after %.0f s, not like this: %s, walls after %.1f s" % [
				wait[2], out, starts, told, walls])


# Whoever is out shows their partner the sword they've lost, with either button, twice at the most and not with the presses they
# went down with. It's nothing for computers, and nothing to see while the partner has their sword.
func _check_ping() -> void:
	_company(5, Rules.Skill.CRACKED)
	_ticks(80)
	for id: int in [0, 2]:
		_game.controls.seats[id].assign(id)
	var pings: Array[Array] = []
	_game.event.connect(func(kind: StringName, actor: int, target: int, at: Vector2, _value: int) -> void:
		if kind == &"ping":
			pings.append([actor, target, at]))
	var press := func(bit: int) -> int:
		pings.clear()
		_press(0, bit)
		_ticks(1)
		return pings.size()
	var partner := _game.fighters[2]
	var far := _game.arena.spawns[0]
	for spot: Vector2 in _game.arena.spawns:
		if _game.arena.delta(partner.pos, spot).length() > _game.arena.delta(partner.pos, far).length():
			far = spot
	var home := partner.center()
	partner.sword.drop(far - Vector2(0, 40))
	_ticks(30)
	if press.call(Controls.ATTACK):
		_fail("Somebody who's still in points out their partner's sword")
	_game.fighters[0].hp = 0
	_ticks(10)
	if press.call(Controls.ATTACK):
		_fail("The last presses of somebody who has just gone down point out their partner's sword")
	_ticks(30)
	if press.call(Controls.ATTACK) != 1 or pings[0] != [0, 2, partner.sword.pos]:
		_fail("Slash should point out the partner's sword at %s, not %s" % [partner.sword.pos, pings])
	_ticks(100)
	if press.call(Controls.THROW):
		_fail("It's pointed out twice in two seconds")
	_ticks(30)
	if press.call(Controls.THROW) != 1:
		_fail("Throw doesn't point out the partner's sword")
	_ticks(130)
	if press.call(Controls.ATTACK):
		_fail("The same lost sword is pointed out three times")
	partner.ground = null # Whoever stands on a slab would be carried back to it.
	partner.center_on(partner.sword.pos)
	_ticks(3)
	if not partner.sword.in_hand() or press.call(Controls.ATTACK):
		_fail("A sword that's in its owner's hand is pointed out")
	partner.ground = null
	partner.center_on(home)
	partner.sword.drop(far - Vector2(0, 40))
	_ticks(30)
	if press.call(Controls.ATTACK) != 1:
		_fail("The next time it's lost, it can't be pointed out")
	_ticks(130)
	_game.controls.seats[0].assign(Controls.CPU)
	if press.call(Controls.ATTACK):
		_fail("A computer points out its partner's sword")


# Until they've closed the walls throw people back in. Only somebody who can't get back in is squashed.
func _check_ropes() -> void:
	var line := Stage.MIDDLE.x - Series.RING
	for way: String in ["run", "dash", "knock"]:
		var body := _by_the_wall()
		match way:
			"run":
				_hold(0, Controls.LEFT)
			"dash":
				_hold(0, Controls.LEFT)
				_press(0, Controls.DODGE)
			"knock":
				body.knock_down(Vector2.LEFT, Fighter.KNOCK, Fighter.DAZE_TIME)
		var out := INF
		var back := 0.0
		for tick: int in 90:
			_ticks(1)
			out = minf(out, body.pos.x)
			back = maxf(back, body.pos.x)
		if _dead() or out > line or out < line - 16 or back < line + 60:
			_fail("After a %s into a wall at %.0f they get from %.0f to %.0f, and %d are dead" % [way, line, out, back, _dead()])

	# Low rock doesn't hold them, because it shoves them up that. Under a roof they go through it, or they're out if it's too
	# hard for that. It's the same if they've a step or two between the rope and the rock, whatever they do there.
	for hole: Array in [["low rock", false, Arena.Ground.BEDROCK], ["a soft hole", true, Arena.Ground.ROCK],
			["a hard hole", true, Arena.Ground.BEDROCK]]:
		for off: float in [0.0, 16.0]:
			for held: int in [0, Controls.LEFT]:
				var body := _by_the_wall()
				var stage := _game.arena
				Stage.rock(stage, Vector2(line + off, Stage.FLOOR - 80), Vector2(line + off + 16, Stage.FLOOR), hole[2])
				if hole[1]:
					Stage.rock(stage, Vector2(line - 80, Stage.FLOOR - 80), Vector2(line + off, Stage.FLOOR - 40), hole[2])
				body.center_on(body.center() - Vector2(20, 0))
				_hold(0, held)
				_ticks(20)
				if _dead():
					_fail("A wall squashes somebody at once")
				var after := 20
				while after < 240 and not _dead() and body.pos.x < line + off + 16:
					_ticks(1)
					after += 1
				var stays: bool = hole[1] and hole[2] == Arena.Ground.BEDROCK
				if after == 240 or _dead() != int(stays):
					_fail("Between a wall and %s %.0f px from it they've got to %s after %.1f s, and %d are dead" % [
						hole[0], off, body.pos, after * STEP, _dead()])

	# However thick it is, that takes them no longer than flying through it, whatever they do. The floor stays as it was.
	for held: int in [0, Controls.LEFT, Controls.LEFT | Controls.JUMP]:
		var body := _by_the_wall()
		var stage := _game.arena
		var far := line + 320
		Stage.rock(stage, Vector2(line + 16, Stage.FLOOR - 320), Vector2(far, Stage.FLOOR), Arena.Ground.ROCK)
		_game.fighters[1].center_on(Vector2(far + 60, Stage.FLOOR - 16))
		body.center_on(body.center() - Vector2(20, 0))
		_said.clear()
		_hold(0, held)
		var after := 0
		while after < 240 and not _dead() and body.pos.x < far + 20:
			_ticks(1)
			after += 1
		var holes := _said.count("dig 0 =%d" % Arena.WAY_OUT)
		if after > 70 or _dead() or holes < 8 or holes > 30:
			_fail("Through 300 px of rock beside a wall they've got to %s after %.1f s and %d holes, and %d are dead" % [
				body.pos, after * STEP, holes, _dead()])
		_game.controls.seats[0].button(held, false)
		_ticks(60)
		if not body.ground or body.ramming:
			_fail("Out of the rock they don't get back on their feet: %s" % body.pos)
		for x: float in range(int(line) + 24, int(far), 8):
			if stage.ground.at(Vector2(x, Stage.FLOOR + 4)) == Arena.Ground.AIR:
				_fail("Being sent through the rock makes a hole in the floor at %.0f" % x)
				break

	# Nobody is sent out through the other rope when the two are nearly shut.
	_pair(40)
	_game.elapsed = _game.walls_from + Series.STAND_OFF + 10.2
	_hold(0, Controls.LEFT)
	for tick: int in 44:
		_ticks(1)
		var body := _game.fighters[0]
		if body.ramming or absf(body.pos.x - Stage.MIDDLE.x) > 45:
			_fail("Between two walls that are nearly shut they've got to %.0f after %d ticks" % [body.pos.x, tick + 1])
			break


# Once the ropes are on their way, computers don't run into them, although that would be the shorter way to their sword or to a
# rival. While they wait for something they don't either.
func _check_way_round() -> void:
	for skill: Rules.Skill in [Rules.Skill.CHILLER, Rules.Skill.TRY_HARD, Rules.Skill.CRACKED]:
		for late: float in [-1.0, 1.0]:
			for armed: bool in [false, true]:
				var bumps := [0]
				for key: int in 4:
					_pair(800)
					_game.elapsed = _game.walls_from + late
					_ticks(2)
					_game.event.connect(func(kind: StringName, actor: int, _target: int, _at: Vector2, _value: int) -> void:
						bumps[0] += int(kind == &"boing" and actor == 0))
					var body := _game.fighters[0]
					if not armed:
						body.sword.drop(Vector2(1032, Stage.FLOOR - 40))
					_game.controls.seats[0].assign(Controls.CPU)
					var brain := Cpu.new(key, 0, skill)
					for tick: int in 110:
						_think([body], [brain])
						_ticks(1)
				if bumps[0]:
					_fail("%s runs into a rope %d times in four goes on the way to %s, %.0f s after they've come" % [
						Rules.SKILL_NAMES[skill], bumps[0], "a rival" if armed else "their sword", late])


# Two people once the walls have stopped, the first one 10 px away from the left one.
func _by_the_wall() -> Fighter:
	_pair(2 * Series.RING - 20)
	_game.elapsed = _game.walls_from + 9.0
	_ticks(2)
	return _game.fighters[0]


# Whoever comes close to the golden sword has it, though not at once. Their own stays standing in its place, and they earn
# two points a second. It's nobody's in a dead heat, and where nobody wants it it doesn't stay.
func _check_gold() -> void:
	var gold := _gold(400.0, 30.0)
	var body := _game.fighters[0]
	var own := body.sword
	var spot := gold.pos
	_ticks(12)
	if _said:
		_fail("Somebody has the golden sword %.2f s after it got there: %s" % [12 * STEP, _said])
	_ticks(8)
	if body.sword != gold or gold.owner != 0 or body.own != own:
		_fail("Somebody next to the golden sword doesn't have it: %s" % [_said])
	_ticks(120)
	_expect("Standing there with the golden sword", ["fetch 0"])
	if own.state != Sword.State.STUCK or own.pos.distance_to(spot) > 1.0:
		_fail("Their own sword is in state %d at %s, not where the golden one stood, at %s" % [own.state, own.pos, spot])
	if _game.job.points != [4, 0, 0, 0]:
		_fail("Two seconds with the golden sword are worth %s" % [_game.job.points])

	_gold(60.0, 30.0)
	_ticks(40)
	if _said:
		_fail("Two who are equally close to the golden sword: %s" % [_said])
	body = _game.fighters[1]
	body.center_on(body.center() - Vector2(4, 0))
	_ticks(2)
	_expect("Closer to the golden sword than the other one", ["fetch 1"])

	gold = _gold(1000.0, 400.0)
	var stops: Array[Arena.Platform] = []
	for x: float in [540.0, 740.0]:
		stops.append(Arena.Platform.new(x, Stage.FLOOR, 60, Arena.Kind.ROCK))
	_game.job._stops = stops
	_ticks(530)
	if gold.pos.x != 540.0:
		_fail("The golden sword is at %s and not where it stood, after less than nine seconds" % gold.pos)
	_ticks(20)
	if gold.pos.x != 740.0 or gold.state != Sword.State.STUCK or _said:
		_fail("Nobody has taken the golden sword for nine seconds, and it's at %s: %s" % [gold.pos, _said])


# However they lose it, it's nobody's until somebody takes it, and until then nobody earns anything. What counts for them
# is their own sword again.
func _check_gold_lost() -> void:
	for way: String in ["disarm 1>0", "ko 1>0 slash", "knock 1>0", "throw 0"]:
		_disarms = way == "disarm 1>0"
		var gold := _gold(400.0, 0.0)
		_disarms = false
		var body := _game.fighters[0]
		var rival := _game.fighters[1]
		var own := body.sword
		if way == "knock 1>0":
			rival.sword.drop(Vector2(1000, Stage.FLOOR - 40))
		# Until they've taken it and it no longer holds against everything.
		_ticks(60)
		if body.sword != gold:
			_fail("Before \"%s\" they don't have the golden sword" % way)
		# Away from their own.
		body.center_on(rival.center() - Vector2(50, 0))
		if way == "throw 0":
			Stage.rock(_game.arena, Vector2(560, Stage.FLOOR - 80), Vector2(576, Stage.FLOOR))
			_game.controls.seats[0].aim = Vector2.LEFT
			_press(0, Controls.THROW)
		else:
			_slash_at(1)
		for tick: int in 40:
			if way in _said:
				break
			_ticks(1)
		var points := _game.job.points.duplicate()
		for tick: int in 90:
			if gold.state == Sword.State.STUCK:
				break
			_ticks(1)
		if way not in _said or body.sword != own or gold.state != Sword.State.STUCK or gold.owner != -1:
			_fail("After \"%s\" the golden sword is P%d's, in state %d. %s" % [way, gold.owner + 1, gold.state, _said])
		if _game.job.points != points:
			_fail("After \"%s\" somebody still earns points: %s, then %s" % [way, points, _game.job.points])


# Thrown at somebody it's a sword like any other, but whoever dashes into it has it.
func _check_gold_thrown() -> void:
	for dashes: bool in [false, true]:
		var gold := _gold(340.0, 0.0)
		_ticks(20)
		_throw_far(0)
		for tick: int in 40:
			if dashes and tick == 16:
				_press(1, Controls.DODGE)
			_ticks(1)
		if dashes and ("fetch 1" not in _said or _game.fighters[1].sword != gold or _dead()):
			_fail("A dash into the golden sword: %s" % [_said])
		elif not dashes and "ko 0>1 sword" not in _said:
			_fail("The golden sword, thrown at somebody: %s" % [_said])

	# Against a sword that's just been caught it bounces off, and one that's just been taken holds as well.
	_disarms = true
	var thrown := _gold(340.0, 0.0)
	_ticks(20)
	_throw_far(0)
	for tick: int in 40:
		if "clash 1>0" in _said:
			break
		_game.fighters[1].firm = Fighter.FIRM
		_ticks(1)
	if "clash 1>0" not in _said or thrown.owner != -1 or not _game.fighters[1].sword.in_hand():
		_fail("The golden sword, thrown at a sword that's just been caught: %s" % [_said])
	var taken := _gold(50.0, 0.0)
	for tick: int in 40:
		if "fetch 0" in _said:
			break
		_ticks(1)
	_slash_at(1)
	_ticks(9)
	if "clash 1>0" not in _said or _game.fighters[0].sword != taken or not taken.in_hand():
		_fail("A slash at whoever has just taken the golden sword: %s" % [_said])
	_disarms = false


# Whole matches between computers, standing and lying. Whatever happens, there's one golden sword, at most one of them has
# it, and everyone's own is somewhere for them.
func _check_gold_matches() -> void:
	for lies: bool in [false, true]:
		var brains := _company(7, Rules.Skill.TRY_HARD, Series.Mode.PAY, lies)
		var ticks := 0
		while _game.phase != Series.Phase.DONE and ticks < 9000:
			_think(_game.fighters, brains)
			_ticks(1)
			ticks += 1
			var gold := _game.swords.filter(func(sword: Sword) -> bool: return sword.golden)
			var up := _game.fighters.filter(func(body: Fighter) -> bool: return body.hp > 0)
			var have := up.filter(func(body: Fighter) -> bool: return body.sword.golden)
			var bare := up.filter(func(body: Fighter) -> bool: return body.own.golden or body.own not in _game.swords)
			var stray: bool = _game.job.sword.hot and _game.job.sword.owner < 0
			if gold != [_game.job.sword] or have.size() > 1 or bare or stray:
				_fail("Tick %d: %d golden swords, %d people have one, %d have none of their own%s" % [
					ticks, gold.size(), have.size(), bare.size(), ", and nobody's sword can kill" if stray else ""])
				return
		print("Golden Sword, %s: %s points after %.0f s" % ["lying" if lies else "standing", _game.scores, ticks * STEP])
		if _game.phase != Series.Phase.DONE or _game.scores.filter(func(score: int) -> bool: return score > 0).size() < 2:
			_fail("Four computers end a Golden Sword match with %s, in phase %d" % [_game.scores, _game.phase])


# Two people this far apart, and the golden sword stands this far from the first one.
func _gold(apart: float, off: float) -> Sword:
	_pair(apart, Series.Mode.PAY)
	var gold := _game.job.sword
	gold.owner = -1
	gold.plant(_game.fighters[0].pos + Vector2(off, 0))
	_game.swords.append(gold)
	return gold


# The buttons the user chose: A jumps, B and both bumpers slash, X dashes, Y and both triggers throw. The left stick moves
# and aims. Down only aims, and with Jump it drops.
func _check_buttons() -> void:
	var inputs := Controls.new()
	var seat := inputs.seats[0]
	seat.assign(3)
	var wanted := {
		JOY_BUTTON_A: Controls.JUMP, JOY_BUTTON_X: Controls.DODGE, JOY_BUTTON_Y: Controls.THROW,
		JOY_BUTTON_B: Controls.ATTACK, JOY_BUTTON_LEFT_SHOULDER: Controls.ATTACK, JOY_BUTTON_RIGHT_SHOULDER: Controls.ATTACK,
	}
	for button: int in wanted:
		inputs.feed(_button(button, true), false)
		if seat.pressed != wanted[button]:
			_fail("Pad button %d presses %d, not %d" % [button, seat.pressed, wanted[button]])
		inputs.feed(_button(button, false), false)
		inputs.end_tick()
	for axis: JoyAxis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		inputs.feed(_axis(axis, 1.0), false)
		if seat.pressed != Controls.THROW:
			_fail("Trigger %d presses %d, not Throw" % [axis, seat.pressed])
		inputs.feed(_axis(axis, 0.0), false)
		inputs.end_tick()

	for stick: bool in [false, true]:
		var told := "Down on the %s" % ("left stick" if stick else "D-pad")
		inputs.feed(_axis(JOY_AXIS_LEFT_Y, 1.0) if stick else _button(JOY_BUTTON_DPAD_DOWN, true), false)
		inputs.sample_sticks()
		if seat.pressed or seat.aim.distance_to(Vector2.DOWN) > 0.01:
			_fail("%s presses %d and aims at %s" % [told, seat.pressed, seat.aim])
		inputs.end_tick()
		inputs.feed(_button(JOY_BUTTON_A, true), false)
		inputs.sample_sticks()
		if not seat.pressed & Controls.DROP:
			_fail("%s with Jump doesn't drop" % told)
		inputs.feed(_button(JOY_BUTTON_A, false), false)
		inputs.feed(_axis(JOY_AXIS_LEFT_Y, 0.0) if stick else _button(JOY_BUTTON_DPAD_DOWN, false), false)
		inputs.end_tick()

	inputs.feed(_axis(JOY_AXIS_LEFT_X, -1.0), false)
	inputs.sample_sticks()
	if seat.aim.distance_to(Vector2.LEFT) > 0.01 or seat.move_axis() >= 0:
		_fail("The left stick aims at %s and walks %.1f" % [seat.aim, seat.move_axis()])


# With a gamepad they slash the way they steer, one of eight, and at rest the way they're facing. The other stick only aims a throw, for
# as long as they hold the button. Its last direction still counts for a moment, because nobody lets go of both at once.
func _check_aiming() -> void:
	for case: Array in [[0, 0], [20, 0], [-29, 0], [33, 45], [-57, -45], [62, 90], [100, 90], [160, 180], [225, 225]]:
		_pad_pair()
		_sticks(Vector2.from_angle(deg_to_rad(case[0])), Vector2.LEFT, 8)
		_press(0, Controls.ATTACK)
		_sticks(Vector2.from_angle(deg_to_rad(case[0])), Vector2.LEFT)
		_goes("A slash with the thumb %d degrees off and the other stick to the left" % case[0], case[1])

	# What both sticks do before the press and after it, and where the slash goes. The stick often comes a moment later than the thumb
	# on the button, and it springs back a little too far.
	var right := Vector2.RIGHT
	var left := Vector2.LEFT
	var rest := Vector2.ZERO
	var back := Vector2(-0.35, 0.05)
	for case: Array in [
		["at rest", [[right, 8], [rest, 20]], [], 0],
		["at rest after the stick has sprung back", [[right, 8], [back, 2], [rest, 20]], [], 0],
		["just as they let go of the stick", [[Vector2.UP, 8], [rest, 3]], [], -90],
		["long after they've let go of the stick", [[Vector2.UP, 8], [rest, 12]], [], 0],
		["walking slowly the other way", [[right, 8], [back, 12]], [], 180],
		["just before they turn round", [[right, 8]], [[back, 1], [left, 4]], 180],
		["three ticks before they turn round", [[right, 8]], [[right, 3], [left, 4]], 180],
		["and turn round later", [[right, 8]], [[right, 5], [left, 4]], 0],
	]:
		_pad_pair()
		for step: Array in case[1]:
			_sticks(step[0], rest, step[1])
		_press(0, Controls.ATTACK)
		for step: Array in case[2] if case[2] else [[case[1][-1][0], 1]]:
			_sticks(step[0], rest, step[1])
		_goes("A slash %s" % case[0], case[3])

	# How long they still hold the button after they've let go of the stick that aims, and where the sword goes.
	for case: Array in [[0, true], [3, true], [5, true], [12, false]]:
		_pad_pair()
		_hold(0, Controls.THROW)
		_sticks(right, Vector2.UP, 20)
		_sticks(right, rest, case[0])
		_release(0, Controls.THROW)
		_sticks(right, rest if case[0] else Vector2.UP)
		var flies := _game.fighters[0].sword.velocity
		if not _game.fighters[0].sword.hot or (absf(flies.x) < 1.0 and flies.y < 0.0) != case[1]:
			_fail("A throw %d ticks after they've let go of the stick that aimed it up flies %s" % [case[0], flies])
	# A slash calls that off, and the other stick has no say in it.
	_pad_pair()
	_hold(0, Controls.THROW)
	_sticks(right, Vector2.UP, 12)
	_press(0, Controls.ATTACK)
	_sticks(right, Vector2.UP)
	_goes("A slash with the arm back for a throw", 0)

	# Everything stands still, they turn round and slash.
	_pad_pair()
	_sticks(right, rest, 8)
	_game.freeze = 0.05
	_sticks(left, rest)
	_press(0, Controls.ATTACK)
	_sticks(left, rest, 4)
	_goes("A slash that was pressed while everything stood still", 180)

	# With the D-pad, and with the sticks swapped.
	_pad_pair()
	_game.controls.feed(_button(JOY_BUTTON_DPAD_UP, true), false)
	_game.controls.feed(_button(JOY_BUTTON_DPAD_LEFT, true), false)
	_sticks(rest, right, 2)
	_press(0, Controls.ATTACK)
	_sticks(rest, right)
	_goes("A slash with up and left on the D-pad", -135)
	_pad_pair()
	_game.controls.seats[0].layout.swapped = true
	_sticks(Vector2.UP, left, 8)
	_press(0, Controls.ATTACK)
	_sticks(Vector2.UP, left)
	_goes("A slash with swapped sticks", 180)

	# Whoever hangs on a wall steers into it. They hit away from that, and only a throw can be aimed at it. To stay there, it's enough
	# to lean into it a little.
	for case: Array in [[right, rest, 180], [Vector2(0.7, -0.7), rest, -135], [Vector2(0.35, -0.94), rest, -90], [right, Vector2(0.7, -0.7), 180]]:
		var body := _hangs()
		_sticks(right, case[1], 6)
		_sticks(case[0], case[1], 2)
		if not body.gripping:
			_fail("They should hang on the wall by now")
		_press(0, Controls.ATTACK)
		_sticks(case[0], case[1])
		_goes("A slash on a wall, steering %s" % case[0], case[2])
		if not case[1]:
			continue
		_sticks(case[0], case[1], 20)
		_hold(0, Controls.THROW)
		_sticks(case[0], case[1], 3)
		if body.aim.distance_to(case[1].normalized()) > 0.01:
			_fail("On a wall the other stick aims a throw at %s" % body.aim)
	# They jump off with the stick still pushed into the wall. Until they turn round in the air, they hit the way they fly.
	for case: Array in [["right after", 1, right, 180], ["just before they turn round,", 6, right, 180], ["once they've turned round,", 9, right, 0],
			["and steer up,", 4, Vector2.UP, -90]]:
		_hangs()
		_sticks(right, rest, 6)
		_hold(0, Controls.JUMP)
		_sticks(right, rest, case[1])
		_press(0, Controls.ATTACK)
		_sticks(case[2], rest, 5)
		_goes("A slash %s a jump off the wall" % case[0], case[3])
	# Whoever lets go of the wall still looks away from it.
	_hangs()
	_sticks(right, rest, 6)
	_sticks(rest, rest, 12)
	_press(0, Controls.ATTACK)
	_sticks(rest, rest)
	_goes("A slash after they've let go of the wall", 180)

	# With eight ways to aim, a throw still gets to somebody in between. With the other stick it goes where they aim.
	_pad_pair()
	var one := _game.fighters[0]
	_game.fighters[1].center_on(one.center() + Vector2.from_angle(-0.35) * 240.0)
	var gap := _game.arena.delta(one.center(), _game.fighters[1].center())
	var wound := one.sword.winds(gap.length())
	for aims: bool in [false, true]:
		_game.controls.seats[0].pointed = right if aims else rest
		var off := absf(_game.sets_out(one, right, wound).angle_to(one.sword.launch_at(gap, one.sword.power(wound))))
		if (off < 0.01) == aims:
			_fail("A throw at somebody 20 degrees off, aimed with the %s stick, sets out %.2f beside them" % ["other" if aims else "steering", off])


# Somebody at a gamepad, and nobody near them.
func _pad_pair() -> void:
	_pair(600.0)
	_game.controls.seats[0].assign(3)


# Somebody at a gamepad in the air, with a wall just to their right.
func _hangs() -> Fighter:
	_pad_pair()
	var body := _game.fighters[0]
	Stage.rock(_game.arena, Vector2(400, Stage.FLOOR - 240), Vector2(432, Stage.FLOOR))
	body.center_on(Vector2(393.5, Stage.FLOOR - 120))
	body.ground = null
	return body


# For this many ticks both of their sticks are like that.
func _sticks(left: Vector2, right: Vector2, count := 1) -> void:
	for push: Array in [[JOY_AXIS_LEFT_X, left.x], [JOY_AXIS_LEFT_Y, left.y], [JOY_AXIS_RIGHT_X, right.x], [JOY_AXIS_RIGHT_Y, right.y]]:
		_game.controls.feed(_axis(push[0], push[1]), false)
	for tick: int in count:
		_game.controls.sample_sticks(_game.arena.lies)
		_ticks(1)


func _goes(what: String, degrees: float) -> void:
	var body := _game.fighters[0]
	if not body.slashing() or body.swing.distance_to(Vector2.from_angle(deg_to_rad(degrees))) > 0.01:
		_fail("%s goes %.0f degrees, not %.0f" % [what, rad_to_deg(body.swing.angle()), degrees])


# Slow eyes show everyone where they were a moment ago, or where they'd be by now if they had gone on like that. Once a
# computer has made up its mind, everything is back the way it really is.
func _check_eyes() -> void:
	for guess: float in [0.0, 1.0]:
		_pair(300.0)
		var eyes := Eyes.new(12, guess)
		var rival := _game.fighters[1]
		var been: Array[Vector2] = []
		var had: Array[Sword.State] = []
		_hold(1, Controls.RIGHT)
		for tick: int in 80:
			if tick == 50:
				_throw_at(1)
			elif tick == 60:
				_press(1, Controls.JUMP)
			_ticks(1)
			been.append(rival.pos)
			had.append(rival.sword.state)
			eyes.open(_game, _game.fighters[0])
			var seen := rival.pos
			var holds := rival.sword.state
			eyes.close()
			var then := tick - 12 if tick >= 12 else tick
			if guess == 0.0 and (seen.distance_to(been[then]) > 0.01 or holds != had[then]):
				_fail("Tick %d: they see somebody at %s who was at %s" % [tick, seen, been[then]])
				break
			if guess == 1.0 and tick > 24 and tick < 50 and seen.distance_to(rival.pos) > 3.0:
				_fail("Tick %d: they think somebody who just runs is at %s, not %s" % [tick, seen, rival.pos])
				break

	var brains := _company(3, Rules.Skill.CHILLER)
	for tick: int in 600:
		for body: Fighter in _game.fighters:
			var others := _others(body)
			_think([body], brains)
			if _others(body) != others:
				_fail("Tick %d: P%d makes up its mind, and somebody else isn't the same after it" % [tick, body.id + 1])
				return
		_ticks(1)


# CHILLER leaves a person without a sword alone for a moment, but not another computer. CRACKED goes for anyone at once.
func _check_mercy() -> void:
	for person: bool in [true, false]:
		var took := _hunt(Rules.Skill.CHILLER, person)
		if (took[0] < 2.0) == person:
			_fail("CHILLER knocks a %s out %.2f s after their sword is gone" % ["person" if person else "computer", took[0]])
	var median := _hunt(Rules.Skill.CRACKED, true)[6]
	if median > 1.5:
		_fail("CRACKED mostly takes %.2f s to knock out somebody without a sword" % median)


# How long it takes computers to knock out somebody who has lost their sword and doesn't move, the quickest first.
func _hunt(skill: Rules.Skill, person: bool) -> Array[float]:
	var took: Array[float] = []
	for key: int in 12:
		_pair(200.0)
		_game.controls.seats[0].assign(Controls.CPU)
		_game.controls.seats[1].used = person
		var brain := Cpu.new(key, 0, skill)
		var rival := _game.fighters[1]
		brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
		brain._opens = 0.0
		rival.sword.drop(Vector2(300, Stage.FLOOR - 40))
		var ticks := 0
		while rival.hp > 0 and ticks < 600:
			brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
			_ticks(1)
			ticks += 1
		took.append(ticks * STEP)
	took.sort()
	return took


# Somebody runs right past a computer that runs at them. TRY-HARD mostly gets its slash out in time, CHILLER not as often,
# and neither slashes at somebody nothing can happen to yet.
func _check_timing() -> void:
	_disarms = true
	var hits: Array[int] = []
	for skill: Rules.Skill in [Rules.Skill.CHILLER, Rules.Skill.TRY_HARD]:
		var met := 0
		for key: int in 60:
			var brain := _meet(key, skill)
			for tick: int in 60:
				brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
				_ticks(1)
			met += int("disarm 0>1" in _said)
			brain = _meet(key, skill)
			_game.fighters[1].protection = 2.0
			for tick: int in 60:
				brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
				_ticks(1)
			if "slash 0" in _said:
				_fail("%s slashes at somebody who's safe for another second" % Rules.SKILL_NAMES[skill])
		hits.append(met)
	print("Slashes that hit somebody who runs past, of 60: CHILLER %d, TRY-HARD %d" % hits)
	if hits[1] < 24 or hits[0] > hits[1] * 0.75 or hits[0] < 6:
		_fail("CHILLER hits %d of 60 people who run past, TRY-HARD %d" % hits)
	_disarms = false


# A computer of this kind and somebody who runs at it and doesn't stop.
func _meet(key: int, skill: Rules.Skill) -> Cpu:
	_pair(300.0)
	_game.controls.seats[0].assign(Controls.CPU)
	var brain := Cpu.new(key, 0, skill)
	brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
	brain._opens = 0.0
	_hold(1, Controls.LEFT)
	return brain


# CRACKED mostly ends up on the head of somebody who just stands there, and mostly gets out from under boots that are about to land
# on its own. CHILLER seldom jumps at anybody, and boots get it at least every other time.
func _check_heads() -> void:
	var jumps: Array[int] = []
	var lives: Array[int] = []
	for skill: Rules.Skill in [Rules.Skill.CHILLER, Rules.Skill.CRACKED]:
		var jumped := 0
		var lived := 0
		for key: int in 24:
			_pair(110.0)
			var brain := _cpu(0, key, skill)
			brain._opens = 0.0
			_game.fighters[0].sword.drop(Vector2(300, Stage.FLOOR - 40))
			for tick: int in 240:
				if not _dead():
					brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
				_ticks(1)
			jumped += int("stomp 0>1" in _said)
			_above()
			brain = _cpu(1, key, skill)
			for tick: int in 24:
				# Whoever comes down steers for them all the way.
				var off := _game.arena.delta(_game.fighters[0].center(), _game.fighters[1].center()).x
				_game.controls.seats[0].button(Controls.LEFT, off < -4.0)
				_game.controls.seats[0].button(Controls.RIGHT, off > 4.0)
				if not _dead():
					brain.drive(STEP, _game, _game.fighters[1], _game.controls.seats[1])
				_ticks(1)
			lived += int(_game.fighters[1].hp > 0)
		jumps.append(jumped)
		lives.append(lived)
	print("Of 24 times, CHILLER and CRACKED jump at a head %s and get away from boots %s" % [jumps, lives])
	if jumps[0] > 7 or jumps[1] < 12 or lives[0] > 14 or lives[1] < 18:
		_fail("Of 24 times, CHILLER and CRACKED jump at a head %s and get away from boots %s" % [jumps, lives])


# From here on a computer plays for them.
func _cpu(id: int, key: int, skill: Rules.Skill) -> Cpu:
	_game.controls.seats[id].assign(Controls.CPU)
	var brain := Cpu.new(key, id, skill)
	brain.drive(STEP, _game, _game.fighters[id], _game.controls.seats[id])
	return brain


# Whole matches between computers on real maps. However badly they play, nobody stands around or keeps running into a wall.
func _check_company() -> void:
	for skill: Rules.Skill in [Rules.Skill.CHILLER, Rules.Skill.TRY_HARD, Rules.Skill.CRACKED]:
		for key: int in [5, 6]:
			var brains := _company(key, skill)
			var spots: Array[Vector2] = [Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF]
			var steps: Array[Vector2] = [Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF]
			var stands := [0, 0, 0, 0]
			var pushes := [0, 0, 0, 0]
			var most := [0, 0]
			for tick: int in 2700:
				_think(_game.fighters, brains)
				_ticks(1)
				for body: Fighter in _game.fighters:
					var at := body.center()
					var out := _game.phase != Series.Phase.PLAY or body.hp <= 0
					if out or spots[body.id].distance_to(at) > 24.0:
						spots[body.id] = at
						stands[body.id] = tick
					if out or not body.ground or body.daze > 0.0 or not _game.controls.seats[body.id].move_axis() \
							or steps[body.id].distance_to(at) > 0.5:
						pushes[body.id] = tick
					steps[body.id] = at
					most[0] = maxi(most[0], tick - stands[body.id])
					most[1] = maxi(most[1], tick - pushes[body.id])
			if most[0] * STEP > 3.0 or most[1] * STEP > 0.6:
				_fail("%s, seed %d: one stays in the same place for %.1f s or runs into a wall for %.1f s" % [
					Rules.SKILL_NAMES[skill], key, most[0] * STEP, most[1] * STEP])


# With rock all round their sword, computers get it out with their fists.
func _check_walled_in() -> void:
	for skill: Rules.Skill in [Rules.Skill.CHILLER, Rules.Skill.TRY_HARD, Rules.Skill.CRACKED]:
		var took: Array[float] = []
		for key: int in 6:
			_pair(600)
			for box: Rect2 in [Rect2(184, 560, 24, 88), Rect2(272, 560, 24, 88), Rect2(184, 536, 112, 24)]:
				Stage.rock(_game.arena, box.position, box.end, Arena.Ground.DIRT)
			_game.fighters[0].sword.plant(Vector2(240, Stage.FLOOR))
			took.append(_fetching(key, skill, 720))
		took.sort()
		print("Out of the rock with %s: %s s" % [Rules.SKILL_NAMES[skill], took])
		if took[-1] >= 12.0:
			_fail("%s doesn't get at a sword with rock all round it" % Rules.SKILL_NAMES[skill])


# On the way down a shaft there's a cave in its wall, and their sword is in there.
func _check_cave() -> void:
	for skill: Rules.Skill in [Rules.Skill.TRY_HARD, Rules.Skill.CRACKED]:
		var most := 3.0 if skill == Rules.Skill.CRACKED else 6.0
		for key: int in 12:
			_pair(600)
			for box: Rect2 in [Rect2(272, 136, 32, 512), Rect2(376, 136, 104, 264), Rect2(376, 448, 104, 200), Rect2(456, 400, 24, 48)]:
				Stage.rock(_game.arena, box.position, box.end)
			var body := _game.fighters[0]
			body.center_on(Vector2(340, 150 + key * 8))
			body.ground = null
			body.sword.plant(Vector2(440, 448))
			if _fetching(key, skill, roundi(most * 60)) >= most:
				_fail("%s gets its sword out of a cave within %d seconds, seed %d" % [Rules.SKILL_NAMES[skill], most, key])


# Up on a wall there's their sword, but its foot is set back a little. Leaning on it from in there only bumps their head.
func _check_niche() -> void:
	for skill: Rules.Skill in [Rules.Skill.TRY_HARD, Rules.Skill.CRACKED]:
		for key: int in 6:
			_pair(600)
			for box: Rect2 in [Rect2(184, 536, 128, 112), Rect2(312, 536, 8, 64), Rect2(312, 640, 8, 8)]:
				Stage.rock(_game.arena, box.position, box.end)
			_game.fighters[0].center_on(Vector2(318, 624))
			_game.fighters[0].sword.plant(Vector2(240, 536))
			if _fetching(key, skill, 135) >= 2.25:
				_fail("%s gets out from under a wall and up on it within 2.25 seconds, seed %d" % [Rules.SKILL_NAMES[skill], key])


# How long a computer takes to get its sword back, with nobody near.
func _fetching(key: int, skill: Rules.Skill, most: int) -> float:
	var body := _game.fighters[0]
	var brain := Cpu.new(key, 0, skill)
	_game.controls.seats[0].assign(Controls.CPU)
	for tick: int in most:
		_think([body], [brain])
		_ticks(1)
		if body.sword.in_hand():
			return snappedf(tick * STEP, 0.01)
	return most * STEP


# Everything there is to know about everyone but this one.
func _others(body: Fighter) -> Array:
	var all: Array[RefCounted] = []
	all.assign(_game.fighters)
	all.erase(body)
	for sword: Sword in _game.swords:
		all.append(sword)
	var known := []
	for what: RefCounted in all:
		for property: Dictionary in what.get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				known.append(what.get(property.name))
	return known


# Computers on a map of the game's own. For Last Man Standing it stays the way up it is.
func _company(key: int, skill: Rules.Skill, mode := Series.Mode.LAST, lies := false, many := 4) -> Array[Cpu]:
	var inputs := Controls.new()
	var rules := Rules.new()
	rules.restless = mode != Series.Mode.LAST
	rules.tilt = Rules.Tilt.ALWAYS if lies else Rules.Tilt.NEVER
	if not lies:
		rules.perks &= ~int(Rules.CARDS[Rules.World.TILT])
	var brains: Array[Cpu] = []
	for id: int in many:
		inputs.seats[id].assign(Controls.CPU)
		brains.append(Cpu.new(key, id, skill))
	_game = Series.new(inputs, key, mode, rules)
	return brains


# These computers make up their minds, whenever the game would let them.
func _think(who: Array[Fighter], brains: Array[Cpu]) -> void:
	if _game.phase == Series.Phase.PLAY and _game.freeze <= 0.0001:
		for body: Fighter in who:
			brains[body.id].drive(STEP, _game, body, _game.controls.seats[body.id])


# Two people on one long floor, this far apart and facing each other. The round is on and nothing else happens.
func _pair(apart: float, mode := Series.Mode.LAST) -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.disarms = _disarms
	rules.battery = _battery
	rules.revive = _revive
	rules.worlds = 0
	rules.tilt = Arena.Rules.Tilt.NEVER
	rules.perks = 0
	_place(Series.new(inputs, 57, mode, rules), [-0.5 * apart, 0.5 * apart])


# Two sides on that floor: 0 and 1 are face to face, and their partners 2 and 3 far behind them.
func _teams() -> void:
	var inputs := Controls.new()
	for id: int in 4:
		inputs.seats[id].assign(id)
	var rules := Arena.Rules.new()
	rules.revive = _revive
	rules.worlds = 0
	rules.tilt = Arena.Rules.Tilt.NEVER
	rules.perks = 0
	_place(Series.new(inputs, 57, Series.Mode.LAST, rules), [-25.0, 25.0, -330.0, 330.0])


# The round is on, and everybody stands this far from the middle of the floor.
func _place(game: Series, places: Array[float]) -> void:
	_game = game
	var stage := Stage.room(_game.arena)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	_ticks(68)
	if _game.phase != Series.Phase.PLAY:
		_fail("The round isn't on yet")
	_game.swords.clear()
	for id: int in places.size():
		var body := Fighter.new(id, _game.side_of(id), Stage.MIDDLE + Vector2(places[id], 0), stage)
		_game.fighters[id] = body
		_game.swords.append(body.sword)
	_said.clear()
	_game.event.connect(_note)


func _note(kind: StringName, actor: int, target: int, _at: Vector2, value: int) -> void:
	match kind:
		&"slash":
			_said.append("slash %d" % actor)
		&"throw", &"recall", &"snuff", &"relight":
			_said.append("%s %d" % [kind, actor])
		&"fetch":
			_said.append("fetch %d%s" % [actor, " home" if value == 2 else ""])
		&"clash", &"parry", &"knock", &"boop", &"stomp", &"disarm":
			_said.append("%s %d>%d" % [kind, actor, target])
		# Ropes do it as well, but they aren't anybody.
		&"boing" when target >= 0:
			_said.append("boing %d>%d" % [actor, target])
		&"stick", &"dig", &"whistle":
			_said.append("%s %d =%d" % [kind, actor, value])
		&"ko", &"burst":
			_said.append("%s %d>%d %s" % [kind, actor, target, _game.how])


func _ticks(count: int) -> void:
	for tick: int in count:
		_game.step(STEP)
		_game.controls.end_tick()


func _press(id: int, bit: int) -> void:
	_game.controls.seats[id].button(bit, true)
	_game.controls.seats[id].button(bit, false)


func _hold(id: int, bit: int) -> void:
	_game.controls.seats[id].button(bit, true)


func _release(id: int, bit: int) -> void:
	_game.controls.seats[id].button(bit, false)


func _slash_at(id: int) -> void:
	_aim(id)
	_press(id, Controls.ATTACK)


# Press Slash in every tick for this long, or only every so many, with nobody getting any closer. Returns when a slash began.
func _hammer(count: int, every := 1) -> Array[int]:
	var begun: Array[int] = []
	var spots := [_game.fighters[0].center(), _game.fighters[1].center()]
	for tick: int in count:
		var before := _said.size()
		if tick % every == 0:
			_slash_at(0)
		_ticks(1)
		for id: int in 2:
			_game.fighters[id].center_on(spots[id])
		if _said.slice(before).any(func(said: String) -> bool: return said.begins_with("slash 0")):
			begun.append(tick)
	return begun


# This many slashes as fast as they can, away from the other one and into nothing.
func _waste(times: int) -> void:
	for slash: int in times:
		_game.controls.seats[0].aim = Vector2.LEFT
		_press(0, Controls.ATTACK)
		_ticks(20)
	_said.clear()


# This far past them, or past something that's here, in radians.
func _slash_beside(id: int, off: float, what := Vector2.INF) -> void:
	_aim(id)
	var seat := _game.controls.seats[id]
	if what.is_finite():
		seat.aim = _game.arena.delta(_game.fighters[id].center(), what).normalized()
	seat.aim = seat.aim.rotated(-off)
	_press(id, Controls.ATTACK)


func _throw_at(id: int) -> void:
	_aim(id)
	_press(id, Controls.THROW)


# The same, wound up so that it comes down on them, or this far away. On the next tick it's in the air.
func _throw_far(id: int, far := 0.0) -> void:
	_aim(id)
	var gap := far if far else _game.arena.delta(_game.fighters[id].center(), _game.fighters[1 - id].center()).length()
	_hold(id, Controls.THROW)
	_ticks(maxi(1, roundi(Fighter.winds_for(_game.fighters[id].sword.winds(gap)) / STEP)))
	_release(id, Controls.THROW)


# At the other one.
func _aim(id: int) -> void:
	var way := _game.arena.delta(_game.fighters[id].center(), _game.fighters[1 - id].center())
	_game.controls.seats[id].aim = way.normalized()


func _dead() -> int:
	return _game.fighters.filter(func(body: Fighter) -> bool: return body.hp <= 0).size()


func _apart() -> float:
	return absf(_game.arena.delta(_game.fighters[0].center(), _game.fighters[1].center()).x)


func _expect(name: String, said: Array[String]) -> void:
	if _said != said:
		_fail("%s: %s, not %s" % [name, _said, said])


# Each of these at least once, in any order.
func _heard(spy: Spy, name: String, wanted: Array[StringName]) -> void:
	for call: StringName in wanted:
		if call not in spy.calls:
			_fail("%s: nobody asked the power-ups about \"%s\", only %s" % [name, call, spy.calls])
	spy.calls.clear()


func _button(code: int, down: bool) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = 3
	event.button_index = code as JoyButton
	event.pressed = down
	return event


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = 3
	event.axis = axis
	event.axis_value = value
	return event


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
