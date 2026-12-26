extends RefCounted
## The small buttons at the seats: how each player leaves, and how somebody new gets in.

const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Type = preload("res://game/ui/type.gd")

# How tall they are, and how big a word and a picture on one.
const TALL := 35.0
const WORD := 17.0
const PICTURE := 22.0


class Chip extends RefCounted:
	var id: int
	var slot: int
	var key: Key
	var label: String
	var size: float
	var caps: Array[Menu.Cap]
	var box: Rect2


# A button for the seat "id" at a place in its row. "at" is the middle of its upper edge. Without a cap it only
# says what's possible there.
static func chip(id: int, slot: int, at: Vector2, key: Key, label: String, size: float, caps: Array[Menu.Cap]) -> Chip:
	var made := Chip.new()
	made.id = id
	made.slot = slot
	made.key = key
	made.label = label
	made.size = size
	made.caps = caps
	var wide := Type.width(label, size) + 24.0 + (Menu.span(caps, Menu.PROMPT) + 10.0 if caps else 0.0)
	made.box = Rect2(at.x - wide * 0.5, at.y, wide, TALL)
	return made


# The one a person leaves with. It shows only what they play with themselves.
static func leave(id: int, slot: int, at: Vector2, source: int) -> Chip:
	var own: Array[Menu.Cap] = [Menu.Cap.new(Bindings.key_name(KEY_G)) if source == Controls.WASD else Menu.Cap.new("B", true)]
	return chip(id, slot, at, KEY_G, "LEAVE", WORD, own)


# Whether someone could join right now.
static func waiting(controls: Controls) -> bool:
	return controls.seat_of(Controls.WASD) < 0 or Input.get_connected_joypads().any(func(pad: int) -> bool: return controls.seat_of(pad) < 0)


# A lit one is an invitation, and "warm" is how strongly it glows.
static func draw(on: CanvasItem, button: Chip, near: bool, lit := false, warm := 1.0) -> void:
	var ring := Pen.slab(button.box)
	if lit:
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * warm), 20)
	var idle := button.caps.is_empty()
	Pen.fill(on, ring, [Look.CLOUD if lit else Color(Look.INK, 0.6 if idle else 0.92)])
	if near:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var middle := button.box.get_center().y
	Type.draw(on, button.label, Vector2(button.box.position.x + 12.0, middle - button.size * 0.5), button.size, Look.INK if lit else Look.LILAC if idle and not near else Look.PAPER)
	Menu.keys(on, button.caps, Vector2(button.box.end.x - 12.0 - Menu.span(button.caps, Menu.PROMPT) * 0.5, middle), Menu.PROMPT)
