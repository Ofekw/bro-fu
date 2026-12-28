extends SceneTree
## Films the canyon falling onto its back and getting up again.
## -- --out=DIR --seed=204 --night=0 --wide=1 --at=90 --every=4 --film=DIR

const Main = preload("res://game/main.tscn")
const Controls = preload("res://game/controls.gd")
const Look = preload("res://game/view/look.gd")
const Rules = preload("res://game/rules.gd")
const Upland = preload("res://game/view/upland.gd")
const Fall = preload("res://game/view/fall.gd")
const Perks = preload("res://game/perks.gd")
const Relief = preload("res://game/relief.gd")


const DT := 1.0 / 60.0

var opts := {
	"out": "", "seed": "204", "night": "0", "wide": "1", "at": "90", "every": "4", "still": "0", "film": "",
	"lead": "6", "tail": "30", "lies": "60", "parts": "fall", "warn": "0",
	"cell": "400", "across": "5", "from": "0", "to": "9999", "maps": "0", "hud": "0", "length": "1.1", "big": "", "ink": "", "looks": "", "look": "asis", "hills": "today", "lying": "0", "each": "0", "eachfrom": "91", "eachstep": "3", "eachcount": "13", "pits": "0", "tear": "0", "zoom": "1", "drop": "0", "who": "3", "daze": "0.8", "hop": "0", "hopper": "0", "dig": "0", "dug": "0", "many": "0", "edges": "0",
	# --flip=1 turns the canyon onto its head and back instead.
	"flip": "0",
}
var game: Node
var _shown := 0
var _beat := Time.get_ticks_msec()


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		opts[pair[0]] = pair[1] if pair.size() > 1 else "1"
	create_timer(900).timeout.connect(quit.bind(1))
	_run.call_deferred()


