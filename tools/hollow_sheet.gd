extends SceneTree
# Draws what the shader gets to know about the cuts, without a window: the edge, which way it looks, wall and floor.
# godot --headless --path . --script tools/hollow_sheet.gd -- OUTFOLDER

const Arena = preload("res://game/arena.gd")
const Ground = preload("res://game/ground.gd")
const Hollows = preload("res://game/view/hollows.gd")

const ZOOM := 2
const WALL := 8.0

var out := "."
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_shapes()
	_match(204, 0, 0)
	_match(31, 40, 0)
	_match(77, 100, 6)
	_match(5, 160, 4)
	quit()


func _shapes() -> void:
	var ground := Ground.new(Vector2(40, 88), 96, 54)
	for area: Rect2i in [Rect2i(3, 3, 58, 22), Rect2i(64, 3, 28, 22), Rect2i(3, 29, 14, 20), Rect2i(22, 29, 14, 20), Rect2i(40, 30, 5, 5),
			Rect2i(47, 30, 6, 12), Rect2i(56, 29, 20, 20), Rect2i(90, 28, 12, 16), Rect2i(60, 50, 16, 8), Rect2i(79, 30, 9, 18)]:
		ground.fill(area, Ground.DIRT)
	ground.fill(Rect2i(64, 12, 28, 5), Ground.ROCK)
	ground.fill(Rect2i(66, 44, 4, 5), Ground.BEDROCK)
	ground.settle()
	var hollows := _begin(ground)
	var cuts: Array[Vector3] = [Vector3(60, 70, 12), Vector3(110, 75, 20), Vector3(185, 85, 36), Vector3(265, 80, 20), Vector3(317, 80, 20)]
	for i: int in 16:
		cuts.append(Vector3(380, 196 - i * 8, 12))
	for i: int in 6:
		cuts.append(Vector3(445 + (i % 3 - 1) * 14, 196 - i * 12, 20))
	cuts.append_array([Vector3(120, 196, 20), Vector3(28, 196, 20), Vector3(230, 194, 36), Vector3(300, 190, 12)])
	cuts.append_array([Vector3(560, 100, 20), Vector3(620, 116, 20), Vector3(680, 90, 20), Vector3(690, 104, 20), Vector3(684, 118, 20), Vector3(560, 170, 20), Vector3(590, 180, 20)])
	cuts.append_array([Vector3(134, 300, 20), Vector3(178, 310, 20), Vector3(60, 330, 20), Vector3(80, 340, 20), Vector3(76, 360, 20), Vector3(230, 350, 20), Vector3(250, 330, 12), Vector3(262, 336, 12)])
	cuts.append_array([Vector3(340, 260, 20), Vector3(400, 290, 20)])
	for i: int in 10:
		var at := Vector2(528, 312) + Vector2.from_angle(i * TAU / 10) * 46
		cuts.append(Vector3(at.x, at.y, 20))
	cuts.append_array([Vector3(766, 290, 20), Vector3(770, 320, 20), Vector3(540, 430, 20), Vector3(560, 4, 20), Vector3(545, 380, 20)])
	var times := PackedFloat32Array()
	for cut: Vector3 in cuts:
		ground.dig(ground.origin + Vector2(cut.x, cut.y), cut.z)
		times.append(_follow(ground, hollows))
	for box: Rect2 in [Rect2(648, 260, 32, 32), Rect2(620, 330, 30, 30), Rect2(690, 360, 40, 14)]:
		ground.carve(Rect2(ground.origin + box.position, box.size))
		times.append(_follow(ground, hollows))
	_report("shapes", ground, hollows, times)


