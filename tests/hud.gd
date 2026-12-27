extends "game.gd"

const Bolts = preload("res://game/ui/bolts.gd")
const Cast = preload("res://game/ui/cast.gd")
const Choose = preload("res://game/ui/pages/choose.gd")
const Drill = preload("res://game/ui/drill.gd")
const Fighters = preload("res://game/ui/pages/fighters.gd")
const Grave = preload("res://game/grave.gd")
const Herald = preload("res://game/ui/herald.gd")
const Lineup = preload("res://game/ui/lineup.gd")
const Menu = preload("res://game/ui/menu.gd")
const Models = preload("res://game/view/props/models.gd")
const Moves = preload("res://game/ui/moves.gd")
const Options = preload("res://game/ui/pages/options.gd")
const Pause = preload("res://game/ui/pages/pause.gd")
const Podium = preload("res://game/ui/podium.gd")
const Results = preload("res://game/ui/pages/results.gd")
const Roster = preload("res://game/view/crew/roster.gd")
const Row = preload("res://game/ui/row.gd")

const FIRST_RACK := Rect2i(80, 51, 134, 23)
# Who can sit on the four seats of the fighters page: people with the keyboard (-2) or a gamepad, a computer player (-3), nobody (-4),
# or a computer player only until somebody touches the gamepad it stands in for (-5). In two against two, the first and the third are
# on the left.
const SEATED := [
	[-4, -4, -4, -4], [-2, -4, -4, -4], [5, -2, -4, -4], [5, -5, -4, -4], [5, 6, -3, -4], [-2, -3, -3, -3], [5, -3, 6, -3], [-3, 5, 6, -3],
	[5, -3, -3, 6], [-5, 5, 6, -3], [5, -5, 6, -3], [5, -5, -5, 6], [-3, 5, 6, -2], [5, -3, 6, -2], [5, 6, 7, -3], [5, 6, 7, -2],
]


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run the HUD checks with a display and --audio-driver Dummy.")
		quit(1)
		return
	root.unfocusable = true
	await process_frame
	for capacity: int in range(1, 10):
		_fresh_game()
		game.rules.ammo = capacity
		game.rules.start_shield = true
		game.rules.wide = capacity % 2 == 1
		game.next_seed = 108
		_key(KEY_F)
		for device: int in 3:
			_pad(device, JOY_BUTTON_A)
		_play()
		_ticks(69)
		_click(_screen(game.series.fighters[0].center()) + Vector2.UP * 50)
		_ticks(1)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		for x: int in [12, 222, 854, 1064]:
			var count := _rack(image, x)
			if count != Vector2i(capacity, capacity - int(x == 12)):
				_fail("A volley must punch one visible cell on P1 only. Capacity %d, pass at %d: %s" % [capacity, x, count])
		if capacity == 9:
			await _spend_refill(image.get_region(FIRST_RACK).get_data())
	await _counter_sight()
	await _inverted_tags()
	for wide: bool in [false, true]:
		await _dropped_gold(wide)
	await _forecast_cover()
	await _wall_trade()
	await _seam_contact()
	_house_pages()
	_volumes()
	_shakes()
	_title_buttons()
	await _every_move()
	_ways_back()
	_dug_out()
	_acted_out()
	_fenced_out()
	_tipped_over()
	await _where_to()
	_signs()
	_tried_out_loud()
	await _sword_moves()
	_sword_scenes()
	await _block_pages()
	await _line_up()
	await _faces()
	await _who_they_are()
	_take_over()
	await _kept_places()
	_late_comer()
	await _on_their_own()
	_stand_ins()
	_company()
	await _how_good()
	await _break_page()
	_kit_buttons()
	await _results()
	_put_away()
	await _markers()
	await _prize_and_skull()
	await _who_did_it()
	await _blade_light()
	await _see_through_the_blast()
	_sent_off()
	await _climb_out()
	await _quiet()
	await _scrum()
	_room_to_warn()
	await _arm_up()
	await _sign_makes_way()
	await _hanging_prize()
	await _empty_hands()
	await _next_cut()
	await _who_took_it()
	await _to_their_sword()
	await _one_hit()
	_over_their_heads()
	_under_their_feet()
	for alone: bool in [false, true]:
		await _loose_head(alone)
	await _shots_in_flight()
	await _ring_opens()
	await _switch_aside()
	await _blows()
	await _ribbon_and_confetti()
	await _fists_and_boots()
	await _lit_rock()
	await _lights_out()
	_calm_canyon()
	await _living_canyon()
	_jolts()
	for seats: int in [3, 4]:
		_announcer(seats)
	await _warning()
	await _big_words()
	_brought_along()
	await _turn_ahead()
	_falls_over()
	_makes_way()
	await _beside_their_number()
	_which_way()
	await _turning_rock()
	for alone: bool in [false, true]:
		await _pays_double(alone)
	_pays_carrier()
	await _bets_shown()
	_links()
	game.free()
	await create_timer(0.2).timeout
	quit(failures)


func _first_pass() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(FIRST_RACK)


func _spend_refill(spent: PackedByteArray) -> void:
	var pilot := game.series.fighters[0]
	_ticks(50)
	pilot.ground = null
	pilot.pos = game.series.arena.caches[0].pos
	_ticks(1)
	var fresh := await _first_pass()
	# Ninth cell: four gold corners around a dark plus, not just an ordinary full rack.
	var stamp := Vector2i(125, 11)
	for dx: int in [-3, 0, 3]:
		for dy: int in [-3, 0, 3]:
			var ink := fresh.get_pixelv(stamp + Vector2i(dx, dy))
			if not dx or not dy:
				if ink.v > 0.2:
					_fail("The last refill should have a plus punched through it")
			elif ink.r < 0.9 or ink.g < 0.7 or ink.b > 0.6:
				_fail("The last refill should light gold around the plus")
	_click(_screen(pilot.center()) + Vector2.UP * 50)
	_ticks(1)
	if (await _first_pass()).get_data() != spent:
		_fail("Spending the fresh cell should restore the old rack, not stamp a refill on the next shot")
	_ticks(50)
	_click(_screen(pilot.center()) + Vector2.UP * 50)
	_ticks(50)
	pilot.ground = null
	pilot.pos = game.series.arena.caches[1].pos
	_click(_screen(pilot.center()) + Vector2.UP * 50)
	_ticks(1)
	if (await _first_pass()).get_data() != spent or pilot.ammo != 8:
		_fail("Collecting two and shooting on the very same tick should spend the stamp too")


func _counter_sight() -> void:
	# This close, sending the shot back would end the round before they can counter.
	_close_fan(false)
	var guard := game.series.fighters[1]
	var sight := _screen(guard.center() + guard.aim * 68).round()
	await RenderingServer.frame_post_draw
	var center := root.get_texture().get_image().get_pixelv(Vector2i(sight))
	if not game.series.shot_ready(guard) or center.get_luminance() < 0.85:
		_fail("A perfect dash refill must leave the white ready center visible for the counter")


func _inverted_tags() -> void:
	_fresh_game()
	game.rules.wide = true
	game.rules.start_shield = true
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var arena := _room()
	arena.set_world(Main.Rules.World.FLIP)
	var mint := game.series.fighters[0]
	var pink := game.series.fighters[1]
	for pilot in [mint, pink]:
		pilot.align_gravity()
		pilot.ground = arena.platforms[0]
		pilot.pos = Vector2(arena.width / 2, pilot.ground.surface(arena.down))
		pilot.aim = Vector2.RIGHT
	pink.pos.x += 1
	# A vertical sight blocks the overhead slot on landing, then clears.
	mint.aim = Vector2.UP
	await RenderingServer.frame_post_draw
	mint.aim = Vector2.RIGHT
	for crossed: bool in [false, true]:
		if crossed:
			mint.shielded = false
			mint.pos.x = pink.pos.x + 1
		game.field.queue_redraw()
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var center := Vector2i(_screen(pink.center()).round())
		for side: int in [-1, 1]:
			var id := 0 if (side < 0) != crossed else 1
			var pixels := 0
			for x: int in range(1, 64):
				for y: int in range(24, 60):
					if image.get_pixel(center.x + side * x, center.y - y) == game.field.PAINT[id]:
						pixels += 1
			if pixels < 150:
				_fail("P%d's number must stay over its visible visor on the inverted roof (crossed: %s)" % [id + 1, crossed])


func _dropped_gold(wide: bool) -> void:
	_fresh_game()
	game.rules.mode = Series.Mode.PAY
	game.rules.wide = wide
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
	var pilot := bout.fighters[0]
	pilot.ground = null
	pilot.pos = bout.job.stop.pos
	_ticks(1)
	pilot.ground = null
	pilot.pos = bout.arena.caches[0].pos
	bout.fighters[1].power = 0
	bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[1], pilot.center(), Vector2.RIGHT))
	_ticks(1)
	if pilot.hp or bout.job.carrier or bout.job.cash.distance_to(pilot.center()) > 1:
		_fail("The carrier must drop the gold at the cache")
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	for dx: int in [-10, 10]:
		var point := _screen(bout.job.cash + Vector2(dx, 8))
		var seal := image.get_pixelv(Vector2i(point))
		if seal.r < 0.7 or seal.b > 0.6:
			_fail("A cache hid the gold at %s (Wide: %s)" % [point, wide])


func _forecast_cover() -> void:
	_fresh_game()
	game.rules.wide = false
	game.next_seed = 108
	for id: int in 2:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
	var stage: Arena = Stage.clear(bout.arena)
	game.field.tick(0)
	# Across the seam, only the edge of the five-pixel core clips the roof.
	var far_side := Rect2i(26, 270, 294, 180)
	for kind: Series.Arena.Kind in [Series.Arena.Kind.ROOF, Series.Arena.Kind.GLASS]:
		stage.platforms.assign([Series.Arena.Platform.new(48, 364, 96, kind)])
		for power: int in [4, 8]:
			var source := bout.fighters[0]
			source.power = power
			var shot := Series.Cast.Pulse.new(source, Vector2(1240, 360), Vector2.RIGHT)
			shot.advance(1.0 / 60, stage)
			var visible := await _forecast_visible(shot, far_side)
			if visible != (kind == Series.Arena.Kind.GLASS):
				_fail("Only glass should pass a wrapped forecast: power %d, kind %d" % [power, kind])


func _forecast_visible(shot: Series.Cast.Pulse, far_side: Rect2i) -> bool:
	game.field.queue_redraw()
	await RenderingServer.frame_post_draw
	var empty := root.get_texture().get_image().get_region(far_side).get_data()
	game.series.pulses.append(shot)
	game.field.queue_redraw()
	await RenderingServer.frame_post_draw
	var visible := root.get_texture().get_image().get_region(far_side).get_data() != empty
	game.series.pulses.pop_back()
	return visible


func _wall_trade() -> void:
	for trade: bool in [false, true]:
		_fresh_game()
		game.rules.wide = false
		game.rules.dynamic_camera = false
		game.rules.mode = Series.Mode.SLAYER
		game.next_seed = 0
		for id: int in 2:
			_pad(id, JOY_BUTTON_A)
		_play()
		_ticks(69)
		var bout := game.series
		var wall := Vector2(640, 408)
		Stage.rock(Stage.clear(bout.arena), wall - Vector2(0, 80), wall + Vector2(16, 0))
		# P1 dies either way. Only the nearer rival takes P1's shot before the wall.
		bout.fighters[0].pos = wall - Vector2(17, 0)
		bout.fighters[1].pos = wall - Vector2(7 if trade else 52, 0)
		for id: int in 2:
			bout.fighters[id].ground = null
			bout.fighters[id].power = 0
			_axis(id, JOY_AXIS_RIGHT_X, -1 if trade and id == 1 else 1)
			_pad(id, JOY_BUTTON_X)
		_ticks(1)
		await RenderingServer.frame_post_draw
		_ticks(4)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var cuff := Vector2i(wall) - Vector2i(30, 8)
		var visible := image.get_pixelv(cuff) == game.field.PAINT[0]
		if bout.fighters[0].hp or bool(bout.fighters[1].hp) == trade or visible != trade:
			_fail("Show P1's cuff for a resolved trade, not cover alone (trade: %s)" % trade)


func _seam_contact() -> void:
	_fresh_game()
	game.rules.wide = false
	game.rules.dynamic_camera = false
	game.rules.start_shield = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
	Stage.clear(bout.arena)
	var target := bout.fighters[1]
	target.ground = null
	target.pos = Vector2(2, 346)
	bout.fighters[0].power = 0
	var mark := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	mark.fill(Color.MAGENTA)
	game.field._impacts[game.field.PAINT[0]] = ImageTexture.create_from_image(mark)
	# A native physics redraw can run before process_frame. Manual ticks miss that ordering.
	await physics_frame
	bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[0], target.center(), Vector2.RIGHT))
	game.set_physics_process(true)
	for presentation: int in 2:
		await RenderingServer.frame_post_draw
		game.set_physics_process(false)
		var image := root.get_texture().get_image()
		for x: int in [26, 1252]:
			var found := false
			for y: int in range(298, 362):
				if image.get_pixel(x, y) == Color.MAGENTA:
					found = true
					break
			if found != (presentation == 0):
				_fail("A wrapped KO must show once at x=%d, even if physics stops (frame %d)" % [x, presentation])


func _fresh_3d(swords := false) -> void:
	game.free()
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = _controls_file("")
	game.stage_3d = true
	game.swords = swords
	root.add_child(game)
	game.controls.pads.clear()
	game.set_physics_process(false)


# The links to night and to other hills still do what they say.
func _links() -> void:
	_opened("user://test-links", ["swords=1", "night=1", "hills=wave"], true)
	if game.stage.night_choice != 1 or Main.Ui.Look.hills != Main.Ui.Look.HILLS.find("wave"):
		_fail("?night=1 and ?hills=wave must bring night and those hills")
	Main.Ui.Look.hills = 0


# In 3D, each fighter's marker and what's around it, their shots or the gold, hang over their head.
func _markers() -> void:
	_fresh_3d()
	game.rules.mode = Series.Mode.PAY
	game.rules.dynamic_camera = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
	Stage.clear(bout.arena)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	var screen := Rect2(0, 0, 1280, 720)
	var row := func(id: int) -> Rect2: return marks._marks[id].box()
	for loaded: bool in [false, true]:
		bout.job.carrier = bout.fighters[0] if loaded else null
		for flipped: bool in [false, true]:
			bout.arena.world = Main.Rules.World.FLIP if flipped else Main.Rules.World.NORMAL
			for spot: Vector2 in [Vector2(640, 90), Vector2(640, 718), Vector2(1, 400), Vector2(1279, 400)]:
				# P2 stands almost on top of P1, wherever P1 is.
				for id: int in 2:
					bout.fighters[id].down = bout.arena.down
					bout.fighters[id].pos = spot + Vector2(id, 0)
				marks.tick(1.0)
				var where := "at %s, upside down: %s, P1 carrying: %s" % [spot, flipped, loaded]
				for id: int in 2:
					if not screen.encloses(row.call(id)):
						_fail("P%d's marker must stay on screen (%s)" % [id + 1, where])
				if row.call(0).intersects(row.call(1)):
					_fail("P1's and P2's markers must not cover each other (%s)" % where)
	bout.arena.world = Main.Rules.World.NORMAL
	bout.job.carrier = null
	marks.still = false
	for step: int in 121:
		for id: int in 2:
			bout.fighters[id].down = 1
			bout.fighters[id].pos = Vector2(520 + 2 * (120 - step if id else step), 400 - 6 * id)
		marks.tick(1.0 / 60.0)
		if row.call(0).intersects(row.call(1)):
			_fail("P1's and P2's markers must stay apart while they run through each other (step %d)" % step)
			break
	marks.still = true
	bout.fighters[0].pos = Vector2(300, 400)
	marks.tick(1.0)
	var mark := marks._marks[0]
	var stone := _stone_shows(await _picture(), mark)
	var big := mark.zoom
	var in_arena := bout.arena.view.affine_inverse()
	var through := in_arena * mark.kit().get_center()
	# A plain shot, then a bomb of Late Fee's that hasn't gone off yet.
	for form: int in [0, 16]:
		var clear := mark.seen
		bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[1], through, Vector2.RIGHT, 0.0, form))
		marks.tick(1.0)
		if clear < 1.0 or mark.seen >= clear:
			_fail("Shots left must fade while a shot is in front of them (power %d)" % form)
		bout.pulses[0].pos = in_arena * mark.dart
		marks.tick(1.0)
		if mark.seen < 1.0 or mark.dart_seen >= 1.0:
			_fail("The aim dart must fade while a shot is in front of it (power %d)" % form)
		bout.pulses.clear()
		marks.tick(1.0)
	# Whatever happens around it, the stone keeps saying who they are.
	for step: String in ["under a round", "over another fighter", "with an empty gun", "with the gold", "with another gun"]:
		match step:
			"under a round":
				bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[1], through, Vector2.RIGHT))
			"over another fighter":
				bout.pulses.clear()
				bout.fighters[1].pos = bout.fighters[0].pos - Vector2(0, 40)
			"with an empty gun":
				bout.fighters[1].pos = Vector2(900, 400)
				bout.fighters[0].ammo = 0
			"with the gold":
				bout.job.carrier = bout.fighters[0]
			"with another gun":
				bout.job.carrier = null
				bout.fighters[0].ammo = 1
				bout.fighters[0].power = bout.gun % 8 + 1
		marks.tick(1.0)
		var shows := _stone_shows(await _picture(), mark)
		# The stone itself may be smaller.
		var due := Vector2(stone) * 0.6 * mark.zoom * mark.zoom / (big * big)
		if shows.x < due.x or shows.y < due.y:
			_fail("P1's stone must keep P1's color and number %s (%d and %d pixels of them, %s wanted)" % [step, shows.x, shows.y, due])
	if not mark.power:
		_fail("A gun nobody else has should show beside its holder's stone")
	bout.fighters[0].power = bout.gun
	marks.tick(1.0)
	if mark.power:
		_fail("The gun everyone starts with is no news once the fight is on")


# How much of the middle of a marker's stone is plainly its player's color, and how much is their dark number.
func _stone_shows(image: Image, mark: Main.Ui.MatchHud.Marks.Mark) -> Vector2i:
	var reach := Vector2.ONE * mark.STONE * mark.zoom * 0.8
	var box := Rect2i(mark.stone() - reach, reach * 2.0)
	var number := 0
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			number += int(image.get_pixel(x, y).v < 0.6)
	return Vector2i(_painted(image, box, Main.Ui.Look.CREW[mark.id][0]), number)


func _picture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


# In 3D, the gong's sign says what is coming while it charges, dark, and lights up when it's ready.
# A knockout's skull wears the color of whoever is out, not of whoever did it.
func _prize_and_skull() -> void:
	_fresh_3d()
	game.rules.pinata = false
	game.rules.dynamic_camera = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(20)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	# Until the controls open, a marker also shows the gun this map gives everyone.
	for body: Main.Fighter in game.series.fighters:
		var mark := marks._marks[body.id]
		if not mark.power or mark.holds != Main.Ui.MatchHud.Marks.Marker.Holds.SHOTS or mark.ammo != body.ammo:
			_fail("Until the controls open, P%d's marker should show the map's gun and its shots" % (body.id + 1))
	var prize := game.series.arena.special()
	var sign_box := Rect2i(marks._perch(prize.pos, marks.HEAD, marks._room) - Vector2(16, 16), Vector2(32, 32))
	for ready: bool in [false, true]:
		prize.cooldown = 0.0 if ready else prize.charge_time * 0.5
		marks.tick(0.0)
		var dark := _painted(await _picture(), sign_box, Main.Ui.Look.NAVY)
		if (dark < 100) != ready:
			_fail("The gong's sign should be dark while it charges and lit when it's ready (ready: %s, %d dark pixels)" % [ready, dark])
	# P2 goes down right behind P1, who is still fighting.
	var fighters := game.series.fighters
	fighters[0].pos = Vector2(250, 330)
	marks.tick(1.0)
	var stood := marks._marks[0].at
	fighters[1].hp = 0
	marks.hear(&"ko", 0, 1, fighters[0].center() + Vector2(6, 0), 0)
	for i: int in 2: # It stays away for the blow itself, then it fades in.
		marks.tick(0.2)
	var image := await _picture()
	var skull := Rect2i(marks._marks[1].box())
	if _painted(image, skull, Main.Ui.Look.CREW[1][0]) < 60:
		_fail("When P1 knocks out P2, the skull should be in P2's color")
	if marks._marks[0].at != stood:
		_fail("The marker of whoever is out must not push a living fighter's marker away")
	if marks._marks[1].box().intersects(marks._marks[0].box()) or marks._marks[1].box().intersects(marks._space(fighters[0])):
		_fail("The skull should land where it covers nobody who is still fighting")
	game.series.pulses.append(Series.Cast.Pulse.new(fighters[0], game.series.arena.view.affine_inverse() * marks._marks[1].at, Vector2.RIGHT))
	marks.tick(0.2)
	if marks._marks[1].seen < 1.0:
		_fail("A shot passing the skull mustn't dim it")


# In 3D, someone who's out has no marker for the blow itself. A moment later there's a big one, and a stone that points at
# their skull says who did it, also over a head that hops on. What hit them from far away stands between the two, and the
# gold keeps all of it big. Spikes and walls leave none of that, because nobody did it.
func _who_did_it() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var fighters := bout.fighters
	# So only what's pinned to the fight can change from one picture to the next.
	game.stage.actors.visible = false
	game.stage.gore.visible = false
	# P2's head hops on, because P4 can still catch it. P4 is just out.
	for target: int in [1, 3]:
		for body: Main.Fighter in fighters:
			body.shielded = false
			body.pos = Vector2(250 + 260 * body.id, 400)
			body.velocity = Vector2.ZERO
			body.ground = null # Or whatever they stood on last takes them back.
		var out := fighters[target]
		bout.rules.hop_home = target == 1
		bout.pulses.append(Series.Cast.Pulse.new(fighters[0], out.center() - Vector2(60, 0), Vector2.RIGHT, 0.0, 0))
		var spot := out.center()
		for i: int in 8:
			_ticks(1)
			if not out.hp:
				break
		_ticks(1)
		if out.hp or (out.head != null) != (target == 1):
			_fail("P1's shot should knock out P%d, and take off P2's head" % (target + 1))
			return
		var early := await _pinned(_around(spot, Vector2(60, 70)))
		if early:
			_fail("Nothing should be pinned over P%d at the blow itself (%d pixels)" % [target + 1, early])
		_ticks(7)
		var mark := marks._marks[target]
		if mark.whole < 1.0 or mark.zoom < marks._marks[0].zoom * 1.3:
			_fail("A moment later P%d's marker should be there, bigger than P1's (%.2f solid, %.2f times the size)" \
				% [target + 1, mark.whole, mark.zoom / marks._marks[0].zoom])
		_ticks(20)
		var told := _painted(await _picture(), Rect2i(mark.box()), Main.Ui.Look.CREW[0][0])
		if told < 25:
			_fail("P1's color should be beside the skull of P%d (%d pixels)" % [target + 1, told])
		if out.head:
			# P3 runs into it.
			fighters[2].pos = out.head.pos + Vector2(0, 30)
			for i: int in 12:
				marks.tick(1.0 / 60)
			told = _painted(await _picture(), Rect2i(mark.box()), Main.Ui.Look.CREW[0][0])
			if told < 25 or mark.box().intersects(marks._figure(fighters[2])):
				_fail("With P3 on top of P2's head, P1's color should still be beside its skull, but not on P3 (%d pixels)" % told)
	fighters[2].hp = 0
	var tints: Array[int] = []
	for how: StringName in [&"shot", &"rally", &"beam", &"rock", &"bite"]:
		bout.how = how
		marks.hear(&"ko", 0, 2, fighters[2].center(), 0)
		bout.how = &""
		for i: int in 27:
			marks.tick(1.0 / 60)
		tints.append(_painted(await _picture(), Rect2i(marks._marks[2].box()), Main.Ui.Look.CREW[0][0]))
	if tints.slice(1).min() < tints[0] + 40:
		_fail("Beside P3's skull should be what hit them from afar, in P1's color, and nothing for a shot %s" % [tints])
	# P1 stands right there this time, and the round goes on.
	bout.phase = Series.Phase.PLAY
	fighters[0].pos = fighters[2].pos
	marks.tick(1.0 / 60)
	bout.how = &"gold"
	marks.hear(&"ko", 0, 2, fighters[2].center(), 0)
	bout.how = &""
	# By now anyone else's is back to its usual size, and none of them fades yet.
	for i: int in 41:
		marks.tick(1.0 / 60)
	var calm := await _picture()
	var box := Rect2i(marks._marks[2].box())
	var bar := _painted(calm, box, Main.Ui.Look.GOLD[1])
	if bar < 60 or marks._marks[2].zoom < marks._marks[0].zoom * 1.5:
		_fail("Beside the skull of someone the gold hit should be that gold, and all of it should stay big (%d pixels)" % bar)
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	_picks_up(herald, 0)
	herald.tick(1.0 / 60, game.stage.camera.position)
	var sign := herald.gifts[0].box()
	if not sign.has_area() or sign.intersects(marks._marks[2].box()):
		_fail("What P1 picks up should be named clear of the skull over them (%s)" % sign)
	herald.clear()
	marks.hear(&"ko", -1, 2, fighters[2].center(), 0)
	if marks._marks[2].tells():
		_fail("Nobody's stone should be on the skull of someone who ran into spikes")


# Whoever sends a round stone off flashes with it, and their own stone stays big while that one winds up. Nothing flashes again
# once it rolls.
func _sent_off() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var mark := marks._marks[0]
	var usual := mark.grow
	var stone := bout.arena.Roller.new(Vector2(640, 300), bout.arena)
	bout.roller = stone
	stone.lies = true
	stone.send(1, 0)
	marks.hear(&"rev", 0, -1, stone.pos, 36)
	if not mark.flash or marks._marks[1].flash:
		_fail("P1 sent the round stone off, so their marker should flash and nobody else's")
	for i: int in 25:
		stone.advance(1.0 / 60)
		marks.tick(1.0 / 60)
		if i == 12 and mark.grow < usual * 1.5:
			_fail("P1's stone should stay big while the one they sent winds up, not %.2f times the size" % mark.grow)
	marks.hear(&"roll", 0, -1, stone.pos, 36)
	if mark.flash or mark.grow > usual:
		_fail("Once the round stone rolls, P1's marker should be as usual again (%.2f times the size)" % mark.grow)
	bout.roller = null


# In 3D, the stone over a hand that comes out of the ground is hollow, and so is the zombie's after it, with jaws
# where the shots would be. A bite fills it again. In the scoreboard both are as solid as the breathing, because their
# side isn't beaten yet.
func _climb_out() -> void:
	_open_air(2)
	var bout := game.series
	Stage.room(bout.arena)
	bout.rules.zombies = true
	game.stage.actors.visible = false
	game.stage.gore.visible = false
	for id: int in 4:
		var body := bout.fighters[id]
		body.pos = Vector2([560, 700, 120, 1180][id], Stage.FLOOR)
		body.velocity = Vector2.ZERO
		body.ground = null # Or whatever they stood on last takes them back.
		body.shielded = false
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var mark := marks._marks[1]
	var kinds := Main.Ui.MatchHud.Marks.Marker.Holds
	_ticks(20)
	var breathing := await _undead_look(mark)
	if mark.holds != kinds.SHOTS or breathing.x:
		_fail("P2 should have a solid stone and shots while they breathe")
	var out := bout.fighters[1]
	bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[0], out.center() - Vector2(60, 0), Vector2.RIGHT, 0.0, 0))
	_ticks(20)
	if not out.grave:
		_fail("P1's shot should knock out P2")
		return
	var buried := await _undead_look(mark)
	for i: int in 100:
		_ticks(1)
		if out.grave.out > 0.2:
			break
	if out.grave.out <= 0.2:
		_fail("A hand should come up where P2 went down")
		return
	mark = marks._marks[1]
	var hand := await _undead_look(mark)
	var from := marks.pin(out.grave.pos)
	if mark.holds != kinds.NOTHING or not hand.x or mark.stone().y > from.y - 10 or absf(mark.stone().x - from.x) > 40:
		_fail("P2's stone should be hollow and over their hand (%s from it)" % (mark.stone() - from))
	if mark.dart_seen <= 0.0 or (mark.dart - from).dot(out.grave.aim) <= 0:
		_fail("P2 should see which way their hand will take them")
	_pad(1, JOY_BUTTON_A)
	_ticks(14)
	var ghoul := bout.fighters[1]
	if not ghoul.undead:
		_fail("P2 should be up again as a zombie")
		return
	ghoul.pos = Vector2(740, Stage.FLOOR)
	ghoul.velocity = Vector2.ZERO
	_ticks(12)
	var zombie := await _undead_look(mark)
	var teeth := await _cream(mark)
	if mark.holds != kinds.JAWS or not zombie.x or teeth < 15:
		_fail("A zombie should have a hollow stone and jaws (%d pixels of teeth)" % teeth)
	ghoul.windup = 0.2
	_ticks(1)
	if mark.holds != kinds.JAWS:
		_fail("A zombie should keep its teeth while it rears up")
	ghoul.windup = 0.0
	# P4 is right where the zombie's tag hangs. It would bite a rival.
	var friend := bout.fighters[3]
	for tick: int in 12:
		friend.pos = ghoul.pos + Vector2(16, -48)
		friend.velocity = Vector2.ZERO
		friend.ground = null
		_ticks(1)
	teeth = await _cream(mark)
	if mark.tight < 0.9 or teeth < 10:
		_fail("In a scrum a zombie should still show its teeth (%d pixels, drawn in %.1f)" % [teeth, mark.tight])
	friend.pos = Vector2(1180, Stage.FLOOR)
	friend.velocity = Vector2.ZERO
	friend.ground = null
	ghoul.wake()
	_ticks(30)
	var back := await _undead_look(mark)
	if mark.holds != kinds.SHOTS or back.x:
		_fail("Whoever has bitten someone should have a solid stone and shots again")
	ghoul.hp = 0
	_ticks(2)
	var gone := await _undead_look(mark)
	if mini(hand.z, zombie.z) < breathing.z - 20 or buried.z > 20 or buried.y < gone.y + 15:
		_fail("In the scoreboard, a hand and a zombie should be solid, whoever has yet to come up hollow: %s" % [
			[breathing, hand, zombie, buried, gone]])
	# Put down for good, they still have a head to hop about with, but nobody can bring it home.
	ghoul.head = Series.Head.new(Vector2(740, Stage.FLOOR - 40), Vector2.ZERO, 1.0, bout.arena)
	ghoul.head.lost = true
	_ticks(20)
	var lost := await _undead_look(mark)
	var bone := await _cream(mark)
	if not lost.x or absf(mark.stone().x - marks.pin(ghoul.head.pos).x) > 40 or mark.tells() or bone < 60:
		_fail("A lost head should have a hollow stone over it, and its skull for good (%d pixels)" % bone)
	if absi(lost.y - gone.y) > 12 or absi(lost.z - gone.z) > 12:
		_fail("In the scoreboard, a lost head should count as out: %s, not %s" % [lost, gone])