# Nobody waits for a run that has stopped on an error.
func _process(_delta: float) -> bool:
	return Time.get_ticks_msec() - _beat > 90000


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(opts.out)
	if opts.film:
		DirAccess.make_dir_recursive_absolute(opts.film)
	Look.hills = maxi(Look.HILLS.find(opts.hills), 0)
	game = Main.instantiate()
	game.settings_path = ""
	game.controls_path = ""
	game.stage_night = int(opts.night)
	game.next_seed = int(opts.seed)
	game.rules.wide = opts.wide == "1"
	game.rules.swords = true
	game.rules.tilt = Rules.Tilt.NEVER
	game.rules.restless = false
	var kind := Rules.World.FLIP if int(opts.flip) else Rules.World.TILT
	if int(opts.flip):
		game.rules.flip = Rules.Flip.OVER
	root.add_child(game)
	game.set_physics_process(false)
	for i: int in 4:
		game.controls.seats[i].assign(Controls.CPU)
	game._start()
	game.hud.visible = opts.hud == "1"
	if opts.still == "1":
		game.stage.overlay.still = true
	for i: int in int(opts.at):
		game.tick(DT)
	var series: RefCounted = game.series
	var arena: RefCounted = series.arena
	print("map ", arena.ground.columns, "x", arena.ground.rows, " zoom ", arena.view.get_scale().x)
	# The same holes as with --dig, but in the canyon as it still stands.
	if int(opts.dug):
		_dig_holes(arena)
	# With the second of warning before it, as in a real match.
	series._bringer = series.fighters[0]
	series.event.emit(&"omen", -1, -1, Vector2.ZERO, kind)
	var left := 60
	while not arena.turn:
		# A round may be over before that, and then the next canyon falls.
		arena = series.arena
		# Somebody may get a prize meanwhile that would turn the world another way.
		series.coming = kind
		series.coming_in = left * DT
		if left <= int(opts.lead) or int(opts.warn):
			await _shoot("fall")
		game.tick(DT)
		left = maxi(left - 1, 1)
	# --ink=NAME:VALUE,NAME:VALUE for the ground's shader.
	for pair: String in opts.ink.split(",", false):
		game.stage.world._fall._upland._ink.set_shader_parameter(pair.get_slice(":", 0), float(pair.get_slice(":", 1)))
	if opts.look != "asis":
		_dye(opts.look)
	print("fall starts, relief ", arena.relief != null, " tilt ", arena.tilt)
	await _part("fall", arena)
	if int(opts.flip) and ResourceLoader.exists("res://game/view/keel.gd"):
		var keel: Node3D = load("res://game/view/keel.gd").new()
		var began := Time.get_ticks_usec()
		keel.hang(arena.ground, 0.0, true)
		print("keel took ", (Time.get_ticks_usec() - began) / 1000.0, " ms for ", keel._copies[0].mesh.surface_get_array_len(0) / 3, " triangles")
		keel.free()
	for i: int in int(opts.lies):
		if int(opts.flip):
			# Without somebody left to fight there's no way back.
			for body: RefCounted in series.fighters:
				body.protection = maxf(body.protection, 0.3)
		if opts.film or "lies" in opts.big or int(opts.lying):
			await _shoot("lies")
		game.tick(DT)
	if int(opts.pits):
		await _pits(arena)
	if int(opts.drop):
		await _drop(arena)
	if int(opts.dig):
		await _dig(arena)
	if int(opts.many):
		await _many(arena)
	if int(opts.tear):
		await _tear(arena)
	if int(opts.hop):
		await _hop(arena)
	if "rise" in opts.parts and int(opts.flip):
		print("the way back, on the same map: ", arena == series.arena)
		arena = series.arena
		arena.world_left = 61 * DT
		for i: int in 90:
			if arena.turn:
				break
			if i >= 61 - int(opts.lead):
				await _shoot("rise")
			game.tick(DT)
		await _part("rise", arena)
	elif "rise" in opts.parts:
		arena.world_left = DT * int(opts.lead)
		for i: int in int(opts.lead) + 60:
			if arena.turn:
				break
			await _shoot("rise")
			game.tick(DT)
		await _part("rise", arena)
	_finish()
	# Whatever goes wrong only when one map follows another.
	for i: int in int(opts.maps):
		series.map += 1
		series._open_map()
		series.event.emit(&"map", -1, -1, Vector2.ZERO, series.arena.map_seed)
		for j: int in 40:
			game.tick(DT)
		series._change_world(Rules.World.TILT, series.fighters[0])
		for j: int in 90:
			game.tick(DT)
		_beat = Time.get_ticks_msec()
		print("map ", i + 1, " ", series.arena.map_seed, " ", series.arena.width, "x", series.arena.height, " tilt ", series.arena.tilt)
	quit()


func _part(name: String, arena: RefCounted) -> void:
	var left := int(opts.tail)
	var longest := 0
	while arena.turn or left > 0:
		await _shoot(name)
		if not arena.turn:
			left -= 1
		var before := Time.get_ticks_usec()
		if arena.turn and not int(opts.flip):
			arena.turn.length = float(opts.length)
		game.tick(DT)
		longest = maxi(longest, Time.get_ticks_usec() - before)
	print(name, " longest tick ", longest / 1000.0, " ms")


var _cells := {}
var _cell: Vector2i:
	get: return Vector2i(int(opts.cell), int(opts.cell) * 9 / 16)
var _across: int:
	get: return int(opts.across)


