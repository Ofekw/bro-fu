extends "res://tests/drive.gd"
# A real match of four CPUs in which somebody's beam goes out every couple of seconds. Saves the whole screen at some moments after that,
# a strip of cells around him, and a list of whose beam is really out.  --gym=FILE, which out_gym.py writes.

var gym := {}
var _tick := -1
var _calm := 0
var _turn := 0
var _who := 0
var _stills := []
var _cells := []
var _saved := []


func _takes(arg: String) -> bool:
	if arg.get_slice("=", 0) != "--gym":
		return false
	gym = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--gym=")))
	styles = "cpu,cpu,cpu,cpu".split(",")
	options.perks = 0
	options.swing = int(gym.swing)
	options.tilt = Main.Rules.Tilt.NEVER
	film = Film.new()
	film.last = 99999
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(int(gym.window[0]), int(gym.window[1]))
	return true


func _expose(bout: Series) -> bool:
	RenderingServer.render_loop_enabled = _tick >= 0
	if _tick < 0:
		_calm = _calm + 1 if bout.phase == Series.Phase.PLAY and bout.fighters.all(_is_fine) else 0
		if _calm >= int(gym.calm):
			_begin(bout)
		elif frame % 60 == 0:
			await process_frame
		return true
	if bout.phase != Series.Phase.PLAY or not _is_fine(bout.fighters[_who]):
		_tick = -1
		_calm = 0
		return true
	await RenderingServer.frame_post_draw
	var shown: bool = gym.cells.any(func(at: float) -> bool: return int(at) == _tick)
	var whole: bool = gym.stills.any(func(at: float) -> bool: return int(at) == _tick)
	if shown or whole:
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		if whole:
			_stills.append([shot, bout.fighters.map(func(body: Fighter) -> Dictionary: return {"alive": body.hp > 0, "out": body.sword.out > 0.0,
					"away": not body.sword.in_hand(), "act": body.ground != null, "grip": body.gripping,
					"at": [roundi(bout.arena.on_screen(body.center()).x), roundi(bout.arena.on_screen(body.center()).y)]}), _tick])
		if shown:
			var big := shot.get_width() / 1280.0
			var size := Vector2(gym.size[0], gym.size[1]) * bout.arena.view.get_scale().x * big
			var corner := bout.arena.on_screen(bout.fighters[_who].center()) * big - size * Vector2(0.5, 0.56)
			var cell := Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGB8)
			cell.blit_rect(shot, Rect2i(Vector2i(corner), Vector2i(size)), Vector2i.ZERO)
			cell.resize(int(gym.cell[0]), int(gym.cell[1]), Image.INTERPOLATE_LANCZOS)
			_cells.append(cell)
	_tick += 1
	if _tick > int(gym.long):
		return _save()
	return true


func _is_fine(body: Fighter) -> bool:
	return body.hp > 0


func _begin(bout: Series) -> void:
	for step: int in 4:
		var body: Fighter = bout.fighters[(_turn + step) % 4]
		if body.sword.state == body.sword.State.HAND and body.sword.out == 0.0:
			_who = body.id
			_tick = 0
			_calm = 0
			_stills = []
			_cells = []
			# Every fifth time nobody's goes out, and so everybody gets his turn.
			if _saved.size() % 5 != 4:
				body.sword._douse()
			return


func _save() -> bool:
	var number := _saved.size()
	for still: Array in _stills:
		var path := "%s/still-%02d-%02d.jpg" % [gym.folder, number, still[2]]
		if still[0].save_jpg(path, 0.9) != OK:
			return false
	var size: Vector2i = _cells[0].get_size() + Vector2i(4, 4)
	var across := 8
	var sheet := Image.create(size.x * across, size.y * ceili(_cells.size() / float(across)), false, Image.FORMAT_RGB8)
	for i: int in _cells.size():
		sheet.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, _cells[i].get_size()), Vector2i(i % across, i / across) * size + Vector2i(2, 2))
	if sheet.save_jpg("%s/film-%02d-%d.jpg" % [gym.folder, number, _who], 0.92) != OK:
		return false
	_saved.append({"number": number, "who": _who, "stills": _stills.map(func(still: Array) -> Array: return [still[2], still[1]])})
	var list := FileAccess.open(gym.folder + "/truth.json", FileAccess.WRITE)
	list.store_string(JSON.stringify(_saved, " "))
	list.close()
	print("scene %d: %d" % [number, _who])
	_tick = -1
	_turn = (_who + 1) % 4
	if _saved.size() >= int(gym.scenes):
		film.last = frame
	return true
