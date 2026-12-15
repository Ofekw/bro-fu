extends RefCounted

enum Cue { NONE, JOIN, LEAVE, SELECT, MODE, START, BACK, FULLSCREEN, SOUND, NEED_DEVICE, OCCUPIED }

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
	var source := EMPTY
	var held := 0
	var pressed := 0
	var queued := 0
	var returning_source := EMPTY
	var stick_x := 0.0
	var stick_down := false

	func _init(device := EMPTY) -> void:
		source = device

	func assign(device: int) -> void:
		source = device
		returning_source = EMPTY
		release()

	func release() -> void:
		held = 0
		pressed = 0
		queued = 0
		stick_x = 0.0
		stick_down = false

	func label() -> String:
		match source:
			WASD: return "WASD"
			ARROWS: return "ARROWS"
			CPU: return "CPU"
			EMPTY: return "OPEN"
			_: return "PAD %02d" % (source + 1)

	func move_axis() -> float:
		if held & (LEFT | RIGHT):
			return float(bool(held & RIGHT)) - float(bool(held & LEFT))
		return stick_x

	func motion(axis: JoyAxis, value: float) -> void:
		if axis == JOY_AXIS_LEFT_X:
			stick_x = signf(value) * clampf((absf(value) - 0.22) / 0.72, 0.0, 1.0)
		elif axis == JOY_AXIS_LEFT_Y:
			if value > 0.65 and not stick_down:
				pressed |= DROP
			stick_down = value > 0.65

	func button(bit: int, down: bool) -> void:
		if down:
			pressed |= bit & ~held
			held |= bit
		else:
			held &= ~bit


var seats: Array[Seat] = [Seat.new(), Seat.new(), Seat.new(), Seat.new()]
var cursor := 0
var leave_guard := 0.0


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
	elif event is InputEventJoypadMotion:
		for seat: Seat in seats:
			if seat.source == event.device:
				seat.motion(event.axis, event.axis_value)
	return Cue.NONE


func _route(device: int, bit: int, down: bool, menu: bool, lobby: bool) -> Cue:
	if menu and (bit == LEFT or bit == RIGHT):
		for seat: Seat in seats:
			if seat.source == device:
				seat.button(bit, down)
	if menu and down and (bit == LEFT or bit == RIGHT):
		for step: int in 4:
			cursor = posmod(cursor + (1 if bit == RIGHT else -1), 4)
			if lobby or seats[cursor].source != EMPTY:
				break
		return Cue.SELECT
	for i: int in seats.size():
		var seat := seats[i]
		if seat.source == device:
			if menu and down and bit == DODGE:
				if not lobby and leave_guard > 0.0:
					return Cue.NONE
				cursor = i
				seat.assign(EMPTY if lobby else CPU)
				if not lobby:
					seat.returning_source = device
				return Cue.LEAVE
			if not menu:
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
	for i: int in seats.size():
		if seats[i].source == device:
			cursor = i
			seats[i].assign(CPU)
			seats[i].returning_source = device
			return true
	return false


func release_all() -> void:
	for seat: Seat in seats:
		seat.release()


func clear_actions() -> void:
	for seat: Seat in seats:
		if seat.source == CPU:
			seat.release()
			continue
		seat.held &= LEFT | RIGHT
		seat.pressed = 0
		seat.queued = 0


func end_tick() -> void:
	for seat: Seat in seats:
		seat.pressed = 0
