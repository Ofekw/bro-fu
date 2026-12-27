extends Node2D

const Arena = preload("res://game/arena.gd")
const Bindings = preload("res://game/bindings.gd")
const Blades = preload("res://game/view/blades.gd")
const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Field = preload("res://game/field.gd")
const Fighter = preload("res://game/fighter.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Hud = preload("res://game/hud.gd")
const Look = preload("res://game/view/look.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Rules = preload("res://game/rules.gd")
const Rumble = preload("res://game/rumble.gd")
const Series = preload("res://game/series.gd")
const Settings = preload("res://game/settings.gd")
const Sound = preload("res://game/sound.gd")
const Stage = preload("res://game/view/stage.gd")
const Ui = preload("res://game/ui/ui.gd")
const Page = Controls.Page
# How long B has to be held to leave the controls guide, where a short press is a move to try.
const LEAVES := 0.45
# How many seconds of a match somebody has to touch the keyboard, if a gamepad is waiting for a fighter.
const LATE := 5.0
# Rules that the page's address or the command line can ask for, and with what. A later one wins.
const ASKED := {
	"tilt=0": [&"tilt", Rules.Tilt.NEVER], "tilt=1": [&"tilt", Rules.Tilt.ALWAYS], "fall=1": [&"tilt", Rules.Tilt.FALLS],
	"onecut=1": [&"disarms", false],
	"skill=0": [&"skill", Rules.Skill.CHILLER], "skill=1": [&"skill", Rules.Skill.TRY_HARD], "skill=2": [&"skill", Rules.Skill.CRACKED],
}

# Who the four are, as a game has last said it. The next one in the same process still knows it by that.
static var _cast: Array[int] = []

# Which game people get who don't ask for one: with swords, or with guns as it was before. ?guns=1 and --guns=1 always bring
# the one with guns. Tests that mean a certain one say so before the node enters the tree.
var swords := true
# What the page's address or the command line asks for, such as "guns=1". Tests put their own in before that, too.
var asked := _options()
# Draws the match in 3D. For the old flat look, turn it off before the node enters the tree or
# ask with ?view=2d on the web and "-- --view=2d" on the desktop.
var stage_3d := true
# Draws the rock and everything fixed to it in 3D too. ?rock=flat or --rock=flat goes back to flat.
var rock_3d := true
# -1 follows the map, 0 forces day and 1 forces night. ?night=1 and --night=1 ask too.
var stage_night := -1
# -1 lets the weather come and go. Any other number picks one of the hour's, for good: ?weather=1 or --weather=1.
var stage_weather := -1
# Two players hardly fire in Gold Rush unless they can throw the gold, so without that it takes a third.
var gold_for_two := false
# Takes the fallen apart in 3D. ?blood=flat and --blood=flat go back to the flat picture's blood.
var blood_3d := true
var stage: Stage
var controls := Controls.new()
var page := Page.TITLE
var modifier := 0
var settings_path := "user://house-rules.cfg"
var controls_path := "user://controls.cfg"
var rules := Rules.new()
# The rules that aren't the player's own choice, for example because the address asks for them: what they are now and what
# they were before.
var _lent: Dictionary[StringName, Array] = {}
var settings: Settings
var guide := false
# The gamepad that is holding B there, and for how long already.
var _leaver := Controls.EMPTY
var _leaving := 0.0
# How many seconds the fighting has gone on in this match.
var _played := 0.0
var series: Series
var mode: Series.Mode:
	get: return rules.mode
var next_seed := randi_range(0, 999999)
var paused := false
# The device that called the break, or EMPTY when any player may resume or leave.
var pause_owner := Controls.EMPTY
var muted := false
var notice := ""
var notice_time := 0.0
var _brains: Array[Cpu] = []
var field: Field
var hud: Hud
var _sound: Sound
var _rumble: Rumble
var _blades: Blades
var _start_guard := 0.0
var _preset_rejected := false
# Like the preset: only a Settings save may replace a controls file that failed to load.
var _controls_rejected := false
var _layouts_moved := false
# Who people had chosen to be when that was last saved.
var _chosen: Array[int] = []
# The seat an unseated device took by opening Settings, given back on cancel.
var _settings_join := -1
var _settings_cursor := 0


func _ready() -> void:
	if not settings_path.is_empty() and FileAccess.file_exists(settings_path):
		var error := rules.read_from(settings_path)
		if error != OK:
			_preset_rejected = true
			push_warning("Could not read house rules: " + error_string(error))
			_note("BAD SETTINGS FILE / USING DEFAULTS")
	rules.swords = rules.swords or _asked_for("swords=1") or (swords and not _asked_for("guns=1"))
	for option: String in ASKED:
		if _asked_for(option):
			_lend(ASKED[option][0], ASKED[option][1])
	if rules.swords:
		# Which ways the canyon may turn is only up to the settings in the game with guns.
		_lend(&"worlds", Rules.ALL_WORLDS)
	if rules.mode not in Rules.modes(rules.swords):
		rules.mode = Rules.Mode.LAST
	if rules.swords != Bindings.swords:
		Bindings.swords = rules.swords
		for seat: Controls.Seat in controls.seats:
			seat.layout.reset()
	var with_guns := ""
	if rules.swords and not controls_path.is_empty():
		# Other buttons, so they're saved in a file of their own.
		with_guns = controls_path
		controls_path = controls_path.get_base_dir().path_join("sword-controls.cfg")
	if not controls_path.is_empty() and FileAccess.file_exists(controls_path):
		var loaded := Controls.load_layouts(controls_path)
		if loaded.is_empty():
			_controls_rejected = true
			push_warning("Could not read controls: " + controls_path)
			_note("BAD SETTINGS AND CONTROLS FILES / USING DEFAULTS" if _preset_rejected
				else "BAD CONTROLS FILE / USING DEFAULTS")
		else:
			controls.rebind(loaded)
			if loaded.any(func(layout: Bindings) -> bool: return layout.repairs > 0):
				_note("BAD SETTINGS FILE / SOME CONTROLS REPAIRED" if _preset_rejected
					else "SOME CONTROLS REPAIRED")
	elif not with_guns.is_empty() and FileAccess.file_exists(with_guns):
		# Until there's one, everybody has the keys they chose for the game with guns. A gamepad's buttons are new to all.
		var known := Controls.load_layouts(with_guns)
		for id: int in known.size():
			controls.seats[id].layout.take_keys(known[id])
	if rules.swords:
		controls.choices = Roster.LIST.size()
		controls.usual.assign(Roster.SEATS)
		_load_bros()
	_chosen = controls.picks()
	_recast()
	# Before anybody shows them or lets them speak.
	controls.seat_identified.connect(func(_id: int) -> void: _recast())
	controls.layouts_moved.connect(func() -> void: _layouts_moved = true)
	Input.joy_connection_changed.connect(_pad_changed)
	controls.pads.assign(Input.get_connected_joypads())
	for seat: Controls.Seat in controls.seats:
		seat.pilot_changed.connect(_pilot_changed.bind(seat))
	if _asked_for("view=2d"):
		stage_3d = false
	# The flat HUD needs a strip of its own.
	Arena.strip = 0.0 if stage_3d else 88.0
	if DisplayServer.get_name() != "headless":
		if stage_3d:
			if stage_night < 0:
				stage_night = 1 if _asked_for("night=1") else 0 if _asked_for("night=0") else -1
			for i: int in Look.HILLS.size():
				if _asked_for("hills=" + Look.HILLS[i]):
					Look.hills = i
			stage = Stage.new()
			stage.night_choice = stage_night
			for i: int in 4:
				if stage_weather < 0 and _asked_for("weather=%d" % i):
					stage_weather = i
			stage.weather.choice = stage_weather
			stage.blood_3d = blood_3d and not _asked_for("blood=flat")
			stage.solid = rock_3d and not _asked_for("rock=flat")
			# The menus stand in the stage, so they join it before it gets everything ready to draw.
			var ui := Ui.new()
			ui.stage = stage
			hud = ui
			add_child(stage)
			field = stage.overlay
		else:
			field = Field.new()
			add_child(field)
			hud = Hud.new()
		if rules.swords:
			_blades = Blades.new()
			_blades.in_3d = stage_3d
			add_child(_blades)
		_show_match()
		add_child(hud)
		controls.seat_identified.connect(hud.identify)
		_sound = Sound.new()
		_sound.debris = field.debris
		if stage and stage.gore:
			stage.gore.slapped.connect(_sound.slap)
		if hud is Ui:
			(hud as Ui).crumbled.connect(_sound.stone)
			(hud as Ui).acted.connect(_sound.act)
		add_child(_sound)
		controls.seat_identified.connect(func(id: int) -> void: _sound.greet(id, id % 2 if controls.pairs() else id))
		_rumble = Rumble.new(controls)
		controls.seat_identified.connect(_rumble.greet)


static func _options() -> PackedStringArray:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("location.search", true)).trim_prefix("?").split("&")
	var options := PackedStringArray()
	for argument: String in OS.get_cmdline_user_args():
		options.append(argument.trim_prefix("--"))
	return options


func _asked_for(option: String) -> bool:
	return option in asked


# Plays with a rule that the page's address asks for. That counts until somebody changes it, and it's never saved.
func _lend(key: StringName, value: Variant) -> void:
	_lent[key] = [value, _lent[key][1] if key in _lent else rules.get(key)]
	rules.set(key, value)


# These rules as they belong in the file, so without what's only lent.
func _owned(given: Rules) -> Rules:
	var kept := given.duplicate() as Rules
	for key: StringName in _lent:
		if kept.get(key) == _lent[key][0]:
			kept.set(key, _lent[key][1])
	return kept


# Without a series, the view shows the backdrop for the title and lobby.
func _show_match() -> void:
	if stage:
		stage.show_match(series)
	elif field:
		field.show_match(series)
	if _blades:
		_blades.show_match(series)


func _input(event: InputEvent) -> void:
	var device := Settings.device_of(event)
	var touched := controls.meets(event)
	if touched and not series and (guide or settings):
		controls.wake(device, false) # They get their fighter once this closes.
	if guide:
		_guide_input(event)
		return
	if settings:
		_settings_input(event)
		return
	controls.solo = rules.solo
	if controls.seat_of(device) < 0:
		if touched and _lets_in(event, device):
			return
		if device == Controls.WASD and _running() and _types_in(event):
			return
	var cue: Controls.Cue
	var menu := not series or paused or series.phase == Series.Phase.DONE
	var seating := stage != null and not series and page == Page.FIGHTERS and event.is_pressed()
	var stand_ins: Array[int] = []
	controls.spare = -1
	if seating:
		stand_ins = (hud as Ui).standing()
		var next := Ui.Fighters.newcomer(controls)
		if next >= 0:
			controls.cursor = next # Whoever joins comes in where the sign is.
		if controls.choices:
			controls.spare = Ui.Fighters.spare(controls, _needed())
	var chosen := controls.cursor
	var people := controls.humans().size()
	if menu and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		controls.pointer = event.position
		cue = _menu_click(event.position)
		controls.note_press(Controls.WASD)
	elif not series:
		cue = controls.setup_input(event, page)
		if seating and cue == Controls.Cue.SELECT:
			# The seats went by their numbers, but here people look along the line-up.
			var cards := controls.card_order()
			_walk(chosen, 1 if cards[posmod(cards.find(chosen) + 1, 4)] == controls.cursor else -1)
	else:
		if paused and _asks(event):
			_offer(device)
		cue = controls.feed(event, false, paused)
	if controls.solo != rules.solo:
		rules.solo = controls.solo
		_save_setup()
	if _layouts_moved:
		_save_moved_layouts()
	if controls.picks() != _chosen:
		_save_bros()
	if seating and cue in [Controls.Cue.JOIN, Controls.Cue.LEAVE]:
		if cue == Controls.Cue.JOIN and controls.humans().size() == people and chosen not in stand_ins:
			_fill(stand_ins) # The new computer player comes on top of those already standing there.
		_choose_next()
	if cue == Controls.Cue.SOLO and controls.lineup() not in [[], [controls.seat_of(device)]]:
		return # It's for one person, and somebody else has a seat.
	if cue == Controls.Cue.SKILL and not Ui.Fighters.leveled(controls, _needed()):
		return # Only people fight here.
	if series and series.phase == Series.Phase.DONE and series.clock < Series.RESULT_GUARD and cue in [Controls.Cue.START, Controls.Cue.BACK]:
		return
	if cue == Controls.Cue.BACK and controls.leave_guard > 0.0:
		return
	if cue == Controls.Cue.START and series:
		if _start_guard > 0.0 or (not paused and series.phase == Series.Phase.READY):
			return
		if not paused and series.phase == Series.Phase.RESULT and series.clock < Series.RESULT_GUARD:
			return
	if _would_pause(cue) and not _may_pause(device):
		return # A controller with no fighter can't stop the match; it waits for a break to join.
	if paused and cue in [Controls.Cue.START, Controls.Cue.BACK] and not _runs_break(device):
		var who := _break_owner_name()
		_note("ONLY %s CAN RESUME" % who if cue == Controls.Cue.START else "ONLY %s CAN END THE MATCH" % who)
		_press(Controls.Cue.OCCUPIED)
		return
	if paused and cue == Controls.Cue.LEAVE and pause_owner != Controls.EMPTY and controls.seats[controls.cursor].returning_source == pause_owner:
		pause_owner = Controls.EMPTY # The owner left, so anyone may run the break now.
	_press(cue)
	match cue:
		Controls.Cue.GUIDE:
			guide = true
		Controls.Cue.SETTINGS:
			_open_settings(device)
		Controls.Cue.MODE, Controls.Cue.NEXT, Controls.Cue.PREVIOUS:
			var step := -1 if cue == Controls.Cue.PREVIOUS else 1
			if page == Page.MODIFIERS:
				modifier = posmod(modifier + step, Rules.WORLD_NAMES.size() - 1)
			else:
				rules.mode = _next_mode(step)
				_save_setup()
		Controls.Cue.TOGGLE:
			rules.worlds ^= 1 << modifier
			_save_setup()
		Controls.Cue.SKILL:
			rules.skill = posmod(rules.skill + 1, Rules.SKILL_NAMES.size()) as Rules.Skill
			_save_setup()
		Controls.Cue.START, Controls.Cue.SOLO:
			if not series and (page == Page.FIGHTERS or cue == Controls.Cue.SOLO):
				if controls.deserted() and controls.claim_open(device) >= 0:
					# Whoever clicks through the menus may well play with a gamepad.
					controls.dealt = device == Controls.WASD
				if controls.lineup().size() < 2 and not seating:
					controls.complete_duel(device)
				_fill(Ui.Fighters.stand_ins(controls, _needed()))
			if not series and page != _last_page() and cue != Controls.Cue.SOLO:
				page = (page + 1) as Page
				notice_time = 0.0
				_gather(device)
				return
			_start_guard = 0.18
			if paused:
				_set_pause(false)
			elif not series or series.phase == Series.Phase.DONE:
				_start()
			elif series.phase == Series.Phase.RESULT:
				series.advance_result()
			else:
				_set_pause(true, device)
		Controls.Cue.BACK:
			_start_guard = 0.0
			if series and (paused or series.phase == Series.Phase.DONE):
				series = null
				page = Page.FIGHTERS
				_show_match()
				_set_pause(false)
				controls.drop_dealt(_needed())
				_gather(device)
			elif series:
				_set_pause(true, device)
			elif page != Page.TITLE:
				if page == Page.FIGHTERS:
					controls.release_kept()
				page = (page - 1) as Page
				notice_time = 0.0
				_gather(device)
		Controls.Cue.FULLSCREEN:
			_fullscreen()
		Controls.Cue.SOUND:
			_mute()
		Controls.Cue.NEED_DEVICE:
			var ways := "PAD A" if controls.seat_of(Controls.WASD) >= 0 else "%s OR PAD A" % Bindings.key_name(KEY_F)
			_note("A NEW PLAYER TAKES OVER WITH " + ways)
		Controls.Cue.CAST:
			notice_time = 0.0
		Controls.Cue.OCCUPIED:
			var occupied := controls.lineup().size()
			if not paused and occupied < 4:
				_note("OCCUPIED  /  SELECT AN OPEN SEAT")
			elif controls.humans().size() < occupied:
				_note("P%d TAKEN  /  SELECT A CPU" % (controls.cursor + 1))
			else:
				_note("ALL SEATS TAKEN")
		Controls.Cue.JOIN, Controls.Cue.LEAVE, Controls.Cue.SELECT:
			notice_time = 0.0
			if cue != Controls.Cue.SELECT:
				_gather() # Somebody may be waiting for a place.


# The page the match starts from. A sword fight has no twists to pick, so nothing comes after its fighters.
func _last_page() -> Page:
	return Page.FIGHTERS if rules.swords else Page.MODIFIERS


# Whether a fight is going on, or about to.
func _running() -> bool:
	return series != null and not paused and series.phase != Series.Phase.DONE


# Somebody touches a gamepad that has no fighter. Whatever they press, it gets them one, so two people can't end up in a
# match with only one of them playing. It says whether that's all this press does.
func _lets_in(event: InputEvent, device: int) -> bool:
	var button: int = event.button_index if event is InputEventJoypadButton else JOY_BUTTON_INVALID
	# Whoever left has to ask. In a fight any button does, but not a stick that's bumped while their gamepad lies about.
	var asks: bool = button != JOY_BUTTON_INVALID if _running() else button in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START]
	if controls.has_left(device) and not asks:
		return false
	var id := controls.awaits(device)
	var goes_on := false
	if _running():
		if id < 0:
			id = controls.seat_for(device, _standing_first())
		if id < 0 and _abandoned():
			id = _hand_over()
	elif paused:
		if button in [JOY_BUTTON_A, JOY_BUTTON_X]:
			return false
		goes_on = button in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_Y]
		if id < 0:
			id = Hud.PausePage.newcomer(controls)
	elif series:
		if button == JOY_BUTTON_BACK:
			controls.wake(device)
			return false
		id = _next_seat(device)
	elif page < Page.FIGHTERS:
		controls.wake(device) # The page after next gives everyone their fighter.
		return false
	else:
		if page == Page.FIGHTERS and button in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_DPAD_UP]:
			return false
		goes_on = button in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_DOWN]
		if id < 0:
			id = Ui.Fighters.newcomer(controls) if page == Page.FIGHTERS else _next_seat(device)
	if id < 0:
		if _running() and not controls.is_awake(device):
			_note("ALL SEATS TAKEN" if controls.humans().size() == 4 else "YOU'RE IN THE NEXT MATCH")
		controls.wake(device)
		return false
	controls.take(event, id, not series or series.phase == Series.Phase.DONE)
	_press(Controls.Cue.JOIN)
	notice_time = 0.0
	if series and series.phase == Series.Phase.DONE:
		_note("P%d IS IN THE NEXT MATCH" % (controls.seat_of(device) + 1))
	elif not series:
		if page == Page.MODIFIERS:
			_note("P%d IS IN" % (controls.seat_of(device) + 1))
		elif stage:
			_choose_next()
		_gather()
	return not goes_on


