extends "res://game/ink.gd"

const Arena = preload("res://game/arena.gd")
const Ink = preload("res://game/ink.gd")
const STEEL := Color("13162e")
const SHADE := Color("0e1023")
const GLASS := Color("233251")
const DAWN := Color("f07186")
const SIGNAL := Color("42b8cb")
const RIMS := [Color("e8639b"), Color("f88359"), Color("32d7c7")]
const TRACK_Y := 512
const HEADLIGHT := Vector2(470, -10)
const STATION_X := 1122
const FRONT_SPEED := 0.48
const MOON := Vector2(442, 190)
const CAFE := Vector2i(146, 134)
const OFFICE := Vector2i(942, 158)
const FLUES := [Vector2i(310, 195), Vector2i(384, 169), Vector2i(467, 228)]
const HUB := Vector2(479, 200)
const FAR_HUB := Vector2(800, 221)
const JIB_BASE := Vector2(10, 230)
const JIB_TIP := Vector2(340, 118)

static var _vane := PackedVector2Array([
	Vector2(8, -7), Vector2(34, -7), Vector2(62, -26), Vector2(94, -26),
	Vector2(112, -20), Vector2(112, -3), Vector2(84, -3), Vector2(46, 14),
	Vector2(28, 14), Vector2(26, 7), Vector2(8, 7),
])
static var _bevel := PackedVector2Array([
	Vector2(34, -7), Vector2(62, -26), Vector2(94, -26),
	Vector2(94, -20), Vector2(62, -20), Vector2(43, -7),
])

var key := 0
var route := Arena.Route.STAIRS
var _rng := RandomNumberGenerator.new()
var _look := Vector2.ZERO
var _time := 0.0
var _phase := 0.0
var _wind := 0.0
var _drift := 0.0
var _storm := 0.0
var _sky: Ink
var _orbit: Ink
var _clouds: Ink
var _far: Ink
var _middle: Ink
var _blocks: Ink
var _train: Ink
var _fog: Ink
var _weather: Ink
var _street: Ink
var _shift: Ink
var _sill: Ink


func _init() -> void:
	_sky = _plane(_landmark)
	_orbit = _plane(_sky_motion)
	_clouds = _plane(_smog)
	_far = _plane(_skyline.bind(0))
	_middle = _plane(_skyline.bind(1))
	_blocks = _plane(_skyline.bind(2))
	_train = _plane(_commute)
	_fog = _plane(_mist)
	_weather = _plane(_precipitation)
	_street = _plane(_district)
	_shift = _plane(_night_shift)
	_sill = _plane(_foreground)


# Keep each depth's draw list. Panning a block never rebuilds its windows.
func _plane(paint: Callable) -> Ink:
	var layer := Ink.new()
	layer.draw.connect(paint.bind(layer))
	add_child(layer)
	return layer


func reset(map_seed: int, district: Arena.Route) -> void:
	key = map_seed
	route = district
	_rng.seed = key + 941
	_phase = _rng.randf_range(0, TAU)
	_time = 0.0
	_look = Vector2.ZERO
	_weather.hide()
	_train.visible = route != Arena.Route.CANYON
	_project()
	for layer: Ink in get_children():
		layer.queue_redraw()
	queue_redraw()


func tick(dt: float, focus: Vector2 = Vector2.ZERO, still: bool = false) -> void:
	_weather.visible = not still
	if still:
		return
	_time += dt
	_look = _look.lerp(focus.clamp(-Vector2.ONE, Vector2.ONE), 1.0 - exp(-2.8 * dt))
	_project()
	_orbit.queue_redraw()
	_shift.queue_redraw()
	_weather.queue_redraw()


func _travel(t: float) -> float:
	var front := _phase + t * FRONT_SPEED
	return 120 * sin(front) + 16 * sin(2.5 * front)


func _project() -> void:
	# The wind is the slope of the clouds' travel, not a new roll per frame.
	var front := _phase + _time * FRONT_SPEED
	_drift = _travel(_time)
	_wind = 0.75 * cos(front) + 0.25 * cos(2.5 * front)
	_storm = smoothstep(-0.9, 0.9, sin(front * 1.45) - 0.18 * cos(front * 3.8))
	var view := -_look + Vector2(0.28 * sin(_time * 0.39), 0.21 * sin(_time * 0.57))
	_sky.position = (view * Vector2(5, 2)).round()
	_orbit.position = _sky.position
	_clouds.position = (view * Vector2(8, 3) + Vector2(_drift * 0.46, 0)).round()
	_clouds.modulate.a = 0.44 + 0.56 * _storm
	_far.position = (view * Vector2(12, 4)).round()
	_middle.position = (view * Vector2(19, 7)).round()
	_blocks.position = (view * Vector2(27, 10)).round()
	if _train.visible:
		var speed := 184 if route == Arena.Route.SWITCHBACK else 132
		var car_x := fposmod(_time * speed + 360, 2048) - 640
		_train.position = _blocks.position + Vector2(roundf(car_x), TRACK_Y)
	_fog.position = (view * Vector2(30, 11) + Vector2(_drift, 0)).round()
	_fog.modulate.a = 0.18 + 0.82 * _storm
	_weather.position = (view * Vector2(34, 13)).round()
	_street.position = (view * Vector2(38, 14)).round()
	_shift.position = _street.position
	_sill.position = (view * Vector2(54, 19)).round()


