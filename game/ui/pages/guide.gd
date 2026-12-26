extends RefCounted
## The controls guide. On top a sign for every move, in the middle the stage where a fighter acts one of them out, and
## right below it what to press. The buttons light up as the fighter presses them. Over a paused match there's no stage,
## so everything is on one sheet.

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
const INVITES := "TRY ANY BUTTON"
const NAMES := ["MOVE", "JUMP", "DROP", "AIM", "SHOOT", "DASH", "BRO-FU", "COMEBACK"]
# What stands for each move. Aiming has its crosshair, and coming back depends on how.
const SIGNS := [Icon.BACK + Icon.NEXT, Icon.UP, Icon.DOWN, "", Icon.BOLT, Icon.DASH, Icon.BRO, ""]
# Keys and buttons that say where they are with an arrow.
const ARROWS := {
	KEY_LEFT: Icon.BACK, KEY_RIGHT: Icon.NEXT, KEY_UP: Icon.UP, KEY_DOWN: Icon.DOWN,
	JOY_BUTTON_DPAD_LEFT: Icon.BACK, JOY_BUTTON_DPAD_RIGHT: Icon.NEXT,
	JOY_BUTTON_DPAD_UP: Icon.UP, JOY_BUTTON_DPAD_DOWN: Icon.DOWN,
}
# The row of signs: its middle, how big they are and how far apart.
const STRIP := 115.0
const TILE := Vector2(88, 60)
const PITCH := 100.0
# What to press, below the stage: where the name starts, the buttons and the tip.
const PANEL := Rect2(130, 592, 1020, 112)
const NAME := 40.0
const NAMED := 160.0
const PRESSED := Rect2(410, 592, 420, 112)
const TIP := Rect2(850, 592, 280, 112)
const DEVICES := [Icon.KEYS, Icon.PAD]
# How big the buttons can be, and how much room the sign of a device takes.
const SIZES: Array[float] = [26.0, 23.0, 20.0, 17.0, 15.0, 13.0]
const SIGN := 36.0
# How far apart two ways to make the same move are, and the two devices.
const BETWEEN := 18.0
const BREAK := 34.0
# How far from the gun's end the crosshair is, at least and at most, and how far up and down it gets: above that are
# the signs, and below it is the panel.
const REACH := Vector2(48, 136)
const HEIGHTS := Vector2(194, 548)
# The sheet over a paused match: where it starts and how big a row is.
const SHEET := Vector2(30, 150)
const ROW := Vector2(600, 104)
# How wide the part of a row with the buttons is, and the one with the move's name.
const KEYED := 380.0
const CALLED := 118.0
# What there is to know about a move, in the order the fighter gets to it: a sign and two short lines.
const EDGES := [Icon.AROUND, "OUT ON ONE SIDE,", "IN ON THE OTHER"]
const TWICE := [Icon.UP, "JUMP AGAIN", "IN THE AIR"]
const WALLS := [Icon.GRIP, "JUMP AT A WALL", "TO CLIMB IT"]
const LEDGES := [Icon.DOWN, "FALL THROUGH", "THIN LEDGES"]
const BOOTS := [Icon.BOOT, "DROP IN THE AIR", "TO STOMP"]
const CRATES := [Icon.CRATE, "CRATES HOLD", "MORE SHOTS"]
const FISTS := [Icon.FIST, "NO SHOTS LEFT?", "PUNCH"]
const CLEAN := [Icon.SKULL, "ONE CLEAN HIT", "KNOCKS YOU OUT"]
const PRIZES := [[Icon.GONG, "FIRST TO THE GONG", "GETS ITS POWER"], [Icon.PINATA, "BREAK IT OPEN,", "GRAB THE POWER"]]
const RETURNS := [[Icon.BOLT, "DASH INTO SHOTS", "TO TAKE THEM"], [Icon.RETURN, "DASH INTO SHOTS", "TO SEND THEM BACK"]]
const TOGETHER := [Icon.BRO, "BOTH PRESS", "FOR A BEAM"]
const AGAIN := {
	Drill.Again.HOP: [[Icon.HOP, "KNOCKED OUT? HOP", "TO YOUR TEAMMATE"]],
	Drill.Again.CLIMB: [[Icon.HAND, "OUT AT NIGHT?", "PRESS TO RISE"], [Icon.JAWS, "BITE A RIVAL", "TO LIVE AGAIN"]],
}


