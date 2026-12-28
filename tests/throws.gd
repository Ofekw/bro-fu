extends SceneTree

# A throw flies in an arc, and how long somebody winds up for it says how far that goes.

const Arena = preload("res://game/arena.gd")
const Bindings = preload("res://game/bindings.gd")
const Blades = preload("res://game/view/blades.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Fighter = preload("res://game/fighter.gd")
const Perks = preload("res://game/perks.gd")
const Relief = preload("res://game/relief.gd")
const Rules = Arena.Rules
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Stage = preload("res://tests/stage.gd")
const Sword = preload("res://game/sword.gd")
const Perk = Perks.Perk

const STEP := 1.0 / 60
const LEFT := Vector2(200, Stage.FLOOR - 16)
# How many ticks they hold Throw for a tap, for a bit of a wind-up and for a full one.
const TAP := 5
const HALF := 21
const FULL := 38
# Where nobody is in the way.
const AWAY := Vector2(640, 130)

var _game: Series
# What has happened so far, like "ko 0>1 sword".
var _said: Array[String] = []
var _failed := false


func _initialize() -> void:
	_check_distance()
	_check_dots()
	_check_snap()
	_check_pace()
	_check_called_off()
	_check_over_heads()
	_check_help()
	_check_drawn()
	_check_sent_back()
	_check_split()
	_check_bounce()
	_check_pierce()
	_check_lying()
	_check_edges()
	_check_computers()
	print("Throws: ", "failed" if _failed else "ok")
	quit(int(_failed))


# A tap is a short toss, and the longer they hold it the further it goes, until it's fully wound up. It goes up first and then comes
# down, all of it in one arc, and sticks in the ground.
func _check_distance() -> void:
	var far: Array[float] = []
	var high: Array[float] = []
	for held: int in [1, TAP, HALF, FULL, 120]:
		var flown := _measure(held, Vector2.RIGHT)
		far.append(flown.x)
		high.append(flown.y)
	print("Held for 1, %d, %d, %d and 120 ticks a throw lands %s px away and gets %s px above the hand" % [TAP, HALF, FULL,
		far.map(func(it: float) -> int: return roundi(it)), high.map(func(it: float) -> int: return roundi(it))])
	if absf(far[0] - far[1]) > 1.0 or far[0] < 200.0 or far[0] > 300.0:
		_fail("A tap goes %.0f or %.0f px" % [far[0], far[1]])
	if absf(far[3] - far[4]) > 1.0 or far[3] < 650.0 or far[3] > 800.0:
		_fail("Fully wound up it goes %.0f px, and %.0f px if they hold it for longer" % [far[3], far[4]])
	if far[2] < far[1] + 100.0 or far[2] > far[3] - 100.0:
		_fail("Half wound up it goes %.0f px" % far[2])
	if high[1] < 12.0 or high[1] > 25.0 or high[3] < 80.0 or high[3] > 120.0:
		_fail("The arcs are %.0f and %.0f px high" % [high[1], high[3]])
	# Aimed steeply it stays on the map, and comes down again.
	for lean: float in [-0.8, -1.2, -PI * 0.5]:
		var flown := _measure(FULL, Vector2.from_angle(lean))
		print("Aimed %.1f rad up it lands %.0f px away and gets %.0f px high" % [-lean, flown.x, flown.y])
		if flown.y > 560.0:
			_fail("Aimed %.1f rad up it gets %.0f px high" % [-lean, flown.y])


# How far from their hand a throw sticks in the ground, and how high above it the sword gets on the way.
func _measure(held: int, way: Vector2) -> Vector2:
	_pair(LEFT, AWAY)
	_game.controls.seats[0].source = Controls.CPU
	var sword := _game.fighters[0].sword
	_throw(way, held)
	var high := 0.0
	var far := 0.0
	var last := LEFT
	for tick: int in 200:
		_hold_up(1, AWAY)
		_ticks(1)
		far += _game.arena.delta(last, sword.pos).x
		last = sword.pos
		high = maxf(high, LEFT.y - sword.pos.y)
		# Thrown straight up it comes back to their hand.
		if sword.state == Sword.State.STUCK or (tick > 60 and sword.in_hand()):
			break
	if sword.state == Sword.State.FLYING:
		_fail("After 200 ticks it's still in the air, at %s" % sword.pos)
	return Vector2(far, high)


# The dots show the way it really goes: standing and over a hill, and with somebody it bends to as well.
func _check_dots() -> void:
	for there: Array in [[false, 0.0, 440.0, "level"], [false, -0.7, 440.0, "up"], [false, 0.5, 440.0, "down"], [false, 0.12, 330.0, "at somebody"],
			[true, 0.3, 440.0, "over a hill"], [true, 0.1, 280.0, "at somebody over a hill"]]:
		# Whoever throws it downwards has to be up in the air for that.
		var floats: bool = there[3] == "down"
		var from := Vector2(300, 300) if floats else LEFT
		if there[0]:
			_lie(Vector2(-300, 0), Vector2(-300 + there[2], 0), [], func(at: Vector2) -> float: return 30.0 + 30.0 * sin(at.x * 0.012))
			from = _game.fighters[0].center()
		else:
			_pair(from, from + Vector2(there[2], 0))
		var body := _game.fighters[0]
		_aim(0, Vector2.from_angle(there[1]))
		_hold(0)
		for tick: int in HALF:
			if floats:
				_hold_up(0, from)
			_ticks(1)
		if floats:
			_hold_up(0, from)
		# One tick later, because that's when it leaves.
		var high := body.height - _game.arena.relief.at(body.center()) + Slopes.HAND if there[0] else 0.0
		var way := body.sword.path(body.center(), _game.sets_out(body, body.aim, body.wound()), STEP, 13, high, body.hand_level())
		_release(0)
		var worst := 0.0
		for spot: Vector3 in way:
			_ticks(1)
			if not body.sword.hot:
				break
			worst = maxf(worst, _game.arena.delta(body.sword.pos, Vector2(spot.x, spot.y)).length())
		print("Thrown %s it's at most %.1f px off the dots" % [there[3], worst])
		if way.size() < 8 or worst > 2.0:
			_fail("Thrown %s it's up to %.1f px off its %d dots" % [there[3], worst, way.size()])


# The arm goes back on the very tick of the press, and the sword is out of the hand on the tick after they let go.
func _check_snap() -> void:
	_pair(LEFT, AWAY)
	var body := _game.fighters[0]
	_aim(0, Vector2.RIGHT)
	_hold(0)
	_ticks(1)
	if body.drawn <= 0.0:
		_fail("The arm isn't back on the tick of the press")
	_release(0)
	_ticks(1)
	if body.sword.in_hand() or body.sword.pos.distance_to(body.center()) < 5.0:
		_fail("A tick after they let go the sword is still in their hand")


# Winding up doesn't slow them down.
func _check_pace() -> void:
	var paces: Array[float] = []
	for held: bool in [false, true]:
		_pair(LEFT, AWAY)
		var seat := _game.controls.seats[0]
		seat.motion(Vector2.RIGHT, false)
		_ticks(20)
		if held:
			_hold(0)
		_ticks(50)
		paces.append(_game.fighters[0].velocity.x)
	if absf(paces[0] - paces[1]) > 1.0:
		_fail("They run at %.0f px/s, and at %.0f while they wind up" % paces)


# A slash or a dash calls it off.
func _check_called_off() -> void:
	for bit: int in [Controls.ATTACK, Controls.DODGE]:
		_pair(LEFT, AWAY)
		_aim(0, Vector2.RIGHT)
		_hold(0)
		_ticks(20)
		_game.controls.seats[0].button(bit, true)
		_game.controls.seats[0].button(bit, false)
		_ticks(2)
		_release(0)
		_ticks(20)
		if "throw 0" in _said:
			_fail("After a %s they still throw it: %s" % ["slash" if bit == Controls.ATTACK else "dash", _said])


# With a mouse it goes exactly where it's aimed. Thrown too far it goes over somebody's head, and too short it doesn't get there.
func _check_over_heads() -> void:
	for there: Array in [[150.0, TAP, true], [200.0, FULL, false], [350.0, FULL, false], [560.0, TAP, false], [680.0, FULL, true], [420.0, HALF, true]]:
		_pair(LEFT, LEFT + Vector2(there[0], 0))
		_game.controls.seats[0].assign(Controls.WASD)
		_throw(Vector2.RIGHT, there[1])
		_ticks(60)
		if ("ko 0>1 sword" in _said) != there[2]:
			_fail("Held for %d ticks at somebody %.0f px away: %s" % [there[1], there[0], _said])


# On a pad a throw that's nearly right gets there, whether it's the way or the wind-up that's a little off.
func _check_help() -> void:
	for there: Array in [[350.0, HALF, 0.1, true], [350.0, HALF, -0.1, true], [520.0, FULL, 0.0, true], [350.0, HALF, -0.6, false], [300.0, FULL, 0.0, false],
			[600.0, TAP, 0.0, false]]:
		_pair(LEFT, LEFT + Vector2(there[0], 0))
		_throw(Vector2.from_angle(there[2]), there[1])
		_ticks(60)
		if ("ko 0>1 sword" in _said) != there[3]:
			_fail("On a pad, held for %d ticks and %.1f rad off, at somebody %.0f px away: %s" % [there[1], there[2], there[0], _said])


# Whoever it cuts is seen with it in them for a moment. After that it's drawn right where it lies, or its owner would look for it in the
# wrong place.
func _check_drawn() -> void:
	var most := 0.0
	for apart: float in [226.0, 232.0, 238.0, 244.0]:
		_pair(LEFT, LEFT + Vector2(apart, 0))
		var sword := _game.fighters[0].sword
		var blades := Blades.new()
		blades.show_match(_game)
		_throw(Vector2.RIGHT, TAP)
		var off := 0.0
		for tick: int in 70:
			_ticks(1)
			blades._process(STEP)
			off = blades._spot(_game.arena, sword).distance_to(_game.arena.on_screen(sword.pos))
			most = maxf(most, off)
		blades.free()
		if "ko 0>1 sword" not in _said or sword.state != Sword.State.STUCK or off > 0.5:
			_fail("After it has cut somebody %.0f px away a sword is in state %d and drawn %.1f px beside its place: %s" % [apart, sword.state, off, _said])
	if most < 5.0:
		_fail("Nobody is seen with a thrown sword in them: it's never further than %.1f px from its place" % most)


# Whoever slashes at it in time sends it back, all the way to whoever threw it.
func _check_sent_back() -> void:
	for there: Array in [[230.0, TAP], [450.0, HALF], [620.0, FULL]]:
		var good := 0
		for late: int in 50:
			_pair(LEFT, LEFT + Vector2(there[0], 0))
			_throw(Vector2.RIGHT, there[1])
			for tick: int in 120:
				if tick == late:
					_aim(1, Vector2.LEFT)
					_game.controls.seats[1].button(Controls.ATTACK, true)
					_game.controls.seats[1].button(Controls.ATTACK, false)
				_ticks(1)
			if "parry 1>0" in _said:
				good += 1
				if "ko 1>0 sword" not in _said:
					_fail("Sent back over %.0f px, %d ticks after the throw, it doesn't get its owner: %s" % [there[0], late, _said])
		print("Over %.0f px a throw can be sent back on %d different ticks" % [there[0], good])
		if good < 5 or good > 18:
			_fail("Over %.0f px a throw can be sent back on %d different ticks" % [there[0], good])


# Three that split come down one behind the other.
func _check_split() -> void:
	_pair(LEFT, AWAY, [Perk.SPLIT])
	var landed: Array[float] = []
	_game.event.connect(func(kind: StringName, _actor: int, _target: int, at: Vector2, _value: int) -> void:
		if kind == &"stick":
			landed.append(at.x - LEFT.x))
	_throw(Vector2.RIGHT, HALF)
	for tick: int in 120:
		_hold_up(1, AWAY)
		_ticks(1)
	landed.sort()
	print("Three that split come down %s px away" % [landed.map(func(it: float) -> int: return roundi(it))])
	if landed.size() != 3 or landed[1] - landed[0] < 60.0 or landed[2] - landed[1] < 60.0:
		_fail("Three that split come down %s px away" % [landed])


# One that bounces goes on in another arc, like a ball, and gets whoever it turns to.
func _check_bounce() -> void:
	_pair(LEFT, AWAY, [Perk.BOUNCE])
	_throw(Vector2.RIGHT, TAP)
	for tick: int in 240:
		_hold_up(1, AWAY)
		_ticks(1)
	if _said.count("ricochet 0") != Perks.BOUNCES or _game.fighters[0].sword.state == Sword.State.FLYING:
		_fail("BOUNCE on open ground: %s" % [_said])
	_pair(LEFT, LEFT + Vector2(560, 0), [Perk.BOUNCE])
	_throw(Vector2.RIGHT, TAP)
	_ticks(120)
	if "ricochet 0" not in _said or "ko 0>1 sword" not in _said:
		_fail("BOUNCE at somebody one bounce away: %s" % [_said])


func _check_pierce() -> void:
	_pair(LEFT, LEFT + Vector2(420, 0), [Perk.PIERCE])
	Stage.rock(_game.arena, Vector2(400, Stage.FLOOR - 96), Vector2(480, Stage.FLOOR), Arena.Ground.ROCK)
	_throw(Vector2.RIGHT, 20)
	_ticks(60)
	if "ko 0>1 sword" not in _said:
		_fail("PIERCE at somebody behind a rock: %s" % [_said])


# While the canyon lies on its back it flies level, sinks and sticks in the ground, further with more of a wind-up.
func _check_lying() -> void:
	var far: Array[float] = []
	var high: Array[float] = []
	for held: int in [TAP, HALF, FULL]:
		_lie(Vector2(-300, 0), Vector2(-300, -200))
		var sword := _game.fighters[0].sword
		_throw(Vector2.RIGHT, held)
		var top := 0.0
		for tick: int in 120:
			_ticks(1)
			top = maxf(top, sword.over)
			if sword.state == Sword.State.STUCK:
				break
		far.append(_game.arena.delta(_game.fighters[0].center(), sword.pos).x)
		high.append(top)
		if sword.state != Sword.State.STUCK:
			_fail("While the canyon lies, a throw doesn't stick in the ground")
	print("While the canyon lies, a throw lands %s px away and gets %s px above the ground" % [
		far.map(func(it: float) -> int: return roundi(it)), high.map(func(it: float) -> int: return roundi(it))])
	if far[0] < 130.0 or far[0] > 260.0 or far[2] < 420.0 or far[2] > 580.0 or far[1] < far[0] + 60.0 or far[1] > far[2] - 60.0:
		_fail("While the canyon lies, a throw goes %s px" % [far])
	# Sent back it gets to whoever threw it from there, too.
	_lie(Vector2(-200, 0), Vector2(200, 0))
	_throw(Vector2.RIGHT, FULL)
	for tick: int in 90:
		var sword := _game.fighters[0].sword
		if sword.hot and _game.arena.delta(sword.pos, _game.fighters[1].center()).length() < 90.0 and "parry 1>0" not in _said:
			_aim(1, Vector2.LEFT)
			_game.controls.seats[1].button(Controls.ATTACK, true)
			_game.controls.seats[1].button(Controls.ATTACK, false)
		_ticks(1)
	if "parry 1>0" not in _said or "ko 1>0 sword" not in _said:
		_fail("Sent back while the canyon lies: %s" % [_said])


# Over the edge of the map it comes back in on the other side, in the same arc.
func _check_edges() -> void:
	_pair(Vector2(150, LEFT.y), Vector2(1130, LEFT.y))
	_throw(Vector2.LEFT, TAP + 8)
	_ticks(60)
	if "ko 0>1 sword" not in _said:
		_fail("At somebody across the edge of the map: %s" % [_said])


# A computer player winds up for as long as it has to. Most of its throws at somebody who just stands there get them.
func _check_computers() -> void:
	for lies: bool in [false, true]:
		for far: float in [150.0, 300.0, 440.0]:
			_check_aims(lies, far)


func _check_aims(lies: bool, far: float) -> void:
	var thrown := 0
	var hit := 0
	for key: int in 40:
		if lies:
			_lie(Vector2(-far * 0.5, 0), Vector2(far * 0.5, 0))
		else:
			_pair(Stage.MIDDLE + Vector2(-far * 0.5, -16), Stage.MIDDLE + Vector2(far * 0.5, -16))
		var body := _game.fighters[0]
		var seat := _game.controls.seats[0]
		seat.source = Controls.CPU
		var brain := Cpu.new(key, Rules.Skill.CRACKED)
		var from := body.center()
		for tick: int in 300:
			brain.drive(STEP, _game, body, seat)
			# It may do what it likes with its hands, but it stays there.
			seat.button(Controls.LEFT, false)
			seat.button(Controls.RIGHT, false)
			seat.button(Controls.JUMP, false)
			seat.button(Controls.DODGE, false)
			seat.button(Controls.ATTACK, false)
			_ticks(1)
			if body.sword.in_hand():
				body.center_on(from)
			if "throw 0" in _said and (body.sword.state == Sword.State.STUCK or _game.fighters[1].hp <= 0):
				break
		thrown += int("throw 0" in _said)
		hit += int("ko 0>1 sword" in _said)
	print("%s, at %.0f px: %d of 40 computers throw, and %d of them hit" % ["Lying" if lies else "Standing", far, thrown, hit])
	if thrown > 8 and hit < thrown * 0.4:
		_fail("Only %d of %d throws over %.0f px hit somebody who stands still%s" % [hit, thrown, far, ", lying" if lies else ""])


# Two people on one long floor. The round is on, and nothing else happens.
func _pair(one: Vector2, other: Vector2, kit := []) -> void:
	_open(kit)
	var stage := Stage.room(_game.arena)
	Stage.rock(stage, Vector2(240, Stage.FLOOR), Vector2(1040, Stage.FLOOR + 24))
	_ticks(68)
	_set_out([one, other], kit)


# The same with the canyon on its back and no hills at all, this far from the middle of the map.
func _lie(one: Vector2, other: Vector2, kit := [], hill := Callable()) -> void:
	_open(kit)
	_game.phase = Series.Phase.PLAY
	var arena := Stage.clear(_game.arena)
	var relief := Relief.new(arena.ground)
	relief.finish()
	relief.pits.clear()
	for i: int in relief.hills.size():
		var high: float = hill.call(arena.ground.corner(i % arena.ground.columns, i / arena.ground.columns)) if hill else 0.0
		relief.heights[i] += high - relief.hills[i]
		relief.hills[i] = high
	arena.relief = relief
	_game._framing = Series.Framing.new(arena, _game.fighters, _game.controls)
	arena.start_lying()
	_set_out([Vector2(640, 392) + one, Vector2(640, 392) + other], kit)


func _open(_kit: Array) -> void:
	var inputs := Controls.new()
	for id: int in 2:
		inputs.seats[id].assign(id)
	var rules := Rules.new()
	rules.disarms = false
	rules.worlds = 0
	rules.restless = false
	rules.tilt = Rules.Tilt.NEVER
	_game = Series.new(inputs, 57, Series.Mode.LAST, rules)
	_game.event.connect(_note)


func _set_out(spots: Array, kit: Array) -> void:
	_game.perks.prize = null
	_game.perks._to_come = 0
	_game.swords.clear()
	for id: int in 2:
		var body := Fighter.new(id, _game.side_of(id), Vector2.ZERO, _game.arena)
		body.center_on(spots[id])
		body.height = 0.0
		body.find_footing()
		_game.fighters[id] = body
		_game.swords.append(body.sword)
		_game.perks.kits[id] = []
		_game.perks.outfit(body)
	for perk: int in kit:
		_game.perks.give(0, perk)
	if kit:
		# Nobody helps these.
		_game.controls.seats[0].source = Controls.CPU
	_said.clear()


func _note(kind: StringName, actor: int, target: int, _at: Vector2, _value: int) -> void:
	match kind:
		&"throw", &"stick", &"ricochet":
			_said.append("%s %d" % [kind, actor])
		&"clash", &"parry":
			_said.append("%s %d>%d" % [kind, actor, target])
		&"ko":
			_said.append("ko %d>%d %s" % [actor, target, _game.how])


func _ticks(count: int) -> void:
	for tick: int in count:
		_game.step(STEP)
		_game.controls.end_tick()


# P1 throws it this way after this many ticks. On the next tick it's in the air.
func _throw(way: Vector2, held: int) -> void:
	_aim(0, way)
	_hold(0)
	_ticks(held)
	_release(0)


func _aim(id: int, way: Vector2) -> void:
	_game.controls.seats[id].aim = way


func _hold(id: int) -> void:
	_game.controls.seats[id].button(Controls.THROW, true)


func _release(id: int) -> void:
	_game.controls.seats[id].button(Controls.THROW, false)


# Keep somebody up here.
func _hold_up(id: int, at: Vector2) -> void:
	var body := _game.fighters[id]
	body.center_on(at)
	body.velocity = Vector2.ZERO


func _fail(message: String) -> void:
	_failed = true
	push_error(message)
