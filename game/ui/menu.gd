extends RefCounted
## The parts every menu page is made of. The lit choice is a slab with the shape and the glow of
## the shot in the title.

const Bindings = preload("res://game/bindings.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Type = preload("res://game/ui/type.gd")

# The arms of a gamepad's cross, by the arrow that stands for each.
const ARMS := {Icon.UP: Vector2.UP, Icon.NEXT: Vector2.RIGHT, Icon.DOWN: Vector2.DOWN, Icon.BACK: Vector2.LEFT}

# Buttons keep their places from page to page, and the caps under them are on one row.
const MAIN := Rect2(475, 562, 330, 86)
const OTHER := Rect2(832, 576, 178, 58)
const BACK := Rect2(20, 10, 64, 80)
const GEAR := Rect2(284, 574, 70, 112)
const HELP := Rect2(378, 574, 76, 112)
const SOUND := Rect2(1174, 12, 48, 80)
const FULL := Rect2(1222, 12, 52, 80)
const CAPS := 670.0
# The row of the arrows at the edges of the screen.
const ARROWS := 396.0
# How big the letters on the caps are: for the main button at the bottom, for the ones beside it, and for the rest.
const MAIN_KEY := 21.0
const PROMPT := 18.0
const HINT := 17.0
# What the caps call keys with long names, and how far apart two of them stand.
const SHORT := {"ESCAPE": "ESC"}
const APART := 5.0
# The part of a gamepad that a stick or its cross sits in.
const SOCKET := Color("3f5ea3")
# The four keys for up, left, down and right, as they sit on a keyboard: how far apart, how big, and their letters.
const NEST := [Vector2(0, -0.5), Vector2(-1, 0.5), Vector2(0, 0.5), Vector2(1, 0.5)]
const NEXT_KEY := 25.0
const SMALL_KEY := 23.0
const SMALL_TYPE := 13.0
const PLUS := 22.0
# How much bigger than a letter's button a gamepad's cross is, because only one of its arms says something.
const CROSS := 1.22
# The arrow on that arm, for up: how many times half an arm's width to the side, and how many times its length down.
const ARROW := [Vector2(0, -1.08), Vector2(1.75, -0.5), Vector2(0.8, -0.5), Vector2(0.8, 0.11), Vector2(-0.8, 0.11),
	Vector2(-0.8, -0.5), Vector2(-1.75, -0.5)]

# Whether a gamepad is around, and whether somebody uses the keyboard or the mouse. The interface keeps these up to date.
static var pads := false
static var keyboard := true


# A key, or a gamepad's button. A stick and a mouse are pictures of themselves.
class Cap extends RefCounted:
	var label: String
	var pad: bool
	# &"stick" or &"mouse" for those two, &"cluster" for four keys in one, or &"plus" for what goes between two
	# that are pressed together.
	var art := &""
	var parts: Array[Cap] = []
	# Where a stick, a mouse or a gamepad's cross is pushed, and the mouse button that is pressed: -1 is the left one.
	var ways: Array[Vector2] = []
	var button := 0
	# Which of those ways it's pushed right now, or zero for all of them, and the way that a key stands for.
	var lean := Vector2.ZERO
	var toward := Vector2.ZERO
	# How brightly it's lit, from 0 to 1, because somebody is pressing it, and the inputs that do so.
	var heat := 0.0
	var inputs: Array[int] = []
	# How much of it is filled, from 0 to 1, for a button that has to be held.
	var held := 0.0

	func _init(text: String, on_pad := false) -> void:
		label = text
		pad = on_pad


# Which of a page's buttons is at a point, as the key that presses it.
static func find(buttons: Dictionary, point: Vector2) -> Key:
	for key: Key in buttons:
		if buttons[key].has_point(point):
			return key
	return KEY_NONE


# What presses something: its key and, once a gamepad is around, the gamepad's button for it. While everyone uses a
# gamepad the key is left out, unless there is nothing else.
static func presses(key: Key, button: String) -> Array[Cap]:
	var row: Array[Cap] = []
	if keyboard or not pads or not button:
		var known := Bindings.key_name(key)
		row.append(Cap.new(SHORT.get(known, known)))
	if pads and button:
		row.append(Cap.new(button, true))
	return row


static func caps(on: CanvasItem, key: Key, button: String, at: Vector2, size := HINT) -> void:
	keys(on, presses(key, button), at, size)


# A row of caps. "at" is its middle.
static func keys(on: CanvasItem, row: Array[Cap], at: Vector2, size := HINT) -> void:
	var x := at.x - span(row, size) * 0.5
	for key: Cap in row:
		var wide := cap_width(key, size)
		cap(on, key, Vector2(x + wide * 0.5, at.y), size)
		x += wide + APART


# How wide a row of caps is.
static func span(row: Array[Cap], size := HINT) -> float:
	var wide := -APART
	for key: Cap in row:
		wide += cap_width(key, size) + APART
	return wide


# Whether a sign or a word is dark, because what is behind it is lit up. It changes at once: halfway between
# its two colors it would be as pale as that.
static func turned(lit: float) -> bool:
	return lit > 0.4


# How strongly the lit button glows.
static func warmth(time: float, still: bool) -> float:
	return 1.0 if still else 0.9 + 0.25 * sin(time * 3.2)


# The buttons every page has. "help" is what a gamepad presses for the controls guide.
static func common(on: CanvasItem, over: Key, help := Icon.DOWN) -> void:
	_small(on, Icon.GEAR, GEAR, 605, 46, "LB", KEY_O, over)
	_small(on, Icon.PAD, HELP, 605, 46, help, KEY_H, over)
	corner(on, over)


# The two in the upper right corner, which the results have as well.
static func corner(on: CanvasItem, over: Key) -> void:
	_small(on, Icon.MUTE if AudioServer.is_bus_mute(0) else Icon.SOUND, SOUND, 34, 22, "", KEY_M, over)
	_small(on, Icon.EXPAND, FULL, 34, 22, "", KEY_F11, over)


static func _small(on: CanvasItem, icon: String, box: Rect2, middle: float, size: float, button: String, key: Key, over: Key) -> void:
	var x := box.get_center().x
	badge(on, icon, Vector2(x, middle), size, over == key)
	if middle > 360:
		caps(on, key, button, Vector2(x, CAPS), PROMPT)
	elif keyboard or not pads:
		caps(on, key, button, Vector2(x, middle + 42))


# What a page is for, with an icon in front of it if it has one.
static func title(on: CanvasItem, line: String, icon := "") -> void:
	var x := 640.0 + (26.0 if icon else 0.0)
	Type.draw(on, line, Vector2(x, 32), 30, Look.PAPER, Type.MID, 4.0, Look.INK)
	if icon:
		Type.draw(on, icon, Vector2(x - Type.width(line, 30) * 0.5 - 38, 27), 40, Look.GOLD[1], Type.MID, 4.0, Look.INK)


# One of the two arrows at the edges of the screen. Its dark edge keeps it apart from the pale rock.
static func arrow(on: CanvasItem, letter: String, button: String, box: Rect2, key: Key, over: Key) -> void:
	var at := box.position + Vector2(28, 26)
	badge(on, letter, at, 34, over == key, 4.0)
	caps(on, key, button, at + Vector2(0, 37))


# The way back to the page before. "stacked" puts a gamepad's button below the key, for a page that has
# something right beside them. "held" is for a page where that button has to be held, and says how far along
# it is.
static func back(on: CanvasItem, over: Key, button := "B", stacked := false, held := 0.0) -> void:
	var x := BACK.get_center().x
	var row := presses(KEY_ESCAPE, button)
	row[-1].held = held
	badge(on, Icon.BACK, Vector2(x, 38), 26, over == KEY_ESCAPE)
	if not stacked:
		keys(on, row, Vector2(maxf(x, span(row) * 0.5 + 10.0), 74))
		return
	for i: int in row.size():
		cap(on, row[i], Vector2(x, 74 + i * 29))


# News from the game, on a slab of its own in the row above the buttons. The game writes what
# happened and what to do about it with a slash between them, which here is a colon.
static func note(on: CanvasItem, message: String, top := 508.0) -> void:
	var halves := message.split(" / ", false, 1)
	var line := halves[0].strip_edges() + (": " + halves[1].strip_edges() if halves.size() > 1 else "")
	var wide := Type.width(line, 15) + 34
	Pen.fill(on, Pen.slab(Rect2(640 - wide * 0.5, top, wide, 29)), [Look.BUTTER])
	Type.draw(on, line, Vector2(640, top + 7), 15, Look.INK, Type.MID)


# A button with words on it. The lit one is the page's main choice, and "warm" is how strongly it
# glows. A button grows under the pointer.
static func plate(on: CanvasItem, label: String, box: Rect2, size: float, lit := false, over := false, warm := 1.0) -> void:
	if over:
		box = box.grow_individual(8, 4, 8, 4)
	var ring := Pen.slab(box)
	if lit:
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * warm), 26)
	elif over:
		Pen.glow(on, ring, Color(Look.HALO, 0.7), 18)
	var body := Look.CLOUD if lit else Look.COBALT
	Pen.fill(on, ring, [body.lerp(Look.HOT, 0.75) if lit and over else body])
	Type.draw(on, label, Vector2(box.get_center().x, box.get_center().y - size * 0.5), size, Look.INK if lit else Look.PAPER, Type.MID)


