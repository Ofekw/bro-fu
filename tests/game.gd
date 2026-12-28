extends SceneTree

const Main = preload("res://game/main.gd")
const Series = preload("res://game/series.gd")
const Controls = preload("res://game/controls.gd")
const Settings = preload("res://game/settings.gd")
const Bindings = preload("res://game/bindings.gd")
const Perks = preload("res://game/perks.gd")
const Rules = preload("res://game/rules.gd")
const Slopes = preload("res://game/slopes.gd")
const Sword = preload("res://game/sword.gd")
const Stage = preload("res://tests/stage.gd")
const Ui = preload("res://game/ui/ui.gd")
const Arena = Series.Arena

var game: Main
var failures := 0
# The checks of the computer players still play with guns. This, and all that asks for it, goes once they don't.
var _guns := false


func _initialize() -> void:
	_run.call_deferred()


func _boot(path := "") -> void:
	if game:
		game.free()
	game = preload("res://game/main.tscn").instantiate()
	game.swords = not _guns
	game.settings_path = path
	game.controls_path = _controls_file(path)
	root.add_child(game)
	game.controls.pads.clear() # Nobody plays with the ones plugged into this computer.
	game.set_physics_process(false)


# The game as people get it, with their files in this folder and these options in the page's address.
func _opened(folder: String, options: Array) -> void:
	if game:
		game.free()
	game = preload("res://game/main.tscn").instantiate()
	game.asked = PackedStringArray(options)
	game.settings_path = folder.path_join("house-rules.cfg")
	game.controls_path = folder.path_join("controls.cfg")
	root.add_child(game)
	game.controls.pads.clear()
	game.set_physics_process(false)


func _fresh_game(path := "") -> void:
	_boot(path)
	_key(KEY_ENTER)
	_key(KEY_ENTER)


func _play(device := Controls.WASD) -> void:
	for step: int in 2 if _guns else 1:
		if device == Controls.WASD:
			_key(KEY_ENTER)
		else:
			_pad(device, JOY_BUTTON_START)


func _ticks(count: int) -> void:
	for i: int in count:
		game.tick(1.0 / 60)


# Plays on until the match is over and its results can be left.
func _play_out() -> void:
	for tick: int in 20000:
		if game.series.phase == Series.Phase.DONE:
			break
		game.tick(1.0 / 60)
	_ticks(30)


# Before a match: its canyon stays as it is, for checks that measure where somebody is.
func _calm() -> void:
	game.rules.restless = false
	game.rules.tilt = Rules.Tilt.NEVER


# Whether they slash, have their arm back for a throw, or have thrown their sword.
func _swings(body: Main.Fighter) -> bool:
	return body.drawn > 0.0 or body.sword.state != Sword.State.HAND


# Clicks the button on the page in front that this key presses too.
func _click_on(key: Key) -> void:
	var table: Dictionary = Ui.TITLE
	if game.paused:
		table = Ui.PausePage.buttons(game.controls)
	elif game.series:
		table = Ui.Results.BUTTONS
	elif game.page == Controls.Page.FIGHTERS:
		table = Ui.Fighters.buttons(game.controls, game._needed())
	elif game.page != Controls.Page.TITLE:
		table = Ui.Choose.buttons(game.page)
	if key in table:
		_click((table[key] as Rect2).get_center())
	else:
		_fail("There's no button for %s to click on" % OS.get_keycode_string(key))


# Clicks a place in the line-up, or one of the blocks a page has to choose from.
func _click_choice(i: int) -> void:
	if game.page == Controls.Page.FIGHTERS:
		_click(Vector2(Ui.Fighters.Lineup.PLACES[i], 300))
	else:
		_click(Ui.Choose.Row.box(i, Ui.Choose._count(game.page), Ui.Choose._layout(game.page)).get_center())


# The middle of the tab of one of the settings' pages.
func _tab(page: Settings.Page) -> Vector2:
	return Settings.tab_rect(game.settings.pages().find(page)).get_center()


# Move the match into the shared room, shown a little smaller so clicks have to go through the view.
func _room() -> Arena:
	var arena: Arena = Stage.room(game.series.arena)
	game.series._framing = null
	arena.view = Transform2D(0, Vector2.ONE * 0.9, 0, Arena.SCREEN * 0.05)
	return arena


func _stand(feet: Array[Vector2]) -> void:
	for id: int in feet.size():
		game.series.fighters[id] = Main.Fighter.new(id, game.series.side_of(id), feet[id], game.series.arena)
	game.series.swords.clear()
	for body: Main.Fighter in game.series.fighters:
		if body.sword:
			game.series.swords.append(body.sword)


func _run() -> void:
	_setup_pages()
	_unseated_steering()
	_held_steering()
	_quick_start()
	_title_settings()
	_team_setup()
	_spare_join()
	_sparse_cpu_hint()
	_lobby_guide()
	_mouse_setup()
	_default_loadout()
	_dash_releases()
	_house_rules()
	_mode_recall()
	_sword_modes()
	_swords_for_all()
	_sword_settings()
	_rows_that_count()
	_custom_controls()
	_swapped_sticks()
	_pause_controls()
	_controls_storage()
	_seat_controls()
	_shuffle_controls()
	_late_join_controls()
	_break_ownership()
	_open_breaks()
	_bind_warnings()
	_keycap_clicks_hold_nothing()
	_focus_keeps_break_owner()
	_failed_save_applies_nothing()
	_keyboard_join_carries_movement()
	_locked_editor_owner()
	_capture_click_moves()
	_unbound_and_double_notices()
	_fallen_match()
	_aim_and_fire()
	await _drawn_view()
	_fixed_view()
	_off_axis()
	_mouse_crossing()
	_second_pad()
	_untouched_pad()
	_menus_by_mouse()
	_typing_in()
	_left_out()
	_next_match()
	_kept_seats()
	_kept_bros()
	_fresh_game()
	_calm()
	_key(KEY_F)
	_pad(9, JOY_BUTTON_A)
	_opening_input()
	_opening_chord()
	_countdown_focus()
	_fresh_game()
	_key(KEY_F)
	_pad(9, JOY_BUTTON_A)
	for press: int in 2:
		_key(KEY_TAB) # Golden Sword, and round to Slayer
	game.next_seed = 424242
	_play()
	if game.series == null or game.series.mode != Series.Mode.SLAYER:
		_fail("The mixed lobby must launch the selected mode")
		_remove_controls_files()
		quit(1)
		return
	_key(KEY_D) # Nobody at the keyboard would lose their fighter to pad 4, which waits for one.
	var first := game.series
	for frame: int in 20000:
		game.tick(1.0 / 60)
		if first.phase == Series.Phase.RESULT and first.clock >= 0.47:
			_key(KEY_ENTER)
			_pad(4, JOY_BUTTON_START)
			if first.phase == Series.Phase.READY:
				_ticks(12)
				_pad(4, JOY_BUTTON_START)
				_pad(9, JOY_BUTTON_START)
			if game.paused or game.series != first:
				_fail("A second Start must not pause the next countdown or skip final results")
				_key(KEY_ENTER)
		if first.phase == Series.Phase.DONE:
			_pad(4, JOY_BUTTON_BACK)
			if game.series != first:
				_fail("Simultaneous Back must not dismiss the final results")
			break
	_ticks(30)
	_key(KEY_ENTER)
	if first.phase != Series.Phase.DONE or first == game.series or game.series.map != 1:
		_fail("Enter should start a clean rematch from the final score screen")
	_key(KEY_ESCAPE)
	_pad(4, JOY_BUTTON_BACK)
	if not game.paused or not game.series:
		_fail("Two players pausing together must not exit the match")
	_ticks(24)
	_key(KEY_ESCAPE)
	if game.series != null or game.controls.lineup() != [0, 1, 2] or game.controls.seats[2].source != 4:
		_fail("Pause to lobby must keep the joined players, and pad 4, which pressed Start during the first match")
	_mixed_seats()
	_opening_drop()
	_analog_drop()
	_claim_direction()
	_queued_handoff()
	_guns = true
	_cpu_handoff()
	_cpu_return()
	_cpu_wall_exit()
	_cpu_refill_seam()
	_cpu_transfer()
	_cpu_objectives()
	_cpu_floor_gate()
	_cpu_loose_pay()
	_cpu_heavy_step()
	_cpu_dry_contest()
	_guns = false
	_pause_guard()
	_guns = true
	_fresh_cpus()
	_guns = false
	_remove_controls_files()
	quit(failures)


func _controls_file(path: String) -> String:
	# Each test preset gets its own controls file beside it, never the player's.
	return "" if path.is_empty() else path.get_basename() + "-controls.cfg"


# Where the game then keeps the keys. This goes in front, because with guns other buttons did other things.
func _keys_file(path: String) -> String:
	var file := _controls_file(path)
	return file.get_base_dir().path_join("sword-" + file.get_file())


func _remove_controls_files() -> void:
	for name: String in DirAccess.get_files_at("user://"):
		if name.trim_prefix("sword-").begins_with("test-") and (name.ends_with("-controls.cfg") or name.ends_with("-bros.cfg")):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + name))


func _setup_pages() -> void:
	_boot()
	_key(KEY_F)
	_pad(3, JOY_BUTTON_DPAD_UP)
	_click(Vector2(Ui.Fighters.Lineup.PLACES[0], 300)) # A seat on Fighters, empty space on the title
	_key(KEY_TAB)
	if game.series or not game.controls.lineup().is_empty() or game.mode != Series.Mode.LAST:
		_fail("Title inputs must not operate the roster or change mode")
		return
	_pad(3, JOY_BUTTON_START)
	for press: int in 2:
		_pad(3, JOY_BUTTON_DPAD_LEFT) # Slayer, and round to Golden Sword
	_key(KEY_C)
	_pad(3, JOY_BUTTON_DPAD_UP)
	if game.mode != Series.Mode.PAY or not game.controls.lineup().is_empty():
		_fail("Mode selection should wrap without seating a controller")
		return
	_pad(3, JOY_BUTTON_A)
	_key(KEY_F)
	_pad(3, JOY_BUTTON_DPAD_UP)
	_pad(4, JOY_BUTTON_START)
	_key(KEY_H)
	_pad(3, JOY_BUTTON_START)
	_key(KEY_ESCAPE)
	_key(KEY_O)
	_key(KEY_ESCAPE)
	if game.series or game.controls.humans() != [0, 1, 2] or game.controls.seats[1].source != 4:
		_fail("Start on a new pad must only let it in, and everyone keeps their seat through guide and settings")
		return
	_pad(3, JOY_BUTTON_BACK)
	_pad(3, JOY_BUTTON_B)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	if game.page != Controls.Page.TITLE:
		_fail("Back, B and Esc must each lead back by one page")
	for step: int in 3:
		_key(KEY_ENTER)
	if not game.series or game.series.mode != Series.Mode.PAY or game.controls.seats[0].source != 3 \
			or game.controls.seats[1].source != 4 or game.controls.seats[2].source != Controls.WASD:
		_fail("Backing through setup must keep mode and teams")
	_fresh_game()
	for press: int in 2:
		_pad(8, JOY_BUTTON_START)
	_pad(8, JOY_BUTTON_BACK)
	_ticks(24)
	_pad(8, JOY_BUTTON_BACK)
	if game.series or game.page != Controls.Page.FIGHTERS or game.controls.seats[0].source != 8 or game.controls.seats[1].source != Controls.CPU:
		_fail("Back must show the quick duel dealt to the requesting pad")
	_click_on(KEY_ESCAPE) # Back to the games
	game._pad_changed(8, false)
	_key(KEY_ENTER)
	if game.series or game.page != Controls.Page.FIGHTERS or game.controls.lineup() != [0, 1] or not game.controls.humans().is_empty():
		_fail("A pad lost during setup should leave its CPU cover visible on return")


func _unseated_steering() -> void:
	for pad: bool in [false, true]:
		var device := 7 if pad else Controls.WASD
		var confirm := _pad.bind(device, JOY_BUTTON_START) if pad else _key.bind(KEY_ENTER)
		var let_go := _pad_press.bind(device, JOY_BUTTON_DPAD_RIGHT, false) if pad else _press.bind(KEY_D, false)
		for release: String in ["held", "before seating", "countdown"]:
			_boot()
			game.next_seed = 108
			confirm.call()
			if pad:
				_pad_press(device, JOY_BUTTON_DPAD_RIGHT, true)
			else:
				_press(KEY_D, true)
			_ticks(3)
			confirm.call()
			if game.page != Controls.Page.FIGHTERS or game.mode != Series.Mode.PAY or game.controls.cursor != int(pad) or game.controls.lineup() != ([0] if pad else []):
				_fail("Browsing Mode must not advance twice, and only a pad may have a seat on the next page")
				return
			if release == "before seating":
				let_go.call()
			_play(device)
			_ticks(65)
			if release == "countdown":
				let_go.call()
			_ticks(4)
			var pilot := game.series.fighters[0]
			var seat := game.controls.seats[0]
			var dx := pilot.pos.x - game.series.arena.spawns[0].x
			var held := release == "held"
			if seat.move_axis() != int(held) or (dx <= 0 if held else dx != 0):
				_fail("Mode to GO: %s %s moved %.3f" % ["D-pad" if pad else "D", release, dx])
			if seat.source != device or game.controls.seats[1].source != Controls.CPU or pilot.dash or _swings(pilot) or not pilot.ground:
				_fail("Auto-seating must keep the requesting device and only its steering")
			if held:
				let_go.call()
				if seat.move_axis():
					_fail("Releasing after GO must end the opening steer")


# A direction that picks a bro and stays down runs that way from the first moment.
func _held_steering() -> void:
	for direction: int in [1, -1]:
		_fresh_game()
		_calm()
		game.next_seed = 108
		_key(KEY_F)
		_pad(7, JOY_BUTTON_A)
		var inputs := game.controls
		var cursor := inputs.cursor
		var bros: Array[int] = inputs.bros.duplicate()
		var key := KEY_D if direction > 0 else KEY_A
		var button := JOY_BUTTON_DPAD_RIGHT if direction > 0 else JOY_BUTTON_DPAD_LEFT
		_press(key, true)
		bros[0] = posmod(bros[0] + direction, inputs.choices)
		if inputs.bros[0] != bros[0] or inputs.bros[1] != bros[1] or inputs.cursor != cursor:
			_fail("A/D must pick the next bro once, and only for its own player")
		_axis(7, JOY_AXIS_LEFT_X, -direction * 0.58)
		_pad_press(7, button, true)
		_ticks(3)
		bros[1] = posmod(bros[1] + direction, inputs.choices)
		if inputs.bros[0] != bros[0] or inputs.bros[1] != bros[1] or inputs.cursor != cursor:
			_fail("D-pad must pick the next bro once, and only for its own player")
		_key(KEY_SPACE)
		if direction > 0:
			_key(KEY_ENTER)
		else:
			_pad(7, JOY_BUTTON_START)
		_ticks(69)
		for id: int in 2:
			var pilot := game.series.fighters[id]
			var dx := pilot.pos.x - game.series.arena.spawns[id].x
			if dx * direction <= 0 or inputs.seats[id].move_axis() != direction or pilot.dash > 0 or _swings(pilot):
				_fail("P%d held %d while picking a bro but moved %.3f at GO" % [id + 1, direction, dx])
		_ticks(3)
		_press(key, false)
		_pad_press(7, button, false)
		if inputs.seats[0].move_axis() != 0 or not is_equal_approx(inputs.seats[1].move_axis(), -direction * 0.5):
			_fail("Release should stop the keyboard and restore the pad's opposing stick")
	_fresh_game()
	_calm()
	game.next_seed = 108
	_key(KEY_F)
	_pad(7, JOY_BUTTON_A)
	_press(KEY_D, true)
	_pad_press(7, JOY_BUTTON_DPAD_LEFT, true)
	_key(KEY_ESCAPE)
	_press(KEY_D, false)
	_key(KEY_ENTER)
	_key(KEY_H)
	_pad_press(7, JOY_BUTTON_DPAD_LEFT, false)
	_key(KEY_ESCAPE)
	_pad_press(9, JOY_BUTTON_DPAD_RIGHT, true)
	_pad(9, JOY_BUTTON_START)
	_ticks(69)
	if game.series.players != [0, 1, 2] or game.controls.seats[1].source != 7 or game.series.fighters[0].velocity.x or game.series.fighters[1].velocity.x:
		_fail("Back and guide releases must clear steering, and a late pad cannot take a seat or steer it")
	if game.controls.seats[2].source != 9 or game.controls.seats[2].move_axis() != 1:
		_fail("A late pad's first press must bring it in and still count as its direction")


func _quick_start() -> void:
	for input: String in ["keyboard", "pad", "mouse"]:
		_boot()
		match input:
			"keyboard": _key(KEY_SPACE)
			"pad": _pad(9, JOY_BUTTON_X)
			"mouse": _click_on(KEY_SPACE)
		var device := 9 if input == "pad" else Controls.WASD
		if not game.series or game.series.players != [0, 1] or game.controls.seats[0].source != device or game.controls.seats[1].source != Controls.CPU:
			_fail("Title shortcut must deal a duel on the requesting %s" % input)
			continue
		_ticks(69)
		var pilot := game.series.fighters[0]
		if not pilot.ground or _swings(pilot) or pilot.velocity.x:
			_fail("The %s shortcut must not dash or slash on the first tick" % input)
	_fresh_game()
	_pad(8, JOY_BUTTON_A)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_SPACE)
	_pad(9, JOY_BUTTON_X)
	_click_on(KEY_SPACE)
	if game.series or game.page != Controls.Page.TITLE or game.controls.lineup() != [0] or game.controls.seats[0].source != 8:
		_fail("Backing up with even one seat must disable every solo shortcut")
	for pad: bool in [false, true]:
		_boot()
		for step: int in 3:
			if pad:
				_pad(9, JOY_BUTTON_START)
			else:
				_key(KEY_ENTER)
		if not game.series or game.series.players != [0, 1] or game.controls.seats[1].source != Controls.CPU:
			_fail("Three confirms from the title should deal a duel against the CPU")
			continue
		_ticks(69)
		var human := game.series.fighters[0]
		if game.controls.seats[0].source != (9 if pad else Controls.WASD) or not human.ground or _swings(human) or human.velocity.x:
			_fail("A quick start must use the requesting device without replaying the join as a move")
	_fresh_game()
	_pad(8, JOY_BUTTON_X)
	_play()
	if not game.series or game.controls.seats[0].source != 8 or game.controls.seats[1].source != Controls.CPU:
		_fail("A pre-joined human should keep their own device when starting alone")
	_fresh_game()
	_key(KEY_F)
	_pad(7, JOY_BUTTON_START)
	if game.series or game.page != Controls.Page.FIGHTERS or game.controls.seat_of(7) != 1:
		_fail("The first Start on a pad without a fighter must get it one and do nothing else")
	_play(7)
	if not game.series or game.controls.seats[0].source != Controls.WASD or game.controls.seats[1].source != 7:
		_fail("The next Start must begin a duel between the two of them")
	_fresh_game()
	_key(KEY_C)
	_key(KEY_C)
	_play()
	if not game.series or game.series.players != [0, 1] or not game.controls.humans().is_empty():
		_fail("Starting a deliberate CPU duel must leave both seats under CPU control")