func _draw() -> void:
	_rng.seed = key + 8397
	match route:
		Arena.Route.STAIRS:
			var horizon := Color("a43a6d").lerp(Color("4c4798"), (key % 5) * 0.16)
			_dusk(horizon, Color("734cda75"), Color("f94f8946"))
		Arena.Route.CANYON:
			_dusk(Color("bb4a54"), Color("9c334355"), Color("f3703654"))
		Arena.Route.SWITCHBACK:
			_dusk(Color("218786"), Color("3ca79963"), Color("3183dc5f"))


func _dusk(horizon: Color, west: Color, east: Color) -> void:
	for y: int in range(0, 720, 8):
		var sky := Color("0c1030").lerp(horizon, snappedf(smoothstep(0, 302, y), 0.06))
		box(0, y, 1280, 8, sky.lerp(STEEL, smoothstep(240, 495, y)))
	halo(Vector2(360, 290), 424, west)
	halo(Vector2(890, 323), 505, east)
	for i: int in 47:
		var star := Vector2(_n(0, 320), _n(22, 70)) * 4
		var tint := Color(0.8, 0.8, 1, _rng.randf_range(0.12, 0.5))
		if i % 14 == 0:
			cross_at(star, 5, tint)
		else:
			box(star.x, star.y, 3, 3, tint)


func _landmark(ink: Ink) -> void:
	match route:
		Arena.Route.STAIRS: _moon_clock(ink)
		Arena.Route.CANYON:
			ink.halo(Vector2(872, 193), 320, Color("ff7a427a"))
			_disc(ink, Vector2(950, 170), 60, Color("ed6658"))
			_disc(ink, Vector2(946, 173), 56, Color("b63855"))
		Arena.Route.SWITCHBACK:
			_turbine(ink, FAR_HUB, 6)
			_turbine(ink, HUB, 12)


func _sky_motion(ink: Ink) -> void:
	match route:
		Arena.Route.STAIRS: _clockwork(ink)
		Arena.Route.CANYON: _sunset(ink)
		Arena.Route.SWITCHBACK:
			var spin := 0.68 * _time + 0.004 * _drift
			_rotor(ink, FAR_HUB, spin * 1.4 + 1.1, 0.54)
			_rotor(ink, HUB, spin, 1.0)


func _smog(ink: Ink) -> void:
	_rng.seed = key + 312
	var light: Color = [Color("ffa5ca3d"), Color("ffb45948"), Color("98e8d834")][route]
	var shade: Color = [Color("27183e6b"), Color("67163354"), Color("10234250")][route]
	for i: int in 19:
		var x := _n(-66, 348) * 4
		var y := _n(22, 76) * 4
		var w := _n(16, 53) * 4
		for j: int in _n(3, 6):
			var dx := _n(-8, 6) * 4
			ink.box(x + dx, y + j * 4, w, 4, shade)
		ink.box(x + 12, y, w - 28, 4, light)
		ink.box(x + w, y + 8, _n(3, 12) * 4, 4, light)
		ink.box(x - 64, y + 16, _n(3, 9) * 4, 4, light)


func _mist(ink: Ink) -> void:
	_rng.seed = key + 571
	var tint: Color = [Color("9673e01e"), Color("da624929"), Color("72ced846")][route]
	for i: int in 7:
		var center := Vector2(i * 248 - 108 + _n(-64, 64), _n(261, 489))
		ink.halo(center, 240, tint)
	for i: int in 16:
		var x := _n(-116, 362) * 4
		var y := _n(58, 127) * 4
		var w := _n(26, 84) * 4
		for j: int in 4:
			ink.box(x + _n(-16, 16) * 4, y + j * 6, w - j * 24, 6, Color(tint, tint.a * 0.4))