static func draw(on: CanvasItem, drill: Drill, controls: Controls, rules: Rules, pointer: Vector2, notice: String,
		staged: bool) -> void:
	if drill.reader < 0:
		return
	var seat := controls.seats[drill.reader]
	if staged:
		if drill.at == Move.AIM and drill.muzzle:
			_aim(on, drill)
		_caught(on, drill.gain)
		if drill.tagged > 0.0:
			drill.tag.draw(on, drill.tagged)
		_strip(on, drill, pointer)
		_panel(on, drill, seat, rules)
	else:
		on.draw_rect(Rect2(0, 0, 1280, 720), Color(Look.INK, 0.62))
		_sheet(on, drill, seat)
	var over := Menu.find(BUTTONS, pointer)
	Menu.back(on, over, "HOLD B", false, drill.leaving)
	Menu.corner(on, over)
	Menu.title(on, TITLE)
	if notice:
		Menu.note(on, notice, 160 if staged else 96)
	elif drill.fresh and not (staged and drill.aims()):
		Type.draw(on, INVITES, Vector2(PRESSED.get_center().x, 566) if staged else Vector2(640, 104), 18, Look.GOLD[1], Type.MID, 3.5, Look.INK)


# Which sign the pointer is on, as the move it stands for, or -1.
static func tile(drill: Drill, pointer: Vector2) -> int:
	var list := drill.stops()
	for i: int in list.size():
		if _box(i, list.size()).has_point(pointer):
			return list[i]
	return -1


static func _box(i: int, many: int) -> Rect2:
	return Rect2(Vector2(640 + (i - (many - 1) * 0.5) * PITCH, STRIP) - TILE * 0.5, TILE)


# The one on show stands out, and a line in it says how soon the next one comes. Beside them is what brings it now.
static func _strip(on: CanvasItem, drill: Drill, pointer: Vector2) -> void:
	var list := drill.stops()
	var over := tile(drill, pointer)
	for i: int in list.size():
		var shown := list[i] == drill.at
		var box := _box(i, list.size()).grow(5.0 if shown else 0.0)
		var ring := Pen.chip(box, 12)
		Pen.fill(on, ring, [Look.INK], 3.5)
		Pen.fill(on, ring, [Look.CLOUD if shown else Look.COBALT])
		if list[i] == over and not shown:
			Pen.frame(on, ring, Look.HOT, 2.0)
		_sign(on, drill, list[i], box.get_center(), 38.0 if shown else 34.0, shown)
		if shown and drill.progress() > 0.0:
			on.draw_rect(Rect2(box.position.x + 12, box.end.y - 9, (box.size.x - 24) * drill.progress(), 4), Look.NAVY)
	var row := Menu.presses(KEY_ENTER, "START")
	var x := _box(list.size() - 1, list.size()).end.x + 22
	Type.draw(on, Icon.NEXT, Vector2(x + 7, STRIP - 9), 18, Look.PAPER, Type.MID, 3.0, Look.INK)
	Menu.keys(on, row, Vector2(x + 24 + Menu.span(row, 15) * 0.5, STRIP), 15)


static func _sign(on: CanvasItem, drill: Drill, move: int, at: Vector2, size: float, dark: bool) -> void:
	if move == Move.AIM:
		_crosshair(on, at, size * 0.36, [[Look.INK if dark else Look.PAPER, 3.4]])
		return
	var picture: String = SIGNS[move]
	if move == Move.BACK:
		picture = AGAIN[drill.again][0][0]
	elif move == Move.MOVE:
		size *= 0.72
	Type.draw(on, picture, at - Vector2(0, size * 0.5), size, Look.INK if dark else Look.PAPER, Type.MID)