# Somebody types in the middle of a fight, and the keyboard has no fighter. Any button for a move takes back the one it
# had. For a computer player's they have to ask. It says whether they have one now.
func _types_in(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventMouseButton) or not event.is_pressed() or event.is_echo():
		return false
	var own := controls.awaits(Controls.WASD)
	var id := own if own >= 0 else controls.seat_for(Controls.WASD, _standing_first())
	if id < 0:
		return false
	var asks: bool = event is InputEventKey and Bindings.key_of(event) == KEY_F
	var plays := controls.seats[id].layout.bits(Bindings.Side.DESK, Bindings.code_of(event, Bindings.Side.DESK)) != 0
	if asks or (plays and own >= 0):
		controls.take(event, id, false)
		_press(Controls.Cue.JOIN)
		notice_time = 0.0
		return true
	if plays:
		_note("%s TAKES OVER A COMPUTER PLAYER" % Bindings.key_name(KEY_F))
	return false


# Where somebody new goes for the next match, once the fighters are chosen. A computer player who only makes up the number
# goes for them.
func _next_seat(device: int) -> int:
	if controls.awaits(device) < 0 and controls.lineup().size() <= _needed():
		for id: int in controls.lineup():
			if controls.seats[id].source == Controls.CPU and controls.kept_for(id) == Controls.EMPTY:
				return id
	return controls.seat_for(device, Controls.SOLO_ORDER)


