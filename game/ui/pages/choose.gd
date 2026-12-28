extends RefCounted
## What lies flat over the row of carved blocks on the page where the game is picked.

const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Row = preload("res://game/ui/row.gd")
const Rules = preload("res://game/rules.gd")
const Settings = preload("res://game/settings.gd")
const Type = preload("res://game/ui/type.gd")
const Ui = preload("res://game/ui/ui.gd")

# How far the arrows stand from the last block's edge.
const ARROW := 56.0
# The fighter says what the choice means. How big the words are, how long a line may get, and how
# far from the fighter's middle and above the block the bubble starts.
const WORDS := 21.0
const LINE := 230.0
const ASIDE := 92.0
const ABOVE := 128.0


# How many games there are to pick from, one a block.
static func _count() -> int:
	return Rules.modes().size()


# The page's buttons, by the key that presses each.
static func buttons() -> Dictionary:
	var reach: float = Row.BLOCK.x * 0.5 + ARROW
	return {
		KEY_ENTER: Menu.MAIN, KEY_ESCAPE: Menu.BACK, KEY_O: Menu.GEAR, KEY_H: Menu.HELP,
		KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
		KEY_A: Rect2(Row.middle(0, _count()) - reach - 28, Menu.ARROWS - 26, 56, 76),
		KEY_D: Rect2(Row.middle(_count() - 1, _count()) + reach - 28, Menu.ARROWS - 26, 56, 76),
	}


# Which block is at a point, or -1.
static func pick(point: Vector2) -> int:
	for i: int in _count():
		if Row.box(i, _count()).has_point(point):
			return i
	return -1


static func draw(on: Ui, row: Row) -> void:
	var chosen := Rules.modes().find(on.mode)
	var table := buttons()
	var over := Menu.find(table, on.controls.pointer)
	Menu.title(on, "PICK A GAME")
	for i: int in row.blocks.size():
		_name(on, i, i == chosen, row.blocks[i].risen)
	_say(on, chosen, row.blocks[chosen].lift)
	Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
	Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	Menu.plate(on, "NEXT " + Icon.PLAY, Menu.MAIN, 42, true, over == KEY_ENTER, Menu.warmth(on.time, on.options.still))
	Menu.caps(on, KEY_ENTER, "A", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.MAIN_KEY)
	Menu.common(on, over)
	Menu.back(on, over)
	if on.notice:
		Menu.note(on, on.notice, 529)


# What a game is about, on one line or two.
static func meaning(chosen: int) -> PackedStringArray:
	return Menu.wrap(Settings.GOALS[Rules.modes()[chosen]], WORDS, LINE)


# The bubble those words are in. It opens towards the middle of the screen.
static func bubble(chosen: int) -> Rect2:
	var lines := meaning(chosen)
	var size := Vector2(Menu.widest(lines, WORDS) + 46.0, lines.size() * (WORDS + 8.0) + 18.0)
	var x := Row.middle(chosen, _count())
	var left := x - ASIDE - size.x if chosen * 2 >= _count() else x + ASIDE
	return Rect2(Vector2(left, Row.FOOT - Row.BLOCK.y - ABOVE - size.y * 0.5), size)


# The bubble comes with the block, from 0 to 1.
static func _say(on: Ui, chosen: int, lift: float) -> void:
	var seen := smoothstep(0.6, 1.0, lift)
	if seen <= 0.0:
		return
	var box := bubble(chosen)
	var x := Row.middle(chosen, _count())
	var side := signf(box.get_center().x - x)
	# Its tip points at the fighter.
	var near := box.position.x + 8.0 if side > 0.0 else box.end.x - 8.0
	var tip := PackedVector2Array([Vector2(near, box.end.y - 24), Vector2(near - side * 26.0, box.end.y + 6), Vector2(near + side * 26.0, box.end.y - 6)])
	if side > 0.0:
		tip.reverse()
	Menu.speech(on, meaning(chosen), box, tip, WORDS, seen)


# The name under a block. The chosen one's is lit.
static func _name(on: Ui, i: int, chosen: bool, risen: float) -> void:
	const SIZE := 15.0
	var seen := smoothstep(0.4, 1.0, risen)
	if seen <= 0.0:
		return
	var label := on.options.mode_name(Rules.modes()[i])
	var x := Row.middle(i, _count())
	var top := 494.0 + 8.0 * (1.0 - seen)
	var wide := Type.width(label, SIZE) + 24.0
	var ring := Pen.slab(Rect2(x - wide * 0.5, top, wide, 30))
	if chosen:
		Pen.glow(on, ring, Color(Look.GLOW, 0.5 * seen), 14)
	Pen.fill(on, ring, [Color(Look.CLOUD, seen) if chosen else Color(Look.INK, 0.92 * seen)])
	if not chosen and Row.box(i, _count()).has_point(on.controls.pointer):
		Pen.frame(on, ring, Color(Look.HOT, seen), 2.0)
	Type.draw(on, label, Vector2(x, top + 15 - SIZE * 0.5), SIZE, Color(Look.INK if chosen else Look.PAPER, seen), Type.MID)