# What the move is called, what to press for it, and what's worth knowing right now.
static func _panel(on: CanvasItem, drill: Drill, seat: Controls.Seat, rules: Rules) -> void:
	Pen.fill(on, Pen.chip(PANEL, 16), [Color(Look.INK, 0.94)])
	var middle := PANEL.get_center().y
	var x := NAMED
	if drill.who != drill.reader:
		Badge.draw(on, drill.who, Vector2(x + 12, middle), 15, 1.0)
		x += 38.0
	var size := minf(NAME, NAME * (PRESSED.position.x - x - 16.0) / Type.width(NAMES[drill.at], NAME))
	Type.draw(on, NAMES[drill.at], Vector2(x, middle - size * 0.5), size, Look.PAPER)
	if drill.at == Move.DASH and drill.any_way:
		Type.draw(on, Icon.WAYS, Vector2(x + Type.width(NAMES[drill.at], size) + 30, middle - 16), 32, Look.PAPER, Type.MID)
	_keys(on, drill, seat, drill.at, PRESSED)
	var known := tips(drill, rules)
	if known:
		var tip: Array = known[mini(drill.extra, known.size() - 1)]
		var words := TIP.position.x + 56.0
		var tall := minf(18.0, 18.0 * (TIP.end.x - words) / maxf(Type.width(tip[1], 18), Type.width(tip[2], 18)))
		Type.draw(on, tip[0], Vector2(TIP.position.x + 22, middle - 21), 42, Look.GOLD[1], Type.MID)
		Type.draw(on, tip[1], Vector2(words, middle - tall - 5), tall, Look.PAPER)
		Type.draw(on, tip[2], Vector2(words, middle + 5), tall, Look.PAPER)


static func tips(drill: Drill, rules: Rules) -> Array:
	match drill.at:
		Move.MOVE:
			return [EDGES]
		Move.JUMP:
			return [TWICE, WALLS] if rules.climb else [TWICE]
		Move.DROP:
			return [LEDGES, BOOTS] if rules.boots else [LEDGES]
		Move.AIM:
			return [CLEAN]
		Move.SHOOT:
			return [CRATES, FISTS] if rules.fists else [CRATES]
		Move.DASH:
			return [PRIZES[int(rules.pinata)], RETURNS[int(rules.rally)]]
		Move.BRO:
			return [TOGETHER]
		Move.BACK:
			return AGAIN[drill.again]
	return []


static func _sheet(on: CanvasItem, drill: Drill, seat: Controls.Seat) -> void:
	var list := drill.stops()
	var rows := ceili(list.size() * 0.5)
	var size := 22.0
	for move: int in list:
		size = minf(size, 22.0 * CALLED / Type.width(NAMES[move], 22))
	for i: int in list.size():
		var box := Rect2(SHEET + Vector2(floori(float(i) / rows) * (ROW.x + 20), (i % rows) * (ROW.y + 14)), ROW)
		var lit := drill.glow(list[i])
		var dark := Menu.turned(lit)
		Pen.fill(on, Pen.slab(box), [Color(Look.INK, 0.94).lerp(Look.CLOUD, lit)])
		_sign(on, drill, list[i], Vector2(box.position.x + 48, box.get_center().y), 38.0, dark)
		Type.draw(on, NAMES[list[i]], Vector2(box.position.x + 84, box.get_center().y - size * 0.5), size, Look.INK if dark else Look.PAPER)
		_keys(on, drill, seat, list[i], Rect2(box.position + Vector2(ROW.x - KEYED - 14, 0), Vector2(KEYED, ROW.y)))


