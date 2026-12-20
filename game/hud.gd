extends "res://game/crew.gd"

const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Settings = preload("res://game/settings.gd")
const Bindings = preload("res://game/bindings.gd")
const PunchClock = preload("res://game/punch_clock.gd")
const PANEL := Color("101427f5")
const STEEL := Color("303959")
const SOCKET := Color("14192f")
const RIM := Color("536282")
const STOCK := Color("fff1ca")
const DISTRICTS := ["UPTOWN", "THE CUT", "SWITCHYARD"]
const Page = Controls.Page
const PLAY := Rect2(430, 410, 420, 132)
const SOLO := Rect2(450, 554, 380, 54)
const BACK := Rect2(124, 178, 258, 42)
const BROWSE := Rect2(868, 178, 288, 42)
const ADVANCE := Rect2(424, 536, 432, 124)
const TOGGLE := Rect2(462, 474, 356, 44)
const COMMON := {
	KEY_O: Rect2(124, 606, 288, 54), KEY_H: Rect2(868, 606, 288, 54),
	KEY_F11: Rect2(420, 686, 224, 28), KEY_M: Rect2(655, 686, 210, 28),
}
# Letters per cell in the controls guide, and in its wider MOVE column.
const GUIDE_WIDTH := 10
const MOVE_WIDTH := 12
# Letters per binding cell on the controls page.
const CELL_LETTERS := 11
const KEYPAD := {
	KEY_TAB: BROWSE,
	KEY_F: Rect2(124, 492, 288, 104), KEY_C: Rect2(424, 434, 432, 44),
	KEY_G: Rect2(868, 434, 288, 44),
	KEY_ENTER: Rect2(424, 492, 432, 168),
	KEY_T: Rect2(868, 492, 288, 104),
}
const PAUSE_KEYS := {
	KEY_F: KEYPAD[KEY_C], KEY_G: KEYPAD[KEY_G],
	KEY_ESCAPE: Rect2(124, 564, 288, 96), KEY_ENTER: Rect2(424, 564, 432, 96),
	KEY_O: Rect2(868, 564, 288, 44), KEY_H: Rect2(868, 616, 288, 44),
	KEY_F11: COMMON[KEY_F11], KEY_M: COMMON[KEY_M],
}
const SELECT := Rect2(124, 434, 288, 44)
const GUIDE_BACK := Rect2(438, 603, 404, 54)
const REMATCH := Rect2(356, 523, 568, 52)
const LOBBY := Rect2(458, 585, 364, 38)
const GOALS := [
	"LAST SIDE ALIVE SCORES",
	"MOST TOTAL KOS WINS",
	"HOLD POSTS UNCONTESTED +2/S",
	"CROSS GATE +1. DASHED IS NEXT",
	"CHECK +2/S. CARRIER CANNOT FIRE",
]
const LETTERS := [
	["1111110", "1111111", "1100011", "1100011", "1111110", "1100011", "1100011", "1111111", "1111110"],
	["1111110", "1111111", "1100011", "1100011", "1111110", "1111100", "1101110", "1100111", "1100011"],
	["0111110", "1111111", "1100011", "1100011", "1100011", "1100011", "1100011", "1111111", "0111110"],
	["0000", "0000", "0000", "1111", "1111", "0000", "0000", "0000", "0000"],
	["1111111", "1111111", "1100000", "1100000", "1111110", "1111110", "1100000", "1100000", "1100000"],
	["1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1111111", "0111110"],
]

var controls: Controls
var page := Page.TITLE
var modifier := 0
var settings: Settings
var guide := false
var options: Rules
# The device that called the current break, or Controls.EMPTY when it is open.
var break_owner := Controls.EMPTY
var series: Series
var paused := false
var mode: Series.Mode
var notice := ""
var time := 0.0
var _card_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _printed: Array[int] = [0, 0, 0, 0]
var _stamp: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _loaded: Array[int] = [0, 0, 0, 0]
var _refill: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _ko_source: Array[int] = [-1, -1, -1, -1]


static func card_rect(slot: int) -> Rect2:
	return Rect2(128 + slot * 256 + (8 if slot >= 2 else 0), 278, 248, 137)


static func choice_rect(i: int) -> Rect2:
	return Rect2(124 + 208 * i, 248, 200, 166)


func identify(id: int) -> void:
	_card_flash[id] = 0.75


func _record_pass(kind: StringName, actor: int, target: int, _at: Vector2, _value: int) -> void:
	if kind == &"cast":
		# A cache or suit can load several cells just before this shot in the same tick.
		_loaded[actor] = series.fighters[series.players.find(actor)].ammo
		_refill[actor] = 0.0
	elif kind == &"ko":
		# Fighter.ko_by records scoring credit only in 2v2 Slayer.
		_ko_source[target] = actor


func refresh(dt: float, inputs: Controls, game: Series, rules: Series.Mode, frozen: bool, message: String) -> void:
	time += dt
	controls = inputs
	if series != game:
		if series:
			series.event.disconnect(_record_pass)
		series = game
		if series:
			series.event.connect(_record_pass)
		_printed.fill(0)
		_stamp.fill(0.0)
		_refill.fill(0.0)
	mode = rules
	paused = frozen
	notice = message
	if series and not paused:
		for body: Fighter in series.fighters:
			var id := body.id
			if body.hp:
				_ko_source[id] = -1
			if not body.hp or series.phase != Series.Phase.PLAY or body.ammo < _loaded[id]:
				_refill[id] = 0.0
			elif body.ammo > _loaded[id]:
				_refill[id] = 0.32
			else:
				_refill[id] = maxf(0.0, _refill[id] - dt)
			# A fresh life starts with a full pass, not a pickup.
			_loaded[id] = body.ammo if body.hp else body.capacity
	for id: int in _card_flash.size():
		if series and not frozen:
			_stamp[id] = 0.2 if series.scores[id] != _printed[id] else maxf(0, _stamp[id] - dt)
			_printed[id] = series.scores[id]
		if (series and not paused) or controls.seats[id].source in [Controls.CPU, Controls.EMPTY]:
			_card_flash[id] = 0.0
		else:
			_card_flash[id] = maxf(0.0, _card_flash[id] - dt)
	queue_redraw()


func _draw() -> void:
	if not controls:
		return
	if guide:
		_guide()
		return
	if settings:
		_house_rules()
		return
	if series:
		if series.phase != Series.Phase.DONE:
			_scoreboard()
		if not paused:
			_callouts()
	if paused:
		_desk()
	elif not series:
		_setup()
	if series and not paused and not notice.is_empty():
		var w := notice.length() * 12 + 34
		plate(640 - w * 0.5, 92, w, 36, GOLD)
		text(notice, 640, 103, 2, INK, MID)


func _machine(top: int) -> void:
	var h := 678 - top
	plate(94, top - 5, 1092, h + 14, INK, 28)
	plate(100, top, 1080, h, Color("252841"), 24)
	plate(100, top, 1080, h - 10, RIM, 24)
	plate(100, top + 4, 1080, h - 16, STEEL, 22)
	plate(112, top + 10, 1056, h - 15, Color("191c33"), 12)
	plate(118, top + 13, 1044, h - 21, INK, 9)
	for side: int in [106, 1174]:
		for y: int in [top + 34, 645]:
			box(side - 4, y - 4, 9, 10, INK)
			box(side - 3, y - 4, 7, 7, RIM)
			box(side - 2, y - 2, 5, 2, STEEL)
		for i: int in 6:
			box(side - 4, 510 + i * 12, 9, 6, INK)
			box(side - 4, 516 + i * 12, 9, 2, RIM)


func _face(rect: Rect2, face: Color) -> void:
	var hover := rect.has_point(controls.pointer)
	var top := face.lightened(0.18) if hover else face
	draw_rect(rect, top.darkened(0.52))
	var depth := 8 if rect.size.y > 80 else 4
	box(rect.position.x, rect.position.y, rect.size.x, rect.size.y - depth, top)
	box(rect.position.x, rect.position.y, rect.size.x, 2, PAPER if hover else top.lightened(0.24))


func _keycap(rect: Rect2, label: String, face := STEEL, size := 2) -> void:
	_face(rect, face)
	var ink := INK if face.get_luminance() > 0.35 else PAPER
	var center := rect.get_center()
	text(label, center.x, center.y - 3.5 * size - 1, size, ink, MID)


