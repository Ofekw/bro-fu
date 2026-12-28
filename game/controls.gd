extends RefCounted

const Bindings = preload("res://game/bindings.gd")

enum Cue { NONE, JOIN, LEAVE, SELECT, MODE, START, BACK, FULLSCREEN, SOUND, NEED_DEVICE, OCCUPIED, SETTINGS, GUIDE, PREVIOUS, NEXT, TOGGLE, SOLO, SKILL, CAST }
enum Page { TITLE, MODE, FIGHTERS, MODIFIERS }

signal seat_identified(id: int)
# A team shuffle carried a layout to another seat, so the saved file is out of date.
signal layouts_moved

const LEFT := 1
const RIGHT := 2
const JUMP := 4
const ATTACK := 8
const DODGE := 16
const DROP := 32
const BRO := 64
## In a sword fight the same button throws.
const THROW := BRO
## Space hops while the canyon lies on its back. It comes together with whatever Space is bound to.
const HOP := 128
const WASD := -2
const CPU := -3
const EMPTY := -4
const SOLO_ORDER := [0, 1, 2, 3]
const TEAM_ORDER := [0, 2, 1, 3]
# Lobby and pause commands stay on these inputs whatever the gameplay bindings say:
# select a card, Join or Find (ATTACK) and Leave or Yield (DODGE). With swords, the first of them changes who a player is once
# they're in.
const MENU_KEYS := {KEY_A: LEFT, KEY_D: RIGHT, KEY_LEFT: LEFT, KEY_RIGHT: RIGHT, KEY_G: DODGE}
const MENU_PAD := {
	JOY_BUTTON_DPAD_LEFT: LEFT, JOY_BUTTON_DPAD_RIGHT: RIGHT, JOY_BUTTON_X: ATTACK, JOY_BUTTON_B: DODGE,
}
# What each fixed menu input also does, so a rebind onto one can warn about it.
const MENU_ROLES := [
	{
		KEY_A: "SELECTS A CARD", KEY_D: "SELECTS A CARD", KEY_F: "JOINS", KEY_G: "LEAVES OR YIELDS",
		KEY_O: "OPENS SETTINGS", KEY_C: "ADDS A CPU", KEY_T: "CHANGES TEAMS", KEY_TAB: "CHANGES MODE",
		KEY_H: "OPENS THE GUIDE", KEY_SPACE: "STARTS SOLO OR TOGGLES",
		KEY_LEFT: "SELECTS A CARD", KEY_RIGHT: "SELECTS A CARD", KEY_V: "CHANGES THE CPUS",
	},
	{
		JOY_BUTTON_DPAD_LEFT: "SELECTS A CARD", JOY_BUTTON_DPAD_RIGHT: "SELECTS A CARD",
		JOY_BUTTON_A: "JOINS", JOY_BUTTON_X: "JOINS", JOY_BUTTON_B: "LEAVES OR YIELDS",
		JOY_BUTTON_LEFT_SHOULDER: "OPENS SETTINGS", JOY_BUTTON_RIGHT_SHOULDER: "ADDS A CPU",
		JOY_BUTTON_DPAD_UP: "CHANGES TEAMS", JOY_BUTTON_DPAD_DOWN: "OPENS THE GUIDE", JOY_BUTTON_Y: "CHANGES MODE",
		Bindings.TRIGGER | JOY_AXIS_TRIGGER_RIGHT: "CHANGES THE CPUS",
	},
]
# These are only there with swords: how good the computer players are.
const SKILL_INPUTS := [KEY_V, Bindings.TRIGGER | JOY_AXIS_TRIGGER_RIGHT]
const TRIGGER_RELEASE := 0.28
# How far a stick has to go before somebody is using the gamepad. A worn one can rest a little off its middle.
const PUSHED := 0.5
# How far to the side a stick has to go to change who somebody plays as, and how far back before it can do that again.
const FLICK := 0.6
const LETS_GO := 0.3

# The last clear direction of a stick. Nobody lets go of a stick and a button at the very same moment, and the stick springs back
# first, often a little too far. So its direction still counts for this many ticks.
class Lately:
	const TICKS := 6

	var way := Vector2.ZERO
	var _left := 0

	func recent() -> bool:
		return _left > 0

	func keep(now: Vector2) -> Vector2:
		if now:
			way = now
			_left = TICKS
		elif _left > 0:
			_left -= 1
		else:
			way = Vector2.ZERO
		return way

	func over() -> void:
		way = Vector2.ZERO
		_left = 0