func _title_settings() -> void:
	_boot()
	_pad(9, JOY_BUTTON_LEFT_SHOULDER)
	if not game.settings or game.controls.seat_of(9) != 0:
		_fail("Title Settings must lend the opening pad a seat")
		return
	_pad(9, JOY_BUTTON_B)
	if game.settings or game.controls.cursor != 0 or not game.controls.lineup().is_empty():
		_fail("Cancel must return the temporary seat and restore the title selector")
	_key(KEY_SPACE)
	if not game.series or game.series.players != [0, 1] or game.controls.seats[0].source != Controls.WASD or game.controls.seats[1].source != Controls.CPU:
		_fail("After cancelling pad Settings the keyboard must still be able to start Solo")
	_boot()
	_pad(9, JOY_BUTTON_LEFT_SHOULDER)
	Input.joy_connection_changed.emit(9, false)
	_key(KEY_ESCAPE)
	_click_on(KEY_SPACE)
	if not game.series or game.controls.seat_of(Controls.WASD) != 0 or game.controls.seats[1].source != Controls.CPU:
		_fail("Cancelling after a temporary pad disconnect must not leave a CPU blocking Solo")
	# Whoever saves a rule comes back to the title as it was. Whoever saves new buttons keeps the seat they belong to,
	# and Solo is theirs then.
	_boot()
	_key(KEY_O)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	if game.settings or game.page != Controls.Page.TITLE or not game.controls.lineup().is_empty():
		_fail("Saving a rule from the title must return the temporary seat")
	_key(KEY_SPACE)
	if not game.series or game.series.players != [0, 1] or game.controls.seats[0].source != Controls.WASD:
		_fail("Changing a rule, saving and Space must start Solo")
	_boot()
	_key(KEY_O)
	game.settings.layouts[0].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	_key(KEY_ENTER)
	_pad(9, JOY_BUTTON_X)
	if game.settings or game.series or game.controls.lineup() != [0] or game.controls.seat_of(Controls.WASD) != 0:
		_fail("Saving new buttons from the title must keep their owner's seat, and Solo from anyone else")
	_key(KEY_SPACE)
	if not game.series or game.series.players != [0, 1] or game.controls.seats[0].source != Controls.WASD or game.controls.seats[1].source != Controls.CPU:
		_fail("Changing a button, saving and Space must start Solo")


func _team_setup() -> void:
	_fresh_game()
	_pad(9, JOY_BUTTON_DPAD_UP)
	if game.controls.lineup().size() != 4 or game.controls.seats[0].source != 9 or game.controls.humans().size() != 1:
		_fail("Quick 2v2 must include the requesting pilot, not deal four CPUs")
	_fresh_game()
	_key(KEY_F)
	_pad(7, JOY_BUTTON_DPAD_UP)
	_play(7)
	_ticks(69)
	if not game.series or game.controls.humans() != [0, 2] or game.controls.seats[0].source != Controls.WASD or game.controls.seats[2].source != 7:
		_fail("F then a friend's D-pad Up and Start should pair the two humans against CPUs")
	else:
		var partner := game.series.fighters[2]
		_pad(7, JOY_BUTTON_A)
		_ticks(1)
		if partner.velocity.y >= 0 or not game.series.fighters[0].ground:
			_fail("The friend should control only their new teammate from the first jump")
	_fresh_game()
	_key(KEY_F)
	_pad(7, JOY_BUTTON_A)
	_pad(7, JOY_BUTTON_DPAD_UP)
	var seats := game.controls.seats
	if game.controls.lineup().size() != 4 or seats[0].source != Controls.WASD or seats[2].source != 7:
		_fail("Two friends should team up against two CPUs without leaving and rejoining")
		return
	_mix()
	if seats[1].source != 7 or seats[2].source != Controls.CPU:
		_fail("Friends should be able to face off in the same lobby")
	_pad_press(7, JOY_BUTTON_DPAD_LEFT, true)
	_mix()
	_pad_press(7, JOY_BUTTON_DPAD_LEFT, false)
	_play()
	if game.series.fighters[0].side != game.series.fighters[2].side or seats[2].source != 7 or seats[2].move_axis():
		_fail("A paired pad must own its new teammate with no stuck direction")
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_T)
	_pad(7, JOY_BUTTON_DPAD_UP)
	if seats[2].source != 7:
		_fail("Teams are locked until returning to the lobby")
	_fresh_game()
	for id: int in [4, 8, 5, 2]:
		_pad(id, JOY_BUTTON_X)
	seats = game.controls.seats
	_pad(7, JOY_BUTTON_DPAD_UP)
	if seats[0].source != 4 or seats[1].source != 8 or seats[2].source != 5 or seats[3].source != 2:
		_fail("An unused controller cannot rearrange a full rack of friends")
	var partners := []
	for i: int in 3:
		partners.append(seats[2].source)
		for press: int in 2:
			_pad(5, JOY_BUTTON_DPAD_UP)
	partners.sort()
	if partners != [2, 5, 8] or seats[0].source != 4 or seats[2].source != 5:
		_fail("Four pads must be able to cycle through all teammate pairings")


# With four in, the button for teams goes to everyone for themselves first, and then back to mixed teams.
func _mix() -> void:
	for press: int in 2:
		_key(KEY_T)


func _spare_join() -> void:
	_fresh_game()
	_pad(3, JOY_BUTTON_A)
	_pad(1, JOY_BUTTON_A)
	_pad(1, JOY_BUTTON_DPAD_UP)
	_key(KEY_A)
	_pad(7, JOY_BUTTON_A)
	if game.controls.humans() != [0, 2] or game.notice_time <= 0 or not "SELECT A CPU" in game.notice:
		_fail("A spare pad on a teammate must be directed to a CPU, not asked to leave")
	_key(KEY_D)
	if game.notice_time > 0:
		_fail("Moving onto a CPU must clear the occupied warning")
	_pad(7, JOY_BUTTON_A)
	if game.controls.seats[1].source != 7 or game.controls.seats[2].source != 1:
		_fail("A must take the focused CPU without moving the teammate")
	_pad(8, JOY_BUTTON_DPAD_LEFT)
	if game.controls.seats[3].source != 8:
		_fail("Any other button must take the last CPU instead of moving the choice")
	_fresh_game()
	_key(KEY_F)
	_pad(1, JOY_BUTTON_A)
	_play()
	_ticks(69)
	_key(KEY_ESCAPE)
	_pad(7, JOY_BUTTON_A)
	if not game.paused or game.notice_time <= 0 or "CPU" in game.notice:
		_fail("A paused human duel has no CPU to select and no open seats")


func _sparse_cpu_hint() -> void:
	_fresh_game()
	_pad(3, JOY_BUTTON_A)
	_key(KEY_C)
	_key(KEY_A)
	_key(KEY_A)
	_key(KEY_C)
	if game.notice_time <= 0 or "OPEN SEAT" not in game.notice:
		_fail("Adding a CPU on a human should point to an open seat, got: " + game.notice)


func _house_rules() -> void:
	var path := "user://test-house-%d.cfg" % OS.get_process_id()
	_fresh_game(path)
	_key(KEY_F)
	_pad(7, JOY_BUTTON_A)
	_key(KEY_O)
	var rows := game.settings.rows()
	var disarms := rows.find(&"disarms")
	for press: int in 2:
		_pad(7, JOY_BUTTON_DPAD_LEFT) # Wraps from never to every map
	for row: int in disarms:
		_key(KEY_DOWN)
	_key(KEY_RIGHT)
	for row: int in rows.find(&"climb") - disarms:
		_pad(7, JOY_BUTTON_DPAD_DOWN)
	_pad(7, JOY_BUTTON_DPAD_LEFT)
	_pad(7, JOY_BUTTON_A)
	if game.series or game.controls.lineup() != [0, 1] or not FileAccess.file_exists(path):
		_fail("Saving a mixed-device rules edit must not start play or alter seats")
		return
	_fresh_game(path)
	_pad(2, JOY_BUTTON_LEFT_SHOULDER)
	_key(KEY_R)
	_pad(2, JOY_BUTTON_B)
	_key(KEY_F)
	_pad(2, JOY_BUTTON_A)
	_play()
	if not game.series.arena.lies or not game.series.only_disarms() or game.series.rules.climb:
		_fail("A restart and cancelled reset must retain the canyon on its back, the first cut that disarms and no climbing")
	_fresh_game(path)
	_pad(2, JOY_BUTTON_LEFT_SHOULDER)
	_pad(2, JOY_BUTTON_X)
	_pad(2, JOY_BUTTON_A)
	_fresh_game(path)
	if game.rules.tilt != Rules.Tilt.ALWAYS or not game.rules.disarms:
		_fail("A single pad Join followed by Save must not wipe the rules somebody changed")
	_key(KEY_O)
	_key(KEY_R)
	_key(KEY_TAB)
	_key(KEY_R)
	_key(KEY_ENTER)
	_fresh_game(path)
	if game.rules.tilt != Rules.Tilt.ALWAYS:
		_fail("Switching pages must disarm an earlier reset request")
	_pad(2, JOY_BUTTON_LEFT_SHOULDER)
	_pad(2, JOY_BUTTON_X)
	_pad(2, JOY_BUTTON_X)
	_key(KEY_ENTER)
	_fresh_game(path)
	if game.rules.tilt != Rules.Tilt.SOMETIMES or game.rules.disarms or not game.rules.climb:
		_fail("Confirming the reset must restore defaults on disk")
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		_fail("Could not remove test house rules")


func _lobby_guide() -> void:
	_fresh_game()
	_key(KEY_F)
	_pad(7, JOY_BUTTON_DPAD_DOWN)
	_pad(7, JOY_BUTTON_A)
	_pad(7, JOY_BUTTON_START)
	if game.series or game.controls.humans() != [0, 1]:
		_fail("The press that opens the guide must bring its pad in, and trying controls there must not start play")
		return
	_pad(7, JOY_BUTTON_B)
	if not game.guide:
		_fail("A tap on B is a move to try in the guide, so it must not close it")
	_leave_guide(7)
	_key(KEY_H)
	_key(KEY_G)
	_key(KEY_ESCAPE)
	_click_on(KEY_H)
	_click_choice(0) # The guide is in front, so nobody gets seated or greeted
	_click(Ui.GuidePage.BUTTONS[KEY_ESCAPE].get_center())
	_pad(7, JOY_BUTTON_DPAD_UP)
	_play(7)
	if not game.series or game.controls.humans() != [0, 2] or game.controls.seats[2].source != 7:
		_fail("Closing the guide with pad, keyboard or mouse should preserve quick pairing")
		return
	_ticks(69)
	_pad(7, JOY_BUTTON_BACK)
	_ticks(24)
	_pad(7, JOY_BUTTON_Y)
	if not game.guide or game.settings or game.controls.guide_seat() != 2:
		_fail("The pause guide must show the requesting pad's layout, not open its editor")
		return
	_key(KEY_W)
	if game.controls.guide_seat() != 0:
		_fail("The guide must follow a seated player's press without resuming")
	_leave_guide(7)
	if game.guide or not game.paused or game.controls.humans() != [0, 2]:
		_fail("Back from the pause guide must not yield a seat or resume the match")
	_pad(7, JOY_BUTTON_START)
	if game.paused:
		_fail("Resume should work immediately after closing the pause guide")


# A gamepad holds B to close the guide.
func _leave_guide(device: int) -> void:
	_pad_press(device, JOY_BUTTON_B, true)
	_ticks(30)
	_pad_press(device, JOY_BUTTON_B, false)


# The arrow on one side of a rule's value.
func _arrow(row: int, side: int) -> Vector2:
	return Vector2(Settings.ARROWS[int(side > 0)], game.settings.row_rect(row).get_center().y)


func _mouse_setup() -> void:
	_boot()
	_click_on(KEY_ENTER) # Play
	_click_choice(2) # Golden Sword
	_click_on(KEY_ENTER) # On to the fighters
	_click_choice(0)
	_click_on(KEY_C)
	_click_on(KEY_O)
	if not game.settings or game.mode != Series.Mode.PAY or game.controls.lineup() != [0, 1]:
		_fail("Mouse controls must select a mode, join, add a CPU and open the editor")
		return
	_click(_arrow(0, -1))
	_click(_tab(Settings.Page.PERKS))
	_click(_arrow(0, 1)) # All of them off
	_click(Settings.RESET.get_center()) # Arm reset, do not reset
	_click(Settings.SAVE.get_center())
	if game.settings or game.rules.tilt != Rules.Tilt.NEVER or game.rules.perks or game.series:
		_fail("Clicks on tabs, arrows and Save must edit the draft without starting play")
		return
	_click_on(KEY_O)
	_click(_arrow(0, 1))
	_click(Settings.CANCEL.get_center())
	_click_on(KEY_ENTER)
	_ticks(69)
	if not game.series or game.series.mode != Series.Mode.PAY or game.series.rules.tilt != Rules.Tilt.NEVER or _swings(game.series.fighters[0]):
		_fail("Cancel must discard the last edit; Start must not leak a click into combat")
		return
	_key(KEY_ESCAPE)
	_click_on(KEY_ENTER)
	_ticks(1)
	if game.paused or _swings(game.series.fighters[0]):
		_fail("A mouse resume cannot also slash")
	var first := game.series
	_play_out()
	_click_on(KEY_ENTER)
	if game.series == first or game.series.mode != Series.Mode.PAY or game.series.map != 1:
		_fail("Clicking Rematch must start a new series with the same selection")
		return
	_play_out()
	_click_on(KEY_ESCAPE)
	if game.series or game.controls.lineup() != [0, 1]:
		_fail("Clicking Back must return to the fighters who were there")


func _default_loadout() -> void:
	_fresh_game()
	_calm()
	game.next_seed = 108
	_key(KEY_F)
	_pad(3, JOY_BUTTON_A)
	_key(KEY_SPACE)
	_play()
	_ticks(68)
	var actor := game.series.fighters[0]
	if actor.hp != 1 or not actor.sword.in_hand():
		_fail("Everybody must begin with one life and their sword in hand")
	var arena := game.series.arena
	if arena.width <= 768 or arena.height <= 432 or actor.stage != arena:
		_fail("Wide should have a larger world, not just a smaller sprite")
	_press(KEY_SPACE, true)
	_pad(3, JOY_BUTTON_X)
	_ticks(1)
	if actor.dash <= 0 or actor.dash != game.series.fighters[1].dash:
		_fail("Space and pad X should start the same dash without giving up a seat")
	_press(KEY_SPACE, false)
	_ticks(60)
	_room()
	_stand([Vector2(540, 648), Vector2(740, 648)])
	actor = game.series.fighters[0]
	var slashes: Array[int] = []
	game.series.event.connect(func(kind: StringName, who: int, _target: int, _at: Vector2, _value: int) -> void:
		if kind == &"slash":
			slashes.append(who))
	var up := _screen(actor.center()) + Vector2.UP * 90
	for many: int in 3:
		_click(up)
		_ticks(30)
		if slashes.size() != many + 1:
			_fail("Each fresh click should slash once, expected %d got %d" % [many + 1, slashes.size()])
			return
	_click(up, MOUSE_BUTTON_RIGHT)
	_ticks(12)
	_click(up)
	_ticks(12)
	if actor.sword.in_hand() or slashes.size() != 3:
		_fail("A right click must throw the sword, and nobody slashes without one")


func _mode_recall() -> void:
	var path := "user://test-mode-%d.cfg" % OS.get_process_id()
	var previous := ConfigFile.new()
	previous.set_value("rules", "seconds", 45)
	if previous.save(path) != OK:
		_fail("Could not create a previous-edition preset")
		return
	_fresh_game(path)
	if not game.rules.dynamic_camera:
		_fail("Older presets must retain the moving camera")
	_key(KEY_TAB)
	for press: int in 2: # The first one only brings the pad in.
		_pad(5, JOY_BUTTON_Y)
	_fresh_game(path)
	if game.mode != Series.Mode.SLAYER or game.rules.seconds != 45:
		_fail("Changing mode must survive restart without losing older rules")
	_boot(path)
	_pad(9, JOY_BUTTON_X)
	if not game.series or game.series.mode != Series.Mode.SLAYER or game.series.rules.seconds != 45:
		_fail("Title shortcut must use the saved mode and rules")
	_fresh_game(path)
	_key(KEY_O)
	_pad(5, JOY_BUTTON_LEFT_SHOULDER) # Controls, the last tab
	_pad(5, JOY_BUTTON_LEFT_SHOULDER) # Sound
	_pad(5, JOY_BUTTON_LEFT_SHOULDER) # Terrain
	_key(KEY_UP)
	_key(KEY_LEFT)
	_pad(5, JOY_BUTTON_START)
	_fresh_game(path)
	_key(KEY_F)
	_key(KEY_C)
	_play()
	if game.series.mode != Series.Mode.SLAYER or not game.series.timed or not game.rules.still:
		_fail("The next launch must use the chosen game and still skyline, not revert to elimination")
	# Files from before a prize could turn the canyon leave that on, unless nobody wanted prizes at all, or never 2.5D.
	var all := Rules.ALL_PERKS
	var tilts: int = Rules.CARDS[Rules.World.TILT]
	for case: Array in [[null, null, null, all], [254, null, null, all - 1], [0, null, null, 0], [null, null, Rules.Tilt.NEVER, all - tilts],
			[all - tilts, all, null, all - tilts], [all - 1, all, Rules.Tilt.NEVER, all - 1]]:
		var pool := ConfigFile.new()
		for i: int in 3:
			pool.set_value("rules", ["perks", "known_perks", "tilt"][i], case[i])
		var loaded := Rules.new()
		if pool.save(path) != OK or loaded.read_from(path) != OK or loaded.perks != case[3]:
			_fail("Power-ups %s of %s with tilt %s must load as %d, got %d" % (case + [loaded.perks]))
	var chosen := Rules.new()
	chosen.disarms = true
	chosen.seconds = 45
	var kept := Rules.new()
	if chosen.save_to(path) != OK or kept.read_from(path) != OK or not kept.disarms or kept.seconds != 45:
		_fail("Rules must come back after a restart when somebody picked them")
	var changes := ConfigFile.new()
	if changes.load(path) != OK or Array(changes.get_section_keys("rules")) != ["seconds", "disarms", "known_worlds", "known_perks"]:
		_fail("A rule left alone must stay out of the file, or it would never get a new default")
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		_fail("Could not remove test mode")


# With swords there are only three modes to pick from, and two are enough for the Golden Sword.
func _sword_modes() -> void:
	var path := "user://test-sword-mode-%d.cfg" % OS.get_process_id()
	var saved := ConfigFile.new()
	saved.set_value("lobby", "mode", Series.Mode.DESK)
	if saved.save(path) != OK:
		_fail("Could not create a preset with a mode the sword game hasn't got")
		return
	_boot(path)
	if game.mode != Series.Mode.LAST:
		_fail("With swords, a saved Hot Rock has to start as Last Man Standing, not as %d" % game.mode)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_key(KEY_F)
	_pad(7, JOY_BUTTON_A)
	var picked: Array[int] = []
	for step: int in 3:
		_key(KEY_TAB)
		picked.append(game.mode)
	if picked != [Series.Mode.PAY, Series.Mode.SLAYER, Series.Mode.LAST]:
		_fail("With swords, Tab has to go through three modes and back round, not %s" % [picked])
	_key(KEY_ESCAPE)
	_click_choice(2)
	if game.mode != Series.Mode.PAY:
		_fail("The third card of three has to pick the Golden Sword, not %d" % game.mode)
	_key(KEY_ENTER)
	_play()
	if not game.series or game.series.mode != Series.Mode.PAY or game.series.players.size() != 2 or not game.series.job.sword:
		_fail("Two have to be able to fight for the Golden Sword")
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		_fail("Could not remove the preset with a mode the sword game hasn't got")