func _dpad(at: Vector2, direction: String) -> void:
	var x := at.x - 21
	var y := at.y
	box(x + 13, y - 17, 16, 34, INK)
	box(x + 4, y - 8, 34, 16, INK)
	box(x + 15, y - 15, 12, 30, RIM)
	box(x + 6, y - 6, 30, 12, RIM)
	if direction == "LR":
		box(x + 6, y - 6, 10, 12, PAPER)
		box(x + 26, y - 6, 10, 12, PAPER)
	else:
		var sign_y := -1 if direction == "UP" else 1
		box(x + 15, y + sign_y * 8 - 7, 12, 14, GOLD)
		for i: int in 4:
			box(x + 20 - i, y + sign_y * (12 - 2 * i) - 1, 2 + 2 * i, 2, INK)


func _binding(at: Vector2, pad: String, key: String) -> void:
	var dpad := pad in ["UP", "DOWN", "LR"]
	var pad_w := 32 if pad.length() == 1 else 18 + pad.length() * 12
	if dpad:
		pad_w = 42
	var key_w := 16 + key.length() * 12
	var x := at.x - (pad_w + key_w + 12) * 0.5
	var y := at.y
	if dpad:
		_dpad(Vector2(x + 21, y), pad)
	elif pad.length() == 1:
		var tint := { "A": MINT, "B": ROSE, "X": CRATE, "Y": GOLD }
		draw_circle(Vector2(x + 16, y), 16, INK)
		draw_circle(Vector2(x + 16, y), 13, tint[pad])
		text(pad, x + 16, y - 7, 2, INK, MID)
	else:
		plate(x, y - 13, pad_w, 26, INK, 8)
		text(pad, x + pad_w * 0.5, y - 7, 2, PAPER, MID)
	_key_hint(at + Vector2((pad_w + 12) * 0.5, 0), key)


func _key_hint(at: Vector2, key: String) -> void:
	var key_w := 16 + key.length() * 12
	var x := at.x - key_w * 0.5
	var y := at.y
	box(x, y - 13, key_w, 28, INK)
	box(x + 2, y - 11, key_w - 4, 21, PAPER)
	text(key, x + key_w * 0.5, y - 8, 2, INK, MID)


func _action(rect: Rect2, label: String, pad: String, key: String, face := STEEL) -> void:
	_face(rect, face)
	var ink := INK if face.get_luminance() > 0.35 else PAPER
	var center := rect.get_center()
	if rect.size.y < 80:
		var gap := mini(80, roundi(rect.size.x * 0.22))
		_binding(center - Vector2(gap, 2), pad, key)
		text(label, center.x + gap - 4, center.y - 9, 2, ink, MID)
		return
	var play := pad == "START"
	var size := 4 if play else 3
	var y := center.y - (32 if rect.size.y > 120 else 21)
	if play:
		var x := center.x - label.length() * 3 * size - 27
		for i: int in 7:
			box(x + 4 * i, y - 15 + 2 * i, 4, 30 - 4 * i, ink)
	var offset := 19 if play else 0
	if pad == "A" and label.begins_with("JOIN"):
		var x := center.x - label.length() * 9 - 17
		box(x - 12, y - 3, 24, 6, ink)
		box(x - 3, y - 12, 6, 24, ink)
		offset = 18
	text(label, center.x + offset, y - size * 3.5, size, ink, MID)
	_binding(center + Vector2(0, 25 if rect.size.y > 120 else 16), pad, key)


func _house_rules() -> void:
	var draft := settings.draft
	box(0, 0, 1280, 720, Color("0608178a"))
	_machine(40)
	box(124, 60, 1032, 60, SOCKET)
	text("ON BREAK" if settings.locked else "HOUSE RULES", 150, 73, 5, PAPER)
	text("ACTIVE SHIFT", 660, 72, 2, MUTED, MID)
	text(Series.MODE_NAMES[draft.mode], 660, 95, 2, GOLD, MID)
	text("RULES LOCKED MID-SHIFT" if settings.locked else "%s/LB  <    >  TAB/RB" % _k(KEY_Q), 1128, 84, 2, MUTED, RIGHT)
	for i: int in Settings.TABS.size():
		var tab := Settings.tab_rect(i)
		if settings.locked and i != settings.page:
			box(tab.position.x, tab.position.y, tab.size.x, tab.size.y - 4, SOCKET)
			text(Settings.TABS[i], tab.get_center().x, tab.position.y + 11, 2, STEEL, MID)
		else:
			_keycap(tab, Settings.TABS[i], MINT if i == settings.page else STEEL)
	box(124, 172, 1032, 370, SOCKET)
	var controls_page := settings.page == Settings.Page.CONTROLS
	if controls_page:
		_binding_table()
	else:
		for i: int in settings.count():
			var row := Settings.row_rect(i)
			var y := row.position.y
			var selected := i == settings.index
			var over := row.has_point(controls.pointer)
			var ink := INK if selected else PAPER
			if selected or over:
				draw_rect(row, GOLD if selected else STEEL)
			else:
				box(Settings.VALUE_X, y, row.end.x - Settings.VALUE_X, row.size.y, INK)
			var arrow := ink if selected or over else RIM
			text("<", 514, y + 11, 2, arrow)
			text(">", 721, y + 11, 2, arrow)
			text(settings.label(i), 174, y + 11, 2, ink)
			if i == 0 and settings.page in [Settings.Page.MATCH, Settings.Page.SUPPLY]:
				var loadout := settings.page == Settings.Page.MATCH
				var amount := draft.ammo if loadout else draft.cache_amount
				_cell_preview(Vector2(624, y + 18), amount, MINT if loadout else CRATE)
			else:
				var value := settings.value(i)
				text(value, 624, y + 11, 2, INK if selected else MUTED if value == "OFF" else MINT, MID)
		_ticket_preview(draft)
	var hint := settings.hint().to_upper() if notice.is_empty() else notice
	var alert := settings.reset_armed or settings.listening
	text(hint, 640, 568, 2, GOLD if alert else MINT if notice.is_empty() else ROSE, MID)
	var instructions := "ARROWS / D-PAD  EDIT"
	if controls_page:
		instructions = "ARROWS  PICK SLOT" if settings.editing else "SPACE / Y  EDIT"
	text(instructions, 150, 625, 2, PAPER)
	var editing := controls_page and settings.editing
	var reset := "CLEAR" if editing else "AGAIN" if settings.reset_armed else "RESET"
	_action(Settings.RESET, reset, "X", _k(KEY_R), GOLD if settings.reset_armed else STEEL)
	_action(Settings.CANCEL, "DONE" if editing else "CANCEL", "B", "ESC")
	_action(Settings.SAVE, "BIND" if editing else "SAVE", "A", "ENTER", GOLD)


func _binding_table() -> void:
	var desk := (Settings.cell_rect(0, 0).position.x + Settings.cell_rect(0, 2).end.x) * 0.5
	var pad := (Settings.cell_rect(0, 3).position.x + Settings.cell_rect(0, 4).end.x) * 0.5
	var picker := Settings.seat_rect()
	var over := picker.has_point(controls.pointer) and not settings.locked
	box(picker.position.x, picker.position.y, picker.size.x, picker.size.y, STEEL if over else INK)
	var arrows := RIM if settings.locked else PAPER
	text("<", picker.position.x + 14, picker.position.y + 9, 2, arrows)
	text(">", picker.end.x - 22, picker.position.y + 9, 2, arrows)
	text("P%d CONTROLS" % (settings.seat + 1), picker.get_center().x, picker.position.y + 9, 2, PAINT[settings.seat], MID)
	text("KEYS + MOUSE", desk, 190, 2, MUTED, MID)
	text("GAMEPAD", pad, 190, 2, MUTED, MID)
	for row: int in settings.count():
		var y := Settings.cell_rect(row, 0).position.y
		var selected := row == settings.index
		text(settings.label(row), 174, y + 11, 2, GOLD if selected else PAPER)
		for cell: int in Settings.COLUMNS:
			var rect := Settings.cell_rect(row, cell)
			var input := settings.binding(row, cell)
			var active := settings.editing and selected and cell == settings.column
			var face := INK
			if active and settings.listening:
				face = ROSE if int(time * 4) % 2 else GOLD
			elif active:
				face = GOLD
			elif rect.has_point(controls.pointer):
				face = STEEL
			draw_rect(rect, face)
			var label := Bindings.fit(Bindings.describe(Settings.side_of(cell), input), CELL_LETTERS)
			if active and settings.listening:
				label = "PRESS..."
			var ink := INK if active else MUTED if input == Bindings.NONE else MINT
			text(label, rect.get_center().x, y + 11, 2, ink, MID)
	text("LEFT STICK MOVES. RIGHT STICK OR MOUSE AIMS. MENU KEYS STAY FIXED.", 640, 500, 2, MUTED, MID)


func _cell_preview(center: Vector2, count: int, color: Color) -> void:
	var w := cell_span(count)
	plate(center.x - w * 0.5 - 10, center.y - 14, w + 20, 28, INK, 4)
	cells(center - Vector2(w * 0.5, 0), count, count, color)


