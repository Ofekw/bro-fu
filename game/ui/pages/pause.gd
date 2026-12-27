extends RefCounted
## What lies over a match while it's paused: who plays, who called the break, and the ways on from here.

const Badge = preload("res://game/ui/badge.gd")
const Bindings = preload("res://game/bindings.gd")
const Blade = preload("res://game/view/blade.gd")
const Controls = preload("res://game/controls.gd")
const Fighters = preload("res://game/ui/pages/fighters.gd")
const Icon = preload("res://game/ui/icons.gd")
const Look = preload("res://game/view/look.gd")
const Menu = preload("res://game/ui/menu.gd")
const Pen = preload("res://game/ui/pen.gd")
const Perks = preload("res://game/perks.gd")
const Powers = preload("res://game/powers.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Rules = preload("res://game/rules.gd")
const Seats = preload("res://game/ui/seats.gd")
const Series = preload("res://game/series.gd")
const Settings = preload("res://game/settings.gd")
const Type = preload("res://game/ui/type.gd")

# Where the players' stones stand, by how many there are. Four stand in their teams, unless everyone fights alone.
const PLACES := {2: [535.0, 745.0], 3: [430.0, 640.0, 850.0], 4: [290.0, 500.0, 780.0, 990.0]}
const ALONE := [325.0, 535.0, 745.0, 955.0]
# The row of the stones, half a stone's height, and the frame around one, which a click can hit anywhere.
const ROW := 226.0
const HALF := 46.0
const FRAME := Rect2(-74, -58, 148, 172)
# The upper edge of the buttons under them, and how far the arrows stand from the outer ones.
const LIP := 346.0
const ASIDE := 118.0
# Under a stone: how big the device is that somebody plays with, how far down its middle is, and the two lines
# that say a computer plays and how good it is, each as its upper edge and its size.
const DEVICE := 28.0
const UNDER := 76.0
const ROBOT := Vector2(61, 20)
const LEVEL := Vector2(88, 17)
# How big the word on top is, and where the chosen fighter's suit is explained.
const TITLE := 64.0
const SUIT := 432.0
# With swords their power-ups stand there, one below the other: how far apart, how big the sign of each is, how far right of
# its middle the name starts, and how much room there is between the longest name and what they do. Right behind the name is the
# button it works with.
const PERK := 40.0
const SIGN := 44.0
const NAMED := 32.0
const TELLS := 18.0
const PRESS := 15.0
# The button that ends the match.
const END := Rect2(832, 576, 240, 58)

# The signs of the power-ups, by kind and player. Drawing a mesh doesn't keep it alive, so we do.
static var _signs: Dictionary[Vector2i, ArrayMesh] = {}


# Where each player's stone stands, by seat.
static func places(controls: Controls) -> Dictionary[int, float]:
	var found: Dictionary[int, float] = {}
	var row := controls.card_order().filter(func(id: int) -> bool: return id in controls.lineup())
	var spots: Array = ALONE if row.size() == 4 and not controls.pairs() else PLACES[row.size()]
	for slot: int in row.size():
		found[row[slot]] = spots[slot]
	return found


# The computer player somebody new takes over from, or -1. The chosen one comes first.
static func newcomer(controls: Controls) -> int:
	for offset: int in 4:
		var id := (controls.cursor + offset) % 4
		if controls.seats[id].source == Controls.CPU:
			return id
	return -1


# The buttons under the stones. Every computer player can be taken over, but only the one who's next says how.
# Whoever still presses a button from the fight must not leave with it.
static func chips(controls: Controls) -> Array[Seats.Chip]:
	var found: Array[Seats.Chip] = []
	var next := newcomer(controls)
	var row := places(controls)
	for id: int in row:
		var at := Vector2(row[id], LIP)
		var source := controls.seats[id].source
		if source == Controls.CPU:
			var caps: Array[Menu.Cap] = []
			if id == next:
				if controls.seat_of(Controls.WASD) < 0:
					caps.append(Menu.Cap.new(Bindings.key_name(KEY_F)))
				caps.append(Menu.Cap.new("A", true))
			found.append(Seats.chip(id, 0, at, KEY_F, "TAKE OVER", Seats.WORD, caps))
		elif controls.leave_guard <= 0.0:
			found.append(Seats.leave(id, 0, at, source))
	return found


# The page's buttons, by the key that presses each.
static func buttons(controls: Controls) -> Dictionary:
	var row := places(controls)
	var first: float = row.values().min()
	var last: float = row.values().max()
	var found := {
		KEY_ENTER: Menu.MAIN, KEY_O: Menu.GEAR, KEY_H: Menu.HELP, KEY_M: Menu.SOUND, KEY_F11: Menu.FULL,
		KEY_A: Rect2(first - ASIDE - 28, ROW - 26, 56, 76), KEY_D: Rect2(last + ASIDE - 28, ROW - 26, 56, 76),
	}
	if controls.leave_guard <= 0.0:
		found[KEY_ESCAPE] = END
	return found


# Whose button to leave is at a point, or -1.
static func leaver(point: Vector2, controls: Controls) -> int:
	return _whose(point, controls, KEY_G)


# Which computer player's button to take over is at a point, or -1.
static func robot(point: Vector2, controls: Controls) -> int:
	return _whose(point, controls, KEY_F)


static func _whose(point: Vector2, controls: Controls, key: Key) -> int:
	for button: Seats.Chip in chips(controls):
		if button.key == key and button.box.has_point(point):
			return button.id
	return -1


# Whose stone is at a point, or -1.
static func pick(point: Vector2, controls: Controls) -> int:
	var row := places(controls)
	for id: int in row:
		if Rect2(FRAME.position + Vector2(row[id], ROW), FRAME.size).has_point(point):
			return id
	return -1


# "caller" is the device that called the break, or EMPTY when it's open to everyone, "flash" how long each
# stone still hops, and "since" how long the page has been up.
static func draw(on: CanvasItem, controls: Controls, series: Series, caller: int, flash: Array[float],
		notice: String, time: float, since: float, still: bool) -> void:
	if still:
		since = 9.0
	on.draw_rect(Rect2(0, 0, 1280, 720), Color(Look.INK, 0.7 * smoothstep(0.0, 0.12, since)))
	Type.draw(on, Icon.mode(series.mode, series.rules.swords) + " " + series.rules.mode_name(series.mode), Vector2(28, 26), 20, Look.PAPER,
			Type.LEFT, 3.0, Look.INK)
	Type.draw(on, Settings.goal(series.mode, series.rules.swords), Vector2(28, 56), 15, Look.PAPER, Type.LEFT, 3.0, Look.INK)
	_title(on, controls, caller)
	var table := buttons(controls)
	var over := Menu.find(table, controls.pointer)
	var row := places(controls)
	var under := pick(controls.pointer, controls)
	var slot := 0
	var level := series.rules.skill if Bindings.swords else -1
	for id: int in row:
		var t := clampf((since - 0.04 * slot) / 0.18, 0.0, 1.0)
		var grown := sin(t * PI * 0.5) * (1.0 + 0.3 * sin(t * PI))
		if grown > 0.05:
			_player(on, controls, id, row[id], id == under, grown, flash[id], level, still)
		slot += 1
	_rivals(on, row.values(), controls.pairs())
	Menu.arrow(on, "<", Icon.BACK, table[KEY_A], KEY_A, over)
	Menu.arrow(on, ">", Icon.NEXT, table[KEY_D], KEY_D, over)
	var warm := Menu.warmth(time, still)
	var waiting := Seats.waiting(controls)
	for button: Seats.Chip in chips(controls):
		Seats.draw(on, button, button.box.has_point(controls.pointer), waiting and button.key == KEY_F and button.caps, warm)
	_suit(on, controls, series)
	Menu.plate(on, Icon.PLAY + " RESUME", Menu.MAIN, 40, true, over == KEY_ENTER, warm)
	Seats.caps(on, controls, KEY_ENTER, "START", caller, Vector2(Menu.MAIN.get_center().x, Menu.CAPS), true, Menu.MAIN_KEY)
	if table.has(KEY_ESCAPE):
		Menu.plate(on, Icon.EXIT + " END MATCH", END, 20, false, over == KEY_ESCAPE)
		Seats.caps(on, controls, KEY_ESCAPE, "BACK", caller, Vector2(END.get_center().x, Menu.CAPS), false)
	Menu.common(on, over, "Y")
	if notice:
		Menu.note(on, notice)


# Whoever called the break stands beside the word, because only they can end it.
static func _title(on: CanvasItem, controls: Controls, caller: int) -> void:
	var x := 640.0 if caller == Controls.EMPTY else 684.0
	Type.draw(on, "PAUSED", Vector2(x, 70), TITLE, Look.PAPER, Type.MID, 6.0, Look.INK)
	if caller == Controls.EMPTY:
		return
	var at := Vector2(x - Type.width("PAUSED", TITLE) * 0.5 - 56, 70 + TITLE * 0.5)
	var id := controls.seat_of(caller)
	if id >= 0:
		Badge.draw(on, id, at, 32)
	else:
		Type.draw(on, _device(caller), at - Vector2(0, 26), 52, Look.PAPER, Type.MID, 4.0, Look.INK)


# "level" is how good the computer players are, or -1 when they're all the same.
static func _player(on: CanvasItem, controls: Controls, id: int, x: float, near: bool, grown: float, flash: float,
		level: int, still: bool) -> void:
	var ring := Pen.chip(Rect2(FRAME.position + Vector2(x, ROW), FRAME.size), 16.0)
	if controls.cursor == id:
		Pen.fill(on, ring, [Color(Look.INK, 0.55)])
		Pen.frame(on, ring, Look.HOT if flash > 0.0 else Look.PAPER, 3.0)
	elif near or flash > 0.0:
		Pen.frame(on, ring, Look.HOT, 2.0)
	var hop := 0.0 if still else absf(sin(flash / 0.75 * TAU)) * 40.0 * flash
	Badge.draw(on, id, Vector2(x, ROW - hop), HALF * grown)
	var source := controls.seats[id].source
	if source == Controls.CPU and level >= 0:
		Type.draw(on, Icon.SKILLS[level] + " CPU", Vector2(x, ROW + ROBOT.x), ROBOT.y, Look.PAPER, Type.MID, 3.0, Look.INK)
		Type.draw(on, Rules.SKILL_NAMES[level], Vector2(x, ROW + LEVEL.x), LEVEL.y, Fighters.TEMPERS[level], Type.MID, 3.0,
				Look.INK)
		return
	Type.draw(on, Icon.CPU if source == Controls.CPU else _device(source), Vector2(x, ROW + UNDER - DEVICE * 0.5), DEVICE,
			Look.PAPER, Type.MID, 3.0, Look.INK)


# Who fights whom: one team against the other, or everyone for themselves.
static func _rivals(on: CanvasItem, row: Array, pairs: bool) -> void:
	for i: int in range(1, row.size()):
		if not pairs or i == 2:
			var size := 40.0 if pairs else 26.0
			Type.draw(on, "VS", Vector2((row[i - 1] + row[i]) * 0.5, ROW - size * 0.5), size, Look.PAPER, Type.MID, 4.0, Look.INK)


static func _device(source: int) -> String:
	return Icon.KEYS if source == Controls.WASD else Icon.PAD


# What the chosen fighter's sword can do, or with guns what they wear and what that does.
static func _suit(on: CanvasItem, controls: Controls, series: Series) -> void:
	var body := series.fighters[series.players.find(controls.cursor)]
	if series.rules.swords:
		_kit(on, controls.seats[body.id], body.id, series)
		return
	var family := Powers.family(body.power)
	var label: String = Icon.GUN + " NO SUIT"
	var line := "ONE STRAIGHT SHOT PER PRESS"
	if family:
		label = Icon.POWERS[family] + " " + Powers.HEROES[family]
		line = Settings.SUIT_HINTS[family]
	Badge.draw(on, body.id, Vector2(632 - Type.width(label, 24) * 0.5, SUIT + 12), 17)
	Type.draw(on, label, Vector2(662, SUIT), 24, Look.POWER[family] if family else Look.PAPER, Type.MID, 3.5, Look.INK)
	Type.draw(on, line, Vector2(640, SUIT + 38), 16, Look.PAPER, Type.MID, 3.0, Look.INK)


# The power-ups on somebody's sword, or how to win with a plain one.
static func _kit(on: CanvasItem, seat: Controls.Seat, id: int, series: Series) -> void:
	var kit: Array = series.perks.kits.get(id, []) if series.perks else []
	if not kit:
		var label := Icon.SWORD + " NO POWER-UPS"
		Badge.draw(on, id, Vector2(632 - Type.width(label, 24) * 0.5, SUIT + 12), 17)
		Type.draw(on, label, Vector2(662, SUIT), 24, Look.PAPER, Type.MID, 3.5, Look.INK)
		Type.draw(on, "THE FIRST CUT TAKES YOUR SWORD, THE NEXT ONE YOUR HEAD" if series.rules.disarms else "ONE CUT IS ENOUGH",
				Vector2(640, SUIT + 38), 16, Look.PAPER, Type.MID, 3.0, Look.INK)
		return
	var tells := 0.0
	var wide := 0.0
	for perk: int in kit:
		var key := _button(seat, perk)
		tells = maxf(tells, NAMED + Type.width(Perks.NAMES[perk], 22) + TELLS + (8.0 + Menu.cap_width(key, PRESS) if key else 0.0))
		wide = maxf(wide, Type.width(Perks.hint(perk, kit), 15))
	var x := 640.0 - (tells + wide - SIGN) * 0.5
	Badge.draw(on, id, Vector2(x - SIGN, SUIT + PERK * (kit.size() - 1) * 0.5 + 11), 17)
	for i: int in kit.size():
		var perk: int = kit[i]
		var y := SUIT + PERK * i
		var key := Vector2i(perk, id)
		if key not in _signs:
			_signs[key] = Blade.sign_of(perk as Perks.Perk, Roster.INKS[id])
		on.draw_mesh(_signs[key], null, Transform2D(0, Vector2.ONE * SIGN, 0, Vector2(x, y + 11)))
		Type.draw(on, Perks.NAMES[perk], Vector2(x + NAMED, y), 22, Look.PAPER, Type.LEFT, 3.5, Look.INK)
		var button := _button(seat, perk)
		if button:
			Menu.cap(on, button, Vector2(x + NAMED + Type.width(Perks.NAMES[perk], 22) + 8.0 + Menu.cap_width(button, PRESS) * 0.5, y + 11), PRESS)
		Type.draw(on, Perks.hint(perk, kit), Vector2(x + tells, y + 4), 15, Look.PAPER, Type.LEFT, 3.0, Look.INK)


# The first button somebody has for what a power-up works with, or null if it works by itself or they're a computer.
static func _button(seat: Controls.Seat, perk: int) -> Menu.Cap:
	var row: int = Perks.BUTTONS[perk]
	if row < 0 or seat.source in [Controls.CPU, Controls.EMPTY]:
		return null
	var side := Bindings.Side.DESK if seat.source == Controls.WASD else Bindings.Side.PAD
	for slot: int in Bindings.SLOTS[side]:
		var code := seat.layout.code(side, row, slot)
		if code != Bindings.NONE:
			return Menu.Cap.new(Bindings.describe(side, code), side == Bindings.Side.PAD)
	return null
