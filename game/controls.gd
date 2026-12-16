extends RefCounted

enum Cue { NONE, JOIN, LEAVE, SELECT, MODE, START, BACK, FULLSCREEN, SOUND, NEED_DEVICE, OCCUPIED, SETTINGS }

signal seat_identified(id: int)

const LEFT := 1
const RIGHT := 2
const JUMP := 4
const ATTACK := 8
const DODGE := 16
const DROP := 32
const WASD := -2
const CPU := -3
const EMPTY := -4
const SOLO_ORDER := [0, 1, 2, 3]
const TEAM_ORDER := [0, 2, 1, 3]
const KEYS := {
	KEY_A: LEFT, KEY_D: RIGHT, KEY_W: JUMP, KEY_S: DROP, KEY_SPACE: DODGE, KEY_G: DODGE, KEY_SHIFT: DODGE,
}
const PAD := {
	JOY_BUTTON_DPAD_LEFT: LEFT, JOY_BUTTON_DPAD_RIGHT: RIGHT, JOY_BUTTON_DPAD_DOWN: DROP,
	JOY_BUTTON_A: JUMP, JOY_BUTTON_X: ATTACK, JOY_BUTTON_B: DODGE,
}

class Seat:
	signal pilot_changed

	const DROP_PRESS := 0.65

	var source := EMPTY
	var pad_number := 0
	var held := 0
	var pressed := 0
	var queued := 0
	var returning_source := EMPTY
	var aim := Vector2.ZERO
	var _stick := Vector2.ZERO
	var _stick_down := false

	func _init(device := EMPTY) -> void:
		source = device

	func assign(device: int) -> void:
		source = device
		pad_number = 0
		returning_source = EMPTY
		release()
		pilot_changed.emit()

	func release() -> void:
		release_physical()
		queued = 0
		aim = Vector2.ZERO

	func release_physical() -> void:
		held = 0
		pressed = 0
		_stick = Vector2.ZERO
		_stick_down = false

	func label() -> String:
		match source:
			WASD: return "KB+MOUSE"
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
var pointer := Vector2.INF
var click := Vector2.INF
var _sticks: Dictionary[int, Vector2] = {}
var _right_sticks: Dictionary[int, Vector2] = {}
var _triggers: Dictionary[int, bool] = {}
var _dpad_directions: Dictionary[int, int] = {}


func lineup() -> Array[int]:
	var result: Array[int] = []
	for i: int in seats.size():
		if seats[i].source != EMPTY:
			result.append(i)
	return result


func humans() -> Array[int]:
	var result: Array[int] = []
	for i: int in seats.size():
		if seats[i].source not in [EMPTY, CPU]:
			result.append(i)
	return result


func card_order() -> Array:
	return TEAM_ORDER if lineup().size() == 4 else SOLO_ORDER


func select_next(step: int, lobby: bool) -> Cue:
	var order := card_order()
	var slot := order.find(cursor)
	for offset: int in range(1, 5):
		cursor = order[posmod(slot + step * offset, 4)]
		if lobby or seats[cursor].source != EMPTY:
			break
	return Cue.SELECT


func select_card(slot: int, lobby: bool) -> Cue:
	var id: int = card_order()[slot]
	if not lobby and seats[id].source == EMPTY:
		return Cue.NONE
	cursor = id
	if lobby and seats[id].source == EMPTY:
		for seat: Seat in seats:
			if seat.source == WASD:
				return Cue.SELECT
		return key_down(KEY_F, true)
	return Cue.SELECT


func _next_pad_number() -> int:
	var used := 0
	for seat: Seat in seats:
		used |= 1 << seat.pad_number
	var number := 1
	while used & (1 << number):
		number += 1
	return number


func _swap(first: int, second: int) -> void:
	# The entire controller (held directions, pad number and reconnect claim)
	# moves with its card. The seat's color and AM/PM assignment stay put.
	var pilot := seats[first]
	seats[first] = seats[second]
	seats[second] = pilot


func teams(device: int) -> Cue:
	var reshuffle := lineup().size() == 4
	var new_pad := device >= 0 and not seats.any(func(seat: Seat) -> bool: return seat.source == device)
	if new_pad or (not reshuffle and humans().is_empty()):
		var joined := _route(device, ATTACK, true, true, true)
		if joined != Cue.JOIN:
			return joined
		reshuffle = false
	var friends := humans()
	for seat: Seat in seats:
		if seat.source == EMPTY:
			seat.assign(CPU)
	if friends.size() == 2:
		var partner := friends[0] ^ 2
		if friends[1] != partner:
			_swap(friends[1], partner)
		elif reshuffle:
			_swap(partner, friends[0] ^ 1)
	elif reshuffle and friends.size() >= 3:
		_swap(1, 2)
		_swap(1, 3)
	elif reshuffle:
		return Cue.NONE
	for id: int in humans():
		seat_identified.emit(id)
	for i: int in seats.size():
		if seats[i].source == CPU:
			cursor = i
			break
	return Cue.JOIN