# What to press, on the keyboard and on a gamepad. The side the reader uses is the bright one.
static func _keys(on: CanvasItem, drill: Drill, seat: Controls.Seat, move: int, box: Rect2) -> void:
	# Coming back takes two buttons, one after the other.
	var moves: Array[int] = [move, move]
	if move == Move.BACK:
		moves = [Move.JUMP, Move.SHOOT]
	var both: Array[Array] = []
	for side: int in DEVICES.size():
		var found: Array[Array] = ways(seat.layout, side, moves[0], drill.any_way)
		if move == Move.BACK:
			found.resize(mini(1, found.size()))
			if drill.again == Drill.Again.CLIMB:
				found.append_array(ways(seat.layout, side, Move.SHOOT).slice(0, 1))
		both.append(found)
	var size := fit(both, room(box.size.x), 2 if move == Move.BACK else 1)
	var wide: Array[float] = []
	var all := BREAK
	for side: int in both.size():
		var found: Array[Array] = both[side]
		wide.append(SIGN + takes(found, size))
		all += wide[side]
	var middle := box.get_center().y
	var x := box.get_center().x - all * 0.5
	for side: int in both.size():
		var found: Array[Array] = both[side]
		var own := drill.using < 0 or drill.using == side
		if own:
			Pen.fill(on, Pen.slab(Rect2(x - 13, middle - 42, wide[side] + 26, 84)), [Look.COBALT])
		Type.draw(on, DEVICES[side], Vector2(x + 12, middle - 13), 26, Look.PAPER if own else Look.LILAC, Type.MID)
		var at := x + SIGN
		for i: int in found.size():
			var row: Array[Menu.Cap] = found[i]
			var takes_up := Menu.span(row, size)
			for key: Menu.Cap in row:
				# The fighter uses the first way there is.
				_light(drill, side, moves[mini(i, 1)], key, own and (i == 0 or move == Move.BACK))
			if i and move == Move.BACK:
				Type.draw(on, Icon.NEXT, Vector2(at - BETWEEN * 0.5, middle - 6), 12, Look.LILAC, Type.MID)
			elif i:
				on.draw_line(Vector2(at - BETWEEN * 0.5 - 3, middle + 11), Vector2(at - BETWEEN * 0.5 + 3, middle - 11), Look.LILAC, 2.5, true)
			Menu.keys(on, row, Vector2(at + takes_up * 0.5, middle), size)
			at += takes_up + BETWEEN
		x += wide[side] + BREAK


# How much room the buttons of both devices have in a box this wide.
static func room(wide: float) -> float:
	return wide - BREAK - SIGN * DEVICES.size()


# Leaves out the ways there's no room for on either device, and returns how big the caps of the others can be.
static func fit(both: Array[Array], space: float, least := 1) -> float:
	for many: int in range(2, least - 1, -1):
		for found: Array[Array] in both:
			found.resize(mini(found.size(), many))
		for size: float in (SIZES.slice(0, 3) if many > least else SIZES):
			if takes(both[0], size) + takes(both[1], size) <= space:
				return size
	for letters: int in [9, 6, 4]:
		for found: Array[Array] in both:
			for row: Array[Menu.Cap] in found:
				for key: Menu.Cap in row:
					key.label = Bindings.fit(key.label, letters)
		if takes(both[0], 13.0) + takes(both[1], 13.0) <= space:
			break
	return 13.0


# The crosshair in front of the gun, and the line on which a shot would fly there.
static func _aim(on: CanvasItem, drill: Drill) -> void:
	var looks := drill.looks()
	var space := absf((HEIGHTS.x if looks.y < 0.0 else HEIGHTS.y) - drill.muzzle.y)
	var far := clampf(space / maxf(absf(looks.y), 0.01), REACH.x, REACH.y)
	for gone: float in range(24, int(far) - 44, 24):
		var dot := Pen.disc(drill.muzzle + looks * gone, 4.5)
		Pen.fill(on, dot, [Look.INK], 3.0)
		Pen.fill(on, dot, [Look.CLOUD])
	_crosshair(on, drill.muzzle + looks * far, 24.0)


static func _crosshair(on: CanvasItem, at: Vector2, reach: float, coats := [[Look.INK, 8.0], [Look.CLOUD, 3.4]]) -> void:
	for coat: Array in coats:
		on.draw_arc(at, reach, 0, TAU, 32, coat[0], coat[1], true)
		for i: int in 4:
			var way := Vector2.from_angle(i * PI * 0.5)
			var more: float = coat[1] * 0.3
			on.draw_line(at + way * (reach * 0.6 - more), at + way * (reach * 1.5 + more), coat[0], coat[1], true)


