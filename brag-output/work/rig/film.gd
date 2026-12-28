extends "res://tests/drive.gd"
## Films one take of a match with a camera of its own.
##
## The match is the shipping game with the shipping models, stage and blood, driven the same way as in tests/drive.gd. A take is a
## JSON file: which match, from which tick, how many pictures, how fast time runs, where the camera is and which words hang there.
## Everything but the start counts pictures of the film. Each one goes straight to ffmpeg as raw pixels.

const Actors = preload("res://game/view/actors.gd")
const Fall = preload("res://game/view/fall.gd")
const Relief = preload("res://game/relief.gd")
const Arena = preload("res://game/arena.gd")
const FighterModel = preload("res://game/view/crew/fighter_model.gd")
const Look = preload("res://game/view/look.gd")
const Stage = preload("res://game/view/stage.gd")
const Tip = preload("res://game/view/lean.gd")
const Titles = preload("titles.gd")
const MID := Vector2(640, 360)

var take := {}
# Ticks of the match so far. It has fractions while time runs slowly.
var clock := 0.0
# The picture of the film that's being made, and below 0 before it begins.
var shot := -1000000
var count := 0
var pipe: FileAccess
var pid := -1
var titles := Titles.new()
# Where everybody the camera follows is, without the jumps from one edge of the map to the other: [place, smoothed place].
var _tracks := {}
var _events: Array[Dictionary] = []
var _whole := -1
var _noted := -1
var _sham: Stage
# Where the camera looked before it began to stand still.
var _held := Vector2.ZERO
var _fell: Node3D
var _hung := {}
var _own := MID
var _own_zoom := 1.0
var _last_zoom := 0.0
var _last_origin := Vector2.INF
var _own_turn := Basis.IDENTITY
var _last_turn := Basis.IDENTITY


func _takes(arg: String) -> bool:
	if not arg.begins_with("--take="):
		return false
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--take=")))
	if read is not Dictionary:
		return false
	take = read
	return true