func _ticket_preview(draft: Rules) -> void:
	box(782, 178, 354, 18, INK)
	plate(792, 183, 334, 343, STOCK, 14)
	box(792, 183, 334, 5, Color("c59a75"))
	for i: int in 20:
		box(803 + i * 16, 400, 9, 2, Color("bc9175"))
		box(804 + i * 16, 520, 8, 6, SOCKET)
	box(808, 201, 302, 152, INK)
	var t := 0.0 if draft.still else time
	var stock := draft.shield or draft.forms != 0 or draft.worlds != 0
	if settings.page == Settings.Page.SUPPLY:
		var center := Vector2(959, 277)
		var charge := 1.0 if draft.still else minf(1, fmod(t, 3.0) * 0.55)
		PunchClock.paint(self, center, GOLD if stock else MUTED, charge if stock else 0.0, t, 6)
		if stock:
			kite(center, 15, GOLD)
			kite(center, 9, PAPER)
		text("SPECIAL" if stock else "NO SPECIAL", 959, 367, 3, INK, MID)
		var amount := mini(draft.cache_amount, draft.ammo)
		for side: int in [-1, 1]:
			_cell_preview(Vector2(959 + side * 60, 424), amount, CRATE)
		text("CACHE REFILL  %dS" % draft.cache_delay, 959, 450, 2, INK, MID)
	else:
		var preview := settings.page == Settings.Page.FORMS and settings.index > 0
		var suit := settings.index if preview else draft.start_form
		if suit == Rules.RANDOM_FORM:
			suit = 1 + int(t * 0.4) % Powers.FAMILIES
		var inverted := settings.page == Settings.Page.WORLDS and settings.index == Rules.World.FLIP
		var direction := -1 if inverted else 1
		var pose := Pose.IDLE if draft.still or int(t * 2) % 5 else Pose.CAST
		if settings.page == Settings.Page.MATCH:
			if settings.index == 4 and draft.flow:
				pose = Pose.SLIDE
			elif settings.index == 5 and draft.climb:
				pose = Pose.CLING
				box(995, 219, 8, 122, RIM)
				for i: int in 6:
					box(995, 225 + i * 19, 8, 5, MUTED)
		halo(Vector2(959, 288), 124, Color(MINT, 0.20))
		worker(Vector2(959, 214 if inverted else 340), 0, suit, direction, pose, 6 * direction)
		if settings.page == Settings.Page.WORLDS and settings.index:
			draw_set_transform(Vector2(1072, 238), 0, Vector2(2, 2))
			world_glyph(Vector2.ZERO, settings.index as World)
			draw_set_transform(Vector2.ZERO)
			text(Rules.WORLD_NAMES[settings.index], 959, 367, 3, INK, MID)
		else:
			if suit:
				emblem(suit, Vector2(1072, 238), FAMILY_INK[suit], 2)
			text(Powers.HEROES[suit], 959, 367, 3, INK, MID)
		_cell_preview(Vector2(959, 424), draft.ammo, MINT)
		if draft.start_shield:
			plate(1041, 410, 28, 28, INK, 4)
			shield_badge(Vector2(1055, 424), GOLD)
		text("START SHIELDED" if draft.start_shield else "ONE HIT KO", 959, 450, 2, INK, MID)
	box(808, 478, 302, 30, INK)
	var back := draft.return_delay(draft.mode)
	var limits := "%dS MAPS / %dS RETURN" % [draft.seconds, back] if back else "NO RESPAWNS"
	text(limits, 959, 486, 2, MINT, MID)


func _logo() -> void:
	draw_set_transform(Vector2(0, 68))
	halo(Vector2(680, 95), 315, Color("f2346326"))
	for i: int in 3:
		box(316 - i * 27, 79 + 11 * i, 60 + 19 * i, 5, Color("40bfb9"))
		box(925 + i * 6, 79 + 11 * i, 94 - 19 * i, 5, Color("ef4467"))
	for layer: int in [2, 1, 0]:
		var start := 374
		for i: int in LETTERS.size():
			var glyph: Array = LETTERS[i]
			for y: int in 9:
				var row: String = glyph[y]
				var frost := PAPER.lerp(Color("7ce1d6"), pow(y / 8.0, 3))
				var fire := Color("ff8751").lerp(Color("ff285e"), y / 8.0)
				var color := frost if i < 3 else fire
				if i == 3:
					color = GOLD
				if layer == 1:
					color = Color("275278") if i < 3 else Color("8b244b")
				for x: int in row.length():
					if row[x] == "1":
						var a := start + x * 12 - y * 2
						var b := 35 + y * 11
						if layer == 2:
							box(a - 7, b - 7, 26, 34, INK)
						else:
							box(a, b + layer * 8, 13, 11, color)
			start += (glyph[0].length() + 1) * 12
	plate(513, 140, 254, 39, INK, 10)
	plate(517, 143, 246, 33, GOLD, 8)
	text("NIGHT SHIFT", 640, 149, 3, INK, MID)
	draw_set_transform(Vector2.ZERO)


func _clock(n: int) -> void:
	var origin := Vector2(181, 118)
	draw_set_transform(origin)
	box(-54, 6, 108, 44, INK)
	box(-50, 10, 100, 40, STEEL)
	for ring_size: int in [55, 49, 43]:
		var tint := INK if ring_size == 55 else GOLD if ring_size == 49 else STOCK
		for row: int in range(-ring_size + 2, ring_size, 4):
			var span := roundf(sqrt(ring_size * ring_size - row * row) / 4) * 4
			box(-span, row - 2, span * 2, 4, tint)
	for i: int in 12:
		var p := (Vector2.from_angle(TAU * i / 12) * 36).round()
		box(p.x - 2, p.y - 2, 5, 5, INK)
	var t := 0.0 if options.still else floorf(time)
	draw_line(Vector2.ZERO, Vector2(-12, -18), INK, 7)
	draw_line(Vector2.ZERO, Vector2(25, 11), INK, 5)
	draw_line(Vector2.ZERO, Vector2.from_angle(t * TAU / 60 - PI / 2) * 31, ROSE, 3)
	box(-4, -4, 9, 9, INK)
	draw_set_transform(Vector2.ZERO)
	# Each occupied slot advances the clock's rack by one tooth.
	var lever := 276 + n * 30
	box(1180, 246, 19, 191, INK)
	box(1180, 252, 12, 178, STEEL)
	for i: int in 5:
		box(1180, 273 + i * 30, 10, 6, RIM)
	plate(1186, lever - 29, 42, 58, INK, 8)
	plate(1190, lever - 24, 33, 48, Color("912454"))
	plate(1190, lever - 24, 33, 39, ROSE)
	box(1196, lever - 17, 21, 5, Color("ffb588"))


func _setup() -> void:
	box(0, 0, 1280, 720, Color("06081739"))
	if page == Page.TITLE:
		_title()
	else:
		_machine(162)
		_clock(controls.lineup().size())
		var heading: String = ["", "CHOOSE MODE", "FIGHTERS", "MODIFIERS"][page]
		text(heading, 640, 64, 7, PAPER, MID)
		for step: int in range(1, 4):
			box(640 + (step - 2) * 58 - 24, 133, 48, 6, GOLD if step == page else MINT if step < page else RIM)
		_action(BACK, "BACK", "BACK", "ESC", SOCKET)
		if page == Page.FIGHTERS:
			_desk()
		else:
			_choices()
	_action(COMMON[KEY_O], "SETTINGS", "LB", _k(KEY_O))
	_action(COMMON[KEY_H], "CONTROLS", "DOWN", _k(KEY_H))
	_toggles()


func _title() -> void:
	_logo()
	var beat := 0.0 if options.still else sin(time * 3)
	for id: int in 2:
		var x := 266 if id == 0 else 1014
		var edge := 0 if id == 0 else 896
		var color: Color = PAINT[id]
		halo(Vector2(x, 370), 236, Color(color, 0.25))
		box(edge, 477, 384, 243, INK)
		box(edge, 481, 384, 10, color)
		box(edge, 494, 384, 16, STEEL)
		for i: int in 12:
			box(edge + 8 + i * 32, 497, 20, 6, RIM)
		worker(Vector2(x, 478), id, 0, 1 if not id else -1, Pose.CAST if not id else Pose.SLIDE, 10)
	for side: int in [-1, 1]:
		var x := 640 + side * (154 + roundi(beat * 15))
		var color: Color = MINT if side < 0 else ROSE
		box(x + (0 if side > 0 else -72), 357, 72, 6, color)
		halo(Vector2(x, 360), 52, Color(color, 0.5))
		kite(Vector2(x, 360), 17, INK)
		kite(Vector2(x, 360), 13, color)
		kite(Vector2(x, 360), 6, PAPER)
	_action(PLAY, "PLAY", "START", "ENTER", GOLD)
	if controls.lineup().is_empty():
		_face(SOLO, STEEL)
		_binding(Vector2(519, 579), "X", "SPACE")
		_bot(Vector2(601, 579), CRATE)
		text("SOLO VS CPU", 721, 569, 3, PAPER, MID)
	if not notice.is_empty():
		# Keep combined settings and controls warnings between the two side buttons.
		var lines := notice.split(" / ", false, 1)
		for i: int in lines.size():
			text(lines[i], 640, 625 + 20 * i - 10 * (lines.size() - 1), 2, GOLD, MID)


