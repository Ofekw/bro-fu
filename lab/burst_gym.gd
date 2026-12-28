extends "res://tests/drive.gd"
# Puts two of the four on a floor in a real match, one of them with a shield, presses what a list says, one scene after the other, and
# saves a sheet of pictures of each:  --gym=FILE, which burst_gym.py writes. The other two hang where nobody sees them.

const OPEN := 40

var gym := {}
var _begun := false
var _cells := {}


func _takes(arg: String) -> bool:
	if arg.get_slice("=", 0) != "--gym":
		return false
	gym = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--gym=")))
	styles = "tape,tape,tape,tape".split(",")
	options.perks = 0
	options.tilt = Main.Rules.Tilt.NEVER
	options.restless = false
	options.dynamic_camera = false
	for toy: StringName in [&"lifts", &"glass", &"pods", &"doors", &"spikes", &"rockfall", &"charges", &"stones"]:
		options.set(toy, false)
	film = Film.new()
	film.last = 99999
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(int(gym.window[0]), int(gym.window[1]))
	return true


func _begin() -> void:
	_begun = true
	var first := frame + OPEN + 30
	for scene: Dictionary in gym.scenes:
		scene.first = first
		for change: Array in scene.stick:
			leads[Vector2i(first + int(change[0]), int(scene.who[int(change[1])]))] = Vector2(change[2], change[3])
		for change: Array in scene.buttons:
			var mask := 0
			for letter: String in change[2]:
				mask |= 1 << CODES.find(letter)
			tape[Vector2i(first + int(change[0]), int(scene.who[int(change[1])]))] = mask
		first += int(scene.long)
		for who: float in scene.who:
			leads[Vector2i(first, int(who))] = Vector2.ZERO
			tape[Vector2i(first, int(who))] = 0
		film.last = first + 2
		first += OPEN + 60


func _expose(bout: Series) -> bool:
	if bout.phase == Series.Phase.PLAY and not _begun:
		_begin()
	var now := {}
	if _begun:
		for scene: Dictionary in gym.scenes:
			if frame >= scene.first - OPEN and frame < scene.first + int(scene.long):
				now = scene
	RenderingServer.render_loop_enabled = not now.is_empty()
	if now.is_empty():
		if frame % 60 == 0:
			await process_frame
		return true
	var tick: int = frame - now.first
	if tick == -OPEN:
		for box: Array in now.fill:
			bout.arena.ground.fill(Rect2i(int(box[0]) / 8, (int(box[1]) - 88) / 8, int(box[2]) / 8, int(box[3]) / 8), int(box[4]))
	for body: Fighter in bout.fighters:
		var place: int = now.who.map(func(who: float) -> int: return int(who)).find(body.id)
		if place < 0:
			body.center_on(Vector2(now.park[0] + body.id * 40, now.park[1]))
			body.velocity = Vector2.ZERO
		elif tick == -OPEN:
			body.velocity = Vector2.ZERO
			body.ground = null
			body.center_on(Vector2(now.at[place][0], now.at[place][1]))
			if place == 0 or now.lift == 0:
				body.pos.y += bout.arena.ground.reach_y(body.box(), 60.0)
			if now.kit:
				body.kit = now.kit.map(func(perk: String) -> int: return Perks.Perk[perk])
				Perks._fit(body.sword, body.kit)
		if place == 1 and tick < 0 and now.lift > 0:
			body.velocity = Vector2.ZERO
			body.center_on(Vector2(now.at[1][0], now.at[1][1]))
		if place >= 0 and tick < 0:
			body.facing = 1.0 if place == 0 else -1.0
			body.shielded = place == 1 and int(now.shield) == 1
	if tick >= 0:
		print(JSON.stringify({"trace": now.name, "tick": tick, "bodies": now.who.map(func(who: float) -> Array:
			var body: Fighter = bout.fighters[int(who)]
			return [roundi(body.center().x), roundi(body.center().y), body.hp, body.shielded, snappedf(body.protection, 0.01), body.facing])}))
	await RenderingServer.frame_post_draw
	if tick >= 0 and now.ticks.any(func(at: float) -> bool: return int(at) == tick):
		var shot := root.get_texture().get_image()
		var big := shot.get_width() / 1280.0
		var size := Vector2(now.size[0], now.size[1]) * bout.arena.view.get_scale().x * big
		var corner := bout.arena.on_screen(Vector2(now.centre[0], now.centre[1])) * big - size * 0.5
		var cell := Image.create(int(size.x), int(size.y), false, shot.get_format())
		cell.blit_rect(shot, Rect2i(Vector2i(corner), Vector2i(size)), Vector2i.ZERO)
		cell.resize(int(now.cell[0]), int(now.cell[1]), Image.INTERPOLATE_LANCZOS)
		cell.convert(Image.FORMAT_RGB8)
		if now.name not in _cells:
			_cells[now.name] = []
		_cells[now.name].append(cell)
	if tick == int(now.long) - 1:
		return _save(now.name, int(now.columns))
	return true


func _save(key: String, columns: int) -> bool:
	var cells: Array = _cells.get(key, [])
	if cells.is_empty():
		push_error("No pictures of " + key)
		return false
	var size: Vector2i = cells[0].get_size() + Vector2i(4, 4)
	var across := mini(columns, cells.size())
	var sheet := Image.create(size.x * across, size.y * ceili(cells.size() / float(across)), false, Image.FORMAT_RGB8)
	for i: int in cells.size():
		sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, cells[i].get_size()), Vector2i(i % across, i / across) * size + Vector2i(2, 2))
	_cells.erase(key)
	return sheet.save_jpg("%s/scene-%s.jpg" % [gym.folder, key], 0.92) == OK