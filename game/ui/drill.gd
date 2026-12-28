extends RefCounted
## What the controls guide shows: one move at a time, acted out by a fighter. Whatever a player tries comes next, done
## by their own fighter, and while nobody tries anything the page goes through all of them by itself.

const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Marker = preload("res://game/ui/marker.gd")
const DESK := Bindings.Side.DESK
const PAD := Bindings.Side.PAD

# PUNCH is what a slash is without a sword.
enum Move { MOVE, JUMP, DROP, SLASH, DASH, THROW, PUNCH }

# What there is to see, in this order.
const STOPS: Array[int] = [Move.SLASH, Move.THROW, Move.PUNCH, Move.JUMP, Move.DASH, Move.DROP, Move.MOVE]
# The move that each action of a layout makes.
const ROWS := [Move.MOVE, Move.MOVE, Move.JUMP, Move.DROP, Move.SLASH, Move.DASH, Move.THROW]
# The inputs no layout holds: pushing a gamepad's stick to a side, or down.
const STICK_OVER := 1 << 16
const STICK_DOWN := 1 << 17
# How long a move is shown at least, how long before it the page has turned to it, how long nobody moves before the next
# one, and how long if somebody asked for this one or nothing may move.
const STAYS := 3.6
const LEADS := 0.5
const BREAK := 0.35
const WAITS := 3.5
# How long a move that was tried stays lit, and a button that the fighter presses.
const GLOWS := 0.7
const TAPS := 0.3
# How long the reader has to be quiet before the page turns to somebody else.
const QUIET := 1.5

# Whose buttons are shown, or -1 while the guide is shut, and whether a dash can go any way.
var reader := -1
var any_way := false
# The side of the layout the reader uses, or -1 as long as nobody knows, and whether nobody has pressed anything yet.
var using := -1
var fresh := true
# The move on show, who shows it, and how often the page has turned, so the fighter knows when to start over.
var at: int = Move.MOVE
var who := 0
var turn := 0
# How long they have been at it, and how long it takes once. The fighter says so, and until then it's 0.
var played := 0.0
var lasts := 0.0
# Whether somebody has asked for it.
var asked := false
# When the fighter can go on with the move somebody asks for once more, in seconds of it, or INF if they have to start
# over. And whether they have just skipped ahead to there.
var next := INF
var skips := false
# Which of the move's hints the fighter is showing right now, from 1 on, or 0, and how long that has been there.
var extra := 0
var told := 0.0
# How long ago somebody tried each move, and who did it last, or -1.
var tried: Array[float] = []
var known: Array[int] = []
# Where the dash that somebody tries goes, or zero while the fighter just shows it. Down is down the screen. And which
# way it goes if they don't point anywhere: to the middle.
var dashes := Vector2.ZERO
var inward := 1.0
# Which way somebody ran last.
var way := 1.0
# The marker over somebody without a sword, or who has just been killed, as in a match, and how solid it is.
var tag := Marker.new()
var tagged := 0.0
# How long somebody has been holding B to go back, as a share of how long it takes.
var leaving := 0.0
# Whether nothing may move.
var still := false
var _hint := 0
var _quiet := 0.0
var _pause := 0.0
# The button the fighter pressed last, how long ago, which way it was pushing, and how long ago it did that before.
var _pressing := -1
var _pressed := INF
var _pointed := INF
var _toward := Vector2.ZERO
# How long ago each input was used, by its side of a layout and its code.
var _lit: Dictionary[Vector2i, float] = {}
# Where each gamepad's sticks and triggers are, and which of them are still pushed.
var _leans: Dictionary[Vector2i, Vector2] = {}
var _held: Dictionary[Vector3i, bool] = {}
# What each device is holding down, whose dash was the last, and how long ago that was.
var _seats: Dictionary[int, Controls.Seat] = {}
var _dasher := Controls.EMPTY
var _since_dash := INF


func open(controls: Controls, with_ways: bool) -> void:
	reader = controls.guide_seat()
	any_way = with_ways
	var source := controls.seats[reader].source
	using = DESK if source == Controls.WASD else PAD if source >= 0 else -1
	fresh = true
	tagged = 0.0
	way = 1.0
	_quiet = 0.0
	_lit.clear()
	_leans.clear()
	_held.clear()
	_seats.clear()
	_dasher = Controls.EMPTY
	_since_dash = INF
	tried.resize(Move.size())
	tried.fill(INF)
	known.resize(Move.size())
	known.fill(-1)
	show(STOPS[0], reader, LEADS)