# The seats in this match. Those who are still standing come first.
func _standing_first() -> Array[int]:
	var row: Array[int] = []
	for standing: bool in [true, false]:
		for body: Fighter in series.fighters:
			if (body.hp > 0) == standing:
				row.append(body.id)
	return row


# Whether nobody has touched the keyboard since the match began, though it has a fighter.
func _abandoned() -> bool:
	var id := controls.seat_of(Controls.WASD)
	return id >= 0 and not controls.seats[id].used and _played > LATE


# The computer plays on for the keyboard until somebody takes its fighter back. It returns that seat.
func _hand_over() -> int:
	var id := controls.seat_of(Controls.WASD)
	controls.seats[id].assign(Controls.CPU)
	controls.seats[id].returning_source = Controls.WASD
	return id


# The fighter of a keyboard nobody touches goes to whoever is waiting with a gamepad. Without anyone waiting, the computer
# takes over if nobody asked for that fighter and other people are playing.
func _relieve() -> void:
	if not _abandoned():
		return
	var next := controls.next_in()
	if next == Controls.EMPTY and not (controls.dealt and controls.humans().size() > 1):
		return
	var id := _hand_over()
	if next != Controls.EMPTY:
		controls.sit(next, id, false)
		_press(Controls.Cue.JOIN)


