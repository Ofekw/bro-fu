extends "res://tests/drive.gd"
# Puts player 1 at a place and presses what a list says, one scene after the other, and saves what comes of it as pictures of
# always the same bit of the canyon:  --gym=FILE, which wall_gym.py writes. The others hang where nobody sees them.

const OPEN := 24

var gym := {}
var _begun := false


func _takes(arg: String) -> bool:
	if arg.get_slice("=", 0) != "--gym":
		return false
	gym = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--gym=")))
	styles = "tape,idle,idle,idle".split(",")
	options.perks = 0
	options.tilt = Main.Rules.Tilt.NEVER
	# Nothing moves but them: no turns, no toys, and the picture stands still.
	options.restless = false
	options.dynamic_camera = false
	for toy: StringName in [&"lifts", &"glass", &"pods", &"doors", &"spikes", &"rockfall", &"charges", &"stones"]:
		options.set(toy, false)
	film = Film.new()
	film.last = 99999
	if gym.has("window"):
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.size = Vector2i(int(gym.window[0]), int(gym.window[1]))
	return true


# From here on it's known which tick everything happens on.
func _begin() -> void:
	_begun = true
	var first := frame + OPEN + 30
	for scene: Dictionary in gym.scenes:
		scene.first = first
		for change: Array in scene.stick:
			leads[Vector2i(first + int(change[0]), 0)] = Vector2(change[1], change[2])
		for change: Array in scene.buttons:
			var mask := 0
			for letter: String in change[1]:
				mask |= 1 << CODES.find(letter)
			tape[Vector2i(first + int(change[0]), 0)] = mask
		first += int(scene.long)
		# Whatever is still held at the end of a scene gets let go.
		leads[Vector2i(first, 0)] = Vector2.ZERO
		tape[Vector2i(first, 0)] = 0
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
	for body: Fighter in bout.fighters:
		if body.id:
			body.center_on(Vector2(now.park[0], now.park[1]))
			body.velocity = Vector2.ZERO
			continue
		if tick == -OPEN or (tick < 0 and not now.floor):
			body.velocity = Vector2.ZERO
			body.ground = null
			body.air_jump = true
			body.center_on(Vector2(now.at[0], now.at[1]))
			if now.floor:
				# Down to the floor, and turned towards the wall.
				body.pos.y += bout.arena.ground.reach_y(body.box(), 60.0)
			body.facing = now.way
		if tick >= 0:
			print(JSON.stringify({"trace": now.name, "tick": tick, "at": [snappedf(body.center().x, 0.1), snappedf(body.center().y, 0.1)],
					"v": [roundi(body.velocity.x), roundi(body.velocity.y)], "grip": body.gripping, "floor": body.ground != null,
					"hp": body.hp, "face": body.facing}))
	await RenderingServer.frame_post_draw
	if tick >= 0 and tick % int(now.every) == 0:
		var shot := root.get_texture().get_image()
		var big := shot.get_width() / 1280.0
		if tick == 0:
			print("picture ", shot.get_size(), ", ", now.name)
		var scale := bout.arena.view.get_scale().x * big
		var size := Vector2(now.size[0], now.size[1]) * scale
		var corner := bout.arena.on_screen(Vector2(now.centre[0], now.centre[1])) * big - size * 0.5
		var cell := Image.create(int(size.x), int(size.y), false, shot.get_format())
		cell.blit_rect(shot, Rect2i(Vector2i(corner), Vector2i(size)), Vector2i.ZERO)
		cell.resize(int(now.cell[0]), int(now.cell[1]), Image.INTERPOLATE_LANCZOS)
		cell.convert(Image.FORMAT_RGB8)
		var error := cell.save_jpg("%s/%s-%03d.jpg" % [gym.folder, now.name, tick], 0.93)
		if error != OK:
			push_error("Could not save a picture: " + error_string(error))
			return false
	return true