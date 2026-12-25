extends "game.gd"

const FIRST_RACK := Rect2i(80, 51, 134, 23)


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
	await _flip_forecast()
	await _forecast_cover()
	await _post_trade()
	await _seam_contact()
	_title_buttons()
	_shot_rows()
	await _prize_and_skull()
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
	_close_fan()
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
	var arena := game.series.arena
	arena.set_world(Main.Rules.World.FLIP)
	var mint := game.series.fighters[0]
	var pink := game.series.fighters[1]
	for pilot in [mint, pink]:
		pilot.align_gravity()
		pilot.ground = arena.floor_panel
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


func _flip_forecast() -> void:
	_fresh_game()
	game.rules.wide = false
	game.next_seed = 0
	for id: int in 2:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var stage := game.series.arena
	var source := game.series.fighters[0]
	var post := stage.rails[0]
	# Flip expires before shots advance on its final tick. One tick later is too late.
	for power: int in [4, 8]:
		source.power = power
		var crossing := 7 if power == 4 else 5
		for height: int in [64, -64]:
			var far_side := Rect2i(int(post.x) + 12, int(post.y) + height - 16, 240, 32)
			for expiry: int in [crossing, crossing + 1]:
				stage.set_world(Main.Rules.World.FLIP)
				stage.world_left = expiry / 60.0
				var shot := Series.Cast.Pulse.new(source, post + Vector2(-56, height), Vector2.RIGHT)
				stage.advance(1.0 / 60)
				shot.advance(1.0 / 60, stage)
				var shown := await _forecast_visible(shot, far_side)
				for tick: int in 10:
					if shot.blocked or shot.pos.x > post.x + Series.Arena.RAIL_REACH:
						break
					stage.advance(1.0 / 60)
					shot.advance(1.0 / 60, stage)
				if shown == shot.blocked:
					_fail("Forecast disagreed with post crossing: power %d, height %d, expiry %d" % [power, height, expiry])


func _forecast_cover() -> void:
	_fresh_game()
	game.rules.wide = false
	game.next_seed = 108
	for id: int in 2:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
	var stage := bout.arena
	stage.rails.clear()
	# Across the seam, only the edge of the five-pixel core clips the roof.
	var far_side := Rect2i(26, 270, 294, 180)
	for kind: Series.Arena.Kind in [Series.Arena.Kind.ROOF, Series.Arena.Kind.GLASS]:
		stage.platforms.assign([Series.Arena.Platform.new(10, 364, 20, kind)])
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


func _post_trade() -> void:
	for trade: bool in [false, true]:
		_fresh_game()
		game.rules.wide = false
		game.rules.mode = Series.Mode.SLAYER
		game.next_seed = 0
		for id: int in 2:
			_pad(id, JOY_BUTTON_A)
		_play()
		_ticks(69)
		var bout := game.series
		var post := bout.arena.rails[1]
		# P1 dies either way. Only the nearer rival takes P1's shot before the post.
		bout.fighters[0].pos = post - Vector2(25, 0)
		bout.fighters[1].pos = post - Vector2(15 if trade else 60, 0)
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
		var cuff := Vector2i(post) - Vector2i(38, 8)
		var visible := image.get_pixelv(cuff) == game.field.PAINT[0]
		if bout.fighters[0].hp or bool(bout.fighters[1].hp) == trade or visible != trade:
			_fail("Show P1's cuff for a resolved trade, not cover alone (trade: %s)" % trade)


func _seam_contact() -> void:
	_fresh_game()
	game.rules.wide = false
	game.rules.start_shield = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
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


func _fresh_3d() -> void:
	game.free()
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = _controls_file("")
	game.stage_3d = true
	root.add_child(game)
	game.set_physics_process(false)


# In 3D, shots left hang over each fighter. A carrier has the gold's sign there instead.
func _shot_rows() -> void:
	_fresh_3d()
	game.rules.mode = Series.Mode.PAY
	game.rules.dynamic_camera = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(69)
	var bout := game.series
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	var screen := Rect2(0, 0, 1280, 720)
	var row := func(id: int) -> Rect2:
		var mark := marks._marks[id]
		return Rect2(mark.at - mark.half, mark.half * 2.0)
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
						_fail("P%d's shots must stay on screen (%s)" % [id + 1, where])
				if row.call(0).intersects(row.call(1)):
					_fail("P1's and P2's shots must not cover each other (%s)" % where)
	bout.arena.world = Main.Rules.World.NORMAL
	bout.job.carrier = null
	marks.still = false
	for step: int in 121:
		for id: int in 2:
			bout.fighters[id].down = 1
			bout.fighters[id].pos = Vector2(520 + 2 * (120 - step if id else step), 400 - 6 * id)
		marks.tick(1.0 / 60.0)
		if row.call(0).intersects(row.call(1)):
			_fail("P1's and P2's shots must stay apart while they run through each other (step %d)" % step)
			break
	marks.still = true
	bout.fighters[0].pos = Vector2(300, 400)
	marks.tick(1.0)
	var clear := marks._marks[0].faded
	var through := bout.arena.view.affine_inverse() * marks._marks[0].at
	bout.pulses.append(Series.Cast.Pulse.new(bout.fighters[1], through, Vector2.RIGHT))
	marks.tick(1.0)
	if clear < 1.0 or marks._marks[0].faded > 0.5:
		_fail("Shots left must fade while a round flies through them")


# In 3D, the gong's sign says what is coming while it charges, dark, and lights up when it's ready.
# A knockout's skull wears the color of whoever is out, not of whoever did it.
func _prize_and_skull() -> void:
	_fresh_3d()
	game.rules.dynamic_camera = false
	game.next_seed = 108
	for id: int in 4:
		_pad(id, JOY_BUTTON_A)
	_play()
	_ticks(20)
	var marks: Main.Ui.MatchHud.Marks = game.hud._match.marks
	marks.still = true
	var prize := game.series.arena.special()
	var sign_box := Rect2i(marks._perch(prize.pos, marks.HEAD, marks.OVER_ROW) - Vector2(16, 16), Vector2(32, 32))
	for ready: bool in [false, true]:
		prize.cooldown = 0.0 if ready else prize.charge_time * 0.5
		marks.tick(0.0)
		await RenderingServer.frame_post_draw
		var dark := _painted(root.get_texture().get_image(), sign_box, Main.Ui.Look.NAVY)
		if (dark < 100) != ready:
			_fail("The gong's sign should be dark while it charges and lit when it's ready (ready: %s, %d dark pixels)" % [ready, dark])
	var spot := Vector2(250, 330)
	marks.hear(&"ko", 0, 1, spot, 0)
	marks.tick(0.0)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var skull := Rect2i(marks.pin(spot - Vector2(0, marks.HEAD)) - Vector2(20, 20), Vector2(40, 40))
	if _painted(image, skull, Main.Ui.Look.CREW[1][0]) < 100 or _painted(image, skull, Main.Ui.Look.CREW[0][0]):
		_fail("When P1 knocks out P2, the skull should be in P2's color")


# How many pixels in this part of the screen are exactly this color.
func _painted(image: Image, box: Rect2i, color: Color) -> int:
	var count := 0
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			count += int(image.get_pixel(x, y).to_rgba32() == color.to_rgba32())
	return count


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
