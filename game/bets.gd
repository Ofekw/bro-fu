extends RefCounted
## Bets on who'll win the round, while everyone fights for themselves. Whoever is out pushes left, up or right to back
## the one who's there, and sticks with them for as long as they last. If that one wins, whoever backed them starts the
## next round with a shot more.

const Arena = preload("res://game/arena.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")

# A push this soon after going out was still meant for the fight.
const REFLEX := 0.35
# Neighbours only change places once they're this far past each other, so that nothing flickers while they're close.
const APART := 40.0
# How long a computer thinks it over, and how much longer for every seat further along.
const MULL := 0.7
const NEXT := 0.3

# Everyone who's still up, from left to right on the screen. Empty while there aren't two or three.
var row: Array[int] = []
# Whoever a push to the left, up and to the right goes to, or -1. They keep their places while someone's choosing, so that a push
# gets the one it was meant for.
var ways: Array[int] = [-1, -1, -1]
# How long everyone who's out has been able to back someone, and who backs whom.
var asked: Dictionary[int, float] = {}
var backed: Dictionary[int, int] = {}
# How long they've been without anyone to back, and whether they've let go since their last push.
var _idle: Dictionary[int, float] = {}
var _free: Dictionary[int, bool] = {}


## Whoever someone backs, or -1 if that one's out too.
func pick_of(id: int) -> int:
	var pick: int = backed.get(id, -1)
	return pick if pick in row else -1


## Whether someone's out and can back one of the others right now.
func waiting(id: int) -> bool:
	return id in asked and not row.is_empty() and pick_of(id) < 0


## The same for someone who has to be told. A computer doesn't.
func asks(id: int, seat: Controls.Seat) -> bool:
	return seat.source != Controls.CPU and _chooses(id)


## Which way to push for someone who's still up: -1 for left, 0 for up and 1 for right.
func way_to(id: int) -> int:
	return ways.find(id) - 1


func follow(up: Array[Fighter], arena: Arena) -> void:
	for body: Fighter in up:
		for known: Dictionary in [asked, backed, _idle, _free]:
			known.erase(body.id)
	var held := asked.keys().any(_chooses)
	if up.size() < 2 or up.size() > 3:
		row.clear()
		return
	var across: Dictionary[int, float] = {}
	for body: Fighter in up:
		across[body.id] = arena.on_screen(body.center()).x
	var slack := APART
	if row.size() != up.size() or not across.has_all(row):
		row.assign(across.keys())
		slack = 0.0
	for turn: int in row.size() - 1:
		for i: int in row.size() - 1:
			var left := row[i]
			if across[left] - across[row[i + 1]] > slack:
				row[i] = row[i + 1]
				row[i + 1] = left
	if not held:
		ways.assign([row[0], row[1] if row.size() == 3 else -1, row[-1]])
	for i: int in ways.size():
		if ways[i] not in row:
			ways[i] = -1
	for id: int in row:
		if id not in ways:
			ways[ways.find(-1)] = id


func _chooses(id: int) -> bool:
	return waiting(id) and asked[id] >= REFLEX


# Whether someone who's out has just backed one of the others. A computer goes for whoever it's given.
func take(id: int, seat: Controls.Seat, guess: int, dt: float) -> bool:
	asked[id] = asked.get(id, 0.0) + dt
	var pick := _push(id, seat)
	if not waiting(id):
		_idle[id] = 0.0
		return false
	_idle[id] = _idle.get(id, 0.0) + dt
	if seat.source == Controls.CPU:
		pick = guess if _idle[id] >= MULL + NEXT * id else -1
	if pick < 0:
		return false
	backed[id] = pick
	return true


# Whoever someone has just started to push towards, or -1.
func _push(id: int, seat: Controls.Seat) -> int:
	var way := seat.heading()
	var fresh: bool = way != Vector2.ZERO and _free.get(id, false)
	_free[id] = way == Vector2.ZERO
	if not fresh or asked[id] < REFLEX:
		return -1
	if absf(way.x) >= absf(way.y):
		return ways[2 if way.x > 0.0 else 0]
	return ways[1] if way.y < 0.0 else -1