class Seat:
	signal pilot_changed

	const DROP_PRESS := 0.65
	# How far a stick has to go to point somewhere, and how little it can be off for straight ahead, up or down. For a slash or a
	# throw it can be further off, 30 degrees.
	const STEERS := 0.5
	const LEVEL := 0.38
	const SQUARE := 0.5

	var source := EMPTY
	# This player's bindings. It rides along when the card swaps seats.
	var layout := Bindings.new()
	var pad_number := 0
	var held := 0
	var pressed := 0
	var queued := 0
	var returning_source := EMPTY
	## Whether somebody has pressed anything for this fighter since the match began.
	var used := false
	## Which bro they are, or -1 while nobody has come for this fighter yet, and whether somebody chose him. Both stay when they
	## leave, for whoever plays this fighter next.
	var bro := -1
	var picked := false
	## Which way they slash and throw, or ZERO for wherever they're facing. On a gamepad that's where they steer or have just steered.
	var aim := Vector2.ZERO
	## Whether they steer clearly right now, and whether the stick has only just sprung back, a little too far.
	var steers := false
	var sprung := false
	## Which way the stick points that isn't for moving. In a sword fight it only aims a throw, for as long as they hold the button.
	var pointed := Vector2.ZERO
	## Where a CPU wants its next dash to go, or ZERO for wherever it's facing.
	var bearing := Vector2.ZERO
	## Up on the D-pad. No action needs it, but a dash can go there.
	var raised := false
	## Down on the D-pad. In a sword fight it only aims, until Jump comes with it.
	var lowered := false
	var _stick := Vector2.ZERO
	var _stick_down := false
	var _steered := Lately.new()
	var _aimed := Lately.new()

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
		bearing = Vector2.ZERO

	func release_physical() -> void:
		held = 0
		pressed = 0
		raised = false
		lowered = false
		_stick = Vector2.ZERO
		_stick_down = false
		pointed = Vector2.ZERO
		steers = false
		sprung = false
		_steered.over()
		_aimed.over()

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

	## Which way they're pointing for a dash, or ZERO for nowhere. Up is the way a jump goes, and on the keyboard
	## the key for that is also up.
	func heading() -> Vector2:
		if source == CPU:
			return bearing
		var up := raised or (source == WASD and bool(held & JUMP))
		var keys := Vector2(float(bool(held & RIGHT)) - float(bool(held & LEFT)), float(bool(held & DROP) or lowered) - float(up))
		if keys:
			return keys.normalized()
		if _stick.length() < STEERS:
			return Vector2.ZERO
		# Nearly level or nearly upright is meant to be exactly that.
		var way := _stick.normalized()
		if absf(way.y) < LEVEL:
			return Vector2(signf(way.x), 0)
		return Vector2(0, signf(way.y)) if absf(way.x) < LEVEL else way

	# One of eight ways to slash, and a slant only if it's clearly meant.
	static func _squared(way: Vector2) -> Vector2:
		if absf(way.y) < SQUARE:
			return Vector2(signf(way.x), 0)
		return Vector2(0, signf(way.y)) if absf(way.x) < SQUARE else Vector2(signf(way.x), signf(way.y)).normalized()

	## A sword goes the way they steer, and a throw the way the other stick points, if it does. Where they run in every direction
	## they also slash in every direction.
	func point(other: Vector2, freely: bool) -> void:
		var way := heading()
		steers = way != Vector2.ZERO
		if steers:
			way = lean().normalized() if freely else _squared(way)
		sprung = not steers and _steered.recent() and _stick.dot(_steered.way) < 0.0
		aim = _steered.keep(way)
		pointed = _aimed.keep(other.normalized() if other.length() >= STEERS else Vector2.ZERO)

	## Which way they run and how hard while the canyon lies on its back. Up is up the map there.
	func lean() -> Vector2:
		var up := raised or (source == WASD and bool(held & JUMP))
		var keys := Vector2(float(bool(held & RIGHT)) - float(bool(held & LEFT)), float(bool(held & DROP) or lowered) - float(up))
		if keys:
			return keys.normalized()
		var push := _stick.length()
		return _stick / push * clampf((push - 0.22) / 0.72, 0.0, 1.0) if push > 0.22 else Vector2.ZERO

	func motion(raw: Vector2, menu: bool) -> void:
		_stick = raw
		if raw.y <= 0.50:
			_stick_down = false
		elif menu and raw.y > DROP_PRESS:
			_stick_down = true

	func sample_stick() -> void:
		if Bindings.swords and source >= 0:
			# Down alone only aims. Together with Jump it drops them.
			if pressed & JUMP and heading().y > 0.9:
				pressed |= DROP
			return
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
## Whether four fight everyone for themselves. It belongs to the rules, and the game keeps both the same.
var solo := false
var cursor := 0
var leave_guard := 0.0
var pointer := Vector2.INF
var click := Vector2.INF
## The gamepads that are connected, lowest number first.
var pads: Array[int] = []
## Whether the keyboard only has a fighter because somebody had to play, and not because anyone asked for one.
var dealt := false
## How many bros there are to play as. With guns there's nobody to choose from.
var choices := 0
## Who each player is as long as nobody chooses.
var usual: Array[int] = []
## Who each of the four is right now.
var bros: Array[int] = []
## Whether the button for computer players takes them out for now, instead of bringing more, and which one goes next, or -1. The
## page says so before every press.
var thins := false
var spare := -1
# The gamepads without a fighter that somebody has touched.
var _woken: Dictionary[int, bool] = {}
# The gamepads that are without a fighter on purpose, and whether their own player left. Whoever did has to ask to come
# back. A computer player who kept the place can also be taken out, and then any button is enough.
var _out: Dictionary[int, bool] = {}
var _sticks: Dictionary[int, Vector2] = {}
# The side each left stick was pushed to last, -1 or 1, until it comes back.
var _leans: Dictionary[int, int] = {}
var _right_sticks: Dictionary[int, Vector2] = {}
# The axes of the right sticks that have said something.
var _heard: Dictionary[Vector2i, bool] = {}
var _triggers: Dictionary[Vector2i, bool] = {}
# Inputs down per device: keys and mouse buttons for WASD, buttons and triggers for pads.
# A seated device keeps only inputs its layout binds; an unseated one keeps them all
# until it joins and its new seat's layout decides.
var _down: Dictionary[int, Dictionary] = {}
var _last_device := EMPTY