func _precipitation(ink: Ink) -> void:
	var hot := route == Arena.Route.CANYON
	var density := 0.22 + 0.78 * _storm
	for i: int in 152:
		var threshold := (i * 53 % 152) / 152.0
		if threshold >= density + 0.12:
			continue
		var tier := i % 4
		var speed := -38 - 13 * tier if hot else 206 + 56 * tier
		var y := fposmod(i * 131 + _phase * 73 + _time * speed, 800) - 40
		var x := fposmod(i * 307 + i * i + _drift * (0.7 + 0.23 * tier), 1408) - 64
		var edge := smoothstep(160, 565, absf(x - 640))
		var sky := 1.0 - smoothstep(145, 250, y)
		var exposure := maxf(edge, sky)
		var amount := smoothstep(threshold - 0.12, threshold + 0.12, density * lerpf(0.55, 1.0, exposure))
		amount *= lerpf(0.38, 1.0, exposure) * (1.0 - smoothstep(350, 674, y))
		if amount == 0.0:
			continue
		if hot:
			x += 10 * sin(_time * 1.6 + i)
			ink.box(x, y, 3, 3, Color(1, 0.6, 0.32, amount * 0.7))
			ink.box(x - _wind * 2, y + 3, 2, 4, Color(1, 0.3, 0.19, amount * 0.36))
		else:
			var length := 4 + tier
			ink.box(x, y, 2, length, Color(0.71, 0.88, 1, amount * 0.29))
			ink.box(x - _wind * 2, y - length, 2, length, Color(0.63, 0.81, 1, amount * 0.18))


func _commute(ink: Ink) -> void:
	var night := route == Arena.Route.STAIRS
	var body := Color("231932") if night else Color("0e2131")
	var pane := Color("9a536e") if night else Color("397984")
	for car: int in 4:
		var x := car * 112
		ink.box(x, -31, 108, 28, body)
		ink.box(x + 6, -35, 90, 4, STEEL)
		ink.box(x + 2, -30, 104, 2, pane)
		ink.box(x + 2, -9, 104, 3, pane.darkened(0.48))
		ink.box(x + 11, -4, 95, 4, SHADE)
		for j: int in 6:
			var lit := (j + car) % 5 != 0
			ink.box(x + 5 + j * 16, -24, 11, 9, pane if lit else GLASS)
			if j % 2 == 0:
				ink.box(x + 9 + j * 16, -20, 5, 6, body)
	for i: int in 6:
		ink.box(444, -31 + i * 4, 6 + i * 4, 4, body)
	ink.box(447, -25, 8, 10, pane)
	ink.halo(HEADLIGHT, 56, Color("ff956351"))
	ink.box(462, -12, 9, 4, Color("d89779"))


func _district(ink: Ink) -> void:
	_rng.seed = key + 4379
	match route:
		Arena.Route.STAIRS: _uptown(ink)
		Arena.Route.CANYON: _cut(ink)
		Arena.Route.SWITCHBACK: _switchyard(ink)


func _night_shift(ink: Ink) -> void:
	match route:
		Arena.Route.STAIRS: _overtime(ink)
		Arena.Route.CANYON: _foundry(ink)
		Arena.Route.SWITCHBACK: _freight(ink)


func _uptown(ink: Ink) -> void:
	_clocktower(ink, CAFE.x, CAFE.y, 112)
	_antenna(ink, 1048, 106)
	_office(ink, 932, 196, 154, STEEL, GLASS, 3)
	_office(ink, 1076, 262, 90, SHADE, STEEL, 3)
	_box_sign(ink, OFFICE.x, OFFICE.y)
	_office(ink, -76, 232, 170, SHADE, STEEL, 3)
	_office(ink, 1166, 140, 190, STEEL, GLASS, 3)
	_neon_sign(ink, 1180, 191)
	_wire(ink, Vector2(-64, 40), Vector2(184, 158), 36, 3)
	_wire(ink, Vector2(1090, 184), Vector2(1344, 50), 74, 3)
	_wire(ink, Vector2(1090, 184), Vector2(1344, 50), 62, 2)


func _disc(ink: Ink, center: Vector2, radius: int, color: Color) -> void:
	for y: int in range(-radius + 2, radius, 4):
		var w := 4 * roundi(sqrt(radius * radius - y * y) / 4.0)
		ink.box(center.x - w, center.y + y - 2, w * 2, 4, color)


func _moon_clock(ink: Ink) -> void:
	# The clock's belt is one endless, punched timecard.
	ink.halo(MOON, 284, Color("ea67cd8f"))
	_tape(ink, -1)
	_disc(ink, MOON + Vector2(8, 8), 88, Color("43254f"))
	_disc(ink, MOON, 88, Color("e17bab"))
	_disc(ink, MOON, 84, Color("562b62"))
	_disc(ink, MOON, 76, Color("a75697"))
	_disc(ink, MOON + Vector2(-3, -4), 72, Color("ce79ae"))
	for i: int in range(1, 5):
		ink.box(MOON.x - 67 + i * 5, MOON.y - 31 - i * 6, 22, 6, Color("e18bb8"))
	var dial := Color("502651")
	for i: int in 12:
		var axis := Vector2.from_angle(i * TAU / 12.0)
		var at := MOON + (axis * 60).snapped(Vector2(4, 4))
		if i == 9:
			ink.text("12", at.x, at.y - 7, 2, dial, MID)
		else:
			ink.box(at.x - 4, at.y - 4, 8, 8, dial)
		var lug := MOON + (axis * 82).snapped(Vector2(4, 4))
		ink.box(lug.x - 4, lug.y - 4, 8, 8, Color("ee90b3"))
	_tape(ink, 1)