# From the page where people choose their fighters until the match begins, every gamepad has one.
func _gather(first := Controls.EMPTY) -> void:
	if series or guide or settings or page < Page.FIGHTERS:
		return
	if controls.gather(first) and stage:
		_choose_next()


func _fullscreen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	_note("SOUND OFF" if muted else "SOUND ON")


# Everybody can try their buttons here, so hardly any of them does what it does on other pages.
func _guide_input(event: InputEvent) -> void:
	var device := Settings.device_of(event)
	if hud and not _turns_page(event):
		hud.drill.feed(event, device, controls)
	if event is InputEventJoypadMotion or event is InputEventMouseMotion or not event.is_pressed():
		if device == _leaver and event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B:
			_leaver = Controls.EMPTY
		controls.feed(event, true)
		return
	if event.is_echo():
		return
	controls.note_press(device)
	var key := KEY_NONE
	if event is InputEventKey:
		key = Bindings.key_of(event)
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_B: _leaver = device
			JOY_BUTTON_BACK: key = KEY_ESCAPE
			JOY_BUTTON_Y when paused: key = KEY_ESCAPE
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		controls.pointer = event.position
		key = Ui.Menu.find(Hud.GuidePage.BUTTONS, event.position)
	match key:
		KEY_H, KEY_ESCAPE: _close_guide()
		KEY_M: _mute()
		KEY_F11: _fullscreen()