func _choices() -> void:
	var worlds := page == Page.MODIFIERS
	var selected := modifier if worlds else int(mode)
	_action(BROWSE, "< PICK >", "LR", "%s/%s" % [_k(KEY_A), _k(KEY_D)], SOCKET)
	if worlds:
		PunchClock.paint(self, Vector2(432, 199), VIOLET, 1.0, 0.0 if options.still else time, 2)
		text("POSSIBLE WORLD PICKUPS", 656, 187, 3, VIOLET, MID)
	else:
		text("PICK A GAME", 640, 188, 3, MINT, MID)
	var count := Rules.WORLD_NAMES.size() - 1 if worlds else Series.Mode.size()
	for i: int in count:
		var rect := choice_rect(i)
		var x := rect.get_center().x
		var active := i == selected
		var color := GOLD if active else PAPER if rect.has_point(controls.pointer) else RIM
		plate(rect.position.x, rect.position.y, rect.size.x, rect.size.y, color, 12)
		plate(rect.position.x + 4, rect.position.y + 4, rect.size.x - 8, rect.size.y - 8, SOCKET, 10)
		var icon := Vector2(x, 300)
		if worlds:
			var enabled := bool(options.worlds & (1 << i))
			draw_set_transform(icon, 0, Vector2.ONE * 3)
			world_glyph(Vector2.ZERO, (i + 1) as World)
			draw_set_transform(Vector2.ZERO)
			text(Rules.WORLD_NAMES[i + 1], x, 340, 2, PAPER, MID)
			plate(x - 42, 368, 84, 30, MINT if enabled else STEEL)
			text("ON" if enabled else "OFF", x, 376, 2, INK if enabled else PAPER, MID)
		else:
			_mode_icon(i, icon)
			var lines: PackedStringArray = Series.MODE_NAMES[i].rsplit(" ", true, 1)
			for line: int in lines.size():
				text(lines[line], x, 347 + line * 27 + (14 if lines.size() == 1 else 0), 3, GOLD if active else PAPER, MID)
		if active:
			for j: int in 5:
				box(x - 14 + j * 3, 414 + j * 3, 28 - j * 6, 3, GOLD)
	if not notice.is_empty():
		text(notice, 640, 443, 2, GOLD, MID)
	elif worlds:
		text(Rules.WORLD_HINTS[modifier + 1], 640, 439, 3, PAPER, MID)
	else:
		text(GOALS[mode], 640, 443, 3, PAPER, MID)
	if worlds:
		_action(TOGGLE, "TURN OFF" if options.worlds & (1 << modifier) else "TURN ON", "A", "SPACE", STEEL)
	else:
		text(_limit(), 640, 487, 2, MINT, MID)
	var next := "PLAY" if worlds else "FIGHTERS"
	if worlds and controls.lineup().size() == 2 and controls.humans().size() == 1:
		next = "PLAY VS CPU"
	_action(ADVANCE, next, "START", "ENTER", GOLD)


func _mode_icon(i: int, at: Vector2) -> void:
	if i == Series.Mode.LAST:
		worker(at + Vector2(0, 37), 0, 0, 1, Pose.WIN, 4)
	elif i == Series.Mode.SLAYER:
		worker(at + Vector2(-26, 36), 1, 0, 1, Pose.CAST, 4)
		kite(at + Vector2(45, 4), 12, ROSE)
		kite(at + Vector2(45, 4), 5, PAPER)
	elif i == Series.Mode.PAY:
		envelope(at, 4)
	else:
		draw_set_transform(at, 0, Vector2.ONE * 4)
		stop_mark(Vector2.ZERO, i == Series.Mode.RUN, LIME)
		draw_set_transform(Vector2.ZERO)


func _desk() -> void:
	var n := controls.lineup().size()
	if paused:
		box(0, 0, 1280, 720, Color("070819cb"))
		_machine(162)
		_pause_header()
	else:
		text(Series.MODE_NAMES[mode], 640, 187, 3, MINT, MID)
		_action(KEYPAD[KEY_TAB], "MODE", "Y", "TAB", SOCKET)
	_terms()
	_rack(n)
	_action(SELECT, "< SEAT >", "LR", "%s/%s" % [_k(KEY_A), _k(KEY_D)], SOCKET)
	var pilots := controls.humans().size()
	if paused:
		_action(PAUSE_KEYS[KEY_F], "TAKE / FIND" if pilots < n else "FIND", "A", _k(KEY_F), SOCKET)
		if controls.leave_guard <= 0:
			if pilots:
				_action(PAUSE_KEYS[KEY_G], "YIELD TO CPU", "B", _k(KEY_G), SOCKET)
			_action(PAUSE_KEYS[KEY_ESCAPE], "LOBBY", "BACK", "ESC")
		_inspect_pass()
		_action(PAUSE_KEYS[KEY_ENTER], "RESUME", "START", "ENTER", GOLD)
		_action(PAUSE_KEYS[KEY_O], "REBIND", "LB", _k(KEY_O), MINT)
		_action(PAUSE_KEYS[KEY_H], "GUIDE", "Y", _k(KEY_H))
		_toggles()
	else:
		var action := "VS CPU" if n < 2 else "DUEL" if n == 2 else "FREE FOR ALL" if n == 3 else "2V2"
		if n >= 2 and not pilots:
			action = "WATCH CPUS"
		var source := controls.seats[controls.cursor].source
		if source in [Controls.CPU, Controls.EMPTY]:
			_action(KEYPAD[KEY_C], "- CPU" if source == Controls.CPU else "+ CPU", "RB", _k(KEY_C), SOCKET)
			_bot(Vector2(655, 454), CRATE)
		elif n == 4 and pilots < n:
			_dpad(Vector2(523, 454), "LR")
			text("PICK", 554, 447, 2, GOLD)
			_bot(Vector2(621, 454), GOLD)
			text("CPU TO JOIN", 642, 447, 2, GOLD)
		else:
			text("P%d READY" % (controls.cursor + 1), 640, 449, 2, PAINT[controls.cursor], MID)
		if pilots:
			_action(KEYPAD[KEY_G], "LEAVE", "B", _k(KEY_G), SOCKET)
		var join := "JOIN / FIND" if pilots else "JOIN"
		if source == Controls.CPU:
			join = "TAKE P%d" % (controls.cursor + 1)
			if pilots:
				join += " / FIND"
		elif n == 4:
			join = "FIND ME"
		_action(KEYPAD[KEY_F], join, "A", _k(KEY_F), MINT)
		_action(KEYPAD[KEY_ENTER], "MODIFIERS", "START", "ENTER", GOLD)
		text(action, 640, 625, 2, INK, MID)
		_pair_key(n)


func _pause_header() -> void:
	var arena := series.arena
	text("ON BREAK", 640, 97, 7, PAPER, MID)
	text(DISTRICTS[arena.route], 130, 99, 3, PAPER)
	text("SEED %06d" % arena.map_seed, 130, 129, 2, MUTED)
	var prize := arena.special()
	var icon := Vector2(902, 113)
	if arena.world:
		world_glyph(icon, arena.world)
		text("%s  %dS" % [Rules.WORLD_NAMES[arena.world], ceili(arena.world_left)], 929, 106, 2, VIOLET)
	elif prize:
		PunchClock.paint(self, icon, VIOLET if prize.world else GOLD, 1.0 - prize.cooldown / prize.charge_time, 0.0)
		var family := Powers.family(prize.power)
		if prize.world:
			world_glyph(icon, prize.world)
			text(Rules.WORLD_NAMES[prize.world], 938, 106, 2, VIOLET)
		elif family:
			emblem(family, icon, FAMILY_INK[family])
			text(Powers.HEROES[family], 938, 99, 2, GOLD)
			text("%s / %s" % [Powers.PATTERNS[Powers.pattern(prize.power)], Powers.EFFECTS[Powers.effect(prize.power)]], 938, 125, 2, PAPER)
			if prize.shield:
				shield_badge(Vector2(1070, 106), GOLD)
		else:
			shield_badge(icon, GOLD)
			text("SHIELD", 938, 106, 2, GOLD)
	var caller := controls.seat_of(break_owner)
	if break_owner == Controls.EMPTY:
		text("OPEN BREAK  /  ANY PLAYER RESUMES", 640, 180, 2, MUTED, MID)
	elif caller >= 0:
		text("P%d'S BREAK  /  P%d RESUMES OR ENDS THE SHIFT" % [caller + 1, caller + 1], 640, 180, 2, PAINT[caller], MID)
	else:
		text("ONLY THE DEVICE THAT PAUSED RESUMES OR ENDS THE SHIFT", 640, 180, 2, MUTED, MID)
	var hint := "SELECT A PASS TO READ ITS SUIT"
	if controls.humans().size() < series.players.size():
		hint = "SELECT A CPU TO JOIN WITH A NEW DEVICE"
	text(hint, 640, 202, 2, MUTED, MID)


