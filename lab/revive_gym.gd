extends "res://tests/drive.gd"
# In a real match in teams one cuts another, and then his partner comes and stands on him until he's up again:  --gym=FILE, which
# revive_gym.py writes. It saves a sheet of pictures of each scene, at the ticks it says since the partner got there.

const OPEN := 40
# When the partner sets off, and when it's given up.
const COMES := 80
const LONG := 420

var gym := {}
var _begun := false
var _cells: Array[Image] = []
var _scene := 0
var _first := 0
var _since := -1
var _stopped := false
var _went := 0
var _before: Array[Image] = []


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


func _steer(who: int, stick: Vector2, buttons := "") -> void:
	leads[Vector2i(frame + 1, who)] = stick
	var mask := 0
	for letter: String in buttons:
		mask |= 1 << CODES.find(letter)
	tape[Vector2i(frame + 1, who)] = mask


func _expose(bout: Series) -> bool:
	if bout.phase == Series.Phase.PLAY and not _begun:
		_begun = true
		_first = frame + OPEN + 30
	if not _begun or _scene >= gym.scenes.size():
		RenderingServer.render_loop_enabled = false
		if frame % 60 == 0:
			await process_frame
		return true
	var now: Dictionary = gym.scenes[_scene]
	var tick := frame - _first
	RenderingServer.render_loop_enabled = tick >= -OPEN
	if tick < -OPEN:
		return true
	var kills := int(now.who[0])
	var falls := int(now.who[1])
	var helps := int(now.who[2])
	if tick == -OPEN:
		for box: Array in now.fill:
			bout.arena.ground.fill(Rect2i(int(box[0]) / 8, (int(box[1]) - 88) / 8, int(box[2]) / 8, int(box[3]) / 8), int(box[4]))
	for body: Fighter in bout.fighters:
		var place: int = [kills, falls, helps].find(body.id)
		if place < 0 or (place == 0 and tick > 30):
			body.center_on(Vector2(now.park[0] + body.id * 40, now.park[1]))
			body.velocity = Vector2.ZERO
		elif tick == -OPEN:
			body.velocity = Vector2.ZERO
			body.ground = null
			body.center_on(Vector2(now.at[place][0], now.at[place][1]))
			if place > 0 or now.lift == 0:
				body.pos.y += bout.arena.ground.reach_y(body.box(), 60.0)
		if place == 0 and tick < 4 and now.lift > 0:
			body.velocity = Vector2.ZERO
			body.center_on(Vector2(now.at[0][0], now.at[0][1]))
		if place >= 0 and tick < 0:
			body.facing = 1.0 if place == 0 else -1.0
	var out := bout.fighters[falls]
	var mate := bout.fighters[helps]
	if tick == 4 and now.lift == 0:
		_steer(kills, Vector2.ZERO, "F")
	elif tick == 10:
		_steer(kills, Vector2.ZERO)
	elif tick == COMES:
		_steer(helps, Vector2(-1, 0))
	elif tick > COMES and not _stopped and out.hp <= 0 and bout.arena.delta(out.pos, mate.pos).x < float(now.stops):
		_steer(helps, Vector2.ZERO)
		_stopped = true
	if out.lifted and _since < 0:
		_since = frame
	var since := frame - _since if _since >= 0 else -1
	# He has to be somewhere else for a while in between.
	for leave: Array in now.leaves:
		if since == int(leave[0]):
			_steer(helps, Vector2(leave[1], 0), leave[2] if leave.size() > 2 else "")
	if tick >= 0:
		print(JSON.stringify({"trace": now.name, "tick": tick, "since": since, "hp": out.hp, "left": snappedf(out.return_in, 0.001), "lifted": out.lifted,
			"rises": [roundi(out.rises.x), roundi(out.rises.y)], "bodies": [kills, falls, helps].map(func(who: int) -> Array:
				var body := bout.fighters[who]
				return [roundi(body.center().x), roundi(body.center().y), body.hp])}))
	await RenderingServer.frame_post_draw
	if tick >= 20:
		var cell := _picture(bout, now)
		if _since < 0:
			# How it looks before anybody comes: the last pictures are kept, and two of them go in front.
			_before.append(cell)
			if _before.size() > 24:
				_before.pop_front()
		else:
			if since == 0 and _before:
				_cells.append(_before[0])
			if now.ticks.any(func(at: float) -> bool: return int(at) == since):
				_cells.append(cell)
	if since >= int(now.ticks[-1]) or tick > LONG:
		if not _save(now):
			return false
		for who: int in 4:
			_steer(who, Vector2.ZERO)
		_scene += 1
		_since = -1
		_stopped = false
		_before.clear()
		_cells.clear()
		_first = frame + OPEN + 60
		film.last = _first + 9999 if _scene < gym.scenes.size() else frame + 2
	return true


func _picture(bout: Series, now: Dictionary) -> Image:
	var shot := root.get_texture().get_image()
	var big := shot.get_width() / 1280.0
	var size := Vector2(now.size[0], now.size[1]) * bout.arena.view.get_scale().x * big
	var corner := bout.arena.on_screen(Vector2(now.centre[0], now.centre[1])) * big - size * 0.5
	var cell := Image.create(int(size.x), int(size.y), false, shot.get_format())
	cell.blit_rect(shot, Rect2i(Vector2i(corner), Vector2i(size)), Vector2i.ZERO)
	cell.resize(int(now.cell[0]), int(now.cell[1]), Image.INTERPOLATE_LANCZOS)
	cell.convert(Image.FORMAT_RGB8)
	return cell


func _save(now: Dictionary) -> bool:
	if _cells.is_empty():
		push_error("Nobody came for " + now.name)
		return true
	var size: Vector2i = _cells[0].get_size() + Vector2i(4, 4)
	var across := mini(int(now.columns), _cells.size())
	var sheet := Image.create(size.x * across, size.y * ceili(_cells.size() / float(across)), false, Image.FORMAT_RGB8)
	for i: int in _cells.size():
		sheet.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, _cells[i].get_size()), Vector2i(i % across, i / across) * size + Vector2i(2, 2))
	return sheet.save_jpg("%s/scene-%s.jpg" % [gym.folder, now.name], 0.92) == OK