func _tape(ink: Ink, side: int) -> void:
	for x: int in range(-152, 153, 4):
		var arc := 58 * sqrt(1.0 - pow(x / 152.0, 2))
		var y := MOON.y + snappedf(side * arc - x * 0.2, 2)
		ink.box(MOON.x + x - 2, y - 7, 4, 19, Color("5a305e"))
		ink.box(MOON.x + x - 2, y - 8, 4, 14, Color("9e4b82") if side < 0 else Color("e883a1"))


func _clockwork(ink: Ink) -> void:
	for hand: int in 2:
		var axis := Vector2.from_angle(_time * 0.68 - 0.52 if hand == 0 else _time * 0.057 - 2.2)
		for j: int in range(-3, 18 if hand == 0 else 12):
			var p := MOON + axis * (j * 3)
			ink.box(p.x - 4, p.y - 4, 8, 8, Color("3e2352"))
	ink.box(MOON.x - 8, MOON.y - 8, 16, 16, Color("6a3061"))
	ink.box(MOON.x - 5, MOON.y - 6, 9, 9, Color("fca98e"))
	for i: int in 19:
		var angle := fposmod(i * PI / 19.0 + _time * 0.28, PI)
		var x := 152 * cos(angle)
		var y := 58 * sin(angle) - x * 0.2
		var w := 10 * sin(angle)
		ink.box(MOON.x + x - w * 0.5, MOON.y + y - 4, w, 6, Color("733568"))


func _overtime(ink: Ink) -> void:
	var mug := CAFE + Vector2i(3, 74)
	for i: int in 3:
		for j: int in 5:
			var dx := 3 * sin(_time * 3 + i - j) + _wind * j
			ink.box(mug.x + 8 + i * 12 + dx, mug.y - 8 - j * 4, 4, 4, SIGNAL)
	var lit := fposmod(_time * 3, 11)
	for i: int in 9:
		var tint := Color("eb857d") if i < lit else Color("84335d")
		ink.box(OFFICE.x + 10 + i * 12, OFFICE.y + 40, 8, 4, tint)
		var floor_y := OFFICE.y + 72 + i * 16
		ink.box(OFFICE.x + 55, floor_y, 32, 4, tint.darkened(0.54))
	ink.halo(Vector2(1048, 54), 44, Color(1, 0.2, 0.4, 0.25 + sin(_time * 2) * 0.18))


func _pressure(t: float) -> float:
	return smoothstep(-0.85, 0.88, -cos(t * 1.32)) * (0.77 + 0.23 * _storm)


func _sunset(ink: Ink) -> void:
	# The same press cuts the sun and the pay. Each flue vents in turn.
	var stroke := _pressure(_time)
	var gap := Vector2(6 + 23 * stroke, 5 + 7 * stroke).round()
	var upper := Vector2(824, 211) - gap
	var lower := Vector2(824, 211) + gap
	ink.halo(upper, 202, Color(1, 0.41, 0.12, 0.25 + 0.2 * stroke))
	for x: int in range(-94, 96, 4):
		var h := roundi(sqrt(96 * 96 - x * x) / 4) * 4
		var cut := clampi(roundi(-x / 12.0) * 4, -h, h)
		var heat := snappedf((x + 94) / 188.0, 0.12)
		if h + cut > 0:
			var top := Color("ffc56d").lerp(Color("f78a52"), heat)
			ink.box(upper.x + x, upper.y - h, 4, h + cut, top)
			ink.box(upper.x + x, upper.y + cut, 4, 6, Color("a83347"))
		if h - cut > 0:
			var bottom := Color("972448").lerp(Color("e75050"), heat)
			ink.box(lower.x + x, lower.y + cut, 4, h - cut, bottom)
			ink.box(lower.x + x, lower.y + h, 4, 5, Color("872443"))
			ink.box(lower.x + x, lower.y + cut, 4, 6, Color("ffae60"))
			if (x + 94) % 12 == 0 and h - cut > 20:
				ink.box(lower.x + x, lower.y + cut + 6, 4, 4 + 8 * stroke, Color("f78358"))