func _run() -> void:
	if not _parse() or take.is_empty():
		push_error("That isn't a take.")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	var size := Vector2i(int(take.get("wide", 1920)), int(take.get("high", 1080)))
	root.size = size
	await process_frame
	if take.has("cast"):
		FighterModel.cast.assign(take.cast.map(func(who: float) -> int: return int(who)))
	if take.has("band"):
		FighterModel.band = int(take.band) as FighterModel.Band
	game = preload("res://game/main.tscn").instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.rules = options
	for setting: String in presets:
		game.set(setting, presets[setting])
	root.add_child(game)
	root.add_child(Gate.new())
	game.set_physics_process(false)
	game.next_seed = key
	_tap(KEY_ENTER)
	var games := Main.Rules.modes(options.swords)
	for i: int in posmod(games.find(MODES.find(rules)) - games.find(game.mode), games.size()):
		_tap(KEY_TAB)
	_tap(KEY_ENTER)
	for id: int in styles.size():
		if styles[id] in ROBOTS:
			_tap(KEY_C)
		else:
			_send(id, 3, true)
			_send(id, 3, false)
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	if not game.series or game.series.players.size() != styles.size():
		push_error("The lobby didn't come together")
		quit(1)
		return
	var bout := game.series
	for id: int in styles.size():
		match styles[id]:
			"late": game._brains[id] = Late.new(key, id)
			"person", "guest": game._brains[id] = Person.new(key, id)
		bout.controls.seats[id].set(&"used", styles[id] != "cpu")
	bout.event.connect(_event)
	# Slabs that would hang in front of a word: about where their middle is.
	for spot: Array in take.get("without", []):
		for slab: Arena.Platform in bout.arena.platforms.duplicate():
			if absf((slab.left() + slab.right()) * 0.5 - spot[0]) < 60.0 and absf(slab.surface(1.0) - spot[1]) < 60.0:
				bout.arena.platforms.erase(slab)
	if take.has("without") and game.stage:
		game.stage.show_match(bout) # The rock was cut while they were still there.
	for id: int in mini(kits.size(), styles.size()):
		for perk: int in kits[id]:
			bout.perks.give(id, perk)
	var from := float(take.from)
	var frames := int(take.frames)
	var lead := int(take.get("lead", 30))
	if take.get("dry", false):
		if take.get("stage", false):
			_sham = Stage.new()
			root.add_child(_sham)
			_sham.show_match(bout)
		# Only what happens when, for render.py to put a blow on a beat.
		while clock < floorf(from) - 0.0001:
			shot = int(clock) - int(from)
			_step(bout, 1.0)
		shot = -1
		if from - clock > 0.0001:
			_step(bout, from - clock)
		for i: int in frames:
			shot = i
			_run_on(bout, _pace(i))
		_write_log()
		quit()
		return
	game._blades.set_process(false)
	game.stage.add_child(titles)
	print("GPU ", RenderingServer.get_video_adapter_name(), " / ", root.size)
	if not _open(size):
		quit(1)
		return
	var began := Time.get_ticks_msec()
	while clock < from - 0.0001:
		shot = int(clock) - int(from)
		_step(bout, minf(1.0, from - clock))
		var draws := clock > from - lead
		RenderingServer.render_loop_enabled = draws
		if draws:
			_show(bout)
			await RenderingServer.frame_post_draw
		elif frame % 60 == 0:
			await process_frame
	RenderingServer.render_loop_enabled = true
	var began_drawing := Time.get_ticks_msec()
	var sparse := maxi(1, int(take.get("sparse", 1)))
	for i: int in frames:
		shot = i
		_run_on(bout, _pace(i))
		RenderingServer.render_loop_enabled = i % sparse == 0
		if i % sparse:
			continue
		_show(bout)
		await RenderingServer.frame_post_draw
		_store(root.get_texture().get_image())
	print("TOOK ", (began_drawing - began) / 1000.0, " s to get there, then ", frames, " pictures at ",
		snappedf((Time.get_ticks_msec() - began_drawing) / float(maxi(1, frames)), 0.1), " ms each. Ends at tick ", snappedf(clock, 0.01))
	_close()
	_write_log()
	game.queue_free()
	await process_frame
	quit()


func _write_log() -> void:
	if not take.has("log"):
		return
	var file := FileAccess.open(take.log, FileAccess.WRITE)
	for line: Dictionary in _events:
		file.store_line(JSON.stringify(line))
	file.close()


func _run_on(bout: Series, pace: float) -> void:
	if pace <= 0.0:
		return
	var parts := maxi(1, ceili(pace - 0.0001))
	for part: int in parts:
		_step(bout, pace / parts)


func _step(bout: Series, pace: float) -> void:
	_press_all(bout)
	clock += pace
	frame = int(clock + 0.0001)
	if take.get("hold", false):
		bout.intermission = INF # The next map waits until the take is over.
	var frozen := bout.freeze > 0.0001
	var holding := bout.holds()
	game.tick(STEP * pace)
	if _sham and (not frozen or holding and not bout.holds()):
		_sham.tick(STEP * pace)
	if take.get("dry", false) and shot >= 0 and shot % 10 == 0 and shot != _noted:
		_noted = shot
		_note(bout)
	if not game.stage:
		return
	game._blades._process(STEP * pace)
	_follow(bout, STEP * pace)


# Where everybody and the upper halves are, for planning the camera without a picture.
func _note(bout: Series) -> void:
	var line := {"kind":"where", "tick":snappedf(clock, 0.01), "frame":shot}
	var looks := bout.arena.view.affine_inverse() * MID # Where the game's own camera is.
	line["view"] = [roundi(looks.x), roundi(looks.y), snappedf(bout.arena.view.x.x, 0.01)]
	if bout.perks and bout.perks.prize:
		line["prize"] = [roundi(bout.perks.prize.pos.x), roundi(bout.perks.prize.pos.y)]
	for body: Fighter in bout.fighters:
		line["P%d" % (body.id + 1)] = [roundi(body.center().x), roundi(body.center().y), body.hp]
	if _sham:
		var halves := []
		for wreck: Node3D in _sham.gore.wrecks:
			if wreck.pieces:
				halves.append([roundi(wreck.pieces[0].at.x), roundi(wreck.pieces[0].at.y)])
		line["W"] = halves
	_events.append(line)


