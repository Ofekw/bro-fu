extends "res://game/ink.gd"

const Arena = preload("res://game/arena.gd")
const Ink = preload("res://game/ink.gd")
const STEEL := Color("13162e")
const SHADE := Color("0e1023")
const GLASS := Color("233251")
const DAWN := Color("f07186")
const SIGNAL := Color("3a9ebc")
const RIMS := [Color("e8639b"), Color("f88359"), Color("32d7c7")]
const TRACK_Y := 512
const HEADLIGHT := Vector2(470, -10)
const STATION_X := 1122
const FRONT_SPEED := 0.48
const VIEW_CENTER := Vector2(Arena.WIDTH, Arena.HEIGHT) / 2 + Vector2(0, Arena.TOP)
const MOON := Vector2(438, 178)
const CAFE := Vector2i(146, 134)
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
var _start_center := Vector2.ZERO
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
	_train = _plane(_commute)
	_blocks = _plane(_skyline.bind(2))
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
	_start_center = transform * VIEW_CENTER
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
	# Field cancels the zoom on this node. Its local transform still tells
	# us how far the camera has travelled, even with the crew centered.
	var pan := (transform * VIEW_CENTER - _start_center) / (Vector2(Arena.WIDTH, Arena.HEIGHT) * 0.5)
	var target := (pan + focus * 0.65).clamp(-Vector2.ONE, Vector2.ONE)
	_look = _look.lerp(target, 1.0 - exp(-2.8 * dt))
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
	var view := -_look
	# On a centered pullback there's no pan. Let the near roofs rise past
	# the railway, without scaling their pixels or rebuilding the layers.
	var pull := smoothstep(1.0, Arena.WIDE_FACTOR, transform.x.x)
	_sky.position = (view * Vector2(5, 2)).round()
	_orbit.position = _sky.position
	_clouds.position = (view * Vector2(8, 3) + Vector2(_drift * 0.22, 0)).round()
	_clouds.modulate.a = 0.64 + 0.36 * _storm
	_far.position = (view * Vector2(12, 4) + Vector2(0, -8 + 8 * pull)).round()
	_middle.position = (view * Vector2(19, 7) + Vector2(0, 10 - 12 * pull)).round()
	_blocks.position = (view * Vector2(27, 10) + Vector2(0, 32 - 48 * pull)).round()
	if _train.visible:
		var speed := 132 if route == Arena.Route.SWITCHBACK else 96
		var car_x := fposmod(_time * speed + 360, 2048) - 640
		_train.position = _middle.position + Vector2(roundf(car_x), TRACK_Y)
	_fog.position = (view * Vector2(30, 11) + Vector2(_drift * 0.52, 0)).round()
	_fog.modulate.a = 0.58 + 0.42 * _storm
	_weather.position = (view * Vector2(34, 13)).round()
	_street.position = (view * Vector2(38, 14)).round()
	_shift.position = _street.position
	_sill.position = (view * Vector2(54, 19) + Vector2(0, 54 - 80 * pull)).round()


func _draw() -> void:
	_rng.seed = key + 8397
	match route:
		Arena.Route.STAIRS:
			var horizon := Color("ac426d").lerp(Color("634496"), (key % 5) * 0.12)
			_dusk(horizon, Color("6642dc91"), Color("ed477136"))
		Arena.Route.CANYON:
			_dusk(Color("b43a4e"), Color("991d433c"), Color("f3703654"))
		Arena.Route.SWITCHBACK:
			_dusk(Color("18787a"), Color("3ca79963"), Color("245dd28f"))


func _dusk(horizon: Color, west: Color, east: Color) -> void:
	for y: int in range(0, 720, 8):
		var sky := Color("090f32").lerp(horizon, snappedf(smoothstep(72, 332, y), 0.045))
		box(0, y, 1280, 8, sky.lerp(STEEL, smoothstep(274, 502, y)))
	halo(Vector2(300, 255), 430, west)
	halo(Vector2(946, 255), 426, east)
	for i: int in 32:
		var star := Vector2(_n(0, 320), _n(22, 70)) * 4
		var tint := Color(0.8, 0.8, 1, _rng.randf_range(0.1, 0.34))
		if i % 14 == 0:
			cross_at(star, 5, tint)
		else:
			box(star.x, star.y, 3, 3, tint)


