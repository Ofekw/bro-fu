extends RefCounted
## The small buttons at the seats: how each player leaves, and how somebody new gets in. And whose turn it is to
## press something.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Type = preload("res://game/ui/type.gd")

# How tall they are at least, how much taller than what they say, and how big a word on one is.
const TALL := 35.0
const RIMS := 16.0
const WORD := 17.0
# On the one to leave: how big the door and the cap are.
const DOOR := 24.0
const KNOB := 16.0
# How big a stone beside a cap is, how much room it takes, and the gap between two caps with stones.
const MARK := 13.0
const STEP := 32.0
const GROUPS := 26.0


class Chip extends RefCounted:
	var id: int
	var slot: int
	var key: Key
	var label: String
	var size: float
	var caps: Array[Menu.Cap]
	var press: float
	var box: Rect2


# A button for the seat "id" at a place in its row. "at" is the middle of its upper edge. Without a cap it only
# says what's possible there. "press" is how big the caps are.
static func chip(id: int, slot: int, at: Vector2, key: Key, label: String, size: float, caps: Array[Menu.Cap], press := Menu.PROMPT) -> Chip:
	var made := Chip.new()
	made.id = id
	made.slot = slot
	made.key = key
	made.label = label
	made.size = size
	made.caps = caps
	made.press = press
	var wide := Type.width(label, size) + 24.0 + (Menu.span(caps, press) + 10.0 if caps else 0.0)
	made.box = Rect2(at.x - wide * 0.5, at.y, wide, maxf(TALL, size + RIMS))
	return made


# The one a person leaves with. It shows only what they play with themselves.
static func leave(id: int, slot: int, at: Vector2, source: int) -> Chip:
	var own: Array[Menu.Cap] = [Menu.Cap.new(Bindings.key_name(KEY_G)) if source == Controls.WASD else Menu.Cap.new("B", true)]
	return chip(id, slot, at, KEY_G, Icon.EXIT, DOOR, own, KNOB)


# Whether someone could join right now. A gamepad whose player left doesn't count.
static func waiting(controls: Controls) -> bool:
	return controls.seat_of(Controls.WASD) < 0 or controls.pads.any(func(pad: int) -> bool: return controls.seat_of(pad) < 0 and not controls.is_out(pad))


# A lit one is an invitation, and "warm" is how strongly it glows. The way out is always there, so it stays quiet.
static func draw(on: CanvasItem, button: Chip, near: bool, lit := false, warm := 1.0) -> void:
	var ring := Pen.slab(button.box)
	if lit:
		Pen.glow(on, ring, Color(Look.GLOW, 0.6 * warm), 20)
	var idle := button.caps.is_empty()
	Pen.fill(on, ring, [Look.CLOUD if lit else Color(Look.INK, 0.6 if idle or button.key == KEY_G else 0.92)])
	if near:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var middle := button.box.get_center().y
	Type.draw(on, button.label, Vector2(button.box.position.x + 12.0, middle - button.size * 0.5), button.size, Look.INK if lit else Look.LILAC if idle and not near else Look.PAPER)
	Menu.keys(on, button.caps, Vector2(button.box.end.x - 12.0 - Menu.span(button.caps, button.press) * 0.5, middle), button.press)


# What presses a button. In front of each cap stand the stones of everyone who can press it: only the player with
# the device "caller", or everyone who plays if that's EMPTY.
static func caps(on: CanvasItem, controls: Controls, key: Key, button: String, caller: int, at: Vector2, named := true, size := Menu.PROMPT) -> void:
	var row: Array[Menu.Cap] = []
	if caller == Controls.WASD or (caller < 0 and (Menu.keyboard or not Menu.pads)):
		row.append_array(Menu.presses(key, ""))
	if caller >= 0 or (caller == Controls.EMPTY and Menu.pads):
		row.append(Menu.Cap.new(button, true))
	var stones: Array[Array] = []
	var wide := -GROUPS
	for cap: Menu.Cap in row:
		var whose := controls.card_order().filter(func(id: int) -> bool:
			var source := controls.seats[id].source
			return named and (source >= 0 if cap.pad else source == Controls.WASD) and caller in [source, Controls.EMPTY])
		stones.append(whose)
		wide += _room(whose) + Menu.cap_width(cap, size) + GROUPS
	at.x -= wide * 0.5
	for i: int in row.size():
		for k: int in stones[i].size():
			Badge.draw(on, stones[i][k], at + Vector2(MARK + k * STEP, 0), MARK)
		at.x += _room(stones[i])
		var cap := Menu.cap_width(row[i], size)
		Menu.cap(on, row[i], at + Vector2(cap * 0.5, 0), size)
		at.x += cap + GROUPS


static func _room(stones: Array) -> float:
	return stones.size() * STEP + (4.0 if stones else 0.0)