func _shoot(name: String) -> void:
	_beat = Time.get_ticks_msec()
	if name not in _cells:
		_cells[name] = []
	var cells: Array = _cells[name]
	cells.append(null)
	var now := cells.size() - 1 - int(opts.from)
	var wanted := now % int(opts.lying) == 0 if name == "lies" and int(opts.lying) else name != "lies" and now >= 0 and now <= int(opts.to) - int(opts.from) and now % int(opts.every) == 0
	# Some in full size: --big=fall40,rise36
	var big: bool = name + str(cells.size() - 1) in opts.big.split(",")
	var past := cells.size() - 1 - int(opts.eachfrom)
	var closer := int(opts.each) > 0 and name == "fall" and past >= 0 and past % int(opts.eachstep) == 0 and _each.size() < int(opts.eachcount)
	if not wanted and not opts.film and not big and not closer:
		return
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	if closer:
		_each.append(_cut(shot))
	if opts.film:
		shot.save_jpg("%s/%d.jpg" % [opts.film, _shown], 0.93)
	_shown += 1
	# The very same moment in several looks: --looks=asis,mounds,wave
	var looks: PackedStringArray = opts.looks.split(",", false) if big else PackedStringArray()
	var file := "%s/%s-%s-%s-%d" % [opts.out, opts.seed, "night" if int(opts.night) else "day", name, cells.size() - 1]
	for look: String in looks:
		_dye(look)
		for i: int in 3:
			await RenderingServer.frame_post_draw
		var other := root.get_texture().get_image()
		other.convert(Image.FORMAT_RGB8)
		other.save_jpg("%s-%s.jpg" % [file, look], 0.92)
	if looks:
		_dye(opts.look)
		await RenderingServer.frame_post_draw
	elif big:
		shot.save_jpg(file + ".jpg", 0.88)
	if wanted:
		shot.resize(_cell.x, _cell.y, Image.INTERPOLATE_LANCZOS)
		cells[-1] = shot


# Every pit from close by, and then somebody falls into each.
func _pits(arena: RefCounted) -> void:
	var relief: RefCounted = arena.relief
	for pit: RefCounted in relief.pits:
		print("pit ", pit.at, " bottom ", pit.bottom, " shows at ", arena.on_screen(pit.at), " river ", _wet_round(pit))
		_cells.get_or_add("pits", []).append(await _near(pit.at))
	var many: int = mini(relief.pits.size(), 4)
	for i: int in many:
		game.series.fighters[i].center_on(relief.pits[i].at + Vector2(-30, 0))
	for tick: int in int(opts.pits):
		_beat = Time.get_ticks_msec()
		if tick % 4 == 0:
			_cells["pits"].append(await _near(relief.pits[(tick / 4) % many].at if many else Vector2.ZERO))
		game.tick(DT)


# Somebody falls into the pit nearest to the middle of the picture, every other tick.
func _drop(arena: RefCounted) -> void:
	var best: RefCounted = null
	for pit: RefCounted in arena.relief.pits:
		if not best or arena.on_screen(pit.at).distance_to(Vector2(640, 380)) < arena.on_screen(best.at).distance_to(Vector2(640, 380)):
			best = pit
	if not best:
		return
	var body: RefCounted = game.series.fighters[int(opts.who)]
	game.controls.seats[body.id].assign(Controls.WASD)
	body.center_on(best.at + Vector2(-8, -4))
	body.dash = 0.0
	body.lunge = 0.0
	body.velocity = Vector2.ZERO
	body.height = arena.relief.at(best.at)
	body.rising = 0.0
	body.ground = null
	body.daze = float(opts.daze)
	for tick: int in int(opts.drop):
		_beat = Time.get_ticks_msec()
		if tick % 2 == 0:
			_cells.get_or_add("drop", []).append(await _near(best.at))
		game.tick(DT)