func _cut(ink: Ink) -> void:
	# The two banks of offices step down into the open shaft.
	for side: int in [1, -1]:
		for i: int in range(-4, 17):
			var x := i * 16 if side > 0 else 1264 - i * 16
			var y := 92 + i * 10 + (26 if side < 0 else 0)
			ink.box(x, y, 16, 768 - y, Color("161329"))
			ink.box(x, y, 16, 4, Color("82404b"))
			ink.box(x + 4, y + 6, 3, 454, Color("362039"))
			for j: int in range(y + 18, 556, 14):
				if _rng.randf() < 0.46:
					ink.box(x + 9, j, 5, 4, Color("693343"))
	_office(ink, -72, 242, 155, SHADE, STEEL, 3)
	_office(ink, 1152, 224, 200, SHADE, STEEL, 3)
	ink.halo(Vector2(124, 183), 138, Color("ff57323f"))
	ink.box(62, 137, 124, 92, SHADE)
	ink.box(67, 142, 114, 82, Color("502139"))
	ink.text("HALF", 122, 151, 4, Color("e98760"), MID)
	for y: int in range(143, 184, 4):
		ink.box(67, y, 114, 1, Color("30122a44"))
	_wire(ink, Vector2(202, 217), Vector2(467, 259), 38, 4)
	_wire(ink, Vector2(1020, 279), Vector2(1212, 162), 48, 4)
	_wire(ink, Vector2(1020, 279), Vector2(1212, 162), 68, 3)
	for j: int in FLUES.size():
		var port: Vector2i = FLUES[j]
		var r := 24 if j == 1 else 14
		ink.box(port.x - r, port.y, 2 * r, 720 - port.y, SHADE)
		ink.box(port.x, port.y, r, 267, Color("371a31"))
		ink.box(port.x + r - 6, port.y, 6, 164, Color("74334a"))
		for i: int in 3:
			var y := port.y + 16 + i * 23
			ink.box(port.x - r, y, 2 * r, 8, Color("853248"))
			ink.box(port.x, y, r, 8, Color("bb4947"))
		ink.box(port.x - r - 5, port.y, 2 * r + 10, 10, SHADE)
		ink.box(port.x - r - 5, port.y, 2 * r + 10, 3, Color("c5454a"))


func _foundry(ink: Ink) -> void:
	var cut := roundf(14 * _pressure(_time))
	ink.box(67 + cut, 183, 114, 41, Color("33152f"))
	ink.text("PAY", 124 + cut, 188, 4, Color("e98760"), MID)
	for i: int in FLUES.size():
		var port: Vector2i = FLUES[i]
		var pressure := _pressure(_time - 0.35 * i)
		var flame := 12 + pressure * (57 if i == 1 else 38)
		ink.halo(port, 74 + flame, Color(1, 0.27, 0.07, 0.15 + 0.34 * pressure))
		for j: int in 17:
			var height := j * 6
			# Older exhaust follows the gust since it left the fixed lip.
			var sway := (_drift - _travel(_time - j * 0.084)) * 0.67
			var x := port.x + sway + j * 0.45 * sin(_time * 3.4 - j * 0.42 + i)
			var y := port.y - height - 6
			var smoke := 12 + 1.6 * j + 3 * sin(_time * 2.6 - j + i)
			ink.box(x - smoke, y, 2 * smoke, 6, Color(0.17, 0.08, 0.19, 0.7 - j * 0.04))
			if height < flame:
				var tip := height / flame
				var radius := (1.0 - tip) * (17 if i == 1 else 11)
				var tint := Color("ffc86c").lerp(Color("e03d38"), tip)
				ink.box(x - radius, y, 2 * radius, 6, tint)
		ink.box(port.x - 15, port.y - 2, 30, 5, Color("f79658"))


func _switchyard(ink: Ink) -> void:
	_office(ink, -72, 304, 221, SHADE, STEEL, 3)
	_crane(ink)
	_wire(ink, Vector2(862, -32), Vector2(1112, 130), 54, 2)
	_wire(ink, Vector2(1112, 130), Vector2(1344, 12), 64, 3)
	ink.box(1106, 92, 10, 110, SHADE)
	ink.box(1080, 184, 90, 480, SHADE)
	for i: int in 5:
		ink.box(1090 + i * 15, 228, 5, 330, Color("1f3042"))
	for i: int in 6:
		ink.box(1018 + i * 6, 146 + i * 10, 211 - i * 12, 10, SHADE)
	ink.box(1038, 138, 172, 10, STEEL)
	ink.box(1061, 130, 115, 8, Color("19293c"))
	for i: int in 11:
		ink.box(1039 + i * 16, 154, 12, 14, Color("30727c") if i % 4 else Color("22445b"))
	ink.halo(Vector2(STATION_X, 175), 160, Color("35dac62e"))
	ink.box(1043, 180, 157, 70, SHADE)
	ink.box(1049, 185, 145, 58, Color("173542"))
	ink.text("HOME", 1061, 191, 2, Color("66afb0"))
	_office(ink, 1190, 298, 160, SHADE, STEEL, 3)


func _turbine(ink: Ink, hub: Vector2, width: int) -> void:
	ink.halo(hub, 22 * width, Color("50dec667"))
	ink.box(hub.x - width, hub.y, 2 * width, 270, Color("13304a"))
	ink.box(hub.x, hub.y, width, 185, Color("216075"))
	ink.box(hub.x + width - 4, hub.y, 4, 142, Color("469ea5"))
	for i: int in 4:
		ink.box(hub.x - width - 3, hub.y + 48 + i * 22, 2 * width + 6, 6, Color("12324b"))


