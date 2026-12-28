## How a computer fights while the canyon lies on its back. It can run straight to any place there, so there's no way to
## look for. It goes round somebody at a distance, likes to stand higher than they do, and every second or two it makes
## its move: a throw, a dash with a slash at the end of it, or a hop onto their head. Whoever has lost their sword it hunts.
## It keeps out of the pits, and likes to have them behind somebody else.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Habits = preload("res://game/habits.gd")
const Perks = preload("res://game/perks.gd")
const Relief = preload("res://game/relief.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")

enum Move { NONE, RUSH, LEAP, HUNT, SHOVE }
enum Answer { NONE, HOP, DASH, PARRY }

# How many ways to run it weighs up, and how far along each of them it looks.
const WAYS := 12
const NEXT := 70.0
const AFTER := 170.0
# How far it stays from everyone else who has a sword, from its own side, and from whatever is about to blow up.
const BERTH := 130.0
const ELBOWS := 80.0
const SHELTER := 40.0
# How far it stays from the walls that close in at the end, how far once they stand still, and how long before they start it
# makes for the middle.
const WALLS := 60.0
const STANDING := 30.0
const LEAVE := 2.0
# How far it goes for a power-up that would push out another one. With room for it, it always goes.
const TREAT := 110.0
# How far off it throws from, and how much more often with another one in its other hand or if it can fly right after it.
const NEAR := 120.0
const FAR := 440.0
const CAREFREE := 0.3
# How close it has to be to run at somebody, how long it keeps that up, and where the dash comes in.
const RUSH := 240.0
const RUSH_TIME := 1.1
const DASH := Vector2(110, 200)
# How often it throws at somebody without a sword instead of running after them, and from how close.
const SPEAR := 0.5
# It winds up this much further than it has to, so that a throw doesn't come down in front of them.
const SPARE := 0.12
const SPEAR_NEAR := 70.0
# How much closer somebody without a sword seems to be, and in how many steps it looks for a place to catch them.
const EASY := 0.45
const STEPS := 6
# How much closer whoever has the golden sword seems to be, and how much more of a distance it keeps while it has that itself.
const RICH := 0.5
const HOARD := 1.6
# How often it hops at somebody's head instead of running at them, and how much more often for every pixel it's higher up.
# It only does if no more than this share of what draws it in would be needed, and that's how long it takes.
const LEAPS := 0.35
const LEAPS_HIGH := 0.01
const SURE := 0.6
const AIR := 0.35
# How far a dash takes it, how far ahead it looks for pits, and how far from their edge it goes round them. Or it hops over:
# so often, no further from their middle than this share of the way out, and from this close to the edge.
const SPAN := 157.0
const BRINK := 60.0
const MARGIN := 8.0
const OVER := 0.5
const INNER := 0.7
const TAKE_OFF := 24.0
# How long a hop lasts on the level, and how far past the edge it has to take it.
const HOP_TIME := 0.438
const PAST := 8.0
# How close to a pit somebody has to be for a blow to send them in, what a place is worth from where it would, and from when
# on it's worth a try. It comes from the far side of them, by this much at most.
const SENDS := 110.0
const TRAP := 1.2
const LIKELY := 0.1
const ROUND := 50.0
# How often a second it hops at a head that's just right for it: when they've only just dashed and can't do it again yet, or
# lie on their back, and at any other time if it has no sword.
const POUNCES := 3.0
const DIVES := 1.0
# How often a second it goes at somebody with its fists who has a pit behind them, from this close and for so long.
const SHOVES := 10.0
const SHOVE := 240.0
const SHOVE_TIME := 0.7
# How much closer somebody who's down in a pit seems to be, and how close to its edge it waits for them.
const TRAPPED := 0.4
const RIM := 14.0
# How long it is from one move to the next. That comes sooner against somebody who can't hit back, and later against
# somebody who stands higher.
const NERVE := Vector2(0.9, 2.6)
const EAGER := 3.0
const TIMID := 0.5
# How much sooner than somebody can slash again it has to get to them to go for them at once.
const SPENT := 0.12
const LOWER := 20.0
# Nobody makes a move this early in a round, or this soon after the canyon has come down.
const OPENING := Vector2(1.2, 2.2)
const LANDING := Vector2(0.3, 0.7)
# How long it takes to slash at somebody who has come close, and how far ahead it looks for that and for a punch.
const DRAW := Vector2(0.04, 0.2)
const LEAD := Sword.LANDS
const PUNCH_LEAD := 0.08
# How close somebody has to be for a punch, which it runs at them with but no closer than this, and how long it leaves it at
# that before it tries again.
const FIST := 65.0
const HALT := 45.0
const BREATH := 0.5
# For how long it sticks to its answer to a sword or somebody coming at it.
const AGAIN := 0.4
# How much further away somebody seems to be whom it leaves alone for now.
const SPARED := 3.0
# How fast it turns while it runs round in circles, in radians a second.
const PANIC := 9.0
# Somebody who comes running does harm this long before they're there.
const ARM := 0.2
# How long before boots come down on its head it slashes at whoever is in them.
const UPWARD := 0.12
# Whoever doesn't notice somebody hop at their head goes on the way they were going, at least this much longer every time.
const UNAWARE := 0.04
# How long before it comes down in a pit it presses Jump, to spring straight out again.
const KIP := 0.05