# Whether something is switched on: a chip with a check mark or a cross.
static func tick(on: CanvasItem, lit: bool, at: Vector2, half: float, seen := 1.0) -> void:
	mark(on, Icon.CHECK if lit else Icon.CROSS, Look.GOOD if lit else Look.PLUM, Look.INK if lit else Look.LILAC, at, half, seen)


# A sign on a chip of its own. "at" is its middle and "half" is half its size.
static func mark(on: CanvasItem, icon: String, body: Color, ink: Color, at: Vector2, half: float, seen := 1.0) -> void:
	var ring := Pen.chip(Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), half * 0.56)
	Pen.fill(on, ring, [Color(Look.INK, seen)], 3.0)
	Pen.fill(on, ring, [Color(body, seen)])
	Type.draw(on, icon, at - Vector2(0, half * 0.62), half * 1.24, Color(ink, seen), Type.MID)


# What a fighter says, in a bubble. "tip" is the corner of it that points at the fighter.
static func speech(on: CanvasItem, lines: PackedStringArray, box: Rect2, tip: PackedVector2Array, size: float, seen := 1.0) -> void:
	var ring := Pen.chip(box, 12.0)
	for shape: PackedVector2Array in [tip, ring]:
		Pen.fill(on, shape, [Color(Look.CLOUD, seen)], 3.0)
	for shape: PackedVector2Array in [tip, ring]:
		Pen.fill(on, shape, [Color(Look.INK, seen)])
	for i: int in lines.size():
		Type.draw(on, lines[i], Vector2(box.get_center().x, box.position.y + 13.0 + i * (size + 8.0)), size, Color(Look.PAPER, seen), Type.MID)


