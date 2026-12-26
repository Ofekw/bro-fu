extends RefCounted
## What the readers of the controls guide try out, and how far the fighters who show the moves have got.

const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Marker = preload("res://game/ui/marker.gd")
const DESK := Bindings.Side.DESK
const PAD := Bindings.Side.PAD

enum Move { MOVE, JUMP, DROP, AIM, SHOOT, DASH, BRO }

# The move that each action of a layout makes.
const ROWS := [Move.MOVE, Move.MOVE, Move.JUMP, Move.DROP, Move.SHOOT, Move.DASH, Move.BRO]
# The inputs no layout holds: a gamepad's sticks and the mouse pointer.
const STICK_OVER := 1 << 16
const STICK_DOWN := 1 << 17
const STICK_ROUND := 1 << 18
const POINTER := 1 << 26
# Where the middle of each move's column is, with and without the Bro-Fu. The fighters who go round, shoot
# and dash need more room.
const COLUMNS: Array[float] = [169, 344, 524, 729, 954, 1164]
const MORE_COLUMNS: Array[float] = [134, 272, 410, 541, 748, 948, 1142]
# How far into each move its fighter stops and waits: the moment that says most about it.
const POSES: Array[float] = [0.0, 0.34, 0.25, 0.0, 0.08, 0.305, 1.6]
# How long nobody moves before the next one shows a move, and how much later than the one before each of
# them strikes the first pose.
const BREAK := 0.35
const RIPPLE := 0.08
# How high on the screen the fighters' chests are.
const CHEST := 412.0
# How long a move that was tried stays lit, and a button that a fighter presses.
const GLOWS := 0.7
const TAPS := 0.3
# How dark the other moves are while a fighter shows the one that was tried, and how long that takes.
const SHADE := 0.45
const DIMS := 0.15
# How long the crosshair stays where a reader has put it, where it waits, and how fast it gets back there,
# in radians a second.
const AIMS := 2.0
const RESTS := -PI * 0.35
const SWINGS := 12.0
# How long the reader has to be quiet before the page turns to somebody else.
const QUIET := 1.5

# How somebody who's out gets back in before the next map: not at all, as a head on its way to a teammate, or out of
# their grave.
enum Again { NEVER, HOP, CLIMB }

# Whose buttons are shown, or -1 while the guide is shut, whether the Bro-Fu is one of the moves, and whether
# a dash can go any way.
var reader := -1
var bro := false
var any_way := false
var again := Again.NEVER
# The side of the layout the reader uses, or -1 as long as nobody knows.
var using := -1
# Whether nobody has pressed anything yet.
var fresh := true
# For each move: how long it takes once, which the fighters say, and how far its fighter is from the pose at
# the end, how long ago somebody tried it, and who that was.
var lasts: Array[float] = []
var since: Array[float] = []
var tried: Array[float] = []
var who: Array[int] = []
# The fighters say whether they are just showing what else a move does, and how long ago a shot was caught.
var extra: Array[bool] = []
var gain := INF
# Where the dash that somebody tries goes, or zero while its fighter just shows it. Down is down the screen.
var dashes := Vector2.ZERO
# The marker that counts the shots of the one who shoots, as in a match, and how solid it is.
var tag := Marker.new()
var tagged := 0.0
# How dark each move is.
var shade: Array[float] = []
# Which way the first fighter runs.
var way := 1.0
# How long somebody has been holding B to go back, as a share of how long it takes.
var leaving := 0.0
var _quiet := 0.0
# Whose turn it is to show a move next, and for how long nobody has moved.
var _turn := 0
var _pause := 0.0
# How long ago each move became the one to watch.
var _leads: Array[float] = []
# Where the crosshair is, as an angle.
var _angle := RESTS
# How long ago the fighters pressed a button for each move, which way they were pushing, and how long ago they
# last did that before they pressed it.
var _pressed: Array[float] = []
var _toward: Array[Vector2] = []
var _pointed: Array[float] = []
# How long ago each input was used, by its side of a layout and its code.
var _lit: Dictionary[Vector2i, float] = {}
# Where each gamepad's sticks and triggers are, and which of them are still pushed.
var _leans: Dictionary[Vector2i, Vector2] = {}
var _held: Dictionary[Vector3i, bool] = {}
# What each device is holding down, whose dash was the last, and how long ago that was.
var _seats: Dictionary[int, Controls.Seat] = {}
var _dasher := Controls.EMPTY
var _since_dash := INF


