## How a computer fights while the canyon lies on its back. It can run straight to any place there, so there's no way to
## look for: it goes for high ground, throws from up there, and gets out of the way of what's thrown at it.
extends RefCounted

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Series = preload("res://game/series.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")

enum Answer { NONE, HOP, DASH, PARRY }

# How far they throw from, and how close somebody has to be for a punch.
const NEAR := 130.0
const FAR := 430.0
const FIST := 46.0

var _dice := RandomNumberGenerator.new()
# How long until it looks round again, which way it runs until then, and whether nothing's in the way of a throw.
var _look := 0.0
var _way := Vector2.ZERO
var _clear := false
# How long until it hits out again.
var _nerve := 0.3
# Which way round somebody it goes.
var _round := 1.0
# The sword that's coming at it, and what it means to do about that.
var _threat: Sword
var _returns := 0
var _answer := Answer.NONE


func _init(key := 0) -> void:
	_dice.seed = key


func drive(dt: float, game: Series, body: Fighter, seat: Controls.Seat) -> void:
	for bit: int in [Controls.JUMP, Controls.DODGE, Controls.DROP, Controls.ATTACK, Controls.THROW]:
		seat.button(bit, false)
	seat.bearing = Vector2.ZERO
	_look -= dt
	_nerve -= dt
	var rival := game.nearest_rival(body)
	if not rival or body.daze > 0.0 or body.lock > 0.0:
		seat.motion(Vector2.ZERO, false)
		return
	var arena := game.arena
	var sword := body.sword
	var gap := arena.delta(body.center(), rival.center())
	var far := gap.length()
	var sight := Slopes.towards(body, rival)
	seat.aim = sight.normalized()
	if _look <= 0.0:
		_look = _dice.randf_range(0.08, 0.2)
		if _dice.randf() < 0.1:
			_round = -_round
		_clear = far < FAR and arena.shot_cover(body.center(), gap, 0.0, false, true, body.hand_level()).fraction > 1
		_way = _choose(arena, body, rival, gap)
	if _answers(game, body, seat):
		pass
	elif not sword.in_hand():
		var home := arena.delta(body.center(), sword.pos)
		_way = home.normalized()
		if far < FIST and _nerve <= 0.0:
			_nerve = _dice.randf_range(0.2, 0.5)
			seat.button(Controls.ATTACK, true)
		elif home.length() > 60.0 and home.length() < 200.0 and body.recharge <= 0.0:
			seat.bearing = _way
			seat.button(Controls.DODGE, true)
	elif _nerve <= 0.0 and far <= sword.reach + Slopes.GIRTH:
		_nerve = _dice.randf_range(0.2, 0.5)
		seat.button(Controls.ATTACK, true)
	elif _nerve <= 0.0 and far > NEAR and _clear and not rival.aloft():
		_nerve = _dice.randf_range(0.5, 1.5)
		seat.aim = (sight + rival.velocity * far / sword.speed).normalized().rotated(_dice.randfn(0.0, 0.05))
		seat.button(Controls.THROW, true)
	elif far > 110.0 and far < 230.0 and body.recharge <= 0.0 and _dice.randf() < 0.02:
		seat.bearing = gap.normalized()
		seat.button(Controls.DODGE, true)
	seat.motion(_way, false)


# At them, a little to one side, and uphill as long as they're not close.
func _choose(arena: Arena, body: Fighter, rival: Fighter, gap: Vector2) -> Vector2:
	var way := gap.normalized()
	if rival.daze > 0.0 or gap.length() < 90.0:
		return way
	var up := arena.relief.slope(body.center())
	way += way.orthogonal() * _round * 0.45 + up * (0.9 if body.height <= rival.height + 8.0 else 0.3)
	return way.normalized()


# It makes up its mind once about every throw: hop over it, dash aside, send it back, or notice it too late.
func _answers(game: Series, body: Fighter, seat: Controls.Seat) -> bool:
	for sword: Sword in game.swords:
		if not sword.hot or game.side_of(sword.by) == body.side:
			continue
		var gap := game.arena.delta(sword.pos, body.center())
		var along := gap.dot(sword.way)
		if along < 0.0 or along > 260.0 or absf(gap.cross(sword.way)) > 34.0:
			continue
		if _threat != sword or _returns != sword.returns:
			_threat = sword
			_returns = sword.returns
			_answer = _dice.randi_range(0, 3) as Answer
		var left := along / sword.velocity.length()
		match _answer:
			Answer.HOP when left < 0.14 and body.ground:
				seat.button(Controls.JUMP, true)
				return true
			Answer.DASH when left < 0.2 and body.recharge <= 0.0:
				seat.bearing = sword.way.orthogonal() * _round
				seat.button(Controls.DODGE, true)
				return true
			Answer.PARRY when left < 0.1 and body.sword.in_hand():
				seat.aim = -sword.way
				seat.button(Controls.ATTACK, true)
				return true
		return false
	_threat = null
	return false
