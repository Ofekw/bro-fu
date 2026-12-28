extends SceneTree
## Films the golden sword in real matches. The view never changes the fight, so every look of it shows the same moments.
## godot --path . --script tools/gold_sheet.gd -- --out=DIR --name=metal --gold=1 --seed=204 --night=0 --most=3

const Controls = preload("res://game/controls.gd")
const Main = preload("res://game/main.tscn")
const Rays = preload("res://game/view/crew/rays.gd")
const Rules = preload("res://game/rules.gd")
const Series = preload("res://game/series.gd")
const DT := 1.0 / 60.0
const YELLOW := 3
const CUT := Vector2i(480, 270)
const INSIDE := Rect2(120, 160, 1040, 480)

var opts := {"out": "", "name": "today", "gold": "0", "seed": "204", "night": "0", "wide": "0", "ticks": "7200", "most": "3", "apart": "240", "film": "0"}
const CELL := Vector2i(240, 160)

var game: Node
# What's being filmed: its name, every how many ticks, how many, whom it follows or where it stays, and what there is so far.
var _reel := {}
var _reels := {}
var _held := 0
var _beat := Time.get_ticks_msec()


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		opts[pair[0]] = pair[1] if pair.size() > 1 else "1"
	create_timer(900).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _process(_delta: float) -> bool:
	return Time.get_ticks_msec() - _beat > 90000


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(opts.out)
	Rays.gold = int(opts.gold)
	game = Main.instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.stage_night = int(opts.night)
	game.next_seed = int(opts.seed)
	game.rules.wide = opts.wide == "1"
	game.rules.swords = true
	game.rules.tilt = Rules.Tilt.NEVER
	game.rules.restless = false
	game.rules.mode = Rules.Mode.PAY
	root.add_child(game)
	game.set_physics_process(false)
	for i: int in 4:
		game.controls.seats[i].assign(Controls.CPU)
	game._start()
	game.hud.visible = true
	var taken := {}
	var last := {}
	for tick: int in int(opts.ticks):
		game.tick(DT)
		_beat = Time.get_ticks_msec()
		if tick % 24 == 0:
			await process_frame
		var found := _moment()
		if not found or taken.get(found[0], 0) >= int(opts.most) or tick - int(last.get(found[0], -9999)) < int(opts.apart):
			continue
		taken[found[0]] = taken.get(found[0], 0) + 1
		last[found[0]] = tick
		var name := "%s-%s-%s-%s%d" % [opts.name, opts.seed, "night" if opts.night == "1" else "day", found[0], taken[found[0]]]
		print("moment ", name, " tick ", tick, " at ", found[1], " ", found[2])
		await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.save_jpg("%s/%s-full.jpg" % [opts.out, name], 0.9)
		shot.get_region(Rect2i((Vector2i(found[1]) - CUT / 2).clamp(Vector2i.ZERO, shot.get_size() - CUT), CUT)).save_jpg("%s/%s.jpg" % [opts.out, name], 0.95)
	print("done ", taken)
	quit()


# Eight ticks in a row from the start of a slash with it, and how it looks while they just carry it.
func _film(tick: int) -> void:
	var series: RefCounted = game.series
	var holder: RefCounted = series.job.carrier if series.job else null
	_held = _held + 1 if holder and _fine(holder) and series.phase == Series.Phase.PLAY else 0
	if not _reel and _held and INSIDE.has_point(series.arena.on_screen(holder.center())):
		if holder.slashing() and holder.sword.age < 2.0 * DT and _reels.get("slash", 0) < 2:
			_reel = {kind = "slash", every = 1, count = 8, who = null, at = series.arena.on_screen(holder.center()), from = tick, shots = []}
		elif _held > 40 and _reels.get("carry", 0) < 1:
			_reel = {kind = "carry", every = 5, count = 20, who = holder, at = Vector2.ZERO, from = tick, shots = []}
	if not _reel or (tick - int(_reel.from)) % int(_reel.every):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	var at: Vector2 = series.arena.on_screen(_reel.who.center()) if _reel.who else _reel.at
	_reel.shots.append(shot.get_region(Rect2i((Vector2i(at) - CELL / 2).clamp(Vector2i.ZERO, shot.get_size() - CELL), CELL)))
	if _reel.shots.size() < int(_reel.count):
		return
	_reels[_reel.kind] = _reels.get(_reel.kind, 0) + 1
	var rows := ceili(int(_reel.count) / 4.0)
	var sheet := Image.create_empty(CELL.x * 4, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i: int in _reel.shots.size():
		sheet.blit_rect(_reel.shots[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 4, i / 4) * CELL)
	var name := "%s-%s-%s-%s%d" % [opts.name, opts.seed, "night" if opts.night == "1" else "day", _reel.kind, _reels[_reel.kind]]
	print("reel ", name, " from tick ", _reel.from)
	sheet.save_jpg("%s/%s.jpg" % [opts.out, name], 0.95)
	_reel = {}


# What there is to see right now: which kind, where on the screen, and who.
func _moment() -> Array:
	var series: RefCounted = game.series
	if series.phase != Series.Phase.PLAY or not series.job:
		return []
	var arena: RefCounted = series.arena
	var yellow: RefCounted = series.fighters[series.players.find(YELLOW)]
	var holder: RefCounted = series.job.carrier
	if not holder:
		var at: Vector2 = arena.on_screen(series.job.sword.pos)
		return ["loose", at, "nobody"] if _fine(yellow) and _near(at, arena.on_screen(yellow.center()), 20.0, 150.0) else []
	for body: RefCounted in series.fighters:
		if body == holder or (body != yellow and holder != yellow) or not _fine(body) or not _fine(holder):
			continue
		var a: Vector2 = arena.on_screen(holder.center())
		var b: Vector2 = arena.on_screen(body.center())
		if _near(a, b, 34.0, 120.0):
			return ["mine" if holder == yellow else "beside", (a + b) * 0.5, "P%d has it, P%d beside" % [series.players[series.fighters.find(holder)] + 1, series.players[series.fighters.find(body)] + 1]]
	return []


func _fine(body: RefCounted) -> bool:
	return body.hp > 0 and body.daze <= 0.0 and body.sword and body.sword.in_hand() and body.kit.is_empty()


func _near(a: Vector2, b: Vector2, least: float, most: float) -> bool:
	return INSIDE.has_point(a) and INSIDE.has_point(b) and a.distance_to(b) >= least and a.distance_to(b) <= most
