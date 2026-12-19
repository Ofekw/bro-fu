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
const TEAM := ["AM", "PM"]
const LINEUPS := ["DUEL", "FREE FOR ALL", "2V2   AM VS PM"]
const MODE_TABS := [
	Rect2(250, 181, 246, 34), Rect2(502, 181, 148, 34), Rect2(656, 181, 162, 34),
	Rect2(824, 181, 182, 34), Rect2(1012, 181, 144, 34)
]
const KEYPAD := {
	KEY_TAB: Rect2(124, 181, 120, 34),
	KEY_F: Rect2(124, 430, 288, 34), KEY_C: Rect2(702, 430, 236, 34),
	KEY_G: Rect2(946, 430, 210, 34),
	KEY_O: Rect2(124, 619, 222, 46), KEY_ENTER: Rect2(356, 619, 516, 46),
	KEY_T: Rect2(882, 619, 274, 46), KEY_ESCAPE: Rect2(124, 619, 222, 46),
	KEY_F11: Rect2(420, 686, 224, 28), KEY_M: Rect2(655, 686, 210, 28),
}
const SELECT := Rect2(420, 430, 274, 34)
# Pause has no team key, so the controls editor takes its place.
const PAUSE_CONTROLS := Rect2(882, 619, 274, 46)
# Letters per cell in the controls guide, and in its wider MOVE column.
const GUIDE_WIDTH := 10
const MOVE_WIDTH := 12
# Letters per binding cell on the controls page.
const CELL_LETTERS := 11
const REMATCH := Rect2(356, 523, 568, 52)
const LOBBY := Rect2(458, 585, 364, 38)
const GOALS := [
	"LAST SIDE ALIVE SCORES. FIRST TO 4.",
	"MOST TOTAL KOS AFTER 7 MAPS.",
	"HOLD BETWEEN POSTS. NO RIVALS. +2/S.",
	"CROSS EACH GREEN GATE FOR 1 PT.",
	"CARRY THE CHECK FOR 2 PT/S. NO SHOTS.",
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
var settings: Settings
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


static func card_rect(slot: int) -> Rect2:
	return Rect2(128 + slot * 256 + (8 if slot >= 2 else 0), 278, 248, 137)


func identify(id: int) -> void:
	_card_flash[id] = 0.75


func refresh(dt: float, inputs: Controls, game: Series, rules: Series.Mode, frozen: bool, message: String) -> void:
	time += dt
	controls = inputs
	if series != game:
		_printed.fill(0)
		_stamp.fill(0.0)
	series = game
	mode = rules
	paused = frozen
	notice = message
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
	if settings:
		_house_rules()
		return
	if series:
		_scoreboard()
		if not paused:
			_callouts()
	if paused or not series:
		_desk()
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


func _keycap(rect: Rect2, label: String, face := STEEL, size := 2) -> void:
	var hover := rect.has_point(controls.pointer)
	var top := face.lightened(0.18) if hover else face
	var ink := INK if face.get_luminance() > 0.35 else PAPER
	draw_rect(rect, top.darkened(0.52))
	box(rect.position.x, rect.position.y, rect.size.x, rect.size.y - 4, top)
	box(rect.position.x, rect.position.y, rect.size.x, 2, PAPER if hover else top.lightened(0.24))
	var center := rect.get_center()
	text(label, center.x, center.y - 3.5 * size - 1, size, ink, MID)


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
			var value := settings.value(i)
			text(value, 624, y + 11, 2, INK if selected else MUTED if value == "OFF" else MINT, MID)
		_ticket_preview(draft)
	var hint := settings.hint().to_upper() if notice.is_empty() else notice
	var alert := settings.reset_armed or settings.listening
	text(hint, 640, 568, 2, GOLD if alert else MINT if notice.is_empty() else ROSE, MID)
	var guide := "ARROWS / D-PAD  EDIT"
	if controls_page:
		guide = "ARROWS  PICK SLOT" if settings.editing else "SPACE / Y  EDIT"
	text(guide, 150, 625, 2, PAPER)
	var reset := ("%s/X  AGAIN" if settings.reset_armed else "%s/X  RESET") % _k(KEY_R)
	if controls_page and settings.editing:
		reset = "%s/X  CLEAR" % _k(KEY_R)
	_keycap(Settings.RESET, reset, GOLD if settings.reset_armed else STEEL)
	var editing := controls_page and settings.editing
	_keycap(Settings.CANCEL, "ESC/B  DONE" if editing else "ESC/B  CANCEL")
	_keycap(Settings.SAVE, "ENTER / A   BIND" if editing else "ENTER / A   SAVE", GOLD)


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
		text("1 SPECIAL" if stock else "NO SPECIAL", 959, 367, 3, INK, MID)
		text("2 AMMO CACHES", 959, 420, 2, INK, MID)
		var amount := mini(draft.cache_amount, draft.ammo)
		text("+%d %s   /   %d SEC" % [amount, "SHOT" if amount == 1 else "SHOTS", draft.cache_delay], 959, 449, 2, STEEL, MID)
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
		text(Powers.HEROES[suit], 959, 367, 3, INK, MID)
		for i: int in draft.ammo:
			kite(Vector2(959 + (i - (draft.ammo - 1) * 0.5) * 24, 425), 9, STEEL)
		text("START SHIELDED" if draft.start_shield else "ONE HIT KO", 959, 450, 2, INK, MID)
	box(808, 478, 302, 30, INK)
	var back := draft.return_delay(draft.mode)
	var limits := "%dS MAPS / %dS RETURN" % [draft.seconds, back] if back else "NO RESPAWNS"
	text(limits, 959, 486, 2, MINT, MID)


func _logo() -> void:
	draw_set_transform(Vector2(0, -10))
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


func _desk() -> void:
	var n := controls.lineup().size()
	box(0, 0, 1280, 720, Color("070819cb") if paused else Color("06081739"))
	_machine(162)
	if paused:
		text("ON BREAK", 640, 97, 7, PAPER, MID)
		var caller := controls.seat_of(break_owner)
		if break_owner == Controls.EMPTY:
			text("OPEN BREAK  /  ANY PLAYER RESUMES", 640, 158, 2, MUTED, MID)
		elif caller >= 0:
			text("P%d'S BREAK  /  P%d RESUMES OR ENDS THE SHIFT" % [caller + 1, caller + 1], 640, 158, 2, PAINT[caller], MID)
		else:
			text("ONLY THE DEVICE THAT PAUSED RESUMES OR ENDS THE SHIFT", 640, 158, 2, MUTED, MID)
		if notice.is_empty():
			text("PICK A CPU. JOIN WITH AN UNUSED DEVICE.", 640, 193, 2, MINT, MID)
		else:
			text(notice, 640, 193, 2, GOLD, MID)
		text("YIELD HANDS YOUR FIGHTER TO THE CPU. THE SCORE STAYS.", 640, 226, 2, MUTED, MID)
	else:
		_clock(n)
		_logo()
		_keycap(KEYPAD[KEY_TAB], "TAB / Y")
		for i: int in MODE_TABS.size():
			_keycap(MODE_TABS[i], Series.MODE_NAMES[i], MINT if mode == i else STEEL)
		var goal: String = GOALS[mode]
		var delay := options.return_delay(mode)
		if delay:
			var maps := Series.MAPS if mode == Series.Mode.SLAYER else Series.JOB_MAPS
			goal += "   %d X %dS   RETURN %dS" % [maps, options.seconds, delay]
		var opening := "START SHIELDED" if options.start_shield else "ONE HIT KO"
		text(opening + "   /   " + goal if notice.is_empty() else notice, 640, 226, 2, PAPER if notice.is_empty() else GOLD, MID)
	_rack(n)
	var guard := paused and controls.leave_guard > 0
	_keycap(KEYPAD[KEY_F], ("%s / PAD A,X  TAKE/FIND" if paused else "%s / PAD A,X  JOIN/FIND") % _k(KEY_F))
	_keycap(SELECT, "< SEAT  %s/%s  D-PAD >" % [_k(KEY_A), _k(KEY_D)])
	if paused:
		text("TEAMS LOCKED" if n == 4 else "SEATS LOCKED", 820, 440, 2, MUTED, MID)
		if not guard:
			_keycap(KEYPAD[KEY_G], "%s / B   YIELD" % _k(KEY_G))
			_keycap(KEYPAD[KEY_ESCAPE], "ESC/BACK  LOBBY")
		_keycap(KEYPAD[KEY_ENTER], "ENTER / START   RESUME", GOLD, 3)
		_keycap(PAUSE_CONTROLS, "%s / LB  CONTROLS" % _k(KEY_O), MINT)
	else:
		var action := "VS CPU" if n < 2 else "DUEL" if n == 2 else "FREE FOR ALL" if n == 3 else "2V2"
		if n >= 2 and controls.humans().is_empty():
			action = "WATCH CPUS"
		var cpu := controls.seats[controls.cursor].source == Controls.CPU
		_keycap(KEYPAD[KEY_C], ("%s / RB  - CPU" if cpu else "%s / RB  + CPU") % _k(KEY_C))
		_keycap(KEYPAD[KEY_G], "%s / B   LEAVE" % _k(KEY_G))
		_keycap(KEYPAD[KEY_O], "%s / LB  SETTINGS" % _k(KEY_O), MINT)
		_keycap(KEYPAD[KEY_ENTER], "ENTER / START   " + action, GOLD, 3)
		_pair_key(n)
	_controls()
	text("F11  FULLSCREEN", 532, 694, 2, PAPER if KEYPAD[KEY_F11].has_point(controls.pointer) else MUTED, MID)
	var sound := "OFF" if AudioServer.is_bus_mute(0) else "ON"
	text(_k(KEY_M) + "  SOUND " + sound, 760, 694, 2, PAPER if KEYPAD[KEY_M].has_point(controls.pointer) else MUTED, MID)


func _pair_key(n: int) -> void:
	var pilots := controls.humans()
	var prompt := "FILL 2V2"
	if pilots.size() == 2:
		var together := n == 4 and pilots[0] % 2 == pilots[1] % 2
		prompt = "FACE OFF" if together else "TEAM UP"
	elif n == 4:
		if pilots.size() < 2:
			text("2V2  /  AM VS PM", 1019, 635, 2, MUTED, MID)
			return
		prompt = "MIX TEAMS"
	_keycap(KEYPAD[KEY_T], "%s / PAD UP  " % _k(KEY_T) + prompt, STOCK if pilots.size() >= 2 else STEEL)


func _rack(n: int) -> void:
	if n == 4:
		for side: int in 2:
			var x := 380 + 520 * side
			var c: Color = PAINT[side]
			box(x - 252, 258, 134, 4, c)
			box(x + 118, 258, 134, 4, c)
			text("%s   P%d + P%d" % [TEAM[side], side + 1, side + 3], x, 253, 2, c, MID)
		box(616, 249, 48, 24, INK)
		text("VS", 640, 253, 2, GOLD, MID)
	else:
		text("2P DUEL", 226, 253, 2, GOLD if n == 2 else MUTED, MID)
		text("3P FREE FOR ALL", 490, 253, 2, GOLD if n == 3 else MUTED, MID)
		text("4P  2V2   P1 + P3 VS P2 + P4", 908, 253, 2, MUTED, MID)
	box(124, 275, 1032, 146, STEEL)
	var order := controls.card_order()
	for slot: int in 4:
		_pass(card_rect(slot), order[slot], n == 4)
	box(124, 412, 1032, 9, INK)
	box(124, 421, 1032, 3, RIM)
	for slot: int in 4:
		var id: int = order[slot]
		var rect := card_rect(slot)
		var x := rect.get_center().x
		box(x - 108, 412, 216, 3, PAINT[id] if controls.seats[id].source != Controls.EMPTY else STEEL)
		if controls.cursor == id:
			for row: int in 5:
				box(x - 13 + row * 3, 416 - row * 3, 26 - row * 6, 3, GOLD)


func _pass(rect: Rect2, id: int, teams: bool) -> void:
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
	var ink := INK if human else PAPER if joined else MUTED
	if joined:
		var stock := STOCK.lerp(c, light * 0.35) if human else STEEL
		plate(x + 8, y + 7, 232, 127 - travel, stock, 13)
		box(x + 8, y + 25, 7, 93, c)
		box(x + 21, y + 17, 101, 96, INK)
		for i: int in 9:
			box(x + 123 + i * 12, y + 13, 6, 4, INK if i == id * 2 else stock.darkened(0.23))
		halo(Vector2(x + 72, y + 74), 68, Color(c, 0.28))
	else:
		box(x + 8, y + 7, 232, 115, SOCKET)
		box(x + 8, y + 122, 232, 12, RIM)
		for i: int in 12:
			box(x + 16 + i * 19, y + 125, 7, 5, INK)
	var family := options.start_form if options.start_form != Rules.RANDOM_FORM else 0
	if paused and joined:
		family = Powers.family(series.fighters[series.players.find(id)].power)
	var pose := Pose.CAST if light > 0.1 else Pose.IDLE
	worker(Vector2(x + 71, y + 105), id, family, 1, pose, 4)
	if not joined:
		box(x + 11, y + 10, 110, 108, Color("10142785"))
	text("P%d" % (id + 1), x + 132, y + 27, 4, INK if human else c)
	if teams:
		box(x + 184, y + 29, 43, 24, INK)
		text(TEAM[id % 2], x + 206, y + 34, 2, PAINT[id % 2], MID)
	var label := "PAD %d" % seat.pad_number if seat.source >= 0 else seat.label()
	text(label, x + 132, y + 66, 2, ink)
	var status := "READY" if joined else "JOIN"
	if paused:
		status = "COVER" if cpu else "IN PLAY" if joined else "LOCKED"
	if joined:
		box(x + 128, y + 91, 102, 22, INK)
	text(status, x + 179, y + 95, 2, c if joined else MUTED, MID)


func _controls() -> void:
	box(124, 473, 1032, 136, SOCKET)
	var columns := [210, 383, 535, 660, 811, 968, 1090]
	# Each player keeps their own layout; the guide shows whoever pressed something last.
	var reader := controls.guide_seat()
	var keys := [["P%d KEYS" % (reader + 1), "MOVE", "JUMP X2", "DROP", "AIM", "SHOOT", "DASH"]]
	keys.append_array(guide_rows(controls.seats[reader].layout))
	for row: int in keys.size():
		for col: int in columns.size():
			var ink: Color = MUTED if row == 0 else GOLD if col == 6 else PAPER
			if row == 0 and col == 0:
				ink = PAINT[reader]
			text(keys[row][col], columns[col], 482 + row * 23, 2, ink, MID)
	box(149, 550, 982, 2, STEEL)
	var ammo := "1 SHOT" if options.ammo == 1 else "%d SHOTS" % options.ammo
	text(ammo + " EACH.  RELOAD AT BLUE CRATES OR DASH JUST BEFORE IMPACT.", 640, 562, 2, MINT, MID)
	var rail := "CLIMB STRIPES: HOLD IN AIR OR TAP IN AT BASE" if options.climb else "JUMP OFF STRIPED WALLS"
	text(rail + "   /   ALL FOUR EDGES WRAP", 640, 586, 2, MUTED, MID)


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
	box(center - 110, 10, 220, 53, SOCKET)
	text(Series.MODE_NAMES[mode], center, 16, 2, PAPER, MID)
	var counter := "MAP %02d" % series.map
	var limit := "TO 4" if mode == Series.Mode.LAST else "OF 7"
	var tint := GOLD
	if series.timed:
		var secs := maxi(0, ceili(series.rules.seconds - series.elapsed - 0.00001))
		counter = "MAP %d/%d" % [series.map, series.map_limit]
		limit = "%02dS" % secs
		if secs <= 5:
			tint = ROSE
	box(center - 105, 35, 132, 26, INK)
	box(center + 31, 35, 74, 26, tint)
	text(counter, center - 39, 41, 2, GOLD, MID)
	text(limit, center + 68, 41, 2, INK, MID)
	for end: int in [-1, 1]:
		box(center - 39 + end * 63, 46, 3, 5, RIM)
	if series.arena.world:
		var effect := "%s  %02d" % [Rules.WORLD_NAMES[series.arena.world], ceili(series.arena.world_left)]
		plate(center - 126, 64, 252, 22, Color("d8a1ff"), 4)
		text(effect, center, 68, 2, INK, MID)


func _score(x: int, id: int) -> void:
	var color: Color = PAINT[id]
	var what: String = TEAM[id] if series.players.size() == 4 else "KO" if mode == Series.Mode.SLAYER else "PT"
	box(x, 11, 94, 52, color)
	box(x + 33, 15, 57, 44, INK)
	text(what, x + 17, 31, 2, INK, MID)
	var small := series.scores[id] >= 100
	var paper := PAPER if _stamp[id] > 0 else color
	var depth := 2 if not options.still and _stamp[id] > 0.13 else 0
	text(str(series.scores[id]), x + 62, (27 if small else 23) + depth, 3 if small else 4, paper, MID)
	if _stamp[id] > 0:
		box(x + 33, 56, 57, 3, PAPER)


func _status(body: Fighter, x: int) -> void:
	var color: Color = PAINT[body.id]
	var alive := body.hp > 0
	var cpu := controls.seats[body.id].source == Controls.CPU
	box(x, 11, 204, 52, SOCKET)
	if body.id % 2 == 0:
		plate(x + 4, 16, 39, 42, color if alive else STEEL)
	else:
		draw_circle(Vector2(x + 23, 37), 20, color if alive else STEEL)
	text("P%d" % (body.id + 1), x + 23, 30, 2, INK if alive else MUTED, MID)
	if alive:
		text(Powers.HEROES[Powers.family(body.power)], x + 52, 21, 2, PAPER)
	elif body.return_in > 0 and series.phase == Series.Phase.PLAY:
		text("BACK %dS" % ceili(body.return_in), x + 52, 21, 2, GOLD)
	elif body.ko_by >= 0:
		text("KO BY", x + 52, 21, 2, MUTED)
		text("P%d" % (body.ko_by + 1), x + 124, 21, 2, PAINT[body.ko_by])
	else:
		text("OUT", x + 52, 21, 2, MUTED)
	if cpu:
		text("CPU", x + 197, 21, 2, color, RIGHT)
	if series.carrying(body):
		box(x + 52, 37, 114, 21, LIME)
		text("NO SHOTS", x + 109, 41, 2, INK, MID)
		if body.shielded:
			shield_badge(Vector2(x + 181, 48), GOLD)
	elif alive:
		var stamp := Vector2(x + 60, 48)
		var charge := color if body.ammo else MUTED
		kite(stamp, 8, charge)
		kite(stamp, 5, PAPER if series.shot_ready(body) else INK)
		var count := "%d SHOTS" % body.ammo if body.ammo > 1 else "1 SHOT" if body.ammo else "EMPTY"
		text(count, x + 75, 41, 2, charge)
		if body.shielded:
			shield_badge(Vector2(x + 181, 48), GOLD)
	else:
		for i: int in 12:
			box(x + 52 + i * 12, 45, 7, 5, STEEL)
	if body.power and alive:
		var traits := "%s / %s" % [Powers.PATTERNS[Powers.pattern(body.power)], Powers.EFFECTS[Powers.effect(body.power)]]
		plate(x + 13, 64, 178, 22, Color("080918dd"), 4)
		text(traits, x + 102, 68, 2, FAMILY_INK[Powers.family(body.power)], MID)


func _side(id: int) -> String:
	return TEAM[id] if series.players.size() == 4 else "P%d" % (id + 1)


func _callouts() -> void:
	match series.phase:
		Series.Phase.READY:
			var title: String = LINEUPS[series.players.size() - 2]
			var cue := "CLOCK IN"
			if mode != Series.Mode.LAST and series.map == series.map_limit:
				cue = "FINAL MAP"
			elif mode == Series.Mode.LAST and series.scores.max() == Series.TO_WIN - 1:
				title = "MATCH POINT"
				var leaders := PackedStringArray()
				for id: int in series.sides:
					if series.scores[id] == Series.TO_WIN - 1:
						leaders.append(_side(id))
				cue = " + ".join(leaders)
			plate(472, 99, 336, 70, PANEL)
			text(title, 640, 111, 3, PAPER, MID)
			text("MAP %02d   /   %s" % [series.map, cue], 640, 143, 2, GOLD, MID)
			_clock_lights()
		Series.Phase.PLAY:
			if series.elapsed < 0.28:
				text("GO!", 155 if series.players.size() == 3 else 640, 110, 6, GOLD, MID)
			if series.job:
				_job_call()
			elif not series.timed and series.elapsed > Series.WARNING:
				var label := "LAST STAND  /  %02d" % ceili(Series.BLACKOUT - series.elapsed)
				if series.elapsed >= Series.BLACKOUT:
					label = "BLACKOUT  /  NO GUARD"
				plate(482, 696, 316, 24, ROSE)
				text(label, 640, 701, 2, INK, MID)
		Series.Phase.RESULT:
			if series.clock < Series.RESULT_GUARD:
				return
			if series.job:
				_slab("MAP %02d POINTS" % series.map, _tally(series.job.points), LIME)
			elif mode == Series.Mode.SLAYER:
				_slab("MAP %02d KOS" % series.map, _tally(series.map_kos), GOLD)
			else:
				var side := series.round_winner
				var tagline := "CLOCKED OUT" if side < 0 else _side(side) + " SURVIVES"
				var tally := "NO POINT" if side < 0 else _tally(series.scores)
				_slab(tagline, tally, GOLD if side < 0 else PAINT[side])
		Series.Phase.DONE:
			_shift_over()


func _job_call() -> void:
	var job := series.job
	var message: String
	var color := LIME
	match mode:
		Series.Mode.DESK:
			if job.owner >= 0:
				message = "%s HOLDS   +2 PER SECOND" % _side(job.owner)
				color = PAINT[job.owner]
			else:
				message = "CONTESTED   NO POINTS" if job.owner == Series.Objective.CONTESTED else "HOLD BETWEEN POSTS WITHOUT RIVALS"
		Series.Mode.RUN:
			message = "CROSS THE GREEN GATE   +1"
			if job.inside:
				message = "INSIDE? EXIT AND RE-ENTER"
		Series.Mode.PAY:
			message = "GRAB THE PAYCHECK"
			if job.carrier:
				message = "P%d CARRIES   +2/S   NO SHOTS" % (job.carrier.id + 1)
				color = PAINT[job.carrier.id]
	text(message, 640, 701, 2, color, MID)


func _clock_lights() -> void:
	const HALF_RAIL := 156
	const CONTACT := 16
	var opens_at := series.queue_opens_at()
	if series.clock >= opens_at:
		box(640 - HALF_RAIL, 160, HALF_RAIL * 2, 8, GOLD)
		return
	var gap := ceili((HALF_RAIL - CONTACT) * (1.0 - series.clock / opens_at))
	box(640 - HALF_RAIL, 162, HALF_RAIL * 2, 4, MUTED)
	box(640 - gap, 162, gap * 2, 4, STEEL)
	box(640 - gap - CONTACT, 160, CONTACT, 8, PAPER)
	box(640 + gap, 160, CONTACT, 8, PAPER)


func _shift_over() -> void:
	box(0, 90, 1280, 630, Color("060714bd"))
	var win := series.winner
	var tied := win < 0
	var top := 272
	var color: Color = GOLD if tied else PAINT[win]
	var title := "DRAW" if tied else _side(win) + " WINS"
	var units := "TOTAL KOS ACROSS %d MAPS" % series.map if mode == Series.Mode.SLAYER else "SURVIVAL POINTS  /  FIRST TO %d" % Series.TO_WIN
	if series.job:
		units = "%s POINTS ACROSS %d MAPS" % [Series.MODE_NAMES[mode], series.map]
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
	text("SHIFT OVER  /  " + pay, 640, top + 195, 2, STEEL, MID)
	if series.clock < Series.RESULT_GUARD:
		return
	_keycap(REMATCH, "ENTER / START   REMATCH", GOLD, 3)
	_keycap(LOBBY, "ESC / BACK   LOBBY")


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
