## How a computer fights while the canyon lies on its back. It can run straight to any place there, so there's no way to
## look for. It goes round somebody at a distance, likes to stand higher than they do, and every second or two it makes
## its move: a throw, a dash with a slash at the end of it, or a hop onto their head. Whoever has lost their sword it hunts.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Habits = preload("res://game/habits.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")

enum Move { NONE, RUSH, LEAP, HUNT }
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
# How far off it throws from, and how much more often if there's little to lose: with another one in its other hand, or with
# one that comes back by itself, if they're too far off to get here before that.
const NEAR := 120.0
const FAR := 440.0
const CAREFREE := 0.3
const SAFE := 180.0
# One that comes back by itself never sticks anywhere for longer than this, unless there's a cliff in its way.
const WAIT := 0.5
# How close it has to be to run at somebody, how long it keeps that up, and where the dash comes in.
const RUSH := 240.0
const RUSH_TIME := 1.1
const DASH := Vector2(110, 200)
# How often it throws at somebody without a sword instead of running after them, and from how close.
const SPEAR := 0.5
const SPEAR_NEAR := 70.0
# How much closer somebody without a sword seems to be, and in how many steps it looks for a place to catch them.
const EASY := 0.45
const STEPS := 6
# How much closer whoever has the golden sword seems to be, and how much more of a distance it keeps while it has that itself.
const RICH := 0.5
const HOARD := 1.6
# A hop comes down on a head this far on and this much later.
const LEAP := 113.0
const LEAP_TIME := 0.35
# How long it is from one move to the next. That comes sooner against somebody who can't hit back, and later against
# somebody who stands higher.
const NERVE := Vector2(0.9, 2.6)
const EAGER := 3.0
const TIMID := 0.5
const LOWER := 20.0
# Nobody makes a move this early in a round, or this soon after the canyon has come down.
const OPENING := Vector2(1.2, 2.2)
const LANDING := Vector2(0.3, 0.7)
# How long it takes to slash at somebody who has come close, and how far ahead it looks for that.
const DRAW := Vector2(0.04, 0.2)
const LEAD := 0.08
const FIST := 46.0
# For how long it sticks to its answer to a sword or somebody coming at it.
const AGAIN := 0.4
# How much further away somebody seems to be whom it leaves alone for now.
const SPARED := 3.0
# How fast it turns while it runs round in circles, in radians a second.
const PANIC := 9.0
# Somebody who comes running does harm this long before they're there.
const ARM := 0.2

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
var _deft := false
var _move := Move.NONE
var _left := 0.0
var _draw := INF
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


func _init(key := 0, habits: Habits = null) -> void:
	_dice.seed = key
	_habits = habits if habits else Habits.new(Rules.Skill.CRACKED)
	_keep = _dice.randf_range(130.0, 200.0)
	_climb = _dice.randf_range(0.012, 0.03)
	_throws = _dice.randf_range(0.4, 0.7)
	_nerve = _among(NERVE) * _habits.patience