# Whether this player's stone is hollow, and how much of the scoreboard is in the light and in the deep one of their
# colors. Only a solid stone has much of that one.
func _undead_look(mark: Main.Ui.MatchHud.Marks.Mark) -> Vector3i:
	var image := await _picture()
	var stone := _stone_shows(image, mark)
	var area := Rect2i((game.hud._match.board as Main.Ui.MatchHud.Board).area())
	var tones: Array = Main.Ui.Look.CREW[mark.id]
	return Vector3i(int(stone.y > stone.x), _painted(image, area, tones[0], 16), _painted(image, area, tones[1], 16))


# How many cream pixels there are beside a player's stone.
func _cream(mark: Main.Ui.MatchHud.Marks.Mark) -> int:
	return _painted(await _picture(), Rect2i(mark.kit()), Main.Ui.Look.PAPER)


# How many pixels of what's pinned to the fight there are in this part of the screen.
func _pinned(box: Rect2i) -> int:
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var shown := await _picture()
	marks.visible = false
	var bare := await _picture()
	marks.visible = true
	return _changed(shown, bare, box)


# In 3D, the screen belongs to a blow while it can hit and right after. The markers of whoever strikes and of
# everyone in the way all but go, and come back. Those farther off stay.
func _quiet() -> void:
	_open_air()
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var fighters := bout.fighters
	var striker := fighters[1]
	for boots: bool in [false, true]:
		fighters[2].pos = striker.pos + (Vector2(0, 90) if boots else Vector2(70, 0))
		striker.swing = Vector2.RIGHT
		striker.lunge = 0.0 if boots else Main.Fighter.LUNGE_TIME
		striker.diving = boots
		striker.landing = striker.pos + Vector2(0, 200)
		for i: int in 4:
			marks.tick(1.0 / 60)
		await _only_stones(marks, [0, 3], "While P2 %s" % ("dives" if boots else "punches"))
		striker.lunge = 0.0
		striker.diving = false
		fighters[2].pos = Vector2(770, 400)
		for i: int in 30:
			marks.tick(1.0 / 60)
		await _only_stones(marks, [0, 1, 2, 3], "After that")
	fighters[2].hp = 0
	marks.hear(&"ko", 1, 2, fighters[0].center() + Vector2(50, 0), 0)
	marks.tick(1.0 / 60)
	await _only_stones(marks, [1, 3], "Next to a knockout")
	for i: int in 30:
		marks.tick(1.0 / 60)
	await _only_stones(marks, [0, 1, 2, 3], "Half a second later")
	# Nor may anything hide which way to dash at a ball. That's right where P1's marker hangs if it comes from above.
	var ball := Series.Rally.new(fighters[3], fighters[0], 1)
	bout.pulses.append(ball)
	for way: Vector2 in [Vector2.LEFT, Vector2.UP]:
		ball.pos = fighters[0].center() + way * 250
		marks.tick(1.0)
		if (marks._marks[0].whole <= 0.0) != (way == Vector2.UP) or marks._marks[1].whole < 1.0:
			_fail("Only P1's marker should go, and only for a ball from above (%s: %.2f and %.2f)" % \
				[way, marks._marks[0].whole, marks._marks[1].whole])
	bout.pulses.clear()


# Fails unless these stones show, and next to nothing of the others does.
func _only_stones(marks: Main.Ui.MatchHud.Marks, shown: Array[int], when: String) -> void:
	var image := await _picture()
	for mark: Main.Ui.MatchHud.Marks.Mark in marks._marks:
		var stays := mark.id in shown
		var pixels := _stone_shows(image, mark).x
		if pixels < 30 if stays else pixels > 5:
			_fail("%s, P%d's stone should %s (%d pixels)" % [when, mark.id + 1, "stay" if stays else "all but go", pixels])


# In 3D, a marker that would cover somebody else draws in to a small stone beside everyone there, so fighters stay visible
# when they run into each other. A skull gets out of the way of whoever runs into it.
func _scrum() -> void:
	_open_air()
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var fighters := game.series.fighters
	var arena := game.series.arena
	var in_arena := arena.view.affine_inverse()
	var mark := marks._marks[0]
	var alone := mark.box().size
	for close: bool in [true, false]:
		fighters[1].pos = in_arena * mark.kit().get_center() if close else Vector2(900, 400)
		for i: int in 30:
			marks.tick(1.0 / 60)
		var size := mark.box().size
		if close and size.x > alone.y:
			_fail("With P2 in front of P1's shots, only a small stone should be left of P1's marker (%s)" % size)
		if not close and not size.is_equal_approx(alone):
			_fail("With P2 gone, all of P1's marker should be back (%s, not %s)" % [size, alone])
	var spots: Array[Vector2] = []
	for step: int in range(-8, 9, 2):
		fighters[1].pos = in_arena * (mark.head + Vector2(step, 0))
		var stands := absi(step) == 8
		for i: int in (30 if stands else 1):
			marks.tick(1.0 / 60)
		spots.append(mark.stone() - mark.head)
		if stands and (mark.box().intersects(marks._figure(fighters[0])) or mark.box().intersects(marks._figure(fighters[1]))):
			_fail("With P2 on P1's head, P1's stone should lie beside both of them (%s)" % mark.box())
	if spots[0].x * spots[-1].x < 0.0:
		_fail("P1's stone should stay on its side when P2 walks across P1's head (%s)" % [spots])
	# With all of them around P1, the stone lies farther away. It points at P1 then, but never across somebody's face.
	for body: Main.Fighter in fighters:
		body.pos = in_arena * [Vector2(640, 400), Vector2(648, 354), Vector2(606, 370), Vector2(682, 370)][body.id]
	for i: int in 30:
		marks.tick(1.0 / 60)
	var toward := (mark.owner - mark.stone()).normalized()
	var tip := Rect2i(mark.stone() + toward * 14.0 - Vector2(2, 2), Vector2i(4, 4))
	if _painted(await _picture(), tip, Main.Ui.Look.CREW[0][0], 4) < 6:
		_fail("P1's stone at %s should point at P1, %d away" % [mark.stone(), mark.near])
	fighters[2].pos += in_arena.basis_xform(mark.stone() + toward * 30.0 - marks._face(fighters[2]).get_center())
	marks.tick(1.0 / 60)
	if mark.near > 30.0:
		_fail("P1's stone should point no farther than P3's face (%d)" % mark.near)
	# P2's stone doesn't fit above them at the top of the screen, but under them it would look like P1's.
	for body: Main.Fighter in fighters:
		body.pos = in_arena * [Vector2(648, 111), Vector2(640, 62), Vector2(900, 400), Vector2(1100, 400)][body.id]
	for i: int in 30:
		marks.tick(1.0 / 60)
	var gap := marks._marks[1].stone() - mark.stone()
	if gap.dot(marks._marks[1].owner - mark.owner) < 0.0:
		_fail("The stones of P1 and P2 should lie like P1 and P2 do, not the other way round (%s)" % gap)
	# In a corner with P2 on P1's head, and P3 and P4 around them with an arm up, there's no room beside everyone.
	for body: Main.Fighter in fighters:
		body.pos = in_arena * [Vector2(16, 712), Vector2(20, 685), Vector2(80, 712), Vector2(46, 618)][body.id]
		body.arm = 1.0 if body.id > 1 else 0.0
	for i: int in 30:
		marks.tick(1.0 / 60)
	for body: Main.Fighter in fighters.slice(0, 2):
		if mark.box().intersects(arena.view * Rect2(body.pos - Vector2(9, 43), Vector2(18, 18))):
			_fail("With no room beside everyone, P1's stone should still stay off P%d's face (%s)" % [body.id + 1, mark.box()])
	for body: Main.Fighter in fighters:
		body.pos = Vector2(250 + 260 * body.id, 400)
		body.arm = 0.0
	fighters[1].pos = Vector2(900, 400)
	fighters[2].hp = 0
	marks.hear(&"ko", 0, 2, fighters[2].center(), 0)
	for i: int in 50:
		if i == 20:
			fighters[3].pos = in_arena * marks._marks[2].at
		marks.tick(1.0 / 60)
	if marks._marks[2].box().intersects(marks._figure(fighters[3])):
		_fail("P3's skull should get out of the way when P4 runs into it")
	# P4's hair stands far out of their head once it's off, and rolls with it.
	var loose := Series.Head.new(Vector2.ZERO, Vector2.ZERO, 1.0, arena)
	fighters[3].hp = 0
	fighters[3].head = loose
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		loose.spin = Vector2.UP.angle_to(way)
		loose.pos = in_arena * (mark.head + mark.hang) - way * 34
		for i: int in 30:
			marks.tick(1.0 / 60)
		if mark.box().intersects(arena.view * Rect2(loose.pos + way * 20 - Vector2(16, 16), Vector2(32, 32))):
			_fail("P1's stone should stay off the hair of P4's loose head (%s)" % mark.box())


# In 3D, no marker covers a raised fist, someone curled up for a dive or the ring where they'll land. That's
# all the warning the others get.
func _room_to_warn() -> void:
	_fresh_3d()
	game.rules.dynamic_camera = false
	game.rules.spikes = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110)
	var bout := game.series
	var arena := bout.arena
	Stage.clear(arena)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var fighters := bout.fighters
	var who := fighters[0]
	# In the open with P2 close by, then alone right under the edge of the screen. P3 is where the dive ends.
	for height: float in [330.0, 80.0]:
		for dives: bool in [false, true]:
			var where := "a %s at %d" % ["dive" if dives else "punch", height]
			for id: int in 4:
				fighters[id].pos = [Vector2(640, height), Vector2(668, 330), Vector2(640, 540), Vector2(1000, 400)][id]
			who.windup = 0.0
			who.diving = false
			who.aim = Vector2.RIGHT
			marks.tick(1.0)
			who.windup = 0.0 if dives else 0.5
			who.diving = dives
			who.hang = 0.2 if dives else 0.0
			who.landing = Vector2(640, 484)
			for step: int in 6:
				marks.tick(1.0 / 60.0)
			var pose := arena.view * Rect2(who.pos - Vector2(22, 66), Vector2(44, 66))
			var ring := arena.view * Rect2(who.landing - Vector2(26, 8), Vector2(52, 16))
			for id: int in 4:
				var box := marks._marks[id].box()
				if box.intersects(pose) or (dives and box.intersects(ring)):
					_fail("P%d's marker should be clear of %s" % [id + 1, where])
			if not dives and marks._marks[0].holds != Main.Ui.MatchHud.Marks.Marker.Holds.NOTHING:
				_fail("The raised fist should be the only one there during %s" % where)
	# With someone right below as well, there's no room left. It stays off the fist then.
	who.diving = false
	who.windup = 0.5
	fighters[1].pos = Vector2(640, 160)
	for step: int in 6:
		marks.tick(1.0 / 60.0)
	for id: int in 2:
		if marks._marks[id].box().intersects(arena.view * Rect2(who.pos - Vector2(22, 66), Vector2(44, 33))):
			_fail("P%d's marker should stay off a raised fist when there's no room for it" % (id + 1))
	# A marker that can't get out of the way lets the warning through. This punch goes straight up.
	who.pos = Vector2(640, 330)
	who.aim = Vector2.UP
	marks.tick(1.0)
	var faint := marks._marks[0]
	if faint.whole >= 1.0 or faint.whole < 0.8 or faint.seen > 0.5:
		_fail("In the way of a punch, a stone should fade a little and the rest a lot (%.2f, %.2f)" % [faint.whole, faint.seen])
	# Over an open shaft the line of a dive ends in mid-air, and further down there's nothing to hide.
	who.windup = 0.0
	who.diving = true
	who.hang = 0.2
	who.pos = Vector2(640, 120)
	who.landing = Vector2(640, arena.bottom + 500)
	fighters[2].pos = Vector2(280, 400)
	for below: float in [290.0, 490.0]:
		fighters[1].pos = who.pos + Vector2(0, below)
		marks.tick(1.0)
		if (marks._marks[1].whole >= 1.0) != (below > 400.0):
			_fail("A marker %d px under a dive into a shaft should be %.2f there" % [below, marks._marks[1].whole])


# In 3D, an arm that's up for The Bro-Fu shows the teammate which of their own buttons answers it, over their
# marker, or over where their arm can come up if they're out. A computer player doesn't get one.
func _arm_up() -> void:
	_open_air()
	var bout := game.series
	var arena := Stage.room(bout.arena)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var fighters := bout.fighters
	bout.rules.hop_home = false
	bout.rules.bro_fu = true
	bout._pair_up()
	var pair := bout.bro(0)
	var asks := marks._answers[2]
	for id: int in 4:
		fighters[id].pos = Vector2([520, 580, 760, 1220][id], Stage.FLOOR)
	var clear := func(when: String) -> void:
		for mark: Main.Ui.MatchHud.Marks.Mark in marks._marks:
			var box := mark.box()
			if fighters[mark.id].hp > 0 and box.intersects(asks.box()):
				_fail("P3's button should be clear of P%d's marker %s" % [mark.id + 1, when])
			if box.intersects(arena.view * Rect2(fighters[0].pos - Vector2(18, 76), Vector2(36, 76))):
				_fail("P%d's marker should be clear of P1's raised arm %s" % [mark.id + 1, when])
	_pad_press(0, JOY_BUTTON_LEFT_SHOULDER, true)
	_ticks(6)
	clear.call("while P1's arm is up")
	if marks._answers.map(func(each: Main.Ui.MatchHud.Marks.Answer) -> bool: return each.open > 0.0) != [false, false, true, false]:
		_fail("Only P3 should see what answers P1")
	if asks.button != "LB" or asks.at.y > marks._marks[2].at.y or absf(asks.at.x - marks._marks[2].at.x) > 1.0:
		_fail("LB should hang over P3's marker, not %s at %s" % [asks.button, asks.at - marks._marks[2].at])
	# By now the button is down and has filled up.
	_ticks(34)
	var tint := _painted(await _picture(), Rect2i(asks.box()), Main.Ui.Look.CREW[0][0])
	if tint < 600:
		_fail("P3's button and the fist beside it should be in P1's color (%d pixels)" % tint)
	_pad_press(2, JOY_BUTTON_LEFT_SHOULDER, true)
	_ticks(6)
	if asks.open > 0.0 or pair.hum <= 0.0:
		_fail("P3's button should go once their arm is up too")
	# A marker right on the line only keeps its stone, and makes way for the beam.
	fighters[1].pos = pair.from + Vector2(120, 66)
	for burns: bool in [false, true]:
		pair.beam = 0.1 if burns else 0.0
		marks.tick(1.0)
		var whole := marks._marks[1].whole
		var shots := whole * marks._marks[1].seen
		if shots > 0.5 or (whole <= 0.0) != burns:
			_fail("P2's marker should %s (%.2f, its shots %.2f)" % ["go for the beam" if burns else "show only its stone over the line", whole, shots])
	pair.beam = 0.0
	for id: int in [0, 2]:
		_pad_press(id, JOY_BUTTON_LEFT_SHOULDER, false)
	fighters[1].pos = Vector2(580, Stage.FLOOR)
	bout.pulses.append(Series.Cast.Pulse.new(fighters[1], fighters[2].center(), Vector2.RIGHT))
	_ticks(40)
	_pad_press(0, JOY_BUTTON_LEFT_SHOULDER, true)
	for wait: int in [6, 200]:
		_ticks(wait)
		var over := asks.at - arena.on_screen(pair.place(2))
		if fighters[2].hp or asks.open < 1.0 or absf(over.x) > 90.0 or over.y > -30.0 or over.y < -130.0:
			_fail("P3's button should show where they fell (%s away, health %d)" % [over, fighters[2].hp])
		clear.call("%d ticks after P3 is out" % (40 + wait))
	game.controls.seats[2].assign(Main.Controls.CPU)
	marks.tick(1.0)
	if asks.open > 0.0:
		_fail("The computer doesn't need a button")
	game.controls.seats[2].assign(Main.Controls.WASD)
	marks.tick(1.0)
	if asks.button != "E":
		_fail("On the keyboard it's E, not %s" % asks.button)
	# On the scoreboard, a beat joins two teammates who still have theirs to come. After it, the line is flat.
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var beats := await _picture()
	pair._rest = INF
	board.tick(0.0)
	var flat := await _picture()
	var half := Rect2i(board.area())
	half.size.x /= 2
	var others := Rect2i(half.position + Vector2i(half.size.x, 0), half.size)
	if _changed(beats, flat, half) < 30 or _changed(beats, flat, others):
		_fail("Only the beat between P1 and P3 should go flat (%d pixels, and %d on the other side)" % \
			[_changed(beats, flat, half), _changed(beats, flat, others)])


# In 3D, the sign over the gong makes way for fighters. It's gone while anyone is behind it, and before the boots
# of someone who dives get there. Someone who just stands at the gong leaves it alone.
func _sign_makes_way() -> void:
	_open_air()
	var arena := game.series.arena
	var gong := Vector2(640, 500)
	var prize := Series.Arena.Pickup.new([gong], [gong], 1, game.rules)
	prize.cooldown = prize.charge_time * 0.5
	arena.pickups.append(prize)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var body := game.series.fighters[1]
	var over := marks._perch(gong, marks.HEAD, marks._room)
	var area := Rect2i(over - Vector2(16, 16), Vector2(32, 32))
	for one: Array in [["stands under it", gong, true], ["jumps up behind it", over + Vector2(0, 20), false],
			["has left", Vector2(510, 400), true], ["dives at it", over - Vector2(0, 90), false]]:
		body.pos = one[1]
		body.diving = one[0] == "dives at it"
		for i: int in 20:
			marks.tick(1.0 / 60)
		var dark := _painted(await _picture(), area, Main.Ui.Look.NAVY)
		if (dark > 100) != one[2] or (dark > 0 and not one[2]):
			_fail("When P2 %s, the gong's sign should %s (%d dark pixels)" % [one[0], "stay" if one[2] else "be gone", dark])


# In 3D with Piñata on, the prize goes to whoever catches it from wherever that was. The next one has a ring for
# each hit that's left.
func _hanging_prize() -> void:
	_fresh_3d()
	game.rules.pinata = true
	game.rules.still = true
	game.rules.spikes = false
	game.rules.dynamic_camera = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 2:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var taker := bout.fighters[0]
	var prize := bout.arena.special()
	var hung := bout.pinata
	prize.power = 9
	prize.world = Main.Rules.World.NORMAL
	prize.cooldown = 0.0
	hung.bands = 1
	bout._whack(taker, Vector2.RIGHT)
	for tick: int in 30:
		if bout.pinata != hung:
			break
		hung.pos = taker.center()
		hung.velocity = Vector2.ZERO
		_ticks(1)
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var says: String = Series.Powers.HEROES[Series.Powers.family(9)]
	if taker.power != 9 or herald.gifts.size() != 1 or herald.gifts[0].id != 0 or herald.gifts[0].words != says:
		_fail("The prize should go to P1, who caught it, and big letters should say that it's a %s" % says)
	_ticks(1)
	hung = bout.pinata
	prize.power = 11
	prize.world = Main.Rules.World.NORMAL
	var under := bout.arena.view.affine_inverse()
	for body: Main.Fighter in bout.fighters:
		body.pos = under * Vector2(150 + 980 * body.id, 640)
	hung.hook = under * Vector2(640, 220)
	hung.angle = 0.0
	prize.cooldown = 0.0
	for left: int in [3, 2, 1]:
		hung.bands = left
		# Its bird has to bring it in first.
		_ticks(40)
		var image := await _picture()
		var middle := bout.arena.on_screen(hung.hook + Vector2(0, hung.length))
		for piece: int in 3:
			var seen := _painted(image, Rect2i(middle - Vector2(40, 40), Vector2(80, 80)), Models.BANDS[piece], 8)
			if (seen > 100) != (piece < left):
				_fail("With %d hits to go, the piñata has %d pixels of ring %d" % [left, seen, piece + 1])
	if herald.gifts or not marks._marks[0].power:
		_fail("Two seconds after P1 caught the prize, only its small icon should be left beside their stone")


# In 3D, a marker shows the shots that are left and nothing in place of the others. With Fists on, an empty
# gun makes way for a fist, and stays beside it until it's thrown.
func _empty_hands() -> void:
	_fresh_3d()
	game.rules.fists = true
	game.rules.spikes = false
	game.rules.dynamic_camera = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110) # Long enough for the map's gun to leave the markers.
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	Stage.clear(bout.arena)
	for body: Main.Fighter in bout.fighters:
		body.pos = Vector2(250 + 260 * body.id, 400)
	for shots: int in range(bout.fighters[0].capacity, 0, -1):
		for body: Main.Fighter in bout.fighters:
			body.ammo = shots
		marks.tick(1.0)
		var image := await _picture()
		for mark: Main.Ui.MatchHud.Marks.Mark in marks._marks:
			var seen := _shots_in(image, mark)
			if seen != shots:
				_fail("P%d has %d shots left and their marker shows %d" % [mark.id + 1, shots, seen])
	for thrown: bool in [false, true]:
		for body: Main.Fighter in bout.fighters:
			body.ammo = 0
			body.unarmed = thrown
		marks.tick(1.0)
		var image := await _picture()
		for mark: Main.Ui.MatchHud.Marks.Mark in marks._marks:
			var kit := Rect2i(mark.kit())
			var fist := _painted(image, kit, Main.Ui.Look.CREW[mark.id][0])
			var gun := _painted(image, kit, Main.Ui.Look.WARNING)
			if fist < 30 or (gun < 15) != thrown:
				_fail("With no shots, P%d should show a fist, and the empty gun until it's thrown (thrown: %s, %d and %d pixels)" % [mark.id + 1, thrown, fist, gun])


# With swords, a fist beside the stone says that the next cut kills. It's there on the very tick the sword leaves the hand,
# and stays in a crowd, during a punch and next to a knockout.
func _next_cut() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var victim := bout.fighters[0]
	var mark := marks._marks[0]
	var in_arena := bout.arena.view.affine_inverse()
	for place: String in ["alone", "in a crowd", "as they punch", "next to a knockout"]:
		victim.sword.home()
		victim.lunge = 0.0
		for body: Main.Fighter in bout.fighters:
			body.pos = Vector2(250 + 260 * body.id, 400)
		if place == "in a crowd":
			for body: Main.Fighter in bout.fighters:
				body.pos = in_arena * [Vector2(640, 400), Vector2(648, 354), Vector2(606, 370), Vector2(682, 370)][body.id]
		for i: int in 30:
			marks.tick(1.0 / 60)
		if mark.holds != mark.Holds.NOTHING:
			_fail("Nothing should be beside P1's stone as long as they hold their sword (%s)" % place)
		if place == "as they punch":
			victim.lunge = Main.Fighter.LUNGE_TIME
			victim.swing = Vector2.RIGHT
		elif place == "next to a knockout":
			bout.fighters[2].hp = 0
			marks.hear(&"ko", 1, 2, victim.center() + Vector2(50, 0), 0)
		victim.sword.drop(victim.center())
		marks.hear(&"disarm", 1, 0, victim.center(), 0)
		marks.tick(1.0 / 60)
		var fist := _painted(await _picture(), Rect2i(mark.kit()), Main.Ui.Look.CREW[0][0])
		if mark.holds != mark.Holds.FISTS or fist < 30:
			_fail("The fist should be beside P1's stone on the tick they lose their sword (%s, %d pixels)" % [place, fist])
		for i: int in 20:
			marks.tick(1.0 / 60)
			if mark.box().size.x < mark.box().size.y * 1.2 or minf(marks._shown(mark), mark.seen) < 1.0:
				_fail("The fist should stay beside P1's stone (%s, tick %d, %s)" % [place, i, mark.box().size])
				break
		if place == "in a crowd":
			for body: Main.Fighter in bout.fighters:
				if mark.box().intersects(marks._figure(body)):
					_fail("In a crowd, P1's stone and fist should cover nobody, not P%d" % (body.id + 1))


# When a sword is knocked out of a hand, the stone of whoever did it stands on the left of the loser's for a moment and
# points at it. Then only the fist is left. It's gone at once when they have their sword back, or both of them if they had two.
func _who_took_it() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var thief := bout.fighters[1]
	var loser := bout.fighters[3]
	var mark := marks._marks[loser.id]
	thief.swing = Vector2.RIGHT
	bout.cut(thief.sword, loser, &"slash")
	for i: int in 15:
		marks.tick(1.0 / 60)
	var room := Rect2i(mark.box())
	var left := Rect2i(room.position, Vector2i(int(mark.stone().x) - room.position.x, room.size.y))
	var shown := await _picture()
	mark.taken = 0.0
	marks.queue_redraw()
	var bare := await _picture()
	var red: Color = Main.Ui.Look.CREW[thief.id][0]
	var stone := _painted(shown, left, red) - _painted(bare, left, red)
	if loser.sword.in_hand() or stone < 100 or _changed(shown, bare, Rect2i(0, 0, 1280, 720)) != _changed(shown, bare, room.grow(2)):
		_fail("P2's red stone should stand on the left of P4's, all in its room (%d pixels)" % stone)
	marks.hear(&"disarm", thief.id, loser.id, loser.center(), 0)
	for i: int in 60:
		marks.tick(1.0 / 60)
	if mark.taken or mark.news or mark.holds != mark.Holds.FISTS:
		_fail("A second later only the fist should be left beside P4's stone")
	marks.hear(&"disarm", thief.id, loser.id, loser.center(), 0)
	loser.sword.home()
	for i: int in 12:
		marks.tick(1.0 / 60)
	if mark.taken or mark.holds != mark.Holds.NOTHING:
		_fail("Nothing should be left of that once P4 has their sword back")
	loser.other = Main.Ui.MatchHud.Marks.Fighter.Sword.new(loser.id, bout.arena)
	loser.other.fly(loser.center(), Vector2.RIGHT)
	marks.hear(&"disarm", thief.id, loser.id, loser.center(), 0)
	for i: int in 12:
		marks.tick(1.0 / 60)
	if not mark.taken or not mark.news:
		_fail("P2 should have the credit for one of P4's two swords while P4 still holds the other")
	loser.other = null
	for armed: bool in [true, false]:
		# A fist or a pair of boots knocks it out of their hand as well, if there's one in it.
		for means: StringName in [&"punch", &"stomp"]:
			loser.sword.home()
			if not armed:
				loser.sword.fly(loser.center(), Vector2.RIGHT)
			loser.protection = 0.0
			loser._steady = 0.0
			mark.taken = 0.0
			mark.thief = -1
			bout.knock_down(loser, thief, Vector2.RIGHT, means)
			marks.tick(1.0 / 60)
			if (mark.taken > 0.0 and mark.thief == thief.id) != armed or loser.sword.in_hand():
				_fail("P2 should have the credit for a %s only if that costs P4 their sword (%s in hand)" % [means, armed])


