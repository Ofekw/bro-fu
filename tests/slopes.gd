extends SceneTree

# How people and swords get about while the canyon lies on its back. Most checks make their own ground: rock, which is a
# cliff all round, and hills, which are no cliff however high they are.

const Arena = preload("res://game/arena.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Perks = preload("res://game/perks.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")
const Actors = preload("res://game/view/actors.gd")
const Overlay = preload("res://game/view/overlay.gd")

const STEP := 1.0 / 60
# How many ticks after the press a throw leaves the hand.
const DRAWN := 1
const MIDDLE := Vector2(640, 392)
# The right half of the map as one big rock. Its cliff goes from low to HIGH within 24 px to either side of the middle.
const PLATEAU := Rect2(640, 88, 640, 608)

var _game: Series
var _said: Array[StringName] = []
# In which ticks whoever fell into a pit was told that it's time to press Jump.
var _ripe: Array[int] = []
var _failed := false


func _initialize() -> void:
	_check_running()
	_check_edges()
	_check_dash()
	_check_hop()
	_check_air()
	_check_boots()
	_check_heads()
	_check_throws()
	_check_bounce()
	_check_landings()
	_check_slash()
	_check_what_you_see()
	_check_aiming()
	_check_parry()
	_check_disarm()
	_check_lost()
	_check_called()
	_check_called_back()
	_check_ropes()
	_check_keys()
	_check_slide()
	_check_fists()
	_check_pits()
	_check_kips()
	_check_starts()
	_check_pit_swords()
	_check_rim()
	_check_left_alone()
	_check_over()
	_check_copies()
	_check_fall()
	_check_computers()
	_check_hunt()
	_check_keeping_off()
	_check_detour()
	_check_bare()
	_check_looking_up()
	_check_calls()
	_check_hook()
	_check_matches()
	quit(int(_failed))


# In here they run in every direction, so with a gamepad they also slash in every direction, and the other stick aims a throw. At rest
# they slash the way they last ran, even if the stick springs back a little too far.
func _check_aiming() -> void:
	for turn: int in [20, 70, 200, -100]:
		var way := Vector2.from_angle(deg_to_rad(turn))
		for rests: bool in [false, true]:
			_pair(Vector2(-200, 0), Vector2(300, 0))
			_pushes(way * 0.9, -way, 10)
			if rests:
				_pushes(way * -0.35, -way, 2)
				_pushes(Vector2.ZERO, -way, 20)
			_press(0, Controls.ATTACK)
			_pushes(Vector2.ZERO if rests else way * 0.9, -way, 1)
			var body := _game.fighters[0]
			if not body.slashing() or absf(body.swing.angle_to(way)) > 0.01:
				_fail("A slash %s goes %.0f degrees, not %d" % ["after a run" if rests else "on the run", rad_to_deg(body.swing.angle()), turn])
		_pair(Vector2(-200, 0), Vector2(300, 0))
		_game.controls.seats[0].button(Controls.THROW, true)
		_pushes(way * 0.9, -way, 15)
		_game.controls.seats[0].button(Controls.THROW, false)
		_pushes(way * 0.9, -way, 1)
		if absf(_game.fighters[0].sword.velocity.angle_to(-way)) > 0.01:
			_fail("A throw that's aimed %d degrees flies %s" % [turn - 180, _game.fighters[0].sword.velocity])


# For this many ticks both sticks of the first one's gamepad are like that.
func _pushes(left: Vector2, right: Vector2, count: int) -> void:
	_steer(0, left)
	_game.controls._right_sticks[0] = right
	for tick: int in count:
		_game.controls.sample_sticks(true)
		_ticks(1)


# As fast in every direction, slower up a slope and faster down it.
func _check_running() -> void:
	_pair(Vector2(-300, 0), Vector2(300, 0))
	var flat := _run(Vector2.RIGHT).length()
	for side: int in range(1, 8):
		_pair(Vector2(0, -200), Vector2(0, 200))
		var way := Vector2.from_angle(side * TAU / 8)
		var went := _run(way)
		if went.distance_to(way * flat) > 0.5:
			_fail("To the right they get %.1f px, but towards %s it's %s" % [flat, way, went])
	_pair(Vector2(-300, 0), Vector2(300, 0), [], func(at: Vector2) -> float: return 0.3 * at.x)
	var up := _run(Vector2.RIGHT).length()
	var down := _run(Vector2.LEFT).length()
	var along := _run(Vector2.UP).length()
	if up > flat * 0.9 or down < flat * 1.05 or absf(along - flat) > 1.0:
		_fail("They run %.0f px on the flat, %.0f uphill, %.0f downhill and %.0f along the slope" % [flat, up, down, along])


# How far somebody gets that way in half a second, once they're up to speed. Their feet stay on the ground.
func _run(way: Vector2) -> Vector2:
	var body := _game.fighters[0]
	_steer(0, way)
	_ticks(10)
	var went := Vector2.ZERO
	for tick: int in 30:
		var from := body.center()
		_ticks(1)
		went += _game.arena.delta(from, body.center())
		if not body.ground or not is_equal_approx(body.height, _game.arena.relief.at(body.center())):
			_fail("Running towards %s takes them off the ground" % way)
			break
	_steer(0, Vector2.ZERO)
	_ticks(10)
	return went


# Whoever leaves the map comes in again on the other side.
func _check_edges() -> void:
	_pair(Vector2(600, 270), Vector2.ZERO)
	var body := _game.fighters[0]
	var start := body.center()
	_steer(0, Vector2(1, 1).normalized())
	_ticks(30)
	var off := body.center() - start
	if off.x > -1000 or off.y > -400 or _game.arena.delta(start, body.center()).length() < 130:
		_fail("From the bottom right corner they ran to %s" % body.center())


# A dash goes straight across a gap between two rocks, over whatever flies through it, and up the side of one.
func _check_dash() -> void:
	var gap: Array[Rect2] = [Rect2(480, 88, 128, 608), Rect2(672, 88, 128, 608)]
	for dashes: bool in [false, true]:
		_pair(Vector2(-60, 0), Vector2(300, 0), gap)
		var body := _game.fighters[0]
		var lowest := body.height
		var over := false
		_steer(0, Vector2.RIGHT)
		if dashes:
			_press(0, Controls.DODGE)
		while _game.arena.delta(body.center(), MIDDLE).x > -60 and _game.phase == Series.Phase.PLAY:
			_ticks(1)
			lowest = minf(lowest, body.height)
			over = over or body.aloft()
		if (lowest > Relief.HIGH - 1) != dashes or over != dashes:
			_fail("%s across a gap they get as low as %.0f px" % ["Dashing" if dashes else "Running", lowest])
	_pair(Vector2(-40, 0), Vector2(300, 0), [PLATEAU])
	_steer(0, Vector2.RIGHT)
	_press(0, Controls.DODGE)
	_ticks(9)
	if absf(_game.fighters[0].height - Relief.HIGH) > 0.5:
		_fail("A dash up a cliff only gets them %.0f px up" % _game.fighters[0].height)


# A hop goes over a slash and over a throw, and not much higher.
func _check_hop() -> void:
	for bit: int in [Controls.ATTACK, Controls.THROW]:
		for hops: bool in [false, true]:
			_pair(Vector2(-25, 0) if bit == Controls.ATTACK else Vector2(-120, 0), Vector2(25, 0) if bit == Controls.ATTACK else Vector2(120, 0))
			var body := _game.fighters[1]
			_aim(0)
			_press(0, bit)
			if bit == Controls.THROW:
				_ticks(6 + DRAWN)
			if hops:
				_press(1, Controls.JUMP)
			var top := 0.0
			for tick: int in 40:
				_ticks(1)
				top = maxf(top, body.height)
			if (body.hp > 0) != hops:
				_fail("A %s %s them%s" % ["slash" if bit == Controls.ATTACK else "throw", "misses" if body.hp else "gets", " in a hop" if hops else ""])
			if hops and (top < 40 or top > 60 or not body.ground):
				_fail("A hop took them %.0f px up" % top)


# Two who are on their way up together cut each other as they would on the ground. Whoever is well above a slash is still over it.
func _check_air() -> void:
	for higher: float in [0.0, 40.0]:
		_pair(Vector2(-25, 0), Vector2(25, 0))
		var body := _game.fighters[1]
		_aim(0)
		_press(0, Controls.JUMP)
		_press(1, Controls.JUMP)
		_ticks(3)
		body.height += higher
		_press(0, Controls.ATTACK)
		_ticks(9)
		if (body.hp > 0) != (higher > 0.0):
			_fail("A slash in a hop %s somebody %.0f px higher up in a hop of their own" % ["misses" if body.hp else "gets", higher])


# Whoever comes down on somebody's head kills them, armed or not, and bounces off higher than a hop. A slash as they come down
# gets them first: up the picture, where they're seen, or to where they come from. With a stick, across will do. They're over
# one that comes too soon, and one that goes the other way does nothing to them.
func _check_boots() -> void:
	for case: Array in [
		["who's armed", -1, Vector2.UP, true], ["who's lost their sword", -1, Vector2.UP, true],
		["who slashes too soon", 0, Vector2.LEFT, true], ["who slashes the other way", 15, Vector2.DOWN, true],
		["who slashes up", 15, Vector2.UP, false], ["who slashes at them", 15, Vector2.LEFT, false],
		["who slashes across, with a stick", 15, Vector2.RIGHT, false], ["who slashes across, with a mouse", 15, Vector2.RIGHT, true],
	]:
		_pair(Vector2(-40, 0), Vector2.ZERO)
		var body := _game.fighters[0]
		var rival := _game.fighters[1]
		if "lost" in case[0]:
			rival.sword.drop(MIDDLE + Vector2(200, 200))
		_game.controls.seats[1].source = Controls.WASD if "mouse" in case[0] else 1
		_steer(0, Vector2.RIGHT)
		_ticks(2)
		_press(0, Controls.JUMP)
		var top := 0.0
		for tick: int in 70:
			if tick == case[1]:
				_game.controls.seats[1].aim = case[2]
				_press(1, Controls.ATTACK)
			_ticks(1)
			if &"stomp" in _said:
				_steer(0, Vector2.ZERO)
				top = maxf(top, body.height)
		if (rival.hp <= 0) != case[3] or (body.hp <= 0) == case[3] or (&"stomp" in _said) != case[3]:
			_fail("A hop onto the head of somebody %s leaves %s dead: %s" % [case[0], "nobody" if body.hp and rival.hp else "the one who hops" if rival.hp else "them", _said])
		elif case[3] and top < 80:
			_fail("Off the head of somebody %s they only get %.0f px up" % [case[0], top])


# Whoever hops at somebody comes down on their head from near and far, a little off to the side, and while they run. A late
# turn, a dash and a hop of their own get them out of it, and nobody is drawn to somebody they aren't steering at.
func _check_heads() -> void:
	var runs := func(way: Vector2) -> Callable: return func(_tick: int) -> void: _steer(1, way)
	var turns := func(tick: int) -> void: _steer(1, Vector2.DOWN if tick < 10 else Vector2.UP)
	var does := func(bit: int, when: int) -> Callable: return func(tick: int) -> void:
		if tick == when:
			_steer(1, Vector2.DOWN)
			_press(1, bit)
	var slant := Vector2(1, 1).normalized()
	for hop: Array in [
		["from close by", Vector2(-40, 0), Vector2.RIGHT, Callable(), true],
		["past somebody who stands there", Vector2(-100, 40), Vector2.RIGHT, Callable(), true],
		["from far away", Vector2(-150, 0), Vector2.RIGHT, Callable(), true],
		["down the map", Vector2(-30, -110), Vector2.DOWN, Callable(), true],
		["straight up beside them", Vector2(-30, 10), Vector2.ZERO, Callable(), true],
		["after somebody who runs away", Vector2(-40, 0), Vector2.RIGHT, runs.call(Vector2.RIGHT), true],
		["at somebody who comes closer", Vector2(-200, 0), Vector2.RIGHT, runs.call(Vector2.LEFT), true],
		["where somebody is running to", Vector2(-100, 0), slant, runs.call(Vector2.DOWN), true],
		["at somebody who hops too late", Vector2(-100, 0), Vector2.RIGHT, does.call(Controls.JUMP, 20), true],
		["at somebody who hops in time", Vector2(-100, 0), Vector2.RIGHT, does.call(Controls.JUMP, 14), false],
		["at somebody who turns round", Vector2(-100, 0), slant, turns, false],
		["at somebody who dashes", Vector2(-100, 0), Vector2.RIGHT, does.call(Controls.DODGE, 12), false],
		["somewhere else", Vector2(-60, 0), Vector2.UP, Callable(), false],
		["from too far away", Vector2(-190, 0), Vector2.RIGHT, Callable(), false],
	]:
		_pair(hop[1], Vector2.ZERO)
		if _hop_at(hop[2], hop[3]) != hop[4]:
			_fail("A hop %s %s on their head" % [hop[0], "doesn't end" if hop[4] else "ends"])
	# From up on a rock it goes further.
	for high: bool in [false, true]:
		var rocks: Array[Rect2] = []
		if high:
			rocks.append(PLATEAU)
		_pair(Vector2(40, 0), Vector2(-145, 0), rocks)
		if _hop_at(Vector2.LEFT) != high:
			_fail("From %s a hop %s 185 px away" % ["up on a rock" if high else "level ground", "misses" if high else "gets"])
	# It gets somebody who stands a little higher, too.
	_pair(Vector2(-60, 0), Vector2.ZERO, [], func(at: Vector2) -> float: return 8.0 if absf(at.x - MIDDLE.x) < 40.0 else 0.0)
	if not _hop_at(Vector2.RIGHT):
		_fail("A hop misses somebody who stands 8 px higher")
	# They see where they'll come down.
	_pair(Vector2.ZERO, Vector2(-300, 200))
	var body := _game.fighters[0]
	_steer(0, Vector2.RIGHT)
	_ticks(2)
	if body.landing.is_finite():
		_fail("Running they already see where they'd come down")
	_press(0, Controls.JUMP)
	_ticks(8)
	var mark := body.landing
	while not body.ground:
		_ticks(1)
	if _game.arena.delta(mark, body.center()).length() > 6.0 or body.landing.is_finite() or body.prey >= 0:
		_fail("They come down %.0f px from where the mark was" % _game.arena.delta(mark, body.center()).length())


# The first one hops this way, and the other one does what they do about it, tick by tick. Returns whether it ends on their
# head.
func _hop_at(way: Vector2, answer := Callable()) -> bool:
	_steer(0, way)
	_ticks(2)
	_press(0, Controls.JUMP)
	for tick: int in 32:
		if answer:
			answer.call(tick)
		_ticks(1)
		if &"stomp" in _said:
			return true
	return false


# What flies level sticks in a cliff that's higher than the hand that threw it. It passes over every hill and hits whoever
# is further down, and from higher up it's faster.
func _check_throws() -> void:
	_pair(Vector2(-150, 0), Vector2(150, 0), [PLATEAU])
	_throw_at(0, 1)
	_ticks(30)
	var sword := _game.fighters[0].sword
	if sword.state != Sword.State.STUCK or absf(sword.point().x - PLATEAU.position.x) > 20 or _game.fighters[1].hp <= 0:
		_fail("Thrown at a cliff it's at %s, and whoever stands on top has %d hp" % [sword.point(), _game.fighters[1].hp])
	if &"dig" not in _said:
		_fail("Thrown into a cliff it takes no rock out of it")
	var above := _flight(Vector2(150, 0), Vector2(-150, 0), [PLATEAU])
	var level := _flight(Vector2(-150, 0), Vector2(150, 0))
	# Both on a slope that starts right at their feet.
	var uphill := _flight(Vector2(-150, 0), Vector2(150, 0), [], func(at: Vector2) -> float: return clampf(0.25 * (at.x - 480), 0, 80))
	if above < level + 5.0 or level < uphill + 5.0:
		_fail("In 10 ticks a throw gets %.0f px far from above, %.0f on the flat and %.0f uphill" % [above, level, uphill])


# How far a throw from here at somebody there has got after 10 ticks. In the end it gets them.
func _flight(from: Vector2, to: Vector2, rocks: Array[Rect2] = [], hill := Callable()) -> float:
	_pair(from, to, rocks, hill)
	_throw_at(0, 1, 420.0)
	_ticks(10)
	var far := _game.arena.delta(_game.fighters[0].center(), _game.fighters[0].sword.pos).length()
	_ticks(30)
	if _game.fighters[1].hp > 0:
		_fail("A throw from %s doesn't get to somebody at %s" % [from, to])
	return far


# A sword that bounces off a cliff goes on along it. It doesn't come straight back.
func _check_bounce() -> void:
	_pair(Vector2(-150, -60), Vector2(-300, 200), [PLATEAU])
	_equip(0, Perks.Perk.BOUNCE)
	_game.controls.seats[0].aim = Vector2(2, 1).normalized()
	_press(0, Controls.THROW)
	for tick: int in 40:
		_ticks(1)
		if &"ricochet" in _said:
			break
	var way := _game.fighters[0].sword.way
	if &"ricochet" not in _said or way.x > -0.7 or way.y < 0.2:
		_fail("Off a cliff on its right a sword that came down from the left flies towards %s" % way)


# A sword that comes down on open ground sticks there, whatever it could go through. One that bounces skips on the way it
# was going.
func _check_landings() -> void:
	for perk: Perks.Perk in [Perks.Perk.PIERCE, Perks.Perk.BOUNCE]:
		_pair(Vector2(-300, 0), Vector2(-300, 250))
		_equip(0, perk)
		# Not straight ahead, or it'd come round the canyon to whoever threw it.
		_game.controls.seats[0].aim = Vector2(5, -1).normalized()
		_wind_up(0, 500.0)
		var sword := _game.fighters[0].sword
		var far := 0.0
		for tick: int in 180:
			_ticks(1)
			if sword.state == Sword.State.FLYING:
				far += _game.arena.delta(sword.last, sword.pos).length()
		var wanted := [1100.0, 1700.0] if perk == Perks.Perk.BOUNCE else [400.0, 600.0]
		if sword.state != Sword.State.STUCK or far < wanted[0] or far > wanted[1]:
			_fail("With %s a throw over open ground gets %.0f px far and is then in state %d" % [Perks.NAMES[perk], far, sword.state])


# From the foot of a cliff a slash doesn't get to the top, but it does the other way round.
func _check_slash() -> void:
	for up: bool in [false, true]:
		_pair(Vector2(-26, 0), Vector2(26, 0), [PLATEAU])
		_aim(0 if up else 1)
		_press(0 if up else 1, Controls.ATTACK)
		_ticks(8)
		if (_game.fighters[1 if up else 0].hp > 0) != up:
			_fail("A slash %s a cliff %s" % ["up" if up else "down", "hits nobody" if not up else "gets them"])


# In here a slash gets as far to every side, and a thrown sword gets whoever it goes through on the picture: everybody looks taller than
# where they stand.
func _check_what_you_see() -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		for far: float in [60.0, 68.0]:
			_pair(Vector2.ZERO, way * far)
			_aim(0)
			_press(0, Controls.ATTACK)
			for tick: int in 10:
				_game.fighters[0].center_on(MIDDLE)
				_ticks(1)
			if (_game.fighters[1].hp <= 0) != (far < 64):
				_fail("A slash at somebody %v away %s" % [way * far, "gets them" if _game.fighters[1].hp <= 0 else "doesn't get there"])
	for beside: float in [-52.0, -36.0, 36.0, 52.0]:
		_pair(Vector2(-120, 0), Vector2(120, beside))
		_game.controls.seats[0].source = Controls.WASD
		_game.controls.seats[0].aim = Vector2.RIGHT
		_wind_up(0, 400.0)
		_ticks(30)
		if (_game.fighters[1].hp <= 0) != (absf(beside) < 40):
			_fail("A throw %d px beside somebody %s" % [beside, "gets them" if _game.fighters[1].hp <= 0 else "misses"])


# A throw that's sent back goes to whoever threw it, however much lower they are.
func _check_parry() -> void:
	_pair(Vector2(-110, 40), Vector2(110, -40), [], func(at: Vector2) -> float: return clampf(0.3 * (at.x - 540), 0, 60))
	_throw_at(0, 1)
	_ticks(8 + DRAWN)
	_aim(1)
	_press(1, Controls.ATTACK)
	_ticks(40)
	if &"parry" not in _said or _game.fighters[0].hp > 0 or _game.fighters[1].hp <= 0:
		_fail("Whoever threw a sword that was sent back has %d hp left, and what happened is %s" % [_game.fighters[0].hp, _said])


# Cut with their sword in hand, they only lose hold of it. It flies off past whoever did it, whichever way that is, and
# they get it back by touching it.
func _check_disarm() -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2(-1, -1).normalized()]:
		_pair(way * -25, way * 25)
		_game.rules.disarms = true
		var body := _game.fighters[1]
		_aim(0)
		_press(0, Controls.ATTACK)
		_ticks(60)
		var gone := _game.arena.delta(MIDDLE, body.sword.pos)
		if body.hp <= 0 or &"disarm" not in _said or body.sword.state != Sword.State.STUCK or gone.dot(way) > -60:
			_fail("Cut towards %s with their sword in hand, they have %d hp and it's at %s" % [way, body.hp, gone])
		body.center_on(body.sword.pos)
		_ticks(1)
		if not body.sword.in_hand():
			_fail("They can't pick it up again")