func _landmark(ink: Ink) -> void:
	match route:
		Arena.Route.STAIRS: _moon_clock(ink)
		Arena.Route.CANYON:
			ink.halo(Vector2(840, 176), 316, Color("ff63326b"))
		Arena.Route.SWITCHBACK:
			# Light slips through the storm in the same direction as the yard jib.
			_rng.seed = key + 619
			for i: int in 8:
				var x := _n(390, 1120)
				var w := _n(12, 128)
				ink.draw_colored_polygon(PackedVector2Array([
					Vector2(x, 74), Vector2(x + w, 74),
					Vector2(x + w - 248, 395), Vector2(x - 276, 395),
				]), Color("65c7db12"))
			_turbine(ink, FAR_HUB, 6)
			_turbine(ink, HUB, 12)


func _sky_motion(ink: Ink) -> void:
	match route:
		Arena.Route.STAIRS: _clockwork(ink)
		Arena.Route.CANYON: _sunset(ink)
		Arena.Route.SWITCHBACK:
			var spin := 0.34 * _time + 0.002 * _drift
			_rotor(ink, FAR_HUB, spin * 1.4 + 1.1, 0.54)
			_rotor(ink, HUB, spin, 1.0)


func _smog(ink: Ink) -> void:
	_rng.seed = key + 312
	var light: Color = [Color("df70ad48"), Color("ff86495c"), Color("98e8d834")][route]
	var shade: Color = [Color("24144288"), Color("59102f66"), Color("10234273")][route]
	# Scalloped cloud banks, with only the underside catching the city light.
	for i: int in 10:
		var x := _n(-48, 338) * 4
		var y := _n(25, 74) * 4
		var h := _n(3, 8)
		for j: int in h:
			var inset := (h - j) * (h - j) * 3
			ink.box(x + inset, y + j * 4, 44 + 2 * (h * h * 3 - inset) + _n(0, 7) * 4, 4, shade)
		ink.box(x - 28, y + h * 4, 68 + h * 12, 3, light)
		ink.box(x - 56, y + h * 4 + 6, 32, 2, light)


func _mist(ink: Ink) -> void:
	_rng.seed = key + 571
	var tint: Color = [Color("7748d42d"), Color("da493129"), Color("54bdda32")][route]
	for i: int in 7:
		var center := Vector2(i * 248 - 108 + _n(-64, 64), _n(261, 489))
		ink.halo(center, 240, tint)
	var bounce: Color = [Color("af38836e"), Color("fd4e2564"), Color("1598b568")][route]
	ink.halo(Vector2(420, 605), 254, bounce)
	ink.halo(Vector2(926, 632), 306, bounce)


func _precipitation(ink: Ink) -> void:
	var hot := route == Arena.Route.CANYON
	var density := 0.22 + 0.78 * _storm
	for i: int in 88:
		var threshold := (i * 53 % 88) / 88.0
		if threshold >= density + 0.12:
			continue
		var tier := i % 4
		var speed := -32 - 11 * tier if hot else 142 + 43 * tier
		var y := fposmod(i * 131 + _phase * 73 + _time * speed, 800) - 40
		var x := fposmod(i * 307 + i * i + _drift * (0.7 + 0.23 * tier), 1408) - 64
		if route == Arena.Route.SWITCHBACK:
			x = fposmod(x + 64 - _time * speed * 0.75, 1408) - 64
		var edge := smoothstep(160, 565, absf(x - 640))
		var sky := 1.0 - smoothstep(145, 250, y)
		var exposure := maxf(edge, sky)
		var amount := smoothstep(threshold - 0.12, threshold + 0.12, density * lerpf(0.55, 1.0, exposure))
		amount *= exposure * (1.0 - smoothstep(280, 550, y))
		if amount == 0.0:
			continue
		if hot:
			x += 10 * sin(_time * 1.6 + i)
			ink.box(x, y, 3, 3, Color(1, 0.6, 0.32, amount * 0.7))
			ink.box(x - _wind * 2, y + 3, 2, 4, Color(1, 0.3, 0.19, amount * 0.36))
		elif route == Arena.Route.SWITCHBACK:
			ink.draw_line(Vector2(x, y), Vector2(x + 9, y - 12), Color(0.65, 0.88, 1, amount * 0.21), 2)
		else:
			ink.box(x, y, 2, 4 + tier, Color(0.71, 0.78, 1, amount * 0.24))