# Whoever opens the page gets the game with swords, also if they've saved something in the one with guns. Their volume and the keys
# they chose count in both, a gamepad has the new buttons, and nothing they saved for the guns is lost. ?guns=1 is the way back.
func _swords_for_all() -> void:
	var folder := "user://test-both-games-%d" % OS.get_process_id()
	DirAccess.make_dir_absolute(folder)
	var old := Main.Rules.new()
	for rule: Array in [[&"mode", Series.Mode.DESK], [&"ammo", 3], [&"music_volume", 4], [&"still", true]]:
		old.set(rule[0], rule[1])
	Bindings.swords = false
	var layouts: Array[Bindings] = []
	for id: int in 4:
		layouts.append(Bindings.new())
	layouts[0].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	layouts[0].bind(Bindings.Side.PAD, 5, 0, JOY_BUTTON_LEFT_SHOULDER)
	# With guns nobody needs a key for The Bro-Fu. With swords that's the throw.
	layouts[1].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	for slot: int in Bindings.SLOTS[Bindings.Side.DESK]:
		layouts[1].clear(Bindings.Side.DESK, 6, slot)
	var file := folder.path_join("controls.cfg")
	if old.save_to(folder.path_join("house-rules.cfg")) != OK or Controls.save_layouts(file, layouts) != OK:
		_fail("Could not save what somebody has from the game with guns")
		return
	var before := FileAccess.get_file_as_bytes(file)

	_opened(folder, [])
	var usual := Bindings.new()
	var first := game.controls.seats[0].layout
	if not game.rules.swords or game.mode != Series.Mode.LAST or game.rules.music_volume != 4 or not game.rules.still \
			or not game.notice.is_empty():
		_fail("Rules saved with guns must bring the sword game, its own mode, their volume and no complaint, not %s, %d, %d, %s and '%s'" \
			% [game.rules.swords, game.mode, game.rules.music_volume, game.rules.still, game.notice])
	if first.bits(Bindings.Side.DESK, KEY_UP) != Controls.JUMP or first.table[Bindings.Side.PAD] != usual.table[Bindings.Side.PAD]:
		_fail("The keys somebody chose with guns must work with swords too, and their gamepad must have the buttons for swords")
	if not game.controls.seats[1].layout.matches(usual):
		_fail("Keys with none to throw must not be taken over")
	_key(KEY_O)
	game.settings.draft.music_volume = 6
	game.settings.layouts[0].bind(Bindings.Side.DESK, 2, 1, KEY_I)
	_key(KEY_ENTER)
	_opened(folder, ["swords=1"])
	first = game.controls.seats[0].layout
	if game.rules.music_volume != 6 or not first.bits(Bindings.Side.DESK, KEY_UP) or not first.bits(Bindings.Side.DESK, KEY_I):
		_fail("What somebody changes with swords must be there next time, together with the keys they had")
	_opened(folder, ["guns=1"])
	if game.rules.swords or Bindings.swords or game.rules.ammo != 3 or game.rules.music_volume != 6:
		_fail("?guns=1 must bring the game with guns, with its own rules and the volume from both")
	if not game.controls.seats[0].layout.matches(layouts[0]) or not game.controls.seats[1].layout.matches(layouts[1]) \
			or FileAccess.get_file_as_bytes(file) != before:
		_fail("The sword game must leave the buttons for the game with guns alone")

	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	for case: Array in [
			[[], {}], [["swords=1"], {}], [["guns=1"], {&"swords": false}],
			[["swords=1", "tilt=1"], {&"tilt": Main.Rules.Tilt.ALWAYS}],
			[["tilt=0"], {&"tilt": Main.Rules.Tilt.NEVER, &"perks": Main.Rules.ALL_PERKS & ~Main.Rules.CARDS[Main.Rules.World.TILT]}],
			[["swords=1", "fall=1"], {&"tilt": Main.Rules.Tilt.FALLS}], [["fall=1"], {&"tilt": Main.Rules.Tilt.FALLS}],
			[["onecut=1"], {&"disarms": false}], [["onecut=0"], {&"disarms": true}],
			[["swing=combo"], {&"swing": Main.Rules.Swing.COMBO}], [["swing=beam"], {&"swing": Main.Rules.Swing.BEAM}],
			[["swing=steady"], {&"swing": Main.Rules.Swing.STEADY}],
			[["flip=up"], {&"flip": Main.Rules.Flip.UP}], [["flip=over"], {&"flip": Main.Rules.Flip.OVER}],
			[["swords=1", "skill=0"], {&"skill": 0}], [["skill=2"], {&"skill": 2}]]:
		_opened(folder, case[0])
		var expected := {&"swords": true, &"tilt": Main.Rules.Tilt.SOMETIMES, &"disarms": false, &"skill": Main.Rules.Skill.TRY_HARD,
				&"swing": Main.Rules.Swing.FREE, &"perks": Main.Rules.ALL_PERKS, &"flip": Main.Rules.Flip.OFF}
		expected.merge(case[1], true)
		for rule: StringName in expected:
			if game.rules.get(rule) != expected[rule]:
				_fail("With %s in the address, %s must be %s and not %s" % [case[0], rule, expected[rule], game.rules.get(rule)])
	_boot()
	if DirAccess.remove_absolute(folder) != OK:
		_fail("Opening the page must not leave any files behind")


# The sword game has five short pages of settings. Whatever is changed there is still there next time, and nothing else is touched.
func _sword_settings() -> void:
	var folder := "user://test-sword-settings-%d" % OS.get_process_id()
	DirAccess.make_dir_absolute(folder)
	var file := folder.path_join("house-rules.cfg")
	var old := Rules.new()
	for rule: Array in [[&"ammo", 3], [&"worlds", 1], [&"forms", 6], [&"skill", Rules.Skill.CRACKED]]:
		old.set(rule[0], rule[1])
	if old.save_to(file) != OK:
		_fail("Could not save what somebody has from the game with guns")
		return
	_opened(folder, [])
	_key(KEY_O)
	var screen := game.settings
	var titles: Array[String] = []
	if not screen.label(0).contains("2.5D"):
		_fail("The first thing in the settings must say that it's about 2.5D, not '%s'" % screen.label(0))
	for each: Settings.Page in screen.pages():
		titles.append(screen.title(screen.page))
		if each != screen.page:
			_fail("Tab must open the pages in the order of their tabs, not %s after %s" % [screen.page, each])
		if each != Settings.Page.CONTROLS:
			if screen.row_rect(screen.count() - 1).end.y > Settings.TOP + Settings.TALL:
				_fail("The rows of %s don't fit on the page" % titles.back())
			for row: int in screen.count():
				var before := screen.value(row)
				_key(KEY_LEFT if each == Settings.Page.SOUND else KEY_RIGHT)
				if screen.value(row) == before or screen.hint().is_empty() or screen.label(row).is_empty():
					_fail("%s under %s must change from %s and say what it does" % [screen.label(row), titles.back(), before])
				_key(KEY_DOWN)
		_key(KEY_TAB)
	if titles != ["RULES", "POWER-UPS", "TERRAIN", "SOUND", "CONTROLS"]:
		_fail("The settings of the sword game have other pages: %s" % [titles])
	_key(KEY_TAB)
	for perk: int in [Perks.Perk.TWIN, Perks.Perk.BLAST]:
		_click(Vector2(Settings.ARROWS[1], screen.row_rect(perk + 1).get_center().y))
		if screen.value(perk + 1) != "OFF" or screen.value(0) != "CUSTOM" or screen.label(perk + 1) != Perks.NAMES[perk]:
			_fail("A click has to switch %s off" % Perks.NAMES[perk])
	var wanted := screen.draft.duplicate() as Rules
	_key(KEY_ENTER)
	_opened(folder, [])
	for key: StringName in Rules.OPTIONS.keys() + [&"perks"]:
		if game.rules.get(key) != wanted.get(key):
			_fail("%s must be %s next time as well, not %s" % [key, wanted.get(key), game.rules.get(key)])
	if game.rules.perks & Rules.SWORD_PERKS != Rules.SWORD_PERKS & ~(1 << Perks.Perk.TWIN) & ~(1 << Perks.Perk.BLAST):
		_fail("Two power-ups are switched off, not %s" % String.num_int64(game.rules.perks, 2))

	# What only the address asks for is never saved, unless it's what they choose themselves.
	_opened(folder, ["tilt=1", "onecut=%d" % int(wanted.disarms), "skill=0"])
	_key(KEY_O)
	game.settings.draft.lifts = not game.settings.draft.lifts
	_key(KEY_ENTER)
	_opened(folder, ["tilt=1"])
	_key(KEY_O)
	game.settings.draft.tilt = Rules.Tilt.NEVER
	_key(KEY_ENTER)
	_opened(folder, [])
	if game.rules.lifts == wanted.lifts or game.rules.disarms != wanted.disarms or game.rules.skill != Rules.Skill.CRACKED \
			or game.rules.tilt != Rules.Tilt.NEVER:
		_fail("Only what somebody changed may be saved, not what the address asked for: %s, %s, %s, %s" \
			% [game.rules.lifts, game.rules.disarms, game.rules.skill, game.rules.tilt])

	# Reset only counts for what the pages show.
	_key(KEY_O)
	_key(KEY_R)
	_key(KEY_R)
	_key(KEY_ENTER)
	var saved := Rules.new()
	var usual := Rules.new()
	if saved.read_from(file) != OK:
		_fail("The settings can't be read any more")
	for page: Settings.Page in Settings.SWORD_ROWS:
		for key: StringName in Settings.SWORD_ROWS[page]:
			if saved.get(key) != usual.get(key):
				_fail("Resetting must bring back %s" % key)
	if saved.perks != usual.perks or saved.ammo != 3 or saved.worlds != 1 or saved.forms != 6 or saved.skill != Rules.Skill.CRACKED:
		_fail("Resetting must bring back every power-up and leave the game with guns and the computer players alone")
	# Without 2.5D in the address no prize brings it. Whoever switches another one off then doesn't switch off that one for good.
	_opened(folder, ["tilt=0"])
	_key(KEY_O)
	game.settings.draft.perks ^= 1 << Perks.Perk.TWIN
	_key(KEY_ENTER)
	_opened(folder, [])
	if game.rules.perks != Rules.ALL_PERKS & ~(1 << Perks.Perk.TWIN):
		_fail("Only TWIN is switched off, not %s" % String.num_int64(game.rules.perks, 2))

	# The buttons have other names, and a gamepad has three for a slash.
	_key(KEY_O)
	_key(KEY_Q)
	screen = game.settings
	if screen.page != Settings.Page.CONTROLS or not screen.label(4).begins_with("SLASH") or not screen.label(6).begins_with("THROW") \
			or screen.count() != 8 or screen.binding(4, 5) != JOY_BUTTON_RIGHT_SHOULDER:
		_fail("The controls page must show the buttons of the sword game")
	_click(Settings.cell_rect(4, 5).get_center())
	if not screen.listening or screen.column != 5:
		_fail("The third button of a gamepad must be there to change")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))

	# There are no twists to pick, so the fight starts from the fighters.
	_opened(folder, [])
	for press: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_ENTER]:
		_key(press)
	if not game.series or game.page != Controls.Page.FIGHTERS:
		_fail("With swords, Enter on the fighters must start the match")
	_ticks(90)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_ESCAPE)
	if game.series or game.page != Controls.Page.FIGHTERS:
		_fail("Leaving a sword fight must lead back to the fighters")
	_opened(folder, [])
	_pad(7, JOY_BUTTON_START)
	_pad(7, JOY_BUTTON_START)
	_pad(7, JOY_BUTTON_START)
	_pad(7, JOY_BUTTON_START)
	if not game.series or 0 not in game.controls.humans() or game.controls.seats[0].source != 7:
		_fail("Start has to lead a gamepad from the title into a sword fight, with a fighter of its own")
	_boot()
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)


# A row in the settings that does nothing is worse than none. So the sword game mustn't decide that rule by itself, and a fight
# with its first choice has to go differently from the same one with its last. What no fight shows, somebody has to read at least.
func _rows_that_count() -> void:
	var code := _code("res://game")
	for page: Settings.Page in Settings.SWORD_ROWS:
		for key: StringName in Settings.SWORD_ROWS[page]:
			if key in Rules.BARE:
				_fail("The sword game decides %s by itself, so it can't be in the settings" % key)
			elif key in [&"still", &"music_volume", &"effects_volume", &"rumble"]:
				if not code.contains(".%s" % key):
					_fail("Nobody reads %s, so it can't be in the settings" % key)
			elif not _tells_apart(key, 12 if page == Settings.Page.ROOFS else 0, 3000):
				_fail("%s does nothing in a sword fight, so it can't be in the settings" % key)
	if _tells_apart(&"ammo", 0, 600):
		_fail("Shots don't count with swords, so a fight mustn't go differently with more of them")
	for perk: int in Perks.NAMES.size():
		var rules := Rules.new()
		rules.swords = true
		rules.perks = 1 << perk
		rules.disarms = perk == Perks.Perk.HOOK # Once every cut kills that one never comes up.
		if Fight.new(7, rules).series.perks._deck != [perk]:
			_fail("Only %s is left, so nothing else can come up" % Perks.NAMES[perk])


# Everything the game is made of but its menus and the rules themselves, as text.
func _code(folder: String) -> String:
	var text := ""
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(".gd") and name not in ["settings.gd", "rules.gd"]:
			text += FileAccess.get_file_as_string(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(folder):
		if name != "ui":
			text += _code(folder.path_join(name))
	return text


# Whether a sword fight goes differently with the first choice for a rule than with the last. What only changes the terrain shows
# as soon as the right map opens. For the others it takes some fighting, up to this many ticks in each of three fights.
func _tells_apart(key: StringName, maps: int, longest: int) -> bool:
	var choices: Array = Rules.OPTIONS[key]
	for start: int in maps + 3:
		var pair: Array[Fight] = []
		for choice: Variant in [choices.front(), choices.back()]:
			var rules := Rules.new()
			rules.swords = true
			rules.set(key, choice)
			pair.append(Fight.new(100 + start, rules))
		for tick: int in longest if start >= maps else 1:
			if pair[0].tick() != pair[1].tick():
				return true
	return false


# Four computer players with swords, each for themselves, with a time limit so that people come back.
class Fight:
	var series: Series
	var _inputs := Controls.new()
	var _minds: Array[Main.Cpu] = []

	func _init(key: int, rules: Rules) -> void:
		_inputs.solo = true
		rules.solo = true
		for id: int in 4:
			_inputs.seats[id].assign(Controls.CPU)
			_minds.append(Main.Cpu.new(key, id, rules.skill))
		series = Series.new(_inputs, key, Series.Mode.SLAYER, rules)

	## Goes on by a tick, and tells what there is to see then.
	func tick() -> Array:
		var stage := series.arena
		var seen := [series.phase, series.map, stage.night, stage.world, stage.view, stage.width, stage.platforms.size(), stage.pods, stage.doors]
		for body: Series.Fighter in series.fighters:
			seen.append_array([body.pos, body.hp])
			if series.phase == Series.Phase.PLAY and body.hp > 0:
				_minds[body.id].drive(1.0 / 60, series, body, _inputs.seats[body.id])
		series.step(1.0 / 60)
		_inputs.end_tick()
		return seen


func _custom_controls() -> void:
	var path := "user://test-controls-%d.cfg" % OS.get_process_id()
	_fresh_game(path)
	_key(KEY_O)
	_key(KEY_Q) # Controls, the last tab
	var screen := game.settings
	if not screen or screen.page != Settings.Page.CONTROLS:
		_fail("Q from the first page must reach the Controls tab")
		return
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	if game.settings:
		_fail("Outside edit mode, Enter must still save and close the editor")
		return
	_key(KEY_O)
	_key(KEY_Q)
	screen = game.settings
	_key(KEY_SPACE) # Edit mode
	_key(KEY_DOWN)
	_key(KEY_DOWN) # Jump
	_key(KEY_ENTER) # Listen on the first keyboard slot
	_key(KEY_ENTER) # Reserved: keep listening
	if not screen.listening or screen.binding(2, 0) != KEY_W:
		_fail("A reserved key must not bind or end listening")
	_key(KEY_UP)
	if screen.listening or screen.binding(2, 0) != KEY_UP or screen.binding(3, 0) != KEY_S:
		_fail("The next key press must replace only the selected slot")
	_key(KEY_ESCAPE) # Out of edit mode to reach the player picker
	_key(KEY_RIGHT) # P2, who will play on pad 4
	_key(KEY_SPACE)
	if screen.seat != 1 or screen.binding(2, 0) != KEY_W:
		_fail("Right outside edit mode must show P2's own layout")
	for i: int in 3:
		_key(KEY_RIGHT) # First pad slot
	_pad(4, JOY_BUTTON_A) # Listen
	_pad(4, JOY_BUTTON_RIGHT_SHOULDER)
	if screen.binding(2, 3) != JOY_BUTTON_RIGHT_SHOULDER:
		_fail("Pad A must listen and the next pad press must bind")
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	if game.settings != screen or screen.listening or screen.binding(2, 3) != JOY_BUTTON_RIGHT_SHOULDER:
		_fail("Esc while listening must cancel only the capture")
	_key(KEY_ESCAPE)
	if game.settings != screen or screen.editing:
		_fail("Esc in edit mode must leave edit mode, not the editor")
	_key(KEY_ENTER)
	if game.settings or not FileAccess.file_exists(_keys_file(path)):
		_fail("Enter after editing must save the new controls")
		return
	_fresh_game(path)
	_key(KEY_TAB) # A mode change rewrites the preset
	_fresh_game(path)
	var table := game.controls.seats[0].layout
	if table.bits(Bindings.Side.DESK, KEY_UP) != Controls.JUMP or table.bits(Bindings.Side.DESK, KEY_W):
		_fail("A saved keyboard binding must survive a restart and a mode change")
	table = game.controls.seats[1].layout
	if table.bits(Bindings.Side.PAD, JOY_BUTTON_RIGHT_SHOULDER) != Controls.JUMP or table.bits(Bindings.Side.PAD, JOY_BUTTON_A):
		_fail("A saved pad binding must survive a restart and a mode change")
	if not table.bits(Bindings.Side.DESK, KEY_W) or not game.controls.seats[0].layout.bits(Bindings.Side.PAD, JOY_BUTTON_A):
		_fail("Each player's edits must stay in their own layout")
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A) # Menu Join stays on A
	_play()
	_ticks(68)
	if not game.series or game.series.fighters.size() != 2:
		_fail("Fixed menu keys must still join and start after rebinding")
		return
	var hero := game.series.fighters[0]
	var mate := game.series.fighters[1]
	_press(KEY_W, true)
	_pad_press(4, JOY_BUTTON_A, true)
	_ticks(1)
	if game.controls.seats[0].held or game.controls.seats[1].held:
		_fail("Replaced inputs must stop jumping in play")
	_press(KEY_W, false)
	_pad_press(4, JOY_BUTTON_A, false)
	_press(KEY_UP, true)
	_pad_press(4, JOY_BUTTON_RIGHT_SHOULDER, true)
	_ticks(1)
	if hero.velocity.y * hero.down >= 0 or mate.velocity.y * mate.down >= 0:
		_fail("New jump bindings must lift both fighters")
	_press(KEY_UP, false)
	_pad_press(4, JOY_BUTTON_RIGHT_SHOULDER, false)

	# Mouse: click a slot to listen, click away to back out, click it again to bind,
	# any other button binds anywhere, right-click clears, then cancel it all.
	_fresh_game(path)
	_key(KEY_F) # Seated, so the cancel below keeps P1
	_key(KEY_O)
	_click(_tab(Settings.Page.CONTROLS))
	screen = game.settings
	_click(Settings.cell_rect(5, 2).get_center()) # Dash, third keyboard slot
	if not screen or not screen.listening or not screen.editing:
		_fail("Clicking a slot must open it for a new input")
		return
	_click(Settings.SAVE.get_center()) # Away from the slot
	if game.settings != screen or screen.listening or screen.editing or screen.binding(5, 2) != KEY_G:
		_fail("A left click away from the slot must cancel and return to view mode")
	if screen.binding(4, 0) != Bindings.MOUSE | MOUSE_BUTTON_LEFT:
		_fail("Backing out must not move the left button off Slash")
	_click(Settings.cell_rect(5, 2).get_center())
	_click(Settings.cell_rect(5, 2).get_center())
	if screen.listening or screen.editing or screen.binding(5, 2) != Bindings.MOUSE | MOUSE_BUTTON_LEFT or screen.binding(4, 0) != Bindings.NONE:
		_fail("Clicking the slot again must bind the left button, move it off Slash and leave edit mode")
	_click(Settings.cell_rect(1, 1).get_center()) # Move Right, second keyboard slot
	_click(Vector2(640, 500), MOUSE_BUTTON_RIGHT)
	if screen.listening or screen.binding(1, 1) != Bindings.MOUSE | MOUSE_BUTTON_RIGHT:
		_fail("Any other mouse button must bind wherever it is clicked")
	_click(Settings.cell_rect(1, 3).get_center()) # Move Right, first pad slot
	_click(Settings.cell_rect(1, 3).get_center())
	if screen.listening or screen.binding(1, 3) != JOY_BUTTON_DPAD_RIGHT:
		_fail("A click must cancel a pad capture, even on its own slot")
	_click(Settings.cell_rect(5, 0).get_center(), MOUSE_BUTTON_RIGHT)
	if screen.listening or screen.binding(5, 0) != Bindings.NONE:
		_fail("Right-clicking a slot must clear it")
	_click(Settings.CANCEL.get_center()) # Done
	if game.settings != screen or screen.editing:
		_fail("In edit mode the Esc keycap must read and act as Done")
	_click(Settings.CANCEL.get_center())
	table = game.controls.seats[0].layout
	if game.settings or table.bits(Bindings.Side.DESK, Bindings.MOUSE | MOUSE_BUTTON_LEFT) != Controls.ATTACK:
		_fail("Cancel must discard unsaved bindings")
	if table.bits(Bindings.Side.DESK, KEY_SPACE) != Controls.DODGE:
		_fail("Cancel must keep the cleared slot's old key")

	# Pad: Back cancels, B binds like any button, Start is reserved while listening
	# and saves straight from edit mode.
	_pad(4, JOY_BUTTON_LEFT_SHOULDER)
	_pad(4, JOY_BUTTON_LEFT_SHOULDER) # Controls, the last tab
	screen = game.settings
	_pad(4, JOY_BUTTON_Y) # Edit mode
	_pad(4, JOY_BUTTON_DPAD_DOWN) # Move Right
	for i: int in 4:
		_pad(4, JOY_BUTTON_DPAD_RIGHT) # Second pad slot
	_pad(4, JOY_BUTTON_A)
	_pad(4, JOY_BUTTON_BACK)
	if not screen or screen.listening or not screen.editing or screen.binding(1, 4) != Bindings.NONE:
		_fail("Pad Back must cancel a capture and stay in edit mode")
		return
	_pad(4, JOY_BUTTON_A)
	_pad(4, JOY_BUTTON_START)
	if not screen.listening or game.settings != screen:
		_fail("Start while listening must be refused, not saved or bound")
	_pad(4, JOY_BUTTON_B)
	if screen.listening or screen.binding(1, 4) != JOY_BUTTON_B or screen.binding(4, 3) != Bindings.NONE:
		_fail("Pad B must bind like any other button and move off Slash")
	_pad(4, JOY_BUTTON_START)
	table = game.controls.seats[1].layout
	if game.settings or table.bits(Bindings.Side.PAD, JOY_BUTTON_B) != Controls.RIGHT:
		_fail("Start in edit mode must save and close")

	# Reset on another page keeps controls; reset on Controls restores only them.
	_key(KEY_O)
	_key(KEY_LEFT) # Tilt World never
	_key(KEY_R)
	_key(KEY_R)
	_key(KEY_LEFT)
	_key(KEY_Q)
	if game.settings.bindings.bits(Bindings.Side.DESK, KEY_UP) != Controls.JUMP:
		_fail("Resetting the house rules must keep custom controls")
	_key(KEY_R)
	_key(KEY_R)
	_key(KEY_ENTER)
	_fresh_game(path)
	if not game.controls.seats[0].layout.matches(Bindings.new()) or game.rules.tilt != Rules.Tilt.NEVER:
		_fail("Resetting controls must restore default bindings and keep the house rules")
	if game.controls.seats[1].layout.bits(Bindings.Side.PAD, JOY_BUTTON_B) != Controls.RIGHT:
		_fail("Resetting P1's controls must leave P2's layout alone")
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		_fail("Could not remove test controls")