# Beside whoever has lost their sword a pair of arrows points at it, until they're near it or have it back.
func _to_their_sword() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	var body := bout.fighters[1]
	var mark := marks._marks[body.id]
	var tint: Color = Main.Ui.Look.CREW[body.id][0]
	var middle := marks.pin(body.center())
	body.aim = Vector2.RIGHT
	for far: Vector2 in [Vector2(-330, -60), Vector2(30, -320), Vector2(0, -130)]:
		body.sword.fly(body.center() + far, Vector2.RIGHT)
		body.sword.pos = body.center() + far
		marks.tick(1.0 / 60)
		var way := marks.pin(body.sword.pos) - middle
		if absf((mark.dart - middle).angle_to(way)) > 0.05:
			_fail("P2's arrows should be on the way to their sword at %s and not at %s" % [way, mark.dart - middle])
		var drawn := _painted(await _picture(), Rect2i(Rect2(mark.dart, Vector2.ZERO).grow(12)), tint)
		if (drawn > 25) != (way.length() > 200.0):
			_fail("P2's arrows cover %d pixels with their sword %d px away" % [drawn, way.length()])
	body.sword.home()
	marks.tick(1.0 / 60)
	if absf((mark.dart - middle).angle()) > 0.05:
		_fail("With their sword back in their hand, P2's arrow should show where they aim")


# In sudden death even a first cut is the end, and people look at the fight, not at the score. So from the bell on, everybody has a
# small white skull beside their stone, even in a crowd or without their sword. For a moment all markers are bigger, and the score
# shouts ONE HIT. Where every cut is the end anyway, nothing of that shows.
func _one_hit() -> void:
	const STEP := 1.0 / 60
	for disarms: bool in [false, true]:
		_open_air(0, false, true)
		var bout := game.series
		bout.rules.disarms = disarms
		var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
		var board: Main.Ui.MatchHud.Board = game.hud._match.board
		var mark := marks._marks[0]
		var usual := mark.zoom
		if mark.holds != mark.Holds.NOTHING or board._said:
			_fail("Nothing should say that one hit is the end before it is")
		bout.elapsed = bout.sudden - STEP * 0.5
		_ticks(1)
		if not disarms:
			if mark.holds != mark.Holds.NOTHING or mark.news or board._words != "SUDDEN DEATH" or board._loud:
				_fail("Where every cut is the end, sudden death should only have its name on the score")
			continue
		var image := await _picture()
		for body: Main.Fighter in bout.fighters:
			var theirs := marks._marks[body.id]
			var skull := _painted(image, Rect2i(theirs.kit()), Main.Ui.Look.PAPER)
			if theirs.holds != theirs.Holds.DOOM or skull < 100:
				_fail("P%d should have a white skull beside their stone as the bell rings (%d pixels)" % [body.id + 1, skull])
		for i: int in 20:
			marks.tick(STEP)
			board.tick(STEP)
		var plate := board.area()
		var word := _painted(await _picture(), Rect2i(plate), Main.Ui.Look.PAPER, 8)
		if board._words != "ONE HIT " + Main.Ui.Icon.SKULL or board._said < 1.0 or board._big < 1.5 or plate.size.y < 50.0 or word < 3000:
			_fail("The score should shout ONE HIT: \"%s\", %.2f times as big, on a plate of %s (%d pixels)" % [board._words, board._big, plate.size, word])
		if board._wide < board._length * board._big + board.PAD or board._fold < 0.95 or not marks.SCORE.encloses(plate):
			_fail("What the score shouts should fit on its plate, and all of it in the space signs leave it: %.0f, %s" % [board._wide, plate])
		if mark.zoom < usual * 1.4:
			_fail("The bell should make all markers bigger, not %.2f times as big" % (mark.zoom / usual))
		# The bell calls every lost sword home, and later somebody may throw theirs.
		var holder := bout.fighters[0]
		holder.sword.drop(holder.center())
		for since: float in [0.0, marks.TOLLS]:
			bout.elapsed = bout.sudden + since
			marks.tick(STEP)
			if mark.holds != mark.Holds.DOOM:
				_fail("P1 should keep the skull while their sword is gone, %.1f s after the bell too" % since)
		holder.sword.home()
		marks.tick(STEP)
		for i: int in 100:
			marks.tick(STEP)
			board.tick(STEP)
		if board._said or board._fold > 0.05 or board._big > 1.05 or board._wide > board._length or absf(mark.zoom - usual) > 0.02:
			_fail("A moment later the scores should be back and everything at its usual size: %.2f, %.2f" % [board._big, mark.zoom / usual])
		for body: Main.Fighter in bout.fighters:
			body.pos = bout.arena.view.affine_inverse() * [Vector2(640, 400), Vector2(648, 354), Vector2(606, 370), Vector2(682, 370)][body.id]
		for i: int in 40:
			marks.tick(STEP)
		await _picture()
		for body: Main.Fighter in bout.fighters:
			var room := marks._marks[body.id].box()
			if marks._marks[body.id].holds != mark.Holds.DOOM or room.size.x < room.size.y * 1.2:
				_fail("In a crowd, the skull should stay beside P%d's stone (%s)" % [body.id + 1, room.size])
		# A round that ends right away doesn't go on shouting.
		board.open_map()
		board.tick(STEP)
		bout.phase = Series.Phase.RESULT
		bout.round_winner = 0
		board.hear(&"result", 0)
		for i: int in 10:
			marks.tick(STEP)
			board.tick(STEP)
		if mark.holds != mark.Holds.NOTHING or board._said:
			_fail("Nobody should have a skull any more once the round is over, and the score shouldn't say anything about it")

# The bros of the sword game are taller than the robots. Their stones hang over all of that, and over the empty hand that
# goes up after a sword somebody has just knocked out of it.
func _over_their_heads() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	var victim := bout.fighters[0]
	var mark := marks._marks[0]
	# How far P1's stone is over the ground they stand on.
	var over := func() -> float:
		return victim.center().y + 16.0 - (bout.arena.view.affine_inverse() * mark.box().end).y
	for i: int in 30:
		marks.tick(1.0 / 60)
	if over.call() < 62.0:
		_fail("P1's stone should hang over the tallest bro there is, not %.0f px over the ground" % over.call())
	victim.sword.drop(victim.center())
	marks.hear(&"disarm", 1, 0, victim.center(), 0)
	for i: int in 6:
		marks.tick(1.0 / 60)
	if over.call() < 75.0 or mark.holds != mark.Holds.FISTS:
		_fail("P1's stone and fist should make way for the empty hand that goes up, not stay %.0f px over the ground" % over.call())
	for i: int in 60:
		marks.tick(1.0 / 60)
	if over.call() > 72.0:
		_fail("P1's stone should come down again with their hand, not stay %.0f px over the ground" % over.call())


# Where the screen ends over somebody's head, their stone hangs under their feet. It's never on them on its way to the other side,
# however slowly they come down from up there, and it doesn't go to and fro.
func _under_their_feet() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var body := bout.fighters[0]
	var mark := marks._marks[0]
	var in_arena := bout.arena.view.affine_inverse()
	for still: bool in [false, true]:
		marks.still = still
		for step: float in [0.5, 4.0]:
			body.pos = in_arena * Vector2(400, 200)
			for i: int in 30:
				marks.tick(1.0 / 60)
			var sides := [mark.low]
			var pops := 0
			for y: float in range(ceili(200 / step)) + range(ceili(200 / step), -1, -1):
				# Up over the edge and down again.
				body.pos = in_arena * Vector2(400, 200 - y * step)
				var fresh := mark.fresh
				marks.tick(1.0 / 60)
				pops += int(mark.fresh > fresh)
				if mark.low != sides[-1]:
					sides.append(mark.low)
				if mark.box().intersects(marks._figure(body)):
					_fail("P1's stone should never be on them, not even on its way to the other side (%.1f px a tick, feet at %.0f)" % [step, 200 - y * step])
					return
			if sides != [false, true, false] or pops != (0 if still else 2):
				_fail("P1's stone should go under their feet once and back once, not %s, %d pops (%.1f px a tick)" % [sides, pops, step])


# How many separate shots the row beside a stone crosses, going by their color. The count stops at the last
# shot's dark edge, because the scenery behind it can have the same color.
func _shots_in(image: Image, mark: Main.Ui.MatchHud.Marks.Mark) -> int:
	var tint: Color = Main.Ui.Look.CREW[mark.id][0].lerp(Main.Ui.Look.PAPER, mark.LIT)
	var count := 0
	var inside := false
	for x: int in range(int(mark.stone().x + mark._kit * mark.zoom), int(mark.kit().end.x - mark.EDGE * mark.zoom)):
		var pixel := image.get_pixel(x, int(mark.at.y))
		var hit := Vector3(pixel.r - tint.r, pixel.g - tint.g, pixel.b - tint.b).length() < 0.25
		count += int(hit and not inside)
		inside = hit
	return count


# In 3D, a head that a teammate can still catch keeps its owner's marker and their place on the score. A
# ring round that teammate fills with the leap. The skull shows who did it and goes, then it's back once the head
# is gone, or nobody is left for it.
func _loose_head(alone: bool) -> void:
	_fresh_3d()
	game.rules.mode = Series.Mode.LAST
	game.rules.hop_home = true
	# Its switch would push the marker about.
	game.rules.poison = false
	game.rules.still = true
	game.rules.spikes = false
	game.rules.dynamic_camera = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110)
	var bout := game.series
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var out := bout.fighters[1]
	var mate := bout.fighters[3]
	var knock_out := func(body: Main.Fighter) -> void:
		bout.fighters[0].power = 0
		bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[0], body.center(), Vector2.RIGHT))
		_ticks(1)
	knock_out.call(out)
	_ticks(80)
	if out.hp or not out.head:
		_fail("P2's head should come off when P1 knocks them out")
		return
	var mark := marks._marks[1]
	var over := bout.arena.on_screen(out.head.pos) - mark.at
	if mark.holds != Main.Ui.MatchHud.Marks.Marker.Holds.NOTHING or absf(over.x) > 60.0 or over.y < 0.0 or over.y > 90.0:
		_fail("P2's marker should go with their head, with nothing beside it (%s away)" % over)
	var image := await _picture()
	if _stone_shows(image, mark).x < 30:
		_fail("P2's marker should keep their color while their head is loose")
	var timer := _painted(image, Rect2i(board.area()), Main.Ui.Look.WARNING)
	if timer < 40:
		_fail("The score should ring P2 with the time their head has left (%d pixels)" % timer)
	var around := Rect2i(bout.arena.on_screen(mate.center()) - Vector2(50, 50), Vector2(100, 100))
	var ring: Array[int] = []
	for windup: float in [0.0, 1.0]:
		out.head.windup = windup
		marks.tick(0.0)
		ring.append(_painted(await _picture(), around, Main.Ui.Look.CREW[1][0]))
	if ring[1] < ring[0] + 200:
		_fail("The ring round P4 should fill as P2 winds up a leap (%d, then %d pixels)" % ring)
	if alone:
		knock_out.call(mate)
	else:
		out.head.left = 0.01
	_ticks(10)
	if mark.holds != Main.Ui.MatchHud.Marks.Marker.Holds.SKULL or mark.gone > 1.0:
		_fail("P2's skull should drop once nobody can catch their head (P4 out: %s)" % alone)
	timer = _painted(await _picture(), Rect2i(board.area()), Main.Ui.Look.WARNING)
	if timer:
		_fail("The score should show P2 as out once nobody can catch their head (P4 out: %s, %d pixels of the ring)" % [alone, timer])


# In 3D, the score's middle plate does the talking. The score lies over the arena, so it keeps to a small
# space there, signs hang below it and it fades for anyone behind it.
func _announcer(seats: int) -> void:
	_fresh_3d()
	game.rules.mode = Series.Mode.LAST
	game.rules.dynamic_camera = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in seats:
		_pad(id, JOY_BUTTON_A)
	_play()
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var heard: Array[String] = []
	for step: int in 110:
		_ticks(1)
		if not marks.SCORE.encloses(board.area()):
			_fail("With %d players, the score must stay in the space signs leave it (tick %d): %s" % [seats, step, board.area()])
			break
		if board._said == 0.0:
			continue
		if board._words not in heard:
			heard.append(board._words)
		if board._wide < board._length:
			_fail("\"%s\" must fit on its plate while it shows (tick %d)" % [board._words, step])
			break
	if heard.size() != 2 or not heard[0].ends_with("LAST MAN STANDING") or heard[1] != "GO!":
		_fail("With %d players, the plate should name the mode and then say GO!, not %s" % [seats, heard])
	var under := game.series.arena.view.affine_inverse()
	for y: float in [20.0, 60.0, 144.0]:
		if marks.SCORE.grow(marks.STONE).has_point(marks._perch(under * Vector2(640, y), marks.HEAD, marks._room)):
			_fail("A sign for something %d px down should hang below the score" % y)
	var climber := game.series.fighters[0]
	for behind: bool in [false, true, false]:
		for step: int in 15:
			for body: Main.Fighter in game.series.fighters:
				body.pos = under * Vector2(200 + 150 * body.id, 400)
				body.velocity = Vector2.ZERO
				body.ground = null # Or whatever they stood on last takes them back.
			climber.pos.y = (under * Vector2(0, 60 if behind else 400)).y
			climber.pos.x = (under * Vector2(640, 0)).x
			_ticks(1)
		if (board.modulate.a < 0.7) != behind:
			_fail("The score should fade for someone behind it, and only then: %.2f" % board.modulate.a)
	board.hear(&"overtime", 0)
	_ticks(10)
	if board._said < 1.0 or board._words != "NEXT POINT WINS":
		_fail("What decides a level map should be on the plate")
	# In a mode with a clock, the last five seconds belong to the clock.
	game.series.mode = Series.Mode.DESK
	game.series.elapsed = game.rules.seconds - 4.0
	board.tick(0.2)
	if board._said > 0.0 or board._idle < 1.0:
		_fail("The last seconds of a map must stay readable, whatever happens in them")
	game.series.mode = Series.Mode.LAST
	game.series.map = 2
	game.series.arena.start_lying()
	board.open_map()
	if board._words != "TILT WORLD" or board._world_shown():
		_fail("A canyon that has fallen over before the round starts should be named, not \"%s\", and it needs no ring" % board._words)


# In 3D, a world prize fills a ring on the score, and its name springs out of whoever took it: big letters behind the fight
# that light up one after the other, all before anything changes. The end of one gets a warning too.
func _warning() -> void:
	_fresh_3d()
	game.rules.pinata = false
	game.rules.heads_up = true
	game.rules.spikes = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110) # GO! has left the plate.
	var bout := game.series
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var taker := bout.fighters[0]
	var prize := bout.arena.special()
	prize.world = Main.Rules.World.FLIP
	prize.power = 0
	prize.shield = false
	prize.cooldown = 0.0
	taker.ground = null
	taker.pos = bout.arena.face(prize.pos) + Arena.Pickup.CONTACT_OFFSET
	_ticks(18)
	if bout.arena.world or not bout.coming or board._ring < 1.0 or herald.word != "FLIP":
		_fail("A world prize on its way should show its ring and its name before anything changes, not \"%s\"" % herald.word)
		return
	var early := board._share()
	var box := Rect2i(herald.box())
	var image := await _picture()
	var stone := _painted(image, box, Main.Ui.Look.CREW[0][0], 8)
	var lit := _painted(image, box, Main.Ui.Look.PAPER, 8)
	if stone < 1000:
		_fail("The stone of whoever took it should stand before the name (%d pixels)" % stone)
	var climber := bout.fighters[1]
	climber.pos = bout.arena.view.affine_inverse() * Vector2(box.get_center())
	climber.velocity = Vector2.ZERO
	climber.ground = null
	_ticks(1)
	image = await _picture()
	herald.visible = false
	var bare := await _picture()
	var hidden := _changed(image, bare, _around(climber.center(), Vector2(5, 8)))
	var shown := _changed(image, bare, box)
	if hidden or shown < 4000:
		_fail("The name should be big, but behind whoever is there (%d pixels, %d of them on P2)" % [shown, hidden])
	_ticks(24)
	var more := _painted(await _picture(), box, Main.Ui.Look.PAPER, 8) - lit
	if board._share() <= early or more < 900:
		_fail("The ring should fill and more letters light up until the world changes (%d pixels)" % more)
	_ticks(35)
	if bout.arena.world != Main.Rules.World.FLIP or board._share() < 0.9 or herald._gone < 0.0:
		_fail("Once the world has changed, its ring should be full and its name on the way out")
	_ticks(20)
	if herald.word:
		_fail("The name shouldn't stay for long once the world has changed")
	bout.arena.world_left = Series.HEADS_UP + 0.05
	_ticks(20)
	if not board._fading() or herald.word != "FLIP BACK":
		_fail("A world about to turn back should say so, not \"%s\"" % herald.word)
	_ticks(80)
	if bout.arena.world or board._fading() or board._ring > 0.0 or herald.word:
		_fail("The ring and the name should leave with their world")


# Whichever way the big letters go once the world has changed, they stay between the rock and everyone who fights. They hang
# where nobody is, clear of the score, and they're gone before turning rock gets to them. With motion off, nothing of them moves.
# What somebody has picked up hangs near them, just as clear of everyone, and waits there while they run on.
func _big_words() -> void:
	const WORDS := ["LOW GRAVITY", "HIGH GRAVITY", "FLIP", "TAILWIND", "HEAT HAZE", "SWING", "ROLL", "TILT"]
	const STEP := 1.0 / 60
	_open_air()
	var bout := game.series
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var eye: Vector3 = game.stage.camera.position
	var from := Vector2(640, 500)
	for still: bool in [false, true]:
		game.stage.overlay.still = still
		for effect: int in range(1, WORDS.size() + 1):
			bout.coming = effect as Rules.World
			bout.coming_in = Series.HEADS_UP
			herald.hear(&"omen", 1, from, effect)
			var says := herald.word
			var box := Rect2()
			var reach := Vector2(INF, -INF)
			var spots: Array[Transform3D] = []
			var moved := false
			var ticks := 0
			while herald.word and ticks < 180:
				if ticks == 60:
					bout.coming = Rules.World.NORMAL
					herald.hear(&"world", 1, from, effect)
				bout.coming_in = maxf(0.0, bout.coming_in - STEP)
				herald.tick(STEP, eye)
				if not ticks:
					box = herald.box()
				ticks += 1
				var now: Array[Transform3D] = []
				for part: MultiMeshInstance3D in herald._parts:
					for i: int in part.multimesh.visible_instance_count:
						var spot := part.multimesh.get_instance_transform(i)
						var room := spot * part.multimesh.mesh.get_aabb()
						reach = Vector2(minf(reach.x, room.position.z), maxf(reach.y, room.end.z))
						now.append(spot)
				moved = moved or (spots and now and now != spots)
				spots = now
			var after := ticks - 60
			var most := 26 if still else 15
			if says != WORDS[effect - 1] or after < 1 or after > most:
				_fail("%s should stay until the world has changed and %d ticks at most after that, not %d (\"%s\")" \
					% [WORDS[effect - 1], most, after, says])
			if reach.x < 0.3 or reach.y > 0.8:
				_fail("%s should hang between the rock and the fighters the whole time, not from %.2f to %.2f" % [says, reach.x, reach.y])
			if not box.has_area() or box.intersects(marks.SCORE) or not Rect2(Vector2.ZERO, Arena.SCREEN).encloses(box):
				_fail("%s should fit under the score: %s" % [says, box])
			if moved == still:
				_fail("%s should %s" % [says, "stay where it is with motion off" if still else "move"])
	for crowd: Vector2 in [Vector2(640, 360), Vector2(300, 220), Vector2(980, 540)]:
		for body: Main.Fighter in bout.fighters:
			body.pos = bout.arena.view.affine_inverse() * (crowd + Vector2(70 * body.id - 105, 0))
		for words: bool in [true, false]:
			herald.clear()
			if words:
				herald.hear(&"omen", 1, from, Rules.World.HEAVY)
			else:
				_picks_up(herald, 1)
			herald.tick(STEP, eye)
			var box := herald.box() if words else herald.gifts[0].box()
			for body: Main.Fighter in bout.fighters:
				if box.intersects(marks._figure(body)):
					_fail("With everyone at %s, %s shouldn't hang behind P%d: %s" % [crowd, "the word" if words else "P2's sign", body.id + 1, box])
		var sign := herald.gifts[0].box()
		if not sign.has_area() or sign.intersects(marks.SCORE) or sign.get_center().distance_to(crowd - Vector2(35, 0)) > 320.0:
			_fail("What P2 picks up at %s should hang near them and off the score: %s" % [crowd, sign])
		bout.fighters[1].pos += Vector2(90, 0)
		herald.tick(STEP, eye)
		if herald.gifts[0].box() != sign:
			_fail("What P2 has picked up should stay where it is while they run on")
	herald.clear()
	_picks_up(herald, 1)
	herald.tick(0.5, eye)
	game.stage.tick(0.0, true)
	herald.tick(0.0, game.stage.camera.position)
	var given := _painted(await _picture(), Rect2i(herald.gifts[0].box()), Main.Ui.Look.CREW[1][0], 8)
	if given < 700:
		_fail("What P2 has picked up should be in P2's color (%d pixels)" % given)
	# Nobody can run through rock, so in front of that is the best place there is.
	Stage.rock(bout.arena, Vector2(296, 440), Vector2(984, 640), Arena.Ground.DIRT)
	for body: Main.Fighter in bout.fighters:
		body.pos = Vector2(535 + 70 * body.id, 360)
	for words: bool in [false, true]:
		herald.clear()
		if words:
			herald.hear(&"omen", 1, from, Rules.World.HEAVY)
		else:
			_picks_up(herald, 1)
		herald.tick(STEP, eye)
		var box := herald.box() if words else herald.gifts[0].box()
		if herald._open(box) > 0.0:
			_fail("With rock under everyone, %s should hang in front of that, not at %s" % ["the word" if words else "P2's sign", box])
	herald.hear(&"omen", -1, Vector2.ZERO, Rules.World.TILT)
	if herald.word != "TILT":
		_fail("What nobody brought should be named as well, not \"%s\"" % herald.word)
	bout.phase = Series.Phase.RESULT
	for i: int in 26:
		herald.tick(STEP, eye)
	if herald.word:
		_fail("Once a round is decided, the big letters should go")


# Before a duel goes on, everything the two of them carry stands in a row beside their number with its name, on the screen and clear of
# the other one, and it goes as the fight begins. With more people it doesn't, because nobody could read that much in a second.
func _brought_along() -> void:
	const KITS := [["GIANT", "BOUNCE", "SPLIT"], ["HOOK"]]
	for many: int in [2, 3]:
		_fresh_3d(true)
		Main.Bindings.swords = true
		game.next_seed = 108
		_key(KEY_ENTER)
		_key(KEY_ENTER)
		for id: int in many:
			_pad(id, JOY_BUTTON_A)
		_play()
		_ticks(90)
		var bout := game.series
		var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
		var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
		for id: int in 2:
			for perk: String in KITS[id]:
				bout.perks.give(id, Series.Perks.NAMES.find(perk) as Series.Perks.Perk)
		for id: int in range(1, many):
			bout.fighters[id].hp = 0
		for i: int in 240:
			if bout.map == 2:
				break
			_ticks(1)
		_ticks(40)
		for id: int in 2:
			var signs := herald.gifts.filter(func(gift: Herald.Gift) -> bool: return gift.id == id)
			var says := signs.map(func(gift: Herald.Gift) -> String: return gift.words)
			if bout.phase != Series.Phase.READY or bout.fighters.size() != many or says != (KITS[id] if many == 2 else []):
				_fail("Before the second round, %d people should read %s beside P%d" % [bout.fighters.size(), says, id + 1])
			for sign: Herald.Gift in signs:
				var clear := not sign.box().intersects(marks._figure(bout.fighters[1 - id]))
				for other: Herald.Gift in herald.gifts:
					clear = clear and (other == sign or not other.box().intersects(sign.box()))
				if not clear or not Rect2(Vector2.ZERO, Arena.SCREEN).encloses(sign.box()):
					_fail("%s beside P%d should be on the screen and clear of everything else: %s" % [sign.words, id + 1, sign.box()])
		_ticks(60)
		if bout.phase != Series.Phase.PLAY or herald.gifts:
			_fail("Once the fight is on, nothing of that should be left")
	Main.Bindings.swords = false


# In 3D, arrows at two edges of the screen say which way the rock is about to turn, clear of the fight. They fill
# up from the tail. The sword game has none of that, nor the ledges that are on their way.
func _turn_ahead() -> void:
	_open_air()
	var bout := game.series
	var fight := Rect2i(120, 150, 1040, 466)
	# The two halves of each arrow for a turn to the right, tail first. The near face swings right along both edges,
	# and the rock rolls up the left side and down the right one.
	var arrows := {
		Rules.World.SWING: [[Rect2i(330, 66, 310, 68), Rect2i(640, 66, 310, 68)], [Rect2i(330, 640, 310, 68), Rect2i(640, 640, 310, 68)]],
		Rules.World.ROLL: [[Rect2i(10, 380, 80, 250), Rect2i(10, 130, 80, 250)], [Rect2i(1190, 130, 80, 250), Rect2i(1190, 380, 80, 250)]],
	}
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	for kind: int in arrows:
		bout.arena.other_side(kind)
		for way: int in [1, -1]:
			bout.arena.way = way
			bout.coming = kind
			bout.coming_in = Series.HEADS_UP * 0.5
			board.tick(0.2)
			if board._ring < 1.0 or board._way != way:
				_fail("The sign in the score should point the way a turn of kind %d goes (%d)" % [kind, way])
			var ahead := await _with_shot(null)
			for halves: Array in arrows[kind]:
				var ink: Array = halves.map(func(half: Rect2i) -> int: return _painted(ahead, half, Main.Ui.Look.NEON_CYAN, 6))
				if way < 0:
					ink.reverse()
				if ink[0] < ink[1] * 1.3:
					_fail("Half a second before a turn of kind %d, its arrows should be half full, tail first" % kind)
			if _painted(ahead, fight, Main.Ui.Look.NEON_CYAN, 6) > 60:
				_fail("The arrows for a turn of kind %d should stay clear of the fight" % kind)
	for swords: bool in [false, true]:
		if swords:
			_open_air(0, false, true)
			bout = game.series
			board = game.hud._match.board
		for kind: int in arrows:
			bout.arena.other_side(kind)
			bout.coming = Rules.World.NORMAL
			game.stage.tick(0.2, true)
			var before := await _picture()
			bout.coming = kind
			bout.coming_in = Series.HEADS_UP * 0.5
			game.stage.tick(0.2, true)
			board.tick(0.2)
			if (board._ring > 0.0) == swords:
				_fail("The score should have a ring for a turn of kind %d without swords only (swords: %s)" % [kind, swords])
			var ahead := await _picture()
			var ink := 0
			for halves: Array in arrows[kind]:
				for half: Rect2i in halves:
					ink += _changed(before, ahead, half)
			if (ink > 0) == swords or (game.stage.overlay._blueprint._shade > 0.0) == swords:
				_fail("Arrows and ledges should warn of a turn of kind %d without swords only (swords: %s, %d pixels)" % [kind, swords, ink])