# A sword that whirls overhead is out of reach, except in a hop. And a computer has to find out first where its own went.
func _check_lost() -> void:
	var took := [0, 0]
	for hops: int in 2:
		_pair(Vector2(-200, 0), Vector2(200, 0))
		var body := _game.fighters[0]
		_game._knock_away(body.sword, body.center(), Vector2.ZERO, Series.DISARM_LOSS)
		if hops:
			_press(0, Controls.JUMP)
		while not body.sword.in_hand() and took[hops] < 90:
			_ticks(1)
			took[hops] += 1
	if took[0] < 23 or took[1] > 17:
		_fail("A sword overhead is back in their hand after %d ticks, or %d if they hop for it" % took)
	var backs := PackedFloat64Array()
	for key: int in 12:
		_pair(Vector2(240, 0), Vector2(40, 0))
		_game.elapsed = 5.0
		_game.controls.seats[1].assign(Controls.CPU)
		var brain := Cpu.new(key, 1, Rules.Skill.TRY_HARD)
		var body := _game.fighters[1]
		brain.drive(STEP, _game, body, _game.controls.seats[1])
		# Neither of them can end the round.
		body.protection = 5.0
		_game.fighters[0].protection = 5.0
		_game._knock_away(body.sword, body.center(), Vector2.LEFT, Series.DISARM_LOSS)
		var gone := 0.0
		while not body.sword.in_hand() and gone < 4.0:
			brain.drive(STEP, _game, body, _game.controls.seats[1])
			_ticks(1)
			gone += STEP
		backs.append(gone)
	backs.sort()
	if backs[5] < 0.45 or backs[11] > 4.0:
		_fail("Half of the computers have a sword they've just lost back after %.2f s, and all of them after %.1f s" % [backs[5], backs[11]])


