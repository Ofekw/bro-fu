extends RefCounted
## The controls guide: every move, the fighter who shows it, and what to press for it. The buttons light up as
## the fighters press them, and whatever a reader tries lights up too.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Drill = preload("res://game/ui/drill.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Rules = preload("res://game/rules.gd")
const Type = preload("res://game/ui/type.gd")
const Move = Drill.Move

const BUTTONS := {KEY_ESCAPE: Menu.BACK, KEY_M: Menu.SOUND, KEY_F11: Menu.FULL}
const TITLE := "HOW TO PLAY"
const NAMES := ["MOVE", "JUMP", "DROP", "AIM", "SHOOT", "DASH", "BRO-FU"]
# There's a second jump in the air.
const TWICE := "X2"
# What else a move does: the rule it takes, its sign, when it happens and what comes of it.
const EXTRAS := {
	Move.JUMP: [&"climb", Icon.GRIP, "AT WALLS", "CLIMB"],
	Move.DROP: [&"boots", Icon.BOOT, "IN AIR", "STOMP"],
	Move.SHOOT: [&"fists", Icon.FIST, "NO SHOTS", "PUNCH"],
	Move.DASH: [&"", Icon.BOLT, "AT SHOTS", "+1 SHOT"],
	Move.BRO: [&"", Icon.BRO, "BOTH PRESS", "BEAM"],
}
# With Return to Sender on, a dash does this instead.
const RETURNS := [&"rally", Icon.RETURN, "AT SHOTS", "SEND BACK"]
# What stands for each move over a paused match, where there are no fighters to show it.
const SIGNS := [Icon.BACK + Icon.NEXT, Icon.UP, Icon.DOWN, "", Icon.BOLT, Icon.DASH, Icon.BRO]
# Keys and buttons that say where they are with an arrow.
const ARROWS := {
	KEY_LEFT: Icon.BACK, KEY_RIGHT: Icon.NEXT, KEY_UP: Icon.UP, KEY_DOWN: Icon.DOWN,
	JOY_BUTTON_DPAD_LEFT: Icon.BACK, JOY_BUTTON_DPAD_RIGHT: Icon.NEXT,
	JOY_BUTTON_DPAD_UP: Icon.UP, JOY_BUTTON_DPAD_DOWN: Icon.DOWN,
}
# The upper edge of the names, and of what else a move does.
const NAME := 150.0
const EXTRA := 187.0
# The middle of the row of buttons on each side of a layout, half its height, and its sign.
const BANDS := [526.0, 586.0]
const HALF := 26.0
const DEVICES := [Icon.KEYS, Icon.PAD]
# How far left of the first move that sign is, and how much room the two take.
const DEVICE := 88.0
const AHEAD := 136.0
# How far apart two ways to make the same move are.
const BETWEEN := 18.0
# How far apart the buttons of two moves stay.
const GAP := 12.0
# How far from the fighter the crosshair goes round, and how far it gets below: down there are the buttons.
const REACH := 100.0
const BELOW := 62.0
const TIPS := 648.0


static func draw(on: CanvasItem, drill: Drill, controls: Controls, rules: Rules, pointer: Vector2, notice: String,
		staged: bool) -> void:
	if drill.reader < 0:
		return
	if not staged:
		on.draw_rect(Rect2(0, 0, 1280, 720), Color(Look.INK, 0.62))
	var over := Menu.find(BUTTONS, pointer)
	Menu.back(on, over, "HOLD B", false, drill.leaving)
	Menu.corner(on, over)
	Menu.title(on, TITLE)
	var seat := controls.seats[drill.reader]
	if seat.source == Controls.WASD or seat.source >= 0:
		Badge.draw(on, drill.reader, Vector2(640 - Type.width(TITLE, 30) * 0.5 - 44, 47), 21)
	var columns := drill.columns()
	for move: int in columns.size():
		_name(on, drill, move, columns[move])
		_extra(on, drill, rules, move, columns[move])
		if not staged:
			_sign(on, drill, move, columns[move])
	if staged:
		var looks := drill.looks()
		_crosshair(on, Vector2(columns[Move.AIM], Drill.CHEST) + looks * minf(REACH, BELOW / maxf(looks.y, 0.01)), 13.0)
		_caught(on, drill.gain, columns[Move.DASH])
	for side: int in BANDS.size():
		_band(on, drill, seat.layout, side, columns)
	for move: int in columns.size():
		if drill.who[move] != drill.reader:
			Badge.draw(on, drill.who[move], Vector2(columns[move], 487), 11, drill.glow(move))
	_tip(on, 260, Icon.CRATE, "CRATES HOLD", "MORE SHOTS")
	_tip(on, 640, Icon.prize(rules.pinata), "THE PRIZE HOLDS", "A POWER")
	_tip(on, 1020, Icon.AROUND, "LEAVE ON ONE SIDE,", "COME BACK ON THE OTHER")
	if notice:
		Menu.note(on, notice, 96)