var _dice := RandomNumberGenerator.new()
var _habits: Habits
# What it's like: how far off it likes to stay, how much it likes it high up, and how often it throws.
var _keep: float
var _climb: float
var _throws: float
# How long until it looks round again, whom it's after, which way it runs until then, and where it's on its way to: its sword
# or a power-up. INF if it's only after somebody.
var _look := 0.0
var _rival: Fighter
var _way := Vector2.ZERO
var _goal := Vector2.INF
# Which way round them it goes.
var _round := 1.0
var _nerve := 0.0
# Which way it throws while its arm is back, and whether it means to press Throw again if that just misses.
var _aim := Vector2.ZERO
# How much it winds a throw up, and how far off its aim is.
var _far := 0.0
var _askew := 0.0
var _way_there := Vector2.ZERO
var _deft := false
var _move := Move.NONE
var _left := 0.0
var _draw := INF
var _breath := 0.0
# Whether it means to throw at whoever has just lost their sword.
var _spear := false
# Until when nobody makes a move, and when it was last here.
var _calm := 0.0
var _seen := INF
# What's coming at it, which way and how soon it gets there, and what it means to do about it.
var _threat: RefCounted
var _stale := 0.0
var _coming := Vector2.ZERO
var _due := 0.0
var _answer := Answer.NONE
# Whether what's coming is boots on its head, and whether that's what it has an answer to.
var _boots := false
var _ducks := false
# The pit that's in its way, and whether it hops over it.
var _pit: Relief.Pit
var _over := false
# Which way its rival would have to go to fall into one. The closer they are to it, the longer this is.
var _trap := Vector2.ZERO


func _init(key := 0, habits: Habits = null) -> void:
	_dice.seed = key
	_habits = habits if habits else Habits.new(Rules.Skill.CRACKED)
	_keep = _dice.randf_range(130.0, 200.0)
	_climb = _dice.randf_range(0.012, 0.03)
	_throws = _dice.randf_range(0.4, 0.7)
	_nerve = _among(NERVE) * _habits.patience