# Breaks a line into as few as fit, all about as long as each other.
static func wrap(line: String, size: float, wide: float) -> PackedStringArray:
	var lines := _break(line, size, wide)
	var tighter := _break(line, size, widest(lines, size) - 0.1)
	while tighter.size() == lines.size() and widest(tighter, size) < widest(lines, size):
		lines = tighter
		tighter = _break(line, size, widest(lines, size) - 0.1)
	return lines


# How long the longest of these lines is.
static func widest(lines: PackedStringArray, size: float) -> float:
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, Type.width(line, size))
	return wide


static func _break(line: String, size: float, wide: float) -> PackedStringArray:
	var lines := PackedStringArray()
	for word: String in line.split(" "):
		var longer := lines[-1] + " " + word if lines else word
		if lines and Type.width(longer, size) <= wide:
			lines[-1] = longer
		else:
			lines.append(word)
	return lines


# An icon that is a button on its own. "at" is its middle.
static func badge(on: CanvasItem, icon: String, at: Vector2, size: float, over := false, edge := 0.0) -> void:
	if over:
		size *= 1.14
	Type.draw(on, icon, at - Vector2(0, size * 0.5), size, Look.HOT if over else Look.PAPER, Type.MID, edge, Look.INK)


# The key or gamepad button that presses something. "at" is its middle. Keys are dark boxes and a gamepad's
# buttons are light and round, so it takes no reading to find your own.
static func cap(on: CanvasItem, key: Cap, at: Vector2, size := HINT) -> void:
	var box := Vector2(cap_width(key, size), _cap_height(size))
	match key.art:
		&"stick":
			_stick(on, key, at, box.y)
		&"mouse":
			_mouse(on, key, at, box.y)
		&"plus":
			var plus := PLUS * _bigger(size)
			Type.draw(on, "+", at - Vector2(0, plus * 0.5), plus, Look.CLOUD_SHADE, Type.MID)
		&"cluster":
			var k := _bigger(size)
			for i: int in key.parts.size():
				_plate(on, key.parts[i], at + NEST[i] * NEXT_KEY * k, Vector2.ONE * SMALL_KEY * k, SMALL_TYPE * k)
		_ when key.pad and ARMS.has(key.label):
			_cross(on, key, at, box.y * 0.5 * CROSS)
		_:
			_plate(on, key, at, box, size)