static func _name(on: CanvasItem, drill: Drill, move: int, x: float) -> void:
	var lit := drill.glow(move)
	var more := Type.width(TWICE, 15) + 14 if move == Move.JUMP else 0.0
	var wide := Type.width(NAMES[move], 24) + (more + 8 if more else 0.0)
	var left := x - wide * 0.5
	if lit > 0.0:
		Pen.fill(on, Pen.slab(Rect2(left - 16, NAME - 8, wide + 32, 40)), [Color(Look.CLOUD, lit)])
	var turned := Menu.turned(lit)
	var ink := Look.INK if turned else Look.PAPER
	var rim := Color(Look.INK, 0.0 if turned else 1.0)
	Type.draw(on, NAMES[move], Vector2(left, NAME), 24, ink, Type.LEFT, 3.5, rim)
	if more:
		var chip := Rect2(left + wide - more, NAME - 1, more, 26)
		Pen.fill(on, Pen.chip(chip.grow(3.5), 8), [rim])
		Pen.fill(on, Pen.chip(chip, 6), [ink])
		Type.draw(on, TWICE, Vector2(chip.get_center().x, NAME + 4.5), 15, Look.CLOUD if turned else Look.INK, Type.MID)


# It lights up while the fighter is doing just that.
static func _extra(on: CanvasItem, drill: Drill, rules: Rules, move: int, x: float) -> void:
	var more: Array = RETURNS if move == Move.DASH and rules.rally else EXTRAS.get(move, [])
	if not more or (more[0] and not rules.get(more[0])):
		return
	var when: String = more[2]
	var what: String = more[3]
	var words := maxf(Type.width(when, 12), Type.width(what, 17))
	var box := Rect2(x - words * 0.5 - 26, EXTRA, words + 52, 44)
	var lit := drill.extra[move]
	var ink := Look.INK if lit else Look.PAPER
	Pen.fill(on, Pen.chip(box, 9), [Look.CLOUD if lit else Color(Look.INK, 0.85)])
	Type.draw(on, more[1], Vector2(box.position.x + 21, EXTRA + 11), 22, ink, Type.MID)
	Type.draw(on, when, Vector2(box.position.x + 40, EXTRA + 6), 12, ink)
	Type.draw(on, what, Vector2(box.position.x + 40, EXTRA + 22), 17, ink)


static func _sign(on: CanvasItem, drill: Drill, move: int, x: float) -> void:
	var lit := drill.glow(move)
	Pen.fill(on, Pen.chip(Rect2(x - 46, 314, 92, 92), 22), [Look.COBALT.lerp(Look.CLOUD, lit)])
	if move == Move.AIM:
		_crosshair(on, Vector2(x, 360) + drill.looks() * 12, 20.0)
		return
	var size := 34.0 if move == Move.MOVE else 50.0
	Type.draw(on, SIGNS[move], Vector2(x, 360 - size * 0.5), size, Look.INK if Menu.turned(lit) else Look.PAPER, Type.MID)


static func _crosshair(on: CanvasItem, at: Vector2, reach: float) -> void:
	for coat: Array in [[Look.INK, 6.5], [Look.CLOUD, 2.6]]:
		on.draw_arc(at, reach, 0, TAU, 32, coat[0], coat[1], true)
		for i: int in 4:
			var way := Vector2.from_angle(i * PI * 0.5)
			var more: float = coat[1] * 0.3
			on.draw_line(at + way * (reach * 0.6 - more), at + way * (reach * 1.5 + more), coat[0], coat[1], true)


# A shot that was dashed through turns into one of your own.
static func _caught(on: CanvasItem, gain: float, x: float) -> void:
	if gain < 0.8:
		var seen := 1.0 - smoothstep(0.5, 0.8, gain)
		var at := Vector2(x + 8, 316 - 34.0 * ease(gain / 0.8, 0.4))
		Type.draw(on, "+1", at, 28, Color(Look.HOT, seen), Type.MID, 4.0, Color(Look.INK, seen))


# What to press on one side of the layout: the reader's own side is the bright one.
static func _band(on: CanvasItem, drill: Drill, layout: Bindings, side: int, columns: Array[float]) -> void:
	var middle: float = BANDS[side]
	var own := drill.using < 0 or drill.using == side
	var slab := Pen.slab(Rect2(16, middle - HALF, 1248, HALF * 2.0))
	Pen.fill(on, slab, [Look.COBALT if own else Color(Look.INK, 0.8)])
	Type.draw(on, DEVICES[side], Vector2(columns[0] - DEVICE, middle - 16), 32, Look.PAPER, Type.MID)
	for move: int in columns.size():
		var found := ways(layout, side, move)
		var size := fit(found, room(move, columns))
		var x := columns[move] - takes(found, size) * 0.5
		for i: int in found.size():
			var row: Array[Menu.Cap] = found[i]
			var wide := Menu.span(row, size)
			for j: int in row.size():
				# The fighters use the first way there is.
				var heat := drill.shows(move, j if row.size() > 1 else -1) if own and i == 0 else 0.0
				for input: int in row[j].inputs:
					heat = maxf(heat, drill.heat(side, input))
				row[j].heat = heat
			if i:
				on.draw_line(Vector2(x - BETWEEN * 0.5 - 3, middle + 11), Vector2(x - BETWEEN * 0.5 + 3, middle - 11), Look.LILAC, 2.5, true)
			Menu.keys(on, row, Vector2(x + wide * 0.5, middle), size)
			x += wide + BETWEEN
	if not own:
		Pen.fill(on, slab, [Color(Look.INK, 0.4)])