func _commute(ink: Ink) -> void:
	var night := route == Arena.Route.STAIRS
	var body := Color("231932") if night else Color("0e2131")
	var pane := Color("6e4163") if night else Color("285267")
	for car: int in 4:
		var x := car * 112
		ink.box(x, -31, 108, 28, body)
		ink.box(x + 6, -35, 90, 4, STEEL)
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
	ink.box(462, -12, 9, 4, Color("a5716f"))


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
	_overnight_office(ink, 942, 144)
	_office(ink, -76, 232, 170, SHADE, STEEL, 3)
	_office(ink, 1166, 140, 190, STEEL, GLASS, 3)
	_wire(ink, Vector2(-64, 40), Vector2(184, 158), 36, 3)
	_wire(ink, Vector2(1090, 184), Vector2(1344, 50), 74, 3)
	_wire(ink, Vector2(1090, 184), Vector2(1344, 50), 62, 2)


func _disc(ink: Ink, center: Vector2, radius: int, color: Color) -> void:
	for y: int in range(-radius + 2, radius, 4):
		var w := 4 * roundi(sqrt(radius * radius - y * y) / 4.0)
		ink.box(center.x - w, center.y + y - 2, w * 2, 4, color)


func _moon_clock(ink: Ink) -> void:
	ink.halo(MOON, 286, Color("c555df91"))
	for side: int in [-1, 1]:
		var bell := MOON + Vector2(63 * side, -52)
		_disc(ink, bell, 28, Color("532052"))
		_disc(ink, bell, 24, Color("ba497e"))
		ink.draw_line(bell + Vector2(-21, -19 * side), bell + Vector2(21, 19 * side), Color("e77892"), 6)
	_disc(ink, MOON + Vector2(6, 8), 80, Color("482453"))
	_disc(ink, MOON, 80, Color("d96a99"))
	_disc(ink, MOON, 76, Color("802d71"))
	_disc(ink, MOON, 72, Color("b85589"))
	_disc(ink, MOON + Vector2(4, -4), 68, Color("c86695"))
	for i: int in 12:
		var axis := Vector2.from_angle(i * TAU / 12.0)
		var at := MOON + (axis * 60).snapped(Vector2(4, 4))
		var r := 4 if i % 3 == 0 else 2
		ink.box(at.x - r, at.y - r, r * 2, r * 2, Color("622755"))
	ink.box(MOON.x - 14, MOON.y + 31, 28, 6, Color("63224e"))
	for side: int in [-1, 1]:
		ink.box(MOON.x + 16 * side - 4, MOON.y + 37, 8, 6, Color("63224e"))


func _clockwork(ink: Ink) -> void:
	# The minute hand is also a crank. Leave the rejected card in view
	# between strikes, including the resting pose in Still City.
	var beat := fposmod(_time + 1.9, 3.2)
	var press := smoothstep(0.56, 0.82, beat) - smoothstep(1.01, 1.52, beat)
	var feed := smoothstep(0.0, 0.48, beat) - smoothstep(2.87, 3.2, beat)
	var die := Vector2(312, 149 + roundf(54 * press))
	var dark := Color("49204d")
	for side: int in [-1, 1]:
		var eye := MOON + Vector2(side * 24, 2)
		ink.box(eye.x - 11, eye.y, 11, 17 - roundf(press * 12), dark)
		ink.box(eye.x - 14, eye.y, 18, 4, dark)
	var hand := MOON + Vector2(-45, -32 + 20 * press)
	ink.draw_line(MOON + Vector2(37, -27), MOON, dark, 10)
	ink.draw_line(MOON, hand, dark, 10)
	ink.box(MOON.x - 8, MOON.y - 8, 16, 16, dark)
	ink.box(MOON.x - 4, MOON.y - 4, 8, 8, Color("eb907d"))
	ink.draw_line(hand, die - Vector2(0, 30), Color("692955"), 9)
	ink.draw_line(hand, die - Vector2(0, 30), Color("d06789"), 3)
	ink.box(hand.x - 6, hand.y - 6, 12, 12, dark)
	var card := Vector2(die.x - 44, 229 - 48 * feed).round()
	ink.box(card.x, card.y, 90, 233 - card.y, Color("5f244f"))
	ink.box(card.x, card.y, 86, 229 - card.y, Color("d47d94"))
	for i: int in range(4, int(229 - card.y), 9):
		ink.box(card.x + 5, card.y + i, 5, 5, Color("763359"))
		ink.box(card.x + 76, card.y + i, 5, 5, Color("763359"))
	if beat >= 0.79:
		for i: int in 7:
			var y := card.y + 6 + 5 * i
			if y >= 229:
				break
			ink.box(card.x + 24 + 5 * i, y, 10, 7, Color("922042"))
			ink.box(card.x + 54 - 5 * i, y, 10, 7, Color("922042"))
	for i: int in 4:
		ink.box(card.x - 10 + 2 * i, 229 + i * 6, 106 - 4 * i, 7, Color("56214d"))
		ink.box(card.x - 10 + 2 * i, 230 + i * 6, 104 - 4 * i, 3, Color("a34b7d"))
	ink.box(die.x - 9, die.y - 35, 18, 28, Color("a63f6e"))
	ink.box(die.x - 5, die.y - 35, 6, 28, Color("d77590"))
	ink.box(die.x - 17, die.y - 40, 34, 17, Color("ac4271"))
	ink.box(die.x - 12, die.y - 44, 24, 6, Color("e2798e"))
	ink.box(die.x - 25, die.y - 13, 50, 14, Color("883361"))
	ink.box(die.x - 25, die.y - 13, 50, 4, Color("d26788"))
	ink.box(die.x - 32, die.y, 64, 12, dark)
	ink.box(die.x - 32, die.y, 64, 4, Color("aa426f"))
	ink.box(die.x - 29, die.y + 12, 58, 6, Color("bf4068"))