func _show(bout: Series) -> void:
	_look(bout)
	_undress()
	for i: int in take.get("words", []).size():
		var spec: Dictionary = take.words[i]
		if i not in _hung and shot >= int(spec.f):
			var word := titles.hang(spec, game.stage.camera, _reach(bout), spec.f / 60.0)
			if spec.get("in", "") == "canyon":
				word.node.reparent(game.stage.brow, false) # It goes over with everything behind the fight.
			if spec.has("until"):
				word.gone = spec.until / 60.0
			_hung[i] = word
	for i: int in take.get("swords", []).size():
		var spec: Dictionary = take.swords[i]
		if -1 - i not in _hung and shot >= int(spec.f):
			titles.lay(spec, spec.f / 60.0)
			_hung[-1 - i] = true
	for i: int in take.get("words", []).size():
		if take.words[i].has("rides") and i in _hung:
			titles.ride(_hung[i], take.words[i], game.stage.camera, _reach(bout))
	titles.tick(shot / 60.0 + 0.0001)


# --- Who presses what --------------------------------------------------------------------------------------------------------------


# The tape and the pilots only act once a tick, however finely time is cut up.
func _press_all(bout: Series) -> void:
	var tick := int(clock + 0.0001) + 1
	if tick == _whole:
		return
	_whole = tick
	for put: Array in take.get("puts", []):
		if int(put[0]) == tick:
			_put_there(bout, put)
	# Who's out of the round before the shot begins, for a duel: [tick, seat]. Nobody sees them go.
	for gone: Array in take.get("out_of_it", []):
		if int(gone[0]) == tick:
			bout.fighters[int(gone[1]) - 1].hp = 0
		for place: Stage in [game.stage, _sham]:
			if place and int(gone[0]) + 40 == tick:
				place.gore.reset(bout.arena) # And there's no trace of it.
	# Where the power-up hangs, so that somebody can walk into it.
	if take.has("prize") and bout.perks and bout.perks.prize:
		bout.perks.prize.pos.x = take.prize
	for turn: Array in take.get("turns", []):
		if int(turn[0]) == tick:
			bout.turn_over(bout.fighters[int(turn[1]) - 1], int(turn[2]))
	for body: Fighter in bout.fighters:
		var id := body.id
		if styles[id] in ["pilot", "guest"]:
			_pilot(body, bout)
			continue
		if styles[id] != "tape":
			continue
		var stamp := Vector2i(tick, id)
		if headings.has(stamp):
			_aim(id, headings[stamp])
		if leads.has(stamp):
			_axis(id, JOY_AXIS_LEFT_X, leads[stamp].x)
			_axis(id, JOY_AXIS_LEFT_Y, leads[stamp].y)
		var next: int = tape.get(stamp, held[id])
		for bit: int in BUTTONS.size():
			if (held[id] ^ next) & (1 << bit):
				_send(id, bit, bool(next & (1 << bit)))
		held[id] = next


# Stands somebody somewhere else before the camera rolls: [tick, seat, x, y, facing, speed x, speed y].
func _put_there(bout: Series, put: Array) -> void:
	for body: Fighter in bout.fighters:
		if body.id != int(put[1]) - 1:
			continue
		body.center_on(Vector2(put[2], put[3]))
		body.velocity = Vector2(put[5], put[6]) if put.size() > 6 else Vector2.ZERO
		body.facing = put[4]
		body.aim = Vector2(put[4], 0)
		body.heading = body.aim
		body.find_footing()


# How fast time runs in a picture: a line from one [picture, pace] to the next.
func _pace(at: float) -> float:
	var steps: Array = take.get("pace", [])
	if steps.is_empty():
		return 1.0
	if at <= steps[0][0]:
		return steps[0][1]
	for i: int in steps.size() - 1:
		if at < steps[i + 1][0]:
			return lerpf(steps[i][1], steps[i + 1][1], inverse_lerp(steps[i][0], steps[i + 1][0], at))
	return steps[-1][1]