# A shot that was dashed through turns into one of your own.
static func _caught(on: CanvasItem, gain: float) -> void:
	if gain < 0.8:
		var seen := 1.0 - smoothstep(0.5, 0.8, gain)
		Type.draw(on, "+1", Vector2(700, 330 - 60.0 * ease(gain / 0.8, 0.4)), 44, Color(Look.HOT, seen), Type.MID, 5.0, Color(Look.INK, seen))


# Lights up what somebody presses, and what the fighter who shows the move presses.
static func _light(drill: Drill, side: int, move: int, key: Menu.Cap, shown: bool) -> void:
	key.heat = drill.shows(move, key.toward, not key.ways.is_empty()) if shown else 0.0
	for input: int in key.inputs:
		key.heat = maxf(key.heat, drill.heat(side, input))
	if key.ways and shown:
		key.lean = drill.leans(move)
	for part: Menu.Cap in key.parts:
		_light(drill, side, move, part, shown)


# The ways to make a move on one side of a layout, best first. Each is a row of caps that belong together. If a dash
# can go any way, there's only one: where to, and Dash.
static func ways(layout: Bindings, side: int, move: int, any_way := false) -> Array[Array]:
	var found: Array[Array] = []
	var pad := side == Bindings.Side.PAD
	var round_about: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	if move == Move.AIM:
		found.append(_row([_push(&"stick" if pad else &"mouse", "R", Drill.STICK_ROUND if pad else Drill.POINTER, round_about)]))
	elif move == Move.MOVE:
		var sides: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT]
		if pad:
			found.append(_row([_push(&"stick", "L", Drill.STICK_OVER, sides)]))
		var left := _codes(layout, side, 0)
		var right := _codes(layout, side, 1)
		for i: int in mini(left.size(), right.size()):
			var keys := [_cap(side, left[i]), _cap(side, right[i])]
			keys[0].toward = Vector2.LEFT
			keys[1].toward = Vector2.RIGHT
			if left[i] == JOY_BUTTON_DPAD_LEFT and right[i] == JOY_BUTTON_DPAD_RIGHT:
				keys[0].ways = sides
				keys[0].toward = Vector2.ZERO
				keys[0].inputs.append(right[i])
				keys.pop_back()
			found.append(_row(keys))
	else:
		for code: int in _codes(layout, side, Drill.ROWS.find(move)):
			found.append(_row([_cap(side, code)]))
		if pad and move == Move.DROP:
			var down: Array[Vector2] = [Vector2.DOWN]
			found.append(_row([_push(&"stick", "L", Drill.STICK_DOWN, down)]))
		if move == Move.DASH and any_way and found:
			var plus := Menu.Cap.new("", pad)
			plus.art = &"plus"
			found.resize(1)
			found[0] = _row([_push(&"stick", "L", Bindings.NONE, round_about) if pad else _cluster(layout), plus, found[0][0]])
	return found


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


# The four keys that say where to, as they lie on the keyboard. Jump is up.
static func _cluster(layout: Bindings) -> Menu.Cap:
	var nest := Menu.Cap.new("")
	nest.art = &"cluster"
	for i: int in 4:
		var codes := _codes(layout, Bindings.Side.DESK, [2, 0, 3, 1][i])
		var key := _cap(Bindings.Side.DESK, codes[0]) if codes else Menu.Cap.new("")
		# There's only room for a letter or two on them.
		if key.art or key.label.length() not in [1, 2]:
			key = Menu.Cap.new([Icon.UP, Icon.BACK, Icon.DOWN, Icon.NEXT][i])
		# Those that move the fighter light up under the moves they are for.
		key.inputs.clear()
		key.toward = [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT][i]
		nest.parts.append(key)
	return nest


static func _row(caps: Array) -> Array[Menu.Cap]:
	var row: Array[Menu.Cap] = []
	row.assign(caps)
	return row