func tick(dt: float, calm := false) -> void:
	still = calm
	_quiet += dt
	told += dt
	if extra != _hint:
		_hint = extra
		told = 0.0
	_since_dash += dt
	_pressed += dt
	_pointed += dt
	for move: int in Move.size():
		tried[move] += dt
	for input: Vector2i in _lit:
		_lit[input] += dt
	# The next one comes once this one was shown often enough.
	if goes() and not still:
		_pause = 0.0
		return
	_pause += dt
	if _pause >= (WAITS if asked or still else BREAK):
		var move := _following()
		# As long as nobody has pressed anything, everybody gets a turn.
		show(move, (reader + STOPS.find(move)) % 4 if fresh else reader, LEADS)


func _following() -> int:
	return STOPS[(STOPS.find(at) + 1) % STOPS.size()]


# Turns to a move and starts it from the top, done by this player's fighter, after a moment to get ready.
func show(move: int, id: int, lead := 0.0) -> void:
	at = move
	who = id
	turn += 1
	played = -lead
	lasts = 0.0
	asked = false
	next = INF
	skips = false
	extra = 0
	told = 0.0
	dashes = Vector2.ZERO
	_pause = 0.0
	_pressed = INF
	_pointed = INF


# Somebody wants to see this one, or whatever comes next.
func pick(move := -1) -> void:
	show(move if move >= 0 else _following(), reader, LEADS)
	asked = true


# How often it's shown. Short moves come more than once, unless somebody has just tried one.
func times() -> int:
	return 1 if asked or lasts <= 0.0 else maxi(1, roundi(STAYS / lasts))


func goes() -> bool:
	return lasts <= 0.0 or played < lasts * times()


# How far into the move the fighter is. Once it's over they stay at its end.
func beat() -> float:
	return fposmod(maxf(played, 0.0), lasts) if goes() else lasts


# The fighter presses a button for a move, and pushes this way if it needs that.
func press(move: int, toward := Vector2.ZERO) -> void:
	_pressing = move
	_pressed = 0.0
	_toward = toward


# The fighter is about to press it, and already pushes this way.
func point(move: int, toward: Vector2) -> void:
	_pressing = move
	_pointed = 0.0
	_toward = toward


# How brightly that button is lit, or the one that pushes this way, or whatever pushes.
func shows(move: int, toward := Vector2.ZERO, pushes := false) -> float:
	if move != _pressing or (toward and toward.dot(_toward) < 0.1):
		return 0.0
	return 1.0 - smoothstep(0.1, TAPS, minf(_pressed, _pointed) if toward or pushes else _pressed)


# Which way it's pushing right now, or zero.
func leans(move: int) -> Vector2:
	return _toward if move == _pressing and minf(_pressed, _pointed) < TAPS else Vector2.ZERO


# How brightly a move is lit because somebody has just tried it, from 1 down to 0.
func glow(move: int) -> float:
	return 1.0 - smoothstep(0.4, GLOWS, tried[move])


# The same for a single input.
func heat(side: int, input: int) -> float:
	return 1.0 - smoothstep(0.2, GLOWS, _lit.get(Vector2i(side, input), INF))


# Shows the move that something pressed or pushed would make in a match.
func feed(event: InputEvent, device: int, controls: Controls) -> void:
	if reader < 0 or event is InputEventMouseMotion:
		return
	var side := DESK if device == Controls.WASD else PAD
	var seat := _hold(event, device, side, controls)
	if event is InputEventJoypadMotion and _lean(event, device, controls):
		return
	var code := Bindings.code_of(event, side)
	if code == Bindings.NONE:
		return
	var id := _reads(device, controls)
	var row := Bindings.ACTIONS.find(_layout(device, controls).bits(side, code))
	if row < 0:
		return
	if row < 4 and _turns(device):
		_lit[Vector2i(side, code)] = 0.0
		return
	var move: int = ROWS[row]
	if move == Move.JUMP and side == PAD and seat.heading().y > 0.9:
		# Down alone only says where to, as in a match.
		move = Move.DROP
		_lit[Vector2i(side, STICK_DOWN)] = 0.0
	elif move == Move.SLASH and at == Move.PUNCH:
		move = Move.PUNCH
	_try(move, side, code, id)
	if row < 2:
		way = -1.0 if row == 0 else 1.0
	elif move == Move.DASH:
		var toward := seat.heading() if any_way else Vector2(signf(seat.heading().x), 0)
		dashes = toward if toward else Vector2(inward, 0)
		_dasher = device if any_way else Controls.EMPTY
		_since_dash = 0.0


