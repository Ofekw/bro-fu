extends RefCounted
## What lies flat over a row of carved blocks: the page where the mode is picked, and the one where
## modifiers are switched on and off.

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
const Type = preload("res://game/ui/type.gd")

const GOALS := [
	"BE THE LAST ONE ALIVE", "GET THE MOST KNOCKOUTS", "STAND ON THE GLOWING ROCK",
	"RUN THROUGH THE LIT GATE", "GRAB THE GOLD AND KEEP IT",
]
# What each modifier does. One without a line here falls back on the rules' own words.
const EFFECTS := {
	Rules.World.FLOAT: "JUMP HIGH, FALL SLOWLY", Rules.World.HEAVY: "EVERYONE FALLS FAST",
	Rules.World.FLIP: "EVERYONE FALLS UP", Rules.World.RUSH: "EVERYONE RUNS FASTER",
	Rules.World.SLOW: "SHOTS FLY AT HALF SPEED", Rules.World.SWING: "THE WHOLE CANYON TURNS",
}
# How far the arrows stand from the last block's edge, and the row they are on.
const ARROW := 56.0
const ARROWS := 396.0
# The fighter says what the choice means. How big the words are, how long a line may get, and how
# far from the fighter's middle and above the block the bubble starts.
const WORDS := 21.0
const LINE := 230.0
const ASIDE := 92.0
const ABOVE := 128.0


static func _layout(page: Controls.Page) -> Dictionary:
	return Row.WORLDS if page == Controls.Page.MODIFIERS else Row.MODES


static func _count(page: Controls.Page) -> int:
	return Rules.WORLD_NAMES.size() - 1 if page == Controls.Page.MODIFIERS else Series.Mode.size()


# The page's buttons, by the key that presses each.
static func buttons(page: Controls.Page) -> Dictionary:
	var layout := _layout(page)
	var count := _count(page)
	var reach: float = layout.block.x * 0.5 + ARROW
	var found := {
		KEY_ENTER: Menu.MAIN, KEY_ESCAPE: Menu.BACK, KEY_O: Menu.GEAR, KEY_H: Menu.HELP,
		KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
		KEY_A: Rect2(Row.middle(0, count, layout) - reach - 28, ARROWS - 26, 56, 76),
		KEY_D: Rect2(Row.middle(count - 1, count, layout) + reach - 28, ARROWS - 26, 56, 76),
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
	var chosen: int = on.modifier if worlds else int(on.mode)
	var table := buttons(on.page)
	var over := Menu.find(table, on.controls.pointer)
	_title(on, "TWISTS THAT CAN APPEAR" if worlds else "PICK A GAME", Icon.GONG if worlds else "")
	for i: int in row.blocks.size():
		_name(on, i, i == chosen, row.blocks[i].risen)
		if worlds:
			_tick(on, row.blocks[i], on.options.worlds & (1 << i) != 0)
	_say(on, chosen, row.blocks[chosen].lift)
	_arrow(on, Icon.BACK, "<", table[KEY_A], KEY_A, over)
	_arrow(on, Icon.NEXT, ">", table[KEY_D], KEY_D, over)
	Menu.plate(on, "FIGHT!" if worlds else "NEXT " + Icon.PLAY, Menu.MAIN, 42, true, over == KEY_ENTER, Menu.warmth(on.time, on.options.still))
	Menu.caps(on, KEY_ENTER, "START" if worlds else "A", Vector2(Menu.MAIN.get_center().x, Menu.CAPS))
	if worlds:
		var lit := on.options.worlds & (1 << chosen) != 0
		Menu.plate(on, "TURN OFF" if lit else "TURN ON", Menu.OTHER, 21, false, over == KEY_SPACE)
		Menu.caps(on, KEY_SPACE, "A", Vector2(Menu.OTHER.get_center().x, Menu.CAPS))
	Menu.common(on, over)
	Menu.badge(on, Icon.BACK, Vector2(Menu.BACK.get_center().x, 38), 26, over == KEY_ESCAPE)
	Menu.caps(on, KEY_ESCAPE, "B", Vector2(Menu.BACK.get_center().x, 62))
	if on.notice:
		Menu.note(on, on.notice, 529)


# What the page is for. Modifiers come out of the gong, so its sign goes in front of them.
static func _title(on: Hud, line: String, icon: String) -> void:
	var x := 640.0 + (26.0 if icon else 0.0)
	Type.draw(on, line, Vector2(x, 32), 30, Look.PAPER, Type.MID, 4.0, Look.INK)
	if icon:
		Type.draw(on, icon, Vector2(x - Type.width(line, 30) * 0.5 - 38, 27), 40, Look.GOLD[1], Type.MID, 4.0, Look.INK)


# What a choice means, on one line or two.
static func meaning(page: Controls.Page, chosen: int) -> PackedStringArray:
	var line: String
	if page == Controls.Page.MODIFIERS:
		line = EFFECTS.get(chosen + 1, Rules.WORLD_HINTS[chosen + 1].trim_suffix("."))
	else:
		line = GOALS[chosen]
	if Type.width(line, WORDS) <= LINE:
		return [line]
	# It breaks where the longer half is shortest.
	var halves := PackedStringArray()
	var least := INF
	var at := line.find(" ")
	while at >= 0:
		var parts: PackedStringArray = [line.left(at), line.substr(at + 1)]
		var longest := maxf(Type.width(parts[0], WORDS), Type.width(parts[1], WORDS))
		if longest < least:
			least = longest
			halves = parts
		at = line.find(" ", at + 1)
	return halves


# The bubble those words are in. It opens towards the middle of the screen.
static func bubble(page: Controls.Page, chosen: int) -> Rect2:
	var lines := meaning(page, chosen)
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, Type.width(line, WORDS))
	var size := Vector2(wide + 46.0, lines.size() * (WORDS + 8.0) + 18.0)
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
	var ring := Pen.chip(box, 12.0)
	for shape: PackedVector2Array in [tip, ring]:
		Pen.fill(on, shape, [Color(Look.CLOUD, seen)], 3.0)
	for shape: PackedVector2Array in [tip, ring]:
		Pen.fill(on, shape, [Color(Look.INK, seen)])
	var lines := meaning(on.page, chosen)
	for i: int in lines.size():
		Type.draw(on, lines[i], Vector2(box.get_center().x, box.position.y + 13.0 + i * (WORDS + 8.0)), WORDS, Color(Look.PAPER, seen), Type.MID)