func layouts() -> Array[Bindings]:
	var result: Array[Bindings] = []
	for seat: Seat in seats:
		result.append(seat.layout)
	return result


func seat_of(device: int) -> int:
	for i: int in seats.size():
		if seats[i].source == device:
			return i
	return -1


func layout_of(device: int) -> Bindings:
	var id := seat_of(device)
	return seats[id].layout if id >= 0 else null


func rebind(next: Array[Bindings]) -> void:
	# A button held under a seat's old table would never see its release.
	for i: int in seats.size():
		var seat := seats[i]
		if seat.layout.matches(next[i]):
			continue
		seat.layout = next[i]
		_down.erase(seat.source)
		if seat.source != CPU:
			seat.held = 0
			seat.pressed = 0
		if seat.source >= 0:
			seat.motion(_stick_of(seat, false), true)


# The stick a player moves with, or the one they aim with.
func _stick_of(seat: Seat, aims: bool) -> Vector2:
	var sticks := _sticks if seat.layout.swapped == aims else _right_sticks
	return sticks.get(seat.source, Vector2.ZERO)


# Hands a stick on to whoever moves with it. In menus it's always the left one that does something.
func _steer(device: int, right: bool, menu: bool) -> void:
	for seat: Seat in seats:
		if seat.source == device and seat.layout.swapped == right:
			seat.motion(_stick_of(seat, false), menu)


func claim_open(device: int) -> int:
	# Seat a lobby device that showed it means to play by opening Settings. Only an
	# empty seat will do: a CPU is taken on purpose, with Join. The seat, or -1.
	for offset: int in seats.size():
		var i := (cursor + offset) % seats.size()
		if seats[i].source == EMPTY:
			cursor = i
			return seat_of(device) if _route(device, ATTACK, true) == Cue.JOIN else -1
	return -1