# The fighter is there and goes on with it.
func play(dt: float) -> void:
	played += dt


# How much of its time on show is over, or 0 while somebody has asked for it.
func progress() -> float:
	return 0.0 if asked or lasts <= 0.0 else clampf(played / (lasts * times()), 0.0, 1.0)


# Anybody without a seat uses the buttons that are shown.
func _layout(device: int, controls: Controls) -> Bindings:
	var own := controls.layout_of(device)
	return own if own else controls.seats[reader].layout


# Keeps track of what somebody holds down, as a match does, because a dash goes where they point.
func _hold(event: InputEvent, device: int, side: int, controls: Controls) -> Controls.Seat:
	if not _seats.has(device):
		_seats[device] = Controls.Seat.new(device)
	var seat := _seats[device]
	var code := Bindings.NONE
	if event is InputEventKey:
		code = Bindings.key_of(event)
	elif event is InputEventMouseButton:
		code = Bindings.MOUSE | event.button_index
	elif event is InputEventJoypadButton:
		code = event.button_index
		if code == JOY_BUTTON_DPAD_UP:
			seat.raised = event.is_pressed()
		elif code == JOY_BUTTON_DPAD_DOWN:
			seat.lowered = event.is_pressed()
	elif event is InputEventJoypadMotion and event.axis >= JOY_AXIS_TRIGGER_LEFT:
		code = Bindings.TRIGGER | event.axis
	if code != Bindings.NONE:
		seat.button(_layout(device, controls).bits(side, code), event.is_pressed())
	return seat


# Whether they point somewhere right after pressing Dash. That still turns the dash, as it does in a match.
func _turns(device: int) -> bool:
	if device != _dasher or _since_dash > Fighter.LATE_WAY:
		return false
	var toward := _seats[device].heading()
	if toward:
		dashes = toward
	return toward != Vector2.ZERO


# Whose press this is. The page turns to them unless its reader is still busy.
func _reads(device: int, controls: Controls) -> int:
	var id := controls.seat_of(device)
	if id < 0:
		return reader
	if id == reader or _quiet > QUIET:
		reader = id
		_quiet = 0.0
	return id


# Takes in a stick. A trigger is left to the layout, but only once for each pull.
func _lean(event: InputEventJoypadMotion, device: int, controls: Controls) -> bool:
	var which := Vector2i(device, event.axis >> 1)
	var pushed: Vector2 = _leans.get(which, Vector2.ZERO)
	pushed[event.axis & 1] = event.axis_value
	_leans[which] = pushed
	if which.y > 1:
		return not _reaches(Vector3i(device, event.axis, 0), event.axis_value, Bindings.PULL, Controls.TRIGGER_RELEASE)
	# The one that moves them is the right one for somebody who has swapped them.
	if which.y == int(_layout(device, controls).swapped):
		_seats[device].motion(pushed)
		var turns := _turns(device)
		for toward: int in [-1, 1]:
			if _reaches(Vector3i(device, 0, toward), pushed.x * toward, 0.5, 0.3) and not turns:
				_try(Move.MOVE, PAD, STICK_OVER, _reads(device, controls))
				way = toward
	return true


# Whether something has just been pushed this far. It has to come most of the way back before it counts again.
func _reaches(what: Vector3i, share: float, far: float, near: float) -> bool:
	var was: bool = _held.get(what, false)
	_held[what] = share >= (near if was else far)
	return _held[what] and not was


func _try(move: int, side: int, input: int, id: int) -> void:
	if id == reader:
		using = side
	if move == at and id == who and asked and next < INF:
		# They are still at it and go on from there. A little earlier, so nothing that begins right then is left out.
		played = next - 0.001
		skips = true
		_pause = 0.0
	else:
		show(move, id)
		asked = true
	fresh = false
	known[move] = id
	tried[move] = 0.0
	_lit[Vector2i(side, input)] = 0.0