# Whether a modifier can turn up, on the corner of its sign.
static func _tick(on: Hud, block: Plinth, lit: bool) -> void:
	var seen := smoothstep(0.7, 1.0, block.risen)
	if seen <= 0.0:
		return
	var half := lerpf(16.0, 18.0, block.lift)
	var at := block.corner()
	var ring := Pen.chip(Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), half * 0.56)
	Pen.fill(on, ring, [Color(Look.INK, seen)], 3.0)
	Pen.fill(on, ring, [Color(Look.GOOD if lit else Look.PLUM, seen)])
	Type.draw(on, Icon.CHECK if lit else Icon.CROSS, at - Vector2(0, half * 0.62), half * 1.24, Color(Look.INK if lit else Look.LILAC, seen), Type.MID)


static func _arrow(on: Hud, icon: String, letter: String, box: Rect2, key: Key, over: Key) -> void:
	var x := box.get_center().x
	Menu.badge(on, letter, Vector2(x, ARROWS), 34, over == key)
	Menu.caps(on, key, icon, Vector2(x, ARROWS + 25))


# The name under a block. The chosen one's is lit, and one that is switched off is dim.
static func _name(on: Hud, i: int, chosen: bool, risen: float) -> void:
	var worlds := on.page == Controls.Page.MODIFIERS
	var layout := _layout(on.page)
	var count := _count(on.page)
	var seen := smoothstep(0.4, 1.0, risen)
	if seen <= 0.0:
		return
	var label: String = Rules.WORLD_NAMES[i + 1].trim_suffix(" WORLD") if worlds else Series.MODE_NAMES[i]
	var lit := on.options.worlds & (1 << i) != 0 if worlds else true
	if not worlds and i == Series.Mode.PAY and on.controls.lineup().size() == 2 and not on.gold_for_two:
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