# Whether somebody has just touched a gamepad: a button, a trigger, or a stick that was at rest. It has to be asked
# before the event is fed.
func touches(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed
	if not event is InputEventJoypadMotion:
		return false
	match event.axis:
		JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
			var stick: Vector2 = _sticks.get(event.device, Vector2.ZERO)
			return _crosses(stick[event.axis], event.axis_value)
		JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
			# On a gamepad the browser doesn't know, triggers can be here that rest at one end. The first word of an axis is
			# where it rests.
			var stick: Vector2 = _right_sticks.get(event.device, Vector2.ZERO)
			return _heard.has(Vector2i(event.device, event.axis)) and _crosses(stick[event.axis - JOY_AXIS_RIGHT_X], event.axis_value)
		JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
			return event.axis_value >= Bindings.PULL and not _triggers.has(Vector2i(event.device, event.axis))
	return false


static func _crosses(before: float, now: float) -> bool:
	return absf(before) < PUSHED and absf(now) >= PUSHED


func connect_pad(device: int) -> void:
	if device not in pads:
		pads.append(device)
		pads.sort()
	_out.erase(device)


# Whether an event is somebody touching a gamepad. Their press can come before the news that it's connected.
func meets(event: InputEvent) -> bool:
	if not touches(event):
		return false
	if event.device not in pads:
		connect_pad(event.device)
	return true


# Somebody has touched this gamepad, so its fighter is theirs and not the computer's. "asks" lets whoever left back in.
func wake(device: int, asks := true) -> void:
	if asks:
		_out.erase(device)
	if device in pads and seat_of(device) < 0 and not is_out(device):
		_woken[device] = true


# Whether somebody has touched this gamepad and it still has no fighter.
func is_awake(device: int) -> bool:
	return _woken.has(device)


# The first gamepad of those, or EMPTY.
func next_in() -> int:
	for device: int in pads:
		if is_awake(device):
			return device
	return EMPTY


# Whether a gamepad is without a fighter on purpose.
func is_out(device: int) -> bool:
	return _out.has(device)


# Whether its own player left.
func has_left(device: int) -> bool:
	return _out.get(device, false)


# The computer player who gives this device its fighter back, or -1.
func awaits(device: int) -> int:
	for i: int in seats.size():
		if seats[i].source == CPU and seats[i].returning_source == device:
			return i
	return -1


# The connected gamepad this computer player only stands in for, or EMPTY.
func kept_for(id: int) -> int:
	var device := seats[id].returning_source
	return device if seats[id].source == CPU and device in pads and not is_out(device) else EMPTY


# Where somebody new goes, out of these seats: their own, an open one, a computer player's, and last of all one that's
# kept for another gamepad. Nobody loses their seat to them, so it's -1 when people have them all.
func seat_for(device: int, order: Array) -> int:
	if awaits(device) >= 0:
		return awaits(device)
	for id: int in order:
		if seats[id].source == EMPTY:
			return id
	for kept: bool in [false, true]:
		for id: int in order:
			if seats[id].source == CPU and (kept_for(id) != EMPTY) == kept:
				return id
	return -1


# Lets somebody in with a first press, which does nothing else. What is held down stays known, so a direction carries on.
func take(event: InputEvent, id: int, lobby: bool) -> Cue:
	var device := WASD
	if event is InputEventJoypadMotion:
		device = event.device
		_feed(event, true)
	else:
		if event is InputEventJoypadButton:
			device = event.device
		_hold(device, Bindings.code_of(event, _side(device)), true, true)
	var cue := sit(device, id, lobby)
	note_press(device)
	return cue


# Gives a device this fighter, or the one that's waiting for it.
func sit(device: int, id: int, lobby: bool) -> Cue:
	cursor = id
	return _route(device, ATTACK, lobby)


# Gives every gamepad without a fighter one, starting with "first". Until somebody touches it, the computer plays and
# keeps the seat. Nobody who left is brought back. It says whether anything has changed, and doing it again does nothing.
func gather(first := EMPTY, only_woken := false) -> bool:
	var queue := pads.duplicate()
	if first in queue:
		queue.erase(first)
		queue.push_front(first)
	var changed := false
	for device: int in queue:
		var id := seat_for(device, SOLO_ORDER)
		if seat_of(device) >= 0 or is_out(device) or id < 0:
			continue
		if is_awake(device):
			sit(device, id, true)
			changed = true
		elif not only_woken and awaits(device) < 0 and kept_for(id) == EMPTY:
			if seats[id].source == EMPTY:
				seats[id].assign(CPU)
			seats[id].returning_source = device
			changed = true
	if changed:
		_find_open()
	return changed


# Opens the seats nobody has come for.
func release_kept() -> void:
	for id: int in seats.size():
		if kept_for(id) != EMPTY:
			seats[id].assign(EMPTY)


# A player goes, from the menus or in the middle of a match, where the computer takes over. In the menus a computer player
# can go too.
func leave(id: int, lobby: bool) -> void:
	var device := seats[id].source
	if device >= 0:
		_out[device] = true
	elif kept_for(id) != EMPTY:
		_out[kept_for(id)] = false # Or it would be back at once.
	cursor = id
	seats[id].assign(EMPTY if lobby else CPU)
	if not lobby:
		seats[id].returning_source = device


# After a match, the fighter nobody asked for goes if the computer has had to play it. "least" is how many it takes.
func drop_dealt(least: int) -> void:
	var id := awaits(WASD)
	if dealt and id >= 0 and humans().size() > 1 and lineup().size() > least:
		seats[id].assign(EMPTY)


# Whether nobody has asked to play: no people, and not even two computer players to watch.
func deserted() -> bool:
	var watched := SOLO_ORDER.filter(func(id: int) -> bool: return seats[id].source == CPU and kept_for(id) == EMPTY)
	return humans().is_empty() and watched.size() < 2


# A match begins, so what was pressed before it no longer counts.
func forget() -> void:
	_woken.clear()
	for seat: Seat in seats:
		seat.used = false


static func save_layouts(path: String, layouts: Array[Bindings]) -> Error:
	var file := ConfigFile.new()
	file.set_value("controls", "version", Bindings.VERSION)
	for i: int in layouts.size():
		layouts[i].write(file, Bindings.SECTIONS[i])
	return file.save(path)


static func load_layouts(path: String) -> Array[Bindings]:
	# Empty when the file is unreadable or from another version. Otherwise every seat
	# is filled, and each layout's repairs says what had to fall back.
	var result: Array[Bindings] = []
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return result
	var version: Variant = file.get_value("controls", "version", null) if file.has_section_key("controls", "version") else null
	if not version is int or version != Bindings.VERSION:
		return result
	for section: String in Bindings.SECTIONS:
		var layout := Bindings.new()
		layout.read(file, section)
		result.append(layout)
	return result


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


## Whether the four who are in fight two against two.
func pairs() -> bool:
	return lineup().size() == 4 and not solo


func card_order() -> Array:
	return TEAM_ORDER if pairs() else SOLO_ORDER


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


# Works out who each of the four is. People are whoever they chose, or whoever stood there when they came, and two of them can be
# the same. Everyone else makes way for them and otherwise stays who they were.
func settle() -> void:
	if not choices:
		return
	var before: Array[int] = []
	before.assign(bros)
	bros.assign([-1, -1, -1, -1])
	var order := humans()
	for id: int in order:
		bros[id] = seats[id].bro
	for source: int in [CPU, EMPTY]:
		for id: int in seats.size():
			if seats[id].source == source:
				order.append(id)
	# One wish at a time for all of them, so that whoever can stay who they were does.
	for wishes: Array[int] in [before, picks(), usual]:
		for id: int in order:
			if wishes and bros[id] < 0 and wishes[id] >= 0 and wishes[id] not in bros:
				bros[id] = wishes[id]
	for id: int in order:
		if bros[id] < 0:
			bros[id] = _free(usual[id])
	for id: int in humans():
		seats[id].bro = bros[id]


# The next one nobody is, counting on from here.
func _free(from: int) -> int:
	for offset: int in choices:
		if (from + offset) % choices not in bros:
			return (from + offset) % choices
	return from


# The next bro along the list for somebody, or the one before.
func pick(id: int, step: int) -> Cue:
	settle()
	seats[id].bro = posmod(bros[id] + step, choices)
	seats[id].picked = true
	settle()
	seat_identified.emit(id)
	return Cue.CAST


# Who people have chosen, to remember it for next time. -1 for whoever never has.
func picks() -> Array[int]:
	var found: Array[int] = []
	for seat: Seat in seats:
		found.append(seat.bro if seat.picked else -1)
	return found


# Somebody new is who they chose last time, or else whoever stands there. In a match nobody changes any more.
func _dress(id: int, lobby: bool) -> void:
	if not choices:
		return
	if not seats[id].picked:
		seats[id].bro = bros[id] if bros else -1
	if lobby:
		settle()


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
	# moves with its card. The seat's color and team stay put.
	var pilot := seats[first]
	seats[first] = seats[second]
	seats[second] = pilot
	if bros:
		var bro := bros[first]
		bros[first] = bros[second]
		bros[second] = bro
	if not pilot.layout.matches(seats[first].layout):
		layouts_moved.emit()


# Fills the empty seats with computer players for two against two, and friends stand together. With four in, it goes
# back and forth between two teams and everyone for themselves, and the teams come back mixed.
func teams(device: int) -> Cue:
	var full := lineup().size() == 4
	var again := full
	var new_pad := device >= 0 and not seats.any(func(seat: Seat) -> bool: return seat.source == device)
	if new_pad or (not full and humans().is_empty()):
		var joined := _route(device, ATTACK, true)
		if joined != Cue.JOIN:
			return joined
		again = false
	var friends := humans()
	for seat: Seat in seats:
		if seat.source == EMPTY:
			seat.assign(CPU)
	if again:
		solo = not solo
	elif not full:
		solo = false
	if not solo and friends.size() == 2:
		var partner := friends[0] ^ 2
		if friends[1] != partner:
			_swap(friends[1], partner)
		elif again:
			_swap(partner, friends[0] ^ 1)
	elif not solo and again and friends.size() >= 3:
		_swap(1, 2)
		_swap(1, 3)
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


func key_down(key: Key, lobby: bool, paused := false, hold := true) -> Cue:
	# hold is false for on-screen keycaps: a click sends no release to let go with.
	var menu := lobby or paused
	match key:
		KEY_ENTER, KEY_KP_ENTER: return Cue.START
		KEY_ESCAPE: return Cue.BACK
		KEY_F11: return Cue.FULLSCREEN
		KEY_M: return Cue.SOUND
		KEY_TAB when lobby: return Cue.MODE
		KEY_O when menu: return Cue.SETTINGS
		KEY_H when menu: return Cue.GUIDE
		KEY_T when lobby: return teams(WASD)
		KEY_V when lobby and Bindings.swords: return Cue.SKILL
		KEY_C when menu: return _cpu(lobby)
		KEY_F when menu: return _route(WASD, ATTACK, lobby)
	if hold:
		_hold(WASD, key, true, menu)
	if menu and MENU_KEYS.has(key):
		return _route(WASD, MENU_KEYS[key], lobby)
	return Cue.NONE


static func menu_role(side: int, input: int) -> String:
	return "" if input == SKILL_INPUTS[side] and not Bindings.swords else MENU_ROLES[side].get(input, "")


func guide_seat() -> int:
	# The controls guide shows whoever pressed something last, wherever they sit now,
	# and the selected card until a seated player has pressed anything.
	var id := seat_of(_last_device) if _last_device != EMPTY else -1
	return id if id >= 0 else cursor


func note_press(device: int) -> void:
	if seat_of(device) >= 0:
		_last_device = device


func setup_input(event: InputEvent, page: Page) -> Cue:
	# Only Fighters accepts seat commands. Releases, axes and mouse holds stay live throughout setup.
	if page == Page.FIGHTERS or not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed():
		var before: int = _leans.get(event.device, 0)
		var cue := feed(event, true)
		if page != Page.FIGHTERS:
			return Cue.NONE
		var side: int = _leans.get(event.device, 0)
		if event is InputEventJoypadMotion and side and side != before and choices > 1 and seat_of(event.device) >= 0:
			return _route(event.device, RIGHT if side > 0 else LEFT, true)
		return cue
	if event.is_echo():
		return Cue.NONE
	var device := event.device if event is InputEventJoypadButton else WASD
	note_press(device)
	var key := KEY_NONE
	if event is InputEventKey:
		key = Bindings.key_of(event)
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_START: key = KEY_ENTER
			JOY_BUTTON_A: key = KEY_SPACE if page == Page.MODIFIERS else KEY_ENTER
			JOY_BUTTON_X when page == Page.TITLE: key = KEY_SPACE
			JOY_BUTTON_B, JOY_BUTTON_BACK: key = KEY_ESCAPE
			JOY_BUTTON_LEFT_SHOULDER: key = KEY_O
			JOY_BUTTON_DPAD_DOWN: key = KEY_H
			JOY_BUTTON_DPAD_LEFT: key = KEY_LEFT
			JOY_BUTTON_DPAD_RIGHT: key = KEY_RIGHT
			JOY_BUTTON_Y: key = KEY_TAB
	match key:
		KEY_ENTER, KEY_KP_ENTER, KEY_O, KEY_H, KEY_M, KEY_F11: return key_down(key, true)
		KEY_ESCAPE when page != Page.TITLE: return Cue.BACK
		KEY_TAB when page == Page.MODE: return Cue.NEXT
		KEY_SPACE when page == Page.TITLE: return Cue.SOLO
		KEY_SPACE when page == Page.MODIFIERS: return Cue.TOGGLE
	# Carry the physical input using the player's layout, not the menu command it maps to.
	_hold(device, Bindings.code_of(event, _side(device)), true, true)
	if page != Page.TITLE and key in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
		return Cue.PREVIOUS if key in [KEY_LEFT, KEY_A] else Cue.NEXT
	return Cue.NONE


func feed(event: InputEvent, lobby: bool, paused := false) -> Cue:
	var cue := _feed(event, lobby, paused)
	# Only fresh presses count, so stick drift or mouse motion never flip the guide.
	# Buttons and wheel notches are presses, and do.
	var press := (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) \
		and event.is_pressed() and not event.is_echo()
	if press:
		note_press(event.device if event is InputEventJoypadButton else WASD)
	return cue


func _feed(event: InputEvent, lobby: bool, paused := false) -> Cue:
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
		var input: int = Bindings.MOUSE | event.button_index
		if menu and event.pressed:
			# A button bound to movement carries into the match, as keys do. Left clicks
			# in menus press cards and buttons and never arrive here.
			return _hold(WASD, input, true, true)
		var layout := layout_of(WASD)
		if event.pressed and layout and layout.bits(Bindings.Side.DESK, input) & (ATTACK | THROW if Bindings.swords else ATTACK) and not click.is_finite():
			click = event.position
		return _hold(WASD, input, event.pressed)
	elif event is InputEventJoypadButton:
		var device := event.device
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_START: return Cue.START
				JOY_BUTTON_BACK: return Cue.BACK
				JOY_BUTTON_Y when lobby: return Cue.MODE
				JOY_BUTTON_Y when paused: return Cue.GUIDE
				JOY_BUTTON_DPAD_UP when lobby: return teams(device)
				JOY_BUTTON_DPAD_DOWN when lobby: return Cue.GUIDE
				JOY_BUTTON_LEFT_SHOULDER when menu: return Cue.SETTINGS
				JOY_BUTTON_RIGHT_SHOULDER when menu: return _cpu(lobby)
				JOY_BUTTON_A when menu: return _route(device, ATTACK, lobby)
		if event.button_index == JOY_BUTTON_DPAD_UP and seat_of(device) >= 0:
			seats[seat_of(device)].raised = event.pressed
		if event.button_index == JOY_BUTTON_DPAD_DOWN and seat_of(device) >= 0:
			seats[seat_of(device)].lowered = event.pressed and Bindings.swords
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
				if absf(stick.x) >= FLICK:
					_leans[device] = int(signf(stick.x))
				elif absf(stick.x) < LETS_GO:
					_leans.erase(device)
				_steer(device, false, menu)
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				var aim: Vector2 = _right_sticks.get(device, Vector2.ZERO)
				aim[event.axis - JOY_AXIS_RIGHT_X] = event.axis_value
				_right_sticks[device] = aim
				_heard[Vector2i(device, event.axis)] = true
				_steer(device, true, menu)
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
					note_press(device)
					if lobby and Bindings.swords and event.axis == JOY_AXIS_TRIGGER_RIGHT:
						return Cue.SKILL
	return Cue.NONE


func _hold(device: int, input: int, down: bool, menu := false) -> Cue:
	# Gameplay presses and releases through the current bindings. Each bound input
	# counts on its own, so a second input on a held action still presses, and
	# letting go of one keeps the action while another holds it.
	var id := seat_of(device)
	var inputs: Dictionary = _down.get_or_add(device, {})
	if id < 0:
		# No layout yet. Remember the input so movement can carry when this device joins.
		if down:
			inputs[input] = true
		else:
			inputs.erase(input)
		return Cue.NONE
	var seat := seats[id]
	var bits := seat.layout.bits(_side(device), input)
	if down:
		# Menus only keep bound movement held so it carries into the match.
		if not bits or inputs.has(input) or (menu and not (bits & (LEFT | RIGHT))):
			return Cue.NONE
		inputs[input] = true
	elif not inputs.erase(input):
		return Cue.NONE
	seat.held = _held_bits(device)
	if down:
		seat.pressed |= bits
		if Bindings.swords and device == WASD and input == KEY_SPACE:
			seat.pressed |= HOP
		if not menu:
			seat.used = true
	return Cue.NONE


func _held_bits(device: int) -> int:
	var layout := layout_of(device)
	if not layout:
		return 0
	var bits := 0
	for input: int in _down.get(device, {}):
		bits |= layout.bits(_side(device), input)
	return bits


func _keep_movement(device: int) -> void:
	# Only bound movement in the device's layout stays held; the rest must press afresh.
	var layout := layout_of(device)
	var inputs: Dictionary = _down.get(device, {})
	for input: int in inputs.keys():
		if not layout or not (layout.bits(_side(device), input) & (LEFT | RIGHT)):
			inputs.erase(input)


static func _side(device: int) -> int:
	return Bindings.Side.DESK if device == WASD else Bindings.Side.PAD


func _route(device: int, bit: int, lobby: bool) -> Cue:
	# A fixed menu command: select a card or a bro, Join or Find, or Leave.
	if bit == LEFT or bit == RIGHT:
		var step := 1 if bit == RIGHT else -1
		var own := seat_of(device)
		return pick(own, step) if lobby and choices > 1 and own >= 0 else select_next(step, lobby)
	for i: int in seats.size():
		var seat := seats[i]
		if seat.source == device:
			if bit == ATTACK:
				seat_identified.emit(i)
			elif bit == DODGE:
				if not lobby and leave_guard > 0.0:
					return Cue.NONE
				leave(i, lobby)
				return Cue.LEAVE
			return Cue.NONE
	if bit == ATTACK:
		for i: int in seats.size():
			if (not lobby or device in pads) and seats[i].source == CPU and seats[i].returning_source == device:
				cursor = i
				break
		if lobby and seats[cursor].source != CPU:
			_find_open()
		if seats[cursor].source == CPU or (lobby and seats[cursor].source == EMPTY):
			for seat: Seat in seats:
				if seat.returning_source == device:
					seat.returning_source = EMPTY
			seats[cursor].assign(device)
			seats[cursor].used = true
			_woken.erase(device)
			_out.erase(device)
			if device == WASD:
				dealt = false
			# Movement already held carries in, from the keyboard as from a pad.
			_keep_movement(device)
			seats[cursor].held = _held_bits(device)
			if device >= 0:
				seats[cursor].pad_number = _next_pad_number()
				var stick: Vector2 = _sticks.get(device, Vector2.ZERO)
				seats[cursor].motion(_stick_of(seats[cursor], false), true)
				if absf(stick.x) >= LETS_GO:
					# The push that lets them in doesn't change who they are.
					_leans[device] = int(signf(stick.x))
			_dress(cursor, lobby)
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
	if lobby and spare >= 0:
		leave(spare, true)
		return Cue.LEAVE
	if seats[cursor].source == CPU:
		if not lobby:
			return Cue.NEED_DEVICE
		leave(cursor, true)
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
	pads.erase(device)
	_woken.erase(device)
	_out.erase(device)
	_sticks.erase(device)
	_leans.erase(device)
	_right_sticks.erase(device)
	_heard.erase(Vector2i(device, JOY_AXIS_RIGHT_X))
	_heard.erase(Vector2i(device, JOY_AXIS_RIGHT_Y))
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
	_leans.clear()
	_right_sticks.clear()
	_heard.clear()
	_down.clear()
	pointer = Vector2.INF
	click = Vector2.INF
	for seat: Seat in seats:
		if seat.source != CPU:
			seat.release_physical()


func clear_actions() -> void:
	# Only movement carries into the next map, so drop every other input held now.
	for device: int in _down:
		if seat_of(device) >= 0:
			_keep_movement(device)
	for seat: Seat in seats:
		if seat.source == CPU:
			seat.release()
			continue
		seat.held &= LEFT | RIGHT
		seat.pressed = 0
		seat.queued = 0


## What everybody's sticks say on this tick. [param freely] is for a canyon that lies on its back.
func sample_sticks(freely := false) -> void:
	for seat: Seat in seats:
		seat.sample_stick()
		if seat.source >= 0:
			var stick := _stick_of(seat, true)
			if Bindings.swords:
				seat.point(stick, freely)
			elif stick.length_squared() >= 0.25 * 0.25:
				seat.aim = stick.normalized()


func end_tick() -> void:
	click = Vector2.INF
	for seat: Seat in seats:
		seat.pressed = 0