# How wide the buttons of a move may get.
static func room(move: int, columns: Array[float]) -> float:
	var before := columns[move - 1] if move else columns[0] - AHEAD
	var after := columns[move + 1] if move < columns.size() - 1 else INF
	return minf(columns[move] - before, after - columns[move]) - GAP


# The ways to make a move on one side of a layout, best first. Each is a row of caps that belong together.
static func ways(layout: Bindings, side: int, move: int) -> Array[Array]:
	var found: Array[Array] = []
	var pad := side == Bindings.Side.PAD
	if move == Move.AIM:
		var round_about: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
		found.append(_row([_push(&"stick" if pad else &"mouse", "R", Drill.STICK_ROUND if pad else Drill.POINTER, round_about)]))
	elif move == Move.MOVE:
		var sides: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT]
		if pad:
			found.append(_row([_push(&"stick", "L", Drill.STICK_OVER, sides)]))
		var left := _codes(layout, side, 0)
		var right := _codes(layout, side, 1)
		for i: int in mini(left.size(), right.size()):
			var keys := [_cap(side, left[i]), _cap(side, right[i])]
			if left[i] == JOY_BUTTON_DPAD_LEFT and right[i] == JOY_BUTTON_DPAD_RIGHT:
				keys[0].ways = sides
				keys[0].inputs.append(right[i])
				keys.pop_back()
			found.append(_row(keys))
	else:
		for code: int in _codes(layout, side, Drill.ROWS.find(move)):
			found.append(_row([_cap(side, code)]))
		if pad and move == Move.DROP:
			var down: Array[Vector2] = [Vector2.DOWN]
			found.append(_row([_push(&"stick", "L", Drill.STICK_DOWN, down)]))
	return found


# Leaves out the ways there's no room for, and returns how big the caps of the others can be.
static func fit(found: Array[Array], space: float) -> float:
	for many: int in [2, 1]:
		found.resize(mini(found.size(), many))
		for size: float in ([20.0, 17.0] if many > 1 else [20.0, 17.0, 15.0, 13.0]):
			if takes(found, size) <= space:
				return size
	for letters: int in [9, 6, 4]:
		for key: Menu.Cap in found[0]:
			key.label = Bindings.fit(key.label, letters)
		if takes(found, 13.0) <= space:
			break
	return 13.0


static func takes(found: Array[Array], size: float) -> float:
	var sum := BETWEEN * maxi(found.size() - 1, 0)
	for row: Array[Menu.Cap] in found:
		sum += Menu.span(row, size)
	return sum


# The inputs of one action. A trigger comes first, because it's what the finger is on.
static func _codes(layout: Bindings, side: int, row: int) -> Array[int]:
	var found: Array[int] = []
	for slot: int in Bindings.SLOTS[side]:
		var code := layout.code(side, row, slot)
		if code == Bindings.NONE:
			continue
		if side == Bindings.Side.PAD and code & Bindings.TRIGGER:
			found.push_front(code)
		else:
			found.append(code)
	return found


static func _cap(side: int, code: int) -> Menu.Cap:
	var pad := side == Bindings.Side.PAD
	var key := Menu.Cap.new(ARROWS[code] if ARROWS.has(code) else Bindings.describe(side, code), pad)
	key.inputs.append(code)
	if code == Bindings.MOUSE | MOUSE_BUTTON_LEFT or code == Bindings.MOUSE | MOUSE_BUTTON_RIGHT:
		key.art = &"mouse"
		key.button = -1 if code == Bindings.MOUSE | MOUSE_BUTTON_LEFT else 1
	return key


# A stick or a mouse that's pushed.
static func _push(art: StringName, letter: String, input: int, toward: Array[Vector2]) -> Menu.Cap:
	var key := Menu.Cap.new(letter, art == &"stick")
	key.art = art
	key.ways = toward
	key.inputs.append(input)
	return key


static func _row(caps: Array) -> Array[Menu.Cap]:
	var row: Array[Menu.Cap] = []
	row.assign(caps)
	return row


# Something worth knowing that has no button.
static func _tip(on: CanvasItem, x: float, icon: String, first: String, second: String) -> void:
	var words := maxf(Type.width(first, 15), Type.width(second, 15))
	var sign_wide := Type.width(icon, 34)
	var left := x - (words + sign_wide + 14) * 0.5
	Type.draw(on, icon, Vector2(left, TIPS + 3), 34, Look.PAPER, Type.LEFT, 3.0, Look.INK)
	Type.draw(on, first, Vector2(left + sign_wide + 14, TIPS), 15, Look.PAPER, Type.LEFT, 3.0, Look.INK)
	Type.draw(on, second, Vector2(left + sign_wide + 14, TIPS + 24), 15, Look.PAPER, Type.LEFT, 3.0, Look.INK)