# Once the walls close in, a lost sword flies home by itself, over whatever is in its way.
func _check_called() -> void:
	_pair(Vector2(-150, 0), Vector2(60, 0), [PLATEAU])
	var body := _game.fighters[0]
	body.sword.drop(MIDDLE + Vector2(300, 100))
	_game.elapsed = _game.walls_from - 0.5
	_ticks(25)
	if body.sword.state != Sword.State.STUCK:
		_fail("A sword they've dropped is in state %d" % body.sword.state)
	_ticks(60)
	if not body.sword.in_hand():
		_fail("A lost sword is still %.0f px away from them, a second after the walls have started" % (
			_game.arena.delta(body.center(), body.sword.pos).length()))


# Whoever holds Throw has the sword they've thrown back there too, from below a cliff and from down in a pit. It cuts whoever is
# in between, so nobody stands over a pit for long.
func _check_called_back() -> void:
	for sunk: bool in [false, true]:
		var rocks: Array[Rect2] = []
		if not sunk:
			rocks.append(PLATEAU)
		_pair(Vector2.ZERO if sunk else Vector2(-150, 0), Vector2(60, 0), rocks)
		if sunk:
			_dig_pit(Vector2.ZERO)
		var body := _game.fighters[0]
		body.sword.drop(MIDDLE + Vector2(250, 0))
		body.sword.thrown = true
		_ticks(30)
		_said.clear()
		_game.controls.seats[0].button(Controls.THROW, true)
		_ticks(70)
		var told := _said.filter(func(kind: StringName) -> bool: return kind in [&"whistle", &"recall", &"ko", &"fetch"])
		if told != [&"whistle", &"recall", &"ko", &"fetch"] or Slopes.sunk(body) != sunk:
			_fail("Somebody %s calls the sword they've thrown: %s" % ["down in a pit" if sunk else "below a cliff", told])


