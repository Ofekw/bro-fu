extends RefCounted
## The parts every menu page is made of. The lit choice is a slab with the shape and the glow of
## the shot in the title.

const Bindings = preload("res://game/bindings.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Type = preload("res://game/ui/type.gd")

# Buttons a gamepad marks with one letter in a circle.
const ROUND := ["A", "B", "X", "Y"]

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


# Which of a page's buttons is at a point, as the key that presses it.
static func find(buttons: Dictionary, point: Vector2) -> Key:
	for key: Key in buttons:
		if buttons[key].has_point(point):
			return key
	return KEY_NONE


# What presses something: its key and, once a gamepad is around, the gamepad's button for it.
static func presses(key: Key, button: String) -> Array[String]:
	var known := Bindings.key_name(key)
	var labels: Array[String] = [SHORT.get(known, known)]
	if pads and button:
		labels.append(button)
	return labels


static func caps(on: CanvasItem, key: Key, button: String, at: Vector2, size := HINT) -> void:
	keys(on, presses(key, button), at, size)


# A row of caps. "at" is its middle.
static func keys(on: CanvasItem, labels: Array[String], at: Vector2, size := HINT) -> void:
	var x := at.x - span(labels, size) * 0.5
	for label: String in labels:
		var wide := cap_width(label, size)
		cap(on, label, Vector2(x + wide * 0.5, at.y), size)
		x += wide + APART


# How wide a row of caps is.
static func span(labels: Array[String], size := HINT) -> float:
	var wide := -APART
	for label: String in labels:
		wide += cap_width(label, size) + APART
	return wide


# How strongly the lit button glows.
static func warmth(time: float, still: bool) -> float:
	return 1.0 if still else 0.9 + 0.25 * sin(time * 3.2)


# The buttons every page has.
static func common(on: CanvasItem, over: Key) -> void:
	_small(on, Icon.GEAR, GEAR, 605, 40, "LB", KEY_O, over)
	_small(on, Icon.PAD, HELP, 605, 40, Icon.DOWN, KEY_H, over)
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


# The way back to the page before.
static func back(on: CanvasItem, over: Key, button := "B") -> void:
	var x := BACK.get_center().x
	var labels := presses(KEY_ESCAPE, button)
	badge(on, Icon.BACK, Vector2(x, 38), 26, over == KEY_ESCAPE)
	keys(on, labels, Vector2(maxf(x, span(labels) * 0.5 + 10.0), 74))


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


# An icon that is a button on its own. "at" is its middle.
static func badge(on: CanvasItem, icon: String, at: Vector2, size: float, over := false) -> void:
	if over:
		size *= 1.14
	Type.draw(on, icon, at - Vector2(0, size * 0.5), size, Look.HOT if over else Look.PAPER, Type.MID)


# The key or gamepad button that presses something. "at" is its middle.
static func cap(on: CanvasItem, key: String, at: Vector2, size := HINT) -> void:
	var box := Vector2(cap_width(key, size), _cap_height(size))
	var ring := Pen.chip(Rect2(at - box * 0.5, box), box.y * (0.31 if key in ROUND else 0.19))
	Pen.fill(on, ring, [Color(Look.INK, 0.8)])
	Pen.frame(on, ring, Color(Look.CLOUD_SHADE, 0.75), 1.5)
	Type.draw(on, key, at - Vector2(0, size * 0.5), size, Look.CLOUD_SHADE, Type.MID)


static func _cap_height(size: float) -> float:
	return roundf(size * 1.5 + 4.5)


static func cap_width(key: String, size: float) -> float:
	return maxf(Type.width(key, size) + size + 3.0, _cap_height(size) + 1.0)