# A click on one of the guide's signs shows that move, and Enter or a gamepad's Start the next one.
func _turns_page(event: InputEvent) -> bool:
	if not hud._staged() or not event.is_pressed() or event.is_echo():
		return false
	var move := -1
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		move = Hud.GuidePage.tile(hud.drill, event.position)
		if move < 0:
			return false
	elif not (event is InputEventKey and Bindings.key_of(event) in [KEY_ENTER, KEY_KP_ENTER]) and not (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START):
		return false
	hud.drill.pick(move)
	_press(Controls.Cue.SELECT)
	return true


func _close_guide() -> void:
	guide = false
	_leaver = Controls.EMPTY
	_press(Controls.Cue.BACK)
	_gather()


func _menu_click(point: Vector2) -> Controls.Cue:
	if paused:
		return _pause_click(point)
	if series:
		if stage:
			var button := Ui.Results.key_at(point)
			return Controls.Cue.NONE if button == KEY_NONE else controls.key_down(button, false, false, false)
		if Hud.REMATCH.has_point(point):
			return Controls.Cue.START
		return Controls.Cue.BACK if Hud.LOBBY.has_point(point) else Controls.Cue.NONE
	if stage and Ui.VIEWS.has(page):
		return _canyon_click(point)
	for key: Key in Hud.COMMON:
		if Hud.COMMON[key].has_point(point):
			return controls.key_down(key, true, false, false)
	if page == Page.TITLE:
		if Hud.SOLO.has_point(point):
			return Controls.Cue.SOLO
		return Controls.Cue.START if Hud.PLAY.has_point(point) else Controls.Cue.NONE
	if Hud.BACK.has_point(point):
		return Controls.Cue.BACK
	if page != Page.FIGHTERS:
		if Hud.ADVANCE.has_point(point):
			return Controls.Cue.START
		if Hud.BROWSE.has_point(point):
			return Controls.Cue.PREVIOUS if point.x < Hud.BROWSE.get_center().x else Controls.Cue.NEXT
		if page == Page.MODIFIERS and Hud.TOGGLE.has_point(point):
			return Controls.Cue.TOGGLE
		var count := Rules.WORLD_NAMES.size() - 1 if page == Page.MODIFIERS else Rules.modes(rules.swords).size()
		for i: int in count:
			if Hud.choice_rect(i, count).has_point(point):
				return _choose(i)
		return Controls.Cue.NONE
	for i: int in 4:
		if Hud.card_rect(i).has_point(point):
			return controls.select_card(i, true)
	if Hud.SELECT.has_point(point):
		return controls.select_next(-1 if point.x < Hud.SELECT.get_center().x else 1, true)
	for key: Key in Hud.KEYPAD:
		if Hud.KEYPAD[key].has_point(point):
			# A click has no release, so it must never hold the key as a binding.
			return controls.key_down(key, true, false, false)
	return Controls.Cue.NONE


# A click over a paused match.
func _pause_click(point: Vector2) -> Controls.Cue:
	var leaver := Hud.PausePage.leaver(point, controls)
	if leaver >= 0:
		controls.leave(leaver, false)
		return Controls.Cue.LEAVE
	var robot := Hud.PausePage.robot(point, controls)
	if robot >= 0:
		return _take_over(robot)
	var button := Ui.Menu.find(Hud.PausePage.buttons(controls), point)
	if button == KEY_NONE:
		var chosen := Hud.PausePage.pick(point, controls)
		return Controls.Cue.NONE if chosen < 0 else controls.select_card(controls.card_order().find(chosen), false)
	return controls.key_down(button, false, true, false)


# A click on the button at a computer player. Whoever has a fighter already only moves the offer there.
func _take_over(robot: int) -> Controls.Cue:
	controls.cursor = robot
	if controls.seat_of(Controls.WASD) >= 0:
		return Controls.Cue.SELECT
	for seat: Controls.Seat in controls.seats:
		if seat.returning_source == Controls.WASD:
			seat.returning_source = Controls.EMPTY # They chose this one, not the one they had before.
	return controls.key_down(KEY_F, false, true, false)


# Someone new gets the computer player the sign is at, wherever the choice was.
func _offer(device: int) -> void:
	var next := Hud.PausePage.newcomer(controls)
	if next >= 0 and controls.seat_of(device) < 0:
		controls.cursor = next


# Whether someone presses the button that asks for a fighter.
static func _asks(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_X]
	return event is InputEventKey and event.pressed and not event.echo and Bindings.key_of(event) == KEY_F


# A click on a page that stands in the canyon.
func _canyon_click(point: Vector2) -> Controls.Cue:
	var button := Ui.key_at(point, page, controls, _needed())
	match button:
		KEY_NONE: return _canyon_choice(point)
		KEY_ENTER: return Controls.Cue.START
		KEY_ESCAPE: return Controls.Cue.BACK
		KEY_SPACE: return Controls.Cue.SOLO if page == Page.TITLE else Controls.Cue.TOGGLE
		KEY_A: return _walk(controls.cursor, -1) if page == Page.FIGHTERS else Controls.Cue.PREVIOUS
		KEY_D: return _walk(controls.cursor, 1) if page == Page.FIGHTERS else Controls.Cue.NEXT
		KEY_V: return _grade(point)
	return controls.key_down(button, true, false, false)


# A click on one of a page's choices, or on the button of a player who leaves.
func _canyon_choice(point: Vector2) -> Controls.Cue:
	if page == Page.FIGHTERS:
		var leaver := Ui.Fighters.leaver(point, controls, _needed())
		if leaver >= 0:
			controls.leave(leaver, true)
			return Controls.Cue.LEAVE
		var turn := Ui.Fighters.turner(point, controls, _needed())
		if turn.y:
			return controls.pick(turn.x, turn.y)
	var choice := Ui.choice_at(point, page, controls)
	if choice < 0:
		return Controls.Cue.NONE
	if page != Page.FIGHTERS:
		return _choose(choice)
	var id := Ui.Fighters.order(controls, _needed())[choice]
	if id in controls.humans():
		if controls.choices > 1:
			return controls.pick(id, 1)
		controls.seat_identified.emit(id)
		return Controls.Cue.NONE
	return controls.select_card(controls.card_order().find(id), true)