# A punch goes at whoever it can get, if they're roughly where it's aimed or right up close. A dash or a hop gets them out of
# its way, and down in a pit it doesn't get anybody.
func _check_fists() -> void:
	for case: Array in [["35° off", 90, 35, 0, true], ["60° off", 90, 60, 0, false], ["right behind them", 14, 180, 0, true],
			["who dashes off", 90, 0, Controls.DODGE, false], ["who hops", 90, 0, Controls.JUMP, false], ["down in a pit", 60, 0, -1, false]]:
		_pair(Vector2.ZERO, Vector2(case[1], 0))
		_game.fighters[0].sword.drop(MIDDLE + Vector2(-300, 200))
		if case[3] < 0:
			_dig_pit(Vector2(case[1], 0))
		_game.controls.seats[0].aim = Vector2.from_angle(deg_to_rad(case[2]))
		_press(0, Controls.ATTACK)
		_ticks(4)
		if case[3] > 0:
			_steer(1, Vector2.DOWN)
			_press(1, case[3])
		_ticks(20)
		if (&"knock" in _said) != case[4]:
			_fail("A punch %s somebody %s" % ["misses" if case[4] else "gets", case[0]])


# Whoever runs, is punched or is cut into a pit drops to its floor and gets out again when they steer. So does anybody a wall
# comes for. A hop and a dash go over it, and nobody gets in by a blow of their own.
func _check_pits() -> void:
	for how: String in ["run", "hop", "dash", "punch", "cut", "wall"]:
		_pair(Vector2(-75, 0), Vector2({"punch": -28, "cut": -28, "wall": 35}.get(how, -120), 0))
		_game.rules.disarms = true
		_dig_pit(Vector2(30, 0))
		var relief := _game.arena.relief
		var other := _game.fighters[0]
		var body := _game.fighters[1]
		match how:
			"punch", "cut":
				if how == "punch":
					other.sword.drop(MIDDLE + Vector2(-300, 200))
				_aim(0)
				_press(0, Controls.ATTACK)
			"wall":
				body.bounce(-1.0)
			_:
				other.center_on(MIDDLE + Vector2(-200, 100))
				_steer(1, Vector2.RIGHT)
		var lowest := INF
		var under := 0
		for tick: int in 110:
			if tick == 16 and how in ["hop", "dash"]:
				_press(1, Controls.JUMP if how == "hop" else Controls.DODGE)
			lowest = minf(lowest, body.height)
			_ticks(1)
			under += int(Slopes.sunk(body))
			if body.reel > 0.0 or body.daze > 0.0:
				_steer(1, Vector2.RIGHT)
			if other.height < 0.0:
				_fail("With a %s they get into a pit themselves" % how)
				break
			if under and not Slopes.sunk(body) and body.ground:
				break
		var clears := how in ["hop", "dash"]
		if (lowest > -1.0) != clears or (not clears and lowest != -Relief.DEEP):
			_fail("With a %s over a pit they get as low as %.0f px" % [how, lowest])
		if _said.count(&"tumble") != int(how in ["run", "punch", "cut"]):
			_fail("With a %s they fall into a pit %d times" % [how, _said.count(&"tumble")])
		if under > 75 or Slopes.sunk(body) or relief.pit_at(body.center()) or not body.ground:
			_fail("With a %s into a pit they're down there for %.2f s, and then %.0f px high at %s" % [how, under * STEP, body.height,
				_game.arena.delta(MIDDLE, body.center())])
	# A blow that's only roughly at one sends them in as well.
	for turn: int in [0, 50, 75]:
		_pair(Vector2(-47, 0), Vector2.ZERO)
		_dig_pit(Vector2.from_angle(deg_to_rad(turn)) * 90.0)
		_game.fighters[0].sword.drop(MIDDLE + Vector2(-300, 200))
		_aim(0)
		_press(0, Controls.ATTACK)
		_ticks(60)
		if (&"tumble" in _said) != (turn < 57):
			_fail("A punch that goes %d degrees past the middle of a pit %s them in" % [turn, "sends" if &"tumble" in _said else "doesn't send"])
	# Two in the same one lie side by side, where the near edge doesn't hide them.
	_pair(Vector2(0, 20), Vector2(0, 30))
	_dig_pit(Vector2.ZERO)
	_ticks(30)
	var spots: Array = _game.fighters.map(func(body: Fighter) -> Vector2: return _game.arena.delta(MIDDLE, body.center()))
	if spots[0].distance_to(spots[1]) < Slopes.ELBOWS - 1.0 or maxf(spots[0].y, spots[1].y) > 0.1:
		_fail("Two who are in the same pit lie at %s" % [spots])
	# Nobody starts in one.
	var newcomer := Fighter.new(1, 1, MIDDLE + Vector2(20, 5), _game.arena)
	if _game.arena.relief.pit_at(newcomer.center()) or newcomer.height != 0.0:
		_fail("Somebody starts in a pit, at %s" % _game.arena.delta(MIDDLE, newcomer.center()))


# Whoever presses Jump just as they reach the bottom of a pit springs straight out of it the way they steer, dazed or not, and
# onto a head if there is one. They have one try. Too soon, too late or by hammering it they stay down there.
func _check_kips() -> void:
	for keys: bool in [false, true]:
		var lands := _knock_in([], keys)
		# When it says it's time for it, that's true from the first moment to the last.
		var first := _ripe[0] + 1 - lands
		var last := _ripe[-1] + 1 - lands
		if last - first < 12:
			_fail("They have only %d ticks to press Jump as they come down in a pit" % (last - first + 1))
		for case: Array in [["just before", [-6], true], ["too soon before", [-14], false], ["just after", [4], true],
				["too long after", [10], false], ["again and again around", range(-20, 20, 4), false],
				["at the first chance before", [first], true], ["at the last chance after", [last], true], ["one moment too late after", [last + 1], false]]:
			_knock_in(case[1].map(func(tick: int) -> int: return lands + tick), keys)
			var body := _game.fighters[1]
			var off := _game.arena.delta(MIDDLE + Vector2(30, 0), body.center())
			if _said.count(&"kip") != int(case[2]) or Slopes.sunk(body) == case[2] or (case[2] and (off.y < Relief.PIT or absf(off.x) > 13.0)):
				_fail("With Jump %s they reach the bottom of a pit they spring out %d times and are at %s then, %.0f px high" \
						% [case[0], _said.count(&"kip"), off, body.height])
			if case[1][0] < first and _ripe:
				_fail("With Jump %s they reach the bottom of a pit it's still time for it afterwards" % case[0])
	var lands := _knock_in([])
	_knock_in([lands - 3], false, Vector2.LEFT)
	_ticks(20)
	if &"stomp" not in _said or _game.fighters[0].hp > 0:
		_fail("Out of a pit they don't spring onto the head of whoever has punched them in")
	# Computers do it as well, the better they are the more often, and mostly onto that head.
	var sprung := [0, 0]
	var heads := 0
	for key: int in 16:
		for skill: int in [Rules.Skill.CHILLER, Rules.Skill.CRACKED]:
			_knock_in([], false, Vector2.ZERO, Cpu.new(key, 1, skill))
			sprung[int(skill == Rules.Skill.CRACKED)] += _said.count(&"kip")
			heads += int(&"kip" in _said and &"stomp" in _said)
	if sprung[0] > 6 or sprung[1] < 11 or heads < (sprung[0] + sprung[1]) * 0.7:
		_fail("Of 16 times CHILLER springs out of a pit %d times and CRACKED %d times, %d of them onto a head" % (sprung + [heads]))


# Nobody starts right in front of a pit. Half a second straight ahead or at somebody else, and they're still running. There are
# pits all the same.
func _check_starts() -> void:
	var bare := 0
	for key: int in 24:
		var rules := _rules()
		rules.tilt = Rules.Tilt.ALWAYS
		rules.wide = key % 2 == 0
		_open(key, 2 + key % 3, rules)
		bare += int(_game.arena.relief.pits.is_empty())
		for tick: int in 30:
			for body: Fighter in _game.fighters:
				var other := _game.fighters[(body.id + 1) % _game.fighters.size()]
				_steer(body.id, Vector2(body.facing, 0) if key < 12 else Slopes.towards(body, other).normalized())
			_ticks(1)
			for body: Fighter in _game.fighters:
				if Slopes.sunk(body):
					_fail("Seed %d: P%d runs %s and is in a pit after %.2f s" % [key, body.id + 1, "ahead" if key < 12 else "at the next one", tick * STEP])
					return
	if bare > 1:
		_fail("%d of 24 maps have no pit" % bare)