func open(controls: Controls, with_bro: bool, with_ways: bool, back_in := Again.NEVER) -> void:
	reader = controls.guide_seat()
	bro = with_bro
	any_way = with_ways
	again = back_in
	var source := controls.seats[reader].source
	using = DESK if source == Controls.WASD else PAD if source >= 0 else -1
	fresh = true
	gain = INF
	dashes = Vector2.ZERO
	tagged = 0.0
	way = 1.0
	_quiet = 0.0
	_turn = 0
	_pause = 0.0
	_angle = RESTS
	_lit.clear()
	_leans.clear()
	_held.clear()
	_seats.clear()
	_dasher = Controls.EMPTY
	_since_dash = INF
	for list: Array in [lasts, since, tried, who, extra, shade, _leads, _pressed, _toward, _pointed]:
		list.resize(Move.size())
	lasts.fill(0.0)
	who.fill(reader)
	tried.fill(INF)
	extra.fill(false)
	shade.fill(0.0)
	_leads.fill(INF)
	_pressed.fill(INF)
	_toward.fill(Vector2.ZERO)
	_pointed.fill(INF)
	for move: int in Move.size():
		since[move] = -RIPPLE * move


func tick(dt: float) -> void:
	_quiet += dt
	_since_dash += dt
	for move: int in Move.size():
		tried[move] += dt
		_leads[move] += dt
		_pressed[move] += dt
		_pointed[move] += dt
	for input: Vector2i in _lit:
		_lit[input] += dt
	if tried[Move.AIM] >= AIMS:
		var round_about := TAU * smoothstep(0.0, 1.0, beat(Move.AIM) / lasts[Move.AIM]) if goes(Move.AIM) and lasts[Move.AIM] else 0.0
		_angle = rotate_toward(_angle, RESTS + round_about, dt * SWINGS)
	var most: float = range(Move.size()).map(_lead).max()
	for move: int in Move.size():
		shade[move] = move_toward(shade[move], SHADE * (most - _lead(move)), SHADE * dt / DIMS)
	_tour(dt)


# One fighter after the other shows a move, and only while nobody else does.
func _tour(dt: float) -> void:
	var count := columns().size()
	if lasts.slice(0, count).has(0.0) or range(count).any(goes):
		_pause = 0.0
		return
	_pause += dt
	if _pause >= BREAK:
		since[_turn] = POSES[_turn] - lasts[_turn]
		if _turn == Move.DASH:
			dashes = Vector2.ZERO
		_turn = (_turn + 1) % count


# Lets a fighter go on with a move, up to the pose at its end.
func play(move: int, dt: float) -> void:
	since[move] = minf(since[move] + dt, POSES[move])
	if move == Move.DASH and since[move] >= 0.0:
		dashes = Vector2.ZERO


func goes(move: int) -> bool:
	return since[move] < POSES[move]


# How far into a move its fighter is.
func beat(move: int) -> float:
	return fposmod(since[move], lasts[move])


func columns() -> Array[float]:
	return MORE_COLUMNS if bro else COLUMNS


func looks() -> Vector2:
	return Vector2.from_angle(_angle)


# Whether the crosshair is on its way somewhere.
func aims() -> bool:
	return tried[Move.AIM] < AIMS or goes(Move.AIM) or absf(angle_difference(_angle, RESTS)) > 0.001


# A fighter presses a button for a move, and pushes this way if it needs that.
func press(move: int, toward := Vector2.ZERO) -> void:
	_pressed[move] = 0.0
	_toward[move] = toward


# A fighter is about to press it, and already pushes this way.
func point(move: int, toward: Vector2) -> void:
	_pointed[move] = 0.0
	_toward[move] = toward


# How brightly that button is lit, or the one that pushes this way, or whatever pushes. In the shade nothing
# lights up.
func shows(move: int, toward := Vector2.ZERO, pushes := false) -> float:
	if toward and toward.dot(_toward[move]) < 0.1:
		return 0.0
	var ago := minf(_pressed[move], _pointed[move]) if toward or pushes else _pressed[move]
	return (1.0 - smoothstep(0.1, TAPS, ago)) * (1.0 - shade[move] / SHADE)