# A real map, with so many cuts of people who walk about and strike, and a few big ones. With none at all it's the same ones
# as in my stills.
func _match(key: int, count: int, craters: int) -> void:
	var rules := Arena.Rules.new()
	rules.wide = false
	rules.swords = true
	rules.restless = false
	var arena := Arena.new(key, 4, rules)
	var ground: Ground = arena.ground
	var hollows := _begin(ground)
	var times := PackedFloat32Array()
	rng.seed = key
	var size := Vector2(ground.columns, ground.rows) * 8.0
	if not count:
		for kind: int in 10:
			for cut: Vector3 in _place(ground, kind):
				ground.dig(Vector2(cut.x, cut.y), cut.z)
				times.append(_follow(ground, hollows))
	var walkers: Array[Vector2] = []
	var ways := PackedFloat32Array()
	for i: int in 4:
		walkers.append(ground.origin + Vector2(rng.randf(), rng.randf()) * size)
		ways.append(rng.randf() * TAU)
	var done := 0
	while done < count:
		var who := rng.randi() % 4
		ways[who] += rng.randf_range(-0.8, 0.8)
		walkers[who] += Vector2.from_angle(ways[who]) * rng.randf_range(4.0, 40.0)
		walkers[who] = ground.origin + (walkers[who] - ground.origin).posmodv(size)
		var kind := rng.randf()
		if kind < 0.55:
			if ground.dig(walkers[who] + Vector2.from_angle(ways[who]) * 22.0, 20.0):
				done += 1
				times.append(_follow(ground, hollows))
		elif kind < 0.62:
			# A thrown sword goes on through the rock.
			for i: int in rng.randi_range(3, 12):
				if ground.dig(walkers[who] + Vector2.from_angle(ways[who]) * (20.0 + i * 9.0), 12.0):
					done += 1
					times.append(_follow(ground, hollows))
		elif kind < 0.68 and craters:
			craters -= 1
			if ground.dig(walkers[who], rng.randf_range(34.0, 60.0)):
				done += 1
				times.append(_follow(ground, hollows))
	_report("%d-%d" % [key, count], ground, hollows, times)


func _begin(ground: Ground) -> Hollows:
	ground.changes.clear()
	var hollows := Hollows.new(ground)
	hollows.fill(Rect2i(0, 0, ground.columns, ground.rows))
	hollows.mop(Rect2i(0, 0, ground.columns, ground.rows))
	return hollows


func _follow(ground: Ground, hollows: Hollows) -> float:
	var start := Time.get_ticks_usec()
	for area: Rect2i in ground.changes:
		hollows.note(area)
	for area: Rect2i in ground.changes:
		hollows.mop(area)
	ground.changes.clear()
	return (Time.get_ticks_usec() - start) / 1000.0


func _place(ground: Ground, kind: int) -> Array[Vector3]:
	const WAYS: Array[Vector2] = [Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.ZERO, Vector2.ZERO, Vector2.DOWN, Vector2.ZERO]
	var way := WAYS[kind]
	var best := Vector2.INF
	var most := 0.0
	var middle := ground.origin + Vector2(ground.columns, ground.rows) * 4.0
	for row: int in ground.rows:
		for column: int in ground.columns:
			if ground.cells[row * ground.columns + column] != 1:
				continue
			var at: Vector2 = ground.origin + (Vector2(column, row) + Vector2(0.5, 0.5)) * 8.0
			if ground.holes.any(func(hole: Ground.Hole) -> bool: return hole.at.distance_to(at) < 130.0):
				continue
			var good := 0
			for y: int in range(-7, 8):
				for x: int in range(-7, 8):
					var off := Vector2(x, y) * 8.0
					good += int(ground.at(at + off) == (1 if off.dot(way) <= 0.0 else 0))
			var worth := good - (225 * 0.7 if way else 225 * 0.8) - at.distance_to(middle) * 0.05
			if worth > most:
				most = worth
				best = at
	if best == Vector2.INF:
		return []
	var edge := best + way * 4.0
	var cuts: Array[Vector3] = []
	match kind:
		0:
			cuts.append(Vector3(best.x, best.y, 20))
		1, 2, 3, 4:
			cuts.append(Vector3(edge.x, edge.y, 20))
		5:
			for i: int in 16:
				cuts.append(Vector3(edge.x - way.x * i * 8.0, edge.y - way.y * i * 8.0, 12))
		6:
			cuts.append(Vector3(best.x - 26, best.y, 20))
			cuts.append(Vector3(best.x + 26, best.y, 20))
		7:
			cuts.append(Vector3(best.x, best.y, 36))
		8:
			for i: int in 6:
				cuts.append(Vector3(edge.x - way.x * i * 12.0 + (i % 3 - 1) * 14.0, edge.y - way.y * i * 12.0, 20))
		9:
			cuts.append(Vector3(best.x, best.y, 12))
	return cuts