# Punch the second one into a pit. From the blow on they press Jump in these ticks and steer this way, unless a computer plays
# for them. Returns the tick they reach the bottom in. It's a third of a second after that when this ends, or with a computer
# as soon as it could have come down again.
func _knock_in(presses: Array, keys := false, way := Vector2.DOWN, brain: Cpu = null) -> int:
	_pair(Vector2(-75, 0), Vector2(-28, 0))
	_dig_pit(Vector2(30, 0))
	_game.fighters[0].sword.drop(MIDDLE + Vector2(-300, 200))
	_aim(0)
	_press(0, Controls.ATTACK)
	var body := _game.fighters[1]
	var seat := _game.controls.seats[1]
	if keys or brain:
		seat.assign(Controls.WASD if keys else Controls.CPU)
	for tick: int in 30:
		if body.daze <= 0.0:
			_ticks(1)
	if keys:
		_key(KEY_S, true)
	elif not brain:
		_steer(1, way)
	var lands := -1
	_ripe.clear()
	for tick: int in 110:
		if brain:
			if _game.phase == Series.Phase.PLAY:
				brain.drive(STEP, _game, body, seat)
		elif tick in presses and keys:
			_key(KEY_SPACE, true)
			_key(KEY_SPACE, false)
		elif tick in presses:
			_press(1, Controls.JUMP)
		_ticks(1)
		if Slopes.ripe(body):
			_ripe.append(tick)
		if lands < 0 and &"tumble" in _said:
			lands = tick
		if lands < 0 and body.daze > 0.0 and body.landing.is_finite() != (_game.arena.relief.pit_at(body.center()) != null):
			_fail("Whoever is punched into a pit sees where they come down only %s" % ("before it" if body.landing.is_finite() else "after it"))
			break
		if lands >= 0 and tick >= lands + (45 if brain else 20):
			break
	return lands


# From down in a pit nobody can slash, throw or get hold of their sword. Whoever is up at its edge gets at them, and so does
# a throw. A sword that comes down over one ends up beside it, and one that blows up tears the ground open.
func _check_pit_swords() -> void:
	for how: String in ["slash", "slash up", "throw", "slash from below", "throw from below"]:
		_pair(Vector2(0, 51) if "up" in how else Vector2(-51 if "slash" in how else -200, 0), Vector2(0, -30))
		_dig_pit(Vector2.ZERO)
		var body := _game.fighters[1]
		var who := int("below" in how)
		if "throw" in how:
			_throw_at(who, 1 - who)
		else:
			_aim(who)
			_press(who, Controls.ATTACK)
		_ticks(30)
		if who and (_game.fighters[0].hp <= 0 or &"slash" in _said or &"throw" in _said or not body.sword.in_hand()):
			_fail("With a %s they do something out of a pit: %s" % [how, _said])
		if not who and body.hp > 0:
			_fail("A %s doesn't get whoever is in a pit" % how)
	_pair(Vector2(-300, 0), Vector2.ZERO)
	_dig_pit(Vector2.ZERO)
	var climber := _game.fighters[1]
	climber.sword.drop(MIDDLE + Vector2(10, 0))
	_ticks(40)
	var far := _game.arena.delta(MIDDLE, climber.sword.pos).length()
	if climber.sword.state != Sword.State.STUCK or far < Relief.PIT or far > Relief.PIT + 40.0:
		_fail("A sword that comes down over a pit is in state %d, %.0f px from its middle" % [climber.sword.state, far])
	_steer(1, _game.arena.delta(climber.center(), climber.sword.pos).normalized())
	for tick: int in 40:
		_ticks(1)
		if climber.sword.in_hand():
			break
	if Slopes.sunk(climber) or not climber.sword.in_hand():
		_fail("They get out of a pit past their sword and don't have it")
	climber.sword.plant(MIDDLE + Vector2(5, 3))
	if _game.arena.relief.pit_at(climber.sword.pos):
		_fail("A sword that's put up over a pit stands in it")
	_pair(Vector2(-200, 0), Vector2(300, 200))
	_equip(0, Perks.Perk.BLAST)
	_game.controls.seats[0].aim = Vector2(5, -1).normalized()
	_press(0, Controls.THROW)
	for tick: int in 180:
		_ticks(1)
		if &"boom" in _said:
			break
	_ticks(60)
	var pits := _game.arena.relief.pits
	if pits.size() != 1 or _said.count(&"pit") != 1 or pits[0].bottom != -Relief.DEEP or not _game.arena.relief.changes:
		_fail("A sword that blows up in the open leaves %d pits" % pits.size())
	elif _game.arena.relief.pit_at(_game.fighters[0].sword.pos):
		_fail("The sword that tore it open is still over the pit")
	_game.perks.prize = Perks.Prize.new(pits[0].at if pits else MIDDLE, Perks.Perk.GIANT)
	_game.perks._world = Rules.World.NORMAL
	_ticks(1)
	if _game.arena.relief.pit_at(_game.perks.prize.center(), 20.0):
		_fail("A power-up that was there before it fell hangs over a pit")


# The walls throw people back in there too.
func _check_ropes() -> void:
	var line := MIDDLE.x - Series.RING
	for dashes: bool in [false, true]:
		_pair(Vector2(-Series.RING + 10, 0), Vector2(150, 0))
		var body := _game.fighters[0]
		_game.elapsed = _game.walls_from + 9.0
		_steer(0, Vector2.LEFT)
		if dashes:
			_press(0, Controls.DODGE)
		var out := INF
		var back := 0.0
		for tick: int in 60:
			_ticks(1)
			out = minf(out, body.center().x)
			back = maxf(back, body.center().x)
		if body.hp <= 0 or out > line or out < line - 16 or back < line + 50:
			_fail("After a %s into a wall at %.0f they get from %.0f to %.0f" % ["dash" if dashes else "run", line, out, back])


# On the keyboard W runs up the map there, and Space hops instead of dashing.
func _check_keys() -> void:
	_pair(Vector2.ZERO, Vector2(300, 0))
	var body := _game.fighters[0]
	_game.controls.seats[0].assign(Controls.WASD)
	_key(KEY_W, true)
	_ticks(20)
	if body.center().y > MIDDLE.y - 60 or not body.ground:
		_fail("With W they get to %s%s" % [body.center(), "" if body.ground else " in a hop"])
	_key(KEY_SPACE, true)
	_ticks(3)
	if body.ground or body.dash > 0:
		_fail("Space doesn't make them hop")
	_ticks(40)
	_key(KEY_SHIFT, true)
	_ticks(2)
	if body.dash <= 0:
		_fail("Shift doesn't make them dash")


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	_game.controls.feed(event, false)


# Moving somebody by hand stops at rock while it stands, and goes over it while it lies there.
func _check_slide() -> void:
	for lies: bool in [false, true]:
		_pair(Vector2(-60, 0), Vector2(300, 0), [PLATEAU], Callable(), lies)
		var body := _game.fighters[0]
		var stopped := body.slide(Vector2(100, 0))
		if stopped == lies or (body.center().x > PLATEAU.position.x) != lies or (body.height > 30) != lies:
			_fail("%s it slides them to %s" % ["Lying" if lies else "Standing", body.center()])


# Whoever is close to the top shows at the bottom as well, just one map further on. Leaning back mustn't change that, and
# the higher up they are the sooner it begins.
func _check_copies() -> void:
	var eye := Vector3(20, -12, 40)
	var flat := Overlay.new()
	var crew := Actors.new()
	for case: Array in [[false, 0.0, -290.0], [true, 0.0, -290.0], [true, 110.0, -170.0]]:
		_pair(Vector2(0, case[2]), Vector2(200, 0), [], Callable(), case[0])
		_game.fighters[0].height = case[1]
		flat.series = _game
		flat.arena = _game.arena
		crew.show_match(flat)
		crew.line_up(eye)
		var model := crew._models[0]
		var spots: Array[Vector2] = []
		for one: Node3D in [model._inner] + model._echoes:
			if one.visible:
				var at := model.transform * one.transform.origin
				at = eye.lerp(at, eye.z / (eye.z - at.z))
				spots.append(Vector2(at.x, -at.y) * Actors.FighterModel.UNIT)
		if spots.size() != 2 or (spots[1] - spots[0]).distance_to(Vector2(0, _game.arena.height)) > 0.5:
			_fail("Close to the top, lying %s and %.0f px up, somebody shows at %s" % [case[0], case[1], spots])
	crew.free()
	flat.free()