# TILT falls onto its back like the canyon is about to. It gets flatter, its top edge gets narrower, because that goes away from the
# viewer, and more and more of the side it stands on comes into view. It has no sign. By the time it comes, all of its letters have
# been cut. With motion off, it only leans.
func _falls_over() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	for i: int in 240:
		herald.tick(1.0 / 60, game.stage.camera.position)
	var cut := herald._shapes.size()
	bout.coming = Rules.World.TILT
	for still: bool in [false, true]:
		game.stage.overlay.still = still
		bout.coming_in = Series.HEADS_UP
		herald.clear()
		herald.hear(&"omen", -1, Vector2.ZERO, Rules.World.TILT)
		for i: int in 20:
			herald.tick(1.0 / 60, game.stage.camera.position)
		# How tall its face is, how far its top edge and its foot go to either side, and how much shows below its foot.
		var talls: Array[float] = []
		var tops: Array[float] = []
		var feet: Array[float] = []
		var sides: Array[float] = []
		for left: float in [1.0, 0.75, 0.5, 0.25, 0.0]:
			bout.coming_in = Series.HEADS_UP * left
			herald.tick(1.0 / 60, game.stage.camera.position)
			var face := PackedVector2Array()
			var lowest := 0.0
			var many := 0
			for part: MultiMeshInstance3D in herald._parts:
				var shape := part.multimesh
				many += shape.visible_instance_count
				for k: int in shape.visible_instance_count:
					var form := part.global_transform * shape.get_instance_transform(k)
					for corner: Vector3 in shape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						var spot := game.stage.camera.unproject_position(form * corner)
						lowest = maxf(lowest, spot.y)
						# A letter's face is its nearest part.
						if corner.z > shape.mesh.get_aabb().end.z - 0.001:
							face.append(spot)
			if many != 4:
				_fail("TILT should be four letters and nothing else, not %d pieces" % many)
				return
			var top := INF
			var foot := -INF
			for spot: Vector2 in face:
				top = minf(top, spot.y)
				foot = maxf(foot, spot.y)
			var wide := Vector2.ZERO
			for spot: Vector2 in face:
				if spot.y < top + 1.5:
					wide.x = maxf(wide.x, absf(spot.x - herald._place.x))
				if spot.y > foot - 1.5:
					wide.y = maxf(wide.y, absf(spot.x - herald._place.x))
			talls.append(snappedf(foot - top, 0.1))
			tops.append(snappedf(wide.x, 0.1))
			feet.append(snappedf(wide.y, 0.1))
			sides.append(snappedf(lowest - foot, 0.1))
		if still:
			if talls[0] != talls[-1] or tops[0] != tops[-1] or sides[0] != sides[-1]:
				_fail("With motion off, TILT should only lean: %s, %s, %s" % [talls, tops, sides])
		else:
			for i: int in range(1, talls.size()):
				if talls[i] > talls[i - 1] or tops[i] > tops[i - 1]:
					_fail("TILT should fall all the time, away from the viewer: %s, %s" % [talls, tops])
			if talls[2] - talls[4] < (talls[0] - talls[2]) * 2.0 or talls[0] - talls[4] < 25.0:
				_fail("TILT should fall slowly at first and then faster and faster, like the rock: %s" % [talls])
			if sides[-1] < sides[0] + 5.0:
				_fail("More and more of the side TILT stands on should come into view: %s" % [sides])
			if absf(feet[0] - feet[-1]) > 2.0:
				_fail("TILT should fall over its foot, so that stays as wide as it is: %s" % [feet])
		if tops[-1] > feet[-1] * 0.97:
			_fail("The top edge of TILT should be further away than its foot (%.1f and %.1f)" % [tops[-1], feet[-1]])
	if herald._shapes.size() != cut:
		_fail("Every letter of TILT should have been cut before it comes, not %d of them on the way" % (herald._shapes.size() - cut))


# The part of the screen the big words take up right now.
func _taken(herald: Main.Ui.MatchHud.Herald) -> Rect2:
	var from := Vector2.INF
	var to := -Vector2.INF
	for part: MultiMeshInstance3D in herald._parts:
		for k: int in part.multimesh.visible_instance_count:
			var form := part.global_transform * part.multimesh.get_instance_transform(k)
			for corner: Vector3 in part.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var spot := game.stage.camera.unproject_position(form * corner)
				from = from.min(spot)
				to = to.max(spot)
	return Rect2(from, to - from)


# Somebody has got hold of the prize of the gun game.
func _picks_up(herald: Main.Ui.MatchHud.Herald, id: int) -> void:
	herald.give(id, herald.Icon.POWERS[1], Series.Powers.HEROES[1], Main.Ui.Look.PAPER)


# In the sword game the icon of what somebody has picked up and its name are in one row with the number over their head, with or
# without a fist there, and go along with it. There's no second number, and a second later they're gone.
func _beside_their_number() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var eye: Vector3 = game.stage.camera.position
	var body := bout.fighters[1]
	for perk: int in Series.Perks.NAMES.size():
		herald.hear(&"perk", 1, body.center(), perk)
		herald.tick(0.5, eye)
		var seen := func(what: String) -> int: return herald._shapes[what].multimesh.visible_instance_count if what in herald._shapes else 0
		if herald.gifts.size() != 1 or seen.call("S%d" % perk) != 1 or seen.call(Series.Perks.NAMES[perk][0]) < 1 or seen.call("P2"):
			_fail("Whoever picks up %s should see its icon and its name, and not their number once more" % Series.Perks.NAMES[perk])
	game.stage.tick(0.0, true)
	herald.tick(0.0, game.stage.camera.position)
	if _painted(await _picture(), Rect2i(herald.gifts[0].box()), Main.Ui.Look.CREW[1][0], 8) < 30:
		_fail("The icon of what P2 has picked up should have a rim in P2's color")
	for armed: bool in [true, false]:
		if not armed:
			body.sword.fly(Vector2(640, 100), Vector2.RIGHT)
		for x: float in [500.0, 1262.0]:
			body.pos = bout.arena.view.affine_inverse() * Vector2(x, 420)
			marks.tick(1.0)
			herald.clear()
			herald.hear(&"perk", 1, body.center(), Series.Perks.Perk.GIANT)
			var ticks := 0
			while herald.gifts and ticks < 90:
				body.pos.x -= 2.0
				marks.tick(1.0 / 60)
				herald.tick(1.0 / 60, eye)
				ticks += 1
				if ticks != 20:
					continue
				var tag := marks._marks[1].box()
				var sign := herald.gifts[0].box()
				var gap := (tag.get_center() - sign.get_center()).abs() - (tag.size + sign.size) * 0.5
				if tag.intersects(sign) or maxf(gap.x, gap.y) > 8.0 or sign.end.x > 1280.0:
					_fail("What P2 picks up should be right beside their number at %s: %s" % [tag, sign])
				var spots := ["S%d" % Series.Perks.Perk.GIANT, "G"].map(
						func(what: String) -> float: return herald._shapes[what].multimesh.get_instance_transform(0).origin.x)
				if (spots[1] > spots[0]) != (sign.get_center().x > tag.get_center().x):
					_fail("The icon should be nearer to P2's number than its name, on both sides of it: %s" % [spots])
			if ticks < 40 or ticks > 75:
				_fail("What P2 has picked up should be gone after about a second and not after %d ticks" % ticks)
	Main.Bindings.swords = false


# In the sword game the word about the map comes up at the bottom edge, where people rarely are, in the middle below the crowd. If
# somebody runs in front of it, it makes way and then stays there. With motion off, it does that at once.
func _makes_way() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var under := bout.arena.view.affine_inverse()
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	var runs := bout.fighters[1]
	for still: bool in [false, true]:
		game.stage.overlay.still = still
		for kind: int in [Rules.World.SWING, Rules.World.ROLL, Rules.World.TILT]:
			for body: Main.Fighter in bout.fighters:
				body.pos = under * Vector2(250 + 260 * body.id, 300)
				body.velocity = Vector2.ZERO
			bout.coming = kind
			bout.coming_in = Series.HEADS_UP
			herald.clear()
			herald.hear(&"omen", -1, Vector2.ZERO, kind)
			var stands: Array[Rect2] = []
			for i: int in 40:
				if i == 20:
					runs.pos = under * Vector2(560, 700)
				bout.coming_in -= 1.0 / 60
				herald.tick(1.0 / 60, game.stage.camera.position)
				if i in [0, 18, 20, 32, 39]:
					stands.append(_taken(herald))
				if i == 18 and absf(herald._place.x - 640.0) > 1.0:
					_fail("With everyone in the middle, %s should be there too, not at %s (%s)" % [herald.word, herald._place, herald._others()])
			var says := herald.word
			var figure: Rect2 = game.hud._match.marks._figure(runs)
			var comes: Rect2 = stands.pop_front()
			if absf(comes.size.x - stands[0].size.x) > 40.0 or (comes.position.y < stands[0].position.y + 60.0) != still:
				_fail("%s should %s: %s, then %s" % [says, "be there at once" if still else "come from below in its full size", comes, stands[0]])
			# The sign is the tallest part of it, and it gets a little taller while it turns.
			if stands[0].position.y < 525.0 or stands[0].end.y > 720.0:
				_fail("With nobody there, %s should be at the bottom edge: %s" % [says, stands[0]])
			if stands[2].intersects(figure) or stands[3].intersects(figure):
				_fail("%s should make way for P2 within 0.2 s: %s, and they're at %s" % [says, stands[2], figure])
			var goes := stands[1].get_center().distance_to(stands[2].get_center())
			if (goes < 30.0) != still:
				_fail("%s should %s when it makes way (%.0f px after a tick)" % [says, "be there at once" if still else "glide", goes])
			if absf(stands[3].get_center().x - stands[2].get_center().x) > 30.0:
				_fail("Once it has made way, %s should stay there: %s and %s" % [says, stands[2], stands[3]])


# SWING turns like a door and ROLL tips over, the way the rock is about to, there and back. An arrow is at the end the rock goes
# to, and the lights run there. And that has to be the way the rock then goes. All of it is at the bottom edge, out of the fight, and
# the score stays where it is until the rock turns.
func _which_way() -> void:
	_fresh_3d()
	game.rules.swords = true
	Main.Bindings.swords = true
	game.rules.tilt = Rules.Tilt.NEVER
	game.rules.dynamic_camera = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(90)
	var bout := game.series
	var arena := bout.arena
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var herald: Main.Ui.MatchHud.Herald = game.hud._match.herald
	for kind: int in [Rules.World.SWING, Rules.World.ROLL]:
		arena.other_side(kind)
		arena._stir = kind
		arena._stir_in = 0.0
		for back: bool in [false, true]:
			var trip := "%s%s" % [Herald.words_for(kind), " BACK" if back else ""]
			if back:
				arena.world_left = Series.HEADS_UP + 0.05
			for i: int in 30:
				if herald.word:
					break
				_ticks(1)
			_ticks(20)
			var way := herald._way
			if herald.word != trip or absi(way) != 1:
				_fail("%s should be on its way with an arrow that says where to, not \"%s\" (%d)" % [trip, herald.word, way])
				break
			if herald.box().end.y < 650.0 or board.away:
				_fail("%s should be at the bottom edge, and the score where it was: %s" % [trip, herald.box()])
			var sign: Herald.Cut = herald._cuts[-1 if way > 0 else 0]
			var letters := herald._cuts.filter(func(cut: Herald.Cut) -> bool: return cut.letter)
			if sign.what != Herald.Icon.world(kind, way):
				_fail("The arrow should be at the end of %s it points to (%d)" % [trip, way])
				break
			if letters[0 if way > 0 else -1].lit < 0.0 or letters[-1 if way > 0 else 0].lit >= 0.0:
				_fail("The letters of %s should light up the way it goes (%d)" % [trip, way])
			var spots: Array[Transform3D] = []
			for i: int in 2:
				_ticks(10 if not i else 15)
				spots.append(herald._shapes[sign.what].multimesh.get_instance_transform(0))
			# The letters at the two ends of the word. The end that turns away from the viewer gets narrow, and the one that tips over
			# gets lower.
			var ends: Array[Transform3D] = []
			for letter: String in [trip[0], trip[-1]]:
				var shape := herald._shapes[letter].multimesh
				ends.append(shape.get_instance_transform(shape.visible_instance_count - 1))
			if way < 0:
				ends.reverse()
			var wide := ends.map(func(form: Transform3D) -> float: return form.basis.x.length() / form.basis.y.length())
			if (wide[1] > wide[0] * 0.8) if kind == Rules.World.SWING else (ends[1].origin.y > ends[0].origin.y - 0.15):
				_fail("%s should move like the rock will (%d, %s, %s)" % [trip, way, wide, ends])
			if spots[1].basis.y.length() < ends[1].basis.y.length() * 1.3:
				_fail("The arrow beside %s should be a good deal taller than the letters, so that nobody has to look for it" % trip)
			if kind == Rules.World.SWING and spots[1].basis.x.length() < spots[0].basis.x.length() * 0.98:
				_fail("The arrow beside %s should stay as big as it is while the word turns away" % trip)
			var tips := spots[0].basis.x.angle_to(spots[1].basis.x) * signf(spots[0].basis.x.cross(spots[1].basis.x).z)
			if kind == Rules.World.ROLL and tips * way > -0.3:
				_fail("The arrow beside %s should go round like the rock will (%d, %.2f)" % [trip, way, tips])
			var low := 0.0
			for i: int in 30:
				if arena.turn:
					break
				low = maxf(low, _taken(herald).end.y)
				_ticks(1)
			# Only the gun game has a way back, and there the word is further up.
			if low > 720.0 and not back:
				_fail("All of %s should be on the screen until the rock turns, not %.1f px below it" % [trip, low - 720.0])
			if not arena.turn or arena.turn.way != way:
				_fail("After %s, the rock should turn the way the arrow says (%d)" % [trip, way])
				break
			for i: int in 90:
				if not arena.turn:
					break
				_ticks(1)
			_ticks(12)
			if herald.word or board.away:
				_fail("Once the rock has turned, %s should be gone and the score back" % trip)
	Main.Bindings.swords = false


# In 3D, a Swing shows both sides of the map while it turns and only the one in play before and after,
# there and back. The far side is ready before anything turns.
func _turning_rock() -> void:
	_fresh_3d()
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
	var arena := bout.arena
	var world := game.stage.world
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	arena.other_side()
	_ticks(60)
	for piece: Variant in world._far._pieces:
		if piece.stale:
			_fail("The far side's rock should be ready long before it turns up")
			break
	if world._block._made < world.Block.COLUMNS:
		_fail("So should the block that both sides are carved from")
	var canyon: Transform3D = game.stage.land.transform
	# There and back, then the same again for a player who wants the scenery still.
	for way: int in 4:
		var back := way % 2 == 1
		var still := way > 1
		var trip := ("back" if back else "there") + (" with the scenery still" if still else "")
		game.rules.still = still
		if not still:
			# Everyone has had a second of warning, and that's when it comes up.
			world._block.up = 1.0
		if back:
			arena.world_left = 0.001
		else:
			bout._change_world(Main.Rules.World.SWING, bout.fighters[0])
		_ticks(1)
		if not arena.turn or not world._near.holds(arena.ground) or not world._far.holds(arena.far.ground):
			_fail("On the first tick of the way %s, the rock should know which side is which" % trip)
			return
		_ticks(20)
		if not world._near.visible or not world._far.visible:
			_fail("Both sides should show halfway %s" % trip)
		if world._near.transform.is_equal_approx(Transform3D.IDENTITY) != still or world.close == still:
			_fail("Only scenery that may move should be turning halfway %s" % trip)
		if still and world._near.ends.y != world._far.ends.x and world._near.ends.x != world._far.ends.y:
			_fail("One side should start where the other stops halfway %s" % trip)
		if (world._block.up > 0.0) == still:
			_fail("The block should be up halfway %s only if scenery may move" % trip)
		if world._whirl.visible == still or world.whip.is_zero_approx() != still:
			_fail("Rock should fly and the canyon rush past halfway %s only if scenery may move" % trip)
		# Some of them hang right where it was.
		if board.position.y + board.area().size.y * 0.5 > 0.0:
			_fail("The score should be out of the picture halfway %s" % trip)
		if not still:
			# Hiding what lies behind the block mustn't change anything between its corners.
			world._whirl.visible = false
			var whole := await _picture()
			game.stage.sky.visible = false
			game.stage.land.visible = false
			var gaps := _changed(whole, await _picture(), Rect2i(240, 180, 800, 520))
			game.stage.sky.visible = true
			game.stage.land.visible = true
			if gaps:
				_fail("Halfway %s the rock should be one solid block, but the canyon shows through it (%d pixels)" % [trip, gaps])
		_ticks(25)
		if arena.turn or world._far.visible or not world._near.visible or world._near.transform != Transform3D.IDENTITY or world.close or world.hush < 1.0:
			_fail("After the way %s, only the side in play should show, back in its place" % trip)
		if world._whirl.visible or not game.stage.land.transform.is_equal_approx(canyon):
			_fail("After the way %s, the canyon should stand where it did, with no rock in the air" % trip)
		_ticks(30)
		if world._block.up > 0.0:
			_fail("The block should be gone soon after the way %s" % trip)
		if board.away or board.position.y < board.TOP.y:
			_fail("The score should be back soon after the way %s" % trip)


# In 3D, every shot is white-hot and shows over everyone but whoever fired it. The marks where one will land never
# are, and none of their lines cross a fighter or the shots counted over their heads.
func _shots_in_flight() -> void:
	_open_air()
	var bout := game.series
	var arena := bout.arena
	var target := bout.fighters[0].center()
	var body_box := _around(target, Vector2(16, 16))
	var kit := Rect2i(game.hud._match.marks._marks[0].kit())
	var empty := await _with_shot(null)
	# A plain shot right in front of P1, one of Late Fee's on its way to them and one of Skip Ad's about to jump to them.
	var round_ := Series.Cast.Pulse.new(bout.fighters[1], target + Vector2(60, 0), Vector2.LEFT, 0.0, 0)
	round_.advance(60.0 / 838.0, arena)
	var over := await _with_shot(round_)
	var white := _painted(over, body_box, Color.WHITE) - _painted(empty, body_box, Color.WHITE)
	if white < 25:
		_fail("A shot should burn white in front of a fighter (%d pixels)" % white)
	# The same one lies behind them if it's their own.
	var own := Series.Cast.Pulse.new(bout.fighters[0], target + Vector2(60, 0), Vector2.LEFT, 0.0, 0)
	own.advance(60.0 / 838.0, arena)
	var under := _painted(await _with_shot(own), body_box, Color.WHITE) - _painted(empty, body_box, Color.WHITE)
	if under * 2 > white:
		_fail("Nobody should vanish in their own shot (%d white pixels, and %d in somebody else's)" % [under, white])
	game.stage.actors.visible = false # Their clothes never hang quite still, so no two pictures would match.
	empty = await _with_shot(null)
	for one: Array in [["Late Fee", 16, 270.0, 0.2, 71.0], ["Skip Ad", 12, 168.0, 0.16, 36.0]]:
		var shot := Series.Cast.Pulse.new(bout.fighters[1], target + Vector2(one[2], 0), Vector2.LEFT, 0.0, one[1])
		shot.advance(one[3], arena)
		var image := await _with_shot(shot)
		# A tint is fine there.
		var on_body := _changed(empty, image, body_box, 0.35)
		var on_kit := _changed(empty, image, kit, 0.35)
		var mark := _around(target - Vector2(one[4], 0), Vector2(8, 16))
		var beside := _changed(empty, image, mark)
		if on_body or on_kit or beside < 25:
			_fail("%s's mark should show round a fighter, but not on them or their shots (%d, then %d and %d pixels)" % [one[0], beside, on_body, on_kit])
		white = _painted(image, _around(shot.pos, Vector2(24, 24)), Color.WHITE)
		var white_mark := _painted(image, mark, Color.WHITE) - _painted(empty, mark, Color.WHITE)
		if white < 25 or white_mark > 0:
			_fail("%s's shot should burn white, but not its mark (%d and %d pixels)" % [one[0], white, white_mark])
		if one[0] == "Late Fee":
			shot.advance(0.57, arena)
			white = _painted(await _with_shot(shot), mark, Color.WHITE)
			if white < 25:
				_fail("%s should burn white all round once it goes off (%d pixels)" % [one[0], white])
	var edge := Series.Cast.Pulse.new(bout.fighters[1], Vector2(30, 250), Vector2.LEFT, 0.0, 0)
	edge.advance(28.0 / 838.0, arena)
	var image := await _with_shot(edge)
	for x: float in [2.0, arena.width + 2.0]:
		if _painted(image, _around(Vector2(x, 250), Vector2(24, 24)), Color.WHITE) < 10:
			_fail("A shot crossing the edge should show at x=%d too" % x)
	# On the very tick it's fired, a shot is white behind it and not ahead, so it's plain which way it's going.
	var start := Vector2(640, 250)
	image = await _with_shot(Series.Cast.Pulse.new(bout.fighters[1], start, Vector2.LEFT, 0.0, 0))
	var ends: Array[int] = []
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		var end := _around(start + way * 27, Vector2(8, 8))
		ends.append(_painted(image, end, Color.WHITE, 60) - _painted(empty, end, Color.WHITE, 60))
	if ends[0] < 25 or ends[1] * 3 > ends[0]:
		_fail("A shot should have a white trail behind it from the start, and none ahead (%d and %d pixels)" % ends)
	# One that was sent back doesn't burn while someone holds it, only as soon as it's off.
	var ball := Series.Rally.new(bout.fighters[1], bout.fighters[0], 1)
	var burnt: Array[int] = []
	for wait: float in [0.0, 1.0]:
		ball.advance(wait, arena)
		burnt.append(_painted(await _with_shot(ball), _around(ball.pos, Vector2(16, 16)), Color.WHITE, 8))
	if burnt[0] > 0 or burnt[1] < 150:
		_fail("A shot that was sent back should be white only once it flies (%d, then %d pixels)" % burnt)
	# A gun that's thrown is the one its owner had in hand.
	var guns: Array[Image] = []
	var power := bout.fighters[1].power
	for hero: int in [1, 4]:
		bout.fighters[1].power = hero
		var gun := Series.Cast.Pulse.new(bout.fighters[1], start, Vector2.LEFT, 0.0, 0)
		gun.empty_gun = true
		guns.append(await _with_shot(gun))
	bout.fighters[1].power = power
	var other := _changed(guns[0], guns[1], _around(start, Vector2(20, 20)), 0.2)
	if other < 60:
		_fail("Two heroes' empty guns shouldn't look alike (%d pixels differ)" % other)


# The ring that closes in on whoever comes back opens where a shot flies through it, and nowhere else.
func _ring_opens() -> void:
	_open_air()
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = false
	marks.queue_redraw()
	var body := game.series.fighters[0]
	body.entry = Main.Fighter.ENTRY_TIME * 0.5
	var tint: Color = Main.Ui.Look.CREW[0][0]
	var bare := await _with_shot(null)
	var row := int(body.center().y)
	var ends: Array[int] = [int(body.center().x), int(body.center().x)]
	for x: int in range(0, 2 * ends[0]):
		if bare.get_pixel(x, row).is_equal_approx(tint):
			ends = [mini(ends[0], x), maxi(ends[1], x)]
	# What's left of the colour there is the shot's own rim.
	var shot := Series.Cast.Pulse.new(body, Vector2(ends[0], row), Vector2.LEFT, 0.0, 0)
	marks.queue_redraw()
	var crossed := await _with_shot(shot)
	var left := [bare, crossed].map(func(image: Image) -> int: return _painted(image, _around(shot.pos, Vector2(8, 8)), tint))
	var right := [bare, crossed].map(func(image: Image) -> int: return _painted(image, _around(Vector2(ends[1], row), Vector2(8, 8)), tint))
	if ends[1] - ends[0] < 60 or left[0] < 30 or left[1] > 8 or right[0] < 30 or right[1] != right[0]:
		_fail("A ring should open for a shot, and only there (%s wide, %s pixels on its side, %s on the other)" % [ends[1] - ends[0], left, right])


# The switch between the next map's guns shows whose it is right away. It hangs beside the score on that player's side, where
# the others' markers make way for it, leaves while the world turns, and comes to the middle once the round is over. The comet
# to it passes behind everyone.
func _switch_aside() -> void:
	_open_air()
	var bout := game.series
	var hud: Main.Ui.MatchHud = game.hud._match
	var bodies: Array[Rect2] = [Rect2(20, -5, 10, 10), Rect2(40, 5, 10, 10), Rect2(70, -5, 20, 10)]
	var left := Main.Ui.MatchHud.Choice.Switch.open_ways(Vector2.ZERO, Vector2(100, 0), 0.0, 0.8, bodies)
	if left != [Vector2(0.0, 0.2), Vector2(0.3, 0.7)]:
		_fail("The comet should show between those it passes, not on them %s" % [left])
	for holder: int in [0, 1]:
		bout.phase = Series.Phase.PLAY
		bout.remote = Series.Remote.new(1, 3)
		bout.remote.holder = holder
		for i: int in 10:
			hud.refresh(1.0 / 60, bout, false, false)
		var area := hud.choice.area()
		var side := signf(area.get_center().x - 640.0)
		if side != [-1.0, 1.0][holder] or area.intersects(hud.marks.SCORE) or not Rect2(0, 0, 1280, 720).encloses(area):
			_fail("P%d's switch should hang on their side of the score %s" % [holder + 1, area])
		var home := Rect2i(area.get_center() - Vector2(17, 12), Vector2(24, 24))
		var picture := await _picture()
		var tint := _painted(picture, home, Main.Ui.Look.CREW[holder][0])
		if tint < 80 or tint > 480:
			_fail("P%d's number should be on the switch while the comet is still on its way (%d pixels)" % [holder + 1, tint])
		var other := bout.fighters[holder + 2]
		other.pos = Vector2(area.get_center().x, area.end.y + 30)
		other.velocity = Vector2.ZERO
		other.ground = null
		hud.refresh(1.0 / 60, bout, false, true)
		if hud.marks._marks[other.id].box().intersects(area):
			_fail("A marker shouldn't go behind the switch %s" % hud.marks._marks[other.id].box())
		bout.arena.turn = Arena.Turn.new()
		for i: int in 15:
			hud.refresh(1.0 / 60, bout, false, false)
		var gone := hud.choice.area()
		bout.arena.turn = null
		for i: int in 15:
			hud.refresh(1.0 / 60, bout, false, false)
		if gone.end.y > 0.0 or not hud.choice.area().is_equal_approx(area):
			_fail("The switch should be out of the picture while the world turns, then back %s %s" % [gone, hud.choice.area()])
		bout.phase = Series.Phase.RESULT
		hud.refresh(1.0 / 60, bout, false, true)
		var large := hud.choice.area()
		if absf(large.get_center().x - 640.0) > 1.0 or large.size.x < area.size.x * 1.5 or large.intersects(hud.board.area()):
			_fail("After the round the switch should be large, below the score %s" % large)


# In 3D, a blow shows in the colours of those it's about, never in white like a shot, and so does a shield.
func _blows() -> void:
	_open_air()
	var bout := game.series
	var blows := game.stage.blows
	game.stage.actors.visible = false
	game.stage.gore.visible = false
	var pass_time := func(ticks: int) -> void:
		for i: int in ticks:
			blows.tick(1.0 / 60, game.stage.camera.position)
	var body := bout.fighters[1]
	body.impact = Vector2.UP
	for middle: Vector2 in [Vector2(380, 560), Vector2(3, 560)]:
		body.pos += middle - body.center()
		var empty := await _with_shot(null)
		var places := [_around(middle, Vector2(90, 80))]
		if middle.x < 90:
			places.append(_around(middle + Vector2(bout.arena.width, 0), Vector2(90, 80)))
		for blow: Array in [[&"ko", 0, 1], [&"hit", 0, 1], [&"absorb", 1, 0]]:
			bout.event.emit(blow[0], blow[1], blow[2], middle, 1)
			pass_time.call(3)
			var image := await _picture()
			for place: Rect2i in places:
				var shown := _changed(empty, image, place)
				var white := _painted(image, place, Color.WHITE) - _painted(empty, place, Color.WHITE)
				if shown < 400 / places.size() or white > 0:
					_fail("A %s at %s should show, but not in white (%d and %d pixels)" % [blow[0], middle, shown, white])
			pass_time.call(40)
			game.stage.overlay.time += 1.0
	# Nobody is knocked through the floor.
	var middle := Vector2(380, 560)
	body.pos += middle - body.center()
	body.impact = Vector2.DOWN
	var before := await _with_shot(null)
	bout.event.emit(&"ko", 0, 1, middle, 1)
	pass_time.call(3)
	var stomped := await _picture()
	var above := _changed(before, stomped, _around(middle - Vector2(0, 40), Vector2(90, 36)))
	var below := _changed(before, stomped, _around(middle + Vector2(0, 50), Vector2(90, 36)))
	if above < 400 or below:
		_fail("Rays should stand up from someone who was hit from above (%d pixels, %d below them)" % [above, below])
	pass_time.call(40)
	# What catches a shot stays round whoever dashed into it.
	bout.event.emit(&"absorb", 1, 0, middle, 1)
	body.pos.x += 220
	pass_time.call(3)
	var after := await _picture()
	var near := _changed(before, after, _around(body.center(), Vector2(90, 80)))
	var left := _changed(before, after, _around(middle, Vector2(90, 80)))
	if near < 400 or left * 2 > near:
		_fail("The ring of a block should go along with the fighter (%d pixels there, %d left behind)" % [near, left])
	pass_time.call(40)
	var bare := await _with_shot(null)
	for shielded: bool in [true, false]:
		body.shielded = shielded
		pass_time.call(12)
		var image := await _picture()
		var shown := _changed(bare, image, _around(body.center(), Vector2(44, 44)))
		var covered := _changed(bare, image, _around(body.center(), Vector2(14, 14)))
		if (shown > 200) != shielded or covered:
			_fail("A shield should show round a fighter only while they have it (%s: %d pixels, %d on them)" % [shielded, shown, covered])
	# A dash leaves a wake behind it, whichever way it goes, and it's still there for a moment when it's over.
	for way: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2(1, 1).normalized()]:
		body.pos = middle
		bare = await _with_shot(null)
		body.dash = Main.Fighter.DASH_WINDOW
		body.dash_way = way
		for i: int in 6:
			body.pos += way * 15
			pass_time.call(1)
		var seen: Array[int] = []
		for rest: float in [0.05, 0.0, 0.0]:
			body.dash = rest
			pass_time.call(0 if rest else 2 if seen.size() < 3 else 20)
			var image := await _picture()
			for off: float in [60.0, -46.0]:
				seen.append(_changed(bare, image, _around(body.center() + way * off, Vector2(20, 20))))
		if seen[1] < 250 or seen[3] < 100 or seen[0] + seen[2] + seen[4] + seen[5] > 0:
			_fail("A dash to %s should leave a wake behind it for a moment and nothing ahead of it: %s" % [way, seen])
	# Whoever lands from a dive breaks the floor around them. It burns at first, but only right where they are.
	body.pos = middle
	bare = await _with_shot(null)
	var white := func(image: Image, half: Vector2) -> int:
		return _painted(image, _around(middle, half), Color.WHITE, 3) - _painted(bare, _around(middle, half), Color.WHITE, 3)
	body.knee = Main.Fighter.KNEE_TIME
	bout.event.emit(&"thud", 1, -1, middle, 0)
	var landed := await _with_shot(null)
	var broken := _changed(bare, landed, _around(middle, Vector2(60, 40)))
	var burning: int = white.call(landed, Vector2(30, 26))
	var beside: int = white.call(landed, Vector2(120, 60)) - burning
	body.knee -= 0.1
	var later: int = white.call(await _with_shot(null), Vector2(120, 60))
	if broken < 900 or burning < 150 or beside > 0 or later > 0:
		_fail("A landing should break the floor and burn for a moment (%d pixels, %d white, %d beside that, %d later)" % [
				broken, burning, beside, later])
	# Whoever comes up through the floor throws most of it ahead of them. A hand throws it to both sides, and so does
	# someone who breathes again with their rays.
	body.velocity = Vector2(800, -600)
	for blow: StringName in [&"hand", &"rise", &"bite"]:
		pass_time.call(60)
		bare = await _with_shot(null)
		bout.event.emit(blow, 1, 0, middle, 0)
		pass_time.call(7)
		var image := await _with_shot(null)
		var ahead := _changed(bare, image, _around(middle + Vector2(56, -24), Vector2(36, 40)))
		var behind := _changed(bare, image, _around(middle + Vector2(-56, -24), Vector2(36, 40)))
		var glare: int = white.call(image, Vector2(120, 80))
		if ahead < 200 or (behind > ahead * 0.6) != (blow != &"rise") or glare > 0:
			_fail("A %s should throw something ahead of it, but nothing white (%d pixels, %d behind, %d white)" % [blow, ahead, behind, glare])
	# For as long as a hand is up, the floor stands open on both sides of it.
	pass_time.call(60)
	bare = await _with_shot(null)
	body.hp = 0
	body.grave = Grave.new(middle, Vector2.UP, 1)
	for out: float in [0.0, 0.3]:
		body.grave.out = out
		pass_time.call(1)
		var image := await _picture()
		for side: int in [-1, 1]:
			var open := _changed(bare, image, _around(middle + Vector2(side * 24, 8), Vector2(12, 14)))
			if (open > 100) != (out > 0.0):
				_fail("The floor should open once the hand is up, on either side of it (%d pixels after %.1f s)" % [open, out])