# --- The camera -------------------------------------------------------------------------------------------------------------------


func _reach(bout: Series) -> float:
	return Stage.SCREEN.y / (2.0 * Stage.UNIT * bout.arena.view.x.x * tan(deg_to_rad(Stage.FOV) * 0.5))


func _follow(bout: Series, dt: float) -> void:
	var arena := bout.arena
	for body: Fighter in bout.fighters:
		_track("P%d" % (body.id + 1), body.center() - Vector2(0, 0.6 * body.height * arena.leant), arena, dt)
		_track("S%d" % (body.id + 1), body.sword.pos if body.sword and not body.sword.in_hand() else body.center(), arena, dt)
	var wrecks: Array = game.stage.gore.wrecks
	if wrecks:
		# Whoever fell last: his upper half.
		if wrecks[-1] != _fell:
			_fell = wrecks[-1]
			_tracks.erase("W")
		if _fell.pieces:
			_track("W", _fell.pieces[0].at, arena, dt)


func _track(who: String, at: Vector2, arena: Arena, dt: float) -> void:
	if not _tracks.has(who):
		_tracks[who] = [at, at]
		return
	var was: Vector2 = _tracks[who][0]
	var step := Vector2(wrapf(at.x - was.x, -arena.width * 0.5, arena.width * 0.5), wrapf(at.y - was.y, -arena.height * 0.5, arena.height * 0.5))
	var now := was + step
	_tracks[who][0] = now
	_tracks[who][1] = now + (_tracks[who][1] - now) * exp(-dt / maxf(0.0001, take.get("lag", 0.08)))


# Where a key of the camera's way looks: at a place on the map, at somebody, or halfway between two of them.
func _goal(point: Dictionary, arena: Arena) -> Vector2:
	var at := Vector2(point.get("x", 0.0), point.get("y", 0.0))
	var on: String = point.get("on", "")
	if on in ["", "map"]:
		return at
	if on == "game":
		return _own + at
	if on == "hold":
		return _held + at
	var sum := Vector2.ZERO
	var first := Vector2.INF
	var names := on.split("+")
	for who: String in names:
		var place: Vector2 = _tracks[who][1] if _tracks.has(who) else arena.view.affine_inverse() * MID
		if first == Vector2.INF:
			first = place
		sum += first + Vector2(wrapf(place.x - first.x, -arena.width * 0.5, arena.width * 0.5), place.y - first.y)
	return sum / names.size() + at


