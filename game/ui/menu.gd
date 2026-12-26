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
# How big the letters on the caps are: for the buttons at the bottom, and for the rest.
const PROMPT := 17.0
const HINT := 15.0
# What the caps call keys with long names, and how far apart two of them stand.
const SHORT := {"ESCAPE": "ESC"}
const APART := 5.0

# Whether a gamepad is around. The interface keeps this up to date.
static var pads := false


# A key, or a gamepad's button.
class Cap extends RefCounted:
	var label: String
	var pad: bool

	func _init(text: String, on_pad := false) -> void:
		label = text
		pad = on_pad


# Which of a page's buttons is at a point, as the key that presses it.
static func find(buttons: Dictionary, point: Vector2) -> Key:
	for key: Key in buttons:
		if buttons[key].has_point(point):
			return key
	return KEY_NONE


# What presses something: its key and, once a gamepad is around, the gamepad's button for it.
static func presses(key: Key, button: String) -> Array[Cap]:
	var known := Bindings.key_name(key)
	var row: Array[Cap] = [Cap.new(SHORT.get(known, known))]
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


# How strongly the lit button glows.
static func warmth(time: float, still: bool) -> float:
	return 1.0 if still else 0.9 + 0.25 * sin(time * 3.2)


# The buttons every page has. "help" is what a gamepad presses for the controls guide.
static func common(on: CanvasItem, over: Key, help := Icon.DOWN) -> void:
	_small(on, Icon.GEAR, GEAR, 605, 40, "LB", KEY_O, over)
	_small(on, Icon.PAD, HELP, 605, 40, help, KEY_H, over)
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
	else:
		caps(on, key, button, Vector2(x, middle + 42))


# What a page is for, with an icon in front of it if it has one.
static func title(on: CanvasItem, line: String, icon := "") -> void:
	var x := 640.0 + (26.0 if icon else 0.0)
	Type.draw(on, line, Vector2(x, 32), 30, Look.PAPER, Type.MID, 4.0, Look.INK)
	if icon:
		Type.draw(on, icon, Vector2(x - Type.width(line, 30) * 0.5 - 38, 27), 40, Look.GOLD[1], Type.MID, 4.0, Look.INK)


# One of the two arrows at the edges of the screen.
static func arrow(on: CanvasItem, letter: String, button: String, box: Rect2, key: Key, over: Key) -> void:
	var at := box.position + Vector2(28, 26)
	badge(on, letter, at, 34, over == key)
	caps(on, key, button, at + Vector2(0, 37))


# The way back to the page before. "stacked" puts a gamepad's button below the key, for a page that has
# something right beside them.
static func back(on: CanvasItem, over: Key, button := "B", stacked := false) -> void:
	var x := BACK.get_center().x
	var row := presses(KEY_ESCAPE, button)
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
static func badge(on: CanvasItem, icon: String, at: Vector2, size: float, over := false) -> void:
	if over:
		size *= 1.14
	Type.draw(on, icon, at - Vector2(0, size * 0.5), size, Look.HOT if over else Look.PAPER, Type.MID)


# The key or gamepad button that presses something. "at" is its middle. Keys are dark boxes and a gamepad's
# buttons are light and round, so it takes no reading to find your own.
static func cap(on: CanvasItem, key: Cap, at: Vector2, size := HINT) -> void:
	var box := Vector2(cap_width(key, size), _cap_height(size))
	if key.pad and ARMS.has(key.label):
		_cross(on, at, box.y * 0.5, ARMS[key.label])
		return
	var ring := outline(Rect2(at - box * 0.5, box), key.pad)
	if key.pad:
		Pen.fill(on, ring, [Look.INK], 2.0)
		Pen.fill(on, ring, [Look.CLOUD_SHADE])
	else:
		Pen.fill(on, ring, [Color(Look.INK, 0.8)])
		Pen.frame(on, ring, Color(Look.CLOUD_SHADE, 0.75), 1.5)
	Type.draw(on, key.label, at - Vector2(0, size * 0.5), size, Look.INK if key.pad else Look.CLOUD_SHADE, Type.MID)


static func outline(box: Rect2, pad: bool) -> PackedVector2Array:
	return Pen.pill(box) if pad else Pen.chip(box, box.size.y * 0.19)


# A gamepad's cross with one of its arms pressed.
static func _cross(on: CanvasItem, at: Vector2, reach: float, way: Vector2) -> void:
	var half := reach * 0.36
	var ring := PackedVector2Array()
	for quarter: int in 4:
		for corner: Vector2 in [Vector2(-half, -reach), Vector2(half, -reach), Vector2(half, -half)]:
			ring.append(at + corner.rotated(quarter * PI * 0.5))
	Pen.fill(on, ring, [Look.INK], 2.0)
	Pen.fill(on, ring, [Look.INK.lerp(Look.CLOUD_SHADE, 0.42)])
	var arm := PackedVector2Array()
	for corner: Vector2 in [Vector2(-half, -reach), Vector2(half, -reach), Vector2(half, -half), Vector2(-half, -half)]:
		arm.append(at + corner.rotated(Vector2.UP.angle_to(way)))
	Pen.fill(on, arm, [Look.CLOUD])


static func _cap_height(size: float) -> float:
	return roundf(size * 1.5 + 4.5)


static func cap_width(key: Cap, size: float) -> float:
	var tall := _cap_height(size)
	if key.pad and key.label.length() == 1:
		return tall
	return maxf(Type.width(key.label, size) + size + 3.0, tall + 1.0)