# From one seat to the next in the line-up that somebody could take.
func _walk(from: int, step: int) -> Controls.Cue:
	var row := Ui.Fighters.order(controls, _needed())
	var people := controls.humans()
	var slot := row.find(from)
	for i: int in 4:
		slot = posmod(slot + step, 4)
		if row[slot] not in people:
			break
	controls.cursor = row[slot]
	return Controls.Cue.SELECT


# A click on the switch for the computer players picks the level it's on. Anywhere else there it's the next one, like a
# press.
func _grade(point: Vector2) -> Controls.Cue:
	var level := Ui.Fighters.level_at(point)
	if level < 0 or level == rules.skill:
		return Controls.Cue.SKILL
	rules.skill = level as Rules.Skill
	_save_setup()
	_press(Controls.Cue.SKILL)
	return Controls.Cue.NONE


# Picks a mode, or picks a modifier and switches it.
func _choose(i: int) -> Controls.Cue:
	if page == Page.MODIFIERS:
		modifier = i
		return Controls.Cue.TOGGLE
	var kind := Rules.modes(rules.swords)[i]
	if _needs_third(kind):
		_press(Controls.Cue.NEED_DEVICE)
		_note("GOLD RUSH TAKES 3 PLAYERS")
	else:
		rules.mode = kind
		_save_setup()
		_press(Controls.Cue.MODE)
	return Controls.Cue.NONE


# The mode this many places on in the menu, or the one after that if it takes more people.
func _next_mode(step: int) -> Series.Mode:
	var row := Rules.modes(rules.swords)
	var place := row.find(mode) + step
	if _needs_third(row[posmod(place, row.size())]):
		place += step
	return row[posmod(place, row.size())]


func _needs_third(kind: Series.Mode) -> bool:
	return kind == Series.Mode.PAY and controls.lineup().size() == 2 and not _gold_for_two()


func _gold_for_two() -> bool:
	return gold_for_two or rules.throw_gold or rules.swords


# How many have to fight in this mode.
func _needed() -> int:
	return Ui.Fighters.needed(mode, _gold_for_two())


# Puts a computer player in each of these seats that is still open.
func _fill(ids: Array[int]) -> void:
	for id: int in ids:
		if controls.seats[id].source == Controls.EMPTY:
			controls.seats[id].assign(Controls.CPU)


# Moves on to the seat for whoever joins next: the first open one, or a computer player's when all are taken. Those that
# are kept for somebody's gamepad come last.
func _choose_next() -> void:
	# With four in, the button for computer players takes them out, one by one, until only as many are left as it takes.
	var count := controls.lineup().size()
	controls.thins = count == 4 or (controls.thins and count > _needed())
	var stand_ins := Ui.Fighters.stand_ins(controls, _needed())
	for id: int in 4:
		if controls.seats[id].source == Controls.EMPTY and id not in stand_ins:
			controls.cursor = id
			return
	for kept: bool in [false, true]:
		for offset: int in 4:
			var id := (controls.cursor + offset) % 4
			if controls.seats[id].source == Controls.CPU and (controls.kept_for(id) != Controls.EMPTY) == kept:
				controls.cursor = id
				return


func _save_setup() -> void:
	notice_time = 0.0
	if _preset_rejected:
		_note("BAD FILE / SAVE SETTINGS TO REPLACE")
		return
	if not settings_path.is_empty():
		var error := _owned(rules).save_to(settings_path)
		if error != OK:
			push_warning("Could not remember setup: " + error_string(error))
			_note("SETUP CHANGED / NOT SAVED")


func _open_settings(device: int) -> void:
	# The editor opens on the opener's own seat. Before a match, a device without one
	# borrows an empty seat for as long as the editor is open. It only keeps that seat by
	# saving new buttons, because they belong to the seat.
	notice_time = 0.0
	var seat := controls.seat_of(device)
	if seat < 0 and paused:
		_press(Controls.Cue.NEED_DEVICE)
		_note("TAKE A SEAT TO REBIND")
		return
	var cursor := controls.cursor
	var joined := -1
	if seat < 0:
		joined = controls.claim_open(device)
		seat = joined
	if joined >= 0:
		_press(Controls.Cue.JOIN)
	if seat < 0:
		seat = controls.cursor
		if controls.seats.any(func(other: Controls.Seat) -> bool: return other.source == Controls.CPU):
			_note("NO OPEN SEAT  /  %s OR PAD A TAKES A CPU" % Bindings.key_name(KEY_F))
	settings = Settings.new(rules, controls.layouts(), seat, paused, device)
	_settings_join = joined
	_settings_cursor = cursor


func _close_settings(keep := false) -> void:
	# A borrowed seat goes back even if the CPU took over for a lost pad.
	if not keep and _settings_join >= 0:
		var borrowed := controls.seats[_settings_join]
		if settings.opener_device in [borrowed.source, borrowed.returning_source]:
			borrowed.assign(Controls.EMPTY)
			controls.cursor = _settings_cursor
			controls.wake(settings.opener_device, false)
	_settings_join = -1
	settings = null
	_gather()


# Who the four are, for everything that builds them or speaks for them. Once a match begins they stay who they are until it's over.
# If anybody else has said it, like a tool that takes pictures, that's what counts.
func _recast(starts := false) -> void:
	if (series and not starts) or (FighterModel.cast and FighterModel.cast != _cast):
		return
	controls.settle()
	_cast.assign(controls.bros)
	FighterModel.cast.assign(_cast)


# People's bros are remembered beside their buttons, by their names, so that the list can grow.
func _bros_path() -> String:
	return "" if controls_path.is_empty() else controls_path.get_basename() + "-bros.cfg"