func _look(bout: Series) -> void:
	var stage := game.stage
	var arena := bout.arena
	var keys: Array = take.get("eye", [])
	if keys.is_empty():
		return
	if not is_equal_approx(arena.view.x.x, _last_zoom) or arena.view.origin != _last_origin:
		# The game has moved its own camera since.
		_own = arena.view.affine_inverse() * MID
		_own_zoom = arena.view.x.x
	var i := 0
	while i < keys.size() - 2 and shot >= keys[i + 1].f:
		i += 1
	var a: Dictionary = keys[i]
	var b: Dictionary = keys[mini(i + 1, keys.size() - 1)]
	var share := 0.0 if keys.size() == 1 else clampf(inverse_lerp(a.f, b.f, shot), 0.0, 1.0)
	match a.get("ease", "io"):
		"io": share = smoothstep(0.0, 1.0, share)
		"in": share = share * share
		"out": share = 1.0 - (1.0 - share) * (1.0 - share)
		"snap": share = 1.0 - pow(1.0 - share, 5.0)
	var from := _goal(a, arena)
	var to := _goal(b, arena)
	to.x = from.x + wrapf(to.x - from.x, -arena.width * 0.5, arena.width * 0.5)
	var middle := from.lerp(to, share)
	if a.get("on", "") != "hold" and b.get("on", "") != "hold":
		_held = middle
	# "times" is how much closer than the game itself.
	var zoom := exp(lerpf(log(a.get("zoom", _own_zoom * a.get("times", 1.0))), log(b.get("zoom", _own_zoom * b.get("times", 1.0))), share))
	var turned := Vector3(lerpf(a.get("pitch", 0.0), b.get("pitch", 0.0), share), lerpf(a.get("yaw", 0.0), b.get("yaw", 0.0), share),
		lerpf(a.get("roll", 0.0), b.get("roll", 0.0), share))
	# A push on the camera: [picture, how hard in pixels of the screen].
	var shake := Vector2.ZERO
	for push: Array in take.get("shake", []):
		var since := (shot - float(push[0])) / 60.0
		if since >= 0.0:
			shake += Vector2(sin(since * 71.0 + 1.0), cos(since * 83.0)) * float(push[1]) * exp(-since * 9.0)
	arena.view = Transform2D(0, Vector2.ONE * zoom, 0, MID - middle * zoom + shake)
	_last_zoom = arena.view.x.x
	_last_origin = arena.view.origin
	if Tip.turn != _last_turn:
		_own_turn = Tip.turn # The game leans by itself before the canyon turns.
	Tip.turn = Basis.from_euler(turned * PI / 180.0) * _own_turn if turned != Vector3.ZERO else _own_turn
	_last_turn = Tip.turn
	stage._aim()
	_put_back(bout)
	stage._line_up(0.0)
	stage.heat.tick(stage.overlay, stage.camera.position)
	stage.gore._light()
	stage.overlay.tick(0.0)
	if take.get("lanes", true):
		_stand(bout)
		stage.overlay.visible = false # Its shadows and rings hang in front of the rock.


# Where everybody is by the rules, the way the game works it out. It pulls them all towards its eye once a tick, and it isn't meant to do that
# twice, or from two different places.
func _put_back(bout: Series) -> void:
	var actors := game.stage.actors
	var lain: float = actors._lain
	for body: Fighter in bout.fighters:
		var middle := body.center()
		var stand := body.pos.y - body.settle * (Actors.SIZE - 1.0)
		var high := body.height + Fall.soars(body)
		if lain > 0.0:
			var lowers := body.settle * Actors.SIZE * lerpf(1.0, Actors.TALLER, lain) * cos(Actors.LEAN * lain) if body.hp > 0 else 0.0
			stand = lerpf(stand, middle.y - Relief.RISE * high - lowers, lain)
		stand += bout.arena.nearest(middle).y - middle.y
		if actors._trod.has(body.id):
			stand += actors._sinks(body)
		actors._models[body.id].position = Vector3(game.stage.overlay._images(middle, Actors.REACH + absf(Relief.RISE * high))[0].x, -stand, 0) / Stage.UNIT
		_places[body.id] = actors._models[body.id].position


# The game stands everybody a little in front of the rock, each in a lane of his own, which nobody sees from straight ahead. From
# anywhere else they have to be on the ground.
func _stand(bout: Series) -> void:
	var stage := game.stage
	var eye := stage.camera.position
	var first: float = take.get("stand", -0.35)
	var apart: float = take.get("apart", -0.3)
	var place := 0
	for body: Fighter in bout.fighters:
		var model := stage.actors._models[body.id]
		model.position = _places[body.id] + Vector3(0, 0, first + apart * place)
		model.scale = Vector3.ONE * Actors.SIZE * lerpf(1.0, Actors.TALLER, stage.actors._lain)
		model.paint(&"fore", take.get("fore", 0.5))
		if body.hp > 0:
			place += 1
		_shade(body, model)
	for wreck: Node3D in stage.gore.wrecks:
		wreck.place_at(1.0, eye)
		wreck.position.z += float(take.get("wreck", -0.3)) - 0.12 * wreck._id