func _rotor(ink: Ink, hub: Vector2, angle: float, size: float) -> void:
	# Project the three blade slices around the same axle. The back is
	# extruded in screen space, so the thickness doesn't orbit the hub.
	var axle := Transform2D(Vector2(0.91 * size, 0), Vector2(0, size), hub)
	var far := size < 1.0
	for i: int in 3:
		var blade := axle * Transform2D(angle + i * TAU / 3, Vector2.ZERO)
		ink.draw_set_transform_matrix(blade.translated((Vector2(6, 4) * size).round()))
		ink.draw_colored_polygon(_vane, Color("1b4759") if far else Color("0f203b"))
		ink.draw_set_transform_matrix(blade)
		ink.draw_colored_polygon(_vane, Color("226074") if far else Color("194463"))
		ink.draw_colored_polygon(_bevel, Color("35898d") if far else Color("3da1a0"))
		ink.box(97, -20, 12, 17, Color("a6665e") if far else Color("dc794c"))
		for j: int in 3:
			ink.box(63 + 11 * j, -15, 6, 6, Color("163649"))
	ink.draw_set_transform_matrix(axle)
	ink.plate(-22, -18, 48, 41, Color("122342"), 10)
	ink.plate(-22, -22, 44, 40, Color("26677a"), 9)
	ink.plate(-16, -16, 32, 28, Color("112640"), 7)
	ink.box(-7, -9, 14, 14, Color("dd7b47"))
	ink.box(-7, -9, 14, 4, Color("ebaa64"))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _crane(ink: Ink) -> void:
	var mast := Vector2(98, 95)
	for x: int in [67, 112]:
		ink.box(x, 192, 15, 424, SHADE)
		ink.draw_line(Vector2(x, 204), mast, SHADE, 8)
	for i: int in range(233, 480, 36):
		ink.draw_line(Vector2(79, i), Vector2(112, i + 36), SHADE, 6)
		ink.draw_line(Vector2(112, i), Vector2(79, i + 36), SHADE, 6)
	ink.draw_line(JIB_BASE, mast, SHADE, 3)
	ink.draw_line(mast, JIB_TIP, SHADE, 3)
	for i: int in 2:
		var up := Vector2(0, i * 19)
		ink.draw_line(JIB_BASE - up, JIB_TIP - up, SHADE, 6)
	for i: int in 20:
		var a := JIB_BASE.lerp(JIB_TIP, i / 20.0)
		var b := JIB_BASE.lerp(JIB_TIP, (i + 1) / 20.0)
		ink.draw_line(a - Vector2(0, i % 2 * 19), b - Vector2(0, (i + 1) % 2 * 19), SHADE, 4)
	ink.box(32, 197, 115, 38, SHADE)
	for i: int in 3:
		ink.box(104 + 12 * i, 205, 9, 11, Color("b97251"))


func _freight(ink: Ink) -> void:
	# The PTO goes out by freight. The train home goes straight through.
	var nose := _train.position.x - _blocks.position.x + HEADLIGHT.x
	var due := nose >= 640 and nose < STATION_X
	ink.text("DUE NOW" if due else "DELAYED", STATION_X, 214, 3, Color("cf9057"), MID)
	ink.box(1052, 224, 137, 2, Color("11304066"))
	var travel := sin(_time * 0.71)
	var trolley := JIB_BASE.lerp(JIB_TIP, 0.73 + 0.13 * travel)
	var lift := 70 - 22 * cos(_time * 1.42)
	var crate := (trolley + Vector2(_wind * 6 - travel * 3, lift)).round()
	for side: int in [-1, 1]:
		var x := trolley.x + 30 * side
		var y := remap(x, JIB_BASE.x, JIB_TIP.x, JIB_BASE.y, JIB_TIP.y)
		var lug := crate + Vector2(36 * side, 0)
		ink.box(x - 7, y - 6, 14, 12, SHADE)
		ink.box(x - 3, y - 3, 6, 6, Color("b76747"))
		ink.draw_line(Vector2(x, y + 4), lug, SHADE, 3)
		ink.box(lug.x - 6, lug.y - 6, 12, 6, SHADE)
	ink.box(crate.x - 58, crate.y, 120, 54, SHADE)
	ink.box(crate.x - 54, crate.y + 4, 106, 42, Color("225168"))
	ink.box(crate.x - 54, crate.y + 4, 106, 4, Color("437480"))
	for i: int in 10:
		ink.box(crate.x - 48 + i * 10, crate.y + 10, 5, 32, Color("14283d"))
	ink.box(crate.x - 24, crate.y + 14, 46, 22, Color("16293c"))
	ink.text("PTO", crate.x - 1, crate.y + 18, 2, Color("c1774d"), MID)
	for x: int in [-54, 35]:
		for i: int in 3:
			ink.box(crate.x + x + i * 7, crate.y, 4, 8, Color("ba784a"))