func drive(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	for bit: int in [Controls.JUMP, Controls.DODGE, Controls.DROP, Controls.ATTACK, Controls.THROW]:
		seat.button(bit, false)
	seat.bearing = Vector2.ZERO
	if game.elapsed < _seen or game.elapsed > _seen + 0.5:
		_calm = game.elapsed + (_among(OPENING) * _habits.opening if game.elapsed < 1.0 else _among(LANDING))
	_seen = game.elapsed
	_goal = _find_goal(game, body)
	_look -= dt
	if _look <= 0.0 or _rival not in game.fighters or _rival.hp <= 0:
		_look = _dice.randf_range(0.08, 0.2)
		_rival = _victim(game, body)
		if _dice.randf() < 0.08:
			_round = -_round
		if _rival and _move == Move.NONE:
			_way = _best_way(game, body)
	if body.daze > 0.0 or body.lock > 0.0:
		_move = Move.NONE
		seat.motion(Vector2.ZERO, false)
		return
	if Slopes.sunk(body):
		# Out of that pit first of all, even with nobody left to fight.
		_move = Move.NONE
		seat.motion(_way if _way else body.heading, false)
		return
	if not _rival:
		_move = Move.NONE
		seat.motion(Vector2.ZERO, false)
		return
	seat.aim = _aim if body.drawn > 0.0 else Slopes.towards(body, _rival).normalized()
	if _deft and not body.sword.in_hand() and Habits.just_missed(game, body):
		# Now it blows up or turns round.
		_deft = false
		seat.button(Controls.THROW, true)
	if not _answers(game, body, seat) and not _slashes(dt, game, body, seat):
		if not body.sword.in_hand():
			_fetches(game, body, seat)
		elif _habits.spares(_rival):
			# Let them get their sword first.
			_move = Move.NONE
			seat.button(Controls.JUMP, _habits.hops(body))
		elif _rival.sword.in_hand() or game.elapsed < _calm:
			if _move == Move.HUNT:
				_move = Move.NONE
			_moves(dt, game, body, seat)
		else:
			_hunts(game, body, seat)
		if _move == Move.NONE and _goal != Vector2.INF:
			# The last few steps are straight there.
			var rest := game.arena.delta(body.center(), _goal)
			if rest.length() < NEXT:
				_way = rest.normalized()
	seat.motion(_way, false)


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
		if other.daze > 0.0:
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


# The golden sword or its own, if that's somewhere else and doesn't come back by itself. Otherwise a power-up it can use, or
# the other one of its two swords.
func _find_goal(game: Series, body: Fighter) -> Vector2:
	if _habits.puzzled <= 0.0 and Habits.covets(game, body):
		return game.job.sword.pos
	if not body.sword.in_hand():
		return body.sword.pos if _habits.puzzled <= 0.0 and not _comes_back(game, body) else Vector2.INF
	var prize := game.perks.prize if game.perks else null
	if prize and (body.kit.size() < Perks.MOST or game.arena.delta(body.center(), prize.center()).length() < TREAT):
		return prize.center()
	return body.other.pos if body.other and not body.other.in_hand() else Vector2.INF


func _comes_back(game: Series, body: Fighter) -> bool:
	return body.sword.called \
			or (game.perks and game.perks.brings_back(body) and (body.sword.state == Sword.State.FLYING or body.sword.age < WAIT))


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
	if _goal != Vector2.INF:
		return worth - arena.delta(at, _goal).length() / 40.0
	return worth - absf(arena.delta(at, _rival.center()).length() - _keep * (HOARD if body.sword.golden else 1.0)) / 50.0 \
		+ clampf(arena.relief.at(at) - _rival.height, -50.0, 50.0) * _climb


# How far it is from here to the wall that's closing in.
func _room(game: Series, at: Vector2) -> float:
	var middle := game.arena.width * 0.5
	return middle - game.edge - absf(game.arena.wrap_point(at).x - middle)


# Every so often it goes for them.
func _moves(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	var gap := game.arena.delta(body.center(), _rival.center())
	var far := gap.length()
	if _move == Move.NONE:
		if game.elapsed < _calm or far > FAR:
			return
		var open := _rival.daze > 0.0 or _rival.sword.rest > 0.1
		var above := body.height - _rival.height
		_nerve -= dt * (EAGER if open or _rival.sword.golden else TIMID if above < -LOWER else 1.0)
		if _nerve > 0.0:
			return
		_nerve = _among(NERVE) * _habits.patience
		# From higher up a throw is faster and not so easy to stop.
		var odds := _throws + 0.008 * maxf(0.0, above)
		if (body.has(Perks.Perk.RETURN) and far > SAFE) or (body.other and body.other.in_hand()):
			odds += CAREFREE
		# With the golden one it would only give it away.
		if far > NEAR and not _rival.aloft() and _dice.randf() < odds * _habits.tosses and not body.sword.golden \
				and (body.has(Perks.Perk.PIERCE) or Slopes.clear(body, _rival)):
			_tosses(body, seat, far / body.sword.speed + Fighter.DRAW_TIME)
			return
		if far > RUSH:
			_nerve = 0.2
			return
		_move = Move.LEAP if above > -LOWER and _rival.daze <= 0.0 and _dice.randf() < 0.35 * _habits.dives else Move.RUSH
		_left = RUSH_TIME
	_left -= dt
	if _left <= 0.0 and body.ground:
		_move = Move.NONE
	elif _move == Move.RUSH:
		_way = (gap + _rival.velocity * minf(far / Fighter.SPEED, 0.3)).normalized()
		if body.recharge <= 0.0 and far > DASH.x and far < DASH.y:
			seat.bearing = _way
			seat.button(Controls.DODGE, true)
	else:
		_leaps(body, seat, gap)


# Throw at where they'll be this much later.
func _tosses(body: Fighter, seat: Controls.Seat, later: float) -> void:
	_aim = (Slopes.towards(body, _rival) + _rival.velocity * later).normalized().rotated(_dice.randfn(0.0, 0.05 * _habits.wild))
	seat.aim = _aim
	seat.button(Controls.THROW, true)
	_deft = (body.has(Perks.Perk.BLAST) or body.has(Perks.Perk.RETURN)) and _dice.randf() < Habits.DEFT * _habits.sharp


# One cut is all it takes now, so there's no waiting. It throws if nothing's in the way, or gets between them and their sword.
func _hunts(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	if _move != Move.HUNT:
		_move = Move.HUNT
		var carefree := body.has(Perks.Perk.RETURN) or (body.other and body.other.in_hand())
		_spear = _dice.randf() < _habits.tosses * (SPEAR + (CAREFREE if carefree else 0.0))
	var arena := game.arena
	var gap := arena.delta(body.center(), _rival.center())
	var far := gap.length()
	var later := far / body.sword.speed + Fighter.DRAW_TIME
	if _spear and far > SPEAR_NEAR and far < FAR and _rival.protection < later and not _rival.aloft() \
			and (body.has(Perks.Perk.PIERCE) or Slopes.clear(body, _rival)):
		_spear = false
		_tosses(body, seat, later)
		return
	var spot := _ambush(arena, body)
	_way = spot.normalized()
	if game.edge > 0.0 and _room(game, body.center() + _way * NEXT) < 0.0:
		# Not into the walls.
		_way = _best_way(game, body)
		return
	if body.recharge <= 0.0 and spot.length() > DASH.x and spot.length() < DASH.y and _rival.protection < Fighter.DASH_WINDOW:
		seat.bearing = _way
		seat.button(Controls.DODGE, true)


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


# Run at them, jump at the right distance and steer on the way down.
func _leaps(body: Fighter, seat: Controls.Seat, gap: Vector2) -> void:
	var spot := gap + _rival.velocity * (LEAP_TIME if body.ground else 0.1)
	_way = spot.normalized() * minf(1.0, spot.length() / 30.0)
	if body.ground and absf(spot.length() - LEAP) < 12.0:
		_left = LEAP_TIME * 1.5
		seat.button(Controls.JUMP, true)


# Whoever has come close gets slashed at, though not at once: nobody's that quick. In a hop it's after their head first.
func _slashes(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var rival := game.nearest_rival(body)
	var gap := game.arena.delta(body.center(), rival.center())
	var armed := body.sword.in_hand()
	var reach := body.sword.reach + Slopes.GIRTH if armed else FIST
	var lead := LEAD / body.sword.pace if armed else LEAD
	var speed := rival.velocity - body.velocity
	var times := _habits.timing > 0.0
	var soon := Habits.meets(gap, speed, 0.0, reach) if times else 0.0 if (gap + speed * lead).length() <= reach else INF
	if soon == INF or rival.aloft() or _habits.spares(rival) \
			or rival.protection > lead + (Habits.AHEAD if times else 0.0) or (armed and body.sword.rest > 0.0) or body.windup > 0.0 \
			or (_move == Move.LEAP and not body.ground and rival.daze <= 0.0) or game.arena.shot_cover(body.center(), gap, 0.0, false, false, body.hand_level()).fraction <= 1:
		_draw = INF
		soon = INF
	if times:
		if not _habits.swings(maxf(soon, rival.protection - lead)):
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
	seat.aim = gap.normalized()
	seat.button(Controls.ATTACK, true)
	return true


# Off to a sword, the last stretch in a dash: nobody can hit it in one. If its own comes back by itself and there's nothing
# else to get, it only has to keep out of everyone's way until then.
func _fetches(game: Series, body: Fighter, seat: Controls.Seat) -> void:
	_move = Move.NONE
	if _goal == Vector2.INF and _comes_back(game, body):
		return
	if _habits.puzzled > 0.0:
		seat.button(Controls.JUMP, _habits.hops(body))
		if _habits.panics() and (game.edge <= 0.0 or _room(game, body.center()) > WALLS):
			_way = Vector2.from_angle(game.elapsed * PANIC * _round)
		return
	var home := game.arena.delta(body.center(), _goal)
	if _habits.brisk and body.recharge <= 0.0 and home.length() > 50.0 and home.length() < 180.0:
		_way = home.normalized()
		seat.bearing = _way
		seat.button(Controls.DODGE, true)


# It makes up its mind once about everything that comes at it: hop over it, dash aside, hit back, or notice it too late.
func _answers(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	var threat := _danger(game, body)
	if not threat:
		return false
	if threat != _threat or game.elapsed > _stale:
		_threat = threat
		_answer = _dice.rand_weighted(_habits.answers) as Answer
		if _answer == Answer.PARRY and not _habits.fresh():
			_answer = Answer.NONE
	_stale = game.elapsed + AGAIN
	match _answer:
		Answer.HOP when _due < 0.14 and body.ground:
			seat.button(Controls.JUMP, true)
			return true
		Answer.DASH when _due < 0.18 and body.recharge <= 0.0:
			# Straight at its own sword when that comes back: a dash catches it.
			seat.bearing = -_coming if threat == body.sword else _coming.orthogonal() * _round
			seat.button(Controls.DODGE, true)
			return true
		Answer.PARRY when _due < 0.1 and threat is Sword and body.sword.in_hand():
			seat.aim = -_coming
			seat.button(Controls.ATTACK, true)
			_habits.tire()
			return true
	return false


# The sword that's about to get to it, or whoever comes at it with theirs.
func _danger(game: Series, body: Fighter) -> RefCounted:
	for sword: Sword in game.swords:
		if sword.hot and game.side_of(sword.by) != body.side and _meets(game.arena.delta(sword.pos, body.center()), sword.velocity, 260.0):
			return sword
	for other: Fighter in game.fighters:
		if other.hp <= 0 or other.side == body.side or not other.sword.in_hand() or other.daze > 0.0 or other.velocity.length() < 200.0:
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
