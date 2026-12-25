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

# Buttons keep their places from page to page, and the caps under them start on one row.
const MAIN := Rect2(475, 562, 330, 86)
const OTHER := Rect2(832, 576, 178, 58)
const BACK := Rect2(20, 10, 64, 80)
const GEAR := Rect2(292, 574, 70, 112)
const HELP := Rect2(374, 574, 76, 112)
const SOUND := Rect2(1174, 12, 48, 80)
const FULL := Rect2(1222, 12, 52, 80)
const CAPS := 660.0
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
# "at" is the middle of their top edge.
static func caps(on: CanvasItem, key: Key, button: String, at: Vector2) -> void:
	var known := Bindings.key_name(key)
	var labels: Array[String] = [SHORT.get(known, known)]
	if pads and button:
		labels.append(button)
	var x := at.x + APART * 0.5
	for label: String in labels:
		x -= (_cap_width(label) + APART) * 0.5
	for label: String in labels:
		var wide := _cap_width(label)
		cap(on, label, Vector2(x + wide * 0.5, at.y))
		x += wide + APART


# How strongly the lit button glows.
static func warmth(time: float, still: bool) -> float:
	return 1.0 if still else 0.9 + 0.25 * sin(time * 3.2)


# The buttons every page has.
static func common(on: CanvasItem, over: Key) -> void:
	_small(on, Icon.GEAR, GEAR, 605, 40, "LB", KEY_O, over)
	_small(on, Icon.PAD, HELP, 605, 40, Icon.DOWN, KEY_H, over)
	_small(on, Icon.MUTE if AudioServer.is_bus_mute(0) else Icon.SOUND, SOUND, 34, 22, "", KEY_M, over)
	_small(on, Icon.EXPAND, FULL, 34, 22, "", KEY_F11, over)


static func _small(on: CanvasItem, icon: String, box: Rect2, middle: float, size: float, button: String, key: Key, over: Key) -> void:
	var x := box.get_center().x
	badge(on, icon, Vector2(x, middle), size, over == key)
	caps(on, key, button, Vector2(x, CAPS if middle > 360 else middle + 31))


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


# The key or gamepad button that presses something. "at" is the middle of its top edge.
static func cap(on: CanvasItem, key: String, at: Vector2) -> void:
	var wide := _cap_width(key)
	var ring := Pen.chip(Rect2(at.x - wide * 0.5, at.y, wide, 21), 6.5 if key in ROUND else 4.0)
	Pen.fill(on, ring, [Color(Look.INK, 0.8)])
	Pen.frame(on, ring, Color(Look.CLOUD_SHADE, 0.75), 1.5)
	Type.draw(on, key, Vector2(at.x, at.y + 5), 11, Look.CLOUD_SHADE, Type.MID)


static func _cap_width(key: String) -> float:
	return maxf(Type.width(key, 11) + 14, 22)