# Boots take somebody a good way further at once when they come down on a head, and the camera has already moved that tick.
# Even at the very edge of the picture that doesn't bring the only one at the controls up at the other end.
func _check_rim() -> void:
	for way: int in [-1, 1]:
		_pair(Vector2.ZERO, Vector2(0, 23 * way))
		_game.controls.seats[1].assign(Controls.CPU)
		var body := _game.fighters[0]
		# From higher up it takes them further down the picture, from lower down further up.
		body.height = 50.0 if way > 0 else 30.0
		body.rising = -300.0
		body.ground = null
		var track := _game._framing._down
		track.focus = body.center().y - Relief.RISE * body.height - (track.reach - Series.Framing.BRINK) * way
		track.goal = track.focus
		track.slack = 0.0
		_game._framing._show(_game.arena)
		for tick: int in 30:
			_ticks(1)
			if (_shown(body).y - Arena.SCREEN.y * 0.5) * way < 0:
				_fail("Coming down on a head at the edge brings P1 up at %s" % _shown(body))
				break
		if &"stomp" not in _said:
			_fail("P1 misses the head at the %s edge" % ["lower" if way > 0 else "upper"])


# With two at the controls the picture can go past one of them, who then leaves it at one end and turns up at the other. If
# the other one dies while it's on its way, it comes back to whoever is left instead of sticking with them at its very edge.
func _check_left_alone() -> void:
	for way: int in [-1, 1]:
		_pair(Vector2.ZERO, Vector2(200, 0))
		_game.controls.seats[1].assign(Controls.CPU)
		var body := _game.fighters[0]
		var track := _game._framing._down
		track.focus = body.center().y - (track.reach - Series.Framing.BRINK) * way
		track.goal = track.focus - 180.0 * way
		_game._framing._show(_game.arena)
		_ticks(90)
		var off := absf(_shown(body).y - Arena.SCREEN.y * 0.5)
		if off > Series.Framing.REST_DOWN + 5.0:
			_fail("Left alone at the %s of the picture, P1 is still %.0f px off its middle 1.5 s later" % ["top" if way < 0 else "bottom", off])


# A round can end just before the canyon gets up. Then it stays down, and the picture doesn't jump.
func _check_over() -> void:
	for left: float in [0.9, 0.3, 0.06, 0.02]:
		_pair(Vector2(-20, -200), Vector2(20, -200))
		var track := _game._framing._down
		track.focus -= 150.0
		track.goal = track.focus
		_game._framing._show(_game.arena)
		_aim(0)
		_press(0, Controls.ATTACK)
		for tick: int in 60:
			_ticks(1)
			if _game.phase == Series.Phase.RESULT:
				break
		if _game.phase != Series.Phase.RESULT:
			_fail("Nobody has won that round")
		_game.arena.world_left = left
		_ticks(70)


# It drops away under them, its landing throws them where they all show and nobody's in reach of anybody, they come down
# there, and it lifts them all off before it stands again. In between the camera goes round the map with the only one at the
# controls. With four of them, it goes neither up nor down.
func _check_fall() -> void:
	for key: int in 4:
		var rules := _rules()
		rules.wide = key % 2 == 0
		_open(key, 4, rules)
		var alone := key < 3
		for id: int in range(1, 4):
			if alone:
				_game.controls.seats[id].assign(Controls.CPU)
		var arena := _game.arena
		_ticks(20)
		if key in [1, 2]:
			# All of them in one place in a corner of the picture, and a sword there as well.
			var corner := arena.view.affine_inverse() * Vector2(Arena.SCREEN.x - 9, 9)
			for body: Fighter in _game.fighters:
				body.center_on(corner)
			_game.swords[3].drop(arena.wrap_point(corner))
		_game._change_world(Rules.World.TILT, _game.fighters[0])
		var zoom := arena.view.x.x
		while arena.turn:
			_ticks(1)
			# Up to then they only come in from the side of the picture.
			if arena.tilt < Arena.SLAM and _game.fighters.any(func(body: Fighter) -> bool:
					return arena.delta(arena.turn.hung[body.id], body.center()).length() > Arena.WHOLE + 0.01):
				_fail("Seed %d: they fly off before it has landed" % key)
				break
		for body: Fighter in _game.fighters:
			var under := arena.relief.at(body.center())
			if absf(body.height - under - Slopes.DROP) > 0.01 or body.ground:
				_fail("Seed %d: once it's down P%d is %.0f px above the ground" % [key, body.id + 1, body.height - under])
			# From above they show 54 px tall and 24 wide.
			var feet := _shown(body)
			if not Rect2(Vector2.ZERO, Arena.SCREEN).encloses(Rect2(feet - Vector2(12, 54) * zoom, Vector2(24, 54) * zoom)):
				_fail("Seed %d: once it's down the edge of the picture cuts P%d in two at %s" % [key, body.id + 1, feet])
			for other: Fighter in _game.fighters.slice(0, body.id):
				var way := arena.delta(other.center(), body.center())
				var shown := way - Vector2(0, Relief.RISE * (body.height - other.height))
				if way.length() < 64 or shown.length() < 44:
					_fail("Seed %d: once it's down P%d is %.0f px from P%d and shows %.0f px away" % [key, body.id + 1, way.length(), other.id + 1, shown.length()])
		for sword: Sword in _game.swords:
			var at := (arena.view * sword.pos + arena.rise * sword.height).posmodv(Arena.SCREEN)
			if not sword.in_hand() and not Rect2(Vector2.ZERO, Arena.SCREEN).grow(-16).has_point(at):
				_fail("Seed %d: a lost sword is at %s once it's down" % [key, at])
		_ticks(20)
		for body: Fighter in _game.fighters:
			if not body.ground or absf(body.height - arena.relief.under(body.center())) > 0.01:
				_fail("Seed %d: P%d hasn't come down" % [key, body.id + 1])
			if arena.relief.pit_at(body.center()):
				_fail("Seed %d: P%d has come down in a pit" % [key, body.id + 1])
		for id: int in 4:
			_steer(id, Vector2.DOWN)
		arena.world_left = 3.2
		var farthest := 0.0
		while not arena.turn:
			_ticks(1)
			farthest = maxf(farthest, absf(arena.slid))
		if farthest < 150 if alone else farthest > 0:
			_fail("Seed %d: everybody runs down the map, and the camera goes %.0f px" % [key, farthest])
		for id: int in 4:
			_steer(id, Vector2.ZERO)
		while arena.turn.progress < Slopes.LIFT_OFF:
			_ticks(1)
		for body: Fighter in _game.fighters:
			if absf(body.height - arena.relief.at(body.center()) - Slopes.DROP) > 0.01:
				_fail("Seed %d: it gets up while P%d still stands on it" % [key, body.id + 1])
		while arena.turn:
			_ticks(1)
		if _game.fighters.any(func(body: Fighter) -> bool: return body.height != 0.0):
			_fail("Seed %d: somebody still has a height while it stands" % key)


# Computers size each other up before anybody makes a move, and they don't throw at a cliff that's in the way.
func _check_computers() -> void:
	_pair(Vector2(-160, 0), Vector2(160, 0))
	var brains := _brains(3)
	for tick: int in 420:
		_think(brains)
		if tick < 60 and (&"throw" in _said or &"slash" in _said):
			_fail("A computer goes for them after %.1f s" % _game.elapsed)
			break
	if &"throw" not in _said and &"slash" not in _said:
		_fail("Two computers haven't made a move in 7 s")
	_pair(Vector2(-200, 0), Vector2(200, 0))
	brains = _brains(3)
	_game.perks.prize = Perks.Prize.new(MIDDLE + Vector2(-150, 160), Perks.Perk.GIANT)
	for tick: int in 120:
		_think(brains)
	if &"perk" not in _said:
		_fail("In 2 s no computer has got to a power-up that's 220 px away")
	var rocks: Array[Rect2] = []
	for blocked: bool in [false, true]:
		if blocked:
			rocks.append(PLATEAU)
		_pair(Vector2(-150, 0), Vector2(150, 0), rocks)
		if Slopes.clear(_game.fighters[0], _game.fighters[1]) == blocked or not Slopes.clear(_game.fighters[1], _game.fighters[0]):
			_fail("With%s a cliff in the way they get it wrong whether a throw would get there" % ("" if blocked else "out"))