func _overtime(ink: Ink) -> void:
	var mug := CAFE + Vector2i(3, 74)
	for i: int in 3:
		for j: int in 5:
			var dx := 3 * sin(_time * 3 + i - j) + _wind * j
			ink.box(mug.x + 8 + i * 12 + dx, mug.y - 8 - j * 4, 4, 4, SIGNAL)
	ink.halo(Vector2(1048, 54), 44, Color(1, 0.2, 0.4, 0.25 + sin(_time * 2) * 0.18))


func _pressure(t: float) -> float:
	return smoothstep(-0.85, 0.88, -cos(t * 1.32)) * (0.77 + 0.23 * _storm)


func _sunset(ink: Ink) -> void:
	# The foundry mints a day's wages and shears them before they cool.
	var stroke := smoothstep(0.28, 0.72, _pressure(_time + 0.9))
	var gap := Vector2(1 + 7 * stroke, 2 + 12 * stroke).round()
	var upper := Vector2(848, 202) - gap
	var lower := Vector2(848, 202) + gap
	ink.halo(upper, 202, Color(1, 0.41, 0.12, 0.25 + 0.2 * stroke))
	for x: int in range(-94, 96, 4):
		var h := roundi(sqrt(96 * 96 - x * x) / 4) * 4
		var cut := clampi(roundi(-x / 12.0) * 4, -h, h)
		var heat := snappedf((x + 94) / 188.0, 0.12)
		var inset := roundi(sqrt(maxi(0, 82 * 82 - x * x)) / 4) * 4
		if h + cut > 0:
			var top := Color("e36a4e").lerp(Color("ae304a"), heat)
			ink.box(upper.x + x, upper.y - h, 4, h + cut, top)
			ink.box(upper.x + x, upper.y - h, 4, 4, Color("f28556"))
			if inset > 0 and inset > -cut:
				ink.box(upper.x + x, upper.y - inset, 4, 5, Color("a73941"))
			ink.box(upper.x + x, upper.y + cut - 4, 4, 4, Color("ff9957"))
		if h - cut > 0:
			var bottom := Color("741d41").lerp(Color("bd354b"), heat)
			ink.box(lower.x + x, lower.y + cut, 4, h - cut, bottom)
			ink.box(lower.x + x, lower.y + h, 4, 5, Color("872443"))
			if inset > 0 and inset > cut:
				ink.box(lower.x + x, lower.y + inset, 4, 5, Color("df5b4a"))
			ink.box(lower.x + x, lower.y + cut, 4, 4, Color("ff9658"))
			if (x + 94) % 12 == 0 and h - cut > 20 and abs(x) > 36:
				ink.box(lower.x + x, lower.y + cut + 4, 4, 4 + 8 * stroke, Color("f78358"))
	# Opposite halves of the same embossed dollar, torn through the waist.
	for side: int in [-1, 1]:
		var center := upper if side == -1 else lower
		ink.draw_set_transform(center, 0, Vector2.ONE * side)
		for pass_id: int in 2:
			var lift := -4 * pass_id * side
			var metal := Color("791d3b") if pass_id == 0 else Color("ff9959")
			ink.box(-7, 39 + lift, 14, 23, metal)
			ink.box(-33, 30 + lift, 58, 14, metal)
			ink.box(19, 23 + lift, 16, 14, metal)
			ink.box(24, 7 + lift, 16, 22, metal)
			ink.box(13, 1 + lift, 21, 13, metal)
			ink.box(-8, 5 + lift, 27, 10, metal)
	ink.draw_set_transform(Vector2.ZERO)