func _terms() -> void:
	if not notice.is_empty():
		text(notice, 640, 226, 2, GOLD, MID)
		return
	if paused:
		text(Series.MODE_NAMES[mode], 140, 226, 2, GOLD)
	elif options.start_shield:
		shield_badge(Vector2(159, 233), GOLD)
		text("SHIELDED", 178, 226, 2, GOLD)
	else:
		text("ONE HIT KO", 148, 226, 2, GOLD)
	if not paused:
		_cell_preview(Vector2(350, 233), options.ammo, MINT)
	var goal: String = GOALS[mode]
	var icon := Vector2(614 - goal.length() * 6, 233)
	if mode == Series.Mode.PAY:
		envelope(icon)
	elif mode in [Series.Mode.RUN, Series.Mode.DESK]:
		stop_mark(icon, mode == Series.Mode.RUN, LIME)
	text(goal, 640, 226, 2, PAPER, MID)
	text(_limit(), 1134, 226, 2, MINT, RIGHT)


func _limit() -> String:
	var limit := "FIRST TO %d" % Series.TO_WIN if mode == Series.Mode.LAST else "%d MAPS" % Series.MAPS
	var delay := options.return_delay(mode)
	if delay:
		var maps := Series.MAPS if mode == Series.Mode.SLAYER else Series.JOB_MAPS
		limit = "%d X %dS   %dS RETURN" % [maps, options.seconds, delay]
	return limit


func _toggles() -> void:
	var color := PAPER if COMMON[KEY_F11].has_point(controls.pointer) else MUTED
	text("F11", 515, 694, 2, color, RIGHT)
	for dx: int in [-1, 1]:
		for dy: int in [-1, 1]:
			box(540 + dx * 9 - 4, 701 + dy * 8 - 1, 8, 3, color)
			box(540 + dx * 12 - 1, 701 + dy * 6 - 3, 3, 6, color)
	color = PAPER if COMMON[KEY_M].has_point(controls.pointer) else MUTED
	text(_k(KEY_M), 730, 694, 2, color)
	for i: int in 4:
		box(754 + i * 4, 697 - i * 2, 4, 8 + i * 4, color)
	if AudioServer.is_bus_mute(0):
		_cross_out(Vector2(783, 701), ROSE)
	else:
		for r: int in [9, 15]:
			draw_arc(Vector2(768, 701), r, -0.7, 0.7, 6, color, 3)


func _team_preview(spare: bool) -> Controls:
	# Route on detached seats: use the visible pad numbers as IDs, reserving 0 for a newcomer.
	var preview := Controls.new()
	preview.cursor = controls.cursor
	for id: int in 4:
		var seat := controls.seats[id]
		preview.seats[id].source = seat.pad_number if seat.source >= 0 else seat.source
	preview.teams(0 if spare else Controls.WASD)
	return preview


func _spare_pair(at: Vector2, pilot: int, preview: Controls) -> void:
	var side := preview.humans()[0] % 2
	var seat := controls.seats[pilot]
	var suit := options.start_form if options.start_form != Rules.RANDOM_FORM else 0
	box(at.x - 123, at.y + 45, 246, 4, PAINT[side])
	for id: int in [side, side + 2]:
		var center := at + Vector2(-71 if id < 2 else 71, 19)
		worker(center + Vector2(-35, 18), id, suit, 1, Pose.IDLE)
		var device := center + Vector2(26, 12)
		text("P%d" % (id + 1), device.x, center.y - 24, 3, PAINT[id], MID)
		if preview.seats[id].source == 0:
			text("+", device.x - 23, device.y - 7, 2, GOLD, MID)
			_gamepad(device + Vector2(10, 0), GOLD)
		elif seat.source == Controls.WASD:
			_keyboard(device)
		else:
			_gamepad(device - Vector2(10, 0), PAPER)
			text(str(seat.pad_number), device.x + 22, device.y - 7, 2, STOCK, MID)


func _pair_key(n: int) -> void:
	var pilots := controls.humans()
	var rect: Rect2 = KEYPAD[KEY_T]
	var at := rect.get_center()
	var spare_only := n == 4 and pilots.size() < 2
	var show_spare := controls.seats[controls.cursor].source == Controls.CPU if n == 4 else not pilots.is_empty()
	if show_spare:
		var hint := at if spare_only else Vector2(1090, 99)
		if not spare_only:
			plate(hint.x - 140, hint.y - 54, 280, 116, INK, 12)
		var preview := _team_preview(true)
		var joined := preview.seats.find_custom(func(seat: Controls.Seat) -> bool: return seat.source == 0)
		text("NEW PAD", hint.x - 87, hint.y - 35, 2, GOLD, MID)
		_dpad(hint + Vector2(-20, -28), "UP")
		text("JOIN P%d" % (joined + 1), hint.x + 66, hint.y - 38, 3, STOCK, MID)
		if pilots.size() == 1:
			_spare_pair(hint, pilots[0], preview)
		else:
			_team_icons(hint + Vector2(0, 17), preview)
	if spare_only:
		return
	var split := pilots.size() == 2 and n == 4 and pilots[0] % 2 == pilots[1] % 2
	var mix := n == 4 and pilots.size() > 2
	var prompt := "FILL 2V2"
	if pilots.size() == 2:
		prompt = "FACE OFF" if split else "TEAM UP"
	elif mix:
		prompt = "MIX TEAMS"
	_face(rect, STEEL)
	var seated_pad := pilots.size() > 1 or (pilots.size() == 1 and controls.seats[pilots[0]].source >= 0)
	if seated_pad:
		text("SEATED", at.x - 95, at.y - 33, 2, STOCK, MID)
	text(prompt, at.x + (44 if seated_pad else 0), at.y - 36, 3, PAPER, MID)
	var offset := 49
	if pilots.is_empty():
		_binding(at + Vector2(-82, 16), "UP", _k(KEY_T))
	elif not seated_pad:
		_key_hint(at + Vector2(-82, 16), _k(KEY_T))
		offset = 24
	else:
		_gamepad(at + Vector2(-115, 16), PAPER)
		var up := at + Vector2(-72, 16)
		box(up.x - 8, up.y - 18, 16, 36, INK)
		box(up.x - 18, up.y - 8, 36, 16, INK)
		for row: int in 6:
			box(up.x - 2 - row * 2, up.y - 14 + row * 2, 4 + row * 4, 2, GOLD)
		box(up.x - 4, up.y - 2, 8, 14, GOLD)
		_key_hint(at + Vector2(-35, 16), _k(KEY_T))
		offset = 60
	_team_icons(at + Vector2(offset, 16), _team_preview(false))


func _team_icons(center: Vector2, preview: Controls) -> void:
	for side: int in 2:
		var x := center.x + (side * 2 - 1) * 43
		var tint: Color = PAINT[side]
		plate(x - 34, center.y - 16, 68, 32, INK, 5)
		box(x - 29, center.y + 12, 58, 4, tint)
		for partner: int in 2:
			var pos := Vector2(x - 15 + partner * 30, center.y - 2)
			var device := preview.seats[side + 2 * partner].source
			if device == Controls.CPU:
				_bot(pos, tint)
			elif device == Controls.WASD and controls.humans().is_empty():
				box(pos.x - 5, pos.y - 10, 10, 10, STOCK)
				plate(pos.x - 9, pos.y + 2, 18, 8, STOCK, 3)
			elif device == Controls.WASD:
				box(pos.x - 12, pos.y - 8, 24, 16, PAPER)
				for key: int in 4:
					box(pos.x - 9 + key * 5, pos.y - 5, 3, 3, INK)
				box(pos.x - 7, pos.y + 2, 14, 3, INK)
			else:
				box(pos.x - 10, pos.y - 10, 20, 20, GOLD if device == 0 else STOCK)
				text("+" if device == 0 else str(device), pos.x, pos.y - 7, 2, INK, MID)