func _n(a: int, b: int) -> int:
	return _rng.randi_range(a, b)


func _skyline(ink: Ink, depth: int) -> void:
	_rng.seed = key + 1941 + 79 * depth
	var haze: Color = [Color("58345f"), Color("6c334b"), Color("195061")][route]
	var base: Color = [haze, STEEL.lerp(haze, 0.35), STEEL][depth]
	var widths: Vector2i = [Vector2i(38, 84), Vector2i(62, 108), Vector2i(84, 148)][depth]
	var x := -64
	while x < 1344:
		var w := _n(widths.x, widths.y)
		var clearance := smoothstep(0, 360, 640 - absf(x + w * 0.5 - 640))
		var y := _n(154, 239) + roundi(clearance * 120) + depth * 94
		if route == Arena.Route.CANYON:
			y += roundi(clearance * 42)
		var face := base.lerp(GLASS, _rng.randf_range(0.02, 0.36))
		ink.box(x - 5, y + 24, w + 8, 744 - y, face)
		if depth == 0:
			ink.box(x, y, w, 768 - y, face)
		else:
			_office(ink, x, y, w, face, face.lightened(0.035), depth)
		match route:
			Arena.Route.STAIRS:
				ink.box(x + 6, y - 14, w - 16, 14, face)
				ink.box(x + 10, y - 24, w - 28, 10, face)
				var aerial := _n(36, 94)
				if absf(x + 12 - MOON.x) < 110:
					aerial = mini(aerial, y - 277)
				if aerial > 24:
					ink.box(x + 12, y - aerial, 2, aerial, face)
					ink.box(x + 10, y - aerial, 5, 3, Color("d85c82"))
			Arena.Route.CANYON:
				for i: int in range(0, w - 18, 20):
					ink.box(x + i, y - 8, 18, 8, face)
					ink.box(x + i, y - 12, 8, 4, face)
			Arena.Route.SWITCHBACK:
				var stack := _n(20, 58)
				ink.box(x + 8, y - stack, 14, stack, face)
				ink.box(x + 6, y - stack, 18, 4, Color("8a6058"))
		x += w + _n(0, 16)
	if depth == 2 and route != Arena.Route.CANYON:
		_horizon_rail(ink, TRACK_Y)


func _office(ink: Ink, x: int, y: int, w: int, facade: Color, edge: Color, depth: int) -> void:
	var rim: Color = RIMS[route]
	var lit := x + w - 4 if x < 640 else x
	ink.box(x, y, w, 768 - y, facade)
	ink.box(x, y, w * 0.2, 768 - y, edge)
	ink.box(x - 3, y - 4, w + 6, 6, facade.darkened(0.3))
	ink.box(x + 4, y - 7, w - 8, 3, edge.lerp(rim, 0.32))
	ink.box(lit, y, 4, 64, rim.darkened(0.56))
	ink.box(lit, y + 64, 4, 76, rim.darkened(0.68))
	var stride := 10 + 2 * depth
	var windows := [Color("345979"), Color("a65f80"), Color("887293"), Color("5962a0"), Color("ff9771")]
	var line: Color = windows[_n(0, 3)]
	for j: int in range(y + 10, mini(y + 395, 652), stride):
		if _rng.randf() < 0.27:
			ink.box(x + 3, j, w - 8, 3, edge.darkened(0.32))
		else:
			var c: Color = line if _rng.randf() < 0.84 else windows[_n(0, 4)]
			var start := x + _n(5, w - 2 * stride)
			var end := mini(start + stride * _n(1, 4), x + w - stride)
			for k: int in range(start, end, stride):
				ink.box(k, j, stride - 4, 4, facade.lerp(c, _rng.randf_range(0.21, 0.54)))
	if depth == 3:
		for k: int in range(x + 2, x + w, 27):
			ink.box(k, y + 4, 2, 560, Color("0b0f253e"))
		for i: int in 6:
			var h := _n(6, 19)
			ink.box(x + _n(2, w - 16), y - h, 14, h, facade)


func _antenna(ink: Ink, x: int, y: int) -> void:
	ink.box(x - 1, y - 52, 2, 179, STEEL)
	ink.box(x - 3, y - 27, 6, 138, STEEL)
	for i: int in range(0, 100, 16):
		var w := roundi(4 + i * 0.18)
		ink.box(x - w, y + i, w * 2, 3, STEEL)
		ink.draw_line(Vector2(x - w, y + i), Vector2(x + w, y + i + 16), STEEL, 3)
		ink.draw_line(Vector2(x + w, y + i), Vector2(x - w, y + i + 16), STEEL, 3)
	ink.box(x - 13, y - 4, 26, 5, Color("8e4d76"))
	ink.halo(Vector2(x, y - 52), 25, Color("f31e5f91"))
	ink.box(x - 2, y - 55, 4, 4, DAWN)


