extends RefCounted
## What lies flat over a row of carved blocks: the page where the mode is picked, and the one where
## modifiers are switched on and off.

const Controls = preload("res://game/controls.gd")
const Hud = preload("res://game/hud.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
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


# "risen" says how far a block has come out of the ledge. Its name appears with it.
static func draw(on: Hud, risen: Callable) -> void:
	var worlds := on.page == Controls.Page.MODIFIERS
	var chosen: int = on.modifier if worlds else int(on.mode)
	var table := buttons(on.page)
	var over := Menu.find(table, on.controls.pointer)
	_headline(on, worlds, chosen)
	for i: int in _count(on.page):
		_name(on, i, i == chosen, risen.call(i))
	_arrow(on, Icon.BACK, "<", table[KEY_A], KEY_A, over)
	_arrow(on, Icon.NEXT, ">", table[KEY_D], KEY_D, over)
	Menu.plate(on, "FIGHT!" if worlds else "NEXT " + Icon.PLAY, Menu.MAIN, 42, true, over == KEY_ENTER, Menu.warmth(on.time, on.options.still))
	Menu.cap(on, Menu.prompt("START" if worlds else "A", KEY_ENTER), Vector2(Menu.MAIN.get_center().x, Menu.CAPS))
	if worlds:
		var lit := on.options.worlds & (1 << chosen) != 0
		Menu.plate(on, "TURN OFF" if lit else "TURN ON", Menu.OTHER, 21, false, over == KEY_SPACE)
		Menu.cap(on, Menu.prompt("A", KEY_SPACE), Vector2(Menu.OTHER.get_center().x, Menu.CAPS))
	Menu.common(on, over)
	Menu.badge(on, Icon.BACK, Vector2(Menu.BACK.get_center().x, 38), 26, over == KEY_ESCAPE)
	Menu.cap(on, Menu.prompt("B", KEY_ESCAPE), Vector2(Menu.BACK.get_center().x, 62))
	if on.notice:
		Menu.note(on, on.notice, 529)


# What the chosen one means. Modifiers come out of the gong, so its sign goes in front of them.
static func _headline(on: Hud, worlds: bool, chosen: int) -> void:
	var line: String = EFFECTS.get(chosen + 1, Rules.WORLD_HINTS[chosen + 1].trim_suffix(".")) if worlds else GOALS[chosen]
	var wide := Type.width(line, 30)
	var x := 640.0 + (26.0 if worlds else 0.0)
	Type.draw(on, line, Vector2(x, 32), 30, Look.PAPER, Type.MID, 4.0, Look.INK)
	if worlds:
		Type.draw(on, Icon.GONG, Vector2(x - wide * 0.5 - 38, 27), 40, Look.GOLD[1], Type.MID, 4.0, Look.INK)


static func _arrow(on: Hud, icon: String, letter: String, box: Rect2, key: Key, over: Key) -> void:
	var x := box.get_center().x
	Menu.badge(on, letter, Vector2(x, ARROWS), 34, over == key)
	Menu.cap(on, Menu.prompt(icon, key), Vector2(x, ARROWS + 25))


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