func complete_duel(device: int) -> void:
	_find_open()
	if humans().is_empty():
		_route(device, ATTACK, true, true, true)
	if lineup().size() == 1:
		_cpu(true)


func key_down(key: Key, lobby: bool, paused := false) -> Cue:
	var menu := lobby or paused
	match key:
		KEY_ENTER, KEY_KP_ENTER: return Cue.START
		KEY_ESCAPE: return Cue.BACK
		KEY_F11: return Cue.FULLSCREEN
		KEY_M: return Cue.SOUND
		KEY_TAB when lobby: return Cue.MODE
		KEY_O when lobby: return Cue.SETTINGS
		KEY_T when lobby: return teams(WASD)
		KEY_C when menu: return _cpu(lobby)
		KEY_F when menu: return _route(WASD, ATTACK, true, true, lobby)
	if KEYS.has(key) and (not menu or key not in [KEY_SPACE, KEY_SHIFT]):
		return _route(WASD, KEYS[key], true, menu, lobby)
	return Cue.NONE


func feed(event: InputEvent, lobby: bool, paused := false) -> Cue:
	var menu := lobby or paused
	if event is InputEventKey and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed:
			return key_down(key, lobby, paused)
		if KEYS.has(key):
			return _route(WASD, KEYS[key], false, menu, lobby)
	elif event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = event.position
		if event.pressed and not menu and not click.is_finite():
			click = event.position
		if not menu or not event.pressed:
			return _route(WASD, ATTACK, event.pressed, menu, lobby)
	elif event is InputEventJoypadButton:
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_START: return Cue.START
				JOY_BUTTON_BACK: return Cue.BACK
				JOY_BUTTON_Y when lobby: return Cue.MODE
				JOY_BUTTON_DPAD_UP when lobby: return teams(event.device)
				JOY_BUTTON_LEFT_SHOULDER when lobby: return Cue.SETTINGS
				JOY_BUTTON_RIGHT_SHOULDER when menu: return _cpu(lobby)
				JOY_BUTTON_A when menu: return _route(event.device, ATTACK, true, true, lobby)
		return _route(event.device, PAD.get(event.button_index, 0), event.pressed, menu, lobby)
	elif event is InputEventJoypadMotion:
		var device := event.device
		match event.axis:
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				var stick: Vector2 = _sticks.get(device, Vector2.ZERO)
				stick[event.axis] = event.axis_value
				_sticks[device] = stick
				for seat: Seat in seats:
					if seat.source == device:
						seat.motion(stick, menu)
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				var aim: Vector2 = _right_sticks.get(device, Vector2.ZERO)
				aim[event.axis - JOY_AXIS_RIGHT_X] = event.axis_value
				_right_sticks[device] = aim
			JOY_AXIS_TRIGGER_RIGHT:
				# Latch even in menus. Crossing the firing threshold again without
				# releasing the trigger is still the same squeeze.
				if event.axis_value < 0.28:
					_triggers.erase(device)
				elif event.axis_value >= 0.60 and not _triggers.has(device):
					_triggers[device] = true
					if not menu:
						for seat: Seat in seats:
							if seat.source == device:
								seat.pressed |= ATTACK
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
		return select_next(1 if bit == RIGHT else -1, lobby)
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
				seats[cursor].pad_number = _next_pad_number()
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
	_right_sticks.erase(device)
	_triggers.erase(device)
	_dpad_directions.erase(device)
	for i: int in seats.size():
		if seats[i].source == device:
			cursor = i
			seats[i].assign(CPU)
			seats[i].returning_source = device
			return true
	return false


func release_devices() -> void:
	# A squeezed trigger stays latched until physical release or disconnection.
	_sticks.clear()
	_right_sticks.clear()
	_dpad_directions.clear()
	pointer = Vector2.INF
	click = Vector2.INF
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
		if seat.source >= 0:
			var stick: Vector2 = _right_sticks.get(seat.source, Vector2.ZERO)
			if stick.length_squared() >= 0.25 * 0.25:
				seat.aim = stick.normalized()


func end_tick() -> void:
	click = Vector2.INF
	for seat: Seat in seats:
		seat.pressed = 0