# In 3D, a ribbon hangs behind a loose head for as long as it's in the air, so everyone sees whose it is and where it's
# going, and in a leap it burns like a shot. Whatever happens to it shows as well, but only where a leap hits someone in
# white, since nothing else of it hurts.
func _ribbon_and_confetti() -> void:
	_open_air()
	var bout := game.series
	var blows := game.stage.blows
	game.stage.traces.visible = false
	game.stage.actors.visible = false
	game.stage.gore.visible = false
	var owner := bout.fighters[1]
	owner.hp = 0
	owner.head = Series.Head.new(Vector2(300, 560), Vector2.RIGHT, 1.0, bout.arena)
	var head := owner.head
	var fly := func(ticks: int, step := Vector2.ZERO) -> void:
		for i: int in ticks:
			head.pos += step
			blows.tick(1.0 / 60, game.stage.camera.position)
	var bare := await _with_shot(null)
	fly.call(10, Vector2(9, 0))
	var image := await _picture()
	var behind := _changed(bare, image, _around(head.pos - Vector2(36, 0), Vector2(24, 12)))
	var ahead := _changed(bare, image, _around(head.pos + Vector2(30, 0), Vector2(24, 24)))
	if behind < 250 or ahead:
		_fail("A flying head should pull a ribbon behind it (%d pixels, %d ahead of it)" % [behind, ahead])
	# It doesn't reach from one end of a door to the other.
	fly.call(1, Vector2(400, 0))
	fly.call(3, Vector2(9, 0))
	var between := _changed(bare, await _picture(), _around(head.pos - Vector2(220, 0), Vector2(160, 20)))
	head.grounded = true
	fly.call(14)
	var left := _changed(bare, await _picture(), _around(head.pos - Vector2(220, 0), Vector2(320, 40)))
	if between or left:
		_fail("No ribbon should hang between two doors, or behind a head that has landed (%d and %d pixels)" % [between, left])
	# In a leap it bowls over whoever it hits, so it burns, and most of all in front.
	head.grounded = false
	head.velocity = Vector2(600, 0)
	for leap: bool in [true, false]:
		head.leaping = leap
		head.tumbling = not leap
		for i: int in 6:
			head.pos += Vector2(10, 0)
			game.stage.tick(0.0, true)
		var white := _painted(await _picture(), _around(head.pos + Vector2(26, 0), Vector2(12, 12)), Color.WHITE)
		if (white > 80) != leap:
			_fail("A head should burn in a leap, and only then (%d pixels %s one)" % [white, "in" if leap else "outside"])
	head.leaping = false
	head.grounded = true
	owner.hp = 1
	var rival := bout.fighters[0]
	var mate := bout.fighters[3]
	rival.impact = Vector2.RIGHT
	for middle: Vector2 in [Vector2(380, 560), Vector2(3, 560)]:
		rival.pos += middle + Vector2(24, 0) - rival.center()
		mate.pos += middle + Vector2(14, 0) - mate.center()
		owner.pos += middle - Vector2(14, 0) - owner.center()
		game.stage.overlay.time += 1.0
		bare = await _with_shot(null)
		var places := [_around(middle, Vector2(90, 80))]
		if middle.x < 90:
			places.append(_around(middle + Vector2(bout.arena.width, 0), Vector2(90, 80)))
		for news: Array in [[&"punt", 0, 1], [&"butt", 1, 0], [&"fizzle", 1, -1], [&"rescue", 3, 1]]:
			var home: bool = news[0] == &"rescue"
			if home:
				# Whoever comes back gets a new body, and only after the event.
				bout.fighters[1] = Main.Fighter.new(owner.id, owner.side, middle, bout.arena)
				bout.fighters[1].hp = 0
			bout.event.emit(news[0], news[1], news[2], middle, 1)
			bout.fighters[1] = owner
			fly.call(6 if home else 5)
			var halves: Array[Rect2i] = []
			if home:
				for side: float in [-1.0, 1.0]:
					halves.append(_around(bout.arena.wrap_point(middle + Vector2(22 * side, -14)), Vector2(10, 10)))
				# The two halves of a heart have just met, white-hot for a moment, but not with Still Scenery.
				for still: bool in [false, true]:
					game.stage.overlay.still = still
					blows.tick(0.0, game.stage.camera.position)
					image = await _picture()
					for half: Rect2i in halves:
						var white := _painted(image, half, Color.WHITE)
						if (white > 200) == still:
							_fail("A heart should flash at %s as it closes, %s (%d pixels)" % [middle, "but not with Still Scenery" if still else "in white", white])
				fly.call(5)
			image = await _with_shot(null)
			for place: Rect2i in places:
				var shown := _changed(bare, image, place)
				var white := _painted(image, place, Color.WHITE) - _painted(bare, place, Color.WHITE)
				if shown < 400 / places.size() or (white > 40) != (news[0] == &"butt"):
					_fail("A %s at %s should show, and only a hit in white (%d and %d pixels)" % [news[0], middle, shown, white])
			for body: Main.Fighter in [owner, mate] if home else []:
				# Then it has their colors, each half that of whoever is on its side.
				var pale: Color = Main.Ui.Look.CREW[body.id][0].lerp(Color.WHITE, 0.55)
				var filled := _painted(image, halves[0 if body == owner else 1], pale, 40)
				if filled < 200:
					_fail("P%d should have half of a heart behind them at %s (%d pixels)" % [body.id + 1, middle, filled])
			if home:
				# It bursts, and what comes out of it leaves the two of them alone.
				fly.call(8)
				image = await _with_shot(null)
				for i: int in 2:
					var beside := _around(bout.arena.wrap_point(middle + Vector2(-100 if i == 0 else 100, 0)), Vector2(36, 80))
					var around := _changed(bare, image, beside)
					var among := _changed(bare, image, halves[i])
					if around < 100 or among > 60:
						_fail("The heart at %s should burst past P%d (%d pixels beside them, %d on them)" % [middle, 4 if i else 2, around, among])
			fly.call(95)
			game.stage.overlay.time += 1.0
			if _changed(bare, await _with_shot(null), places[0]):
				_fail("Nothing of a %s should be left after a second and a half" % news[0])
	# Whoever has just come in stands in front of a teammate on the same spot, who would hide them.
	mate.pos = owner.pos
	for entry: float in [0.5, 0.0]:
		owner.entry = entry
		game.stage.tick(0.0, true)
		var models := game.stage.actors._models
		if (models[owner.id].position.z > models[mate.id].position.z) != (entry > 0):
			_fail("P2 should stand in front of P4 as they come in, and only then (%.1f s left of it)" % entry)


# In 3D, a fist and a pair of boots burn white like a shot, but only while they can hit someone, and then nobody is in
# front of them.
func _fists_and_boots() -> void:
	_open_air()
	game.stage.traces.visible = false
	var bout := game.series
	var body := bout.fighters[0]
	# Nearer the eye than anyone.
	var rival := bout.fighters[-1]
	body.swing = Vector2.LEFT
	for boots: bool in [false, true]:
		var limb := body.pos - Vector2(0, 5) if boots else body.center() - Vector2(20, 0)
		var place := _around(limb, Vector2(16, 5) if boots else Vector2(10, 12))
		rival.pos += limb - rival.center()
		for one: Array in [["on its way", false, false], ["now", true, false], ["after the round", true, true]]:
			var strikes: bool = one[1]
			bout.phase = Series.Phase.RESULT if one[2] else Series.Phase.PLAY
			body.diving = false
			body.lunge = 0.0
			game.stage.tick(1.0 / 60, true)
			body.diving = boots
			body.hang = 0.0 if strikes or not boots else Main.Fighter.CURL_TIME
			body.windup = 0.0 if boots or strikes else 0.9
			body.lunge = Main.Fighter.LUNGE_TIME * 0.5 if strikes and not boots else 0.0
			for i: int in 20:
				game.stage.tick(1.0 / 60, true)
				# A blow that ends the round still burns to its end.
				bout.phase = Series.Phase.RESULT
			# White where the light falls, with a breath of their own color in the shade.
			var white := _painted(await _with_shot(null), place, Color(1.0, 1.0, 0.92), 40)
			if (white > 25) != (strikes and not one[2]):
				_fail("A %s %s shouldn't burn white, or should (%d pixels)" % ["dive" if boots else "punch", one[0], white])


# In 3D, a shot lights the edge of the rock beside it, a knockout that of the rock around, and nothing stays lit.
func _lit_rock() -> void:
	_open_air(2)
	var bout := game.series
	var arena := bout.arena
	for side: Vector2 in [Vector2(0, 240), Vector2(480, 800), Vector2(1040, 1280)]:
		Stage.rock(arena, Vector2(side.x, 520), Vector2(side.y, 680), Main.Arena.Ground.DIRT)
	for node: Node3D in [game.stage.actors, game.stage.gore, game.stage.blows, game.stage.shots]:
		node.visible = false
	game.hud.visible = false
	game.stage.tick(0.0, true)
	game.stage.world._near.tick(Rect2(0, 88, 1280, 608), 200)
	var dark := await _with_shot(null)
	var everything := Rect2i(Vector2i.ZERO, dark.get_size())
	var edge := func(x: float) -> Rect2i: return _around(Vector2(x, 520), Vector2(30, 8))
	for x: float in [640.0, 1275.0]:
		var shot := Series.Cast.Pulse.new(bout.fighters[0], Vector2(x - 40, 480), Vector2.RIGHT, 0.0, 0)
		shot.advance(0.05, arena)
		var image := await _with_shot(shot)
		var near := _changed(dark, image, edge.call(x))
		var across := _changed(dark, image, edge.call(35.0))
		var far := _changed(dark, image, edge.call(510.0 if x > 1000 else 1080.0))
		if near < 100 or (across > 50) != (x > 1000) or far:
			_fail("A shot at x=%d should light the rock beside it alone, across the edge too (%d, %d and %d pixels)" % [x, near, across, far])
		var after := _changed(dark, await _with_shot(null), everything)
		if after:
			_fail("Rock should go dark again once a shot at x=%d is gone (%d pixels)" % [x, after])
	var puncher := bout.fighters[0]
	var home := puncher.pos
	puncher.pos = Vector2(620, 510)
	puncher.swing = Vector2.RIGHT
	var before := await _with_shot(null)
	for live: bool in [true, false]:
		puncher.lunge = Main.Fighter.LUNGE_TIME if live else 0.0
		var glow := _changed(before, await _with_shot(null), edge.call(640.0))
		if (glow > 100) != live:
			_fail("A fist should light the rock beside it, but only while it can hit (%s: %d pixels)" % [live, glow])
	puncher.pos = home
	bout.event.emit(&"ko", 0, 1, Vector2(640, 440), 1)
	for reached: bool in [false, true]:
		game.stage.tick(0.15 if reached else 0.05, true)
		var struck := await _picture()
		var lit := _changed(dark, struck, edge.call(780.0 if reached else 640.0))
		var later := 0 if reached else _changed(dark, struck, edge.call(780.0))
		if lit < 100 or later:
			_fail("A knockout's light should run outwards through the rock (%d pixels where it is, %d ahead of it)" % [lit, later])


# In 3D, everything that doesn't burn goes dark while two bros charge up and fire, and it's light again once they're done
# or have let go. Their beam is only white where it can hurt.
func _lights_out() -> void:
	for light: int in [1, 2]:
		_open_air(light)
		game.hud.visible = false
		for node: Node3D in [game.stage.actors, game.stage.gore, game.stage.shots]:
			node.visible = false
		var pair := game.series.bros[0]
		var hour := "night" if light == 2 else "day"
		var shoot := func(hum: float, left: float, front: float) -> Image:
			pair.from = Vector2(160, 560)
			pair.to = Vector2(720, 560)
			pair.hum = hum
			pair.beam = left
			pair.front = front
			game.stage.tick(1.0 / 60, true)
			return await _picture()
		var bright := func(image: Image, box: Rect2i) -> float:
			var sum := 0.0
			for x: int in range(box.position.x, box.end.x, 10):
				for y: int in range(box.position.y, box.end.y, 10):
					sum += image.get_pixel(x, y).get_luminance()
			return sum
		var white := func(image: Image, x: float) -> int:
			return _painted(image, _around(Vector2(x, 560), Vector2(20, 7)), Color.WHITE, 40)
		var rest: Image = await shoot.call(0.0, 0.0, 0.0)
		for fires: bool in [false, true]:
			var humming: Image = await shoot.call(0.95, 0.0, 0.0)
			var pictures := {"they charge up": humming}
			if fires:
				pictures["they fire"] = await shoot.call(0.0, pair.BEAM_TIME - pair.BURN_TIME * 0.5, 0.5)
			for when: String in pictures:
				var beside: float = bright.call(pictures[when], Rect2i(180, 440, 520, 40)) / bright.call(rest, Rect2i(180, 440, 520, 40))
				var away: float = bright.call(pictures[when], Rect2i(1100, 100, 160, 80)) / bright.call(rest, Rect2i(1100, 100, 160, 80))
				if beside > 0.7 or away < 0.8:
					_fail("By %s it should be dark beside the two and nowhere else while %s, not %d%% as bright as before there and %d%% far off" % [hour, when, beside * 100, away * 100])
				var burns := [white.call(pictures[when], 290.0), white.call(pictures[when], 440.0)]
				if (burns[0] > 200) != (when == "they fire") or burns[1] > 0:
					_fail("By %s only what can hurt should be white while %s: %s pixels" % [hour, when, burns])
			var over: Image = await shoot.call(0.0, 0.0, 0.0)
			if white.call(over, 290.0):
				_fail("By %s nothing should be white any more once it's over" % hour)
			game.stage.tick(1.0, true)
			var off := _changed(rest, await shoot.call(0.0, 0.0, 0.0), Rect2i(0, 0, 1280, 720))
			if off > 50:
				_fail("By %s it should be light again after they %s (%d pixels aren't)" % [hour, "fired" if fires else "let go", off])


# Behind the menus the canyon steps back. The title gets all of it, and a match its own sun.
func _calm_canyon() -> void:
	_fresh_game()
	_fresh_3d()
	game.stage.weather.choice = 0 # Dust hides the sun as well.
	_ticks(2)
	var air := func() -> Array:
		return [game.hud._lobby.canyon._far[0].get_shader_parameter(&"air").a, game.stage.sky._air.get_shader_parameter(&"veil").a]
	var seen := {"title": air.call()}
	_key(KEY_ENTER)
	_ticks(60)
	seen["menu"] = air.call()
	_key(KEY_ESCAPE)
	_ticks(60)
	seen["title again"] = air.call()
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_ticks(60)
	# Dust veils the sun as well, so this map gets fine weather.
	game.stage.weather.choice = 0
	_play()
	_ticks(1)
	seen["match"] = [0.0, air.call()[1]]
	for place: String in seen:
		if (seen[place].min() > 0.3) != (place == "menu") or (place != "menu" and seen[place].max() > 0.0):
			_fail("Only behind the menus the canyon may step back, not like this: %s %s" % [place, seen[place]])


# Clouds and balloons move behind the fight, and stars after dark. The weather comes and goes. A
# player who wants the scenery still sees none of that.
func _living_canyon() -> void:
	for night: bool in [false, true]:
		_open_air(2 if night else 1)
		var stage: Main.Stage = game.stage
		for child: Node in stage.get_children():
			if child is Node3D and child != stage.camera and child != stage.brow:
				child.visible = false
		stage._pane.visible = false
		game.hud.visible = false
		stage.tick(0.0, true)
		var before := await _picture()
		stage.tick(2.0, true)
		if (await _picture()).get_data() != before.get_data():
			_fail("With the scenery still, nothing should move behind the fight (%s)" % ("night" if night else "day"))
		for part: Node3D in [stage.backdrop, stage.sky]:
			part.tick(2.0)
			var after := await _picture()
			var moved := _changed(before, after, Rect2i(0, 0, 1280, 240))
			if (moved > 60) != (part == stage.backdrop or night):
				_fail("Only by night should the sky itself move behind the wind (%s by %s: %d pixels)" % [part.get_script().resource_path, "night" if night else "day", moved])
			before = after
		stage.tick(0.0, true)
		var fine := await _picture()
		var kinds: Array = Main.Stage.Look.hour.weathers.keys()
		for kind: int in range(1, kinds.size()):
			stage.weather.choice = kind
			stage.weather.arrange(108)
			var came := await _picture()
			stage.weather.tick(0.6)
			stage.sky.tick(0.6)
			var later := await _picture()
			stage.tick(0.0, true)
			# The stars went on twinkling meanwhile.
			stage.sky.tick(-0.6)
			var gone := await _picture()
			var sky_box := Rect2i(0, 0, 1280, 300)
			# Falling stars are thin, so a shower of them doesn't cover much of the sky at a time.
			var shows := _changed(fine, came, sky_box)
			var moves := _changed(came, later, sky_box)
			if shows < 200 or moves < 60:
				_fail("The %s should show and move behind the fight (%d and %d pixels)" % [kinds[kind], shows, moves])
			if gone.get_data() != fine.get_data():
				_fail("With the scenery still, there should be nothing left of the %s" % kinds[kind])


# In 3D, a bang jolts the fight on the screen away from it, a lot of rock or the end of a turn jolts it down, and the
# fists of two bros bump it up. A round stone takes it along a little. It soon comes to rest, and for a player who wants
# the picture still it never moves.
func _jolts() -> void:
	_open_air()
	var bout := game.series
	var left := bout.arena.view.affine_inverse() * Vector2(100, 360)
	var shown := func() -> Vector2: return game.stage.camera.unproject_position(Main.Stage.place(left))
	# The camera takes its place in the new arena.
	game.stage.tick(1.0 / 60, false)
	bout.roller = bout.arena.Roller.new(left, bout.arena)
	bout.roller.wall = left + Vector2(bout.roller.RADIUS, 0)
	for one: Array in [
		["A bang on the left", &"blast", 71, true, false, Vector2(3.5, 0)],
		["A great rock", &"crash", 400, true, false, Vector2(0, 2)],
		["A small rock", &"crash", 30, true, false, Vector2.ZERO],
		["The end of a turn", &"turned", 0, true, false, Vector2(0, 2)],
		["A round stone that runs into rock", &"ram", 1, true, false, Vector2(1.2, 0)],
		["A round stone that lands", &"slam", 1, true, false, Vector2(0, 1.2)],
		["A round stone that bursts on the left", &"smash", 4, true, false, Vector2(3.5, 0)],
		["A bang with Dynamic Camera off", &"blast", 71, false, false, Vector2.ZERO],
		["A bang with Still Scenery on", &"blast", 71, true, true, Vector2.ZERO],
	]:
		bout.rules.dynamic_camera = one[3]
		var before: Vector2 = shown.call()
		game.stage._event(one[1], 0, -1, left, one[2])
		game.stage.tick(1.0 / 60, one[4])
		var moved: Vector2 = shown.call() - before
		if moved.distance_to(one[5]) > 0.3:
			_fail("%s should move the picture by %s pixels, not %s" % [one[0], one[5], moved])
		for i: int in 30:
			game.stage.tick(1.0 / 60, one[4])
		if before.distance_to(shown.call()) > 0.1:
			_fail("%s should have left the picture at rest after half a second, not at %s" % [one[0], shown.call() - before])
	bout.roller = null
	bout.rules.dynamic_camera = true
	var level: Vector2 = shown.call()
	game.stage._event(&"beam", 0, 2, left, 400)
	for i: int in 13:
		game.stage.tick(1.0 / 60, false)
		var moved: Vector2 = shown.call() - level
		if moved.distance_to(Vector2(0, -3.5 if i == 12 else 0.0)) > 0.3:
			_fail("Two fists should bump the picture up when they meet, on tick 12, not by %s on tick %d" % [moved, i])


# In the game with swords, whoever is out leaves a big skull in their own color, with the stone of whoever did it on its
# left. If they only lost their sword, there's none. A throw that knocks somebody out lights up the whole way it came,
# in the color of whoever threw it, even by way of the floor. One that gets nobody leaves nothing like that, but it lies in
# a pool of its own light.
func _blade_light() -> void:
	_open_air(1, false, true)
	var bout := game.series
	bout.perks.prize = null
	bout.perks._to_come = 0
	var stage: Main.Stage = game.stage
	Stage.rock(bout.arena, Vector2(0, 432), Vector2(1280, 456))
	for body: Main.Fighter in bout.fighters:
		body.pos = Vector2(150 + 300 * body.id, 432)
	# P3 slashes at P4, and then throws at P2, who's far away, so that it bounces off the floor halfway.
	var hunter := bout.fighters[2]
	var near := bout.fighters[3]
	var far := bout.fighters[1]
	hunter.pos = near.pos - Vector2(36, 0)
	hunter.swing = Vector2.RIGHT
	hunter.sword.slash()
	bout.cut(hunter.sword, near, &"slash")
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var mark := marks._marks[near.id]
	if near.sword.in_hand() or not near.hp or mark.lone:
		_fail("P3 should only cut the sword out of P4's hand, and leave no skull for that")
	near.protection = 0.0
	bout.cut(hunter.sword, near, &"slash")
	_ticks(9)
	if bout.freeze > 0.0001 or mark.whole:
		_fail("First there's only the cut and then the blood, and nothing lies over them yet")
	_ticks(11)
	var room := Rect2i(mark.box()).grow(2) # For its soft edge.
	var shown := await _picture()
	mark.whole = 0.0
	mark.news = 0.0
	marks.queue_redraw()
	var bare := await _picture()
	var bone := _painted(shown, room, Main.Ui.Look.CREW[near.id][0])
	var left := Rect2i(room.position, Vector2i(room.size.x / 3, room.size.y))
	var stone := _painted(shown, left, Main.Ui.Look.CREW[hunter.id][0]) - _painted(bare, left, Main.Ui.Look.CREW[hunter.id][0])
	var outside := _changed(shown, bare, Rect2i(0, 0, 1280, 720)) - _changed(shown, bare, room)
	if bone < 600 or stone < 150 or outside:
		_fail("P4 should leave a yellow skull with P3's blue stone on its left, all in its room (%d and %d pixels, %d outside)" \
			% [bone, stone, outside])
	bout.rules.disarms = false
	bout.perks.give(hunter.id, Main.Series.Perks.Perk.BOUNCE)
	hunter.pos = Vector2(1000, 250)
	hunter.sword.home()
	hunter.sword.fly(hunter.center(), Vector2(-275, 184).normalized())
	for i: int in 60:
		far.pos = Vector2(450, 250)
		_ticks(1)
		if far.hp <= 0:
			break
	for share: float in [0.25, 0.5, 0.75]:
		var at := Vector2(lerpf(450.0, 1000.0, share), 332.0 if share != 0.5 else 415.0)
		var way := await _shine_of(stage.verdict, at, Vector2(20, 20))
		if far.hp or way.w < 200 or way.z < way.x + 0.1:
			_fail("The whole way from P3 to P2 should light up in blue (%d pixels at %s, %s)" % [way.w, at, way])
	if (await _shine_of(stage.verdict, Vector2(725, 234), Vector2(60, 60))).w:
		_fail("There should be no light where the sword hasn't been")
	stage.tick(0.5, false)
	if (await _shine_of(stage.verdict, Vector2(640, 360), Vector2(640, 360))).w:
		_fail("The light of a throw should be gone half a second later")
	# P1 throws at the floor in front of them.
	var other := bout.fighters[0]
	other.sword.fly(other.center(), Vector2(0.995, 0.1))
	_ticks(30)
	# The light breathes, so look at it when it's widest.
	stage.beacons._clock = stage.beacons.BREATH * 0.25
	stage.tick(1.0 / 60, false)
	var wasted := await _shine_of(stage.verdict, other.center(), Vector2(150, 150))
	var pool := await _shine_of(stage.beacons, other.sword.pos - Vector2(0, 20), Vector2(20, 10))
	if other.sword.in_hand() or wasted.w or pool.w < 120 or pool.y < pool.x + 0.1:
		_fail("A sword that sticks in the floor should lie in green light and nothing else (%d and %d pixels, %s)" % [pool.w, wasted.w, pool])
	# Whoever has the golden sword stands in its light.
	for golden: bool in [false, true]:
		hunter.sword = Main.Fighter.Sword.new(hunter.id, bout.arena)
		hunter.sword.golden = golden
		stage.tick(1.0 / 60, false)
		var light := await _shine_of(stage.beacons, hunter.center(), Vector2(60, 60))
		if (light.w > 2000) != golden or (golden and light.x < light.z + 0.1):
			_fail("P3 should stand in golden light only with the golden sword (%s: %s)" % [golden, light])
	Main.Bindings.swords = false


# A sword that blows up flings people about, so nobody in the middle of that may be out of sight for more than a moment.
func _see_through_the_blast() -> void:
	_open_air(0, false, true)
	var bout := game.series
	var victim := bout.fighters[1]
	var blades := Main.Blades.new()
	blades.in_3d = true
	game.add_child(blades)
	blades.set_process(false) # Only works once it's in the tree.
	blades.show_match(bout)
	bout.event.emit(&"boom", 2, -1, victim.center(), 80)
	for i: int in 4:
		blades._process(1.0 / 60)
		game.stage.tick(1.0 / 60, false)
	var shown := await _picture()
	blades.visible = false
	var bare := await _picture()
	blades.free()
	var body := _around(victim.center(), Vector2(12, 20))
	var hidden := _changed(shown, bare, body, 0.2)
	var wave := _changed(shown, bare, _around(victim.center(), Vector2(100, 100)))
	if wave < 400 or hidden * 4 > body.get_area():
		_fail("Four frames into a blast its wave should show but not hide who's in it: %d pixels, %d of %d on them" % [wave, hidden, body.get_area()])
	Main.Bindings.swords = false


