extends RefCounted
## What lies flat over a row of carved blocks: the page where the mode is picked, and the one where
## modifiers are switched on and off.

const Bindings = preload("res://game/bindings.gd")
const Controls = preload("res://game/controls.gd")
const Hud = preload("res://game/hud.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Plinth = preload("res://game/ui/plinth.gd")
const Row = preload("res://game/ui/row.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Settings = preload("res://game/settings.gd")
const Type = preload("res://game/ui/type.gd")

# How far the arrows stand from the last block's edge.
const ARROW := 56.0
# The fighter says what the choice means. How big the words are, how long a line may get, and how
# far from the fighter's middle and above the block the bubble starts.
const WORDS := 21.0
const LINE := 230.0
const ASIDE := 92.0
const ABOVE := 128.0


static func _layout(page: Controls.Page) -> Dictionary:
	return Row.WORLDS if page == Controls.Page.MODIFIERS else Row.MODES


# The games there are to pick from, one a block.
static func _games() -> Array[Rules.Mode]:
	return Rules.modes(Bindings.swords)


static func _count(page: Controls.Page) -> int:
	return Rules.WORLD_NAMES.size() - 1 if page == Controls.Page.MODIFIERS else _games().size()


# The page's buttons, by the key that presses each.
static func buttons(page: Controls.Page) -> Dictionary:
	var layout := _layout(page)
	var count := _count(page)
	var reach: float = layout.block.x * 0.5 + ARROW
	var found := {
		KEY_ENTER: Menu.MAIN, KEY_ESCAPE: Menu.BACK, KEY_O: Menu.GEAR, KEY_H: Menu.HELP,
		KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
		KEY_A: Rect2(Row.middle(0, count, layout) - reach - 28, Menu.ARROWS - 26, 56, 76),
		KEY_D: Rect2(Row.middle(count - 1, count, layout) + reach - 28, Menu.ARROWS - 26, 56, 76),
	}
	if page == Controls.Page.MODIFIERS:
		found[KEY_SPACE] = Menu.OTHER
	return found


# Which block is at a point, or -1.
static func pick(point: Vector2, page: Controls.Page) -> int:
	for i: int in _count(page):
		if Row.box(i, _count(page), _layout(page)).has_point(point):
			return i
	return -1


static func draw(on: Hud, row: Row) -> void:
	var worlds := on.page == Controls.Page.MODIFIERS
	var chosen: int = on.modifier if worlds else _games().find(on.mode)
	var table := buttons(on.page)
	var over := Menu.find(table, on.controls.pointer)
	# A twist is a prize, so the sign of what those come in goes in front.
	Menu.title(on, "TWISTS THAT CAN APPEAR" if worlds else "PICK A GAME", Icon.prize(on.options.pinata) if worlds else "")
	for i: int in row.blocks.size():
		_name(on, i, i == chosen, row.blocks[i].risen)
		if worlds:
			_tick(on, row.blocks[i], on.options.worlds & (1 << i) != 0)
	_say(on, chosen, row.blocks[chosen].lift)
	Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
	Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	Menu.plate(on, "FIGHT!" if worlds else "NEXT " + Icon.PLAY, Menu.MAIN, 42, true, over == KEY_ENTER, Menu.warmth(on.time, on.options.still))
	Menu.caps(on, KEY_ENTER, "START" if worlds else "A", Vector2(Menu.MAIN.get_center().x, Menu.CAPS), Menu.MAIN_KEY)
	if worlds:
		var lit := on.options.worlds & (1 << chosen) != 0
		Menu.plate(on, "TURN OFF" if lit else "TURN ON", Menu.OTHER, 21, false, over == KEY_SPACE)
		Menu.caps(on, KEY_SPACE, "A", Vector2(Menu.OTHER.get_center().x, Menu.CAPS), Menu.PROMPT)
	Menu.common(on, over)
	Menu.back(on, over)
	if on.notice:
		Menu.note(on, on.notice, 529)


# What a choice means, on one line or two.
static func meaning(page: Controls.Page, chosen: int) -> PackedStringArray:
	var words := Settings.twist_hint(chosen + 1) if page == Controls.Page.MODIFIERS else Settings.goal(_games()[chosen], Bindings.swords)
	return Menu.wrap(words, WORDS, LINE)


# The bubble those words are in. It opens towards the middle of the screen.
static func bubble(page: Controls.Page, chosen: int) -> Rect2:
	var lines := meaning(page, chosen)
	var size := Vector2(Menu.widest(lines, WORDS) + 46.0, lines.size() * (WORDS + 8.0) + 18.0)
	var layout := _layout(page)
	var count := _count(page)
	var x := Row.middle(chosen, count, layout)
	var left := x - ASIDE - size.x if chosen * 2 >= count else x + ASIDE
	return Rect2(Vector2(left, Row.FOOT - layout.block.y - ABOVE - size.y * 0.5), size)


# The bubble comes with the block, from 0 to 1.
static func _say(on: Hud, chosen: int, lift: float) -> void:
	var seen := smoothstep(0.6, 1.0, lift)
	if seen <= 0.0:
		return
	var box := bubble(on.page, chosen)
	var layout := _layout(on.page)
	var x := Row.middle(chosen, _count(on.page), layout)
	var side := signf(box.get_center().x - x)
	# Its tip points at the fighter.
	var near := box.position.x + 8.0 if side > 0.0 else box.end.x - 8.0
	var tip := PackedVector2Array([Vector2(near, box.end.y - 24), Vector2(near - side * 26.0, box.end.y + 6), Vector2(near + side * 26.0, box.end.y - 6)])
	if side > 0.0:
		tip.reverse()
	Menu.speech(on, meaning(on.page, chosen), box, tip, WORDS, seen)


# Whether a modifier can turn up, on the corner of its sign.
static func _tick(on: Hud, block: Plinth, lit: bool) -> void:
	var seen := smoothstep(0.7, 1.0, block.risen)
	if seen > 0.0:
		Menu.tick(on, lit, block.corner(), lerpf(16.0, 18.0, block.lift), seen)


# The name under a block. The chosen one's is lit, and one that is switched off is dim.
static func _name(on: Hud, i: int, chosen: bool, risen: float) -> void:
	var worlds := on.page == Controls.Page.MODIFIERS
	var layout := _layout(on.page)
	var count := _count(on.page)
	var seen := smoothstep(0.4, 1.0, risen)
	if seen <= 0.0:
		return
	var label: String = Rules.WORLD_NAMES[i + 1].trim_suffix(" WORLD") if worlds else on.options.mode_name(_games()[i])
	var lit := on.options.worlds & (1 << i) != 0 if worlds else true
	if not worlds and _games()[i] == Series.Mode.PAY and on.controls.lineup().size() == 2 and not on.gold_for_two:
		label = Icon.LOCK + " 3+ PLAYERS"
		lit = false
	var size := 12.0 if worlds else 15.0
	var x := Row.middle(i, count, layout)
	var top := 494.0 + 8.0 * (1.0 - seen)
	var wide := Type.width(label, size) + 24.0
	var ring := Pen.slab(Rect2(x - wide * 0.5, top, wide, 30))
	if chosen:
		Pen.glow(on, ring, Color(Look.GLOW, 0.5 * seen), 14)
	Pen.fill(on, ring, [Color(Look.CLOUD, seen) if chosen else Color(Look.INK, 0.92 * seen)])
	if not chosen and Row.box(i, count, layout).has_point(on.controls.pointer):
		Pen.frame(on, ring, Color(Look.HOT, seen), 2.0)
	var ink := Look.INK if chosen else Look.PAPER if lit else Color(Look.PAPER, 0.55)
	ink.a *= seen
	Type.draw(on, label, Vector2(x, top + 15 - size * 0.5), size, ink, Type.MID)