func _clocktower(ink: Ink, x: int, y: int, w: int) -> void:
	_antenna(ink, x + 68, y - 36)
	ink.box(x + 30, y - 30, 60, 44, STEEL)
	ink.box(x + 6, y - 8, 92, 30, SHADE)
	_office(ink, x, y, w, STEEL, Color("1c2541"), 3)
	ink.box(x + 80, y - 14, 12, 310, SHADE)
	ink.box(x + 86, y, 2, 156, Color("3a6680"))
	for i: int in 3:
		ink.box(x + 14, y + i * 7, 55, 3, Color("28627a"))
	ink.halo(Vector2(x + 26, y + 94), 120, Color("26dcf145"))
	ink.box(x - 13, y + 34, 84, 125, SHADE)
	ink.box(x - 9, y + 38, 76, 117, Color("245074"))
	ink.box(x - 7, y + 40, 72, 113, Color("10213d"))
	# The night-shift mascot: an extremely overworked cup of coffee.
	var a := x + 3
	var b := y + 74
	ink.box(a + 39, b + 3, 13, 22, SIGNAL)
	ink.box(a + 39, b + 7, 9, 13, STEEL)
	ink.box(a, b, 43, 27, SIGNAL)
	ink.box(a + 4, b + 26, 35, 6, SIGNAL)
	ink.box(a + 4, b + 5, 35, 21, Color("143256"))
	ink.box(a + 9, b + 12, 9, 3, SIGNAL)
	ink.box(a + 24, b + 12, 9, 3, SIGNAL)
	ink.box(a + 17, b + 20, 9, 3, SIGNAL)
	ink.box(a - 2, b + 36, 48, 3, SIGNAL)
	ink.text("24H", x + 29, b + 49, 3, SIGNAL, MID)
	for line: int in range(b - 30, b + 74, 4):
		ink.box(x - 7, line, 72, 1, Color("0c102441"))


func _box_sign(ink: Ink, x: int, y: int) -> void:
	ink.box(x - 8, y - 8, 138, 71, SHADE)
	ink.box(x - 3, y - 3, 128, 60, Color("44203d"))
	ink.halo(Vector2(x + 64, y + 34), 128, Color("fa27504d"))
	ink.text("NO PTO", x + 9, y + 7, 3, Color("cf587a"))


func _neon_sign(ink: Ink, x: int, y: int) -> void:
	ink.halo(Vector2(x + 21, y + 62), 116, Color("be2d6399"))
	ink.box(x - 6, y - 5, 54, 158, SHADE)
	ink.box(x, y, 42, 148, Color("532549"))
	ink.box(x + 4, y + 4, 34, 140, Color("311534"))
	for i: int in 4:
		ink.text("LATE"[i], x + 21, y + 9 + i * 34, 4, Color("ee5780"), MID)


func _horizon_rail(ink: Ink, y: int) -> void:
	ink.box(-64, y, 1408, 15, STEEL)
	ink.box(-64, y + 3, 1408, 2, Color("343050"))
	for i: int in range(-68, 1344, 34):
		ink.box(i, y + 7, 9, 2, Color("ad5d69"))
		if i % 170 == 0:
			ink.box(i, y + 15, 22, 164, STEEL)
			ink.box(i - 8, y + 13, 38, 9, STEEL)


func _wire(ink: Ink, start: Vector2, end: Vector2, sag: int, size: int) -> void:
	var last := start
	var count := ceili(start.distance_to(end) / 4)
	for i: int in count:
		var t := (i + 1.0) / count
		var point := start.lerp(end, t) + Vector2.DOWN * (sag * 4 * t * (1 - t))
		point = point.snapped(Vector2(4, 4))
		ink.box(last.x, minf(last.y, point.y), point.x - last.x + size, absf(point.y - last.y) + size, SHADE)
		last = point


func _foreground(ink: Ink) -> void:
	_rng.seed = key + 3029
	var x := -96
	while x < 1376:
		var y := _n(560, 646)
		var w := _n(74, 177)
		ink.box(x, y, w, 768 - y, SHADE)
		var rim: Color = RIMS[route]
		ink.box(x, y, w, 4, rim.darkened(0.63))
		for j: int in range(x + 6, x + w - 6, 18):
			ink.box(j, y + 6, 12, 34, STEEL)
			ink.box(j + 2, y + 11, 8, 5, rim.darkened(0.78))
			ink.box(j, y - 18, 2, 18, SHADE)
		ink.box(x + 4, y - 17, w - 11, 2, SHADE)
		ink.box(x + 8, y - 8, w - 16, 2, SHADE)
		if _rng.randf() < 0.48:
			ink.box(x + 18, y - 30, 42, 30, SHADE)
			for i: int in 5:
				ink.box(x + 23, y - 25 + 4 * i, 30, 2, STEEL)
		x += w
	ink.box(-96, -48, 1472, 816, Color("06082221"))