static func _plate(on: CanvasItem, key: Cap, at: Vector2, box: Vector2, size: float) -> void:
	var ring := outline(Rect2(at - box * 0.5, box), key.pad)
	_heat(on, ring, key.heat, size)
	if key.pad:
		Pen.fill(on, ring, [Look.INK], 2.0)
		Pen.fill(on, ring, [Look.CLOUD_SHADE.lerp(Look.HOT, key.heat)])
		if key.held > 0.0:
			_part(on, ring, Rect2(at - box * 0.5, Vector2(box.x * minf(key.held, 1.0), box.y)), Look.GOLD[1])
	else:
		Pen.fill(on, ring, [Color(Look.INK, 0.8).lerp(Look.HOT, key.heat)])
		Pen.frame(on, ring, Color(Look.CLOUD_SHADE, 0.75).lerp(Look.HOT, key.heat), 1.5)
	var ink := Look.INK if key.pad or turned(key.heat) else Look.CLOUD_SHADE
	Type.draw(on, key.label, at - Vector2(0, size * 0.5), size, ink, Type.MID)


# The glow round something that is being pressed.
static func _heat(on: CanvasItem, ring: PackedVector2Array, heat: float, size: float) -> void:
	if heat > 0.0:
		Pen.glow(on, ring, Color(Look.GLOW, 0.9 * heat), size * 0.9)


static func outline(box: Rect2, pad: bool) -> PackedVector2Array:
	return Pen.pill(box) if pad else Pen.chip(box, box.size.y * 0.19)


# A gamepad's cross, with an arrow on each arm to press. It reaches past the arm, so nobody has to look twice.
static func _cross(on: CanvasItem, key: Cap, at: Vector2, reach: float) -> void:
	var half := reach * 0.36
	var pressed := key.ways
	if not pressed:
		pressed = [ARMS[key.label]]
	var ring := PackedVector2Array()
	for quarter: int in 4:
		for corner: Vector2 in [Vector2(-half, -reach), Vector2(half, -reach), Vector2(half, -half)]:
			ring.append(at + corner.rotated(quarter * PI * 0.5))
	_heat(on, ring, key.heat, reach)
	Pen.fill(on, ring, [Look.INK], 2.0)
	Pen.fill(on, ring, [SOCKET])
	for rim: bool in [true, false]:
		for way: Vector2 in pressed:
			var arrow := PackedVector2Array()
			for corner: Vector2 in ARROW:
				arrow.append(at + (corner * Vector2(half, reach)).rotated(Vector2.UP.angle_to(way)))
			Pen.fill(on, arrow, [Look.INK if rim else _pushed(key, way)], 2.0 if rim else 0.0)