func drive(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	for bit: int in [Controls.JUMP, Controls.DODGE, Controls.DROP, Controls.ATTACK]:
		seat.button(bit, false)
	seat.button(Controls.THROW, _habits.calls(game, body))
	seat.bearing = Vector2.ZERO
	if game.elapsed < _seen or game.elapsed > _seen + 0.5:
		_calm = game.elapsed + (_among(OPENING) * _habits.opening if game.elapsed < 1.0 else _among(LANDING))
	_seen = game.elapsed
	_breath -= dt
	_goal = _find_goal(game, body)
	if _move == Move.LEAP and body.hang > 0.0:
		# That's their head.
		_move = Move.NONE
	var leaps := _move == Move.LEAP and not body.ground
	_look -= dt
	if (_look <= 0.0 and not leaps and body.windup <= 0.0) or _rival not in game.fighters or _rival.hp <= 0:
		_look = _dice.randf_range(0.08, 0.2)
		_rival = _victim(game, body)
		if _dice.randf() < 0.08:
			_round = -_round
		_trap = _find_trap(_rival) if _rival else Vector2.ZERO
		if _rival and _move == Move.NONE:
			_way = _best_way(game, body)
	var plunge := Slopes.plunges(body)
	if plunge <= KIP and plunge + dt > KIP and _dice.randf() < _habits.kips:
		seat.button(Controls.JUMP, true)
	if Slopes.poised(body):
		# Out of that pit onto its rival's head if it gets there, or else where it wants to be anyway.
		_move = Move.LEAP if _rival and not _habits.spares(_rival) and Slopes.gets(body, _rival, SURE) else Move.NONE
		if _move == Move.LEAP:
			_way = Slopes.towards(body, _rival).normalized()
		seat.motion(_way if _way else body.heading, false)
		return
	if body.daze > 0.0 or body.lock > 0.0 or body.tow:
		_move = Move.NONE
		seat.motion(Vector2.ZERO, false)
		return
	if Slopes.sunk(body) and not leaps:
		# Out of that pit first of all, even with nobody left to fight.
		_move = Move.NONE
		seat.motion(_way if _way else body.heading, false)
		return
	if not _rival:
		_move = Move.NONE
		seat.motion(Vector2.ZERO, false)
		return
	_trap = _find_trap(_rival)
	if body.drawn > 0.0:
		# With its arm back it doesn't change its mind, even if the way over the edge of the map gets shorter.
		_way_there += game.arena.delta(_way_there, Slopes.towards(body, _rival))
		var left := _flight(body, _way_there.length()) - body.drawn * Fighter.WIND_TIME
		_aim = (_way_there + _rival.velocity * maxf(0.0, left)).normalized().rotated(_askew)
		seat.button(Controls.THROW, body.wound() < _far)
	seat.aim = _aim if body.drawn > 0.0 else Slopes.towards(body, _rival).normalized()
	if _deft and not body.sword.in_hand() and Habits.just_missed(game, body):
		# Now it blows up or turns round.
		_deft = false
		seat.button(Controls.THROW, true)
	if leaps:
		# Up there nothing gets at it, so all that matters is where it comes down.
		_leaps(body, seat)
	elif not _answers(game, body, seat) and not _slashes(dt, game, body, seat):
		if not body.sword.in_hand():
			if not _dares(dt, body, seat):
				_fetches(game, body, seat)
		elif _habits.spares(_rival):
			# Let them get their sword first.
			_move = Move.NONE
			seat.button(Controls.JUMP, _habits.hops(body))
		elif _rival.sword.in_hand() or game.elapsed < _calm:
			if _move == Move.HUNT or _move == Move.SHOVE:
				_move = Move.NONE
			if not _keeps_off(game, body, seat):
				_moves(dt, game, body, seat)
		else:
			_hunts(game, body, seat)
		if _move == Move.NONE and _goal != Vector2.INF:
			# The last few steps are straight there.
			var rest := game.arena.delta(body.center(), _goal)
			if rest.length() < NEXT:
				_way = rest.normalized() if rest.length() > Habits.THERE or not game.fallen(body) else Vector2.ZERO
	if _habits.dives < 1.0 and _move != Move.LEAP and body.prey >= 0:
		# It doesn't mean to come down on anybody's head.
		_way = -body.swoop.normalized()
	seat.motion(_skirts(body, seat), false)


func _among(span: Vector2) -> float:
	return _dice.randf_range(span.x, span.y)


# Whoever is easiest to get: close, dazed or without a sword. It doesn't change its mind for nothing.
func _victim(game: Series, body: Fighter) -> Fighter:
	var best: Fighter
	var least := INF
	for other: Fighter in game.fighters:
		if other.hp <= 0 or other.side == body.side:
			continue
		var far := game.arena.delta(body.center(), other.center()).length()
		if Slopes.sunk(other):
			far *= TRAPPED
		elif other.daze > 0.0:
			far *= 0.5
		elif not other.sword.in_hand():
			far *= EASY
		if _habits.spares(other):
			far *= SPARED
		if other.sword.golden:
			far *= RICH
		if other == _rival:
			far *= 0.8
		if far < least:
			least = far
			best = other
	return best


# The golden sword or its own, if that's somewhere else and doesn't come back by itself. Otherwise a prize it can use, or the
# other one of its two swords.
func _find_goal(game: Series, body: Fighter) -> Vector2:
	if _habits.puzzled <= 0.0 and Habits.covets(game, body):
		return game.job.sword.pos
	if Habits.revives(game, body):
		return game.fallen(body).center()
	if not body.sword.in_hand():
		return body.sword.pos if _habits.puzzled <= 0.0 and not _comes_back(body) else Vector2.INF
	var prize := game.perks.prize if game.perks else null
	if prize and (prize.world or body.kit.size() < Perks.MOST or game.arena.delta(body.center(), prize.center()).length() < TREAT):
		return prize.center()
	return body.other.pos if body.other and not body.other.in_hand() else Vector2.INF


func _comes_back(body: Fighter) -> bool:
	return body.sword.called or body.calling > 0.0


# Which way it's best to run, by what it's like a moment from now and a little later.
func _best_way(game: Series, body: Fighter) -> Vector2:
	var arena := game.arena
	var from := body.center()
	var across := arena.delta(from, _rival.center()).orthogonal().normalized() * _round
	var best := Vector2.ZERO
	# Standing still is no way to live.
	var most := _worth(game, body, from) - 1.0
	for i: int in WAYS:
		var way := Vector2.from_angle(TAU * i / WAYS)
		var worth := 0.65 * _worth(game, body, from + way * NEXT) + 0.35 * _worth(game, body, from + way * AFTER) + 0.3 * way.dot(_way)
		if _goal == Vector2.INF:
			worth += 0.5 * way.dot(across)
		if worth > most:
			most = worth
			best = way
	return best


# How good a place is. On its way to something, the nearer to that the better.
func _worth(game: Series, body: Fighter, at: Vector2) -> float:
	var arena := game.arena
	var armed := body.sword.in_hand()
	var worth := 0.0
	for other: Fighter in game.fighters:
		if other == body or other.hp <= 0:
			continue
		var far := arena.delta(at, other.center()).length()
		if other.side == body.side:
			worth -= maxf(0.0, ELBOWS - far) / ELBOWS
		elif other.sword.in_hand() and other.daze <= 0.0 and (other != _rival or not armed):
			worth -= maxf(0.0, BERTH - far) / 40.0
	if game.perks:
		for fuse: Perks.Fuse in game.perks.fuses:
			if game.side_of(fuse.sword.by) != body.side:
				worth -= maxf(0.0, fuse.reach + SHELTER - arena.delta(at, fuse.at).length()) / 15.0
	if game.elapsed > game.walls_from - LEAVE:
		var clear := WALLS if game.closing or game.edge <= 0.0 else STANDING
		worth -= maxf(0.0, clear * _habits.wary - _room(game, at)) / 12.0
	if arena.relief.pit_at(at, Slopes.GIRTH):
		worth -= 1.0
	if _goal != Vector2.INF:
		return worth - arena.delta(at, _goal).length() / 40.0
	worth += TRAP * _sends(at)
	return worth - absf(arena.delta(at, _rival.center()).length() - _keep * (HOARD if body.sword.golden else 1.0)) / 50.0 \
		+ clampf(arena.relief.at(at) - _rival.height, -50.0, 50.0) * _climb


# How far it is from here to the wall that's closing in.
func _room(game: Series, at: Vector2) -> float:
	var middle := game.arena.width * 0.5
	return middle - game.edge - absf(game.arena.wrap_point(at).x - middle)


# Which way the nearest pit is from them: 1 long if they're right at its edge, and 0 if a blow wouldn't get them there.
func _find_trap(whom: Fighter) -> Vector2:
	var trap := Vector2.ZERO
	if Slopes.sunk(whom):
		return trap
	var relief := whom.stage.relief
	for pit: Relief.Pit in relief.pits:
		var way := -relief.off(pit, whom.center())
		var near := 1.0 - maxf(0.0, way.length() - pit.radius) / SENDS
		if near > trap.length():
			trap = way.normalized() * near
	return trap


# How surely a blow from this place would send its rival into a pit: at most 1, with them at its edge and it straight behind,
# and more than 0 only if Slopes.thrown() would take them there.
func _sends(from: Vector2) -> float:
	return maxf(0.0, 2.0 * _rival.stage.delta(from, _rival.center()).normalized().dot(_trap) - _trap.length())


# Every so often it goes for them.
func _moves(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var gap := game.arena.delta(body.center(), _rival.center())
	var far := gap.length()
	if _move == Move.NONE:
		if game.elapsed < _calm or far > FAR:
			return
		if _pounces(dt, body):
			_move = Move.LEAP
			_leaps(body, seat)
			return
		var down := Slopes.sunk(_rival)
		var sends := _sends(body.center()) > LIKELY
		var open := down or sends or _rival.daze > 0.0 or _rival.sword.rest > 0.1
		var above := body.height - _rival.height
		var helpless := _helpless(body, far)
		_nerve -= dt * (EAGER if open or _rival.sword.golden else TIMID if above < -LOWER else 1.0)
		if not helpless and (_nerve > 0.0 or _rival.sword.rest > 0.0):
			# Nobody runs into a blade that's on its way.
			return
		_nerve = _among(NERVE) * _habits.patience
		# From higher up a throw is faster and not so easy to stop.
		var odds := _throws + 0.008 * maxf(0.0, above)
		if Habits.carefree(body):
			odds += CAREFREE
		# With the golden one it would only give it away.
		if not helpless and far > NEAR and not _rival.aloft() and _dice.randf() < odds * _habits.tosses and not body.sword.golden \
				and (body.has(Perks.Perk.PIERCE) or Slopes.clear(body, _rival)):
			_tosses(body, seat, _flight(body, far))
			return
		if far > RUSH:
			_nerve = 0.2
			return
		var dives := (LEAPS + LEAPS_HIGH * maxf(0.0, above)) * _habits.dives
		_move = Move.LEAP if above > -LOWER and not down and not sends and _rival.daze <= 0.0 and _dice.randf() < dives else Move.RUSH
		_left = RUSH_TIME
	_left -= dt
	if _left <= 0.0:
		_move = Move.NONE
	elif _move == Move.RUSH:
		_way = _charge(gap, minf(far / Fighter.SPEED, 0.3))
		if body.recharge <= 0.0 and far > DASH.x and far < DASH.y and not Slopes.sunk(_rival):
			_dashes(body, seat, _way)
	else:
		_leaps(body, seat)


# Away from somebody who slashes into nothing, until their sword goes out. Then it's at them right away.
func _keeps_off(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var gap := game.arena.delta(body.center(), _rival.center())
	if not _habits.keeps_off(_rival, gap.length()):
		return false
	_move = Move.NONE
	_way = -gap.normalized()
	if game.edge > 0.0 and _room(game, body.center() + _way * NEXT) < 0.0:
		# Not into the walls.
		_way = _best_way(game, body)
	elif body.recharge <= 0.0 and gap.length() < Habits.PRESSED:
		_dashes(body, seat, _way)
	return true


# Whether it gets to them before they have a beam again.
func _helpless(body: Fighter, far: float) -> bool:
	return body.sword.in_hand() and _rival.sword.in_hand() and far < RUSH \
			and _rival.sword.out > SPENT + maxf(0.0, far - body.sword.reach - Slopes.GIRTH) / Fighter.SPEED


# At them, to where they'll be this much later. If there's a pit near them, it comes from the other side.
func _charge(gap: Vector2, later: float) -> Vector2:
	return (gap + _rival.velocity * later - _trap * minf(ROUND, gap.length() * 0.3)).normalized()


# A dash that way, unless it would end in a pit.
func _dashes(body: Fighter, seat: Controls.Seat, way: Vector2) -> bool:
	if not _gets_over(body, way):
		return false
	seat.bearing = way
	seat.button(Controls.DODGE, true)
	return true


# Whether a dash that way has solid ground at the end of it.
func _gets_over(body: Fighter, way: Vector2) -> bool:
	return not body.stage.relief.pit_at(body.center() + way * SPAN, Slopes.LIP)


# How long a throw takes to get this far, from the press on.
func _flight(body: Fighter, far: float) -> float:
	var wound := body.sword.winds(far)
	return Fighter.winds_for(wound) + far / (body.sword.power(wound) * cos(Sword.LOW))


# Throw at where they'll be this much later.
func _tosses(body: Fighter, seat: Controls.Seat, later: float) -> void:
	_askew = _dice.randfn(0.0, 0.05 * _habits.wild)
	_way_there = Slopes.towards(body, _rival)
	var there := _way_there + _rival.velocity * later
	_aim = there.normalized().rotated(_askew)
	# A little too far does no harm: it's level with them all the way.
	_far = minf(1.0, body.sword.winds(there.length()) + SPARE)
	seat.aim = _aim
	seat.button(Controls.THROW, true)
	_deft = body.has(Perks.Perk.BLAST) and _dice.randf() < Habits.DEFT * _habits.sharp


# One cut is all it takes now, so there's no waiting. It throws if nothing's in the way, or gets between them and their sword.
func _hunts(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if _move != Move.HUNT:
		_move = Move.HUNT
		_spear = _dice.randf() < _habits.tosses * (SPEAR + (CAREFREE if Habits.carefree(body) else 0.0))
	var arena := game.arena
	var gap := arena.delta(body.center(), _rival.center())
	var far := gap.length()
	var later := _flight(body, far)
	if _spear and far > SPEAR_NEAR and far < FAR and _rival.protection < later and not _rival.aloft() \
			and (body.has(Perks.Perk.PIERCE) or Slopes.clear(body, _rival)):
		_spear = false
		_tosses(body, seat, later)
		return
	var spot := gap if Slopes.sunk(_rival) else _ambush(arena, body)
	_way = spot.normalized()
	if game.edge > 0.0 and _room(game, body.center() + _way * NEXT) < 0.0:
		# Not into the walls.
		_way = _best_way(game, body)
		return
	if body.recharge <= 0.0 and spot.length() > DASH.x and spot.length() < DASH.y and _rival.protection < Fighter.DASH_WINDOW \
			and not Slopes.sunk(_rival):
		_dashes(body, seat, _way)


# Where to run to catch them on the way to their sword. If there's no catching them, that's where it lies.
func _ambush(arena: Arena, body: Fighter) -> Vector2:
	var from := arena.delta(body.center(), _rival.center())
	var home := arena.delta(_rival.center(), _rival.sword.pos)
	var pace := Fighter.SPEED * Fighter.BARE_PACE
	for i: int in range(1, STEPS + 1):
		var on := home * i / STEPS
		if (from + on).length() - body.sword.reach < Fighter.SPEED * on.length() / pace:
			return from + on
	return from + home


# Run at them and hop as soon as that would come down on their head. Up there it goes with what draws it in.
func _leaps(body: Fighter, seat: Controls.Seat) -> void:
	if body.prey >= 0:
		_way = body.swoop.normalized()
		return
	var spot := body.stage.delta(body.center(), _rival.center()) + _rival.velocity * (AIR if body.ground else AIR * 0.5)
	_way = spot.normalized() * minf(1.0, spot.length() / 30.0)
	if body.ground and Slopes.gets(body, _rival, SURE):
		_left = 0.0
		seat.button(Controls.JUMP, true)


# Whether it hops at its rival's head this very moment.
func _pounces(dt: float, body: Fighter, odds := 0.0) -> bool:
	if _rival.recharge > AIR or _rival.daze > AIR:
		odds = maxf(odds, POUNCES)
	return _dice.randf() < odds * _habits.dives * dt and not Slopes.sunk(_rival) and Slopes.gets(body, _rival, SURE)


# Whoever has come close gets slashed at, though not at once: nobody's that quick. In a hop it's after their head first.
# Without a sword it only punches whoever would lose theirs, or fall into a pit.
func _slashes(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var rival := game.nearest_rival(body)
	var gap := game.arena.delta(body.center(), rival.center())
	var armed := body.sword.in_hand()
	var reach := body.sword.reach + Slopes.GIRTH if armed else FIST
	var lead := LEAD if armed else PUNCH_LEAD
	var speed := rival.velocity - body.velocity
	var times := _habits.timing > 0.0
	# A fist takes a moment to come out, and until then they run on.
	var then := gap if armed else gap + rival.velocity * Fighter.JAB_TIME
	var soon := Habits.meets(then, speed, 0.0, reach) if times else 0.0 if (then + speed * lead).length() <= reach else INF
	if not armed and soon < INF:
		_rival = rival
		_trap = _find_trap(rival)
		if _breath > 0.0 or Slopes.sunk(rival) or (not rival.sword.in_hand() and _sends(body.center()) <= 0.0):
			soon = INF
	if soon == INF or (rival.over(body) if armed else rival.aloft()) or _habits.spares(rival) or rival.protection > lead + (Habits.AHEAD if times else 0.0) or (armed and body.sword.rest > 0.0) or body.windup > 0.0 \
			or game.arena.shot_cover(body.center(), gap, 0.0, false, false, body.hand_level()).fraction <= 1:
		_draw = INF
		soon = INF
	if times:
		if not _habits.swings(maxf(soon, rival.protection - lead), rival.sword.out > 0.0):
			return false
	elif soon == INF:
		return false
	else:
		if _draw == INF:
			_draw = 0.0 if _move == Move.RUSH or (_answer == Answer.PARRY and _threat == rival) else _among(DRAW)
		_draw -= dt
		if _draw > 0.0:
			return false
		_draw = INF
	_move = Move.NONE
	_nerve = _among(NERVE) * _habits.patience
	if not armed:
		_breath = BREATH
	seat.aim = gap.normalized()
	seat.button(Controls.ATTACK, true)
	return true


# Without a sword it still has boots and fists. It hops at somebody's head if it'd come down on it, and runs at them if a
# punch would send them into a pit.
func _dares(dt: float, body: Fighter, seat: Controls.Seat) -> bool:
	var gap := body.stage.delta(body.center(), _rival.center())
	if body.windup > 0.0:
		# On at them until its fist comes out, though not past them.
		seat.aim = gap.normalized()
		_way = seat.aim * clampf((gap.length() - HALT) / 30.0, -0.5, 1.0)
		return true
	if _habits.puzzled > 0.0 or _habits.spares(_rival) or _rival.protection > 0.0 or Slopes.sunk(_rival):
		return false
	if _move == Move.SHOVE:
		_left -= dt
		if _left <= 0.0 or _rival.daze > 0.0 or not _sends(body.center()):
			return false
	elif _breath <= 0.0 and _rival.daze <= 0.0 and _sends(body.center()) > LIKELY and gap.length() < SHOVE and _dice.randf() < SHOVES * _habits.snatch * dt:
		_move = Move.SHOVE
		_left = SHOVE_TIME
	elif _pounces(dt, body, DIVES):
		_move = Move.LEAP
		_leaps(body, seat)
		return true
	else:
		return false
	_way = _charge(gap, AIR * 0.5)
	return true


# Off to a sword, the last stretch in a dash: nobody can hit it in one. If its own comes back by itself and there's nothing
# else to get, it only has to keep out of everyone's way until then.
func _fetches(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	_move = Move.NONE
	if _goal == Vector2.INF and _comes_back(body):
		return
	if _habits.puzzled > 0.0:
		seat.button(Controls.JUMP, _habits.hops(body))
		if _habits.panics() and (game.edge <= 0.0 or _room(game, body.center()) > WALLS):
			_way = Vector2.from_angle(game.elapsed * PANIC * _round)
		return
	var home := game.arena.delta(body.center(), _goal)
	if _habits.brisk and body.recharge <= 0.0 and home.length() > 50.0 and home.length() < 180.0:
		_way = home.normalized()
		_dashes(body, seat, _way)


# It makes up its mind once about everything that comes at it: hop over it, dash aside, hit back, or notice it too late. The
# best hop over somebody who comes running ends on their head.
func _answers(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var threat := _danger(game, body)
	if not threat:
		return false
	if threat != _threat or _boots != _ducks or game.elapsed > _stale:
		_threat = threat
		_ducks = _boots
		if _boots:
			_answer = Answer.NONE if not _habits.looks() else Answer.PARRY if _dice.randf() < 0.5 else Answer.DASH
		else:
			_answer = _dice.rand_weighted(_habits.answers) as Answer
			if _answer == Answer.PARRY and not _habits.fresh():
				_answer = Answer.NONE
	_stale = game.elapsed + AGAIN
	if _boots and _answer == Answer.NONE:
		_look = maxf(_look, UNAWARE)
		return false
	if _boots:
		return _shakes_off(body, seat, threat as Fighter)
	match _answer:
		Answer.HOP when body.ground:
			if threat is Fighter and (_habits.dives >= 1.0 or _dice.randf() < _habits.dives) and Slopes.gets(body, threat as Fighter, SURE):
				_rival = threat
				_move = Move.LEAP
				_left = 0.0
			elif _due >= 0.14:
				return false
			seat.button(Controls.JUMP, true)
			return true
		Answer.DASH when _due < 0.18 and body.recharge <= 0.0:
			# Straight at its own sword when that comes back: a dash catches it.
			if threat == body.sword:
				return _dashes(body, seat, -_coming)
			return _dashes(body, seat, _coming.orthogonal() * _round) or _dashes(body, seat, _coming.orthogonal() * -_round)
		Answer.PARRY when _due < 0.1 and threat is Sword and body.sword.in_hand():
			seat.aim = -_coming
			seat.button(Controls.ATTACK, not body.sword.hasty())
			_habits.tire()
			return true
	return false


# Somebody is about to land on its head: slash at them or dash away, whichever it can.
func _shakes_off(body: Fighter, seat: Controls.Seat, from: Fighter) -> bool:
	var quick := body.recharge <= 0.0
	if body.sword.in_hand() and body.sword.rest <= 0.0 and (_answer == Answer.PARRY or not quick):
		if _due > UPWARD or from.rising >= 0.0:
			return false
		seat.aim = -_coming
		seat.button(Controls.ATTACK, true)
		return true
	if not quick or _due > 0.18:
		return false
	return _dashes(body, seat, _coming.orthogonal() * _round) or _dashes(body, seat, _coming.orthogonal() * -_round)


# The way it wants to go, but not into a pit. It goes round one or hops over it. At the edge of one with its rival in it,
# it waits for them.
func _skirts(body: Fighter, seat: Controls.Seat) -> Vector2:
	var relief := body.stage.relief
	if not body.ground:
		var under: Relief.Pit = relief.pit_at(body.landing, Slopes.LIP) if body.prey < 0 and body.landing != Vector2.INF else null
		return relief.off(under, body.landing).normalized() if under else _way
	if not _way:
		return _way
	var from := body.center()
	var rest := INF
	if _move != Move.NONE:
		rest = body.stage.delta(from, _rival.center()).length()
	elif _goal != Vector2.INF:
		rest = body.stage.delta(from, _goal).length()
	for pit: Relief.Pit in relief.pits:
		var gap := -relief.off(pit, from)
		var room := gap.length() - pit.radius
		if room > minf(BRINK, rest):
			# That's too far off, or beyond what it's on its way to.
			if pit == _pit:
				_pit = null
			continue
		if _move != Move.NONE and Slopes.sunk(_rival) and relief.pit_at(_rival.center()) == pit:
			return _way if room > RIM else Vector2.ZERO
		var turn := gap.angle_to(_way)
		var wide := asin(minf(1.0, (pit.radius + MARGIN) / gap.length()))
		if absf(turn) >= wide:
			continue
		if pit != _pit:
			_pit = pit
			_over = _dice.randf() < OVER
		var way := _way.normalized()
		var side := absf(gap.cross(way))
		if _over and side < pit.radius * INNER:
			if room > TAKE_OFF:
				return way
			if body.velocity.dot(way) * HOP_TIME > gap.dot(way) + sqrt(pit.radius * pit.radius - side * side) + PAST:
				seat.button(Controls.JUMP, true)
				return way
		return gap.normalized().rotated(wide * (signf(turn) if absf(turn) > 0.1 else _round))
	return _way


# The sword that's about to get to it, whoever is about to land on its head, or whoever comes at it with their sword.
func _danger(game: Series, body: Fighter) -> RefCounted:
	_boots = false
	for sword: Sword in game.swords:
		if sword.hot and game.side_of(sword.by) != body.side and _meets(game.arena.delta(sword.pos, body.center()), sword.velocity, 260.0):
			return sword
	for other: Fighter in game.fighters:
		if other.hp > 0 and other.side != body.side and other.prey == body.id:
			# Whether it notices is settled as soon as they take off, even if it sees them up there only a little later.
			var soon := Slopes.lands_in(other, body)
			_due = soon if soon >= 0.0 else INF
			_boots = true
			_coming = (other.velocity if other.velocity else game.arena.delta(other.center(), body.center())).normalized()
			return other
	for other: Fighter in game.fighters:
		if other.hp <= 0 or other.side == body.side or not other.sword.in_hand() or other.daze > 0.0 or other.velocity.length() < 200.0 \
				or other.prey == body.id:
			continue
		if _meets(game.arena.delta(other.center(), body.center()), other.velocity, 190.0 if other.dash > 0.0 else 130.0):
			if other.dash <= 0.0:
				_due = maxf(0.0, _due - ARM)
			return other
	return null


func _meets(gap: Vector2, velocity: Vector2, far: float) -> bool:
	_coming = velocity.normalized()
	var along := gap.dot(_coming)
	_due = along / velocity.length()
	return along > 0.0 and along < far and absf(gap.cross(_coming)) < 36.0