func _rack(n: int) -> void:
	box(124, 275, 1032, 146, STEEL)
	if n == 4:
		for side: int in 2:
			var x := 380 + 520 * side
			var c: Color = PAINT[side]
			plate(x - 256, 247, 512, 175, c, 9)
			text(TEAM[side], x, 252, 3, INK, MID)
			for offset: int in [-128, 128]:
				box(x + offset - 4, 260, 8, 18, INK)
				box(x - 128 if offset < 0 else x + 30, 260, 98, 4, INK)
		plate(607, 246, 66, 32, INK, 9)
		text("VS", 640, 252, 3, GOLD, MID)
		box(636, 276, 8, 146, INK)
	var order := controls.card_order()
	for slot: int in 4:
		_pass(card_rect(slot), order[slot])
	if n != 4:
		box(124, 412, 1032, 9, INK)
		box(124, 421, 1032, 3, RIM)
	for slot: int in 4:
		var id: int = order[slot]
		var rect := card_rect(slot)
		var x := rect.get_center().x
		if n != 4:
			box(x - 108, 412, 216, 3, PAINT[id] if controls.seats[id].source != Controls.EMPTY else STEEL)
		if controls.cursor == id:
			if n == 4:
				plate(x - 20, 406, 40, 18, INK, 4)
			for row: int in 5:
				box(x - 13 + row * 3, 416 - row * 3, 26 - row * 6, 3, GOLD)


func _pass(rect: Rect2, id: int) -> void:
	var active := controls.cursor == id
	var seat := controls.seats[id]
	var joined := seat.source != Controls.EMPTY
	var cpu := seat.source == Controls.CPU
	var c: Color = PAINT[id]
	var light := minf(1.0, _card_flash[id] * 3.0)
	var travel := 0 if options.still else roundi(16 * maxf(0, _card_flash[id] - 0.55) / 0.2)
	var x := rect.position.x
	var y := rect.position.y + travel
	draw_rect(rect, GOLD if active else PAPER if rect.has_point(controls.pointer) else RIM)
	draw_rect(rect.grow(-3), INK)
	var human := joined and not cpu
	if joined:
		var stock := STOCK.lerp(c, light * 0.35) if human else STEEL
		plate(x + 8, y + 7, 232, 127 - travel, stock, 13)
		box(x + 8, y + 25, 7, 93, c)
		box(x + 19, y + 12, 122, 111, INK)
	else:
		box(x + 8, y + 7, 232, 115, SOCKET)
		box(x + 8, y + 122, 232, 12, STEEL)
		for i: int in 12:
			box(x + 16 + i * 19, y + 125, 7, 5, INK)
	halo(Vector2(x + 80, y + 74), 65, Color(c, 0.32))
	var family := options.start_form if options.start_form != Rules.RANDOM_FORM else 0
	if paused and joined:
		family = Powers.family(series.fighters[series.players.find(id)].power)
	var pose := Pose.CAST if light > 0.1 else Pose.IDLE
	worker(Vector2(x + 80, y + 111), id, family, 1 if x < 640 else -1, pose, 5)
	text("P%d" % (id + 1), x + 190, y + 27, 5, INK if human else c, MID)
	if not joined:
		if paused:
			_lock(Vector2(x + 190, y + 91), MUTED)
		else:
			var tint := GOLD if active else MUTED
			box(x + 176, y + 88, 28, 7, tint)
			box(x + 187, y + 78, 7, 27, tint)
		return
	box(x + 146, y + 77, 88, 32, INK)
	if cpu:
		_bot(Vector2(x + 168, y + 93), c)
		text("CPU", x + 205, y + 86, 2, PAPER, MID)
	elif seat.source >= 0:
		_gamepad(Vector2(x + 172, y + 93), PAPER)
		box(x + 199, y + 79, 32, 28, STOCK)
		text(str(seat.pad_number), x + 215, y + 83, 3, INK, MID)
	else:
		_keyboard(Vector2(x + 190, y + 93))


func _gamepad(at: Vector2, color: Color) -> void:
	plate(at.x - 18, at.y - 9, 36, 16, color, 4)
	for side: int in [-1, 1]:
		box(at.x + side * 16 - 4, at.y - 4, 8, 14, color)
	box(at.x - 14, at.y - 2, 10, 3, INK)
	box(at.x - 11, at.y - 5, 4, 9, INK)
	box(at.x + 6, at.y, 4, 4, INK)
	box(at.x + 11, at.y - 5, 4, 4, INK)


func _keyboard(at: Vector2) -> void:
	box(at.x - 31, at.y - 10, 41, 20, PAPER)
	for i: int in 6:
		for row: int in 2:
			box(at.x - 28 + i * 6, at.y - 7 + row * 5, 4, 3, INK)
	box(at.x - 20, at.y + 4, 19, 3, INK)
	plate(at.x + 16, at.y - 10, 15, 20, PAPER, 3)
	box(at.x + 22, at.y - 9, 3, 7, INK)


func _guide() -> void:
	box(0, 0, 1280, 720, Color("060817bd"))
	_machine(40)
	var reader := controls.guide_seat()
	var rows := guide_rows(controls.seats[reader].layout)
	text("P%d CONTROLS" % (reader + 1), 640, 78, 6, PAINT[reader], MID)
	var moves := ["MOVE", "JUMP X2", "DROP", "AIM", "SHOOT", "DASH"]
	var poses := [Pose.STRIDE, Pose.LEAP, Pose.PASS, Pose.IDLE, Pose.CAST, Pose.RUSH]
	box(124, 148, 1032, 247, SOCKET)
	_gamepad(Vector2(174, 305), MINT)
	_keyboard(Vector2(174, 360))
	for i: int in moves.size():
		var x := 291 + i * 155
		worker(Vector2(x, 222), i % 4, 0, 1, poses[i], 3)
		if i == 3:
			ring(Vector2(x + 42, 192), 10, PAPER)
			cross_at(Vector2(x + 42, 192), 14, MINT)
		elif i == 2:
			box(x - 38, 180, 76, 5, RIM)
		elif i == 4:
			kite(Vector2(x + 51, 202), 8, GOLD)
		text(moves[i], x, 241, 3, GOLD, MID)
		text(rows[Bindings.Side.PAD][i + 1], x, 298, 2, MINT, MID)
		text(rows[Bindings.Side.DESK][i + 1], x, 353, 2, PAPER, MID)
	box(142, 331, 995, 2, STEEL)
	_cell_preview(Vector2(257, 438), options.ammo, MINT)
	text("ONE CELL PER SHOT", 257, 487, 2, PAPER, MID)
	text("BLUE CRATES REFILL", 257, 518, 2, CRATE, MID)
	worker(Vector2(640, 469), 0, 0, 1, Pose.RUSH, 4)
	text("DASH INTO A SHOT", 640, 487, 2, GOLD, MID)
	text("AT THE LAST MOMENT FOR +1", 640, 518, 2, PAPER, MID)
	box(1036, 411, 8, 64, RIM)
	for i: int in 4:
		box(1036, 416 + i * 16, 8, 6, PAPER)
	worker(Vector2(997, 470), 2, 0, 1, Pose.CLING if options.climb else Pose.LEAP, 3)
	text("CLIMB: PRESS IN AT WALL" if options.climb else "JUMP OFF STRIPES", 980, 487, 2, PAPER, MID)
	text("ALL EDGES WRAP", 980, 518, 2, MINT, MID)
	text("FIGHTERS: %s / PAD A OR X   JOIN     ESC / BACK   PAUSE" % _k(KEY_F), 640, 561, 2, MUTED, MID)
	_action(GUIDE_BACK, "BACK", "B", "ESC", GOLD)


func _inspect_pass() -> void:
	box(124, 486, 1032, 65, SOCKET)
	var body := series.fighters[series.players.find(controls.cursor)]
	var family := Powers.family(body.power)
	var color: Color = PAINT[body.id]
	text("P%d" % (body.id + 1), 165, 507, 3, color)
	emblem(family, Vector2(250, 518), FAMILY_INK[family], 1.5)
	text(Powers.HEROES[family], 276, 511, 2, PAPER)
	if body.power:
		pattern_mark(Vector2(459, 518), Powers.pattern(body.power), GOLD)
		text(Powers.PATTERNS[Powers.pattern(body.power)], 486, 511, 2, PAPER)
		effect_mark(Vector2(639, 518), Powers.effect(body.power))
		text(Powers.EFFECTS[Powers.effect(body.power)], 667, 511, 2, PAPER)
	if not body.hp:
		text("KO", 1060, 511, 2, MUTED)
		return
	if body.shielded:
		shield_badge(Vector2(803, 518), GOLD)
	if series.carrying(body):
		envelope(Vector2(860, 518))
	_ammo(body, Vector2(948, 518))


static func _k(code: Key) -> String:
	# Menu keys are fixed by position; show the letter printed on this keyboard.
	return Bindings.key_name(code)