# How many pixels this puts into a part of the screen (w), and how much redder, greener and bluer they get on average.
func _shine_of(what: Node3D, at: Vector2, half: Vector2) -> Vector4:
	var box := _around(at, half).intersection(Rect2i(0, 0, 1280, 720))
	var shown := await _picture()
	what.visible = false
	var bare := await _picture()
	what.visible = true
	var sum := Vector4.ZERO
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var one := shown.get_pixel(x, y)
			var other := bare.get_pixel(x, y)
			var more := Vector4(one.r - other.r, one.g - other.g, one.b - other.b, 0.0)
			if more.length() > 0.06:
				sum += more + Vector4(0, 0, 0, 1)
	var count := maxf(sum.w, 1.0)
	return Vector4(sum.x / count, sum.y / count, sum.z / count, sum.w)


# Four fighters in a row in an empty arena in 3D, with their markers at rest.
func _open_air(light := 0, alone := false, swords := false) -> void:
	_fresh_3d()
	game.rules.swords = swords
	game.rules.tilt = Main.Rules.Tilt.NEVER
	game.rules.light = light
	game.rules.swords = swords
	Main.Bindings.swords = swords
	game.rules.solo = alone
	game.rules.bets = alone
	game.rules.dynamic_camera = false
	game.rules.spikes = false
	game.rules.pinata = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110) # Long enough for the map's gun to leave the markers.
	Stage.clear(game.series.arena)
	for body: Main.Fighter in game.series.fighters:
		body.pos = Vector2(250 + 260 * body.id, 400)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	marks.tick(1.0)


# In 3D with Photo Finish on, a golden ×2 hangs over the hot rock for the last seconds. The score counts this map's points,
# has a slot for each map it takes to win, and says what ends a map that's level.
func _pays_double(alone: bool) -> void:
	_fresh_3d()
	game.rules.solo = alone
	game.rules.photo_finish = true
	game.rules.mode = Series.Mode.DESK
	game.rules.still = true
	game.rules.dynamic_camera = false
	game.rules.pinata = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110)
	var bout := game.series
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var gold: Array[int] = []
	for left: float in [5.2, 4.6]:
		bout.elapsed = game.rules.seconds - left
		_ticks(1)
		var over := bout.arena.on_screen(bout.job.target - Vector2(0, 90))
		gold.append(_painted(await _picture(), Rect2i(over - Vector2(60, 50), Vector2(120, 100)), Main.Ui.Look.GOLD[1], 10))
	if gold[0] > 60 or gold[1] < 300:
		_fail("The hot rock should have a golden sign only while it pays double: %s" % [gold])
	bout.job.points.assign([4, 4, 4, 4])
	bout.elapsed = game.rules.seconds - 0.01
	for step: int in 12:
		_ticks(1)
		bout.job.points.assign([4, 4, 4, 4])
		if not marks.SCORE.encloses(board.area()):
			_fail("The score must stay in the space signs leave it, not %s, whatever it says" % board.area())
			break
	if board._words != "NEXT POINT WINS" or board._said < 1.0 or board._wide < board._length or board._count[0] != 4 or board._shown[0]:
		_fail("A map that's level should say what ends it: \"%s\" at %.1f, %d points and %d maps" % [
			board._words, board._said, board._count[0], board._shown[0]])
	bout.job.points[0] = 6
	_ticks(40)
	if board._shown[0] != 1 or board._count[0] != 6 or board._words != board.DECIDER:
		_fail("One map of two is match point, not \"%s\" with %d maps and %d points" % [board._words, board._shown[0], board._count[0]])


# In Gold Rush that ×2 hangs beyond the number of whoever has the gold. At the top of the map, under the score and in a crowd
# there's no room for both, and it still has to leave everyone, their numbers and the score alone. It stays while the rock turns.
func _pays_carrier() -> void:
	_fresh_3d()
	game.rules.photo_finish = true
	game.rules.mode = Series.Mode.PAY
	game.rules.still = true
	game.rules.dynamic_camera = false
	game.rules.pinata = false
	game.next_seed = 108
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(110)
	var bout := game.series
	var stakes := game.stage.stakes
	var body := bout.fighters[0]
	Stage.clear(bout.arena)
	bout.job.carrier = body
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	for spot: Vector2 in [Vector2(200, 400), Vector2(200, bout.arena.frame().position.y + 4.0), Vector2(640, 130), Vector2(900, 400)]:
		bout.elapsed = game.rules.seconds - 4.0
		body.pos = bout.arena.wrap_point(bout.arena.view.affine_inverse() * spot)
		if spot.x == 900.0:
			for i: int in 3:
				bout.fighters[i + 1].pos = body.pos + [Vector2(-62, -30), Vector2(0, -78), Vector2(62, -30)][i]
		for other: Main.Fighter in bout.fighters:
			other.velocity = Vector2.ZERO
		stakes._rest = 0.0
		_ticks(1)
		var half := stakes._half * stakes._size * bout.arena.view.get_scale().y
		var sign := Rect2(bout.arena.on_screen(stakes._at) - half, half * 2.0)
		var clear := Rect2(Vector2.ZERO, Arena.SCREEN).encloses(sign) and not sign.intersects(stakes.SCORE)
		for other: Main.Fighter in bout.fighters:
			clear = clear and not sign.intersects(marks._figure(other)) and not sign.intersects(marks._marks[other.id].box())
		if bout.job.carrier != body or stakes._seen < 1.0 or not clear or (spot.x == 200.0 and spot.y == 400.0 and stakes._goal != 0.0):
			_fail("With its carrier at %s the ×2 at %s should hang clear of everyone, their numbers and the score" % [spot, sign])
	bout._change_world(Main.Rules.World.SWING, body)
	_ticks(8)
	if not bout.arena.turn or stakes._seen < 1.0:
		_fail("The ×2 at the gold should stay while the rock turns: %.2f of it did" % stakes._seen)


# In 3D, whoever is out on their own has their color at everyone they can back, and then only at whoever they did back. If
# that one wins, there's more of it. On the next map it goes from there to their own marker, and then their gun gets a shot. Their
# plate of the score has everyone they can back, with a golden shot below it, and then only whoever they did back, larger and with
# the shot beside them. The score stays big for it.
func _bets_shown() -> void:
	_open_air(0, true)
	var bout := game.series
	var board: Main.Ui.MatchHud.Board = game.hud._match.board
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	var fan := bout.fighters[1]
	fan.hp = 0
	fan.pos.y = 600.0
	var up: Array[Main.Fighter] = [bout.fighters[0], bout.fighters[2], bout.fighters[3]]
	bout.bets.follow(up, bout.arena)
	bout.bets.asked[1] = 1.0
	var seen: Array[PackedInt32Array] = []
	var stones: Array[PackedInt32Array] = []
	for step: int in 3:
		if step == 1:
			bout.bets.backed[1] = 2
		elif step == 2:
			marks.hear(&"paid", 1, 2, Vector2.ZERO, 1)
		marks.tick(1.0)
		board.tick(1.0)
		var image := await _picture()
		var golden := _painted(image, Rect2i(board.area()), Main.Ui.Look.GOLD[1])
		if (golden >= 40) != (step > 0) or board._picks[1] != (2 if step else -1) or not marks.SCORE.encloses(board.area()):
			_fail("The score should say what P2 can win once they back P3, and stay in its space: %d pixels at step %d, %s" % [golden, step, board.area()])
		var below := Rect2i(board.area())
		below.position.y = below.end.y
		# Only the plus is exactly this color there, because the shot glows until then.
		var hanging := _painted(image, below, Main.Ui.Look.GOLD[1])
		if (hanging >= 15) != (step == 0):
			_fail("What P2 can win should hang under the score until they back somebody: %d pixels at step %d" % [hanging, step])
		var row := PackedInt32Array()
		var stone := PackedInt32Array()
		for body: Main.Fighter in up:
			row.append(_painted(image, _all_of(marks._marks[body.id]), Main.Ui.Look.CREW[1][0]))
			stone.append(_painted(image, Rect2i(board.area()), Main.Ui.Look.CREW[body.id][0]))
		seen.append(row)
		stones.append(stone)
		if board._at_top() < 0.9:
			_fail("The score should stay big for a bet, not at a scale of %.2f" % board._at_top())
	for i: int in 3:
		if (stones[1][i] > stones[0][i] * 1.1) != (i == 1) or (i != 1 and stones[0][i] < stones[1][i] * 1.2):
			_fail("P2's plate should have P1, P3 and P4 on it, and then only P3, larger: %s" % [stones])
			break
	for i: int in 3:
		if seen[0][i] < 30 or (seen[1][i] < 30) == (i == 1) or (i == 1 and seen[2][i] <= seen[1][i] + 20):
			_fail("P2's color should be at all three, then at P3, then more of it: %s" % [seen])
			break
	# With somebody right under P3's feet, there's room for it over P3's marker.
	var apart := up[2].pos
	up[2].pos = up[1].pos + Vector2(0, 52)
	for i: int in 3:
		marks.tick(0.1)
	var signs := marks._marks[2].fans.box
	if not signs.has_area() or signs.intersects(marks._space(up[2])) or signs.intersects(marks._marks[3].box()):
		_fail("What P2 has at P3 lies over P4: %s" % signs)
	up[2].pos = apart
	fan.hp = 1
	fan.pos.y = up[0].pos.y
	fan.capacity += 1
	fan.ammo = fan.capacity
	bout.bets.follow(bout.fighters, bout.arena)
	board.tick(1.0)
	if _painted(await _picture(), Rect2i(board.area()), Main.Ui.Look.GOLD[1]) >= 40:
		_fail("The score still shows P2's bet after the round")
	marks.open_map()
	marks.still = false
	var mine := marks._marks[1]
	for stop: int in 3:
		marks.tick([0.15, 0.9, 1.0][stop])
		var image := await _picture()
		var over := Rect2i(mine.at + Vector2(-20, -mine.half.y - 36), Vector2(40, 30))
		var there := [_painted(image, _all_of(marks._marks[2]), Main.Ui.Look.CREW[1][0]) >= 30,
			_painted(image, over, Main.Ui.Look.CREW[1][0]) >= 30, mine.ammo == fan.ammo]
		if there.count(true) != 1 or not there[stop]:
			_fail("P2's shot should be with P3, then over P2, then in P2's gun: %s at stop %d" % [there, stop])


# The part of the screen around a marker and the fighter it belongs to.
func _all_of(mark: Main.Ui.MatchHud.Marks.Mark) -> Rect2i:
	return Rect2i(mark.at + Vector2(-40, -mark.half.y - 62), Vector2(80, 62 + mark.half.y + game.series.arena.view.get_scale().y * 50.0 + 76))


# The part of the screen this far around a place in the arena.
func _around(at: Vector2, half: Vector2) -> Rect2i:
	return Rect2i(game.series.arena.view * Rect2(at - half, half * 2))


# The picture with this shot alone in the air.
func _with_shot(shot: Series.Cast.Pulse) -> Image:
	game.series.pulses.clear()
	if shot:
		game.series.pulses.append(shot)
	game.stage.tick(0.0, true)
	return await _picture()


# How many pixels in this part of the screen look different in the other picture, by more than so much.
func _changed(one: Image, other: Image, box: Rect2i, slack := 0.06) -> int:
	var count := 0
	box = box.intersection(Rect2i(Vector2i.ZERO, one.get_size()))
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var a := one.get_pixel(x, y)
			var b := other.get_pixel(x, y)
			count += int(Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() > slack)
	return count


# How many pixels in this part of the screen are this color. In the 3D scene, one can be off by a few steps.
func _painted(image: Image, box: Rect2i, color: Color, slack := 0) -> int:
	var count := 0
	box = box.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var pixel := image.get_pixel(x, y)
			count += int(maxi(maxi(absi(pixel.r8 - color.r8), absi(pixel.g8 - color.g8)), absi(pixel.b8 - color.b8)) <= slack)
	return count


# New rules keep coming, and every page of them has to fit in its panel.
func _house_pages() -> void:
	_fresh_game()
	_key(KEY_O)
	for page: int in Settings.Page.CONTROLS:
		game.settings.page = page as Settings.Page
		var last := game.settings.row_rect(game.settings.count() - 1)
		if last.end.y > Settings.TOP + Settings.TALL:
			_fail("The %s page has more rows than its panel holds" % Settings.TABS[page])
	# The button to save lights up as soon as there's something to save, and goes out once it's put back.
	var screen := game.settings
	for page: Settings.Page in [Settings.Page.MOVES, Settings.Page.FORMS, Settings.Page.WORLDS]:
		screen.page = page
		screen.index = 1
		for lit: bool in [false, true, false]:
			if screen.changed() != lit:
				_fail("On the %s page there must be %s to save" % [Settings.TABS[page], "something" if lit else "nothing"])
			_key(KEY_D)
		_key(KEY_A)
	screen.layouts[2].clear(0, 0, 0)
	if not screen.changed():
		_fail("A key that's gone must be something to save")


# How loud things are and how hard pads shake can change while a match is paused. The rules of play can't.
func _volumes() -> void:
	var path := "user://test-volumes-%d.cfg" % OS.get_process_id()
	_fresh_game(path)
	_key(KEY_F)
	_play()
	_ticks(68)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_O)
	_key(KEY_TAB)
	var screen := game.settings
	if not screen or screen.page != Settings.Page.SOUND:
		_fail("The sound must be within reach while a match is paused")
		return
	_key(KEY_D) # As loud as it goes already
	for i: int in 3:
		_key(KEY_A)
	_key(KEY_S)
	for i: int in 12: # Two more than it takes
		_key(KEY_A)
	_key(KEY_S)
	for i: int in 3:
		_key(KEY_A)
	if screen.value(0) != "7" or screen.value(1) != "OFF" or screen.value(2) != "4":
		_fail("Three steps down from the top is 7, twelve is off and three down from 7 is 4, not %s, %s and %s" % [screen.value(0), screen.value(1), screen.value(2)])
	_key(KEY_ENTER)
	var kept := Rules.new()
	if kept.read_from(path) != OK or kept.music_volume != 7 or kept.effects_volume != 0 or kept.rumble != 4:
		_fail("Volumes and rumble saved from pause must be there next time")
	kept.music_volume = 10
	kept.effects_volume = 10
	kept.rumble = 7
	for key: StringName in Rules.OPTIONS:
		if kept.get(key) != Rules.new().get(key):
			_fail("Saving the volume from pause changed %s" % key)
	if game.rules.music_volume != 7 or not game.series or not game.paused:
		_fail("Saving the volume must take effect and return to the same break")
	for file: String in [path, _controls_file(path)]:
		DirAccess.remove_absolute(file)


# Whoever changes how hard pads shake feels it in their own, and nobody else does.
func _shakes() -> void:
	_fresh_game()
	for button: JoyButton in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN]:
		_pad(5, button)
	_ticks(40)
	var felt := {}
	game._rumble.shake = func(pad: int, heavy: float, _light: float, _seconds: float) -> void:
		felt.get_or_add(pad, []).append(heavy)
	_pad(5, JOY_BUTTON_DPAD_LEFT)
	_ticks(40)
	_key(KEY_A)
	_ticks(40)
	if game.settings.value(2) != "5" or felt.keys() != [5] or felt[5].size() != 2:
		_fail("RUMBLE went to %s and shook %s" % [game.settings.value(2), felt])


# The 3D title draws its own buttons, so each needs a click of its own.
func _title_buttons() -> void:
	for key: Key in [KEY_ENTER, KEY_SPACE, KEY_O, KEY_H]:
		_fresh_3d()
		_click(Main.Ui.TITLE[key].get_center())
		var reached := {
			KEY_ENTER: game.page == Controls.Page.MODE, KEY_SPACE: game.series != null,
			KEY_O: game.settings != null, KEY_H: game.guide,
		}
		for other: Key in reached:
			if reached[other] != (other == key):
				_fail("Clicking the title's %s button went to the wrong place" % OS.get_keycode_string(key))


# The guide says how to get back in after a knockout, as long as the match it's for has a way.
func _ways_back() -> void:
	_fresh_game()
	for case: Array in [
			[Series.Mode.LAST, false, Rules.Light.NIGHT, Drill.Again.HOP],
			[Series.Mode.LAST, true, Rules.Light.MIX, Drill.Again.CLIMB],
			[Series.Mode.LAST, true, Rules.Light.DAY, Drill.Again.HOP],
			[Series.Mode.DESK, true, Rules.Light.NIGHT, Drill.Again.NEVER]]:
		game.rules.mode = case[0]
		game.rules.zombies = case[1]
		game.rules.light = case[2]
		_ticks(1)
		_key(KEY_H)
		_ticks(1)
		if game.hud.drill.again != case[3]:
			_fail("In mode %d with zombies %s and light %d the guide must say %d, not %d" % [case[0], case[1], case[2], case[3], game.hud.drill.again])
		_key(KEY_H)
		_ticks(1)
	# A duel is over at once. A third goes on without whoever is out, but isn't a teammate for their head.
	for case: Array in [
			[2, Rules.Light.NIGHT, Drill.Again.NEVER],
			[3, Rules.Light.NIGHT, Drill.Again.CLIMB],
			[3, Rules.Light.DAY, Drill.Again.NEVER]]:
		_fresh_game()
		game.rules.zombies = true
		game.rules.light = case[1]
		_key(KEY_F)
		for i: int in case[0] - 1:
			_pad(7 + i, JOY_BUTTON_A)
		_play()
		_ticks(68)
		_key(KEY_ESCAPE)
		_ticks(30)
		_key(KEY_H)
		_ticks(1)
		if game.series.players.size() != case[0] or game.hud.drill.again != case[2]:
			_fail("With %d players and light %d the guide must say %d, not %d" % [game.series.players.size(), case[1], case[2], game.hud.drill.again])


# At night the guide shows the whole way back: the floor stands up over whoever is out, then their hand comes up, and then
# they bite. Each part has its own caption.
func _dug_out() -> void:
	_fresh_3d()
	game.rules.zombies = true
	game.rules.light = Rules.Light.NIGHT
	_key(KEY_H)
	_ticks(30)
	_click(_sign_of(Drill.Move.BACK).get_center())
	var mound: MultiMesh = game.hud._lobby._heap._mound.multimesh
	var parts: Array[Array] = []
	for i: int in 330:
		_ticks(1)
		var now := [game.hud.drill.extra, mound.visible_instance_count > 0]
		if not parts or parts.back() != now:
			parts.append(now)
	if parts != [[0, false], [1, true], [1, false], [2, false]]:
		_fail("Out at night, the captions and the mound must come in this order: 0, 1 with it, 1, 2, not %s" % [parts])


# In Settings the zombies' row shows the hand, then the zombie, and the next row has an ordinary fighter again. For the
# poison whoever is out gets the switch, and both have the gun it was left on.
func _acted_out() -> void:
	_fresh_3d()
	_key(KEY_O)
	game.settings.page = Settings.Page.MOVES
	game.settings.index = Settings.ROWS[Settings.Page.MOVES].find(&"zombies")
	game.settings.draft.zombies = true
	var cast: Variant = game.hud._lobby.cast
	var hand := false
	var zombie := false
	for i: int in 420:
		_ticks(1)
		if cast.hired(0):
			hand = hand or cast.hire(0).rises >= 0.0
			zombie = zombie or cast.hire(0).model.undead
	if not hand or not zombie:
		_fail("The zombies' row must show a hand and a zombie, not %s and %s" % [hand, zombie])
	_key(KEY_S)
	game.settings.draft.poison = true
	_ticks(2)
	if cast.hire(0).model.undead or cast.hire(0).rises >= 0.0:
		_fail("On the next row nobody may be a zombie any more")
	var demo: Variant = game.hud._lobby.demo
	var suits := {}
	var picked := -1
	for i: int in 420:
		_ticks(1)
		var choosing: bool = demo._open > 0.0
		if choosing:
			picked = demo._guns[roundi(demo._switch.side)]
		if cast.hired(0) and cast.hired(2) and cast.there(0):
			var pair := [cast.hire(0).model.figure.suit, cast.hire(2).model.figure.suit]
			if pair[0] != pair[1]:
				_fail("Both must have the same gun, not %s" % [pair])
				break
			if not choosing and picked >= 0 and pair[0] != picked:
				_fail("The switch was left on %d, and they have %d" % [picked, pair[0]])
				break
			suits[pair[0]] = true
	if suits.size() < 2 or picked < 0:
		_fail("The gun must change from one match to the next, by the switch: %s" % [suits.keys()])
	_key(KEY_S)
	for on: bool in [true, false]:
		game.settings.draft.throw_gold = on
		var had := {}
		for i: int in 340:
			_ticks(1)
			had[demo._keeper] = true
		had.erase(-1)
		if had.size() != (2 if on else 1) or not had.has(0):
			_fail("With the rule %s these had the gold: %s" % ["on" if on else "off", had.keys()])


# With swords somebody loses theirs at the first cut and their head at the next, or their head right away. Every power-up is on
# the sword while its row is chosen, and gone after that. Nobody who acts out a rule hides behind the tabs, and what he says
# fits between his feet and the buttons.
func _fenced_out() -> void:
	_fresh_3d(true)
	_key(KEY_O)
	var screen := game.settings
	var cast: Variant = game.hud._lobby.cast
	var demo: Variant = game.hud._lobby.demo
	var tabs := Settings.tab_rect(0).end.y
	for page: Settings.Page in [Settings.Page.MATCH, Settings.Page.PERKS, Settings.Page.ROOFS, Settings.Page.SOUND]:
		screen.page = page
		for row: int in screen.count():
			screen.index = row
			var highest := INF
			for i: int in 150:
				_ticks(1)
				if cast.there(0) and cast.hire(0).model.visible and not demo.twist:
					highest = minf(highest, _head(cast.hire(0).model).position.y)
			if highest < tabs + 10:
				_fail("%s under %s: his head goes up to %d, behind the tabs, which end at %d" % [screen.label(row), screen.title(page), highest, tabs])
			if page == Settings.Page.PERKS and row and demo._kit != [row - 1]:
				_fail("%s must be on the sword, not %s" % [screen.label(row), demo._kit])
			var before := screen.draft
			screen.draft = before.duplicate() as Rules
			for mode: Rules.Mode in Rules.modes(true):
				screen.draft.mode = mode
				for i: int in 11:
					_key(KEY_RIGHT)
					var lines := Menu.wrap(screen.hint(), Options.WORDS, Options.LONGER)
					if Options.BELOW + lines.size() * (Options.WORDS + 8) + 18 > Settings.RESET.position.y:
						_fail("There's no room above the buttons for '%s'" % screen.hint())
			screen.draft = before
	screen.page = Settings.Page.MATCH
	screen.index = Settings.SWORD_ROWS[Settings.Page.MATCH].find(&"disarms")
	for at_once: bool in [false, true]:
		screen.draft.disarms = not at_once
		var acts: Array[Array] = []
		for i: int in 200:
			_ticks(1)
			if cast.hired(2) and cast.there(2):
				var rival: Variant = cast.hire(2)
				var now := [rival.model.figure.armed > 0.0, rival.act == Cast.Act.KO]
				if not acts or acts.back() != now:
					acts.append(now)
		if not acts.slice(0, 3) in ([[[true, false], [true, true]]] if at_once else [[[true, false], [false, false], [false, true]]]):
			_fail("With one cut %s, somebody with a sword must go through this: %s" % ["enough" if at_once else "too few", acts])
		if demo._kit:
			_fail("Only the page of the power-ups may put any on the sword, but it still has %s" % [demo._kit])


# TILT WORLD shows what it does: the canyon falls onto its back, he runs into the picture and back, and it gets up again, unless
# it always lies there. He turns to where he runs and has a shadow for as long as it isn't up. It's back up on any other row and
# once the settings are closed.
func _tipped_over() -> void:
	const LIES := 13.0
	_fresh_3d(true)
	_key(KEY_O)
	var screen := game.settings
	var canyon: Variant = game.hud._lobby.canyon
	var demo: Variant = game.hud._lobby.demo
	var star: Variant = game.hud._lobby.cast.hire(0).model
	screen.page = Settings.Page.MATCH
	var row: int = Settings.SWORD_ROWS[Settings.Page.MATCH].find(&"tilt")
	for tilt: Rules.Tilt in [Rules.Tilt.NEVER, Rules.Tilt.SOMETIMES, Rules.Tilt.FALLS, Rules.Tilt.ALWAYS]:
		screen.index = row + 1
		_ticks(60)
		screen.index = row
		screen.draft.tilt = tilt
		var went: Array[bool] = []
		var deepest := 0.0
		var off := 0.0
		var most := -1.0
		var least := 1.0
		var unlike := 0
		for i: int in 480:
			_ticks(1)
			if demo.since > demo.TIPS:
				break
			unlike += int(demo._shade.visible != (canyon.rise > 0.0))
			if canyon.rise > LIES or is_zero_approx(canyon.rise):
				var lies: bool = canyon.rise > LIES
				if not went or went.back() != lies:
					went.append(lies)
			if canyon.rise > LIES:
				deepest = minf(deepest, star.position.z)
				most = maxf(most, sin(star._front))
				least = minf(least, sin(star._front))
				# The eye sways a little.
				var drawn := game.stage.camera.unproject_position(star.global_position)
				off = maxf(off, drawn.distance_to(canyon.on_screen(star.position)))
		var name_ := screen.value(row)
		var wanted: Array = {Rules.Tilt.NEVER: [false], Rules.Tilt.ALWAYS: [false, true]}.get(tilt, [false, true, false])
		if went != wanted:
			_fail("With %s the canyon must lie on its back like this: %s, not %s" % [name_, wanted, went])
		if tilt and (deepest > -12.0 or least > -0.9 or most < 0.9):
			_fail("With %s he must run into the picture and back out, looking where he goes, not to %.1f with a look from %.1f to %.1f" % [name_, deepest, least, most])
		if off > 12.0:
			_fail("While the canyon lies there, he's %.1f pixels away from where he's said to be" % off)
		if unlike:
			_fail("With %s his shadow was there without the canyon on its back, or the other way round, for %d ticks" % [name_, unlike])
	_key(KEY_S)
	_ticks(40)
	if canyon.rise:
		_fail("On the next row the canyon must be back up, not %.1f high" % canyon.rise)
	_key(KEY_W)
	screen.draft.still = true
	_ticks(2)
	var stands: Transform3D = star.global_transform
	_ticks(60)
	if canyon.rise < LIES or star.global_transform != stands or not demo._shade.visible:
		_fail("Without motion the canyon must just lie there, and he must just stand there with his shadow")
	_key(KEY_ESCAPE)
	_ticks(40)
	if game.settings or canyon.rise or demo._shade.visible:
		_fail("Once the settings are closed, the canyon must be back up and the shadow gone")


