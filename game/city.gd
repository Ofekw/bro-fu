extends "res://game/ink.gd"

const STEEL := Color("13162e")
const SHADE := Color("0e1023")
const GLASS := Color("233251")
const DAWN := Color("f07186")
const SIGNAL := Color("42b8cb")

var key := 0
var _rng := RandomNumberGenerator.new()


func reset(map_seed: int) -> void:
	key = map_seed
	queue_redraw()


func _draw() -> void:
	_rng.seed = key + 8397
	var skies := [Color("69375f"), Color("553765"), Color("334260"), Color("603447")]
	var horizon: Color = skies[key % skies.size()]
	for y: int in range(0, 720, 4):
		var sky := Color("090f27").lerp(horizon, smoothstep(0, 424, y))
		box(0, y, 1280, 4, sky)
	halo(Vector2(360, 290), 424, Color("395e985a"))
	halo(Vector2(890, 323), 505, Color("fb715134"))
	for i: int in 94:
		var star := Vector2(_n(0, 1280), _n(0, 288))
		box(star.x, star.y, 2, 2, Color(0.8, 0.8, 1, _rng.randf_range(0.12, 0.42)))
	for i: int in 52:
		var x := _n(-64, 1240)
		var y := _n(78, 312)
		for j: int in _n(2, 6):
			box(x + _n(-62, 62), y + _n(-3, 3) * 3, _n(38, 196), _n(1, 4) * 2, Color("cc9ab20b"))
	# Long searchlights behind the architecture, away from the play plane.
	for x: float in [90, 786, 1114]:
		var aim := x + _n(-200, 190)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 400), Vector2(aim - 46, 0), Vector2(aim + 46, 0),
		]), Color("d3dcff08"))
	_skyline(0, 28, 55, Color("422e52"), horizon.darkened(0.14))
	_skyline(1, 44, 100, Color("302742"), Color("253156"))
	_skyline(2, 64, 138, Color("191b39"), Color("211d39"))
	_clocktower(146, 134, 112)
	_antenna(1048, 106)
	_office(932, 196, 154, STEEL, GLASS, 3)
	_office(1076, 262, 90, SHADE, STEEL, 3)
	_box_sign(935, 230)
	_office(-16, 232, 110, SHADE, STEEL, 3)
	_office(1186, 140, 112, STEEL, GLASS, 3)
	_neon_sign(1200, 191)
	_horizon_rail(524)
	_wire(Vector2(0, 78), Vector2(184, 158), 36, 3)
	_wire(Vector2(1090, 184), Vector2(1280, 92), 74, 3)
	_wire(Vector2(1090, 184), Vector2(1280, 92), 62, 2)
	_foreground()
	box(0, 0, 1280, 720, Color("06082221"))


func _n(a: int, b: int) -> int:
	return _rng.randi_range(a, b)


func _skyline(depth: int, lo: int, hi: int, shadow: Color, lit: Color) -> void:
	var x := -38
	while x < 1280:
		var w := _n(lo, hi)
		var y := _n(174, 318) + depth * 76 + roundi(62 * sin(x / 383.0))
		if depth == 1 and x > 490 and x < 635:
			y -= 140
		var face := shadow.lerp(lit, _rng.randf())
		box(x - 5, y + 24, w + 8, 640, face)
		box(x, y, w, 640, face)
		if _rng.randf() < 0.74:
			box(x + 6, y - 14, w - 16, 18, face)
			box(x + 10, y - 24, w - 28, 15, face)
		var aerial := _n(12, 105)
		box(x + 12, y - aerial, 2, aerial, face)
		box(x + 10, y - aerial, 4, 3, Color("e5657c"))
		if depth > 0:
			_office(x, y, w, face, face.lightened(0.035), depth)
			if _rng.randf() < 0.58:
				var strip: Color = [Color("763667"), Color("4a5181"), Color("325877")][_n(0, 2)]
				box(x + w - 6, y + 4, 3, _n(64, 174), strip)
		else:
			for i: int in 11:
				box(x + _n(2, w - 6), y + _n(3, 132), 3, 2, Color("c5788d5a"))
		x += w + _n(0, 16)


func _office(x: int, y: int, w: int, facade: Color, edge: Color, depth: int) -> void:
	box(x, y, w, 720 - y, facade)
	box(x, y, w * 0.2, 720 - y, edge)
	box(x - 3, y - 4, w + 6, 6, facade.darkened(0.3))
	box(x + 4, y - 7, w - 8, 3, edge)
	var stride := 6 + 2 * depth
	var windows := [Color("345979"), Color("a65f80"), Color("887293"), Color("5962a0"), Color("ff9771")]
	var line: Color = windows[_n(0, 3)]
	for j: int in range(y + 10, mini(y + 395, 652), stride):
		if _rng.randf() < 0.19:
			box(x + 3, j, w - 8, 3, edge.darkened(0.32))
			continue
		for k: int in range(x + 5, x + w - stride, stride):
			if _rng.randf() < 0.62:
				continue
			var c: Color = line if _rng.randf() < 0.84 else windows[_n(0, 4)]
			box(k, j, stride - 5, _n(2, 5), facade.lerp(c, _rng.randf_range(0.27, 0.73)))
	if depth == 3:
		for k: int in range(x + 2, x + w, 27):
			box(k, y + 4, 2, 560, Color("0b0f253e"))
		for i: int in 6:
			var h := _n(6, 19)
			box(x + _n(2, w - 16), y - h, 14, h, facade)


