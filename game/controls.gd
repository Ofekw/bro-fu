extends RefCounted

enum Cue { NONE, JOIN, LEAVE, SELECT, MODE, START, BACK, FULLSCREEN, SOUND, NEED_DEVICE, OCCUPIED }

signal seat_identified(id: int)

const LEFT := 1
const RIGHT := 2
const JUMP := 4
const ATTACK := 8
const DODGE := 16
const DROP := 32
const WASD := -2
const ARROWS := -1
const CPU := -3
const EMPTY := -4
const KEYS := {
	KEY_A: LEFT, KEY_D: RIGHT, KEY_W: JUMP, KEY_S: DROP, KEY_F: ATTACK, KEY_G: DODGE,
}
const ALTERNATE_KEYS := {
	KEY_LEFT: LEFT, KEY_RIGHT: RIGHT, KEY_UP: JUMP, KEY_DOWN: DROP, KEY_K: ATTACK, KEY_L: DODGE,
}
const PAD := {
	JOY_BUTTON_DPAD_LEFT: LEFT, JOY_BUTTON_DPAD_RIGHT: RIGHT, JOY_BUTTON_DPAD_DOWN: DROP,
	JOY_BUTTON_A: JUMP, JOY_BUTTON_X: ATTACK, JOY_BUTTON_B: DODGE,
}

class Seat:
	signal pilot_changed

	const DROP_PRESS := 0.65

	var source := EMPTY
	var held := 0
	var pressed := 0
	var queued := 0
	var returning_source := EMPTY
	var _stick := Vector2.ZERO
	var _stick_down := false

	func _init(device := EMPTY) -> void:
		source = device

	func assign(device: int) -> void:
		source = device
		returning_source = EMPTY
		release()
		pilot_changed.emit()

	func release() -> void:
		release_physical()
		queued = 0

	func release_physical() -> void:
		held = 0
		pressed = 0
		_stick = Vector2.ZERO
		_stick_down = false

	func label() -> String:
		match source:
			WASD: return "WASD"
			ARROWS: return "ARROWS"
			CPU: return "CPU"
			EMPTY: return "OPEN"
			_: return "GAMEPAD"

	func move_axis() -> float:
		if held & (LEFT | RIGHT):
			return float(bool(held & RIGHT)) - float(bool(held & LEFT))
		return signf(_stick.x) * clampf((absf(_stick.x) - 0.22) / 0.72, 0.0, 1.0)

	func motion(raw: Vector2, menu: bool) -> void:
		_stick = raw
		if raw.y <= 0.50:
			_stick_down = false
		elif menu and raw.y > DROP_PRESS:
			_stick_down = true

	func sample_stick() -> void:
		# X and Y arrive separately, in either order. Decide on the final raw pair.
		if not _stick_down and _stick.y > DROP_PRESS and _stick.y > absf(_stick.x) + 0.05:
			pressed |= DROP
			_stick_down = true

	func button(bit: int, down: bool) -> void:
		if down:
			pressed |= bit & ~held
			held |= bit
		else:
			held &= ~bit


var seats: Array[Seat] = [Seat.new(), Seat.new(), Seat.new(), Seat.new()]
var cursor := 0
var leave_guard := 0.0
var _sticks: Dictionary[int, Vector2] = {}
var _dpad_directions: Dictionary[int, int] = {}


func lineup() -> Array[int]:
	var result: Array[int] = []
	for i: int in seats.size():
		if seats[i].source != EMPTY:
			result.append(i)
	return result


