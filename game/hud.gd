extends "res://game/crew.gd"

const Controls = preload("res://game/controls.gd")
const Fighter = preload("res://game/fighter.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Settings = preload("res://game/settings.gd")
const PANEL := Color("101427f5")
const STEEL := Color("303959")
const TEAM := ["AM", "PM"]
const LINEUPS := ["DUEL", "FREE FOR ALL", "2V2   AM VS PM"]
const MODE_TABS := [
	Rect2(252, 190, 246, 32), Rect2(502, 190, 148, 32), Rect2(654, 190, 164, 32),
	Rect2(822, 190, 184, 32), Rect2(1010, 190, 148, 32)
]
const GOALS := [
	"LAST SIDE ALIVE SCORES. FIRST TO 4.",
	"MOST TOTAL KOS AFTER 7 MAPS.",
	"HOLD THE LIT ROOF WITHOUT RIVALS.",
	"RACE THROUGH THE GREEN GATES.",
	"CARRY THE CHECK. NO SHOOTING WITH IT.",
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
var series: Series
var paused := false
var mode: Series.Mode
var notice := ""
var time := 0.0
var _card_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]


func identify(id: int) -> void:
	_card_flash[id] = 0.75


func refresh(dt: float, inputs: Controls, game: Series, rules: Series.Mode, frozen: bool, message: String) -> void:
	time += dt
	controls = inputs
	series = game
	mode = rules
	paused = frozen
	notice = message
	for id: int in _card_flash.size():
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


func _house_rules() -> void:
	box(0, 0, 1280, 720, Color("060817ad"))
	plate(104, 42, 1072, 630, PANEL, 18)
	text("HOUSE RULES", 154, 74, 5, PAPER)
	text("TAB / RB   NEXT      Q / LB   PREV", 1128, 90, 2, MUTED, RIGHT)
	for i: int in Settings.TABS.size():
		var x := 150 + i * 196
		plate(x, 130, 192, 37, MINT if i == settings.page else STEEL)
		text(Settings.TABS[i], x + 96, 141, 2, INK if i == settings.page else PAPER, MID)
	var draft := settings.draft
	for i: int in settings.count():
		var y := 182 + i * 40
		var selected := i == settings.index
		if selected:
			plate(150, y, 604, 36, GOLD)
			text("<", 514, y + 11, 2, INK)
			text(">", 721, y + 11, 2, INK)
		text(settings.label(i), 174, y + 11, 2, INK if selected else PAPER)
		var value := settings.value(i)
		text(value, 624, y + 11, 2, INK if selected else MUTED if value == "OFF" else MINT, MID)
	for i: int in 24:
		box(783, 184 + 15 * i, 2, 7, STEEL)
	var suit := settings.index if settings.page == Settings.Page.FORMS and settings.index else draft.start_form
	var id := int(time * 0.4) % 4 if suit == Rules.RANDOM_FORM else 0
	if suit == Rules.RANDOM_FORM:
		suit = 1 + int(time * 0.4) % Powers.FAMILIES
	halo(Vector2(961, 291), 154, Color(PAINT[id], 0.17))
	worker(Vector2(961, 343), id, suit, 1, Pose.IDLE if int(time * 2) % 4 else Pose.CAST, 7)
	box(878, 343, 166, 4, MINT)
	text(Powers.HEROES[suit], 961, 368, 3, FAMILY_INK[suit], MID)
	for i: int in draft.ammo:
		kite(Vector2(961 + (i - (draft.ammo - 1) * 0.5) * 24, 418), 9, MINT)
	text("SHIELD" if draft.start_shield else "ONE HIT KO", 961, 448, 2, GOLD, MID)
	var live := draft.shield or draft.forms != 0 or draft.worlds != 0
	text("2 CRATES  /  " + ("1 SPECIAL" if live else "NO SPECIAL"), 961, 494, 2, PAPER, MID)
	box(150, 550, 978, 2, STEEL)
	text(settings.hint().to_upper() if notice.is_empty() else notice, 640, 572, 2, MINT if notice.is_empty() else ROSE, MID)
	text("ARROWS / D-PAD   EDIT", 150, 626, 2, PAPER)
	text("R/X  RESET    ESC/B  CANCEL", 624, 626, 2, PAPER, MID)
	plate(874, 613, 254, 40, GOLD)
	text("ENTER / A   SAVE", 1001, 626, 2, INK, MID)


func _logo() -> void:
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


func _desk() -> void:
	var n := controls.lineup().size()
	box(0, 0, 1280, 720, Color("070819cb") if paused else Color("06081757"))
	if paused:
		text("ON BREAK", 640, 113, 7, PAPER, MID)
		if notice.is_empty():
			text("SELECT A CPU SEAT. JOIN WITH AN UNUSED DEVICE.", 640, 197, 2, MINT, MID)
		else:
			text(notice, 640, 197, 2, GOLD, MID)
		if controls.leave_guard <= 0.0:
			text("YIELD YOUR SEAT TO CPU WITH G / PAD B.", 640, 227, 2, MUTED, MID)
	else:
		_logo()
		plate(116, 187, 1048, 38, INK, 9)
		text("TAB / Y", 184, 199, 2, GOLD, MID)
		for i: int in MODE_TABS.size():
			var tab: Rect2 = MODE_TABS[i]
			plate(tab.position.x, tab.position.y, tab.size.x, tab.size.y, MINT if mode == i else STEEL)
			text(Series.MODE_NAMES[i], tab.get_center().x, 199, 2, INK if mode == i else PAPER, MID)
		var rules: String = GOALS[mode]
		if mode == Series.Mode.SLAYER and options.respawn:
			rules = "RETURN IN %dS. MOST KOS IN 7 X %dS." % [options.respawn, options.seconds]
		elif mode >= Series.Mode.DESK:
			rules += "  %d X %dS. RETURN %dS." % [Series.JOB_MAPS, options.seconds, options.respawn if options.respawn else 2]
		var opening := "START SHIELDED.  " if options.start_shield else "ONE HIT KO.  "
		text(opening + rules, 640, 232, 2, PAPER, MID)
		plate(415, 251, 450, 24, INK)
		text("4 SEATS = 2V2", 431, 256, 2, PAPER)
		text("P1 + P3", 613, 256, 2, MINT)
		text("VS", 720, 256, 2, PAPER)
		text("P2 + P4", 767, 256, 2, ROSE)
	for i: int in 4:
		_pass(143 + i * 252, 286, i, n == 4)
	plate(116, 439, 1048, 37, INK)
	if paused:
		var lobby := "    LOBBY  ESC / BACK" if controls.leave_guard <= 0.0 else ""
		text("SELECT  A/D OR D-PAD    TAKE/FIND  F / PAD A OR X" + lobby, 640, 451, 2, PAPER, MID)
	else:
		text("JOIN/FIND  F OR PAD A/X", 143, 451, 2, PAPER)
		text("PICK SEAT  A/D OR D-PAD", 640, 451, 2, GOLD, MID)
		text("CPU  C/RB   LEAVE  G/B", 1136, 451, 2, PAPER, RIGHT)
	_controls()
	plate(339, 633, 602, 50, INK, 10)
	plate(344, 633, 592, 44, GOLD if n >= 2 else PAPER, 10)
	var action: String = "ENTER / START    " + LINEUPS[n - 2] if n >= 2 else "JOIN OR ADD CPU"
	if paused:
		text("ENTER / START    RESUME", 640, 648, 2, INK, MID)
	elif notice.is_empty():
		text(action, 640, 645, 3, INK, MID)
	elif n >= 2:
		text(action, 640, 638, 2, INK, MID)
		text(notice, 640, 658, 2, INK, MID)
	else:
		text(notice, 640, 648, 2, INK, MID)
	if not paused:
		plate(959, 636, 205, 38, MINT)
		text("O / LB SETTINGS", 1061, 648, 2, INK, MID)
	text("F11  FULLSCREEN      M  SOUND", 640, 694, 2, MUTED, MID)


func _pass(x: int, y: int, id: int, teams: bool) -> void:
	var active := controls.cursor == id
	var seat := controls.seats[id]
	var joined := seat.source != Controls.EMPTY
	var c: Color = PAINT[id]
	var edge := c if joined else STEEL
	var light := minf(1.0, _card_flash[id] * 3.0)
	plate(x, y + 5, 237, 138, Color("060918a0"), 11)
	plate(x, y, 237, 138, GOLD if active else edge, 11)
	plate(x + 3, y + 3, 231, 132, PANEL.lerp(c, light * 0.22), 9)
	box(x + 9, y + 11, 5, 116, c if joined else STEEL)
	if active:
		kite(Vector2(x + 120, y), 7, GOLD)
	halo(Vector2(x + 67, y + 71), 75, Color(c, 0.28 if joined else 0.11))
	var lift := 3 if int(time * 3 + id) % 2 == 0 else 0
	var pose := Pose.CAST if joined and lift == 0 else Pose.IDLE
	worker(Vector2(x + 68, y + 106 - lift), id, 0, 1.0, pose, 4)
	if not joined:
		box(x + 15, y + 20, 100, 94, Color("10142780"))
	if light > 0:
		plate(x + 111, y + 14, 62, 44, c.lerp(PAPER, light * 0.6))
	text("P%d" % (id + 1), x + 120, y + 22, 4, INK if light > 0 else c)
	if teams:
		text(TEAM[id % 2], x + 216, y + 29, 2, PAINT[id % 2], RIGHT)
	text(seat.label(), x + 120, y + 65, 2, PAPER if joined else MUTED)
	var status := "READY" if joined else "JOIN"
	if paused:
		status = "COVER" if seat.source == Controls.CPU else "IN PLAY" if joined else "LOCKED"
	text(status, x + 120, y + 94, 2, c if joined else MUTED)
	for i: int in 14:
		box(x + 120 + i * 7, y + 119, 2 if (i + id) % 3 else 5, 6, edge)


func _controls() -> void:
	plate(116, 483, 1048, 142, Color("090c20f7"), 8)
	var columns := [210, 383, 535, 660, 811, 968, 1090]
	var keys := [
		["INPUT", "MOVE", "JUMP X2", "DROP", "AIM", "SHOOT", "DASH"],
		["KB+MOUSE", "A / D", "W", "S", "MOUSE", "L CLICK", "SPACE"],
		["GAMEPAD", "LS / D-PAD", "A", "DOWN", "RIGHT STICK", "RT / R2", "B"],
	]
	for row: int in keys.size():
		for col: int in columns.size():
			text(keys[row][col], columns[col], 493 + row * 24, 2, MUTED if row == 0 else PAPER, MID)
	box(149, 564, 982, 2, STEEL)
	var ammo := "1 SHOT" if options.ammo == 1 else "%d SHOTS" % options.ammo
	text(ammo + " EACH.  RELOAD AT CRATES OR DASH JUST BEFORE IMPACT.", 640, 575, 2, MINT, MID)
	var rail := "CLIMB STRIPES: HOLD IN AIR OR TAP IN AT BASE" if options.climb else "JUMP OFF STRIPED WALLS"
	text(rail + "    /    ALL FOUR EDGES WRAP", 640, 598, 2, GOLD, MID)


func _scoreboard() -> void:
	var actors := series.fighters
	var n := actors.size()
	var center := 640
	if n == 4:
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
	plate(center - 112, 11, 224, 52, PANEL, 8)
	text(Series.MODE_NAMES[mode], center, 19, 2, PAPER, MID)
	var counter := "MAP  %02d" % series.map
	counter += "   TO 4" if mode == Series.Mode.LAST else " / 07"
	if series.timed:
		counter = "MAP %d/%d    %02dS" % [series.map, series.map_limit, maxi(0, ceili(series.rules.seconds - series.elapsed - 0.00001))]
	text(counter, center, 41, 2, GOLD, MID)
	if series.arena.world:
		var effect := "%s  %02d" % [Rules.WORLD_NAMES[series.arena.world], ceili(series.arena.world_left)]
		plate(center - 126, 64, 252, 22, Color("d8a1ff"), 4)
		text(effect, center, 68, 2, INK, MID)


func _score(x: int, id: int) -> void:
	var color: Color = PAINT[id]
	var what: String = TEAM[id] if series.players.size() == 4 else "KO" if mode == Series.Mode.SLAYER else "PT"
	plate(x, 11, 94, 52, color, 8)
	text(what, x + 10, 31, 2, INK)
	var small := series.scores[id] >= 100
	text(str(series.scores[id]), x + 65, 27 if small else 23, 3 if small else 4, INK, MID)


func _status(body: Fighter, x: int) -> void:
	var color: Color = PAINT[body.id]
	var alive := body.hp > 0
	var cpu := controls.seats[body.id].source == Controls.CPU
	plate(x, 11, 204, 52, PANEL, 8)
	plate(x + 4, 15, 39, 44, color if alive else STEEL)
	text("P%d" % (body.id + 1), x + 23, 30, 2, INK if alive else MUTED, MID)
	if alive:
		text(Powers.HEROES[Powers.family(body.power)], x + 52, 21, 2, PAPER)
	elif body.return_in > 0 and series.phase == Series.Phase.PLAY:
		text("BACK IN %d" % ceili(body.return_in), x + 52, 21, 2, GOLD)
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
				message = "CONTESTED   NO POINTS" if job.owner == Series.Objective.CONTESTED else "HOLD THE LIT ROOF ALONE"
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
	var top := 218 if tied else 273
	var color: Color = GOLD if tied else PAINT[win]
	var title := "DRAW" if tied else _side(win) + " WINS"
	var units := "TOTAL KOS ACROSS %d MAPS" % series.map if mode == Series.Mode.SLAYER else "SURVIVAL POINTS  /  FIRST TO %d" % Series.TO_WIN
	if series.job:
		units = "%s POINTS ACROSS %d MAPS" % [Series.MODE_NAMES[mode], series.map]
	var pay := "OVERTIME DENIED" if tied else "PAID IN BRAGGING RIGHTS"
	if not tied:
		_victory_pose(win, top)
	plate(356, top, 568, 211, PANEL, 12)
	box(368, top, 544, 6, color)
	text(title, 640, top + 29, 8, color.darkened(0.62), MID)
	text(title, 640, top + 24, 8, color, MID)
	text(units, 640, top + 99, 2, PAPER, MID)
	var totals := _tally(series.scores)
	text(totals, 640, top + 126, 3 if totals.length() > 22 else 4, PAPER, MID)
	for i: int in 34:
		box(372 + 16 * i, top + 170, 8, 2, STEEL)
	text("SHIFT OVER  /  " + pay, 640, top + 185, 2, MUTED, MID)
	if series.clock < Series.RESULT_GUARD:
		return
	plate(356, top + 239, 568, 52, GOLD, 9)
	text("ENTER / START   REMATCH", 640, top + 255, 3, INK, MID)
	text("ESC / BACK   LOBBY", 640, top + 312, 2, PAPER, MID)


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
		worker(feet, body.id, Powers.family(body.power), facing, Pose.LEAP if t < 0.5 else Pose.CAST, 6)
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
	var w := maxf(421, title.length() * 30 + 60)
	plate(640 - w * 0.5, 285, w, 113, PANEL, 11)
	box(665 - w * 0.5, 285, w - 50, 4, color)
	text(title, 640, 308, 5, color, MID)
	text(sub, 640, 365, 2, PAPER, MID)