# The last row of the controls page has both sticks. One press or one click swaps them, for this player only.
func _swapped_sticks() -> void:
	var path := "user://test-sticks-%d.cfg" % OS.get_process_id()
	for keeps: bool in [false, true]:
		_fresh_game(path)
		_key(KEY_F)
		_pad(4, JOY_BUTTON_A)
		_pad(4, JOY_BUTTON_LEFT_SHOULDER)
		_pad(4, JOY_BUTTON_LEFT_SHOULDER) # Controls, the last tab
		var page := game.settings
		if not page or page.seat != 1 or page.page != Settings.Page.CONTROLS:
			_fail("A gamepad must open its own player's controls")
			return
		_pad(4, JOY_BUTTON_DPAD_UP)
		if not page.on_sticks(page.index) or page.label(page.index) != "STICKS":
			_fail("The sticks must have the last row")
		_pad(4, JOY_BUTTON_Y)
		if not page.bindings.swapped or page.editing or page.listening or not page.changed():
			_fail("Y on that row must swap the sticks at once")
		_pad(4, JOY_BUTTON_A if keeps else JOY_BUTTON_B)
		if game.settings or game.controls.seats[1].layout.swapped != keeps or game.controls.seats[0].layout.swapped:
			_fail("P2's sticks must be %s after leaving with %s, and nobody else's" % ["swapped" if keeps else "as before", "A" if keeps else "B"])
	_fresh_game(path)
	if not game.controls.seats[1].layout.swapped or game.controls.seats[0].layout.swapped:
		_fail("Swapped sticks must still be swapped after a restart")
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A)
	_play()
	_ticks(68)
	_axis(4, JOY_AXIS_RIGHT_X, 1.0)
	_ticks(2)
	if game.series.fighters[1].velocity.x <= 0.0:
		_fail("The right stick must move P2 now")
	_axis(4, JOY_AXIS_RIGHT_X, 0.0)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	# The same with keys and with the mouse.
	_fresh_game()
	_key(KEY_O)
	_key(KEY_Q)
	var screen := game.settings
	_key(KEY_UP)
	_key(KEY_SPACE)
	if not screen.bindings.swapped or screen.editing:
		_fail("Space on that row must swap the sticks at once")
	_key(KEY_UP)
	_key(KEY_SPACE) # Edit mode
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	if screen.bindings.swapped or screen.listening or not screen.editing:
		_fail("In edit mode Enter must swap them back without waiting for a button")
	_key(KEY_ENTER)
	_key(KEY_R)
	if screen.bindings.swapped:
		_fail("Clearing that row must put the sticks back")
	_key(KEY_ESCAPE)
	var last := screen.count() - 1
	var both := Settings.sticks_rect(last).get_center()
	_click(both)
	if not screen.bindings.swapped or screen.editing or screen.listening:
		_fail("One click must swap the sticks")
	_click(both, MOUSE_BUTTON_RIGHT)
	if screen.bindings.swapped or screen.editing:
		_fail("Right-clicking the sticks must put them back")
	_click(Settings.cell_rect(last, 1).get_center())
	if screen.bindings.swapped or screen.editing or screen.listening:
		_fail("There's nothing to choose for the mouse in that row")
	_click(both)
	_key(KEY_R)
	_key(KEY_R)
	if screen.bindings.swapped or screen.changed():
		_fail("Resetting the controls must put the sticks back")
	_key(KEY_ESCAPE)


func _pause_controls() -> void:
	var path := "user://test-pause-controls-%d.cfg" % OS.get_process_id()
	_fresh_game(path)
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A)
	_play()
	_ticks(68)
	var bout := game.series
	var hero := bout.fighters[0]
	_press(KEY_D, true) # Still held when the break starts
	_ticks(2)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_O)
	var screen := game.settings
	if not screen or not screen.locked or screen.page != Settings.Page.CONTROLS:
		_fail("O in pause must open the controls editor on its own")
		return
	_key(KEY_TAB)
	_key(KEY_Q)
	_click(_tab(Settings.Page.MATCH))
	if screen.page != Settings.Page.CONTROLS:
		_fail("House rule tabs must stay locked mid-series")
	_key(KEY_SPACE)
	_key(KEY_DOWN)
	_key(KEY_DOWN) # Jump
	_key(KEY_ENTER)
	_key(KEY_UP)
	_key(KEY_ESCAPE) # Done
	_key(KEY_ENTER) # Save
	if game.controls.seats[0].held:
		_fail("Saving new controls must drop holds from the old table")
	_press(KEY_D, false)
	if game.settings or not game.paused or game.series != bout:
		_fail("Saving controls must return to the same paused series")
		return
	if game.controls.seats[0].layout.bits(Bindings.Side.DESK, KEY_UP) != Controls.JUMP or not FileAccess.file_exists(_keys_file(path)):
		_fail("Controls saved from pause must apply and persist")
	if FileAccess.file_exists(path):
		_fail("A save from pause must not write the house rules")
	_click_on(KEY_O)
	if not game.settings or not game.settings.locked:
		_fail("Clicking the pause Controls key must open the editor")
	_key(KEY_ESCAPE)
	_pad(4, JOY_BUTTON_LEFT_SHOULDER)
	if not game.settings:
		_fail("Pad LB in pause must open the controls editor")
	_pad(4, JOY_BUTTON_B)
	if game.settings or not game.paused:
		_fail("Cancel must return to the pause screen")
	_key(KEY_ENTER) # Resume
	_ticks(2)
	_press(KEY_UP, true)
	_ticks(1)
	if hero.velocity.y * hero.down >= 0:
		_fail("A jump key saved mid-series must work on resume")
	_press(KEY_UP, false)
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(_keys_file(path))) != OK:
		_fail("Could not remove test pause controls")


func _controls_storage() -> void:
	var path := "user://test-storage-%d.cfg" % OS.get_process_id()
	var keys := _keys_file(path)
	# A rejected house rules file survives a controls save from pause byte for byte.
	var broken := ConfigFile.new()
	broken.set_value("rules", "seconds", 99)
	broken.save(path)
	var before := FileAccess.get_file_as_bytes(path)
	_fresh_game(path)
	game.next_seed = 108
	_key(KEY_F)
	_key(KEY_C)
	_play()
	_ticks(68)
	_key(KEY_ESCAPE)
	_key(KEY_O)
	_key(KEY_SPACE)
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_key(KEY_UP)
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	if FileAccess.get_file_as_bytes(path) != before or not FileAccess.file_exists(keys):
		_fail("A pause save must write only the controls file, even beside a rejected preset")

	# Mode changes write only the house rules.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(keys))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_fresh_game(path)
	_key(KEY_TAB)
	if not FileAccess.file_exists(path) or FileAccess.file_exists(keys):
		_fail("A mode change must not create a controls file")

	# An unreadable controls file falls back to defaults and leaves the house rules alone.
	var rules := ConfigFile.new()
	rules.set_value("rules", "seconds", 45)
	rules.save(path)
	var garbage := FileAccess.open(keys, FileAccess.WRITE)
	garbage.store_string("[[[ not a config")
	garbage.close()
	_fresh_game(path)
	if game.rules.seconds != 45 or not game.controls.seats[0].layout.matches(Bindings.new()):
		_fail("A broken controls file must not cost the house rules or leave odd bindings")
	if game.notice != "BAD CONTROLS FILE / USING DEFAULTS":
		_fail("A broken controls file needs its own notice, got '%s'" % game.notice)

	# One bad row only resets itself.
	var layouts := game.controls.layouts()
	layouts[0].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	Controls.save_layouts(keys, layouts)
	var tampered := ConfigFile.new()
	tampered.load(keys)
	tampered.set_value("p1", "dash_keys", "oops")
	tampered.save(keys)
	_fresh_game(path)
	var table := game.controls.seats[0].layout
	if table.bits(Bindings.Side.DESK, KEY_UP) != Controls.JUMP or table.bits(Bindings.Side.DESK, KEY_SPACE) != Controls.DODGE:
		_fail("A bad row must fall back alone and keep the rest of the file")
	if game.notice != "SOME CONTROLS REPAIRED" or game.rules.seconds != 45:
		_fail("A repaired controls file must say so and keep the house rules")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(keys))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _seat_controls() -> void:
	# In the lobby the editor opens on the opener's seat, joining them first if needed.
	_fresh_game()
	_pad(4, JOY_BUTTON_A)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_O)
	var screen := game.settings
	if not screen or game.controls.seat_of(Controls.WASD) != 2 or screen.seat != 2:
		_fail("Opening Settings unseated must join like F and edit that new seat")
		return
	_key(KEY_ESCAPE)
	if game.settings or game.controls.seat_of(Controls.WASD) != -1 or game.controls.lineup() != [0, 1]:
		_fail("Cancelling must hand back the seat that opening Settings took")
	if game.controls.cursor != 2:
		_fail("Cancelling must put the selection back where it was")
	_key(KEY_O)
	_key(KEY_ENTER)
	if game.settings or game.controls.seat_of(Controls.WASD) != -1:
		_fail("Saving must hand that seat back too, as long as its buttons are the same")
	_key(KEY_O)
	game.settings.layouts[2].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	_key(KEY_ENTER)
	if game.settings or game.controls.seat_of(Controls.WASD) != 2:
		_fail("Whoever saves new buttons must keep the seat they belong to")
	_pad(5, JOY_BUTTON_LEFT_SHOULDER)
	screen = game.settings
	if not screen or screen.seat != 1 or game.controls.seat_of(5) != 1:
		_fail("A seated pad must open on its own layout")
		return
	_pad(5, JOY_BUTTON_LEFT_SHOULDER) # Controls, the last tab
	_pad(5, JOY_BUTTON_DPAD_RIGHT)
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	if screen.seat != 0:
		_fail("Left and Right must step through the players in the lobby")
	_click(Settings.seat_rect().position + Vector2(20, 16))
	if screen.seat != 3:
		_fail("The picker's left half must step back, wrapping to P4")
	_click(Settings.seat_rect().end - Vector2(20, 16))
	if screen.seat != 0:
		_fail("The picker's right half must step forward")
	screen.layouts[0].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	_key(KEY_RIGHT)
	_key(KEY_R)
	_key(KEY_R)
	_key(KEY_ESCAPE)
	if game.controls.seats[0].layout.bits(Bindings.Side.DESK, KEY_UP):
		_fail("Cancel must discard edits to every player, not just the one shown")

	# A full lobby has nowhere to join, so the editor opens on the selected card.
	_pad(6, JOY_BUTTON_A)
	_pad(7, JOY_BUTTON_LEFT_SHOULDER)
	screen = game.settings
	if not screen or game.controls.seat_of(7) != -1 or screen.seat != game.controls.cursor:
		_fail("With every seat taken, Settings must open on the selected card without joining")
	_key(KEY_ESCAPE)

	# Opening Settings never takes a CPU; that stays a deliberate Join.
	_fresh_game()
	_pad(4, JOY_BUTTON_A)
	for i: int in 3:
		_key(KEY_C)
	_key(KEY_A) # Another CPU card
	var cpu_card := game.controls.cursor
	_key(KEY_O)
	if not game.settings or game.controls.seat_of(Controls.WASD) != -1:
		_fail("Opening Settings must not take over a CPU")
		return
	if game.settings.seat != cpu_card or game.notice != "NO OPEN SEAT  /  F OR PAD A TAKES A CPU":
		_fail("With only CPU seats open, say how to take one, got '%s'" % game.notice)
	_key(KEY_ESCAPE)
	for seat: int in [1, 2, 3]:
		if game.controls.seats[seat].source != Controls.CPU:
			_fail("Cancelling must leave the CPUs in place")


