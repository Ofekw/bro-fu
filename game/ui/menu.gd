extends RefCounted
## The parts every menu page is made of. The lit choice is a slab with the shape and the glow of
## the shot in the title.

const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Pen = preload("res://game/ui/pen.gd")
const Type = preload("res://game/ui/type.gd")

# Buttons a gamepad marks with one letter in a circle.
const ROUND := ["A", "B", "X", "Y"]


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
	if not key:
		return
	var wide := maxf(Type.width(key, 11) + 14, 22)
	var ring := Pen.chip(Rect2(at.x - wide * 0.5, at.y, wide, 21), 6.5 if key in ROUND else 4.0)
	Pen.fill(on, ring, [Color(Look.INK, 0.8)])
	Pen.frame(on, ring, Color(Look.CLOUD_SHADE, 0.75), 1.5)
	Type.draw(on, key, Vector2(at.x, at.y + 5), 11, Look.CLOUD_SHADE, Type.MID)