# Somebody at the controls hops across open ground, onto the next one's head, into the pit nearest to the middle and is thrown
# into it, and then a computer hops onto a person's head. Every third tick.
func _hop(arena: RefCounted) -> void:
	var who := int(opts.hopper)
	var body: RefCounted = game.series.fighters[who]
	var other: RefCounted = game.series.fighters[(who + 1) % 4]
	var pit: RefCounted = null
	for one: RefCounted in arena.relief.pits:
		if not pit or arena.on_screen(one.at).distance_to(Vector2(640, 380)) < arena.on_screen(pit.at).distance_to(Vector2(640, 380)):
			pit = one
	for round: int in 5:
		if not pit and round in [2, 3]:
			continue
		for one: RefCounted in [body, other]:
			game.controls.seats[one.id].assign(Controls.CPU if round == 4 and one == body else Controls.WASD)
			one.hp = maxi(one.hp, 1)
			one.entry = 0.0
			one.protection = 0.0
		var at: Vector2 = pit.at if round in [2, 3] else _free(arena)
		var way := Vector2.RIGHT if round != 2 else Vector2.ZERO
		if round in [1, 4]:
			_still(other, at)
		_still(body, at + [Vector2(-60, 0), Vector2(-92, 8), Vector2(-12, 4), Vector2(-24, -4), Vector2(-92, 8)][round])
		body.ground = null
		body.height += 1.0
		body.rising = 460.0
		if round in [2, 3]:
			body.height = arena.relief.at(at) + (60.0 if round == 2 else 20.0)
			body.rising = 0.0 if round == 2 else 260.0
			body.daze = 0.0 if round == 2 else 0.8
		body.velocity = way * (0.0 if round == 3 else 270.0)
		for tick: int in int(opts.hop):
			_beat = Time.get_ticks_msec()
			# Whoever is thrown can't steer, and nobody else gets in the way.
			game.controls.seats[who]._stick = way * float(round != 3)
			if tick % 3 == 0:
				_cells.get_or_add("hop", []).append(await _near(at))
			if tick % 6 == 0:
				var aims: Dictionary = game.stage.world._fall._aims
				print("hop ", round, " tick ", tick, " height ", snappedf(body.height, 0.1), " landing ", body.landing.snapped(Vector2.ONE), " prey ", body.prey,
						" daze ", snappedf(body.daze, 0.01), " ground ", body.ground != null, " full ", snappedf(aims[who].full, 0.01) if aims[who] is RefCounted else aims[who])
			game.tick(DT)
		game.controls.seats[who]._stick = Vector2.ZERO


# Cuts of every kind: in the middle of a hill, at its front, right, back and left edge, a channel as a thrown sword leaves
# it, two that nearly touch, a wide one, and one that several slashes made. Then the whole picture.
func _dig(arena: RefCounted) -> void:
	var spots := _dig_holes(arena)
	for i: int in 45:
		_beat = Time.get_ticks_msec()
		game.tick(DT)
	for kind: int in [1, 2, 7]:
		if kind < spots.size():
			_print_cuts(arena, spots[kind], kind)
	for at: Vector2 in spots:
		_cells.get_or_add("dig", []).append(await _near(at))
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	shot.save_jpg("%s/dug-%s-%s-%s.jpg" % [opts.out, opts.seed, "night" if int(opts.night) else "day", opts.hills], 0.88)


func _dig_holes(arena: RefCounted) -> Array[Vector2]:
	var ground: RefCounted = arena.ground
	var taken: Array[Vector2] = []
	var spots: Array[Vector2] = []
	const WAYS: Array[Vector2] = [Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.ZERO, Vector2.ZERO, Vector2.DOWN, Vector2.ZERO]
	for kind: int in WAYS.size():
		var way := WAYS[kind]
		var best := Vector2.INF
		var most := 0.0
		for row: int in ground.rows:
			for column: int in ground.columns:
				if ground.cells[row * ground.columns + column] != 1:
					continue
				var at: Vector2 = ground.origin + (Vector2(column, row) + Vector2(0.5, 0.5)) * 8.0
				var seen: Vector2 = arena.on_screen(at)
				if not Rect2(180, 120, 920, 500).has_point(seen):
					continue
				if taken.any(func(other: Vector2) -> bool: return arena.delta(at, other).length() < 130.0):
					continue
				var worth := _room(ground, at, way) - seen.distance_to(Vector2(640, 380)) * 0.02
				if worth > most:
					most = worth
					best = at
		if best == Vector2.INF:
			print("dig ", kind, " no place")
			continue
		taken.append(best)
		spots.append(best)
		var edge := best + way * 4.0
		match kind:
			0:
				arena.dig(best, 20.0)
			1, 2, 3, 4:
				arena.dig(edge, 20.0)
			5:
				for i: int in 16:
					arena.dig(edge - way * i * 8.0, 12.0)
			6:
				arena.dig(best - Vector2(26, 0), 20.0)
				arena.dig(best + Vector2(26, 0), 20.0)
			7:
				arena.dig(best, 36.0)
			8:
				for i: int in 6:
					arena.dig(edge - way * i * 12.0 + Vector2((i % 3 - 1) * 14.0, 0), 20.0)
			9:
				arena.dig(best, 12.0)
		print("dig ", kind, " at ", best, " shows at ", arena.on_screen(best), " worth ", most)
	return spots