static func guide_rows(layout: Bindings) -> Array:
	# The keyboard and gamepad rows of the controls guide. Columns sit about ten
	# letters apart, so every cell stays within GUIDE_WIDTH, MOVE within MOVE_WIDTH.
	# MOVE pairs left with right, so each side shows only its first binding.
	var desk := Bindings.Side.DESK
	var pad := Bindings.Side.PAD
	var pad_move := "D-PAD"
	var pad_left := _shown(layout, pad, 0, false)
	var pad_right := _shown(layout, pad, 1, false)
	if pad_left != "LEFT" or pad_right != "RIGHT":
		pad_move = _pair(pad_left, pad_right, MOVE_WIDTH - 5)
	var desk_move := _pair(_shown(layout, desk, 0, false), _shown(layout, desk, 1, false), MOVE_WIDTH)
	return [
		["KB+MOUSE", desk_move, _shown(layout, desk, 2),
			_shown(layout, desk, 3), "MOUSE", _shown(layout, desk, 4), _shown(layout, desk, 5)],
		["GAMEPAD", "LS / " + pad_move, _shown(layout, pad, 2), _shown(layout, pad, 3), "RIGHT STICK",
			_shown(layout, pad, 4), _shown(layout, pad, 5)],
	]


static func _shown(layout: Bindings, side: int, row: int, both := true) -> String:
	# One action's bindings, triggers first as the guide always listed them.
	var names: Array[String] = []
	for slot: int in Bindings.SLOTS[side]:
		var input := layout.code(side, row, slot)
		if input == Bindings.NONE:
			continue
		var name := Bindings.describe(side, input).trim_prefix("DPAD ")
		if side == Bindings.Side.PAD and input & Bindings.TRIGGER:
			names.push_front(name)
		else:
			names.append(name)
	if names.is_empty():
		return "--"
	if both and names.size() > 1 and (names[0] + " / " + names[1]).length() <= GUIDE_WIDTH:
		return names[0] + " / " + names[1]
	return Bindings.fit(names[0], GUIDE_WIDTH)


static func _pair(first: String, second: String, width: int) -> String:
	for joined: String in [first + " / " + second, first + "/" + second]:
		if joined.length() <= width:
			return joined
	var half := (width - 1) / 2
	return Bindings.fit(first, half) + "/" + Bindings.fit(second, width - 1 - half)


func _scoreboard() -> void:
	var actors := series.fighters
	var n := actors.size()
	var center := 640
	if n == 4:
		box(12, 5, 514, 3, MINT.darkened(0.46))
		box(754, 5, 514, 3, ROSE.darkened(0.46))
		for i: int in 4:
			_status(actors[i], [12, 854, 222, 1064][i])
		_score(432, 0)
		_score(754, 1)
	elif n == 3:
		center = 155
		for i: int in 3:
			_status(actors[i], 294 + 326 * i)
			_score(504 + 326 * i, actors[i].id)
	else:
		_status(actors[0], 18)
		_status(actors[1], 1058)
		_score(228, actors[0].id)
		_score(958, actors[1].id)
	_counter(center)


func _timer_dial(at: Vector2, tint: Color, radius: int) -> void:
	ring(at, radius, tint, 3)
	box(at.x - 1, at.y - radius + 3, 3, radius - 2, tint)
	box(at.x - 1, at.y - 1, radius - 2, 3, tint)


func _counter(x: int) -> void:
	var world := series.arena.world
	var y := 31 if world else 44
	plate(x - 108, 10, 216, 68, SOCKET)
	if mode == Series.Mode.LAST:
		text("MAP %02d" % series.map, x - 52, y - 7, 2, PAPER, MID)
	elif mode == Series.Mode.SLAYER:
		text("MAP %d/%d" % [series.map, series.map_limit], x - 52, y - 7, 2, PAPER, MID)
	else:
		if mode == Series.Mode.PAY:
			envelope(Vector2(x - 81, y))
		else:
			stop_mark(Vector2(x - 81, y), mode == Series.Mode.RUN, LIME)
		text("%d/%d" % [series.map, series.map_limit], x - 34, y - 7, 2, PAPER, MID)
	if series.timed:
		var secs := maxi(0, ceili(series.rules.seconds - series.elapsed - 0.00001))
		plate(x + 3, y - 17, 98, 34, ROSE if secs <= 5 else GOLD)
		_timer_dial(Vector2(x + 28, y), INK, 11)
		text(str(secs), x + 69, y - 10, 3, INK, MID)
	else:
		var limit := "TO %d" % Series.TO_WIN if mode == Series.Mode.LAST else "SLAYER"
		plate(x + 3, y - 17, 98, 34, GOLD)
		var size := 2 if limit.length() > 4 else 3
		text(limit, x + 52, y - size * 3.5, size, INK, MID)
	if world:
		world_glyph(Vector2(x - 30, 63), world)
		_timer_dial(Vector2(x - 3, 63), VIOLET, 9)
		text(str(ceili(series.arena.world_left)), x + 24, 56, 2, VIOLET, MID)
		var reach := roundf(57 * series.arena.world_left / options.duration)
		box(x - 46 - reach, 62, reach, 3, VIOLET)
		box(x + 46, 62, reach, 3, VIOLET)


func _score(x: int, id: int) -> void:
	var color: Color = PAINT[id]
	var pair := series.players.size() == 4
	plate(x, 10, 94, 68, color)
	box(x + 4, 33 if pair else 14, 86, 41 if pair else 60, INK)
	if pair:
		text(TEAM[id], x + 47, 15, 2, INK, MID)
	var paper := PAPER if _stamp[id] > 0 else color
	var depth := 2 if not options.still and _stamp[id] > 0.13 else 0
	var size := 4 if pair or series.scores[id] >= 100 else 5
	text(str(series.scores[id]), x + 47, (54 if pair else 44) - 3.5 * size + depth, size, paper, MID)
	if _stamp[id] > 0:
		box(x + 4, 74, 86, 4, PAPER)


func _bot(at: Vector2, tint: Color) -> void:
	box(at.x - 1, at.y - 7, 2, 5, tint)
	box(at.x - 2, at.y - 8, 4, 3, tint)
	box(at.x - 8, at.y - 3, 16, 10, tint)
	for side: int in [-1, 1]:
		box(at.x + side * 10 - 1, at.y, 2, 5, tint)
		box(at.x + side * 3 - 1, at.y, 3, 4, INK)


func _lock(at: Vector2, tint: Color) -> void:
	box(at.x - 5, at.y - 9, 10, 9, tint)
	box(at.x - 2, at.y - 6, 4, 5, INK)
	box(at.x - 8, at.y - 2, 16, 11, tint)
	box(at.x - 2, at.y, 4, 4, INK)
	box(at.x - 1, at.y + 3, 2, 4, INK)


func _cross_out(at: Vector2, color: Color) -> void:
	for i: int in range(-2, 3):
		box(at.x + i * 3 - 2, at.y + i * 3 - 2, 4, 4, color)
		box(at.x - i * 3 - 2, at.y + i * 3 - 2, 4, 4, color)


func _knockout(body: Fighter, x: int) -> void:
	# The skull replaces the worker, never the owner's numbered badge.
	box(x + 53, 25, 21, 24, PAPER)
	box(x + 49, 29, 29, 16, PAPER)
	for dx: int in [53, 67]:
		box(x + dx, 34, 7, 8, INK)
	box(x + 62, 42, 3, 4, INK)
	for dx: int in [55, 61, 67]:
		box(x + dx, 49, 5, 5, PAPER)
	var source := _ko_source[body.id]
	if source >= 0:
		text("BY", x + 102, 18, 2, MUTED, MID)
		text("P%d" % (source + 1), x + 102, 37, 3, PAINT[source], MID)
	else:
		for i: int in 8:
			box(x + 100 - i * 2, 23 + i * 4, 4 + i * 4, 4, ROSE)
		box(x + 100, 33, 4, 10, INK)
		box(x + 100, 46, 4, 4, INK)
	if series.phase != Series.Phase.PLAY or body.return_in <= 0:
		return
	# Returns resolve before the bell on the final tick.
	if series.elapsed + body.return_in > series.rules.seconds + 0.00001:
		return
	var loop := Vector2(x + 151, 40)
	draw_arc(loop, 10, -PI, PI * 0.7, 14, GOLD, 4)
	for i: int in 4:
		box(loop.x - 17 + i * 2, loop.y - 3 + i * 2, 14 - i * 4, 2, GOLD)
	text(str(ceili(body.return_in - 0.00001)), x + 181, 26, 4, GOLD, MID)
	box(x + 49, 65, 148 * body.return_in / series.rules.return_delay(mode), 5, GOLD)