func _shuffle_controls() -> void:
	# A team shuffle carries each layout with its player and saves the file at once.
	var path := "user://test-shuffle-%d.cfg" % OS.get_process_id()
	var keys := _keys_file(path)
	_fresh_game(path)
	_key(KEY_F)
	for pad: int in [4, 5, 6]:
		_pad(pad, JOY_BUTTON_A)
	_pad(5, JOY_BUTTON_LEFT_SHOULDER)
	_pad(5, JOY_BUTTON_LEFT_SHOULDER) # Controls
	_pad(5, JOY_BUTTON_Y) # Edit
	_pad(5, JOY_BUTTON_DPAD_DOWN)
	_pad(5, JOY_BUTTON_DPAD_DOWN) # Jump
	for i: int in 3:
		_pad(5, JOY_BUTTON_DPAD_RIGHT) # First pad slot
	_pad(5, JOY_BUTTON_A)
	_pad(5, JOY_BUTTON_Y) # Y jumps for P3
	_pad(5, JOY_BUTTON_START) # Save
	var mine := game.controls.layout_of(5)
	if game.settings or game.controls.seat_of(5) != 2 or not mine or mine.bits(Bindings.Side.PAD, JOY_BUTTON_Y) != Controls.JUMP:
		_fail("Pad 5 must save its own jump on Y as P3")
		return
	_mix()
	var seat := game.controls.seat_of(5)
	if seat == 2 or game.controls.layout_of(5) != mine:
		_fail("The shuffle must move pad 5 and its layout together")
	var saved := Controls.load_layouts(keys)
	if saved.size() != 4 or not saved[seat].matches(mine) or saved[2].bits(Bindings.Side.PAD, JOY_BUTTON_Y) == Controls.JUMP:
		_fail("The shuffle must save each layout under its new seat straight away")
	_key(KEY_T)
	_fresh_game(path)
	if not game.controls.solo or not game.rules.solo:
		_fail("The game must remember that four fight everyone for themselves")

	# A controls file the game refused stays untouched until a Settings save.
	var garbage := FileAccess.open(keys, FileAccess.WRITE)
	garbage.store_string("[[[ not a config")
	garbage.close()
	var before := FileAccess.get_file_as_bytes(keys)
	_fresh_game(path)
	_key(KEY_F)
	for pad: int in [4, 5, 6]:
		_pad(pad, JOY_BUTTON_A)
	game.controls.seats[1].layout.bind(Bindings.Side.PAD, 2, 0, JOY_BUTTON_Y)
	_mix()
	if FileAccess.get_file_as_bytes(keys) != before:
		_fail("A shuffle must not overwrite a controls file that failed to load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(keys))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _late_join_controls() -> void:
	# Mid-series the editor belongs to its opener's seat. A late joiner takes a CPU in
	# pause and edits their own layout with the same press; a pad back under a new id can do it too.
	for friend: bool in [true, false]:
		_fresh_game()
		game.next_seed = 108
		_key(KEY_F)
		if friend:
			_pad(4, JOY_BUTTON_A)
		else:
			_key(KEY_C)
		_play()
		_ticks(68)
		_key(KEY_ESCAPE)
		_ticks(30)
		_pad(9, JOY_BUTTON_LEFT_SHOULDER)
		if friend and (game.settings or game.notice != "TAKE A SEAT TO REBIND"):
			_fail("With no fighter to take, a pad in pause must be told to take a seat, not open the editor")
	if game.controls.seat_of(9) != 1:
		_fail("A new pad must be able to take the CPU fighter in pause")
		return
	var screen := game.settings
	if not screen or not screen.locked or screen.seat != 1:
		_fail("The late joiner's editor must open locked on their own seat")
		return
	_pad(9, JOY_BUTTON_DPAD_LEFT)
	if screen.seat != 1 or screen.message.is_empty():
		_fail("The picker must stay on the opener's seat mid-series")
	_pad(9, JOY_BUTTON_Y)
	_pad(9, JOY_BUTTON_DPAD_DOWN)
	_pad(9, JOY_BUTTON_DPAD_DOWN)
	for i: int in 3:
		_pad(9, JOY_BUTTON_DPAD_RIGHT)
	_pad(9, JOY_BUTTON_A)
	_pad(9, JOY_BUTTON_RIGHT_SHOULDER)
	_pad(9, JOY_BUTTON_START)
	if game.settings or game.controls.seats[1].layout.bits(Bindings.Side.PAD, JOY_BUTTON_RIGHT_SHOULDER) != Controls.JUMP:
		_fail("The late joiner's new jump must save into their seat")
	if not game.controls.seats[0].layout.matches(Bindings.new()):
		_fail("A late joiner's edit must leave P1's layout alone")
	var mine := game.controls.seats[1].layout
	game._pad_changed(9, false)
	if not game.paused or game.controls.seats[1].source != Controls.CPU:
		_fail("A lost pad must hand its fighter to the CPU")
	_pad(13, JOY_BUTTON_A)
	if game.controls.seat_of(13) != 1 or game.controls.layout_of(13) != mine:
		_fail("A pad back under a new id must take its old seat and layout")
	_pad(13, JOY_BUTTON_LEFT_SHOULDER)
	if not game.settings or game.settings.seat != 1:
		_fail("The returning player must be able to edit their own layout")
	_pad(13, JOY_BUTTON_B) # Their editor, so they close it
	if game.controls.guide_seat() != 1:
		_fail("The pause guide must show the player who just used the editor")
	_key(KEY_D)
	if game.controls.guide_seat() != 0:
		_fail("A key from the keyboard player must bring back their guide")
	_key(KEY_ENTER) # Resume
	_ticks(30)
	_pad(13, JOY_BUTTON_START)
	if not game.paused or game.controls.guide_seat() != 1:
		_fail("The pause guide must show the player who paused")


func _break_ownership() -> void:
	# The player who calls a break runs it; the others can still look after themselves.
	_fresh_game()
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A)
	_play()
	_ticks(68)
	_pad(9, JOY_BUTTON_START)
	_pad(9, JOY_BUTTON_BACK)
	if game.paused or game.notice != "YOU'RE IN THE NEXT MATCH":
		_fail("A controller without a fighter must not stop two people, and must hear when it's in, not '%s'" % game.notice)
	_fresh_game()
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A)
	_key(KEY_C)
	_play()
	_ticks(68)
	_pad(4, JOY_BUTTON_START)
	if not game.paused or game.pause_owner != 4:
		_fail("A seated pad must call its own break")
		return
	_ticks(30)
	_key(KEY_ENTER)
	if not game.paused or game.notice != "ONLY P2 CAN RESUME":
		_fail("Only the player who paused may resume, got '%s'" % game.notice)
	_key(KEY_ESCAPE)
	if not game.paused or not game.series or game.notice != "ONLY P2 CAN END THE MATCH":
		_fail("Only the player who paused may end the shift")
	_click_on(KEY_ENTER)
	_click_on(KEY_ESCAPE)
	if not game.paused or not game.series:
		_fail("Clicks are the keyboard player's, so they can't run P2's break either")
	_key(KEY_O)
	if not game.settings or game.settings.seat != 0:
		_fail("Any seated player may open their own controls in another's break")
	_key(KEY_ESCAPE)
	_pad(9, JOY_BUTTON_DPAD_RIGHT)
	if game.controls.seat_of(9) != 2:
		_fail("Anyone may take a CPU fighter during someone else's break, with any button")
	_key(KEY_G)
	if game.controls.seats[0].source != Controls.CPU or game.pause_owner != 4:
		_fail("Others may yield their own fighter without taking over the break")
	_pad(4, JOY_BUTTON_START)
	if game.paused:
		_fail("The player who paused must be able to resume")

	# When the owner yields, the break opens to everyone.
	_ticks(30)
	_pad(4, JOY_BUTTON_START)
	_ticks(30)
	_pad(4, JOY_BUTTON_B)
	if game.pause_owner != Controls.EMPTY:
		_fail("The owner yielding must open the break")
	_pad(9, JOY_BUTTON_START)
	if game.paused:
		_fail("Anyone seated may resume an open break")

	# When the owner's pad is lost, the break opens without a second pause.
	_ticks(30)
	_pad(9, JOY_BUTTON_START)
	game._pad_changed(9, false)
	if not game.paused or game.pause_owner != Controls.EMPTY:
		_fail("Losing the owner's pad must open the break")
	_key(KEY_F) # The keyboard retakes its old fighter
	_ticks(12) # Past the Start guard
	_key(KEY_ENTER)
	if game.paused:
		_fail("Any player may resume once the owner's pad is gone")


func _open_breaks() -> void:
	# A break from a lost pad is open, and a pad back under its old id may pause.
	_fresh_game()
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A)
	_play()
	_ticks(68)
	game._pad_changed(4, false)
	if not game.paused or game.pause_owner != Controls.EMPTY:
		_fail("A break from a lost pad must be open")
	_key(KEY_ENTER)
	_ticks(30)
	_pad(4, JOY_BUTTON_START)
	if game.paused or game.controls.seat_of(4) != 1:
		_fail("The returning pad's first press must retake its fighter and do nothing else")
	_pad(4, JOY_BUTTON_START)
	if not game.paused or game.pause_owner != 4:
		_fail("Back in its fighter, a pad may call a break")
	_ticks(12)
	_pad(4, JOY_BUTTON_START)
	if game.paused:
		_fail("The returning pad must be able to resume its own break")

	# With every human yielded, the keyboard may still stop the match, and it runs that break. A pad gets a fighter instead.
	_ticks(30)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_G)
	_pad(4, JOY_BUTTON_B)
	_key(KEY_ENTER)
	if game.paused or not game.controls.humans().is_empty():
		_fail("Expected an all-CPU match after both players yield")
		return
	_ticks(30)
	_key(KEY_ENTER)
	if not game.paused or game.pause_owner != Controls.WASD:
		_fail("With no humans seated, the keyboard must be able to pause")
	_ticks(12)
	for press: int in 2: # The first one gets it a fighter.
		_pad(11, JOY_BUTTON_START)
	if not game.paused or game.controls.seat_of(11) < 0 or game.notice != "ONLY THE KEYBOARD CAN RESUME":
		_fail("The keyboard that paused an all-CPU match runs that break, got '%s'" % game.notice)
	_key(KEY_ENTER)
	if game.paused:
		_fail("The keyboard that paused an all-CPU match must be able to resume")
	_ticks(30)
	_pad(11, JOY_BUTTON_START)
	_ticks(30)
	_pad(11, JOY_BUTTON_B)
	_key(KEY_ENTER)
	_ticks(30)
	_pad(12, JOY_BUTTON_START)
	if game.paused or game.controls.seat_of(12) < 0:
		_fail("With no humans seated, a pad's Start must get it a fighter instead of stopping the match")


func _bind_warnings() -> void:
	# Binding a fixed menu input warns about its menu job; unknown pad buttons say why.
	_fresh_game()
	_key(KEY_O)
	_key(KEY_Q) # Controls
	var screen := game.settings
	_key(KEY_SPACE)
	_key(KEY_DOWN)
	_key(KEY_DOWN) # Jump
	_key(KEY_ENTER)
	_key(KEY_G)
	if screen.binding(2, 0) != KEY_G or screen.message != "G MOVED FROM DASH TO JUMP / ALSO LEAVES OR YIELDS IN MENUS":
		_fail("Binding G must still work and warn that G leaves in menus, got '%s'" % screen.message)
	_key(KEY_ENTER)
	_key(KEY_J)
	if screen.message != "J NOW JUMP":
		_fail("A key with no menu job must not warn, got '%s'" % screen.message)
	for i: int in 3:
		_key(KEY_RIGHT) # First pad slot
	_key(KEY_ENTER)
	_pad(4, JOY_BUTTON_Y)
	if screen.message != "Y MOVED FROM THROW TO JUMP / ALSO CHANGES MODE IN MENUS":
		_fail("Binding pad Y must warn that it changes the mode, got '%s'" % screen.message)
	_key(KEY_ENTER)
	_pad(4, 40 as JoyButton)
	if not screen.listening or screen.message != "BUTTON 40 IS NOT SUPPORTED":
		_fail("An unknown pad button must be refused as not supported, got '%s'" % screen.message)
	_pad(4, JOY_BUTTON_BACK)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)


func _layouts_with(side: int, row: int, input: int) -> Array[Bindings]:
	var layouts := game.controls.layouts()
	for layout: Bindings in layouts:
		layout.bind(side, row, 0, input)
	return layouts


func _keycap_clicks_hold_nothing() -> void:
	# A click on an on-screen key never sends a release, so it must not hold a binding.
	_fresh_game()
	game.next_seed = 108
	game.controls.rebind(_layouts_with(Bindings.Side.DESK, 0, KEY_F)) # F is Move Left
	_click_on(KEY_F)
	if game.controls.seats[0].source != Controls.WASD or game.controls.seats[0].held:
		_fail("Clicking the sign to join must not carry its F as held movement into the seat")
	_key(KEY_C)
	_play()
	_ticks(68)
	_key(KEY_ESCAPE)
	var under := Vector2(Ui.PausePage.places(game.controls)[0], Ui.PausePage.LIP)
	var way_out: Vector2 = Ui.PausePage.Seats.leave(0, 0, under, Controls.WASD).box.get_center()
	_click(way_out) # Hidden during the guard
	if game.controls.seats[0].source != Controls.WASD:
		_fail("A hidden button to leave must not take a click")
	_ticks(30)
	_click_on(KEY_D) # Still Move Right
	_key(KEY_ENTER)
	_ticks(2)
	if game.paused or game.controls.seats[0].held:
		_fail("Resuming after a keycap click must leave nothing held, held=%d" % game.controls.seats[0].held)
	_ticks(12)
	_key(KEY_ESCAPE)
	_ticks(30)
	_click(way_out)
	if game.controls.seats[0].source != Controls.CPU:
		_fail("The button to leave must take a click as soon as it's there")


func _focus_keeps_break_owner() -> void:
	_fresh_game()
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A)
	_play()
	_ticks(68)
	_pad(4, JOY_BUTTON_START)
	game._notification(Main.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not game.paused or game.pause_owner != 4:
		_fail("Losing focus during a break must keep its owner, got %d" % game.pause_owner)
	_ticks(30)
	_key(KEY_ENTER)
	if not game.paused:
		_fail("After a focus loss, only the owner may still resume")


func _failed_save_applies_nothing() -> void:
	var path := "user://test-failsave-%d.cfg" % OS.get_process_id()
	# Controls can't be written: nothing is saved or applied, and Cancel undoes it all.
	_fresh_game(path)
	game.controls_path = "user://no-such-folder-%d/controls.cfg" % OS.get_process_id()
	_key(KEY_O)
	game.settings.draft.seconds = 45
	game.settings.layouts[0].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	_key(KEY_ENTER)
	if game.notice != "SAVE FAILED / RETRY OR CANCEL" or game.rules.seconds == 45 or FileAccess.file_exists(path):
		_fail("A failed controls save must not save or apply the house rules")
	_key(KEY_ESCAPE)
	if game.settings or game.rules.seconds == 45 or game.controls.seats[0].layout.bits(Bindings.Side.DESK, KEY_UP):
		_fail("Cancelling a failed save must leave rules and controls as they were")

	# House rules can't be written: the controls file goes back to what was live.
	_fresh_game("user://no-such-folder-%d/rules.cfg" % OS.get_process_id())
	game.controls_path = _keys_file(path)
	_key(KEY_O)
	game.settings.layouts[0].bind(Bindings.Side.DESK, 2, 0, KEY_UP)
	_key(KEY_ENTER)
	var on_disk := Controls.load_layouts(game.controls_path)
	if game.notice != "SAVE FAILED / RETRY OR CANCEL" or on_disk.is_empty() or not on_disk[0].matches(Bindings.new()):
		_fail("A failed rules save must put the old controls back on disk")
	if game.controls.seats[0].layout.bits(Bindings.Side.DESK, KEY_UP):
		_fail("A failed rules save must not apply the new controls")
	_key(KEY_ESCAPE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_keys_file(path)))


func _keyboard_join_carries_movement() -> void:
	_fresh_game()
	_press(KEY_D, true)
	_key(KEY_F)
	var seat := game.controls.seat_of(Controls.WASD)
	if seat < 0 or game.controls.seats[seat].held != Controls.RIGHT:
		_fail("Movement held on the keyboard while joining must carry into the seat")
	_press(KEY_D, false)
	if game.controls.seats[seat].held:
		_fail("Letting go of carried keyboard movement must stop it")


func _locked_editor_owner() -> void:
	# Mid-series an editor belongs to whoever opened it; other devices can't steer it.
	_fresh_game()
	game.next_seed = 108
	_key(KEY_F)
	_pad(4, JOY_BUTTON_A)
	_play()
	_ticks(68)
	_pad(4, JOY_BUTTON_START)
	_ticks(30)
	_key(KEY_O)
	var screen := game.settings
	if not screen or screen.owner_device != Controls.WASD:
		_fail("The keyboard must own the editor it opened in pause")
		return
	_pad(4, JOY_BUTTON_Y)
	_pad(4, JOY_BUTTON_A)
	_pad(4, JOY_BUTTON_RIGHT_SHOULDER)
	_pad(4, JOY_BUTTON_START)
	if game.settings != screen or screen.editing or screen.listening:
		_fail("Another player's pad must not steer, fill or save someone's editor")
	_key(KEY_SPACE)
	_key(KEY_ENTER)
	_pad(4, JOY_BUTTON_Y)
	if not screen.listening or screen.bindings.code(Bindings.Side.DESK, 0, 0) != KEY_A:
		_fail("Another player's press must not land in an open capture")
	_key(KEY_J)
	if screen.bindings.code(Bindings.Side.DESK, 0, 0) != KEY_J:
		_fail("The opener must still bind as usual")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	if game.settings:
		_fail("The opener must be able to close the editor")
	_pad(4, JOY_BUTTON_LEFT_SHOULDER)
	if not game.settings or game.settings.owner_device != 4:
		_fail("A pad opens an editor it owns")
		return
	game._pad_changed(4, false)
	if game.settings:
		_fail("An editor whose owner's pad is lost must close, or nobody could")


func _capture_click_moves() -> void:
	_fresh_game()
	_key(KEY_O)
	_key(KEY_Q) # Controls
	var screen := game.settings
	_click(Settings.cell_rect(2, 0).get_center())
	_click(Settings.cell_rect(4, 1).get_center())
	if not screen.listening or screen.index != 4 or screen.column != 1:
		_fail("Clicking another slot during a capture must move the capture there")
	_click(Vector2(20, 20))
	if screen.listening:
		_fail("Clicking off the slots must still cancel a capture")
	_key(KEY_ESCAPE)


func _unbound_and_double_notices() -> void:
	_fresh_game()
	_key(KEY_F)
	_key(KEY_O)
	game.settings.layouts[0].clear(Bindings.Side.DESK, 2, 0)
	_key(KEY_ENTER)
	if game.notice != "SETTINGS SAVED / P1 HAS NO KEY FOR JUMP":
		_fail("Saving a layout with an action left unbound must say so, got '%s'" % game.notice)
	_key(KEY_O)
	_key(KEY_ENTER)
	if game.notice != "SETTINGS SAVED":
		_fail("A layout left alone must not be warned about again, got '%s'" % game.notice)

	var path := "user://test-double-%d.cfg" % OS.get_process_id()
	for file: String in [path, _keys_file(path)]:
		var garbage := FileAccess.open(file, FileAccess.WRITE)
		garbage.store_string("[[[ not a config")
		garbage.close()
	_fresh_game(path)
	if game.notice != "BAD SETTINGS AND CONTROLS FILES / USING DEFAULTS":
		_fail("Two bad files need one notice naming both, got '%s'" % game.notice)
	for file: String in [path, _keys_file(path)]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


func _dash_releases() -> void:
	var previous := 0.0
	for release: int in range(11, 24):
		_fresh_game()
		_calm()
		game.rules.perks = 0
		game.next_seed = 108
		_key(KEY_F)
		_pad(7, JOY_BUTTON_A)
		_play()
		_ticks(68)
		_room()
		var lane := Stage.MIDDLE
		_stand([lane - Vector2(138, 0), lane + Vector2(138, 0)])
		_press(KEY_D, true)
		_axis(7, JOY_AXIS_LEFT_X, -1)
		_key(KEY_SPACE)
		_pad(7, JOY_BUTTON_X)
		_ticks(release)
		_press(KEY_D, false)
		_axis(7, JOY_AXIS_LEFT_X, 0)
		_ticks(15)
		var left := game.series.fighters[0]
		var right := game.series.fighters[1]
		var distance := left.pos.x - lane.x + 138
		if absf(left.pos.x + right.pos.x - lane.x * 2) > 0.01 or left.velocity.x or right.velocity.x:
			_fail("Space and X must both coast to a stop on the same tape")
		if distance + 0.01 < previous:
			_fail("Running a tick longer shortened dash release %d: %.2f to %.2f" % [release, previous, distance])
		previous = distance