# What the ground knows round a place: the cells, how far the edge of a cut is, how high the cliff is, and how high it was.
func _print_cuts(arena: RefCounted, at: Vector2, kind: int) -> void:
	var upland: Node3D = game.stage.world._fall._upland
	if not "_ways" in upland:
		return
	var ground: RefCounted = arena.ground
	var middle := Vector2i(((at - ground.origin) / 8.0).floor())
	for y: int in range(-9, 10):
		var lines: Array[String] = ["", "", "", ""]
		for x: int in range(-9, 10):
			var cell := posmod(middle.y + y, ground.rows) * int(ground.columns) + posmod(middle.x + x, ground.columns)
			lines[0] += ".drBs"[ground.cells[cell]]
			var far: int = upland._cuts[3 * cell]
			lines[1] += "   ." if far == 255 else "%4d" % roundi((far - 128) / 8.0)
			for i: int in 2:
				lines[2 + i] += "%3d" % roundi(upland._cuts[3 * cell + 1 + i] / 6.0)
		print("cut %d  %s %s | %s | %s" % [kind, lines[0], lines[1], lines[2], lines[3]])


# How much good rock there is round a place: in every direction, or behind a straight edge that faces this way, with nothing
# but air in front of it.
func _room(ground: RefCounted, at: Vector2, way: Vector2) -> float:
	var good := 0
	for y: int in range(-7, 8):
		for x: int in range(-7, 8):
			var off := Vector2(x, y) * 8.0
			good += int(ground.at(at + off) == (1 if off.dot(way) <= 0.0 else 0))
	return good - (225 * 0.7 if way != Vector2.ZERO else 225 * 0.8)


func _still(body: RefCounted, at: Vector2) -> void:
	body.center_on(at)
	for what: String in ["dash", "lunge", "daze", "reel", "hang", "knee", "rising"]:
		body.set(what, 0.0)
	body.velocity = Vector2.ZERO
	body.height = body.stage.relief.under(body.stage.wrap_point(at))


func _free(arena: RefCounted) -> Vector2:
	var best := Vector2.INF
	for y: int in range(240, 560, 24):
		for x: int in range(260, 1020, 24):
			var at: Vector2 = arena.view.affine_inverse() * Vector2(x, y)
			if arena.relief._has_room(at, Relief._FOOT, Relief._NEXT) and (best == Vector2.INF or Vector2(x, y).distance_to(Vector2(640, 380)) < arena.on_screen(best).distance_to(Vector2(640, 380))):
				best = at
	return best


func _wet_round(pit: RefCounted) -> bool:
	for i: int in 16:
		if game.stage.world._fall._upland.is_wet(pit.at + Vector2.from_angle(i * TAU / 16) * (pit.radius + 8.0)):
			return true
	return false


