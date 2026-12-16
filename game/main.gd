extends Node2D

const Controls = preload("res://game/controls.gd")
const Cpu = preload("res://game/cpu.gd")
const Field = preload("res://game/field.gd")
const Fighter = preload("res://game/fighter.gd")
const Hud = preload("res://game/hud.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const Settings = preload("res://game/settings.gd")
const Sound = preload("res://game/sound.gd")

var controls := Controls.new()
var settings_path := "user://house-rules.cfg"
var rules := Rules.new()
var settings: Settings
var series: Series
var mode := Series.Mode.LAST
var next_seed := randi_range(0, 999999)
var paused := false
var muted := false
var notice := ""
var notice_time := 0.0
var _brains: Array[Cpu] = []
var field: Field
var hud: Hud
var _sound: Sound
var _start_guard := 0.0


func _ready() -> void:
	if not settings_path.is_empty() and FileAccess.file_exists(settings_path):
		var error := rules.read_from(settings_path)
		if error != OK:
			push_warning("Could not read house rules: " + error_string(error))
			_note("BAD SETTINGS FILE / USING DEFAULTS")
	Input.joy_connection_changed.connect(_pad_changed)
	for id: int in controls.seats.size():
		controls.seats[id].pilot_changed.connect(_pilot_changed.bind(id))
	if DisplayServer.get_name() != "headless":
		Input.set_default_cursor_shape(Input.CURSOR_CROSS)
		field = Field.new()
		add_child(field)
		field.show_match(null)
		hud = Hud.new()
		add_child(hud)
		controls.seat_identified.connect(hud.identify)
		_sound = Sound.new()
		add_child(_sound)


func _input(event: InputEvent) -> void:
	if settings:
		_settings_input(event)
		return
	var cue := controls.feed(event, series == null, paused)
	if series and series.phase == Series.Phase.DONE and series.clock < Series.RESULT_GUARD and cue in [Controls.Cue.START, Controls.Cue.BACK]:
		return
	if cue == Controls.Cue.BACK and controls.leave_guard > 0.0:
		return
	if cue == Controls.Cue.START and series:
		if _start_guard > 0.0 or (not paused and series.phase == Series.Phase.READY):
			return
		if not paused and series.phase == Series.Phase.RESULT and series.clock < Series.RESULT_GUARD:
			return
	if _sound and cue != Controls.Cue.NONE:
		_sound.sound(&"in" if cue == Controls.Cue.JOIN else &"tick")
	match cue:
		Controls.Cue.SETTINGS:
			settings = Settings.new(rules)
			notice_time = 0.0
		Controls.Cue.MODE:
			mode = Series.Mode.SLAYER if mode == Series.Mode.LAST else Series.Mode.LAST
		Controls.Cue.START:
			_start_guard = 0.18
			if paused:
				_set_pause(false)
			elif not series or series.phase == Series.Phase.DONE:
				_start()
			elif series.phase == Series.Phase.RESULT:
				series.advance_result()
			else:
				_set_pause(true)
		Controls.Cue.BACK:
			_start_guard = 0.0
			if series and (paused or series.phase == Series.Phase.DONE):
				series = null
				if field:
					field.show_match(null)
				_set_pause(false)
			elif series:
				_set_pause(true)
		Controls.Cue.FULLSCREEN:
			var window := get_window()
			window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		Controls.Cue.SOUND:
			muted = not muted
			AudioServer.set_bus_mute(0, muted)
			_note("SOUND OFF" if muted else "SOUND ON")
		Controls.Cue.NEED_DEVICE:
			_note("TAKE WITH UNUSED F / PAD A OR X")
		Controls.Cue.OCCUPIED:
			_note("OCCUPIED  /  SELECT A CPU" if paused else "OCCUPIED  /  LEAVE WITH G / PAD B")
		Controls.Cue.JOIN, Controls.Cue.LEAVE, Controls.Cue.SELECT:
			notice_time = 0.0


func _settings_input(event: InputEvent) -> void:
	# Track physical releases and trigger latches behind the modal, never joins.
	if event is InputEventJoypadMotion or event is InputEventMouseMotion or not event.is_pressed():
		controls.feed(event, true)
	var action := settings.feed(event)
	if action == Settings.Action.NONE:
		return
	if _sound:
		_sound.sound(&"tick")
	notice_time = 0.0
	if action == Settings.Action.APPLY:
		if not settings_path.is_empty():
			var error := settings.draft.save_to(settings_path)
			if error != OK:
				push_warning("Could not save house rules: " + error_string(error))
				_note("SAVE FAILED / RETRY OR CANCEL")
				return
		rules = settings.draft
		_note("SETTINGS SAVED")
	if action != Settings.Action.EDIT:
		settings = null


func _start() -> void:
	if controls.lineup().size() < 2:
		_note("ADD A RIVAL WITH C / PAD RB")
		return
	controls.clear_actions()
	series = Series.new(controls, next_seed, mode, rules)
	if field:
		field.show_match(series)
		series.event.connect(_sound.event)
	_brains.clear()
	for i: int in 4:
		_brains.append(Cpu.new(next_seed, i))
	next_seed = randi_range(0, 999999)
	notice_time = 0.0


func _set_pause(on: bool) -> void:
	paused = on
	controls.leave_guard = 0.38 if on else 0.0
	controls.end_tick()
	notice_time = 0.0
	if on and controls.cursor not in series.players:
		controls.cursor = series.players[0]


func _pilot_changed(id: int) -> void:
	if not series:
		return
	for body: Fighter in series.fighters:
		if body.id == id:
			body.clear_buffered_input()
			body.aim = Vector2.RIGHT if body.pos.x < series.arena.width * 0.5 else Vector2.LEFT
			if controls.seats[id].source == Controls.CPU:
				_brains[id].reset_intent(series.map)
			break


func _pad_changed(device: int, connected: bool) -> void:
	if not connected and controls.disconnect_pad(device):
		if series and series.phase != Series.Phase.DONE:
			_set_pause(true)
		_note("PAD LOST  /  CPU COVERING P%d" % (controls.cursor + 1))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and controls:
		controls.release_devices()
		if series and series.phase != Series.Phase.DONE:
			_set_pause(true)


func _note(text: String) -> void:
	notice = text
	notice_time = 2.2


func _physics_process(dt: float) -> void:
	tick(dt)


func tick(dt: float) -> void:
	_start_guard = maxf(0.0, _start_guard - dt)
	controls.leave_guard = maxf(0.0, controls.leave_guard - dt)
	notice_time = maxf(0.0, notice_time - dt)
	if series and not paused:
		controls.sample_sticks()
		if series.phase == Series.Phase.PLAY:
			for body: Fighter in series.fighters:
				var seat := controls.seats[body.id]
				if body.hp > 0 and seat.source == Controls.CPU:
					_brains[body.id].drive(dt, series, body, seat)
		series.step(dt)
	controls.end_tick()
	if field:
		if not paused:
			field.tick(dt)
			_sound.tick(dt, series)
		hud.settings = settings
		hud.options = rules
		hud.refresh(dt, controls, series, mode, paused, notice if notice_time > 0 else "")