# Two people change the rules together. In the match they get, the canyon falls onto its back, and there W runs up the map.
func _fallen_match() -> void:
	_fresh_game()
	_key(KEY_F) # P1 first: opening Settings seats pad 3 as P2
	_pad(3, JOY_BUTTON_LEFT_SHOULDER)
	_key(KEY_RIGHT) # Tilt World: it falls in every fight
	_pad(3, JOY_BUTTON_DPAD_DOWN)
	_pad(3, JOY_BUTTON_DPAD_LEFT) # No Restless Canyon
	_key(KEY_ENTER)
	for id: int in [3, 8, 9]:
		_pad(id, JOY_BUTTON_A)
	game.rules.perks = 0
	game.next_seed = 108
	_play()
	var bout := game.series
	var arena := bout.arena
	if bout.rules.tilt != Rules.Tilt.FALLS or bout.rules.restless or bout.players.size() != 4:
		_fail("What both of them have changed must reach the real match")
		return
	for tick: int in 500:
		if arena.turn:
			break
		_ticks(1)
	_ticks(20)
	if not arena.turn or arena.turn.kind != Rules.World.TILT:
		_fail("The canyon must fall onto its back in the middle of the fight")
		return
	var before := arena.turn.progress
	_key(KEY_ESCAPE)
	_ticks(60)
	if before <= 0.0 or arena.turn.progress != before:
		_fail("Pause must freeze the whole effect, not just movement")
	_key(KEY_ENTER)
	_ticks(120)
	if arena.turn or not arena.lies:
		_fail("After the pause the canyon should go on falling and then lie there")
		return
	# On level ground nobody runs into a cliff.
	arena.relief.heights.fill(0.0)
	arena.relief.hills.fill(0.0)
	arena.relief.pits.clear()
	_ticks(40)
	var pilot := bout.fighters[0]
	var ray := Vector2(45, -65)
	_click(_screen(pilot.center()) + arena.rise * (pilot.height + Slopes.HAND) + ray)
	_axis(3, JOY_AXIS_LEFT_X, 0.4)
	_axis(3, JOY_AXIS_LEFT_Y, 0.8)
	_pad(3, JOY_BUTTON_RIGHT_SHOULDER)
	_ticks(1)
	if not _slashes_at([ray, Vector2(1, 2)]):
		_fail("The fall changes what W does, not where the mouse aims, and with a stick they slash the way they run")
	_axis(3, JOY_AXIS_LEFT_X, 0.0)
	_axis(3, JOY_AXIS_LEFT_Y, 0.0)
	_ticks(20)
	var from := pilot.center()
	_press(KEY_W, true)
	_ticks(20)
	if arena.delta(from, pilot.center()).y > -60 or not pilot.ground:
		_fail("W should run up the map while it lies there, and not jump")
	_key(KEY_SPACE)
	_ticks(3)
	if pilot.ground or pilot.dash > 0:
		_fail("Space should hop while the map lies there, and not dash")
	_press(KEY_W, false)


func _screen(point: Vector2) -> Vector2:
	return game.series.arena.on_screen(point)


# Whether the first fighters are slashing these ways.
func _slashes_at(ways: Array[Vector2]) -> bool:
	for id: int in ways.size():
		var body := game.series.fighters[id]
		if body.sword.state != Sword.State.SLASH or not body.swing.is_equal_approx(ways[id].normalized()):
			return false
	return true


func _drawn_view() -> void:
	_fresh_game()
	_calm()
	game.next_seed = 108
	_key(KEY_F)
	_pad(7, JOY_BUTTON_A)
	_play()
	_ticks(68)
	var bout := game.series
	var view := _room().view
	_stand([Vector2(540, 648), Vector2(740, 648)])
	# The headless game normally skips its drawing nodes.
	var flat := Main.Stage.Overlay.new()
	flat.soil = func(_at: Vector2) -> Color: return Color.WHITE
	game.add_child(flat)
	flat.show_match(bout)
	await process_frame
	flat.tick(1.0 / 60)
	if flat.global_transform != view:
		_fail("What's drawn flat should take the match's view: %s" % flat.global_transform)
	var pilot := bout.fighters[0]
	var ray := Vector2(102, -57)
	var cursor := flat.global_transform * pilot.center() + ray
	_press(KEY_D, true)
	_click(cursor)
	_axis(7, JOY_AXIS_LEFT_Y, -1)
	_pad(7, JOY_BUTTON_RIGHT_SHOULDER)
	_ticks(1)
	if not _slashes_at([ray, Vector2.UP]):
		_fail("A click uses the displayed pose; a stick remains a direction")
	_ticks(6)
	flat.tick(1.0 / 60)
	if not pilot.aim.is_equal_approx((flat.global_transform * pilot.center()).direction_to(cursor)):
		_fail("The reticle should follow a stationary cursor as its pilot runs")
	_key(KEY_ESCAPE)
	_ticks(18)
	flat.tick(1.0 / 60)
	if not game.paused or bout.arena.view != view or flat.global_transform != view:
		_fail("The view must hold still through play and pause")
	_press(KEY_D, false)
	_key(KEY_ENTER)
	_ticks(20)
	var rival := bout.fighters[1]
	_click(flat.global_transform * rival.center(), MOUSE_BUTTON_RIGHT)
	_ticks(30)
	if rival.hp > 0:
		_fail("A sword thrown at where a rival shows on screen must hit them")


func _fixed_view() -> void:
	var path := "user://test-camera-%d.cfg" % OS.get_process_id()
	_fresh_game(path)
	_key(KEY_O)
	_pad(7, JOY_BUTTON_LEFT_SHOULDER) # Controls, the last tab
	_pad(7, JOY_BUTTON_LEFT_SHOULDER) # Sound
	_pad(7, JOY_BUTTON_LEFT_SHOULDER) # Roofs
	_key(KEY_UP)
	_key(KEY_UP) # Past Still Scenery, to the camera
	_pad(7, JOY_BUTTON_DPAD_LEFT)
	_key(KEY_ENTER)
	_fresh_game(path)
	if not game.rules.wide or game.rules.still or game.rules.dynamic_camera:
		_fail("Saving a fixed camera must not change arena size or Still City")
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
		_fail("Could not remove test camera preset")
	_calm()
	game.rules.perks = 0
	game.next_seed = 108
	_key(KEY_F)
	_pad(7, JOY_BUTTON_A)
	_play()
	var bout := game.series
	var overview := bout.arena.view
	var shown := overview * Rect2(0, Arena.TOP, bout.arena.width, bout.arena.height)
	if not Rect2(Vector2.ZERO, Arena.SCREEN).grow(0.01).encloses(shown) or absf(shown.size.y - Arena.SCREEN.y) > 0.01:
		_fail("Wide must open with the whole map in view: %s" % shown)
	_ticks(150)
	var ray := Vector2(102, -57)
	_click(overview * bout.fighters[0].center() + ray)
	_axis(7, JOY_AXIS_LEFT_Y, -1)
	_pad(7, JOY_BUTTON_RIGHT_SHOULDER)
	_ticks(1)
	if bout.arena.view != overview or not _slashes_at([ray, Vector2.UP]):
		_fail("Fixed Wide must preserve screen clicks and directional stick slashes")
	# A camera that follows the fight would set off for somebody this near the edge of the picture.
	var flyer := bout.fighters[0]
	flyer.pos = Vector2(24, Arena.TOP + 48)
	while bout.arena.ground.hits(flyer.box()):
		flyer.pos.y += 8
	# Until somebody has won the round, and then on for the first two seconds of the next one.
	var left := 4000
	while left > 0 and bout.arena.view == overview:
		_ticks(1)
		left = mini(left - 1, 120) if bout.map == 2 else left - 1
	if bout.map != 2 or bout.arena.view != overview:
		_fail("The overview must stay fixed all map and on the next one")


func _aim_and_fire() -> void:
	_fresh_game()
	_calm()
	game.rules.perks = 0
	game.next_seed = 108
	_key(KEY_F)
	var devices := [7, 2, 11]
	for device: int in devices:
		_pad(device, JOY_BUTTON_A)
	_play()
	_ticks(68)
	_room()
	_stand([Vector2(540, 648), Vector2(740, 648), Vector2(1220, 648), Vector2(60, 648)])
	var bout := game.series
	var directions: Array[Vector2] = [Vector2(4, -3), Vector2(-2, 3), Vector2(-5, -2), Vector2(0, 1)]
	var acts := []
	var ways: Array[Vector2] = []
	bout.event.connect(func(kind: StringName, id: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind in [&"throw", &"slash"]:
			acts.append([kind, id])
			ways.append(bout.fighters[id].sword.way)
	)
	var cursor := _screen(bout.fighters[0].center()) + directions[0] * 41
	_mouse_press(cursor, MOUSE_BUTTON_RIGHT, true)
	for i: int in devices.size():
		var aim := directions[i + 1].normalized()
		_axis(devices[i], JOY_AXIS_RIGHT_Y, aim.y)
		_axis(devices[i], JOY_AXIS_RIGHT_X, aim.x)
		_axis(devices[i], JOY_AXIS_TRIGGER_RIGHT, 0.86)
	for i: int in 40:
		_axis(7, JOY_AXIS_TRIGGER_RIGHT, 0.54 if i % 2 else 0.60)
		_ticks(1)
	if acts or bout.fighters.any(func(body: Main.Fighter) -> bool: return body.drawn < 0.99):
		_fail("Every arm must stay back for as long as its button is held, however noisy: %s" % [acts])
	# Leave room for swords thrown downward to fly a full tick before they hit a roof.
	for id: int in [1, 3]:
		bout.fighters[id].ground = null
		bout.fighters[id].pos.y -= 40
	_mouse_press(cursor, MOUSE_BUTTON_RIGHT, false)
	for device: int in devices:
		_axis(device, JOY_AXIS_TRIGGER_RIGHT, 0)
	_ticks(1)
	if acts != [[&"throw", 0], [&"throw", 1], [&"throw", 2], [&"throw", 3]]:
		_fail("Letting go of a right click and three triggers at once must throw four swords: %s" % [acts])
		return
	for i: int in 4:
		# Its arc begins above the way they aim.
		var sword := bout.fighters[i].sword
		var way := sword.launch(directions[i].normalized(), 1.0).normalized()
		if sword.state != Sword.State.FLYING or not ways[i].is_equal_approx(way):
			_fail("P%d's sword steered away from the chosen angle" % (i + 1))
	for i: int in 75:
		_axis(7, JOY_AXIS_TRIGGER_RIGHT, 0.54 if i % 2 else 0.60)
		_pad(2, JOY_BUTTON_B if i % 2 else JOY_BUTTON_Y)
		_ticks(1)
	# Held that long, the trigger has called P2's sword back.
	if acts.size() != 4 or not bout.fighters[1].sword.in_hand() or bout.fighters[2].sword.in_hand():
		_fail("Held, noisy or mashed controls cannot throw or slash again: %s" % [acts])


func _off_axis() -> void:
	for pad: bool in [false, true]:
		for miss: bool in [true, false]:
			_fresh_game()
			_calm()
			game.rules.perks = 0
			game.next_seed = 108
			_key(KEY_F)
			for device: int in [7, 2, 11]:
				_pad(device, JOY_BUTTON_X)
			_play()
			_ticks(68)
			# Throw from a ledge at somebody down on the far side of the floor.
			var stage := _room()
			Stage.rock(stage, Vector2(400, 648), Vector2(880, 672))
			Stage.rock(stage, Vector2(240, 544), Vector2(352, 568))
			Stage.rock(stage, Vector2(928, 544), Vector2(1040, 568))
			_stand([Vector2(270, 544), Vector2(1010, 544), Vector2(420, 648), Vector2(860, 648)])
			var crew := game.series.fighters
			var kills := []
			game.series.event.connect(func(kind: StringName, id: int, victim: int, _p: Vector2, _v: int) -> void:
				if kind == &"ko":
					kills.append([id, victim])
			)
			_pad_press(7, JOY_BUTTON_DPAD_LEFT, true)
			_press(KEY_D, true)
			_ticks(9)
			_pad_press(7, JOY_BUTTON_DPAD_LEFT, false)
			_press(KEY_D, false)
			_ticks(20)
			var source := crew[1 if pad else 0]
			var target := crew[2 if pad else 3]
			# A miss comes down short of them. Only a throw from a gamepad turns to a rival who's nearly in its way.
			var gap := target.center() - source.center()
			if miss:
				gap.x -= signf(gap.x) * (250 if pad else 100)
			# Aimed so that a sword that's wound up all the way gets there.
			var sword := source.sword
			var direction := sword.aim_for(sword.launch_at(gap, sword.power(1.0)), 1.0)
			if pad:
				_axis(7, JOY_AXIS_RIGHT_X, direction.x)
				_axis(7, JOY_AXIS_RIGHT_Y, direction.y)
				_axis(7, JOY_AXIS_TRIGGER_RIGHT, 1)
				_ticks(40)
				_axis(7, JOY_AXIS_TRIGGER_RIGHT, 0)
			else:
				# A slash goes where the click was, even if the mouse moves on within the same tick.
				var cursor := _screen(source.center() + direction * 200)
				_click(cursor)
				_point_at(_screen(source.center()) + Vector2.UP * 90)
				_ticks(1)
				if not _slashes_at([direction]):
					_fail("A flick right after a click must not turn its slash")
				_ticks(20)
				_mouse_press(cursor, MOUSE_BUTTON_RIGHT, true)
				_ticks(40)
				_mouse_press(cursor, MOUSE_BUTTON_RIGHT, false)
			_ticks(60)
			if sword.in_hand() or kills != ([] if miss else [[source.id, target.id]]):
				_fail("A throw should hit only where it's aimed, pad=%s miss=%s: %s" % [pad, miss, kills])


func _mouse_crossing() -> void:
	for crossing: String in ["walk", "fall", "dash"]:
		var falling := crossing == "fall"
		_fresh_game()
		_calm()
		game.next_seed = 108
		_key(KEY_F)
		_pad(11, JOY_BUTTON_A)
		_play()
		_ticks(68)
		var stage := _room()
		_stand([Stage.MIDDLE if falling else Vector2(160, Stage.FLOOR), Vector2(740, Stage.FLOOR)])
		var body := game.series.fighters[0]
		if falling:
			_key(KEY_S)
		else:
			_press(KEY_A, true)
		for tick: int in 120:
			_ticks(1)
			if (falling and body.center().y + (body.velocity.y + 35) / 60 >= stage.bottom) or (not falling and body.pos.x <= 5.4):
				break
		var aim := Vector2(1, -0.5).normalized() if falling else Vector2.RIGHT
		var cursor := _screen(body.center()) + aim * 120
		if crossing == "dash":
			_key(KEY_G)
		_click(cursor)
		_ticks(1)
		if (falling and body.center().y > 104) or (not falling and body.pos.x < stage.width - 16):
			_fail("Expected a real wrap on the click tick, crossing=%s" % crossing)
		if not body.aim.is_equal_approx(aim):
			_fail("A %s across the seam changed a mouse click, expected %s" % [crossing, aim])
		if crossing == "dash":
			# The slash waits for the end of the dash. From there it goes to the pointer, now on the other side of them.
			for tick: int in 14:
				if body.sword.state == Sword.State.SLASH:
					break
				_ticks(1)
			aim = _screen(body.center()).direction_to(cursor)
		if not _slashes_at([aim]):
			_fail("The slash after a %s across the seam should go %s" % [crossing, aim])


func _opening_action(action: int) -> void:
	if action == Controls.ATTACK:
		_click(Vector2(628, 242))
	else:
		_key(KEY_W if action == Controls.JUMP else KEY_G)


func _opening_input() -> void:
	for action: int in [Controls.JUMP, Controls.DODGE, Controls.ATTACK]:
		for lead: int in [1, 3, 6, 18]:
			_press(KEY_D, true)
			_play()
			var actions := []
			game.series.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
				if kind in [&"jump", &"dash", &"slash"]:
					actions.append(kind)
			)
			for frame: int in 69:
				if frame == 67 - lead:
					_opening_action(action)
				game.tick(1.0 / 60)
			if (actions.size() == 1) != (lead <= 6):
				_fail("GO buffer for action %d with %d frames lead: %s" % [action, lead, actions])
			var player := game.series.fighters[0]
			if player.pos.x <= game.series.arena.spawns[0].x:
				_fail("Direction held before Enter must carry into play")
			_key(KEY_ESCAPE)
			_key(KEY_ENTER)
			if game.controls.seats[0].move_axis() < 0.9:
				_fail("Held direction was lost on resume")
			_press(KEY_D, false)
			_key(KEY_ESCAPE)
			_ticks(24)
			_key(KEY_ESCAPE)


func _opening_chord() -> void:
	for chord: Array in [[Controls.ATTACK], [Controls.ATTACK, Controls.DODGE], [Controls.DODGE, Controls.ATTACK]]:
		game.next_seed = 108
		_play()
		var player := game.series.fighters[0]
		var events := []
		var slashes := []
		game.series.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind in [&"dash", &"slash"]:
				events.append(kind)
			if kind == &"slash":
				slashes.append([player.swing, _screen(player.center())])
		)
		var cursor := Vector2(628, 242)
		var clicked: Vector2
		for frame: int in range(1, 92):
			if frame in [65, 66] and frame - 65 < chord.size():
				if chord[frame - 65] == Controls.ATTACK:
					clicked = _screen(player.center()).direction_to(cursor)
				_opening_action(chord[frame - 65])
			if frame == 67:
				cursor = Vector2(200, 500)
				_point_at(cursor)
			game.tick(1.0 / 60)
		if events != ([&"slash"] if chord.size() == 1 else [&"dash", &"slash"]):
			_fail("%d adjacent GO inputs must dash first, then slash once, got %s" % [chord.size(), events])
		else:
			# Only a slash that had to wait for a dash goes where the pointer is by then.
			var swing: Vector2 = slashes[0][0]
			var from: Vector2 = slashes[0][1]
			var heading := clicked if chord.size() == 1 else from.direction_to(cursor)
			if not swing.is_equal_approx(heading):
				_fail("A queued opening slash should go %s, not %s" % [heading, swing])
		_key(KEY_ESCAPE)
		_ticks(24)
		_key(KEY_ESCAPE)


func _countdown_focus() -> void:
	game.next_seed = 108
	_play()
	_room()
	_stand([Vector2(540, 648), Vector2(740, 648)])
	var slashes := []
	game.series.event.connect(func(kind: StringName, id: int, _b: int, _p: Vector2, _v: int) -> void:
		if kind == &"slash":
			slashes.append(id)
	)
	_ticks(64)
	_press(KEY_D, true)
	_key(KEY_G)
	_click(Vector2(700, 410))
	_ticks(1)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not game.paused or game.controls.seats[0].move_axis() != 0:
		_fail("Losing focus should pause and release physical inputs")
	_key(KEY_ENTER)
	_ticks(5)
	if game.series.fighters[0].dash <= 0:
		_fail("Focus pause lost a dash already accepted during the countdown")
	_ticks(12)
	if slashes != [0]:
		_fail("Focus pause lost a queued opening slash")
	_key(KEY_ESCAPE)
	_ticks(24)
	_key(KEY_ESCAPE)


# One touch of a gamepad. Nothing is held after it.
func _act(device: int, what: String) -> void:
	match what:
		"start": _pad(device, JOY_BUTTON_START)
		"back": _pad(device, JOY_BUTTON_BACK)
		"a": _pad(device, JOY_BUTTON_A)
		"b": _pad(device, JOY_BUTTON_B)
		"stick", "trigger":
			for value: float in [0.9, 0.0]:
				_axis(device, JOY_AXIS_LEFT_X if what == "stick" else JOY_AXIS_TRIGGER_RIGHT, value)


func _plug_in(devices: Array) -> void:
	for device: int in devices:
		game._pad_changed(device, true)


func _finish() -> void:
	game.series.phase = Series.Phase.DONE
	game.series.clock = 1.0


func _all_in(devices: Array) -> bool:
	return game.series != null and devices.all(func(device: int) -> bool: return game.controls.seat_of(device) in game.series.players)