# A sword with BLAST on it blows up as near to the middle of the picture as there's room for a pit.
func _tear(arena: RefCounted) -> void:
	var relief: RefCounted = arena.relief
	var best := Vector2.INF
	for y: int in range(240, 560, 24):
		for x: int in range(260, 1020, 24):
			var at: Vector2 = arena.view.affine_inverse() * Vector2(x, y)
			if relief._has_room(at, Relief._FOOT, Relief._NEXT) and (best == Vector2.INF or Vector2(x, y).distance_to(Vector2(640, 380)) < arena.on_screen(best).distance_to(Vector2(640, 380))):
				best = at
	print("tears at ", best, " pits ", relief.pits.size())
	if best == Vector2.INF or relief.pits.size() >= Relief._MOST:
		return
	var perks: RefCounted = game.series.perks
	var sword: RefCounted = game.series.swords[0]
	sword.by = 0
	perks._blow_up(Perks.Fuse.new(sword, best, perks._reach_of_blast(sword)))
	for tick: int in int(opts.tear):
		_beat = Time.get_ticks_msec()
		_cells.get_or_add("tear", []).append(await _near(best))
		game.tick(DT)
	print("torn, pits ", relief.pits.size(), " jobs left ", game.stage.world._fall._upland._jobs.size())


# The picture round a place, as large as a cell.
func _near(point: Vector2) -> Image:
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	var size := Vector2i(Vector2(_cell) / float(opts.zoom))
	var at: Vector2 = game.series.arena.on_screen(point) * (shot.get_width() / 1280.0)
	var piece := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	piece.blit_rect(shot, Rect2i(Vector2i(at) - size / 2, size), Vector2i.ZERO)
	piece.resize(_cell.x, _cell.y, Image.INTERPOLATE_LANCZOS)
	return piece


const FACE := 160
var _each: Array[Image] = []


# Everybody from close by, one below the other.
func _cut(shot: Image) -> Image:
	var side := int(opts.each)
	var strip := Image.create(FACE, FACE * 4, false, Image.FORMAT_RGB8)
	for body: RefCounted in game.series.fighters:
		var at: Vector2 = game.series.arena.on_screen(body.center() + Fall.shift(body)) * (shot.get_width() / 1280.0)
		var piece := Image.create(side, side, false, Image.FORMAT_RGB8)
		piece.blit_rect(shot, Rect2i(Vector2i(at) - Vector2i(side, side) / 2, Vector2i(side, side)), Vector2i.ZERO)
		piece.resize(FACE, FACE, Image.INTERPOLATE_LANCZOS)
		strip.blit_rect(piece, Rect2i(0, 0, FACE, FACE), Vector2i(0, FACE * body.id))
	return strip


# By day and by night, on top of The Wave.
const ORCHID := [Color("f0935a", 5.0), Color("ee7f74", 12.0), Color("e87a98", 19.0), Color("c98ad8", 27.0), Color("b79be8", 35.0), Color("d3bdf0", 43.0), Color("f3d6e4", 999.0)]
const CANDY := [Color("f0935a", 5.0), Color("ea7a92", 13.0), Color("e888b4", 21.0), Color("8ccfd0", 27.0), Color("eb9fcf", 36.0), Color("f3bbd6", 44.0), Color("fbd8d0", 999.0)]
const ROSE_N := [Color("1f1082", 5.0), Color("3a1aa0", 12.0), Color("5a28b0", 20.0), Color("7c34bc", 28.0), Color("9a40c0", 36.0), Color("a850c8", 44.0), Color("ae5cd0", 999.0)]
const ORCHID_N := [Color("1f1082", 5.0), Color("2c18a0", 12.0), Color("3c26b8", 20.0), Color("5434c4", 28.0), Color("7040c8", 36.0), Color("8c4ccc", 44.0), Color("ae5cd0", 999.0)]
const SWEET := [Color("f0935a", 4.0), Color("ee7f74", 10.0), Color("ea7a92", 18.0), Color("8ccfd0", 22.0), Color("dc94dc", 30.0), Color("d3b4f0", 40.0), Color("f6d8e4", 999.0)]
const SWEET_N := [Color("1f1082", 5.0), Color("2c18a0", 12.0), Color("4a24b8", 19.0), Color("9a3cbc", 23.0), Color("6a38c8", 32.0), Color("8c4ccc", 44.0), Color("ae5cd0", 999.0)]
const PINK := {
	"rose": [{}, {}],
	"calm": [{"dusk": SWEET, "cool": Color("ee8482", 0.8)}, {"dusk": ORCHID_N, "cool": Color("3420b0", 0.7)}],
	"orchid": [{"dusk": ORCHID}, {"dusk": ORCHID_N}],
	"candy": [{"dusk": CANDY}, {"dusk": ROSE_N}],
	"sweet": [{"dusk": SWEET}, {"dusk": SWEET_N}],
}