# The controls guide shows one move at a time. Every button is there to try: the page turns to its move, and the fighter
# of whoever pressed it does it.
func _every_move() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_H)
	_ticks(60)
	var drill: Drill = game.hud.drill
	var lobby: Variant = game.hud._lobby
	var second := game.controls.seat_of(5)
	var asks := Rect2i(735, 565, 256, 26)
	var asked := _painted(await _picture(), asks, Main.Ui.Look.GOLD[1])
	for press: Array in [[Drill.Move.JUMP, KEY_W, 0], [Drill.Move.BRO, KEY_E, 0], [Drill.Move.DROP, JOY_BUTTON_DPAD_DOWN, second], [Drill.Move.DASH, JOY_BUTTON_B, second]]:
		var move: int = press[0]
		var plate := Rect2i(_sign_of(move))
		var tint: Color = Main.Ui.Look.CREW[press[2]][0]
		var before := _painted(await _picture(), plate, tint)
		if press[2]:
			_pad(5, press[1])
		else:
			_key(press[1])
		_ticks(1)
		var lit := _painted(await _picture(), plate, tint)
		if not game.guide or drill.at != move or drill.who != press[2] or lit < before + 1500:
			_fail("P%d's button must turn the page to move %d: move %d by P%d, %d and then %d pixels in their color" % [press[2] + 1, move, drill.at, drill.who + 1, before, lit])
		_ticks(40)
		if not lobby.cast.there(press[2]):
			_fail("The fighter of P%d must show move %d" % [press[2] + 1, move])
	var image := await _picture()
	var left := _painted(image, asks, Main.Ui.Look.GOLD[1])
	if asked < 300 or left > asked / 10:
		_fail("The guide must ask for a button until somebody tries one: %d, then %d golden pixels" % [asked, left])
	for known: Array in [[Drill.Move.JUMP, 0], [Drill.Move.DROP, second]]:
		var ticked := _painted(image, Rect2i(_sign_of(known[0])), Main.Ui.Look.CREW[known[1]][0])
		if ticked < 80 or ticked > 500:
			_fail("Move %d must have a check in the color of P%d, who has tried it, but %d pixels have it" % [known[0], known[1] + 1, ticked])
	# Left alone, it goes on with the next one. Whoever dashed has sent a shot back.
	var turns: Array[int] = []
	var ball: Node3D = lobby._bolts.get_child(Bolts.MANY + second)
	var flies: Array[float] = []
	for i: int in 900:
		_ticks(1)
		if ball.visible:
			flies.append(ball.position.x)
		if not turns or turns.back() != drill.at:
			turns.append(drill.at)
	if turns != [Drill.Move.DASH, Drill.Move.BRO, Drill.Move.BACK]:
		_fail("After the dash the others must come in turn, not %s" % [turns])
	if flies.size() < 10 or flies[-1] - flies[0] < 1.0:
		_fail("With Return to Sender the dash must send the shot back, in that player's colour: %s" % [flies])
	# The one who shoots has the marker of a match over their head.
	var says: Array[Array] = []
	_click(_sign_of(Drill.Move.SHOOT).get_center())
	_ticks(20)
	_click(Vector2(640, 300))
	for i: int in 120:
		_ticks(1)
		if not says or says.back() != [drill.tag.ammo, drill.tag.holds, drill.tag.gun_left]:
			says.append([drill.tag.ammo, drill.tag.holds, drill.tag.gun_left])
	var kinds := Main.Ui.MatchHud.Marks.Marker.Holds
	if says.slice(-3) != [[2, kinds.SHOTS, false], [1, kinds.SHOTS, false], [0, kinds.FISTS, false]]:
		_fail("The marker of the one who shoots must count down to a fist: %s" % [says])
	# Two quick clicks are the two shots. The second one goes on from the first instead of starting over.
	_ticks(30)
	_click(Vector2(640, 300))
	var page := drill.turn
	_ticks(8)
	_click(Vector2(640, 300))
	_ticks(8)
	if drill.turn != page or drill.tag.ammo:
		_fail("Two quick clicks must be two shots, but %d are left on page %d, which was %d" % [drill.tag.ammo, drill.turn, page])
	var loud := game.muted
	_key(KEY_M)
	if game.muted == loud or not game.guide:
		_fail("M must switch the sound in the guide too")
	_key(KEY_M)
	_leave_guide(5)
	if game.guide:
		_fail("Holding B must close the guide")
	_ticks(120)
	var moves: Variant = lobby.moves
	for part: Node3D in [moves._pillar.node, moves._plank.node, moves._rock.node, moves._gift, moves._wind, moves._beam]:
		if part.visible:
			_fail("Nothing from the guide may stay once it is closed, but %s does" % part)
	if lobby.canyon.sunk > 0.0:
		_fail("The ledge must come up again once the guide is closed")
	game.rules.bro_fu = false
	game.rules.rally = false
	_key(KEY_H)
	_ticks(30)
	_key(KEY_E)
	if Drill.Move.BRO in drill.stops() or drill.at == Drill.Move.BRO:
		_fail("Without the Bro-Fu there must be nothing to try")
	_key(KEY_SPACE)
	var gains := false
	for i: int in 330:
		_ticks(1)
		gains = gains or drill.gain < 1.0
	if not gains:
		_fail("Without Return to Sender a dash through a shot must be worth a shot")
	_key(KEY_H)
	_play()
	_ticks(110)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_H)
	_ticks(2)
	if not game.guide or game.hud._staged():
		_fail("Over a paused match the guide must do without fighters")
	# There every move has a row of its own, which lights up.
	var row := Rect2i(Rect2(Main.Hud.GuidePage.SHEET + Vector2(0, Main.Hud.GuidePage.ROW.y + 14), Main.Hud.GuidePage.ROW))
	var dark := _painted(await _picture(), row, Main.Ui.Look.CLOUD)
	_key(KEY_W)
	_ticks(1)
	var bright := _painted(await _picture(), row, Main.Ui.Look.CLOUD)
	if bright < dark + 10000:
		_fail("Over a paused match the row of a jump must light up: %d, then %d bright pixels" % [dark, bright])


# Where the guide has the sign of a move.
func _sign_of(move: int) -> Rect2:
	var list: Array[int] = game.hud.drill.stops()
	return Main.Hud.GuidePage._box(list.find(move), list.size())


# A click on a sign turns the guide to its move, and Enter or Start to the next one. That's no try at anything.
func _signs() -> void:
	_fresh_3d()
	_key(KEY_H)
	_ticks(30)
	var drill: Drill = game.hud.drill
	var seen: Array[int] = []
	for turn: Callable in [_click.bind(_sign_of(Drill.Move.DASH).get_center()), _key.bind(KEY_ENTER), _pad.bind(5, JOY_BUTTON_START), _key.bind(KEY_ENTER)]:
		turn.call()
		seen.append(drill.at)
	if seen != [Drill.Move.DASH, Drill.Move.BRO, Drill.Move.BACK, Drill.Move.MOVE] or drill.tried.min() < INF:
		_fail("A click on the dash, Enter, Start and Enter must show moves 5, 6, 7 and 0 and try nothing, not %s" % [seen])
	# Whoever has run out of the picture is back as soon as somebody tries something else.
	var model: Node3D = game.hud._lobby.cast.hire(drill.who).model
	for i: int in 200:
		_ticks(1)
		if drill.played > 0.0 and absf(model.position.x) > 19.0:
			break
	var out := model.position.x
	_key(KEY_W)
	_ticks(2)
	if absf(out) < 19.0 or absf(model.position.x) > 9.0:
		_fail("A runner at %.1f must jump in the picture, not at %.1f" % [out, model.position.x])


# In the guide a dash goes where the one who tries it points, even if they do that a moment later, and to the middle if
# they don't. Up, their fighter gets the prize.
func _where_to() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_H)
	_ticks(30)
	var drill: Drill = game.hud.drill
	var goes := func(what: String, way: Vector2) -> void:
		if not drill.dashes.is_equal_approx(way):
			_fail("%s must be a dash to %s, not to %s" % [what, way, drill.dashes])
	_key(KEY_D)
	for i: int in 60:
		_ticks(1)
		if game.hud._lobby.cast.hire(0).model.position.x > 10.0:
			break
	_key(KEY_SPACE)
	goes.call("Dash alone, on the right", Vector2.LEFT)
	# After that dash a prize hangs there. It has a plate of its own, because the caption still says how to dash.
	for i: int in 200:
		_ticks(1)
		if drill.hung > 0.3:
			break
	var plate := _painted(await _picture(), Rect2i(Vector2i(drill.prize) + Vector2i(64, -19), Vector2i(240, 38)), Main.Ui.Look.GOLD[1])
	if drill.extra or plate < 3000:
		_fail("The prize must have its own plate and the caption be about the dash: caption %d, %d golden pixels" % [drill.extra, plate])
	_press(KEY_W, true)
	_key(KEY_SPACE)
	goes.call("W and Dash", Vector2.UP)
	_press(KEY_W, false)
	_ticks(30)
	var suit: int = game.hud._lobby.cast.hire(0).model.figure.suit
	if suit != Moves.Gift.SUIT:
		_fail("Whoever dashes up in the guide must get what hangs there, not suit %d" % suit)
	_key(KEY_SPACE)
	_ticks(2)
	_key(KEY_S)
	goes.call("S right after Dash", Vector2.DOWN)
	if drill.tried[Drill.Move.DROP] < INF:
		_fail("Down right after Dash belongs to the dash, and is no drop of its own")
	_axis(5, JOY_AXIS_LEFT_X, -0.7)
	_axis(5, JOY_AXIS_LEFT_Y, -0.7)
	_pad(5, JOY_BUTTON_B)
	goes.call("A stick up to the left and Dash", Vector2(-1, -1).normalized())
	game.rules.dash_ways = false
	_key(KEY_H)
	_ticks(1)
	_key(KEY_H)
	_ticks(1)
	_press(KEY_W, true)
	_key(KEY_SPACE)
	goes.call("With the rule off, W and Dash", Vector2(drill.inward, 0))
	_press(KEY_W, false)


# Whatever somebody tries in the guide can be heard, one sound for each thing their fighter does. The fighters who take
# turns by themselves are quiet.
func _tried_out_loud() -> void:
	var slashes := _click.bind(Vector2(640, 300))
	for swords: bool in [false, true]:
		_fresh_3d(swords)
		for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_H]:
			_key(key)
		var heard: Array[String] = []
		game.hud.acted.connect(func(kind: StringName, _id: int, _at: Vector2, _value: int) -> void: heard.append(kind))
		var turns := {}
		for i: int in 600:
			_ticks(1)
			turns[game.hud.drill.who] = true
		if heard:
			_fail("Nobody has tried anything in the guide yet, but it sounds like %s" % [heard])
		if turns.size() < 3:
			_fail("Until somebody presses a button everybody must get a turn, not just %s" % [turns.keys()])
		for one: Array in [
			[_key.bind(KEY_E), "sling stick fetch"], [slashes, "slash slash disarm lost stick slash cut"],
			[_key.bind(KEY_W), "jump flip land jump kick land"], [_key.bind(KEY_S), "jump land land jump dive boop stick land"],
			[_key.bind(KEY_SPACE), "dash land sling dash dodge"],
			[_click.bind(_sign_of(Drill.Move.PUNCH).get_center()), "punch sock stick fetch"],
		] if swords else [
			[_key.bind(KEY_W), "jump flip land jump kick land"], [_key.bind(KEY_S), "jump land land jump dive thud"],
			[_key.bind(KEY_SPACE), "dash dash pickup dash land dash rally"], [_key.bind(KEY_E), "offer answer beam"],
			[slashes, "cast dig cast throw windup punch"],
		]:
			heard.clear()
			one[0].call()
			_ticks(330)
			if " ".join(heard) != one[1]:
				_fail("A move in the guide %s swords must sound like %s, not %s" % ["with" if swords else "without", one[1], " ".join(heard)])
		if not swords:
			continue
		# Whoever hammers a button gets to see all of it, too: no head comes off before the sword, and nobody throws again before
		# they have it back.
		for one: Array in [
			[Drill.Move.SHOOT, slashes, ["disarm", "cut"]], [Drill.Move.BRO, _key.bind(KEY_E), ["sling", "fetch"]],
			[Drill.Move.PUNCH, slashes, ["sock"]],
		]:
			heard.clear()
			_click(_sign_of(one[0]).get_center())
			for i: int in 30:
				one[1].call()
				_ticks(7)
			var told := heard.filter(func(kind: String) -> bool: return kind in one[2])
			var turned := range(told.size()).all(func(i: int) -> bool: return told[i] == one[2][i % one[2].size()])
			if told.size() < one[2].size() or not turned:
				_fail("Hammering the button of move %d must show %s in turn, not %s" % [one[0], one[2], told])


# In the sword game the guide is about swords: it begins with a slash, and whatever a player presses shows what it does there. A
# slash without a sword is a punch, and down only says where a jump goes.
func _sword_moves() -> void:
	_fresh_3d(true)
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_H)
	_ticks(60)
	var drill: Drill = game.hud.drill
	var page := Main.Hud.GuidePage
	var second := game.controls.seat_of(5)
	if drill.at != Drill.Move.SHOOT:
		_fail("With swords the guide must begin with a slash, not with move %d" % drill.at)
	for cuts: bool in [true, false]:
		game.rules.disarms = cuts
		for move: int in drill.stops():
			drill.pick(move)
			for tip: Array in page.tips(drill, game.rules):
				for word: String in ["SHOT", "SHOOT", "GUN", "AIM", "CRATE"]:
					if word in tip[1] or word in page.named(move):
						_fail("Nobody has a gun, but move %d says %s: %s" % [move, page.named(move), tip[1]])
	var shows := func(what: String, move: int, id: int) -> void:
		if drill.at != move or drill.who != id:
			_fail("%s must show move %d by P%d, not move %d by P%d" % [what, move, id + 1, drill.at, drill.who + 1])
	for press: Array in [
			["E", _key.bind(KEY_E), Drill.Move.BRO, 0], ["A click", _click.bind(Vector2(640, 300)), Drill.Move.SHOOT, 0],
			["W", _key.bind(KEY_W), Drill.Move.JUMP, 0], ["Space", _key.bind(KEY_SPACE), Drill.Move.DASH, 0],
			["Y", _pad.bind(5, JOY_BUTTON_Y), Drill.Move.BRO, second], ["B", _pad.bind(5, JOY_BUTTON_B), Drill.Move.SHOOT, second],
			["A", _pad.bind(5, JOY_BUTTON_A), Drill.Move.JUMP, second], ["X", _pad.bind(5, JOY_BUTTON_X), Drill.Move.DASH, second]]:
		_ticks(100)
		press[1].call()
		shows.callv([press[0]] + press.slice(2))
		if drill.at == Drill.Move.BRO:
			var says: String = page.tips(drill, game.rules)[0][1]
			if ("POINT" if press[3] == 0 else "STEER") not in says:
				_fail("P%d must read how they aim a throw themselves, not %s" % [press[3] + 1, says])
	# Right after a dash they would still turn that.
	_ticks(100)
	var turn := drill.turn
	_axis(5, JOY_AXIS_RIGHT_X, 1.0)
	_axis(5, JOY_AXIS_LEFT_Y, 1.0)
	_pad_press(5, JOY_BUTTON_DPAD_DOWN, true)
	if drill.turn != turn:
		_fail("The right stick and down alone do nothing in a match, but here they show move %d" % drill.at)
	_pad(5, JOY_BUTTON_A)
	shows.call("Down and A", Drill.Move.DROP, second)
	_axis(5, JOY_AXIS_LEFT_Y, 0.0)
	_key(KEY_W)
	_ticks(100)
	_pad(5, JOY_BUTTON_A)
	shows.call("Down on the D-pad and A", Drill.Move.DROP, second)
	_pad_press(5, JOY_BUTTON_DPAD_DOWN, false)
	_pad(5, JOY_BUTTON_A)
	shows.call("A alone", Drill.Move.JUMP, second)
	_click(_sign_of(Drill.Move.PUNCH).get_center())
	_pad(5, JOY_BUTTON_B)
	shows.call("B while the punch is on show", Drill.Move.PUNCH, second)
	_key(KEY_H)
	game.rules.disarms = true
	_play()
	_ticks(110)
	_key(KEY_ESCAPE)
	_ticks(30)
	_key(KEY_H)
	_ticks(2)
	# Over a paused match every move has a row, and what to know about them is below.
	var row := Rect2i(Rect2(page.SHEET + Vector2(0, drill.stops().find(Drill.Move.JUMP) * page.NEXT_ROW), page.ROW))
	var dark := _painted(await _picture(), row, Main.Ui.Look.CLOUD)
	_key(KEY_W)
	_ticks(1)
	var bright := _painted(await _picture(), row, Main.Ui.Look.CLOUD)
	if not game.guide or bright < dark + 10000:
		_fail("Over a paused match the row of a jump must light up: %d, then %d bright pixels" % [dark, bright])


# Whichever bro acts all of that out, nothing is in the way of a face: no tag, no sword in front of it, and not the signs above when
# somebody jumps. Everybody has a sword to lose, whoever tries a move has theirs back at the end, and nothing stays once the guide
# is closed.
func _sword_scenes() -> void:
	for who: int in Roster.LIST.size():
		Lineup.FighterModel.cast.assign([who, who, who, who])
		_fresh_3d(true)
		_key(KEY_H)
		_ticks(60)
		var drill: Drill = game.hud.drill
		var cast: Variant = game.hud._lobby.cast
		var swords: Array = game.hud._lobby.moves._swords
		var signs := _sign_of(Drill.Move.MOVE).end.y
		var bro: String = Roster.LIST[who].name
		for press: Callable in [
				_click.bind(Vector2(640, 300)), _key.bind(KEY_E), _click.bind(_sign_of(Drill.Move.PUNCH).get_center()), _key.bind(KEY_W),
				_key.bind(KEY_SPACE), _key.bind(KEY_S)]:
			press.call()
			var had := {}
			for look: int in 200:
				_ticks(3)
				var when := "%.2f s into move %d as %s" % [drill.played, drill.at, bro]
				for id: int in 4:
					var actor: Variant = cast.hire(id)
					if not cast.there(id) or not actor.model.visible or actor.act == Lineup.Act.KO:
						continue
					had[id] = had.get(id, false) or actor.model.figure.armed > 0.5
					var head := _head(actor.model).grow(-3)
					if head.position.y < signs:
						_fail("%s, the head at %s is behind the signs" % [when, head])
					if drill.tagged > 0.0 and drill.tag.box().intersects(head):
						_fail("%s, the tag at %s is over the head at %s" % [when, drill.tag.box(), head])
					if actor.act == Lineup.Act.FLUNG:
						# Upside down for a moment.
						continue
					for sword: Node3D in swords:
						if not sword or not sword.visible or sword.global_position.z < actor.model.global_position.z:
							continue
						for part: int in 9:
							var spot := sword.global_transform * Vector3(part * 0.1, 0, 0)
							if head.has_point(game.stage.camera.unproject_position(spot)):
								_fail("%s, a loose sword is in front of the head at %s" % [when, head])
								break
				if drill.lasts > 0.0 and drill.played >= drill.lasts:
					break
			if cast.hire(drill.who).model.figure.armed < 1.0:
				_fail("Whoever has tried move %d as %s must have a sword at the end" % [drill.at, bro])
			if false in had.values():
				_fail("Everybody in move %d as %s must have a sword at some point, but only these do: %s" % [drill.at, bro, had])
		_key(KEY_H)
		_ticks(120)
		for id: int in 4:
			if (swords[id] and swords[id].visible) or cast.hire(id).model.figure.armed < 1.0:
				_fail("Once the guide is closed everybody must have their sword in their hand, but P%d doesn't as %s" % [id + 1, bro])
	Lineup.FighterModel.cast.clear()


# On the pages in the canyon every block is a choice to click, and its sign is lit while it is on.
func _block_pages() -> void:
	_fresh_3d()
	_key(KEY_ENTER)
	var table := Choose.buttons(Controls.Page.MODE)
	for i: int in [3, 0, 1]:
		_click(Row.box(i, Series.Mode.size(), Row.MODES).get_center())
		if game.rules.mode != i:
			_fail("A click on the block of mode %d picked mode %d" % [i, game.rules.mode])
	_click(table[KEY_D].get_center())
	_pad(0, JOY_BUTTON_DPAD_RIGHT)
	_click(table[KEY_A].get_center())
	if game.rules.mode != 2:
		_fail("Two steps on and one back from mode 1 must end at 2, not %d" % game.rules.mode)
	_click(table[KEY_ESCAPE].get_center())
	if game.page != Controls.Page.TITLE:
		_fail("The mode page's arrow must lead back to the title")
	_key(KEY_ENTER)
	_click(table[KEY_ENTER].get_center())
	if game.page != Controls.Page.FIGHTERS:
		_fail("NEXT must lead from the modes to the fighters")
	_key(KEY_ENTER)
	table = Choose.buttons(Controls.Page.MODIFIERS)
	var worlds := Rules.WORLD_NAMES.size() - 1
	var flip := Row.box(2, worlds, Row.WORLDS)
	var plate := Rect2i(int(flip.get_center().x) - 40, 340, 80, 80)
	for click: Array in [[flip, false], [table[KEY_SPACE], true]]:
		_click(click[0].get_center())
		_ticks(60)
		if (game.rules.worlds & 1 << 2 != 0) != click[1]:
			_fail("A click must switch the modifier %s" % ("on" if click[1] else "off"))
		var image := await _picture()
		var white := 0
		for y: int in range(plate.position.y, plate.end.y):
			for x: int in range(plate.position.x, plate.end.x):
				var color := image.get_pixel(x, y)
				white += int(color.v > 0.9 and color.s < 0.15)
		if (white > 1500) != click[1]:
			_fail("The sign must be %s: %d white pixels" % ["lit" if click[1] else "dark", white])
	for i: int in worlds:
		_click(Row.box(i, worlds, Row.WORLDS).get_center())
		_ticks(40)
		var lit := game.rules.worlds & 1 << i != 0
		var image := await _picture()
		if _painted(image, Rect2i(Choose.bubble(Controls.Page.MODIFIERS, i)), Choose.Look.PAPER) < 600:
			_fail("The fighter must say what modifier %d does" % (i + 1))
		var corner := Vector2i(game.hud._lobby.modifiers.blocks[i].corner())
		var green := _painted(image, Rect2i(corner - Vector2i(18, 18), Vector2i(36, 36)), Choose.Look.GOOD)
		if (green > 300) != lit:
			_fail("Modifier %d is %s, but its tick has %d green pixels" % [i + 1, "on" if lit else "off", green])
	_click(table[KEY_ENTER].get_center())
	if not game.series:
		_fail("FIGHT! must start the match")


# On the fighters page an open stone is there to take, and the seat someone chose has its own buttons.
# Everything works with the mouse alone.
func _line_up() -> void:
	_fresh_3d()
	for i: int in 2:
		_key(KEY_ENTER)
	var inputs: Controls = game.controls
	var place := func(slot: int) -> void: _click(Vector2(Lineup.PLACES[slot], 300))
	var press := func(key: Key) -> void: _click(Fighters.buttons(inputs, 2)[key].get_center())
	var leave := func(slot: int) -> void:
		for chip: Fighters.Seats.Chip in Fighters.chips(inputs, 2):
			if chip.slot == slot and chip.key == KEY_G:
				_click(chip.box.get_center())
				return
		_fail("Stone %d has no button to leave" % (slot + 1))
	place.call(2)
	_seated([-4, -4, -2, -4], "a click on the third stone")
	_ticks(100)
	var image := await _picture()
	var row := Fighters.order(inputs, 2)
	for slot: int in 4:
		# On the first stone stands whoever clicked, and on the second the computer player they are up against. On
		# the third somebody can join, and its shape has their colour.
		var box := Rect2i(int(Lineup.PLACES[slot]) - 60, 200, 120, 220)
		var flat := [_painted(image, box, Lineup.invites(row[slot]), 3), _painted(image, box, Lineup.OPEN, 3)]
		# The mouse is still on the third one, so that plus is lit.
		var plus := _painted(image, box, Choose.Look.HOT if slot == 2 else Choose.Look.PAPER)
		if (flat[0] > 2000) != (slot == 2) or (flat[1] > 2000) != (slot == 3) or (plus > 1000) != (slot >= 2):
			_fail("Stone %d must show %s: %d pixels in its colour, %d in the open one's and %d of a plus" % [slot + 1, ["a fighter", "a fighter", "who can join", "that it's open"][slot], flat[0], flat[1], plus])
	for step: Array in [[KEY_D, 1], [KEY_A, 0]]:
		_key(step[0])
		if inputs.cursor != step[1]:
			_fail("%s must go to the next stone, where seat %d stands, not %d" % [OS.get_keycode_string(step[0]), step[1], inputs.cursor])
	press.call(KEY_A)
	_key(KEY_C)
	_seated([-4, -4, -2, -3], "one step back and C on the computer player who was there already")
	press.call(KEY_C)
	_seated([-3, -4, -2, -3], "+ CPU on the third stone")
	place.call(2)
	press.call(KEY_C)
	_seated([-4, -4, -2, -3], "- CPU")
	_pad(5, JOY_BUTTON_A)
	place.call(2)
	_pad(6, JOY_BUTTON_A)
	_seated([5, -4, -2, 6], "a gamepad's button on the open third stone, and another's on the computer player")
	for i: int in 3:
		leave.call(0)
	_seated([-4, -4, -4, -4], "LEAVE for all three")
	press.call(KEY_ENTER)
	_seated([-2, -4, -4, -3], "NEXT with nobody in")
	if game.page != Controls.Page.MODIFIERS:
		_fail("NEXT must lead from the fighters to the modifiers")
	_key(KEY_ESCAPE)
	press.call(KEY_T)
	_seated([-2, -3, -3, -3], "2 VS 2")
	leave.call(0)
	place.call(0)
	press.call(KEY_F)
	_seated([-4, -3, -3, -2], "LEAVE, and JOIN on the first computer player")
	press.call(KEY_T)
	for pad: int in [5, 6, 7]:
		_pad(pad, JOY_BUTTON_A)
	_seated([5, 6, 7, -2], "three gamepads in a row at a full table")
	for slot: int in [3, 2]:
		leave.call(slot)
	var before: Series.Mode = game.rules.mode
	press.call(KEY_TAB)
	if game.rules.mode == before:
		_fail("The plate with the game on it must change the game")
	press.call(KEY_ESCAPE)
	if game.page != Controls.Page.MODE:
		_fail("The fighters page's arrow must lead back to the modes")


# On the fighters page of the sword game, nothing is in the way of anything else, least of all of a face. That goes for each bro on
# any stone, whoever plays them and wherever somebody new goes, and for all they do while they stand there: Major Broblem only
# raises his head after 4 s.
func _faces() -> void:
	for who: int in Roster.LIST.size():
		Lineup.FighterModel.cast.assign([who, who, who, who])
		_fresh_3d(true)
		for i: int in 2:
			_key(KEY_ENTER)
		var bro: String = Roster.LIST[who].name
		for sources: Array in SEATED:
			var free := range(4).filter(func(id: int) -> bool: return sources[id] in [Controls.CPU, Controls.EMPTY, Fighters.KEPT])
			game.controls.pads.clear()
			for id: int in 4:
				var seat: Controls.Seat = game.controls.seats[id]
				var kept: bool = sources[id] == Fighters.KEPT
				seat.assign(Controls.CPU if kept else sources[id])
				seat.returning_source = 40 + id if kept else Controls.EMPTY
				if kept or sources[id] >= 0:
					game.controls.pads.append(40 + id if kept else sources[id])
			for alone: bool in [false, true]:
				if alone and Controls.EMPTY in sources:
					break
				game.rules.solo = alone
				_ticks(60)
				for chosen: int in free if free else [0]:
					game.controls.cursor = chosen
					_ticks(30)
					_clear_page("%s as everybody, seats %s%s and seat %d next" % [bro, sources, " who fight alone" if alone else "", chosen + 1])
		for look: int in 20:
			_ticks(21)
			_clear_page("%s as everybody, %.1f s later" % [bro, (look + 1) * 0.35])
		await _picture()
	Lineup.FighterModel.cast.clear()


func _clear_page(when: String) -> void:
	var inputs: Controls = game.controls
	var lineup: Lineup = game.hud._lobby.lineup
	var small := Fighters.chips(inputs, 2)
	var table := Fighters.buttons(inputs, 2)
	var found := {}
	for key: Key in table:
		# The arrows are on the sign that F is for, and C is one of the small ones.
		if key not in [KEY_A, KEY_D, KEY_C]:
			found["the button for " + OS.get_keycode_string(key)] = table[key]
	for chip: Fighters.Seats.Chip in small:
		found["P%d's own button" % (chip.id + 1)] = chip.box
	var names := Fighters._bills(inputs, 2)
	for id: int in names:
		found["P%d's name" % (id + 1)] = names[id]
	for slot: int in 4:
		var id: int = lineup.order[slot]
		var source := Fighters._who(inputs, id)
		if source == Controls.EMPTY and id not in Fighters.stand_ins(inputs, 2):
			continue
		var middle := Fighters._place(lineup, slot, small)
		var tag := Fighters._tag(id, middle, source)
		var tall := Fighters.STONES[int(Fighters._person(source))]
		found["P%d's mark" % (id + 1)] = Rect2(tag.position.x, middle.y - tall, tag.size.x, tall * 2.0)
		var model := lineup.cast.hire(id).model
		var head := _head(model)
		if head.size.y < 30.0 or not lineup.cast.there(id):
			_fail("With %s, P%d must stand on stone %d, with a head at %s" % [when, id + 1, slot + 1, head])
		# Whoever turns round comes past the camera for a tenth of a second, and his hair may touch his mark then.
		if model._turn >= 1.0:
			found["P%d's head" % (id + 1)] = head
	var things := found.keys()
	for i: int in things.size():
		var own: Rect2 = found[things[i]]
		if not Rect2(0, 0, 1280, 720).encloses(own):
			_fail("With %s, %s at %s should be on the screen" % [when, things[i], own])
		for k: int in i:
			if own.intersects(found[things[k]]):
				_fail("With %s, %s at %s should be clear of %s at %s" % [when, things[i], own, things[k], found[things[k]]])


# Where the head of somebody in the menus is on the screen. The ends of a headband aren't his face, and a mouth that he isn't
# using right now lies somewhere inside him.
func _head(model: Lineup.FighterModel) -> Rect2:
	var boxes: Array = model._parts[0].mesh.get_meta(&"boxes")
	var owners := model.figure.pieces()
	for trail: Lineup.Physique.Trail in model.figure.trails:
		for link: int in trail.spots.size() - 1:
			owners[trail.first + link] = -1
	var head := Rect2()
	for bone: int in mini(boxes.size(), owners.size()):
		var box: AABB = boxes[bone]
		var used := not is_zero_approx(model.figure.bones[bone].basis.determinant())
		if owners[bone] == Lineup.Physique.SKULL and box.has_volume() and used:
			for corner: int in 8:
				var at: Vector2 = game.stage.camera.unproject_position(model.global_transform * model.spot(bone, box.get_endpoint(corner)))
				head = head.expand(at) if head.position else Rect2(at, Vector2.ZERO)
	return head