# Brings one gamepad from the title to this place by itself.
func _bring_to(place: String, device: int) -> void:
	var steps: int = {"title": 0, "modes": 1, "fighters": 2}.get(place, 3)
	for step: int in steps:
		_pad(device, JOY_BUTTON_START)
	if place in ["fight", "pause", "results"]:
		_ticks(69)
	if place == "pause":
		_pad(device, JOY_BUTTON_START)
		_ticks(24)
	elif place == "results":
		_finish()


# Two people with a gamepad each: whatever the second one touches first, and wherever, both are in the match, and that first
# touch does nothing else. A browser can keep a gamepad to itself until somebody presses something on it.
func _second_pad() -> void:
	for known: bool in [true, false]:
		for what: String in ["start", "back", "a", "b", "stick", "trigger"]:
			for place: String in ["title", "modes", "fighters", "countdown", "fight", "pause", "results"]:
				_boot()
				game.next_seed = 108
				if known:
					_plug_in([5, 6])
				_bring_to(place, 5)
				var before := [game.page, game.series, game.paused]
				_act(6, what)
				if not known:
					_plug_in([6]) # The news of a new gamepad can come after its first press.
				var told := "%s on %s by a gamepad that's %s" % [what, place, "there from the start" if known else "new"]
				# Before anyone chooses a fighter, and when it leaves the results, a press works as it always did.
				var out: bool = place == "results" and what == "back"
				if place not in ["title", "modes"] and not out and (game.controls.seat_of(6) < 0 or before != [game.page, game.series, game.paused]):
					_fail("The first touch must get a fighter and do nothing else: " + told)
				for step: int in 4:
					if not game.series or game.series.phase == Series.Phase.DONE:
						_pad(5, JOY_BUTTON_START)
				if not _all_in([5, 6]):
					_fail("Both must be in the match: " + told)
					return
				if game.series.players.size() > 2 and not out:
					_fail("Two people must not get a computer player who only made up the number: " + told)
	# Even when one of them began alone against the computer.
	_boot()
	_plug_in([5, 6])
	_pad(6, JOY_BUTTON_X)
	_ticks(69)
	_act(5, "stick")
	if not _all_in([5, 6]):
		_fail("Whoever touches a gamepad must be able to join a match somebody began alone")


# A gamepad nobody touches has a fighter too. The computer plays it and gives it back at the first touch. Drift is no touch.
func _untouched_pad() -> void:
	for what: String in ["start", "back", "a", "stick", "trigger"]:
		_boot()
		game.next_seed = 108
		_plug_in([5, 6])
		_bring_to("fight", 5)
		var seat := game.controls.seats[1]
		for value: float in [0.3, 0.45, -0.4]:
			_axis(6, JOY_AXIS_LEFT_X, value)
		if game.series.players != [0, 1] or seat.source != Controls.CPU:
			_fail("The computer must play for a gamepad nobody has touched")
		_ticks(100)
		_act(6, what)
		if game.paused or seat.source != 6:
			_fail("A first touch (%s) in a match must give them their fighter and do nothing else" % what)
	_boot()
	_plug_in([5, 6])
	_bring_to("fight", 5)
	_axis(6, JOY_AXIS_LEFT_X, -0.9)
	if game.controls.seats[1].move_axis() > -0.5:
		_fail("The stick that brings somebody in must steer at once")


# Somebody clicks through the menus with the mouse, and then everyone picks up a gamepad. The keyboard only has a fighter
# because somebody had to play, so it goes to whoever waits for one, or to the computer until the match is over.
func _menus_by_mouse() -> void:
	for known: bool in [true, false]:
		_boot()
		game.next_seed = 108
		if known:
			_plug_in([5, 6])
		for step: int in 3:
			_key(KEY_ENTER)
		_ticks(69)
		for device: int in [5, 6]:
			_act(device, "start")
		if game.paused or not _all_in([5]) or _all_in([6]) != known or (not known and game.notice != "YOU'RE IN THE NEXT MATCH"):
			_fail("Both must get a computer player's fighter, or hear when they're in: '%s'" % game.notice)
		_ticks(320)
		if not _all_in([5, 6]) or game.controls.seat_of(Controls.WASD) >= 0:
			_fail("After five seconds a keyboard nobody touches must give its fighter away")
		_finish()
		_pad(5, JOY_BUTTON_START)
		if not _all_in([5, 6]) or game.series.players.size() != 2:
			_fail("The next match must be between the two gamepads, not %s" % [game.series.players])


# The keyboard can come into a fight too: with F for a computer player's fighter, and with any key for a move for its own.
func _typing_in() -> void:
	_fresh_game()
	game.next_seed = 108
	_pad(5, JOY_BUTTON_A)
	_play(5)
	_ticks(69)
	_key(KEY_W)
	if game.controls.seat_of(Controls.WASD) >= 0 or not "TAKES OVER A COMPUTER PLAYER" in game.notice:
		_fail("A key for a move must only say how to come in, got '%s'" % game.notice)
	_key(KEY_F)
	if game.paused or game.controls.seat_of(Controls.WASD) != 1:
		_fail("F must take over a computer player in the middle of a match")
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_G)
	_key(KEY_ENTER)
	_ticks(12)
	if game.paused or game.controls.seats[1].source != Controls.CPU:
		_fail("Whoever leaves during a break must hand over to the computer")
	_key(KEY_W)
	if game.controls.seat_of(Controls.WASD) != 1:
		_fail("Any key for a move must bring the keyboard's own fighter back")


# Whoever leaves stays out until they ask for a fighter again. In a fight any button asks, but never a stick that's bumped.
func _left_out() -> void:
	_fresh_game()
	game.next_seed = 108
	_plug_in([5, 6])
	for device: int in [5, 6]:
		_pad(device, JOY_BUTTON_A)
	_pad(6, JOY_BUTTON_B)
	for what: String in ["stick", "trigger", "b"]:
		_act(6, what)
	if game.controls.lineup() != [0]:
		_fail("Whoever left must stay out, and nobody may keep their place")
	_act(6, "start")
	if game.page != Controls.Page.FIGHTERS or game.controls.seat_of(6) != 1:
		_fail("Start must bring back somebody who left, and do nothing else")
	_pad(6, JOY_BUTTON_B)
	_play(5)
	_ticks(69)
	_act(6, "stick")
	if game.controls.seat_of(6) >= 0:
		_fail("A bumped stick must not bring back somebody who left")
	_act(6, "b")
	if game.paused or not _all_in([5, 6]):
		_fail("In a fight any button must bring them back")


# Whoever finds only people fighting is in the next match, as long as there are places.
func _next_match() -> void:
	_fresh_game()
	game.next_seed = 108
	for device: int in [5, 6]:
		_pad(device, JOY_BUTTON_A)
	_play(5)
	_ticks(69)
	for device: int in [7, 8]:
		_act(device, "start")
	if game.paused or game.controls.lineup() != [0, 1] or game.notice != "YOU'RE IN THE NEXT MATCH":
		_fail("Nobody may stop two people's match, and they must hear when they're in, not '%s'" % game.notice)
	_finish()
	_pad(5, JOY_BUTTON_START)
	if not _all_in([5, 6, 7, 8]):
		_fail("Whoever waited must be in the rematch")
	_ticks(69)
	_act(9, "start")
	if game.paused or game.notice != "ALL SEATS TAKEN":
		_fail("A fifth gamepad must hear that it's full, not '%s'" % game.notice)


# The seat kept for a gamepad opens when it's unplugged, when somebody goes back a page and when they take the computer player
# out. A touch while someone reads the guide counts once it closes.
func _kept_seats() -> void:
	_fresh_game()
	_pad(7, JOY_BUTTON_A)
	_plug_in([6])
	if game.controls.lineup() != [0, 1] or game.controls.kept_for(1) != 6:
		_fail("A gamepad that's plugged in here must have a seat kept for it")
	game._pad_changed(6, false)
	if game.controls.lineup() != [0]:
		_fail("The seat kept for a gamepad must open when it's gone")
	_plug_in([6])
	_key(KEY_ESCAPE)
	if game.page != Controls.Page.MODE or game.controls.lineup() != [0]:
		_fail("Going back must open the seats nobody came for")
	_key(KEY_ENTER)
	_key(KEY_A)
	_key(KEY_C)
	if game.controls.lineup() != [0]:
		_fail("Somebody must be able to take out the computer player who keeps a seat")
	_act(6, "stick")
	if game.controls.seat_of(6) != 1:
		_fail("After that any touch must be enough to come in")
	_fresh_game()
	_key(KEY_F)
	_key(KEY_H)
	_act(6, "a")
	if not game.guide or game.controls.seat_of(6) >= 0:
		_fail("A touch in the guide must wait until it closes")
	_key(KEY_H)
	if game.controls.seat_of(6) != 1:
		_fail("Once the guide closes, whoever pressed something there must have a fighter")


# Whoever somebody chose to be is there next time, and only who was chosen. In a match everybody stays who they are, also when
# somebody new takes over. The next game begins with the usual four, and what a tool has said counts.
func _kept_bros() -> void:
	var path := "user://test-bros-%d.cfg" % OS.get_process_id()
	var cast: Array[int] = Main.FighterModel.cast
	_boot(path)
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_D]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_boot(path)
	if game.controls.picks() != [3, -1, -1, -1]:
		_fail("The Bro-800, whom P1 chose, must be remembered, and P2 never chose: %s" % [game.controls.picks()])
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_C]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_play()
	var before := cast.duplicate()
	_key(KEY_D)
	_ticks(100)
	_key(KEY_ESCAPE)
	_pad(6, JOY_BUTTON_A)
	_key(KEY_ENTER)
	_ticks(30)
	if before != [3, 0, 1, 2] or game.controls.humans().size() != 3 or cast != before:
		_fail("In a match with a third person taking over, the four must stay %s, not %s" % [before, cast])
	_boot()
	if cast != Main.Roster.SEATS:
		_fail("Whoever opens the game anew must find the usual four and not those from the last match: %s" % [cast])
	cast.assign([1, 1, 1, 1])
	_boot()
	_ticks(1)
	if cast != [1, 1, 1, 1]:
		_fail("Whom a tool has put on the page must stay there, not %s" % [cast])
	cast.clear()


func _mixed_seats() -> void:
	_pad(4, JOY_BUTTON_B)
	_pad(9, JOY_BUTTON_B)
	_pad(4, JOY_BUTTON_X)
	_key(KEY_C)
	_pad(4, JOY_BUTTON_RIGHT_SHOULDER)
	game.next_seed = 391
	_play(4)
	var match_now := game.series
	var observed := {}
	match_now.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
		if actor >= 2:
			observed[&"slash" if kind == &"throw" else kind] = true
	)
	for tick: int in 2050:
		game.tick(1.0 / 60)
		if match_now.phase == Series.Phase.RESULT or observed.has_all([&"jump", &"slash", &"ko"]):
			break
	if not observed.has_all([&"jump", &"slash", &"ko"]):
		_fail("CPU players must navigate and compete using the actual moves: %s" % [observed.keys()])
	for tick: int in 300:
		if match_now.fighters[1].hp > 0:
			break
		_ticks(1)
	var player := match_now.fighters[1]
	var hp := player.hp
	var score := match_now.scores.duplicate()
	Input.joy_connection_changed.emit(4, false)
	if hp <= 0 or not game.paused or game.controls.seats[1].source != Controls.CPU:
		_fail("Disconnect must pause the game and preserve the occupied slot")
	_key(KEY_ENTER)
	game.tick(1.0 / 60)
	if game.controls.seats[0].source != Controls.WASD or game.controls.lineup().size() != 4:
		_fail("One keyboard and three CPUs must remain a full match")
	_key(KEY_ESCAPE)
	_pad(9, JOY_BUTTON_X)
	_key(KEY_ENTER) # The keyboard called this break, so it resumes
	if game.paused or game.controls.seats[1].source != 9 or player != game.series.fighters[1]:
		_fail("New pad must take over the same fighter from CPU on resume")
	if player.hp != hp or match_now.scores != score or player.side != 1:
		_fail("CPU handoff must not reset a life, side or score")
	_key(KEY_ESCAPE)
	_ticks(24)
	_key(KEY_G)
	if game.controls.seats[0].source != Controls.CPU:
		_fail("A deliberate pause yield must give the fighter to CPU")
	_key(KEY_D)
	_key(KEY_D)
	_key(KEY_D)
	_key(KEY_F)
	if game.controls.seats[0].source != Controls.WASD or game.controls.seats[3].source != Controls.CPU:
		_fail("A yielding keyboard must not change teams by moving the selection before reclaim")


# On a pad, a jump while pushing straight down drops through. On the keyboard, S does it alone.
func _opening_drop() -> void:
	_fresh_game()
	_calm()
	game.rules.perks = 0
	game.next_seed = 108
	_key(KEY_F)
	_pad(3, JOY_BUTTON_A)
	_pad(5, JOY_BUTTON_A)
	_pad(7, JOY_BUTTON_A)
	_play()
	var line: Array[Vector2] = [Vector2(520, 648), Vector2(600, 648), Vector2(680, 648), Vector2(760, 648)]
	_room()
	_stand(line)
	_press(KEY_S, true)
	_ticks(64)
	_pad_press(3, JOY_BUTTON_DPAD_DOWN, true)
	_axis(5, JOY_AXIS_LEFT_Y, 0.71)
	_axis(7, JOY_AXIS_LEFT_Y, 0.71) # P4 pushes down as well, but doesn't jump.
	_pad(3, JOY_BUTTON_A)
	_pad(5, JOY_BUTTON_A)
	_ticks(4)
	var crew := game.series.fighters
	if not crew[1].ground or not crew[2].ground:
		_fail("A buffered Drop must wait for the first playable tick")
	_ticks(1)
	_check_opening_drops()
	_pad_press(3, JOY_BUTTON_DPAD_DOWN, false)
	_axis(5, JOY_AXIS_LEFT_Y, 0.0)
	_axis(7, JOY_AXIS_LEFT_Y, 0.0)
	for tick: int in 3000:
		_ticks(1)
		if game.series.map == 2:
			break
	if game.series.map != 2:
		_fail("Expected the walls to settle the first map")
		return
	_room()
	_stand(line)
	_ticks(44)
	_axis(3, JOY_AXIS_LEFT_Y, 0.9)
	_pad_press(5, JOY_BUTTON_DPAD_DOWN, true)
	_pad_press(7, JOY_BUTTON_DPAD_DOWN, true)
	for id: int in [3, 5, 7]:
		_pad(id, JOY_BUTTON_A)
	_ticks(1)
	Input.joy_connection_changed.emit(7, false)
	_pad(7, JOY_BUTTON_A)
	_key(KEY_ENTER)
	_ticks(1)
	if game.paused or game.controls.seats[3].source != 7:
		_fail("The disconnected pilot must be back in P4 on the first playable tick")
	_check_opening_drops()
	_press(KEY_S, false)


func _check_opening_drops() -> void:
	var bout := game.series
	for id: int in [1, 2]:
		var player := bout.fighters[id]
		if player.ground or player.pos.y <= Stage.FLOOR:
			_fail("Map %d: P%d must drop below the starting roof on the first playable tick" % [bout.map, id + 1])
	if not bout.fighters[0].ground or not bout.fighters[3].ground:
		_fail("Map %d: P1 and P4 must stay on the roof without a fresh Drop from the current pilot" % bout.map)


func _analog_drop() -> void:
	_fresh_game()
	_calm()
	game.rules.perks = 0
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_X)
	_play()
	_ticks(68)
	var arena := _room()
	arena.platforms.append(Arena.Platform.new(640, 408, 300, Arena.Kind.ROOF))
	var line: Array[Vector2] = [Vector2(520, 408), Vector2(600, 408), Vector2(680, 408), Vector2(760, 408)]
	_stand(line)
	var crew := game.series.fighters
	for id: int in 4:
		var x := -0.71 if id % 2 else 0.71
		if id < 2:
			_axis(id, JOY_AXIS_LEFT_X, x)
		_axis(id, JOY_AXIS_LEFT_Y, 0.71)
		if id >= 2:
			_axis(id, JOY_AXIS_LEFT_X, x)
	_ticks(1)
	for id: int in 4:
		if not crew[id].ground or absf(game.controls.seats[id].move_axis()) < 0.67:
			_fail("Diagonal run must stay on P%d's roof in either axis order" % (id + 1))
		_pad(id, JOY_BUTTON_A)
	_ticks(1)
	for id: int in 4:
		if crew[id].pos.y >= 408:
			_fail("A jump out of a diagonal run must not drop P%d through the roof" % (id + 1))
		_axis(id, JOY_AXIS_LEFT_Y, 0.0)
		_axis(id, JOY_AXIS_LEFT_X, 0.0)
	_stand(line)
	_ticks(1)
	_pad(0, JOY_BUTTON_BACK) # The keyboard has no fighter here, so P1 calls the break
	_axis(0, JOY_AXIS_LEFT_Y, 0.92)
	_ticks(24)
	_pad(0, JOY_BUTTON_A)
	_pad(1, JOY_BUTTON_B)
	_axis(8, JOY_AXIS_LEFT_X, -0.58)
	_axis(8, JOY_AXIS_LEFT_Y, 0.88)
	_pad(8, JOY_BUTTON_X)
	_pad(0, JOY_BUTTON_START)
	_axis(2, JOY_AXIS_LEFT_Y, 0.66)
	_axis(3, JOY_AXIS_LEFT_Y, 0.71)
	_pad_press(3, JOY_BUTTON_DPAD_DOWN, true)
	_axis(3, JOY_AXIS_LEFT_X, -0.71)
	for id: int in [2, 3]:
		_pad_press(id, JOY_BUTTON_A, true)
	_ticks(1)
	if not crew[0].ground or not crew[1].ground or crew[2].pos.y <= 408 or crew[3].pos.y <= 408:
		_fail("Only a fresh jump while pushing straight down should drop through at resume")
	if game.controls.seats[1].source != 8 or not is_equal_approx(game.controls.seats[1].move_axis(), -0.5):
		_fail("A claiming pad must keep its own held X, with the normal ramp")
	_pad_press(3, JOY_BUTTON_DPAD_DOWN, false)
	for frame: int in 55:
		_ticks(1)
		if crew[2].ground:
			break
	if crew[2].ground != arena.platforms[0]:
		_fail("Expected a second roof to land on with the stick and the jump still held")
		return
	for y: float in [0.64, 0.68, 0.52, 0.8]:
		_axis(2, JOY_AXIS_LEFT_Y, y)
		_ticks(1)
	if not crew[2].ground:
		_fail("Held on, one jump dropped them through a second roof")
	_pad_press(2, JOY_BUTTON_A, false)
	_pad_press(2, JOY_BUTTON_A, true)
	_ticks(1)
	if crew[2].pos.y <= Stage.FLOOR:
		_fail("With the stick still down, the next jump must drop through again")
	_axis(0, JOY_AXIS_LEFT_Y, 0.0)
	_axis(0, JOY_AXIS_LEFT_Y, 0.60)
	_ticks(1)
	_pad(0, JOY_BUTTON_BACK)
	if not game.paused:
		_fail("P1 must be paused for the stick twitch")
	_axis(0, JOY_AXIS_LEFT_X, 0.02)
	_pad(0, JOY_BUTTON_START)
	_axis(0, JOY_AXIS_LEFT_Y, 0.90)
	_pad(0, JOY_BUTTON_A)
	_ticks(1)
	if crew[0].pos.y <= 408:
		_fail("An X twitch while paused must not swallow a fresh drop")
	Input.joy_connection_changed.emit(8, false)
	_pad(8, JOY_BUTTON_X)
	if game.controls.seats[1].move_axis() != 0:
		_fail("Reusing a disconnected device ID must not inherit its stick")
	_fresh_game()
	_calm()
	_key(KEY_F)
	_pad(5, JOY_BUTTON_A)
	_play()
	_ticks(68)
	_room()
	_stand([Vector2(540, Stage.FLOOR), Vector2(740, Stage.FLOOR)])
	_key(KEY_S)
	_pad_press(5, JOY_BUTTON_DPAD_DOWN, true)
	_pad(5, JOY_BUTTON_A)
	_ticks(1)
	if game.series.fighters[0].pos.y <= Stage.FLOOR or game.series.fighters[1].pos.y <= Stage.FLOOR:
		_fail("Analog filtering must not cancel keyboard and D-pad drops")