# A gamepad's stick from above, with its letter on it and arrows for the ways to push it.
static func _stick(on: CanvasItem, key: Cap, at: Vector2, tall: float) -> void:
	var well := _round(at, tall * 0.42)
	_heat(on, well, key.heat, tall * 0.5)
	Pen.fill(on, well, [Look.INK], 2.0)
	Pen.fill(on, well, [SOCKET])
	var knob := at + key.lean * tall * 0.13 * key.heat
	Pen.fill(on, _round(knob, tall * 0.3), [Look.CLOUD_SHADE.lerp(Look.HOT, key.heat)])
	Type.draw(on, key.label, knob - Vector2(0, tall * 0.19), tall * 0.38, Look.INK, Type.MID)
	_ways(on, key, at, Vector2.ONE * tall * 0.47, tall)


# A mouse from above: the button to press is golden, or arrows show that it's moved.
static func _mouse(on: CanvasItem, key: Cap, at: Vector2, tall: float) -> void:
	var half := Vector2(0.21, 0.31) * tall if key.ways else Vector2(0.41, 0.49) * tall
	var box := Rect2(at - half, half * 2.0)
	var ring := Pen.chip(box, half.x * 0.62)
	_heat(on, ring, key.heat, tall * 0.5)
	Pen.fill(on, ring, [Color(Look.INK, 0.8)])
	if key.button:
		var side := box
		side.size = Vector2(half.x, half.y)
		if key.button > 0:
			side.position.x = at.x
		_part(on, ring, side, Look.GOLD[1])
	var ink := Look.CLOUD_SHADE.lerp(Look.HOT, key.heat)
	Pen.frame(on, ring, ink, 2.0)
	var under := box.position.y + half.y
	on.draw_line(Vector2(box.position.x, under), Vector2(box.end.x, under), ink, 2.0)
	on.draw_line(Vector2(at.x, box.position.y), Vector2(at.x, under), ink, 2.0)
	_ways(on, key, at, half + Vector2.ONE * tall * 0.1, tall)


# Fills what is inside this box.
static func _part(on: CanvasItem, ring: PackedVector2Array, box: Rect2, color: Color) -> void:
	var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	for part: PackedVector2Array in Geometry2D.intersect_polygons(ring, corners):
		Pen.fill(on, part, [color])


# An arrow for each way something is pushed, this far from its middle.
static func _ways(on: CanvasItem, key: Cap, at: Vector2, off: Vector2, tall: float) -> void:
	for way: Vector2 in key.ways:
		var root := at + way * off
		var wide := way.orthogonal() * tall * 0.24
		Pen.fill(on, PackedVector2Array([root + way * tall * 0.26, root + wide, root - wide]), [_pushed(key, way)])


# The ways it isn't pushed right now step back.
static func _pushed(key: Cap, way: Vector2) -> Color:
	if key.lean and key.lean.dot(way) < 0.1:
		return Color(Look.CLOUD, 1.0 - 0.65 * key.heat)
	return Look.CLOUD.lerp(Look.HOT, key.heat)


static func _round(at: Vector2, reach: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in 14:
		ring.append(at + Vector2.UP.rotated(TAU * i / 14.0) * reach)
	return ring


# How much bigger than usual four keys in one and a plus are among caps of this size.
static func _bigger(size: float) -> float:
	return maxf(1.0, size / 20.0)


static func _cap_height(size: float) -> float:
	return roundf(size * 1.5 + 4.5)


static func cap_width(key: Cap, size: float) -> float:
	var tall := _cap_height(size)
	var level := key.ways.any(func(way: Vector2) -> bool: return way.x != 0.0)
	match key.art:
		&"stick": return tall * (1.5 if level else 0.84)
		&"mouse": return tall * (1.16 if level else 0.84)
		&"cluster": return (NEXT_KEY * 2.0 + SMALL_KEY) * _bigger(size)
		&"plus": return PLUS * 0.72 * _bigger(size)
	if key.pad and key.label.length() == 1:
		return tall * (CROSS if ARMS.has(key.label) else 1.0)
	return maxf(Type.width(key.label, size) + size + 3.0, tall + 1.0)