func _load_bros() -> void:
	var file := ConfigFile.new()
	if _bros_path().is_empty() or not FileAccess.file_exists(_bros_path()) or file.load(_bros_path()) != OK:
		return
	for id: int in controls.seats.size():
		var chosen := str(file.get_value("bros", "p%d" % (id + 1), ""))
		for bro: int in Roster.LIST.size():
			if Roster.LIST[bro].voice == chosen:
				controls.seats[id].bro = bro
				controls.seats[id].picked = true


func _save_bros() -> void:
	_chosen = controls.picks()
	if _bros_path().is_empty():
		return
	var file := ConfigFile.new()
	for id: int in _chosen.size():
		if _chosen[id] >= 0:
			file.set_value("bros", "p%d" % (id + 1), Roster.LIST[_chosen[id]].voice)
	var error := file.save(_bros_path())
	if error != OK:
		push_warning("Could not remember who plays whom: " + error_string(error))


func _save_moved_layouts() -> void:
	# A shuffle moved layouts with their players. Keep the file in step, unless it is
	# a rejected file that only a Settings save may replace.
	_layouts_moved = false
	if controls_path.is_empty() or _controls_rejected:
		return
	var error := Controls.save_layouts(controls_path, controls.layouts())
	if error != OK:
		push_warning("Could not save moved controls: " + error_string(error))
		_note("TEAMS CHANGED / CONTROLS NOT SAVED")


func _settings_input(event: InputEvent) -> void:
	# Track physical releases and trigger latches behind the modal, never joins.
	if event is InputEventJoypadMotion or event is InputEventMouseMotion or not event.is_pressed():
		controls.feed(event, true)
	if not settings.listening:
		match _corner(event):
			KEY_M:
				_press(Controls.Cue.SOUND)
				_mute()
				return
			KEY_F11:
				_press(Controls.Cue.FULLSCREEN)
				_fullscreen()
				return
	var before := settings.draft.rumble
	var action := settings.feed(event)
	if _rumble and settings.draft.rumble != before:
		_rumble.sample(Settings.device_of(event))
	if action == Settings.Action.NONE:
		return
	_press([Controls.Cue.NONE, Controls.Cue.SELECT, Controls.Cue.START, Controls.Cue.BACK][action])
	notice_time = 0.0
	var keep := false
	if action == Settings.Action.APPLY:
		keep = _settings_join >= 0 and not controls.seats[_settings_join].layout.matches(settings.layouts[_settings_join])
		var gap := _unbound_note(settings.layouts)
		if not _apply_settings():
			_press(Controls.Cue.NEED_DEVICE)
			_note("SAVE FAILED / RETRY OR CANCEL")
			return
		_note("SETTINGS SAVED" + gap)
	if action != Settings.Action.EDIT:
		_close_settings(keep)


# Sound and full screen work on every page. This is the one an event asks for, as its key.
func _corner(event: InputEvent) -> Key:
	if event is InputEventKey and event.pressed and not event.echo:
		return Bindings.key_of(event) as Key
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		return Ui.Menu.find({ KEY_M: Ui.Menu.SOUND, KEY_F11: Ui.Menu.FULL }, event.position)
	return KEY_NONE


func _unbound_note(next: Array[Bindings]) -> String:
	# Saving still works, but say when a changed layout lost every input for an action.
	for i: int in next.size():
		if not controls.seats[i].layout.matches(next[i]) and not next[i].missing().is_empty():
			return " / P%d HAS %s" % [i + 1, next[i].missing()]
	return ""


func _apply_settings() -> bool:
	# Both files are written before anything changes in play, so a failed save leaves
	# the game as it was and Cancel really cancels. Mid-series the draft can differ from the
	# house rules only on the sound page, and its file is left alone if nothing does.
	var changed := Settings.ROWS[Settings.Page.SOUND].any(func(row: StringName) -> bool: return settings.draft.get(row) != rules.get(row))
	var save_rules := not settings_path.is_empty() and (not settings.locked or changed)
	if not controls_path.is_empty():
		var error := Controls.save_layouts(controls_path, settings.layouts)
		if error != OK:
			push_warning("Could not save controls: " + error_string(error))
			return false
	if save_rules:
		var error := _owned(settings.draft).save_to(settings_path)
		if error != OK:
			push_warning("Could not save house rules: " + error_string(error))
			# Put the old controls back on disk too, unless that file was unreadable.
			if not controls_path.is_empty() and not _controls_rejected:
				Controls.save_layouts(controls_path, controls.layouts())
			return false
		_preset_rejected = false
	if not controls_path.is_empty():
		_controls_rejected = false
	if not settings.locked or changed:
		rules = settings.draft
	controls.rebind(settings.layouts)
	return true


func _start() -> void:
	if series:
		# Whoever has picked up a gamepad since the last match began is in this one.
		controls.drop_dealt(_needed())
		controls.gather(Controls.EMPTY, true)
	controls.forget()
	_played = 0.0
	controls.clear_actions()
	_recast(true)
	series = Series.new(controls, next_seed, mode, rules)
	if field:
		_show_match()
		series.event.connect(_sound.event)
		_rumble.series = series
		series.event.connect(_rumble.event)
	_brains.clear()
	for i: int in 4:
		_brains.append(Cpu.new(next_seed, i, rules.skill if rules.swords else Rules.Skill.CRACKED))
	next_seed = randi_range(0, 999999)
	notice_time = 0.0


func _would_pause(cue: Controls.Cue) -> bool:
	if not series or paused:
		return false
	if cue == Controls.Cue.BACK:
		return series.phase != Series.Phase.DONE
	return cue == Controls.Cue.START and series.phase not in [Series.Phase.RESULT, Series.Phase.DONE]