# Which way it's pushing right now, or zero.
func leans(move: int) -> Vector2:
	return _toward[move] if minf(_pressed[move], _pointed[move]) < TAPS else Vector2.ZERO


func adds(move: int) -> bool:
	return extra[move] and shade[move] < SHADE * 0.5


# How much the page is about a move, from 1 down to 0, because its fighter shows what somebody has tried.
func _lead(move: int) -> float:
	var over := maxf(GLOWS, lasts[move])
	return 1.0 - smoothstep(over - 0.3, over, _leads[move])


# How brightly a move is lit because somebody has just tried it, from 1 down to 0.
func glow(move: int) -> float:
	return 1.0 - smoothstep(0.4, GLOWS, tried[move])


# The same for a single input.
func heat(side: int, input: int) -> float:
	return 1.0 - smoothstep(0.2, GLOWS, _lit.get(Vector2i(side, input), INF))


# Shows the move that something pressed, pushed or pointed at would make in a match.
func feed(event: InputEvent, device: int, controls: Controls) -> void:
	if reader < 0:
		return
	var side := DESK if device == Controls.WASD else PAD
	if event is InputEventMouseMotion:
		_look(event.position - Vector2(columns()[Move.AIM], CHEST), side, POINTER, _reads(device, controls))
		return
	var seat := _hold(event, device, side, controls)
	if event is InputEventJoypadMotion and _lean(event, device, controls):
		return
	var code := Bindings.code_of(event, side)
	if code == Bindings.NONE:
		return
	var id := _reads(device, controls)
	var row := Bindings.ACTIONS.find(_layout(device, controls).bits(side, code))
	if row < 0 or (ROWS[row] == Move.BRO and not bro):
		return
	if row < 4 and _turns(device):
		_lit[Vector2i(side, code)] = 0.0
		return
	_try(ROWS[row], side, code, id)
	if row < 2:
		way = -1.0 if row == 0 else 1.0
	elif ROWS[row] == Move.DASH and any_way:
		var toward := seat.heading()
		dashes = toward if toward else Vector2.RIGHT
		_dasher = device
		_since_dash = 0.0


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
	var at: Vector2 = _leans.get(which, Vector2.ZERO)
	at[event.axis & 1] = event.axis_value
	_leans[which] = at
	if which.y == 0:
		_seats[device].motion(at, false)
		var turns := _turns(device)
		for toward: int in [-1, 1]:
			if _reaches(Vector3i(device, 0, toward), at.x * toward, 0.5, 0.3) and not turns:
				_try(Move.MOVE, PAD, STICK_OVER, _reads(device, controls))
				way = toward
		if _reaches(Vector3i(device, 1, 1), at.y if at.y > absf(at.x) + 0.05 else 0.0, 0.65, 0.4) and not turns:
			_try(Move.DROP, PAD, STICK_DOWN, _reads(device, controls))
	elif which.y == 1:
		if at.length() > 0.4:
			_look(at, PAD, STICK_ROUND, _reads(device, controls))
	else:
		return not _reaches(Vector3i(device, event.axis, 0), event.axis_value, Bindings.PULL, Controls.TRIGGER_RELEASE)
	return true


# Whether something has just been pushed this far. It has to come most of the way back before it counts again.
func _reaches(what: Vector3i, share: float, far: float, near: float) -> bool:
	var was: bool = _held.get(what, false)
	_held[what] = share >= (near if was else far)
	return _held[what] and not was


func _look(toward: Vector2, side: int, input: int, id: int) -> void:
	_try(Move.AIM, side, input, id)
	since[Move.AIM] = POSES[Move.AIM]
	_angle = toward.angle()


func _try(move: int, side: int, input: int, id: int) -> void:
	if id == reader:
		using = side
	since[move] = -lasts[move]
	tried[move] = 0.0
	who[move] = id
	_lit[Vector2i(side, input)] = 0.0
	# The pointer is always on its way somewhere, so aiming is nothing to watch.
	if move != Move.AIM:
		fresh = false
		for other: int in Move.size():
			if who[other] == id:
				_leads[other] = INF
		_leads[move] = 0.0
		shade[move] = 0.0
		_turn = (move + 1) % columns().size()
