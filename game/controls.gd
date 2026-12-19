extends RefCounted

const Bindings = preload("res://game/bindings.gd")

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
# Lobby and pause commands stay on these inputs whatever the gameplay bindings say:
# select a card, Join or Find (ATTACK) and Leave or Yield (DODGE).
const MENU_KEYS := {KEY_A: LEFT, KEY_D: RIGHT, KEY_G: DODGE}
const MENU_PAD := {
	JOY_BUTTON_DPAD_LEFT: LEFT, JOY_BUTTON_DPAD_RIGHT: RIGHT, JOY_BUTTON_X: ATTACK, JOY_BUTTON_B: DODGE,
}
const TRIGGER_RELEASE := 0.28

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
var bindings := Bindings.new()
var _triggers: Dictionary[Vector2i, bool] = {}
# Bound inputs down per device: keys and mouse buttons for WASD, buttons and triggers for pads.
var _down: Dictionary[int, Dictionary] = {}


func rebind(next: Bindings) -> void:
	# A button held under the old table would never see its release.
	if not bindings.matches(next):
		_down.clear()
		for seat: Seat in seats:
			if seat.source != CPU:
				seat.held = 0
				seat.pressed = 0
	bindings = next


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
		var joined := _route(device, ATTACK, true)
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
		_route(device, ATTACK, true)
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
		KEY_O when menu: return Cue.SETTINGS
		KEY_T when lobby: return teams(WASD)
		KEY_C when menu: return _cpu(lobby)
		KEY_F when menu: return _route(WASD, ATTACK, lobby)
	_hold(WASD, key, true, menu)
	if menu and MENU_KEYS.has(key):
		return _route(WASD, MENU_KEYS[key], lobby)
	return Cue.NONE


func feed(event: InputEvent, lobby: bool, paused := false) -> Cue:
	var menu := lobby or paused
	if event is InputEventKey and not event.echo:
		var key: Key = Bindings.key_of(event)
		if event.pressed:
			return key_down(key, lobby, paused)
		return _hold(WASD, key, false)
	elif event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventMouseButton:
		pointer = event.position
		if menu and event.pressed:
			return Cue.NONE
		var input: int = Bindings.MOUSE | event.button_index
		if event.pressed and bindings.bits(Bindings.Side.DESK, input) & ATTACK and not click.is_finite():
			click = event.position
		return _hold(WASD, input, event.pressed)
	elif event is InputEventJoypadButton:
		var device := event.device
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_START: return Cue.START
				JOY_BUTTON_BACK: return Cue.BACK
				JOY_BUTTON_Y when lobby: return Cue.MODE
				JOY_BUTTON_DPAD_UP when lobby: return teams(device)
				JOY_BUTTON_LEFT_SHOULDER when menu: return Cue.SETTINGS
				JOY_BUTTON_RIGHT_SHOULDER when menu: return _cpu(lobby)
				JOY_BUTTON_A when menu: return _route(device, ATTACK, lobby)
		_hold(device, event.button_index, event.pressed, menu)
		if menu and event.pressed and MENU_PAD.has(event.button_index):
			return _route(device, MENU_PAD[event.button_index], lobby)
		return Cue.NONE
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
			JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
				# Latch even in menus. Crossing the pull threshold again without
				# releasing the trigger is still the same squeeze.
				var latch := Vector2i(device, event.axis)
				var input: int = Bindings.TRIGGER | event.axis
				if event.axis_value < TRIGGER_RELEASE:
					if _triggers.erase(latch):
						_hold(device, input, false)
				elif event.axis_value >= Bindings.PULL and not _triggers.has(latch):
					_triggers[latch] = true
					_hold(device, input, true, menu)
	return Cue.NONE


func _hold(device: int, input: int, down: bool, menu := false) -> Cue:
	# Gameplay presses and releases through the current bindings. Each bound input
	# counts on its own, so a second input on a held action still presses, and
	# letting go of one keeps the action while another holds it.
	var bits := bindings.bits(_side(device), input)
	var inputs: Dictionary = _down.get_or_add(device, {})
	if down:
		# Menus only keep bound movement held so it carries into the match.
		if not bits or inputs.has(input) or (menu and not (bits & (LEFT | RIGHT))):
			return Cue.NONE
		inputs[input] = true
	elif not inputs.erase(input):
		return Cue.NONE
	for seat: Seat in seats:
		if seat.source == device:
			seat.held = _held_bits(device)
			if down:
				seat.pressed |= bits
	return Cue.NONE


func _held_bits(device: int) -> int:
	var bits := 0
	for input: int in _down.get(device, {}):
		bits |= bindings.bits(_side(device), input)
	return bits


static func _side(device: int) -> int:
	return Bindings.Side.DESK if device == WASD else Bindings.Side.PAD


func _route(device: int, bit: int, lobby: bool) -> Cue:
	# A fixed menu command: select a card, Join or Find, or Leave.
	if bit == LEFT or bit == RIGHT:
		return select_next(1 if bit == RIGHT else -1, lobby)
	for i: int in seats.size():
		var seat := seats[i]
		if seat.source == device:
			if bit == ATTACK:
				seat_identified.emit(i)
			elif bit == DODGE:
				if not lobby and leave_guard > 0.0:
					return Cue.NONE
				cursor = i
				seat.assign(EMPTY if lobby else CPU)
				if not lobby:
					seat.returning_source = device
				return Cue.LEAVE
			return Cue.NONE
	if bit == ATTACK:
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
				seats[cursor].held = _held_bits(device) & (LEFT | RIGHT)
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
	_triggers.erase(Vector2i(device, JOY_AXIS_TRIGGER_LEFT))
	_triggers.erase(Vector2i(device, JOY_AXIS_TRIGGER_RIGHT))
	_down.erase(device)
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
	_down.clear()
	pointer = Vector2.INF
	click = Vector2.INF
	for seat: Seat in seats:
		if seat.source != CPU:
			seat.release_physical()


func clear_actions() -> void:
	# Only movement carries into the next map, so drop every other input held now.
	for device: int in _down:
		var inputs: Dictionary = _down[device]
		for input: int in inputs.keys():
			if not (bindings.bits(_side(device), input) & (LEFT | RIGHT)):
				inputs.erase(input)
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