# In the sword game, left and right make whoever is in somebody else, and so does the mouse, on the arrows beside his name or on
# himself. He stands there at once, and soon as big as before. Where somebody new goes is still to choose, with the arrows at the
# ends of their sign, and the robot's button fills every place before it takes anybody out.
func _who_they_are() -> void:
	_fresh_3d(true)
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_ticks(100)
	var inputs: Controls = game.controls
	var line: Lineup = game.hud._lobby.lineup
	var box: Rect2 = Fighters._bills(inputs, 2)[0]
	var tall: float = line.cast.hire(0).model.scale.y
	var arrow := Vector2(box.size.x * 0.5 - Fighters.TURN, 0)
	for step: Array in [
			["D", _key.bind(KEY_D), 1], ["a click on the arrow on the left", _click.bind(box.get_center() - arrow), -1],
			["a click on the arrow on the right", _click.bind(box.get_center() + arrow), 1],
			["a click on him", _click.bind(Vector2(Lineup.PLACES[0], 330)), 1]]:
		var expected := posmod(inputs.bros[0] + step[2], Roster.LIST.size())
		var chosen := inputs.cursor
		step[1].call()
		_ticks(1)
		var shown: int = line.cast.hire(0).model.bro
		var fresh: float = line.cast.hire(0).model.scale.y
		_ticks(30)
		var grown: float = line.cast.hire(0).model.scale.y
		if [inputs.bros[0], shown, inputs.cursor] != [expected, expected, chosen] or fresh < tall * 0.5 or absf(grown - tall) > 0.01:
			_fail("After %s P1 must be bro %d and the place that's next still %d, not %d (on the stone %d) and %d, and %.2f tall, not %.2f and then %.2f" \
				% [step[0], expected, chosen, inputs.bros[0], shown, inputs.cursor, tall, fresh, grown])
	var everybody := inputs.bros.duplicate()
	everybody.sort()
	if everybody != [0, 1, 2, 3]:
		_fail("While one person chooses, the other three must make way, so that each bro is there once: %s" % [inputs.bros])
	var image := await _picture()
	if _painted(image, Rect2i(box), Choose.Look.PAPER) < 150:
		_fail("The name of P1's bro must be below his feet, at %s" % box)
	var before := inputs.bros.duplicate()
	var places := [Fighters.newcomer(inputs)]
	for way: int in [1, -1]:
		var call: Rect2 = Fighters.buttons(inputs, 2)[KEY_F]
		_click(call.get_center() + Vector2(call.size.x * 0.5 - Fighters.TURN, 0) * way)
		places.append(Fighters.newcomer(inputs))
	if places[1] == places[0] or places[2] != places[0] or inputs.bros != before:
		_fail("The arrows on the sign must lead to another place and back, not to %s, and change nobody: %s, then %s" % [places, before, inputs.bros])
	_pad(5, JOY_BUTTON_A)
	var many: Array[int] = []
	for press: int in 5:
		_pad(5, JOY_BUTTON_RIGHT_SHOULDER)
		many.append(inputs.lineup().size())
	if many != [3, 4, 3, 2, 3]:
		_fail("With two people in, RB must fill the table and then empty it again, so that 3, 4, 3, 2 and 3 are in, not %s" % [many])


func _seated(expected: Array, after: String) -> void:
	var found: Array = game.controls.seats.map(func(seat: Controls.Seat) -> int: return seat.source)
	if found != expected:
		_fail("After %s the seats must hold %s, not %s" % [after, expected, found])


# At a full table the sign says to take over, and a newcomer gets the computer player it stands at. It never
# stands at a person, who just gets greeted by a click.
func _take_over() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	var inputs: Controls = game.controls
	if Fighters.takes_over(inputs, 2):
		_fail("An open place is there to join, not to take over")
	_key(KEY_T)
	_seated([-2, -3, -3, -3], "F and T")
	var greeted: Array[int] = []
	inputs.seat_identified.connect(func(id: int) -> void: greeted.append(id))
	_click(Vector2(Lineup.PLACES[0], 300))
	if greeted != [0] or Fighters.newcomer(inputs) == 0:
		_fail("A click on a person must greet them and leave the sign alone (greeted %s)" % [greeted])
	inputs.cursor = 0 # A match can end with it there.
	for step: Array in [[KEY_D, 3], [KEY_D, 2], [KEY_A, 3]]:
		_key(step[0])
		if Fighters.newcomer(inputs) != step[1] or not Fighters.takes_over(inputs, 2):
			_fail("%s must bring the sign to the computer player on seat %d, not %d" % [OS.get_keycode_string(step[0]), step[1], Fighters.newcomer(inputs)])
	inputs.cursor = 0
	var next := Fighters.newcomer(inputs)
	_pad(5, JOY_BUTTON_A)
	if next < 0 or inputs.seats[next].source != 5:
		_fail("A new gamepad must take over from the computer player the sign is at, seat %d" % next)


# With four in, the button for teams is a switch between two against two and everyone for themselves. The line-up shows
# which of them it is, and the match goes by it. A newcomer's first press only lets them in. What nobody can use goes: the
# arrows with fewer than two places to choose from, and the keys while everyone uses a gamepad.
func _on_their_own() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	var inputs: Controls = game.controls
	var line: Lineup = game.hud._lobby.lineup
	var flip := func() -> void: _click(Fighters.buttons(inputs, 2)[KEY_T].get_center())
	flip.call()
	_seated([-2, -3, 5, -3], "F, a gamepad's button and 2V2")
	if not Fighters.buttons(inputs, 2).has(KEY_A):
		_fail("Two people can choose which computer player a third one takes over from")
	# Whether they fight alone, who is on which seat then, and the seats from left to right.
	for turn: Array in [[true, [-2, -3, 5, -3], [0, 2, 3, 1]], [false, [-2, 5, -3, -3], [0, 2, 1, 3]], [true, [-2, 5, -3, -3], [0, 1, 3, 2]]]:
		flip.call()
		_ticks(20)
		_seated(turn[1], "a click on the switch")
		# Three signs between neighbors, or only the big one for two teams, with the moon and the sun.
		if game.rules.solo != turn[0] or line.order != turn[2] or line._gaps() != (7 if turn[0] else 8) or line._emblems[0].up == turn[0]:
			_fail("The page must show %s: the rule says %s, seats %s, signs %d" % ["four who fight alone" if turn[0] else "two teams", game.rules.solo, line.order, line._gaps()])
		var stands := Lineup.Canyon.ORIGIN.x + line.stones[1].position.x * Lineup.Stage.UNIT
		if absf(stands - Lineup.across(1, not turn[0])) > 0.5:
			_fail("The second stone must slide to its place, not to %d" % stands)
		var image := await _picture()
		for half: int in 2:
			var light := _painted(image, Rect2i(Fighters.HALVES[half]), Choose.Look.CLOUD)
			if (light > 3000) != (turn[0] == (half == 1)):
				_fail("The switch must be lit on the %s, but its half %d has %d light pixels" % ["right" if turn[0] else "left", half + 1, light])
	_pad(6, JOY_BUTTON_DPAD_UP)
	if not game.rules.solo or inputs.seat_of(6) < 0:
		_fail("A new gamepad's first press must only let it in")
	_ticks(1)
	if Fighters.buttons(inputs, 2).has(KEY_A) or Menu.presses(KEY_T, Menu.Icon.UP).size() != 2:
		_fail("With three people in there must be no arrows, and the keys must stay because one of them uses the keyboard")
	# However they stand, the sign for the fourth leaves everyone's own button free.
	for alone: bool in [false, true]:
		_click(Vector2(Fighters.SWITCH.get_center().x, Fighters.TAB - 12.0))
		if game.rules.solo != alone:
			_fail("A click on the tab must flip the switch")
		var offer: Rect2 = Fighters.buttons(inputs, 2)[KEY_F]
		for chip: Fighters.Seats.Chip in Fighters.chips(inputs, 2):
			if chip.key == KEY_G and chip.box.intersects(offer):
				_fail("TAKE OVER at %s covers the button P%d leaves with at %s" % [offer, chip.id + 1, chip.box])
	_key(KEY_G)
	for pad: int in [7, 8]:
		_pad(pad, JOY_BUTTON_A)
	_ticks(1)
	if line.stones.any(func(stone: Lineup.Plinth) -> bool: return stone.chosen) or Menu.presses(KEY_T, Menu.Icon.UP).size() != 1:
		_fail("With four gamepads in there must be no chosen place and no keys")
	_play()
	if not game.series or game.series.pairs or game.series.players.size() != 4:
		_fail("The match must be everyone for themselves")


# A computer player someone adds comes on top of those who stand there to make up the number, but not of one
# who hasn't come out yet.
func _company() -> void:
	for wait: int in [0, 100]:
		_fresh_3d()
		for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
			_key(key)
		if Fighters.order(game.controls, 2).find(Fighters.newcomer(game.controls)) != 2:
			_fail("Whoever joins next must have the place after the two who fight")
		_ticks(wait)
		_key(KEY_C)
		_seated([-2, -3, -4, -3 if wait else -4], "F, %d ticks and C" % wait)
		_pad(5, JOY_BUTTON_A)
		_seated([-2, -3, 5, -3 if wait else -4], "a gamepad's button after that")


# In the sword game, people set how good the computer players are where they add them. The switch is there while one of them
# fights: V and the right trigger go on to the next level, a click on a face picks that one, and it's there next time.
func _how_good() -> void:
	var path := "user://test-levels-%d.cfg" % OS.get_process_id()
	_fresh_3d(true)
	game.settings_path = path
	var inputs: Controls = game.controls
	for key: Key in [KEY_ENTER, KEY_V, KEY_ENTER, KEY_F]:
		_key(key)
	if game.rules.skill != Rules.Skill.TRY_HARD:
		_fail("V has nothing to do on the page before the fighters")
	_clear_switch("one person and the computer player they are up against")
	for expected: Rules.Skill in [Rules.Skill.CRACKED, Rules.Skill.CHILLER, Rules.Skill.TRY_HARD]:
		_key(KEY_V)
		await _graded(expected, "V")
	var over := Vector2(Fighters.LEVEL.get_center().x, Fighters.NAMED + 12.0)
	var under := Vector2(over.x, Fighters.TAB - 12.0)
	for step: Array in [
			[Fighters._part(0).get_center(), Rules.Skill.CHILLER], [Fighters._part(2).get_center(), Rules.Skill.CRACKED],
			[Fighters._part(1).get_center(), Rules.Skill.TRY_HARD], [Fighters._part(1).get_center(), Rules.Skill.CRACKED],
			[over, Rules.Skill.CHILLER], [under, Rules.Skill.TRY_HARD]]:
		_click(step[0])
		await _graded(step[1], "a click at %s" % step[0])
	_key(KEY_T)
	_clear_switch("three computer players in two teams")
	_key(KEY_T)
	_clear_switch("three computer players who fight alone")
	for id: int in [1, 2, 3]:
		inputs.seats[id].assign(Controls.EMPTY)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_V)
	if Fighters.buttons(inputs, 2).has(KEY_V) or game.rules.skill != Rules.Skill.TRY_HARD:
		_fail("Two people against each other have no computer players to change")
	_key(KEY_C)
	# A trigger sends many values on its way, but one squeeze is one press.
	for value: float in [0.3, 0.7, 1.0, 0.5, 0.9, 0.0]:
		_axis(5, JOY_AXIS_TRIGGER_RIGHT, value)
	await _graded(Rules.Skill.CRACKED, "one squeeze of the right trigger")
	for value: float in [0.7, 1.0, 0.0]:
		_axis(6, JOY_AXIS_TRIGGER_RIGHT, value)
	if inputs.seat_of(6) < 0:
		_fail("A new gamepad's trigger must let it in")
	await _graded(Rules.Skill.CRACKED, "a new gamepad's trigger, which only lets it in,")
	_pad(7, JOY_BUTTON_A)
	_key(KEY_V)
	if Fighters.buttons(inputs, 2).has(KEY_V) or game.rules.skill != Rules.Skill.CRACKED:
		_fail("Four people have no computer players to change")
	# The defaults of the settings leave what was chosen on this page, and nobody back in the game with guns.
	game.rules.still = true
	for key: Key in [KEY_O, KEY_R, KEY_R, KEY_ENTER]:
		_key(key)
	if game.settings or game.rules.still or not game.rules.swords or game.rules.skill != Rules.Skill.CRACKED:
		_fail("Back to the defaults must keep the sword game and how good the computer players are")
	DirAccess.remove_absolute(path)
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F, KEY_V]:
		_key(key)
	_ticks(1)
	if Fighters.buttons(game.controls, 2).has(KEY_V) or game.rules.skill != Rules.Skill.TRY_HARD or game.hud._lobby.lineup.level >= 0:
		_fail("Computer players with guns are all the same, so there must be no switch")


# The rules, the light on the switch and the file must agree on how good they are.
func _graded(expected: Rules.Skill, after: String) -> void:
	_ticks(20)
	var image := await _picture()
	var lit := range(3).filter(func(i: int) -> bool: return _painted(image, Rect2i(Fighters._part(i)), Choose.Look.CLOUD) > 1000)
	var kept := Rules.new()
	if game.rules.skill != expected or lit != [expected] or kept.read_from(game.settings_path) != OK or kept.skill != expected:
		_fail("After %s the computer players must be %s, not %s by the rules, %s on the switch and %s in the file" \
			% [after, Rules.SKILL_NAMES[expected], Rules.SKILL_NAMES[game.rules.skill], lit, Rules.SKILL_NAMES[kept.skill]])


# Nothing else to click on may be where that switch is.
func _clear_switch(when: String) -> void:
	_ticks(1)
	var table := Fighters.buttons(game.controls, 2)
	if not table.has(KEY_V):
		_fail("With %s there must be a switch for how good computer players are" % when)
		return
	var own: Rect2 = table[KEY_V]
	for key: Key in table:
		if key != KEY_V and own.intersects(table[key]):
			_fail("With %s the switch at %s covers the button for %s at %s" % [when, own, OS.get_keycode_string(key), table[key]])
	for chip: Fighters.Seats.Chip in Fighters.chips(game.controls, 2):
		if own.intersects(chip.box):
			_fail("With %s the switch at %s covers P%d's own button at %s" % [when, own, chip.id + 1, chip.box])


# Over a paused match everyone has a way out of their own, and somebody new takes over from the computer
# wherever the choice is. The score stays as bright as it was.
func _break_page() -> void:
	_fresh_3d()
	for key: Key in [KEY_ENTER, KEY_ENTER, KEY_F]:
		_key(key)
	_pad(5, JOY_BUTTON_A)
	_key(KEY_T)
	game.next_seed = 108
	_play()
	_ticks(110)
	var inputs: Controls = game.controls
	var score := Rect2i(game.hud._match.board.area())
	var bright := _painted(await _picture(), score, Main.Ui.Look.CREW[0][0])
	_pad(5, JOY_BUTTON_START)
	var signs := func() -> Dictionary:
		var found := {}
		for chip: Pause.Seats.Chip in Pause.chips(inputs):
			found[chip.id] = chip.key
		return found
	if Pause.buttons(inputs).has(KEY_ESCAPE) or KEY_G in signs.call().values():
		_fail("Whoever still presses a button from the fight must not leave with it")
	_ticks(30)
	var own := inputs.seat_of(5)
	var robots := inputs.lineup().filter(func(id: int) -> bool: return inputs.seats[id].source == Controls.CPU)
	var next := Pause.newcomer(inputs)
	var told := Pause.chips(inputs).filter(func(chip: Pause.Seats.Chip) -> bool: return chip.key == KEY_F and chip.caps)
	if inputs.cursor != own or robots.size() != 2 or signs.call() != { 0: KEY_G, own: KEY_G, robots[0]: KEY_F, robots[1]: KEY_F }:
		_fail("P%d paused, so they come first, and every computer player has a button: chosen %d, %s" % [own + 1, inputs.cursor, signs.call()])
	if told.size() != 1 or told[0].id != next:
		_fail("Only the button of the computer player who's next, seat %d, may say what to press" % next)
	var seen := _painted(await _picture(), score, Main.Ui.Look.CREW[0][0])
	if bright < 20 or absi(seen - bright) > bright * 0.1:
		_fail("The score must stay as bright during a break as it was: %d of its pixels, then %d" % [bright, seen])
	var press := func(id: int) -> void:
		for chip: Pause.Seats.Chip in Pause.chips(inputs):
			if chip.id == id:
				_click(chip.box.get_center())
	press.call(own)
	if inputs.seats[own].source != Controls.CPU or inputs.seats[0].source != Controls.WASD or game.pause_owner != Controls.EMPTY:
		_fail("A click on the button of whoever paused must hand over their fighter and open the break")
	_click(Vector2(Pause.places(inputs)[0], Pause.ROW))
	next = Pause.newcomer(inputs)
	_pad(6, JOY_BUTTON_A)
	if inputs.seats[0].source != Controls.WASD or inputs.seats[next].source != 6:
		_fail("Someone new must take over from the computer player with the lit button, seat %d" % next)
	var last: int = robots.filter(func(id: int) -> bool: return id != next)[0]
	press.call(last)
	if inputs.cursor != last or inputs.seats[last].source != Controls.CPU or inputs.seats[0].source != Controls.WASD:
		_fail("Whoever plays already only moves the offer with a click on another button")
	press.call(0)
	press.call(last)
	if inputs.seats[last].source != Controls.WASD or inputs.seats[0].source != Controls.CPU:
		_fail("Without a fighter, a click on a button must take that one, seat %d, not the one from before" % last)
	_click(Pause.buttons(inputs)[KEY_ENTER].get_center())
	if game.paused:
		_fail("A click on RESUME must end an open break")


# The paused page says which button each power-up works with, unless it works by itself or a computer has it.
func _kit_buttons() -> void:
	_open_air(0, false, true)
	var labels := []
	game.controls.seats[0].layout.reset()
	for perk: Perks.Perk in [Perks.Perk.GIANT, Perks.Perk.HOOK, Perks.Perk.TWIN]:
		var button := Pause._button(game.controls.seats[0], perk)
		labels.append(button.label if button else "")
	if labels != ["B", "Y", ""]:
		_fail("GIANT works with B, HOOK with Y and TWIN by itself, not with %s" % [labels])
	game.controls.seats[0].assign(Controls.CPU)
	if Pause._button(game.controls.seats[0], Perks.Perk.GIANT):
		_fail("A computer needs no button")
	Main.Bindings.swords = false


# The page shows which computer players make up the number, so NEXT has to add just those. They don't move
# while someone looks around. Whoever fights stands on the left, people first, unless there are two teams.
func _stand_ins() -> void:
	_fresh_3d()
	var inputs: Controls = game.controls
	for mode: Series.Mode in [Series.Mode.LAST, Series.Mode.PAY]:
		game.rules.mode = mode
		for table: int in 256:
			var sources: Array[int] = []
			for i: int in 4:
				sources.append([Controls.EMPTY, Controls.CPU, Controls.WASD, 30 + i][table >> i * 2 & 3])
			if sources.count(Controls.WASD) > 1 or (sources.max() <= Controls.CPU and sources.count(Controls.CPU) < 2):
				continue
			var shown: Array[int] = []
			for cursor: int in 4:
				for i: int in 4:
					inputs.seats[i].assign(sources[i])
				inputs.cursor = cursor
				var least: int = game._needed()
				var promised := Fighters.stand_ins(inputs, least)
				promised.sort()
				if cursor == 0:
					shown = promised
				var row := Fighters.order(inputs, least)
				var ranks := row.map(func(id: int) -> int:
					if sources[id] not in [Controls.CPU, Controls.EMPTY]:
						return 0
					return 1 if sources[id] == Controls.CPU or id in promised else 2)
				var ordered := ranks.duplicate()
				ordered.sort()
				var everyone := row.duplicate()
				everyone.sort()
				if everyone != [0, 1, 2, 3] or (ranks != ordered and inputs.lineup().size() < 4):
					_fail("Mode %d, seats %s, seat %d chosen: the line-up is %s" % [mode, sources, cursor, row])
					return
				game.page = Controls.Page.FIGHTERS
				_key(KEY_ENTER)
				var filled: Array[int] = []
				for i: int in 4:
					if sources[i] == Controls.EMPTY and inputs.seats[i].source == Controls.CPU:
						filled.append(i)
				if filled != promised or promised != shown:
					_fail("Mode %d, seats %s, seat %d chosen: the page promised %s, or %s with the first chosen, and NEXT filled %s" % [mode, sources, cursor, promised, shown, filled])
					return


# A seat the computer only keeps for a gamepad nobody has touched stands with the fighters, and says what to press. That press
# gets its player in and does nothing else. The gamepads are at the bottom, bright in their player's color once they're used.
func _kept_places() -> void:
	_fresh_3d()
	var inputs: Controls = game.controls
	for device: int in [5, 6]:
		game._pad_changed(device, true)
	for i: int in 2:
		_pad(5, JOY_BUTTON_START)
	_seated([5, -3, -4, -4], "two gamepads and START on one of them")
	var asks := Fighters.chips(inputs, 2).filter(func(chip: Fighters.Seats.Chip) -> bool: return chip.key == KEY_NONE)
	if Fighters.order(inputs, 2).slice(0, 2) != [0, 1] or Fighters.takes_over(inputs, 2) or asks.size() != 1 or asks[0].id != 1:
		_fail("The seat kept for a gamepad must stand beside the fighter and ask for a button, and the sign must be at an open place")
	var strip := Rect2i(0, int(Fighters.PADS - Fighters.PADS_TALL * 0.5), 1280, int(Fighters.PADS_TALL))
	for touched: bool in [false, true]:
		if touched:
			_pad(6, JOY_BUTTON_START)
		_ticks(1)
		var image := await _picture()
		var lit := range(2).map(func(id: int) -> int: return _painted(image, strip, Choose.Look.CREW[id][0]))
		if lit[0] < 60 or (lit[1] > 60) != touched:
			_fail("At the bottom P1's gamepad must be bright, and P2's only once it's touched (%s): %s pixels" % [touched, lit])
	_seated([5, 6, -4, -4], "START on the other one")
	if game.page != Controls.Page.FIGHTERS:
		_fail("START must only get somebody new in")


# Whoever comes into a fight sees which fighter is theirs.
func _late_comer() -> void:
	_fresh_3d()
	game.next_seed = 108
	for i: int in 4:
		_pad(5, JOY_BUTTON_START)
	_ticks(110)
	_pad(6, JOY_BUTTON_DPAD_RIGHT)
	var id: int = game.controls.seat_of(6)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	if id < 0 or not marks._marks[id].flash or marks._marks[id].named <= 1.0 or marks._marks[0].flash:
		_fail("The marker of whoever comes into a fight must flash and show its stone, and nobody else's (P%d)" % (id + 1))


# A match ends on columns of rock, one for each side and the winner's the highest. A button someone still
# presses from the fight must not leave the page. After that, REMATCH and MENU both have to work.
func _results() -> void:
	# Everyone who played and each side's score, the sides from left to right, then the word in the rock.
	var ends := [
		[[0, 2], {0: 2, 2: 5}, [0, 2], "WINNER!"],
		[[0, 1, 2], {0: 6, 1: 1, 2: 0}, [1, 0, 2], "WINNER!"],
		[[1, 2, 3], {1: 1, 2: 2, 3: 9}, [1, 3, 2], "WINNER!"],
		[[0, 1, 2, 3], {0: 3, 1: 7}, [0, 1], "WINNERS!"],
		[[0, 1, 2, 3], {0: 4, 1: 4}, [0, 1], "DRAW!"],
		[[1, 3], {1: 0, 3: 0}, [1, 3], "DRAW!"],
		[[0, 1, 2, 3], {0: 1, 1: 0, 2: 9, 3: 4}, [0, 2, 1, 3], "WINNER!"],
	]
	for i: int in ends.size():
		var end: Array = ends[i]
		_fresh_3d()
		game.rules.mode = Series.Mode.SLAYER
		game.rules.solo = end[1].size() == 4
		game.rules.still = i % 2 == 1
		game.page = Controls.Page.FIGHTERS
		for id: int in end[0]:
			game.controls.seats[id].assign(30 + id)
		_play()
		_ticks(1)
		var bout := game.series
		for side: int in end[1]:
			bout.scores[side] = end[1][side]
		bout.map = bout.map_limit
		bout.phase = Series.Phase.RESULT
		bout.clock = Series.INTERMISSION
		_ticks(1)
		_click(Menu.MAIN.get_center())
		_click(Menu.OTHER.get_center())
		if bout.phase != Series.Phase.DONE or game.series != bout:
			_fail("End %d: a click left over from the fight must not leave the results" % i)
			return
		# The match goes on behind the page, but nothing draws it any more.
		for link: Dictionary in bout.event.get_connections():
			var listener: Object = link.callable.get_object()
			if listener is Node and game.stage.is_ancestor_of(listener):
				_fail("End %d: %s still follows the match behind the results" % [i, listener.get_script().resource_path])
		# Without motion everything is there at once.
		if not game.rules.still:
			_ticks(120)
		var lobby: Main.Ui.Lobby = game.hud._lobby
		var sides := lobby.podium.sides
		var order := sides.map(func(side: Podium.Party) -> int: return side.number)
		if order != end[2] or not lobby.podium.called() or lobby.podium._spelt != end[3]:
			_fail("End %d must show sides %s and %s, not %s and %s" % [i, end[2], end[3], order, lobby.podium._spelt])
		var tops := sides.map(func(side: Podium.Party) -> float: return side.high)
		var best := bout.winner
		var sun := 640.0
		for side: Podium.Party in sides:
			if side.number == best:
				sun = side.x
		var shines: float = game.stage.sky.position.x + Main.Ui.Look.hour.sun_at.x
		if absf(640.0 + shines * Main.Ui.Lobby.Canyon.LENS / -Main.Ui.Look.hour.sun_at.z - sun) > 1.0 or game.stage.sky.position.y != 0.0:
			_fail("End %d: the sun must stand behind the winner" % i)
		for side: Podium.Party in sides:
			if lobby.podium.tally(side) != end[1][side.number]:
				_fail("End %d: side %d scored %d, not %d" % [i, side.number, end[1][side.number], lobby.podium.tally(side)])
			if (side.high >= tops.max()) != (best < 0 or side.number == best):
				_fail("End %d: only the winner's column may be the highest, not %s" % [i, tops])
			for id: int in side.ids:
				var stands := lobby.cast.hire(id).model
				if not stands.visible or absf(stands.position.y - side.high) > 0.01:
					_fail("End %d: P%d must stand on their side's column" % [i, id + 1])
		_ticks(30)
		if i == 3:
			var image := await _picture()
			var slabs := Results.slabs(lobby.podium)
			for k: int in sides.size():
				var painted := _painted(image, Rect2i(slabs[k]), sides[k].tones()[0])
				if (painted > 3000) != sides[k].won:
					_fail("Only the winners' score is on their color: side %d has %d pixels of it" % [sides[k].number, painted])
		_click((Menu.MAIN if i % 2 else Menu.OTHER).get_center())
		_ticks(1)
		if i % 2:
			if not game.series or game.series == bout or game.series.players != bout.players or lobby.visible:
				_fail("REMATCH must start the same fight over")
			if game.stage.sky.position:
				_fail("The next match must have its own sky back")
		elif game.series or game.page != Controls.Page.FIGHTERS or not lobby.visible:
			_fail("MENU must lead back to the fighters")


# The swords and the prize of a fight are gone from its results, and there again in the next one.
func _put_away() -> void:
	_fresh_3d(true)
	game.rules.mode = Series.Mode.SLAYER
	game.page = Controls.Page.FIGHTERS
	for id: int in [0, 2]:
		game.controls.seats[id].assign(30 + id)
	_play()
	_ticks(80)
	var bout := game.series
	var seen: Array[bool] = [game._blades.visible]
	bout.scores[0] = 3
	bout.map = bout.map_limit
	bout.phase = Series.Phase.RESULT
	bout.clock = Series.INTERMISSION
	_ticks(60)
	seen.append(game._blades.visible)
	_click(Menu.MAIN.get_center())
	_ticks(1)
	seen.append(game._blades.visible)
	if bout.phase != Series.Phase.DONE or game.series == bout or seen != [true, false, true]:
		_fail("A fight's swords must show in it, not over its results, and in the rematch: %s" % [seen])


# Read separate silhouettes on the bottom of a pass, not the fighter's ammo field.
func _rack(image: Image, x: int) -> Vector2i:
	var count := Vector2i.ZERO
	var socket := false
	var lit := false
	for col: int in range(x + 68, x + 202):
		var peak := 0.0
		var bright := 0
		for row: int in range(51, 74):
			var light := image.get_pixel(col, row).v
			peak = maxf(peak, light)
			bright += int(light > 0.75)
		if peak > 0.42 and not socket:
			count.x += 1
		if bright >= 6 and not lit:
			count.y += 1
		socket = peak > 0.42
		lit = bright >= 6
	return count