func _cut(ink: Ink) -> void:
	# The two banks of offices step down into the open shaft.
	for side: int in [1, -1]:
		var inset := -64
		while inset < 230:
			var w := _n(7, 16) * 4
			var x := inset if side > 0 else 1280 - inset - w
			var y := 122 + inset / 2 + (18 if side < 0 else 0)
			ink.box(x, y, w, 768 - y, Color("181329"))
			ink.box(x, y, w, 4, Color("743049"))
			ink.box(x + w - 9, y + 4, 9, 324, Color("331931"))
			for j: int in _n(2, 7):
				ink.box(x + 6, y + 12 + j * 8, w - 22, 3, Color("66223e"))
			inset += w
	_office(ink, -72, 242, 155, SHADE, STEEL, 3)
	_office(ink, 1152, 224, 200, SHADE, STEEL, 3)
	ink.halo(Vector2(124, 183), 138, Color("ff57323f"))
	ink.box(40, 134, 128, 106, SHADE)
	ink.box(46, 140, 116, 94, Color("421b36"))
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
	var snip := 1.0 - smoothstep(0.08, 0.36, absf(_pressure(_time + 0.9) - 0.48))
	for side: int in [-1, 1]:
		var grip := Vector2(70, 187 + side * (24 - 9 * snip))
		var tip := Vector2(150, 187 - side * (28 - 27 * snip))
		var hinge := Vector2(100, 187)
		ink.draw_line(grip, hinge, Color("c25049"), 8)
		ink.draw_line(hinge, tip, Color("de805a"), 9)
		_disc(ink, grip, 16, Color("c25049"))
		_disc(ink, grip, 8, Color("421b36"))
	ink.box(96, 183, 8, 8, Color("662240"))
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
				var tint := Color("ed8b4c").lerp(Color("c72e38"), tip)
				ink.box(x - radius, y, 2 * radius, 6, tint)
		ink.box(port.x - 15, port.y - 2, 30, 5, Color("da6348"))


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
	for i: int in 4:
		ink.box(STATION_X - 3 - i * 3, 189 + i * 2, 6 + i * 6, 2, Color("66afb0"))
	ink.box(STATION_X - 8, 197, 16, 10, Color("66afb0"))
	ink.box(STATION_X - 3, 200, 6, 7, Color("173542"))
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
	# A tiny departure board tracks the express under the home stop.
	var nose := _train.position.x - _middle.position.x + HEADLIGHT.x
	var car := roundf(remap(nose, -170, 1878, 1060, 1172))
	ink.box(1058, 228, 126, 2, Color("2b6470"))
	ink.box(car - 4, 215, 22, 11, Color("ae7150"))
	ink.box(car + 12, 218, 8, 6, Color("173542"))
	ink.box(car - 14, 215, 8, 11, Color("ae7150"))
	var travel := sin(_time * 0.71)
	var trolley := JIB_BASE.lerp(JIB_TIP, 0.84 - 0.07 * travel)
	var lift := 104 - 15 * cos(_time * 1.42)
	var island := (trolley + Vector2(_wind * 6 - travel * 3, lift)).round()
	for side: int in [-1, 1]:
		var x := trolley.x + 30 * side
		var y := remap(x, JIB_BASE.x, JIB_TIP.x, JIB_BASE.y, JIB_TIP.y)
		var lug := island + Vector2(48 * side, 10 + 6 * side)
		ink.box(x - 7, y - 6, 14, 12, SHADE)
		ink.box(x - 3, y - 3, 6, 6, Color("b76747"))
		ink.draw_line(Vector2(x, y + 4), lug, SHADE, 3)
		ink.box(lug.x - 4, lug.y - 4, 8, 8, SHADE)
	ink.draw_set_transform(island)
	_vacation(ink)
	ink.draw_set_transform(Vector2.ZERO)