# Whoever stands there without a sword doesn't for long. No computer slashes at somebody it can't hurt yet, and none gets
# caught by the walls while it's busy.
func _check_hunt() -> void:
	var slowest := 0.0
	for key: int in 12:
		_pair(Vector2(-130, 0), Vector2(130, 0))
		_game.elapsed = 5.0
		var brain := Cpu.new(key, 0)
		var rival := _game.fighters[1]
		rival.sword.drop(MIDDLE + Vector2(420, 0))
		rival.protection = 0.8
		var ticks := 0
		while rival.hp > 0 and ticks < 300:
			ticks += 1
			var safe := rival.protection > 0.2
			brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
			_ticks(1)
			if safe and &"slash" in _said:
				_fail("Seed %d: a computer slashes at somebody it can't hurt for another %.1f s" % [key, rival.protection])
				break
		slowest = maxf(slowest, ticks * STEP)
	if slowest > 3.0:
		_fail("A computer takes %.1f s to get somebody without a sword who just stands there" % slowest)
	var caught := 0
	for key: int in 12:
		_pair(Vector2(-460, 0), Vector2(-300, 60))
		_game.elapsed = 20.0
		var brains := _brains(key)
		while _game.phase == Series.Phase.PLAY:
			_think(brains)
		caught += int(_game.fighters.any(func(body: Fighter) -> bool: return body.ko_how == &"walls"))
	if caught > 1:
		_fail("The walls get somebody in %d of 12 duels" % caught)


# Somebody stands there and slashes into nothing until their sword goes out. That long a computer keeps off, and then it goes for them.
func _check_keeping_off() -> void:
	var waited := 0
	var got := 0
	for key: int in 24:
		_pair(Vector2(-75, 0), Vector2(75, 0))
		_game.elapsed = 5.0
		var brain := Cpu.new(key, 1)
		_game.controls.seats[1].assign(Controls.CPU)
		var body := _game.fighters[0]
		var nearest := INF
		for tick: int in 105:
			if tick % 19 == 0 and tick < 57:
				_aim(0)
				_press(0, Controls.ATTACK)
			if _game.phase == Series.Phase.PLAY and _game.fighters[1].hp > 0:
				brain.drive(STEP, _game, _game.fighters[1], _game.controls.seats[1])
			_ticks(1)
			if tick < 47:
				nearest = minf(nearest, _game.arena.delta(body.center(), _game.fighters[1].center()).length())
		waited += int(nearest > 80.0)
		got += int(body.hp <= 0)
	print("Computers keep off somebody who slashes into nothing %d times of 24, and get them %d times" % [waited, got])


# On the way to its sword a computer goes round a pit or hops over it.
func _check_detour() -> void:
	for key: int in 12:
		_pair(Vector2(-150, 0), Vector2(-150, -190))
		_dig_pit(Vector2.ZERO)
		_game.fighters[0].sword.plant(MIDDLE + Vector2(150, 0))
		var brain := Cpu.new(key, 0)
		for tick: int in 120:
			brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
			_ticks(1)
		if &"tumble" in _said or not _game.fighters[0].sword.in_hand():
			_fail("Computer %d %s on the way to its sword" % [key, "falls into a pit" if &"tumble" in _said else "gets stuck"])


# Without its sword a computer goes at whoever is in its way, with its boots or its fists. And if there's a pit behind them,
# that's where they end up.
func _check_bare() -> void:
	for pit: bool in [false, true]:
		var many := 0
		for key: int in 12:
			_pair(Vector2(-150, 0), Vector2.ZERO)
			if pit:
				_dig_pit(Vector2(70, 0))
			_game.fighters[0].sword.drop(MIDDLE + Vector2(300, 60))
			var brain := Cpu.new(key, 0)
			for tick: int in 120:
				if _game.phase == Series.Phase.PLAY:
					brain.drive(STEP, _game, _game.fighters[0], _game.controls.seats[0])
				_ticks(1)
			many += int(&"tumble" in _said if pit else &"stomp" in _said or &"knock" in _said)
		if many < 6:
			_fail("Without a sword only %d of 12 computers %s" % [many, "send somebody into the pit behind them" if pit else "get at somebody in their way"])


# Somebody without a sword runs up to a computer that's minding its own business, and hops at its head. CRACKED mostly gets out
# from under them or slashes up at them, TRY-HARD now and then and CHILLER hardly ever.
func _check_looking_up() -> void:
	var hops := [0, 0, 0]
	var lives := [0, 0, 0]
	for key: int in 40:
		for skill: int in 3:
			_pair(Vector2(-260, 0), Vector2.ZERO)
			var jumper := _game.fighters[0]
			var rival := _game.fighters[1]
			var seat := _game.controls.seats[1]
			seat.assign(Controls.CPU)
			jumper.sword.drop(MIDDLE + Vector2(-500, 0))
			var brain := Cpu.new(key, 1, skill)
			var after := false
			for tick: int in 150:
				if _game.phase != Series.Phase.PLAY:
					break
				brain.drive(STEP, _game, rival, seat)
				brain._rover._calm = INF
				if tick > 20:
					_steer(0, _game.arena.delta(jumper.center(), rival.center()).normalized())
					if jumper.ground and not after and Slopes.gets(jumper, rival, 0.8):
						_press(0, Controls.JUMP)
				_ticks(1)
				after = after or jumper.prey == rival.id
				if after and jumper.ground:
					break
			hops[skill] += int(after)
			lives[skill] += int(after and rival.hp > 0)
	print("CHILLER, TRY-HARD and CRACKED get away from %s of %s hops at their heads" % [lives, hops])
	if lives[0] > hops[0] * 0.4 or lives[1] < lives[0] or lives[2] < hops[2] * 0.6:
		_fail("CHILLER, TRY-HARD and CRACKED get away from %s of %s hops at their heads" % [lives, hops])


# If its throw only just misses somebody, a computer makes the sword blow up right there.
func _check_calls() -> void:
	_pair(Vector2(0, -110), Vector2(0, 110))
	_equip(0, Perks.Perk.BLAST)
	_game.elapsed = 5.0
	var body := _game.fighters[0]
	var seat := _game.controls.seats[0]
	seat.assign(Controls.CPU)
	var brain := Cpu.new(3, 0)
	brain.drive(STEP, _game, body, seat)
	brain._rover._deft = true
	brain._rover._askew = 0.2
	brain._rover._far = 0.0
	seat.aim = Vector2.from_angle(PI * 0.5 + 0.2)
	_press(0, Controls.THROW)
	for tick: int in 120:
		_ticks(1)
		if &"boom" in _said:
			break
		brain.drive(STEP, _game, body, seat)
	if &"boom" not in _said or _game.fighters[1].hp > 0:
		_fail("A computer with BLAST doesn't get whoever it just missed: %s" % [_said])


# While the canyon lies, a hook takes them to their sword as well: up a cliff, out of a pit and through whoever is in between. They
# fly so low that a slash still gets them.
func _check_hook() -> void:
	for case: String in ["open", "cliff", "pit", "somebody", "slash"]:
		_pair(Vector2(-250, 0), Vector2(150, 90), [PLATEAU])
		_equip(0, Perks.Perk.HOOK)
		var body := _game.fighters[0]
		var rival := _game.fighters[1]
		var seats := _game.controls.seats
		seats[0].aim = Vector2.RIGHT
		_wind_up(0, 300.0)
		_ticks(50)
		match case:
			"cliff":
				body.sword.plant(MIDDLE + Vector2(90, 0))
				body.sword.thrown = true
			"pit":
				_dig_pit(Vector2(-250, 0))
				_ticks(40)
				if not Slopes.sunk(body):
					_fail("There's nobody down in the pit")
			"somebody", "slash":
				rival.center_on(MIDDLE + Vector2(-110, 0))
				rival.find_footing()
		_said.clear()
		seats[0].button(Controls.THROW, true)
		var slashes := case == "slash"
		var most := 0.0
		for tick: int in 70:
			if slashes and body.tow and _game.arena.delta(body.center(), rival.center()).length() < 110.0:
				slashes = false
				_aim(1)
				_press(1, Controls.ATTACK)
			_ticks(1)
			if body.tow:
				most = maxf(most, body.height - _game.arena.relief.at(body.center()))
			if &"fetch" in _said:
				break
		var there := body.sword.in_hand() and &"recall" not in _said and not Slopes.sunk(body)
		if there == (case == "slash") or (body.hp <= 0) != (case == "slash") or (rival.hp <= 0) != (case == "somebody") or most >= Slopes.CLEAR:
			_fail("A hook while the canyon lies, %s: %s, up to %.0f px above the ground" % [case, _said, most])
		if case == "cliff" and body.center().x < PLATEAU.position.x:
			_fail("A hook doesn't take them up a cliff, they're at %v" % body.center())