func feed(event: InputEvent, lobby: bool, paused := false) -> Cue:
	var menu := lobby or paused
	if event is InputEventKey and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed:
			match key:
				KEY_ENTER, KEY_KP_ENTER: return Cue.START
				KEY_ESCAPE: return Cue.BACK
				KEY_F11: return Cue.FULLSCREEN
				KEY_M: return Cue.SOUND
				KEY_TAB when lobby: return Cue.MODE
				KEY_C when menu: return _cpu(lobby)
		if KEYS.has(key):
			return _route(WASD, KEYS[key], event.pressed, menu, lobby)
		if ALTERNATE_KEYS.has(key):
			return _route(ARROWS, ALTERNATE_KEYS[key], event.pressed, menu, lobby)
	elif event is InputEventJoypadButton:
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_START: return Cue.START
				JOY_BUTTON_BACK: return Cue.BACK
				JOY_BUTTON_Y when lobby: return Cue.MODE
				JOY_BUTTON_RIGHT_SHOULDER when menu: return _cpu(lobby)
				JOY_BUTTON_A when menu: return _route(event.device, ATTACK, true, true, lobby)
		return _route(event.device, PAD.get(event.button_index, 0), event.pressed, menu, lobby)
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		# Keep the device's current position even while it has no seat.
		var stick: Vector2 = _sticks.get(event.device, Vector2.ZERO)
		stick[event.axis] = event.axis_value
		_sticks[event.device] = stick
		for seat: Seat in seats:
			if seat.source == event.device:
				seat.motion(stick, menu)
	return Cue.NONE


func _route(device: int, bit: int, down: bool, menu: bool, lobby: bool) -> Cue:
	var horizontal := bit == LEFT or bit == RIGHT
	if device >= 0 and horizontal:
		var held: int = _dpad_directions.get(device, 0)
		_dpad_directions[device] = held | bit if down else held & ~bit
	if menu and down and horizontal:
		for seat: Seat in seats:
			if seat.source == device:
				seat.button(bit, true)
		for step: int in 4:
			cursor = posmod(cursor + (1 if bit == RIGHT else -1), 4)
			if lobby or seats[cursor].source != EMPTY:
				break
		return Cue.SELECT
	for i: int in seats.size():
		var seat := seats[i]
		if seat.source == device:
			if menu and down and bit == ATTACK:
				seat_identified.emit(i)
				return Cue.NONE
			if menu and down and bit == DODGE:
				if not lobby and leave_guard > 0.0:
					return Cue.NONE
				cursor = i
				seat.assign(EMPTY if lobby else CPU)
				if not lobby:
					seat.returning_source = device
				return Cue.LEAVE
			if not menu or not down:
				seat.button(bit, down)
			return Cue.NONE
	if menu and down and bit == ATTACK:
		for i: int in seats.size():
			if not lobby and seats[i].source == CPU and seats[i].returning_source == device:
				cursor = i
				break
		if lobby and seats[cursor].source != CPU:
			_find_open()
		if seats[cursor].source == CPU or (lobby and seats[cursor].source == EMPTY):
			for seat: Seat in seats:
				if seat.returning_source == device:
					seat.returning_source = EMPTY
			seats[cursor].assign(device)
			if device >= 0:
				seats[cursor].held = _dpad_directions.get(device, 0)
				seats[cursor].motion(_sticks.get(device, Vector2.ZERO), true)
			seat_identified.emit(cursor)
			if lobby:
				_find_open()
			return Cue.JOIN
		return Cue.OCCUPIED
	return Cue.NONE


func _find_open() -> void:
	for offset: int in 4:
		var i := (cursor + offset) % 4
		if seats[i].source == EMPTY:
			cursor = i
			return


func _cpu(lobby: bool) -> Cue:
	if seats[cursor].source == CPU:
		if not lobby:
			return Cue.NEED_DEVICE
		seats[cursor].assign(EMPTY)
		return Cue.LEAVE
	if seats[cursor].source != EMPTY:
		return Cue.OCCUPIED
	if not lobby:
		return Cue.NONE
	seats[cursor].assign(CPU)
	if lobby:
		_find_open()
	return Cue.JOIN


func disconnect_pad(device: int) -> bool:
	_sticks.erase(device)
	_dpad_directions.erase(device)
	for i: int in seats.size():
		if seats[i].source == device:
			cursor = i
			seats[i].assign(CPU)
			seats[i].returning_source = device
			return true
	return false


func release_devices() -> void:
	_sticks.clear()
	_dpad_directions.clear()
	for seat: Seat in seats:
		if seat.source != CPU:
			seat.release_physical()


func clear_actions() -> void:
	for seat: Seat in seats:
		if seat.source == CPU:
			seat.release()
			continue
		seat.held &= LEFT | RIGHT
		seat.pressed = 0
		seat.queued = 0


func sample_sticks() -> void:
	for seat: Seat in seats:
		seat.sample_stick()


func end_tick() -> void:
	for seat: Seat in seats:
		seat.pressed = 0