func _may_pause(device: int) -> bool:
	# Players with a fighter, or one waiting for them after a drop, can call a break.
	# With no human seated at all, anyone can, or the match could never be stopped.
	if controls.humans().is_empty() or controls.seat_of(device) >= 0:
		return true
	return controls.seats.any(func(seat: Controls.Seat) -> bool: return seat.returning_source == device)


func _runs_break(device: int) -> bool:
	return pause_owner == Controls.EMPTY or device == pause_owner


func _break_owner_name() -> String:
	var seat := controls.seat_of(pause_owner)
	if seat >= 0:
		return "P%d" % (seat + 1)
	return "THE KEYBOARD" # A gamepad without a fighter can't call one.


func _set_pause(on: bool, owner_device := Controls.EMPTY) -> void:
	# The player who calls a break runs it: only they resume or end the shift.
	# A break nobody called, from a lost pad, is open to every player.
	pause_owner = owner_device if on else Controls.EMPTY
	paused = on
	controls.leave_guard = 0.38 if on else 0.0
	controls.end_tick()
	notice_time = 0.0
	var own := controls.seat_of(owner_device) if on and owner_device != Controls.EMPTY else -1
	if own >= 0:
		controls.cursor = own
	elif on and controls.cursor not in series.players:
		controls.cursor = series.players[0]


func _pilot_changed(seat: Controls.Seat) -> void:
	if not series:
		return
	var id := controls.seats.find(seat)
	for body: Fighter in series.fighters:
		if body.id == id:
			body.clear_buffered_input()
			body.aim = Vector2.RIGHT if body.pos.x < series.arena.width * 0.5 else Vector2.LEFT
			if controls.seats[id].source == Controls.CPU:
				_brains[id].reset_intent(series.map)
			break


func _pad_changed(device: int, connected: bool) -> void:
	if connected:
		controls.connect_pad(device)
		_gather()
		if _running() and controls.seat_of(device) < 0 and controls.seat_for(device, _standing_first()) >= 0:
			_note("NEW GAMEPAD  /  ANY BUTTON TAKES OVER A COMPUTER PLAYER")
		return
	controls.pads.erase(device) # Nothing below may give it a fighter again.
	if device == _leaver:
		_leaver = Controls.EMPTY
	if device == pause_owner:
		pause_owner = Controls.EMPTY # The owner is gone, so the break opens to everyone.
	if settings and settings.owner_device == device:
		_close_settings() # Only that pad could close its editor, so close it unsaved.
	if not series and controls.awaits(device) >= 0:
		controls.seats[controls.awaits(device)].assign(Controls.EMPTY) # Nobody ever played there.
	if controls.disconnect_pad(device):
		if series and series.phase != Series.Phase.DONE and not paused:
			_set_pause(true)
		_note("PAD LOST  /  CPU COVERING P%d" % (controls.cursor + 1))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and controls:
		controls.release_devices()
		_leaver = Controls.EMPTY
		# Already paused, the break keeps its owner; a lost focus must not open it.
		if series and series.phase != Series.Phase.DONE and not paused:
			_set_pause(true)


func _note(text: String) -> void:
	notice = text
	notice_time = 2.2


# What a press in a menu sounds like. A later one in the same frame replaces it.
func _press(cue: Controls.Cue) -> void:
	if _sound:
		_sound.menu(cue)


func _physics_process(dt: float) -> void:
	tick(dt)


func tick(dt: float) -> void:
	_recast()
	_start_guard = maxf(0.0, _start_guard - dt)
	controls.leave_guard = maxf(0.0, controls.leave_guard - dt)
	controls.solo = rules.solo
	notice_time = maxf(0.0, notice_time - dt)
	_leaving = _leaving + dt if _leaver != Controls.EMPTY else 0.0
	if _leaving > LEAVES:
		_close_guide()
	var frozen := series != null and series.freeze > 0.0001
	var held := series != null and series.holds()
	if series and not paused:
		controls.sample_sticks()
		if frozen:
			pass
		elif series.phase == Series.Phase.PLAY:
			_played += dt
			_relieve()
			for body: Fighter in series.fighters:
				var seat := controls.seats[body.id]
				if (body.hp > 0 or body.head or body.grave or series.bro(body.id) or series.picks(body.id)) and seat.source == Controls.CPU:
					_brains[body.id].drive(dt, series, body, seat)
		elif series.phase == Series.Phase.RESULT:
			for body: Fighter in series.fighters:
				var seat := controls.seats[body.id]
				if series.picks(body.id) and seat.source == Controls.CPU:
					_brains[body.id].flick(dt, series, body, seat)
		series.step(dt)
		if held and not series.holds() and series.freeze > 0.0001:
			# The slash that everything stood still for has killed them. Everybody has to see that before it moves on.
			frozen = false
	controls.end_tick()
	if field:
		if not paused and not frozen:
			var still := settings.draft.still if settings else rules.still
			if stage:
				stage.tick(dt, still)
			else:
				field.tick(dt, still)
		if _blades:
			# The results have swords of their own, and nothing of the fight in front of them.
			_blades.visible = series != null and series.phase != Series.Phase.DONE
		var heard := settings.draft if settings else rules
		_sound.set_volumes(heard.music_volume / 10.0, heard.effects_volume / 10.0)
		_sound.tick(dt, series, paused)
		_rumble.level = heard.rumble / 10.0
		_rumble.tick(dt)
		var cursor := Input.CURSOR_CROSS if series and not paused and series.phase != Series.Phase.DONE else Input.CURSOR_ARROW
		if Input.get_current_cursor_shape() != cursor:
			Input.set_default_cursor_shape(cursor)
		hud.settings = settings
		hud.page = page
		hud.modifier = modifier
		hud.guide = guide
		hud.drill.leaving = _leaving / LEAVES
		hud.options = rules
		hud.gold_for_two = _gold_for_two()
		hud.break_owner = pause_owner
		hud.refresh(dt, controls, series, mode, paused, notice if notice_time > 0 else "")