func _report(name: String, ground: Ground, hollows: Hollows, times: PackedFloat32Array) -> void:
	var sum := 0.0
	var worst := 0.0
	for time: float in times:
		sum += time
		worst = maxf(worst, time)
	var corners := 0
	var islands := 0
	var over := 0
	for i: int in hollows._hollows.size():
		var one := hollows._hollows[i]
		corners += one.edge.size()
		islands += one.islands.size()
		for island: PackedVector2Array in one.islands:
			corners += island.size()
		for k: int in i:
			for shift: Vector2 in hollows._images(hollows._hollows[k].box, one.box):
				for part: PackedVector2Array in hollows._common(one.edge, hollows._hollows[k].moved(shift)):
					over += int(Hollows._area(part) > 4.0)
	var image := Image.create_from_data(ground.columns, ground.rows, false, Image.FORMAT_RGBAH, hollows.rims)
	image.convert(Image.FORMAT_RGBAF)
	var rims := image.get_data().to_float32_array()
	var shut := 0
	var bare := 0
	var gone := 0
	for cell: int in ground.cells.size():
		var deep := _edge_at(rims, ground, (Vector2(cell % ground.columns, cell / ground.columns) + Vector2(0.5, 0.5)) * 8.0).x
		var stands: bool = Hollows.Relief._HOLDS[ground.cells[cell]] > 0
		if hollows.whole[cell] and not stands:
			gone += 1
			shut += int(deep > 0.5)
		elif stands:
			bare += int(deep < -4.0)
	print("%s: %d cuts, %.2f ms each, %.2f at worst | %d hollows, %d islands, %d corners, %d overlap | %d cells gone, %d of them still drawn, %d drawn as gone that stand"
			% [name, times.size(), sum / maxi(times.size(), 1), worst, hollows._hollows.size(), islands, corners, over, gone, shut, bare])
	var picture := Image.create(ground.columns * 8 * ZOOM, ground.rows * 8 * ZOOM, false, Image.FORMAT_RGB8)
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var at := Vector2(x + 0.5, y + 0.5) / ZOOM
			var cell := int(at.y / 8.0) * ground.columns + int(at.x / 8.0)
			var rim := _edge_at(rims, ground, at)
			var rock := hollows.whole[cell] > 0
			var tint := Color("e88c56") if rock else Color("3caaaa")
			if rock and ground.cells[cell] == Ground.ROCK:
				tint = Color("c06a4a")
			elif ground.cells[cell] == Ground.BEDROCK:
				tint = Color("7a4a8a")
			if rim.x > 0.0:
				if rim.x < 1.5 and rock:
					tint = Color.WHITE
			elif rim.x > -WALL:
				tint = Color.from_hsv(fposmod(atan2(rim.z, rim.y) / TAU, 1.0), 0.55, 0.75 if rock else 0.45)
			else:
				tint = Color("fad6aa") if rock else Color("2c8a94")
			picture.set_pixel(x, y, tint)
	for cell: int in ground.cells.size():
		if ground.scars[cell] and not ground.cells[cell]:
			var dot := Vector2i(cell % ground.columns, cell / ground.columns) * 8 * ZOOM + Vector2i.ONE * (4 * ZOOM - 1)
			picture.fill_rect(Rect2i(dot, Vector2i(2, 2)), Color("503028"))
	var all := Rect2(Vector2.ZERO, Vector2(ground.columns, ground.rows) * 8.0)
	for hollow: Hollows.Hollow in hollows._hollows:
		for shift: Vector2 in hollows._images(hollow.box, all):
			var there := hollow.moved(shift)
			_line(picture, there.edge)
			for island: PackedVector2Array in there.islands:
				_line(picture, island)
	picture.save_jpg("%s/%s.jpg" % [out, name], 0.9)


# The same as the shader does.
func _edge_at(rims: PackedFloat32Array, ground: Ground, at: Vector2) -> Vector3:
	var cell := (at / 8.0).floor()
	var off := at - (cell + Vector2(0.5, 0.5)) * 8.0
	var i := 4 * (posmod(int(cell.y), ground.rows) * ground.columns + posmod(int(cell.x), ground.columns))
	var one := Vector2(rims[i], rims[i + 1])
	var two := Vector2(rims[i + 2], rims[i + 3])
	var first := one / maxf(one.length(), 0.001)
	var second := two / maxf(two.length(), 0.001)
	var spur := two.length() > 59.0
	var a := first.dot(off) - one.length() + 32.0
	var b := second.dot(off) - two.length() + (80.0 if spur else 32.0)
	return Vector3(a, first.x, first.y) if (a > b) != spur else Vector3(b, second.x, second.y)


func _line(picture: Image, points: PackedVector2Array) -> void:
	for i: int in points.size():
		var a := points[i - 1] * ZOOM
		var b := points[i] * ZOOM
		var steps := maxi(ceili(maxf(absf(b.x - a.x), absf(b.y - a.y))), 1)
		for k: int in steps:
			var at := Vector2i(a.lerp(b, float(k) / steps).floor())
			if at.x >= 0 and at.y >= 0 and at.x < picture.get_width() and at.y < picture.get_height():
				picture.set_pixelv(at, Color.BLACK)