func _status(body: Fighter, x: int) -> void:
	var color: Color = PAINT[body.id]
	var badge := color if body.hp else STEEL
	var cpu := controls.seats[body.id].source == Controls.CPU
	var y := 33 if cpu else 43
	plate(x, 10, 204, 68, SOCKET)
	if body.id % 2 == 0:
		plate(x + 5, y - 17, 34, 34, badge)
	else:
		draw_circle(Vector2(x + 22, y), 18, badge)
	text(str(body.id + 1), x + 22, y - 10, 3, INK if body.hp else PAPER, MID)
	if cpu:
		_bot(Vector2(x + 22, 64), MUTED)
	if not body.hp:
		_knockout(body, x)
		return
	var family := Powers.family(body.power)
	worker(Vector2(x + 67, 50), body.id, family, 1, Pose.IDLE)
	if series.carrying(body):
		envelope(Vector2(x + 130, 29), 2)
	elif body.power:
		emblem(family, Vector2(x + 105, 29), FAMILY_INK[family], 1.25)
		pattern_mark(Vector2(x + 133, 29), Powers.pattern(body.power), GOLD)
		effect_mark(Vector2(x + 161, 29), Powers.effect(body.power))
	if body.shielded:
		shield_badge(Vector2(x + 188, 29), GOLD)
	_ammo(body, Vector2(x + 55, 62))


func _ammo(body: Fighter, trigger: Vector2) -> void:
	var color: Color = PAINT[body.id]
	cells(trigger + Vector2(14, 0), body.capacity, body.ammo, color, _refill[body.id] > 0)
	if series.carrying(body):
		_lock(trigger, LIME)
		box(trigger.x + 14, trigger.y - 1, cell_span(body.capacity), 3, INK)
	elif not body.ammo:
		_cross_out(trigger, ROSE)
	else:
		kite(trigger, 10, color)
		kite(trigger, 6, PAPER if series.shot_ready(body) else INK)


func _side(id: int) -> String:
	return TEAM[id] if series.players.size() == 4 else "P%d" % (id + 1)


func _callouts() -> void:
	match series.phase:
		Series.Phase.READY:
			var cue: String = Series.MODE_NAMES[mode] if series.map == 1 else "CLOCK IN"
			if mode != Series.Mode.LAST and series.map == series.map_limit:
				cue = "FINAL MAP"
			elif mode == Series.Mode.LAST and series.scores.max() == Series.TO_WIN - 1:
				var leaders := PackedStringArray()
				for id: int in series.sides:
					if series.scores[id] == Series.TO_WIN - 1:
						leaders.append(_side(id))
				cue = "MATCH POINT  " + " + ".join(leaders)
			plate(472, 100, 336, 50, PANEL)
			text(cue, 640, 111 if cue.length() < 18 else 115, 3 if cue.length() < 18 else 2, PAPER, MID)
			_clock_lights()
		Series.Phase.PLAY:
			if series.elapsed < 0.28:
				text("GO!", 155 if series.players.size() == 3 else 640, 110, 6, GOLD, MID)
			if mode == Series.Mode.RUN and series.job.inside:
				text("EXIT AND RE-ENTER", 640, 701, 2, GOLD, MID)
			elif mode == Series.Mode.DESK and series.job.owner == Series.Objective.CONTESTED:
				text("CONTESTED", 640, 701, 2, PAPER, MID)
			elif not series.timed and series.elapsed > Series.WARNING:
				if series.elapsed >= Series.BLACKOUT:
					plate(462, 696, 356, 24, ROSE)
					text("BLACKOUT: GRID IGNORES DASH", 640, 701, 2, INK, MID)
				else:
					plate(530, 696, 220, 24, ROSE)
					text("LAST STAND", 550, 701, 2, INK)
					_timer_dial(Vector2(691, 708), INK, 8)
					text(str(ceili(Series.BLACKOUT - series.elapsed)), 720, 701, 2, INK, MID)
		Series.Phase.RESULT:
			if series.clock < Series.RESULT_GUARD:
				return
			if series.job:
				_slab("MAP %d POINTS" % series.map, _tally(series.job.points), LIME)
			elif mode == Series.Mode.SLAYER:
				_slab("MAP %d KOS" % series.map, _tally(series.map_kos), GOLD)
			else:
				var side := series.round_winner
				var tagline := "CLOCKED OUT" if side < 0 else _side(side) + " SURVIVES"
				var tally := "NO POINT" if side < 0 else _tally(series.scores)
				_slab(tagline, tally, GOLD if side < 0 else PAINT[side])
		Series.Phase.DONE:
			_shift_over()


func _clock_lights() -> void:
	const HALF_RAIL := 156
	const CONTACT := 16
	var opens_at := series.queue_opens_at()
	if series.clock >= opens_at:
		box(640 - HALF_RAIL, 142, HALF_RAIL * 2, 8, GOLD)
		return
	var gap := ceili((HALF_RAIL - CONTACT) * (1.0 - series.clock / opens_at))
	box(640 - HALF_RAIL, 144, HALF_RAIL * 2, 4, MUTED)
	box(640 - gap, 144, gap * 2, 4, STEEL)
	box(640 - gap - CONTACT, 142, CONTACT, 8, PAPER)
	box(640 + gap, 142, CONTACT, 8, PAPER)


func _shift_over() -> void:
	box(0, 0, 1280, 720, Color("060714bd"))
	var win := series.winner
	var tied := win < 0
	var top := 272
	var color: Color = GOLD if tied else PAINT[win]
	var title := "DRAW" if tied else _side(win) + " WINS"
	var units := "%s  /  %d MAPS" % [Series.MODE_NAMES[mode], series.map]
	var pay := "OVERTIME DENIED" if tied else "PAID IN BRAGGING RIGHTS"
	if tied:
		PunchClock.paint(self, Vector2(640, 204), GOLD, 1.0, 0.0 if options.still else time, 6)
		text("=", 640, 185, 5, PAPER, MID)
	else:
		_victory_pose(win, top)
	plate(342, top, 596, 247, INK, 14)
	box(356, top + 11, 568, 218, STOCK)
	box(356, top + 11, 568, 7, Color("c59a75"))
	box(370, top + 23, 540, 75, INK)
	text(title, 640, top + 37, 8, color.darkened(0.62), MID)
	text(title, 640, top + 32, 8, color, MID)
	text(units, 640, top + 111, 2, STEEL, MID)
	var totals := _tally(series.scores)
	text(totals, 640, top + 139, 3 if totals.length() > 22 else 4, INK, MID)
	for i: int in 34:
		box(372 + 16 * i, top + 180, 8, 2, Color("be9271"))
		box(372 + 16 * i, top + 224, 8, 5, INK)
	text(pay, 640, top + 195, 2, STEEL, MID)
	if series.clock < Series.RESULT_GUARD:
		return
	_action(REMATCH, "REMATCH", "START", "ENTER", GOLD)
	_action(LOBBY, "LOBBY", "BACK", "ESC")


func _victory_pose(win: int, floor_y: int) -> void:
	var pair := series.players.size() == 4
	var t := minf(series.clock / 0.28, 1.0)
	var y := floor_y - roundf(14.0 * sin(PI * t))
	var reach := 60.0 + 34.0 * pow(maxf(0.0, 1.0 - 2.0 * t), 2) if pair else 0.0
	var facing := 1.0
	for body: Fighter in series.fighters:
		if body.side != win:
			continue
		var suit: Color = PAINT[body.id]
		var feet := Vector2(640 - facing * reach, y)
		halo(feet - Vector2(0, 48), 112, Color(suit, 0.28))
		worker(feet, body.id, Powers.family(body.power), facing, Pose.LEAP if t < 0.5 else Pose.WIN, 6)
		if pair:
			var x := 640 - facing * 220
			plate(x - 39, floor_y - 78, 78, 53, suit, 9)
			text("P%d" % (body.id + 1), x, floor_y - 69, 5, INK, MID)
		facing = -1.0
	if t >= 0.5:
		var bump := Vector2(640 if pair else 699, y - 40)
		kite(bump, 9, GOLD)
		cross_at(bump, 12, PAPER)


func _tally(values: Array[int]) -> String:
	var items := PackedStringArray()
	for id: int in series.sides:
		items.append("%s %d" % [_side(id), values[id]])
	return "    ".join(items)


func _slab(title: String, sub: String, color: Color) -> void:
	var w := maxf(421, maxf(title.length() * 30 + 60, sub.length() * 12 + 44))
	plate(640 - w * 0.5, 285, w, 113, PANEL, 11)
	box(665 - w * 0.5, 285, w - 50, 4, color)
	text(title, 640, 308, 5, color, MID)
	text(sub, 640, 365, 2, PAPER, MID)