func _dye(look: String) -> void:
	var upland: Upland = game.stage.world._fall._upland
	Look.hills = 2 if look in PINK else maxi(Look.HILLS.find(look), 0)
	upland._ink.shader = upland._shader()
	upland.dress()
	# Nothing of the look before this one stays.
	var plain := {}
	for name: String in plain:
		upland._ink.set_shader_parameter(name, plain[name])
	if look in PINK:
		var more: Dictionary = PINK[look][int(opts.night)]
		for name: String in more:
			upland._ink.set_shader_parameter(name, Look._layers(more[name]) if more[name] is Array else more[name])


func _finish() -> void:
	if _each:
		var row := Image.create(FACE * _each.size(), FACE * 4, false, Image.FORMAT_RGB8)
		for i: int in _each.size():
			row.blit_rect(_each[i], Rect2i(0, 0, FACE, FACE * 4), Vector2i(FACE * i, 0))
		row.save_jpg("%s/each-%s-%s.jpg" % [opts.out, opts.seed, "night" if int(opts.night) else "day"], 0.88)
	for name: String in _cells:
		var shots: Array = _cells[name].filter(func(shot: Image) -> bool: return shot != null)
		if not shots:
			continue
		var rows := ceili(shots.size() / float(_across))
		var sheet := Image.create(_cell.x * _across, _cell.y * rows, false, Image.FORMAT_RGB8)
		for i: int in shots.size():
			sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, _cell), Vector2i(i % _across, i / _across) * _cell)
		var path := "%s/%s-%s-%s%s.jpg" % [opts.out, name, opts.seed, "night" if int(opts.night) else "day",
				"-still" if opts.still == "1" else ""]
		print(path, " ", error_string(sheet.save_jpg(path, 0.82)), " ", shots.size(), " pictures of ", _cells[name].size())
	print("film ", _shown)

# As many cuts as there are after a long fight, all in the rock that shows: slashes, swords that were thrown and craters.
func _many(arena: RefCounted) -> void:
	var ground: RefCounted = arena.ground
	var luck := RandomNumberGenerator.new()
	luck.seed = int(opts.seed)
	var made := 0
	var tries := 0
	while made < int(opts.many) and tries < 6000:
		tries += 1
		var cell := Vector2i(luck.randi_range(1, ground.columns - 2), luck.randi_range(1, ground.rows - 2))
		if ground.cells[cell.y * ground.columns + cell.x] != 1:
			continue
		var at: Vector2 = ground.origin + (Vector2(cell) + Vector2(0.5, 0.5)) * 8.0
		if not Rect2(60, 60, 1160, 600).has_point(arena.on_screen(at)):
			continue
		# Most of them start where the rock does, because that's where people come from.
		var bare := false
		for way: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
			var beside := (cell + way).clamp(Vector2i.ZERO, Vector2i(ground.columns - 1, ground.rows - 1))
			bare = bare or ground.cells[beside.y * ground.columns + beside.x] == 0
		if not bare and luck.randf() < 0.8:
			continue
		var kind := luck.randf()
		if kind < 0.6:
			arena.dig(at, 20.0)
		elif kind < 0.9:
			var way := Vector2.from_angle(luck.randf() * TAU)
			for i: int in luck.randi_range(4, 10):
				arena.dig(at + way * i * 8.0, 12.0)
		else:
			arena.dig(at, 36.0)
		made += 1
		_beat = Time.get_ticks_msec()
		game.tick(DT)
	print("many ", made, " cuts, ", ground.holes.size(), " holes")
	var longest := 0
	for i: int in 60:
		_beat = Time.get_ticks_msec()
		var before := Time.get_ticks_usec()
		game.tick(DT)
		longest = maxi(longest, Time.get_ticks_usec() - before)
	print("many longest tick ", longest / 1000.0, " ms")
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	shot.save_jpg("%s/many-%s-%s-%s.jpg" % [opts.out, opts.seed, "night" if int(opts.night) else "day", opts.hills], 0.88)
	if int(opts.edges):
		_edges(arena, shot, "%s/edges-%s-%s.jpg" % [opts.out, opts.seed, opts.hills])