# A soft dark spot on the ground below somebody, wherever that is, so that he stands on it.
func _shade(body: Fighter, model: Node3D) -> void:
	if not _spots.has(body.id):
		var shape := preload("res://game/view/shape.gd").new()
		for i: int in 14:
			var a := Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0))
			var b := Vector3(cos(TAU * (i + 1) / 14.0), 0, sin(TAU * (i + 1) / 14.0))
			shape.tri(Vector3.ZERO, a, b, Color.WHITE)
		var spot := MeshInstance3D.new()
		spot.mesh = shape.mesh()
		var ink := ShaderMaterial.new()
		ink.shader = Shader.new()
		ink.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never; uniform vec4 tone; void fragment() { ALBEDO = tone.rgb; ALPHA = tone.a; }"
		spot.material_override = ink
		game.stage.add_child(spot)
		_spots[body.id] = spot
	var spot: MeshInstance3D = _spots[body.id]
	var arena := body.stage
	var drop := body.room_below(150.0) if body.hp > 0 and arena.tilt <= 0.0 and not arena.turn else INF
	var near := 1.0 - smoothstep(0.0, 130.0, drop)
	spot.visible = near > 0.02
	spot.position = Vector3(model.position.x, model.position.y - (drop * body.down - 1.0) / 32.0, model.position.z)
	spot.scale = Vector3(0.62, 1.0, 0.42) * lerpf(0.5, 1.0, near)
	(spot.material_override as ShaderMaterial).set_shader_parameter(&"tone", Color(0.10, 0.02, 0.36, 0.42 * near))


var _spots := {}
var _places: Dictionary[int, Vector3] = {}


# Takes away what the take doesn't want in the picture.
func _undress() -> void:
	var hides: Array = take.get("hide", [])
	if "hud" in hides:
		game.hud.visible = false
		if game.hud._match.herald:
			game.hud._match.herald.visible = false
	if "score" in hides:
		game.hud._match.board.visible = false
	if "herald" in hides and game.hud._match.herald:
		game.hud._match.herald.visible = false
	for id: float in take.get("gone", []):
		game.stage.actors._models[int(id) - 1].visible = false
	if "tags" in hides:
		game.hud._match.marks.visible = false
	if "way" in hides:
		# The dots that show people where a throw goes.
		for seat: Controls.Seat in game.series.controls.seats:
			seat.set(&"used", false)


# --- The film -------------------------------------------------------------------------------------------------------------------


func _open(size: Vector2i) -> bool:
	var words: Array = take.get("encode", ["-c:v", "libx264rgb", "-qp", "0", "-preset", "ultrafast"])
	var line := PackedStringArray(["-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba",
		"-s", "%dx%d" % [size.x, size.y], "-r", str(take.get("fps", 60)), "-i", "-"])
	for word: String in words:
		line.append(word)
	line.append(take.out)
	var made := OS.execute_with_pipe("ffmpeg", line)
	if made.is_empty():
		push_error("ffmpeg didn't start")
		return false
	pipe = made.stdio
	pid = made.pid
	return true


func _store(picture: Image) -> void:
	count += 1
	if shot in take.get("stills", []).map(func(at: float) -> int: return int(at)):
		var still: Image = picture.duplicate()
		still.convert(Image.FORMAT_RGB8)
		still.save_jpg("%s-%04d.jpg" % [take.out.get_basename(), shot], 0.9)
	if picture.get_format() != Image.FORMAT_RGBA8:
		picture.convert(Image.FORMAT_RGBA8)
	pipe.store_buffer(picture.get_data())


func _close() -> void:
	if not pipe:
		return
	pipe.close()
	for i: int in 600:
		if not OS.is_process_running(pid):
			return
		OS.delay_msec(100)
	push_error("ffmpeg never finished")


func _event(kind: StringName, actor: int, target: int, at: Vector2, data: int) -> void:
	var bout := game.series
	var spot := bout.arena.on_screen(at)
	_events.append({"kind":kind, "tick":snappedf(clock, 0.001), "frame":shot, "actor":actor + 1, "target":target + 1,
		"x":roundi(at.x), "y":roundi(at.y), "sx":roundi(spot.x), "sy":roundi(spot.y), "data":data, "how":str(bout.how), "freeze":snappedf(bout.freeze, 0.001)})