func _claim_direction() -> void:
	for timing: String in ["before", "after", "disconnect", "focus"]:
		_fresh_game()
		_calm()
		game.rules.perks = 0
		game.next_seed = 108
		_key(KEY_F)
		_pad(7, JOY_BUTTON_A)
		_play()
		_ticks(68)
		_room()
		_stand([Vector2(540, 648), Vector2(740, 648)])
		_key(KEY_ESCAPE)
		_ticks(24)
		_pad_press(11, JOY_BUTTON_DPAD_LEFT, true)
		_pad(7, JOY_BUTTON_B)
		_axis(7, JOY_AXIS_LEFT_X, -0.58)
		if timing != "after":
			_pad_press(7, JOY_BUTTON_DPAD_RIGHT, true)
		_pad_press(7, JOY_BUTTON_DPAD_DOWN, true)
		if timing == "disconnect":
			Input.joy_connection_changed.emit(7, false)
		elif timing == "focus":
			game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_pad(7, JOY_BUTTON_A)
		if timing == "after":
			_pad_press(7, JOY_BUTTON_DPAD_RIGHT, true)
		_key(KEY_ENTER)
		_ticks(1)
		var seat := game.controls.seats[1]
		var player := game.series.fighters[1]
		var cleared := timing in ["disconnect", "focus"]
		if seat.source != 7 or seat.move_axis() != (0.0 if cleared else 1.0):
			_fail("Only the current pad direction should survive reclaim (%s): axis %.2f" % [timing, seat.move_axis()])
		if not player.ground or player.dash > 0 or _swings(player):
			_fail("Reclaim should not replay menu actions")
		_pad_press(7, JOY_BUTTON_DPAD_RIGHT, false)
		if not is_equal_approx(seat.move_axis(), 0.0 if cleared else -0.5):
			_fail("Releasing the D-pad must restore only its own stick (%s)" % timing)


func _queued_handoff() -> void:
	for change: String in ["none", "swap", "reclaim", "disconnect"]:
		_fresh_game()
		_calm()
		game.rules.perks = 0
		game.next_seed = 108
		_key(KEY_F)
		_pad(0, JOY_BUTTON_X)
		_play()
		_ticks(68)
		var actions := [[], []]
		game.series.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind in [&"slash", &"jump", &"flip"]:
				actions[actor].append(kind)
		)
		_key(KEY_G)
		_click(Vector2(730, 396))
		_key(KEY_W)
		_pad(0, JOY_BUTTON_B)
		_pad(0, JOY_BUTTON_X)
		_pad(0, JOY_BUTTON_A)
		_ticks(1)
		if change == "disconnect":
			Input.joy_connection_changed.emit(0, false)
		else:
			_key(KEY_ESCAPE)
		_ticks(24)
		if change in ["swap", "reclaim"]:
			_key(KEY_G)
			if change == "swap":
				_pad(8, JOY_BUTTON_X)
			else:
				_key(KEY_F)
		elif change == "disconnect":
			_pad(0, JOY_BUTTON_A)
		else:
			_key(KEY_F)
			_pad(0, JOY_BUTTON_A)
		_key(KEY_ENTER)
		_ticks(30)
		# Both pilots queued Jump on the roof, before the dash carried them off it.
		var kept := [&"jump", &"slash"]
		var first := [] if change in ["swap", "reclaim"] else kept
		var second := [] if change == "disconnect" else kept
		if actions != [first, second] or game.controls.seats[0].source != (8 if change == "swap" else Controls.WASD) or game.controls.seats[1].source != 0:
			_fail("Only uninterrupted pilots keep queued jumps and counters on %s: %s" % [change, actions])


func _cpu_handoff() -> void:
	for handoff: bool in [false, true]:
		_fresh_game()
		game.next_seed = 108
		_key(KEY_C)
		_pad(5, JOY_BUTTON_A)
		_play()
		var jumps := []
		game.series.event.connect(func(kind: StringName, actor: int, _b: int, _p: Vector2, _v: int) -> void:
			if actor == 0 and kind == &"jump":
				jumps.append(true)
		)
		for tick: int in 400:
			_ticks(1)
			if not jumps.is_empty():
				break
		var player := game.series.fighters[0]
		var seat := game.controls.seats[0]
		if jumps.is_empty() or not player.air_jump:
			_fail("Expected an actual CPU takeoff")
			return
		_pad(5, JOY_BUTTON_BACK) # Pad 5 has the only human fighter, so it calls the break
		if handoff:
			_key(KEY_F)
			if seat.source != Controls.WASD:
				_fail("Expected WASD to take P1 from the CPU")
			_pad(5, JOY_BUTTON_START)
			_ticks(1)
			_key(KEY_ESCAPE)
		_ticks(24)
		if handoff:
			_key(KEY_G) # The keyboard yields its own break, which opens it to pad 5
		_pad(5, JOY_BUTTON_START)
		_ticks(3)
		if seat.source != Controls.CPU or not player.air_jump:
			_fail("A pause or pilot change must not repeat a CPU jump, handoff=%s" % handoff)
		if (handoff and seat.held) or (not handoff and not seat.held & Controls.JUMP):
			_fail("The CPU must keep its hold on pause but react anew on takeover")


func _cpu_return() -> void:
	_fresh_game()
	game.next_seed = 108
	game.rules.respawn = 1
	_key(KEY_C)
	_pad(7, JOY_BUTTON_A)
	_key(KEY_TAB)
	_play()
	var bout := game.series
	var bot := bout.fighters[0]
	for tick: int in 240:
		_ticks(1)
		if bot.velocity.y < 0 and game.controls.seats[0].held & Controls.JUMP:
			break
	bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[1], bot.center(), Vector2.UP))
	_ticks(1)
	if bot.hp or not (game.controls.seats[0].held & Controls.JUMP):
		_fail("Expected a CPU KO during a held jump")
		return
	_ticks(59)
	_pad_press(7, JOY_BUTTON_DPAD_RIGHT, true)
	_ticks(2)
	var back := bout.fighters[0]
	if not back.entry or not back.ground or game.controls.seats[0].held & Controls.JUMP:
		_fail("A returning CPU must not replay the previous life's jump")
	if bout.fighters[1].velocity.x <= 0:
		_fail("CPU cleanup must not release a human's direction")
	_pad_press(7, JOY_BUTTON_DPAD_RIGHT, false)


func _cpu_wall_exit() -> void:
	_fresh_game()
	game.rules.shield = false
	game.rules.forms = 0
	game.rules.worlds = 0
	game.next_seed = 108
	_key(KEY_C)
	_pad(7, JOY_BUTTON_A)
	_play()
	_ticks(68)
	var bout := game.series
	var arena := _room()
	Stage.rock(arena, Vector2(208, 560), Vector2(224, 648))
	arena.caches.assign([Arena.Cache.new(Vector2(100, 648)), Arena.Cache.new(Vector2(1180, 648))])
	_stand([Vector2(230, 648), Vector2(740, 648)])
	var bot := bout.fighters[0]
	bot.ammo = 0
	bout.fighters[1].ammo = 0
	for tick: int in 270:
		_ticks(1)
		if bot.ammo:
			return
	_fail("An empty CPU between a wall and a shaft should get out to an ammo crate with no special")


func _cpu_refill_seam() -> void:
	_fresh_game()
	game.next_seed = 108
	_key(KEY_C)
	_pad(7, JOY_BUTTON_A)
	_play()
	_ticks(68)
	var bout := game.series
	var arena := _room()
	arena.caches.assign([Arena.Cache.new(Vector2(100, 648)), Arena.Cache.new(Vector2(1180, 648))])
	arena.caches[1].cooldown = 5
	_stand([Vector2(1264, 648), Stage.MIDDLE])
	var bot := bout.fighters[0]
	for body in bout.fighters:
		body.ammo = 0
	for tick: int in 90:
		_ticks(1)
		if bot.pos.x < 128:
			return
	_fail("A dry CPU beside the right edge should cross it for the nearer left refill")


func _cpu_transfer() -> void:
	_fresh_game()
	game.next_seed = 108
	game.rules.shield = false
	game.rules.forms = 0
	game.rules.worlds = 0
	_key(KEY_C)
	_key(KEY_F)
	_play()
	_ticks(68)
	var stage := _room()
	stage.doors.assign([Vector2(560, 648), Vector2(1120, 648)])
	stage.caches.assign([Arena.Cache.new(Stage.MIDDLE), Arena.Cache.new(Vector2(1200, 648))])
	stage.caches[0].cooldown = 5
	_stand([stage.doors[0], Vector2(60, 648)])
	var pilot := game.series.fighters[0]
	pilot.ammo = 0
	_ticks(69)
	if pilot.transfers != 1 or not pilot.ammo:
		_fail("Dry CPU at a door should take the short route to a stocked opposite crate")


func _cpu_objectives() -> void:
	for mode: Series.Mode in [Series.Mode.DESK, Series.Mode.RUN, Series.Mode.PAY]:
		_fresh_game()
		game.next_seed = 108
		game.rules.seconds = 15
		for id: int in 4:
			_key(KEY_C)
		for i: int in mode:
			_key(KEY_TAB)
		_play()
		var series := game.series
		var results: Array[int] = []
		var earned: Array[int] = [0, 0]
		series.event.connect(func(kind: StringName, _a: int, _b: int, _p: Vector2, _v: int) -> void:
			if kind == &"result":
				results.append(game.series.job.points[0] + game.series.job.points[1])
				for side: int in 2:
					earned[side] += game.series.job.points[side]
		)
		# The clock stops while the rock turns, there and back once a map.
		_ticks(3600)
		if series.mode != mode or series.phase != Series.Phase.DONE or results.size() not in [2, 3]:
			_fail("Each objective mode must settle once a side has won two timed maps")
			continue
		print(Series.MODE_NAMES[mode], " 2v2 CPU points by map ", results, " by side ", earned, " maps won ", series.scores)
		if results.min() < 3 or earned.min() < 2:
			_fail("Each CPU team must pursue the goal, including on later maps")
		_key(KEY_ENTER)
		if game.series == series or game.series.map != 1 or game.series.mode != mode or game.series.scores.max():
			_fail("Rematch must keep the objective but reset the route and score")


func _cpu_floor_gate() -> void:
	for world: Main.Rules.World in [Main.Rules.World.NORMAL, Main.Rules.World.HEAVY]:
		_fresh_game()
		game.next_seed = 108
		game.rules.mode = Series.Mode.RUN
		_key(KEY_C)
		_key(KEY_F)
		_play()
		_ticks(68)
		var bout := game.series
		var stage := _room()
		var ledge := Arena.Platform.new(640, 408, 300, Arena.Kind.ROOF)
		stage.circuit.assign([stage.platforms[0], ledge])
		stage.platforms.append(ledge)
		stage.set_world(world)
		bout.job = Series.Objective.new(stage, Series.Mode.RUN)
		_stand([ledge.pos, Vector2(60, 648)])
		# Going round by the edge takes longer than this.
		_ticks(60)
		if bout.tally[0] < 1:
			_fail("The CPU must drop through its roof to the gate below instead of jumping for an unreachable wrap")


func _cpu_loose_pay() -> void:
	for spot: String in ["above", "door", "inverted", "high", "under block", "over block", "climb block", "across gap"]:
		_fresh_game()
		game.gold_for_two = true
		game.next_seed = 108
		_key(KEY_C)
		_key(KEY_F)
		for tab: int in Series.Mode.PAY:
			_key(KEY_TAB)
		_play()
		_ticks(68)
		var bout := game.series
		var stage := _room()
		var foot := Stage.MIDDLE
		match spot:
			"across gap":
				# The cash is on a step 16 px above the walkway across the shaft.
				foot = Vector2(700, 648)
				Stage.rock(stage, Vector2(1040, 632), Vector2(1104, 648))
				bout.job.cash = Vector2(1072, 632 - Main.Fighter.HALF_HEIGHT)
			"climb block":
				Stage.rock(stage, Vector2(560, 480), Vector2(720, 552))
				bout.job.cash = Vector2(640, 480 - 24)
			"under block":
				Stage.rock(stage, Vector2(560, 368), Vector2(720, 440))
				foot = Vector2(640, 368)
				bout.job.cash = Vector2(640, 440 + 24)
			"over block":
				Stage.rock(stage, Vector2(560, 368), Vector2(720, 440))
				stage.platforms.append(Arena.Platform.new(640, 152, 300, Arena.Kind.ROOF))
				stage.set_world(Main.Rules.World.FLIP)
				foot = Vector2(640, 440)
				bout.job.cash = Vector2(640, 368 - 24)
			"high":
				stage.set_world(Main.Rules.World.HEAVY)
				stage.platforms.append(Arena.Platform.new(800, 504, 120, Arena.Kind.ROOF))
				bout.job.cash = Vector2(640, 330)
			"door":
				stage.platforms.append(Arena.Platform.new(640, 408, 160, Arena.Kind.ROOF))
				stage.doors.assign([Vector2(640, 408), Vector2(100, 648)])
				foot = stage.doors[0]
				bout.job.cash = foot + Vector2(0, 29)
			"inverted":
				stage.platforms.append(Arena.Platform.new(640, 408, 160, Arena.Kind.ROOF))
				stage.set_world(Main.Rules.World.FLIP)
				foot = stage.face(Vector2(640, 408))
				bout.job.cash = foot + Vector2(0, 60)
			"above":
				bout.job.cash = foot - Vector2(0, 60)
		_stand([foot, Vector2(60, 648)])
		var pilot := bout.fighters[0]
		for frame: int in 180:
			_ticks(1)
			if bout.job.carrier:
				break
		if bout.job.carrier != pilot:
			_fail("CPU must recover a floating paycheck: " + spot)


func _cpu_heavy_step() -> void:
	_fresh_game()
	game.next_seed = 129
	_key(KEY_C)
	_key(KEY_F)
	for i: int in 3:
		_key(KEY_TAB)
	_play()
	_ticks(68)
	var bout := game.series
	var stage := bout.arena
	stage.set_world(Main.Rules.World.HEAVY)
	bout.fighters[0] = Main.Fighter.new(0, 0, bout.job.stop.pos, stage)
	_ticks(1)
	bout.fighters[0] = Main.Fighter.new(0, 0, bout.job.stop.pos, stage)
	_ticks(1)
	_ticks(248)
	if bout.tally[0] < 3:
		_fail("In high gravity take an intermediate step instead of missing the high gate repeatedly")


func _cpu_dry_contest() -> void:
	_fresh_game()
	game.next_seed = 2030
	_key(KEY_C)
	_key(KEY_F)
	_key(KEY_TAB)
	_key(KEY_TAB)
	_play()
	_ticks(68)
	var bout := game.series
	for id: int in 2:
		bout.fighters[id] = Main.Fighter.new(id, id, bout.job.stop.pos, bout.arena)
		bout.fighters[id].ammo = 0
	_ticks(260)
	if not bout.tally[1] and not bout.fighters[0].ammo:
		_fail("An empty CPU should break a deadlocked desk fight to get a shot")


func _pause_guard() -> void:
	for seed_key: int in [108, 109]:
		_fresh_game()
		game.next_seed = seed_key
		_key(KEY_F)
		_pad(9, JOY_BUTTON_A)
		_key(KEY_C)
		_pad(0, JOY_BUTTON_A)
		_play()
		_press(KEY_D, true)
		for frame: int in 6000:
			game.tick(1.0 / 60)
			if game.series.map == 2 and game.series.phase == Series.Phase.PLAY:
				break
		if game.series.map != 2 or game.controls.seats[0].move_axis() != 1:
			_fail("Human direction must survive the natural map change")
		_press(KEY_D, false)
		for cause: String in ["esc", "start", "disconnect"]:
			match cause:
				"esc": _key(KEY_ESCAPE)
				"start": _pad(0, JOY_BUTTON_START)
				"disconnect": Input.joy_connection_changed.emit(0, false)
			_press(KEY_G, true)
			for frame: int in 16:
				if frame in [0, 1, 5, 10, 15]:
					_pad(9, JOY_BUTTON_B)
					_pad(0, JOY_BUTTON_B)
				if frame == 15:
					_pad(0, JOY_BUTTON_BACK)
				game.tick(1.0 / 60)
			_ticks(8)
			_press(KEY_G, false)
			var slots := game.controls.seats
			# After a lost pad, its first Dodge brings it back.
			if not game.paused or not game.series or slots[0].source != Controls.WASD or slots[1].source != 9 or slots[3].source != 0:
				_fail("Early Dodge/Back lost a fighter or exited during " + cause)
				return
			_pad(9, JOY_BUTTON_B)
			if slots[1].source != Controls.CPU:
				_fail("A fresh post-guard Dodge should yield P2")
			_pad(9, JOY_BUTTON_A)
			if cause == "start":
				_pad(0, JOY_BUTTON_START) # Pad 0's break; a lost pad's break is open
			else:
				_key(KEY_ENTER)
			if game.paused or slots[1].source != 9 or slots[3].source != 0:
				_fail("Deliberate handoff and reclaim must preserve P2 and P4")
			_ticks(12)


func _fresh_cpus() -> void:
	for seed_key: int in [108, 109]:
		_fresh_game()
		game.rules.restless = false
		game.next_seed = seed_key
		for id: int in 4:
			_key(KEY_C)
		_key(KEY_TAB)
		_play()
		var bout := game.series
		for frame: int in 18000:
			game.tick(1.0 / 60)
			if bout.phase == Series.Phase.DONE:
				break
			if bout.phase == Series.Phase.PLAY and bout.elapsed < 0.055:
				for body in bout.fighters:
					if game.controls.seats[body.id].held or body.pos != bout.arena.spawns[body.id] or not bout.pulses.is_empty():
						_fail("Seed %d map %d: CPU must react anew, not replay old commands" % [seed_key, bout.map])
						return
		if bout.phase != Series.Phase.DONE or bout.map != 7 or bout.scores.max() == 0:
			_fail("CPU series failed to complete with credited KOs")


func _axis(device: int, axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.device = device
	motion.axis = axis
	motion.axis_value = value
	root.push_input(motion, true)


func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		_mouse_press(at, button, down)


func _mouse_press(at: Vector2, button: MouseButton, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.position = at
	click.pressed = down
	root.push_input(click, true)


# Moves the mouse there without a click.
func _point_at(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion, true)


func _pad(device: int, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		_pad_press(device, button, pressed)


func _pad_press(device: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	root.push_input(event, true)


func _key(code: Key) -> void:
	_press(code, true)
	_press(code, false)


func _press(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event, true)


func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