func _antenna(x: int, y: int) -> void:
	box(x - 1, y - 52, 2, 179, STEEL)
	box(x - 3, y - 27, 6, 138, STEEL)
	for i: int in range(0, 100, 16):
		var w := roundi(4 + i * 0.18)
		box(x - w, y + i, w * 2, 3, STEEL)
		draw_line(Vector2(x - w, y + i), Vector2(x + w, y + i + 16), STEEL, 3)
		draw_line(Vector2(x + w, y + i), Vector2(x - w, y + i + 16), STEEL, 3)
	box(x - 13, y - 4, 26, 5, Color("8e4d76"))
	halo(Vector2(x, y - 52), 25, Color("f31e5f91"))
	box(x - 2, y - 55, 4, 4, DAWN)


func _clocktower(x: int, y: int, w: int) -> void:
	_antenna(x + 68, y - 36)
	box(x + 30, y - 30, 60, 44, STEEL)
	box(x + 6, y - 8, 92, 30, SHADE)
	_office(x, y, w, STEEL, Color("1c2541"), 3)
	box(x + 80, y - 14, 12, 310, SHADE)
	box(x + 86, y, 2, 156, Color("3a6680"))
	for i: int in 3:
		box(x + 14, y + i * 7, 55, 3, Color("28627a"))
	halo(Vector2(x + 26, y + 94), 120, Color("26dcf145"))
	box(x - 13, y + 34, 84, 125, SHADE)
	box(x - 9, y + 38, 76, 117, Color("245074"))
	box(x - 7, y + 40, 72, 113, Color("10213d"))
	# The night-shift mascot: an extremely overworked cup of coffee.
	var a := x + 3
	var b := y + 74
	for i: int in 3:
		box(a + 11 + i * 11, b - 22, 4, 7, SIGNAL)
		box(a + 8 + i * 11, b - 15, 4, 7, SIGNAL)
	box(a + 39, b + 3, 13, 22, SIGNAL)
	box(a + 39, b + 7, 9, 13, STEEL)
	box(a, b, 43, 27, SIGNAL)
	box(a + 4, b + 26, 35, 6, SIGNAL)
	box(a + 4, b + 5, 35, 21, Color("143256"))
	box(a + 9, b + 12, 9, 3, SIGNAL)
	box(a + 24, b + 12, 9, 3, SIGNAL)
	box(a + 17, b + 20, 9, 3, SIGNAL)
	box(a - 2, b + 36, 48, 3, SIGNAL)
	text("24H", x + 29, b + 49, 3, SIGNAL, MID)
	for line: int in range(b - 30, b + 74, 4):
		box(x - 7, line, 72, 1, Color("0c102441"))


func _box_sign(x: int, y: int) -> void:
	box(x - 8, y - 8, 138, 71, SHADE)
	box(x - 3, y - 3, 128, 60, Color("44203d"))
	halo(Vector2(x + 64, y + 34), 128, Color("fa27504d"))
	text("NO PTO", x + 9, y + 7, 3, Color("cf587a"))
	for i: int in 9:
		box(x + 10 + i * 12, y + 40, 8, 4, Color("ad466d"))


func _neon_sign(x: int, y: int) -> void:
	halo(Vector2(x + 21, y + 62), 116, Color("be2d6399"))
	box(x - 6, y - 5, 54, 158, SHADE)
	box(x, y, 42, 148, Color("532549"))
	box(x + 4, y + 4, 34, 140, Color("311534"))
	for i: int in 4:
		text("LATE"[i], x + 21, y + 9 + i * 34, 4, Color("ee5780"), MID)


func _horizon_rail(y: int) -> void:
	box(0, y, 1280, 15, STEEL)
	box(0, y + 3, 1280, 2, Color("343050"))
	for i: int in range(0, 1280, 34):
		box(i, y + 7, 9, 2, Color("ad5d69"))
		if i % 170 == 0:
			box(i, y + 15, 22, 164, STEEL)
			box(i - 8, y + 13, 38, 9, STEEL)


func _wire(start: Vector2, end: Vector2, sag: int, size: int) -> void:
	var line := PackedVector2Array()
	for i: int in 33:
		var t := i / 32.0
		line.append(start.lerp(end, t) + Vector2.DOWN * (sag * 4 * t * (1 - t)))
	draw_polyline(line, SHADE, size)


func _foreground() -> void:
	var x := -20
	while x < 1280:
		var y := _n(560, 646)
		var w := _n(74, 177)
		box(x, y, w, 720 - y, SHADE)
		for j: int in range(x + 6, x + w - 6, 18):
			box(j, y + 6, 12, 34, STEEL)
			box(j, y - 18, 2, 18, SHADE)
		box(x + 4, y - 17, w - 11, 2, SHADE)
		box(x + 8, y - 8, w - 16, 2, SHADE)
		if _rng.randf() < 0.48:
			box(x + 18, y - 30, 42, 30, SHADE)
			for i: int in 5:
				box(x + 23, y - 25 + 4 * i, 30, 2, STEEL)
		x += w