func _vacation(ink: Ink) -> void:
	# A beach small enough to ship, with its own private rainstorm.
	for i: int in range(-6, 7):
		var x := 8 * i - 4
		var sand := -18 + 4 * absi(i + 1) + maxi(0, i - 2) * 2
		var rock := 48 - 4 * absi(i - 1) + posmod(i, 3) * 4
		ink.box(x, sand, 8, rock - sand, Color("102035"))
		ink.box(x, sand, 8, 10, Color("ab694c") if i < 2 else Color("744448"))
		if i < 0:
			ink.box(x, sand, 8, 5, Color("c87f57"))
			ink.box(x, sand + 10, 8, rock - sand - 14, Color("1c3b49"))
	ink.box(-28, 8, 8, 24, Color("286374"))
	ink.box(-28, 32, 4, 6, Color("347585"))
	# Palm trunk and wind-bent crown.
	for i: int in 10:
		ink.box(-18 - roundi(i * i * 0.25), -15 - i * 5, 10, 6, Color("381d33"))
	for side: int in [-1, 1]:
		for i: int in 7:
			var x := -36 + 5 * i * side + 4 * _wind
			ink.box(x, -62 + (i - 2) * (i - 2), 8, 8, Color("102d3b"))
			ink.box(x, -71 + (i - 3) * (i - 3) - i * side, 8, 8, Color("39a284"))
	ink.box(-42, -64, 12, 10, Color("704044"))
	# Striped parasol.
	ink.draw_line(Vector2(18, -3), Vector2(35, -56), SHADE, 5)
	for i: int in range(-5, 6):
		var y := -48 + floori(i * i * 0.6) + i
		ink.box(30 + i * 5, y, 5, -29 - y + i, Color("bd5e50") if abs(i) % 4 < 2 else Color("d49163"))
	var cloud := Vector2(30 + 6 * _wind, -88)
	_disc(ink, cloud + Vector2(-19, 3), 12, Color("172641"))
	_disc(ink, cloud, 20, Color("172641"))
	_disc(ink, cloud + Vector2(18, 2), 12, Color("172641"))
	ink.box(cloud.x - 9, cloud.y - 20, 18, 4, Color("43758c"))
	ink.box(cloud.x + 9, cloud.y - 16, 6, 6, Color("345976"))
	ink.box(cloud.x - 26, cloud.y + 6, 52, 10, Color("172641"))
	for i: int in 5:
		var drop := fposmod(_time * 42 + i * 7, 18)
		ink.box(cloud.x - 19 + 10 * i - drop * 0.3, cloud.y + 17 + drop, 3, 6, Color("6297ad"))


func _n(a: int, b: int) -> int:
	return _rng.randi_range(a, b)


func _skyline(ink: Ink, depth: int) -> void:
	_rng.seed = key + 1941 + 79 * depth
	var haze: Color = [Color("603562"), Color("74304b"), Color("185062")][route]
	var base: Color = [haze, STEEL.lerp(haze, 0.47), STEEL][depth]
	var widths: Vector2i = [Vector2i(16, 52), Vector2i(38, 94), Vector2i(74, 158)][depth]
	var avenue: int = [575, 704, 640][route]
	var x := -64
	while x < 1344:
		var w := _n(widths.x, widths.y)
		# Each district opens a different sightline into the low city.
		var clearance := smoothstep(0, 530, 620 - absf(x + w * 0.5 - avenue))
		var y := _n(134, 220) + roundi(clearance * 172) + depth * 82
		if depth == 2 and absf(x + w * 0.5 - avenue) < 144:
			y += 64
		var face := base.lerp(GLASS, _rng.randf_range(0.03, 0.25))
		ink.box(x - 6, y + 48, w + 12, 720 - y, face)
		if depth == 0:
			ink.box(x, y, w, 768 - y, face)
			ink.box(x, y, 4, 96, face.lerp(RIMS[route], 0.12))
		else:
			_office(ink, x, y, w, face, face.lightened(0.035), depth)
		match route:
			Arena.Route.STAIRS:
				if w > 26 and _rng.randf() < 0.58:
					var rise := _n(7, 22)
					ink.box(x + 5, y - rise, w - 10, rise, face)
					ink.box(x + 10, y - rise * 2, w - 20, rise, face)
					if _rng.randf() < 0.48:
						ink.box(x + w / 2, y - rise * 3, 2, rise, face)
			Arena.Route.CANYON:
				for i: int in range(0, w - 15, 16):
					for j: int in 4:
						ink.box(x + i + j * 4, y - 4 - j * 3, 4, 4 + j * 3, face)
				if w > 46 and _rng.randf() < 0.58:
					var stack := _n(30, 72)
					ink.box(x + 6, y - stack, 12, stack, face)
					ink.box(x + 6, y - stack, 12, 4, face.lerp(RIMS[route], 0.27))
			Arena.Route.SWITCHBACK:
				if w > 32 and _rng.randf() < 0.65:
					for i: int in 4:
						ink.box(x + 3 * i, y - 4 - 4 * i, w - 6 * i, 4, face)
					if _rng.randf() < 0.32:
						ink.box(x + 12, y - 42, 4, 32, face)
						ink.box(x + 10, y - 42, 22, 4, face)
		x += w + _n(0, 10)
	if depth == 1 and route != Arena.Route.CANYON:
		_horizon_rail(ink, TRACK_Y)