# Everybody's a computer from here on.
func _brains(key: int) -> Array[Cpu]:
	var brains: Array[Cpu] = []
	for body: Fighter in _game.fighters:
		_game.controls.seats[body.id].assign(Controls.CPU)
		brains.append(Cpu.new(key, body.id))
	return brains


func _think(brains: Array[Cpu]) -> void:
	for body: Fighter in _game.fighters:
		if body.hp > 0:
			brains[body.id].drive(STEP, _game, body, _game.controls.seats[body.id])
	_ticks(1)


# Computers fight whole rounds there. Nobody gets under the ground, stays in one place or takes long to get out of a pit, and
# whoever is the only one at the controls never leaves the picture at one edge to turn up at the other. That can only happen once
# the canyon is about to stand up or the last of them get their ring, because the camera has to be back in the middle by then.
func _check_matches() -> void:
	for key: int in 6:
		var rules := _rules()
		rules.tilt = Rules.Tilt.ALWAYS
		rules.wide = key % 2 == 0
		_open(key, 4, rules)
		var brains := _brains(key)
		# A computer still plays for them, but the camera can't tell.
		_game.controls.seats[0].assign(0)
		var shown := Vector2.INF
		var spots: Array[Vector2] = [Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF]
		var since := [0, 0, 0, 0]
		var down := [0, 0, 0, 0]
		for tick: int in 3600:
			_think(brains)
			var first := _game.fighters[0]
			var before := shown
			shown = Vector2.INF
			var stage := _game.arena
			var free := stage.lies and not stage.turn and stage.world_left > Series.Framing.RETURN and _game._middle_in() == INF
			if _game.phase == Series.Phase.PLAY and first.hp > 0 and free:
				shown = _shown(first)
				var moved := ((shown - before) / Arena.SCREEN).abs()
				if before != Vector2.INF and maxf(moved.x, moved.y) > 0.5:
					_fail("Seed %d: P1 leaves the picture at %s and turns up at %s" % [key, before, shown])
					return
			for body: Fighter in _game.fighters:
				# Somebody can have it stand up for a while.
				if stage.lies and not stage.turn and body.height < stage.relief.under(body.center()) - 0.01:
					_fail("Seed %d: P%d is under the ground" % [key, body.id + 1])
					return
				# Whoever has won from down there stays until the next round.
				down[body.id] = down[body.id] + 1 if body.hp > 0 and _game.phase == Series.Phase.PLAY and Slopes.sunk(body) else 0
				if down[body.id] > 90:
					_fail("Seed %d: P%d has been in a pit for 1.5 s, %.1f s into the round" % [key, body.id + 1, _game.elapsed])
					return
				if _game.phase != Series.Phase.PLAY or body.hp <= 0 or spots[body.id].distance_to(body.center()) > 24:
					spots[body.id] = body.center()
					since[body.id] = tick
				elif tick - since[body.id] > 300:
					_fail("Seed %d: P%d has been at %s for 5 s" % [key, body.id + 1, body.center()])
					return
		if _said.count(&"result") < 2:
			_fail("Seed %d: %d rounds in 60 s" % [key, _said.count(&"result")])


# Where somebody's feet are in the picture, which shows the whole map exactly once.
func _shown(body: Fighter) -> Vector2:
	return (_game.arena.view * body.center() + _game.arena.rise * body.height).posmodv(Arena.SCREEN)


# Two people at these places, as seen from the middle of a map of our own. The round is on and nothing else happens.
func _pair(one: Vector2, other: Vector2, rocks: Array[Rect2] = [], hill := Callable(), lies := true) -> void:
	var rules := _rules()
	rules.disarms = false
	_open(57, 2, rules)
	_game.perks._to_come = 0
	var arena := Stage.clear(_game.arena)
	for rock: Rect2 in rocks:
		Stage.rock(arena, rock.position, rock.end, Stage.Ground.DIRT)
	var relief := Relief.new(arena.ground)
	relief.finish()
	relief.pits.clear()
	for i: int in relief.hills.size():
		var high: float = hill.call(arena.ground.corner(i % arena.ground.columns, i / arena.ground.columns)) if hill else 0.0
		relief.heights[i] += high - relief.hills[i]
		relief.hills[i] = high
	arena.relief = relief
	_game._framing = Series.Framing.new(arena, _game.fighters, _game.controls)
	if lies:
		arena.start_lying()
	_game.swords.clear()
	for id: int in 2:
		var body := Fighter.new(id, _game.side_of(id), Vector2.ZERO, arena)
		body.center_on(MIDDLE + [one, other][id])
		body.height = 0.0
		body.find_footing()
		_game.fighters[id] = body
		_game.swords.append(body.sword)


# A pit here. Whoever is over it is down on its floor at once.
func _dig_pit(at: Vector2) -> void:
	var relief := _game.arena.relief
	relief.pits.append(Relief.Pit.new(MIDDLE + at, Relief.PIT))
	for body: Fighter in _game.fighters:
		if relief.pit_at(body.center()):
			body.height = relief.under(body.center())
			body.find_footing()


# A sword fight in which the canyon does nothing by itself.
func _rules() -> Rules:
	var rules := Rules.new()
	rules.restless = false
	rules.tilt = Rules.Tilt.NEVER
	rules.perks = Rules.SWORD_PERKS
	return rules


func _open(key: int, people: int, rules: Rules) -> void:
	var inputs := Controls.new()
	for id: int in people:
		inputs.seats[id].assign(id)
	_game = Series.new(inputs, key, Series.Mode.LAST, rules)
	_game.phase = Series.Phase.PLAY
	_said.clear()
	_game.event.connect(func(kind: StringName, _actor: int, _target: int, _at: Vector2, _value: int) -> void: _said.append(kind))


# The canyon turns about the lower edge of the picture, so the camera has to be in its place for all of that. It never jumps,
# but one whole map further on everything looks the same.
func _ticks(count: int) -> void:
	for tick: int in count:
		var arena := _game.arena
		var slid := arena.slid
		_game.step(STEP)
		_game.controls.end_tick()
		if arena.turn and arena.slid:
			_fail("The canyon turns while the camera is %.1f px off" % arena.slid)
		slid = wrapf(arena.slid - slid, -arena.height * 0.5, arena.height * 0.5)
		if absf(slid) > 40:
			_fail("The picture jumps by %.0f px" % slid)


func _steer(id: int, way: Vector2) -> void:
	_game.controls.seats[id].motion(way, false)


func _press(id: int, bit: int) -> void:
	_game.controls.seats[id].button(bit, true)
	_game.controls.seats[id].button(bit, false)


func _equip(id: int, perk: Perks.Perk) -> void:
	_game.perks.kits[id] = [perk]
	_game.perks.outfit(_game.fighters[id])


func _throw_at(id: int, other: int, far := 0.0) -> void:
	_game.controls.seats[id].aim = Slopes.towards(_game.fighters[id], _game.fighters[other]).normalized()
	_wind_up(id, far)


# Throw so that it comes down this far away. On the next tick it's in the air.
func _wind_up(id: int, far: float) -> void:
	_game.controls.seats[id].button(Controls.THROW, true)
	_ticks(maxi(1, roundi(Fighter.winds_for(_game.fighters[id].sword.winds(far)) / STEP)))
	_game.controls.seats[id].button(Controls.THROW, false)


# At the other one.
func _aim(id: int) -> void:
	_game.controls.seats[id].aim = Slopes.towards(_game.fighters[id], _game.fighters[1 - id]).normalized()


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
