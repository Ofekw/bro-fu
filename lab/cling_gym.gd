extends "res://tests/drive.gd"
# After Ground's wall_gym.gd: puts one of the four at a place, presses what a list says, one scene after the other, and saves one strip
# of pictures of each:  --gym=FILE, which cling_gym.py writes. The others hang where nobody sees them.

const OPEN := 24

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
		var who := int(scene.who)
		scene.first = first
		for change: Array in scene.stick:
			leads[Vector2i(first + int(change[0]), who)] = Vector2(change[1], change[2])
		for change: Array in scene.buttons:
			var mask := 0
			for letter: String in change[1]:
				mask |= 1 << CODES.find(letter)
			tape[Vector2i(first + int(change[0]), who)] = mask
		first += int(scene.long)
		leads[Vector2i(first, who)] = Vector2.ZERO
		tape[Vector2i(first, who)] = 0
		film.last = first + 2
		first += OPEN + 50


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
		for box: Array in now.get("fill", []):
			bout.arena.ground.fill(Rect2i(int(box[0]) / 8, (int(box[1]) - 88) / 8, int(box[2]) / 8, int(box[3]) / 8), int(box[4]))
	var subject: Fighter = bout.fighters[int(now.who)]
	for body: Fighter in bout.fighters:
		if body != subject:
			body.center_on(Vector2(now.park[0], now.park[1]))
			body.velocity = Vector2.ZERO
	if tick == -OPEN or (tick < 0 and not now.floor):
		subject.velocity = Vector2.ZERO
		subject.ground = null
		subject.air_jump = true
		subject.center_on(Vector2(now.at[0], now.at[1]))
		if now.floor:
			subject.pos.y += bout.arena.ground.reach_y(subject.box(), 60.0)
		subject.facing = now.way
	if tick >= 0:
		print(JSON.stringify({"trace": now.name, "who": now.who, "tick": tick, "at": [snappedf(subject.center().x, 0.1), snappedf(subject.center().y, 0.1)],
				"v": [roundi(subject.velocity.x), roundi(subject.velocity.y)], "grip": subject.gripping, "hp": subject.hp, "face": subject.facing}))
	await RenderingServer.frame_post_draw
	var shown: bool = tick in now.ticks.map(func(at: float) -> int: return int(at)) if now.has("ticks") else tick % int(now.every) == 0
	if tick >= 0 and shown:
		var shot := root.get_texture().get_image()
		var big := shot.get_width() / 1280.0
		var scale := bout.arena.view.get_scale().x * big
		var size := Vector2(now.size[0], now.size[1]) * scale
		var middle := subject.center() if now.get("follow", false) else Vector2(now.centre[0], now.centre[1])
		var corner := bout.arena.on_screen(middle) * big - size * 0.5
		var cell := Image.create(int(size.x), int(size.y), false, shot.get_format())
		cell.blit_rect(shot, Rect2i(Vector2i(corner), Vector2i(size)), Vector2i.ZERO)
		cell.resize(int(now.cell[0]), int(now.cell[1]), Image.INTERPOLATE_LANCZOS)
		cell.convert(Image.FORMAT_RGB8)
		var key := "%s-%d" % [now.name, int(now.who)]
		if key not in _cells:
			_cells[key] = []
		_cells[key].append(cell)
	if tick == int(now.long) - 1:
		return _save("%s-%d" % [now.name, int(now.who)], int(now.get("columns", 99)))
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
	return sheet.save_jpg("%s/%s.jpg" % [gym.folder, key], 0.92) == OK