func _office(ink: Ink, x: int, y: int, w: int, facade: Color, edge: Color, depth: int) -> void:
	var rim: Color = RIMS[route]
	var lit := x + w - 4 if x < 640 else x
	ink.box(x, y, w, 768 - y, facade)
	ink.box(x, y, w * 0.2, 768 - y, edge)
	ink.box(lit, y, 3, 64, facade.lerp(rim, 0.26))
	ink.box(lit, y + 64, 3, 76, facade.lerp(rim, 0.12))
	var stride := 10 + 2 * depth
	var line := rim if _rng.randf() < 0.56 else Color("6093bd")
	var column := _n(4, stride)
	for j: int in range(y + 10, mini(y + 395, 652), stride):
		if _rng.randf() < 0.57:
			continue
		var start := x + column + _n(0, maxi(0, w / stride - 2)) * stride
		var end := mini(start + stride * _n(1, 4), x + w - stride)
		for k: int in range(start, end, stride):
			var tint := facade.lerp(line, _rng.randf_range(0.08, 0.28))
			ink.box(k, j, stride - 6, 4, tint)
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
	ink.box(x - 13, y + 34, 84, 94, SHADE)
	ink.box(x - 9, y + 38, 76, 86, Color("245074"))
	ink.box(x - 7, y + 40, 72, 82, Color("10213d"))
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
	for line: int in range(b - 30, b + 46, 4):
		ink.box(x - 7, line, 72, 1, Color("0c102441"))


func _overnight_office(ink: Ink, x: int, y: int) -> void:
	ink.halo(Vector2(x + 52, y + 38), 138, Color("fa275044"))
	ink.box(x - 8, y - 8, 130, 72, SHADE)
	for i: int in 2:
		var desk := x + i * 59
		ink.box(desk, y, 54, 52, Color("9b4266") if i == 0 else Color("68345d"))
		ink.box(desk, y + 40, 54, 12, Color("502047"))
		ink.box(desk + 33, y + 18, 17, 16, STEEL)
		ink.box(desk + 40, y + 34, 5, 8, STEEL)
		ink.box(desk + 4, y + 31, 14, 21, STEEL)
		ink.box(desk + 13, y + 34, 18, 8, STEEL)
		ink.box(desk + 15, y + 21 + 6 * i, 14, 14, STEEL)


func _horizon_rail(ink: Ink, y: int) -> void:
	ink.box(-64, y, 1408, 15, STEEL)
	for i: int in range(0, 1344, 170):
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
		var y := _n(584, 678)
		var w := _n(92, 212)
		ink.box(x, y, w, 768 - y, SHADE)
		for j: int in range(x + 10, x + w - 6, 24):
			ink.box(j, y + 12, 10, 62, STEEL)
		if _rng.randf() < 0.48:
			ink.box(x + 18, y - 30, 42, 30, SHADE)
			for i: int in 5:
				ink.box(x + 23, y - 25 + 4 * i, 30, 2, STEEL)
		x += w
	ink.box(-96, -80, 1472, 848, Color("06082230"))