# The edges of all holes on top of a picture that's twice as big, each hole in its own color: a line for every side, and a
# white dot on every corner.
func _edges(arena: RefCounted, shot: Image, path: String) -> void:
	var upland := _seek(root)
	if not upland:
		print("no upland")
		return
	shot.resize(shot.get_width() * 2, shot.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var ground: RefCounted = arena.ground
	var zoom: float = arena.view.get_scale().x
	var whole := Vector2(ground.columns, ground.rows) * 8.0
	var number := 0
	for hollow: RefCounted in upland._hollows._hollows:
		var ink := Color.from_hsv(fposmod(number * 0.381, 1.0), 1.0, 1.0)
		var rings: Array[PackedVector2Array] = [hollow.edge]
		rings.append_array(hollow.islands)
		for ring: PackedVector2Array in rings:
			var base: Vector2 = arena.on_screen(ground.origin + ring[0])
			var spots := PackedVector2Array()
			for point: Vector2 in ring:
				var cell := posmod(floori(point.y / 8.0), ground.rows) * int(ground.columns) + posmod(floori(point.x / 8.0), ground.columns)
				spots.append(base + (point - ring[0]) * zoom - Vector2(0.0, upland._cuts[2 * cell + 1] / 6.0 * 0.75 * zoom))
			for y: int in range(-1, 2):
				for x: int in range(-1, 2):
					var by := Vector2(x, y) * whole * zoom
					for i: int in spots.size():
						_stroke(shot, (spots[i - 1] + by) * 2.0, (spots[i] + by) * 2.0, ink)
		print("hole ", number, " ", ink.to_html(false), " ", hollow.edge.size(), " corners, ", hollow.islands.size(), " islands, box ", hollow.box, " shows at ", arena.on_screen(ground.origin + hollow.box.position), " to ", arena.on_screen(ground.origin + hollow.box.end))
		number += 1
	shot.save_jpg(path, 0.9)


func _seek(node: Node) -> Node:
	if node.get_script() and node.get_script().resource_path.ends_with("/upland.gd"):
		return node
	for child: Node in node.get_children():
		var found := _seek(child)
		if found:
			return found
	return null


func _stroke(shot: Image, from: Vector2, to: Vector2, ink: Color) -> void:
	var steps := maxi(ceili(maxf(absf(to.x - from.x), absf(to.y - from.y))), 1)
	var frame := Rect2i(1, 1, shot.get_width() - 3, shot.get_height() - 3)
	if not Rect2(frame).intersects(Rect2(from, Vector2.ZERO).expand(to).grow(1.0)):
		return
	for i: int in steps + 1:
		var spot := Vector2i(from.lerp(to, float(i) / steps))
		if frame.has_point(spot):
			shot.fill_rect(Rect2i(spot, Vector2i(2, 2)), ink)
	if frame.has_point(Vector2i(to)):
		shot.fill_rect(Rect2i(Vector2i(to) - Vector2i.ONE, Vector2i(4, 4)), Color.WHITE)
