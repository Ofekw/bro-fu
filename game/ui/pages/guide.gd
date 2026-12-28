extends RefCounted
## The controls guide. On top a small sign for every move, in the middle the stage where a fighter acts one of them out,
## and right below it what to press, as big as there's room for. The buttons light up as the fighter presses them. Over
## a paused match there's no stage, so everything is on one sheet.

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
const GRAB := "GRAB THE POWER!"
const NAMES := ["MOVE", "JUMP", "DROP", "AIM", "SHOOT", "DASH", "BRO-FU", "REVIVE"]
# What stands for each move. Aiming has its crosshair.
const SIGNS := [Icon.BACK + Icon.NEXT, Icon.UP, Icon.DOWN, "", Icon.GUN, Icon.DASH, Icon.BRO, Icon.SKULL + Icon.UP]
# Both for what's something else with swords.
const FENCING := {Move.SHOOT: ["SLASH", Icon.SWORD], Move.BRO: ["THROW", Icon.THROWN], Move.PUNCH: ["PUNCH", Icon.FIST]}
# Keys and buttons that say where they are with an arrow.
const ARROWS := {
	KEY_LEFT: Icon.BACK, KEY_RIGHT: Icon.NEXT, KEY_UP: Icon.UP, KEY_DOWN: Icon.DOWN,
	JOY_BUTTON_DPAD_LEFT: Icon.BACK, JOY_BUTTON_DPAD_RIGHT: Icon.NEXT,
	JOY_BUTTON_DPAD_UP: Icon.UP, JOY_BUTTON_DPAD_DOWN: Icon.DOWN,
}
# The row of signs: its middle, how big they are and how far apart, and how big the names under them are.
const STRIP := 106.0
const TILE := Vector2(80, 54)
const PITCH := 88.0
const CALLS := 13.0
# Below the stage: the plate with the move's name, which grows for a moment when somebody tries it, where the caption
# starts and how big it is, and the buttons.
const PANEL := Rect2(40, 584, 1200, 124)
const PLATE := Rect2(56, 598, 0, 58)
const NAME := 40.0
const POPS := 0.2
const TOLD := 108.0
const TIP := 20.0
const PRESSED := Rect2(500, 584, 726, 124)
const DEVICES := [Icon.KEYS, Icon.PAD]
# How big the buttons can be, and in a row of the sheet.
const SIZES: Array[float] = [44.0, 40.0, 36.0, 32.0, 28.0, 26.0, 23.0, 20.0, 17.0, 15.0, 13.0]
const SMALLER := 26.0
# How far apart two ways to make the same move are, and the two devices.
const BETWEEN := 18.0
const BREAK := 34.0
# The plate that asks for a button, on the edge of the panel, and how far from a prize the one that says what to do with
# it starts.
const ASKS := Vector2(863, 578)
const HOLDS := 64.0
# How far from the gun's end the crosshair is, at least and at most, and how far up and down it gets: above that are
# the signs, and below it is the panel.
const REACH := Vector2(48, 136)
const HEIGHTS := Vector2(184, 540)
# The sheet over a paused match: where it starts and how big a row is.
const SHEET := Vector2(30, 150)
const ROW := Vector2(600, 104)
const NEXT_ROW := ROW.y + 14.0
# With swords there's a line below the rows, for what they do to people.
const LINE := Rect2(SHEET.x, SHEET.y + NEXT_ROW * 4.0 + 4.0, ROW.x * 2.0 + 20.0, 64)
# How wide the part of a row with the buttons is, and the one with the move's name.
const KEYED := 380.0
const CALLED := 118.0
# What the fighter is showing, in the order they get to it: a sign and one short line. Aiming has its crosshair again.
const EDGES := [Icon.AROUND, "OUT ONE SIDE, IN THE OTHER"]
const TWICE := [Icon.UP, "JUMP AGAIN IN THE AIR"]
const WALLS := [Icon.GRIP, "PUSH AT A WALL TO HOLD ON"]
const KICKS := [Icon.UP, "JUMP OFF IT TO GO HIGHER"]
const LEDGES := [Icon.DOWN, "FALL THROUGH THIN LEDGES"]
const BOOTS := [Icon.BOOT, "DROP IN THE AIR TO STOMP"]
const POINTS := ["", "SHOTS GO WHERE YOU POINT"]
const DIGS := [Icon.BOLT, "SHOTS DIG THROUGH ROCK"]
const CLEAN := [Icon.SKULL, "ONE HIT AND THEY'RE OUT"]
const CRATES := [Icon.CRATE, "CRATES HOLD MORE SHOTS"]
const FISTS := [Icon.FIST, "NO SHOTS LEFT? PUNCH"]
const BURSTS := [[Icon.DASH, "A QUICK BURST TO THE SIDE"], [Icon.WAYS, "PICK A DIRECTION + DASH"]]
const RETURNS := [[Icon.BOLT, "DASHING CATCHES SHOTS"], [Icon.RETURN, "DASHING SENDS SHOTS BACK"]]
const TOGETHER := [Icon.BRO, "BOTH PRESS FOR A BEAM"]
const BEAMS := [Icon.SKULL, "THE BEAM KNOCKS THEM OUT"]
# The same with swords.
const ROBS := [Icon.SWORD, "FIRST THEY LOSE THEIR SWORD"]
const SLAYS := [Icon.SKULL, "THEN THEY LOSE THEIR HEAD"]
const CUTS := [Icon.SKULL, "ONE CUT AND THEY'RE OUT"]
const STOPS := [Icon.CLASH, "SLASH AT A SWORD TO STOP IT"]
# How to aim a throw with a mouse, on a gamepad, and on one with its sticks swapped.
const FLIES := [
	[Icon.THROWN, "FLIES WHERE YOU POINT"], [Icon.THROWN, "HOLD + RIGHT STICK TO AIM"], [Icon.THROWN, "HOLD + LEFT STICK TO AIM"],
]
const FETCHES := [Icon.HAND, "FETCH IT. ONLY YOU CAN"]
const PUNCHES := [Icon.FIST, "NO SWORD? YOU PUNCH"]
const DROPS := [Icon.SWORD, "THEY DROP THEIR SWORD"]
const REGAINS := [Icon.HAND, "TOUCH YOURS TO GET IT BACK"]
const BLADES := [Icon.DASH, "DASH THROUGH ANY BLADE"]
const HEADS := [Icon.BOOT, "LAND ON A HEAD: THEY'RE OUT"]
const AGAIN := {
	Drill.Again.HOP: [[Icon.HOP, "HOP BACK TO A TEAMMATE"]],
	Drill.Again.CLIMB: [
		[Icon.SKULL, "KNOCKED OUT AT NIGHT?"], [Icon.HAND, "CRAWL, THEN JUMP OUT"], [Icon.JAWS, "BITE A RIVAL TO LIVE AGAIN"],
	],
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
		if drill.prize:
			_grab(on, drill)
		_strip(on, drill, pointer)
		_panel(on, drill, controls, rules)
	else:
		on.draw_rect(Rect2(0, 0, 1280, 720), Color(Look.INK, 0.62))
		_sheet(on, drill, seat, rules)
	var over := Menu.find(BUTTONS, pointer)
	Menu.back(on, over, "HOLD B", false, drill.leaving)
	Menu.corner(on, over)
	Menu.title(on, TITLE)
	if notice:
		Menu.note(on, notice, 150 if staged else 96)
	if drill.fresh and staged and not drill.aims():
		_golden(on, Pen.bar(ASKS, Vector2(Type.width(INVITES, 18) + 44, 32)))
		Type.draw(on, INVITES, ASKS - Vector2(0, 9), 18, Look.INK, Type.MID)


static func named(move: int) -> String:
	return FENCING[move][0] if Bindings.swords and FENCING.has(move) else NAMES[move]


static func sign_of(move: int) -> String:
	return FENCING[move][1] if Bindings.swords and FENCING.has(move) else SIGNS[move]


# Which sign the pointer is on, as the move it stands for, or -1.
static func tile(drill: Drill, pointer: Vector2) -> int:
	var list := drill.stops()
	for i: int in list.size():
		if _box(i, list.size()).has_point(pointer):
			return list[i]
	return -1


static func _box(i: int, many: int) -> Rect2:
	return Rect2(Vector2(640 + (i - (many - 1) * 0.5) * PITCH, STRIP) - TILE * 0.5, TILE)


# The one on show has the color of the plate below the stage, and a line in it says how soon the next one comes. Those that
# somebody has tried have a check mark in that player's color. Beside them is what brings the next one now.
static func _strip(on: CanvasItem, drill: Drill, pointer: Vector2) -> void:
	var list := drill.stops()
	var over := tile(drill, pointer)
	for i: int in list.size():
		var shown := list[i] == drill.at
		var tried := drill.known[list[i]]
		var box := _box(i, list.size()).grow(5.0 if shown else 0.0)
		var ring := Pen.chip(box, 11)
		Pen.fill(on, ring, [Look.INK], 3.0)
		Pen.fill(on, ring, [Look.CREW[drill.who][0] if shown else Look.COBALT])
		if list[i] == over and not shown:
			Pen.frame(on, ring, Look.HOT, 2.0)
		var middle := box.get_center()
		_sign(on, list[i], middle - Vector2(0, 9), 27.0 if shown else 25.0, shown)
		Type.draw(on, named(list[i]), Vector2(middle.x, middle.y + 9), CALLS, Look.INK if shown else Look.PAPER, Type.MID)
		if shown and drill.progress() > 0.0:
			on.draw_rect(Rect2(box.position.x + 11, box.end.y - 6, (box.size.x - 22) * drill.progress(), 3), Look.NAVY)
		if tried >= 0:
			var news := 0.0 if drill.still else 1.0 - smoothstep(0.0, POPS, drill.tried[list[i]])
			Menu.mark(on, Icon.CHECK, Look.CREW[tried][0], Look.INK, Vector2(box.end.x - 6, box.position.y + 5), 9.0 + 6.0 * news)
	var row := Menu.presses(KEY_ENTER, "START")
	var x := _box(list.size() - 1, list.size()).end.x + 22
	Type.draw(on, Icon.NEXT, Vector2(x + 7, STRIP - 9), 18, Look.PAPER, Type.MID, 3.0, Look.INK)
	Menu.keys(on, row, Vector2(x + 24 + Menu.span(row, 15) * 0.5, STRIP), 15)


static func _sign(on: CanvasItem, move: int, at: Vector2, size: float, dark: bool) -> void:
	var picture := sign_of(move)
	if not picture:
		_crosshair(on, at, size * 0.36, [[Look.INK if dark else Look.PAPER, size * 0.09]])
		return
	if picture.length() > 1:
		size *= 0.72
	Type.draw(on, picture, at - Vector2(0, size * 0.5), size, Look.INK if dark else Look.PAPER, Type.MID)


# What the move is called, in the color of whoever shows it, what they are showing right now, and what to press.
static func _panel(on: CanvasItem, drill: Drill, controls: Controls, rules: Rules) -> void:
	Pen.fill(on, Pen.chip(PANEL, 18), [Color(Look.INK, 0.94)])
	# Among several players a stone says who has just tried it.
	var stone := 40.0 if drill.asked and controls.humans().size() > 1 else 0.0
	var name := named(drill.at)
	var half := Vector2(Type.width(name, NAME) + stone + 60.0, PLATE.size.y) * 0.5
	var pops := 0.0 if drill.still else 0.22 * (1.0 - smoothstep(0.0, POPS, drill.tried[drill.at]))
	on.draw_set_transform(PLATE.position + half, 0, Vector2.ONE * (1.0 + pops))
	Pen.fill(on, Pen.bar(Vector2.ZERO, half * 2.0), [Look.CREW[drill.who][0]])
	if stone:
		Badge.draw(on, drill.who, Vector2(46 - half.x, 0), 16)
	Type.draw(on, name, Vector2(30 + stone - half.x, -NAME * 0.5), NAME, Look.INK)
	var known := tips(drill, rules, controls.seats[drill.reader].layout.swapped)
	var tip: Array = known[mini(drill.extra, known.size() - 1)]
	var line := PANEL.end.y - 29.0
	on.draw_set_transform(Vector2(TOLD - 25, line), 0, Vector2.ONE * (1.0 if drill.still else 1.4 - 0.4 * smoothstep(0.0, POPS, drill.told)))
	if tip[0]:
		Type.draw(on, tip[0], Vector2(0, -15), 30, Look.GOLD[1], Type.MID)
	else:
		_crosshair(on, Vector2.ZERO, 10, [[Look.GOLD[1], 3]])
	on.draw_set_transform(Vector2.ZERO)
	var left := _keys(on, drill, controls.seats[drill.reader], drill.at, PRESSED)
	var size := minf(TIP, TIP * (left - TOLD - 8.0) / Type.width(tip[1], TIP))
	Type.draw(on, tip[1], Vector2(TOLD, line - size * 0.5), size, Look.PAPER)


static func tips(drill: Drill, rules: Rules, swapped := false) -> Array:
	if Bindings.swords:
		match drill.at:
			Move.SHOOT:
				return [ROBS, SLAYS] if rules.disarms else [STOPS, CUTS]
			Move.BRO:
				return [FLIES[0 if drill.using == Drill.DESK else 1 + int(swapped)], FETCHES]
			Move.PUNCH:
				return [PUNCHES, DROPS, REGAINS]
			Move.DASH:
				return [BURSTS[int(drill.any_way)], BLADES]
			Move.DROP:
				return [LEDGES, HEADS]
	match drill.at:
		Move.MOVE:
			return [EDGES]
		Move.JUMP:
			return [TWICE, WALLS, KICKS] if rules.climb else [TWICE]
		Move.DROP:
			return [LEDGES, BOOTS] if rules.boots else [LEDGES]
		Move.SHOOT:
			return [DIGS, CLEAN, FISTS if rules.fists else CRATES]
		Move.DASH:
			return [BURSTS[int(drill.any_way)], RETURNS[int(rules.rally)]]
		Move.BRO:
			return [TOGETHER, BEAMS]
		Move.BACK:
			return AGAIN[drill.again]
	return [POINTS]


# Beside a prize that hangs there for the taking.
static func _grab(on: CanvasItem, drill: Drill) -> void:
	var side := -1.0 if drill.prize.x > 840.0 else 1.0
	var wide := Type.width(GRAB, 20) + 36.0
	on.draw_set_transform(drill.prize + Vector2(side * HOLDS, 0), 0, Vector2.ONE * maxf(0.1, smoothstep(0.0, POPS, drill.hung)))
	var point := PackedVector2Array([Vector2(-16 * side, 0), Vector2(4 * side, -10 * side), Vector2(4 * side, 10 * side)])
	_golden(on, point)
	_golden(on, Pen.chip(Rect2(minf(0.0, side * wide), -19, wide, 38), 10))
	Pen.fill(on, point, [Look.GOLD[1]])
	Type.draw(on, GRAB, Vector2(side * wide * 0.5, -10), 20, Look.INK, Type.MID)
	on.draw_set_transform(Vector2.ZERO)


static func _golden(on: CanvasItem, ring: PackedVector2Array) -> void:
	Pen.fill(on, ring, [Look.INK], 3.0)
	Pen.fill(on, ring, [Look.GOLD[1]])


static func _sheet(on: CanvasItem, drill: Drill, seat: Controls.Seat, rules: Rules) -> void:
	var list := drill.stops()
	var rows := ceili(list.size() * 0.5)
	var size := 22.0
	for move: int in list:
		size = minf(size, 22.0 * CALLED / Type.width(named(move), 22))
	# A dash that can go any way needs the most buttons, so it gets the place that would be left over.
	var tall := list.find(Move.DASH) if drill.any_way and list.size() % 2 else list.size()
	for i: int in list.size():
		var box := Rect2(SHEET + Vector2(floori(float(i) / rows) * (ROW.x + 20), (i % rows + int(i > tall)) * NEXT_ROW), ROW)
		if i == tall:
			box.size.y += NEXT_ROW
		var lit := drill.glow(list[i])
		var dark := Menu.turned(lit)
		Pen.fill(on, Pen.slab(box), [Color(Look.INK, 0.94).lerp(Look.CLOUD, lit)])
		# The taller one leans further in.
		var x := box.position.x + (box.size.y - ROW.y) * 0.12
		_sign(on, list[i], Vector2(x + 48, box.get_center().y), 38.0, dark)
		Type.draw(on, named(list[i]), Vector2(x + 84, box.get_center().y - size * 0.5), size, Look.INK if dark else Look.PAPER)
		_keys(on, drill, seat, list[i], Rect2(box.position + Vector2(ROW.x - KEYED - 14, 0), Vector2(KEYED, box.size.y)), i == tall)
	if Bindings.swords:
		_lines(on, [ROBS, SLAYS, REGAINS] if rules.disarms else [CUTS, STOPS, REGAINS], LINE)


# A few hints beside each other.
static func _lines(on: CanvasItem, hints: Array, box: Rect2) -> void:
	Pen.fill(on, Pen.slab(box), [Color(Look.INK, 0.94)])
	var cell := box.size.x / hints.size()
	var size := TIP
	for hint: Array in hints:
		size = minf(size, TIP * (cell - 76.0) / Type.width(hint[1], TIP))
	for i: int in hints.size():
		var at := box.position + Vector2(cell * (i + 0.5) - (Type.width(hints[i][1], size) + 40.0) * 0.5, box.size.y * 0.5)
		Type.draw(on, hints[i][0], at + Vector2(14, -14), 28, Look.GOLD[1], Type.MID)
		Type.draw(on, hints[i][1], at + Vector2(40, -size * 0.5), size, Look.PAPER)


# What to press, on the keyboard and on a gamepad, side by side or one below the other. The one the reader uses is the
# bright one. Returns where that begins on the left.
static func _keys(on: CanvasItem, drill: Drill, seat: Controls.Seat, move: int, box: Rect2, below := false) -> float:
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
	var size := fit(both, box.size.x, 2 if move == Move.BACK else 1, below)
	var sign := _device(box.size.x)
	var icon := sign * 0.75
	var high := 50.0 if box.size.x > KEYED else 42.0
	var wide: Array[float] = []
	for found: Array[Array] in both:
		wide.append(sign + takes(found, size))
	var start := box.get_center() - Vector2(wide.max() if below else wide[0] + BREAK + wide[1], NEXT_ROW if below else 0.0) * 0.5
	var left := start.x - 13.0
	for side: int in both.size():
		var found: Array[Array] = both[side]
		var own := drill.using < 0 or drill.using == side
		if own:
			Pen.fill(on, Pen.slab(Rect2(start.x - 13, start.y - high, wide[side] + 26, high * 2.0)), [Look.COBALT])
		Type.draw(on, DEVICES[side], start + Vector2(icon * 0.45, -icon * 0.5), icon, Look.PAPER if own else Look.LILAC, Type.MID)
		var at := Vector2(start.x + sign, start.y)
		for i: int in found.size():
			var row: Array[Menu.Cap] = found[i]
			var takes_up := Menu.span(row, size)
			for key: Menu.Cap in row:
				# The fighter uses the first way there is.
				_light(drill, side, moves[mini(i, 1)], key, own and (i == 0 or move == Move.BACK))
			var gap := at - Vector2(BETWEEN * 0.5, 0)
			if i and move == Move.BACK:
				Type.draw(on, Icon.NEXT, gap - Vector2(0, 6), 12, Look.LILAC, Type.MID)
			elif i:
				var slash := Vector2(3, -11) * high / 42.0
				on.draw_line(gap - slash, gap + slash, Look.LILAC, 2.5, true)
			Menu.keys(on, row, at + Vector2(takes_up * 0.5, 0), size)
			at.x += takes_up + BETWEEN
		start += Vector2(0, NEXT_ROW) if below else Vector2(wide[side] + BREAK, 0)
	return left


# How much room the sign of a device takes in a box this wide: the panel, or a row of the sheet.
static func _device(wide: float) -> float:
	return 46.0 if wide > KEYED else 36.0


# How much room the buttons of both devices have there.
static func room(wide: float) -> float:
	return wide - BREAK - _device(wide) * DEVICES.size()


# Leaves out the ways there's no room for there on either device, and returns how big the caps of the others can be.
# "below" is for one device below the other.
static func fit(both: Array[Array], wide: float, least := 1, below := false) -> float:
	var space := room(wide)
	var sizes := SIZES if wide > KEYED else SIZES.slice(SIZES.find(SMALLER))
	for many: int in range(2, least - 1, -1):
		for found: Array[Array] in both:
			found.resize(mini(found.size(), many))
		for size: float in (sizes.slice(0, 3) if many > least else sizes):
			if _across(both, size, below) <= space:
				return size
	for letters: int in [9, 6, 4]:
		for found: Array[Array] in both:
			for row: Array[Menu.Cap] in found:
				for key: Menu.Cap in row:
					key.label = Bindings.fit(key.label, letters)
		if _across(both, 13.0, below) <= space:
			break
	return 13.0


static func _across(both: Array[Array], size: float, below: bool) -> float:
	var desk := takes(both[0], size)
	var pad := takes(both[1], size)
	return maxf(desk, pad) if below else desk + pad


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
	var steers := "R" if layout.swapped else "L"
	if move == Move.AIM:
		found.append(_row([_push(&"stick" if pad else &"mouse", "L" if layout.swapped else "R", Drill.STICK_ROUND if pad else Drill.POINTER, round_about)]))
	elif move == Move.MOVE:
		var sides: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT]
		if pad:
			found.append(_row([_push(&"stick", steers, Drill.STICK_OVER, sides)]))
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
		# A fist is what a slash is without a sword.
		for code: int in _codes(layout, side, Drill.ROWS.find(Move.SHOOT if move == Move.PUNCH else move)):
			found.append(_row([_cap(side, code)]))
		if pad and move == Move.DROP:
			var down: Array[Vector2] = [Vector2.DOWN]
			var caps := [_push(&"stick", steers, Drill.STICK_DOWN, down)]
			var jumps := _codes(layout, side, Drill.ROWS.find(Move.JUMP))
			if Bindings.swords and jumps:
				# There down only says where to.
				caps.append_array([_plus(pad), _cap(side, jumps[0])])
			found.append(_row(caps))
		if move == Move.DASH and any_way and found:
			found.resize(1)
			found[0] = _row([_push(&"stick", steers, Bindings.NONE, round_about) if pad else _cluster(layout), _plus(pad), found[0][0]])
	return found


static func takes(found: Array[Array], size: float) -> float:
	var sum := BETWEEN * maxi(found.size() - 1, 0)
	for row: Array[Menu.Cap] in found:
		sum += Menu.span(row, size)
	return sum


# The inputs of one action. For a gun a trigger comes first, because it's what the finger is on.
static func _codes(layout: Bindings, side: int, row: int) -> Array[int]:
	var found: Array[int] = []
	for slot: int in Bindings.SLOTS[side]:
		var code := layout.code(side, row, slot)
		if code == Bindings.NONE:
			continue
		if side == Bindings.Side.PAD and code & Bindings.TRIGGER and not Bindings.swords:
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


static func _plus(pad: bool) -> Menu.Cap:
	var key := Menu.Cap.new("", pad)
	key.art = &"plus"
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
